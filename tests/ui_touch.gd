extends SceneTree
## Touch-screen test: drives the game with InputEventScreenTouch / ScreenDrag (as a phone does).
## Godot converts them to mouse events (emulate_mouse_from_touch), exactly like on Android/iOS.
##   CW_TOUCH=1 xvfb-run godot --path . -s res://tests/ui_touch.gd

var fails := 0


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Game (canvas) coordinates -> physical window pixels, as a real touch would report.
func _w(pos: Vector2) -> Vector2:
	return root.get_screen_transform() * pos


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = _w(pos)
	ev.pressed = pressed
	Input.parse_input_event(ev)
	await _frames(2)


func _drag_to(from: Vector2, to: Vector2) -> void:
	for i in 8:
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = _w(from.lerp(to, (i + 1) / 8.0))
		ev.relative = (_w(to) - _w(from)) / 8.0
		Input.parse_input_event(ev)
		await process_frame


func _tap(pos: Vector2) -> void:
	await _touch(pos, true)
	await _touch(pos, false)


func _hold(pos: Vector2, secs: float) -> void:
	await _touch(pos, true)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000:
		await process_frame
	await _touch(pos, false)


func _check(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		fails += 1


func run() -> void:
	var st = root.get_node("Settings")
	_check(st.touch, "touch mode detected (forced via CW_TOUCH)")
	st.player_class = "warrior"
	st.ai_class = "mage"
	st.match_seed = 21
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
	p.hand = ["STD_013", "STD_017", "STD_012", "STD_007"]
	b._sync_all(false)
	await _frames(40)  # let the hand finish sliding into place
	# 1) Drag a card from the hand to slot 0 with a finger.
	var cv = b.hand_views[0]
	var from: Vector2 = cv.position + Vector2(40, 50)
	# Start moving at once: under the slow software renderer used for tests a few frames can already
	# reach the 0.45 s long-press (which correctly opens card details instead of dragging).
	await _touch(from, true)
	await _drag_to(from, b.slot_rect(0, 0).get_center())
	await _touch(b.slot_rect(0, 0).get_center(), false)
	await _frames(20)
	while b.busy:
		await process_frame
	_check(p.board[0] != null and p.board[0].card_id == "STD_013", "drag-to-play with a finger")
	if p.board[0] == null:
		print("ui_touch: aborting, %d failure(s)" % (fails))
		quit(1)
		return
	# 2) Long-press a creature: details, no attack mode.
	p.board[0].sleeping = false
	b._sync_all(false)
	await _hold(b._char_center(p.board[0].uid), 0.7)
	await _frames(3)
	_check(b.detail_panel.visible, "long-press shows the large detail card")
	_check(b.mode == "idle", "long-press does not start an attack")
	await _tap(b._char_center(b.bearer_views[0].uid) + Vector2(0, -200))  # tap empty board -> closes details
	await _frames(3)
	# 3) Tap creature, see Cancel, tap Cancel.
	await _tap(b._char_center(p.board[0].uid))
	await _frames(3)
	_check(b.mode == "target_attack" and b.cancel_btn.visible, "tap a ready creature -> targeting + Cancel button")
	await _tap(b.cancel_btn.get_global_rect().get_center())
	await _frames(3)
	_check(b.mode == "idle" and not b.cancel_btn.visible, "Cancel button cancels targeting")
	# 4) Tap creature then the enemy bearer (no enemy creatures) -> attack.
	# Make sure no enemy Guard protects the bearer (the AI may have played one).
	for i in 5:
		b.game.state.players[1].board[i] = null
	b._sync_all(false)
	await _frames(3)
	var hp_before: int = b.game.state.players[1].bearer.hp
	await _tap(b._char_center(p.board[0].uid))
	await _frames(3)
	await _tap(b._char_center(b.bearer_views[1].uid))
	await _frames(10)
	while b.busy:
		await process_frame
	_check(b.game.state.players[1].bearer.hp < hp_before, "tap-tap attack hits the enemy bearer")
	# 5) Long-press the ability button reads it; does not use it.
	var mana_before: int = p.mana
	await _hold(b.ability_btn.get_global_rect().get_center(), 0.7)
	await _frames(5)
	_check(p.mana == mana_before and b.game.state.players[0].bearer.shield == 0, "long-press on ability does not use it")
	_check(b.detail_panel.visible, "long-press on ability shows its description")
	# 6) Tap the ability button uses it.
	await _tap(b.ability_btn.get_global_rect().get_center())
	await _frames(10)
	while b.busy:
		await process_frame
	_check(b.game.state.players[0].bearer.shield == 1, "tap uses Iron Defense")
	root.get_texture().get_image().save_png("/tmp/touch_battle.png")
	# 7) End turn by tapping, the AI plays, back to us.
	await _tap(b.end_turn_btn.get_global_rect().get_center())
	await _frames(10)
	var g := 0
	while (b.busy or b.game.state.active != 0) and g < 6000:
		await process_frame
		g += 1
	_check(b.game.state.active == 0 and b.game.state.players[0].turns_taken >= 2, "End Turn by tap; AI turn completes")

	# 8) Deck builder: tap adds, long-press previews without adding.
	DeckStorage.path = "user://touch_decks.json"
	change_scene_to_file("res://scenes/deck_builder.tscn")
	await _frames(15)
	var d = current_scene
	var tile = d.pool_views[0]
	var c0: int = d.cards.size()
	await _tap(tile.get_global_rect().get_center())
	await _frames(3)
	_check(d.cards.size() == c0 + 1, "tap a card in the Deck Builder adds it")
	await _hold(d.pool_views[1].get_global_rect().get_center(), 0.7)
	await _frames(3)
	_check(d.cards.size() == c0 + 1, "long-press does not add")
	await _touch(d.pool_views[2].get_global_rect().get_center(), true)
	await _drag_to(d.pool_views[2].get_global_rect().get_center(), d.pool_views[2].get_global_rect().get_center() + Vector2(0, -160))
	await _touch(d.pool_views[2].get_global_rect().get_center() + Vector2(0, -160), false)
	await _frames(3)
	_check(d.cards.size() == c0 + 1, "a scrolling drag does not add a card")
	DeckStorage.path = "user://decks.json"
	print("ui_touch: %d failure(s)" % fails)
	quit(0 if fails == 0 else 1)
