extends TestCase
## Network view encoding: perspective swap and hidden information.


func _mid_game() -> Match:
	var m := Match.create("mage", "warrior", 77, 0)
	var ais := [AIPlayer.new("normal", 0, 1), AIPlayer.new("normal", 1, 2)]
	for t in 6:
		ais[m.state.active].play_turn(m)
	return m


func test_view_hides_opponent_hand_and_decks() -> void:
	var m := _mid_game()
	var v := StateCodec.to_view(m.state, 1)
	var js := JSON.stringify(v)
	eq(v.players[0].cls, "warrior", "viewer is seat 0 in its own view")
	eq(v.players[1].cls, "mage")
	for c in v.players[1].hand:
		eq(c, StateCodec.HIDDEN, "opponent hand hidden")
	eq(v.players[1].hand.size(), m.state.players[0].hand.size(), "opponent hand size known")
	eq(v.players[0].hand, m.state.players[1].hand, "own hand visible")
	check(typeof(v.players[0].deck) == TYPE_INT and typeof(v.players[1].deck) == TYPE_INT, "decks sent as counts only")
	for id in m.state.players[0].hand:
		if not m.state.players[1].hand.has(id) and not m.state.players[0].discard.has(id) and not m.state.players[1].discard.has(id):
			check(not js.contains('"%s"' % id) or _on_board(m, id), "opponent card %s not leaked" % id)


func _on_board(m: Match, id: String) -> bool:
	for c in m.state.all_creatures():
		if c.card_id == id:
			return true
	return false


func test_round_trip_and_rules_still_work() -> void:
	var m := _mid_game()
	for viewer in 2:
		var v := StateCodec.to_view(m.state, viewer)
		var s := StateCodec.from_view(JSON.parse_string(JSON.stringify(v)))
		eq(s.players[0].bearer.hp, m.state.players[viewer].bearer.hp, "bearer hp")
		eq(s.players[1].creature_count(), m.state.players[1 - viewer].creature_count(), "enemy board")
		eq(s.active, 0 if m.state.active == viewer else 1, "active seat remapped")
		var local := Match.new(s)
		if s.active == 0:
			for a in local.legal_actions():
				check(a.type != "play" or local.state.players[0].hand[a.hand_index] != StateCodec.HIDDEN, "only own cards playable")


func test_events_redacted() -> void:
	var evs := [{"type": "draw", "player": 0, "card": "STD_001"}, {"type": "draw", "player": 1, "card": "STD_002"},
		{"type": "game_over", "winner": 1}, {"type": "play", "player": 1, "card": "STD_003"}]
	var for0 := StateCodec.events_for(evs, 0)
	eq(for0[0].card, "STD_001", "own draw visible")
	check(not for0[1].has("card"), "opponent draw hidden")
	eq(for0[3].card, "STD_003", "played cards are public")
	var for1 := StateCodec.events_for(evs, 1)
	eq(for1[0].player, 1, "seat remapped")
	check(not for1[0].has("card"), "seat 0's draw hidden from seat 1")
	eq(for1[1].card, "STD_002")
	eq(for1[2].winner, 0, "winner remapped to viewer's seat")


func test_ai_can_play_on_a_redacted_view() -> void:
	var m := _mid_game()
	var viewer := m.state.active
	var s := StateCodec.from_view(StateCodec.to_view(m.state, viewer))
	var local := Match.new(s)
	var ai := AIPlayer.new("normal", 0, 3)
	var a := ai.choose_action(local)
	check(a.has("type"), "AI chose an action from the view")
	# The action must also be legal on the real server state.
	eq(m.validate(a), "", "action valid on the authoritative state: " + str(a))
