## Retro.gd: synthwave scenery drawn in code, so it stays sharp at any size.
##
## The striped sunset sun, a wireframe mountain range on the horizon, palm
## silhouettes, a few stars, and the chrome text shader. UI's background grid
## and the title screen use these; nothing here needs art files.
class_name Retro
extends RefCounted

const SUN_TOP := Color("#FFE27A")
const SUN_MID := Color("#FF7A5C")
const SUN_LOW := Color("#FF2F8E")
const SUN_BOTTOM := Color("#9B3CFF")
const NIGHT := Color("#0B0618")

## Ridge heights across the range (0..1), sampled left to right.
const RIDGE := [0.0, 0.18, 0.1, 0.42, 0.3, 0.62, 0.38, 0.22, 0.5, 0.86, 0.55, 0.34, 0.2,
	0.12, 0.08, 0.1, 0.16, 0.12, 0.28, 0.6, 0.4, 0.74, 0.46, 0.3, 0.52, 0.24, 0.14, 0.0]


static func sun_color(f: float) -> Color:
	if f < 0.4:
		return SUN_TOP.lerp(SUN_MID, f / 0.4)
	if f < 0.75:
		return SUN_MID.lerp(SUN_LOW, (f - 0.4) / 0.35)
	return SUN_LOW.lerp(SUN_BOTTOM, (f - 0.75) / 0.25)


## The sun: a glow, then horizontal slices whose gaps widen toward the
## bottom and drift down slowly (t in seconds). clip_y: nothing below it.
static func draw_sun(ci: CanvasItem, c: Vector2, r: float, alpha: float = 1.0, t: float = 0.0,
		clip_y: float = INF) -> void:
	for k in 4:
		ci.draw_circle(c, r * (1.0 + 0.14 * (k + 1)), Color(SUN_LOW, 0.05 * alpha))
	var step := maxf(1.0, r / 90.0)
	var period := r * 0.13
	var drift := fmod(t * r * 0.05, period)
	var y := -r
	while y <= r:
		var py := c.y + y
		if py > clip_y:
			break
		var f := (y + r) / (2.0 * r)
		var cut := false
		if f > 0.28:
			var gap := (f - 0.28) / 0.72 * 0.7
			cut = fposmod(y - drift, period) / period < gap
		if not cut:
			var half := sqrt(maxf(r * r - y * y, 0.0))
			ci.draw_line(Vector2(c.x - half, py), Vector2(c.x + half, py), Color(sun_color(f), alpha), step + 0.6)
		y += step


## Wireframe mountains standing on the horizon line (y = base), across width w.
static func draw_mountains(ci: CanvasItem, x0: float, w: float, base: float, h: float,
		alpha: float = 1.0, line: Color = UI.PINK) -> void:
	var pts := PackedVector2Array()
	var n := RIDGE.size()
	for i in n:
		pts.append(Vector2(x0 + w * float(i) / float(n - 1), base - h * float(RIDGE[i])))
	# The ridge starts and ends on the base line, so it closes itself.
	_poly(ci, pts, Color(NIGHT, 0.92 * alpha))
	# Wireframe: drop lines from each peak, then the ridge on top.
	for i in range(1, n - 1):
		ci.draw_line(pts[i], Vector2(pts[i].x, base), Color(line, 0.18 * alpha), 1.0)
		ci.draw_line(pts[i], Vector2(lerpf(pts[i].x, pts[i + 1].x, 0.5), base), Color(line, 0.12 * alpha), 1.0)
	ci.draw_polyline(pts, Color(line, 0.85 * alpha), 2.0, true)


## A palm silhouette: base is where the trunk meets the ground, h its height,
## lean bends the trunk (+ right, - left). rim is the neon edge colour.
static func draw_palm(ci: CanvasItem, base: Vector2, h: float, lean: float, alpha: float = 1.0,
		rim: Color = UI.PINK, sway: float = 0.0) -> void:
	var col := Color(NIGHT, alpha)
	var top := base + Vector2(lean * h * 0.42 + sway * h * 0.02, -h)
	var ctrl := base + Vector2(lean * h * 0.05, -h * 0.55)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var segs := 14
	for i in segs + 1:
		var s := float(i) / segs
		var p := base.lerp(ctrl, s).lerp(ctrl.lerp(top, s), s)
		var p2 := base.lerp(ctrl, minf(s + 0.02, 1.0)).lerp(ctrl.lerp(top, minf(s + 0.02, 1.0)), minf(s + 0.02, 1.0))
		var dir := (p2 - p).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.UP
		var nrm := Vector2(-dir.y, dir.x)
		var wdt := h * lerpf(0.045, 0.022, s)
		left.append(p + nrm * wdt)
		right.append(p - nrm * wdt)
	var trunk := left.duplicate()
	right.reverse()
	trunk.append_array(right)
	_poly(ci, trunk, col)
	ci.draw_polyline(left, Color(rim, 0.55 * alpha), 1.5, true)
	# Fronds: drooping arcs fanned around the crown.
	var angles := [-168.0, -140.0, -112.0, -80.0, -52.0, -22.0, 4.0, -95.0]
	var lens := [0.5, 0.56, 0.48, 0.42, 0.5, 0.58, 0.46, 0.3]
	for k in angles.size():
		var a := deg_to_rad(float(angles[k]) + sway * 4.0)
		var L := h * float(lens[k])
		var d := Vector2(cos(a), sin(a))
		var ln := PackedVector2Array()
		var rn := PackedVector2Array()
		var spine := PackedVector2Array()
		var n := 12
		for i in n + 1:
			var s := float(i) / n
			var p := top + d * L * s + Vector2(0, L * 0.55 * s * s)
			var q := top + d * L * (s + 0.01) + Vector2(0, L * 0.55 * (s + 0.01) * (s + 0.01))
			var t := (q - p).normalized()
			var nn := Vector2(-t.y, t.x)
			var wd := sin(PI * pow(s, 0.8)) * L * 0.1
			ln.append(p + nn * wd)
			rn.append(p - nn * wd * 0.6)
			spine.append(p)
		# Both edges meet at the stem and the tip: keep those points once.
		var leaf := ln.duplicate()
		rn.reverse()
		leaf.append_array(rn.slice(1, rn.size() - 1))
		_poly(ci, leaf, col)
		ci.draw_polyline(spine, Color(rim, 0.6 * alpha), 1.2, true)
	ci.draw_circle(top, h * 0.035, col)


## Fills a polygon only if it triangulates (a squashed frond would not).
static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if Geometry2D.triangulate_polygon(pts).size() > 0:
		ci.draw_colored_polygon(pts, col)


## Small fixed stars over the top of an area, twinkling with t.
static func draw_stars(ci: CanvasItem, rect: Rect2, t: float, alpha: float = 1.0, count: int = 40) -> void:
	for i in count:
		var hx := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var hy := fposmod(sin(i * 78.233) * 12543.123, 1.0)
		var tw := 0.5 + 0.5 * sin(t * (1.0 + hx * 2.0) + i)
		var p := rect.position + Vector2(hx * rect.size.x, hy * hy * rect.size.y)
		ci.draw_circle(p, 1.0 + hx, Color(UI.INK, (0.25 + 0.5 * tw) * alpha))


## Chrome fill for a Label: sky blue on top, a bright horizon line, then
## dark into hot pink, the 80s album-cover look. skew slants the letters.
static func chrome_material(skew: float = 0.18, chrome: bool = true) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float height = 120.0;
uniform float skew = 0.18;
uniform bool chrome = true;
varying float ly;
void vertex() {
	ly = VERTEX.y / height;
	VERTEX.x += (height - VERTEX.y) * skew;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (chrome) {
		float y = clamp((ly - 0.18) / 0.66, 0.0, 1.0);
		vec3 top = mix(vec3(0.92, 0.98, 1.0), vec3(0.24, 0.5, 0.95), smoothstep(0.0, 0.5, y));
		vec3 low = mix(vec3(0.16, 0.05, 0.22), vec3(1.0, 0.42, 0.72), smoothstep(0.52, 1.0, y));
		vec3 c = y < 0.5 ? top : low;
		c += vec3(1.0) * smoothstep(0.03, 0.0, abs(y - 0.5)) * 0.9;
		COLOR = vec4(c, tex.a * COLOR.a);
	} else {
		COLOR = tex * COLOR;
	}
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("skew", skew)
	m.set_shader_parameter("chrome", chrome)
	return m


## A whole synthwave horizon in one Control: stars, sun, mountains, palms.
## Set horizon (0..1 of the height) and alpha; it animates itself.
class Scape extends Control:
	var horizon := 0.62
	var alpha := 1.0
	var sun_r := 0.0  # 0 = automatic
	var palms := true
	var sun_x := 0.5
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var hz := h * horizon
		Retro.draw_stars(self, Rect2(0, 0, w, hz * 0.8), t, alpha * 0.8)
		var r := sun_r if sun_r > 0.0 else minf(w * 0.16, hz * 0.62)
		Retro.draw_sun(self, Vector2(w * sun_x, hz - r * 0.28), r, alpha, t, hz)
		Retro.draw_mountains(self, 0.0, w * 0.42, hz, r * 0.55, alpha, UI.CYAN)
		Retro.draw_mountains(self, w * 0.58, w * 0.42, hz, r * 0.48, alpha, UI.PINK)
		draw_rect(Rect2(0, hz - 1.5, w, 3), Color(UI.PINK, 0.8 * alpha))
		if palms:
			var ph := h * 0.5
			var sw := sin(t * 0.7)
			Retro.draw_palm(self, Vector2(w * 0.07, hz + h * 0.08), ph, 0.35, alpha, UI.PINK, sw)
			Retro.draw_palm(self, Vector2(w * 0.15, hz + h * 0.03), ph * 0.7, 0.55, alpha, UI.CYAN, sw)
			Retro.draw_palm(self, Vector2(w * 0.93, hz + h * 0.08), ph * 0.9, -0.4, alpha, UI.PINK, -sw)
