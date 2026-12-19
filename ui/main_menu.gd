extends Control
## Title screen.


func _ready() -> void:
	Music.play("peace")
	theme = Art.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = Art.tex("res://assets/bg/menu_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var emblems := Control.new()
	emblems.set_anchors_preset(Control.PRESET_FULL_RECT)
	emblems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(emblems)
	var ring := EmblemRing.new()
	emblems.add_child(ring)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 14)
	cc.add_child(center)

	var title := Label.new()
	title.text = "CLASS WARS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Art.title_font())
	title.add_theme_font_size_override("font_size", 104)
	title.add_theme_color_override("font_color", Art.GOLD.lightened(0.25))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.08))
	title.add_theme_constant_override("outline_size", 18)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 8)
	center.add_child(title)
	var sub := Label.new()
	sub.text = "A Strategic Card Battler"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", Art.title_font())
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color("#d8cbe8"))
	center.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	center.add_child(spacer)

	var items := [["Play", _on_play], ["Play Online", _on_online], ["Deck Builder", _on_decks], ["How to Play", _on_help], ["Settings", _on_settings]]
	if GameConst.is_free_version():
		# The free version is single-player with fixed decks: no Online, no Deck Builder.
		items = items.filter(func(it): return it[0] != "Play Online" and it[0] != "Deck Builder")
	# Browsers and iOS don't let apps close themselves, so Quit is only offered elsewhere.
	if not OS.has_feature("web") and not OS.has_feature("ios"):
		items.append(["Quit", _on_quit])
	for spec in items:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(320, 62)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(spec[1])
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		center.add_child(b)

	var foot := Label.new()
	foot.text = "v2.9.1  ·  Free version  ·  Single-player  ·  Made with Godot" if GameConst.is_free_version() else "v2.9.1  ·  Single-player and online  ·  Made with Godot"
	foot.add_theme_font_size_override("font_size", 16)
	foot.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)


func _on_play() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/class_select.tscn")


func _on_online() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")


func _on_decks() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/deck_builder.tscn")


func _on_help() -> void:
	Sfx.play("click")
	var p := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.custom_minimum_size = Vector2(760, 0)
	t.add_theme_font_size_override("normal_font_size", 19)
	t.add_theme_font_size_override("bold_font_size", 19)
	t.text = """[center][font_size=34][b]How to Play[/b][/font_size][/center]
[b]Goal:[/b] reduce the enemy class bearer from 30 HP to 0. If yours reaches 0, you lose.

[b]Mana:[/b] you start with 1 mana and gain 1 more max mana every turn (up to 10). Mana refills each turn.

[b]Your turn:[/b] draw a card, then play creatures and spells, use your class ability, and attack. Press [b]End Turn[/b] (or Space) when done.

[b]Playing cards:[/b] drag a card from your hand onto one of your 5 battlefield slots (or double-click it). Cards that need a target ask you to click one.

[b]Attacking:[/b] creatures can't attack on the turn they are summoned (unless they are [b]Swift[/b]). Click a ready creature (green glow), then an enemy. Combat damage is dealt both ways. Creatures may attack the enemy bearer directly — unless the enemy has a [b]Guard[/b] creature. Guards must be destroyed first — every creature must obey this, including Marksman. Class abilities (such as the Archer's Precision Shot and the Arcanist's Arcane Spark) ignore Guards. [b]Marksman[/b] creatures deal +1 damage when they attack the enemy bearer.

[b]Shields[/b] absorb damage before HP. [b]Guard[/b] creatures must be attacked first.

[b]Empty deck:[/b] drawing from an empty deck causes exhaustion damage (1, then 2, then 3…).

[b]Custom decks:[/b] in the Deck Builder you can save two 50-card decks per class. Use any of the 130 general cards (including 100 expansion cards) and up to 20 class cards (copies count), max 2 copies per card and 1 per Legendary. Pick your deck before a match; with a custom deck, the computer builds its own deck for the match (shown afterwards). Empty or unfinished slots use the standard deck.

Hover over any card, creature or bearer to see full details. Right-click or Esc cancels."""
	if GameConst.is_free_version():
		var i0 := t.text.find("[b]Custom decks:[/b]")
		var i1 := t.text.find("\n", i0)
		t.text = t.text.substr(0, i0) + "[b]Decks:[/b] every class has two ready decks with all 20 of its class cards. The [b]Offensive[/b] deck is fast and aggressive; the [b]Defensive[/b] deck protects, heals and wins the long game. The computer also uses one of its class's two decks." + t.text.substr(i1)
	vb.add_child(t)
	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(p.queue_free)
	vb.add_child(close)
	add_child(p)
	p.reset_size()
	p.position = size / 2 - p.size / 2


func _on_settings() -> void:
	Sfx.play("click")
	var p := PanelContainer.new()
	p.name = "SettingsPanel"
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	var t := Label.new()
	t.text = "Settings"
	t.add_theme_font_override("font", Art.title_font())
	t.add_theme_font_size_override("font_size", 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var ac := AudioControls.new()
	ac.custom_minimum_size = Vector2(520, 0)
	vb.add_child(ac)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(160, 48)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(p.queue_free)
	vb.add_child(close)
	add_child(p)
	p.reset_size()
	p.position = size / 2 - p.size / 2


func _on_quit() -> void:
	Sfx.play("click")
	var d := ConfirmationDialog.new()
	d.title = "Quit"
	d.dialog_text = "Quit Class Wars?"
	d.ok_button_text = "Quit"
	d.confirmed.connect(func():
		print("QUIT confirmed by the player")
		get_tree().quit())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


class EmblemRing:
	extends Control
	var t := 0.0

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		t += delta * 0.08
		queue_redraw()

	func _draw() -> void:
		var c := get_viewport_rect().size / 2
		for i in GameConst.CLASSES.size():
			var cls: String = GameConst.CLASSES[i]
			var a := t + i * TAU / 6.0
			var p := c + Vector2(cos(a) * 520, sin(a) * 300)
			var col := Art.class_color(cls)
			draw_circle(p, 58, Color(col.darkened(0.4), 0.55))
			var pic := Art.class_art(cls)
			if pic:
				Art.draw_round_picture(self, pic, p, 56, Color(1, 1, 1, 0.6))
			draw_arc(p, 58, 0, TAU, 48, Color(Art.GOLD, 0.45), 2, true)
			var icon := Art.class_icon(cls) if pic == null else null
			if icon:
				draw_texture_rect(icon, Rect2(p - Vector2(36, 36), Vector2(72, 72)), false, Color(Art.class_accent(cls), 0.75))
