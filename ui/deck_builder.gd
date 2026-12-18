extends Control
## Deck builder: two custom 50-card decks per class, built from the class's
## 30 standard + 20 class cards. Rules are enforced by DeckRules; this screen only displays them.

var class_id := "warrior"
var slot := 1
var owner_side := "player"     # custom decks belong to the player only (v1.4)
var cards: Array = []          # current working list
var dirty := false
var filter := "all"            # all | class | standard (general)
var cost_filter := -1          # -1 = any, 0..7, 8 = 8+
var cost_buttons := {}

var class_tabs := {}
var slot_buttons: Array = []
var filter_buttons := {}
var name_edit: LineEdit
var pool_grid: GridContainer
var pool_views: Array = []
var list_box: VBoxContainer
var count_label: Label
var class_count_label: Label
var curve: CurveView
var status_label: Label
var preview: CardView
var confirm: ConfirmationDialog
var _pending_switch: Callable


func _ready() -> void:
	Music.play("peace")
	theme = Art.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	class_id = Settings.builder_class if GameConst.CLASSES.has(Settings.builder_class) else "warrior"
	var bg := TextureRect.new()
	bg.texture = Art.tex("res://assets/bg/menu_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 20
	root.offset_right = -20
	root.offset_top = 14
	root.offset_bottom = -14
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# --- top bar: title, classes, slots, name
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	var title := Label.new()
	title.text = "DECK BUILDER"
	title.add_theme_font_override("font", Art.title_font())
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Art.GOLD.lightened(0.2))
	top.add_child(title)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(16, 0)
	top.add_child(sp)
	for cls in GameConst.CLASSES:
		var b := Button.new()
		b.toggle_mode = true
		b.icon = Art.class_icon(cls)
		b.expand_icon = true
		b.tooltip_text = Art.class_name_of(cls)
		b.text = Art.class_name_of(cls)
		b.custom_minimum_size = Vector2(150, 50)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_constant_override("icon_max_width", 30)
		b.pressed.connect(_request_switch.bind(cls, -1))
		top.add_child(b)
		class_tabs[cls] = b

	var second := HBoxContainer.new()
	second.add_theme_constant_override("separation", 10)
	root.add_child(second)
	var ol := Label.new()
	ol.text = "Your decks:"
	second.add_child(ol)
	for s in range(1, DeckStorage.SLOTS + 1):
		var sb := Button.new()
		sb.toggle_mode = true
		sb.custom_minimum_size = Vector2(170, 44)
		sb.add_theme_font_size_override("font_size", 17)
		sb.pressed.connect(_request_switch.bind("", s))
		second.add_child(sb)
		slot_buttons.append(sb)
	var nl := Label.new()
	nl.text = "   Deck name:"
	second.add_child(nl)
	name_edit = LineEdit.new()
	name_edit.custom_minimum_size = Vector2(260, 40)
	name_edit.max_length = DeckStorage.MAX_NAME
	name_edit.text_changed.connect(func(_t): dirty = true)
	name_edit.text_submitted.connect(func(_t): _rename())
	second.add_child(name_edit)
	var rename_btn := Button.new()
	rename_btn.name = "RenameBtn"
	rename_btn.text = "Rename"
	rename_btn.tooltip_text = "Rename this saved deck (its cards are not changed)."
	rename_btn.custom_minimum_size = Vector2(120, 40)
	rename_btn.add_theme_font_size_override("font_size", 16)
	rename_btn.pressed.connect(_rename)
	second.add_child(rename_btn)
	var fl := Label.new()
	fl.text = "   Show:"
	second.add_child(fl)
	for f in [["all", "All"], ["class", "Class"], ["standard", "General"]]:
		var fb := Button.new()
		fb.text = f[1]
		fb.toggle_mode = true
		fb.custom_minimum_size = Vector2(110, 40)
		fb.add_theme_font_size_override("font_size", 16)
		fb.pressed.connect(_set_filter.bind(f[0]))
		second.add_child(fb)
		filter_buttons[f[0]] = fb

	# --- main area: pool (left) and deck (right)
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 14)
	root.add_child(main)

	var pool_panel := PanelContainer.new()
	pool_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(pool_panel)
	var pv := VBoxContainer.new()
	pool_panel.add_child(pv)
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 6)
	pv.add_child(costs)
	var cl := Label.new()
	cl.text = "Cost:"
	costs.add_child(cl)
	for cf in [-1, 1, 2, 3, 4, 5, 6, 7, 8]:
		var cb := Button.new()
		cb.text = "Any" if cf < 0 else ("8+" if cf == 8 else str(cf))
		cb.toggle_mode = true
		cb.custom_minimum_size = Vector2(62 if cf >= 0 else 80, 36)
		cb.add_theme_font_size_override("font_size", 16)
		cb.pressed.connect(_set_cost_filter.bind(cf))
		costs.add_child(cb)
		cost_buttons[cf] = cb
	cost_buttons[-1].button_pressed = true
	var hint := Label.new()
	hint.text = ("Tap a card to add it, hold it to preview; tap a deck row to remove." if Settings.touch else "Left-click to add, right-click to remove.") + " Max %d copies per card (%d per Legendary), max %d class cards. General-only decks are allowed." % [DeckRules.MAX_COPIES, DeckRules.MAX_LEGENDARY_COPIES, DeckRules.MAX_CLASS_CARDS]
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color("#cdbfa6"))
	pv.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	pool_grid = GridContainer.new()
	pool_grid.columns = 7
	pool_grid.add_theme_constant_override("h_separation", 10)
	pool_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(pool_grid)

	var deck_panel := PanelContainer.new()
	deck_panel.custom_minimum_size = Vector2(400, 0)
	main.add_child(deck_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	deck_panel.add_child(dv)
	count_label = Label.new()
	count_label.add_theme_font_override("font", Art.title_font())
	count_label.add_theme_font_size_override("font_size", 26)
	dv.add_child(count_label)
	class_count_label = Label.new()
	class_count_label.add_theme_font_size_override("font_size", 18)
	dv.add_child(class_count_label)
	curve = CurveView.new()
	dv.add_child(curve)
	var ls := ScrollContainer.new()
	ls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dv.add_child(ls)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 2)
	ls.add_child(list_box)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	dv.add_child(row1)
	var save := Button.new()
	save.name = "SaveBtn"
	save.text = "Save Deck"
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sbx := Art.box(Color("#7a5a1c"), Art.GOLD, 3, 12, 6)
	save.add_theme_stylebox_override("normal", sbx)
	save.pressed.connect(_save)
	row1.add_child(save)
	var std := Button.new()
	std.text = "Copy Standard"
	std.tooltip_text = "Start from the class's standard 50-card deck."
	std.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	std.add_theme_font_size_override("font_size", 16)
	std.pressed.connect(func():
		cards = CardDB.deck_list(class_id)
		dirty = true
		_refresh())
	row1.add_child(std)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	dv.add_child(row2)
	for spec in [["Clear", _clear], ["Delete Saved", _delete], ["Back", _back]]:
		var b := Button.new()
		b.text = spec[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(spec[1])
		row2.add_child(b)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(380, 48)
	status_label.add_theme_font_size_override("font_size", 17)
	dv.add_child(status_label)

	preview = CardView.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.pivot_offset = Vector2.ZERO
	preview.scale = Vector2(2.4, 2.4) if Settings.touch else Vector2(1.6, 1.6)
	preview.visible = false
	preview.z_index = 100
	add_child(preview)

	confirm = ConfirmationDialog.new()
	confirm.dialog_text = "Discard unsaved changes to this deck?"
	confirm.confirmed.connect(func(): if _pending_switch.is_valid(): _pending_switch.call())
	add_child(confirm)

	_set_filter("all")
	_load_slot(class_id, 1)


# ---------------------------------------------------------------- state

func _load_slot(cls: String, s: int) -> void:
	class_id = cls
	slot = s
	Settings.builder_class = cls
	var d := DeckStorage.get_deck(owner_side, cls, s)
	cards = d.get("cards", []).duplicate()
	name_edit.text = d.get("name", "%s Deck %d" % [Art.class_name_of(cls), s])
	dirty = false
	_build_pool()
	_refresh()
	var state := " (empty: matches use the standard deck)"
	if not d.is_empty():
		state = "" if d.complete else " (draft: matches use the standard deck until it has 50 cards)"
	_status("Editing your %s Deck %d%s." % [Art.class_name_of(cls), s, state], Color("#e8dcc4"))


func _request_switch(cls: String, s: int) -> void:
	var target_cls := cls if cls != "" else class_id
	var target_slot := s if s > 0 else 1
	if cls == "" and s == slot or (cls == class_id and s < 0):
		_refresh()
		return
	var go := func(): _load_slot(target_cls, target_slot)
	if dirty:
		_pending_switch = go
		confirm.popup_centered()
		_refresh()
	else:
		go.call()


func _set_cost_filter(cf: int) -> void:
	cost_filter = cf
	for k in cost_buttons:
		cost_buttons[k].button_pressed = k == cf
	_build_pool()


func _set_filter(f: String) -> void:
	filter = f
	for k in filter_buttons:
		filter_buttons[k].button_pressed = k == f
	if pool_grid != null and class_id != "":
		_build_pool()


func add_card(card_id: String) -> void:
	var err := DeckRules.can_add(class_id, cards, card_id)
	if err != "":
		_status(err, Color("#ffb0a0"))
		Sfx.play("error")
		return
	cards.append(card_id)
	dirty = true
	Sfx.play("click")
	_refresh()


func remove_card(card_id: String) -> void:
	var i := cards.find(card_id)
	if i < 0:
		return
	cards.remove_at(i)
	dirty = true
	Sfx.play("click", 0.8)
	_refresh()


func _save() -> void:
	var err := DeckStorage.save_deck(owner_side, class_id, slot, name_edit.text, cards)
	if err != "":
		_status("Not saved: " + err, Color("#ffb0a0"))
		Sfx.play("error")
		return
	dirty = false
	Sfx.play("shield")
	var nm: String = DeckStorage.get_deck(owner_side, class_id, slot).name
	if cards.size() < DeckRules.DECK_SIZE:
		_status("Saved draft \"%s\" (%d/%d). Add %d more card(s) to use it in matches." % [nm, cards.size(), DeckRules.DECK_SIZE, DeckRules.DECK_SIZE - cards.size()], Color("#ffd9a0"))
	else:
		_status("Saved \"%s\". Choose it before a match; the computer will then build its own custom deck." % nm, Color("#a8ff9a"))
	_refresh()


func _rename() -> void:
	var err := DeckStorage.rename_deck(owner_side, class_id, slot, name_edit.text)
	if err != "":
		_status("Not renamed: " + err, Color("#ffb0a0"))
		Sfx.play("error")
		return
	var saved := DeckStorage.get_deck(owner_side, class_id, slot)
	name_edit.text = saved.name
	# Renaming alone leaves nothing unsaved unless the cards were also changed.
	dirty = saved.cards != cards
	Sfx.play("shield")
	_status("Renamed to \"%s\"." % saved.name, Color("#a8ff9a"))
	_refresh()


func _clear() -> void:
	cards.clear()
	dirty = true
	_refresh()


func _delete() -> void:
	DeckStorage.delete_deck(owner_side, class_id, slot)
	_load_slot(class_id, slot)
	_status("Deck %d deleted. Matches will use the standard deck for this slot." % slot, Color("#ffd9a0"))


func _back() -> void:
	var go := func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	if dirty:
		_pending_switch = go
		confirm.popup_centered()
	else:
		go.call()


func _status(t: String, c: Color) -> void:
	status_label.text = t
	status_label.add_theme_color_override("font_color", c)


# ---------------------------------------------------------------- views

func _build_pool() -> void:
	for v in pool_grid.get_children():
		v.queue_free()
	pool_views.clear()
	var ids: Array = []
	for id in DeckRules.pool(class_id):
		var cls: String = CardDB.get_card(id)["class"]
		var cost: int = CardDB.get_card(id).cost
		if cost_filter >= 0 and not (cost == cost_filter or (cost_filter == 8 and cost >= 8) or (cost_filter == 1 and cost == 0)):
			continue
		if filter == "all" or (filter == "class" and cls == class_id) or (filter == "standard" and cls == "neutral"):
			ids.append(id)
	for id in DeckRules.sorted(ids):
		var tile := PoolTile.new()
		tile.card_id = id
		tile.builder = self
		pool_grid.add_child(tile)
		pool_views.append(tile)


func _refresh() -> void:
	for cls in class_tabs:
		class_tabs[cls].button_pressed = cls == class_id
	for i in slot_buttons.size():
		var d := DeckStorage.get_deck(owner_side, class_id, i + 1)
		var tag := " (empty)" if d.is_empty() else ("" if d.complete else " (draft)")
		slot_buttons[i].text = "Deck %d%s" % [i + 1, tag]
		slot_buttons[i].button_pressed = i + 1 == slot
	var n := cards.size()
	count_label.text = "%d / %d cards%s" % [n, DeckRules.DECK_SIZE, "  •  unsaved" if dirty else ""]
	count_label.add_theme_color_override("font_color", Color("#a8ff9a") if n == DeckRules.DECK_SIZE else Color("#f4e7c8"))
	var cc := DeckRules.class_card_count(class_id, cards)
	class_count_label.text = "%s cards: %d / %d max   ·   General cards: %d" % [Art.class_name_of(class_id), cc, DeckRules.MAX_CLASS_CARDS, n - cc]
	class_count_label.add_theme_color_override("font_color", Color("#ffd9a0") if cc >= DeckRules.MAX_CLASS_CARDS else Color("#d8cdb8"))
	curve.set_cards(cards)
	for t in pool_views:
		t.count = DeckRules.count_of(cards, t.card_id)
		t.max_count = DeckRules.max_copies(t.card_id)
		t.blocked = t.count < t.max_count and DeckRules.can_add(class_id, cards, t.card_id) != "" and n < DeckRules.DECK_SIZE
		t.queue_redraw()
	for c in list_box.get_children():
		c.queue_free()
	var seen := {}
	for id in DeckRules.sorted(cards):
		if seen.has(id):
			continue
		seen[id] = true
		var card := CardDB.get_card(id)
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text = "%2d   %s%s" % [card.cost, card.name, "   ×%d" % DeckRules.count_of(cards, id) if DeckRules.count_of(cards, id) > 1 else ""]
		row.add_theme_font_override("font", Art.body_font())
		row.add_theme_font_size_override("font_size", 17)
		var col := Art.class_color(card["class"]).darkened(0.45)
		var st := Art.box(col, Art.RARITY_COLORS[card.rarity].darkened(0.2), 1, 6)
		st.content_margin_left = 10
		st.content_margin_top = 2
		st.content_margin_bottom = 2
		row.add_theme_stylebox_override("normal", st)
		var sth := st.duplicate()
		sth.bg_color = col.lightened(0.15)
		row.add_theme_stylebox_override("hover", sth)
		row.tooltip_text = "Tap / click to remove one copy"
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.button_down.connect(func(): row.set_meta("down", get_global_mouse_position()))
		row.pressed.connect(func():
			var d: Vector2 = row.get_meta("down", get_global_mouse_position())
			if d.distance_to(get_global_mouse_position()) <= 14:
				remove_card(id))
		row.mouse_entered.connect(show_preview.bind(id, null))
		row.mouse_exited.connect(hide_preview)
		list_box.add_child(row)


func show_preview(card_id: String, near: Control) -> void:
	preview.card_id = card_id
	preview.visible = true
	var pos := get_global_mouse_position() + Vector2(24, -150)
	var sz := CardView.BASE_SIZE * preview.scale
	if near == null:
		pos = get_global_mouse_position() - Vector2(sz.x + 24, sz.y / 2)
	pos.x = clampf(pos.x, 4, size.x - sz.x - 4)
	pos.y = clampf(pos.y, 4, size.y - sz.y - 4)
	preview.position = pos


func hide_preview() -> void:
	preview.visible = false


class PoolTile:
	extends Control
	var card_id := ""
	var builder
	var count := 0
	var max_count := 2
	var blocked := false
	var card: CardView

	var press_pos := Vector2.ZERO
	var press_time := -1.0

	func _init() -> void:
		custom_minimum_size = CardView.BASE_SIZE * 0.95 + Vector2(0, 4)
		# PASS lets the ScrollContainer receive drags too (touch scrolling).
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _ready() -> void:
		card = CardView.new()
		card.card_id = card_id
		card.scale = Vector2(0.95, 0.95)
		card.pivot_offset = Vector2.ZERO
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.show_behind_parent = true  # copy badge draws on top of the card
		add_child(card)
		mouse_entered.connect(func(): builder.show_preview(card_id, self))
		mouse_exited.connect(func(): builder.hide_preview())

	func _process(_d: float) -> void:
		# Long-press shows the large preview (touch screens have no hover).
		if press_time >= 0.0 and Time.get_ticks_msec() / 1000.0 - press_time > 0.45:
			press_time = -2.0
			builder.show_preview(card_id, self)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				builder.remove_card(card_id)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					press_pos = event.global_position
					press_time = Time.get_ticks_msec() / 1000.0
				else:
					var was_long := press_time == -2.0
					var moved: bool = event.global_position.distance_to(press_pos) > 14
					press_time = -1.0
					# A tap adds the card; a drag (scrolling) or a long-press does not.
					if not moved and not was_long:
						builder.add_card(card_id)
					if Settings.touch:
						builder.hide_preview()
		elif event is InputEventMouseMotion:
			if event.global_position.distance_to(press_pos) > 14 and press_time >= 0.0:
				press_time = -1.0
			if builder.preview.visible and not Settings.touch:
				builder.show_preview(card_id, self)

	func _draw() -> void:
		var full := count >= max_count or blocked
		if card:
			card.modulate = Color(1, 1, 1, 0.55) if full else Color.WHITE
		if count > 0:
			var c := Vector2(size.x - 24, 26)
			draw_circle(c, 22, Color(0, 0, 0, 0.75))
			draw_circle(c, 19, Color("#2f8a3a") if count < max_count else Art.GOLD.darkened(0.15))
			Art.draw_text_centered(self, Art.title_font(), "%d/%d" % [count, max_count], c, 15, Color.WHITE, 4)


class CurveView:
	extends Control
	var buckets: Array = [0, 0, 0, 0, 0, 0, 0, 0]

	func _init() -> void:
		custom_minimum_size = Vector2(380, 96)

	func set_cards(list: Array) -> void:
		buckets = [0, 0, 0, 0, 0, 0, 0, 0]
		for id in list:
			buckets[clampi(CardDB.get_card(id).cost, 0, 7)] += 1
		queue_redraw()

	func _draw() -> void:
		var mx := 1
		for b in buckets:
			mx = maxi(mx, b)
		var w := size.x / 8.0
		for i in 8:
			var h: float = (size.y - 34) * buckets[i] / float(mx)
			var r := Rect2(Vector2(i * w + 6, size.y - 20 - h), Vector2(w - 12, h))
			draw_rect(r, Art.MANA.lightened(0.1))
			if buckets[i] > 0:
				Art.draw_text_centered(self, Art.body_font(), str(buckets[i]), Vector2(r.get_center().x, r.position.y - 9), 14, Color.WHITE, 3)
			Art.draw_text_centered(self, Art.title_font(), ("%d" % i) if i < 7 else "7+", Vector2(i * w + w / 2, size.y - 8), 14, Color("#bcd2ff"), 3)
