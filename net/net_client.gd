extends Node
## Online client (autoload "Net"). Talks JSON over WebSocket to server/server.gd.
## Emits `message(msg)` for every server message; screens react to the types they care about.

signal message(msg: Dictionary)
signal status_changed(status: String)

const CONFIG := "user://online.cfg"

var ws: WebSocketPeer = null
var url := NetCommon.DEFAULT_SERVER
var nickname := ""
var token := ""
var status := "offline"          # offline | connecting | online | reconnecting
var in_match := false
var last_match_start: Dictionary = {}
var lobby_players: Array = []
var _ping_t := 0.0
var _reconnect_until := 0.0
var _retry_t := 0.0
var _closing := false


func _ready() -> void:
	# Default server address comes from data/online.json (set it after deploying the server).
	var f := FileAccess.open("res://data/online.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.has("server"):
			url = str(d.server)
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) == OK:
		url = cfg.get_value("online", "url", url)
		nickname = cfg.get_value("online", "name", "")


func save_prefs() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("online", "url", url)
	cfg.set_value("online", "name", nickname)
	cfg.save(CONFIG)


func _set_status(s: String) -> void:
	if s != status:
		status = s
		status_changed.emit(s)


func connect_to(server_url: String, name: String) -> void:
	url = server_url.strip_edges()
	if not (url.begins_with("ws://") or url.begins_with("wss://")):
		url = "wss://" + url
	nickname = name.strip_edges()
	token = ""
	save_prefs()
	_open()


func _open() -> void:
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 22
	ws.outbound_buffer_size = 1 << 20
	_closing = false
	var err := ws.connect_to_url(url)
	if err != OK:
		_set_status("offline")
		message.emit({"type": "error", "code": "connect", "message": "Could not connect to %s." % url})
		return
	_set_status("connecting" if status != "reconnecting" else "reconnecting")


func disconnect_from_server() -> void:
	_closing = true
	in_match = false
	token = ""
	if ws:
		ws.close()
	_set_status("offline")


func send(msg: Dictionary) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))


func _process(delta: float) -> void:
	if ws == null:
		_try_reconnect(delta)
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if status == "connecting" or status == "reconnecting":
			send({"type": "hello", "name": nickname, "token": token, "protocol": NetCommon.PROTOCOL, "data": NetCommon.data_hash()})
			_set_status("handshake")
		while ws.get_available_packet_count() > 0:
			var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if msg is Dictionary:
				_on_message(msg)
		_ping_t += delta
		if _ping_t > 15.0:
			_ping_t = 0.0
			send({"type": "ping"})
	elif st == WebSocketPeer.STATE_CLOSED:
		ws = null
		if _closing:
			_set_status("offline")
		elif in_match and token != "":
			# Lost connection during a match: keep retrying for up to 60 s.
			_set_status("reconnecting")
			_reconnect_until = Time.get_ticks_msec() / 1000.0 + 60.0
			_retry_t = 0.0
			message.emit({"type": "connection_lost", "reconnecting": true})
		else:
			var was := status
			_set_status("offline")
			message.emit({"type": "connection_lost", "reconnecting": false, "was": was})


func _try_reconnect(delta: float) -> void:
	if status != "reconnecting":
		return
	if Time.get_ticks_msec() / 1000.0 > _reconnect_until:
		_set_status("offline")
		in_match = false
		message.emit({"type": "connection_lost", "reconnecting": false, "was": "reconnecting"})
		return
	_retry_t -= delta
	if _retry_t <= 0.0:
		_retry_t = 3.0
		_open()


func _on_message(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"welcome":
			nickname = msg.name
			token = msg.token
			_set_status("online")
		"error":
			if msg.get("code", "") in ["version", "name", "name_taken"]:
				_closing = true
				ws.close()
		"lobby":
			lobby_players = msg.players
		"match_start":
			in_match = true
			last_match_start = msg
		"game_over":
			in_match = false
		"pick_start":
			in_match = true
		"pick_cancelled":
			in_match = false
	message.emit(msg)
