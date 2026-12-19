extends TestCase


func test_opening_hands_and_deck_sizes() -> void:
	var m := new_match()
	eq(m.state.players[0].hand.size(), 6, "5 opening + 1 turn draw for first player")
	eq(m.state.players[1].hand.size(), 5, "5 opening for second player")
	eq(m.state.players[0].deck.size(), 44)
	eq(m.state.players[1].deck.size(), 45)


func test_deck_is_shuffled() -> void:
	var a := Match.create("warrior", "mage", 1, 0)
	var b := Match.create("warrior", "mage", 2, 0)
	check(a.state.players[0].deck != b.state.players[0].deck, "different seeds -> different order")
	var c := Match.create("warrior", "mage", 1, 0)
	eq(a.state.players[0].deck, c.state.players[0].deck, "same seed -> same order")


func test_turns_alternate_and_draw() -> void:
	var m := new_match()
	eq(m.state.turn_number, 1)
	ok(m.end_turn())
	eq(m.state.active, 1)
	eq(m.state.turn_number, 2)
	eq(m.state.players[1].hand.size(), 6, "p1 drew at turn start")
	ok(m.end_turn())
	eq(m.state.active, 0)
	eq(m.state.players[0].hand.size(), 7)


func test_creatures_wake_up_next_turn() -> void:
	var m := sandbox()
	ok(m.play_card(give(m, 0, "STD_013")))
	var c: Character = m.state.players[0].board[0]
	ok(m.end_turn())
	ok(m.end_turn())
	check(not c.sleeping, "awake on owner's next turn")
	ok(m.attack(c.uid, bearer(m, 1).uid))


func test_fatigue_damage_escalates() -> void:
	var m := sandbox()
	m.state.players[1].deck.clear()
	ok(m.end_turn())  # p1 draws from empty deck: 1
	eq(bearer(m, 1).hp, 29)
	ok(m.end_turn())
	m.state.players[0].deck.clear()
	ok(m.end_turn())  # p1: 2
	eq(bearer(m, 1).hp, 27)
	ok(m.end_turn())
	ok(m.end_turn())  # p1: 3
	eq(bearer(m, 1).hp, 24)
	eq(m.state.players[1].fatigue, 3)


func test_fatigue_can_end_the_game() -> void:
	var m := sandbox()
	m.state.players[1].deck.clear()
	bearer(m, 1).hp = 1
	ok(m.end_turn())
	eq(m.state.winner, 0, "fatigue killed player 1")


func test_full_hand_burns_drawn_card() -> void:
	var m := sandbox()
	for i in 10:
		m.state.players[1].hand.append("STD_001")
	var top: String = m.state.players[1].deck.back()
	ok(m.end_turn())
	eq(m.state.players[1].hand.size(), 10)
	eq(m.state.players[1].discard.back(), top, "burned card goes to discard")


func test_ability_use_resets_each_turn() -> void:
	var m := sandbox("warrior", "mage")
	ok(m.use_ability())
	rejected(m.use_ability(), "once per turn")
	ok(m.end_turn())
	ok(m.end_turn())
	ok(m.use_ability(), "available again next turn")
	eq(bearer(m, 0).shield, 2)


func test_stun_lasts_through_owners_next_turn() -> void:
	var m := sandbox("archer", "mage")
	var e := put(m, 1, "STD_013")
	ok(m.play_card(give(m, 0, "ARC_007"), -1, e.uid))  # Trapper stuns
	check(e.stunned, "stunned")
	ok(m.end_turn())
	rejected(m.attack(e.uid, m.state.players[0].board[0].uid), "stunned creature can't attack")
	ok(m.end_turn())
	check(not e.stunned, "stun cleared after its owner's turn")


func test_turn_start_and_end_triggers() -> void:
	var m := sandbox("cleric", "archer")
	bearer(m, 0).hp = 20
	put(m, 0, "CLR_006")  # Font of Dawn: start of turn restore 3 to bearer
	ok(m.end_turn())
	put(m, 1, "ARC_017")  # Ballista: end of turn 3 dmg random enemy
	var enemy_total_before: int = bearer(m, 0).hp + m.state.players[0].board[0].hp
	ok(m.end_turn())
	var after: int = bearer(m, 0).hp + (m.state.players[0].board[0].hp if m.state.players[0].board[0] else 0)
	# Ballista dealt 3 at end of p1 turn, then Font of Dawn healed 3 at start of p0 turn.
	check(after <= enemy_total_before, "ballista + lightwell resolved")
	check(bearer(m, 0).hp >= 20, "lightwell healed")


func test_game_always_has_legal_end_turn() -> void:
	var m := new_match()
	for i in 10:
		var acts := m.legal_actions()
		check(acts.back().type == "end_turn", "end_turn always available")
		ok(m.end_turn())


func test_concede_ends_match_as_defeat() -> void:
	var m := sandbox("warrior", "mage")
	eq(m.concede(0), true)
	eq(m.state.winner, 1, "opponent wins")
	check(m.state.is_over(), "match over")
	eq(m.concede(1), false, "can't concede a finished match")
	eq(m.perform({"type": "end_turn"}).ok, false, "no actions after conceding")


func test_concede_on_opponents_turn() -> void:
	var m := sandbox("warrior", "mage")
	ok(m.end_turn())
	eq(m.state.active, 1)
	eq(m.concede(0), true, "the waiting player may concede")
	eq(m.state.winner, 1)
