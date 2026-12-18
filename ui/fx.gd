class_name Fx
extends Control
## Visual effects layer: floating numbers, projectiles, shockwaves, particle bursts.

var speed: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func dur(d: float) -> float:
	return d / maxf(0.1, speed)


func float_text(pos: Vector2, text: String, color: Color, font_size: int = 34) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Art.title_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.reset_size()
	l.position = pos - l.size / 2
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.4, 0.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, dur(0.18)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 46, dur(1.0)).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, dur(0.45)).set_delay(dur(0.65))
	tw.chain().tween_callback(l.queue_free)


## Flies a glowing projectile from `from` to `to`. Await the returned signal.
func projectile(from: Vector2, to: Vector2, color: Color, glyph_name: String = "arrow", time: float = 0.35) -> Signal:
	var p := TextureRect.new()
	p.texture = Art.glyph(glyph_name)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.size = Vector2(46, 46)
	p.pivot_offset = p.size / 2
	p.modulate = color
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = from - p.size / 2
	# Arrow glyph points to the upper right (45 degrees).
	p.rotation = (to - from).angle() + PI / 4
	add_child(p)
	var trail := Line2D.new()
	trail.width = 6
	trail.default_color = Color(color, 0.5)
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(trail)
	var step := func(v: float) -> void:
		var pos := from.lerp(to, v)
		p.position = pos - p.size / 2
		trail.add_point(pos)
		if trail.get_point_count() > 10:
			trail.remove_point(0)
	var done := func() -> void:
		p.queue_free()
		trail.queue_free()
		burst(to, color, 18)
	var tw := create_tween()
	tw.tween_method(step, 0.0, 1.0, dur(time)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(done)
	return tw.finished


## Expanding ring (Arcane Explosion etc.).
func shockwave(center: Vector2, color: Color, max_radius: float = 900.0, time: float = 0.6) -> Signal:
	var ring := RingFx.new()
	ring.color = color
	ring.center = center
	ring.size = size
	add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "radius", max_radius, dur(time)).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, dur(time)).set_delay(dur(time * 0.4))
	tw.tween_callback(ring.queue_free)
	return tw.finished


func burst(pos: Vector2, color: Color, amount: int = 24, spread: float = 180.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.7
	p.direction = Vector2(0, -1)
	p.spread = spread
	p.initial_velocity_min = 80
	p.initial_velocity_max = 220
	p.gravity = Vector2(0, 180)
	p.scale_amount_min = 3
	p.scale_amount_max = 6
	p.color = color
	var grad := Gradient.new()
	grad.set_color(0, Color(color, 1))
	grad.set_color(1, Color(color, 0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func rising_sparkles(pos: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = 26
	p.one_shot = true
	p.explosiveness = 0.6
	p.lifetime = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 40
	p.direction = Vector2(0, -1)
	p.spread = 25
	p.initial_velocity_min = 40
	p.initial_velocity_max = 110
	p.gravity = Vector2(0, -20)
	p.scale_amount_min = 3
	p.scale_amount_max = 5
	var grad := Gradient.new()
	grad.set_color(0, Color(color, 1))
	grad.set_color(1, Color(color, 0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


class RingFx:
	extends Control
	var color := Color.WHITE
	var center := Vector2.ZERO
	var radius := 10.0:
		set(v):
			radius = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_arc(center, radius, 0, TAU, 96, Color(color, 0.9), 14, true)
		draw_arc(center, radius * 0.92, 0, TAU, 96, Color(color, 0.4), 24, true)
		draw_circle(center, radius * 0.85, Color(color, 0.06))
