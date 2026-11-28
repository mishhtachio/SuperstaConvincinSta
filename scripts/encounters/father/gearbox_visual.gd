extends Control
class_name GearboxVisual

signal gear_reached(gear: String)

const POS_N: Vector2 = Vector2(258.0, 98.0)
const GEAR_POSITIONS: Dictionary = {
	"R": Vector2(220.0, 98.0), "1": Vector2(243.0, 98.0), "3": Vector2(272.0, 98.0), "5": Vector2(295.0, 98.0),
	"2": Vector2(243.0, 124.0), "4": Vector2(272.0, 124.0), "N": POS_N
}
var gear_positions: Dictionary = GEAR_POSITIONS
var current_gear: String = "N"
var move_tween: Tween = null
var shake_tween: Tween = null

@onready var knob_sprite: TextureRect = $KnobSprite
@onready var wrong_label: Label = $WrongLabel

func _ready() -> void:
	reset_stick()
	if wrong_label: wrong_label.visible = false

func is_top_gear(gear: String) -> bool: return gear in ["R", "1", "3", "5", "N"]
func is_bottom_gear(gear: String) -> bool: return gear in ["2", "4"]
func get_gear_position(gear: String) -> Vector2: return gear_positions.get(gear, POS_N)

func reset_stick() -> void:
	if move_tween and move_tween.is_valid(): move_tween.kill()
	if shake_tween and shake_tween.is_valid(): shake_tween.kill()
	current_gear = "N"
	if knob_sprite:
		knob_sprite.rotation_degrees = 0.0
		knob_sprite.position = POS_N
		knob_sprite.scale = Vector2.ONE
		knob_sprite.modulate = Color.WHITE
	if wrong_label: wrong_label.visible = false

func shift_to_gear(target_gear: String, on_done_callback: Callable = Callable()) -> void:
	if not gear_positions.has(target_gear): return
	if move_tween and move_tween.is_valid(): move_tween.kill()
	var target_pos: Vector2 = gear_positions[target_gear]
	var target_is_bottom: bool = is_bottom_gear(target_gear)
	move_tween = create_tween()
	if current_gear != target_gear:
		if is_bottom_gear(current_gear) != target_is_bottom:
			move_tween.tween_property(knob_sprite, "position:x", target_pos.x, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			move_tween.tween_callback(func():
				if knob_sprite:
					knob_sprite.rotation_degrees = 180.0 if target_is_bottom else 0.0
					knob_sprite.position.y = target_pos.y
			)
		else:
			move_tween.tween_property(knob_sprite, "position:x", target_pos.x, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	move_tween.tween_property(knob_sprite, "position", target_pos, 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move_tween.tween_callback(func():
		current_gear = target_gear
		if knob_sprite:
			var tw: Tween = create_tween()
			tw.tween_property(knob_sprite, "scale", Vector2(1.10, 1.10), 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(knob_sprite, "scale", Vector2.ONE, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		gear_reached.emit(target_gear)
		if on_done_callback.is_valid(): on_done_callback.call()
	)

func play_wrong_gear() -> void:
	if shake_tween and shake_tween.is_valid(): shake_tween.kill()
	if wrong_label:
		wrong_label.visible = true
		wrong_label.modulate.a = 1.0
	var ox: float = knob_sprite.position.x if knob_sprite else POS_N.x
	shake_tween = create_tween()
	if knob_sprite:
		shake_tween.parallel().tween_property(knob_sprite, "modulate", Color(2.0, 0.4, 0.4, 1.0), 0.05)
		for dx in [-6.0, 6.0, -4.0, 0.0]: shake_tween.tween_property(knob_sprite, "position:x", ox + dx, 0.03)
		shake_tween.parallel().tween_property(knob_sprite, "modulate", Color.WHITE, 0.15)
	if wrong_label:
		shake_tween.parallel().tween_property(wrong_label, "modulate:a", 0.0, 0.5).set_delay(0.2)
		shake_tween.tween_callback(func(): if wrong_label: wrong_label.visible = false)

func play_engine_start_effect() -> void:
	if not knob_sprite: return
	var tw: Tween = create_tween()
	for dy in [-4.0, 4.0, -2.0, 0.0]: tw.tween_property(knob_sprite, "position:y", POS_N.y + dy, 0.04)
