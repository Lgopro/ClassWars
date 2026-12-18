class_name DeckRules
extends RefCounted
## Custom deck construction rules (pure logic). See docs/DESIGN.md, assumption A15.
##   * exactly 50 cards
##   * only standard cards and cards of the deck's class (no tokens, no other classes)
##   * at most MAX_COPIES copies of a card, MAX_LEGENDARY_COPIES of a legendary
##   * at most MAX_CLASS_CARDS class cards, copies included (all-standard decks are allowed)

const DECK_SIZE := 50
const MAX_COPIES := 2
const MAX_LEGENDARY_COPIES := 1
const MAX_CLASS_CARDS := 20


static func class_card_count(class_id: String, cards: Array) -> int:
	var n := 0
	for c in cards:
		if CardDB.get_card(c).get("class", "") == class_id:
			n += 1
	return n


## Cards a class may put in a custom deck (all 130 general cards + its 20 class cards).
static func pool(class_id: String) -> Array:
	return CardDB.general_ids() + CardDB.class_ids(class_id)


static func max_copies(card_id: String) -> int:
	return MAX_LEGENDARY_COPIES if CardDB.get_card(card_id).get("rarity", "") == "legendary" else MAX_COPIES


static func count_of(cards: Array, card_id: String) -> int:
	var n := 0
	for c in cards:
		if c == card_id:
			n += 1
	return n


## Why a card cannot be added right now ("" = it can).
static func can_add(class_id: String, cards: Array, card_id: String) -> String:
	if not pool(class_id).has(card_id):
		return "%s is not available to this class." % CardDB.get_card(card_id).get("name", card_id)
	if cards.size() >= DECK_SIZE:
		return "The deck already has %d cards." % DECK_SIZE
	if CardDB.get_card(card_id)["class"] == class_id and class_card_count(class_id, cards) >= MAX_CLASS_CARDS:
		return "A deck can hold at most %d class cards (copies included)." % MAX_CLASS_CARDS
	if count_of(cards, card_id) >= max_copies(card_id):
		return "Maximum %d cop%s of %s." % [max_copies(card_id), "y" if max_copies(card_id) == 1 else "ies", CardDB.get_card(card_id).name]
	return ""


## All problems with a deck list. Empty array = legal, playable deck.
## With allow_incomplete = true, a deck under 50 cards is accepted (a saveable draft).
static func validate(class_id: String, cards: Array, allow_incomplete: bool = false) -> Array:
	var errors: Array = []
	if not GameConst.CLASSES.has(class_id):
		return ["Unknown class %s." % class_id]
	if cards.size() > DECK_SIZE or (cards.size() < DECK_SIZE and not allow_incomplete):
		errors.append("A deck needs exactly %d cards (has %d)." % [DECK_SIZE, cards.size()])
	if class_card_count(class_id, cards) > MAX_CLASS_CARDS:
		errors.append("Too many class cards (%d, max %d)." % [class_card_count(class_id, cards), MAX_CLASS_CARDS])
	var allowed := pool(class_id)
	var counts := {}
	for c in cards:
		counts[c] = counts.get(c, 0) + 1
	for c in counts:
		if not CardDB.has_card(c):
			errors.append("Unknown card %s." % c)
		elif not allowed.has(c):
			errors.append("%s is not available to %s." % [CardDB.get_card(c).name, class_id])
		elif counts[c] > max_copies(c):
			errors.append("Too many copies of %s (%d, max %d)." % [CardDB.get_card(c).name, counts[c], max_copies(c)])
	return errors


static func is_valid(class_id: String, cards: Array) -> bool:
	return validate(class_id, cards).is_empty()


## Sorted by cost then name, for display.
static func sorted(cards: Array) -> Array:
	var out := cards.duplicate()
	out.sort_custom(func(a, b):
		var ca := CardDB.get_card(a)
		var cb := CardDB.get_card(b)
		if ca.cost != cb.cost:
			return ca.cost < cb.cost
		return ca.name < cb.name)
	return out
