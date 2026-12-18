extends SceneTree
## Random-input stress test ("monkey"): clicks, drags and key presses at random positions on
## every screen for DURATION seconds. Reports script errors via the log, scene transitions,
## and whether the game ever quit. Keys include Esc, Space, Enter, Tab and arrows.
##   DURATION=600 xvfb-run godot --path . -s res://tests/monkey.gd

var rng := RandomNumberGenerator.new()
var t_end := 0.0
var events := 0
var scenes := {}
var last_scene := ""
var stuck_frames := 0


func _initialize() -> void:
	rng.seed = int(OS.get_environment("MSEED")) if OS.get_environment("MSEED") != "" else 1
	var dur := float(OS.get_environment("DURATION")) if OS.get_environment("DURATION") != "" else 300.0
	t_end = Time.get_ticks_msec() / 1000.0 + dur
	var s = root.get_node("Settings")
	s.animation_speed = 4.0
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _mouse(pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT, dbl := false) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = pressed
	ev.double_click = dbl
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and button == MOUSE_BUTTON_LEFT else 0
	root.push_input(ev, true)


func _move(pos: Vector2, held: bool) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(ev, true)


func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		root.push_input(ev, true)
		await process_frame


## Picks a point: usually on a random visible Control (so buttons/cards get hit), sometimes anywhere.
func _target() -> Vector2:
	var size := Vector2(1600, 900)
	if current_scene and rng.randf() < 0.8:
		var ctrls: Array = []
		for n in current_scene.find_children("*", "Control", true, false):
			if n.is_visible_in_tree() and n.mouse_filter == Control.MOUSE_FILTER_STOP and n.size.x > 4:
				# Avoid the Quit button so the run continues; quitting is tested separately.
				if n is Button and n.text == "Quit":
					continue
				ctrls.append(n)
		if not ctrls.is_empty():
			var c: Control = ctrls[rng.randi() % ctrls.size()]
			return c.get_global_rect().get_center() + Vector2(rng.randf_range(-8, 8), rng.randf_range(-8, 8))
	return Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y))


func run() -> void:
	var battle_only := OS.get_environment("BATTLE") != ""
	if OS.get_environment("CUSTOM") != "":
		DeckStorage.path = "user://monkey_decks.json"
		var d: Array = []
		for id in CardDB.general_ids():
			for k in 2:
				if d.size() < 40 and DeckRules.can_add("warlock", d, id) == "":
					d.append(id)
		for id in CardDB.class_ids("warlock"):
			if DeckRules.can_add("warlock", d, id) == "":
				d.append(id)
		print("[monkey] custom deck save: '%s'" % DeckStorage.save_deck("player", "warlock", 1, "Monkey", d))
		var st = root.get_node("Settings")
		st.player_class = "warlock"
		st.player_deck_choice = 1
		st.difficulty = "hard"
	change_scene_to_file("res://scenes/battle.tscn" if battle_only else "res://scenes/main_menu.tscn")
	await _frames(10)
	while Time.get_ticks_msec() / 1000.0 < t_end:
		var name: String = current_scene.name if current_scene else "<none>"
		if battle_only and name != "Battle" and current_scene != null:
			change_scene_to_file("res://scenes/battle.tscn")
			await _frames(5)
			continue
		scenes[name] = scenes.get(name, 0) + 1
		if name != last_scene:
			print("[monkey] scene -> ", name)
			last_scene = name
		var r := rng.randf()
		if name == "MainMenu":
			var fo = root.gui_get_focus_owner()
			print("[monkey] main menu r=%.2f focus=%s" % [r, (fo.text if fo is Button else str(fo))])
		if r < 0.55:
			var p := _target()
			_move(p, false)
			await _frames(1)
			_mouse(p, true, MOUSE_BUTTON_LEFT, rng.randf() < 0.05)
			await _frames(1)
			_mouse(p, false)
		elif r < 0.72:
			var a := _target()
			var b := _target()
			_move(a, false)
			await _frames(2)
			_mouse(a, true)
			for i in 5:
				_move(a.lerp(b, (i + 1) / 5.0), true)
				await process_frame
			_mouse(b, false)
		elif r < 0.80:
			var p2 := _target()
			_mouse(p2, true, MOUSE_BUTTON_RIGHT)
			_mouse(p2, false, MOUSE_BUTTON_RIGHT)
		else:
			var keys := [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE]
			var k: Key = keys[rng.randi() % keys.size()]
			if name == "MainMenu":
				print("[monkey]   key ", OS.get_keycode_string(k))
			await _key(k)
		events += 1
		await _frames(rng.randi_range(1, 6))
		# Keep battles moving: if a battle has been going a long time, force an ending sometimes.
		if current_scene != null and current_scene.name == "Battle" and current_scene.game != null and rng.randf() < 0.002 and not current_scene.game.state.is_over():
			current_scene.game.state.players[rng.randi() % 2].bearer.hp = 0
			CombatSystem.check_winner(current_scene.game.state)
			current_scene.game.state.take_events()
			current_scene._check_game_over()
		# Spread the coverage: every 120 events jump to a random screen (random classes/difficulty).
		if events % 120 == 0:
			var st = root.get_node("Settings")
			st.player_class = GameConst.CLASSES[rng.randi() % 6]
			st.ai_class = GameConst.CLASSES[rng.randi() % 6]
			st.difficulty = ["easy", "normal", "hard"][rng.randi() % 3]
			st.player_deck_choice = rng.randi() % 3
			st.builder_class = GameConst.CLASSES[rng.randi() % 6]
			var opts := ["res://scenes/main_menu.tscn", "res://scenes/class_select.tscn", "res://scenes/deck_builder.tscn",
				"res://scenes/battle.tscn", "res://scenes/battle.tscn"]
			change_scene_to_file(opts[rng.randi() % opts.size()])
			await _frames(10)
		# If stuck in a battle for very long, go back to the menu.
		if events % 600 == 0:
			print("[monkey] %d events, scenes visited: %s" % [events, str(scenes)])
	print("[monkey] DONE events=%d scenes=%s" % [events, str(scenes)])
	quit()
