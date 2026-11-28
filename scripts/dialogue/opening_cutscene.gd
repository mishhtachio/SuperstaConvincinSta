extends Control

const DIALOGUE_DATA: Array[Dictionary] = [
	{"speaker": "Bride", "text": "You know they're never going to agree, right?"},
	{"speaker": "You", "text": "I just need to talk to them. I swear I'll convince them."},
	{"speaker": "Bride", "text": "You said that about my mother and father. But nothing happened."},
	{"speaker": "You", "text": "No, this time it'll be different."},
	{"speaker": "Bride", "text": "Tomorrow is the wedding. Everyone has already made their decision."},
	{"speaker": "You", "text": "But what about what you want?"},
	{"speaker": "Bride", "text": "I wanted you to stand up for us. I wanted you to show them you could actually do this."},
	{"speaker": "Bride", "text": "But now I don't think you can."},
	{"speaker": "You", "text": "Just give me until tomorrow. I promise I'll do it."},
	{"speaker": "Bride", "text": "I can't keep waiting for you to prove yourself."},
	{"speaker": "Bride", "text": "I wish you could prove me wrong. I really do. But I'm sorry."},
	{"speaker": "Bride", "text": "Goodbye."}
]

@export var characters_per_second: float = 38.0
@export var fade_duration: float = 1.2
@export var card_fade_duration: float = 1.0
@export var voice_audio: AudioStream = preload("res://assets/audio/talking_voice.mp3")
@export var bride_voice_pitch: float = 1.15
@export var player_voice_pitch: float = 0.95
@export var voice_volume_db: float = 0.0

@onready var background: TextureRect = $Background
@onready var bride: TextureRect = $Bride
@onready var player: TextureRect = (get_node_or_null("Player") as TextureRect) if has_node("Player") else (get_node_or_null("You") as TextureRect)
@onready var dialogue_box: Control = $DialogueBox
@onready var speaker_name_label: Label = $DialogueBox/VBoxContainer/SpeakerName
@onready var dialogue_text_label: RichTextLabel = $DialogueBox/VBoxContainer/DialogueText
@onready var continue_indicator: Label = $DialogueBox/VBoxContainer/ContinueIndicator
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var wedding_day_card: Control = $WeddingDayCard

var current_index: int = -1
var is_typing: bool = false
var is_dialogue_active: bool = false
var visible_characters_accum: float = 0.0
var can_transition_to_map: bool = false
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
	if wedding_day_card:
		wedding_day_card.visible = false
		wedding_day_card.modulate.a = 0.0
	current_index = 0
	is_dialogue_active = true
	if dialogue_box: dialogue_box.visible = true
	_display_current_line()

func _exit_tree() -> void:
	if voice_player: voice_player.stop()

func _process(delta: float) -> void:
	if not is_dialogue_active: return
	if is_typing:
		visible_characters_accum += characters_per_second * delta
		var target: int = int(visible_characters_accum)
		dialogue_text_label.visible_characters = target
		var total: int = dialogue_text_label.get_total_character_count()
		if total <= 0: total = dialogue_text_label.get_parsed_text().length()
		if target >= total: _finish_typing()
	elif continue_indicator and continue_indicator.visible:
		var blink: float = fmod(Time.get_ticks_msec() / 450.0, 2.0)
		continue_indicator.modulate.a = 1.0 if blink < 1.2 else 0.25

func _input(event: InputEvent) -> void:
	var adv: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]) or (event.is_action_pressed("ui_accept") and not event.is_echo())
	if not adv: return
	if can_transition_to_map:
		get_viewport().set_input_as_handled()
		_transition_to_level_map()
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
	speaker_name_label.text = speaker
	speaker_name_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.8) if speaker == "Bride" else Color(0.4, 0.85, 1.0))
	dialogue_text_label.text = entry.get("text", "")
	dialogue_text_label.visible_characters = 0
	visible_characters_accum = 0.0
	is_typing = true
	_set_voice(true, speaker)
	if continue_indicator: continue_indicator.visible = false
	if bride: bride.visible = (speaker == "Bride")
	if player: player.visible = (speaker in ["You", "Player"])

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
	dialogue_text_label.visible_characters = -1
	if continue_indicator:
		continue_indicator.visible = true
		continue_indicator.modulate.a = 1.0

func _on_dialogue_finished() -> void:
	is_dialogue_active = false
	_set_voice(false)
	if dialogue_box: dialogue_box.visible = false
	_start_wedding_transition()

func _start_wedding_transition() -> void:
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.modulate.a = 0.0
	var tw: Tween = create_tween()
	if fade_overlay: tw.tween_property(fade_overlay, "modulate:a", 1.0, fade_duration)
	tw.tween_interval(0.3)
	tw.tween_callback(func():
		if bride: bride.visible = false
		if player: player.visible = false
		if wedding_day_card:
			wedding_day_card.visible = true
			wedding_day_card.modulate.a = 0.0
	)
	if wedding_day_card: tw.tween_property(wedding_day_card, "modulate:a", 1.0, card_fade_duration)
	tw.tween_interval(0.4)
	tw.tween_callback(func(): can_transition_to_map = true)

func _transition_to_level_map() -> void:
	can_transition_to_map = false
	var tw: Tween = create_tween()
	if wedding_day_card: tw.tween_property(wedding_day_card, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/main/level_map.tscn"))
