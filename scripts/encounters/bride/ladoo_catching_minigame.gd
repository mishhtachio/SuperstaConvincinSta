extends Control
class_name LadooCatchingMinigame

signal round_completed(performance: Dictionary)

const FALLING_ITEM_SCENE: PackedScene = preload("res://scenes/encounters/bride/falling_item.tscn")
const TEX_HAND_L: Dictionary = {"": preload("res://assets/ui/brother/brother level hand left.png"), "ladoo": preload("res://assets/ui/brother/brother level hand left ladoo.png"), "peda": preload("res://assets/ui/brother/brother level hand left peda.png"), "bruise": preload("res://assets/ui/brother/brother level hand left bruisee.png")}
const TEX_HAND_R: Dictionary = {"": preload("res://assets/ui/brother/brother level handcright.png"), "ladoo": preload("res://assets/ui/brother/brother level hand right ladoo.png"), "peda": preload("res://assets/ui/brother/brother level hand right peda.png"), "bruise": preload("res://assets/ui/brother/brother level hand right bruisee.png")}
const TEX_BROTHER_SMIRK: Texture2D = preload("res://assets/characters/brother/brother smirk.png")
const TEX_BROTHER_SMILE: Texture2D = preload("res://assets/characters/brother/brother smile.png")
const TEX_BROTHER_SHOCKED: Texture2D = preload("res://assets/characters/brother/brother shocked.png")

const ROUND_CONFIG: Dictionary = {
	1: {"time": 8.0, "target_sweets": 5, "max_hits": 3, "sweet_chance": 0.70, "speed": 130.0, "spawn_interval": 1.05},
	2: {"time": 10.0, "target_sweets": 7, "max_hits": 3, "sweet_chance": 0.60, "speed": 170.0, "spawn_interval": 0.95},
	3: {"time": 12.0, "target_sweets": 8, "max_hits": 3, "sweet_chance": 0.50, "speed": 200.0, "spawn_interval": 0.60}
}

@onready var wario_timer: WarioTimer = get_node_or_null("WarioTimer") as WarioTimer
@onready var brother_actor: Node2D = $BrotherActor
@onready var brother_sprite: Sprite2D = $BrotherActor/BrotherSprite
@onready var player_catcher: Area2D = $PlayerCatcher
@onready var hand_sprite: Sprite2D = $PlayerCatcher/HandSprite
@onready var items_container: Node2D = $ItemsContainer
@onready var sweets_label: Label = $HUD/SweetsLabel
@onready var hits_label: Label = $HUD/HitsLabel
@onready var feedback_label: Label = $HUD/FeedbackLabel

var current_round: int = 1
var is_active: bool = false
var time_remaining: float = 20.0
var round_initial_time: float = 20.0
var target_sweets: int = 6
var sweets_caught: int = 0
var hazard_hits: int = 0
var max_hits: int = 3
var spawn_timer: float = 0.0
var spawn_interval: float = 1.25
var fall_speed: float = 130.0
var sweet_chance: float = 0.70
var sweets_spawned: int = 0
var total_sweets_to_spawn: int = 7
var consecutive_hazards: int = 0
var fall_transit_time: float = 1.2
var player_x: float = 278.0
var player_speed: float = 340.0
var facing_right: bool = false
var reaction_timer: float = 0.0
var reaction_mode: String = ""
var brother_target_x: float = 278.0
var brother_move_timer: float = 0.0
var screen_shake_amount: float = 0.0
var default_catcher_y: float = 188.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if player_catcher:
		player_catcher.position = Vector2(player_x, default_catcher_y)
		player_catcher.area_entered.connect(_on_catcher_area_entered)
	_update_hand_texture()
	_update_hud()
	if feedback_label: feedback_label.modulate.a = 0.0

func start_round(round_number: int) -> void:
	current_round = round_number
	var cfg: Dictionary = ROUND_CONFIG.get(round_number, ROUND_CONFIG[1])
	round_initial_time = cfg["time"]
	time_remaining = round_initial_time
	target_sweets = cfg["target_sweets"]
	max_hits = cfg["max_hits"]
	sweet_chance = cfg["sweet_chance"]
	fall_speed = cfg["speed"]
	fall_transit_time = (default_catcher_y - 34.0) / maxf(1.0, fall_speed)
	var safe_window: float = maxf(2.0, round_initial_time - fall_transit_time - 0.3)
	total_sweets_to_spawn = target_sweets + 2
	var estimated_hazards: int = maxi(2, int(total_sweets_to_spawn * (1.0 - sweet_chance) / maxf(0.1, sweet_chance)))
	var total_items: int = total_sweets_to_spawn + estimated_hazards
	var max_allowed_interval: float = safe_window / float(maxi(1, total_items))
	spawn_interval = clampf(minf(cfg.get("spawn_interval", 1.0), max_allowed_interval), 0.45, 1.5)
	spawn_timer = 0.35
	sweets_caught = 0
	hazard_hits = 0
	sweets_spawned = 0
	consecutive_hazards = 0
	reaction_timer = 0.0
	reaction_mode = ""
	screen_shake_amount = 0.0
	player_x = 278.0
	facing_right = false
	brother_target_x = 278.0
	_clear_items()
	_update_hand_texture()
	_update_hud()
	if brother_sprite: brother_sprite.texture = TEX_BROTHER_SMIRK
	if brother_actor: brother_actor.position = Vector2(player_x, 24.0)
	is_active = true
	if wario_timer: wario_timer.start_timer(round_initial_time)
	if has_node("/root/AudioManager"): AudioManager.play_ladoo_music()

func _process(delta: float) -> void:
	if not is_active: return
	time_remaining = maxf(0.0, time_remaining - delta)
	if wario_timer: wario_timer.set_time_remaining(time_remaining)
	if time_remaining <= 0.0:
		_end_round(false, "poor", true)
		return
	_handle_player_input(delta)
	_handle_brother_movement(delta)
	_handle_spawning(delta)
	if reaction_timer > 0.0:
		reaction_timer -= delta
		if reaction_timer <= 0.0:
			reaction_mode = ""
			_update_hand_texture()
			if hand_sprite: hand_sprite.modulate = Color.WHITE
	if screen_shake_amount > 0.0:
		screen_shake_amount = maxf(0.0, screen_shake_amount - delta * 18.0)
		position = Vector2(randf_range(-screen_shake_amount, screen_shake_amount), randf_range(-screen_shake_amount, screen_shake_amount))
	else:
		position = Vector2.ZERO

func _handle_player_input(delta: float) -> void:
	var move_dir: float = Input.get_axis("ui_left", "ui_right")
	if move_dir == 0.0:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move_dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move_dir += 1.0
	if move_dir != 0.0:
		player_x = clampf(player_x + move_dir * player_speed * delta, 60.0, 496.0)
		var new_facing: bool = (move_dir > 0.0)
		if new_facing != facing_right:
			facing_right = new_facing
			_update_hand_texture()
	if player_catcher: player_catcher.position = Vector2(player_x, default_catcher_y)

func _handle_brother_movement(delta: float) -> void:
	brother_move_timer -= delta
	if brother_move_timer <= 0.0:
		brother_move_timer = randf_range(1.2, 2.2)
		brother_target_x = clampf(lerpf(player_x, randf_range(70.0, 486.0), 0.5), 70.0, 486.0)
	if brother_actor:
		brother_actor.position.x = move_toward(brother_actor.position.x, brother_target_x, 140.0 * delta)

func _handle_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval * randf_range(0.85, 1.15)
		_spawn_next_item()

func _spawn_next_item() -> void:
	if not is_active or not items_container or not FALLING_ITEM_SCENE: return
	var item: FallingItem = FALLING_ITEM_SCENE.instantiate() as FallingItem
	if not item: return
	var est_spawns: int = int(maxf(0.0, time_remaining - fall_transit_time) / maxf(0.1, spawn_interval)) + 1
	var sweets_needed: int = maxi(0, target_sweets - sweets_caught)
	var is_sweet: bool = est_spawns <= sweets_needed + 1 or est_spawns <= (total_sweets_to_spawn - sweets_spawned) or consecutive_hazards >= 2 or (randf() < sweet_chance if sweets_spawned < total_sweets_to_spawn else randf() < 0.4)
	if is_sweet:
		sweets_spawned += 1
		consecutive_hazards = 0
	else:
		consecutive_hazards += 1
	var chosen_type: FallingItem.Type = (FallingItem.Type.LADOO if randf() < 0.6 else FallingItem.Type.PEDA) if is_sweet else (FallingItem.Type.CHAPPAL if randf() < 0.5 else FallingItem.Type.BAT)
	var spin: float = 0.0 if is_sweet else randf_range(-3.0, 3.0)
	var sx: float = clampf((brother_actor.position.x if brother_actor else player_x) + randf_range(-18.0, 18.0), 60.0, 496.0)
	item.position = Vector2(sx, 34.0)
	item.setup(chosen_type, fall_speed * randf_range(0.92, 1.08), randf_range(-25.0, 25.0), spin)
	items_container.add_child(item)
	if brother_sprite:
		var tw: Tween = create_tween()
		tw.tween_property(brother_sprite, "position:y", -4.0, 0.08)
		tw.tween_property(brother_sprite, "position:y", 0.0, 0.08)

func _on_catcher_area_entered(area: Area2D) -> void:
	if not is_active or not (area is FallingItem): return
	var item: FallingItem = area as FallingItem
	if item.is_collected: return
	var is_sweet: bool = item.is_positive
	var itype: int = item.item_type
	item.catch()
	if is_sweet:
		sweets_caught += 1
		_update_hud()
		reaction_mode = "ladoo" if (itype == FallingItem.Type.LADOO) else "peda"
		reaction_timer = 0.28
		_update_hand_texture()
		if hand_sprite:
			var tw: Tween = create_tween()
			tw.tween_property(hand_sprite, "scale", Vector2(1.28, 1.28), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(hand_sprite, "scale", Vector2(1.15, 1.15), 0.08)
		_show_feedback("+1 DELICIOUS!", Color(0.4, 0.95, 0.45))
		if sweets_caught >= target_sweets: _end_round(true, "excellent")
	else:
		hazard_hits += 1
		_update_hud()
		reaction_mode = "bruise"
		reaction_timer = 0.38
		_update_hand_texture()
		screen_shake_amount = 7.0
		if hand_sprite:
			hand_sprite.modulate = Color(1.0, 0.3, 0.3)
			var tw: Tween = create_tween()
			tw.tween_property(hand_sprite, "rotation_degrees", 8.0 if not facing_right else -8.0, 0.06)
			tw.tween_property(hand_sprite, "rotation_degrees", 0.0, 0.08)
		_show_feedback("OUCH! CHAPPAL!" if itype == FallingItem.Type.CHAPPAL else "OUCH! CRICKET BAT!", Color(1.0, 0.3, 0.3))
		if hazard_hits >= max_hits: _end_round(false, "failed", false, true)

func _update_hand_texture() -> void:
	if hand_sprite:
		hand_sprite.texture = (TEX_HAND_R if facing_right else TEX_HAND_L).get(reaction_mode, (TEX_HAND_R if facing_right else TEX_HAND_L)[""])

func _update_hud() -> void:
	if sweets_label: sweets_label.text = "SWEETS: %d / %d" % [sweets_caught, target_sweets]
	if hits_label:
		hits_label.text = "HITS: %d / %d" % [hazard_hits, max_hits]
		hits_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3) if hazard_hits > 0 else Color(0.9, 0.92, 0.96))

func _show_feedback(text: String, col: Color) -> void:
	if not feedback_label: return
	feedback_label.text = text
	feedback_label.add_theme_color_override("font_color", col)
	feedback_label.modulate.a = 1.0
	feedback_label.position.y = 120.0
	var tw: Tween = create_tween()
	tw.parallel().tween_property(feedback_label, "position:y", 98.0, 0.5)
	tw.parallel().tween_property(feedback_label, "modulate:a", 0.0, 0.5).set_delay(0.2)

func _clear_items() -> void:
	if items_container:
		for child in items_container.get_children(): child.queue_free()

func _end_round(completed: bool, tier: String, timed_out: bool = false, knockout: bool = false) -> void:
	if not is_active: return
	is_active = false
	if wario_timer:
		if timed_out: wario_timer.explode()
		else: wario_timer.stop_timer()
	if brother_sprite:
		brother_sprite.texture = TEX_BROTHER_SHOCKED if completed else TEX_BROTHER_SMILE
	var res: Dictionary = {"completed": completed, "tier": tier, "round": current_round, "timed_out": timed_out, "sweets": sweets_caught, "hits": hazard_hits}
	if knockout: res["knockout"] = true
	round_completed.emit(res)
