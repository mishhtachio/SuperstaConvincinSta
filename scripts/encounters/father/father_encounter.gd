extends EncounterController
class_name FatherEncounter

const FATHER_PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/characters/father/dad_outline_neutral.png"),
	"happy": preload("res://assets/characters/father/dad_outline_happy.png"),
	"unhappy": preload("res://assets/characters/father/dad_outline_unhappy.png"),
	"sad": preload("res://assets/characters/father/dad_outline_unhappy.png"),
	"angry": preload("res://assets/characters/father/dad_outline_unhappy.png"),
	"annoyed": preload("res://assets/characters/father/dad_outline_unhappy.png"),
	"disappointed": preload("res://assets/characters/father/dad_outline_unhappy.png"),
	"default": preload("res://assets/characters/father/dad_outline_neutral.png")
}

func _init() -> void:
	opponent_id = "father"
	opponent_name = "Bride's Father"
	opponent_initials = "BF"
	player_name = "You"
	player_initials = "YOU"
	convince_threshold = 70.0
	total_rounds = 3
	custom_blew_it_title = "FATHER IS DONE WITH YOU!"
	points_table = {"excellent": 35.0, "average": 30.0, "failed": -15.0}

	intro_dialogue_data = [
		{"speaker": "Father", "text": "You're here again? What do you want now?", "expression": "neutral"},
		{"speaker": "Player", "text": "Uncle— I mean, Dad... I need you to listen to me.", "expression": "unhappy"},
		{"speaker": "Father", "text": "Listen? First, help me with this car.", "expression": "neutral"},
		{"speaker": "Player", "text": "What's wrong with it?", "expression": "neutral"},
		{"speaker": "Father", "text": "Nothing! It just refuses to start.", "expression": "unhappy"},
		{"speaker": "Player", "text": "So... you want me to start it?", "expression": "neutral"},
		{"speaker": "Father", "text": "Well, unless you have something better to do!", "expression": "happy"}
	]

	var std: Dictionary = {
		"excellent": [{"speaker": "Father", "text": "Arre! It actually started!", "expression": "happy"}, {"speaker": "Player", "text": "See? I know what I'm doing!", "expression": "smirk"}, {"speaker": "Father", "text": "Hmm. Don't get too excited.", "expression": "neutral"}],
		"average": [{"speaker": "Father", "text": "Not bad. Took you a few tries, though.", "expression": "neutral"}, {"speaker": "Player", "text": "At least I got it started!", "expression": "happy"}, {"speaker": "Father", "text": "Let's see if you can do it again.", "expression": "neutral"}]
	}
	post_round_dialogue_data = {1: std, 2: std, 3: std}

	heart_loss_dialogue_data = {
		2: [{"speaker": "Father", "text": "You're shifting gears like you've never driven a car before!", "expression": "annoyed"}, {"speaker": "Player", "text": "I'm trying! This is harder than it looks!", "expression": "nervous"}, {"speaker": "Father", "text": "Then pay attention!", "expression": "annoyed"}],
		1: [{"speaker": "Father", "text": "Beta, I don't think you know what you're doing.", "expression": "disappointed"}, {"speaker": "Player", "text": "I just need one more chance!", "expression": "sad"}, {"speaker": "Father", "text": "You're running out of chances.", "expression": "disappointed"}],
		0: [{"speaker": "Father", "text": "That's enough! You're going to ruin my car!", "expression": "angry"}, {"speaker": "Player", "text": "But I almost had it!", "expression": "sad"}, {"speaker": "Father", "text": "Please leave it alone. I'll do it myself.", "expression": "disappointed"}]
	}

	retry_dialogue_data = {
		1: [{"speaker": "Father", "text": "Arre, you're grinding the gears! Stop panicking and watch the shift pattern.", "expression": "annoyed"}, {"speaker": "Player", "text": "Sorry Uncle! Let me try that sequence again.", "expression": "nervous"}],
		2: [{"speaker": "Father", "text": "Listen to the engine! You can't just slam into random gears.", "expression": "annoyed"}, {"speaker": "Player", "text": "Got it, smooth shifts through neutral. One more try!", "expression": "sad"}],
		3: [{"speaker": "Father", "text": "Hold on! Don't ruin the transmission right at the end! Start that sequence over.", "expression": "angry"}, {"speaker": "Player", "text": "I've got the sequence down now. Watch this!", "expression": "nervous"}]
	}

	success_dialogue_data = [
		{"speaker": "Father", "text": "Well... I suppose you do know a thing or two.", "expression": "surprised"},
		{"speaker": "Player", "text": "So... you'll support us?", "expression": "relieved"},
		{"speaker": "Father", "text": "Hmm. I still don't approve of everything. But you've earned a chance to talk.", "expression": "happy"},
		{"speaker": "Player", "text": "That's all I'm asking for!", "expression": "happy"}
	]

	failure_dialogue_data = [
		{"speaker": "Father", "text": "HA! I told you this car wouldn't start!", "expression": "unhappy"},
		{"speaker": "Player", "text": "One more try!", "expression": "shocked"},
		{"speaker": "Father", "text": "First learn how to use the gears properly!", "expression": "annoyed"}
	]

func _ready() -> void:
	if minigame_scene == null: minigame_scene = preload("res://scenes/encounters/father/gearshift_minigame.tscn")
	super._ready()
	if dialogue_bar: dialogue_bar.set_opponent_portraits(FATHER_PORTRAITS, "neutral")
