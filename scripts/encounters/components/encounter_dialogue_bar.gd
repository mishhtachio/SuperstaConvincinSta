extends Control
class_name EncounterDialogueBar

signal dialogue_finished
signal line_displayed(index: int, line_data: Dictionary)

@export var characters_per_second: float = 38.0
@export var bubble_texture: Texture2D = null
@export var dialogue_font_size: int = 14:
	set(val):
		dialogue_font_size = val
		_apply_font_size()

@onready var opponent_portrait: ColorRect = $OpponentSection/Portrait
@onready var opponent_texture: TextureRect = $OpponentSection/Portrait/TextureRect
@onready var opponent_initials: Label = $OpponentSection/Portrait/InitialsLabel
@onready var opponent_name_label: Label = $OpponentSection/NameLabel
@onready var opponent_bubble: Panel = $OpponentBubble
@onready var opponent_bubble_bg: TextureRect = $OpponentBubble/BackgroundTexture
@onready var opponent_text_label: RichTextLabel = $OpponentBubble/Margin/VBox/DialogueText
@onready var opponent_indicator: Label = $OpponentBubble/Margin/VBox/ContinueIndicator

@onready var player_portrait: ColorRect = $PlayerSection/Portrait
@onready var player_texture: TextureRect = $PlayerSection/Portrait/TextureRect
@onready var player_initials: Label = $PlayerSection/Portrait/InitialsLabel
@onready var player_name_label: Label = $PlayerSection/NameLabel
@onready var player_bubble: Panel = $PlayerBubble
@onready var player_bubble_bg: TextureRect = $PlayerBubble/BackgroundTexture
@onready var player_text_label: RichTextLabel = $PlayerBubble/Margin/VBox/DialogueText
@onready var player_indicator: Label = $PlayerBubble/Margin/VBox/ContinueIndicator

@onready var round_indicator_label: Label = $CenterHeader/VBox/RoundLabel
@onready var heart_container: HeartContainer = $CenterHeader/VBox/HeartContainer

var dialogue_lines: Array = []
var current_line_index: int = 0
var is_active: bool = false
var is_typing: bool = false
var visible_characters_accum: float = 0.0
var active_text_label: RichTextLabel = null
var active_indicator: Label = null
var opponent_speaker_name: String = "Broker"

var opponent_portraits: Dictionary = {}
var player_portraits: Dictionary = {}
var current_opponent_expr: String = "neutral"
var current_player_expr: String = "neutral"
var default_opp_color: Color = Color(0.85, 0.65, 0.25, 1)
var default_player_color: Color = Color(0.25, 0.65, 0.85, 1)
var portrait_bg_color: Color = Color(0, 0, 0, 0)

var active_speaking_texture: TextureRect = null
var speaking_pop_tween: Tween = null
var speaking_wobble_timer: float = 0.0

func _ready() -> void:
	if opponent_bubble: opponent_bubble.visible = false
	if player_bubble: player_bubble.visible = false
	set_round_indicator(1, 3)
	_apply_bubble_style()
	_apply_font_size()

func set_bubble_texture(tex: Texture2D) -> void:
	bubble_texture = tex
	_apply_bubble_style()

func _apply_font_size() -> void:
	for lbl in [opponent_text_label, player_text_label]:
		if lbl: lbl.add_theme_font_size_override("normal_font_size", dialogue_font_size)

func _apply_bubble_style() -> void:
	for b in [opponent_bubble, player_bubble]:
		if b: b.self_modulate = Color(1, 1, 1, 0)
	for lbl in [opponent_text_label, player_text_label]:
		if lbl: lbl.add_theme_color_override("default_color", Color(0.1, 0.11, 0.16, 1.0))
	for ind in [opponent_indicator, player_indicator]:
		if ind: ind.add_theme_color_override("font_color", Color(0.25, 0.28, 0.38, 1.0))
	if opponent_bubble_bg:
		opponent_bubble_bg.texture = bubble_texture
		opponent_bubble_bg.visible = (bubble_texture != null)
	if player_bubble_bg:
		player_bubble_bg.texture = bubble_texture
		player_bubble_bg.flip_h = true
		player_bubble_bg.visible = (bubble_texture != null)

func _process(delta: float) -> void:
	if not is_active: return
	if is_typing and active_text_label:
		visible_characters_accum += characters_per_second * delta
		var target_chars: int = int(visible_characters_accum)
		active_text_label.visible_characters = target_chars
		var total: int = active_text_label.get_total_character_count()
		if total <= 0: total = active_text_label.get_parsed_text().length()
		if target_chars >= total:
			_finish_typing()
		elif active_speaking_texture:
			speaking_wobble_timer += delta
			active_speaking_texture.position.y = sin(speaking_wobble_timer * 22.0) * 1.5
			if speaking_pop_tween == null or not speaking_pop_tween.is_running():
				active_speaking_texture.rotation = sin(speaking_wobble_timer * 15.0) * deg_to_rad(1.8)
	elif active_indicator and active_indicator.visible:
		var blink: float = fmod(Time.get_ticks_msec() / 450.0, 2.0)
		active_indicator.modulate.a = 1.0 if blink < 1.2 else 0.25

func _input(event: InputEvent) -> void:
	if not is_active: return
	var adv: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]) or (event.is_action_pressed("ui_accept") and not event.is_echo())
	if adv:
		get_viewport().set_input_as_handled()
		if is_typing:
			_finish_typing()
		else:
			current_line_index += 1
			if current_line_index < dialogue_lines.size(): _display_current_line()
			else:
				clear_bubbles()
				dialogue_finished.emit()

func setup_characters(opp_name: String, opp_initial: String = "BU", p_name: String = "Player", p_initial: String = "YOU") -> void:
	opponent_speaker_name = opp_name
	if opponent_name_label: opponent_name_label.text = opp_name
	if opponent_initials: opponent_initials.text = opp_initial
	if player_name_label: player_name_label.text = p_name
	if player_initials: player_initials.text = p_initial

func set_opponent_portraits(portraits: Dictionary, default_expr: String = "neutral") -> void:
	opponent_portraits = portraits
	set_opponent_expression(default_expr)

func set_player_portraits(portraits: Dictionary, default_expr: String = "neutral") -> void:
	player_portraits = portraits
	set_player_expression(default_expr)

func set_opponent_expression(expr_name: String) -> void: _set_expression(true, expr_name)
func set_player_expression(expr_name: String) -> void: _set_expression(false, expr_name)

func _set_expression(is_opp: bool, expr_name: String) -> void:
	if expr_name == "": return
	if is_opp: current_opponent_expr = expr_name
	else: current_player_expr = expr_name
	var tex: Texture2D = _resolve_portrait_texture(opponent_portraits if is_opp else player_portraits, expr_name)
	var t_node: TextureRect = opponent_texture if is_opp else player_texture
	var i_node: Label = opponent_initials if is_opp else player_initials
	var p_node: ColorRect = opponent_portrait if is_opp else player_portrait
	if t_node:
		t_node.texture = tex
		t_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if i_node: i_node.visible = (tex == null)
	if p_node: p_node.color = portrait_bg_color if tex != null else (default_opp_color if is_opp else default_player_color)

func _resolve_portrait_texture(portraits_dict: Dictionary, expr_name: String) -> Texture2D:
	if portraits_dict.is_empty(): return null
	var key: String = expr_name.to_lower().strip_edges()
	if portraits_dict.has(key): return portraits_dict[key]
	if key in ["sad", "angry"]:
		if portraits_dict.has("sad_angry"): return portraits_dict["sad_angry"]
		if portraits_dict.has("sad angry"): return portraits_dict["sad angry"]
	for fb in ["neutral", "default"]:
		if portraits_dict.has(fb): return portraits_dict[fb]
	return portraits_dict.values()[0] if portraits_dict.size() > 0 else null

func set_round_indicator(round_num: int, total_rounds: int = 3) -> void:
	if round_indicator_label: round_indicator_label.text = "ROUND %d / %d" % [round_num, total_rounds]

func set_hearts(count: int) -> void:
	if heart_container: heart_container.set_hearts(count)

func play_heart_lost(remaining_hearts: int) -> void:
	if heart_container: heart_container.play_heart_loss(remaining_hearts)

func reset_hearts() -> void:
	if heart_container: heart_container.reset_hearts()

func play_dialogue(lines: Array) -> void:
	dialogue_lines = lines
	current_line_index = 0
	is_active = true
	_display_current_line()

func clear_bubbles() -> void:
	is_active = false
	_stop_speaking_wobble()
	for tex in [opponent_texture, player_texture]:
		if tex:
			tex.position.y = 0.0
			tex.rotation = 0.0
			tex.scale = Vector2.ONE
	if opponent_bubble: opponent_bubble.visible = false
	if player_bubble: player_bubble.visible = false
	if opponent_portrait: opponent_portrait.modulate = Color.WHITE
	if player_portrait: player_portrait.modulate = Color.WHITE

func _display_current_line() -> void:
	if current_line_index < 0 or current_line_index >= dialogue_lines.size():
		clear_bubbles()
		dialogue_finished.emit()
		return
	var entry: Dictionary = dialogue_lines[current_line_index]
	var speaker: String = entry.get("speaker", "")
	var expr: String = entry.get("expression", "")
	var is_opp: bool = (speaker != "Player" and speaker != "You")

	if entry.has("opponent_name"):
		setup_characters(entry["opponent_name"], entry.get("opponent_initials", "OPP"), player_name_label.text if player_name_label else "You", player_initials.text if player_initials else "YOU")
	if entry.has("opponent_portraits"):
		set_opponent_portraits(entry["opponent_portraits"], expr if expr != "" else "neutral")
	if expr != "":
		if is_opp: set_opponent_expression(expr)
		else: set_player_expression(expr)
	if entry.has("opponent_expression"): set_opponent_expression(entry["opponent_expression"])
	if entry.has("player_expression"): set_player_expression(entry["player_expression"])

	opponent_bubble.visible = is_opp
	player_bubble.visible = not is_opp
	active_text_label = opponent_text_label if is_opp else player_text_label
	active_indicator = opponent_indicator if is_opp else player_indicator

	opponent_portrait.modulate = Color.WHITE if is_opp else Color(0.5, 0.5, 0.55, 0.8)
	player_portrait.modulate = Color(0.5, 0.5, 0.55, 0.8) if is_opp else Color.WHITE
	_start_speaking_wobble(opponent_texture if is_opp else player_texture)

	active_text_label.text = entry.get("text", "")
	active_text_label.visible_characters = 0
	visible_characters_accum = 0.0
	is_typing = true
	active_indicator.visible = false
	line_displayed.emit(current_line_index, entry)

func _finish_typing() -> void:
	is_typing = false
	_stop_speaking_wobble()
	if active_text_label: active_text_label.visible_characters = -1
	if active_indicator:
		active_indicator.visible = true
		active_indicator.modulate.a = 1.0

func _start_speaking_wobble(tex_node: TextureRect) -> void:
	_stop_speaking_wobble()
	active_speaking_texture = tex_node
	speaking_wobble_timer = 0.0
	if not active_speaking_texture: return
	active_speaking_texture.pivot_offset = active_speaking_texture.size / 2.0
	speaking_pop_tween = create_tween()
	var tilt_dir: float = -1.0 if (tex_node == opponent_texture) else 1.0
	speaking_pop_tween.tween_property(active_speaking_texture, "scale", Vector2(1.14, 1.14), 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	speaking_pop_tween.parallel().tween_property(active_speaking_texture, "rotation", deg_to_rad(3.5 * tilt_dir), 0.06)
	speaking_pop_tween.tween_property(active_speaking_texture, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	speaking_pop_tween.parallel().tween_property(active_speaking_texture, "rotation", 0.0, 0.08)

func _stop_speaking_wobble() -> void:
	if speaking_pop_tween and speaking_pop_tween.is_valid():
		speaking_pop_tween.kill()
		speaking_pop_tween = null
	if active_speaking_texture:
		active_speaking_texture.position.y = 0.0
		active_speaking_texture.rotation = 0.0
		active_speaking_texture.scale = Vector2.ONE
		active_speaking_texture = null
	speaking_wobble_timer = 0.0
