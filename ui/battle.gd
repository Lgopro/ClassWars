extends Control
## Battle screen. Renders the match and turns player input into engine actions.
## It never enforces rules itself: every action goes through Match.perform(), and the
## engine's error message is shown when an action is rejected.

const HUMAN := 0
const AI_SEAT := 1
const CARD_SIZE := Vector2(160, 224)
const SLOT_W := 128.0
const SLOT_GAP := 18.0
var DETAIL_SCALE := Vector2(1.5, 1.5)   # set in _build_ui (bigger on touch screens)

var game: Match
var ai: AIPlayer
var busy := false
var game_over_shown := false
var mode := "idle"          # idle | target_card | target_attack | target_ability
var pending := {}
var speed := 1.0

var unit_views := {}        # uid -> UnitView
var bearer_views: Array = []
var hand_views: Array = []
var enemy_hand_views: Array = []
var _hand_snapshot: Array = []
var hovered_hand: CardView = null
var press_card: CardView = null
var press_pos := Vector2.ZERO
var dragging := false
var drag_card: CardView = null

# Nodes
var bg: TextureRect
var board_layer: Control
var unit_layer: Control
var hand_layer: Control
var arrow_layer: ArrowLayer
var fx: Fx
var overlay: Control
var detail_panel: PanelContainer
var detail_card: CardView
var detail_text: RichTextLabel
var detail_holder: Control
var log_box: RichTextLabel
var end_turn_btn: Button
var ability_btn: Button
var mana_bar: ManaBar
var enemy_info: Label
var player_pile: PileView
var enemy_pile: PileView
var toast_label: Label
var banner_label: Label
var pause_panel: PanelContainer
var discard_popup: PanelContainer
var cancel_btn: Button
# Long-press (touch screens have no hover/right-click): hold ~0.45 s to see details.
const LONG_PRESS := 0.45
var lp_active := false
var lp_time := 0.0
var lp_pos := Vector2.ZERO
var lp_kind := ""
var lp_ref = null
var lp_fired := false
var safe_l := 0.0
var safe_r := 0.0
var ai_deck_cards: Array = []
var ai_deck_name: String = "Standard deck"
# Online play
var enemy_name := "Enemy"
var net_queue: Array = []
var net_busy := false
var turn_deadline := 0.0
var online_reason := ""
var timer_label: Label
var reconnect_label: Label
var stats := {"damage_dealt": 0, "damage_taken": 0, "cards_played": 0}


func _ready() -> void:
	theme = Art.theme()
	speed = Settings.animation_speed
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	resized.connect(_layout)
	_start_match()


# ======================================================================= setup

func _build_ui() -> void:
	DETAIL_SCALE = Vector2(2.35, 2.35) if Settings.touch else Vector2(1.5, 1.5)
	bg = TextureRect.new()
	bg.texture = Art.tex("res://assets/bg/battle_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.gui_input.connect(_on_background_input)
	add_child(bg)

	board_layer = BoardLayer.new()
	board_layer.battle = self
	add_child(board_layer)

	for i in 2:
		var bv := BearerView.new()
		bv.bearer_input.connect(_on_bearer_input)
		bv.bearer_hovered.connect(_on_bearer_hovered)
		add_child(bv)
		bearer_views.append(bv)

	unit_layer = Control.new()
	unit_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(unit_layer)

	# HUD -----------------------------------------------------------------
	detail_panel = PanelContainer.new()
	detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dv: BoxContainer = HBoxContainer.new() if Settings.touch else VBoxContainer.new()
	dv.add_theme_constant_override("separation", 14 if Settings.touch else 8)
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_panel.add_child(dv)
	if Settings.touch:
		# Phones: a big, readable card; tap the panel (or anywhere else) to close it.
		detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		detail_panel.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				detail_panel.visible = false)
	var holder := Control.new()
	holder.custom_minimum_size = DETAIL_SCALE * CardView.BASE_SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(holder)
	detail_holder = holder
	detail_card = CardView.new()
	detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_card.scale = DETAIL_SCALE
	detail_card.pivot_offset = Vector2.ZERO
	holder.add_child(detail_card)
	detail_text = RichTextLabel.new()
	detail_text.bbcode_enabled = true
	detail_text.fit_content = true
	detail_text.custom_minimum_size = Vector2(380, 60) if Settings.touch else Vector2(240, 60)
	if Settings.touch:
		detail_text.add_theme_font_size_override("normal_font_size", 26)
		detail_text.add_theme_font_size_override("bold_font_size", 26)
		detail_text.add_theme_font_size_override("italics_font_size", 26)
	detail_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(detail_text)
	add_child(detail_panel)
	detail_panel.visible = false

	var log_panel := PanelContainer.new()
	log_panel.name = "LogPanel"
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.custom_minimum_size = Vector2(280, 200)
	log_box.add_theme_font_size_override("normal_font_size", 20 if Settings.touch else 15)
	log_box.add_theme_font_size_override("bold_font_size", 20 if Settings.touch else 15)
	log_panel.add_child(log_box)
	add_child(log_panel)

	mana_bar = ManaBar.new()
	add_child(mana_bar)

	enemy_info = Label.new()
	enemy_info.add_theme_font_override("font", Art.title_font())
	enemy_info.add_theme_font_size_override("font_size", 16)
	enemy_info.add_theme_color_override("font_outline_color", Color.BLACK)
	enemy_info.add_theme_constant_override("outline_size", 5)
	add_child(enemy_info)

	player_pile = PileView.new()
	player_pile.pressed.connect(func(): _show_discard(HUMAN))
	add_child(player_pile)
	enemy_pile = PileView.new()
	enemy_pile.compact = true
	enemy_pile.pressed.connect(func(): _show_discard(AI_SEAT))
	add_child(enemy_pile)

	ability_btn = Button.new()
	ability_btn.custom_minimum_size = Vector2(230, 74)
	ability_btn.pressed.connect(_on_ability_pressed)
	ability_btn.button_down.connect(func(): _lp_start("ability", null, get_global_mouse_position()))
	ability_btn.mouse_entered.connect(_show_ability_detail)
	ability_btn.mouse_exited.connect(func(): detail_panel.visible = false)
	ability_btn.add_theme_font_size_override("font_size", 17)
	ability_btn.expand_icon = true
	ability_btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(ability_btn)

	end_turn_btn = Button.new()
	end_turn_btn.text = "END TURN"
	end_turn_btn.custom_minimum_size = Vector2(176, 64)
	end_turn_btn.add_theme_font_size_override("font_size", 22)
	var et := Art.box(Color("#7a5a1c"), Art.GOLD, 3, 14, 8)
	end_turn_btn.add_theme_stylebox_override("normal", et)
	var eth := et.duplicate()
	eth.bg_color = Color("#9a7425")
	end_turn_btn.add_theme_stylebox_override("hover", eth)
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	add_child(end_turn_btn)

	var menu_btn := Button.new()
	menu_btn.name = "MenuBtn"
	menu_btn.text = ""
	menu_btn.icon = Art.tex("res://assets/icons/ui_menu.svg")
	menu_btn.expand_icon = true
	menu_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_btn.add_theme_constant_override("icon_max_width", 40 if Settings.touch else 30)
	menu_btn.custom_minimum_size = Vector2(76, 64) if Settings.touch else Vector2(52, 44)
	menu_btn.pressed.connect(_toggle_pause)
	add_child(menu_btn)

	timer_label = Label.new()
	timer_label.add_theme_font_override("font", Art.title_font())
	timer_label.add_theme_font_size_override("font_size", 26)
	timer_label.add_theme_color_override("font_outline_color", Color.BLACK)
	timer_label.add_theme_constant_override("outline_size", 6)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.custom_minimum_size = Vector2(176, 0)
	timer_label.visible = false
	add_child(timer_label)
	cancel_btn = Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.icon = Art.tex("res://assets/icons/ui_close.svg")
	cancel_btn.expand_icon = true
	cancel_btn.add_theme_constant_override("icon_max_width", 22)
	cancel_btn.add_theme_font_override("font", Art.body_font())
	cancel_btn.add_theme_font_size_override("font_size", 22)
	cancel_btn.custom_minimum_size = Vector2(176, 56)
	cancel_btn.visible = false
	cancel_btn.pressed.connect(_cancel_mode)
	add_child(cancel_btn)

	hand_layer = Control.new()
	hand_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hand_layer)

	arrow_layer = ArrowLayer.new()
	add_child(arrow_layer)

	fx = Fx.new()
	fx.speed = speed
	add_child(fx)

	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	banner_label = Label.new()
	banner_label.add_theme_font_override("font", Art.title_font())
	banner_label.add_theme_font_size_override("font_size", 64)
	banner_label.add_theme_color_override("font_color", Art.GOLD.lightened(0.3))
	banner_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	banner_label.add_theme_constant_override("outline_size", 14)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_label.modulate.a = 0
	overlay.add_child(banner_label)

	toast_label = Label.new()
	toast_label.add_theme_font_override("font", Art.bold_font())
	toast_label.add_theme_font_size_override("font_size", 24)
	toast_label.add_theme_color_override("font_color", Color("#ffd2c4"))
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	toast_label.add_theme_constant_override("outline_size", 8)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.modulate.a = 0
	overlay.add_child(toast_label)

	Music.play("battle")


## Notches / rounded corners on phones: keep HUD inside the display's safe area.
func _update_safe_margins() -> void:
	safe_l = 0.0
	safe_r = 0.0
	if not Settings.touch:
		return
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0:
		return
	var k := size.x / float(win.x)
	safe_l = clampf(safe.position.x * k, 0.0, 140.0)
	safe_r = clampf((win.x - safe.end.x) * k, 0.0, 140.0)


func _layout() -> void:
	_update_safe_margins()
	var W := size.x
	var H := size.y
	var cx := W / 2
	bearer_views[AI_SEAT].position = Vector2(cx - BearerView.SIZE.x / 2, 14)
	bearer_views[HUMAN].position = Vector2(cx - BearerView.SIZE.x / 2, H - 352)
	enemy_info.position = Vector2(cx + 96, 30)
	mana_bar.position = Vector2(cx - 470, H - 300)
	ability_btn.position = Vector2(cx + 100, H - 318)
	end_turn_btn.position = Vector2(W - 212 - safe_r, _divider_y() - 32)
	cancel_btn.position = Vector2(W - 212 - safe_r, _divider_y() + 44)
	timer_label.position = Vector2(W - 212 - safe_r, _divider_y() - 74)
	player_pile.position = Vector2(W - 230 - safe_r, H - 270)
	enemy_pile.position = Vector2(W - 230 - safe_r, 22)
	var menu_btn := get_node("MenuBtn") as Button
	menu_btn.position = Vector2(14 + safe_l, 14)
	detail_panel.position = Vector2(16 + safe_l, 92 if Settings.touch else 72)
	var log_panel := get_node("LogPanel") as PanelContainer
	log_panel.position = Vector2(16 + safe_l, H - 250)
	log_panel.size = Vector2(300, 232)
	log_box.custom_minimum_size = Vector2(280, 212)
	banner_label.position = Vector2(0, _divider_y() - 50)
	banner_label.size = Vector2(W, 100)
	toast_label.position = Vector2(0, _divider_y() + 70)
	toast_label.size = Vector2(W, 40)
	board_layer.size = size
	arrow_layer.size = size
	_layout_units(false)
	_layout_hand(false)
	_layout_enemy_hand()


func _divider_y() -> float:
	return (_row_y(AI_SEAT) + UnitView.SIZE.y + _row_y(HUMAN)) / 2


func _row_y(player: int) -> float:
	# On screens taller than 16:9 (tablets), spread the extra height instead of leaving a gap.
	var extra := maxf(0.0, size.y - 900.0)
	return 186.0 + extra * 0.3 if player == AI_SEAT else size.y - 548.0 - extra * 0.3


func slot_rect(player: int, slot: int) -> Rect2:
	var total := GameConst.BOARD_SLOTS * SLOT_W + (GameConst.BOARD_SLOTS - 1) * SLOT_GAP
	var x0 := size.x / 2 - total / 2
	return Rect2(Vector2(x0 + slot * (SLOT_W + SLOT_GAP), _row_y(player)), Vector2(SLOT_W, UnitView.SIZE.y))


func board_rect(player: int) -> Rect2:
	var a := slot_rect(player, 0)
	var b := slot_rect(player, GameConst.BOARD_SLOTS - 1)
	return a.merge(b).grow(16)


func _start_match() -> void:
	if Settings.online:
		await _start_online()
		return
	var seed_v: int = Settings.match_seed
	var my_deck := DeckStorage.resolve("player", Settings.player_class, Settings.player_deck_choice)
	var ai_deck := {"name": "Standard deck", "cards": []}
	if PresetDecks.is_preset(Settings.player_deck_choice):
		# Free version: the computer plays one of its class's two fixed decks, picked from the match seed.
		var pick := PresetDecks.OFFENSIVE if posmod(seed_v if seed_v >= 0 else randi(), 2) == 0 else PresetDecks.DEFENSIVE
		ai_deck = DeckStorage.resolve("ai", Settings.ai_class, pick)
	elif not my_deck.cards.is_empty():
		# The player brought a custom deck: the computer builds its own for this match.
		var build_label := Label.new()
		build_label.text = "The enemy %s is building its deck…" % Art.class_name_of(Settings.ai_class)
		build_label.add_theme_font_override("font", Art.title_font())
		build_label.add_theme_font_size_override("font_size", 34)
		build_label.add_theme_color_override("font_outline_color", Color.BLACK)
		build_label.add_theme_constant_override("outline_size", 10)
		build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		build_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		build_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(build_label)
		await get_tree().process_frame
		var tree := get_tree()
		var result: Array = await AIDeckBuilder.build_stepwise(tree, Settings.ai_class, Settings.difficulty, seed_v)
		if not is_instance_valid(self) or not is_inside_tree():
			return  # the player left the battle while the deck was being built
		ai_deck = {"name": "Computer-built custom deck", "cards": result}
		build_label.queue_free()
	ai_deck_cards = ai_deck.cards if not ai_deck.cards.is_empty() else CardDB.deck_list(Settings.ai_class)
	ai_deck_name = ai_deck.name
	game = Match.create(Settings.player_class, Settings.ai_class, seed_v, -1, my_deck.cards, ai_deck.cards)
	ai = AIPlayer.new(Settings.difficulty, AI_SEAT)
	var first := game.state.active
	game.state.take_events()
	bearer_views[HUMAN].label_text = "You · " + Art.class_name_of(Settings.player_class)
	bearer_views[AI_SEAT].label_text = Art.class_name_of(Settings.ai_class) + " (" + Settings.difficulty.capitalize() + ")"
	_layout()
	_sync_all(false)
	_log("[b]Match start:[/b] %s vs %s." % [Art.class_name_of(Settings.player_class), Art.class_name_of(Settings.ai_class)])
	_log("Your deck: %s. Enemy deck: %s%s." % [my_deck.name, ai_deck.name, " (hidden until the match ends)" if not ai_deck.cards.is_empty() else ""])
	_log("You go first." if first == HUMAN else "The enemy goes first.")
	busy = true
	await get_tree().create_timer(0.3).timeout
	await _banner("YOU GO FIRST" if first == HUMAN else "ENEMY GOES FIRST")
	busy = false
	if first == AI_SEAT:
		await _run_ai_turn()
	else:
		Sfx.play("turn")


# ======================================================================= sync / layout

## Fiercer battle music once either bearer is at 10 HP or less (it stays fierce until the end).
func _update_music() -> void:
	if game == null or game.state.is_over():
		return
	for p in game.state.players:
		if p.bearer.hp <= 10:
			Music.play("battle_intense")
			return


func _sync_all(animate: bool = true) -> void:
	var s := game.state
	for i in 2:
		bearer_views[i].update_from(s.players[i].bearer, s.players[i].class_id)
	var alive := {}
	_update_music()
	for p in s.players:
		for c in p.creatures():
			alive[c.uid] = true
			var v: UnitView = unit_views.get(c.uid)
			if v == null:
				v = _make_unit_view(c.uid, c.owner, c.card_id)
				v.position = slot_rect(c.owner, p.slot_of(c.uid)).position + Vector2(3, 0)
			v.update_from(c)
			if c.owner != s.active:
				v.sleeping = false
	for uid in unit_views.keys():
		if not alive.has(uid):
			var v: UnitView = unit_views[uid]
			unit_views.erase(uid)
			if is_instance_valid(v):
				v.queue_free()
	_layout_units(animate)
	_sync_hand(animate)
	_layout_enemy_hand()
	_update_hud()
	_refresh_highlights()


func _make_unit_view(uid: int, owner: int, card_id: String) -> UnitView:
	var v := UnitView.new()
	v.uid = uid
	v.seat = owner
	v.card_id = card_id
	var card := CardDB.get_card(card_id)
	v.attack = card.get("attack", 0)
	v.hp = card.get("hp", 1)
	v.max_hp = v.hp
	for k in card.get("keywords", []):
		v.keywords[k] = true
	v.unit_input.connect(_on_unit_input)
	v.unit_hovered.connect(_on_unit_hovered)
	unit_layer.add_child(v)
	unit_views[uid] = v
	return v


func _layout_units(animate: bool) -> void:
	if game == null:
		return
	for p in game.state.players:
		for i in p.board.size():
			var c: Character = p.board[i]
			if c == null or not unit_views.has(c.uid):
				continue
			var v: UnitView = unit_views[c.uid]
			if not is_instance_valid(v) or v.is_queued_for_deletion():
				continue
			var target := slot_rect(p.index, i).position + Vector2(3, 0)
			if animate and v.position.distance_to(target) > 2:
				v.create_tween().tween_property(v, "position", target, 0.2 / speed)
			else:
				v.position = target


func _sync_hand(animate: bool) -> void:
	var hand: Array = game.state.players[HUMAN].hand
	var old_pool := _hand_snapshot.duplicate()
	for v in hand_views:
		v.queue_free()
	hand_views.clear()
	hovered_hand = null
	var new_flags: Array = []
	for i in hand.size():
		var cid: String = hand[i]
		var idx := old_pool.find(cid)
		if idx >= 0:
			old_pool.remove_at(idx)
			new_flags.append(false)
		else:
			new_flags.append(true)
		var cv := CardView.new()
		cv.card_id = cid
		cv.hand_index = i
		cv.card_input.connect(_on_hand_card_input)
		cv.card_hovered.connect(_on_hand_card_hovered)
		hand_layer.add_child(cv)
		hand_views.append(cv)
	_hand_snapshot = hand.duplicate()
	_layout_hand(false)
	if animate:
		var deck_pos := player_pile.position + Vector2(20, 20)
		var k := 0
		for i in hand_views.size():
			if new_flags[i]:
				var cv: CardView = hand_views[i]
				var dest := cv.position
				cv.position = deck_pos
				cv.scale = Vector2(0.4, 0.4)
				var tw := cv.create_tween().set_parallel(true)
				tw.tween_property(cv, "position", dest, 0.35 / speed).set_delay(k * 0.12 / speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tw.tween_property(cv, "scale", Vector2.ONE, 0.35 / speed).set_delay(k * 0.12 / speed)
				k += 1


func _hand_slot(i: int, n: int) -> Dictionary:
	var spacing := minf(138.0, 880.0 / maxf(1, n))
	var total := spacing * (n - 1)
	var x := size.x / 2 - total / 2 + i * spacing - CARD_SIZE.x / 2
	var off := (i - (n - 1) / 2.0)
	var y := size.y - 168 + absf(off) * absf(off) * 3.0
	return {"pos": Vector2(x, y), "rot": deg_to_rad(off * 2.2)}


func _layout_hand(animate: bool) -> void:
	var n := hand_views.size()
	for i in n:
		var cv: CardView = hand_views[i]
		if cv == drag_card or not is_instance_valid(cv) or cv.is_queued_for_deletion():
			continue
		var slot := _hand_slot(i, n)
		var pos: Vector2 = slot.pos
		var rot: float = slot.rot
		var sc := Vector2.ONE
		cv.z_index = i
		if cv == hovered_hand and not dragging and mode == "idle":
			var hs := 1.6 if Settings.touch else 1.25
			pos.y = size.y - CARD_SIZE.y * hs - 12 + CARD_SIZE.y * (hs - 1.0) / 2.0
			rot = 0
			sc = Vector2(hs, hs)
			cv.z_index = 50
		if animate:
			var tw := cv.create_tween().set_parallel(true)
			tw.tween_property(cv, "position", pos, 0.12)
			tw.tween_property(cv, "rotation", rot, 0.12)
			tw.tween_property(cv, "scale", sc, 0.12)
		else:
			cv.position = pos
			cv.rotation = rot
			cv.scale = sc


func _layout_enemy_hand() -> void:
	if game == null:
		return
	var n: int = game.state.players[AI_SEAT].hand.size()
	while enemy_hand_views.size() < n:
		var cv := CardView.new()
		cv.face_up = false
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.scale = Vector2(0.38, 0.38)
		cv.pivot_offset = Vector2.ZERO
		add_child(cv)
		move_child(cv, board_layer.get_index() + 1)
		enemy_hand_views.append(cv)
	while enemy_hand_views.size() > n:
		enemy_hand_views.pop_back().queue_free()
	var x0 := size.x / 2 - 120 - n * 30
	for i in n:
		enemy_hand_views[i].position = Vector2(x0 + i * 30, 26)
		enemy_hand_views[i].rotation = deg_to_rad((i - n / 2.0) * 3)


func _update_hud() -> void:
	if game == null:
		return
	var s := game.state
	var me: PlayerState = s.players[HUMAN]
	var foe: PlayerState = s.players[AI_SEAT]
	mana_bar.set_mana(me.mana, me.max_mana)
	enemy_info.text = "Mana %d/%d   Hand %d" % [foe.mana, foe.max_mana, foe.hand.size()]
	player_pile.set_counts(me.deck.size(), me.discard.size(), me.discard.back() if not me.discard.is_empty() else "")
	enemy_pile.set_counts(foe.deck.size(), foe.discard.size(), foe.discard.back() if not foe.discard.is_empty() else "")
	var a := AbilitySystem.info(me.class_id)
	var cost_text := "%d mana" % int(a.mana_cost)
	if int(a.get("hp_cost", 0)) > 0:
		cost_text += " + %d HP" % int(a.hp_cost)
	ability_btn.text = "%s\n%s" % [a.name, cost_text]
	ability_btn.icon = Art.class_icon(me.class_id)
	var can_use := AbilitySystem.validate(s, HUMAN, -1)
	var usable := can_use == "" or can_use == "Choose a target."
	ability_btn.modulate = Color.WHITE if (usable and _my_turn()) else Color(0.6, 0.6, 0.65)
	end_turn_btn.disabled = not _my_turn() or busy
	end_turn_btn.text = "END TURN" if _my_turn() else "ENEMY TURN"


func _my_turn() -> bool:
	return game != null and game.state.active == HUMAN and not game.state.is_over()


func _refresh_highlights() -> void:
	if game == null:
		return
	var s := game.state
	var my_turn := _my_turn() and not busy
	var targets: Array = []
	match mode:
		"target_card":
			targets = game.card_targets(HUMAN, pending.card_id)
		"target_attack":
			for c in [s.players[AI_SEAT].bearer] + s.players[AI_SEAT].creatures():
				if game.validate_attack(pending.attacker, c.uid) == "":
					targets.append(c.uid)
		"target_ability":
			targets = AbilitySystem.valid_targets(s, HUMAN)
	for uid in unit_views:
		var v: UnitView = unit_views[uid]
		var c := s.get_character(uid)
		v.can_attack = my_turn and mode == "idle" and c != null and c.owner == HUMAN and c.can_attack_now()
		v.targetable = targets.has(uid)
		v.selected = mode == "target_attack" and pending.get("attacker", -1) == uid
		v.queue_redraw()
	for bv in bearer_views:
		bv.targetable = targets.has(bv.uid)
		bv.queue_redraw()
	var playable := {}
	if my_turn and mode == "idle":
		for a in game.legal_actions():
			if a.type == "play":
				playable[s.players[HUMAN].hand[a.hand_index]] = true
	for cv in hand_views:
		# While choosing a target, hand cards step aside so clicks reach the bearer behind them.
		cv.mouse_filter = Control.MOUSE_FILTER_STOP if mode == "idle" else Control.MOUSE_FILTER_IGNORE
		cv.playable = playable.has(cv.card_id)
		cv.selected = mode == "target_card" and pending.get("hand_index", -1) == cv.hand_index
	board_layer.queue_redraw()
	cancel_btn.visible = mode != "idle"


# ======================================================================= long press

func _lp_start(kind: String, ref, pos: Vector2) -> void:
	lp_active = true
	lp_time = 0.0
	lp_pos = pos
	lp_kind = kind
	lp_ref = ref
	lp_fired = false


func _process(delta: float) -> void:
	if Settings.online and timer_label != null and game != null and not game.state.is_over():
		var left := maxi(0, int(ceil(turn_deadline - Time.get_ticks_msec() / 1000.0)))
		timer_label.text = "%d:%02d" % [left / 60, left % 60]
		timer_label.add_theme_color_override("font_color", Color("#ff6a5a") if left <= 15 else Color("#f4e7c8"))
	if not lp_active:
		return
	lp_time += delta
	if lp_time < LONG_PRESS:
		return
	lp_active = false
	lp_fired = true
	match lp_kind:
		"card":
			press_card = null
			if is_instance_valid(lp_ref):
				_show_card_detail(lp_ref.card_id)
		"unit":
			if mode == "target_attack":
				_cancel_mode()
			if is_instance_valid(lp_ref):
				_show_unit_detail(lp_ref)
		"bearer":
			if is_instance_valid(lp_ref):
				_show_bearer_detail(lp_ref.seat)
		"ability":
			_show_bearer_detail(HUMAN)


# ======================================================================= input

func _input(event: InputEvent) -> void:
	# Touch: any tap outside the detail card closes it first, so it never blocks the board.
	if Settings.touch and event is InputEventMouseButton and event.pressed and detail_panel.visible \
			and not detail_panel.get_global_rect().has_point(event.position):
		detail_panel.visible = false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if mode != "idle":
				_cancel_mode()
			else:
				_toggle_pause()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE and _my_turn() and not busy and mode == "idle":
			_on_end_turn_pressed()
	if lp_active:
		if event is InputEventMouseMotion and event.position.distance_to(lp_pos) > 14:
			lp_active = false
		elif event is InputEventMouseButton and not event.pressed:
			lp_active = false
	if event is InputEventMouseMotion:
		if press_card != null and not dragging and event.position.distance_to(press_pos) > 10:
			_begin_drag(press_card)
		if dragging and drag_card != null:
			drag_card.position = event.position - CARD_SIZE / 2
			board_layer.drag_hover_slot = _slot_under(event.position) if CardDB.get_card(drag_card.card_id).type == "creature" else -1
			board_layer.queue_redraw()
		if mode != "idle":
			arrow_layer.target = event.position
			arrow_layer.queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if dragging:
			_end_drag(event.position)
			get_viewport().set_input_as_handled()
		press_card = null
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if dragging:
			_cancel_drag()
		elif mode != "idle":
			_cancel_mode()


func _on_background_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Settings.touch:
			detail_panel.visible = false
		if mode != "idle":
			_cancel_mode()
		for cv in hand_views:
			cv.selected = false


func _on_hand_card_hovered(cv: CardView, on: bool) -> void:
	if dragging:
		return
	if on:
		hovered_hand = cv
		if not Settings.touch:  # touch screens show details on long-press instead
			_show_card_detail(cv.card_id)
	elif hovered_hand == cv:
		hovered_hand = null
		detail_panel.visible = false
	_layout_hand(true)


func _on_hand_card_input(cv: CardView, event: InputEvent) -> void:
	if game == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_show_card_detail(cv.card_id)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if mode != "idle":
			_cancel_mode()
		if busy:
			return
		if not _my_turn():
			_toast("Wait for your turn.")
			return
		press_card = cv
		press_pos = event.global_position
		_lp_start("card", cv, event.global_position)
		if event.double_click:
			press_card = null
			_try_play_from_hand(cv.hand_index, -1, event.global_position, false)


func _begin_drag(cv: CardView) -> void:
	dragging = true
	drag_card = cv
	press_card = null
	cv.z_index = 100
	cv.rotation = 0
	cv.scale = Vector2(0.9, 0.9)
	detail_panel.visible = false


func _end_drag(pos: Vector2) -> void:
	if game == null:
		return
	var cv := drag_card
	dragging = false
	drag_card = null
	board_layer.drag_hover_slot = -1
	if cv == null:
		return
	var card := CardDB.get_card(cv.card_id)
	var hand_top := size.y - 200
	if card.type == "creature":
		var slot := _slot_under(pos)
		if slot < 0:
			if board_rect(HUMAN).grow(40).has_point(pos):
				slot = game.state.players[HUMAN].free_slot()
				if slot < 0:
					_toast("Your battlefield is full.")
		if slot >= 0:
			_try_play_from_hand(cv.hand_index, slot, pos, true)
		else:
			_layout_hand(true)
	else:
		if pos.y < hand_top:
			_try_play_from_hand(cv.hand_index, -1, pos, true)
		else:
			_layout_hand(true)
	_refresh_highlights()


func _cancel_drag() -> void:
	dragging = false
	drag_card = null
	board_layer.drag_hover_slot = -1
	_layout_hand(true)


func _slot_under(pos: Vector2) -> int:
	var p: PlayerState = game.state.players[HUMAN]
	for i in GameConst.BOARD_SLOTS:
		if slot_rect(HUMAN, i).grow(10).has_point(pos) and p.board[i] == null:
			return i
	return -1


func _uid_under(pos: Vector2) -> int:
	for uid in unit_views:
		var v: UnitView = unit_views[uid]
		if Rect2(v.position, v.size).has_point(pos):
			return uid
	for bv in bearer_views:
		if Rect2(bv.position, bv.size).has_point(pos):
			return bv.uid
	return -1


## Plays a card from hand. Targets are requested when the card needs one.
func _try_play_from_hand(hand_index: int, slot: int, drop_pos: Vector2, dropped: bool) -> void:
	var p: PlayerState = game.state.players[HUMAN]
	if hand_index < 0 or hand_index >= p.hand.size():
		return
	var cid: String = p.hand[hand_index]
	var card := CardDB.get_card(cid)
	if card.type == "creature" and slot < 0:
		slot = p.free_slot()
	var needs_target: bool = card.target != "" and not game.card_targets(HUMAN, cid).is_empty()
	if needs_target:
		# A spell dropped straight onto a valid target is played on it.
		if card.type == "spell" and dropped:
			var uid := _uid_under(drop_pos)
			if uid >= 0 and game.card_targets(HUMAN, cid).has(uid):
				await _perform({"type": "play", "hand_index": hand_index, "slot": -1, "target": uid})
				return
		# Pre-check everything except the target, so errors appear immediately.
		var err := game.validate_play(hand_index, slot, game.card_targets(HUMAN, cid)[0])
		if err != "":
			_toast(err)
			Sfx.play("error")
			_layout_hand(true)
			return
		mode = "target_card"
		hovered_hand = null
		pending = {"hand_index": hand_index, "slot": slot, "card_id": cid}
		var origin: Vector2 = slot_rect(HUMAN, slot).get_center() if slot >= 0 else hand_views[hand_index].position + CARD_SIZE / 2
		if slot >= 0:
			board_layer.ghost_slot = slot
			board_layer.ghost_card = cid
		arrow_layer.start = origin
		arrow_layer.target = get_global_mouse_position()
		arrow_layer.active = true
		arrow_layer.queue_redraw()
		_toast("Choose a target for %s." % card.name, Color("#fff1c0"))
		_layout_hand(true)
		_refresh_highlights()
		return
	await _perform({"type": "play", "hand_index": hand_index, "slot": slot, "target": -1})


func _on_unit_input(v: UnitView, event: InputEvent) -> void:
	if game == null:
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		if mode != "idle":
			_cancel_mode()
		else:
			_show_unit_detail(v)
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	_lp_start("unit", v, event.global_position)
	_click_character(v.uid)


func _on_bearer_input(bv: BearerView, event: InputEvent) -> void:
	if game == null:
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_mode()
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_lp_start("bearer", bv, event.global_position)
		_click_character(bv.uid)


func _click_character(uid: int) -> void:
	if game == null:
		return
	if busy:
		return
	match mode:
		"target_card":
			var act := {"type": "play", "hand_index": pending.hand_index, "slot": pending.slot, "target": uid}
			_clear_mode()
			await _perform(act)
		"target_attack":
			var att: int = pending.attacker
			if uid == att:
				_cancel_mode()
				return
			var c := game.state.get_character(uid)
			if c != null and c.owner == HUMAN and not c.is_bearer:
				_clear_mode()
				_click_character(uid)
				return
			_clear_mode()
			await _perform({"type": "attack", "attacker": att, "target": uid})
		"target_ability":
			_clear_mode()
			await _perform({"type": "ability", "target": uid})
		"idle":
			var c := game.state.get_character(uid)
			if c == null:
				return
			if c.owner != HUMAN or c.is_bearer:
				if c.is_bearer:
					_show_bearer_detail(c.owner)
				else:
					_show_unit_detail(unit_views.get(uid))
				return
			if not _my_turn():
				_toast("Wait for your turn.")
				return
			var err := game.validate_attack(uid, -1)
			if err != "Choose an enemy target.":
				_toast(err)
				Sfx.play("error")
				return
			mode = "target_attack"
			pending = {"attacker": uid}
			arrow_layer.start = unit_views[uid].position + UnitView.SIZE / 2
			arrow_layer.target = get_global_mouse_position()
			arrow_layer.active = true
			arrow_layer.color = Color("#ff6a4a")
			Sfx.play("click")
			_refresh_highlights()


func _on_ability_pressed() -> void:
	if game == null:
		return
	lp_active = false
	if lp_fired:
		lp_fired = false
		return  # the press was a long-press to read the ability, not to use it
	if busy:
		return
	if mode != "idle":
		_cancel_mode()
	var cls: String = game.state.players[HUMAN].class_id
	if AbilitySystem.needs_target(cls):
		var err := AbilitySystem.validate(game.state, HUMAN, -1)
		if err != "Choose a target.":
			_toast(err)
			Sfx.play("error")
			return
		mode = "target_ability"
		hovered_hand = null
		_layout_hand(true)
		pending = {}
		arrow_layer.start = bearer_views[HUMAN].position + BearerView.SIZE / 2
		arrow_layer.target = get_global_mouse_position()
		arrow_layer.active = true
		arrow_layer.color = Art.class_accent(cls)
		_toast("Choose a target for %s." % AbilitySystem.info(cls).name, Color("#fff1c0"))
		_refresh_highlights()
		return
	await _perform({"type": "ability", "target": -1})


func _on_end_turn_pressed() -> void:
	if game == null:
		return
	if busy or not _my_turn():
		return
	_cancel_mode()
	Sfx.play("click")
	await _perform({"type": "end_turn"})
	if not Settings.online and not game.state.is_over() and game.state.active == AI_SEAT:
		await _run_ai_turn()


func _clear_mode() -> void:
	mode = "idle"
	pending = {}
	arrow_layer.active = false
	arrow_layer.color = Color("#ffd166")
	arrow_layer.queue_redraw()
	board_layer.ghost_slot = -1
	board_layer.ghost_card = ""


func _cancel_mode() -> void:
	_clear_mode()
	_refresh_highlights()
	_layout_hand(true)


# ======================================================================= actions & animation

func _perform(action: Dictionary) -> void:
	if Settings.online:
		# Online: check locally for instant feedback, then let the server decide.
		var err := game.validate(action)
		if err != "":
			_toast(err)
			Sfx.play("error")
			return
		if action.type == "play":
			stats.cards_played += 1
		busy = true
		_update_hud()
		Net.send({"type": "action", "action": action})
		return
	var r := game.perform(action)
	if not r.ok:
		_toast(r.error)
		Sfx.play("error")
		_sync_all(false)
		return
	if action.type == "play":
		stats.cards_played += 1
	busy = true
	_update_hud()
	await _animate(game.state.take_events())
	busy = false
	_sync_all(true)
	_check_game_over()


func _run_ai_turn() -> void:
	busy = true
	_update_hud()
	ai.on_turn_start()
	while not game.state.is_over() and game.state.active == AI_SEAT:
		await get_tree().create_timer(0.45 / speed).timeout
		if game.state.is_over():
			break
		var a := ai.choose_action(game)
		if a.type == "attack" and unit_views.has(int(a.attacker)):
			var v: UnitView = unit_views[int(a.attacker)]
			v.selected = true
			v.queue_redraw()
			await get_tree().create_timer(0.25 / speed).timeout
		var r := game.perform(a)
		if not r.ok:
			push_warning("AI action rejected: %s" % r.error)
			game.perform({"type": "end_turn"})
		ai.actions_this_turn += 1
		await _animate(game.state.take_events())
		_sync_all(true)
		if a.type == "end_turn" or not r.ok:
			break
	busy = false
	_sync_all(true)
	_check_game_over()


func _char_center(uid: int) -> Vector2:
	if unit_views.has(uid):
		var v: UnitView = unit_views[uid]
		return v.position + UnitView.SIZE / 2
	for bv in bearer_views:
		if bv.uid == uid:
			return bv.position + BearerView.SIZE / 2 - Vector2(0, 6)
	return size / 2


func _view_of(uid: int) -> Control:
	if unit_views.has(uid):
		return unit_views[uid]
	for bv in bearer_views:
		if bv.uid == uid:
			return bv
	return null


func _who(player: int) -> String:
	if Settings.online and player != HUMAN:
		return enemy_name
	return "You" if player == HUMAN else "Enemy"


func _cname(card_id: String) -> String:
	return CardDB.get_card(card_id).get("name", card_id)


func _char_name(uid: int) -> String:
	for i in 2:
		if bearer_views[i].uid == uid:
			return "your bearer" if i == HUMAN else "the enemy bearer"
	if unit_views.has(uid):
		return _cname(unit_views[uid].card_id)
	return "a creature"


func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


func _wait(t: float) -> void:
	await get_tree().create_timer(t / speed).timeout


func _animate(events: Array) -> void:
	for e in events:
		match e.type:
			"play":
				var card := CardDB.get_card(e.card)
				_log("%s played [b]%s[/b]." % [_who(e.player), card.name])
				Sfx.play("card_play")
				if e.player == AI_SEAT:
					await _reveal_card(e.card)
				elif card.type == "spell":
					Sfx.play("spell")
			"summon":
				var v: UnitView = unit_views.get(e.target)
				if v == null:
					v = _make_unit_view(e.target, e.player, e.card)
				var c := game.state.get_character(e.target)
				if c != null:
					v.update_from(c)
				v.position = slot_rect(e.player, e.slot).position + Vector2(3, 0)
				v.scale = Vector2(0.2, 0.2)
				v.modulate.a = 0
				var tw := v.create_tween().set_parallel(true)
				tw.tween_property(v, "scale", Vector2.ONE, 0.28 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(v, "modulate:a", 1.0, 0.15 / speed)
				Sfx.play("summon")
				fx.burst(v.position + UnitView.SIZE / 2, Art.class_accent(CardDB.get_card(e.card)["class"]), 16)
				await _wait(0.22)
			"attack":
				var av := _view_of(e.attacker)
				var target_c := _char_center(e.target)
				_log("%s attacks %s." % [_cap(_char_name(e.attacker)), _char_name(e.target)])
				if av != null:
					var home := av.position
					var toward := home + (target_c - (home + av.size / 2)) * 0.8
					av.z_index = 20
					av.mouse_filter = Control.MOUSE_FILTER_IGNORE
					Sfx.play("attack")
					var tw := create_tween()
					tw.tween_property(av, "position", toward, 0.16 / speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					await tw.finished
					var tw2 := create_tween()
					tw2.tween_property(av, "position", home, 0.2 / speed).set_delay(0.08 / speed)
					tw2.tween_callback(func():
						av.z_index = 0
						av.mouse_filter = Control.MOUSE_FILTER_STOP)
					av.set_meta("selected", false)
					if av is UnitView:
						av.selected = false
			"damage":
				var tv := _view_of(e.target)
				var pos := _char_center(e.target)
				if e.kind == "precision_shot":
					pass
				if tv is UnitView:
					tv.hp = e.hp
					tv.shield = e.shield
					tv.flash(Color(1, 0.2, 0.2, 0.55))
				elif tv is BearerView:
					tv.hp = e.hp
					tv.shield = e.shield
					tv.flash(Color(1, 0.2, 0.2, 0.45))
					if tv.seat == HUMAN:
						stats.damage_taken += e.amount
					else:
						stats.damage_dealt += e.amount
				if tv != null:
					tv.queue_redraw()
					_shake(tv)
				if e.hp_loss > 0:
					fx.float_text(pos, "-%d" % e.hp_loss, Color("#ff5a5a"), 40)
				if e.absorbed > 0:
					fx.float_text(pos + Vector2(0, 34), "-%d shield" % e.absorbed, Art.SHIELD_BLUE, 24)
				if e.kind == "fatigue":
					fx.float_text(pos - Vector2(0, 50), "Exhausted!", Color("#c9a0ff"), 26)
				Sfx.play("hit", randf_range(0.9, 1.1))
				await _wait(0.12)
			"heal":
				var tv := _view_of(e.target)
				if tv is UnitView or tv is BearerView:
					tv.hp = e.hp
					tv.flash(Color(0.4, 1, 0.5, 0.45))
					tv.queue_redraw()
				var pos := _char_center(e.target)
				fx.float_text(pos, "+%d" % e.amount, Color("#7dff8a"), 38)
				fx.rising_sparkles(pos, Color("#9dffb0"))
				_log("%s restored %d HP." % [_cap(_char_name(e.target)), e.amount])
				Sfx.play("heal")
				await _wait(0.15)
			"shield":
				var tv := _view_of(e.target)
				if tv is BearerView or tv is UnitView:
					tv.shield = e.shield
					tv.flash(Color(0.4, 0.7, 1, 0.5))
					tv.queue_redraw()
				fx.float_text(_char_center(e.target), "+%d shield" % e.amount, Art.SHIELD_BLUE, 30)
				_log("%s gained %d shield." % [_cap(_char_name(e.target)), e.amount])
				Sfx.play("shield")
				await _wait(0.2)
			"pay_hp":
				var tv := _view_of(e.target)
				if tv is BearerView:
					tv.hp = e.hp
					tv.flash(Color(0.6, 0.1, 0.8, 0.55))
					tv.queue_redraw()
				fx.float_text(_char_center(e.target), "-%d HP" % e.amount, Color("#d58cff"), 34)
				fx.burst(_char_center(e.target), Color("#a020c0"), 22)
				Sfx.play("dark")
				await _wait(0.2)
			"death":
				var v: UnitView = unit_views.get(e.target)
				_log("%s was destroyed." % _cname(e.card))
				if v != null:
					unit_views.erase(e.target)
					v.dying = true
					v.mouse_filter = Control.MOUSE_FILTER_IGNORE
					var tw := v.create_tween().set_parallel(true)
					tw.tween_property(v, "scale", Vector2(0.3, 0.3), 0.3 / speed)
					tw.tween_property(v, "modulate:a", 0.0, 0.3 / speed)
					tw.tween_property(v, "rotation", 0.4, 0.3 / speed)
					tw.chain().tween_callback(v.queue_free)
					fx.burst(v.position + UnitView.SIZE / 2, Color("#c8c0b0"), 26)
				Sfx.play("death")
				await _wait(0.2)
			"transform":
				var old: UnitView = unit_views.get(e.from)
				var pos := slot_rect(e.player, e.slot).position + Vector2(3, 0)
				if old != null:
					unit_views.erase(e.from)
					old.mouse_filter = Control.MOUSE_FILTER_IGNORE
					old.queue_free()
				var nv := _make_unit_view(e.target, e.player, e.card)
				var c := game.state.get_character(e.target)
				if c != null:
					nv.update_from(c)
				nv.position = pos
				nv.scale = Vector2(0.1, 1.0)
				nv.flash(Color(1, 1, 1, 0.9), 0.6)
				nv.create_tween().tween_property(nv, "scale", Vector2.ONE, 0.35 / speed).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				fx.burst(pos + UnitView.SIZE / 2, Color("#7ff5e0"), 30)
				_log("%s transformed into [b]%s[/b]." % [_cname(e.from_card), _cname(e.card)])
				Sfx.play("transform")
				await _wait(0.4)
			"ability":
				await _animate_ability(e)
			"draw":
				if e.player == HUMAN:
					Sfx.play("card_draw")
			"burn":
				_log("%s's hand was full — [b]%s[/b] burned." % [_who(e.player), _cname(e.card)])
				fx.float_text((player_pile.position if e.player == HUMAN else enemy_pile.position) + Vector2(60, 60), "Burned!", Color("#ffae6a"), 26)
			"fatigue":
				_log("%s is exhausted: %d damage." % [_who(e.player), e.amount])
				Sfx.play("fatigue")
			"buff":
				var parts: Array = []
				if e.attack != 0:
					parts.append("%+d atk" % e.attack)
				if e.hp != 0:
					parts.append("%+d hp" % e.hp)
				if not parts.is_empty():
					fx.float_text(_char_center(e.target), " ".join(parts), Color("#a8ff7a"), 24)
				var tv := _view_of(e.target)
				var c := game.state.get_character(e.target)
				if tv is UnitView and c != null:
					tv.update_from(c)
				await _wait(0.1)
			"keyword":
				fx.float_text(_char_center(e.target), GameConst.keyword_name(e.keyword) + "!", Color("#ffe08a"), 24)
				var tv := _view_of(e.target)
				var c := game.state.get_character(e.target)
				if tv is UnitView and c != null:
					tv.update_from(c)
			"stun":
				fx.float_text(_char_center(e.target), "Stunned", Color("#a8dcff"), 26)
				var tv := _view_of(e.target)
				if tv is UnitView:
					tv.stunned = true
					tv.queue_redraw()
				Sfx.play("shield", 1.4)
			"barrier_pop":
				fx.float_text(_char_center(e.target), "Blocked!", Color("#ffe48a"), 28)
				var tv := _view_of(e.target)
				if tv is UnitView:
					tv.keywords.erase("barrier")
					tv.queue_redraw()
				Sfx.play("shield", 1.2)
			"silence":
				fx.float_text(_char_center(e.target), "Nullified", Color("#e0e0ff"), 26)
				var tv := _view_of(e.target)
				var c := game.state.get_character(e.target)
				if tv is UnitView and c != null:
					tv.update_from(c)
					tv.flash(Color(0.8, 0.8, 1, 0.6))
				Sfx.play("dark", 1.5)
			"take_control":
				var v: UnitView = unit_views.get(e.target)
				_log("%s took control of [b]%s[/b]." % [_who(e.player), _cname(e.card)])
				if v != null:
					v.seat = e.player
					var dest := slot_rect(e.player, e.slot).position + Vector2(3, 0)
					v.z_index = 20
					var tw := create_tween()
					tw.tween_property(v, "position", dest, 0.45 / speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					await tw.finished
					v.z_index = 0
					v.flash(Color(0.8, 0.5, 1, 0.6))
				Sfx.play("transform", 0.8)
			"venom":
				fx.float_text(_char_center(e.target) + Vector2(0, -30), "Venom!", Color("#8dff6a"), 24)
			"destroy":
				fx.float_text(_char_center(e.target), "Destroyed", Color("#ff8a8a"), 24)
			"bounce":
				var v: UnitView = unit_views.get(e.target)
				if v != null:
					unit_views.erase(e.target)
					v.create_tween().tween_property(v, "modulate:a", 0.0, 0.25 / speed).finished.connect(v.queue_free)
				_log("%s returned to hand." % _cname(e.card))
			"add_to_hand":
				if e.player == HUMAN:
					_log("You received [b]%s[/b]." % _cname(e.card))
			"discard":
				_log("%s discarded [b]%s[/b]." % [_who(e.player), _cname(e.card)])
			"trigger":
				var tv := _view_of(e.source)
				if tv is UnitView:
					tv.flash(Color(1, 0.95, 0.6, 0.5), 0.4)
			"turn_start":
				_sync_all(true)
				if e.player == HUMAN:
					_log("[color=#ffd166]— Your turn %d —[/color]" % game.state.players[HUMAN].turns_taken)
					Sfx.play("turn")
					await _banner("YOUR TURN")
				else:
					_log("[color=#c9a0ff]— Enemy turn —[/color]")
					await _banner("ENEMY TURN", 0.6)
			"game_over":
				pass


func _animate_ability(e: Dictionary) -> void:
	var p: int = e.player
	var from := _char_center(bearer_views[p].uid)
	var a := AbilitySystem.info(game.state.players[p].class_id)
	_log("%s used [b]%s[/b]." % [_who(p), a.name])
	bearer_views[p].flash(Color(Art.class_accent(game.state.players[p].class_id), 0.6), 0.5)
	match e.ability:
		"precision_shot":
			Sfx.play("arrow")
			await fx.projectile(from, _char_center(bearer_views[1 - p].uid), Color("#d9ff9a"), "arrow", 0.4 / speed)
		"arcane_spark":
			Sfx.play("arcane")
			var tgt := _char_center(e.target)
			var friendly: bool = game.state.get_character(e.target) != null and game.state.get_character(e.target).owner == p
			await fx.projectile(from, tgt, Color("#8fb6ff"), "orb", 0.35 / speed)
			if friendly:
				fx.burst(tgt, Art.SHIELD_BLUE, 20)
			else:
				fx.burst(tgt, Color("#8fb6ff"), 16)
		"iron_defense":
			fx.burst(from, Art.SHIELD_BLUE, 20)
		"dark_knowledge":
			fx.burst(from, Color("#9b30ff"), 30)
		"transmutation":
			fx.rising_sparkles(_char_center(e.target), Color("#7ff5e0"))
			await _wait(0.2)
		"divine_healing":
			fx.rising_sparkles(_char_center(e.target), Color("#ffe58a"))


func _shake(c: Control) -> void:
	if not is_instance_valid(c) or c.is_queued_for_deletion():
		return
	var home := c.position
	var tw := c.create_tween()
	for i in 4:
		tw.tween_property(c, "position", home + Vector2(randf_range(-7, 7), randf_range(-4, 4)), 0.035)
	tw.tween_property(c, "position", home, 0.04)


func _reveal_card(card_id: String) -> void:
	var cv := CardView.new()
	cv.card_id = card_id
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(cv)
	cv.position = Vector2(size.x / 2 + 420, _divider_y() - CARD_SIZE.y / 2)
	if cv.position.x + CARD_SIZE.x * 1.3 > size.x - 230:
		cv.position.x = size.x - 230 - CARD_SIZE.x * 1.3
	cv.scale = Vector2(0.3, 0.3)
	cv.modulate.a = 0
	var tw := cv.create_tween().set_parallel(true)
	tw.tween_property(cv, "scale", Vector2(1.3, 1.3), 0.22 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "modulate:a", 1.0, 0.15 / speed)
	await _wait(1.0)
	var tw2 := cv.create_tween()
	tw2.tween_property(cv, "modulate:a", 0.0, 0.2 / speed)
	tw2.tween_callback(cv.queue_free)


func _banner(text: String, hold: float = 0.7) -> void:
	banner_label.text = text
	banner_label.pivot_offset = banner_label.size / 2
	banner_label.scale = Vector2(0.7, 0.7)
	var tw := create_tween()
	tw.tween_property(banner_label, "modulate:a", 1.0, 0.15 / speed)
	tw.parallel().tween_property(banner_label, "scale", Vector2.ONE, 0.25 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold / speed)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.25 / speed)
	await tw.finished


func _toast(text: String, color: Color = Color("#ffd2c4")) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", color)
	toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.5)


func _log(text: String) -> void:
	log_box.append_text(text + "\n")


# ======================================================================= detail panel

func _show_card_detail(card_id: String, extra: String = "") -> void:
	var card := CardDB.get_card(card_id)
	if card.is_empty():
		return
	detail_card.card_id = card_id
	detail_card.face_up = true
	var lines: Array = []
	if extra != "":
		lines.append(extra)
	for k in card.get("keywords", []):
		lines.append("[b]%s[/b]" % GameConst.KEYWORD_TEXT.get(k, k))
	var desc: String = card.get("description", "")
	if desc.contains("ullif"):
		lines.append("[b]Nullify:[/b] removes a creature's keywords, abilities and Spell Boost.")
	if desc.contains("survives damage"):
		lines.append("[b]Survives damage:[/b] triggers each time it takes damage and lives.")
	if card.get("set", "core") == "expansion":
		lines.append("[color=#9fd0ff]Expansion card — available in custom decks.[/color]")
	if int(card.get("spell_power", 0)) > 0:
		lines.append("[b]Spell Boost +%d:[/b] your spells deal %d extra damage." % [card.spell_power, card.spell_power])
	if card.get("flavor", "") != "":
		lines.append("[i][color=#b9ad95]%s[/color][/i]" % card.flavor)
	lines.append("[color=#8f8799]%s · %s · %s[/color]" % [card.id, card.rarity.capitalize(), Art.class_name_of(card["class"])])
	detail_text.text = "\n".join(lines)
	detail_holder.visible = true
	detail_panel.visible = true
	detail_panel.reset_size()


func _show_unit_detail(v: UnitView) -> void:
	if game == null:
		return
	if v == null:
		return
	var c := game.state.get_character(v.uid)
	if c == null:
		return
	var status: Array = ["[b]On the battlefield:[/b] %d attack, %d/%d HP" % [c.attack, c.hp, c.max_hp]]
	if c.shield > 0:
		status.append("Shield: %d (absorbs damage before HP)" % c.shield)
	if c.sleeping and not c.has_kw("charge"):
		status.append("Summoned this turn — cannot attack yet.")
	if c.stunned:
		status.append("Stunned — cannot attack this turn.")
	if c.attacks_this_turn >= c.max_attacks():
		status.append("Already attacked this turn.")
	elif c.attacks_this_turn > 0:
		status.append("Can attack once more this turn (Flurry).")
	if c.silenced:
		status.append("[color=#c8c8ff]Nullified: its keywords and abilities are removed.[/color]")
	var kws: Array = []
	for k in c.keywords:
		if not CardDB.get_card(c.card_id).get("keywords", []).has(k):
			kws.append(GameConst.keyword_name(k))
	if not kws.is_empty():
		status.append("Gained: " + ", ".join(kws))
	_show_card_detail(c.card_id, "\n".join(status))


func _show_bearer_detail(player: int) -> void:
	if game == null:
		return
	var p: PlayerState = game.state.players[player]
	var info := CardDB.get_class_info(p.class_id)
	detail_holder.visible = false
	var uses := "unlimited uses per turn" if int(info.ability.uses_per_turn) == 0 else "once per turn"
	detail_text.text = "[b]%s — %s bearer[/b]\nHP %d/%d   Shield %d\n\n[b]%s[/b] (%d mana%s, %s)\n%s" % [
		"You" if player == HUMAN else "Enemy", info.name, p.bearer.hp, p.bearer.max_hp, p.bearer.shield, info.ability.name,
		int(info.ability.mana_cost), (" + %d HP" % int(info.ability.hp_cost)) if int(info.ability.hp_cost) > 0 else "",
		uses, info.ability.description]
	detail_panel.visible = true
	detail_panel.reset_size()


func _on_unit_hovered(v: UnitView, on: bool) -> void:
	if Settings.touch:
		return
	if on and not dragging:
		_show_unit_detail(v)
	elif not on:
		detail_panel.visible = false


func _on_bearer_hovered(bv: BearerView, on: bool) -> void:
	if Settings.touch:
		return
	if on and not dragging:
		_show_bearer_detail(bv.seat)
	elif not on:
		detail_panel.visible = false


func _show_ability_detail() -> void:
	_show_bearer_detail(HUMAN)


# ======================================================================= menus

func _check_game_over() -> void:
	if not game.state.is_over() or game_over_shown:
		return
	game_over_shown = true
	busy = true
	_cancel_mode()
	await _wait(0.6)
	var w := game.state.winner
	var title := "VICTORY" if w == HUMAN else ("DEFEAT" if w == AI_SEAT else "DRAW")
	Music.stinger("victory" if w == HUMAN else "defeat", "peace")
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	create_tween().tween_property(shade, "color:a", 0.65, 0.5)
	var panel := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)
	var icon := TextureRect.new()
	var win_cls: String = game.state.players[HUMAN if w != AI_SEAT else AI_SEAT].class_id
	var win_pic := Art.class_art(win_cls) if w != 2 else null
	if win_pic:
		icon.texture = win_pic
		icon.custom_minimum_size = Vector2(340, 200)
	else:
		icon.texture = Art.class_icon(win_cls) if w != 2 else Art.glyph("scales")
		icon.custom_minimum_size = Vector2(110, 110)
		icon.modulate = Art.GOLD if w == HUMAN else Color("#b0a0c0")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	vb.add_child(icon)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Art.title_font())
	t.add_theme_font_size_override("font_size", 72)
	t.add_theme_color_override("font_color", Art.GOLD.lightened(0.2) if w == HUMAN else Color("#d9c6e8"))
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 10)
	vb.add_child(t)
	var sub := Label.new()
	var enemy_cls: String = game.state.players[AI_SEAT].class_id
	var msg := "The enemy %s bearer has fallen." % Art.class_name_of(enemy_cls)
	if w == AI_SEAT:
		msg = "Your %s bearer has fallen." % Art.class_name_of(game.state.players[HUMAN].class_id)
	elif w == 2:
		msg = "Both bearers fell at the same moment."
	if online_reason == "resign" or online_reason == "concede":
		msg = "%s conceded." % (enemy_name if w == HUMAN else "You")
	elif online_reason == "disconnect":
		msg = "%s left the match and did not come back." % (enemy_name if w == HUMAN else "You")
	sub.text = "%s\nTurns: %d   Cards played: %d   Damage dealt to bearer: %d   Damage taken: %d" % [
		msg, game.state.players[HUMAN].turns_taken, stats.cards_played, stats.damage_dealt, stats.damage_taken]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	vb.add_child(sub)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	vb.add_child(hb)
	var specs := [["View Enemy Deck", _show_enemy_deck], ["Rematch", _restart], ["Change Class", _to_class_select], ["Main Menu", _to_menu]]
	if Settings.online:
		specs = [["View Opponent's Deck", _show_enemy_deck], ["Back to Lobby", _to_lobby]]
	for spec in specs:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(200, 56)
		b.pressed.connect(spec[1])
		hb.add_child(b)
	overlay.add_child(panel)
	panel.reset_size()
	panel.position = size / 2 - panel.size / 2
	panel.modulate.a = 0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.4)


func _toggle_pause() -> void:
	if game_over_shown:
		return
	if pause_panel != null:
		pause_panel.queue_free()
		pause_panel = null
		return
	pause_panel = PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pause_panel.add_child(vb)
	var t := Label.new()
	t.text = "PAUSED"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Art.title_font())
	t.add_theme_font_size_override("font_size", 40)
	vb.add_child(t)
	var help := Label.new()
	if Settings.touch:
		help.text = "Drag cards onto your battlefield to play them (or double-tap).\nTap a ready creature (green glow), then an enemy, to attack.\nTap Cancel to stop choosing a target.\nPress and hold anything to see its full details."
	else:
		help.text = "Drag cards onto your battlefield to play them.\nClick a ready creature (green glow), then an enemy, to attack.\nRight-click, Esc or Cancel cancels. Space ends your turn.\nHover anything (or press and hold) for full details."
	help.add_theme_font_size_override("font_size", 18)
	vb.add_child(help)
	var spd := Button.new()
	spd.text = "Animation speed: %s" % ("Fast" if speed > 1.2 else "Normal")
	spd.pressed.connect(func():
		speed = 1.0 if speed > 1.2 else 1.8
		Settings.animation_speed = speed
		fx.speed = speed
		spd.text = "Animation speed: %s" % ("Fast" if speed > 1.2 else "Normal"))
	vb.add_child(spd)
	vb.add_child(AudioControls.new())
	var pspecs := [["Resume", _toggle_pause], ["Restart Match", _restart], ["Concede", _on_concede_pressed], ["Main Menu", _to_menu]]
	if Settings.online:
		pspecs = [["Resume", _toggle_pause], ["Concede", _on_concede_pressed]]
	for spec in pspecs:
		var b := Button.new()
		b.text = spec[0]
		b.pressed.connect(spec[1])
		vb.add_child(b)
	overlay.add_child(pause_panel)
	pause_panel.reset_size()
	pause_panel.position = size / 2 - pause_panel.size / 2


func _show_discard(player: int) -> void:
	if game == null:
		return
	if discard_popup != null:
		discard_popup.queue_free()
		discard_popup = null
		return
	var p: PlayerState = game.state.players[player]
	discard_popup = PanelContainer.new()
	var vb := VBoxContainer.new()
	discard_popup.add_child(vb)
	var t := Label.new()
	t.text = "%s discard pile (%d)" % ["Your" if player == HUMAN else "Enemy", p.discard.size()]
	t.add_theme_font_override("font", Art.title_font())
	vb.add_child(t)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 300)
	vb.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 5
	sc.add_child(grid)
	for i in range(p.discard.size() - 1, -1, -1):
		var holder := Control.new()
		holder.custom_minimum_size = CARD_SIZE * 0.62
		var cv := CardView.new()
		cv.card_id = p.discard[i]
		cv.scale = Vector2(0.6, 0.6)
		cv.pivot_offset = Vector2.ZERO
		cv.card_hovered.connect(func(v, on): if on: _show_card_detail(v.card_id))
		holder.add_child(cv)
		grid.add_child(holder)
	if p.discard.is_empty():
		var l := Label.new()
		l.text = "Empty."
		grid.add_child(l)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): _show_discard(player))
	vb.add_child(close)
	overlay.add_child(discard_popup)
	discard_popup.reset_size()
	discard_popup.position = size / 2 - discard_popup.size / 2


## Revealed only after the match: the computer's full 50-card deck.
func _show_enemy_deck() -> void:
	if game == null:
		return
	if not game.state.is_over():
		return
	if discard_popup != null:
		discard_popup.queue_free()
		discard_popup = null
		return
	discard_popup = PanelContainer.new()
	discard_popup.z_index = 50
	var vb := VBoxContainer.new()
	discard_popup.add_child(vb)
	var t := Label.new()
	var built := Settings.player_deck_choice > 0 and not PresetDecks.is_preset(Settings.player_deck_choice)
	t.text = "Enemy %s deck (%s)" % [Art.class_name_of(Settings.ai_class), "built by the computer" if built else ai_deck_name.to_lower()]
	if Settings.online:
		t.text = "%s's %s deck" % [enemy_name, Art.class_name_of(game.state.players[AI_SEAT].class_id)]
	t.add_theme_font_override("font", Art.title_font())
	vb.add_child(t)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(820, 430)
	vb.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 7
	sc.add_child(grid)
	var seen := {}
	for id in DeckRules.sorted(ai_deck_cards):
		if seen.has(id):
			continue
		seen[id] = true
		var holder := Control.new()
		holder.custom_minimum_size = CARD_SIZE * 0.68
		var cv := CardView.new()
		cv.card_id = id
		cv.scale = Vector2(0.66, 0.66)
		cv.pivot_offset = Vector2.ZERO
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(cv)
		var n := DeckRules.count_of(ai_deck_cards, id)
		if n > 1:
			var l := Label.new()
			l.text = "×%d" % n
			l.add_theme_font_override("font", Art.title_font())
			l.add_theme_font_size_override("font_size", 20)
			l.add_theme_color_override("font_outline_color", Color.BLACK)
			l.add_theme_constant_override("outline_size", 6)
			l.position = Vector2(76, 2)
			holder.add_child(l)
		grid.add_child(holder)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(_show_enemy_deck)
	vb.add_child(close)
	overlay.add_child(discard_popup)
	discard_popup.reset_size()
	discard_popup.position = size / 2 - discard_popup.size / 2


func _to_lobby() -> void:
	get_tree().change_scene_to_file("res://scenes/online_lobby.tscn")


## Concede: asks first, then ends the match as a defeat (online: the server makes the opponent win).
func _on_concede_pressed() -> void:
	if game == null or game.state.is_over() or game_over_shown:
		return
	Sfx.play("click")
	var d := ConfirmationDialog.new()
	d.name = "ConcedeDialog"
	d.title = "Concede"
	d.dialog_text = "Concede this match?\nIt will count as a defeat."
	d.ok_button_text = "Concede"
	d.cancel_button_text = "Keep playing"
	d.confirmed.connect(func():
		d.queue_free()
		_concede())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


func _concede() -> void:
	if game == null or game.state.is_over() or game_over_shown:
		return
	if pause_panel != null:
		pause_panel.queue_free()
		pause_panel = null
	online_reason = "concede"
	if Settings.online:
		Net.send({"type": "resign"})  # the server ends the match and sends game_over
		return
	game.concede(HUMAN)
	game.state.take_events()
	_sync_all(false)
	_check_game_over()


# ======================================================================= online

func _start_online() -> void:
	var msg: Dictionary = Net.last_match_start
	game = Match.new(StateCodec.from_view(msg.view))
	enemy_name = str(msg.get("opponent", "Opponent"))
	turn_deadline = Time.get_ticks_msec() / 1000.0 + float(msg.get("turn_left", 90))
	Net.message.connect(_on_net)
	reconnect_label = Label.new()
	reconnect_label.text = "Connection lost — reconnecting…"
	reconnect_label.add_theme_font_override("font", Art.title_font())
	reconnect_label.add_theme_font_size_override("font_size", 34)
	reconnect_label.add_theme_color_override("font_outline_color", Color.BLACK)
	reconnect_label.add_theme_constant_override("outline_size", 10)
	reconnect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reconnect_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	reconnect_label.position = Vector2(0, 120)
	reconnect_label.size = Vector2(size.x, 60)
	reconnect_label.visible = false
	overlay.add_child(reconnect_label)
	timer_label.visible = true
	var me: PlayerState = game.state.players[HUMAN]
	var foe: PlayerState = game.state.players[AI_SEAT]
	bearer_views[HUMAN].label_text = "You · " + Art.class_name_of(me.class_id)
	bearer_views[AI_SEAT].label_text = enemy_name + " · " + Art.class_name_of(foe.class_id)
	_hand_snapshot = me.hand.duplicate()
	_layout()
	_sync_all(false)
	_log("[b]Online match:[/b] you (%s) vs %s (%s)." % [Art.class_name_of(me.class_id), enemy_name, Art.class_name_of(foe.class_id)])
	busy = true
	await _banner("YOU GO FIRST" if game.state.active == HUMAN else "%s GOES FIRST" % enemy_name.to_upper())
	busy = false
	if game.state.active == HUMAN:
		Sfx.play("turn")
	_sync_all(false)


func _on_net(msg: Dictionary) -> void:
	net_queue.append(msg)
	if net_busy:
		return
	net_busy = true
	while not net_queue.is_empty():
		if not is_inside_tree():
			return
		await _handle_net(net_queue.pop_front())
	net_busy = false


func _handle_net(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"update":
			game.state = StateCodec.from_view(msg.view)
			turn_deadline = Time.get_ticks_msec() / 1000.0 + float(msg.get("turn_left", 90))
			busy = true
			await _animate(msg.events)
			busy = false
			_sync_all(true)
			_check_game_over()
		"match_start":
			# Resumed after a reconnect: take the server's state as-is.
			game.state = StateCodec.from_view(msg.view)
			turn_deadline = Time.get_ticks_msec() / 1000.0 + float(msg.get("turn_left", 90))
			reconnect_label.visible = false
			busy = false
			_sync_all(false)
			_toast("Reconnected.", Color("#a8ff9a"))
		"action_error":
			busy = false
			_toast(str(msg.error))
			Sfx.play("error")
			_sync_all(false)
		"opponent_status":
			if msg.get("connected", false):
				_toast("%s is back." % enemy_name, Color("#a8ff9a"))
			else:
				_toast("%s lost connection — waiting up to %d s for them to return." % [enemy_name, int(msg.get("seconds", 60))], Color("#ffd9a0"))
		"info":
			_toast(str(msg.message), Color("#ffd9a0"))
		"connection_lost":
			if msg.get("reconnecting", false):
				reconnect_label.visible = true
			elif not game_over_shown:
				reconnect_label.text = "Connection to the server was lost."
				reconnect_label.visible = true
				var b := Button.new()
				b.text = "Back to Online"
				b.custom_minimum_size = Vector2(240, 60)
				b.pressed.connect(_to_lobby)
				overlay.add_child(b)
				b.position = Vector2(size.x / 2 - 120, 200)
		"game_over":
			ai_deck_cards = msg.get("opponent_deck", [])
			online_reason = str(msg.get("reason", ""))
			if not game.state.is_over():
				game.state.winner = {"win": HUMAN, "loss": AI_SEAT}.get(msg.result, GameConst.Winner.DRAW)
			timer_label.visible = false
			_check_game_over()


func _restart() -> void:
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _to_class_select() -> void:
	get_tree().change_scene_to_file("res://scenes/class_select.tscn")


# ======================================================================= helper widgets

class BoardLayer:
	extends Control
	var battle
	var drag_hover_slot := -1
	var ghost_slot := -1
	var ghost_card := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if battle == null or battle.game == null:
			return
		for p in 2:
			var br: Rect2 = battle.board_rect(p)
			var col := Art.class_color(battle.game.state.players[p].class_id)
			draw_style_box(Art.box(Color(0.05, 0.04, 0.08, 0.45), Color(col, 0.45), 2, 20), br)
			for i in GameConst.BOARD_SLOTS:
				var r: Rect2 = battle.slot_rect(p, i)
				var c := Color(1, 1, 1, 0.05)
				if p == 0 and i == drag_hover_slot:
					c = Color(0.5, 1, 0.55, 0.25)
				draw_style_box(Art.box(c, Color(1, 1, 1, 0.10), 1, 18), r.grow(-2))
			if p == 0 and ghost_slot >= 0:
				var gr: Rect2 = battle.slot_rect(0, ghost_slot)
				draw_style_box(Art.box(Color(1, 0.9, 0.4, 0.18), Color(1, 0.9, 0.4, 0.8), 2, 18), gr.grow(-2))
				Art.draw_text_centered(self, Art.title_font(), CardDB.get_card(ghost_card).get("name", ""), gr.get_center(), 12, Color.WHITE, 4)
		var y: float = battle._divider_y()
		var x0: float = battle.board_rect(0).position.x
		var x1: float = battle.board_rect(0).end.x
		draw_line(Vector2(x0, y), Vector2(x1, y), Color(Art.GOLD, 0.35), 2, true)
		Art.draw_diamond(self, Vector2((x0 + x1) / 2, y), 8, Color(Art.GOLD, 0.7))


class ArrowLayer:
	extends Control
	var start := Vector2.ZERO
	var target := Vector2.ZERO
	var active := false
	var color := Color("#ffd166")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if not active:
			return
		var mid := (start + target) / 2 + Vector2(0, -80)
		var pts := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			pts.append(start.lerp(mid, t).lerp(mid.lerp(target, t), t))
		draw_polyline(pts, Color(0, 0, 0, 0.5), 12, true)
		draw_polyline(pts, color, 7, true)
		var dir := (pts[24] - pts[22]).normalized()
		var n := Vector2(-dir.y, dir.x)
		var tip := target
		draw_colored_polygon(PackedVector2Array([tip + dir * 10, tip - dir * 20 + n * 16, tip - dir * 20 - n * 16]), color)
		draw_circle(start, 9, color)


class ManaBar:
	extends Control
	var mana := 0
	var max_mana := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(340, 60)

	func set_mana(m: int, mx: int) -> void:
		mana = m
		max_mana = mx
		queue_redraw()

	func _draw() -> void:
		Art.draw_text_centered(self, Art.title_font(), "%d/%d" % [mana, max_mana], Vector2(24, 24), 24, Color("#bfe0ff"), 5)
		for i in GameConst.MANA_CAP:
			var c := Vector2(76 + i * 28, 24)
			var pts := PackedVector2Array([c + Vector2(0, -14), c + Vector2(10, 0), c + Vector2(0, 14), c + Vector2(-10, 0)])
			if i < mana:
				draw_colored_polygon(pts, Art.MANA.lightened(0.15))
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(10, 0), c]), Color(1, 1, 1, 0.3))
			elif i < max_mana:
				draw_colored_polygon(pts, Color(0.12, 0.16, 0.28))
			else:
				draw_colored_polygon(pts, Color(0, 0, 0, 0.25))
			pts.append(pts[0])
			draw_polyline(pts, Color(0.75, 0.85, 1, 0.5 if i < max_mana else 0.15), 1.5, true)
		Art.draw_text_centered(self, Art.body_font(), "MANA", Vector2(24, 50), 13, Color("#9fb8e0"), 3)


class PileView:
	extends Control
	signal pressed
	var deck := 0
	var discard := 0
	var top_discard := ""
	var compact := false

	func _init() -> void:
		size = Vector2(210, 120)
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = "Click to view the discard pile"

	func set_counts(d: int, dc: int, top: String) -> void:
		deck = d
		discard = dc
		top_discard = top
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()

	func _draw() -> void:
		# Deck: stacked card backs.
		var dr := Rect2(Vector2(10, 6), Vector2(70, 96))
		var layers := mini(5, int(ceil(deck / 10.0)))
		for i in layers:
			draw_style_box(Art.box(Color("#2a1f3d"), Art.GOLD.darkened(0.3), 2, 8, 2), Rect2(dr.position - Vector2(i * 2, i * 2), dr.size))
		if deck == 0:
			draw_style_box(Art.box(Color(0, 0, 0, 0.3), Color(1, 0.4, 0.4, 0.5), 2, 8), dr)
		Art.draw_text_centered(self, Art.title_font(), str(deck), dr.get_center() - Vector2(4, 4), 26, Color.WHITE, 5)
		Art.draw_text_centered(self, Art.body_font(), "Deck", Vector2(dr.get_center().x, 112), 15, Color("#d8cdb8"), 3)
		# Discard.
		var xr := Rect2(Vector2(110, 6), Vector2(70, 96))
		draw_style_box(Art.box(Color(0.1, 0.08, 0.14, 0.8), Color(1, 1, 1, 0.25), 2, 8), xr)
		if top_discard != "":
			var card := CardDB.get_card(top_discard)
			var g := Art.glyph(card.get("art", ""))
			draw_texture_rect(g, Rect2(xr.get_center() - Vector2(24, 30), Vector2(48, 48)), false, Color(Art.class_accent(card["class"]), 0.7))
		Art.draw_text_centered(self, Art.title_font(), str(discard), xr.get_center() + Vector2(0, 26), 22, Color.WHITE, 5)
		Art.draw_text_centered(self, Art.body_font(), "Discard", Vector2(xr.get_center().x, 112), 15, Color("#d8cdb8"), 3)
