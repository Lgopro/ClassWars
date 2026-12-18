extends TestCase


func _ai_sandbox(cls: String = "warrior", diff: String = "normal") -> Array:
	var m := sandbox(cls, "mage")
	var ai := AIPlayer.new(diff, 0, 42)
	return [m, ai]


func test_full_games_only_legal_actions_all_difficulties() -> void:
	var diffs := ["easy", "normal", "hard"]
	for i in 6:
		var m := Match.create(GameConst.CLASSES[i], GameConst.CLASSES[(i + 2) % 6], 900 + i)
		var ais := [AIPlayer.new(diffs[i % 3], 0, i), AIPlayer.new(diffs[(i + 1) % 3], 1, i + 50)]
		var turns := 0
		while not m.state.is_over() and turns < 200:
			for entry in ais[m.state.active].play_turn(m):
				check(not (entry is Dictionary and entry.get("forced", false)), "AI made an illegal move")
			turns += 1
		check(m.state.is_over(), "match %d finished" % i)


func test_takes_lethal_attack() -> void:
	var r := _ai_sandbox()
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	bearer(m, 1).hp = 3
	var a := put(m, 0, "STD_013")  # 4 attack
	var act := ai.choose_action(m)
	eq(act.type, "attack")
	eq(act.get("attacker"), a.uid)
	eq(act.get("target"), bearer(m, 1).uid)


func test_uses_precision_shot_for_lethal() -> void:
	var r := _ai_sandbox("archer")
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	bearer(m, 1).hp = 2
	put(m, 1, "STD_025")  # guard in the way
	eq(ai.choose_action(m).type, "ability")


func test_clears_guard_then_goes_face_for_lethal() -> void:
	var r := _ai_sandbox("warrior", "hard")
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	bearer(m, 1).hp = 4
	put(m, 1, "STD_004")    # 0/4 guard
	put(m, 0, "STD_017")    # 6/3
	put(m, 0, "STD_013")    # 4/2
	ai.play_turn(m)
	eq(m.state.winner, 0, "found the two-step lethal")


func test_does_not_waste_resources() -> void:
	var r := _ai_sandbox("cleric")
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	m.state.players[0].hand = ["STD_027"]  # Second Wind (heal 6) at full HP
	ai.play_turn(m)
	eq(m.state.players[0].hand.size(), 1, "kept heal card at full HP")


func test_warlock_ai_avoids_dark_knowledge_at_low_hp() -> void:
	var r := _ai_sandbox("warlock")
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	bearer(m, 0).hp = 4
	ai.play_turn(m)
	eq(bearer(m, 0).hp, 4, "did not pay HP when low")


func test_warlock_ai_draws_when_healthy() -> void:
	var r := _ai_sandbox("warlock")
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	ai.play_turn(m)
	check(bearer(m, 0).hp < 30, "used Dark Knowledge at full HP")


func test_hard_ai_protects_its_bearer() -> void:
	var r := _ai_sandbox("warrior", "hard")
	var m: Match = r[0]
	var ai: AIPlayer = r[1]
	bearer(m, 0).hp = 6
	put(m, 1, "STD_017")  # enemy 6/3 threatens lethal
	m.state.players[0].mana = 3
	m.state.players[0].hand = ["STD_013", "STD_012"]  # Bandit 4/2 or Tortoise 1/6 guard
	ai.play_turn(m)
	var guards := 0
	for c in m.state.players[0].creatures():
		if c.has_kw("guard"):
			guards += 1
	check(guards > 0, "put a Guard down (only Guards protect the bearer)")


func test_easy_ai_is_sometimes_suboptimal() -> void:
	var m := sandbox()
	bearer(m, 1).hp = 3
	put(m, 0, "STD_013")
	var ai := AIPlayer.new("easy", 0, 7)
	var non_lethal := 0
	for i in 60:
		var act := ai.choose_action(m)
		if not (act.type == "attack" and act.get("target") == bearer(m, 1).uid):
			non_lethal += 1
	check(non_lethal > 3, "easy AI misses lethal sometimes (%d/60)" % non_lethal)
	check(non_lethal < 40, "but usually finds it")


func test_ai_cannot_see_future_draws() -> void:
	var m := sandbox("warlock", "mage")
	var ai := AIPlayer.new("normal", 0, 3)
	var deck_before: Array = m.state.players[0].deck.duplicate()
	ai.choose_action(m)
	eq(m.state.players[0].deck, deck_before, "real deck untouched by simulation")
