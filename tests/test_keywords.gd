extends TestCase


func test_charge_attacks_immediately() -> void:
	var m := sandbox()
	ok(m.play_card(give(m, 0, "STD_008")))  # Swift Courser 2/1 charge
	var c: Character = m.state.players[0].board[0]
	ok(m.attack(c.uid, bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 28)


func test_guard_must_be_attacked_first() -> void:
	var m := sandbox()
	var a := put(m, 0, "STD_017")
	var plain := put(m, 1, "STD_013")
	var g := put(m, 1, "STD_004")
	rejected(m.attack(a.uid, plain.uid), "must hit guard")
	ok(m.attack(a.uid, g.uid))
	var a2 := put(m, 0, "STD_013")
	ok(m.attack(a2.uid, plain.uid), "guard gone")


func test_barrier_blocks_one_hit() -> void:
	var m := sandbox()
	var b := put(m, 1, "STD_011")  # 2/1 barrier
	var a := put(m, 0, "STD_017")
	ok(m.attack(a.uid, b.uid))
	eq(b.hp, 1)
	check(not b.has_kw("barrier"))
	eq(a.hp, 1, "barrier creature still hits back")


func test_lifesteal_heals_bearer() -> void:
	var m := sandbox()
	bearer(m, 0).hp = 20
	var a := put(m, 0, "STD_019")  # Bat 3/4 lifesteal
	ok(m.attack(a.uid, bearer(m, 1).uid))
	eq(bearer(m, 0).hp, 23)
	eq(bearer(m, 1).hp, 27)


func test_lifesteal_respects_max_hp() -> void:
	var m := sandbox()
	bearer(m, 0).hp = 29
	var a := put(m, 0, "STD_019")
	ok(m.attack(a.uid, bearer(m, 1).uid))
	eq(bearer(m, 0).hp, 30)


func test_marksman_cannot_bypass_guard() -> void:
	var m := sandbox("archer", "warrior")
	var g := put(m, 1, "STD_004")
	var r := put(m, 0, "ARC_004")  # Forest Ranger marksman 2/3
	var res := m.perform({"type": "attack", "attacker": r.uid, "target": bearer(m, 1).uid})
	eq(res.ok, false, "marksman blocked by guard")
	eq(res.error, "The enemy bearer is protected by a Guard creature.")
	eq(bearer(m, 1).hp, 30)
	ok(m.attack(r.uid, g.uid))


func test_marksman_extra_damage_to_bearer() -> void:
	var m := sandbox("archer", "warrior")
	var r := put(m, 0, "ARC_004")  # Forest Ranger 2 attack -> 3 to bearer
	ok(m.attack(r.uid, bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 27)


func test_marksman_no_bonus_against_creatures() -> void:
	var m := sandbox("archer", "warrior")
	var r := put(m, 0, "ARC_004")
	var t := put(m, 1, "STD_025")  # Troll 4/8 guard
	ok(m.attack(r.uid, t.uid))
	eq(t.hp, 6)


func test_precision_shot_still_ignores_guard() -> void:
	var m := sandbox("archer", "warrior")
	put(m, 1, "STD_004")
	var res := m.perform({"type": "ability", "target": -1})
	eq(res.ok, true, "precision shot allowed past guard")
	eq(bearer(m, 1).hp, 28)


func test_venom_destroys_damaged_creature() -> void:
	var m := sandbox()
	var v := put(m, 0, "STD_009")  # Cave Spider 1/2 venom
	var big := put(m, 1, "STD_025")  # Troll 4/8 guard
	ok(m.attack(v.uid, big.uid))
	eq(m.state.players[1].creature_count(), 0, "troll destroyed by venom")


func test_venom_does_not_affect_bearer() -> void:
	var m := sandbox()
	var v := put(m, 0, "STD_009")
	ok(m.attack(v.uid, bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 29)
	eq(m.state.winner, -1)


func test_venom_blocked_by_barrier() -> void:
	var m := sandbox()
	var v := put(m, 0, "STD_009")
	var b := put(m, 1, "STD_011")
	ok(m.attack(v.uid, b.uid))
	eq(m.state.players[1].creature_count(), 1, "barrier prevented venom")


func test_windfury_attacks_twice() -> void:
	var m := sandbox()
	var w := put(m, 0, "GEN_011")  # Rapier Duelist 1/3 windfury
	ok(m.attack(w.uid, bearer(m, 1).uid))
	ok(m.attack(w.uid, bearer(m, 1).uid), "second attack")
	rejected(m.attack(w.uid, bearer(m, 1).uid), "no third attack")
	eq(bearer(m, 1).hp, 28)
	var acts := m.legal_actions()
	for a in acts:
		check(not (a.type == "attack" and a.attacker == w.uid), "no attack offered after two")


func test_elusive_cannot_be_targeted_by_enemy() -> void:
	var m := sandbox("mage", "warrior")
	var e := put(m, 1, "GEN_013")  # Ash Crow elusive
	var plain := put(m, 1, "STD_001")
	var i := give(m, 0, "MAG_007")  # Blazing Orb
	rejected(m.play_card(i, -1, e.uid), "elusive can't be chosen by enemy spell")
	check(not m.card_targets(0, "MAG_007").has(e.uid))
	check(m.card_targets(0, "MAG_007").has(plain.uid))
	var a := put(m, 0, "STD_013")
	ok(m.attack(a.uid, e.uid), "elusive can still be attacked")
	rejected(m.use_ability(e.uid), "elusive can't be chosen by the enemy's Arcane Spark")
	ok(m.play_card(give(m, 0, "MAG_012")), "AoE still hits")
	check(e.is_dead() or e.hp < e.max_hp, "Inferno Wave hit the elusive creature")


func test_elusive_targetable_by_owner() -> void:
	var m := sandbox("warrior", "mage")
	var f := put(m, 0, "GEN_013")
	check(m.card_targets(0, "STD_016").has(f.uid), "own elusive creature can be buffed")


func test_silence_removes_keywords_and_triggers() -> void:
	var m := sandbox("mage", "warrior")
	var g := put(m, 1, "STD_029")    # Bone Colossus: death summons skeletons
	var t := put(m, 1, "STD_004")    # guard
	ok(m.play_card(give(m, 0, "GEN_007"), -1, t.uid))  # Nullifying Dart
	check(not t.has_kw("guard"), "guard removed")
	check(t.silenced)
	var a := put(m, 0, "STD_013")
	ok(m.attack(a.uid, bearer(m, 1).uid), "silenced guard no longer protects")
	ok(m.play_card(give(m, 0, "GEN_007"), -1, g.uid))
	CombatSystem.destroy(m.state, g)
	CombatSystem.resolve_deaths(m.state)
	eq(m.state.players[1].creature_count(), 1, "silenced deathrattle did not fire")


func test_take_control() -> void:
	var m := sandbox("warrior", "mage")
	var e := put(m, 1, "STD_025")
	ok(m.play_card(give(m, 0, "GEN_096"), -1, e.uid))
	eq(e.owner, 0, "stolen")
	eq(m.state.players[1].creature_count(), 0)
	eq(m.state.players[0].creature_count(), 2)
	check(e.sleeping, "can't attack the turn it is taken")
	ok(m.end_turn())
	ok(m.end_turn())
	ok(m.attack(e.uid, bearer(m, 1).uid), "attacks for its new owner")


func test_take_control_full_board_fizzles() -> void:
	var m := sandbox("warrior", "mage")
	for i in 4:
		put(m, 0, "STD_001")
	var e := put(m, 1, "STD_025")
	ok(m.play_card(give(m, 0, "GEN_096"), -1, e.uid))  # Puppeteer takes the 5th slot
	eq(e.owner, 1, "no room: stays with the enemy")


func test_damaged_trigger() -> void:
	var m := sandbox()
	var t := put(m, 1, "GEN_014")  # Rage Goblin 1/3: survives damage -> +2 attack
	var a := put(m, 0, "STD_001")
	ok(m.attack(a.uid, t.uid))
	eq(t.attack, 3, "enraged")
	CombatSystem.deal_damage(m.state, t, 5)
	CombatSystem.resolve_deaths(m.state)
	eq(m.state.players[1].creature_count(), 0, "no trigger when it dies")


func test_damaged_trigger_chain_terminates() -> void:
	var m := sandbox()
	for i in 3:
		put(m, 0, "GEN_051")  # Thornwall: survives damage -> 1 damage to random enemy
		if i < 2:
			put(m, 1, "GEN_051")
	ok(m.play_card(give(m, 0, "GEN_023")))  # Spark Shower: 1 to all creatures
	check(m.state.events.size() > 0, "resolved")
