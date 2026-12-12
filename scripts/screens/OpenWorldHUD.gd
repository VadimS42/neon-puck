## OpenWorldHUD.gd: a joke, first story match only.
##
## The first match against Mila gets the full open-world-game treatment: a
## compass strip, a minimap with question marks, a quest tracker with
## absurd objectives, XP popups on every touch and a stream of
## notifications nobody asked for. It sits over the table, ignores the mouse
## and goes away after this one match.
class_name OpenWorldHUD
extends Control

var screen  # MatchScreen
var area := Rect2()  # the table view, in the screen's coordinates

var goals := 0
var powers := 0
var hits := 0
var feathers := 0
var synced := false
var saves := 0

var _t := 0.0
var _notes: Array = []   # [text, color, life]
var _pops: Array = []    # [text, pos, life]
var _note_cool := 4.0
var _big := ""
var _big_t := 0.0
var _font: Font
var _font_b: Font

const NOTES := [
	["NEW AREA DISCOVERED: The Back Table", UI.GOLD],
	["SKILL POINT AVAILABLE", UI.CYAN],
	["Tips +1", UI.GOLD],
	["LEVEL UP!  Puck Handling 2", UI.CYAN],
	["Collectible found: Neon Feather (1/300)", UI.GOOD],
	["Side quest unlocked: The Claw Machine Conspiracy", UI.PINK],
	["Your paddle needs repair (98%)", UI.BAD],
	["Outfit unlocked: Slightly Different Hoodie", UI.CYAN],
	["Daily challenge: Win a match while hydrated", UI.GOLD],
	["Arcade reputation: Tolerated", UI.PINK],
	["Codex entry added: Air (the substance)", UI.CYAN],
	["You feel like someone is watching the minimap", UI.INK_SOFT],
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = UI.font("Rajdhani-SemiBold")
	_font_b = UI.font("Rajdhani-Bold")
	_big = "MAIN QUEST STARTED"
	_big_t = 2.6


func on_event(e: Dictionary) -> void:
	match String(e.get("kind", "")):
		"hit":
			if int(e.get("side", -1)) == 0:
				hits += 1
				_pop("+%d XP" % (5 + randi() % 20), screen.rules.sim.puck_pos)
				if randf() < 0.35:
					feathers += 1
		"goal":
			if int(e.get("scorer", -1)) == 0:
				goals += 1
				_big = "OBJECTIVE UPDATED"
				_big_t = 2.0
				_note("Main quest: Defeat the Girl (%d/%d)" % [goals, screen.rules.target], UI.GOLD)
			else:
				_note("Objective failed: Don't let her score (optional)", UI.BAD)
		"save":
			if int(e.get("side", -1)) == 0:
				saves += 1
				_pop("PERFECT PARRY +50 XP", screen.rules.sim.puck_pos)


func power_used() -> void:
	powers += 1
	_pop("+1 SPACEBAR MASTERY", screen.rules.sim.paddle(0).pos)
	if powers == 1:
		_note("Achievement: Pressed a Button", UI.GOLD)


func viewpoint() -> void:
	if not synced:
		synced = true
		_big = "VIEWPOINT SYNCHRONIZED"
		_big_t = 2.4
		_note("Map revealed: The Afterglow (Back Table)", UI.CYAN)


func _note(text: String, col: Color) -> void:
	_notes.push_front([text, col, 4.5])
	if _notes.size() > 4:
		_notes.pop_back()


func _pop(text: String, sim_pos: Vector2) -> void:
	var p: Vector2 = screen.table.sim_to_screen(sim_pos) if screen.table.has_method("sim_to_screen") else area.get_center()
	_pops.append([text, p, 1.1])


func _process(d: float) -> void:
	_t += d
	_note_cool -= d
	if _note_cool <= 0.0:
		_note_cool = randf_range(5.0, 9.0)
		var n: Array = NOTES[randi() % NOTES.size()]
		_note(String(n[0]), n[1])
	for n in _notes:
		n[2] -= d
	_notes = _notes.filter(func(n): return n[2] > 0.0)
	for p in _pops:
		p[2] -= d
		p[1].y -= 40.0 * d
	_pops = _pops.filter(func(p): return p[2] > 0.0)
	if _big_t > 0.0:
		_big_t -= d
	queue_redraw()


func _text(pos: Vector2, s: String, size: int, col: Color, bold := false, shadow := true) -> void:
	var f: Font = _font_b if bold else _font
	if f == null:
		f = ThemeDB.fallback_font
	if shadow:
		draw_string(f, pos + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.8))
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw() -> void:
	var a := area
	var sim: PuckSim = screen.rules.sim
	# --- Compass strip, top centre.
	var cw := minf(520.0, a.size.x * 0.6)
	var cx := a.position.x + a.size.x * 0.5
	var cy := a.position.y + 22.0
	draw_rect(Rect2(cx - cw * 0.5, cy - 14, cw, 28), Color(0, 0, 0, 0.45))
	var heading := fmod(sim.puck_pos.x * 0.6 + _t * 4.0, 360.0)
	var marks := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	for i in 16:
		var deg := i * 45.0 - 360.0
		var x := cx + (deg - heading + 360.0 * floorf((heading - deg + 180.0) / 360.0)) * 1.2
		if absf(x - cx) < cw * 0.5 - 10.0:
			var k := int(posmod(i, 8))
			_text(Vector2(x - 6, cy + 6), String(marks[k]), 16, Color.WHITE if k % 2 == 0 else UI.INK_SOFT, k % 2 == 0, false)
	for q in [[-0.3, UI.GOLD, "!"], [0.18, UI.CYAN, "?"], [0.36, UI.INK_SOFT, "?"], [-0.12, UI.PINK, "!"]]:
		var qx := cx + float(q[0]) * cw + sin(_t * 0.5 + float(q[0]) * 9.0) * 14.0
		_text(Vector2(qx - 4, cy - 18), String(q[2]), 18, q[1], true)
	draw_line(Vector2(cx, cy - 16), Vector2(cx, cy + 14), UI.GOLD, 2.0)

	# --- Minimap, top right of the table.
	var r := clampf(a.size.x * 0.1, 62.0, 92.0)
	var mc := Vector2(a.end.x - r - 16.0, a.position.y + r + 54.0)
	draw_circle(mc, r + 6.0, Color(0, 0, 0, 0.55))
	draw_arc(mc, r + 4.0, 0, TAU, 64, Color(UI.GOLD, 0.8), 2.0, true)
	var tw := r * 1.5
	var th := tw * PuckSim.H / PuckSim.W
	var mr := Rect2(mc - Vector2(tw, th) * 0.5, Vector2(tw, th))
	draw_rect(mr, Color(UI.CYAN, 0.12))
	draw_rect(mr, Color(UI.CYAN, 0.7), false, 1.5)
	var m := func(p: Vector2) -> Vector2:
		return mr.position + Vector2(p.x / PuckSim.W * tw, p.y / PuckSim.H * th)
	# Fog of war, until the viewpoint is synchronised.
	if not synced:
		draw_rect(Rect2(mr.position + Vector2(tw * 0.55, 0), Vector2(tw * 0.45, th)), Color(0.05, 0.05, 0.08, 0.75))
	for poi in [[Vector2(0.2, -0.32), "?"], [Vector2(-0.6, 0.5), "?"], [Vector2(0.62, 0.62), "$"], [Vector2(-0.3, -0.7), "#"]]:
		var pp: Vector2 = mc + poi[0] * r
		_text(pp - Vector2(5, -6), String(poi[1]), 15, UI.GOLD, true, false)
	draw_circle(m.call(sim.puck_pos), 3.0, Color.WHITE)
	draw_circle(m.call(sim.paddle(0).pos), 4.0, UI.CYAN)
	var hp: Vector2 = m.call(sim.paddle(1).pos)
	draw_circle(hp, 4.0, UI.PINK)
	_text(hp + Vector2(-4, -8 - 3.0 * sin(_t * 6.0)), "!", 16, UI.GOLD, true, false)
	# You: a little arrow in the middle, facing her.
	draw_colored_polygon(PackedVector2Array([mc + Vector2(8, 0), mc + Vector2(-6, -6), mc + Vector2(-3, 0), mc + Vector2(-6, 6)]), Color(1, 1, 1, 0.9))
	_text(Vector2(mc.x - r, mc.y + r + 26), "THE AFTERGLOW · SECTOR 7", 13, UI.INK_SOFT, true)

	# --- Quest tracker, top left.
	var qx0 := a.position.x + 16.0
	var qy := a.position.y + 58.0
	draw_rect(Rect2(qx0 - 8, qy - 22, 310, 222), Color(0, 0, 0, 0.35))
	_text(Vector2(qx0, qy), "> MAIN QUEST", 15, UI.GOLD, true)
	_text(Vector2(qx0, qy + 22), "Defeat the Girl", 21, Color.WHITE, true)
	var objs := [
		["Score goals", "%d/%d" % [goals, screen.rules.target], goals >= screen.rules.target],
		["Use spacebar power", "%d/67" % powers, powers >= 67],
		["Touch the puck", "%d/500" % hits, hits >= 500],
		["Collect Neon Feathers", "%d/300" % feathers, false],
		["Synchronize the viewpoint (V)", "%d/1" % int(synced), synced],
		["Perfect parries", "%d/25" % saves, saves >= 25],
		["(Optional) Pet the arcade cat", "0/1", false],
	]
	var y := qy + 46.0
	for o in objs:
		var done: bool = o[2]
		draw_rect(Rect2(qx0, y - 11, 10, 10), UI.GOLD if done else Color(1, 1, 1, 0.7), done)
		_text(Vector2(qx0 + 18, y), String(o[0]), 15, UI.INK_SOFT if done else Color.WHITE)
		_text(Vector2(qx0 + 238, y), String(o[1]), 15, UI.GOLD, true)
		y += 21.0

	# --- Notifications, right side under the minimap.
	var ny := mc.y + r + 56.0
	for n in _notes:
		var al := clampf(float(n[2]), 0.0, 1.0)
		var col: Color = n[1]
		col.a = al
		var nw := 300.0
		var nx := a.end.x - nw - 12.0
		draw_rect(Rect2(nx, ny - 18, nw, 26), Color(0, 0, 0, 0.5 * al))
		draw_rect(Rect2(nx, ny - 18, 4, 26), col)
		_text(Vector2(nx + 12, ny), String(n[0]).left(40), 14, Color(1, 1, 1, al), true)
		ny += 32.0

	# --- Floating XP.
	for p in _pops:
		var al2 := clampf(float(p[2]), 0.0, 1.0)
		_text(p[1] + Vector2(-30, 0), String(p[0]), 18, Color(UI.GOLD, al2), true)

	# --- Big centre banner.
	if _big_t > 0.0:
		var al3 := clampf(_big_t, 0.0, 1.0)
		var by := a.position.y + a.size.y * 0.3
		draw_rect(Rect2(a.position.x, by - 34, a.size.x, 50), Color(0, 0, 0, 0.45 * al3))
		var f: Font = _font_b if _font_b else ThemeDB.fallback_font
		draw_string(f, Vector2(a.position.x, by), _big, HORIZONTAL_ALIGNMENT_CENTER, a.size.x, 34, Color(UI.GOLD, al3))

	# --- Button prompts and level badge, bottom left.
	var by2 := a.end.y - 18.0
	var bx := a.position.x + 16.0
	for pr in [["F", "Interact"], ["TAB", "Map"], ["Hold E", "Flirt"], ["X", "Loot table"]]:
		var key := String(pr[0])
		var kf: Font = _font_b if _font_b else ThemeDB.fallback_font
		var kw := 12.0 + kf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(bx, by2 - 17, kw, 22), Color(1, 1, 1, 0.85))
		_text(Vector2(bx + 6, by2), key, 15, Color.BLACK, true, false)
		_text(Vector2(bx + kw + 6, by2), String(pr[1]), 15, Color.WHITE)
		var lf: Font = _font if _font else ThemeDB.fallback_font
		bx += kw + 22.0 + lf.get_string_size(String(pr[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var lv := 1 + hits / 8
	var lx := a.end.x - 150.0
	draw_circle(Vector2(lx, by2 - 6), 18.0, Color(0, 0, 0, 0.6))
	draw_arc(Vector2(lx, by2 - 6), 18.0, -PI * 0.5, -PI * 0.5 + TAU * (hits % 8) / 8.0, 32, UI.GOLD, 3.0, true)
	_text(Vector2(lx - 9, by2), str(lv), 16, Color.WHITE, true, false)
	_text(Vector2(lx + 26, by2), "PUCK 1/1", 15, Color.WHITE, true)
