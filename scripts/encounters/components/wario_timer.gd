extends Control
class_name WarioTimer

@export var timer_scale: float = 1.35
@export var max_wire_length: float = 305.0

@onready var visual_root: Control = get_node_or_null("VisualRoot") as Control
@onready var bomb_rect: TextureRect = $VisualRoot/BombRect if has_node("VisualRoot/BombRect") else get_node_or_null("BombRect") as TextureRect
@onready var wire_container: Control = $VisualRoot/WireContainer if has_node("VisualRoot/WireContainer") else get_node_or_null("WireContainer") as Control
@onready var wire_rect: TextureRect = $VisualRoot/WireContainer/WireRect if has_node("VisualRoot/WireContainer/WireRect") else get_node_or_null("WireContainer/WireRect") as TextureRect
@onready var flame_rect: TextureRect = $VisualRoot/FlameRect if has_node("VisualRoot/FlameRect") else get_node_or_null("FlameRect") as TextureRect
@onready var number_rect: TextureRect = $VisualRoot/NumberRect if has_node("VisualRoot/NumberRect") else get_node_or_null("NumberRect") as TextureRect
@onready var explosion_rect: TextureRect = $VisualRoot/ExplosionRect if has_node("VisualRoot/ExplosionRect") else get_node_or_null("ExplosionRect") as TextureRect

var total_time: float = 6.0
var time_remaining: float = 6.0
var is_active: bool = false
var last_second_shown: int = -1
var flicker_timer: float = 0.0

const NUM_TEXS: Array[Texture2D] = [preload("res://assets/ui/timer/num_1.png"), preload("res://assets/ui/timer/num_2.png"), preload("res://assets/ui/timer/num_3.png")]
const BOMB_TEXTURE: Texture2D = preload("res://assets/ui/timer/bomb.png")

func _ready() -> void: _apply_layout()

func _apply_layout() -> void:
	if not visual_root: return
	visual_root.scale = Vector2(timer_scale, timer_scale)
	var tw: float = (75.0 + max_wire_length) * timer_scale
	var cw: float = size.x if size.x > 0.0 else custom_minimum_size.x
	visual_root.position.x = maxf((cw - tw) * 0.5, 0.0)
	var ch: float = size.y if size.y > 0.0 else custom_minimum_size.y
	visual_root.position.y = maxf(ch - (46.0 * timer_scale), 0.0)

func start_timer(duration: float) -> void:
	total_time = maxf(duration, 0.1)
	time_remaining = total_time
	is_active = true
	last_second_shown = -1
	flicker_timer = 0.0
	_apply_layout()
	if explosion_rect: explosion_rect.visible = false
	if bomb_rect:
		bomb_rect.visible = true
		bomb_rect.texture = BOMB_TEXTURE
	if number_rect: number_rect.visible = false
	if wire_container:
		wire_container.visible = true
		wire_container.size.x = max_wire_length
	if wire_rect: wire_rect.size.x = max_wire_length
	if flame_rect:
		flame_rect.visible = true
		flame_rect.position = Vector2(50.0 + max_wire_length, 14.0)

func set_time_remaining(time_left: float) -> void:
	if not is_active: return
	time_remaining = maxf(time_left, 0.0)
	var cur_len: float = max_wire_length * clampf(time_remaining / total_time, 0.0, 1.0)
	if wire_container: wire_container.size.x = cur_len
	if flame_rect: flame_rect.position.x = 50.0 + cur_len
	var sec: int = int(ceil(time_remaining))
	if sec in [1, 2, 3] and time_remaining > 0.0:
		if sec != last_second_shown:
			last_second_shown = sec
			if number_rect and sec <= NUM_TEXS.size():
				number_rect.texture = NUM_TEXS[sec - 1]
				number_rect.visible = true
				number_rect.pivot_offset = Vector2(5.5, 8.0)
				number_rect.scale = Vector2(1.5, 1.5)
				create_tween().tween_property(number_rect, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif number_rect and number_rect.visible:
		number_rect.visible = false

func _process(delta: float) -> void:
	if not is_active: return
	flicker_timer += delta
	if flame_rect and flame_rect.visible:
		flame_rect.position.y = 14.0 + (sin(flicker_timer * 35.0) * 0.8)
		flame_rect.modulate.a = 0.9 + sin(flicker_timer * 40.0) * 0.1

func stop_timer() -> void:
	is_active = false
	if number_rect: number_rect.visible = false
	if flame_rect: flame_rect.visible = false

func explode() -> void:
	is_active = false
	for n in [wire_container, flame_rect, number_rect, bomb_rect]:
		if n: n.visible = false
	if explosion_rect:
		explosion_rect.visible = true
		explosion_rect.pivot_offset = Vector2(18.0, 16.0)
		explosion_rect.scale = Vector2(0.5, 0.5)
		var tw: Tween = create_tween()
		tw.tween_property(explosion_rect, "scale", Vector2(1.3, 1.3), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(explosion_rect, "scale", Vector2.ONE, 0.15)
