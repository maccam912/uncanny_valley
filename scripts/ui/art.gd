class_name Art
extends RefCounted
## Texture lookup with a cache. Every path the game draws lives here so a
## missing or renamed file shows up in one place.

const KIND_DIRS := ["candle", "moon", "skull", "eye", "bat", "potion"]
# Later chapters lose data from the same game artwork.
const NIBS_DIRS := ["", "world_01_sticker", "world_02_plush"]
const ATLAS := ["meadow", "marsh", "fair", "hollow", "marsh", "meadow"]
const MAPS := ["w01_sleepy_valley", "w02_lantern_marsh", "w03_vinyl_fair", "w04_watcher_terraces", "w02_lantern_marsh"]
const DECODE_PATH := "res://scripts/shaders/sprite_decode.gdshader"
static var _decode_materials := {}

static func decode_material(world: int) -> ShaderMaterial:
	if world <= 1:
		return null
	if not _decode_materials.has(world):
		var mat := ShaderMaterial.new()
		mat.shader = load(DECODE_PATH)
		mat.set_shader_parameter("damage", [0.0, 0.0, 0.18, 0.31, 0.49, 0.74, 1.0][clampi(world, 1, 6)])
		_decode_materials[world] = mat
	return _decode_materials[world]


static var _cache := {}


static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var full := path if path.begins_with("res://") else "res://assets/" + path + ".png"
	var t: Texture2D = null
	if ResourceLoader.exists(full):
		t = load(full)
	_cache[path] = t
	return t


static func tile_path(kind: int, state: String, world: int) -> String:
	if world >= 5 and state in ["idle", "selected", "hint_glow", "pop"]:
		return "res://assets/board/tiles/%s/cache.webp" % KIND_DIRS[kind]
	return "board/tiles/%s/%s" % [KIND_DIRS[kind], state]


static func tile(kind: int, state := "idle", world := 1) -> Texture2D:
	if kind < 0 or kind >= KIND_DIRS.size():
		return null
	var t := tex(tile_path(kind, state, world))
	return t if t != null else tex(tile_path(kind, "idle", world))


static func real_tile(kind: int) -> Texture2D:
	return tile(kind, "selected")


static func nibs(world: int, pose := "idle") -> Texture2D:
	if world >= 3:
		return tex("res://assets/characters/nibs/decoder/page_%d.webp" % clampi(world, 3, 6))
	world = clampi(world, 1, 2)
	var t := tex("characters/nibs/%s/%s" % [NIBS_DIRS[world], pose])
	if t == null:
		t = tex("characters/nibs/%s/idle" % NIBS_DIRS[world])
	if t == null:
		t = tex("characters/nibs/world_01_sticker/" + pose)
	if t == null:
		t = tex("characters/nibs/world_01_sticker/idle")
	return t


static func world_frame(world: int) -> Texture2D:
	return tex("board/worlds/world_%02d/frame" % clampi(world, 1, 3))


static func world_rug(world: int) -> Texture2D:
	return tex("board/worlds/world_%02d/rug" % clampi(world, 1, 3))


static func world_map(world: int) -> Texture2D:
	return tex("res://assets/environments/atlas/%s.webp" % ATLAS[clampi(world, 1, 6) - 1])


static func playfield(world: int) -> Texture2D:
	if world >= 6:
		return tex("res://assets/environments/playfields/w06_buffer.webp")
	if world == 5:
		return tex("res://assets/environments/playfields/w05_cache.webp")
	return tex("environments/playfields/" + MAPS[clampi(world, 1, 5) - 1])


static func heart(_world: int, _beat := false) -> Texture2D:
	return tex("ui/lives/01_candy")


static var _fonts := {}


static func get_font(kind := "body_bold") -> Font:
	if not _fonts.has(kind):
		var path := "res://assets/fonts/%s.ttf" % kind
		_fonts[kind] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[kind]


# Stage only small textures the coming board can actually call for. The caller
# yields between batches so loading the card itself doesn't hitch.
static func board_cues(world: int, _hand: bool) -> Array[String]:
	var paths: Array[String] = []
	for kind in KIND_DIRS.size():
		var states := ["idle"] if world >= 5 else ["selected", "hint_glow", "pop"]
		if kind == Board.EYE:
			states.append_array(["blink", "half_blink", "tracking_base", "tracking_iris"])
		if kind == Board.CANDLE and world >= 2:
			states.append("stuck_seal")
		for state in states:
			paths.append(tile_path(kind, state, world))
	for part in ["pop", "cascade", "glint", "confetti_coral", "confetti_violet", "comet"]:
		paths.append("effects/particles/" + part)
	for part in ["lantern_idle", "lantern_firing", "crystal_ball_idle", "crystal_ball_firing", "wisp", "cauldron"]:
		paths.append("board/specials/" + part)
	if world == 1:
		paths.append("characters/nibs/world_01_sticker/celebrate")
	return paths


static func glyph_path(ch: String) -> String:
	return "ui/cipher/" + ("period" if ch == "." else ch.to_lower())
