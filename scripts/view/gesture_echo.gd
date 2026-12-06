extends Node2D
## Marks appear on the far side of the glass in the places the player touched.
## A tap leaves a whorl. A drag retraces the player's own crooked line.

const FADE := 0.7
var _points := PackedVector2Array()
var _times := PackedFloat32Array()
var _knocking := false
var _age := -0.24
var _next_knock := 0
var _end := 0.0


func play(points: PackedVector2Array, times: PackedFloat32Array, knocking: bool) -> void:
	_points = points.duplicate()
	_times = times.duplicate()
	_knocking = knocking
	_end = (float(_times[-1]) if not _times.is_empty() else 0.85) + FADE


func _process(delta: float) -> void:
	_age += delta
	while _knocking and _next_knock < _times.size() and _age >= _times[_next_knock]:
		Sfx.play("knock", 0.85, -10.0)
		_next_knock += 1
	if _age >= _end:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _age < 0.0 or _points.is_empty():
		return
	var viewport_size := get_viewport_rect().size
	if not _times.is_empty():
		for i in _points.size():
			var elapsed := _age - _times[i]
			if elapsed >= 0.0 and elapsed < FADE:
				_print_at(_points[i] * viewport_size, sin(PI * elapsed / FADE))
		return
	var opacity := clampf((_end - _age) / FADE, 0.0, 1.0)
	var last := mini(_points.size() - 1, floori(_age / 0.85 * _points.size()))
	var trail := PackedVector2Array()
	for i in last + 1:
		trail.append(_points[i] * viewport_size)
	if trail.size() > 1:
		draw_polyline(trail, Color(0.18, 0.09, 0.22, 0.40 * opacity), 4.0, true)
		draw_polyline(trail, Color(1.0, 0.92, 0.85, 0.65 * opacity), 1.5, true)
	_print_at(trail[-1], opacity)


func _print_at(at: Vector2, opacity: float) -> void:
	for i in 4:
		var radius := float(4 + 3 * i)
		var ridge := PackedVector2Array()
		for j in 23:
			var angle := -0.95 * PI + j * 1.75 * PI / 22.0
			var offset := Vector2(cos(angle) * radius, sin(angle) * radius * 1.35)
			ridge.append(at + offset.rotated(-0.28))
		draw_polyline(ridge, Color(0.16, 0.08, 0.20, 0.45 * opacity), 3.0, true)
		draw_polyline(ridge, Color(1.0, 0.91, 0.84, 0.78 * opacity), 1.4, true)
