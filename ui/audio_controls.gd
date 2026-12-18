class_name AudioControls
extends VBoxContainer
## Two volume sliders (Music, Sound effects). Changes apply at once and are saved when released.


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_row("Music", Settings.music_volume, func(v): Settings.set_music_volume(v), "MusicSlider")
	_row("Sound effects", Settings.sfx_volume, func(v): Settings.set_sfx_volume(v), "SfxSlider")


func _row(label: String, value: float, on_change: Callable, node_name: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(150, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.name = node_name
	s.min_value = 0
	s.max_value = 100
	s.step = 1
	s.value = round(value * 100)
	s.custom_minimum_size = Vector2(220, 44 if Settings.touch else 28)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	var pct := Label.new()
	pct.text = "%d%%" % int(s.value)
	pct.custom_minimum_size = Vector2(52, 0)
	s.value_changed.connect(func(v):
		pct.text = "%d%%" % int(v)
		on_change.call(v / 100.0)
		Settings.save_audio())
	if node_name == "SfxSlider":
		s.drag_ended.connect(func(_changed): Sfx.play("click"))
	h.add_child(s)
	h.add_child(pct)
	add_child(h)
