## ArtAssets.gd
##
## The one place that knows where real art lives. Every lookup returns the
## texture if a file exists at that exact path, or null so the caller draws
## its placeholder. Dropping a correctly named PNG into res://art/... is the
## whole integration step. docs/ART_LIST.md lists every path and size.
class_name ArtAssets
extends RefCounted

const EXPRESSIONS := ["neutral", "happy", "shy", "surprised", "teasing", "sad", "angry"]
## Which drawn expression stands in for one that isn't drawn yet, before neutral.
const EXPRESSION_STANDINS := {
	"happy": ["teasing", "shy"], "teasing": ["happy"], "shy": ["happy"],
	"surprised": ["shy"], "sad": ["shy"], "angry": [],
}


static func _try(path: String) -> Texture2D:
	# All-ages mode looks for <name>_sfw.png first.
	if GameState.sfw and path.ends_with(".png") and not path.ends_with("_sfw.png"):
		var alt := _try(path.trim_suffix(".png") + "_sfw.png")
		if alt:
			return alt
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is Texture2D:
			return r
	return null


## Power icon: res://art/ui/powers/<kind>.png.
static func power_icon(kind: String) -> Texture2D:
	return icon("powers/" + kind)


## 3D table texture: res://art/3d/<name>.png (floor, wall, table_top,
## table_body, rail, paddle_top, puck_top). Placeholders ship in that folder;
## docs/ART_LIST_3D.md says what the artist replaces.
static func tex3d(name: String) -> Texture2D:
	return _try("res://art/3d/%s.png" % name)


## Any icon, drawn by tools/make_icons.mjs. A bare name is an interface icon
## (res://art/ui/icons/<name>.png); "powers/hex", "passives/drunk",
## "powerups/energy" and "gear/paddle_2" look in those folders.
static func icon(name: String) -> Texture2D:
	return _try("res://art/ui/%s.png" % (name if "/" in name else "icons/" + name))


## Match portrait at strip stage 0..3 (0 = fully dressed).
## res://art/heroines/<id>/stage_<n>.png, falling back to lower stages.
static func stage(id: String, n: int) -> Texture2D:
	for i in range(n, -1, -1):
		var t := _try("res://art/heroines/%s/stage_%d.png" % [id, i])
		if t:
			return t
	return null


## Her picture in a clean-goal match: 0 intact, 1 torn, 2 the last stage.
## res://art/heroines/<id>/rip_<n>.png (or .jpg, .webp). An empty slot keeps
## the picture of the stage before it; null means no slot is filled yet.
static func rip(id: String, n: int) -> Texture2D:
	for i in range(n, -1, -1):
		for ext: String in ["png", "jpg", "webp"]:
			var file := "art/heroines/%s/rip_%d.%s" % [id, i, ext]
			var t := _try("res://" + file)
			if t == null:
				t = _loose(file)
			if t:
				return t
	return null


static var _loose_cache := {}


## Computer builds also look in an `art` folder next to the game, so a picture
## can be tried without exporting again.
static func _loose(file: String) -> Texture2D:
	if not OS.has_feature("template") or not OS.has_feature("pc"):
		return null
	if not _loose_cache.has(file):
		var path := OS.get_executable_path().get_base_dir().path_join(file)
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		_loose_cache[file] = ImageTexture.create_from_image(img) if img != null else null
	return _loose_cache[file]


## Dialogue sprite. res://art/heroines/<id>/vn_<expression>.png, then the
## closest expression she has, then vn_neutral.png, then her stage_0 portrait.
static func vn(id: String, expression: String) -> Texture2D:
	for e in [expression] + EXPRESSION_STANDINS.get(expression, []) + ["neutral"]:
		var t := _try("res://art/heroines/%s/vn_%s.png" % [id, e])
		if t:
			return t
	return stage(id, 0)


## Roster card / gallery thumbnail. res://art/heroines/<id>/card.png, or null.
static func card(id: String) -> Texture2D:
	return _try("res://art/heroines/%s/card.png" % id)


## Reward scene CG. res://art/scenes/<scene_id>.png
static func scene(scene_id: String) -> Texture2D:
	return _try("res://art/scenes/%s.png" % scene_id)


## res://art/bg/<name>.png (lounge, menu, street, bar, office)
static func background(name: String) -> Texture2D:
	return _try("res://art/bg/%s.png" % name)


## Table pieces: res://art/table/table.png (960x540 playfield), puck.png,
## paddle_player.png, paddle_<heroine id>.png
static func table(name: String) -> Texture2D:
	return _try("res://art/table/%s.png" % name)


static func ui(name: String) -> Texture2D:
	return _try("res://art/ui/%s.png" % name)
