class_name HeartContainer
extends HBoxContainer

const HEART_SCENE: PackedScene = preload("res://scenes/encounters/components/heart_icon.tscn")

@export var max_hearts: int = 3
var current_hearts: int = 3
var heart_icons: Array[HeartIcon] = []

func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 4)
	_init_hearts()

func _init_hearts() -> void:
	for child in get_children():
		child.queue_free()
	heart_icons.clear()
	for i in range(max_hearts):
		var heart: HeartIcon = HEART_SCENE.instantiate() as HeartIcon
		add_child(heart)
		heart_icons.append(heart)
	set_hearts(max_hearts)

func set_hearts(count: int) -> void:
	current_hearts = clampi(count, 0, max_hearts)
	for i in range(heart_icons.size()):
		heart_icons[i].is_full = (i < current_hearts)

func play_heart_loss(remaining_hearts: int) -> void:
	var lost_index: int = clampi(remaining_hearts, 0, max_hearts - 1)
	current_hearts = clampi(remaining_hearts, 0, max_hearts)
	if lost_index < heart_icons.size():
		heart_icons[lost_index].play_loss()

func reset_hearts() -> void:
	current_hearts = max_hearts
	for heart in heart_icons:
		heart.reset_heart()
