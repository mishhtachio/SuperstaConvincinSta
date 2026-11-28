extends Node

signal progression_updated
signal opponent_convinced(opponent_id: String)
signal wedding_hall_unlocked

const OPPONENT_PROGRESSION: Array[Dictionary] = [
	{"id": "broker", "display_name": "Broker Uncle", "node_name": "Broker", "encounter_scene": "res://scenes/encounters/broker/broker_encounter.tscn"},
	{"id": "mother", "display_name": "Bride's Mother", "node_name": "Mother", "encounter_scene": "res://scenes/encounters/mother/mother_encounter.tscn"},
	{"id": "father", "display_name": "Bride's Father", "node_name": "Father", "encounter_scene": "res://scenes/encounters/father/father_encounter.tscn"}
]

var convinced_opponents: Array[String] = []
var current_encounter_id: String = ""

func is_opponent_unlocked(id: String) -> bool:
	if id == "bride": return is_wedding_hall_unlocked()
	for i in range(OPPONENT_PROGRESSION.size()):
		if OPPONENT_PROGRESSION[i]["id"] == id:
			for p in range(i):
				if not (OPPONENT_PROGRESSION[p]["id"] in convinced_opponents): return false
			return true
	return false

func is_opponent_convinced(id: String) -> bool: return id in convinced_opponents

func is_wedding_hall_unlocked() -> bool:
	for opp in OPPONENT_PROGRESSION:
		if not (opp["id"] in convinced_opponents): return false
	return true

func get_current_unlocked_opponent_id() -> String:
	for opp in OPPONENT_PROGRESSION:
		if not (opp["id"] in convinced_opponents): return opp["id"]
	return "bride" if not is_opponent_convinced("bride") else ""

func get_opponent_data(id: String) -> Dictionary:
	if id == "bride":
		return {"id": "bride", "display_name": "The Bride", "node_name": "Bride", "encounter_scene": "res://scenes/encounters/bride/bride_encounter.tscn"}
	for opp in OPPONENT_PROGRESSION:
		if opp["id"] == id: return opp
	return {}

func start_encounter(id: String) -> void:
	if not is_opponent_unlocked(id): return
	current_encounter_id = id
	var scene_path: String = get_opponent_data(id).get("encounter_scene", "")
	if ResourceLoader.exists(scene_path): get_tree().change_scene_to_file(scene_path)
	else: push_error("GameManager: Encounter scene not found: %s" % scene_path)

func complete_current_encounter(id: String = "") -> void:
	var target_id: String = id if id != "" else current_encounter_id
	if target_id != "" and not (target_id in convinced_opponents):
		convinced_opponents.append(target_id)
		opponent_convinced.emit(target_id)
		progression_updated.emit()
		if is_wedding_hall_unlocked(): wedding_hall_unlocked.emit()
	current_encounter_id = ""
	get_tree().change_scene_to_file("res://scenes/story/ending_cutscene.tscn" if target_id == "bride" else "res://scenes/main/level_map.tscn")

func cancel_current_encounter() -> void:
	current_encounter_id = ""
	get_tree().change_scene_to_file("res://scenes/main/level_map.tscn")

func debug_convince_next() -> void:
	var next_id: String = get_current_unlocked_opponent_id()
	if next_id != "":
		convinced_opponents.append(next_id)
		opponent_convinced.emit(next_id)
		progression_updated.emit()
		if is_wedding_hall_unlocked(): wedding_hall_unlocked.emit()

func debug_reset_progression() -> void:
	convinced_opponents.clear()
	current_encounter_id = ""
	progression_updated.emit()
