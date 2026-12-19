extends TestCase


func test_database_is_valid() -> void:
	var errors := CardDB.validate()
	for e in errors:
		check(false, e)
	eq(errors.size(), 0, "validation errors")


func test_collection_sizes() -> void:
	eq(CardDB.standard_ids().size(), 30, "standard cards")
	var total := 0
	for cls in GameConst.CLASSES:
		eq(CardDB.class_ids(cls).size(), 20, cls)
		total += CardDB.class_ids(cls).size()
	eq(total, 120, "class-specific cards")


func test_expansion_cards() -> void:
	eq(CardDB.general_ids().size(), 130, "30 core + 100 expansion general cards")
	var costs := {}
	for id in CardDB.general_ids():
		var c := CardDB.get_card(id)
		if c.get("set", "core") == "expansion":
			check(c.cost >= 1 and c.cost <= 10, id + " cost 1-10")
			costs[c.cost] = true
	for k in range(1, 11):
		check(costs.has(k), "an expansion card costs %d" % k)
	for cls in GameConst.CLASSES:
		for id in CardDB.deck_list(cls):
			check(CardDB.get_card(id).get("set", "core") == "core", "normal deck has only core cards")
		eq(DeckRules.pool(cls).size(), 150, cls + " custom pool = 130 general + 20 class")


func test_unique_ids_and_names() -> void:
	var names := {}
	for id in CardDB.load_order:
		var c := CardDB.get_card(id)
		check(not names.has(c.name) or c["class"] == "token", "duplicate name " + c.name)
		names[c.name] = true


func test_deck_composition() -> void:
	for cls in GameConst.CLASSES:
		var deck := CardDB.deck_list(cls)
		eq(deck.size(), 50, cls + " deck size")
		var std := 0
		var own := 0
		for id in deck:
			var c := CardDB.get_card(id)
			if c["class"] == "neutral":
				std += 1
			elif c["class"] == cls:
				own += 1
		eq(std, 30, cls + " standard count")
		eq(own, 20, cls + " class count")
		var m := Match.create(cls, "mage", 5, 0)
		var p: PlayerState = m.state.players[0]
		eq(p.deck.size() + p.hand.size(), 50, cls + " match deck")


func test_standard_costs_in_range() -> void:
	for id in CardDB.standard_ids():
		var c := CardDB.get_card(id)
		check(c.cost >= 1 and c.cost <= 8, id + " cost")


func test_alchemist_pool_covers_every_cost() -> void:
	for cost in range(1, 11):
		check(not CardDB.pool_with_cost("alchemist", cost).is_empty(), "cost %d" % cost)


func _rich_sandbox(cls: String) -> Match:
	var m := sandbox(cls, "warrior")
	bearer(m, 0).hp = 20
	bearer(m, 1).hp = 25
	var f := put(m, 0, "STD_012")
	f.hp = 3
	put(m, 0, "STD_006")
	put(m, 1, "STD_013")
	put(m, 1, "STD_018")
	for i in 5:
		m.state.players[0].hand.append("STD_001")
	return m


func _signature(s: GameState) -> String:
	var parts: Array = []
	for p in s.players:
		parts.append("%d/%d/%d|%d|%d|%d|%d" % [p.bearer.hp, p.bearer.shield, p.mana, p.hand.size(), p.deck.size(), p.discard.size(), p.fatigue])
		for c in p.board:
			parts.append("-" if c == null else "%s:%d/%d/%d:%s:%s" % [c.card_id, c.attack, c.hp, c.max_hp, str(c.keywords.keys()), str(c.stunned)])
	return ",".join(parts)


## Every card in every deck can be played in a typical board state, every legal
## variant resolves without error, and every play changes the game state.
func test_every_card_playable_with_every_target() -> void:
	var count := 0
	for cls in GameConst.CLASSES:
		var ids: Array = CardDB.class_ids(cls) + (CardDB.general_ids() if cls == "warrior" else CardDB.standard_ids())
		for id in ids:
			var m := _rich_sandbox(cls)
			m.state.players[0].hand.push_front(id)
			var plays: Array = []
			for a in m.legal_actions():
				if a.type == "play" and a.hand_index == 0:
					plays.append(a)
			check(not plays.is_empty(), "%s (%s) has no legal play" % [id, cls])
			for a in plays:
				var sim := m.clone()
				var before := _signature(sim.state)
				var r := sim.perform(a)
				ok(r, "%s %s" % [id, str(a)])
				check(_signature(sim.state) != before, "%s had no effect" % id)
				count += 1
	check(count > 450, "played %d variants" % count)


## Every non-play trigger on every creature can fire without errors.
func test_every_trigger_resolves() -> void:
	for id in CardDB.load_order:
		var card := CardDB.get_card(id)
		if card.type != "creature":
			continue
		for e in card.effects:
			var trig: String = e.trigger
			if trig == "play":
				continue
			var cls: String = card["class"] if GameConst.CLASSES.has(card["class"]) else "warrior"
			var m := _rich_sandbox(cls)
			var c := put(m, 0, id)
			match trig:
				"death":
					CombatSystem.destroy(m.state, c)
					CombatSystem.resolve_deaths(m.state)
				"attack":
					m.state.players[1].board = [null, null, null, null, null]
					if c.attack > 0:
						ok(m.attack(c.uid, bearer(m, 1).uid), id + " attack")
				"friendly_healed":
					CombatSystem.heal(m.state, bearer(m, 0), 2)
				"transmuted":
					EffectSystem.run_character_trigger(m.state, c, "transmuted")
				"turn_start", "turn_end", "own_ability", "spell_cast":
					EffectSystem.fire_trigger(m.state, trig, 0)
			CombatSystem.resolve_deaths(m.state)
			check(m.state.events.size() > 0, "%s %s produced events" % [id, trig])


# ---------------------------------------------------------------- specific card behaviour

func test_shield_bash_uses_shield_value() -> void:
	var m := sandbox("warrior", "mage")
	bearer(m, 0).shield = 4
	var e := put(m, 1, "STD_025")  # 4/8
	ok(m.play_card(give(m, 0, "WAR_002"), -1, e.uid))
	eq(e.hp, 4)
	eq(bearer(m, 0).shield, 4, "shield not consumed")


func test_combustion_combo() -> void:
	var m := sandbox("mage", "warrior")
	var e := put(m, 1, "STD_025")
	ok(m.play_card(give(m, 0, "MAG_014"), -1, e.uid))
	eq(e.hp, 6, "no combo: 2")
	ok(m.play_card(give(m, 0, "MAG_014"), -1, e.uid))
	eq(e.hp, 2, "combo: 4")


func test_spell_power_adds_to_spell_damage_only() -> void:
	var m := sandbox("mage", "warrior")
	put(m, 0, "MAG_001")  # +1 spell damage
	ok(m.play_card(give(m, 0, "MAG_007"), -1, bearer(m, 1).uid))
	eq(bearer(m, 1).hp, 23, "fireball 6+1")
	ok(m.use_ability(bearer(m, 1).uid))  # Arcane Spark: 1 damage
	eq(bearer(m, 1).hp, 22, "ability not boosted")


func test_malzareth_destroys_others_not_itself() -> void:
	var m := sandbox("warlock", "mage")
	put(m, 0, "STD_001")
	put(m, 1, "STD_025")
	ok(m.play_card(give(m, 0, "WLK_020")))
	eq(m.state.players[1].creature_count(), 0)
	eq(m.state.players[0].creature_count(), 1)
	eq(m.state.players[0].creatures()[0].card_id, "WLK_020")
	eq(bearer(m, 0).hp, 25, "paid 5 HP")


func test_hp_cost_cards_cannot_kill_you() -> void:
	var m := sandbox("warlock", "mage")
	bearer(m, 0).hp = 5
	rejected(m.play_card(give(m, 0, "WLK_020")), "would pay 5 at 5 HP")
	bearer(m, 0).hp = 6
	ok(m.play_card(0))
	eq(bearer(m, 0).hp, 1)


func test_bone_colossus_death_summons_two() -> void:
	var m := sandbox()
	var c := put(m, 0, "STD_029")
	CombatSystem.destroy(m.state, c)
	CombatSystem.resolve_deaths(m.state)
	eq(m.state.players[0].creature_count(), 2)
	eq(m.state.players[0].board[0].card_id, "TKN_SKELETON", "summoned in the dead creature's slot")
	check(not m.state.players[0].discard.has("TKN_SKELETON"))


func test_hellfire_hits_everything() -> void:
	var m := sandbox("warlock", "mage")
	var f := put(m, 0, "STD_025")
	ok(m.play_card(give(m, 0, "WLK_007")))
	eq(bearer(m, 0).hp, 27)
	eq(bearer(m, 1).hp, 27)
	eq(f.hp, 5)


func test_polymorph_turns_enemy_into_one_cost() -> void:
	var m := sandbox("alchemist", "mage")
	put(m, 1, "STD_030")
	ok(m.play_card(give(m, 0, "ALC_007"), -1, m.state.players[1].board[0].uid))
	eq(CardDB.get_card(m.state.players[1].board[0].card_id).cost, 1)


func test_unstable_mutation_plus_two() -> void:
	var m := sandbox("alchemist", "mage")
	var c := put(m, 0, "STD_013")
	ok(m.play_card(give(m, 0, "ALC_008"), -1, c.uid))
	eq(CardDB.get_card(m.state.players[0].board[0].card_id).cost, 5)


func test_living_crucible_upgrades_at_end_of_turn() -> void:
	var m := sandbox("alchemist", "mage")
	put(m, 0, "ALC_016")
	put(m, 0, "STD_001")
	ok(m.end_turn())
	eq(CardDB.get_card(m.state.players[0].board[1].card_id).cost, 2)


func test_deathrattle_and_aoe_chain_terminates() -> void:
	var m := sandbox("mage", "warrior")
	for i in 5:
		put(m, 1, "STD_029")  # Bone Colossus x5
	for c in m.state.players[1].creatures():
		c.hp = 1
	ok(m.play_card(give(m, 0, "MAG_012")))  # Inferno Wave: all die, summon skeletons into free slots
	eq(m.state.players[1].creature_count(), 5, "board stays capped at 5")


func test_adjacent_buff() -> void:
	var m := sandbox("warrior", "mage")
	var l := put(m, 0, "STD_001", 0)
	var r := put(m, 0, "STD_001", 2)
	var far := put(m, 0, "STD_001", 4)
	ok(m.play_card(give(m, 0, "WAR_008"), 1))
	eq(l.attack, 2)
	eq(r.max_hp, 4)
	eq(far.attack, 1, "non-adjacent untouched")


func test_friendly_healed_trigger() -> void:
	var m := sandbox("cleric", "warrior")
	var a := put(m, 0, "CLR_001")
	bearer(m, 0).hp = 20
	ok(m.use_ability(bearer(m, 0).uid))
	eq(a.attack, 2)


func test_discard_random() -> void:
	var m := sandbox("warlock", "mage")
	m.state.players[0].hand = ["STD_001", "STD_002", "WLK_006"]
	ok(m.play_card(2))
	eq(m.state.players[0].hand.size(), 1)
	eq(m.state.players[0].discard.size(), 1)


func test_every_card_has_a_picture() -> void:
	CardDB.ensure_loaded()
	var missing := []
	for id in CardDB.cards.keys():
		var t := Art.card_art(id)
		if t == null or t.get_width() < 300:
			missing.append(id)
	eq(missing.size(), 0, "cards without a picture: %s" % str(missing))
	check(CardDB.cards.size() >= 264, "all cards counted")


func test_every_class_has_a_picture() -> void:
	for cls in GameConst.CLASSES:
		var t := Art.class_art(cls)
		check(t != null and t.get_width() >= 700, "%s has a class picture" % cls)
