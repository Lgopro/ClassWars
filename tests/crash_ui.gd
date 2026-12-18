extends SceneTree
## UI crash test (run under xvfb):
##   1. damaged save files (decks.json / settings.cfg) -> every screen must still open and work;
##   2. rapid scene hopping (also mid-battle, during the computer's turn and during animations);
##   3. window resizes (tiny, wide, tall/portrait) while a battle is running;
##   4. many quick battles at max speed played by the computer on both sides, also in touch mode.
## Script errors are caught by the runner (it fails on any "SCRIPT ERROR" in the log).
##   xvfb-run godot --path . --rendering-driver opengl3 -s res://tests/crash_ui.gd

var problems := 0
var rng := RandomNumberGenerator.new()
const SCENES := ["res://scenes/main_menu.tscn", "res://scenes/class_select.tscn", "res://scenes/deck_builder.tscn",
	"res://scenes/battle.tscn", "res://scenes/online_lobby.tscn"]


func _initialize() -> void:
	rng.seed = 99
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _problem(m: String) -> void:
	problems += 1
	print("PROBLEM ", m)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _open_all_screens(label: String) -> void:
	for sp in SCENES:
		if sp.ends_with("online_lobby.tscn"):
			continue  # needs a server; covered by the online tests
		var st = root.get_node("Settings")
		st.online = false
		change_scene_to_file(sp)
		await _frames(25)
		if current_scene == null:
			_problem("%s: %s did not open" % [label, sp])


func run() -> void:
	var st = root.get_node("Settings")
	st.animation_speed = 4.0
	# ---- 1. damaged save files
	var decks_backup := FileAccess.get_file_as_string("user://decks.json") if FileAccess.file_exists("user://decks.json") else ""
	var cfg_backup := FileAccess.get_file_as_string("user://settings.cfg") if FileAccess.file_exists("user://settings.cfg") else ""
	var broken_decks := [
		"", "{{{ not json", "[1,2,3]", "null", "{\"player\": 5}", "{\"player\": {\"mage\": \"oops\"}}",
		"{\"player\": {\"mage\": [5, null, {\"name\": [1], \"cards\": 7}]}}",
		"{\"player\": {\"mage\": [{\"name\": \"Weird\", \"cards\": [\"NOPE\", \"STD_001\", 12, null, {\"a\": 1}]}]}}",
		JSON.stringify({"player": {"warrior": [{"name": "Huge", "cards": range(300).map(func(i): return "STD_00%d" % (1 + i % 9))}]}}),
		JSON.stringify({"player": {"archer": [{"name": "x".repeat(3000), "cards": ["MAG_001", "MAG_002"]}]}}),
	]
	for i in broken_decks.size():
		_write("user://decks.json", broken_decks[i])
		var d := DeckStorage.get_deck("player", "mage", 1)
		var _r := DeckStorage.resolve("player", "warrior", 1)
		st.builder_class = ["mage", "warrior", "archer"][i % 3]
		st.player_class = st.builder_class
		st.player_deck_choice = 1
		await _open_all_screens("decks.json case %d" % i)
		if current_scene != null and current_scene.name == "Battle":
			pass
	st.player_deck_choice = 0
	for txt in ["", "garbage ][", "[audio]\nmusic=\"loud\"\nsfx=[1,2]\n", "[audio]\nmusic=1e999\nsfx=-5\n", "[audio]\nmusic=nan\n"]:
		_write("user://settings.cfg", txt)
		st._load_audio()
		if is_nan(st.music_volume) or st.music_volume < 0 or st.music_volume > 1 or st.sfx_volume < 0 or st.sfx_volume > 1:
			_problem("damaged settings.cfg gave volumes %s / %s" % [st.music_volume, st.sfx_volume])
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(20)
	print("[crash_ui] damaged save files: done")
	# ---- 2. rapid scene hopping
	for i in 120:
		var sp: String = SCENES[rng.randi() % 4]
		if sp.ends_with("battle.tscn"):
			st.player_class = GameConst.CLASSES[rng.randi() % 6]
			st.ai_class = GameConst.CLASSES[rng.randi() % 6]
			st.difficulty = ["easy", "normal", "hard"][rng.randi() % 3]
		change_scene_to_file(sp)
		await _frames(rng.randi_range(1, 40))
		var cs = current_scene
		if cs != null and cs.name == "Battle" and rng.randf() < 0.5 and cs.game != null:
			# end the turn so the computer is mid-turn when we leave
			if cs.game.state.active == 0 and not cs.busy:
				cs._on_end_turn_pressed()
			await _frames(rng.randi_range(1, 30))
	print("[crash_ui] rapid scene hopping: done")
	# ---- 3. resizes during a battle
	st.player_class = "mage"
	st.ai_class = "warlock"
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(30)
	var sizes := [Vector2i(640, 360), Vector2i(2560, 1080), Vector2i(800, 1280), Vector2i(1200, 540), Vector2i(1024, 768), Vector2i(1600, 900)]
	for sz in sizes:
		DisplayServer.window_set_size(sz)
		root.size = sz
		await _frames(15)
		var b = current_scene
		if b != null and b.game != null and b.game.state.active == 0 and not b.busy:
			b._on_end_turn_pressed()
		await _frames(20)
	print("[crash_ui] resizes: done")
	# ---- 4. many quick computer-vs-computer battles through the real battle screen
	for touch in [false, true]:
		st.touch = touch
		for g in 4:
			st.player_class = GameConst.CLASSES[rng.randi() % 6]
			st.ai_class = GameConst.CLASSES[rng.randi() % 6]
			st.match_seed = rng.randi() % 100000
			change_scene_to_file("res://scenes/battle.tscn")
			await _frames(20)
			var b = current_scene
			var brain := AIPlayer.new("easy", 0, g)
			var steps := 0
			while b.game != null and not b.game.state.is_over() and steps < 400:
				await process_frame
				if b.busy or b.game.state.active != 0:
					continue
				var a := brain.choose_action(b.game)
				steps += 1
				match a.type:
					"end_turn":
						b._on_end_turn_pressed()
					_:
						var r: Dictionary = b.game.perform(a)
						if not r.ok:
							_problem("battle screen refused an AI action: %s" % r.error)
							b._on_end_turn_pressed()
						else:
							await b._animate(b.game.state.take_events())
							b._sync_all()
							b._check_game_over()
			var w := 0
			while not b.game_over_shown and w < 300:
				await process_frame
				w += 1
			if not b.game.state.is_over():
				_problem("battle %d (touch=%s) did not finish in %d steps" % [g, touch, steps])
			elif not b.game_over_shown:
				_problem("battle %d (touch=%s): game-over screen not shown" % [g, touch])
	st.touch = false
	print("[crash_ui] screen battles: done")
	# restore the user's files
	if decks_backup != "":
		_write("user://decks.json", decks_backup)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://decks.json"))
	if cfg_backup != "":
		_write("user://settings.cfg", cfg_backup)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	st._load_audio()
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(10)
	print("crash_ui: %d problem(s)" % problems)
	quit(1 if problems > 0 else 0)
