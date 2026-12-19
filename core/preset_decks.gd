class_name PresetDecks
extends RefCounted
## Fixed decks of the free browser version (no Deck Builder there).
## Every class has an Offensive and a Defensive 50-card deck: all 20 class cards plus 30 general cards.
## The lists live in data/preset_decks.json (made by tools/gen_preset_decks.py).

const FILE := "res://data/preset_decks.json"
const OFFENSIVE := 101  # deck-choice ids, next to 0 = standard and 1..2 = custom slots
const DEFENSIVE := 102
const STYLES := {OFFENSIVE: "offensive", DEFENSIVE: "defensive"}

static var _data: Dictionary = {}


static func _load() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	return _data


static func is_preset(choice: int) -> bool:
	return STYLES.has(choice)


## {"name": "Offensive deck", "cards": [...]} or {} if the class or style is unknown.
static func get_deck(class_id: String, choice: int) -> Dictionary:
	if not is_preset(choice):
		return {}
	var d: Dictionary = _load().get(class_id, {}).get(STYLES[choice], {})
	if d.is_empty():
		return {}
	return {"name": String(d.get("name", "")), "cards": Array(d.get("cards", [])).duplicate()}


static func label(choice: int) -> String:
	return "Offensive deck" if choice == OFFENSIVE else "Defensive deck"


static func description(choice: int) -> String:
	if choice == OFFENSIVE:
		return "Offensive: cheap, fast-hitting creatures and direct damage. Win before the enemy settles in."
	return "Defensive: Guards, healing, shields and big creatures. Survive, then take over the late game."
