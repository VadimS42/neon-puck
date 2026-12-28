## TableFX.gd: the shaders and meshes behind Table3D's look.
##
## Everything is unshaded and lit by hand in the shader, so it costs the same
## on Low graphics (phones, no glow pass) and still reads as neon there. The
## artist's textures in art/3d/ are still what is painted on top.
class_name TableFX
extends RefCounted

const RIPPLES := 5

## The table top: the artist's texture, plus light that falls on it from the
## puck, the paddles and the rails, a fine grid that only shows where it is
## lit, and ripples that run out from hits.
const TABLE_CODE := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 col_you : source_color = vec3(0.25, 0.84, 1.0);
uniform vec3 col_her : source_color = vec3(1.0, 0.31, 0.55);
uniform vec2 half_size = vec2(1.2, 0.675);
uniform vec2 puck = vec2(0.0);
uniform vec3 puck_col = vec3(0.0);
uniform vec2 pad_you = vec2(-1.0, 0.0);
uniform vec2 pad_her = vec2(1.0, 0.0);
uniform float you_power = 1.0;
uniform float her_power = 1.0;
uniform float energy = 1.0;
uniform vec4 ripple[5];
uniform vec3 ripple_col[5];
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	vec3 base = texture(tex, UV).rgb;
	// Her crease arc is painted white: light it in her colour.
	float lum = max(base.r, max(base.g, base.b));
	base = mix(base, col_her * lum * 1.15, smoothstep(0.80, 0.84, p.x) * smoothstep(0.12, 0.3, lum));
	vec2 dp = p - puck;
	vec2 da = p - pad_you;
	vec2 db = p - pad_her;
	vec3 light = puck_col * (0.55 / (1.0 + dot(dp, dp) * 60.0));
	light += col_you * you_power * (0.42 / (1.0 + dot(da, da) * 26.0));
	light += col_her * her_power * (0.42 / (1.0 + dot(db, db) * 26.0));
	// Rails spill light onto the surface.
	vec3 rail = mix(col_you, col_her, smoothstep(-0.6, 0.6, p.x / half_size.x));
	float ez = half_size.y - abs(p.y);
	float ex = half_size.x - abs(p.x);
	light += rail * energy * (0.30 * exp(-ez * 13.0) + 0.24 * exp(-ex * 13.0));
	float wave = 0.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec4 r = ripple[i];
		if (r.w > 0.0) {
			float d = length(p - r.xy) - r.z;
			float k = r.w * exp(-d * d * 900.0);
			light += ripple_col[i] * k * 0.9;
			glow += ripple_col[i] * k * 0.22;
			wave += k;
		}
	}
	// The hidden grid.
	vec2 g = p * 14.0 + wave * 0.12;
	vec2 f = abs(fract(g - 0.5) - 0.5) / max(fwidth(g), vec2(0.0001));
	float line = 1.0 - clamp(min(f.x, f.y), 0.0, 1.0);
	float far = clamp(1.6 - length(fwidth(g)) * 2.5, 0.0, 1.0);
	ALBEDO = base * 1.25 + glow + light * (0.16 + 0.75 * line * far);
}
"""

## Rails: a dark body with a neon tube along the middle of the top face, your
## colour at your end and hers at hers. Wall hits send a pulse along it.
const RAIL_CODE := """
shader_type spatial;
render_mode unshaded;
uniform vec3 col_a : source_color = vec3(0.25, 0.84, 1.0);
uniform vec3 col_b : source_color = vec3(1.0, 0.31, 0.55);
uniform float along_x = 1.0;
uniform float half_len = 1.27;
uniform float half_wid = 0.035;
uniform float energy = 1.0;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 pulse = vec3(0.0); // where, how far it has run, strength
varying vec3 v;
varying vec3 n;
void vertex() { v = VERTEX; n = NORMAL; }
void fragment() {
	float along = mix(v.z, v.x, along_x);
	float across = mix(v.x, v.z, along_x) / half_wid;
	vec3 col = mix(col_a, col_b, smoothstep(-0.45, 0.45, along / half_len) * along_x);
	float top = step(0.5, n.y);
	float strip = texture(tex, vec2(along * 2.0, across * 0.5 + 0.5)).r;
	float halo = 0.35 * exp(-across * across * 2.0) + 0.4 * strip;
	float tube = strip * strip;
	float d = abs(abs(along - pulse.x) - pulse.y);
	float hit = pulse.z * exp(-d * d * 90.0);
	vec3 body = vec3(0.012, 0.008, 0.03) + col * 0.05;
	vec3 lit = col * (halo * 0.7 + tube * 0.9) + vec3(tube * 0.6);
	vec3 side = col * (0.10 + 0.32 * smoothstep(-0.025, 0.025, v.y));
	ALBEDO = body + mix(side, lit, top) * (energy + hit * 2.2) + col * hit * 0.35;
}
"""

## Paddles and puck: a lathe shape with a painted-on top, a rim that catches
## the light at grazing angles, a glint, and a white flash when hit.
const PIECE_CODE := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 rim_col : source_color = vec4(0.0); // alpha 0: same as tint
uniform float rim_k = 0.8;
uniform float edge = 0.0; // a glowing ring of rim_col round the outside
uniform float tex_r = 1.0;
uniform float flash = 0.0;
uniform float glow = 1.0;
varying vec3 lp;
varying vec3 wn;
void vertex() {
	lp = VERTEX;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 t = texture(tex, lp.xz / tex_r * 0.5 + 0.5).rgb;
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nn = normalize(wn);
	float up = clamp(nn.y, 0.0, 1.0);
	float shade = 0.22 + 0.55 * up + 0.23 * clamp(dot(nn, normalize(vec3(-0.5, 0.6, -0.6))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(nn, wv), 0.0, 1.0), 3.0);
	vec3 h = normalize(wv + normalize(vec3(-0.35, 0.8, -0.45)));
	float spec = pow(clamp(dot(nn, h), 0.0, 1.0), 48.0);
	vec3 c = tint.rgb * t * shade * 1.35 * glow;
	c += mix(tint.rgb, rim_col.rgb, rim_col.a) * rim * rim_k * glow + vec3(spec * 0.7 * (1.0 - edge));
	c = mix(c, rim_col.rgb * 1.6, edge * smoothstep(0.74, 0.80, length(lp.xz)));
	ALBEDO = mix(c, vec3(1.3), clamp(flash, 0.0, 0.85));
	ALPHA = tint.a;
}
"""

## The match floor: the neon tile, dimming with distance so the grid runs off
## into the dark instead of ending at an edge or a wall.
const FLOOR_CODE := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 dark : source_color;
varying vec2 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float fade = smoothstep(4.5, 17.0, length(wp));
	ALBEDO = mix(texture(tex, wp / 1.6).rgb * 1.4, dark.rgb, fade);
}
"""

const PADDLE_PROFILE := [
	Vector2(0.94, 0.0), Vector2(1.0, 0.007), Vector2(1.0, 0.024), Vector2(0.96, 0.031),
	Vector2(0.86, 0.034), Vector2(0.78, 0.029), Vector2(0.50, 0.028), Vector2(0.41, 0.034),
	Vector2(0.34, 0.048), Vector2(0.315, 0.072), Vector2(0.345, 0.092), Vector2(0.33, 0.106),
	Vector2(0.24, 0.115), Vector2(0.12, 0.119), Vector2(0.0, 0.120)]
const PUCK_PROFILE := [
	Vector2(0.93, 0.0), Vector2(1.0, 0.003), Vector2(1.0, 0.011), Vector2(0.94, 0.0145),
	Vector2(0.80, 0.0145), Vector2(0.74, 0.0125), Vector2(0.0, 0.0125)]

static var _cache := {}


static func shader(code: String) -> Shader:
	if not _cache.has(code):
		var s := Shader.new()
		s.code = code
		_cache[code] = s
	return _cache[code]


static func material(code: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(code)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


## Spins a profile (radius 0..1, height in metres) into a mesh, smooth along
## the profile and round the axis.
static func lathe(profile: Array, segments: int = 36) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	for i in n:
		var a: Vector2 = profile[maxi(i - 1, 0)]
		var b: Vector2 = profile[mini(i + 1, n - 1)]
		var tan := b - a
		var nrm := Vector2(tan.y, -tan.x).normalized()
		for s in segments + 1:
			var ang := TAU * float(s) / segments
			var dir := Vector3(cos(ang), 0, sin(ang))
			st.set_normal((dir * nrm.x + Vector3.UP * nrm.y).normalized())
			st.set_uv(Vector2(float(s) / segments, float(i) / (n - 1)))
			var p: Vector2 = profile[i]
			st.add_vertex(dir * p.x + Vector3.UP * p.y)
	var row := segments + 1
	for i in n - 1:
		for s in segments:
			var k := i * row + s
			for idx in [k, k + 1, k + row, k + 1, k + row + 1, k + row]:
				st.add_index(idx)
	return st.commit()


## A soft round glow (white in the middle, nothing at the edge).
static func glow_tex() -> Texture2D:
	if not _cache.has("glow"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_cache["glow"] = t
	return _cache["glow"]
