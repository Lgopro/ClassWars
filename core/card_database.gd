class_name CardDB
extends RefCounted
## Loads card and class definitions from JSON data files and validates them.
## Card definitions never live in code — see res://data/.

const CARD_FILES := ["standard", "general", "tokens", "archer", "mage", "warrior", "cleric", "warlock", "alchemist"]
const CLASSES_FILE := "res://data/classes.json"

static var cards: Dictionary = {}
static var classes: Dictionary = {}
static var load_order: Array = []
static var loaded: bool = false


static func ensure_loaded() -> void:
	if not loaded:
		load_all()


static func load_all() -> void:
	cards.clear()
	load_order.clear()
	classes = _read_json(CLASSES_FILE)
	for f in CARD_FILES:
		var arr = _read_json("res://data/cards/%s.json" % f)
		if typeof(arr) != TYPE_ARRAY:
			push_error("Card file %s is not an array" % f)
			continue
		for raw in arr:
			var c := normalize(raw)
			if cards.has(c.id):
				push_error("Duplicate card id %s" % c.id)
			cards[c.id] = c
			load_order.append(c.id)
	loaded = true


static func _read_json(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + path)
		return null
	var data = JSON.parse_string(f.get_as_text())
	if data == null:
		push_error("Invalid JSON in " + path)
	return data


static func normalize(raw: Dictionary) -> Dictionary:
	var c := raw.duplicate(true)
	c["cost"] = int(c.get("cost", 0))
	c["attack"] = int(c.get("attack", 0))
	c["hp"] = int(c.get("hp", 0))
	c["spell_power"] = int(c.get("spell_power", 0))
	if not c.has("keywords"):
		c["keywords"] = []
	if not c.has("effects"):
		c["effects"] = []
	if not c.has("target"):
		c["target"] = ""
	if not c.has("flavor"):
		c["flavor"] = ""
	for e in c["effects"]:
		for k in ["amount", "attack", "hp", "count", "cost_delta"]:
			if e.has(k):
				e[k] = int(e[k])
	return c


## Registers an extra card at runtime (used by automated tests).
static func register_card(raw: Dictionary) -> void:
	ensure_loaded()
	var c := normalize(raw)
	cards[c.id] = c


static func get_card(id: String) -> Dictionary:
	ensure_loaded()
	return cards.get(id, {})


static func has_card(id: String) -> bool:
	ensure_loaded()
	return cards.has(id)


static func get_class_info(class_id: String) -> Dictionary:
	ensure_loaded()
	return classes.get(class_id, {})


## The 30 original standard cards: the general part of every normal deck.
static func standard_ids() -> Array:
	ensure_loaded()
	var out: Array = []
	for id in load_order:
		if cards[id]["class"] == "neutral" and cards[id].get("set", "core") == "core":
			out.append(id)
	return out


## Every general card (core 30 + expansion 100): available to custom decks.
static func general_ids() -> Array:
	ensure_loaded()
	var out: Array = []
	for id in load_order:
		if cards[id]["class"] == "neutral":
			out.append(id)
	return out


static func class_ids(class_id: String) -> Array:
	ensure_loaded()
	var out: Array = []
	for id in load_order:
		if cards[id]["class"] == class_id:
			out.append(id)
	return out


## The 50-card deck list for a class: 30 standard + 20 class cards.
static func deck_list(class_id: String) -> Array:
	return standard_ids() + class_ids(class_id)


## Creature cards a class may receive from transformations.
static func creature_pool(class_id: String) -> Array:
	var out: Array = []
	for id in deck_list(class_id):
		if cards[id]["type"] == "creature":
			out.append(id)
	return out


static func pool_with_cost(class_id: String, cost: int) -> Array:
	var out: Array = []
	for id in creature_pool(class_id):
		if cards[id]["cost"] == cost:
			out.append(id)
	return out


## Returns a list of human-readable problems. Empty list = valid database.
static func validate() -> Array:
	ensure_loaded()
	var errors: Array = []
	var ids := {}
	for id in load_order:
		var c: Dictionary = cards[id]
		var tag := "%s (%s)" % [id, c.get("name", "?")]
		for field in ["id", "name", "type", "class", "rarity", "description", "art"]:
			if not c.has(field) or str(c[field]) == "":
				errors.append("%s missing field %s" % [tag, field])
		if ids.has(id):
			errors.append("%s duplicate id" % tag)
		ids[id] = true
		if not GameConst.CARD_TYPES.has(c.type):
			errors.append("%s bad type %s" % [tag, c.type])
		if not GameConst.RARITIES.has(c.rarity):
			errors.append("%s bad rarity" % tag)
		var cls: String = c["class"]
		if cls != "neutral" and cls != "token" and not GameConst.CLASSES.has(cls):
			errors.append("%s bad class %s" % [tag, cls])
		var expansion: bool = c.get("set", "core") == "expansion"
		if cls == "neutral" and not expansion and (c.cost < 1 or c.cost > 8):
			errors.append("%s standard card cost must be 1-8" % tag)
		if cls == "neutral" and expansion and (c.cost < 1 or c.cost > 10):
			errors.append("%s expansion card cost must be 1-10" % tag)
		if cls != "token" and (c.cost < 0 or c.cost > 10):
			errors.append("%s cost out of range" % tag)
		if c.type == "creature":
			if c.hp < 1:
				errors.append("%s creature needs hp >= 1" % tag)
			if c.attack < 0:
				errors.append("%s negative attack" % tag)
		else:
			if c.attack != 0 or c.hp != 0:
				errors.append("%s spells must have 0 attack/hp" % tag)
			if c.effects.is_empty():
				errors.append("%s spell has no effects" % tag)
		for k in c.keywords:
			if not GameConst.KEYWORDS.has(k):
				errors.append("%s unknown keyword %s" % [tag, k])
		if c.target != "" and not GameConst.TARGET_RULES.has(c.target):
			errors.append("%s unknown target rule %s" % [tag, c.target])
		var uses_chosen := false
		for e in c.effects:
			if not GameConst.TRIGGERS.has(e.get("trigger", "")):
				errors.append("%s unknown trigger %s" % [tag, e.get("trigger", "")])
			if c.type == "spell" and e.get("trigger", "") != "play":
				errors.append("%s spell effects must use the play trigger" % tag)
			if not GameConst.ACTIONS.has(e.get("action", "")):
				errors.append("%s unknown action %s" % [tag, e.get("action", "")])
			var t: String = e.get("target", "player")
			if not GameConst.TARGETS.has(t):
				errors.append("%s unknown target %s" % [tag, t])
			if t == "chosen":
				uses_chosen = true
				if e.get("trigger", "") != "play":
					errors.append("%s chosen target only valid on play" % tag)
			if e.has("condition") and not GameConst.CONDITIONS.has(e.condition):
				errors.append("%s unknown condition %s" % [tag, e.condition])
			if e.has("amount_from") and not GameConst.AMOUNT_SOURCES.has(e.amount_from):
				errors.append("%s unknown amount_from %s" % [tag, e.amount_from])
			if e.get("action", "") in ["summon", "add_card_to_hand"]:
				if not cards.has(e.get("card", "")):
					errors.append("%s references missing card %s" % [tag, e.get("card", "")])
			if e.get("action", "") == "add_keyword" and not GameConst.KEYWORDS.has(e.get("keyword", "")):
				errors.append("%s add_keyword with bad keyword" % tag)
		if uses_chosen and c.target == "":
			errors.append("%s uses chosen target but has no target rule" % tag)
		if c.target != "" and not uses_chosen:
			errors.append("%s has target rule but no effect uses it" % tag)
	# Collection size requirements.
	var exp_n := general_ids().size() - standard_ids().size()
	if exp_n != GameConst.EXPANSION_COUNT:
		errors.append("Expected %d expansion general cards, found %d" % [GameConst.EXPANSION_COUNT, exp_n])
	var std := standard_ids().size()
	if std != GameConst.DECK_STANDARD_COUNT:
		errors.append("Expected %d standard cards, found %d" % [GameConst.DECK_STANDARD_COUNT, std])
	for cls in GameConst.CLASSES:
		var n := class_ids(cls).size()
		if n != GameConst.DECK_CLASS_COUNT:
			errors.append("Class %s has %d cards, expected %d" % [cls, n, GameConst.DECK_CLASS_COUNT])
		if not classes.has(cls):
			errors.append("Class %s missing from classes.json" % cls)
	# Transmutation must always have a target cost for creatures costing 1..9.
	for cost in range(1, 11):
		if pool_with_cost("alchemist", cost).is_empty():
			errors.append("Alchemist creature pool has no %d-cost creature" % cost)
	return errors
