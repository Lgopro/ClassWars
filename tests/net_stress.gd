extends SceneTree
## Online server stress / crash test with many raw WebSocket clients in one process.
##   (start a server with CW_FAST_TIMERS=1 first)  URL=ws://127.0.0.1:8093 CLIENTS=30 SECONDS=120 godot --headless --path . -s res://tests/net_stress.gd
## Each client randomly: logs in (also with bad/duplicate/invisible-character names and wrong versions),
## challenges, accepts/declines, picks classes and legal or broken decks, plays legal moves from its view,
## sends garbage (wrong JSON types, non-JSON, huge text, binary, unknown types, actions when not its turn),
## says hello twice, disconnects abruptly and reconnects with its token. At the end a fresh client must
## still log in and get a lobby, and — after everyone leaves — the lobby must be empty (no ghost players).

var url := ""
var clients: Array = []
var rng := RandomNumberGenerator.new()
var counts := {"sent": 0, "garbage": 0, "matches_started": 0, "match_over": 0, "reconnects": 0, "actions_ok": 0, "action_errors": 0, "welcome": 0, "errors_from_server": 0}
var problems := 0
var closing: Array = []  # sockets we closed; polled until the close handshake is done


class Client:
	var ws: WebSocketPeer
	var name := ""
	var token := ""
	var logged := false
	var game: Match = null
	var my_turn_sent := false
	var lobby: Array = []
	var alive := true


func _initialize() -> void:
	url = OS.get_environment("URL") if OS.get_environment("URL") != "" else "ws://127.0.0.1:8093"
	rng.seed = 4242
	run.call_deferred()


func _problem(m: String) -> void:
	problems += 1
	print("PROBLEM ", m)


func _new_client(name: String) -> Client:
	var c := Client.new()
	c.ws = WebSocketPeer.new()
	c.ws.outbound_buffer_size = 1 << 22  # so the oversized garbage messages really reach the server
	c.ws.connect_to_url(url)
	c.name = name
	return c


func _send(c: Client, d) -> void:
	if c.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		c.ws.send_text(JSON.stringify(d))
		counts.sent += 1


func _hello(c: Client) -> void:
	_send(c, {"type": "hello", "name": c.name, "token": c.token, "protocol": NetCommon.PROTOCOL, "data": NetCommon.data_hash()})


func _garbage(c: Client) -> void:
	counts.garbage += 1
	var choices := [
		func(): c.ws.send_text("this is not json {{{"),
		func(): c.ws.send_text("[1,2,3]"),
		func(): c.ws.send_text("null"),
		func(): c.ws.send_text(JSON.stringify({"type": []})),
		func(): c.ws.send_text(JSON.stringify({"type": "action", "action": [1, 2]})),
		func(): c.ws.send_text(JSON.stringify({"type": "action", "action": {"type": "play", "hand_index": [], "slot": {}, "target": null}})),
		func(): c.ws.send_text(JSON.stringify({"type": "action", "action": {"type": "attack", "attacker": 1e300, "target": "NaN"}})),
		func(): c.ws.send_text(JSON.stringify({"type": "pick", "class": ["mage"], "deck": "abc"})),
		func(): c.ws.send_text(JSON.stringify({"type": "pick", "class": "mage", "deck": range(500).map(func(i): return "STD_001")})),
		func(): c.ws.send_text(JSON.stringify({"type": "respond", "from": {}, "accept": [true]})),
		func(): c.ws.send_text(JSON.stringify({"type": "challenge", "to": 12345})),
		func(): c.ws.send_text(JSON.stringify({"type": "hello", "name": "x".repeat(5000), "protocol": "1", "data": 5})),
		func(): c.ws.send_text(JSON.stringify({"type": "zzz_unknown"})),
		func(): c.ws.send_text("x".repeat(200000)),
		func(): c.ws.send_text("y".repeat(1500000)),  # bigger than the server's 1 MB inbound buffer
		func(): c.ws.put_packet(PackedByteArray([0, 255, 1, 2, 3, 200])),
		func(): _send(c, {"type": "resign"}),
		func(): _send(c, {"type": "leave_match"}),
		func(): _send(c, {"type": "cancel_challenge"}),
		func(): _hello(c),  # second hello
		func(): _send(c, {"type": "action", "action": {"type": "end_turn"}}),  # maybe not my turn
	]
	if c.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		choices[rng.randi() % choices.size()].call()


func _on_msg(c: Client, m: Dictionary) -> void:
	match str(m.get("type", "")):
		"welcome":
			c.logged = true
			c.token = m.token
			c.name = m.name
			counts.welcome += 1
		"lobby":
			c.lobby = m.players
		"challenge_in":
			_send(c, {"type": "respond", "from": m.from, "accept": rng.randf() < 0.8})
		"pick_start":
			var cls: String = GameConst.CLASSES[rng.randi() % 6]
			var r := rng.randf()
			var deck: Array = []
			if r < 0.3:
				deck = AIDeckBuilder.build(cls, "easy", rng.randi())
			elif r < 0.4:
				deck = ["NOPE", "STD_001"]  # illegal: server must refuse and keep waiting
			if rng.randf() < 0.9:
				_send(c, {"type": "pick", "class": cls, "deck": deck})
		"match_start", "update":
			if str(m.type) == "match_start":
				counts.matches_started += 1
			c.game = Match.new(StateCodec.from_view(m.view))
			c.my_turn_sent = false
		"action_error":
			counts.action_errors += 1
			c.my_turn_sent = false
		"game_over":
			counts.match_over += 1
			c.game = null
			if rng.randf() < 0.7:
				_send(c, {"type": "leave_match"})
		"error":
			counts.errors_from_server += 1


func _pump(c: Client) -> void:
	c.ws.poll()
	var st := c.ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		while c.ws.get_available_packet_count() > 0:
			var msg = JSON.parse_string(c.ws.get_packet().get_string_from_utf8())
			if msg is Dictionary:
				_on_msg(c, msg)
			else:
				_problem("server sent something that is not a JSON object")
	elif st == WebSocketPeer.STATE_CLOSED:
		c.alive = false


func run() -> void:
	CardDB.ensure_loaded()
	var n := int(OS.get_environment("CLIENTS")) if OS.get_environment("CLIENTS") != "" else 24
	var secs := float(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") != "" else 90.0
	var odd_names := ["", "a", "x".repeat(40), String.chr(0x202E) + "evil", "zero" + String.chr(0x200B) + "width", "שלום", "Émile", "dup", "dup", "  spaced  "]
	for i in n:
		var nm: String = ("Stress%02d" % i) if i >= odd_names.size() else odd_names[i]
		clients.append(_new_client(nm))
	var t_end := Time.get_ticks_msec() / 1000.0 + secs
	var said_hello := {}
	while Time.get_ticks_msec() / 1000.0 < t_end:
		await process_frame
		for oc in closing.duplicate():
			oc.ws.poll()
			if oc.ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
				closing.erase(oc)
		for c in clients.duplicate():
			_pump(c)
			if c.ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
				# closed by us or by the server (e.g. an oversized message): come back with the token
				var nc2 := _new_client(c.name)
				nc2.token = c.token
				counts.reconnects += 1
				clients[clients.find(c)] = nc2
				said_hello.erase(c)
				continue
			if c.ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
				continue
			if not said_hello.has(c):
				said_hello[c] = true
				if rng.randf() < 0.1:
					_send(c, {"type": "hello", "name": c.name, "protocol": 999, "data": "old"})  # wrong version
				_hello(c)
				continue
			var r := rng.randf()
			if r < 0.002:
				# abrupt disconnect, then reconnect with the token
				c.ws.close()
				closing.append(c)
				said_hello.erase(c)
				var nc := _new_client(c.name)
				nc.token = c.token
				counts.reconnects += 1
				clients[clients.find(c)] = nc
				continue
			if r < 0.012:
				_garbage(c)
				continue
			if not c.logged:
				if rng.randf() < 0.01:
					c.name = "Late%03d" % rng.randi_range(0, 999)
					_hello(c)
				continue
			if c.game == null and r < 0.03:
				var avail: Array = c.lobby.filter(func(p): return p.status == "available" and p.name != c.name)
				if not avail.is_empty():
					_send(c, {"type": "challenge", "to": avail[rng.randi() % avail.size()].name})
			if c.game != null and not c.game.state.is_over() and c.game.state.active == 0 and not c.my_turn_sent and rng.randf() < 0.3:
				var legal: Array = c.game.legal_actions()
				var a: Dictionary = {"type": "end_turn"} if legal.is_empty() or rng.randf() < 0.15 else legal[rng.randi() % legal.size()]
				_send(c, {"type": "action", "action": a})
				c.my_turn_sent = true
				counts.actions_ok += 1
	print("[stress] ", counts)
	# A fresh client must still be able to log in.
	var last_lobby_login: Array = []
	var fresh := _new_client("FreshAfterStress")
	var ok := false
	var t1 := Time.get_ticks_msec() / 1000.0
	var hello_sent := false
	while Time.get_ticks_msec() / 1000.0 - t1 < 10.0:
		await process_frame
		fresh.ws.poll()
		if fresh.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if not hello_sent:
				_hello(fresh)
				hello_sent = true
			while fresh.ws.get_available_packet_count() > 0:
				var msg = JSON.parse_string(fresh.ws.get_packet().get_string_from_utf8())
				if msg is Dictionary and msg.get("type") == "lobby":
					ok = true
					last_lobby_login = msg.players
		for c in clients:
			_pump(c)
		if ok:
			break
	if not ok:
		_problem("a fresh client could not log in after the stress run (server dead or stuck?)")
	else:
		print("[stress] fresh client logged in and got the lobby")
	# Everyone leaves; after the reconnect window the lobby must contain only the fresh client.
	for c in clients:
		c.ws.close()
	var t2 := Time.get_ticks_msec() / 1000.0
	var last_lobby: Array = last_lobby_login
	while Time.get_ticks_msec() / 1000.0 - t2 < 25.0:
		await process_frame
		fresh.ws.poll()
		for c in clients + closing:
			c.ws.poll()
		while fresh.ws.get_available_packet_count() > 0:
			var msg = JSON.parse_string(fresh.ws.get_packet().get_string_from_utf8())
			if msg is Dictionary and msg.get("type") == "lobby":
				last_lobby = msg.players
		if last_lobby.size() == 1:
			break
		# keep the fresh client from idling out
		if int(Time.get_ticks_msec() / 1000.0) % 10 == 0:
			_send(fresh, {"type": "ping"})
	var names := last_lobby.map(func(p): return p.name)
	if names != ["FreshAfterStress"]:
		_problem("ghost players left in the lobby after everyone disconnected: %s" % str(names))
	else:
		print("[stress] lobby is clean after everyone left")
	for c in clients:
		var nm: String = c.name
		if nm.contains(String.chr(0x202E)) or nm.contains(String.chr(0x200B)):
			_problem("server accepted an invisible/direction character in a name: %s" % nm.c_escape())
	if counts.matches_started == 0:
		_problem("no match started during the stress run")
	print("net_stress: %d problem(s)" % problems)
	quit(1 if problems > 0 else 0)
