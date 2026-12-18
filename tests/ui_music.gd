extends SceneTree
## Music test: peaceful music on menus, battle music in a fight, fiercer music at <=10 HP,
## victory/defeat stinger then peaceful music again, and the volume sliders (saved to user://settings.cfg).
##   xvfb-run godot --path . -s res://tests/ui_music.gd

var fails := 0


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		fails += 1


func _click(pos: Vector2) -> void:
	var sp: Vector2 = root.get_screen_transform() * pos
	for p in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = sp
		ev.global_position = sp
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = p
		Input.parse_input_event(ev)
		await _frames(3)


func _button(parent: Node, text: String) -> Button:
	for n in parent.find_children("*", "Button", true, false):
		if n.text == text and n.is_visible_in_tree():
			return n
	return null


func run() -> void:
	var music = root.get_node("Music")
	var st = root.get_node("Settings")
	for t in ["peace", "battle", "battle_intense", "victory", "defeat"]:
		var s: AudioStream = load("res://assets/music/%s.ogg" % t)
		_check(s != null and s.get_length() > 5.0, "%s.ogg loads (%.1f s)" % [t, s.get_length() if s else 0.0])
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(20)
	_check(music.current == "peace", "main menu plays the peaceful music")
	await _frames(60)
	var pl: AudioStreamPlayer = music._players[music._active]
	_check(pl.playing and pl.volume_db > -40, "peaceful music is audible (%.1f dB)" % pl.volume_db)
	# Settings panel with sliders
	var mm = current_scene
	await _click(_button(mm, "Settings").get_global_rect().get_center())
	await _frames(5)
	var ms: HSlider = mm.find_child("MusicSlider", true, false)
	_check(ms != null, "Settings has a Music slider")
	_check(mm.find_child("SfxSlider", true, false) != null, "Settings has a Sound effects slider")
	if ms:
		ms.value = 25
		await _frames(3)
		_check(absf(st.music_volume - 0.25) < 0.001, "music volume set to 25%")
		_check(absf(pl.volume_db - st.music_db()) < 0.5, "music player follows the slider")
		var cf := ConfigFile.new()
		cf.load("user://settings.cfg")
		_check(absf(float(cf.get_value("audio", "music", -1)) - 0.25) < 0.001, "music volume saved")
		ms.value = 60
		await _frames(3)
	# Class select keeps the same track (no restart)
	change_scene_to_file("res://scenes/class_select.tscn")
	await _frames(20)
	_check(music.current == "peace" and music._players[music._active] == pl and pl.playing, "class select keeps the peaceful music playing")
	# Battle
	st.player_class = "warrior"
	st.ai_class = "mage"
	st.match_seed = 41
	st.player_deck_choice = 0
	st.animation_speed = 4.0
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(30)
	var b = current_scene
	_check(music.current == "battle", "battle music in a fight")
	await _frames(120)
	_check(not music._players[1 - music._active].playing, "peaceful music faded out")
	while b.busy or b.game.state.active != 0:
		await process_frame
	if OS.get_environment("SHOT") != "":
		b._toggle_pause()
		await _frames(10)
		_check(b.find_child("MusicSlider", true, false) != null, "pause menu has the Music slider")
		root.get_texture().get_image().save_png(OS.get_environment("SHOT"))
		b._toggle_pause()
		await _frames(5)
	b.game.state.players[1].bearer.hp = 9
	b._sync_all(false)
	await _frames(5)
	_check(music.current == "battle_intense", "fiercer music when a bearer is at 10 HP or less")
	# End the match (concede) -> defeat stinger, then peace
	b._concede()
	var w := 0
	while not music._stinger.playing and w < 600:
		await process_frame
		w += 1
	_check(music._stinger.playing and music._stinger.stream.resource_path.ends_with("defeat.ogg"), "defeat stinger plays")
	_check(music.current == "", "battle music stopped for the stinger")
	var t0 := Time.get_ticks_msec()
	while music.current != "peace" and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	_check(music.current == "peace", "peaceful music returns after the stinger")
	print("ui_music: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
