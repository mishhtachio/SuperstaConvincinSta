extends EncounterController
class_name MotherEncounter

const MOTHER_PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/characters/mother/mom_outline_neutral.png"),
	"happy": preload("res://assets/characters/mother/mom_outline_happy.png"),
	"unhappy": preload("res://assets/characters/mother/mom_outline_sad.png"),
	"sad": preload("res://assets/characters/mother/mom_outline_sad.png"),
	"angry": preload("res://assets/characters/mother/mom_outline_sad.png"),
	"smug": preload("res://assets/characters/mother/mom_outline_happy.png"),
	"surprised": preload("res://assets/characters/mother/mom_outline_neutral.png"),
	"annoyed": preload("res://assets/characters/mother/mom_outline_sad.png"),
	"disappointed": preload("res://assets/characters/mother/mom_outline_sad.png"),
	"default": preload("res://assets/characters/mother/mom_outline_neutral.png")
}

func _init() -> void:
	opponent_id = "mother"
	opponent_name = "Bride's Mother"
	opponent_initials = "BM"
	player_name = "You"
	player_initials = "YOU"
	convince_threshold = 70.0
	total_rounds = 3
	custom_blew_it_title = "MOTHER IS DONE WITH YOU!"
	points_table = {"excellent": 35.0, "average": 30.0, "failed": -15.0}

	intro_dialogue_data = [
		{"speaker": "Mother", "text": "You're here? Good. I need some help.", "expression": "neutral"},
		{"speaker": "Player", "text": "Of course, Aunty. What do you need?", "expression": "neutral"},
		{"speaker": "Mother", "text": "Look at this pile of clothes. I've been folding these all morning.", "expression": "unhappy"},
		{"speaker": "Player", "text": "I thought you were going to talk to me about something important.", "expression": "confused"},
		{"speaker": "Mother", "text": "This IS important. Do you think a household runs itself?", "expression": "angry"},
		{"speaker": "Player", "text": "Okay... I'll help.", "expression": "nervous"},
		{"speaker": "Mother", "text": "Let's see if you're actually useful.", "expression": "smug"}
	]

	post_round_dialogue_data = {
		1: {
			"excellent": [{"speaker": "Mother", "text": "Well! You actually know how to fold clothes!", "expression": "surprised"}, {"speaker": "Player", "text": "I've been paying attention!", "expression": "happy"}, {"speaker": "Mother", "text": "Hmm. At least someone in this house is useful.", "expression": "smug"}],
			"average": [{"speaker": "Mother", "text": "That shirt is folded rather... creatively.", "expression": "neutral"}, {"speaker": "Player", "text": "It's folded, isn't it?", "expression": "confused"}, {"speaker": "Mother", "text": "Let's not argue about it.", "expression": "disappointed"}]
		},
		2: {
			"excellent": [{"speaker": "Mother", "text": "You folded the bedsheets without any creases?! Impressive.", "expression": "surprised"}, {"speaker": "Player", "text": "Teamwork makes the dream work, Aunty.", "expression": "smirk"}, {"speaker": "Mother", "text": "Don't flatter yourself yet. The biggest pile is next.", "expression": "neutral"}],
			"average": [{"speaker": "Mother", "text": "You're rushing. The corners aren't aligned.", "expression": "disappointed"}, {"speaker": "Player", "text": "I'll make sure the next ones are neat!", "expression": "nervous"}]
		},
		3: {
			"excellent": [{"speaker": "Mother", "text": "Every single piece... neatly stacked. I couldn't have done better myself.", "expression": "happy"}, {"speaker": "Player", "text": "I told you I could help, Aunty.", "expression": "happy"}],
			"average": [{"speaker": "Mother", "text": "Well... at least everything is off the floor.", "expression": "neutral"}, {"speaker": "Player", "text": "That's progress, right?", "expression": "relieved"}]
		}
	}

	heart_loss_dialogue_data = {
		2: [{"speaker": "Mother", "text": "Beta, I asked you to fold the clothes, not destroy them!", "expression": "annoyed"}, {"speaker": "Player", "text": "I'm trying, I swear!", "expression": "nervous"}, {"speaker": "Mother", "text": "Then try a little harder.", "expression": "neutral"}],
		1: [{"speaker": "Mother", "text": "I can't believe this. I should have done it myself.", "expression": "disappointed"}, {"speaker": "Player", "text": "Just one more chance!", "expression": "sad"}, {"speaker": "Mother", "text": "You're really testing my patience.", "expression": "angry"}],
		0: [{"speaker": "Mother", "text": "That's enough. I don't want your help anymore.", "expression": "angry"}, {"speaker": "Player", "text": "But I was only trying to—", "expression": "sad"}, {"speaker": "Mother", "text": "Please go. I have work to do.", "expression": "disappointed"}]
	}

	retry_dialogue_data = {
		1: [{"speaker": "Mother", "text": "Arrey, beta! Look at all these wrinkles! Pay attention to the fabric.", "expression": "annoyed"}, {"speaker": "Player", "text": "Sorry Aunty, I was rushing. Let me try that pile again!", "expression": "sad"}, {"speaker": "Mother", "text": "Remember: smooth trousers down, fold silk gently, and don't over-fold!", "expression": "neutral"}],
		2: [{"speaker": "Mother", "text": "No, no, no! You're creasing everything! Start over before you ruin them.", "expression": "angry"}, {"speaker": "Player", "text": "My bad Aunty, I'll be gentler this time.", "expression": "sad"}, {"speaker": "Mother", "text": "Take a breath and do it right this time.", "expression": "neutral"}],
		3: [{"speaker": "Mother", "text": "Aunty's good clothes! Stop rushing and fold them with care!", "expression": "angry"}, {"speaker": "Player", "text": "Don't worry Aunty, I've got this. Starting over!", "expression": "neutral"}]
	}

	success_dialogue_data = [
		{"speaker": "Mother", "text": "Well... I suppose you've shown me that you can be responsible.", "expression": "happy"},
		{"speaker": "Player", "text": "So... you'll support us?", "expression": "relieved"},
		{"speaker": "Mother", "text": "I didn't say that. But... I'll think about it.", "expression": "neutral"}
	]

	failure_dialogue_data = [
		{"speaker": "Mother", "text": "You couldn't even fold a few clothes, and you expect me to entrust my daughter to you?!", "expression": "angry"},
		{"speaker": "Player", "text": "Aunty, please! Give me another chance!", "expression": "shocked"}
	]

func _ready() -> void:
	if minigame_scene == null: minigame_scene = preload("res://scenes/encounters/mother/laundry_minigame.tscn")
	super._ready()
	if dialogue_bar: dialogue_bar.set_opponent_portraits(MOTHER_PORTRAITS, "neutral")
