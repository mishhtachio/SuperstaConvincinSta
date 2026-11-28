extends Control
class_name EndingCutscene

const DIALOGUE_DATA: Array[Dictionary] = [
	{"speaker": "Bride", "text": "I... I honestly still can't even believe it. You actually DID IT!"},
	{"speaker": "You", "text": "Hey, I promised you I wouldn't give up, didn't I?"},
	{"speaker": "Bride", "text": "I know, but... you managed to convince my entire family in a single day!! How?!"},
	{"speaker": "You", "text": "To be completely honest, nobody warned me your family was a gauntlet of extreme minigames."},
	{"speaker": "Bride", "text": "Oops, I'm sorry about that.."},
	{"speaker": "Bride", "text": "But but, i did see everything from the wedding hall. You were playing like your life depended on it."},
	{"speaker": "You", "text": "It did! Because nothing was going to stop me from reaching you love."},
	{"speaker": "Bride", "text": "Aww, I never should have doubted you. You truly truly are my superstar."},
	{"speaker": "You", "text": "Hehehe. So... does this mean OUR wedding is officially on?"},
	{"speaker": "Bride", "text": "It isss definitely on. Now come on, superstar... say your stupid line."},
	{"speaker": "You", "text": "TAME IN MY PALA."}
]

@export var characters_per_second: float = 36.0
@export var fade_duration: float = 1.0
@export var voice_audio: AudioStream = preload("res://assets/audio/talking_voice.mp3")
@export var bride_voice_pitch: float = 1.15
@export var player_voice_pitch: float = 0.95
@export var voice_volume_db: float = 0.0

@onready var bride_texture: TextureRect = $Bride
@onready var player_texture: TextureRect = $Player
@onready var dialogue_box: Control = $DialogueBox
@onready var speaker_name_label: Label = $DialogueBox/VBoxContainer/SpeakerName
@onready var dialogue_text_label: RichTextLabel = $DialogueBox/VBoxContainer/DialogueText
@onready var continue_indicator: Label = $DialogueBox/VBoxContainer/ContinueIndicator
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var thanks_screen: Control = $ThanksScreen
@onready var thanks_texture: TextureRect = $ThanksScreen/ThanksTexture
@onready var return_prompt: Label = $ThanksScreen/ReturnPrompt

var current_index: int = -1
var is_typing: bool = false
var is_dialogue_active: bool = false
var visible_characters_accum: float = 0.0
var is_thanks_screen_active: bool = false
var is_transitioning: bool = false
var voice_player: AudioStreamPlayer

func _ready() -> void:
	voice_player = AudioStreamPlayer.new()
	voice_player.bus = "Master"
	voice_player.stream = voice_audio
	voice_player.volume_db = voice_volume_db
	if voice_audio is AudioStreamMP3: (voice_audio as AudioStreamMP3).loop = true
	add_child(voice_player)
	if fade_overlay:
		fade_overlay.visible = false
		fade_overlay.modulate.a = 0.0
	if thanks_screen:
		thanks_screen.visible = false
		thanks_screen.modulate.a = 0.0
	current_index = 0
	is_dialogue_active = true
	if dialogue_box: dialogue_box.visible = true
	_display_current_line()

func _exit_tree() -> void:
	if voice_player: voice_player.stop()

func _process(delta: float) -> void:
	if is_dialogue_active:
		if is_typing and dialogue_text_label:
			visible_characters_accum += characters_per_second * delta
			var target: int = int(visible_characters_accum)
			dialogue_text_label.visible_characters = target
			var total: int = dialogue_text_label.get_total_character_count()
			if total <= 0: total = dialogue_text_label.get_parsed_text().length()
			if target >= total: _finish_typing()
		elif continue_indicator and continue_indicator.visible:
			var blink: float = fmod(Time.get_ticks_msec() / 450.0, 2.0)
			continue_indicator.modulate.a = 1.0 if blink < 1.2 else 0.25
	elif is_thanks_screen_active and return_prompt:
		return_prompt.modulate.a = lerpf(0.4, 1.0, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 350.0))

func _input(event: InputEvent) -> void:
	if is_transitioning: return
	var adv: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]) or (event.is_action_pressed("ui_accept") and not event.is_echo())
	if not adv: return
	if is_thanks_screen_active:
		get_viewport().set_input_as_handled()
		_return_to_title()
	elif is_dialogue_active:
		get_viewport().set_input_as_handled()
		if is_typing: _finish_typing()
		else:
			current_index += 1
			if current_index < DIALOGUE_DATA.size(): _display_current_line()
			else: _on_dialogue_finished()

func _display_current_line() -> void:
	if current_index < 0 or current_index >= DIALOGUE_DATA.size(): return
	var entry: Dictionary = DIALOGUE_DATA[current_index]
	var speaker: String = entry.get("speaker", "")
	if speaker_name_label:
		speaker_name_label.text = speaker
		speaker_name_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.8) if speaker == "Bride" else Color(0.4, 0.85, 1.0))
	if dialogue_text_label:
		dialogue_text_label.text = entry.get("text", "")
		dialogue_text_label.visible_characters = 0
	visible_characters_accum = 0.0
	is_typing = true
	_set_voice(true, speaker)
	if continue_indicator: continue_indicator.visible = false
	var is_bride: bool = (speaker == "Bride")
	if bride_texture:
		bride_texture.visible = is_bride
		bride_texture.position.y = 0.0
	if player_texture:
		player_texture.visible = not is_bride
		player_texture.position.y = 0.0

func _set_voice(playing: bool, speaker: String = "") -> void:
	if not voice_player or not voice_audio: return
	if playing:
		voice_player.pitch_scale = bride_voice_pitch if speaker == "Bride" else player_voice_pitch
		if not voice_player.playing: voice_player.play()
		voice_player.stream_paused = false
	elif voice_player.playing:
		voice_player.stream_paused = true

func _finish_typing() -> void:
	is_typing = false
	_set_voice(false)
	if dialogue_text_label: dialogue_text_label.visible_characters = -1
	if continue_indicator:
		continue_indicator.visible = true
		continue_indicator.modulate.a = 1.0

func _on_dialogue_finished() -> void:
	is_dialogue_active = false
	_set_voice(false)
	if dialogue_box: dialogue_box.visible = false
	_start_thanks_transition()

func _start_thanks_transition() -> void:
	is_transitioning = true
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.modulate.a = 0.0
	var tw: Tween = create_tween()
	if fade_overlay: tw.tween_property(fade_overlay, "modulate:a", 1.0, fade_duration)
	tw.tween_interval(0.3)
	tw.tween_callback(func():
		if bride_texture: bride_texture.visible = false
		if player_texture: player_texture.visible = false
		if thanks_screen:
			thanks_screen.visible = true
			thanks_screen.modulate.a = 1.0
	)
	if fade_overlay: tw.tween_property(fade_overlay, "modulate:a", 0.0, 0.8)
	tw.tween_interval(0.2)
	tw.tween_callback(func():
		if fade_overlay: fade_overlay.visible = false
		is_transitioning = false
		is_thanks_screen_active = true
	)

func _return_to_title() -> void:
	is_transitioning = true
	is_thanks_screen_active = false
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.modulate.a = 0.0
	var tw: Tween = create_tween()
	if fade_overlay: tw.tween_property(fade_overlay, "modulate:a", 1.0, 0.5)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/main/TitleScreen.tscn"))
