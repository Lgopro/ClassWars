extends Node
## CLASS WARS online server (authoritative). Run headless:
##   godot --headless --path . res://server/server_main.tscn          (PORT env var, default 8080)
##
## * Lobby: every connected player with a nickname; status Available / Busy / In game vs X.
## * Challenges: expire after 30 s; players in a game (or busy) cannot be challenged.
## * Picks: both players choose class + deck secretly, 60 s; missing picks are auto-filled.
## * Matches: the server runs the rules engine. Clients only send actions and receive redacted
##   views (StateCodec), so hands/decks stay secret and illegal moves are rejected.
## * Turn timer 90 s (turn ends automatically). Disconnect: 60 s to reconnect, otherwise the
##   opponent wins.
## Protocol: JSON text messages over WebSocket; see docs/ONLINE.md.

const PROTOCOL := 1
var CHALLENGE_SECONDS := 30.0
var PICK_SECONDS := 60.0
var TURN_SECONDS := 90.0
var RECONNECT_SECONDS := 60.0
const IDLE_TIMEOUT := 45.0
const MAX_NAME := 16

var tcp := TCPServer.new()
var peers := {}          # peer_id -> {ws, session (name or ""), last}
var sessions := {}       # name -> {name, token, peer, status, match, challenge, gone_at}
var challenges := {}     # id -> {from, to, expires}
var matches := {}        # id -> {...}
var next_id := 1
var data_hash := ""
var quiet := false


func _ready() -> void:
	CardDB.ensure_loaded()
	StateCodec.ensure_hidden_card()
	data_hash = NetCommon.data_hash()
	quiet = OS.get_environment("CW_QUIET") != ""
	if OS.get_environment("CW_FAST_TIMERS") != "":
		# Short timers for automated tests only.
		CHALLENGE_SECONDS = 3.0
		PICK_SECONDS = 4.0
		TURN_SECONDS = 6.0
		RECONNECT_SECONDS = 4.0
	var port := int(OS.get_environment("PORT")) if OS.get_environment("PORT") != "" else 8080
	var err := tcp.listen(port, "*")
	if err != OK:
		push_error("Cannot listen on port %d (error %d)" % [port, err])
		get_tree().quit(1)
		return
	_log("Class Wars server listening on port %d (protocol %d, data %s)" % [port, PROTOCOL, data_hash.substr(0, 8)])


func _log(t: String) -> void:
	if not quiet:
		print("[%s] %s" % [Time.get_time_string_from_system(), t])


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# =================================================================== networking

func _process(_d: float) -> void:
	while tcp.is_connection_available():
		var conn := tcp.take_connection()
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 1 << 20
		ws.outbound_buffer_size = 1 << 22
		if ws.accept_stream(conn) == OK:
			var id := next_id
			next_id += 1
			peers[id] = {"ws": ws, "session": "", "last": _now()}
	for id in peers.keys():
		var p: Dictionary = peers[id]
		var ws: WebSocketPeer = p.ws
		ws.poll()
		var st := ws.get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			while ws.get_available_packet_count() > 0:
				p.last = _now()
				var txt := ws.get_packet().get_string_from_utf8()
				var msg = JSON.parse_string(txt)
				if msg is Dictionary:
					_handle(id, msg)
			if _now() - p.last > IDLE_TIMEOUT:
				ws.close(4000, "idle")
		elif st == WebSocketPeer.STATE_CLOSED:
			_on_closed(id)
		elif st == WebSocketPeer.STATE_CONNECTING and _now() - p.last > 15.0:
			_on_closed(id)
	_tick()


func _send(peer_id: int, msg: Dictionary) -> void:
	if not peers.has(peer_id):
		return
	var ws: WebSocketPeer = peers[peer_id].ws
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))


func _send_to(name: String, msg: Dictionary) -> void:
	if sessions.has(name) and sessions[name].peer >= 0:
		_send(sessions[name].peer, msg)


func _on_closed(peer_id: int) -> void:
	var name: String = peers[peer_id].session
	peers.erase(peer_id)
	if name == "" or not sessions.has(name) or sessions[name].peer != peer_id:
		return
	var s: Dictionary = sessions[name]
	s.peer = -1
	if s.status in ["in_game", "picking"]:
		s.gone_at = _now()
		_log("%s disconnected during a match (60 s to reconnect)" % name)
		var m: Dictionary = matches.get(s.match, {})
		if not m.is_empty():
			_send_to(_other(m, name), {"type": "opponent_status", "connected": false, "seconds": RECONNECT_SECONDS})
	else:
		_close_challenges_of(name, "unavailable")
		sessions.erase(name)
		_log("%s left" % name)
	_broadcast_lobby()


# =================================================================== messages

func _handle(peer_id: int, msg: Dictionary) -> void:
	var name: String = peers[peer_id].session
	var t: String = str(msg.get("type", ""))
	if t == "ping":
		_send(peer_id, {"type": "pong"})
		return
	if t == "hello":
		_hello(peer_id, msg)
		return
	if name == "" or not sessions.has(name):
		_send(peer_id, {"type": "error", "code": "not_logged_in", "message": "Say hello first."})
		return
	match t:
		"challenge":
			_challenge(name, str(msg.get("to", "")))
		"cancel_challenge":
			_cancel_challenge(name)
		"respond":
			_respond(name, str(msg.get("from", "")), typeof(msg.get("accept")) == TYPE_BOOL and msg.get("accept"))
		"pick":
			_pick(name, str(msg.get("class", "")), msg.get("deck", []))
		"action":
			_action(name, msg.get("action", {}))
		"resign":
			_resign(name)
		"leave_match":
			_leave_match(name)
		_:
			_send(peer_id, {"type": "error", "code": "unknown", "message": "Unknown message %s." % t})


static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		var c := ch.unicode_at(0)
		# Letters/digits of any language, space, _ and -; no invisible or direction-changing characters.
		var invisible := (c >= 0x80 and c <= 0xA0) or (c >= 0x200B and c <= 0x200F) or (c >= 0x2028 and c <= 0x202F) \
			or (c >= 0x2060 and c <= 0x206F) or c == 0xFEFF or c == 0xAD or (c >= 0xFFF0)
		if (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or ch in [" ", "_", "-"] or (c > 127 and not invisible):
			if ch == " " and out.ends_with(" "):
				continue  # "Ann  Lee" -> "Ann Lee"
			out += ch
	return out.strip_edges().substr(0, MAX_NAME)


## Nicknames are unique ignoring upper/lower case: "Ann", "ann" and "ANN" are the same name.
static func name_key(name: String) -> String:
	return name.to_lower()


## The session that already uses this nickname (in any letter case), or "" if it's free.
func _session_with_name(name: String) -> String:
	var k := name_key(name)
	for n in sessions:
		if name_key(n) == k:
			return n
	return ""


func _hello(peer_id: int, msg: Dictionary) -> void:
	if peers[peer_id].session != "":
		# A second hello on the same connection would leave a ghost session behind.
		_send(peer_id, {"type": "error", "code": "already_logged_in", "message": "You are already logged in."})
		return
	if Match.num(msg.get("protocol", 0)) != PROTOCOL or str(msg.get("data", "")) != data_hash:
		_send(peer_id, {"type": "error", "code": "version", "message": "Your game version does not match the server. Please update the game."})
		return
	var name := clean_name(str(msg.get("name", "")))
	if name.length() < 2:
		_send(peer_id, {"type": "error", "code": "name", "message": "Choose a nickname of 2–16 letters or digits."})
		return
	var token := str(msg.get("token", ""))
	var existing := _session_with_name(name)
	if existing != "":
		name = existing
		var s: Dictionary = sessions[name]
		if s.peer < 0 and token != "" and token == s.token:
			# Reconnect within the grace period.
			s.peer = peer_id
			peers[peer_id].session = name
			_send(peer_id, {"type": "welcome", "name": name, "token": s.token, "resumed": true})
			_log("%s reconnected" % name)
			var m: Dictionary = matches.get(s.match, {})
			if not m.is_empty():
				_send_to(_other(m, name), {"type": "opponent_status", "connected": true})
				if m.phase == "pick":
					_send(peer_id, {"type": "pick_start", "opponent": _other(m, name), "seconds": maxf(0, m.pick_deadline - _now())})
				elif m.phase == "play":
					_send_match_view(m, name, "match_start", [])
			_broadcast_lobby()
			return
		_send(peer_id, {"type": "error", "code": "name_taken",
			"message": "The nickname \"%s\" is already used by a player who is online. Please choose another nickname." % name})
		return
	var tok := "%d-%d" % [randi(), Time.get_ticks_usec()]
	sessions[name] = {"name": name, "token": tok, "peer": peer_id, "status": "lobby", "match": -1, "challenge": -1, "gone_at": 0.0}
	peers[peer_id].session = name
	_send(peer_id, {"type": "welcome", "name": name, "token": tok, "resumed": false})
	_log("%s joined" % name)
	_broadcast_lobby()


func _lobby_list() -> Array:
	var out: Array = []
	for name in sessions:
		var s: Dictionary = sessions[name]
		var entry := {"name": name, "status": "available", "opponent": ""}
		if s.status in ["in_game", "picking"]:
			entry.status = "in_game"
			var m: Dictionary = matches.get(s.match, {})
			if not m.is_empty():
				entry.opponent = _other(m, name)
		elif s.status == "challenging":
			entry.status = "busy"
		if s.peer < 0:
			entry.status = "in_game" if entry.status == "in_game" else entry.status
			entry["away"] = true
		out.append(entry)
	out.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	return out


func _broadcast_lobby() -> void:
	var list := _lobby_list()
	for name in sessions:
		_send_to(name, {"type": "lobby", "players": list, "you": name})


# =================================================================== challenges

func _challenge(from: String, to: String) -> void:
	var a: Dictionary = sessions[from]
	var err := ""
	if to == from:
		err = "You cannot challenge yourself."
	elif not sessions.has(to):
		err = "%s is not online." % to
	elif sessions[to].status in ["in_game", "picking"]:
		err = "%s is in a game." % to
	elif sessions[to].status == "challenging" or a.status != "lobby":
		err = "%s is busy with another challenge." % to if a.status == "lobby" else "Finish your current challenge first."
	if err != "":
		_send_to(from, {"type": "challenge_closed", "with": to, "reason": "unavailable", "message": err})
		return
	var id := next_id
	next_id += 1
	challenges[id] = {"from": from, "to": to, "expires": _now() + CHALLENGE_SECONDS}
	a.status = "challenging"
	a.challenge = id
	sessions[to].status = "challenging"
	sessions[to].challenge = id
	_send_to(from, {"type": "challenge_out", "to": to, "seconds": CHALLENGE_SECONDS})
	_send_to(to, {"type": "challenge_in", "from": from, "seconds": CHALLENGE_SECONDS})
	_log("%s challenged %s" % [from, to])
	_broadcast_lobby()


func _close_challenge(id: int, reason: String) -> void:
	if not challenges.has(id):
		return
	var c: Dictionary = challenges[id]
	challenges.erase(id)
	for who in [c.from, c.to]:
		if sessions.has(who) and sessions[who].challenge == id:
			sessions[who].challenge = -1
			if sessions[who].status == "challenging":
				sessions[who].status = "lobby"
	if reason != "accepted":
		_send_to(c.from, {"type": "challenge_closed", "with": c.to, "reason": reason})
		_send_to(c.to, {"type": "challenge_closed", "with": c.from, "reason": reason})
	_broadcast_lobby()


func _close_challenges_of(name: String, reason: String) -> void:
	for id in challenges.keys():
		if challenges[id].from == name or challenges[id].to == name:
			_close_challenge(id, reason)


func _cancel_challenge(name: String) -> void:
	var id: int = sessions[name].challenge
	if challenges.has(id) and challenges[id].from == name:
		_close_challenge(id, "cancelled")


func _respond(name: String, from: String, accept: bool) -> void:
	var id: int = sessions[name].challenge
	if not challenges.has(id) or challenges[id].to != name or challenges[id].from != from:
		_send_to(name, {"type": "error", "code": "no_challenge", "message": "That challenge is no longer open."})
		return
	if not accept:
		_close_challenge(id, "declined")
		return
	_close_challenge(id, "accepted")
	_start_pick(from, name)


# =================================================================== picks and matches

func _start_pick(a: String, b: String) -> void:
	var id := next_id
	next_id += 1
	matches[id] = {"id": id, "players": [a, b], "phase": "pick", "picks": {}, "pick_deadline": _now() + PICK_SECONDS,
		"match": null, "turn_deadline": 0.0, "last_turn": -1, "decks": [[], []]}
	for n in [a, b]:
		sessions[n].status = "picking"
		sessions[n].match = id
	_send_to(a, {"type": "pick_start", "opponent": b, "seconds": PICK_SECONDS})
	_send_to(b, {"type": "pick_start", "opponent": a, "seconds": PICK_SECONDS})
	_log("Match %d: %s vs %s — picking" % [id, a, b])
	_broadcast_lobby()


func _pick(name: String, cls: String, deck) -> void:
	var m: Dictionary = matches.get(sessions[name].match, {})
	if m.is_empty() or m.phase != "pick":
		_send_to(name, {"type": "error", "code": "no_pick", "message": "Nothing to pick right now."})
		return
	if not GameConst.CLASSES.has(cls):
		_send_to(name, {"type": "error", "code": "bad_class", "message": "Unknown class."})
		return
	var cards: Array = []
	if deck is Array:
		for c in deck:
			cards.append(str(c))
	if not cards.is_empty() and not DeckRules.is_valid(cls, cards):
		_send_to(name, {"type": "error", "code": "bad_deck", "message": "That deck is not legal: " + str(DeckRules.validate(cls, cards)[0])})
		return
	m.picks[name] = {"class": cls, "deck": cards}
	_send_to(name, {"type": "pick_waiting"})
	if m.picks.size() == 2:
		_begin_match(m)


func _begin_match(m: Dictionary) -> void:
	for n in m.players:
		if not m.picks.has(n):
			m.picks[n] = {"class": GameConst.CLASSES[randi() % GameConst.CLASSES.size()], "deck": []}
			_send_to(n, {"type": "info", "message": "Time's up — a random class with the standard deck was chosen for you."})
	var pa: Dictionary = m.picks[m.players[0]]
	var pb: Dictionary = m.picks[m.players[1]]
	var seed_v := randi() % 2000000000
	m.match = Match.create(pa.class, pb.class, seed_v, -1, pa.deck, pb.deck)
	m.decks = [pa.deck if not pa.deck.is_empty() else CardDB.deck_list(pa.class),
		pb.deck if not pb.deck.is_empty() else CardDB.deck_list(pb.class)]
	m.phase = "play"
	m.match.state.take_events()
	m.last_turn = m.match.state.turn_number
	m.turn_deadline = _now() + TURN_SECONDS
	for n in m.players:
		sessions[n].status = "in_game"
	_log("Match %d started: %s (%s) vs %s (%s)" % [m.id, m.players[0], pa.class, m.players[1], pb.class])
	for n in m.players:
		_send_match_view(m, n, "match_start", [])
	_broadcast_lobby()


func _seat_of(m: Dictionary, name: String) -> int:
	return m.players.find(name)


func _other(m: Dictionary, name: String) -> String:
	return m.players[1 - _seat_of(m, name)]


func _send_match_view(m: Dictionary, name: String, type: String, events: Array, extra: Dictionary = {}) -> void:
	var seat := _seat_of(m, name)
	var msg := {"type": type, "view": StateCodec.to_view(m.match.state, seat),
		"events": StateCodec.events_for(events, seat), "turn_left": maxf(0, m.turn_deadline - _now()),
		"opponent": _other(m, name), "turn_seconds": TURN_SECONDS}
	msg.merge(extra)
	_send_to(name, msg)


func _broadcast_update(m: Dictionary, events: Array, actor: String = "") -> void:
	var st: GameState = m.match.state
	if st.turn_number != m.last_turn:
		m.last_turn = st.turn_number
		m.turn_deadline = _now() + TURN_SECONDS
	for n in m.players:
		_send_match_view(m, n, "update", events, {"by_you": n == actor})
	if st.is_over():
		_finish(m, "normal")


func _action(name: String, action) -> void:
	var m: Dictionary = matches.get(sessions[name].match, {})
	if m.is_empty() or m.phase != "play" or not (action is Dictionary):
		_send_to(name, {"type": "action_error", "error": "You are not in a match."})
		return
	var st: GameState = m.match.state
	if st.active != _seat_of(m, name):
		_send_to(name, {"type": "action_error", "error": "It is not your turn."})
		return
	var clean := _clean_action(action)
	var r: Dictionary = m.match.perform(clean)
	if not r.ok:
		_send_to(name, {"type": "action_error", "error": r.error})
		return
	_broadcast_update(m, st.take_events(), name)


static func _clean_action(a: Dictionary) -> Dictionary:
	var t := str(a.get("type", ""))
	match t:
		"play":
			return {"type": "play", "hand_index": Match.num(a.get("hand_index", -1)), "slot": Match.num(a.get("slot", -1)), "target": Match.num(a.get("target", -1))}
		"attack":
			return {"type": "attack", "attacker": Match.num(a.get("attacker", -1)), "target": Match.num(a.get("target", -1))}
		"ability":
			return {"type": "ability", "target": Match.num(a.get("target", -1))}
		"end_turn":
			return {"type": "end_turn"}
	return {"type": "invalid"}


func _resign(name: String) -> void:
	var m: Dictionary = matches.get(sessions[name].match, {})
	if m.is_empty() or m.phase == "over":
		return
	if m.phase == "pick":
		_cancel_pick(m, name)
		return
	_force_win(m, 1 - _seat_of(m, name), "resign")


func _cancel_pick(m: Dictionary, quitter: String) -> void:
	m.phase = "over"
	for n in m.players:
		if sessions.has(n):
			sessions[n].status = "lobby"
			sessions[n].match = -1
			if n != quitter:
				_send_to(n, {"type": "pick_cancelled", "message": "%s left before the match started." % quitter})
			if sessions[n].peer < 0:
				sessions.erase(n)  # was disconnected: don't leave a ghost in the lobby
	matches.erase(m.id)
	_broadcast_lobby()


func _force_win(m: Dictionary, winner_seat: int, reason: String) -> void:
	var st: GameState = m.match.state
	if st.is_over():
		return
	st.winner = winner_seat
	st.emit("game_over", {"winner": winner_seat})
	var evs := st.take_events()
	for n in m.players:
		_send_match_view(m, n, "update", evs, {"by_you": false})
	_finish(m, reason)


func _finish(m: Dictionary, reason: String) -> void:
	if m.phase == "over":
		return
	m.phase = "over"
	var st: GameState = m.match.state
	for i in 2:
		var n: String = m.players[i]
		var result := "draw" if st.winner == GameConst.Winner.DRAW else ("win" if st.winner == i else "loss")
		_send_to(n, {"type": "game_over", "result": result, "reason": reason, "opponent_deck": m.decks[1 - i]})
		if sessions.has(n):
			sessions[n].status = "lobby"
			sessions[n].match = -1
			if sessions[n].peer < 0:
				sessions.erase(n)
	_log("Match %d over (%s): %s" % [m.id, reason, "draw" if st.winner == 2 else m.players[st.winner] + " wins"])
	matches.erase(m.id)
	_broadcast_lobby()


func _leave_match(name: String) -> void:
	_resign(name)


# =================================================================== timers

## Safety net: a disconnected player only stays while a match of theirs is waiting for them to come
## back; a player whose match no longer exists goes back to the lobby.
func _sweep_sessions() -> void:
	var changed := false
	for name in sessions.keys():
		var s: Dictionary = sessions[name]
		var in_match: bool = s.status in ["in_game", "picking"] and matches.has(s.match)
		if s.status in ["in_game", "picking"] and not matches.has(s.match):
			s.status = "lobby"
			s.match = -1
			changed = true
		if s.peer < 0 and not in_match:
			_close_challenges_of(name, "unavailable")
			sessions.erase(name)
			changed = true
	if changed:
		_broadcast_lobby()


func _tick() -> void:
	var now := _now()
	_sweep_sessions()
	for id in challenges.keys():
		if challenges.has(id) and now > challenges[id].expires:
			_close_challenge(id, "expired")
	for id in matches.keys():
		if not matches.has(id):
			continue
		var m: Dictionary = matches[id]
		if m.phase == "pick" and now > m.pick_deadline:
			_begin_match(m)
			continue
		if m.phase != "play":
			continue
		# Disconnect grace period.
		for n in m.players:
			var s: Dictionary = sessions.get(n, {})
			if not s.is_empty() and s.peer < 0 and now - s.gone_at > RECONNECT_SECONDS:
				_log("%s did not reconnect in time" % n)
				_force_win(m, 1 - _seat_of(m, n), "disconnect")
				break
		if m.phase != "play":
			continue
		# Turn timer.
		if now > m.turn_deadline:
			var st: GameState = m.match.state
			var who: String = m.players[st.active]
			m.match.perform({"type": "end_turn"})
			_send_to(who, {"type": "info", "message": "Time's up — your turn was ended."})
			_broadcast_update(m, st.take_events())
