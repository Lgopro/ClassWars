extends SceneTree
## Mage "Arcane Spark" with simulated clicks/taps: ability button -> enemy bearer (1 damage),
## next turn ability button -> own creature (+1 shield, shown on the creature). Run with CW_TOUCH=1 too.

var fails := 0


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	# Screen coordinates (window may be stretched).
	var sp: Vector2 = root.get_screen_transform() * pos
	for p in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = sp
		ev.global_position = sp
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = p
		Input.parse_input_event(ev)
		await _frames(3)


func _check(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		fails += 1


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func run() -> void:
	var st = root.get_node("Settings")
	st.player_class = "mage"
	st.ai_class = "warrior"
	st.match_seed = 31
	st.player_deck_choice = 0
	st.animation_speed = 4.0
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(30)
	var b = current_scene
	while b.busy or b.game.state.active != 0:
		await process_frame
	var p = b.game.state.players[0]
	p.max_mana = 10
	p.mana = 10
	b._sync_all(false)
	await _frames(10)
	var enemy = b.game.state.players[1].bearer
	var hp0: int = enemy.hp + enemy.shield
	await _click(_center(b.ability_btn))
	await _frames(5)
	_check(b.mode == "target_ability", "ability asks for a target")
	await _click(_center(b.bearer_views[1]))
	await _frames(30)
	while b.busy:
		await process_frame
	_check(enemy.hp + enemy.shield == hp0 - 1, "1 damage to the enemy bearer")
	_check(p.mana == 8, "cost 2 mana")
	# Next turn: shield a friendly creature.
	b._on_end_turn_pressed()
	var w := 0
	while (b.busy or b.game.state.active != 0) and w < 3000:
		await process_frame
		w += 1
	if b.game.state.is_over():
		print("match ended early; skipping shield check")
	else:
		p.max_mana = 10
		p.mana = 10
		# Setup only: place a creature with the engine, then refresh the view.
		var ch = EffectSystem.place_creature(b.game.state, "STD_012", 0, p.free_slot())
		b.game.state.take_events()
		b._sync_all(false)
		await _frames(10)
		await _click(_center(b.ability_btn))
		await _frames(5)
		var uv = b.unit_views.get(ch.uid)
		await _click(_center(uv))
		await _frames(30)
		while b.busy:
			await process_frame
		_check(ch.shield == 1, "+1 shield on own creature")
		_check(ch.hp == ch.max_hp, "ally not damaged")
		_check(b.unit_views.get(ch.uid).shield == 1, "creature shows its shield")
		if OS.get_environment("SHOT") != "":
			await _frames(5)
			root.get_texture().get_image().save_png(OS.get_environment("SHOT"))
	print("ui_mage: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
