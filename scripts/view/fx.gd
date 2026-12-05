class_name Fx
extends Node2D
## Lightweight particle, ring and beam renderer. One node draws everything so
## big combos stay cheap on phones.

var parts: Array = []
var rings: Array = []
var beams: Array = []
var bolts: Array = []
var reduce_flash := false

const TILE_COLORS := [Color("ff8f8f"), Color("ffd25e"), Color("ffe9d0"), Color("9fe3c4"), Color("b48cf0"), Color("5ab8ff")]


func _ready() -> void:
	reduce_flash = bool(Save.setting("reduce_flash"))


func _process(delta: float) -> void:
	if parts.is_empty() and rings.is_empty() and beams.is_empty() and bolts.is_empty():
		return
	for p in parts:
		p.life -= delta
		p.vel.y += p.gravity * delta
		p.vel *= pow(p.drag, delta)
		p.pos += p.vel * delta
		p.rot += p.rotv * delta
		p.scale += p.scalev * delta
	parts = parts.filter(func(p): return p.life > 0.0 and p.scale > 0.0)
	for r in rings:
		r.life -= delta
	rings = rings.filter(func(r): return r.life > 0.0)
	for b in beams:
		b.life -= delta
	beams = beams.filter(func(b): return b.life > 0.0)
	for b in bolts:
		b.life -= delta
	bolts = bolts.filter(func(b): return b.life > 0.0)
	queue_redraw()


func _draw() -> void:
	for b in beams:
		var t: float = b.life / b.max
		var w: float = b.width * (0.4 + 0.6 * t)
		var c: Color = b.color
		c.a *= t
		draw_line(b.from, b.to, Color(c.r, c.g, c.b, c.a * 0.35), w * 2.6, true)
		draw_line(b.from, b.to, c, w, true)
		draw_line(b.from, b.to, Color(1, 1, 1, c.a), w * 0.35, true)
	for b in bolts:
		var t: float = b.life / b.max
		var c: Color = b.color
		c.a = t
		draw_polyline(b.points, Color(c.r, c.g, c.b, t * 0.4), 9.0, true)
		draw_polyline(b.points, Color(1, 1, 1, t), 3.0, true)
	for r in rings:
		var t: float = 1.0 - r.life / r.max
		var rad: float = lerpf(r.r0, r.r1, ease(t, 0.4))
		var c: Color = r.color
		c.a *= 1.0 - t
		draw_arc(r.pos, rad, 0, TAU, 48, c, r.width * (1.0 - t * 0.6), true)
	for p in parts:
		var a: float = clampf(p.life / p.fade, 0.0, 1.0) if p.fade > 0.0 else 1.0
		var c: Color = p.color
		c.a *= a
		var s: float = p.scale
		if p.tex != null:
			var sz: Vector2 = p.tex.get_size() * s
			draw_set_transform(p.pos, p.rot, Vector2.ONE)
			draw_texture_rect(p.tex, Rect2(-sz / 2.0, sz), false, c)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(p.pos, 6.0 * s, c)


func spawn(tex: Texture2D, pos: Vector2, vel: Vector2, life: float, scale := 0.2, color := Color.WHITE, gravity := 900.0, rotv := 0.0, scalev := 0.0, drag := 0.4) -> void:
	parts.append({
		"tex": tex, "pos": pos, "vel": vel, "life": life, "fade": life * 0.6, "scale": scale,
		"scalev": scalev, "color": color, "gravity": gravity, "rot": randf() * TAU, "rotv": rotv, "drag": drag,
	})
	if parts.size() > 420:
		parts.pop_front()


func burst(pos: Vector2, kind: int, cell: float, amount := 7) -> void:
	## A tile pops: a puff of its colour and a couple of glints.
	var col: Color = TILE_COLORS[kind] if kind >= 0 and kind < TILE_COLORS.size() else Color.WHITE
	var pop := Art.tex("effects/particles/pop")
	if pop != null:
		spawn(pop, pos, Vector2.ZERO, 0.28, cell / 260.0, col.lightened(0.2), 0.0, 0.0, cell / 120.0)
	var glint := Art.tex("effects/particles/glint")
	for i in amount:
		var a := randf() * TAU
		var sp := randf_range(180, 520) * cell / 80.0
		spawn(glint, pos, Vector2(cos(a), sin(a)) * sp, randf_range(0.35, 0.6), randf_range(0.06, 0.13) * cell / 80.0, col.lightened(0.35), 700.0, randf_range(-6, 6))


func sparkle(pos: Vector2, cell: float, n := 4) -> void:
	var tex := Art.tex("effects/particles/cascade")
	for i in n:
		var a := randf() * TAU
		spawn(tex, pos + Vector2(cos(a), sin(a)) * cell * 0.3, Vector2(cos(a), sin(a)) * 90.0, 0.7, randf_range(0.12, 0.2) * cell / 80.0, Color.WHITE, -60.0, randf_range(-2, 2), -0.1)


func ring(pos: Vector2, r0: float, r1: float, life := 0.4, color := Color(1, 0.9, 0.6), width := 10.0) -> void:
	if reduce_flash:
		color.a *= 0.6
	rings.append({"pos": pos, "r0": r0, "r1": r1, "life": life, "max": life, "color": color, "width": width})


func beam(from: Vector2, to: Vector2, color := Color(1, 0.86, 0.45), width := 26.0, life := 0.35) -> void:
	if reduce_flash:
		color.a *= 0.6
	beams.append({"from": from, "to": to, "life": life, "max": life, "color": color, "width": width})


func bolt(from: Vector2, to: Vector2, color := Color(0.8, 0.6, 1.0), life := 0.35) -> void:
	var pts := PackedVector2Array()
	var n := 7
	for i in n + 1:
		var t := float(i) / n
		var p := from.lerp(to, t)
		if i > 0 and i < n:
			var normal := (to - from).orthogonal().normalized()
			p += normal * randf_range(-18, 18)
		pts.append(p)
	bolts.append({"points": pts, "life": life, "max": life, "color": color})


func confetti(rect: Rect2, count: int, teeth := 0, adult := false) -> void:
	## Level-complete confetti. From W2-10 a few tiny teeth are mixed in.
	var texes := [Art.tex("effects/particles/confetti_coral"), Art.tex("effects/particles/confetti_violet"), Art.tex("effects/particles/glint")]
	var tooth := Art.tex("effects/particles/adult_tooth" if adult else "effects/particles/baby_tooth")
	for i in count:
		var pos := Vector2(randf_range(rect.position.x, rect.end.x), rect.position.y - randf_range(0, 200))
		var vel := Vector2(randf_range(-160, 160), randf_range(80, 420))
		var tex: Texture2D = texes[i % texes.size()]
		var col := Color.from_hsv(randf(), 0.35, 1.0) if i % 3 == 2 else Color.WHITE
		spawn(tex, pos, vel, randf_range(2.2, 3.4), randf_range(0.1, 0.17), col, 260.0, randf_range(-5, 5), 0.0, 0.7)
	for i in teeth:
		var pos := Vector2(randf_range(rect.position.x, rect.end.x), rect.position.y - randf_range(0, 240))
		spawn(tooth, pos, Vector2(randf_range(-100, 100), randf_range(60, 300)), randf_range(2.4, 3.4), randf_range(0.07, 0.11) * (1.4 if adult else 1.0), Color.WHITE, 300.0, randf_range(-3, 3), 0.0, 0.7)
