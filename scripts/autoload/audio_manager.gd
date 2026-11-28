extends Node

const DEFAULT_BGM: AudioStream = preload("res://assets/audio/defualt_game_audio.wav")
const LADOO_BGM: AudioStream = preload("res://assets/audio/ladoo level audio.wav")
const INBETWEEN_BGM: AudioStream = preload("res://assets/audio/inbetween_audio.wav")
const TITLE_BGM: AudioStream = preload("res://assets/audio/title screen audio.wav")

var music_player: AudioStreamPlayer
var current_track: AudioStream = null
var current_tween: Tween = null
var base_volume_db: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Master"
	music_player.volume_db = base_volume_db
	music_player.finished.connect(func(): if current_track and music_player: music_player.play())
	add_child(music_player)
	for b in [DEFAULT_BGM, LADOO_BGM, INBETWEEN_BGM, TITLE_BGM]: _ensure_looping(b)

func _ensure_looping(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))

func play_default_music(fade: float = 0.4) -> void: play_track(DEFAULT_BGM, fade)
func play_ladoo_music(fade: float = 0.3) -> void: play_track(LADOO_BGM, fade)
func play_inbetween_music(fade: float = 0.4) -> void: play_track(INBETWEEN_BGM, fade)
func play_title_music(fade: float = 0.4) -> void: play_track(TITLE_BGM, fade)

func play_track(stream: AudioStream, fade_duration: float = 0.4) -> void:
	if not stream or not music_player or (current_track == stream and music_player.playing): return
	_ensure_looping(stream)
	current_track = stream
	if fade_duration <= 0.0 or not music_player.playing:
		music_player.stop()
		music_player.stream = stream
		music_player.volume_db = base_volume_db
		music_player.play()
		return
	if current_tween and current_tween.is_valid(): current_tween.kill()
	current_tween = create_tween()
	current_tween.tween_property(music_player, "volume_db", -40.0, fade_duration * 0.5)
	current_tween.tween_callback(func():
		music_player.stream = stream
		music_player.play()
	)
	current_tween.tween_property(music_player, "volume_db", base_volume_db, fade_duration * 0.5)

func stop_music(fade_duration: float = 0.5) -> void:
	if not music_player or not music_player.playing: return
	current_track = null
	if fade_duration <= 0.0:
		music_player.stop()
		return
	if current_tween and current_tween.is_valid(): current_tween.kill()
	current_tween = create_tween()
	current_tween.tween_property(music_player, "volume_db", -40.0, fade_duration)
	current_tween.tween_callback(music_player.stop)

func set_volume(volume_db: float) -> void:
	base_volume_db = volume_db
	if music_player: music_player.volume_db = volume_db
