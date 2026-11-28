extends EncounterController
class_name BrideEncounter

const BRIDE_PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/characters/bride/bride_neutral.png"),
	"happy": preload("res://assets/characters/bride/bride_happy.png"),
	"sad": preload("res://assets/characters/bride/bride_sad.png"),
	"smug": preload("res://assets/characters/bride/bride_happy.png"),
	"amused": preload("res://assets/characters/bride/bride_happy.png"),
	"surprised": preload("res://assets/characters/bride/bride_sad.png"),
	"relieved": preload("res://assets/characters/bride/bride_happy.png"),
	"default": preload("res://assets/characters/bride/bride_neutral.png")
}

const BROTHER_PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/characters/brother/brother_outline_neutral.png"),
	"bro_smile": preload("res://assets/characters/brother/brother_outline_smile.png"),
	"happy": preload("res://assets/characters/brother/brother_outline_smile.png"),
	"smirk": preload("res://assets/characters/brother/brother_outline_smirk.png"),
	"smug": preload("res://assets/characters/brother/brother_outline_smirk.png"),
	"laughing": preload("res://assets/characters/brother/brother_outline_smile.png"),
	"sad": preload("res://assets/characters/brother/brother_outline_sad.png"),
	"annoyed": preload("res://assets/characters/brother/brother_outline_sad.png"),
	"angry": preload("res://assets/characters/brother/brother_outline_sad.png"),
	"shocked": preload("res://assets/characters/brother/brother_outline_shocked.png"),
	"surprised": preload("res://assets/characters/brother/brother_outline_shocked.png"),
	"disappointed": preload("res://assets/characters/brother/brother_outline_sad.png"),
	"default": preload("res://assets/characters/brother/brother_outline_neutral.png")
}

@onready var minigame_panel: Panel = $CenterMinigameArea

func _init() -> void:
	opponent_id = "bride"
	opponent_name = "The Bride"
	opponent_initials = "TB"
	player_name = "You"
	player_initials = "YOU"
	convince_threshold = 70.0
	total_rounds = 3
	custom_blew_it_title = "THE WEDDING IS OFF!"
	points_table = {"excellent": 35.0, "average": 28.0, "failed": -15.0}

	intro_dialogue_data = [
		{"speaker": "Player", "text": "Finally... The Broker, your mother, your father... I've convinced everyone!", "expression": "happy", "opponent_expression": "neutral"},
		{"speaker": "Player", "text": "That was exhausting. But I guess it's finally over.", "expression": "relieved", "opponent_expression": "neutral"},
		{"speaker": "Player", "text": "So... can we finally ta-", "expression": "happy", "opponent_expression": "neutral"},
		{"speaker": "Player", "text": "Waittt wait wait wait...", "expression": "shocked", "opponent_expression": "sad"},
		{"speaker": "Player", "text": "Why is there still...a minigame window below me??", "expression": "down", "opponent_expression": "neutral"},
		{"speaker": "The Bride", "text": "Well...", "expression": "sad", "player_expression": "sad"},
		{"speaker": "Player", "text": "Wdym... Isn't this supposed to be over?!", "expression": "nervous", "opponent_expression": "neutral"},
		{"speaker": "The Bride", "text": "Well, there's just one more person...", "expression": "sad", "player_expression": "shocked"},
		{"speaker": "Brother", "text": "Well, well, well. Did you forget someone?", "expression": "smirk", "player_expression": "shocked", "opponent_name": "Brother", "opponent_initials": "BRO", "opponent_portraits": BROTHER_PORTRAITS},
		{"speaker": "Player", "text": "OH NO.", "expression": "shocked", "opponent_expression": "smirk"},
		{"speaker": "Brother", "text": "Did you really think you'd get to her without going through me?", "expression": "smug", "player_expression": "nervous"},
		{"speaker": "Player", "text": "I thought we were done with this!", "expression": "frustrated", "opponent_expression": "laughing"},
		{"speaker": "Brother", "text": "Not until you prove yourself to me!", "expression": "bro_smile", "player_expression": "unhappy"},
		{"speaker": "Player", "text": "There's ANOTHER minigame?!", "expression": "shocked", "opponent_expression": "smile"},
		{"speaker": "Brother", "text": "HAHA! Come on. Let's see what you've got.", "expression": "bro_smile", "player_expression": "nervous"}
	]

	post_round_dialogue_data = {
		1: {
			"excellent": [{"speaker": "Brother", "text": "Not bad with the sweets! But that was just warm-up!", "expression": "smirk"}, {"speaker": "Player", "text": "Bring on whatever you've got!", "expression": "smirk"}],
			"average": [{"speaker": "Brother", "text": "You barely caught enough! Let's see if you can keep up!", "expression": "neutral"}, {"speaker": "Player", "text": "I'm just getting warmed up!", "expression": "neutral"}]
		},
		2: {
			"excellent": [{"speaker": "Brother", "text": "You're faster than you look... but can you dodge my fastballs?!", "expression": "shocked"}, {"speaker": "Player", "text": "I won't let anything stop me from reaching her!", "expression": "smirk"}],
			"average": [{"speaker": "Brother", "text": "You almost got clipped by that bat! One more round!", "expression": "smirk"}, {"speaker": "Player", "text": "I'm ready for the final round!", "expression": "happy"}]
		},
		3: {
			"excellent": [{"speaker": "Brother", "text": "Alright, alright! You can really catch! You can have my blessing then!", "expression": "smile"}, {"speaker": "The Bride", "text": "See? I told you he was a superstar!", "expression": "happy", "opponent_name": "The Bride", "opponent_initials": "TB", "opponent_portraits": BRIDE_PORTRAITS}, {"speaker": "Player", "text": "Finally... our story begins!", "expression": "happy"}],
			"average": [{"speaker": "Brother", "text": "Phew! Fine, you passed. You're alright in my book.", "expression": "neutral"}, {"speaker": "The Bride", "text": "I never doubted you for a second!", "expression": "happy", "opponent_name": "The Bride", "opponent_initials": "TB", "opponent_portraits": BRIDE_PORTRAITS}, {"speaker": "Player", "text": "We did it together!", "expression": "happy"}]
		}
	}

	heart_loss_dialogue_data = {
		2: [{"speaker": "Brother", "text": "HA! Gotcha with that one! Watch your head!", "expression": "bro_smile"}, {"speaker": "Player", "text": "Just a lucky throw! Try that again!", "expression": "nervous"}],
		1: [{"speaker": "Brother", "text": "One more hit and you're out of the family!", "expression": "smirk"}, {"speaker": "Player", "text": "I can take whatever you throw at me!", "expression": "frustrated"}],
		0: [{"speaker": "Brother", "text": "Game over! Back of the line, superstar!", "expression": "bro_smile"}, {"speaker": "Player", "text": "No... I was so close...", "expression": "sad"}]
	}

	success_dialogue_data = [
		{"speaker": "The Bride", "text": "Oh WOW, you convinced every single one of them. Take my hand!", "expression": "happy", "opponent_name": "The Bride", "opponent_initials": "TB", "opponent_portraits": BRIDE_PORTRAITS},
		{"speaker": "Player", "text": "With all my heart, darling!", "expression": "happy"}
	]

	failure_dialogue_data = [
		{"speaker": "Brother", "text": "Nop not good enough! You need more practice before wedding season!", "expression": "smirk"},
		{"speaker": "Player", "text": "I'm not giving up that easily!", "expression": "unhappy"}
	]

func _ready() -> void:
	minigame_scene = preload("res://scenes/encounters/bride/ladoo_catching_minigame.tscn")
	if dialogue_bar == null and has_node("TopDialogueBar"): dialogue_bar = $TopDialogueBar as EncounterDialogueBar
	if dialogue_bar:
		dialogue_bar.set_opponent_portraits(BRIDE_PORTRAITS, "neutral")
		if not dialogue_bar.line_displayed.is_connected(_on_line_displayed): dialogue_bar.line_displayed.connect(_on_line_displayed)
	if minigame_panel: minigame_panel.pivot_offset = minigame_panel.size / 2.0
	if instructions_title: instructions_title.text = "CATCH THE SWEETS!"
	if instructions_desc: instructions_desc.text = "Catch falling Ladoos and Pedas!\nAvoid flying Chappals and Cricket Bats!"
	if instructions_controls: instructions_controls.text = "CONTROLS:\nLeft / Right Arrows or A / D keys to move"
	super._ready()

func _on_line_displayed(index: int, _line_data: Dictionary) -> void:
	if index == 4 and minigame_panel:
		var tw: Tween = create_tween()
		tw.tween_property(minigame_panel, "scale", Vector2(1.03, 1.03), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(minigame_panel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD)
	elif index == 8:
		opponent_name = "Brother"
		if dialogue_bar and dialogue_bar.opponent_texture:
			var opp: TextureRect = dialogue_bar.opponent_texture
			opp.pivot_offset = opp.size / 2.0
			var tw: Tween = create_tween()
			tw.tween_property(opp, "scale", Vector2(1.4, 1.4), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(opp, "modulate", Color(2.0, 2.0, 1.5, 1.0), 0.1)
			tw.tween_property(opp, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(opp, "modulate", Color.WHITE, 0.12)
		if has_node("/root/AudioManager"): AudioManager.play_ladoo_music()

func _on_minigame_round_completed(performance: Dictionary) -> void:
	last_round_completed = performance.get("completed", false)
	current_round_tier = performance.get("tier", "poor")
	last_round_is_timeout = performance.get("timed_out", false) or performance.get("knockout", false) or performance.get("reason", "") == "timed_out"
	current_state = State.POST_ROUND_DIALOGUE
	if last_round_completed:
		var rd: Dictionary = post_round_dialogue_data.get(current_round, {})
		var lines: Array[Dictionary] = _to_lines(rd.get(current_round_tier, []))
		if lines.is_empty():
			lines = _to_lines([
				{"speaker": opponent_name, "text": "Not bad! But can you keep up?", "expression": "smirk"},
				{"speaker": player_name, "text": "Watch me!", "expression": "smirk"}
			])
		dialogue_bar.play_dialogue(lines)
	else:
		current_hearts = maxi(0, current_hearts - 1)
		dialogue_bar.play_heart_lost(current_hearts)
		dialogue_bar.play_dialogue(_get_heart_loss_lines())
