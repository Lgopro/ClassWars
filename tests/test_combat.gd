extends TestCase


func test_summon_places_creature_with_printed_stats() -> void:
	var m := sandbox()
	ok(m.play_card(give(m, 0, "STD_006"), 2))  # Goblin Sapper 3/2 into slot 2
	var c: Character = m.state.players[0].board[2]
	check(c != null, "creature in chosen slot")
	eq(c.attack, 3)
	eq(c.hp, 2)
	eq(c.card_id, "STD_006")
	check(c.sleeping, "summoned creatures are sleeping")
	eq(m.state.players[0].hand.size(), 0)


func test_summon_rejected_on_occupied_or_full_board() -> void:
	var m := sandbox()
	put(m, 0, "STD_001", 0)
	rejected(m.play_card(give(m, 0, "STD_002"), 0), "occupied slot")
	for i in range(1, 5):
		put(m, 0, "STD_001", i)
	m.state.players[0].hand.clear()
	rejected(m.play_card(give(m, 0, "STD_002")), "full board")
	rejected(m.play_card(0, 7), "slot out of range")


func test_new_creature_cannot_attack() -> void:
	var m := sandbox()
	ok(m.play_card(give(m, 0, "STD_006")))
	var c: Character = m.state.players[0].board[0]
	rejected(m.attack(c.uid, bearer(m, 1).uid), "summoning sickness")
	eq(bearer(m, 1).hp, 30)


func test_creature_combat_is_simultaneous() -> void:
	var m := sandbox()
	var a := put(m, 0, "STD_017")   # Ogre 6/3
	var d := put(m, 1, "STD_012")   # Tortoise 1/6 guard
	ok(m.attack(a.uid, d.uid))
	eq(d.hp, 0, "defender took 6")
	eq(a.hp, 2, "attacker took 1 back")
	eq(m.state.players[1].creature_count(), 0, "dead creature removed")
	check(m.state.players[1].discard.has("STD_012"), "dead creature in discard")


func test_damage_persists_between_turns() -> void:
	var m := sandbox()
	var a2 := put(m, 0, "STD_001")  # 1/2
	var d2 := put(m, 1, "STD_025")  # Troll 4/8
	ok(m.attack(a2.uid, d2.uid))
	eq(d2.hp, 7)
	ok(m.end_turn())
	ok(m.end_turn())
	eq(d2.hp, 7, "HP is not restored automatically")


func test_non_guard_creatures_do_not_protect_bearer() -> void:
	var m := sandbox()
	put(m, 1, "STD_001")
	put(m, 1, "STD_017")
	put(m, 1, "STD_013")
	var a := put(m, 0, "STD_013")  # 4 attack
	ok(m.attack(a.uid, bearer(m, 1).uid), "three non-Guard creatures don't block")
	eq(bearer(m, 1).hp, 26)


func test_guard_protects_bearer() -> void:
	var m := sandbox()
	var a := put(m, 0, "STD_017")   # 6/3
	var g := put(m, 1, "STD_004")   # 0/4 guard
	put(m, 1, "STD_001")
	rejected(m.attack(a.uid, bearer(m, 1).uid), "Guard protects the bearer")
	eq(bearer(m, 1).hp, 30)
	ok(m.attack(a.uid, g.uid), "kill the Guard")
	var a2 := put(m, 0, "STD_013")
	ok(m.attack(a2.uid, bearer(m, 1).uid), "no Guard left -> bearer exposed even with other creatures")
	eq(bearer(m, 1).hp, 26)


func test_guard_given_by_effect_protects_bearer() -> void:
	var m := sandbox("warrior", "mage")
	var e := put(m, 1, "STD_001")
	e.keywords["guard"] = true
	var a := put(m, 0, "STD_013")
	rejected(m.attack(a.uid, bearer(m, 1).uid))


func test_each_creature_attacks_once_per_turn() -> void:
	var m := sandbox()
	var a := put(m, 0, "STD_013")
	ok(m.attack(a.uid, bearer(m, 1).uid))
	rejected(m.attack(a.uid, bearer(m, 1).uid), "second attack")
	eq(bearer(m, 1).hp, 26)
	ok(m.end_turn())
	ok(m.end_turn())
	ok(m.attack(a.uid, bearer(m, 1).uid), "can attack again next turn")


func test_cannot_attack_own_side_or_with_enemy_creature() -> void:
	var m := sandbox()
	var a := put(m, 0, "STD_013")
	var b := put(m, 0, "STD_001")
	var e := put(m, 1, "STD_001")
	rejected(m.attack(a.uid, b.uid), "friendly target")
	rejected(m.attack(a.uid, bearer(m, 0).uid), "own bearer")
	rejected(m.attack(e.uid, a.uid), "enemy creature on my turn")
	rejected(m.attack(bearer(m, 0).uid, e.uid), "bearer cannot attack")


func test_zero_attack_creature_cannot_attack() -> void:
	var m := sandbox()
	var a := put(m, 0, "STD_004")  # 0/4
	rejected(m.attack(a.uid, bearer(m, 1).uid))


func test_shield_absorbs_before_hp() -> void:
	var m := sandbox()
	bearer(m, 1).shield = 3
	var a := put(m, 0, "STD_017")  # 6 attack
	ok(m.attack(a.uid, bearer(m, 1).uid))
	eq(bearer(m, 1).shield, 0)
	eq(bearer(m, 1).hp, 27, "6 dmg - 3 shield = 3 hp lost")


func test_shield_partial_absorb() -> void:
	var m := sandbox()
	bearer(m, 1).shield = 5
	var a := put(m, 0, "STD_013")  # 4
	ok(m.attack(a.uid, bearer(m, 1).uid))
	eq(bearer(m, 1).shield, 1)
	eq(bearer(m, 1).hp, 30)


func test_victory_when_enemy_bearer_reaches_zero() -> void:
	var m := sandbox()
	bearer(m, 1).hp = 4
	var a := put(m, 0, "STD_013")
	ok(m.attack(a.uid, bearer(m, 1).uid))
	eq(m.state.winner, 0, "player 0 wins")
	rejected(m.end_turn(), "no actions after game over")
	rejected(m.play_card(give(m, 0, "STD_001")), "no plays after game over")


func test_defeat_when_own_bearer_reaches_zero() -> void:
	var m := sandbox()
	ok(m.end_turn())
	bearer(m, 0).hp = 2
	var a := put(m, 1, "STD_013")
	ok(m.attack(a.uid, bearer(m, 0).uid))
	eq(m.state.winner, 1, "player 0 loses")


func test_simultaneous_bearer_death_is_draw() -> void:
	var m := sandbox("warlock", "warrior")
	bearer(m, 0).hp = 3
	bearer(m, 1).hp = 3
	ok(m.play_card(give(m, 0, "WLK_007"), -1, -1))  # Brimstone Storm: 3 damage to ALL characters
	eq(m.state.winner, GameConst.Winner.DRAW)


func test_spell_target_validation() -> void:
	var m := sandbox("mage", "warrior")
	var friendly := put(m, 0, "STD_001")
	var i := give(m, 0, "MAG_007")  # Blazing Orb: enemy_any
	rejected(m.play_card(i, -1, friendly.uid), "fireball at friendly")
	rejected(m.play_card(i), "fireball without a target")
	ok(m.play_card(i, -1, bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 24)
	check(m.state.players[0].discard.has("MAG_007"), "spell goes to discard")


func test_spell_without_valid_target_cannot_be_played() -> void:
	var m := sandbox("mage", "warrior")
	var i := give(m, 0, "MAG_014")  # Kindle: enemy creature
	rejected(m.play_card(i), "no enemy creatures")
	eq(m.state.players[0].mana, 10)


func test_battlecry_target_optional_when_none_exist() -> void:
	var m := sandbox()
	ok(m.play_card(give(m, 0, "STD_026")), "Sleet Wyvern with no enemy creatures")
	var e := put(m, 1, "STD_001")
	m.state.players[0].mana = 10
	rejected(m.play_card(give(m, 0, "STD_026")), "target required when one exists")
	ok(m.play_card(0, -1, e.uid))
	check(e.stunned, "stunned")


func test_damage_to_dead_or_zero_is_ignored() -> void:
	var m := sandbox()
	eq(CombatSystem.deal_damage(m.state, bearer(m, 1), 0), 0)
	eq(CombatSystem.deal_damage(m.state, bearer(m, 1), -3), 0)
	eq(bearer(m, 1).hp, 30)
