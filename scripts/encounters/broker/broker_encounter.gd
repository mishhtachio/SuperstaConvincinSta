extends EncounterController

const BROKER_PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/characters/broker/broker_outline_neutral.png"),
	"happy": preload("res://assets/characters/broker/broker_outline_happy.png"),
	"sad_angry": preload("res://assets/characters/broker/broker_outline_sad_angry.png"),
	"default": preload("res://assets/characters/broker/broker_outline_neutral.png")
}

func _ready() -> void:
	super._ready()
	if dialogue_bar: dialogue_bar.set_opponent_portraits(BROKER_PORTRAITS, "neutral")

func _init() -> void:
	opponent_id = "broker"
	opponent_name = "Broker Uncle"
	opponent_initials = "BU"
	player_name = "You"
	player_initials = "YOU"
	convince_threshold = 70.0
	total_rounds = 3
	points_table = {"excellent": 35.0, "average": 30.0, "failed": -15.0}

	intro_dialogue_data = [
		{"speaker": "Broker", "text": "Arre! You? What are you doing here?", "expression": "neutral"},
		{"speaker": "Player", "text": "Uncle, I need to talk to you.", "expression": "neutral"},
		{"speaker": "Broker", "text": "Talk? About what? Your marriage? Beta, I've already found three excellent matches!", "expression": "happy"},
		{"speaker": "Player", "text": "Uncle, please. Just hear me out.", "expression": "unhappy"},
		{"speaker": "Broker", "text": "First, let me show you this girl's profile. Very good family. Excellent cooking skills.", "expression": "happy"},
		{"speaker": "Player", "text": "UNCLE, NO!", "expression": "shocked"}
	]

	post_round_dialogue_data = {
		1: {
			"excellent": [{"speaker": "Broker", "text": "Fast hands, beta! But that was just the appetizer.", "expression": "sad_angry"}, {"speaker": "Player", "text": "I'm not letting you derail my wedding, Uncle.", "expression": "smirk"}],
			"average": [{"speaker": "Broker", "text": "Barely closed them in time! See, doubt is already creeping in.", "expression": "happy"}, {"speaker": "Player", "text": "I'm just warming up. Keep your biodatas to yourself.", "expression": "neutral"}]
		},
		2: {
			"excellent": [{"speaker": "Broker", "text": "You really don't want a girl with five sweet shops? Are you mad?!", "expression": "sad_angry"}, {"speaker": "Player", "text": "I only love her, Uncle. You can't bribe me with sweets.", "expression": "smirk"}],
			"average": [{"speaker": "Broker", "text": "You hesitated on that architect profile! I saw that hesitation!", "expression": "happy"}, {"speaker": "Player", "text": "I didn't hesitate, I was just looking for the close button!", "expression": "unhappy"}]
		},
		3: {
			"excellent": [{"speaker": "Broker", "text": "Uff, your reflexes... you closed every single one!", "expression": "sad_angry"}, {"speaker": "Player", "text": "Now listen to me once and for all.", "expression": "smirk"}],
			"average": [{"speaker": "Broker", "text": "Huff... puff... you're stubborn, I'll give you that.", "expression": "neutral"}, {"speaker": "Player", "text": "Because this marriage actually matters to me.", "expression": "neutral"}]
		}
	}

	heart_loss_dialogue_data = {
		2: [{"speaker": "Broker", "text": "Arre! You couldn't even close all those profiles?", "expression": "happy"}, {"speaker": "Player", "text": "Uncle, there were so many!", "expression": "unhappy"}],
		1: [{"speaker": "Broker", "text": "At this rate, I'll find three more matches before you finish!", "expression": "happy"}, {"speaker": "Player", "text": "PLEASE STOP SENDING THEM!", "expression": "shocked"}],
		0: [{"speaker": "Broker", "text": "Bas! I'm done entertaining this.", "expression": "neutral"}, {"speaker": "Player", "text": "But Uncle—", "expression": "unhappy"}, {"speaker": "Broker", "text": "Go home, beta. You're wasting everyone's time.", "expression": "happy"}]
	}

	success_dialogue_data = [
		{"speaker": "Broker", "text": "Arre beta! You're quite persistent, I'll give you that.", "expression": "neutral"},
		{"speaker": "Broker", "text": "Fine. I'll stay out of your way. Go talk to the others.", "expression": "happy", "player_expression": "smirk"}
	]

	failure_dialogue_data = [
		{"speaker": "Broker", "text": "HA! I knew you weren't ready. Look at all these excellent matches!", "expression": "happy"},
		{"speaker": "Player", "text": "UNCLE!", "expression": "shocked"}
	]
