extends Control
## Online tab: connect with a nickname, see who is online / in a game, challenge players,
## answer challenges, then secretly pick class + deck. The match itself runs on the server.

var mode := "connect"            # connect | lobby | pick | waiting_pick
var root_box: VBoxContainer
var connect_panel: PanelContainer
var lobby_panel: PanelContainer
var pick_panel: PanelContainer
var name_edit: LineEdit
var connect_btn: Button
var status_label: Label
var you_label: Label
var list_box: VBoxContainer
var out_bar: PanelContainer
var out_label: Label
var in_popup: PanelContainer
var in_label: Label
var toast: Label
var pick_title: Label
var pick_timer_label: Label
var class_buttons := {}
var deck_option: OptionButton
var ready_btn: Button
var pick_class := "warrior"

var out_to := ""
var out_deadline := 0.0
var in_from := ""
var in_deadline := 0.0
var pick_deadline := 0.0
var opponent := ""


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
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40 if side in ["left", "right"] else 24)
	add_child(margin)
	root_box = VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 14)
	margin.add_child(root_box)
	var title := Label.new()
	title.text = "PLAY ONLINE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Art.title_font())
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Art.GOLD.lightened(0.2))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 10)
	root_box.add_child(title)
	_build_connect()
	_build_lobby()
	_build_pick()
	toast = Label.new()
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 22)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.add_theme_constant_override("outline_size", 6)
	root_box.add_child(toast)
	_build_challenge_popup()
	Net.message.connect(_on_msg)
	Net.status_changed.connect(func(_s): _refresh())
	Settings.online = false
	if Net.status == "online":
		_set_mode("lobby")
		_render_list(Net.lobby_players)
	else:
		_set_mode("connect")


func _process(_d: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if out_to != "":
		out_label.text = "Waiting for %s to answer…  %ds" % [out_to, maxi(0, int(ceil(out_deadline - now)))]
	if in_from != "":
		in_label.text = "%s challenges you!\n%ds to answer" % [in_from, maxi(0, int(ceil(in_deadline - now)))]
	if mode in ["pick", "waiting_pick"]:
		pick_timer_label.text = "%ds" % maxi(0, int(ceil(pick_deadline - now)))


# ------------------------------------------------------------------ building

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(p)
	return p


func _build_connect() -> void:
	connect_panel = _panel()
	var cc := CenterContainer.new()
	connect_panel.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(640, 0)
	cc.add_child(v)
	var info := Label.new()
	info.text = "Enter a nickname to join the online lobby. You can see who is playing and challenge anyone who is not in a game."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var l1 := Label.new()
	l1.text = "Nickname"
	v.add_child(l1)
	name_edit = LineEdit.new()
	name_edit.max_length = 16
	name_edit.placeholder_text = "2–16 letters or digits"
	name_edit.text = Net.nickname
	name_edit.custom_minimum_size = Vector2(0, 52)
	name_edit.text_submitted.connect(func(_t): _on_connect())
	v.add_child(name_edit)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	v.add_child(hb)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(160, 56)
	back.pressed.connect(_to_menu)
	hb.add_child(back)
	connect_btn = Button.new()
	connect_btn.text = "Connect"
	connect_btn.custom_minimum_size = Vector2(240, 56)
	connect_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	connect_btn.add_theme_stylebox_override("normal", Art.box(Color("#7a5a1c"), Art.GOLD, 3, 12, 6))
	connect_btn.pressed.connect(_on_connect)
	hb.add_child(connect_btn)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status_label)


func _build_lobby() -> void:
	lobby_panel = _panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	lobby_panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	you_label = Label.new()
	you_label.add_theme_font_override("font", Art.title_font())
	you_label.add_theme_font_size_override("font_size", 24)
	you_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(you_label)
	var leave := Button.new()
	leave.text = "Disconnect"
	leave.pressed.connect(func():
		Net.disconnect_from_server()
		_set_mode("connect"))
	top.add_child(leave)
	var menu := Button.new()
	menu.text = "Main Menu"
	menu.pressed.connect(_to_menu)
	top.add_child(menu)
	var hdr := Label.new()
	hdr.text = "Players online"
	hdr.add_theme_color_override("font_color", Color("#cdbfa6"))
	v.add_child(hdr)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	sc.add_child(list_box)
	out_bar = PanelContainer.new()
	var oh := HBoxContainer.new()
	out_bar.add_child(oh)
	out_label = Label.new()
	out_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oh.add_child(out_label)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(func(): Net.send({"type": "cancel_challenge"}))
	oh.add_child(cancel)
	v.add_child(out_bar)
	out_bar.visible = false


func _build_challenge_popup() -> void:
	in_popup = PanelContainer.new()
	in_popup.z_index = 20
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	in_popup.add_child(v)
	in_label = Label.new()
	in_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	in_label.add_theme_font_override("font", Art.title_font())
	in_label.add_theme_font_size_override("font_size", 30)
	v.add_child(in_label)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	v.add_child(hb)
	var dec := Button.new()
	dec.text = "Decline"
	dec.custom_minimum_size = Vector2(200, 60)
	dec.pressed.connect(func(): _answer(false))
	hb.add_child(dec)
	var acc := Button.new()
	acc.name = "AcceptBtn"
	acc.text = "Accept"
	acc.custom_minimum_size = Vector2(200, 60)
	acc.add_theme_stylebox_override("normal", Art.box(Color("#2f7a3a"), Art.GOLD, 3, 12, 6))
	acc.pressed.connect(func(): _answer(true))
	hb.add_child(acc)
	add_child(in_popup)
	in_popup.visible = false


func _build_pick() -> void:
	pick_panel = _panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pick_panel.add_child(v)
	var th := HBoxContainer.new()
	v.add_child(th)
	pick_title = Label.new()
	pick_title.add_theme_font_override("font", Art.title_font())
	pick_title.add_theme_font_size_override("font_size", 28)
	pick_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	th.add_child(pick_title)
	pick_timer_label = Label.new()
	pick_timer_label.add_theme_font_override("font", Art.title_font())
	pick_timer_label.add_theme_font_size_override("font_size", 34)
	pick_timer_label.add_theme_color_override("font_color", Art.GOLD)
	th.add_child(pick_timer_label)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	v.add_child(grid)
	for cls in GameConst.CLASSES:
		var b := Button.new()
		b.toggle_mode = true
		b.text = Art.class_name_of(cls)
		b.icon = Art.class_art(cls) if Art.class_art(cls) else Art.class_icon(cls)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(190, 170)
		b.add_theme_constant_override("icon_max_width", 170)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.pressed.connect(_choose_class.bind(cls))
		grid.add_child(b)
		class_buttons[cls] = b
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 12)
	v.add_child(dh)
	var dl := Label.new()
	dl.text = "Your deck:"
	dh.add_child(dl)
	deck_option = OptionButton.new()
	deck_option.custom_minimum_size = Vector2(380, 52)
	dh.add_child(deck_option)
	ready_btn = Button.new()
	ready_btn.text = "Ready"
	ready_btn.custom_minimum_size = Vector2(220, 60)
	ready_btn.add_theme_stylebox_override("normal", Art.box(Color("#7a5a1c"), Art.GOLD, 3, 12, 6))
	ready_btn.pressed.connect(_send_pick)
	dh.add_child(ready_btn)
	var note := Label.new()
	note.text = "Your choice is secret: neither player sees the other's class until the match starts. If time runs out, a random class with the standard deck is chosen."
	if GameConst.is_free_version():
		note.text = "Your choice is secret: neither player sees the other's class until the match starts. If time runs out, a random class is chosen for you."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color("#cdbfa6"))
	v.add_child(note)


# ------------------------------------------------------------------ state

func _set_mode(m: String) -> void:
	mode = m
	connect_panel.visible = m == "connect"
	lobby_panel.visible = m == "lobby"
	pick_panel.visible = m in ["pick", "waiting_pick"]
	if m == "pick" or m == "waiting_pick":
		ready_btn.disabled = m == "waiting_pick"
		for b in class_buttons.values():
			b.disabled = m == "waiting_pick"
		deck_option.disabled = m == "waiting_pick"
		pick_title.text = ("Match vs %s — choose your class and deck" % opponent) if m == "pick" else ("Ready! Waiting for %s to choose…" % opponent)
	_refresh()


func _refresh() -> void:
	match Net.status:
		"connecting", "handshake":
			status_label.text = "Connecting to the server…"
			connect_btn.disabled = true
		"reconnecting":
			status_label.text = "Connection lost — reconnecting…"
			connect_btn.disabled = true
		_:
			connect_btn.disabled = false
	you_label.text = "Online as %s" % Net.nickname


func _show_toast(t: String, c: Color = Color("#ffd9a0")) -> void:
	toast.text = t
	toast.add_theme_color_override("font_color", c)
	toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)


func _on_connect() -> void:
	if name_edit.text.strip_edges().length() < 2:
		status_label.text = "Please enter a nickname (2–16 characters)."
		return
	status_label.text = ""
	Net.connect_to(name_edit.text)
	_refresh()


func _render_list(players: Array) -> void:
	for ch in list_box.get_children():
		ch.queue_free()
	var me_free := true
	for p in players:
		if p.name == Net.nickname and p.status != "available":
			me_free = false
	if players.size() <= 1:
		var l := Label.new()
		l.text = "Nobody else is online right now. Invite a friend to open Play Online!"
		l.add_theme_color_override("font_color", Color("#cdbfa6"))
		list_box.add_child(l)
	for p in players:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", Art.box(Color(0.12, 0.1, 0.18, 0.9), Color(1, 1, 1, 0.08), 1, 10))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var dot := Panel.new()
		var st := "Available"
		var col := Color("#7dff8a")
		if p.status == "in_game":
			st = "In game vs %s" % p.opponent if str(p.opponent) != "" else "In game"
			col = Color("#ff8a7a")
		elif p.status == "busy":
			st = "Busy (answering a challenge)"
			col = Color("#ffd166")
		if p.get("away", false):
			st += " — reconnecting"
		dot.custom_minimum_size = Vector2(16, 16)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", Art.box(col, Color.TRANSPARENT, 0, 8))
		h.add_child(dot)
		var n := Label.new()
		n.text = p.name + ("  (you)" if p.name == Net.nickname else "")
		n.custom_minimum_size = Vector2(300, 0)
		n.add_theme_font_override("font", Art.title_font())
		n.add_theme_font_size_override("font_size", 22)
		h.add_child(n)
		var s := Label.new()
		s.text = st
		s.add_theme_color_override("font_color", col)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(s)
		if p.name != Net.nickname:
			var b := Button.new()
			b.text = "Challenge"
			b.name = "Challenge_" + p.name
			b.custom_minimum_size = Vector2(180, 48)
			b.disabled = p.status != "available" or not me_free or out_to != ""
			if p.status == "in_game":
				b.tooltip_text = "Players in a game cannot be challenged."
			b.pressed.connect(_challenge.bind(p.name))
			h.add_child(b)
		list_box.add_child(row)


func _challenge(who: String) -> void:
	Net.send({"type": "challenge", "to": who})


func _answer(accept: bool) -> void:
	if in_from == "":
		return
	Net.send({"type": "respond", "from": in_from, "accept": accept})
	in_from = ""
	in_popup.visible = false


func _choose_class(cls: String) -> void:
	pick_class = cls
	for c in class_buttons:
		class_buttons[c].button_pressed = c == cls
	deck_option.clear()
	if GameConst.is_free_version():
		for choice in [PresetDecks.OFFENSIVE, PresetDecks.DEFENSIVE]:
			deck_option.add_item(PresetDecks.label(choice), choice)
		deck_option.selected = 0
		return
	deck_option.add_item("Standard deck", 0)
	for s in range(1, DeckStorage.SLOTS + 1):
		var d := DeckStorage.get_deck("player", cls, s)
		if d.is_empty() or not d.complete:
			deck_option.add_item("Custom deck %d (%s)" % [s, "empty" if d.is_empty() else "draft"], s)
			deck_option.set_item_disabled(deck_option.item_count - 1, true)
		else:
			deck_option.add_item("Custom %d: %s" % [s, d.name], s)
	deck_option.selected = 0


func _send_pick() -> void:
	var slot := deck_option.get_item_id(deck_option.selected)
	var deck: Array = DeckStorage.resolve("player", pick_class, slot).cards
	Net.send({"type": "pick", "class": pick_class, "deck": deck})


func _to_menu() -> void:
	if Net.status == "online" and mode in ["pick", "waiting_pick"]:
		Net.send({"type": "resign"})
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ------------------------------------------------------------------ messages

func _on_msg(m: Dictionary) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	match m.type:
		"welcome":
			_set_mode("lobby")
		"error":
			if mode == "connect" or m.get("code", "") in ["version", "name", "name_taken"]:
				_set_mode("connect")
				status_label.text = m.message
				if m.get("code", "") in ["name", "name_taken"]:
					# Stay out of the lobby; let the player type another nickname straight away.
					name_edit.grab_focus()
					name_edit.select_all()
			else:
				_show_toast(m.message, Color("#ffb0a0"))
		"connection_lost":
			if not m.get("reconnecting", false):
				_set_mode("connect")
				status_label.text = "Disconnected from the server." if m.get("was", "") == "online" else "Could not reach the server. Check your internet connection and try again."
		"lobby":
			if mode == "lobby":
				_render_list(m.players)
		"challenge_out":
			out_to = m.to
			out_deadline = now + float(m.seconds)
			out_bar.visible = true
			_render_list(Net.lobby_players)
		"challenge_in":
			in_from = m.from
			in_deadline = now + float(m.seconds)
			in_popup.visible = true
			in_popup.reset_size()
			in_popup.position = size / 2 - in_popup.size / 2
			Sfx.play("turn")
		"challenge_closed":
			var who: String = m.get("with", "")
			var msgs := {"declined": "%s declined the challenge." % who, "expired": "The challenge with %s expired." % who,
				"cancelled": "The challenge with %s was cancelled." % who, "unavailable": str(m.get("message", "%s is not available." % who))}
			_show_toast(msgs.get(m.reason, "Challenge closed."))
			out_to = ""
			out_bar.visible = false
			if in_from == who:
				in_from = ""
				in_popup.visible = false
			_render_list(Net.lobby_players)
		"pick_start":
			opponent = m.opponent
			pick_deadline = now + float(m.seconds)
			out_to = ""
			out_bar.visible = false
			in_from = ""
			in_popup.visible = false
			_choose_class(Settings.player_class)
			_set_mode("pick")
		"pick_waiting":
			_set_mode("waiting_pick")
		"pick_cancelled":
			_show_toast(m.message)
			_set_mode("lobby")
			_render_list(Net.lobby_players)
		"info":
			_show_toast(m.message)
		"match_start":
			Settings.online = true
			Settings.player_class = pick_class
			get_tree().change_scene_to_file("res://scenes/battle.tscn")
