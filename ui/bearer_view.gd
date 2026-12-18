class_name BearerView
extends Control
## A class bearer portrait with HP and shield. Always visible.

signal bearer_input(view: BearerView, event: InputEvent)
signal bearer_hovered(view: BearerView, on: bool)

const SIZE := Vector2(150, 150)

var uid: int = -1
var seat: int = 0
var class_id: String = "warrior"
var hp: int = 30
var max_hp: int = 30
var shield: int = 0
var targetable := false
var label_text := ""
var flash_color := Color.TRANSPARENT
var _t := 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE / 2
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_entered.connect(func(): bearer_hovered.emit(self, true))
	mouse_exited.connect(func(): bearer_hovered.emit(self, false))


func update_from(b: Character, cls: String) -> void:
	uid = b.uid
	seat = b.owner
	class_id = cls
	hp = b.hp
	max_hp = b.max_hp
	shield = b.shield
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if targetable or flash_color.a > 0:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	bearer_input.emit(self, event)


func _draw() -> void:
	var c := SIZE / 2 - Vector2(0, 6)
	var col := Art.class_color(class_id)
	var acc := Art.class_accent(class_id)
	var rad := 60.0
	if targetable:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		draw_arc(c, rad + 8, 0, TAU, 64, Color(1.0, 0.35, 0.25, 0.5 + 0.5 * pulse), 6, true)
	draw_circle(c + Vector2(0, 4), rad + 4, Color(0, 0, 0, 0.5))
	draw_circle(c, rad + 4, Art.GOLD.darkened(0.35))
	draw_circle(c, rad, col.darkened(0.45))
	var pic := Art.class_art(class_id)
	if pic:
		Art.draw_round_picture(self, pic, c, rad - 3)
	else:
		draw_circle(c, rad - 8, col.darkened(0.15))
		draw_circle(c + Vector2(-14, -18), rad * 0.45, Color(1, 1, 1, 0.08))
	draw_arc(c, rad, 0, TAU, 64, Art.GOLD, 3, true)
	if pic:
		Art.draw_class_badge(self, class_id, c + Vector2(0, rad - 6), 13)
	var icon := Art.class_icon(class_id) if pic == null else null
	if icon:
		var s := 74.0
		draw_texture_rect(icon, Rect2(c - Vector2(s, s) / 2 + Vector2(2, 3), Vector2(s, s)), false, Color(0, 0, 0, 0.45))
		draw_texture_rect(icon, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false, Color.WHITE.lerp(acc, 0.3))
	if flash_color.a > 0:
		draw_circle(c, rad, flash_color)
	# HP drop.
	var hp_c := c + Vector2(44, 44)
	var hp_col := Art.HP_RED if hp > 10 else Color("#ff2a2a")
	Art.draw_gem(self, hp_c, 25, hp_col, str(maxi(hp, 0)), 26)
	if shield > 0:
		var sc := c + Vector2(-44, 44)
		var st := Art.glyph("shield")
		draw_texture_rect(st, Rect2(sc - Vector2(26, 26) + Vector2(1, 2), Vector2(52, 52)), false, Color(0, 0, 0, 0.5))
		draw_texture_rect(st, Rect2(sc - Vector2(26, 26), Vector2(52, 52)), false, Art.SHIELD_BLUE)
		Art.draw_text_centered(self, Art.title_font(), str(shield), sc + Vector2(0, -2), 22, Color.WHITE, 5)
	if label_text != "":
		Art.draw_text_centered(self, Art.title_font(), label_text, Vector2(SIZE.x / 2, SIZE.y - 2), 15, Color("#f4e7c8"), 4)


func flash(c: Color, duration: float = 0.35) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	flash_color = c
	var tw := create_tween()
	tw.tween_property(self, "flash_color:a", 0.0, duration)
