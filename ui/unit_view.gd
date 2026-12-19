class_name UnitView
extends Control
## A creature on the battlefield. Displays state; never changes it.

signal unit_input(view: UnitView, event: InputEvent)
signal unit_hovered(view: UnitView, on: bool)

const SIZE := Vector2(122, 148)

var uid: int = -1
var seat: int = 0
var card_id: String = ""
var attack: int = 0
var hp: int = 0
var shield: int = 0
var max_hp: int = 0
var printed_hp: int = 0
var printed_attack: int = 0
var keywords: Dictionary = {}
var sleeping := false
var stunned := false
var spell_power := 0
var silenced := false
var can_attack := false
var targetable := false
var selected := false
var dying := false

var _t := 0.0
var flash_color := Color.TRANSPARENT


func _init() -> void:
	custom_minimum_size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # pictures are scaled down
	size = SIZE
	pivot_offset = SIZE / 2
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_entered.connect(func(): unit_hovered.emit(self, true))
	mouse_exited.connect(func(): unit_hovered.emit(self, false))


func update_from(c: Character) -> void:
	uid = c.uid
	seat = c.owner
	card_id = c.card_id
	attack = c.attack
	hp = c.hp
	shield = c.shield
	max_hp = c.max_hp
	keywords = c.keywords.duplicate()
	sleeping = c.sleeping and not c.has_kw("charge")
	stunned = c.stunned
	spell_power = c.spell_power
	silenced = c.silenced
	var card := CardDB.get_card(card_id)
	printed_hp = card.get("hp", 0)
	printed_attack = card.get("attack", 0)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if can_attack or targetable or selected or keywords.has("barrier") or flash_color.a > 0:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	unit_input.emit(self, event)


func _draw() -> void:
	var card := CardDB.get_card(card_id)
	if card.is_empty():
		return
	var cls: String = card["class"]
	var col := Art.class_color(cls)
	var acc := Art.class_accent(cls)
	var r := Rect2(Vector2(6, 4), SIZE - Vector2(12, 14))
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)

	if selected:
		draw_style_box(Art.box(Color.TRANSPARENT, Color("#ffe066"), 5, 24), r.grow(5))
	elif targetable:
		draw_style_box(Art.box(Color.TRANSPARENT, Color(1.0, 0.35, 0.25, 0.5 + 0.5 * pulse), 5, 24), r.grow(5))
	elif can_attack:
		draw_style_box(Art.box(Color.TRANSPARENT, Color(0.45, 1.0, 0.5, 0.45 + 0.4 * pulse), 4, 24), r.grow(4))

	var guard := keywords.has("guard")
	var frame := Art.box(col.darkened(0.5), col.lightened(0.2) if not guard else Color("#c9c3b4"), 6 if guard else 3, 22, 6)
	draw_style_box(frame, r)
	var inner := r.grow(-7)
	var top := col.lightened(0.2)
	var bot := col.darkened(0.5)
	draw_style_box(Art.box(bot, Color.TRANSPARENT, 0, 16), inner)
	draw_polygon(PackedVector2Array([inner.position + Vector2(6, 6), inner.position + Vector2(inner.size.x - 6, 6),
		inner.position + Vector2(inner.size.x - 6, inner.size.y * 0.7), inner.position + Vector2(6, inner.size.y * 0.7)]),
		PackedColorArray([top, top, bot, bot]))
	var pic := Art.card_art(card_id)
	if pic:
		var ar := Rect2(inner.position + Vector2(3, 3), Vector2(inner.size.x - 6, 72))
		Art.draw_cover(self, pic, ar, Color("#9fd8ff") if stunned else Color.WHITE)
		draw_rect(ar, Color(0, 0, 0, 0.55), false, 1.5)
		Art.draw_sign_badge(self, card.get("art", ""), Vector2(SIZE.x / 2, ar.end.y - 8), 7.5, acc)
	var gt := Art.glyph(card.get("art", "")) if pic == null else null
	if gt:
		var gs := 62.0
		var gr := Rect2(Vector2(SIZE.x / 2 - gs / 2, 20), Vector2(gs, gs))
		draw_texture_rect(gt, Rect2(gr.position + Vector2(2, 3), gr.size), false, Color(0, 0, 0, 0.45))
		var tint := Color.WHITE.lerp(acc, 0.25)
		if stunned:
			tint = Color("#9fd8ff")
		draw_texture_rect(gt, gr, false, tint)
	if guard:
		var st := Art.glyph("shield")
		draw_texture_rect(st, Rect2(Vector2(SIZE.x / 2 - 12, -2), Vector2(24, 24)), false, Color("#e8e2d0"))
	# Name strip.
	var tf := Art.title_font()
	var nm: String = card.name
	var ns := 11
	while ns > 7 and tf.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x > r.size.x - 14:
		ns -= 1
	Art.draw_text_centered(self, tf, nm, Vector2(SIZE.x / 2, 98), ns, Color("#fff5df"), 3)
	# Keyword pips.
	var pips: Array = []
	for k in ["charge", "lifesteal", "venom", "marksman", "windfury", "elusive"]:
		if keywords.has(k):
			pips.append(k)
	var pip_icons := {"charge": "lightning", "lifesteal": "heart", "venom": "drop", "marksman": "target", "windfury": "volley", "elusive": "hood"}
	var pip_colors := {"charge": Color("#ffd84a"), "lifesteal": Color("#ff6b6b"), "venom": Color("#7dff6b"), "marksman": Color("#9fe0ff"), "windfury": Color("#c8f7ff"), "elusive": Color("#c9a6ff")}
	for i in pips.size():
		var pc := Vector2(SIZE.x / 2 - (pips.size() - 1) * 10 + i * 20, 115)
		draw_circle(pc, 9, Color(0, 0, 0, 0.6))
		draw_texture_rect(Art.glyph(pip_icons[pips[i]]), Rect2(pc - Vector2(7, 7), Vector2(14, 14)), false, pip_colors[pips[i]])
	if spell_power > 0:
		Art.draw_text_centered(self, tf, "+%d" % spell_power, Vector2(SIZE.x - 22, 22), 13, Color("#9cc8ff"), 4)
	# Stats.
	var atk_col := Art.ATK_GOLD.darkened(0.1)
	Art.draw_gem(self, Vector2(18, SIZE.y - 22), 17, atk_col, str(attack), 20)
	var hp_col := Art.HP_RED
	Art.draw_gem(self, Vector2(SIZE.x - 18, SIZE.y - 22), 17, hp_col, str(maxi(hp, 0)), 20)
	if hp < max_hp:
		draw_arc(Vector2(SIZE.x - 18, SIZE.y - 22), 19, 0, TAU, 24, Color("#ff9a9a"), 2.0, true)
	elif hp > printed_hp or attack > printed_attack:
		draw_arc(Vector2(SIZE.x - 18, SIZE.y - 22), 19, 0, TAU, 24, Color("#8dff9a"), 2.0, true)
	# Shield (e.g. from the Arcanist's Arcane Spark): blue badge on the picture's bottom-right corner.
	if shield > 0:
		var sc := Vector2(SIZE.x - 24, 68)
		var st := Art.glyph("shield")
		draw_texture_rect(st, Rect2(sc - Vector2(16, 16) + Vector2(1, 2), Vector2(32, 32)), false, Color(0, 0, 0, 0.55))
		draw_texture_rect(st, Rect2(sc - Vector2(16, 16), Vector2(32, 32)), false, Art.SHIELD_BLUE)
		Art.draw_text_centered(self, tf, str(shield), sc + Vector2(0, -1), 16, Color.WHITE, 4)
	# Barrier bubble.
	if keywords.has("barrier"):
		var c := r.get_center()
		draw_circle(c, 70, Color(1.0, 0.9, 0.45, 0.10 + 0.05 * pulse))
		draw_arc(c, 70, 0, TAU, 48, Color(1.0, 0.92, 0.55, 0.65), 2.5, true)
	if sleeping:
		Art.draw_text_centered(self, tf, "z", Vector2(SIZE.x - 30, 34), 14, Color("#d8e4ff"), 3)
		Art.draw_text_centered(self, tf, "Z", Vector2(SIZE.x - 20, 22), 18, Color("#d8e4ff"), 3)
	if stunned:
		draw_texture_rect(Art.glyph("frost"), Rect2(Vector2(10, 14), Vector2(26, 26)), false, Color("#bfe8ff"))
	if silenced:
		draw_line(Vector2(22, 30), Vector2(SIZE.x - 22, 84), Color(0.85, 0.85, 0.9, 0.8), 4, true)
		Art.draw_text_centered(self, tf, "NULLIFIED", Vector2(SIZE.x / 2, 70), 11, Color("#e8e8f0"), 4)
	if keywords.has("elusive"):
		draw_style_box(Art.box(Color(0.6, 0.4, 1.0, 0.10), Color.TRANSPARENT, 0, 22), r)
	if flash_color.a > 0:
		draw_style_box(Art.box(flash_color, Color.TRANSPARENT, 0, 22), r)


func flash(c: Color, duration: float = 0.35) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	flash_color = c
	var tw := create_tween()
	tw.tween_property(self, "flash_color:a", 0.0, duration)
