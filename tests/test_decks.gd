extends TestCase
## Custom deck rules, storage and use in matches.


func _std_only() -> Array:
	# 50 standard cards: every standard card once + 20 duplicates.
	var std := CardDB.standard_ids()
	var out: Array = std.duplicate()
	for i in 20:
		out.append(std[i])
	return out


func _mixed(cls: String, class_cards: int) -> Array:
	var cls_ids := CardDB.class_ids(cls)
	var out: Array = []
	for i in class_cards:
		var id: String = cls_ids[i % cls_ids.size()]
		if DeckRules.can_add(cls, out, id) == "":
			out.append(id)
	var std := CardDB.standard_ids()
	var k := 0
	while out.size() < 50:
		var id: String = std[k % std.size()]
		if DeckRules.can_add(cls, out, id) == "":
			out.append(id)
		k += 1
	return out


func _fresh_storage() -> void:
	DeckStorage.path = "user://test_decks.json"
	if FileAccess.file_exists(DeckStorage.path):
		DirAccess.remove_absolute(DeckStorage.path)


func test_standard_deck_is_legal_custom_deck() -> void:
	for cls in GameConst.CLASSES:
		eq(DeckRules.validate(cls, CardDB.deck_list(cls)), [], cls)


func test_standard_only_deck_allowed() -> void:
	var d := _std_only()
	eq(d.size(), 50)
	eq(DeckRules.validate("mage", d), [], "50 standard cards, no class cards")


func test_exactly_fifty_cards() -> void:
	var d := _std_only()
	d.pop_back()
	check(not DeckRules.is_valid("mage", d), "49 cards rejected")
	eq(DeckRules.validate("mage", d, true), [], "49 cards fine as a draft")
	d.append_array(["STD_021", "STD_022"])
	check(not DeckRules.is_valid("mage", d), "51 cards rejected")


func test_class_card_limit_counts_copies() -> void:
	var cls_ids := CardDB.class_ids("warrior")
	var d: Array = []
	for i in 10:
		if CardDB.get_card(cls_ids[i]).rarity != "legendary":
			d.append(cls_ids[i])
			d.append(cls_ids[i])
	var n := DeckRules.class_card_count("warrior", d)
	var extra: String = cls_ids[19]
	while DeckRules.class_card_count("warrior", d) < 20:
		d.append(cls_ids[15])  # fill to 20 (may hit copy limit, handled below)
		if DeckRules.count_of(d, cls_ids[15]) > 2:
			d.pop_back()
			d.append(cls_ids[16])
	eq(DeckRules.class_card_count("warrior", d), 20, "20 class cards incl. copies (started at %d)" % n)
	check(DeckRules.can_add("warrior", d, extra) != "", "21st class card refused")
	check(DeckRules.can_add("warrior", d, "STD_001") == "", "standard cards still allowed")
	var bad := _mixed("warrior", 20)
	bad[bad.find("STD_001")] = extra
	check(DeckRules.validate("warrior", bad).size() > 0, "validate rejects 21 class cards")


func test_copy_limits() -> void:
	var d: Array = ["STD_001", "STD_001"]
	check(DeckRules.can_add("mage", d, "STD_001") != "", "third copy refused")
	var leg := "MAG_020"
	eq(CardDB.get_card(leg).rarity, "legendary")
	check(DeckRules.can_add("mage", [leg], leg) != "", "second legendary copy refused")
	var std_leg := "STD_030"
	check(DeckRules.can_add("mage", [std_leg], std_leg) != "", "standard legendary also limited to 1")


func test_other_class_and_tokens_refused() -> void:
	check(DeckRules.can_add("mage", [], "WAR_001") != "", "warrior card in mage deck")
	check(DeckRules.can_add("mage", [], "TKN_WOLF") != "", "token")
	var d := _std_only()
	d[0] = "WAR_001"
	check(not DeckRules.is_valid("mage", d))


func test_storage_player_slots_only() -> void:
	_fresh_storage()
	var a := _std_only()
	eq(DeckStorage.save_deck("player", "cleric", 1, "Mine", a), "")
	eq(DeckStorage.get_deck("player", "cleric", 1).cards, a)
	eq(DeckStorage.get_deck("player", "cleric", 1).name, "Mine")
	check(DeckStorage.get_deck("player", "cleric", 2).is_empty(), "slot 2 empty")
	check(DeckStorage.get_deck("player", "mage", 1).is_empty(), "other class empty")
	check(DeckStorage.save_deck("player", "cleric", 3, "x", a) != "", "only 2 slots")
	check(DeckStorage.save_deck("ai", "cleric", 1, "x", a) != "", "computer can no longer have saved decks")
	check(DeckStorage.get_deck("ai", "cleric", 1).is_empty(), "no computer slots")
	DeckStorage.delete_deck("player", "cleric", 1)
	check(DeckStorage.get_deck("player", "cleric", 1).is_empty(), "deleted")


func test_drafts_saved_but_not_used() -> void:
	_fresh_storage()
	var d := _std_only().slice(0, 30)
	eq(DeckStorage.save_deck("player", "archer", 1, "WIP", d), "", "draft saves")
	var g := DeckStorage.get_deck("player", "archer", 1)
	eq(g.cards.size(), 30)
	check(not g.complete, "marked incomplete")
	var r := DeckStorage.resolve("player", "archer", 1)
	eq(r.cards, [], "draft falls back to standard deck")
	var illegal := ["STD_001", "STD_001", "STD_001"]
	check(DeckStorage.save_deck("player", "archer", 2, "bad", illegal) != "", "illegal drafts refused")


func test_resolve_falls_back_to_standard() -> void:
	_fresh_storage()
	eq(DeckStorage.resolve("player", "mage", 1).cards, [], "empty slot -> standard")
	eq(DeckStorage.resolve("player", "mage", 0).cards, [], "0 = standard")
	var d := _std_only()
	DeckStorage.save_deck("player", "mage", 2, "Burn", d)
	eq(DeckStorage.resolve("player", "mage", 2).cards, d)


func test_match_uses_custom_decks() -> void:
	var d0 := _std_only()
	var d1 := _mixed("alchemist", 10)
	var m := Match.create("warlock", "alchemist", 3, 0, d0, d1)
	for i in 2:
		var p: PlayerState = m.state.players[i]
		var all: Array = p.deck + p.hand
		all.sort()
		var want: Array = (d0 if i == 0 else d1).duplicate()
		want.sort()
		eq(all, want, "seat %d plays its custom deck" % i)


func test_match_rejects_illegal_custom_deck() -> void:
	var bad: Array = ["STD_001", "STD_001", "STD_001"]
	var m := Match.create("mage", "mage", 3, 0, bad, [])
	var all: Array = m.state.players[0].deck + m.state.players[0].hand
	eq(all.size(), 50, "fell back to the standard deck")
	check(DeckRules.count_of(all, "STD_001") == 1)


func test_full_ai_games_with_custom_decks() -> void:
	for cls in GameConst.CLASSES:
		var m := Match.create(cls, cls, 40, -1, _std_only(), _mixed(cls, 20))
		var ais := [AIPlayer.new("normal", 0, 1), AIPlayer.new("normal", 1, 2)]
		var turns := 0
		while not m.state.is_over() and turns < 200:
			ais[m.state.active].play_turn(m)
			turns += 1
		check(m.state.is_over(), cls + " custom-deck match finished")
	DeckStorage.path = "user://decks.json"


func test_expansion_cards_allowed_in_custom_decks() -> void:
	var exp_ids: Array = []
	for id in CardDB.general_ids():
		if CardDB.get_card(id).get("set", "core") == "expansion":
			exp_ids.append(id)
	var d: Array = []
	for id in exp_ids:
		if d.size() < 50 and DeckRules.can_add("archer", d, id) == "":
			d.append(id)
	eq(d.size(), 50)
	eq(DeckRules.validate("archer", d), [], "all-expansion deck is legal")
	var m := Match.create("archer", "mage", 9, 0, d, [])
	var ais := [AIPlayer.new("normal", 0, 1), AIPlayer.new("normal", 1, 2)]
	var turns := 0
	while not m.state.is_over() and turns < 200:
		ais[m.state.active].play_turn(m)
		turns += 1
	check(m.state.is_over(), "expansion deck match finished")



# ---------------------------------------------------------------- computer-built decks

func test_ai_deck_builder_legal_for_every_class_and_difficulty() -> void:
	for cls in GameConst.CLASSES:
		for diff in ["easy", "normal"]:
			for seed_v in [1, 2]:
				var d := AIDeckBuilder.build(cls, diff, seed_v)
				eq(DeckRules.validate(cls, d), [], "%s %s seed %d" % [cls, diff, seed_v])
				check(DeckRules.class_card_count(cls, d) <= 20, "class cap respected")
	for cls in ["warlock", "alchemist"]:
		eq(DeckRules.validate(cls, AIDeckBuilder.build(cls, "hard", 3)), [], cls + " hard")


func test_ai_deck_is_new_each_match() -> void:
	var a := AIDeckBuilder.build("archer", "normal", 10)
	var b := AIDeckBuilder.build("archer", "normal", 11)
	a.sort()
	b.sort()
	check(a != b, "different decks for different matches")


func test_ai_deck_uses_full_card_pool() -> void:
	var expansion := 0
	var d := AIDeckBuilder.build("warrior", "normal", 4)
	for id in d:
		if CardDB.get_card(id).get("set", "") == "expansion":
			expansion += 1
	check(expansion > 0, "computer may use expansion cards (%d)" % expansion)
	check(d != CardDB.deck_list("warrior"), "not just the standard deck")


func test_ai_deck_quality_rises_with_difficulty() -> void:
	# Average static rating of the chosen cards: Easy should pick worse cards than Normal.
	var avg := func(deck: Array, cls: String) -> float:
		var t := 0.0
		for id in deck:
			t += AIDeckBuilder.rate(id, cls)
		return t / deck.size()
	var easy := 0.0
	var normal := 0.0
	for s in 4:
		easy += avg.call(AIDeckBuilder.build("cleric", "easy", s), "cleric")
		normal += avg.call(AIDeckBuilder.build("cleric", "normal", s), "cleric")
	check(normal > easy, "normal (%.2f) rates higher than easy (%.2f)" % [normal / 4, easy / 4])


# ---------------------------------------------------------------- naming (v2.1)

func test_rename_deck_keeps_cards() -> void:
	_fresh_storage()
	var d := _std_only()
	eq(DeckStorage.save_deck("player", "mage", 1, "Burn", d), "")
	eq(DeckStorage.rename_deck("player", "mage", 1, "Inferno"), "", "rename")
	var g := DeckStorage.get_deck("player", "mage", 1)
	eq(g.name, "Inferno")
	eq(g.cards, d, "cards unchanged by rename")
	check(DeckStorage.rename_deck("player", "mage", 2, "Empty") != "", "an empty slot cannot be renamed")
	check(DeckStorage.rename_deck("player", "mage", 1, "   ") != "", "blank name refused")
	check(DeckStorage.rename_deck("player", "mage", 1, "x".repeat(30)) != "", "too-long name refused")


func test_deck_names_must_differ() -> void:
	_fresh_storage()
	eq(DeckStorage.save_deck("player", "mage", 1, "Fire", _std_only()), "")
	check(DeckStorage.save_deck("player", "warrior", 1, "fire", _std_only()) != "", "same name in another class refused (case-insensitive)")
	check(DeckStorage.save_deck("player", "mage", 2, "FIRE", _std_only()) != "", "same name in the same class refused")
	eq(DeckStorage.save_deck("player", "warrior", 1, "Wall", _std_only()), "")
	check(DeckStorage.rename_deck("player", "warrior", 1, "Fire") != "", "rename to an existing name refused")
	eq(DeckStorage.rename_deck("player", "mage", 1, "fire"), "", "a deck may keep (or re-case) its own name")
	eq(DeckStorage.save_deck("player", "mage", 1, "fire", _std_only()), "", "re-saving with its own name is fine")


# ---------------------------------------------------------------- v2.9 free version: fixed decks

func test_preset_decks_are_legal_and_use_all_class_cards() -> void:
	for cls in GameConst.CLASSES:
		for choice in [PresetDecks.OFFENSIVE, PresetDecks.DEFENSIVE]:
			var d := PresetDecks.get_deck(cls, choice)
			check(not d.is_empty(), "%s %d exists" % [cls, choice])
			eq(d.cards.size(), 50, "%s %s size" % [cls, d.name])
			eq(DeckRules.validate(cls, d.cards).size(), 0, "%s %s legal" % [cls, d.name])
			for id in CardDB.class_ids(cls):
				check(d.cards.has(id), "%s %s holds class card %s" % [cls, d.name, id])


func test_preset_decks_differ_by_style() -> void:
	for cls in GameConst.CLASSES:
		var off: Array = PresetDecks.get_deck(cls, PresetDecks.OFFENSIVE).cards
		var dfn: Array = PresetDecks.get_deck(cls, PresetDecks.DEFENSIVE).cards
		check(off != dfn, cls + " decks differ")
		var avg := func(cards: Array) -> float:
			var t := 0
			for c in cards:
				t += int(CardDB.get_card(c).cost)
			return float(t) / cards.size()
		check(avg.call(off) < avg.call(dfn), cls + " offensive deck is cheaper on average")
		var guards := func(cards: Array) -> int:
			var n := 0
			for c in cards:
				if CardDB.get_card(c).get("keywords", []).has("guard"):
					n += 1
			return n
		check(guards.call(dfn) > guards.call(off), cls + " defensive deck has more Guard creatures")


func test_resolve_returns_preset_decks() -> void:
	var d := DeckStorage.resolve("player", "cleric", PresetDecks.DEFENSIVE)
	eq(d.name, "Defensive deck", "name")
	eq(d.cards.size(), 50, "cards")
	var o := DeckStorage.resolve("player", "cleric", PresetDecks.OFFENSIVE)
	eq(o.name, "Offensive deck", "name")
	var m := Match.create("cleric", "warlock", 7, -1, o.cards, d.cards)
	check(m != null and m.state.players[0].deck.size() > 0, "a match starts with preset decks")
