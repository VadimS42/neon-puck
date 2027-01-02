## HeroinePortrait.gd
##
## Shows a heroine's art if it exists (ArtAssets), otherwise a flat
## placeholder figure whose clothing blocks disappear stage by stage, so the
## strip progression reads during play long before real art is in.
class_name HeroinePortrait
extends Control

var heroine_id := ""
var stage := 0
var expression := "neutral"
## Clean-goal matches: which rip_<n> picture to show, or -1 for none.
var rip := -1
## "stage" for the match portrait, "vn" for dialogue sprites, "card" for
## roster cards (card.png, filling the frame).
var mode := "stage"
var flash := 0.0
var _tex_rect: TextureRect
## Roster cards of girls you haven't unlocked: only her outline shows.
var silhouette := false

const SILHOUETTE := Color("#05020C")
## Fills the picture with one dark colour and lights its edge in hers.
const SILHOUETTE_CODE := """
shader_type canvas_item;
uniform vec4 fill : source_color;
uniform vec4 rim : source_color;
void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 px = vec2(dFdx(UV.x), dFdy(UV.y)) * 2.5;
	float inner = a;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.7853982;
		inner = min(inner, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * px).a);
	}
	COLOR = vec4(mix(rim.rgb, fill.rgb, inner), a);
}
"""
## Moves the picture inside its frame instead of moving the control: Godot
## snaps controls to whole pixels, which turned her breathing into 1 px hops.
## Her head and shoulders move, her waist stays put, and nothing goes up past
## where it was drawn, because her hair already touches the top of the frame.
const MOTION_CODE := """
shader_type canvas_item;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0); // the part of the texture shown
uniform float drop = 0.0;  // how far her head is below its drawn place
uniform float widen = 0.0; // shoulders and chest filling out
uniform float lean = 0.0;  // sideways, most at the head
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 p = (UV - region.xy) / region.zw;
	float h = 1.0 - p.y;
	float dy = drop * smoothstep(0.0, 0.6, h);
	float dx = lean * h * h;
	dx += (p.x - 0.5) * widen * smoothstep(0.1, 0.35, h) * (1.0 - smoothstep(0.4, 0.6, h));
	vec2 uv = UV - vec2(dx, dy) * region.zw;
	vec4 c = texture(TEXTURE, uv);
	c.a *= step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y);
	COLOR = c * tint;
}
"""
const BREATH_SECONDS := 3.8
const REACT_SECONDS := 0.9
## The match portrait breathes and reacts to goals.
var _motion: ShaderMaterial
var _t := 0.0
var _react := ""
var _react_t := 0.0
var _face_t := 0.0


func _init(id: String = "", st: int = 0, m: String = "stage") -> void:
	heroine_id = id
	stage = st
	mode = m
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_tex_rect = TextureRect.new()
	_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if silhouette:
		var sh := Shader.new()
		sh.code = SILHOUETTE_CODE
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("fill", SILHOUETTE)
		sm.set_shader_parameter("rim", UI.hcolor(heroine_id))
		_tex_rect.material = sm
	elif mode == "stage":
		var ms := Shader.new()
		ms.code = MOTION_CODE
		_motion = ShaderMaterial.new()
		_motion.shader = ms
		_tex_rect.material = _motion
	add_child(_tex_rect)
	resized.connect(refresh)
	refresh()


func set_stage(n: int) -> void:
	stage = n
	refresh()


func set_rip(n: int) -> void:
	rip = n
	refresh()


func set_expression(e: String) -> void:
	expression = e if e != "" else "neutral"
	refresh()


func refresh() -> void:
	if _tex_rect == null:
		return
	var tex: Texture2D
	if mode == "vn":
		tex = ArtAssets.vn(heroine_id, expression)
	else:
		tex = ArtAssets.card(heroine_id) if mode == "card" else ArtAssets.stage(heroine_id, stage)
		if rip >= 0:
			var ripped := ArtAssets.rip(heroine_id, rip)
			if ripped != null:
				tex = ripped
		if tex == null:
			# No card or match art of her yet: use her dialogue art, framed.
			tex = _framed(ArtAssets.vn(heroine_id, expression))
		elif mode == "card":
			_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tex_rect.texture = tex
	if _motion != null and tex != null:
		var part := Rect2(0, 0, 1, 1)
		if tex is AtlasTexture:
			var full: Vector2 = tex.atlas.get_size()
			part = Rect2(tex.region.position / full, tex.region.size / full)
		_motion.set_shader_parameter("region", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	queue_redraw()


## The top of a full-height picture, cut to this frame's shape, so she fills
## the frame head first.
func _framed(tex: Texture2D) -> Texture2D:
	if tex == null or size.x < 1.0 or size.y < 1.0:
		return tex
	var a := AtlasTexture.new()
	a.atlas = tex
	var full := tex.get_size()
	# Wide pictures (the twins) lose a little at both sides instead.
	var w := minf(full.x, full.y * size.x / size.y)
	a.region = Rect2((full.x - w) * 0.5, 0, w, w * size.y / size.x)
	return a


## "cheer" (she scored) or "sulk" (you did).
func react(kind: String) -> void:
	_react = kind
	_react_t = REACT_SECONDS
	# Her face follows where the art has a second expression.
	_face_t = 2.5
	set_expression("teasing" if kind == "cheer" else "surprised")


## A slow breath with a little sway, a nod when she scores, a shake of the
## head when you do. Reactions fade in and out, so they never start with a jump.
func _animate(delta: float) -> void:
	_t += delta
	_react_t = maxf(0.0, _react_t - delta)
	var breath := 0.5 + 0.5 * sin(_t * TAU / BREATH_SECONDS)
	var drop := 0.011 * (1.0 - breath)
	var lean := 0.007 * sin(_t * TAU / (BREATH_SECONDS * 2.3))
	if _react_t > 0.0:
		var k := 1.0 - _react_t / REACT_SECONDS
		var fade := sin(k * PI) * sin(k * PI)
		if _react == "cheer":
			drop += 0.022 * fade * (0.5 - 0.5 * cos(k * TAU * 2.0))
		else:
			drop += 0.012 * fade
			lean += 0.02 * fade * sin(k * TAU * 2.0)
	_motion.set_shader_parameter("drop", drop)
	_motion.set_shader_parameter("widen", 0.016 * breath)
	_motion.set_shader_parameter("lean", lean)


func _process(delta: float) -> void:
	if _motion != null and _tex_rect.texture != null:
		_animate(delta)
		if _face_t > 0.0:
			_face_t -= delta
			if _face_t <= 0.0:
				set_expression("neutral")
	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if _tex_rect and _tex_rect.texture:
		if mode != "vn":
			# Behind real card art: a little sunset in her colour.
			draw_rect(Rect2(Vector2.ZERO, size), Retro.NIGHT)
			var hz := h * 0.78
			Retro.draw_sun(self, Vector2(w * 0.5, hz - h * 0.12), h * 0.42, 0.85, 0.0, hz)
			draw_rect(Rect2(0, hz, w, h - hz), Color("#12082A"))
			for i in range(-6, 7):
				draw_line(Vector2(w * 0.5 + i * 14.0, hz), Vector2(w * 0.5 + i * w * 0.16, h), Color(UI.hcolor(heroine_id), 0.5), 1.0)
			for j in 4:
				var f := float(j + 1) / 4.0
				draw_line(Vector2(0, hz + (h - hz) * f * f), Vector2(w, hz + (h - hz) * f * f), Color(UI.hcolor(heroine_id), 0.4), 1.0)
			draw_rect(Rect2(0, hz - 1, w, 2), Color(UI.hcolor(heroine_id), 0.9))
		if flash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.5))
		return
	var col := UI.hcolor(heroine_id)
	draw_rect(Rect2(Vector2.ZERO, size), col.darkened(0.82))
	# Soft spotlight.
	draw_circle(Vector2(w * 0.5, h * 0.42), minf(w, h) * 0.46, Color(col, 0.45 if silhouette else 0.10))
	var skin := SILHOUETTE if silhouette else Color("#F2C7A8")
	var cx := w * 0.5
	var head_r := minf(w * 0.12, h * 0.085)
	var head := Vector2(cx, h * 0.17)
	var hair := SILHOUETTE if silhouette else col.darkened(0.35)
	# Hair behind the head.
	draw_circle(head + Vector2(0, head_r * 0.25), head_r * 1.35, hair)
	draw_rect(Rect2(cx - head_r * 1.35, head.y, head_r * 2.7, head_r * 2.2), hair)
	# Neck, body, arms, legs.
	draw_rect(Rect2(cx - head_r * 0.35, head.y + head_r * 0.8, head_r * 0.7, head_r * 0.9), skin)
	var torso := Rect2(cx - w * 0.17, h * 0.27, w * 0.34, h * 0.30)
	draw_rect(torso, skin)
	draw_rect(Rect2(torso.position.x - w * 0.07, torso.position.y + 4, w * 0.065, h * 0.34), skin)
	draw_rect(Rect2(torso.end.x + w * 0.005, torso.position.y + 4, w * 0.065, h * 0.34), skin)
	var hips := Rect2(cx - w * 0.18, h * 0.55, w * 0.36, h * 0.10)
	draw_rect(hips, skin)
	draw_rect(Rect2(cx - w * 0.16, h * 0.64, w * 0.14, h * 0.36), skin)
	draw_rect(Rect2(cx + w * 0.02, h * 0.64, w * 0.14, h * 0.36), skin)
	draw_circle(head, head_r, skin)
	if silhouette:
		return
	# Base underwear (always on in placeholders).
	var under := Color("#2A2233")
	if GameState.sfw:
		# All-ages placeholder: a tank top and shorts stay on.
		draw_rect(Rect2(torso.position.x + 2, torso.position.y + 4, torso.size.x - 4, torso.size.y - 4), under)
		draw_rect(Rect2(hips.position.x + 2, hips.position.y, hips.size.x - 4, h * 0.14), under)
	else:
		draw_rect(Rect2(torso.position.x + 6, torso.position.y + h * 0.05, torso.size.x - 12, h * 0.07), under)
		draw_rect(Rect2(hips.position.x + 8, hips.position.y + 2, hips.size.x - 16, hips.size.y * 0.8), under)
	# Layers, outermost first: 0 = jacket, 1 = top, 2 = bottoms.
	if stage < 3:
		draw_rect(Rect2(hips.position.x - 4, hips.position.y - 4, hips.size.x + 8, h * 0.22), col.lerp(Color.BLACK, 0.25))
	if stage < 2:
		draw_rect(Rect2(torso.position.x - 2, torso.position.y, torso.size.x + 4, torso.size.y + 6), col.lightened(0.25))
	if stage < 1:
		draw_rect(Rect2(torso.position.x - w * 0.08, torso.position.y - 4, w * 0.1, h * 0.36), col)
		draw_rect(Rect2(torso.end.x - w * 0.02, torso.position.y - 4, w * 0.1, h * 0.36), col)
		draw_rect(Rect2(torso.position.x - w * 0.02, torso.position.y - 4, w * 0.08, torso.size.y + 10), col)
		draw_rect(Rect2(torso.end.x - w * 0.06, torso.position.y - 4, w * 0.08, torso.size.y + 10), col)
	# Face hint: the expression as text.
	var font := ThemeDB.fallback_font
	var face := {"neutral": "-  -", "happy": "^  ^", "shy": "> <", "surprised": "o  o", "teasing": "-  ^", "sad": "T  T", "angry": "\\  /"}
	draw_string(font, head + Vector2(-head_r * 0.7, 4), String(face.get(expression, "-  -")), HORIZONTAL_ALIGNMENT_CENTER, head_r * 1.4, int(maxf(10.0, head_r * 0.55)), Color("#3A2141"))
	var tag := "PLACEHOLDER  ·  %s  ·  stage %d/3" % [UI.first_name(heroine_id), stage] if mode == "stage" else "PLACEHOLDER  ·  %s  ·  %s" % [UI.first_name(heroine_id), expression]
	draw_string(font, Vector2(8, h - 10), tag, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 13, Color(1, 1, 1, 0.55))
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.6))
