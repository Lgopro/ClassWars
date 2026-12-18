extends SceneTree
## Regression test for the "game exits by itself" bug: keyboard keys must never activate the
## main menu's Quit button, and Quit must ask for confirmation.

var fails := 0
var quit_seen := false


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		root.push_input(ev, true)
		await process_frame


func _click(pos: Vector2) -> void:
	for p in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = pos
		ev.global_position = pos
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = p
		root.push_input(ev, true)
		await _frames(2)


func _check(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		fails += 1


func _btn(text: String) -> Button:
	for n in current_scene.find_children("*", "Button", true, false):
		if n.text == text and n.is_visible_in_tree():
			return n
	return null


func run() -> void:
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	var all_none := true
	for b in current_scene.find_children("*", "BaseButton", true, false):
		if b.focus_mode != Control.FOCUS_NONE:
			all_none = false
	_check(all_none, "menu buttons cannot take keyboard focus")
	# Click a button (used to give it focus), then hammer navigation + activation keys.
	var help := _btn("How to Play")
	await _click(help.get_global_rect().get_center())
	await _frames(5)
	var close := _btn("Close")
	if close:
		await _click(close.get_global_rect().get_center())
	for i in 4:
		for k in [KEY_TAB, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_SPACE, KEY_ENTER, KEY_RIGHT, KEY_SPACE]:
			await _key(k)
	await _frames(5)
	_check(root.gui_get_focus_owner() == null, "no control holds focus after key presses")
	_check(current_scene != null and current_scene.name == "MainMenu", "still on the main menu (keys did not activate anything)")
	# Quit asks first.
	var q := _btn("Quit")
	await _click(q.get_global_rect().get_center())
	await _frames(5)
	var dlg: ConfirmationDialog = null
	for n in current_scene.get_children():
		if n is ConfirmationDialog:
			dlg = n
	_check(dlg != null and dlg.visible, "Quit opens a confirmation dialog")
	if dlg:
		dlg.get_cancel_button().pressed.emit()
		await _frames(5)
	_check(current_scene != null and current_scene.name == "MainMenu", "cancelling keeps the game running")
	# In battle: Space with a clicked (formerly focused) menu button must not open/close things.
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(20)
	var b = current_scene
	var menu: Button = b.get_node("MenuBtn")
	_check(menu.focus_mode == Control.FOCUS_NONE, "battle buttons cannot take focus")
	print("ui_focus: %d failure(s)" % fails)
	quit(0 if fails == 0 else 1)
