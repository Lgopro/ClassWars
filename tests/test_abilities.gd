extends TestCase


# ---------------------------------------------------------------- Archer
func test_precision_shot_deals_exactly_two_to_bearer() -> void:
	var m := sandbox("archer", "warrior")
	ok(m.use_ability())
	eq(bearer(m, 1).hp, 28)
	eq(m.state.players[0].mana, 8, "costs 2 mana")


func test_precision_shot_ignores_shield_and_creatures() -> void:
	var m := sandbox("archer", "warrior")
	bearer(m, 1).shield = 5
	put(m, 1, "STD_004")  # guard
	put(m, 1, "STD_012")  # guard
	ok(m.use_ability())
	eq(bearer(m, 1).hp, 28, "hits bearer through guards")
	eq(bearer(m, 1).shield, 5, "shield untouched")
	for c in m.state.players[1].creatures():
		eq(c.hp, c.max_hp, "creatures untouched")


func test_precision_shot_takes_no_target() -> void:
	var m := sandbox("archer", "warrior")
	var e := put(m, 1, "STD_001")
	m.use_ability(e.uid)
	eq(e.hp, 2, "cannot target creatures")
	eq(bearer(m, 1).hp, 28, "still hits the bearer")


# ---------------------------------------------------------------- Mage
func test_arcane_spark_needs_a_target() -> void:
	var m := sandbox("mage", "warrior")
	rejected(m.use_ability(), "no target")
	eq(m.state.players[0].mana, 10, "no mana spent")


func test_arcane_spark_damages_enemy_bearer_through_guard() -> void:
	var m := sandbox("mage", "warrior")
	put(m, 1, "STD_004")  # guard
	ok(m.use_ability(bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 29, "1 damage, ignores Guard")
	eq(m.state.players[0].mana, 8, "costs 2 mana")
	rejected(m.use_ability(bearer(m, 1).uid), "once per turn")


func test_arcane_spark_damages_enemy_creature_only_that_one() -> void:
	var m := sandbox("mage", "warrior")
	var e := put(m, 1, "STD_018")   # 3/5
	var e2 := put(m, 1, "STD_012")  # 1/6
	var f := put(m, 0, "STD_012")
	ok(m.use_ability(e.uid))
	eq(e.hp, 4)
	eq(e2.hp, 6, "other enemy untouched")
	eq(f.hp, 6, "friendly untouched")
	eq(bearer(m, 0).hp, 30, "own bearer untouched")
	eq(bearer(m, 1).hp, 30, "enemy bearer untouched")


func test_arcane_spark_kills_one_hp_creature() -> void:
	var m := sandbox("mage", "warrior")
	put(m, 1, "STD_002")  # 2/1
	ok(m.use_ability(m.state.players[1].creatures()[0].uid))
	eq(m.state.players[1].creature_count(), 0)


func test_arcane_spark_damage_respects_shield_and_barrier() -> void:
	var m := sandbox("mage", "warrior")
	bearer(m, 1).shield = 1
	ok(m.use_ability(bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 30, "shield absorbed")
	eq(bearer(m, 1).shield, 0)
	ok(m.end_turn())
	ok(m.end_turn())
	var b := put(m, 1, "STD_011")  # Bubble Sprite 2/1 barrier
	ok(m.use_ability(b.uid))
	eq(b.hp, 1, "barrier absorbed")
	check(not b.has_kw("barrier"), "barrier consumed")


func test_arcane_spark_shields_friendly_creature() -> void:
	var m := sandbox("mage", "warrior")
	var f := put(m, 0, "STD_012")  # 1/6
	ok(m.use_ability(f.uid))
	eq(f.shield, 1, "+1 shield")
	eq(f.hp, 6, "no damage to ally")
	# The shield absorbs the next damage to that creature.
	ok(m.end_turn())
	var e := put(m, 1, "STD_018")  # 3/5
	e.sleeping = false
	ok(m.attack(e.uid, f.uid))
	eq(f.shield, 0)
	eq(f.hp, 4, "3 damage - 1 shield = 2")


func test_arcane_spark_shields_own_bearer() -> void:
	var m := sandbox("mage", "warrior")
	ok(m.use_ability(bearer(m, 0).uid))
	eq(bearer(m, 0).shield, 1)
	eq(bearer(m, 0).hp, 30)


func test_arcane_spark_cannot_target_enemy_elusive() -> void:
	var m := sandbox("mage", "warrior")
	var el := put(m, 1, "GEN_003")
	rejected(m.use_ability(el.uid), "elusive enemy")
	var own := put(m, 0, "GEN_003")
	ok(m.use_ability(own.uid))
	eq(own.shield, 1, "own Elusive creature can be shielded")


# ---------------------------------------------------------------- Warrior
func test_iron_defense_shields_stack_across_turns() -> void:
	var m := sandbox("warrior", "mage")
	for i in 3:
		ok(m.use_ability())
		ok(m.end_turn())
		ok(m.end_turn())
	eq(bearer(m, 0).shield, 3, "3 activations = 3 shield")


func test_iron_defense_shield_consumed_not_regenerated() -> void:
	var m := sandbox("warrior", "mage")
	bearer(m, 0).shield = 2
	ok(m.end_turn())
	var a := put(m, 1, "STD_013")  # 4 attack
	ok(m.attack(a.uid, bearer(m, 0).uid))
	eq(bearer(m, 0).shield, 0)
	eq(bearer(m, 0).hp, 28)
	ok(m.end_turn())
	eq(bearer(m, 0).shield, 0, "shields don't regenerate")


# ---------------------------------------------------------------- Warlock
func test_dark_knowledge_draws_and_costs_hp() -> void:
	var m := sandbox("warlock", "mage")
	var top: String = m.state.players[0].deck.back()
	ok(m.use_ability())
	eq(bearer(m, 0).hp, 28)
	eq(m.state.players[0].hand, [top])
	eq(m.state.players[0].mana, 8)


func test_dark_knowledge_multiple_times_per_turn() -> void:
	var m := sandbox("warlock", "mage")
	for i in 5:
		ok(m.use_ability(), "use %d" % i)
	eq(bearer(m, 0).hp, 20)
	eq(m.state.players[0].hand.size(), 5)
	rejected(m.use_ability(), "out of mana")


func test_dark_knowledge_blocked_at_two_hp_or_less() -> void:
	var m := sandbox("warlock", "mage")
	bearer(m, 0).hp = 2
	rejected(m.use_ability(), "2 HP would be fatal")
	bearer(m, 0).hp = 1
	rejected(m.use_ability(), "1 HP")
	eq(m.state.players[0].hand.size(), 0)
	bearer(m, 0).hp = 3
	ok(m.use_ability(), "3 HP is allowed")
	eq(bearer(m, 0).hp, 1)
	eq(m.state.winner, -1)


func test_dark_knowledge_hp_cost_ignores_shield() -> void:
	var m := sandbox("warlock", "mage")
	bearer(m, 0).shield = 4
	ok(m.use_ability())
	eq(bearer(m, 0).hp, 28)
	eq(bearer(m, 0).shield, 4)


# ---------------------------------------------------------------- Alchemist
func test_transmutation_costs_one_more() -> void:
	var m := sandbox("alchemist", "mage")
	var c := put(m, 0, "STD_013")  # cost 3
	ok(m.use_ability(c.uid))
	var n: Character = m.state.players[0].board[0]
	check(n != null and n.uid != c.uid, "replaced by a new creature")
	var card := CardDB.get_card(n.card_id)
	eq(card.cost, 4, "exactly 1 more mana")
	eq(n.hp, card.hp, "printed HP")
	eq(n.attack, card.attack, "printed attack")
	check(CardDB.creature_pool("alchemist").has(n.card_id), "from Alchemist pool")
	eq(m.state.players[0].mana, 9, "costs 1 mana")


func test_transmutation_every_cost_and_damaged_creature() -> void:
	for cost in range(1, 10):
		var m := sandbox("alchemist", "mage")
		var id: String = CardDB.pool_with_cost("alchemist", cost)[0]
		var c := put(m, 0, id)
		c.hp = 1
		c.attack += 3
		ok(m.use_ability(c.uid), "cost %d" % cost)
		var n: Character = m.state.players[0].board[0]
		var card := CardDB.get_card(n.card_id)
		eq(card.cost, cost + 1)
		eq(n.hp, card.hp, "new printed HP, damage gone")
		eq(n.attack, card.attack, "old buffs gone")


func test_transmutation_rejects_cost_ten() -> void:
	var m := sandbox("alchemist", "mage")
	var c := put(m, 0, "ALC_019")  # 10 cost
	rejected(m.use_ability(c.uid))
	eq(m.state.players[0].board[0].card_id, "ALC_019")
	eq(m.state.players[0].mana, 10)


func test_transmutation_requires_friendly_creature() -> void:
	var m := sandbox("alchemist", "mage")
	rejected(m.use_ability(), "no creatures")
	var e := put(m, 1, "STD_013")
	rejected(m.use_ability(e.uid), "enemy creature")
	rejected(m.use_ability(bearer(m, 0).uid), "bearer")
	eq(m.state.players[1].board[0].card_id, "STD_013")


func test_transmuted_creature_enters_fresh_and_fires_trigger() -> void:
	var m := sandbox("alchemist", "mage")
	var c := put(m, 0, "STD_015")  # cost 3 -> 4
	ok(m.use_ability(c.uid))
	var n: Character = m.state.players[0].board[0]
	check(n.sleeping, "transformed creature can't attack this turn")
	# Quicksilver Golem gains Charge when transmuted into.
	var m2 := sandbox("alchemist", "mage")
	var golem := EffectSystem.make_creature(m2.state, "ALC_006", 0)
	m2.state.players[0].board[0] = golem
	EffectSystem.run_character_trigger(m2.state, golem, "transmuted")
	check(golem.has_kw("charge"), "transmuted trigger fired")


func test_transmutation_of_token() -> void:
	var m := sandbox("alchemist", "mage")
	var t := put(m, 0, "TKN_SLIME")
	ok(m.use_ability(t.uid))
	eq(CardDB.get_card(m.state.players[0].board[0].card_id).cost, 1)


# ---------------------------------------------------------------- Cleric
func test_divine_healing_restores_two() -> void:
	var m := sandbox("cleric", "mage")
	bearer(m, 0).hp = 20
	ok(m.use_ability(bearer(m, 0).uid))
	eq(bearer(m, 0).hp, 22)


func test_divine_healing_cannot_exceed_max() -> void:
	var m := sandbox("cleric", "mage")
	bearer(m, 0).hp = 29
	ok(m.use_ability(bearer(m, 0).uid))
	eq(bearer(m, 0).hp, 30)
	ok(m.end_turn())
	ok(m.end_turn())
	rejected(m.use_ability(bearer(m, 0).uid), "already at max HP")


func test_divine_healing_friendly_creature_only() -> void:
	var m := sandbox("cleric", "mage")
	var f := put(m, 0, "STD_012")  # 1/6
	f.hp = 2
	var e := put(m, 1, "STD_012")
	e.hp = 2
	bearer(m, 1).hp = 10
	rejected(m.use_ability(e.uid), "enemy creature")
	rejected(m.use_ability(bearer(m, 1).uid), "enemy bearer")
	eq(e.hp, 2)
	eq(bearer(m, 1).hp, 10)
	ok(m.use_ability(f.uid))
	eq(f.hp, 4)


func test_divine_healing_needs_target() -> void:
	var m := sandbox("cleric", "mage")
	rejected(m.use_ability(), "nothing damaged")
	eq(m.state.players[0].mana, 10)


# ---------------------------------------------------------------- general
func test_abilities_only_on_own_turn() -> void:
	var m := sandbox("archer", "warrior")
	check(AbilitySystem.activate(m.state, 1, -1) != "", "seat 1 cannot act on seat 0's turn")
	check(m.perform({"type": "ability"}).ok, "seat 0 can")
	eq(bearer(m, 0).hp, 30)
	eq(bearer(m, 1).hp, 28)


func test_own_ability_triggers() -> void:
	var m := sandbox("archer", "warrior")
	var s := put(m, 0, "ARC_009")  # Sharpshooter +1 attack after ability
	put(m, 0, "ARC_012")           # Quiver Master adds Quick Arrow
	ok(m.use_ability())
	eq(s.attack, 4)
	check(m.state.players[0].hand.has("TKN_QUICK_ARROW"), "quick arrow added")
