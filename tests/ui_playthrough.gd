extends SceneTree
## End-to-end UI test: plays complete matches through the real battle screen using
## simulated mouse input (drag & drop, clicks on targets, ability and end-turn buttons).
## The human seat's decisions come from an AIPlayer, but every action is executed
## through UI events, so this exercises the input -> engine -> animation pipeline.
##   GAMES=1 PCLASS=mage ACLASS=warrior xvfb-run godot --path . -s res://tests/ui_playthrough.gd

var b
var ui_ok := 0
var ui_fail := 0
var fail_log: Array = []
var _dbg := ""


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _move(pos: Vector2, held: bool = false) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(ev, true)
	await _frames(2)


func _button(pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = pressed
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(ev, true)
	await _frames(2)


func _click(pos: Vector2) -> void:
	await _move(pos)
	await _button(pos, true)
	await _button(pos, false)


func _drag(from: Vector2, to: Vector2) -> void:
	await _move(from)
	await _frames(10)
	await _button(from, true)
	for i in 6:
		await _move(from.lerp(to, (i + 1) / 6.0), true)
	await _button(to, false)


func _wait_idle() -> void:
	var guard := 0
	while (b.busy or b.game.state.active != 0) and not b.game.state.is_over() and guard < 20000:
		await process_frame
		guard += 1


func _signature() -> String:
	var s = b.game.state
	return "%d|%d|%d|%d|%d|%d" % [s.players[0].hand.size(), s.players[0].mana, s.players[1].bearer.hp,
		s.all_creatures().size(), s.players[0].ability_uses_this_turn, s.turn_number] + str(s.players[0].bearer.hp) + str(s.players[0].bearer.shield) + _creature_sig(s)


func _creature_sig(s) -> String:
	var out := ""
	for c in s.all_creatures():
		out += "%d:%d/%d/%d;" % [c.uid, c.attack, c.hp, c.attacks_this_turn]
	return out


func _ui_do(a: Dictionary) -> void:
	var before := _signature()
	_dbg = ""
	match a.type:
		"play":
			var cv = b.hand_views[a.hand_index]
			var grab: Vector2 = cv.position + Vector2(40, 46)
			var card := CardDB.get_card(cv.card_id)
			var dest: Vector2 = Vector2(b.size.x / 2, b._divider_y())
			if card.type == "creature":
				dest = b.slot_rect(0, a.slot if a.slot >= 0 else b.game.state.players[0].free_slot()).get_center()
			await _drag(grab, dest)
			await _frames(6)
			if b.mode == "target_card":
				await _click(b._char_center(int(a.target)))
		"attack":
			await _click(b._char_center(int(a.attacker)))
			await _frames(3)
			var mode_after: String = b.mode
			var hov1 = root.gui_get_hovered_control()
			await _move(b._char_center(int(a.target)))
			var hov2 = root.gui_get_hovered_control()
			_dbg = "after attacker click mode=%s hovered_at_attacker=%s hovered_at_target=%s toast='%s' attacker_pos=%s center=%s" % [mode_after, str(hov1), str(hov2), b.toast_label.text, str(b.unit_views[int(a.attacker)].position) if b.unit_views.has(int(a.attacker)) else "none", str(b._char_center(int(a.attacker)))]
			await _click(b._char_center(int(a.target)))
		"ability":
			await _click(b.ability_btn.position + b.ability_btn.size / 2)
			await _frames(4)
			if b.mode == "target_ability":
				await _click(b._char_center(int(a.target)))
		"end_turn":
			await _click(b.end_turn_btn.position + b.end_turn_btn.size / 2)
	await _frames(4)
	await _wait_idle_or_ai()
	if _signature() == before and not b.game.state.is_over():
		ui_fail += 1
		fail_log.append("UI action had no effect: %s (mode=%s) %s" % [str(a), b.mode, _dbg])
		b._cancel_mode()
		# Keep the match going through the engine so the test can finish.
		var r = b.game.perform(a)
		b.game.state.take_events()
		b._sync_all(false)
		if a.type == "end_turn" and r.ok:
			await b._run_ai_turn()
	else:
		ui_ok += 1


func _wait_idle_or_ai() -> void:
	var guard := 0
	while b.busy and not b.game.state.is_over() and guard < 20000:
		await process_frame
		guard += 1


func run() -> void:
	var games := int(OS.get_environment("GAMES")) if OS.get_environment("GAMES") != "" else 1
	var settings = root.get_node("/root/Settings")
	settings.animation_speed = 6.0
	settings.difficulty = OS.get_environment("DIFF") if OS.get_environment("DIFF") != "" else "normal"
	var results: Array = []
	for g in games:
		var pc := OS.get_environment("PCLASS").split(",")
		var ac := OS.get_environment("ACLASS").split(",")
		settings.player_class = pc[g % pc.size()] if pc[0] != "" else GameConst.CLASSES[g % 6]
		settings.ai_class = ac[g % ac.size()] if ac[0] != "" else GameConst.CLASSES[(g + 3) % 6]
		settings.match_seed = 500 + g
		if OS.get_environment("EXP") != "":
			# The player uses a custom deck built from expansion cards; the computer then builds its own.
			DeckStorage.path = "user://ui_play_decks.json"
			for side in ["player"]:
				var cls: String = settings.player_class
				var d: Array = []
				for id in CardDB.class_ids(cls).slice(0, 10):
					if DeckRules.can_add(cls, d, id) == "":
						d.append(id)
				for id in CardDB.general_ids():
					if CardDB.get_card(id).get("set", "") == "expansion":
						for k in 2:
							if d.size() < 50 and DeckRules.can_add(cls, d, id) == "":
								d.append(id)
				DeckStorage.save_deck(side, cls, 1, "Expansion test", d)
			settings.player_deck_choice = 1
		change_scene_to_file("res://scenes/battle.tscn")
		await _frames(5)
		b = current_scene
		while b.game == null:
			await process_frame
		var brain := AIPlayer.new("normal", 0, 77 + g)
		var actions := 0
		var t0 := Time.get_ticks_msec()
		while not b.game.state.is_over() and actions < 400:
			await _wait_idle()
			if b.game.state.is_over():
				break
			await _frames(3)
			var a := brain.choose_action(b.game)
			await _ui_do(a)
			print("action %d %s  p0hp=%d p1hp=%d turn=%d" % [actions, a.type, b.game.state.players[0].bearer.hp, b.game.state.players[1].bearer.hp, b.game.state.turn_number])
			if a.type == "end_turn":
				brain.on_turn_start()
			else:
				brain.actions_this_turn += 1
			actions += 1
		await _frames(90)
		var w = b.game.state.winner
		var shown: bool = b.game_over_shown
		results.append("%s vs %s: winner=%d turns=%d ui_actions=%d gameover_screen=%s (%.0fs)" % [
			settings.player_class, settings.ai_class, w, b.game.state.turn_number, actions, str(shown), (Time.get_ticks_msec() - t0) / 1000.0])
		root.get_texture().get_image().save_png("/tmp/ui_end_%d.png" % g)
	for r in results:
		print(r)
	for f in fail_log:
		print("  ", f)
	print("UI actions ok=%d failed=%d" % [ui_ok, ui_fail])
	quit(0 if ui_fail == 0 else 1)
