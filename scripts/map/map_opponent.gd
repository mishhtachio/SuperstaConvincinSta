extends Area2D
class_name MapOpponent

signal clicked(opponent: MapOpponent)
signal hovered(opponent: MapOpponent)
signal unhovered(opponent: MapOpponent)

@export var opponent_id: String = "broker"
@export var display_name: String = "Broker Uncle"
@export var placeholder_color: Color = Color(0.9, 0.72, 0.25)
@export var convinced_texture: Texture2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var is_unlocked: bool = false
var is_convinced: bool = false
var is_hovered: bool = false
var base_scale: Vector2 = Vector2.ONE
var base_sprite_scale: Vector2 = Vector2.ONE
var base_sprite_pos: Vector2 = Vector2.ZERO
var hover_tween: Tween = null
var default_texture: Texture2D = null
var default_sprite_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	base_scale = scale
	if sprite:
		base_sprite_scale = sprite.scale
		base_sprite_pos = sprite.position
		default_texture = sprite.texture
		default_sprite_offset = sprite.offset
	mouse_entered.connect(func():
		is_hovered = true
		hovered.emit(self)
		if is_unlocked: _animate_hover(true)
	)
	mouse_exited.connect(func():
		is_hovered = false
		unhovered.emit(self)
		_animate_hover(false)
	)
	input_event.connect(_on_input_event)
	update_state()

func update_state() -> void:
	if not is_node_ready(): return
	is_unlocked = GameManager.is_opponent_unlocked(opponent_id)
	is_convinced = GameManager.is_opponent_convinced(opponent_id)
	if sprite:
		if is_convinced:
			if convinced_texture:
				sprite.texture = convinced_texture
				sprite.offset = Vector2(0, -16)
			sprite.modulate = Color.WHITE
		elif is_unlocked:
			if default_texture:
				sprite.texture = default_texture
				sprite.offset = default_sprite_offset
			sprite.modulate = Color.WHITE
		else:
			if default_texture:
				sprite.texture = default_texture
				sprite.offset = default_sprite_offset
			sprite.modulate = Color(0.35, 0.35, 0.42, 0.75)
	queue_redraw()

func _draw() -> void:
	if sprite == null or sprite.texture == null:
		var col: Color = Color(0.3, 0.8, 0.35) if is_convinced else (placeholder_color if is_unlocked else Color(0.3, 0.32, 0.38))
		draw_circle(Vector2.ZERO, 20.0, col)
		draw_arc(Vector2.ZERO, 20.0, 0, TAU, 32, Color.WHITE if is_unlocked else Color(0.2, 0.2, 0.2), 2.0)
		if is_convinced:
			draw_line(Vector2(-8, 0), Vector2(-2, 7), Color.WHITE, 3.0)
			draw_line(Vector2(-2, 7), Vector2(9, -7), Color.WHITE, 3.0)
		elif not is_unlocked:
			draw_circle(Vector2.ZERO, 5.0, Color(0.15, 0.15, 0.18))

func _animate_hover(is_entering: bool) -> void:
	if hover_tween and hover_tween.is_valid(): hover_tween.kill()
	hover_tween = create_tween().set_parallel(true)
	if sprite and sprite.texture:
		var s: Vector2 = base_sprite_scale * 1.15 if is_entering else base_sprite_scale
		var y: float = base_sprite_pos.y - 5.0 if is_entering else base_sprite_pos.y
		hover_tween.tween_property(sprite, "scale", s, 0.12 if is_entering else 0.1).set_trans(Tween.TRANS_BACK if is_entering else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hover_tween.tween_property(sprite, "position:y", y, 0.12 if is_entering else 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		hover_tween.tween_property(self, "scale", base_scale * (1.15 if is_entering else 1.0), 0.1)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit(self)
		if is_unlocked and not is_convinced:
			GameManager.start_encounter(opponent_id)
		elif not is_convinced:
			var target = sprite if (sprite and sprite.texture) else self
			var ox: float = target.position.x
			var tw: Tween = create_tween()
			tw.tween_property(target, "position:x", ox - 3.0, 0.04)
			tw.tween_property(target, "position:x", ox + 3.0, 0.04)
			tw.tween_property(target, "position:x", ox - 2.0, 0.04)
			tw.tween_property(target, "position:x", ox, 0.04)
