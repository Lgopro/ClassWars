extends SceneTree
## End-to-end ONLINE UI test: the real game UI (lobby, challenge, pick, battle) against a network
## bot through a real server. Mouse input is simulated; decisions come from an AIPlayer.
##   (server on :8092 + bot named UIBot) CW_SERVER_URL=ws://127.0.0.1:8092 godot --path . -s res://tests/ui_online.gd

var b
var ui_ok := 0
var ui_fail := 0
var fail_log: Array = []
var fails := 0
var _dbg := ""


func _initialize() -> void:
	run.call_deferred()


func _check(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		fails += 1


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
	while (b.busy or b.game.state.active != 0) and not b.game.state.is_over() and guard < 40000 and not b.game_over_shown:
		await process_frame
		guard += 1


func _wait_idle_or_ai() -> void:
	var guard := 0
	while b.busy and not b.game.state.is_over() and guard < 20000:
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
		b._perform(a)
	else:
		ui_ok += 1



func _find_button(root_node: Node, text: String) -> Button:
	for n in root_node.find_children("*", "Button", true, false):
		if n.text == text and n.is_visible_in_tree():
			return n
	return null


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func run() -> void:
	var st = root.get_node("Settings")
	st.animation_speed = 6.0
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	await _click(_center(_find_button(current_scene, "Play Online")))
	await _frames(10)
	var lob = current_scene
	_check(lob.name == "OnlineLobby", "Play Online opens the online tab")
	_check(lob.find_child("*", true, false) != null and not ("Server address" in _all_text(lob)), "no server address field")
	# A nickname already online (the bot "UIBot", here typed as "uibot") is refused: we stay out of the lobby.
	lob.name_edit.text = "uibot"
	await _click(_center(lob.connect_btn))
	var g := 0
	while not ("already used" in lob.status_label.text) and g < 600:
		await process_frame
		g += 1
	_check("already used" in lob.status_label.text, "a nickname already online is refused with a message")
	_check(lob.mode == "connect", "and the player stays on the nickname screen")
	lob.name_edit.text = "Tester"
	await _frames(30)
	await _click(_center(lob.connect_btn))
	g = 0
	while lob.mode != "lobby" and g < 600:
		await process_frame
		g += 1
	_check(lob.mode == "lobby", "connected with a nickname")
	await _frames(20)
	var btn: Button = lob.find_child("Challenge_UIBot", true, false)
	_check(btn != null and not btn.disabled, "the bot is listed as available with a Challenge button")
	root.get_texture().get_image().save_png("/tmp/online_lobby.png")
	if btn == null:
		_end()
		return
	await _click(_center(btn))
	g = 0
	while lob.mode != "pick" and g < 600:
		await process_frame
		g += 1
	_check(lob.mode == "pick", "challenge accepted -> class/deck selection")
	await _click(_center(lob.class_buttons["cleric"]))
	await _frames(5)
	root.get_texture().get_image().save_png("/tmp/online_pick.png")
	await _click(_center(lob.ready_btn))
	g = 0
	while (current_scene == null or current_scene.name != "Battle") and g < 1200:
		await process_frame
		g += 1
	_check(current_scene != null and current_scene.name == "Battle", "match started in the battle screen")
	await _frames(30)
	b = current_scene
	_check(b.game.state.players[0].class_id == "cleric", "playing the class picked in the lobby")
	_check(b.enemy_name == "UIBot", "opponent name shown")
	var brain := AIPlayer.new("normal", 0, 5)
	var actions := 0
	var shot := false
	var concede := OS.get_environment("CONCEDE") != ""
	while not b.game.state.is_over() and not b.game_over_shown and actions < 300:
		if concede and actions >= 6:
			await _wait_idle()
			await _click(_center(b.find_child("MenuBtn", true, false)))
			await _frames(5)
			var cb := _find_button(b, "Concede")
			_check(cb != null, "Concede in the online ☰ menu")
			await _click(_center(cb))
			await _frames(5)
			var d: ConfirmationDialog = b.get_node_or_null("ConcedeDialog")
			_check(d != null and d.visible, "online Concede asks for confirmation")
			await _click(Vector2(d.position) + d.get_ok_button().get_global_rect().get_center())
			await _frames(120)
			_check(b.game.state.winner == 1, "server gave the win to the opponent")
			var txt := ""
			for l in b.find_children("*", "Label", true, false):
				if l.is_visible_in_tree():
					txt += l.text + "\n"
			_check("You conceded." in txt and "DEFEAT" in txt, "Defeat screen says 'You conceded.'")
			break
		await _wait_idle()
		if b.game.state.is_over() or b.game_over_shown:
			break
		await _frames(3)
		var a := brain.choose_action(b.game)
		await _ui_do(a)
		if a.type == "end_turn":
			brain.on_turn_start()
		else:
			brain.actions_this_turn += 1
		actions += 1
		if actions == 8 and not shot:
			root.get_texture().get_image().save_png("/tmp/online_battle.png")
			shot = true
	await _frames(120)
	_check(b.game.state.is_over(), "online match finished (%d UI actions, %d failed)" % [ui_ok, ui_fail])
	for f in fail_log:
		print("  ", f)
	_check(b.game_over_shown, "game-over screen shown")
	root.get_texture().get_image().save_png("/tmp/online_end.png")
	var back := _find_button(b, "Back to Lobby")
	_check(back != null, "Back to Lobby offered after an online match")
	if back:
		await _click(_center(back))
		await _frames(20)
		_check(current_scene.name == "OnlineLobby" and current_scene.mode == "lobby", "returned to the lobby, still connected")
	_end()


func _end() -> void:
	print("ui_online: %d failure(s), UI actions ok=%d failed=%d" % [fails, ui_ok, ui_fail])
	quit(0 if fails == 0 and ui_fail == 0 else 1)


func _all_text(n: Node) -> String:
	var t := ""
	for l in n.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			t += l.text + "\n"
	return t
