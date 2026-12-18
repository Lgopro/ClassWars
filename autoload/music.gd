extends Node
## Background music with crossfades (tracks from res://assets/music/, made by tools/gen_music.py).
##   peace           menus, class select, deck builder, online lobby
##   battle          during a fight
##   battle_intense  when either bearer is at 10 HP or less
##   victory/defeat  one-shot stingers at the end of a match, then the peaceful music fades back in

const LOOPS := ["peace", "battle", "battle_intense"]
const FADE := 1.6

var current := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _cache: Dictionary = {}
var _stinger: AudioStreamPlayer
var _after_stinger := ""
var _tweens: Array = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	_stinger = AudioStreamPlayer.new()
	add_child(_stinger)
	_stinger.finished.connect(_on_stinger_finished)


func _enabled() -> bool:
	return DisplayServer.get_name() != "headless"


func _stream(track: String) -> AudioStream:
	if _cache.has(track):
		return _cache[track]
	var path := "res://assets/music/%s.ogg" % track
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = LOOPS.has(track)
	_cache[track] = s
	return s


## Crossfades to a looping track. Does nothing if it is already playing.
func play(track: String) -> void:
	_after_stinger = ""
	if _stinger != null and _stinger.playing:
		_stinger.stop()
	if track == current:
		return
	current = track
	if not _enabled():
		return
	var s := _stream(track)
	var old: AudioStreamPlayer = _players[_active]
	_active = 1 - _active
	var nw: AudioStreamPlayer = _players[_active]
	_fade(1 - _active, old, -80.0, true)
	if s == null:
		return
	nw.stream = s
	nw.volume_db = -50.0
	nw.play()
	_fade(_active, nw, _target_db(), false)


## Stops the loop, plays a one-shot (victory/defeat), then fades `then_track` in.
func stinger(name: String, then_track: String = "peace") -> void:
	current = ""
	_fade(_active, _players[_active], -80.0, true)
	if not _enabled():
		current = then_track
		return
	var s := _stream(name)
	if s == null:
		play(then_track)
		return
	_after_stinger = then_track
	_stinger.stream = s
	_stinger.volume_db = _target_db() + 2.0
	_stinger.play()


func _on_stinger_finished() -> void:
	if _after_stinger != "":
		var t := _after_stinger
		_after_stinger = ""
		play(t)


func stop() -> void:
	current = ""
	_after_stinger = ""
	_stinger.stop()
	for i in 2:
		_fade(i, _players[i], -80.0, true)


func _fade(i: int, p: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	if _tweens[i] != null and _tweens[i].is_valid():
		_tweens[i].kill()
	var tw := create_tween()
	_tweens[i] = tw
	tw.tween_property(p, "volume_db", to_db, FADE).set_trans(Tween.TRANS_SINE)
	if stop_after:
		tw.tween_callback(p.stop)


func _target_db() -> float:
	return Settings.music_db()


## Call after the music volume setting changed.
func apply_volume() -> void:
	var db := _target_db()
	if _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_active]
	if p.playing:
		if _tweens[_active] != null and _tweens[_active].is_valid():
			_tweens[_active].kill()
		p.volume_db = db
	if _stinger.playing:
		_stinger.volume_db = db + 2.0
