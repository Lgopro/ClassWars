class_name GameState
extends RefCounted
## Complete, cloneable state of a match. Contains no logic beyond lookups.

var players: Array = []        # [PlayerState, PlayerState]
var active: int = 0
var turn_number: int = 0
var winner: int = GameConst.Winner.NONE
var rng := RandomNumberGenerator.new()
var next_uid: int = 1
var events: Array = []
var record_events: bool = true
var trigger_depth: int = 0


func opponent(p: int) -> int:
	return 1 - p


func is_over() -> bool:
	return winner != GameConst.Winner.NONE


func new_uid() -> int:
	next_uid += 1
	return next_uid - 1


func get_character(uid: int) -> Character:
	if uid < 0:
		return null
	for p in players:
		if p.bearer.uid == uid:
			return p.bearer
		for c in p.board:
			if c != null and c.uid == uid:
				return c
	return null


func all_characters() -> Array:
	var out: Array = []
	for p in players:
		out.append(p.bearer)
		out.append_array(p.creatures())
	return out


func all_creatures() -> Array:
	var out: Array = []
	for p in players:
		out.append_array(p.creatures())
	return out


func emit(type: String, data: Dictionary = {}) -> void:
	if not record_events:
		return
	var e := data.duplicate()
	e["type"] = type
	events.append(e)


func take_events() -> Array:
	var e := events
	events = []
	return e


func clone() -> GameState:
	var s := GameState.new()
	for p in players:
		s.players.append(p.clone())
	s.active = active
	s.turn_number = turn_number
	s.winner = winner
	s.rng.seed = rng.seed
	s.rng.state = rng.state
	s.next_uid = next_uid
	s.record_events = false
	return s
