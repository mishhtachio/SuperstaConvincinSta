extends Control
class_name MarriagePopup

signal closed(popup: MarriagePopup)
signal fake_clicked(popup: MarriagePopup)

@export var profile_name: String = "Candidate"
@export var bio: String = "Good family background."
@export var has_fake_button: bool = false
@export var is_moving: bool = false
@export var move_speed: float = 25.0

@onready var title_label: Label = $TitleLabel
@onready var real_close_button: TextureButton = $RealCloseButton
@onready var portrait_texture: TextureRect = $PortraitArea/PortraitTexture
@onready var initials_label: Label = $PortraitArea/InitialsLabel
@onready var name_label: Label = $InfoVBox/NameLabel
@onready var bio_label: Label = $InfoVBox/BioLabel
@onready var fake_button: Button = $FakeCloseButton

var move_direction: Vector2 = Vector2.ZERO
var move_bounds_min: Vector2 = Vector2(8, 30)
var move_bounds_max: Vector2 = Vector2(384, 126)

func _ready() -> void:
	if title_label: title_label.text = "BIODATA"
	if name_label: name_label.text = profile_name
	if bio_label: bio_label.text = bio
	if initials_label:
		var init_str: String = ""
		for w in profile_name.split(" "):
			if w.length() > 0: init_str += w[0]
		initials_label.text = init_str.substr(0, 2).to_upper()
	if real_close_button:
		real_close_button.pressed.connect(func():
			real_close_button.disabled = true
			closed.emit(self)
			var tw: Tween = create_tween()
			tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.1)
			tw.finished.connect(queue_free)
		)
	if fake_button:
		fake_button.visible = has_fake_button
		if has_fake_button:
			fake_button.pressed.connect(func():
				fake_clicked.emit(self)
				var ox: float = position.x
				var tw: Tween = create_tween()
				for dx in [-6.0, 6.0, -4.0, 4.0, 0.0]: tw.tween_property(self, "position:x", ox + dx, 0.04)
			)
	if is_moving:
		var a: float = randf() * TAU
		move_direction = Vector2(cos(a), sin(a)).normalized()
	scale = Vector2(0.3, 0.3)
	pivot_offset = size / 2.0
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	if not is_moving: return
	position += move_direction * move_speed * delta
	if position.x <= move_bounds_min.x or position.x >= move_bounds_max.x:
		position.x = clampf(position.x, move_bounds_min.x, move_bounds_max.x)
		move_direction.x *= -1
	if position.y <= move_bounds_min.y or position.y >= move_bounds_max.y:
		position.y = clampf(position.y, move_bounds_min.y, move_bounds_max.y)
		move_direction.y *= -1
