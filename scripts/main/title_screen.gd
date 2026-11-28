extends Control

var current_selection: int = 0
var pointer_target_positions: Array[Vector2] = [Vector2(292.0, 235.0), Vector2(386.0, 235.0), Vector2(529.0, 235.0)]
var pointer_tween: Tween = null

@onready var play_button: TextureButton = $MenuContainer/Play
@onready var credits_button: TextureButton = $MenuContainer/Credits
@onready var exit_button: TextureButton = $MenuContainer/Exit
@onready var pointer: Sprite2D = $Pointer
@onready var credits_panel: Panel = $CreditsPanel

@export var play_normal: Texture2D = preload("res://assets/ui/play.png")
@export var play_selected: Texture2D = preload("res://assets/ui/play_selected.png")
@export var credits_normal: Texture2D = preload("res://assets/ui/credits.png")
@export var credits_selected: Texture2D = preload("res://assets/ui/credits_selected.png")
@export var exit_normal: Texture2D = preload("res://assets/ui/exit.png")
@export var exit_selected: Texture2D = preload("res://assets/ui/exit_selected.png")

var buttons: Array[TextureButton] = []
var normal_textures: Array[Texture2D] = []
var selected_textures: Array[Texture2D] = []

func _ready() -> void:
	if has_node("/root/AudioManager"): AudioManager.play_title_music()
	buttons = [play_button, credits_button, exit_button]
	normal_textures = [play_normal, credits_normal, exit_normal]
	selected_textures = [play_selected, credits_selected, exit_selected]
	pointer_target_positions = [
		play_button.position + Vector2(5.0, 12.0) if play_button else Vector2(292.0, 235.0),
		credits_button.position + Vector2(2.0, 12.0) if credits_button else Vector2(386.0, 235.0),
		exit_button.position + Vector2(11.0, 13.0) if exit_button else Vector2(529.0, 235.0)
	]
	for i in range(buttons.size()):
		var idx: int = i
		if buttons[i]: buttons[i].mouse_entered.connect(func(): set_selection(idx))
	if play_button: play_button.pressed.connect(_on_play_pressed)
	if credits_button: credits_button.pressed.connect(_on_credits_pressed)
	if exit_button: exit_button.pressed.connect(_on_exit_pressed)
	if credits_panel: credits_panel.visible = false
	set_selection(0)

func _exit_tree() -> void:
	if has_node("/root/AudioManager"): AudioManager.stop_music(0.4)

func _process(_delta: float) -> void:
	if pointer: pointer.offset.x = sin(Time.get_ticks_msec() / 180.0) * 3.0

func _unhandled_input(event: InputEvent) -> void:
	if credits_panel and credits_panel.visible:
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			credits_panel.visible = false
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	match event.keycode:
		KEY_LEFT, KEY_A, KEY_UP, KEY_W:
			get_viewport().set_input_as_handled()
			set_selection((current_selection - 1 + buttons.size()) % buttons.size())
		KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			get_viewport().set_input_as_handled()
			set_selection((current_selection + 1) % buttons.size())
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			get_viewport().set_input_as_handled()
			_activate_current_selection()

func set_selection(idx: int) -> void:
	current_selection = clampi(idx, 0, buttons.size() - 1)
	for i in range(buttons.size()):
		if buttons[i]:
			buttons[i].texture_normal = selected_textures[i] if i == current_selection else normal_textures[i]
			buttons[i].modulate = Color(1.15, 1.15, 1.15, 1.0) if i == current_selection else Color(0.85, 0.88, 0.95, 0.85)
	if pointer and current_selection < pointer_target_positions.size():
		if pointer_tween and pointer_tween.is_valid(): pointer_tween.kill()
		pointer_tween = create_tween()
		pointer_tween.tween_property(pointer, "position", pointer_target_positions[current_selection], 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _activate_current_selection() -> void:
	match current_selection:
		0: _on_play_pressed()
		1: _on_credits_pressed()
		2: _on_exit_pressed()

func _on_play_pressed() -> void: get_tree().change_scene_to_file("res://scenes/story/opening_cutscene.tscn")
func _on_play_button_pressed() -> void: _on_play_pressed()
func _on_credits_pressed() -> void: if credits_panel: credits_panel.visible = not credits_panel.visible
func _on_credits_button_pressed() -> void: _on_credits_pressed()
func _on_exit_pressed() -> void: get_tree().quit()
func _on_exit_button_pressed() -> void: _on_exit_pressed()
