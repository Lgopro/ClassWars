class_name PlayerState
extends RefCounted

var index: int = 0
var class_id: String = ""
var bearer: Character
var board: Array = []          # BOARD_SLOTS entries, Character or null
var hand: Array = []           # card ids
var deck: Array = []           # card ids, last element = top of deck
var discard: Array = []        # card ids
var mana: int = 0
var max_mana: int = GameConst.STARTING_MAX_MANA
var fatigue: int = 0
var turns_taken: int = 0
var ability_uses_this_turn: int = 0
var spells_cast_this_turn: int = 0


func _init() -> void:
	board.resize(GameConst.BOARD_SLOTS)
	board.fill(null)


func creatures() -> Array:
	var out: Array = []
	for c in board:
		if c != null:
			out.append(c)
	return out


func creature_count() -> int:
	return creatures().size()


func free_slot() -> int:
	for i in board.size():
		if board[i] == null:
			return i
	return -1


func free_slots() -> Array:
	var out: Array = []
	for i in board.size():
		if board[i] == null:
			out.append(i)
	return out


func slot_of(uid: int) -> int:
	for i in board.size():
		if board[i] != null and board[i].uid == uid:
			return i
	return -1


func has_guard() -> bool:
	for c in creatures():
		if c.has_kw("guard"):
			return true
	return false


func spell_power() -> int:
	var sp := 0
	for c in creatures():
		sp += c.spell_power
	return sp


func clone() -> PlayerState:
	var p := PlayerState.new()
	p.index = index
	p.class_id = class_id
	p.bearer = bearer.clone()
	for i in board.size():
		p.board[i] = board[i].clone() if board[i] != null else null
	p.hand = hand.duplicate()
	p.deck = deck.duplicate()
	p.discard = discard.duplicate()
	p.mana = mana
	p.max_mana = max_mana
	p.fatigue = fatigue
	p.turns_taken = turns_taken
	p.ability_uses_this_turn = ability_uses_this_turn
	p.spells_cast_this_turn = spells_cast_this_turn
	return p
