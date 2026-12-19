extends Control
## Class selection: pick a class, an opponent and a difficulty.

var selected := "warrior"
var opponent := "random"
var difficulty := "normal"
var class_buttons := {}
var info_title: Label
var info_backdrop: Control
var info_text: RichTextLabel
var preview_box: HBoxContainer
var opp_option: OptionButton
var my_deck_option: OptionButton
var deck_note: Label


func _ready() -> void:
	Music.play("peace")
	theme = Art.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	selected = Settings.player_class
	difficulty = Settings.difficulty
	var bg := TextureRect.new()
	bg.texture = Art.tex("res://assets/bg/menu_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 16)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 24
	root.offset_bottom = -24
	add_child(root)

	var title := Label.new()
	title.text = "CHOOSE YOUR CLASS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Art.title_font())
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Art.GOLD.lightened(0.2))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 10)
	root.add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	root.add_child(row)
	for cls in GameConst.CLASSES:
		var b := ClassTile.new()
		b.class_id = cls
		b.pressed.connect(_select.bind(cls))
		row.add_child(b)
		class_buttons[cls] = b

	var info := PanelContainer.new()
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(info)
	info_backdrop = ClassBackdrop.new()
	info_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(info_backdrop)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 24)
	info.add_child(ih)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(520, 0)
	left.add_theme_constant_override("separation", 6)
	ih.add_child(left)
	info_title = Label.new()
	info_title.add_theme_font_override("font", Art.title_font())
	info_title.add_theme_font_size_override("font_size", 36)
	left.add_child(info_title)
	info_text = RichTextLabel.new()
	info_text.bbcode_enabled = true
	info_text.fit_content = true
	info_text.custom_minimum_size = Vector2(520, 0)
	info_text.add_theme_font_size_override("normal_font_size", 20)
	info_text.add_theme_font_size_override("bold_font_size", 20)
	left.add_child(info_text)
	preview_box = HBoxContainer.new()
	preview_box.add_theme_constant_override("separation", 12)
	preview_box.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ih.add_child(preview_box)

	var decks := HBoxContainer.new()
	decks.alignment = BoxContainer.ALIGNMENT_CENTER
	decks.add_theme_constant_override("separation", 14)
	root.add_child(decks)
	var yl := Label.new()
	yl.text = "Your deck:"
	decks.add_child(yl)
	my_deck_option = OptionButton.new()
	my_deck_option.custom_minimum_size = Vector2(320, 48)
	decks.add_child(my_deck_option)
	deck_note = Label.new()
	deck_note.add_theme_font_size_override("font_size", 17)
	deck_note.add_theme_color_override("font_color", Color("#cdbfa6"))
	deck_note.custom_minimum_size = Vector2(430, 0)
	deck_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	decks.add_child(deck_note)
	my_deck_option.item_selected.connect(func(_i): _update_deck_note())
	var edit := Button.new()
	edit.text = "Edit Decks"
	edit.custom_minimum_size = Vector2(170, 48)
	edit.pressed.connect(func():
		Settings.builder_class = selected
		get_tree().change_scene_to_file("res://scenes/deck_builder.tscn"))
	decks.add_child(edit)
	if GameConst.is_free_version():
		edit.visible = false  # no Deck Builder in the free version

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 18)
	root.add_child(bottom)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(150, 56)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	bottom.add_child(back)
	var ol := Label.new()
	ol.text = "Opponent:"
	bottom.add_child(ol)
	opp_option = OptionButton.new()
	opp_option.custom_minimum_size = Vector2(190, 50)
	opp_option.add_item("Random")
	for cls in GameConst.CLASSES:
		opp_option.add_item(Art.class_name_of(cls))
	opp_option.item_selected.connect(func(i):
		opponent = "random" if i == 0 else GameConst.CLASSES[i - 1]
		pass)
	bottom.add_child(opp_option)
	var dl := Label.new()
	dl.text = "   Difficulty:"
	bottom.add_child(dl)
	for d in ["easy", "normal", "hard"]:
		var db := Button.new()
		db.text = d.capitalize()
		db.toggle_mode = true
		db.button_pressed = d == difficulty
		db.custom_minimum_size = Vector2(120, 50)
		db.name = "diff_" + d
		db.pressed.connect(_set_difficulty.bind(d))
		bottom.add_child(db)
	var start := Button.new()
	start.text = "BATTLE!"
	start.custom_minimum_size = Vector2(220, 60)
	start.add_theme_font_size_override("font_size", 26)
	var sb := Art.box(Color("#7a5a1c"), Art.GOLD, 3, 14, 8)
	start.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color("#9a7425")
	start.add_theme_stylebox_override("hover", sbh)
	start.pressed.connect(_start)
	bottom.add_child(start)
	_select(selected)


func _set_difficulty(d: String) -> void:
	difficulty = d
	for x in ["easy", "normal", "hard"]:
		var b := find_child("diff_" + x, true, false) as Button
		if b:
			b.button_pressed = x == d
	Sfx.play("click")


func _select(cls: String) -> void:
	selected = cls
	Sfx.play("click")
	for c in class_buttons:
		class_buttons[c].selected = c == cls
		class_buttons[c].queue_redraw()
	var info := CardDB.get_class_info(cls)
	_refresh_deck_options()
	info_backdrop.class_id = cls
	info_backdrop.queue_redraw()
	info_title.text = info.name
	info_title.add_theme_color_override("font_color", Art.class_accent(cls))
	var a: Dictionary = info.ability
	var cost := "%d mana" % int(a.mana_cost)
	if int(a.hp_cost) > 0:
		cost += " + %d HP" % int(a.hp_cost)
	var uses := "Unlimited uses per turn" if int(a.uses_per_turn) == 0 else "Once per turn"
	info_text.text = "[i]%s[/i]\n\n%s\n\n[b]Class ability — %s[/b] (%s · %s)\n%s\n\n[color=#b8adc9]Standard deck: 30 general cards + 20 %s cards. Build your own in Edit Decks.[/color]" % [
		info.tagline, info.playstyle, a.name, cost, uses, a.description, info.name]
	if GameConst.is_free_version():
		info_text.text = info_text.text.replace("Standard deck: 30 general cards + 20 %s cards. Build your own in Edit Decks." % info.name,
			"Two ready decks: Offensive and Defensive. Both use all 20 %s cards." % info.name)
	for ch in preview_box.get_children():
		ch.queue_free()
	var ids := CardDB.class_ids(cls)
	var picks: Array = []
	for r in ["legendary", "epic", "rare"]:
		for id in ids:
			if CardDB.get_card(id).rarity == r and picks.size() < 4:
				picks.append(id)
	for id in picks:
		var holder := Control.new()
		holder.custom_minimum_size = CardView.BASE_SIZE * 1.45
		var cv := CardView.new()
		cv.card_id = id
		cv.scale = Vector2(1.45, 1.45)
		cv.pivot_offset = Vector2.ZERO
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(cv)
		preview_box.add_child(holder)


func _refresh_deck_options() -> void:
	if my_deck_option == null:
		return
	my_deck_option.clear()
	if GameConst.is_free_version():
		for choice in [PresetDecks.OFFENSIVE, PresetDecks.DEFENSIVE]:
			my_deck_option.add_item(PresetDecks.label(choice), choice)
		my_deck_option.selected = 1 if Settings.player_deck_choice == PresetDecks.DEFENSIVE else 0
		_update_deck_note()
		return
	my_deck_option.add_item("Standard deck", 0)
	var pick := 0
	for s in range(1, DeckStorage.SLOTS + 1):
		var d := DeckStorage.get_deck("player", selected, s)
		if d.is_empty() or not d.complete:
			my_deck_option.add_item("Custom deck %d (%s)" % [s, "empty" if d.is_empty() else "draft %d/50" % d.cards.size()], s)
			my_deck_option.set_item_disabled(my_deck_option.item_count - 1, true)
		else:
			my_deck_option.add_item("Custom %d: %s" % [s, d.name], s)
			if Settings.player_deck_choice == s:
				pick = my_deck_option.item_count - 1
	my_deck_option.selected = pick
	_update_deck_note()


func _update_deck_note() -> void:
	if deck_note == null:
		return
	var choice := my_deck_option.get_item_id(my_deck_option.selected)
	if PresetDecks.is_preset(choice):
		deck_note.text = PresetDecks.description(choice)
	elif choice == 0:
		deck_note.text = "Standard deck: the computer also uses its class's standard deck."
	else:
		deck_note.text = "Custom deck: the computer will build its own custom deck for this match (revealed after the match)."


func _start() -> void:
	Sfx.play("click")
	Settings.player_deck_choice = my_deck_option.get_item_id(my_deck_option.selected)
	Settings.online = false
	Settings.player_class = selected
	Settings.difficulty = difficulty
	if opponent == "random":
		Settings.pick_random_ai_class()
	else:
		Settings.ai_class = opponent
	Settings.match_seed = -1
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


class ClassTile:
	extends Control
	signal pressed
	var class_id := ""
	var selected := false
	var hover := false

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(200, 230)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		mouse_entered.connect(func(): hover = true; queue_redraw())
		mouse_exited.connect(func(): hover = false; queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()

	func _draw() -> void:
		var col := Art.class_color(class_id)
		var acc := Art.class_accent(class_id)
		var r := Rect2(Vector2(6, 6), size - Vector2(12, 12))
		if selected:
			draw_style_box(Art.box(Color.TRANSPARENT, Art.GOLD, 4, 18), r.grow(5))
		var sb := Art.box(col.darkened(0.55 if not hover else 0.4), col.lightened(0.2), 3, 16, 8)
		draw_style_box(sb, r)
		var c := Vector2(size.x / 2, 96)
		draw_circle(c, 66, col.darkened(0.2))
		var pic := Art.class_art(class_id)
		if pic:
			Art.draw_round_picture(self, pic, c, 64)
		else:
			draw_circle(c, 58, col)
		draw_arc(c, 66, 0, TAU, 64, Art.GOLD, 3, true)
		if pic:
			Art.draw_class_badge(self, class_id, c + Vector2(0, 60), 14)
		var icon := Art.class_icon(class_id) if pic == null else null
		if icon:
			draw_texture_rect(icon, Rect2(c - Vector2(44, 44) + Vector2(2, 3), Vector2(88, 88)), false, Color(0, 0, 0, 0.4))
			draw_texture_rect(icon, Rect2(c - Vector2(44, 44), Vector2(88, 88)), false, Color.WHITE.lerp(acc, 0.25))
		Art.draw_text_centered(self, Art.title_font(), Art.class_name_of(class_id).to_upper(), Vector2(size.x / 2, 186), 24, Color("#fff4dc"), 5)
		var ab: String = CardDB.get_class_info(class_id).ability.name
		Art.draw_text_centered(self, Art.body_font(), ab, Vector2(size.x / 2, 210), 16, acc, 3)


## The selected class's picture behind the details panel, faded towards the card previews.
class ClassBackdrop:
	extends Control
	var class_id := ""

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var pic := Art.class_art(class_id)
		if pic == null or size.x <= 0:
			return
		var r := Rect2(Vector2(-12, -12), size + Vector2(24, 24))
		Art.draw_cover(self, pic, r, Color(1, 1, 1, 0.55))
		var dark := Color("#161021")
		var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		var a0 := Color(dark, 0.45)
		var a1 := Color(dark, 0.92)
		draw_polygon(pts, PackedColorArray([a0, a1, a1, a0]))
