extends TestCase


func test_first_turn_has_one_mana() -> void:
	var m := new_match()
	eq(m.state.active, 0)
	eq(m.state.players[0].max_mana, 1, "first player max mana")
	eq(m.state.players[0].mana, 1, "first player mana")
	eq(m.state.players[1].max_mana, 1, "second player starts at 1 max")


func test_mana_grows_each_own_turn() -> void:
	var m := new_match()
	ok(m.end_turn())
	eq(m.state.players[1].max_mana, 1, "p1 first turn")
	ok(m.end_turn())
	eq(m.state.players[0].max_mana, 2, "p0 second turn")
	eq(m.state.players[0].mana, 2)
	ok(m.end_turn())
	eq(m.state.players[1].max_mana, 2, "p1 second turn")


func test_mana_caps_at_ten() -> void:
	var m := new_match()
	for i in 30:
		ok(m.end_turn())
	eq(m.state.players[0].max_mana, 10)
	eq(m.state.players[1].max_mana, 10)


func test_mana_fully_restored_at_turn_start() -> void:
	var m := sandbox()
	m.state.players[0].max_mana = 5
	m.state.players[0].mana = 0
	ok(m.end_turn())
	ok(m.end_turn())
	eq(m.state.players[0].mana, 6, "restored to new max")


func test_cannot_spend_more_than_available() -> void:
	var m := sandbox()
	m.state.players[0].mana = 3
	var i := give(m, 0, "STD_017")  # Stonefist Brute, cost 4
	rejected(m.play_card(i), "4-cost card with 3 mana")
	eq(m.state.players[0].mana, 3, "mana unchanged")
	eq(m.state.players[0].hand.size(), 1, "card stays in hand")
	eq(m.state.players[0].creature_count(), 0)


func test_summoning_consumes_exact_cost() -> void:
	var m := sandbox()
	m.state.players[0].mana = 4
	ok(m.play_card(give(m, 0, "STD_017")))
	eq(m.state.players[0].mana, 0)
	m.state.players[0].mana = 5
	ok(m.play_card(give(m, 0, "STD_013")))  # cost 3
	eq(m.state.players[0].mana, 2)


func test_ability_consumes_mana_and_requires_it() -> void:
	var m := sandbox("warrior", "mage")
	m.state.players[0].mana = 1
	rejected(m.use_ability(), "Iron Defense with 1 mana")
	eq(bearer(m, 0).shield, 0)
	m.state.players[0].mana = 2
	ok(m.use_ability())
	eq(m.state.players[0].mana, 0)
	eq(bearer(m, 0).shield, 1)


func test_temporary_mana_respects_cap() -> void:
	var m := sandbox()
	ManaSystem.gain(m.state, m.state.players[0], 5)
	eq(m.state.players[0].mana, 10, "cannot exceed 10")
