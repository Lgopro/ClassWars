extends SceneTree
## Rules-engine fuzz / crash test.
##   GAMES=300 godot --headless --path . -s res://tests/fuzz.gd
## Plays many matches with random classes and random legal decks (standard or custom). Each step picks a
## random legal action, an AI action, or a deliberately broken action (wrong types, bad indexes, unknown
## uids, missing fields, other player's units...). It checks:
##   * broken/illegal actions are refused and change NOTHING in the state;
##   * invariants after every accepted action (board, HP, mana, shields, unique ids, hand/deck sizes, winner);
##   * clone() gives an identical state; the per-viewer view never leaks the opponent's hand;
##   * replaying the same seed + actions gives exactly the same match (determinism);
##   * matches end (no endless loops) and no script errors happen.

var problems := 0
var rng := RandomNumberGenerator.new()
var stats := {"games": 0, "actions": 0, "garbage": 0, "refused_ok": 0, "wins0": 0, "wins1": 0, "draws": 0, "turns": 0, "concedes": 0}


func _initialize() -> void:
	CardDB.ensure_loaded()
	StateCodec.ensure_hidden_card()
	rng.seed = int(OS.get_environment("FSEED")) if OS.get_environment("FSEED") != "" else 777
	var games := int(OS.get_environment("GAMES")) if OS.get_environment("GAMES") != "" else 100
	var t0 := Time.get_ticks_msec()
	# The computer's deck builder must always produce legal decks.
	for cls in GameConst.CLASSES:
		for diff in ["easy", "normal", "hard"]:
			for sd in (3 if diff != "hard" else 1):
				var deck: Array = AIDeckBuilder.build(cls, diff, rng.randi())
				if not DeckRules.is_valid(cls, deck):
					_problem("AI deck builder made an illegal %s deck (%s): %s" % [cls, diff, str(DeckRules.validate(cls, deck))])
	print("[fuzz] AI deck builder: 42 decks checked (%.0fs)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for g in games:
		_play_one(g)
		if g % 25 == 24:
			print("[fuzz] %d games, %d actions, %d broken actions refused, problems=%d (%.0fs)" % [
				g + 1, stats.actions, stats.refused_ok, problems, (Time.get_ticks_msec() - t0) / 1000.0])
	print("[fuzz] stats: ", stats)
	print("fuzz: %d problem(s)" % problems)
	quit(1 if problems > 0 else 0)


func _problem(msg: String) -> void:
	problems += 1
	if problems <= 40:
		print("PROBLEM ", msg)


func _random_deck(cls: String) -> Array:
	var r := rng.randf()
	if r < 0.35:
		return []  # standard deck
	var deck: Array = []
	var cls_ids := CardDB.class_ids(cls)
	var want_cls := rng.randi_range(0, 20)
	var tries := 0
	while DeckRules.class_card_count(cls, deck) < want_cls and tries < 500:
		tries += 1
		var id: String = cls_ids[rng.randi() % cls_ids.size()]
		if DeckRules.can_add(cls, deck, id) == "":
			deck.append(id)
	var general: Array = CardDB.general_ids()
	tries = 0
	while deck.size() < 50 and tries < 5000:
		tries += 1
		var id: String = general[rng.randi() % general.size()]
		if DeckRules.can_add(cls, deck, id) == "":
			deck.append(id)
	if not DeckRules.is_valid(cls, deck):
		_problem("random deck builder produced an invalid deck for %s" % cls)
		return []
	return deck


func _snapshot(m: Match) -> String:
	var s := m.state
	var parts: Array = [JSON.stringify(StateCodec.to_view(s, 0)), JSON.stringify(StateCodec.to_view(s, 1))]
	for p in s.players:
		parts.append(JSON.stringify([p.hand, p.deck, p.discard]))
	for c in s.all_characters():
		parts.append(JSON.stringify([c.uid, c.card_id, c.attack, c.hp, c.max_hp, c.shield, c.keywords, c.sleeping,
			c.attacks_this_turn, c.stunned, c.owner]))
	parts.append(str(s.winner, ",", s.active, ",", s.turn_number, ",", s.next_uid, ",", s.rng.state))
	return "|".join(parts)


func _garbage(m: Match) -> Dictionary:
	var s := m.state
	var vals: Array = [-1, -999, 5, 6, 99, 1e12, "x", "", null, [], {}, 2.5, true, -0.0]
	var uids: Array = []
	for c in s.all_characters():
		uids.append(c.uid)
	var pick := func(): return vals[rng.randi() % vals.size()]
	var any_uid := func(): return (uids[rng.randi() % uids.size()] if rng.randf() < 0.6 else pick.call())
	var t := rng.randi() % 9
	match t:
		0:
			return {"type": "play", "hand_index": pick.call(), "slot": pick.call(), "target": pick.call()}
		1:
			return {"type": "play", "hand_index": rng.randi_range(0, 9), "slot": rng.randi_range(-2, 7), "target": any_uid.call()}
		2:
			return {"type": "attack", "attacker": any_uid.call(), "target": any_uid.call()}
		3:
			return {"type": "ability", "target": any_uid.call()}
		4:
			return {"type": pick.call()}
		5:
			return {}
		6:
			return {"type": "attack"}
		7:
			# attack with an enemy unit / own bearer at own unit
			var p: PlayerState = s.players[1 - s.active]
			var a: Character = p.bearer if p.creatures().is_empty() else p.creatures()[0]
			return {"type": "attack", "attacker": a.uid, "target": s.players[s.active].bearer.uid}
		_:
			return {"type": "play", "hand_index": [], "slot": {}, "target": "zzz"}


func _check_invariants(m: Match, where: String) -> void:
	var s := m.state
	var seen := {}
	for i in 2:
		var p: PlayerState = s.players[i]
		if p.board.size() != GameConst.BOARD_SLOTS:
			_problem("%s: board size %d" % [where, p.board.size()])
		if p.mana < 0 or p.mana > 10 or p.max_mana < 0 or p.max_mana > 10:
			_problem("%s: mana %d/%d" % [where, p.mana, p.max_mana])
		if p.hand.size() > 10:
			_problem("%s: hand size %d" % [where, p.hand.size()])
		for id in p.hand + p.deck:
			if CardDB.get_card(id).is_empty():
				_problem("%s: unknown card id %s" % [where, id])
		for c in [p.bearer] + p.creatures():
			if seen.has(c.uid):
				_problem("%s: duplicate uid %d" % [where, c.uid])
			seen[c.uid] = true
			if c.owner != i:
				_problem("%s: wrong owner on %s" % [where, c.card_id])
			if c.hp > c.max_hp:
				_problem("%s: %s hp %d > max %d" % [where, c.card_id, c.hp, c.max_hp])
			if c.shield < 0 or c.attack < 0:
				_problem("%s: %s negative shield/attack (%d/%d)" % [where, c.card_id, c.shield, c.attack])
			if c.uid >= s.next_uid:
				_problem("%s: uid %d >= next_uid" % [where, c.uid])
		for c in p.creatures():
			if c.hp <= 0:
				_problem("%s: dead creature %s left on board" % [where, c.card_id])
			if c.is_bearer:
				_problem("%s: bearer on board" % where)
	var b0: int = s.players[0].bearer.hp
	var b1: int = s.players[1].bearer.hp
	if (b0 <= 0 or b1 <= 0) and not s.is_over():
		_problem("%s: a bearer is at %d/%d HP but the match isn't over" % [where, b0, b1])
	if s.is_over():
		var w := s.winner
		if w == 0 and b0 <= 0 and b1 > 0:
			_problem("%s: winner 0 but bearer 0 dead" % where)
		if w == 1 and b1 <= 0 and b0 > 0:
			_problem("%s: winner 1 but bearer 1 dead" % where)
	# hidden info never leaks
	for viewer in 2:
		var v := StateCodec.to_view(s, viewer)
		for id in v.players[1].hand:
			if id != StateCodec.HIDDEN:
				_problem("%s: opponent hand leaked to viewer %d" % [where, viewer])
				break
		if v.players[1].deck is Array:
			_problem("%s: deck list leaked" % where)


func _play_one(g: int) -> void:
	var c0: String = GameConst.CLASSES[rng.randi() % 6]
	var c1: String = GameConst.CLASSES[rng.randi() % 6]
	var d0 := _random_deck(c0)
	var d1 := _random_deck(c1)
	var seed_value := rng.randi()
	var m := Match.create(c0, c1, seed_value, -1, d0, d1)
	var log: Array = []
	var ais := [AIPlayer.new(["easy", "normal"][rng.randi() % 2], 0, rng.randi()), AIPlayer.new("easy", 1, rng.randi())]
	var steps := 0
	var tag := "game %d (%s vs %s, seed %d)" % [g, c0, c1, seed_value]
	while not m.state.is_over() and steps < 1500:
		steps += 1
		var r := rng.randf()
		var action: Dictionary
		if r < 0.25:
			# broken action: must be refused and change nothing
			stats.garbage += 1
			var before := _snapshot(m)
			var a := _garbage(m)
			var res: Dictionary = m.perform(a)
			if res.ok:
				# some "garbage" may be legal by chance (e.g. a valid uid pair); that's fine.
				log.append(a)
				_check_invariants(m, tag + " after random-legal " + JSON.stringify(a))
			else:
				m.state.take_events()
				if _snapshot(m) != before:
					_problem("%s: refused action changed the state: %s (%s)" % [tag, JSON.stringify(a), res.error])
				else:
					stats.refused_ok += 1
			continue
		elif r < 0.62:
			var legal := m.legal_actions()
			if legal.is_empty():
				action = {"type": "end_turn"}
			else:
				action = legal[rng.randi() % legal.size()]
		elif r < 0.9992:
			action = ais[m.state.active].choose_action(m)
		else:
			stats.concedes += 1
			var who := rng.randi() % 2
			m.concede(who)
			log.append({"type": "concede", "player": who})
			_check_invariants(m, tag + " after concede")
			break
		var res2: Dictionary = m.perform(action)
		stats.actions += 1
		if not res2.ok:
			_problem("%s: chosen legal/AI action refused: %s -> %s" % [tag, JSON.stringify(action), res2.error])
			m.perform({"type": "end_turn"})
			log.append({"type": "end_turn"})
			continue
		log.append(action)
		m.state.take_events()
		_check_invariants(m, tag + " after " + JSON.stringify(action))
		if steps % 40 == 0:
			var cl := m.clone()
			if _snapshot(cl) != _snapshot(m):
				_problem("%s: clone differs from original" % tag)
	if not m.state.is_over():
		_problem("%s: not finished after %d steps (turn %d)" % [tag, steps, m.state.turn_number])
	stats.games += 1
	stats.turns += m.state.turn_number
	match m.state.winner:
		0:
			stats.wins0 += 1
		1:
			stats.wins1 += 1
		_:
			stats.draws += 1
	# Determinism: replay the same seed and accepted actions.
	var m2 := Match.create(c0, c1, seed_value, -1, d0, d1)
	for a in log:
		if a.get("type") == "concede":
			m2.concede(a.player)
		else:
			var rr: Dictionary = m2.perform(a)
			if not rr.ok:
				_problem("%s: replay refused %s (%s)" % [tag, JSON.stringify(a), rr.error])
				break
		m2.state.take_events()
	if _snapshot(m2) != _snapshot(m):
		_problem("%s: replay is not deterministic" % tag)
