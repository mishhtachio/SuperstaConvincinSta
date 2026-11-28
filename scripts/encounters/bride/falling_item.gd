extends Area2D
class_name FallingItem

signal item_caught(item: FallingItem, is_positive: bool, item_type: int)
signal item_escaped(item: FallingItem, is_positive: bool)

enum Type { LADOO, PEDA, CHAPPAL, BAT }

const ITEM_DEFS: Dictionary = {
	Type.LADOO: {"tex": preload("res://assets/ui/brother/brother level ladoo.png"), "scale": Vector2(0.85, 0.85), "radius": 12.0},
	Type.PEDA: {"tex": preload("res://assets/ui/brother/brother level peda.png"), "scale": Vector2(0.85, 0.85), "radius": 14.0},
	Type.CHAPPAL: {"tex": preload("res://assets/ui/brother/brother level cheripp.png"), "scale": Vector2(0.9, 0.9), "radius": 16.0},
	Type.BAT: {"tex": preload("res://assets/ui/brother/brother level bat.png"), "scale": Vector2(0.85, 0.85), "radius": 16.0}
}

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var item_type: Type = Type.LADOO
var is_positive: bool = true
var fall_speed: float = 140.0
var horizontal_speed: float = 0.0
var angular_speed: float = 0.0
var is_collected: bool = false
var bottom_limit: float = 270.0

func setup(p_type: Type, p_speed: float, p_h_speed: float = 0.0, p_angular: float = 0.0) -> void:
	item_type = p_type
	fall_speed = p_speed
	horizontal_speed = p_h_speed
	angular_speed = p_angular
	is_positive = (item_type == Type.LADOO or item_type == Type.PEDA)
	_apply_visuals()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_apply_visuals()

func _apply_visuals() -> void:
	if not is_node_ready(): return
	var d: Dictionary = ITEM_DEFS.get(item_type, ITEM_DEFS[Type.LADOO])
	if sprite:
		sprite.texture = d["tex"]
		sprite.scale = d["scale"]
	if collision_shape and collision_shape.shape is CircleShape2D:
		(collision_shape.shape as CircleShape2D).radius = d["radius"]

func _process(delta: float) -> void:
	if is_collected: return
	position.y += fall_speed * delta
	position.x += horizontal_speed * delta
	rotation += angular_speed * delta
	if position.y > bottom_limit:
		is_collected = true
		item_escaped.emit(self, is_positive)
		queue_free()

func catch() -> void:
	if is_collected: return
	is_collected = true
	item_caught.emit(self, is_positive, item_type)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
