class_name HeartIcon
extends Control

@export var is_full: bool = true:
	set(val):
		is_full = val
		_update_texture()

@export var texture_full: Texture2D = preload("res://assets/ui/heart_full.png")
@export var texture_empty: Texture2D = preload("res://assets/ui/heart_empty.png")

@onready var texture_rect: TextureRect = $TextureRect

var is_animating: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(18, 16)
	_update_texture()

func _update_texture() -> void:
	if not is_inside_tree() or texture_rect == null: return
	texture_rect.texture = texture_full if is_full else texture_empty

func play_loss() -> void:
	is_animating = true
	pivot_offset = size / 2.0
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.08)
	tw.tween_property(self, "modulate", Color(1.5, 0.5, 0.5), 0.08)
	tw.tween_callback(func(): is_full = false)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)
	tw.tween_property(self, "modulate", Color.WHITE, 0.12)
	tw.tween_callback(func(): is_animating = false)

func reset_heart() -> void:
	is_full = true
	scale = Vector2.ONE
	modulate = Color.WHITE
	_update_texture()
