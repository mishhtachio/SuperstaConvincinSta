extends Control
class_name BrokerMinigame

signal round_completed(performance: Dictionary)

const POPUP_SCENE: PackedScene = preload("res://scenes/encounters/broker/marriage_popup.tscn")
const PROFILES_POOL: Array[Dictionary] = [
	{"name": "Simran Kaur", "bio": "Software Engineer at Google. Makes round rotis."},
	{"name": "Ananya Sharma", "bio": "MBA from IIM. Family owns 5 sweet shops."},
	{"name": "Priya Verma", "bio": "Dentist. Very traditional, respects elders, 5'6\"."},
	{"name": "Neha Patel", "bio": "Fashion Designer. Kundli perfectly matches yours!"},
	{"name": "Pooja Gupta", "bio": "Architect. Father is senior government officer."},
	{"name": "Divya Singh", "bio": "Chartered Accountant. Will manage all your taxes."},
	{"name": "Ritu Sen", "bio": "Civil Services aspirant. Very disciplined family."},
	{"name": "Meera Joshi", "bio": "Classical Singer. Won state championship in 2022."},
	{"name": "Tanvi Rao", "bio": "HR Manager. Expert at resolving family disputes."},
	{"name": "Shreya Mukherjee", "bio": "Professor of English. Strict no-nonsense attitude."},
	{"name": "Kavya Reddy", "bio": "Doctor (Pediatrician). Vegetarian, teetotaler."},
	{"name": "Aditi Roy", "bio": "Graphic Designer. Manglik, but solved by puja."},
	{"name": "Riya Kapoor", "bio": "Bank Manager. Guaranteed home loan approval."},
	{"name": "Sneha Nair", "bio": "Chef & Food Blogger. 100k followers on Instagram."},
	{"name": "Ishita Mehta", "bio": "Commercial Pilot. Rarely at home, very independent."}
]

const ROUND_CONFIG: Dictionary = {
	1: {"profiles": 5, "time": 6.0, "moving": false, "fake_buttons": false},
	2: {"profiles": 8, "time": 7.5, "moving": false, "fake_buttons": false},
	3: {"profiles": 10, "time": 9.3, "moving": true, "fake_buttons": true}
}

@onready var popup_container: Control = $PopupContainer
@onready var timer_label: Label = get_node_or_null("HUD/HBox/TimerLabel") as Label
@onready var progress_label: Label = $HUD/HBox/ProgressLabel
@onready var mistakes_label: Label = $HUD/HBox/MistakesLabel
@onready var wario_timer: WarioTimer = get_node_or_null("WarioTimer") as WarioTimer

var current_round: int = 1
var profiles_closed: int = 0
var profiles_target: int = 0
var time_remaining: float = 0.0
var round_initial_time: float = 6.0
var mistakes: int = 0
var is_active: bool = false
var is_round_finishing: bool = false

func start_round(round_num: int) -> void:
	current_round = round_num
	var cfg: Dictionary = ROUND_CONFIG.get(round_num, ROUND_CONFIG[1])
	profiles_target = cfg["profiles"]
	round_initial_time = cfg["time"]
	time_remaining = round_initial_time
	profiles_closed = 0
	mistakes = 0
	is_active = true
	is_round_finishing = false
	if popup_container:
		for c in popup_container.get_children(): c.queue_free()
	_update_hud()
	if wario_timer: wario_timer.start_timer(round_initial_time)
	var spread: float = 0.0 if round_num == 1 else (20.0 if round_num == 2 else 30.0)
	var cols: int = 4
	var rows: int = int(ceil(float(profiles_target) / float(cols)))
	var cw: float = 330.0 / float(cols)
	var ch: float = 90.0 / float(maxi(1, rows))
	for i in range(profiles_target):
		var popup: MarriagePopup = POPUP_SCENE.instantiate() as MarriagePopup
		var profile: Dictionary = PROFILES_POOL[i % PROFILES_POOL.size()]
		popup.profile_name = profile["name"]
		popup.bio = profile["bio"]
		popup.is_moving = cfg["moving"]
		popup.has_fake_button = cfg["fake_buttons"]
		popup_container.add_child(popup)
		var bx: float = clampf(30.0 + (i % cols) * cw + randf_range(-12.0 - spread, 12.0 + spread), 10.0, 390.0)
		var by: float = clampf(30.0 + (i / cols) * ch + randf_range(-8.0 - spread * 0.5, 8.0 + spread * 0.5), 25.0, 130.0)
		popup.position = Vector2(bx, by)
		popup.closed.connect(func(_p):
			if not is_active or is_round_finishing: return
			profiles_closed += 1
			_update_hud()
			if profiles_closed >= profiles_target: _end_round(true)
		)
		popup.fake_clicked.connect(func(_p):
			if not is_active or is_round_finishing: return
			mistakes += 1
			time_remaining = maxf(0.0, time_remaining - 2.0)
			if wario_timer: wario_timer.set_time_remaining(time_remaining)
			_update_hud()
		)

func _process(delta: float) -> void:
	if not is_active or is_round_finishing: return
	time_remaining = maxf(0.0, time_remaining - delta)
	if wario_timer: wario_timer.set_time_remaining(time_remaining)
	if time_remaining <= 0.0: _end_round(false)
	_update_hud()

func _update_hud() -> void:
	if progress_label: progress_label.text = "PROFILES: %d/%d" % [profiles_closed, profiles_target]
	if timer_label:
		timer_label.text = "TIME: %.1fs" % time_remaining
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35) if time_remaining <= 4.0 else Color(1.0, 0.88, 0.45))
	if mistakes_label: mistakes_label.text = "MISTAKES: %d" % mistakes

func _end_round(completed: bool) -> void:
	is_round_finishing = true
	is_active = false
	if wario_timer:
		if completed: wario_timer.stop_timer()
		else: wario_timer.explode()
	if popup_container:
		for c in popup_container.get_children(): c.queue_free()
	var tier: String = ("excellent" if mistakes == 0 else "average") if completed else "poor"
	round_completed.emit({
		"round": current_round, "completed": completed, "tier": tier,
		"time_remaining": time_remaining, "time_taken": round_initial_time - time_remaining,
		"mistakes": mistakes, "profiles_closed": profiles_closed, "profiles_target": profiles_target
	})
