class_name LaundryMinigame
extends Control

signal round_completed(performance: Dictionary)

const CLOTHING_SCENE: PackedScene = preload("res://scenes/encounters/mother/clothing_item.tscn")
const STACK_TEXTURES: Array[Texture2D] = [
	preload("res://assets/ui/mother/folded_stack_1.png"),
	preload("res://assets/ui/mother/folded_stack_2.png"),
	preload("res://assets/ui/mother/folded_stack_3.png")
]

const ROUND_CONFIG: Dictionary = {
	1: {"time": 8.0, "max_mistakes": 9},
	2: {"time": 16.0, "max_mistakes": 9},
	3: {"time": 19.0, "max_mistakes": 9}
}

const GRID_COLS: int = 4
const GRID_ROWS: int = 3
const MIN_SCROLL_INTERVAL: float = 0.04

@onready var title_label: Label = $HUD/HBox/TitleLabel
@onready var timer_label: Label = get_node_or_null("HUD/HBox/TimerLabel") as Label
@onready var queue_label: Label = $HUD/HBox/QueueLabel
@onready var folded_label: Label = $HUD/HBox/FoldedLabel
@onready var mistakes_label: Label = $HUD/HBox/MistakesLabel
@onready var bed_area: Panel = $BedArea
@onready var folded_stack: TextureRect = $BedArea/FoldedStack
@onready var clothes_container: Control = $BedArea/ClothesContainer
@onready var bottom_hint_label: Label = get_node_or_null("BedArea/BottomHintLabel") as Label
@onready var wario_timer: WarioTimer = get_node_or_null("WarioTimer") as WarioTimer

var current_round: int = 1
var clothing_pile: Array[Dictionary] = []
var active_items: Array[ClothingItem] = []
var hovered_item: ClothingItem = null
var items_folded: int = 0
var total_items: int = 0
var time_remaining: float = 7.0
var round_initial_time: float = 7.0
var mistakes: int = 0
var max_mistakes: int = 8
var total_scrolls_registered: int = 0
var is_active: bool = false
var is_round_finishing: bool = false
var last_scroll_time: float = 0.0

func start_round(round_num: int) -> void:
	current_round = round_num
	var cfg: Dictionary = ROUND_CONFIG.get(round_num, ROUND_CONFIG[1])
	round_initial_time = cfg["time"]
	time_remaining = round_initial_time
	max_mistakes = cfg["max_mistakes"]
	mistakes = 0
	total_scrolls_registered = 0
	items_folded = 0
	hovered_item = null
	is_active = true
	is_round_finishing = false
	clothing_pile = LaundryGenerator.generate_pile(current_round)
	total_items = clothing_pile.size()
	if folded_stack:
		folded_stack.visible = false
		folded_stack.scale = Vector2.ONE
	_spawn_scattered_clothes()
	_update_hud()
	if wario_timer: wario_timer.start_timer(round_initial_time)

func _spawn_scattered_clothes() -> void:
	for c in clothes_container.get_children(): c.queue_free()
	active_items.clear()
	var cells: Array[int] = []
	for i in range(GRID_COLS * GRID_ROWS): cells.append(i)
	cells.shuffle()
	for i in range(total_items):
		var item: ClothingItem = CLOTHING_SCENE.instantiate() as ClothingItem
		clothes_container.add_child(item)
		item.setup(clothing_pile[i])
		var col: int = cells[i] % GRID_COLS
		var row: int = cells[i] / GRID_COLS
		item.position = Vector2(
			clampf(100.0 + (float(col) / float(maxi(1, GRID_COLS - 1))) * 250.0 + randf_range(-10.0, 10.0), 92.0, 355.0),
			clampf(8.0 + (float(row) / float(maxi(1, GRID_ROWS - 1))) * 88.0 + randf_range(-6.0, 6.0), 6.0, 100.0)
		)
		item.rotation_degrees = randf_range(-3.0, 3.0)
		item.hover_changed.connect(_on_item_hover_changed)
		item.folded_completed.connect(_on_item_folded)
		item.overfolded.connect(func(_it): _register_mistake("WRINKLED! DO NOT OVER-FOLD!"))
		item.quirk_fault.connect(func(_it, reason): _register_mistake(reason.to_upper()))
		active_items.append(item)
		item.modulate.a = 0.0
		item.scale = Vector2(0.4, 0.4)
		var tw: Tween = create_tween().bind_node(item)
		tw.tween_interval(float(i) * 0.03)
		tw.tween_property(item, "modulate:a", 1.0, 0.12)
		tw.parallel().tween_property(item, "scale", Vector2.ONE, 0.12)

func _process(delta: float) -> void:
	if not is_active or is_round_finishing: return
	time_remaining = maxf(0.0, time_remaining - delta)
	if wario_timer: wario_timer.set_time_remaining(time_remaining)
	if time_remaining <= 0.0: _end_round(false, "timed_out")
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if not is_active or is_round_finishing: return
	if event is InputEventMouseMotion:
		_update_hover_from_mouse(get_global_mouse_position())
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var now: float = Time.get_ticks_msec() / 1000.0
		if now - last_scroll_time < MIN_SCROLL_INTERVAL: return
		last_scroll_time = now
		get_viewport().set_input_as_handled()
		var target: ClothingItem = _get_fold_target(get_global_mouse_position())
		if target and not target.is_folded:
			total_scrolls_registered += 1
			target.advance_fold(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		else:
			_pulse_hint_label("HOVER OVER A CLOTH TO FOLD IT!")

func _get_fold_target(mouse_pos: Vector2 = Vector2.ZERO) -> ClothingItem:
	if hovered_item and is_instance_valid(hovered_item) and not hovered_item.is_folded:
		if mouse_pos == Vector2.ZERO or hovered_item.get_global_rect().has_point(mouse_pos) or hovered_item.is_hovered:
			return hovered_item
	for item in active_items:
		if is_instance_valid(item) and not item.is_folded and (mouse_pos == Vector2.ZERO or item.get_global_rect().has_point(mouse_pos)):
			return item
	return null

func fold_hovered_or_first(direction: int = 1) -> bool:
	var target: ClothingItem = _get_fold_target()
	if target:
		total_scrolls_registered += 1
		return target.advance_fold(direction)
	return false

func _update_hover_from_mouse(mouse_pos: Vector2) -> void:
	var target: ClothingItem = null
	for item in active_items:
		if is_instance_valid(item) and not item.is_folded and item.get_global_rect().has_point(mouse_pos):
			target = item
			break
	if target != hovered_item:
		if hovered_item and is_instance_valid(hovered_item): hovered_item.set_hovered(false)
		hovered_item = target
		if hovered_item and is_instance_valid(hovered_item): hovered_item.set_hovered(true)

func _on_item_hover_changed(item: ClothingItem, is_hovered_state: bool) -> void:
	if is_hovered_state:
		if hovered_item and hovered_item != item and is_instance_valid(hovered_item): hovered_item.set_hovered(false)
		hovered_item = item
	elif hovered_item == item:
		hovered_item = null

func _register_mistake(msg: String) -> void:
	mistakes += 1
	_update_hud()
	if mistakes_label:
		var tw: Tween = create_tween()
		tw.tween_property(mistakes_label, "modulate", Color(2.2, 0.3, 0.3), 0.06)
		tw.tween_property(mistakes_label, "modulate", Color.WHITE, 0.16)
	_pulse_hint_label(msg)
	if mistakes >= max_mistakes: _end_round(false, "too_many_mistakes")

func _on_item_folded(item: ClothingItem) -> void:
	items_folded += 1
	_update_hud()
	if hovered_item == item: hovered_item = null
	var target_dest: Vector2 = (folded_stack.position - clothes_container.position + Vector2(10.0, 10.0)) if folded_stack else Vector2(460.0, 80.0)
	var tw: Tween = create_tween().bind_node(item)
	tw.tween_interval(0.12)
	tw.tween_property(item, "position", target_dest, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(item, "scale", Vector2(0.3, 0.3), 0.28)
	tw.parallel().tween_property(item, "modulate:a", 0.0, 0.28)
	tw.tween_callback(func():
		if is_instance_valid(item): item.visible = false
		if folded_stack and items_folded > 0:
			folded_stack.texture = STACK_TEXTURES[clampi(items_folded - 1, 0, STACK_TEXTURES.size() - 1)]
			folded_stack.visible = true
			folded_stack.scale = Vector2(1.18, 1.18)
			create_tween().bind_node(folded_stack).tween_property(folded_stack, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	if items_folded >= total_items: _end_round(true, "completed")

func _pulse_hint_label(msg: String) -> void:
	if bottom_hint_label:
		bottom_hint_label.text = "[ %s ]" % msg
		var tw: Tween = create_tween()
		tw.tween_property(bottom_hint_label, "modulate", Color(1.0, 0.6, 0.6), 0.05)
		tw.tween_property(bottom_hint_label, "modulate", Color.WHITE, 0.15)
		tw.tween_interval(0.7)
		tw.tween_callback(func():
			if bottom_hint_label: bottom_hint_label.text = "[HOVER OVER A CLOTH & SCROLL TO FOLD - WATCH QUIRKS!]"
		)

func _update_hud() -> void:
	if queue_label: queue_label.text = "CLOTHES LEFT: %d / %d" % [maxi(0, total_items - items_folded), total_items]
	if folded_label: folded_label.text = "FOLDED: %d" % items_folded
	if timer_label:
		timer_label.text = "TIME: %.2fs" % time_remaining
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35) if time_remaining <= 4.0 else Color(1.0, 0.88, 0.45))
	if mistakes_label:
		mistakes_label.text = "MISTAKES: %d / %d" % [mistakes, max_mistakes]
		mistakes_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35) if mistakes >= max_mistakes - 1 else Color(0.9, 0.95, 1.0))

func _end_round(completed: bool, reason: String) -> void:
	is_round_finishing = true
	is_active = false
	if wario_timer:
		if not completed and reason == "timed_out": wario_timer.explode()
		else: wario_timer.stop_timer()
	var tier: String = ("excellent" if mistakes == 0 else "average") if completed else "poor"
	await get_tree().create_timer(0.5 if completed else 0.4).timeout
	round_completed.emit({
		"round": current_round, "completed": completed, "tier": tier, "reason": reason,
		"timed_out": reason == "timed_out", "time_remaining": time_remaining,
		"time_taken": round_initial_time - time_remaining, "mistakes": mistakes,
		"items_folded": items_folded, "total_items": total_items, "total_scrolls": total_scrolls_registered
	})
