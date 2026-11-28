extends Control
class_name ConvinceMeter

signal animation_finished

@export var max_value: float = 100.0
@export var threshold_value: float = 70.0

@onready var tiles_container: Control = $TilesContainer
@onready var percent_label: Label = get_node_or_null("PercentLabel")
@onready var progress_bar: ProgressBar = get_node_or_null("ProgressBar")

var current_value: float = 0.0
var active_tween: Tween = null
var tiles: Array[TextureRect] = []

func _ready() -> void:
	tiles.clear()
	if tiles_container:
		for child in tiles_container.get_children():
			if child is TextureRect: tiles.append(child)
	_update_display(current_value)

func set_value_instant(val: float) -> void:
	if active_tween and active_tween.is_valid(): active_tween.kill()
	current_value = clampf(val, 0.0, max_value)
	_update_display(current_value)

func animate_to_value(target_val: float, duration: float = 1.0) -> void:
	if active_tween and active_tween.is_valid(): active_tween.kill()
	var start_val: float = current_value
	target_val = clampf(target_val, 0.0, max_value)
	current_value = target_val
	active_tween = create_tween()
	active_tween.tween_method(func(v: float): _update_display(v), start_val, target_val, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	active_tween.finished.connect(func():
		_update_display(current_value)
		animation_finished.emit()
	)

func add_points(points: float, duration: float = 1.0) -> void: animate_to_value(current_value + points, duration)
func reset_meter() -> void: set_value_instant(0.0)
func is_threshold_met() -> bool: return current_value >= threshold_value

func _update_display(val: float) -> void:
	var total_tiles: int = tiles.size()
	var filled_count: int = clampi(int(round((val / max_value) * float(total_tiles))), 0, total_tiles)
	for i in range(total_tiles):
		var tile: TextureRect = tiles[i]
		if tile:
			var should_be: bool = (i < filled_count)
			if should_be and not tile.visible:
				tile.visible = true
				tile.pivot_offset = tile.size * 0.5
				var t: Tween = create_tween()
				t.tween_property(tile, "scale", Vector2(1.2, 1.2), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t.tween_property(tile, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			elif not should_be:
				tile.visible = false
	if percent_label: percent_label.text = "%d%%" % int(val)
	if progress_bar: progress_bar.value = val
