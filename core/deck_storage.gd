class_name DeckStorage
extends RefCounted
## Saves up to SLOTS custom decks per class for the player to user://decks.json. Format:
##   {"player": {"warrior": [ {"name": "...", "cards": [...]} | null, ... ]}}
## Incomplete decks are kept as drafts; only complete legal decks are used in matches.
## (v1.4: the computer no longer has saved decks; it builds its own, see ai/ai_deck_builder.gd.)

const SLOTS := 2
const OWNERS := ["player"]
const MAX_NAME := 24
static var path := "user://decks.json"


static func _load_all() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return data if data is Dictionary else {}


static func _save_all(data: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write " + path)
		return false
	f.store_string(JSON.stringify(data, "  "))
	return true


## Returns {"name":String, "cards":Array} or {} if the slot (1..SLOTS) is empty.
static func get_deck(owner: String, class_id: String, slot: int) -> Dictionary:
	if slot < 1 or slot > SLOTS or not OWNERS.has(owner):
		return {}
	var side = _load_all().get(owner, {})
	if not (side is Dictionary):
		return {}
	var arr = side.get(class_id, [])
	if not (arr is Array) or arr.size() < slot or not (arr[slot - 1] is Dictionary):
		return {}
	var d: Dictionary = arr[slot - 1]
	var cards: Array = []
	for c in d.get("cards", []):
		cards.append(str(c))
	return {"name": str(d.get("name", "Custom %d" % slot)), "cards": cards,
		"complete": DeckRules.is_valid(class_id, cards)}


## Saves a deck or draft (fewer than 50 cards is allowed; other rules are enforced).
## Returns "" or the first problem.
static func save_deck(owner: String, class_id: String, slot: int, name: String, cards: Array) -> String:
	if slot < 1 or slot > SLOTS or not OWNERS.has(owner):
		return "Invalid slot."
	var errors := DeckRules.validate(class_id, cards, true)
	if not errors.is_empty():
		return errors[0]
	var nm := name.strip_edges()
	if nm == "":
		nm = "%s Deck %d" % [CardDB.get_class_info(class_id).get("name", class_id.capitalize()), slot]
	var nerr := name_error(owner, nm, class_id, slot)
	if nerr != "":
		return nerr
	var data := _load_all()
	var side: Dictionary = data.get(owner, {}) if data.get(owner, {}) is Dictionary else {}
	var arr: Array = side.get(class_id, [])
	while arr.size() < SLOTS:
		arr.append(null)
	arr[slot - 1] = {"name": nm, "cards": cards.duplicate()}
	side[class_id] = arr
	data[owner] = side
	return "" if _save_all(data) else "Could not write the deck file."


## "" if `name` can be used for the deck in (class_id, slot); otherwise the reason.
## Names must differ across all of the player's decks (case-insensitive).
static func name_error(owner: String, name: String, class_id: String, slot: int) -> String:
	var nm := name.strip_edges()
	if nm == "":
		return "Give the deck a name."
	if nm.length() > MAX_NAME:
		return "Deck names can be at most %d characters." % MAX_NAME
	for cls in GameConst.CLASSES:
		for s in range(1, SLOTS + 1):
			if cls == class_id and s == slot:
				continue
			var d := get_deck(owner, cls, s)
			if not d.is_empty() and d.name.to_lower() == nm.to_lower():
				return "You already have a deck called \"%s\" (%s Deck %d)." % [d.name, CardDB.get_class_info(cls).get("name", cls.capitalize()), s]
	return ""


## Renames a saved deck without changing its cards. Returns "" or the reason it failed.
static func rename_deck(owner: String, class_id: String, slot: int, name: String) -> String:
	var d := get_deck(owner, class_id, slot)
	if d.is_empty():
		return "Save the deck first, then rename it."
	var err := name_error(owner, name, class_id, slot)
	if err != "":
		return err
	var data := _load_all()
	data[owner][class_id][slot - 1]["name"] = name.strip_edges()
	return "" if _save_all(data) else "Could not write the deck file."


static func delete_deck(owner: String, class_id: String, slot: int) -> void:
	var data := _load_all()
	var side: Dictionary = data.get(owner, {}) if data.get(owner, {}) is Dictionary else {}
	var arr: Array = side.get(class_id, [])
	if slot >= 1 and slot <= arr.size():
		arr[slot - 1] = null
		side[class_id] = arr
		data[owner] = side
		_save_all(data)


## Slots (1..SLOTS) that hold a legal deck for this class.
static func valid_slots(owner: String, class_id: String) -> Array:
	var out: Array = []
	for s in range(1, SLOTS + 1):
		var d := get_deck(owner, class_id, s)
		if not d.is_empty() and DeckRules.is_valid(class_id, d.cards):
			out.append(s)
	return out


## Resolves a deck choice to a card list. choice: 0 = standard, 1..SLOTS = that slot,
## PresetDecks.OFFENSIVE / DEFENSIVE = the free version's fixed decks,
## -1 = random among saved decks. Empty / invalid choices fall back to the standard deck ([]).
static func resolve(owner: String, class_id: String, choice: int, rng: RandomNumberGenerator = null) -> Dictionary:
	if PresetDecks.is_preset(choice):
		var p := PresetDecks.get_deck(class_id, choice)
		if not p.is_empty() and DeckRules.is_valid(class_id, p.cards):
			return p
		return {"name": "Standard deck", "cards": []}
	var slot := choice
	if choice < 0:
		var opts := valid_slots(owner, class_id)
		if opts.is_empty():
			slot = 0
		else:
			slot = opts[(rng.randi() if rng else randi()) % opts.size()]
	if slot >= 1:
		var d := get_deck(owner, class_id, slot)
		if not d.is_empty() and DeckRules.is_valid(class_id, d.cards):
			return {"name": d.name, "cards": d.cards}
	return {"name": "Standard deck", "cards": []}
