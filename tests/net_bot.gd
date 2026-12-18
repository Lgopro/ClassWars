extends SceneTree
## Network bot: logs in, challenges (or accepts), picks, and plays full matches against the
## real server using the AI on its redacted view. Used by tests/net_test.sh.
##   NAME=Bot1 TARGET=Bot2 GAMES=3 godot --headless --path . -s res://tests/net_bot.gd

var net
var name := ""
var target := ""
var games := 1
var played := 0
var results: Array = []
var game: Match = null
var waiting := false
var ai: AIPlayer
var errors := 0
var actions := 0
var cls := ""
var use_custom := false
var t0 := 0.0


func _initialize() -> void:
	name = OS.get_environment("NAME")
	target = OS.get_environment("TARGET")
	games = int(OS.get_environment("GAMES")) if OS.get_environment("GAMES") != "" else 1
	cls = OS.get_environment("CLASS")
	use_custom = OS.get_environment("CUSTOM") != ""
	t0 = Time.get_ticks_msec() / 1000.0
	go.call_deferred()


func go() -> void:
	net = root.get_node("Net")
	net.message.connect(_on_msg)
	net.url = OS.get_environment("URL") if OS.get_environment("URL") != "" else "ws://127.0.0.1:8090"
	net.connect_to(name)
	while played < games and Time.get_ticks_msec() / 1000.0 - t0 < float(OS.get_environment("LIMIT") if OS.get_environment("LIMIT") != "" else "600"):
		await process_frame
		if game != null and not waiting and game.state.active == 0 and not game.state.is_over():
			var a := ai.choose_action(game)
			waiting = true
			actions += 1
			net.send({"type": "action", "action": a})
	print("BOT %s RESULT games=%d results=%s actions=%d action_errors=%d" % [name, played, str(results), actions, errors])
	quit(0)


func _try_challenge() -> void:
	if target == "" or played >= games:
		return
	for p in net.lobby_players:
		if p.name == target and p.status == "available":
			var me_ok := false
			for q in net.lobby_players:
				if q.name == name and q.status == "available":
					me_ok = true
			if me_ok:
				net.send({"type": "challenge", "to": target})
			return


func _on_msg(m: Dictionary) -> void:
	match m.type:
		"lobby":
			if game == null:
				_try_challenge()
		"challenge_in":
			net.send({"type": "respond", "from": m.from, "accept": true})
		"challenge_closed":
			await create_timer(0.3).timeout
			_try_challenge()
		"pick_start":
			var c: String = cls if cls != "" else GameConst.CLASSES[randi() % 6]
			var deck: Array = []
			if use_custom:
				deck = AIDeckBuilder.build(c, "normal", randi() % 1000)
			net.send({"type": "pick", "class": c, "deck": deck})
		"match_start", "update":
			game = Match.new(StateCodec.from_view(m.view))
			ai = AIPlayer.new("normal", 0, randi())
			waiting = false
		"action_error":
			errors += 1
			print("BOT %s action error: %s" % [name, m.error])
			waiting = true
			net.send({"type": "action", "action": {"type": "end_turn"}})
		"game_over":
			results.append(m.result)
			played += 1
			game = null
			await create_timer(0.5).timeout
			_try_challenge()
		"error":
			print("BOT %s server error: %s" % [name, m.message])
