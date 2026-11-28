extends Control
class_name GearshiftMinigame

signal round_completed(performance: Dictionary)

enum Phase { MEMORIZE, SHIFT, FINISHED }

const FONT_RES: Font = preload("res://assets/fonts/kenney_pixel.ttf")

@export var round_configs: Dictionary = {
	1: {"length": 4, "memo_time": 3.0, "input_time": 5.5, "max_mistakes": 5},
	2: {"length": 6, "memo_time": 3.5, "input_time": 7.0, "max_mistakes": 6},
	3: {"length": 8, "memo_time": 4.0, "input_time": 8.5, "max_mistakes": 6}
}

var current_round: int = 1
var current_phase: Phase = Phase.FINISHED
var target_sequence: Array[String] = []
var current_step: int = 0
var mistakes: int = 0
var max_mistakes: int = 5
var memo_time_remaining: float = 0.0
var input_time_remaining: float = 0.0
var total_input_time: float = 5.5
var is_active: bool = false
var is_input_active: bool = false
var signal_emitted: bool = false

@onready var timer_label: Label = $HUD/HBox/TimerLabel
@onready var phase_label: Label = $HUD/HBox/PhaseLabel
@onready var mistakes_label: Label = $HUD/HBox/MistakesLabel
@onready var progress_label: Label = $HUD/HBox/ProgressLabel
@onready var prompt_banner: Label = $SequenceArea/PromptBanner
@onready var tiles_container: HBoxContainer = $SequenceArea/TilesContainer
@onready var gearbox: GearboxVisual = $GearboxVisual
@onready var status_message: Label = $StatusMessage
@onready var wario_timer: WarioTimer = get_node_or_null("WarioTimer") as WarioTimer

func _ready() -> void:
	if status_message: status_message.visible = false

func start_round(round_num: int) -> void:
	current_round = round_num
	signal_emitted = false
	var cfg: Dictionary = round_configs.get(round_num, round_configs[1])
	max_mistakes = cfg["max_mistakes"]
	memo_time_remaining = cfg["memo_time"]
	total_input_time = cfg["input_time"]
	input_time_remaining = total_input_time
	mistakes = 0
	current_step = 0
	is_active = true
	is_input_active = false
	current_phase = Phase.MEMORIZE
	target_sequence = _generate_sequence(round_num)
	if gearbox: gearbox.reset_stick()
	if status_message: status_message.visible = false
	if wario_timer:
		wario_timer.visible = false
		wario_timer.stop_timer()
	_update_hud()
	if prompt_banner: prompt_banner.text = "MEMORIZE THE GEARS! [%.1fs]" % memo_time_remaining
	for c in tiles_container.get_children(): c.queue_free()
	for g in target_sequence: tiles_container.add_child(_create_tile_node(g, true))

func _process(delta: float) -> void:
	if not is_active: return
	match current_phase:
		Phase.MEMORIZE:
			memo_time_remaining = maxf(0.0, memo_time_remaining - delta)
			if memo_time_remaining <= 0.0: _start_shift_phase()
			else:
				if prompt_banner: prompt_banner.text = "MEMORIZE THE GEARS! [%.1fs]" % memo_time_remaining
				if timer_label: timer_label.text = "MEMO: %.1fs" % memo_time_remaining
		Phase.SHIFT:
			input_time_remaining = maxf(0.0, input_time_remaining - delta)
			if wario_timer: wario_timer.set_time_remaining(input_time_remaining)
			if input_time_remaining <= 0.0:
				current_phase = Phase.FINISHED
				is_input_active = false
				if prompt_banner: prompt_banner.text = "TIME'S UP!"
				_end_round(false, true)
			elif timer_label:
				timer_label.text = "TIME: %.1fs" % input_time_remaining
				timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35) if input_time_remaining <= 4.0 else Color(1.0, 0.88, 0.45))

func _unhandled_input(event: InputEvent) -> void:
	if not is_active or not is_input_active or current_phase != Phase.SHIFT or not (event is InputEventKey): return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo: return
	var k: int = key.keycode
	var gear: String = str(k - KEY_0) if (k >= KEY_1 and k <= KEY_5) else (str(k - KEY_KP_1 + 1) if (k >= KEY_KP_1 and k <= KEY_KP_5) else ("R" if k == KEY_R else ""))
	if gear != "":
		get_viewport().set_input_as_handled()
		_process_player_gear(gear)

func _process_player_gear(gear: String) -> void:
	if current_step >= target_sequence.size(): return
	if gear == target_sequence[current_step]:
		_update_slot_completed(current_step, gear)
		current_step += 1
		_update_hud()
		if current_step >= target_sequence.size():
			current_phase = Phase.FINISHED
			is_input_active = false
			if gearbox: gearbox.shift_to_gear(gear, _handle_sequence_success)
			else: _handle_sequence_success()
		elif gearbox:
			gearbox.shift_to_gear(gear)
	else:
		mistakes += 1
		_update_hud()
		if gearbox: gearbox.play_wrong_gear()
		if status_message:
			status_message.text = "WRONG GEAR!"
			status_message.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
			status_message.visible = true
			status_message.modulate.a = 1.0
			var tw: Tween = create_tween()
			tw.tween_property(status_message, "modulate:a", 0.0, 0.5).set_delay(0.3)
			tw.tween_callback(func(): status_message.visible = false)
		if mistakes >= max_mistakes:
			current_phase = Phase.FINISHED
			is_input_active = false
			if prompt_banner: prompt_banner.text = "TOO MANY MISTAKES!"
			create_tween().tween_callback(func(): _end_round(false, false)).set_delay(0.4)

func _handle_sequence_success() -> void:
	current_phase = Phase.FINISHED
	is_input_active = false
	if prompt_banner: prompt_banner.text = "GEAR SEQUENCE COMPLETE!"
	if status_message:
		status_message.text = "ENGINE STARTED! VROOM!"
		status_message.add_theme_color_override("font_color", Color(0.4, 0.95, 0.45))
		status_message.modulate.a = 1.0
		status_message.visible = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(func():
		if gearbox: gearbox.shift_to_gear("N", func(): gearbox.play_engine_start_effect())
	)
	tw.tween_interval(0.9)
	tw.tween_callback(func(): _end_round(true, false))

func _end_round(completed: bool, timed_out: bool) -> void:
	if signal_emitted: return
	signal_emitted = true
	is_active = false
	is_input_active = false
	if wario_timer:
		if completed or not timed_out: wario_timer.stop_timer()
		else: wario_timer.explode()
	var tier: String = ("excellent" if mistakes == 0 else "average") if completed else "poor"
	round_completed.emit({
		"completed": completed, "tier": tier, "status": tier, "mistakes": mistakes,
		"max_mistakes": max_mistakes, "time_taken": total_input_time - input_time_remaining,
		"sequence": target_sequence, "round": current_round, "timed_out": timed_out
	})

func _start_shift_phase() -> void:
	current_phase = Phase.SHIFT
	is_input_active = true
	if wario_timer:
		wario_timer.visible = true
		wario_timer.start_timer(total_input_time)
	if prompt_banner: prompt_banner.text = "SHIFT THE GEARS IN ORDER!"
	if phase_label: phase_label.text = "PHASE: SHIFT"
	for c in tiles_container.get_children(): c.queue_free()
	for i in range(target_sequence.size()): tiles_container.add_child(_create_tile_node("?", false))
	_highlight_active_slot(0)

func _make_tile_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.corner_detail = 1
	sb.anti_aliasing = false
	sb.set_corner_radius_all(4)
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	return sb

func _create_tile_node(text_content: String, is_revealed: bool) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(26.0, 24.0)
	var bg: Color = Color(0.12, 0.14, 0.22, 0.95) if is_revealed else Color(0.08, 0.09, 0.12, 0.9)
	var border: Color = Color(0.95, 0.75, 0.3) if is_revealed else Color(0.35, 0.38, 0.48, 0.7)
	panel.add_theme_stylebox_override("panel", _make_tile_style(bg, border, 2 if is_revealed else 1))
	var lbl: Label = Label.new()
	lbl.text = text_content
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_font_override("font", FONT_RES)
	lbl.add_theme_color_override("font_color", (Color(1.0, 0.4, 0.4) if text_content == "R" else Color(1.0, 0.9, 0.45)) if is_revealed else Color(0.5, 0.55, 0.65, 0.8))
	panel.add_child(lbl)
	return panel

func _update_slot_completed(slot_idx: int, gear_char: String) -> void:
	if slot_idx >= tiles_container.get_child_count(): return
	var panel: PanelContainer = tiles_container.get_child(slot_idx) as PanelContainer
	if panel:
		panel.add_theme_stylebox_override("panel", _make_tile_style(Color(0.1, 0.25, 0.15, 0.95), Color(0.4, 0.95, 0.45), 2))
		var lbl: Label = panel.get_child(0) as Label
		if lbl:
			lbl.text = gear_char
			lbl.add_theme_color_override("font_color", Color(0.9, 1.0, 0.9))
	_highlight_active_slot(slot_idx + 1)

func _highlight_active_slot(slot_idx: int) -> void:
	if slot_idx < tiles_container.get_child_count():
		var panel: PanelContainer = tiles_container.get_child(slot_idx) as PanelContainer
		if panel: panel.add_theme_stylebox_override("panel", _make_tile_style(Color(0.18, 0.16, 0.1, 0.95), Color(1.0, 0.85, 0.35), 2))

func _update_hud() -> void:
	if timer_label: timer_label.text = ("MEMO: %.1fs" % memo_time_remaining) if current_phase == Phase.MEMORIZE else ("TIME: %.1fs" % input_time_remaining)
	if phase_label: phase_label.text = "PHASE: MEMORIZE" if current_phase == Phase.MEMORIZE else "PHASE: SHIFT"
	if mistakes_label: mistakes_label.text = "MISTAKES: %d/%d" % [mistakes, max_mistakes]
	if progress_label: progress_label.text = "%d/%d GEARS" % [current_step, target_sequence.size()]

func _generate_sequence(round_num: int) -> Array[String]:
	var length: int = 4 if round_num == 1 else (6 if round_num == 2 else 8)
	var pool: Array = ["1", "2", "3"] if round_num == 1 else ["1", "2", "3", "4", "5"]
	var max_r: int = 0 if round_num == 1 else (1 if round_num == 2 else 2)
	var r_count: int = 0
	var seq: Array[String] = []
	for i in range(length):
		var choice: String = ""
		if r_count < max_r and i >= 2 and randf() < (0.35 if round_num == 2 else 0.25):
			choice = "R"
			r_count += 1
		else:
			choice = pool[randi() % pool.size()]
			if i >= 2 and choice == seq[i - 1] and choice == seq[i - 2]:
				var alt: Array[String] = []
				for p in pool:
					if p != choice: alt.append(p)
				choice = alt[randi() % alt.size()]
		seq.append(choice)
	return seq
