extends Node2D
## A decoder fault corrupts a real row of tiles. Bad addresses and color
## calibration bars leak into the frame as more memory is lost.

const MODES := ["misprint", "checker", "echo", "lowres", "shadow", "seam", "reverse"]
const INK := Color("27172e")
const PAPER := Color("ffedbf")
const RED := Color("f76379")
const BLUE := Color("63daca")

var plate := ShaderMaterial.new()
var chapter := 1
var serial := 0
var mark := ""
var bounds := Vector2.ZERO
var location := Vector2.ZERO
var reveal := 0.0
var _tiles: Array = []
var _fade: Tween


func _init() -> void:
	plate.shader = preload("res://scripts/shaders/tile_fault.gdshader")


func strike(effect: String, text: String, world: int, extent: Vector2, at: Vector2, tiles: Array) -> void:
	if _fade:
		_fade.kill()
	_release_tiles()
	chapter = world
	serial += 1
	mark = text
	bounds = extent
	location = at
	_tiles = tiles
	plate.set_shader_parameter("fault", MODES.find(effect))
	plate.set_shader_parameter("lost_bits", clampf(0.2 * (world - 2), 0.0, 0.8))
	plate.set_shader_parameter("eye_copy", 1.0 if mark == "COPY EYE" else 0.0)
	plate.set_shader_parameter("copy_tile", Art.tile(Board.EYE, "idle", world))
	for tile: TileView in _tiles:
		tile.material = plate
	_show_ink(1.0)
	_fade = create_tween()
	_fade.tween_interval(2.30 if serial == 1 else 1.0 + 0.12 * chapter)
	_fade.tween_method(_show_ink, 1.0, 0.0, 0.55)
	_fade.tween_callback(_release_tiles)


func restore() -> void:
	if _fade:
		_fade.kill()
	_show_ink(0.0)
	_release_tiles()


func _release_tiles() -> void:
	for tile in _tiles:
		if is_instance_valid(tile) and tile.material == plate:
			tile.material = null
	_tiles.clear()


func _show_ink(amount: float) -> void:
	reveal = amount
	plate.set_shader_parameter("ink", amount * (0.65 if Save.setting("reduce_flash") else 0.94))
	queue_redraw()


func _draw() -> void:
	if serial == 0:
		return
	var font := Art.get_font("body_bold")
	var stamp := mark.to_upper()
	var fs := 21
	var width := minf(bounds.x - 34.0, font.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 52)
	# Keep the status register on the rail, clear of playable cells.
	var readout := Rect2(14, -29, width, 30)
	var opacity := maxf(reveal, 0.88)
	draw_rect(readout, Color(INK, opacity))
	draw_rect(Rect2(readout.position + Vector2(4, 4), Vector2(5, 22)), Color(RED, opacity))
	draw_string(font, readout.position + Vector2(18, 22), stamp, HORIZONTAL_ALIGNMENT_LEFT, width - 23.0, fs, Color(PAPER, opacity))
	for i in chapter:
		# The bad address count grows at each stage.
		var y := 54.0 + fmod(127.0 * i + 33.0 * chapter, maxf(1.0, bounds.y - 90.0))
		var side := -11.0 if i % 2 == 0 else bounds.x - 2.0
		var edge_alpha := maxf(reveal, 0.75 if chapter >= 3 else 0.0)
		draw_rect(Rect2(side - 3, y, 16, 42), Color(INK, edge_alpha))
		for bit in 7:
			var bit_color := BLUE if ((i + 3) * (bit + 1)) % 5 < 2 else PAPER
			draw_rect(Rect2(side, y + bit * 5 + 3, 10, 2), Color(bit_color, edge_alpha))
	if reveal > 0.0:
		var tag_x := clampf(location.x - width * 0.5, 0.0, bounds.x - width)
		var tag := Rect2(tag_x, location.y - 23, width, 27)
		draw_rect(tag, Color(INK, reveal * 0.86))
		draw_string(font, tag.position + Vector2(11, 20), stamp, HORIZONTAL_ALIGNMENT_LEFT, width - 14.0, 20, Color(BLUE, reveal))
		var right := bounds.x if chapter >= 4 else bounds.x * 0.56
		draw_line(Vector2(-8, location.y + 4), Vector2(right, location.y + 4), Color(INK, 0.58 * reveal), 4.0)
		draw_line(Vector2(-8, location.y), Vector2(right, location.y), Color(BLUE, 0.82 * reveal), 3.0)
		draw_line(Vector2(right * 0.32, location.y + 2), Vector2(right + 7, location.y + 2), Color(RED, 0.78 * reveal), 2.0)
