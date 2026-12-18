extends Node
## Plays short synthesized sound effects from res://assets/sfx/.

var _players: Array = []
var _cache: Dictionary = {}


func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(name: String, pitch: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _cache.get(name)
	if stream == null:
		var path := "res://assets/sfx/%s.wav" % name
		if not ResourceLoader.exists(path):
			return
		stream = load(path)
		_cache[name] = stream
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.volume_db = Settings.sfx_volume_db
			p.play()
			return
