class_name LaundryGenerator
extends RefCounted

const ITEM_DEFS: Dictionary = {
	"shirt": {"type": "shirt", "name": "Shirt", "scrolls": 4},
	"trousers": {"type": "trousers", "name": "Trousers", "scrolls": 4},
	"kurta": {"type": "kurta", "name": "Kurta", "scrolls": 4},
	"towel": {"type": "towel", "name": "Towel", "scrolls": 2}
}

static func generate_pile(round_num: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	match round_num:
		1:
			var pool: Array[String] = ["shirt", "trousers", "towel"]
			pool.shuffle()
			for key in pool:
				result.append(ITEM_DEFS[key].duplicate())
		2:
			var pool2: Array[String] = ["shirt", "kurta", "trousers", "towel", "kurta", "shirt", "trousers", "shirt"]
			pool2.shuffle()
			for key in pool2:
				result.append(ITEM_DEFS[key].duplicate())
		3:
			var pool3: Array[String] = ["shirt", "kurta", "trousers", "towel", "kurta", "shirt", "trousers", "shirt", "kurta", "trousers", "shirt", "towel"]
			pool3.shuffle()
			for key in pool3:
				result.append(ITEM_DEFS[key].duplicate())
		_:
			var all_keys: Array = ITEM_DEFS.keys()
			for i in range(5 + round_num * 2):
				result.append(ITEM_DEFS[all_keys[randi() % all_keys.size()]].duplicate())
	return result
