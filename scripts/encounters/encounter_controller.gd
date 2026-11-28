extends Control
class_name EncounterController

enum State { INTRO_DIALOGUE, INSTRUCTIONS, MINIGAME_PLAYING, POST_ROUND_DIALOGUE, METER_ANIMATING, FINAL_DIALOGUE, FAILURE_CHOICE, COMPLETED }

const DEFAULT_BUBBLE_TEXTURE: Texture2D = preload("res://assets/ui/speech_bubble.png")
const DEFAULT_PLAYER_PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/characters/player/player_outline_neutral.png"),
	"happy": preload("res://assets/characters/player/player_outline_happy.png"),
	"relieved": preload("res://assets/characters/player/player_outline_happy.png"),
	"shocked": preload("res://assets/characters/player/player_outline_shocked.png"),
	"confused": preload("res://assets/characters/player/player_outline_shocked.png"),
	"nervous": preload("res://assets/characters/player/player_outline_shocked.png"),
	"down": preload("res://assets/characters/player/main_guy_down.png"),
	"smirk": preload("res://assets/characters/player/player_outline_smirk.png"),
	"unhappy": preload("res://assets/characters/player/player_outline_unhappy.png"),
	"frustrated": preload("res://assets/characters/player/player_outline_unhappy.png"),
	"sad": preload("res://assets/characters/player/player_outline_unhappy.png"),
	"default": preload("res://assets/characters/player/player_outline_neutral.png")
}

@export_group("Opponent Settings")
@export var opponent_id: String = "broker"
@export var opponent_name: String = "Broker Uncle"
@export var opponent_initials: String = "BU"
@export var player_name: String = "You"
@export var player_initials: String = "YOU"
@export var custom_blew_it_title: String = ""

@export_group("Heart System")
@export var max_hearts: int = 3

@export_group("Scoring & Thresholds")
@export var convince_threshold: float = 70.0
@export var points_table: Dictionary = {"excellent": 35.0, "average": 30.0, "failed": -15.0}
@export var total_rounds: int = 3

@export_group("Minigame Scene")
@export var minigame_scene: PackedScene

@onready var dialogue_bar: EncounterDialogueBar = $TopDialogueBar
@onready var convince_meter: ConvinceMeter = $LeftConvinceMeter
@onready var minigame_container: Control = $CenterMinigameArea/MinigameContainer
@onready var instructions_panel: TextureRect = $InstructionsOverlay
@onready var instructions_title: Label = $InstructionsOverlay/VBox/TitleLabel
@onready var instructions_desc: Label = $InstructionsOverlay/VBox/DescLabel
@onready var instructions_controls: Label = $InstructionsOverlay/VBox/ControlsLabel
@onready var start_round_button: Button = $InstructionsOverlay/VBox/StartButton
@onready var failure_overlay: Control = $FailureChoiceOverlay
@onready var fail_title_label: Label = $FailureChoiceOverlay/VBox/TitleLabel
@onready var fail_status_label: Label = $FailureChoiceOverlay/VBox/StatusLabel
@onready var retry_button: Button = $FailureChoiceOverlay/VBox/HBox/RetryButton
@onready var return_map_button: Button = $FailureChoiceOverlay/VBox/HBox/ReturnMapButton

var current_state: State = State.INTRO_DIALOGUE
var current_round: int = 1
var current_hearts: int = 3
var last_round_completed: bool = true
var active_minigame_instance: Node = null
var current_round_tier: String = "poor"
var last_round_is_timeout: bool = false

var intro_dialogue_data: Array[Dictionary] = []
var post_round_dialogue_data: Dictionary = {}
var heart_loss_dialogue_data: Dictionary = {}
var retry_dialogue_data: Dictionary = {}
var success_dialogue_data: Array[Dictionary] = []
var failure_dialogue_data: Array[Dictionary] = []

func _ready() -> void:
	if instructions_panel: instructions_panel.visible = false
	if failure_overlay: failure_overlay.visible = false
	if start_round_button: start_round_button.pressed.connect(_on_start_round_pressed)
	if retry_button: retry_button.pressed.connect(_on_retry_pressed)
	if return_map_button: return_map_button.pressed.connect(_on_return_map_pressed)
	if dialogue_bar:
		dialogue_bar.dialogue_finished.connect(_on_dialogue_bar_finished)
		dialogue_bar.set_bubble_texture(DEFAULT_BUBBLE_TEXTURE)
		dialogue_bar.setup_characters(opponent_name, opponent_initials, player_name, player_initials)
		dialogue_bar.set_round_indicator(current_round, total_rounds)
		dialogue_bar.set_player_portraits(DEFAULT_PLAYER_PORTRAITS)
	if convince_meter:
		convince_meter.threshold_value = convince_threshold
		convince_meter.reset_meter()
	start_encounter()

func start_encounter() -> void:
	current_round = 1
	current_hearts = max_hearts
	last_round_completed = true
	if failure_overlay: failure_overlay.visible = false
	if instructions_panel: instructions_panel.visible = false
	if convince_meter: convince_meter.reset_meter()
	if dialogue_bar:
		dialogue_bar.set_round_indicator(current_round, total_rounds)
		dialogue_bar.reset_hearts()
		current_state = State.INTRO_DIALOGUE
		dialogue_bar.play_dialogue(intro_dialogue_data)

func _on_dialogue_bar_finished() -> void:
	match current_state:
		State.INTRO_DIALOGUE:
			current_state = State.INSTRUCTIONS
			if instructions_panel: instructions_panel.visible = true
		State.POST_ROUND_DIALOGUE:
			_apply_meter_update()
		State.FINAL_DIALOGUE:
			if convince_meter and convince_meter.is_threshold_met(): _complete_encounter_success()
			else: _show_failure_choice()

func _on_start_round_pressed() -> void:
	if instructions_panel: instructions_panel.visible = false
	if opponent_id != "bride" and has_node("/root/AudioManager"):
		AudioManager.play_default_music()
	_start_current_round()

func _start_current_round() -> void:
	current_state = State.MINIGAME_PLAYING
	if dialogue_bar:
		dialogue_bar.set_round_indicator(current_round, total_rounds)
		dialogue_bar.clear_bubbles()
		dialogue_bar.set_opponent_expression("neutral")
		dialogue_bar.set_player_expression("neutral")
	if active_minigame_instance and is_instance_valid(active_minigame_instance):
		active_minigame_instance.queue_free()
	if minigame_scene:
		active_minigame_instance = minigame_scene.instantiate()
		minigame_container.add_child(active_minigame_instance)
		if active_minigame_instance is Control:
			active_minigame_instance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if active_minigame_instance.has_signal("round_completed"):
			active_minigame_instance.connect("round_completed", _on_minigame_round_completed)
		if active_minigame_instance.has_method("start_round"):
			active_minigame_instance.start_round(current_round)

func _on_minigame_round_completed(performance: Dictionary) -> void:
	last_round_completed = performance.get("completed", false)
	current_round_tier = performance.get("tier", "poor")
	last_round_is_timeout = performance.get("timed_out", false) or performance.get("reason", "") == "timed_out"
	current_state = State.POST_ROUND_DIALOGUE
	if last_round_completed:
		var rd: Dictionary = post_round_dialogue_data.get(current_round, {})
		var lines: Array[Dictionary] = _to_lines(rd.get(current_round_tier, []))
		if lines.is_empty():
			lines = _to_lines([
				{"speaker": opponent_name, "text": "Hmph, let's see how you handle the next one.", "expression": "neutral"},
				{"speaker": player_name, "text": "I'm ready for whatever you've got.", "expression": "neutral"}
			])
		dialogue_bar.play_dialogue(lines)
	elif last_round_is_timeout:
		current_hearts = maxi(0, current_hearts - 1)
		dialogue_bar.play_heart_lost(current_hearts)
		dialogue_bar.play_dialogue(_get_heart_loss_lines())
	else:
		var raw = retry_dialogue_data.get(current_round, retry_dialogue_data.get(str(current_round), []))
		var lines: Array[Dictionary] = _to_lines(raw)
		if lines.is_empty():
			lines = _to_lines([
				{"speaker": opponent_name, "text": "Careful! You messed up that time. Pay attention and try that again.", "expression": "unhappy"},
				{"speaker": player_name, "text": "Sorry! Let me try that again.", "expression": "nervous"}
			])
		dialogue_bar.play_dialogue(lines)

func _to_lines(raw: Variant) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	if raw is Array:
		for item in raw:
			if item is Dictionary: res.append(item)
	return res

func _get_heart_loss_lines() -> Array[Dictionary]:
	var raw = heart_loss_dialogue_data.get(current_hearts, heart_loss_dialogue_data.get(str(current_hearts), heart_loss_dialogue_data.get(max_hearts - current_hearts, [])))
	var lines: Array[Dictionary] = _to_lines(raw)
	if not lines.is_empty(): return lines
	return _to_lines([
		{"speaker": opponent_name, "text": "That's enough. You failed completely.", "expression": "unhappy"},
		{"speaker": player_name, "text": "Wait! Just one more chance...", "expression": "shocked"}
	] if current_hearts == 0 else [
		{"speaker": opponent_name, "text": "You couldn't even manage that?!", "expression": "unhappy"},
		{"speaker": player_name, "text": "I'll do better on the next round!", "expression": "unhappy"}
	])

func _apply_meter_update() -> void:
	current_state = State.METER_ANIMATING
	var points: float = points_table.get(current_round_tier, 20.0) if last_round_completed else (0.0 if not last_round_is_timeout else points_table.get("failed", -15.0))
	if convince_meter:
		if not convince_meter.animation_finished.is_connected(_on_meter_animation_finished):
			convince_meter.animation_finished.connect(_on_meter_animation_finished, CONNECT_ONE_SHOT)
		convince_meter.add_points(points, 1.0)
	else:
		_on_meter_animation_finished()

func _on_meter_animation_finished() -> void:
	if current_hearts <= 0:
		if has_node("/root/AudioManager"): AudioManager.stop_music(0.4)
		current_state = State.FAILURE_CHOICE
		if failure_overlay:
			failure_overlay.visible = true
			fail_title_label.text = custom_blew_it_title if custom_blew_it_title != "" else "YOU BLEW IT!"
			fail_status_label.text = "You lost all 3 hearts! %s walked away." % opponent_name
		return
	if not last_round_completed:
		_start_current_round()
		return
	if current_round < total_rounds:
		current_round += 1
		dialogue_bar.set_round_indicator(current_round, total_rounds)
		_start_current_round()
	else:
		if has_node("/root/AudioManager"): AudioManager.stop_music(0.4)
		current_state = State.FINAL_DIALOGUE
		var met: bool = convince_meter.is_threshold_met() if convince_meter else false
		dialogue_bar.play_dialogue(success_dialogue_data if met else failure_dialogue_data)

func _complete_encounter_success() -> void:
	if has_node("/root/AudioManager"): AudioManager.stop_music(0.3)
	current_state = State.COMPLETED
	GameManager.complete_current_encounter(opponent_id)

func _show_failure_choice() -> void:
	if has_node("/root/AudioManager"): AudioManager.stop_music(0.3)
	current_state = State.FAILURE_CHOICE
	if failure_overlay:
		failure_overlay.visible = true
		fail_title_label.text = "NOT CONVINCED"
		var val: int = int(convince_meter.current_value) if convince_meter else 0
		fail_status_label.text = "You reached %d%% convince progress (Required: %d%%)." % [val, int(convince_threshold)]

func _on_retry_pressed() -> void:
	if failure_overlay: failure_overlay.visible = false
	start_encounter()

func _on_return_map_pressed() -> void:
	if has_node("/root/AudioManager"): AudioManager.stop_music(0.3)
	GameManager.cancel_current_encounter()

func _exit_tree() -> void:
	if has_node("/root/AudioManager"): AudioManager.stop_music(0.2)
