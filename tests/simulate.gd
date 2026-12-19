extends SceneTree
## AI-vs-AI balance & robustness harness.
##   GAMES=4 DIFF_A=normal DIFF_B=normal godot --headless --path . -s res://tests/simulate.gd
## Plays every class pairing (both seat orders), reports win rates, match length and errors.

func _init() -> void:
	CardDB.ensure_loaded()
	var games := int(OS.get_environment("GAMES")) if OS.get_environment("GAMES") != "" else 2
	var da := OS.get_environment("DIFF_A") if OS.get_environment("DIFF_A") != "" else "normal"
	var db := OS.get_environment("DIFF_B") if OS.get_environment("DIFF_B") != "" else "normal"
	var only := OS.get_environment("ONLY")
	# CUSTOM_A=expansion: seat A uses a random legal custom deck (20 class cards + 30 general cards
	# drawn from the expansion only); CUSTOM_A=mixed draws general cards from all 130.
	var custom_a := OS.get_environment("CUSTOM_A")
	var wins := {}
	var played := {}
	var draws := 0
	var turns_total := 0
	var max_turns := 0
	var unfinished := 0
	var matches := 0
	var seat_a_wins := 0
	var t0 := Time.get_ticks_msec()
	var seed_v := 100
	for ca in GameConst.CLASSES:
		for cb in GameConst.CLASSES:
			if only != "" and ca != only and cb != only:
				continue
			for g in games:
				seed_v += 1
				var deck_a: Array = []
				if custom_a.begins_with("ai_"):
					deck_a = AIDeckBuilder.build(ca, custom_a.substr(3), seed_v)
				elif custom_a != "":
					deck_a = _random_deck(ca, custom_a, seed_v)
				var deck_b: Array = []
				# PRESET_A / PRESET_B = offensive | defensive: the free version's fixed decks.
				for pair in [["PRESET_A", ca, 0], ["PRESET_B", cb, 1]]:
					var style := OS.get_environment(pair[0])
					if style != "":
						var d: Array = PresetDecks.get_deck(pair[1], PresetDecks.OFFENSIVE if style == "offensive" else PresetDecks.DEFENSIVE).cards
						if pair[2] == 0:
							deck_a = d
						else:
							deck_b = d
				var m := Match.create(ca, cb, seed_v, -1, deck_a, deck_b)
				var ais := [AIPlayer.new(da, 0, seed_v * 3), AIPlayer.new(db, 1, seed_v * 7)]
				var safety := 0
				while not m.state.is_over() and safety < 200:
					ais[m.state.active].play_turn(m)
					safety += 1
				matches += 1
				played[ca] = played.get(ca, 0) + 1
				played[cb] = played.get(cb, 0) + 1
				if not m.state.is_over():
					unfinished += 1
					continue
				turns_total += m.state.turn_number
				max_turns = maxi(max_turns, m.state.turn_number)
				if m.state.winner == GameConst.Winner.DRAW:
					draws += 1
				else:
					var wc: String = m.state.players[m.state.winner].class_id
					wins[wc] = wins.get(wc, 0) + 1
					if m.state.winner == 0:
						seat_a_wins += 1
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	print("matches=%d  A(%s) vs B(%s)  time=%.1fs (%.2fs/match)" % [matches, da, db, secs, secs / max(1, matches)])
	print("seat A wins=%d  draws=%d  unfinished=%d  avg turns=%.1f  max turns=%d" % [seat_a_wins, draws, unfinished, float(turns_total) / max(1, matches - unfinished), max_turns])
	for c in GameConst.CLASSES:
		if played.get(c, 0) > 0:
			print("  %-10s win rate %5.1f%%  (%d/%d appearances)" % [c, 100.0 * wins.get(c, 0) / played[c], wins.get(c, 0), played[c]])
	quit(0)


func _random_deck(cls: String, mode: String, seed_v: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var general: Array = []
	for id in CardDB.general_ids():
		if mode == "mixed" or CardDB.get_card(id).get("set", "core") == "expansion":
			general.append(id)
	var deck: Array = []
	var cls_ids := CardDB.class_ids(cls)
	while DeckRules.class_card_count(cls, deck) < 20:
		var id: String = cls_ids[r.randi() % cls_ids.size()]
		if DeckRules.can_add(cls, deck, id) == "":
			deck.append(id)
	while deck.size() < 50:
		var id: String = general[r.randi() % general.size()]
		if DeckRules.can_add(cls, deck, id) == "":
			deck.append(id)
	return deck
