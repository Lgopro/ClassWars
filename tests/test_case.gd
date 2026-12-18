class_name TestCase
extends RefCounted
## Minimal assertion helpers for the headless test runner.

var failures: Array = []
var current: String = ""


func check(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func eq(actual, expected, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: %s expected <%s> got <%s>" % [current, msg, str(expected), str(actual)])


func ok(result: Dictionary, msg: String = "") -> void:
	if not result.get("ok", false):
		failures.append("%s: %s action failed: %s" % [current, msg, result.get("error", "")])


func rejected(result: Dictionary, msg: String = "") -> void:
	if result.get("ok", false):
		failures.append("%s: %s action should have been rejected" % [current, msg])


# ---------------------------------------------------------------- fixtures

## A match where seat 0 acts first. Hands/decks/boards are left as dealt.
func new_match(c0: String = "warrior", c1: String = "mage", seed_value: int = 1234) -> Match:
	return Match.create(c0, c1, seed_value, 0)


## Clears hands and boards and gives both players plenty of mana: a clean sandbox.
func sandbox(c0: String = "warrior", c1: String = "mage") -> Match:
	var m := new_match(c0, c1)
	for p in m.state.players:
		p.hand.clear()
		for i in p.board.size():
			p.board[i] = null
		p.max_mana = 10
		p.mana = 10
	m.state.take_events()
	return m


## Puts a creature directly on the board, ready to attack.
func put(m: Match, player: int, card_id: String, slot: int = -1, ready: bool = true) -> Character:
	var p: PlayerState = m.state.players[player]
	var s := slot if slot >= 0 else p.free_slot()
	var c := EffectSystem.place_creature(m.state, card_id, player, s)
	c.sleeping = not ready
	return c


func give(m: Match, player: int, card_id: String) -> int:
	m.state.players[player].hand.append(card_id)
	return m.state.players[player].hand.size() - 1


func bearer(m: Match, player: int) -> Character:
	return m.state.players[player].bearer
