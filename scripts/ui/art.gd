class_name Art
extends RefCounted
## Texture lookup with a cache. Every path the game draws lives here so a
## missing or renamed file shows up in one place.

const KIND_DIRS := ["candle", "moon", "skull", "eye", "bat", "potion"]
# Each kind loses its sticker disguise at its own pace, in KIND_DIRS order.
const WARPED_FROM := [3, 2, 4, 4, 3, 4]
const FLESH_FROM := [5, 6, 5, 6, 6, 5]
const NIBS_DIRS := ["", "world_01_sticker", "world_02_plush", "world_03_vinyl", "world_04_skin", "world_05_seams", "world_06_mask"]
const ATLAS := ["meadow", "marsh", "fair", "hollow", "stitchwood", "under"]
const MAPS := ["w01_sleepy_valley", "w02_lantern_marsh", "w03_vinyl_fair", "w04_watcher_terraces", "w05_torn_valley", "w06_under_the_board"]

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
	var skin := ""
	if world >= FLESH_FROM[kind]:
		skin = "flesh"
	elif world >= WARPED_FROM[kind]:
		skin = "warped"
	if skin != "":
		state = skin if state in ["idle", "selected", "hint_glow", "pop"] else skin + "_" + state
	return "board/tiles/%s/%s" % [KIND_DIRS[kind], state]


static func tile(kind: int, state := "idle", world := 1) -> Texture2D:
	if kind < 0 or kind >= KIND_DIRS.size():
		return null
	var t := tex(tile_path(kind, state, world))
	return t if t != null else tex(tile_path(kind, "idle", world))


static func real_tile(kind: int) -> Texture2D:
	return tex("board/ninth_column/%s" % KIND_DIRS[kind]) if kind >= 0 and kind < 6 else null


static func nibs(world: int, pose := "idle") -> Texture2D:
	world = clampi(world, 1, 6)
	var t := tex("characters/nibs/%s/%s" % [NIBS_DIRS[world], pose])
	if t == null:
		t = tex("characters/nibs/%s/idle" % NIBS_DIRS[world])
	if t == null:
		t = tex("characters/nibs/world_01_sticker/" + pose)
	if t == null:
		t = tex("characters/nibs/world_01_sticker/idle")
	return t


static func world_frame(world: int) -> Texture2D:
	return tex("board/worlds/world_%02d/frame" % clampi(world, 1, 6))


static func ending_mascot(ending: String) -> Texture2D:
	var name: String = {"out": "replacement_mascot", "never": "nibs_sealed_gold_lock"}.get(ending, "nibs_sealed")
	return tex("characters/finale/" + name)


static func world_rug(world: int) -> Texture2D:
	return tex("board/worlds/world_%02d/rug" % clampi(world, 1, 6))


static func world_map(world: int) -> Texture2D:
	return tex("res://assets/environments/atlas/%s.webp" % ATLAS[clampi(world, 1, 6) - 1])


static func playfield(world: int) -> Texture2D:
	return tex("environments/playfields/" + MAPS[clampi(world, 1, 6) - 1])


static func heart(world: int, beat := false) -> Texture2D:
	var names := ["01_candy", "01_candy", "02_veined", "03_artery", "04_organic", "05_anatomical", "05_anatomical"]
	if beat and world >= 5:
		return tex("ui/lives/05_anatomical_beat")
	return tex("ui/lives/" + names[clampi(world, 1, 6)])


static var _fonts := {}


static func get_font(kind := "body_bold") -> Font:
	if not _fonts.has(kind):
		var path := "res://assets/fonts/%s.ttf" % kind
		_fonts[kind] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[kind]


# Stage only small textures the coming board can actually call for. The caller
# yields between batches so loading the card itself doesn't hitch.
static func board_cues(world: int, hand: bool) -> Array[String]:
	var paths: Array[String] = []
	for kind in KIND_DIRS.size():
		var states := ["idle"] if world >= WARPED_FROM[kind] else ["selected", "hint_glow", "pop"]
		if kind == Board.EYE:
			states.append_array(["blink", "half_blink", "tracking_base", "tracking_iris"])
		if kind == Board.CANDLE and world >= 2:
			states.append("stuck_seal")
		for state in states:
			paths.append(tile_path(kind, state, world))
	for part in ["pop", "cascade", "glint", "confetti_coral", "confetti_violet", "comet"]:
		paths.append("effects/particles/" + part)
	if world >= 2:
		paths.append("effects/particles/" + ("baby_tooth" if world < 4 else "adult_tooth"))
	for part in ["lantern_idle", "lantern_firing", "crystal_ball_idle", "crystal_ball_firing", "wisp", "cauldron"]:
		paths.append("board/specials/" + part)
	if hand:
		for frame in ["01_open", "02_reach", "03_curl", "04_claw", "05_closed"]:
			paths.append("board/specials/hand_grab/" + frame)
	if world == 3:
		paths.append("screens/splash_missing_eye")
	if world == 1:
		paths.append("characters/nibs/world_01_sticker/celebrate")
	return paths


static func glyph_path(ch: String) -> String:
	return "ui/cipher/" + ("period" if ch == "." else ch.to_lower())
