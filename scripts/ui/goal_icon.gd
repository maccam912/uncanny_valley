class_name GoalIcon
extends Control
## The wax and rune emblems are shared by the HUD, start card and board wells.

const WAX := Color("ffbc68")
const WAX_EDGE := Color("85442b")
const RUNE := Color("bbefff")
const RUNE_EDGE := Color("63377f")

var goal: Dictionary
var world: int


func _init(p_goal: Dictionary, p_world: int, side: float) -> void:
	goal = p_goal
	world = p_world
	custom_minimum_size = Vector2.ONE * side
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := minf(size.x, size.y)
	var r := Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	match goal.type:
		"wax", "runes":
			draw_mark(self, r.grow(-side * 0.12), goal.type == "wax")
		"collect":
			draw_texture_rect(Art.tile(goal.kind, "idle", world), r, false)
		"score":
			draw_texture_rect(Art.tex("ui/controls/score"), r, false)
		"craft":
			draw_texture_rect(Art.tex("board/specials/lantern_idle"), r, false)
		"fire":
			draw_texture_rect(Art.tex("board/specials/lantern_firing"), r, false)
		"cascade":
			for i in 3:
				var at := r.position + Vector2(i * 0.2, i * 0.22) * side
				draw_texture_rect(Art.tile(Board.MOON, "idle", world), Rect2(at, Vector2.ONE * side * 0.53), false)


static func draw_mark(canvas: CanvasItem, r: Rect2, wax: bool) -> void:
	var side := r.size.x
	var style := StyleBoxFlat.new()
	style.bg_color = WAX if wax else RUNE_EDGE
	style.border_color = WAX_EDGE if wax else RUNE
	style.set_border_width_all(maxi(2, roundi(side * 0.045)))
	style.set_corner_radius_all(roundi(side * (0.22 if wax else 0.08)))
	canvas.draw_style_box(style, r)
	if wax:
		# Uneven drips down the edge still show around a tile's silhouette.
		for i in 3:
			var p := r.position + Vector2(0.16 + 0.3 * i, 0.10) * side
			canvas.draw_line(p, p + Vector2.DOWN * side * (0.17 if i == 1 else 0.09), Color("fff3bd"), side * 0.09, true)
	else:
		# A hooked rune on the face and four lights that remain visible under a tile.
		var line := PackedVector2Array()
		for uv in [Vector2(.43, .76), Vector2(.43, .28), Vector2(.69, .46), Vector2(.43, .58)]:
			line.append(r.position + uv * side)
		canvas.draw_polyline(line, RUNE, side * 0.075, true)
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var p: Vector2 = r.get_center() + corner * side * 0.34
			var d := side * 0.08
			canvas.draw_colored_polygon(PackedVector2Array([p - Vector2(0, d), p + Vector2(d, 0), p + Vector2(0, d), p - Vector2(d, 0)]), RUNE)
