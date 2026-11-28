extends Node2D

@onready var opponents_container: Node2D = $Opponents
@onready var wedding_hall: MapWeddingHall = ($Bride if has_node("Bride") else $WeddingHall) as MapWeddingHall
@onready var player_node: Node2D = get_node_or_null("Player") as Node2D
@onready var level_title_label: Label = $UI/LevelTitle
@onready var interaction_prompt_label: Label = $UI/InteractionPrompt
var hovered_target: Object = null

func _ready() -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_inbetween_music()
	GameManager.progression_updated.connect(refresh_map)
	for child in opponents_container.get_children():
		if child is MapOpponent:
			child.hovered.connect(_on_opponent_hovered)
			child.unhovered.connect(_on_opponent_unhovered)
	if wedding_hall:
		wedding_hall.hovered.connect(_on_wedding_hall_hovered)
		wedding_hall.unhovered.connect(_on_wedding_hall_unhovered)
	refresh_map()

func _exit_tree() -> void:
	if has_node("/root/AudioManager"):
		AudioManager.stop_music(0.3)

func refresh_map() -> void:
	for child in opponents_container.get_children():
		if child is MapOpponent: child.update_state()
	if wedding_hall: wedding_hall.update_state()
	_update_default_prompt()

func _on_opponent_hovered(opp: MapOpponent) -> void:
	hovered_target = opp
	var txt: String = "%s (Already Convinced!)" % opp.display_name if opp.is_convinced else ("Click to confront %s" % opp.display_name if opp.is_unlocked else "%s (Locked - convince previous family members first)" % opp.display_name)
	var col: Color = Color(0.5, 0.95, 0.5) if opp.is_convinced else (Color(1.0, 0.9, 0.4) if opp.is_unlocked else Color(0.7, 0.72, 0.78))
	_set_prompt(txt, col)

func _on_opponent_unhovered(opp: MapOpponent) -> void:
	if hovered_target == opp:
		hovered_target = null
		_update_default_prompt()

func _on_wedding_hall_hovered() -> void:
	hovered_target = wedding_hall
	var conv: bool = GameManager.is_opponent_convinced("bride")
	var unl: bool = GameManager.is_wedding_hall_unlocked()
	var txt: String = "The Bride (Click to rewatch the ending!)" if conv else ("Click to convince the Bride!" if unl else "The Bride (Locked - convince the entire family first)")
	var col: Color = Color(0.5, 0.95, 0.5) if conv else (Color(1.0, 0.85, 0.4) if unl else Color(0.7, 0.72, 0.78))
	_set_prompt(txt, col)

func _on_wedding_hall_unhovered(_opp = null) -> void:
	if hovered_target == wedding_hall:
		hovered_target = null
		_update_default_prompt()

func _set_prompt(text: String, color: Color) -> void:
	if interaction_prompt_label:
		interaction_prompt_label.text = text
		interaction_prompt_label.add_theme_color_override("font_color", color)

func _update_default_prompt() -> void:
	if hovered_target != null: return
	if GameManager.is_opponent_convinced("bride"):
		_set_prompt("You convinced everyone! The wedding is on!", Color(1.0, 0.88, 0.45))
	elif GameManager.is_wedding_hall_unlocked():
		_set_prompt("The entire family is convinced! Go convince the Bride.", Color(1.0, 0.9, 0.4))
	else:
		var opp_name: String = GameManager.get_opponent_data(GameManager.get_current_unlocked_opponent_id()).get("display_name", "the next opponent")
		_set_prompt("Target: Confront %s along the wedding path." % opp_name, Color(0.9, 0.92, 0.96))
