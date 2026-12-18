extends SceneTree
## Concede test with simulated clicks/taps: ☰ menu -> Concede -> "Keep playing" keeps the match going;
## ☰ -> Concede -> Concede ends it as a defeat with "You conceded." Also concedes during the computer's turn.
## Run with CW_TOUCH=1 for the touch layout.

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


func _button(parent: Node, text: String) -> Button:
	for n in parent.find_children("*", "Button", true, false):
		if n.text == text and n.is_visible_in_tree():
			return n
	return null


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _dialog_button_center(d: Window, btn: Button) -> Vector2:
	return Vector2(d.position) + btn.get_global_rect().get_center()


func _open_concede_dialog(b) -> ConfirmationDialog:
	if b.pause_panel == null:
		await _click(_center(b.find_child("MenuBtn", true, false)))
		await _frames(5)
	var cb := _button(b, "Concede")
	_check(cb != null, "Concede button in the ☰ menu")
	if cb == null:
		return null
	await _click(_center(cb))
	await _frames(5)
	var d: ConfirmationDialog = b.get_node_or_null("ConcedeDialog")
	_check(d != null and d.visible, "Concede asks for confirmation")
	return d


func _text_in(node: Node) -> String:
	var s := ""
	for l in node.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			s += l.text + "\n"
	return s


func _start(seed_value: int) -> Node:
	var st = root.get_node("Settings")
	st.player_class = "warrior"
	st.ai_class = "mage"
	st.match_seed = seed_value
	st.player_deck_choice = 0
	st.animation_speed = 4.0
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(30)
	return current_scene


func run() -> void:
	print("touch mode: ", root.get_node("Settings").touch)
	# --- 1. On your own turn: cancel first, then concede.
	var b = await _start(21)
	while b.busy or b.game.state.active != 0:
		await process_frame
	var d := await _open_concede_dialog(b)
	if d:
		await _click(_dialog_button_center(d, d.get_cancel_button()))
		await _frames(10)
		_check(not b.game.state.is_over() and not b.game_over_shown, "'Keep playing' keeps the match going")
		_check(b.get_node_or_null("ConcedeDialog") == null or not b.get_node("ConcedeDialog").visible, "dialog closed")
	d = await _open_concede_dialog(b)
	if d:
		await _click(_dialog_button_center(d, d.get_ok_button()))
		await _frames(90)
		_check(b.game.state.winner == 1, "conceding makes the computer win")
		_check(b.game_over_shown, "game-over screen shown")
		var txt := _text_in(b)
		_check("DEFEAT" in txt, "it says DEFEAT")
		_check("You conceded." in txt, "it says 'You conceded.'")
		_check(_button(b, "View Enemy Deck") != null and _button(b, "Rematch") != null, "normal Defeat buttons shown")
	# --- 2. During the computer's turn.
	b = await _start(22)
	while b.busy or b.game.state.active != 0:
		await process_frame
	b._on_end_turn_pressed()
	var waited := 0
	while not (b.busy and b.game.state.active == 1) and waited < 300:
		await process_frame
		waited += 1
	_check(b.game.state.active == 1, "computer's turn started")
	d = await _open_concede_dialog(b)
	if d:
		await _click(_dialog_button_center(d, d.get_ok_button()))
		await _frames(150)
		_check(b.game.state.winner == 1, "conceding during the computer's turn works")
		_check(b.game_over_shown and "You conceded." in _text_in(b), "defeat screen after conceding on the computer's turn")
		var n0: int = b.ai.actions_this_turn
		await _frames(60)
		_check(b.ai.actions_this_turn == n0, "computer stopped acting")
	print("ui_concede: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
