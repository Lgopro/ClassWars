class_name Art
extends RefCounted
## Shared visual resources: colors, fonts, icon textures and style boxes.

const RARITY_COLORS := {
	"common": Color("#b9b9b9"), "rare": Color("#3f8cff"),
	"epic": Color("#b155ff"), "legendary": Color("#ff9d1c"),
}
const NEUTRAL := Color("#8c8f9e")
const GOLD := Color("#e6c06a")
const PARCHMENT := Color("#efe3c4")
const INK := Color("#2a2233")
const MANA := Color("#3d8bff")
const HP_RED := Color("#d83a3a")
const ATK_GOLD := Color("#f0b429")
const SHIELD_BLUE := Color("#5fb8ff")

static var _tex_cache: Dictionary = {}
static var _art_map: Dictionary = {}
static var _title_font: Font
static var _body_font: Font
static var _body_bold: Font
static var _theme: Theme


static func class_color(cls: String) -> Color:
	var info := CardDB.get_class_info(cls)
	if info.is_empty():
		return NEUTRAL
	return Color(info.color)


static func class_accent(cls: String) -> Color:
	var info := CardDB.get_class_info(cls)
	if info.is_empty():
		return Color("#e4e6ee")
	return Color(info.accent)


static func class_name_of(cls: String) -> String:
	if cls == "neutral":
		return "General"
	if cls == "token":
		return "Token"
	return CardDB.get_class_info(cls).get("name", cls.capitalize())


static func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


static func glyph(art: String) -> Texture2D:
	if _art_map.is_empty():
		var f := FileAccess.open("res://data/art_map.json", FileAccess.READ)
		if f:
			_art_map = JSON.parse_string(f.get_as_text())
	var g: String = _art_map.get(art, "star")
	return tex("res://assets/icons/g_%s.svg" % g)


## Painted picture for a card (assets/card_art/<ID>.webp), or null if missing.
static func card_art(card_id: String) -> Texture2D:
	return tex("res://assets/card_art/%s.webp" % card_id)


## Draws `t` so it covers `rect` (centre-cropped to keep its aspect ratio).
static func draw_cover(ci: CanvasItem, t: Texture2D, rect: Rect2, modulate: Color = Color.WHITE) -> void:
	var ts := t.get_size()
	var ra := rect.size.x / rect.size.y
	var ta := ts.x / ts.y
	var src := Rect2(Vector2.ZERO, ts)
	if ta > ra:
		src.size.x = ts.y * ra
		src.position.x = (ts.x - src.size.x) / 2.0
	else:
		src.size.y = ts.x / ra
		src.position.y = (ts.y - src.size.y) / 2.0
	ci.draw_texture_rect_region(t, rect, src, modulate)


## The card's sign as a small round badge (used at the bottom centre of the picture).
static func draw_sign_badge(ci: CanvasItem, art: String, center: Vector2, r: float, accent: Color) -> void:
	var g := glyph(art)
	ci.draw_circle(center, r + 1.5, Color(0, 0, 0, 0.55))
	ci.draw_circle(center, r, Color("#1d1626"))
	ci.draw_arc(center, r, 0, TAU, 32, GOLD.darkened(0.1), 1.6, true)
	if g:
		var s := r * 1.35
		ci.draw_texture_rect(g, Rect2(center - Vector2(s, s) / 2, Vector2(s, s)), false, Color.WHITE.lerp(accent, 0.3))


## Painted class picture (assets/class_art/<class>.webp, 720x424), or null.
static func class_art(cls: String) -> Texture2D:
	return tex("res://assets/class_art/%s.webp" % cls)


## Draws the centre of `t` inside a circle (used for round class portraits).
static func draw_round_picture(ci: CanvasItem, t: Texture2D, center: Vector2, radius: float, modulate: Color = Color.WHITE) -> void:
	var ts := t.get_size()
	var side := minf(ts.x, ts.y)
	var uv_c := ts / 2.0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var n := 48
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		pts.append(center + d * radius)
		uvs.append((uv_c + d * side / 2.0) / ts)
	ci.draw_polygon(pts, PackedColorArray([modulate]), uvs, t)


## A class's sign as a small badge (bottom centre of a class picture).
static func draw_class_badge(ci: CanvasItem, cls: String, center: Vector2, r: float) -> void:
	var g := class_icon(cls)
	ci.draw_circle(center, r + 1.5, Color(0, 0, 0, 0.55))
	ci.draw_circle(center, r, class_color(cls).darkened(0.45))
	ci.draw_arc(center, r, 0, TAU, 32, GOLD, 1.8, true)
	if g:
		var s := r * 1.5
		ci.draw_texture_rect(g, Rect2(center - Vector2(s, s) / 2, Vector2(s, s)), false, Color.WHITE.lerp(class_accent(cls), 0.3))


static func class_icon(cls: String) -> Texture2D:
	return tex("res://assets/icons/class_%s.svg" % cls)


static func title_font() -> Font:
	if _title_font == null:
		var base: FontFile = load("res://assets/fonts/Cinzel.ttf")
		var v := FontVariation.new()
		v.base_font = base
		var ts := TextServerManager.get_primary_interface()
		v.variation_opentype = {ts.name_to_tag("wght"): 700}
		_title_font = v
	return _title_font


static func body_font() -> Font:
	if _body_font == null:
		_body_font = load("res://assets/fonts/CrimsonText-Regular.ttf")
	return _body_font


static func bold_font() -> Font:
	if _body_bold == null:
		_body_bold = load("res://assets/fonts/CrimsonText-Bold.ttf")
	return _body_bold


static func box(bg: Color, border: Color = Color.TRANSPARENT, bw: int = 0, radius: int = 8,
		shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.4)
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	var touch: bool = Engine.get_main_loop() != null and Engine.get_main_loop().root.has_node("Settings") and Engine.get_main_loop().root.get_node("Settings").touch
	t.default_font_size = 24 if touch else 20
	var normal := box(Color("#3a2f4a"), GOLD.darkened(0.25), 2, 10, 6)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color("#4d3e63")
	hover.border_color = GOLD
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#6b5222")
	pressed.border_color = GOLD.lightened(0.2)
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#2b2733")
	disabled.border_color = Color("#5a5466")
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", title_font())
	t.set_font_size("font_size", "Button", 20)
	t.set_color("font_color", "Button", Color("#f4e7c8"))
	t.set_color("font_hover_color", "Button", Color("#fff6dd"))
	t.set_color("font_disabled_color", "Button", Color("#8d8699"))
	var panel := box(Color(0.09, 0.07, 0.13, 0.86), GOLD.darkened(0.45), 2, 12, 8)
	panel.set_content_margin_all(18)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_color("font_color", "Label", Color("#efe6d2"))
	t.set_color("default_color", "RichTextLabel", Color("#e8dfcb"))
	t.set_font("normal_font", "RichTextLabel", body_font())
	t.set_font("bold_font", "RichTextLabel", bold_font())
	t.set_font_size("normal_font_size", "RichTextLabel", 21 if touch else 17)
	t.set_font_size("bold_font_size", "RichTextLabel", 21 if touch else 17)
	var sb := box(Color(0, 0, 0, 0.3), Color.TRANSPARENT, 0, 4)
	t.set_stylebox("scroll", "VScrollBar", sb)
	t.set_stylebox("grabber", "VScrollBar", box(GOLD.darkened(0.4), Color.TRANSPARENT, 0, 4))
	t.set_stylebox("panel", "PopupPanel", panel)
	t.set_stylebox("normal", "OptionButton", normal)
	t.set_stylebox("hover", "OptionButton", hover)
	t.set_stylebox("pressed", "OptionButton", pressed)
	_theme = t
	return t


## Draws text centered on a point with an outline (readable on any background).
static func draw_text_centered(ci: CanvasItem, font: Font, text: String, center: Vector2, size: int,
		color: Color, outline: int = 4, outline_color: Color = Color(0, 0, 0, 0.85)) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := font.get_ascent(size)
	var desc := font.get_descent(size)
	var pos := Vector2(center.x - w / 2.0, center.y + (asc - desc) / 2.0)
	if outline > 0:
		ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func draw_gem(ci: CanvasItem, center: Vector2, r: float, color: Color, value: String, font_size: int) -> void:
	ci.draw_circle(center + Vector2(0, 2), r + 1, Color(0, 0, 0, 0.5))
	ci.draw_circle(center, r, color.darkened(0.35))
	ci.draw_circle(center, r - 3, color)
	ci.draw_circle(center + Vector2(-r * 0.3, -r * 0.35), r * 0.32, Color(1, 1, 1, 0.25))
	ci.draw_arc(center, r, 0, TAU, 32, Color(1, 1, 1, 0.55), 1.5, true)
	draw_text_centered(ci, title_font(), value, center, font_size, Color.WHITE, 5)


static func draw_diamond(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array([center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0)])
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0, 0, 0, 0.6), 1.5, true)
