extends SceneTree
## Lobby/match rule tests against a real server started with CW_FAST_TIMERS=1 on PORT 8091
## (challenge 3 s, pick 4 s, turn 6 s, reconnect 4 s).

const URL := "ws://127.0.0.1:8091"
var fails := 0


class C:
	var ws := WebSocketPeer.new()
	var inbox: Array = []
	var name := ""
	var token := ""
	func open() -> void:
		ws.connect_to_url(URL)
	func poll() -> void:
		ws.poll()
		while ws.get_available_packet_count() > 0:
			var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if m is Dictionary:
				inbox.append(m)
				if m.type == "welcome":
					token = m.token
	func send(m: Dictionary) -> void:
		ws.send_text(JSON.stringify(m))
	func last(type: String) -> Dictionary:
		for i in range(inbox.size() - 1, -1, -1):
			if inbox[i].type == type:
				return inbox[i]
		return {}
	func take(type: String) -> Dictionary:
		for i in inbox.size():
			if inbox[i].type == type:
				var m: Dictionary = inbox[i]
				inbox.remove_at(i)
				return m
		return {}


var clients: Array = []


func _initialize() -> void:
	run.call_deferred()


func _pump(secs: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000:
		for c in clients:
			c.poll()
		await process_frame


func _check(cond: bool, msg: String) -> void:
	print(("PASS " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _client(name: String, data := "", token := "") -> C:
	var c := C.new()
	c.name = name
	clients.append(c)
	c.open()
	await _pump(0.6)
	c.send({"type": "hello", "name": name, "protocol": NetCommon.PROTOCOL, "data": data if data != "" else NetCommon.data_hash(), "token": token})
	await _pump(0.5)
	return c


func _status(c: C, who: String) -> Dictionary:
	var l := c.last("lobby")
	for p in l.get("players", []):
		if p.name == who:
			return p
	return {}


func run() -> void:
	StateCodec.ensure_hidden_card()
	var bad := await _client("Old", "deadbeef")
	_check(bad.last("error").get("code", "") == "version", "outdated game version rejected")
	var x := await _client("x")
	_check(x.last("error").get("code", "") == "name", "too-short nickname rejected")
	var a := await _client("Ann")
	var b := await _client("Ben")
	var c := await _client("Cai")
	_check(a.last("welcome").get("name", "") == "Ann", "Ann logged in")
	var dup := await _client("Ann")
	_check(dup.last("error").get("code", "") == "name_taken", "duplicate nickname rejected")
	_check(dup.last("welcome").is_empty(), "a duplicate nickname does not get into the lobby")
	var dup2 := await _client("aNN")
	_check(dup2.last("error").get("code", "") == "name_taken", "same nickname in other letter case rejected (aNN vs Ann)")
	var dup3 := await _client("  Ann  ")
	_check(dup3.last("error").get("code", "") == "name_taken", "same nickname with extra spaces rejected")
	var sp1 := await _client("Mo  Li")
	var sp2 := await _client("mo li")
	_check(sp1.last("welcome").get("name", "") == "Mo Li", "double spaces in a nickname are collapsed")
	_check(sp2.last("error").get("code", "") == "name_taken", "'mo li' rejected while 'Mo Li' is online")
	sp1.ws.close()
	await _pump(0.6)
	var sp3 := await _client("mo li")
	_check(sp3.last("welcome").get("name", "") == "mo li", "a nickname is free again once its player leaves")
	sp3.ws.close()
	await _pump(0.3)
	await _pump(0.3)
	_check(_status(c, "Ann").get("status", "") == "available" and _status(c, "Ben").get("status", "") == "available", "lobby lists players as available")
	# Self challenge.
	a.send({"type": "challenge", "to": "Ann"})
	await _pump(0.4)
	_check(a.take("challenge_closed").get("reason", "") == "unavailable", "cannot challenge yourself")
	# Expiry.
	a.send({"type": "challenge", "to": "Ben"})
	await _pump(0.5)
	_check(not b.take("challenge_in").is_empty(), "Ben receives the challenge")
	_check(_status(c, "Ben").get("status", "") == "busy", "players in a pending challenge show as busy")
	c.send({"type": "challenge", "to": "Ben"})
	await _pump(0.4)
	_check(c.take("challenge_closed").get("reason", "") == "unavailable", "cannot challenge a busy player")
	await _pump(3.2)
	_check(a.take("challenge_closed").get("reason", "") == "expired", "challenge expires (30 s; 3 s in test mode)")
	b.take("challenge_closed")
	# Decline.
	a.send({"type": "challenge", "to": "Ben"})
	await _pump(0.4)
	b.take("challenge_in")
	b.send({"type": "respond", "from": "Ann", "accept": false})
	await _pump(0.4)
	_check(a.take("challenge_closed").get("reason", "") == "declined", "challenge can be declined")
	# Accept -> pick.
	a.send({"type": "challenge", "to": "Ben"})
	await _pump(0.4)
	b.take("challenge_in")
	b.send({"type": "respond", "from": "Ann", "accept": true})
	await _pump(0.4)
	_check(not a.take("pick_start").is_empty() and not b.take("pick_start").is_empty(), "accepting starts class/deck selection for both")
	var st := _status(c, "Ann")
	_check(st.get("status", "") == "in_game" and st.get("opponent", "") == "Ben", "lobby shows Ann in game vs Ben")
	c.send({"type": "challenge", "to": "Ann"})
	await _pump(0.4)
	var r := c.take("challenge_closed")
	_check(r.get("reason", "") == "unavailable" and str(r.get("message", "")).contains("in a game"), "cannot challenge someone in a game")
	# Secret picks.
	a.send({"type": "pick", "class": "mage", "deck": []})
	await _pump(0.4)
	var leaked := false
	for m in b.inbox:
		if JSON.stringify(m).contains("mage"):
			leaked = true
	_check(not leaked, "opponent's class is secret until both have picked")
	b.send({"type": "pick", "class": "warrior", "deck": ["STD_001"]})
	await _pump(0.4)
	_check(b.take("error").get("code", "") == "bad_deck", "illegal custom deck rejected by the server")
	b.send({"type": "pick", "class": "warrior", "deck": []})
	await _pump(0.6)
	var ma := a.take("match_start")
	var mb := b.take("match_start")
	_check(not ma.is_empty() and not mb.is_empty(), "match starts when both picked")
	if ma.is_empty() or mb.is_empty():
		_finish()
		return
	_check(ma.view.players[0].cls == "mage" and mb.view.players[0].cls == "warrior", "each player sees themselves as seat 0")
	var hidden := true
	for card in ma.view.players[1].hand:
		if card != StateCodec.HIDDEN:
			hidden = false
	_check(hidden and typeof(ma.view.players[0].deck) == TYPE_FLOAT, "opponent hand hidden, decks sent as counts")
	var a_first: bool = int(ma.view.active) == 0
	var first: C = a if a_first else b
	var second: C = b if a_first else a
	second.send({"type": "action", "action": {"type": "end_turn"}})
	await _pump(0.4)
	_check(second.take("action_error").get("error", "") == "It is not your turn.", "acting on the opponent's turn is rejected")
	first.send({"type": "action", "action": {"type": "attack", "attacker": 999, "target": 1}})
	await _pump(0.4)
	_check(not first.take("action_error").is_empty(), "illegal action rejected by the server")
	# Turn timer.
	first.inbox.clear()
	await _pump(6.6)
	var up := first.last("update")
	_check(not up.is_empty() and int(up.view.active) == 1, "turn ends automatically when the timer runs out (90 s; 6 s in test mode)")
	# Disconnect + reconnect.
	var tok := second.token
	second.ws.close()
	await _pump(0.8)
	_check(first.last("opponent_status").get("connected", true) == false, "opponent is told about a disconnect")
	clients.erase(second)
	var back := await _client(second.name, "", tok)
	await _pump(0.5)
	_check(back.last("welcome").get("resumed", false) and not back.last("match_start").is_empty(), "reconnect with token resumes the match")
	# Disconnect for good -> forfeit.
	back.ws.close()
	clients.erase(back)
	await _pump(5.0)
	var go := first.last("game_over")
	_check(go.get("result", "") == "win" and go.get("reason", "") == "disconnect", "no reconnect within 60 s (4 s in test mode) -> opponent wins")
	_check(go.has("opponent_deck") and go.opponent_deck.size() == 50, "opponent's deck revealed after the match")
	await _pump(0.4)
	_check(_status(c, first.name).get("status", "") == "available", "winner is back in the lobby as available")
	_finish()


func _finish() -> void:
	print("net_rules: %d failure(s)" % fails)
	quit(0 if fails == 0 else 1)
