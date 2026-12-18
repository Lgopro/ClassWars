extends Node
## Global, non-rule settings shared between scenes.

var player_class: String = "warrior"
var ai_class: String = "mage"
var difficulty: String = "normal"   # easy / normal / hard
var match_seed: int = -1
var sfx_volume_db: float = -6.0     # derived from sfx_volume (kept for existing code)
## Volumes 0..1, saved in user://settings.cfg.
var music_volume: float = 0.6
var sfx_volume: float = 0.8
const SETTINGS_PATH := "user://settings.cfg"
var animation_speed: float = 1.0
## Player's deck: 0 = standard deck, 1..2 = custom deck slot.
## With a custom deck, the computer builds its own custom deck (ai/ai_deck_builder.gd).
var player_deck_choice: int = 0
## Class shown when the deck builder opens.
var builder_class: String = "warrior"


## True on phones/tablets (or when forced with the CW_TOUCH environment variable for testing).
var touch: bool = false
## True while playing an online match (set by the online lobby).
var online: bool = false


func _ready() -> void:
	touch = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") \
		or DisplayServer.is_touchscreen_available() or OS.get_environment("CW_TOUCH") != ""
	# Mouse-driven game: buttons must never hold keyboard focus. Otherwise Space/Enter
	# (Space is also the End Turn key) could activate a focused button, e.g. Quit.
	get_tree().node_added.connect(_on_node_added)
	_load_audio()


func _load_audio() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		music_volume = _vol(cf.get_value("audio", "music", music_volume), music_volume)
		sfx_volume = _vol(cf.get_value("audio", "sfx", sfx_volume), sfx_volume)
	_update_sfx_db()


## A volume read from the settings file; anything that isn't a number (a damaged file) keeps the default.
static func _vol(v, fallback: float) -> float:
	if (v is float or v is int) and not is_nan(float(v)):
		return clampf(float(v), 0.0, 1.0)
	return fallback


func save_audio() -> void:
	var cf := ConfigFile.new()
	cf.load(SETTINGS_PATH)
	cf.set_value("audio", "music", music_volume)
	cf.set_value("audio", "sfx", sfx_volume)
	cf.save(SETTINGS_PATH)


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	Music.apply_volume()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_update_sfx_db()


func _update_sfx_db() -> void:
	sfx_volume_db = -80.0 if sfx_volume <= 0.001 else linear_to_db(sfx_volume) - 4.0


## Music sits a little under the sound effects.
func music_db() -> float:
	return -80.0 if music_volume <= 0.001 else linear_to_db(music_volume) - 10.0


func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		n.focus_mode = Control.FOCUS_NONE


func pick_random_ai_class() -> void:
	var options: Array = GameConst.CLASSES.duplicate()
	options.erase(player_class)
	ai_class = options[randi() % options.size()]
