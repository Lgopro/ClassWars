class_name CardView
extends Control
## Reusable card visual (hand cards, detail panel, AI reveals, collection lists).
## Purely visual: it never decides whether a card can be played.

signal card_input(view: CardView, event: InputEvent)
signal card_hovered(view: CardView, on: bool)

const BASE_SIZE := Vector2(160, 224)

var card_id: String = "":
	set(v):
		card_id = v
		queue_redraw()
var face_up: bool = true:
	set(v):
		face_up = v
		queue_redraw()
var playable: bool = false:
	set(v):
		playable = v
		queue_redraw()
var selected: bool = false:
	set(v):
		selected = v
		queue_redraw()
var hand_index: int = -1
var cost_override: int = -1

var _glow_t := 0.0


func _init() -> void:
	custom_minimum_size = BASE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # pictures are scaled down
	size = BASE_SIZE
	pivot_offset = BASE_SIZE / 2
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_entered.connect(func(): card_hovered.emit(self, true))
	mouse_exited.connect(func(): card_hovered.emit(self, false))


func _process(delta: float) -> void:
	if playable or selected:
		_glow_t += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	card_input.emit(self, event)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, BASE_SIZE)
	if not face_up:
		_draw_back(r)
		return
	var card := CardDB.get_card(card_id)
	if card.is_empty():
		return
	var cls: String = card["class"]
	var col := Art.class_color(cls)
	var acc := Art.class_accent(cls)
	var is_spell: bool = card.type == "spell"

	# Glow when playable / selected.
	if playable or selected:
		var pulse := 0.55 + 0.45 * sin(_glow_t * 4.0)
		var gc := Color("#7dff8a") if playable else Color("#ffe066")
		for i in 3:
			var g := Art.box(Color.TRANSPARENT, Color(gc, (0.35 - i * 0.1) * pulse + 0.15), 3, 14 + i * 2)
			draw_style_box(g, r.grow(3 + i * 3))

	# Frame.
	var frame := Art.box(col.darkened(0.55), col.lightened(0.15), 3, 12, 6)
	if is_spell:
		frame.bg_color = Color("#2b2340").lerp(col.darkened(0.6), 0.5)
		frame.border_color = acc
		frame.corner_radius_top_left = 26
		frame.corner_radius_top_right = 26
	draw_style_box(frame, r)
	# Inner parchment panel for the text.
	var text_rect := Rect2(9, 134, 142, 64)
	draw_style_box(Art.box(Art.PARCHMENT.darkened(0.05), col.darkened(0.2), 1, 6), text_rect)

	# Art window with a vertical gradient.
	var art := Rect2(12, 22, 136, 80)
	if is_spell:
		art = Rect2(16, 20, 128, 82)
	var pic := Art.card_art(card_id)
	if pic:
		Art.draw_cover(self, pic, art)
		Art.draw_sign_badge(self, card.get("art", ""), Vector2(art.get_center().x, art.end.y - 10), 9.0, acc)
	else:
		var top := col.lightened(0.25)
		var bot := col.darkened(0.45)
		draw_polygon(PackedVector2Array([art.position, art.position + Vector2(art.size.x, 0), art.end, art.position + Vector2(0, art.size.y)]),
			PackedColorArray([top, top, bot, bot]))
		draw_circle(art.get_center(), 36, Color(acc, 0.18))
		draw_circle(art.get_center(), 28, Color(acc, 0.12))
	var gt := Art.glyph(card.get("art", "")) if pic == null else null
	if gt:
		var gs := 66.0
		var grect := Rect2(art.get_center() - Vector2(gs, gs) / 2, Vector2(gs, gs))
		draw_texture_rect(gt, Rect2(grect.position + Vector2(3, 4), grect.size), false, Color(0, 0, 0, 0.45))
		draw_texture_rect(gt, grect, false, Color.WHITE.lerp(acc, 0.25))
	if card.rarity == "legendary" or card.rarity == "epic":
		var rc: Color = Art.RARITY_COLORS[card.rarity]
		draw_rect(art, Color(rc, 0.9), false, 2.0)
	else:
		draw_rect(art, Color(0, 0, 0, 0.6), false, 2.0)

	# Name banner.
	var banner := Rect2(6, 98, 148, 24)
	draw_style_box(Art.box(col.darkened(0.25), acc.darkened(0.1), 2, 6, 3), banner)
	var name_size := 15
	var tf := Art.title_font()
	while name_size > 9 and tf.get_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > banner.size.x - 10:
		name_size -= 1
	Art.draw_text_centered(self, tf, card.name, banner.get_center(), name_size, Color("#fff8e6"), 4)

	# Type line.
	var type_text := ("Spell" if is_spell else "Creature") + " · " + Art.class_name_of(cls)
	Art.draw_text_centered(self, Art.body_font(), type_text, Vector2(80, 128), 11, Color("#e9dcc0"), 3)

	# Description: shrink font until it fits.
	var desc: String = card.description
	var bf := Art.body_font()
	var fs := 15
	var inner_w := text_rect.size.x - 10
	while fs > 9:
		var sz := bf.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs)
		if sz.y <= text_rect.size.y - 4:
			break
		fs -= 1
	var tsz := bf.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs)
	var ty := text_rect.position.y + (text_rect.size.y - tsz.y) / 2 + bf.get_ascent(fs)
	draw_multiline_string(bf, Vector2(text_rect.position.x + 5, ty), desc, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs, -1, Art.INK)

	# Mana gem.
	var cost: int = card.cost if cost_override < 0 else cost_override
	Art.draw_gem(self, Vector2(18, 18), 17, Art.MANA, str(cost), 20)
	# Attack / HP.
	if not is_spell:
		Art.draw_gem(self, Vector2(16, 208), 16, Art.ATK_GOLD.darkened(0.1), str(card.attack), 19)
		Art.draw_gem(self, Vector2(144, 208), 16, Art.HP_RED, str(card.hp), 19)
	# Rarity gem.
	Art.draw_diamond(self, Vector2(80, 216), 6, Art.RARITY_COLORS.get(card.rarity, Color.WHITE))


func _draw_back(r: Rect2) -> void:
	draw_style_box(Art.box(Color("#2a1f3d"), Art.GOLD.darkened(0.2), 3, 12, 5), r)
	var inner := r.grow(-12)
	draw_style_box(Art.box(Color("#3b2b55"), Art.GOLD.darkened(0.45), 2, 8), inner)
	for i in 6:
		draw_arc(r.get_center(), 18 + i * 10, 0, TAU, 40, Color(Art.GOLD, 0.10 + 0.02 * i), 1.5, true)
	var icon := Art.tex("res://assets/icons/app_icon.svg")
	if icon:
		draw_texture_rect(icon, Rect2(r.get_center() - Vector2(34, 34), Vector2(68, 68)), false)
