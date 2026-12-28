## Table3D.gd: the match table in 3D.
##
## A SubViewportContainer holding a small 3D scene built in code: neon grid
## floor running off into the dark, the table (surface, rails, goals, legs),
## both paddles and the puck. It only draws: PuckSim stays the 2D math, and
## this maps sim pixels onto the table top (1 px = S metres).
##
## Two cameras, switchable any time (V, C, Tab or the VIEW button): TOP looks
## straight down with you on the left, like the old 2D table; PLAYER stands
## behind your goal looking down the table. Mouse and touch are turned into
## table positions by casting a ray from the active camera onto the table
## top, so steering works the same in both views.
##
## Textures come from res://art/3d/ (placeholders from
## tools/make_3d_placeholders.py; docs/ART_LIST_3D.md lists what the artist
## replaces).
class_name Table3D
extends SubViewportContainer

const S := 0.0025
const TOP_Y := 0.8
const RAIL_H := 0.05
const RAIL_W := 0.07
enum View { TOP, PLAYER }

var screen  # MatchScreen
var view: int = View.PLAYER
var vp: SubViewport
var cam: Camera3D
var env: Environment
## The open-air title table needs a far camera to see the horizon.
var cam_far_outdoor := false
## Neon materials that pulse with the music: [material, base colour].
var _beat_mats: Array = []
var paddles: Array = []  # [Node3D, Node3D]
## Per main paddle: {mat, pop, flash, tilt, hop, spin} (see _animate_paddles).
var pad_fx: Array = []
var rail_mats: Array = []  # [long -z, long +z, your end, her end]
var rail_pulse: Array = []
var top_mat: ShaderMaterial
var ripples: Array = []
var pad_glows: Array = []
var _paddle_mesh: ArrayMesh
var _puck_mesh: ArrayMesh
var _drop := -1.0          # seconds since the puck reappeared after a goal
var _sunk: MeshInstance3D  # the scored puck, falling into the slot
var _sunk_t := -1.0
var _sunk_vel := Vector3.ZERO
var _squash := 0.0
var _spin := 0.0
var _spin_v := 0.0
var _kick := 0.0           # camera punch (field of view, degrees)
var _sway := Vector2.ZERO
var _cam_base := Transform3D()
var _fov_base := 47.0
var _focus := 0.0          # the winning goal: the camera leans in on it
var _focus_at := Vector2.ZERO
var _confetti: CPUParticles3D
var ribbon: MeshInstance3D
var _ribbon_mesh: ImmediateMesh
var halos: Array = []    # armed glow under each paddle
var puck: MeshInstance3D
var puck_mat: ShaderMaterial
const TRAIL_LEN := 16
var trail_pos: Array = []
var magnet_ring: MeshInstance3D
var slow_sheet: MeshInstance3D
var count_lbl: Label
## Per side: [segment -z, segment +z, goal slot], resized when Burnout
## changes the goal mouths.
var ends: Array = [[], []]
var _seg0 := 0.0
var _gw0 := 0.0
var t := 0.0
var _cam_tw: Tween
var _her_col := Color.WHITE
## Her main mallet and its light. Her colour, except the twins: Lux plays
## white and Nyx plays black (see _make_paddle for how black stays visible).
var _pad_col := Color.WHITE
var _her_brain: AIBrain
## Extra paddles (the second twin, Lily on your half): [root, halo] each.
var extra_nodes: Array = []
## Ghost Pucks: drawn exactly like the real puck.
var decoy_meshes: Array = []
## Field rings: [your Repel, her Push, her Pull].
var field_rings: Array = []
var _flick := 0.0
## Main menu attract mode: the camera circles the table slowly.
var orbit := false
var orbit_offset := 0.0
## Portrait: the table stands on end, your goal at the bottom of the view.
var portrait := false
## Wormhole: the glowing portal strips, and the copy of the puck that shows
## coming out of the far portal while it slides through.
var portal_strips: Array = []
var puck_twin: MeshInstance3D
## Later matches: a wavering beam from her paddle to what her passive holds
## (Lily's grip on the puck, Vesper draining your Heat).
var _beam_mesh: ImmediateMesh
var _beam_a := 0.0
const PORTAL_COL := Color("#7CFFCB")
## Power waves: rings flowing IN to a paddle that pulls (Magnet, Lux's Pull,
## Come Back) and OUT from one that pushes (Repel, Nyx's Push).
const WAVE_EMITTERS := 4
const WAVE_RINGS := 3
var wave_rings: Array = []
## One-shot rings (hits, goals, power shots) and spark sprays.
var bursts: Array = []
var sparks: Array = []
var _spark_i := 0
var _shake := 0.0
var puck_glow: MeshInstance3D
var embers: CPUParticles3D
## Colour of the last paddle to touch the puck (for its glow and trail).
var hit_col := Color.WHITE
var _ptex: Texture2D


func _ready() -> void:
	stretch = true
	# Low graphics: render the 3D at half resolution (a phone screen is
	# 2-3 million pixels) and skip the glow passes.
	if GameState.low_graphics():
		stretch_shrink = 2
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED if GameState.low_graphics() else Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.transparent_bg = false
	add_child(vp)
	_her_col = UI.hcolor(screen.heroine_id)
	_pad_col = UI.LUX if _twins() else _her_col
	_her_brain = screen.rules.get("brain")  # null on the title screen
	portrait = size.y > size.x * 1.05 and not orbit
	_build_world()
	_build_room()
	_build_table()
	_build_pieces()
	count_lbl = UI.label("", 120, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	count_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	count_lbl.add_theme_constant_override("outline_size", 12)
	count_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(count_lbl)
	view = GameState.camera_view
	_apply_view(false)


# ---------------------------------------------------------------- mapping

static func sim_to_world(p: Vector2, y: float = TOP_Y) -> Vector3:
	return Vector3((p.x - PuckSim.W * 0.5) * S, y, (p.y - PuckSim.H * 0.5) * S)


static func world_to_sim(v: Vector3) -> Vector2:
	return Vector2(v.x / S + PuckSim.W * 0.5, v.z / S + PuckSim.H * 0.5)


## A point inside this control (pixels) to a sim position on the table top.
## Returns `fallback` when the ray misses the table plane.
func screen_to_sim(local: Vector2, fallback: Vector2) -> Vector2:
	if cam == null:
		return fallback
	# From the resting camera, not the live one: shake, sway and punches must
	# never move your aim.
	var ndc := Vector2(local.x / size.x * 2.0 - 1.0, 1.0 - local.y / size.y * 2.0)
	var hh := tan(deg_to_rad(_fov_base) * 0.5)
	var o := _cam_base.origin
	var n := (_cam_base.basis * Vector3(ndc.x * hh * size.x / maxf(size.y, 1.0), ndc.y * hh, -1.0)).normalized()
	if absf(n.y) < 0.0001:
		return fallback
	var k := (TOP_Y - o.y) / n.y
	if k <= 0.0:
		return fallback
	return world_to_sim(o + n * k)


## Slides a table point by a finger movement in pixels, so that it moves the
## same way on screen in every view. `limits` keeps it on its half, so when
## the finger turns back the point turns back at once.
func slide_sim(from: Vector2, pixels: Vector2, limits: Rect2) -> Vector2:
	if cam == null:
		return from
	var p := from.clamp(limits.position, limits.end)
	# Perspective changes the scale along the table: go in short steps.
	var steps := clampi(ceili(pixels.length() / 16.0), 1, 32)
	for i in steps:
		var at := _rest_to_screen(p)
		p = screen_to_sim(at + pixels / steps, p).clamp(limits.position, limits.end)
	return p


## The reverse of screen_to_sim: a table point in this control's pixels, from
## the resting camera.
func _rest_to_screen(p: Vector2) -> Vector2:
	var v := _cam_base.affine_inverse() * sim_to_world(p)
	var hh := tan(deg_to_rad(_fov_base) * 0.5)
	var ndc := Vector2(v.x / (hh * size.x / maxf(size.y, 1.0)), v.y / hh) / -v.z
	return Vector2((ndc.x + 1.0) * size.x, (1.0 - ndc.y) * size.y) * 0.5


## Where a table point shows on screen, in the parent's coordinates.
func sim_to_screen(p: Vector2) -> Vector2:
	if cam == null:
		return position + size * 0.5
	return position + cam.unproject_position(sim_to_world(p))


## Keys / stick in the player view: up moves away from you, down the table.
func key_dir(v: Vector2) -> Vector2:
	if view == View.PLAYER or portrait:
		return Vector2(-v.y, v.x)
	return v


# ---------------------------------------------------------------- cameras

func toggle_view() -> void:
	view = View.TOP if view == View.PLAYER else View.PLAYER
	GameState.camera_view = view
	GameState.save()
	_apply_view(true)


func view_name() -> String:
	return "TOP VIEW" if view == View.TOP else "PLAYER VIEW"


func _view_xform() -> Array:
	# [position, look target, up, fov]
	var aspect := size.x / maxf(size.y, 1.0)
	if view == View.TOP:
		# High enough that the whole table (rails included) fits the view,
		# whatever its shape. Portrait turns it so your goal is at the bottom.
		var long_half := PuckSim.W * S * 0.5 + RAIL_W
		var short_half := PuckSim.H * S * 0.5 + RAIL_W
		var half_v := maxf(short_half, long_half / aspect) if not portrait else maxf(long_half, short_half / aspect)
		var hgt := maxf(1.6, half_v / tan(deg_to_rad(21.0)))
		var up := Vector3(0, 0, -1) if not portrait else Vector3(1, 0, 0)
		return [Vector3(0, TOP_Y + hgt, 0.0), Vector3(0, TOP_Y, 0.0), up, 42.0]
	if portrait:
		# Standing behind your goal, looking down the long table.
		return [Vector3(-1.9, TOP_Y + 1.62, 0.0), Vector3(0.3, TOP_Y - 0.12, 0.0), Vector3.UP, 64.0]
	return [Vector3(-1.98, TOP_Y + 1.08, 0.0), Vector3(0.12, TOP_Y - 0.22, 0.0), Vector3.UP, 47.0]


func _apply_view(animate: bool) -> void:
	var v := _view_xform()
	var target := Transform3D(Basis(), v[0]).looking_at(v[1], v[2])
	if _cam_tw:
		_cam_tw.kill()
	if not animate:
		_cam_base = target
		_fov_base = v[3]
		_place_camera(0.0)
		return
	_cam_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(self, "_cam_base", target, 0.45)
	_cam_tw.tween_property(self, "_fov_base", v[3], 0.45)


## The live camera: the resting view plus a slow lean after the puck, the
## shake, and the punch on big hits.
func _place_camera(d: float) -> void:
	if orbit:
		return
	var tr := _cam_base
	var sim: PuckSim = screen.rules.sim
	_kick = lerpf(_kick, 0.0, minf(1.0, d * 9.0))
	var want := Vector2.ZERO
	if view == View.PLAYER and screen.countdown <= 0.0:
		want = Vector2((sim.puck_pos.x / PuckSim.W - 0.5) * 0.05, (sim.puck_pos.y / PuckSim.H - 0.5) * 0.12)
	_sway = _sway.lerp(want, minf(1.0, d * 2.5))
	tr.origin += Vector3(_sway.x, 0.0, _sway.y)
	if screen.ending >= 0.0 and _focus_at != Vector2.ZERO:
		_focus = minf(1.0, _focus + d * 1.1)
		var e := _focus * _focus * (3.0 - 2.0 * _focus)
		var g := sim_to_world(_focus_at)
		var near := tr.looking_at(tr.origin.lerp(g, 1.0) * 0.6 + sim_to_world(Vector2(PuckSim.W, PuckSim.H) * 0.5) * 0.4, tr.basis.y)
		near.origin = tr.origin.lerp(g, 0.16)
		if view == View.PLAYER:
			tr = tr.interpolate_with(near, e)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - d * 30.0)
		var a := _shake * 0.0022
		tr.origin += tr.basis.x * sin(t * 71.0) * a + tr.basis.y * sin(t * 57.0 + 1.0) * a
	if sim.tilt_pull > 0.0 and screen.ending < 0.0:
		# Tipsy, later matches: the table tips about its long axis, and the
		# puck rolls to the low side.
		var pivot := Vector3(0, TOP_Y, 0)
		var tip := Transform3D(Basis(Vector3.RIGHT, -sim.tilt() * sim.tilt_pull * 0.0006), Vector3.ZERO)
		tr = Transform3D(Basis(), pivot) * tip * Transform3D(Basis(), -pivot) * tr
	cam.global_transform = tr
	cam.fov = _fov_base - _kick


# ---------------------------------------------------------------- building

## Flat, unshaded materials: the neon look lives in the textures and the
## colours, so what the artist paints is exactly what shows (lighting in the
## web renderer washed everything out). `boost` above 1 pushes a colour past
## white so the glow pass picks it up.
func _mat(col: Color, boost: float = 1.0, tex: Texture2D = null, _unused: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var c := col
	if boost > 1.0:
		c = Color(col.r * boost, col.g * boost, col.b * boost, col.a)
	m.albedo_color = c
	if tex:
		m.albedo_texture = tex
	return m


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else vp).add_child(mi)
	return mi


func _plane(size: Vector2, pos: Vector3, m: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = m
	mi.position = pos
	(parent if parent else vp).add_child(mi)
	return mi


func _build_world() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#07040F")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#3A2A66")
	env.ambient_light_energy = 0.6
	env.glow_enabled = not GameState.low_graphics()
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = false
	env.fog_light_color = Color("#140A26")
	env.fog_density = 0.05
	we.environment = env
	vp.add_child(we)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 160.0 if orbit else 60.0
	vp.add_child(cam)
	cam.current = true
	var key := OmniLight3D.new()
	key.position = Vector3(0, TOP_Y + 1.8, 0)
	key.light_color = Color("#E6D8FF")
	key.light_energy = 1.4
	key.omni_range = 5.0
	vp.add_child(key)
	for side in [-1, 1]:
		var l := OmniLight3D.new()
		l.position = Vector3(side * 1.6, TOP_Y + 0.7, 0)
		l.light_color = UI.CYAN if side < 0 else _her_col
		l.light_energy = 1.2
		l.omni_range = 3.0
		vp.add_child(l)


func _build_room() -> void:
	if orbit and ArtAssets.tex3d("sky_pano"):
		_build_outdoor()
		return
	# Just the grid floor, fading into the dark well before its far edge.
	var floor_m := TableFX.material(TableFX.FLOOR_CODE, {"tex": ArtAssets.tex3d("floor"), "dark": env.background_color})
	_plane(Vector2(64, 64), Vector3.ZERO, floor_m)


## The title screen's table stands out in the open: a synthwave sky all the
## way round (sun, mountains, city; tools/make_sky_panorama.py), a neon grid
## floor running to the horizon and a ring of palms. All static: one sky,
## one shaded floor, a few sprites.
func _build_outdoor() -> void:
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = ArtAssets.tex3d("sky_pano")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# The neon grid floor, fading into the horizon haze.
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 line_a : source_color = vec3(1.0, 0.31, 0.55);
uniform vec3 line_b : source_color = vec3(0.25, 0.84, 1.0);
uniform vec3 base : source_color = vec3(0.04, 0.02, 0.09);
uniform vec3 haze : source_color = vec3(0.62, 0.17, 0.45);
uniform float cell = 1.2;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 g = wpos.xz / cell;
	vec2 f = abs(fract(g - 0.5) - 0.5) / fwidth(g);
	float line = 1.0 - clamp(min(f.x, f.y), 0.0, 1.0);
	float dist = length(wpos.xz);
	vec3 lc = mix(line_a, line_b, clamp(dist / 40.0, 0.0, 1.0));
	float fade = clamp((dist - 8.0) / 70.0, 0.0, 1.0);
	vec3 c = mix(base, lc * 1.4, line * (1.0 - fade * 0.85));
	ALBEDO = mix(c, haze, fade * fade);
}
"""
	var fm := ShaderMaterial.new()
	fm.shader = sh
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240, 240)
	floor.mesh = pm
	floor.material_override = fm
	vp.add_child(floor)
	cam_far_outdoor = true
	# Palms round the table, far enough out to frame it.
	var palm := ArtAssets.tex3d("palm")
	if palm:
		var spots := [Vector2(-8.5, -6.0), Vector2(-7.0, 8.0), Vector2(8.0, -8.0), Vector2(9.5, 6.0),
			Vector2(1.0, -11.0), Vector2(-2.0, 10.5), Vector2(-12.0, 1.0), Vector2(12.5, -1.5),
			Vector2(-16.0, -12.0), Vector2(15.0, 13.0)]
		for i in spots.size():
			var sp := Sprite3D.new()
			sp.texture = palm
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.shaded = false
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.pixel_size = 0.0034 + 0.0007 * float(i % 3)
			sp.offset = Vector2(0, 512)
			sp.position = Vector3(spots[i].x, 0.0, spots[i].y)
			sp.flip_h = i % 2 == 1
			vp.add_child(sp)


func _build_table() -> void:
	var tw := PuckSim.W * S
	var td := PuckSim.H * S
	var gw := PuckSim.GOAL_W * S
	top_mat = TableFX.material(TableFX.TABLE_CODE, {
		"tex": ArtAssets.tex3d("table_top"), "col_you": UI.CYAN, "col_her": _her_col,
		"half_size": Vector2(tw, td) * 0.5})
	for i in TableFX.RIPPLES:
		ripples.append({"p": Vector2.ZERO, "age": 9.0, "k": 0.0, "col": Color.WHITE})
	_plane(Vector2(tw, td), Vector3(0, TOP_Y, 0), top_mat)
	var body_m := _mat(Color(1, 1, 1), 1.2, ArtAssets.tex3d("table_body"))
	_box(Vector3(tw + 2 * RAIL_W, 0.16, td + 2 * RAIL_W), Vector3(0, TOP_Y - 0.08 - 0.001, 0), body_m)
	var leg_m := _mat(Color("#1A1426"))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box(Vector3(0.09, TOP_Y - 0.16, 0.09), Vector3(sx * (tw * 0.5 - 0.1), (TOP_Y - 0.16) * 0.5, sz * (td * 0.5 - 0.1)), leg_m)
	# Neon base strip under the table.
	var strip_m := _mat(Color("#7A4DFF"), 2.5, null, true)
	_box(Vector3(tw - 0.1, 0.02, td - 0.1), Vector3(0, 0.06, 0), strip_m)
	_beat_mats.append([strip_m, strip_m.albedo_color])
	# Rails: long sides, and the ends split around the goal mouth.
	var rail_tex := ArtAssets.tex3d("rail")
	for sz in [-1, 1]:
		rail_mats.append(TableFX.material(TableFX.RAIL_CODE, {"tex": rail_tex, "col_a": UI.CYAN, "col_b": _her_col,
			"along_x": 1.0, "half_len": tw * 0.5 + RAIL_W, "half_wid": RAIL_W * 0.5}))
	var wormhole: bool = screen.rules.sim.portals
	for sz in [-1, 1]:
		if wormhole:
			# Wormhole: the long walls are portals, low glowing gates the
			# puck slides through (out one side, in the other).
			portal_strips.append(_box(Vector3(tw, 0.008, RAIL_W * 0.9), Vector3(0, TOP_Y - 0.002, sz * (td + RAIL_W * 0.9) * 0.5), _portal_mat()))
			for sx in [-1, 1]:
				_box(Vector3(RAIL_W, RAIL_H, RAIL_W), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y + RAIL_H * 0.5, sz * (td + RAIL_W) * 0.5), rail_mats[0 if sz < 0 else 1])
		else:
			_box(Vector3(tw + 2 * RAIL_W, RAIL_H, RAIL_W), Vector3(0, TOP_Y + RAIL_H * 0.5, sz * (td + RAIL_W) * 0.5), rail_mats[0 if sz < 0 else 1])
	var seg := (td - gw) * 0.5
	_seg0 = seg
	_gw0 = gw
	for sx in [-1, 1]:
		var col: Color = UI.CYAN if sx < 0 else _her_col
		var end_m: ShaderMaterial = TableFX.material(TableFX.RAIL_CODE, {"tex": rail_tex, "col_a": col, "col_b": col,
			"along_x": 0.0, "half_len": td * 0.5, "half_wid": RAIL_W * 0.5})
		rail_mats.append(end_m)
		var side := 0 if sx < 0 else 1
		for sz in [-1, 1]:
			if screen.rules.sim.end_portals:
				# Later matches: beside the goals it's a gate too.
				var gate := _box(Vector3(RAIL_W * 0.9, 0.008, seg), Vector3(sx * (tw + RAIL_W * 0.9) * 0.5, TOP_Y - 0.002, sz * (gw + seg) * 0.5), _portal_mat())
				portal_strips.append(gate)
				ends[side].append(gate)
			else:
				ends[side].append(_box(Vector3(RAIL_W, RAIL_H, seg), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y + RAIL_H * 0.5, sz * (gw + seg) * 0.5), end_m))
		# Goal slot: a glowing bar low in the mouth.
		ends[side].append(_box(Vector3(RAIL_W * 0.6, 0.012, gw), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y - 0.01, 0), _mat(col, 3.0, null, true)))
		if screen.rules.sim.end_portals:
			# With no rail beside it, posts mark where the goal starts.
			for sz in [-1, 1]:
				ends[side].append(_box(Vector3(RAIL_W, RAIL_H, 0.03), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y + RAIL_H * 0.5, sz * (gw + 0.03) * 0.5), _mat(col, 1.6, null, true)))
	for i in rail_mats.size():
		rail_pulse.append({"at": 0.0, "age": 9.0, "k": 0.0})


func _portal_mat() -> StandardMaterial3D:
	var pm := _mat(PORTAL_COL, 1.15, null, true)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return pm


func _disc(radius: float, height: float, m: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 40
	mi.mesh = cm
	mi.material_override = m
	parent.add_child(mi)
	return mi


## A mallet: a lathe shape (radius 1, scaled per frame to the sim radius so
## gear, power-ups and lost layers show) with the artist's texture on top, a
## pool of light under it and a ring for "armed". Returns [root, ring, body
## material, light, body].
## `light_col` lights the rim, the pool under it and the ring: a black mallet
## needs a lighter one or it vanishes on the dark table.
func _make_paddle(col: Color, gold_halo: bool, light_col := Color.TRANSPARENT) -> Array:
	if light_col == Color.TRANSPARENT:
		light_col = col
	var root := Node3D.new()
	vp.add_child(root)
	if _paddle_mesh == null:
		_paddle_mesh = TableFX.lathe(TableFX.PADDLE_PROFILE)
	var body := MeshInstance3D.new()
	body.mesh = _paddle_mesh
	var m := TableFX.material(TableFX.PIECE_CODE, {"tint": col, "rim_col": light_col, "rim_k": 0.8 if light_col == col else 2.4, "tex": _ptex, "tex_r": 1.0,
		"glow": 1.0 + 0.8 * (1.0 - clampf(light_col.get_luminance() * 1.4, 0.0, 1.0))})
	body.material_override = m
	root.add_child(body)
	var light := _glow_plane(light_col, 0.5 if light_col == col else 0.9, root)
	light.scale = Vector3(1.9, 1, 1.9)
	light.position.y = 0.002
	var halo_m := _mat(UI.GOLD if gold_halo else light_col, 2.5, null, true)
	halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_m.albedo_texture = TableFX.glow_tex()
	halo_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_m.albedo_color.a = 0.35
	var halo := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(5.0, 5.0)
	halo.mesh = qm
	halo.material_override = halo_m
	root.add_child(halo)
	halo.position.y = 0.004
	halo.visible = false
	return [root, halo, m, light, body]


## The twins: Nyx touched the puck last.
func _nyx_puck(sim: PuckSim) -> bool:
	return _twins() and sim.powered < 0 and sim.last_hitter == 1 and hit_col == UI.NYX_LIGHT


func _twins() -> bool:
	return screen.rules.get("twin") != null


## A soft additive light lying on the table, radius 1.
func _glow_plane(col: Color, a: float, parent: Node = null) -> MeshInstance3D:
	var m := _mat(Color(col, a), 1.0, TableFX.glow_tex())
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return _plane(Vector2(2, 2), Vector3.ZERO, m, parent)


func _ring(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.95
	tor.outer_radius = 1.0
	mi.mesh = tor
	var m := _mat(col, 2.5, null, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.visible = false
	vp.add_child(mi)
	return mi


func _build_pieces() -> void:
	var ptex := ArtAssets.tex3d("paddle_top")
	_ptex = ptex
	for side in 2:
		var mk := _make_paddle(UI.CYAN if side == 0 else _pad_col, side == 0)
		paddles.append(mk[0])
		halos.append(mk[1])
		pad_glows.append(mk[3])
		pad_fx.append({"mat": mk[2], "body": mk[4], "pop": 0.0, "flash": 0.0, "tilt": Vector2.ZERO, "hop": 0.0, "hop_v": 0.0, "spin": 0.0})
	var pr := PuckSim.PUCK_R * S
	_puck_mesh = TableFX.lathe(TableFX.PUCK_PROFILE)
	var holder := Node3D.new()
	vp.add_child(holder)
	puck_mat = TableFX.material(TableFX.PIECE_CODE, {"tint": Color.WHITE, "tex": ArtAssets.tex3d("puck_top"), "glow": 1.15})
	puck_mat.render_priority = 1  # over its own glow and trail
	puck = _puck_piece(puck_mat, holder)
	puck_twin = _puck_piece(puck_mat, vp)
	puck_twin.visible = false
	for i in 2:
		var dm := _puck_piece(puck_mat, vp)
		dm.visible = false
		decoy_meshes.append(dm)
	_sunk = _puck_piece(puck_mat.duplicate(), vp)
	_sunk.visible = false
	for i in WAVE_EMITTERS * WAVE_RINGS:
		wave_rings.append(_ring(Color.WHITE))
	for i in 18:
		bursts.append({"mi": _ring(Color.WHITE), "life": 0.0})
	for i in 8:
		sparks.append(_make_sparks())
	# Puck glow: soft light in the colour of whoever hit it last, and a
	# stream of embers behind it when it's fast or powered.
	puck_glow = _glow_plane(Color.WHITE, 0.4, vp)
	_ribbon_mesh = ImmediateMesh.new()
	ribbon = MeshInstance3D.new()
	ribbon.mesh = _ribbon_mesh
	var rm := _mat(Color.WHITE)
	rm.vertex_color_use_as_albedo = true
	rm.vertex_color_is_srgb = true
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ribbon.material_override = rm
	ribbon.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 2, 4))
	vp.add_child(ribbon)
	_beam_mesh = ImmediateMesh.new()
	var beam := MeshInstance3D.new()
	beam.mesh = _beam_mesh
	beam.material_override = rm
	beam.custom_aabb = ribbon.custom_aabb
	vp.add_child(beam)
	_confetti = _make_sparks()
	_confetti.amount = 90
	_confetti.lifetime = 1.6
	_confetti.spread = 65.0
	_confetti.initial_velocity_min = 0.8
	_confetti.initial_velocity_max = 2.6
	_confetti.gravity = Vector3(0, -2.2, 0)
	_confetti.damping_min = 0.6
	_confetti.damping_max = 1.4
	var cm := QuadMesh.new()
	cm.size = Vector2(0.022, 0.034)
	_confetti.mesh = cm
	var cmat := _mat(Color.WHITE)
	cmat.vertex_color_use_as_albedo = true
	cmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	cmat.billboard_keep_scale = true
	_confetti.material_override = cmat
	_confetti.angle_min = 0.0
	_confetti.angle_max = 360.0
	_confetti.angular_velocity_min = -400.0
	_confetti.angular_velocity_max = 400.0
	embers = _make_sparks()
	embers.one_shot = false
	embers.explosiveness = 0.0
	embers.amount = 40
	embers.lifetime = 0.35
	embers.spread = 180.0
	embers.direction = Vector3(0, 1, 0)
	embers.initial_velocity_min = 0.02
	embers.initial_velocity_max = 0.12
	embers.gravity = Vector3.ZERO
	embers.emitting = false
	var ring_mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.96
	tor.outer_radius = 1.0
	ring_mi.mesh = tor
	var ring_m := _mat(UI.PINK, 2.5, null, true)
	ring_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mi.material_override = ring_m
	ring_mi.visible = false
	vp.add_child(ring_mi)
	magnet_ring = ring_mi
	var sheet_m := _mat(Color(0.3, 0.85, 1.0, 0.1), 0.6, null, true)
	sheet_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slow_sheet = _plane(Vector2(PuckSim.W * S, PuckSim.H * S), Vector3(0, TOP_Y + 0.004, 0), sheet_m)
	slow_sheet.visible = false


func _puck_piece(m: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _puck_mesh
	mi.material_override = m
	var pr := PuckSim.PUCK_R * S
	mi.scale = Vector3(pr, 1.0, pr)
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- per frame

func _process(d: float) -> void:
	t += d
	# The rails and the strip under the table pulse on the beat.
	var beat := Music.beat()
	for bm in _beat_mats:
		var c: Color = bm[1]
		var k := 0.75 + 0.95 * beat
		(bm[0] as StandardMaterial3D).albedo_color = Color(c.r * k, c.g * k, c.b * k, c.a)
	var sim: PuckSim = screen.rules.sim
	_animate_paddles(sim, d)
	for side in 2:
		var p: PuckSim.Paddle = sim.paddle(side)
		var halo: MeshInstance3D = halos[side]
		halo.visible = p.armed
		if p.armed:
			var pulse := 1.0 + 0.12 * sin(t * 14.0)
			halo.scale = Vector3(pulse, 1, pulse)
	_draw_extras(sim)
	# Puck: colour shows whose power shot is flying; Phantom fades it out,
	# Out of Sight hides it completely, the hacker's Glitch flickers it.
	# Out of Sight: gone completely when she uses it; when you use it you
	# still see a faint ghost of the puck (she sees nothing).
	var vanished := sim.vanish_left > 0.0 and sim.vanish_side != 0
	var ghosted := sim.vanish_left > 0.0 and sim.vanish_side == 0
	var hidden := sim.phantom_hidden() or vanished
	var pcol := Color.WHITE
	if sim.powered == 0:
		pcol = UI.GOLD
	elif sim.powered == 1:
		pcol = _pad_col
	pcol.a = (0.06 + 0.06 * sin(t * 40.0)) if hidden else 1.0
	if vanished:
		pcol.a = 0.0
	elif ghosted:
		hidden = true
		pcol = Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.28 + 0.1 * sin(t * 12.0))
	var shown := pcol if hidden else Color(pcol, 1.0)
	# Nyx's puck turns black like her mallet, with a white ring to see it by.
	var black := not hidden and _nyx_puck(sim)
	puck_mat.set_shader_parameter("tint", UI.NYX if black else shown)
	puck_mat.set_shader_parameter("rim_col", UI.LUX if black else Color.TRANSPARENT)
	puck_mat.set_shader_parameter("edge", 1.0 if black else 0.0)
	_animate_puck(sim, d)
	puck_twin.visible = false
	if sim.portals and not vanished:
		var py := sim.shown_puck().y
		if py < PuckSim.PUCK_R:
			puck_twin.visible = true
			puck_twin.position = sim_to_world(sim.shown_puck() + Vector2(0, PuckSim.H))
		elif py > PuckSim.H - PuckSim.PUCK_R:
			puck_twin.visible = true
			puck_twin.position = sim_to_world(sim.shown_puck() - Vector2(0, PuckSim.H))
		elif sim.end_portals and absf(py - PuckSim.H * 0.5) > sim.goal_w(0 if sim.shown_puck().x < PuckSim.W * 0.5 else 1) * 0.5:
			var px := sim.shown_puck().x
			if px < PuckSim.PUCK_R or px > PuckSim.W - PuckSim.PUCK_R:
				puck_twin.visible = true
				puck_twin.position = sim_to_world(sim.shown_puck() + Vector2(PuckSim.W if px < PuckSim.W * 0.5 else -PuckSim.W, 0))
		for st: MeshInstance3D in portal_strips:
			(st.material_override as StandardMaterial3D).albedo_color.a = 0.55 + 0.2 * sin(t * 3.0 + st.position.z * 20.0 + st.position.x * 3.0)
	# Ghost Pucks look exactly like the real one (same material).
	for i in decoy_meshes.size():
		var dm: MeshInstance3D = decoy_meshes[i]
		dm.visible = i < sim.decoys.size() and not vanished
		if dm.visible:
			var dc: Dictionary = sim.decoys[i]
			dm.position = sim_to_world(dc.pos)
	_effects(sim, d)
	trail_pos.append(sim.shown_puck())
	_puck_glow(sim, pcol, hidden, d)
	if trail_pos.size() > TRAIL_LEN:
		trail_pos.pop_front()
	_draw_ribbon(sim, pcol, hidden)
	_draw_beam(sim, hidden, d)
	_light_table(sim, beat, pcol, hidden, d)
	# Magnet: a pulsing ring around your paddle.
	# Remote Control: a pulsing ring locks onto the puck in the colour of
	# whoever is steering it.
	magnet_ring.visible = sim.steer_left > 0.0 and not vanished
	if magnet_ring.visible:
		var ph := fmod(t * 2.5, 1.0)
		var rr := (PuckSim.PUCK_R + 10.0 + 40.0 * (1.0 - ph)) * S
		magnet_ring.position = sim_to_world(sim.shown_puck(), TOP_Y + 0.02)
		magnet_ring.scale = Vector3(rr, rr, rr)
		var rc: Color = UI.CYAN if sim.steer_side == 0 else _her_col
		rc.a = 0.35 + 0.6 * ph
		(magnet_ring.material_override as StandardMaterial3D).albedo_color = rc
	slow_sheet.visible = sim.slow_left > 0.0
	# Goal mouths (Burnout shrinks one and widens the other).
	var td := PuckSim.H * S
	for side in 2:
		var gw := sim.goal_w(side) * S
		var seg := (td - gw) * 0.5
		var e: Array = ends[side]
		for k in 2:
			var b: MeshInstance3D = e[k]
			b.scale.z = seg / _seg0
			b.position.z = (-1.0 if k == 0 else 1.0) * (gw + seg) * 0.5
		(e[2] as MeshInstance3D).scale.z = gw / _gw0
		for k in range(3, e.size()):
			(e[k] as MeshInstance3D).position.z = (-1.0 if k == 3 else 1.0) * (gw + 0.03) * 0.5
	# Sticky paddle: a pink halo while it's ready to catch.
	var h0: MeshInstance3D = halos[0]
	if (sim.sticky_left > 0.0 or sim.magnet_hold) and not sim.paddle(0).armed:
		h0.visible = true
		(h0.material_override as StandardMaterial3D).albedo_color = Color(UI.PINK.r * 2.0, UI.PINK.g * 2.0, UI.PINK.b * 2.0, 0.4)
	elif sim.paddle(0).armed:
		(h0.material_override as StandardMaterial3D).albedo_color = Color(UI.GOLD.r * 2.5, UI.GOLD.g * 2.5, UI.GOLD.b * 2.5, 0.35)
	# Countdown over the table.
	if screen.countdown > 0.0:
		var n := int(ceil(screen.countdown - 0.2))
		count_lbl.text = str(n) if n > 0 else "GO"
	else:
		count_lbl.text = ""


## The second twin and Lily's paddle on your half.
func _draw_extras(sim: PuckSim) -> void:
	while extra_nodes.size() < sim.extras.size():
		var e: PuckSim.Paddle = sim.extras[extra_nodes.size()]
		if e.side == 1:
			extra_nodes.append(_make_paddle(UI.NYX, false, UI.NYX_LIGHT))
		else:
			extra_nodes.append(_make_paddle(UI.hcolor("lily"), false))
	for i in sim.extras.size():
		var e2: PuckSim.Paddle = sim.extras[i]
		var root: Node3D = extra_nodes[i][0]
		root.position = sim_to_world(e2.pos)
		var r := e2.radius * S
		root.scale = Vector3(r, 1.0, r)
		var halo: MeshInstance3D = extra_nodes[i][1]
		halo.visible = sim.hex_left[e2.team] > 0.0 or e2.stun > 0.0
	# Hex (purple) and knocked (white flash) halos on the main paddles.
	for side in 2:
		var p: PuckSim.Paddle = sim.paddle(side)
		var h: MeshInstance3D = halos[side]
		var m := h.material_override as StandardMaterial3D
		if p.armed or (side == 0 and (sim.sticky_left > 0.0 or sim.magnet_hold)):
			if side == 1:
				m.albedo_color = Color(_pad_col.r * 2.5, _pad_col.g * 2.5, _pad_col.b * 2.5, 0.35)
			continue
		if p.stun > 0.0:
			h.visible = true
			m.albedo_color = Color(2.5, 2.5, 2.5, 0.5)
		elif sim.hex_left[side] > 0.0:
			h.visible = true
			m.albedo_color = Color(1.4, 0.4, 2.6, 0.45)
		elif sim.intercept_left[side] > 0.0:
			h.visible = true
			m.albedo_color = Color(2.6, 2.6, 2.6, 0.3)
		elif side == 0:
			m.albedo_color = Color(UI.GOLD.r * 2.5, UI.GOLD.g * 2.5, UI.GOLD.b * 2.5, 0.35)
		else:
			m.albedo_color = Color(_pad_col.r * 2.5, _pad_col.g * 2.5, _pad_col.b * 2.5, 0.35)


## Fields, the drunk sway and the hacker's flicker.
func _effects(sim: PuckSim, d: float) -> void:
	_waves(sim)
	_tick_bursts(d)
	_place_camera(d)
	if orbit:
		var ang := t * 0.11 + 2.6
		cam.h_offset = orbit_offset
		if cam_far_outdoor:
			# Out in the open: lower and wider, tipped up to take in the sky.
			cam.fov = 58.0
			cam.global_transform = Transform3D(Basis(), Vector3(cos(ang) * 2.9, TOP_Y + 1.1 + 0.12 * sin(t * 0.2), sin(ang) * 2.4)).looking_at(Vector3(0, TOP_Y + 0.25, 0), Vector3.UP)
		else:
			cam.fov = 44.0
			cam.global_transform = Transform3D(Basis(), Vector3(cos(ang) * 2.7, TOP_Y + 1.35 + 0.15 * sin(t * 0.2), sin(ang) * 2.2)).looking_at(Vector3(0, TOP_Y - 0.05, 0), Vector3.UP)
	var passive: String = screen.rules.passive
	if sim.drunk:
		# Tipsy: the whole view rolls and breathes.
		pivot_offset = size * 0.5
		rotation = sin(sim.time * 0.8) * 0.03
		scale = Vector2.ONE * (1.03 + 0.015 * sin(t * 1.3))
	if passive == "flicker":
		_flick -= d
		if _flick <= -0.15 and randf() < 0.035 * (1.0 + 3.0 * sim.lag_time):
			_flick = randf_range(0.05, 0.13)
		var on := _flick > 0.0
		modulate = Color(0.35, 0.5, 0.4) if on else Color.WHITE
		puck.visible = not on



func _waves(sim: PuckSim) -> void:
	# [paddle, inward?, colour, reach in px]
	var em: Array = []
	if sim.magnet_left > 0.0:
		em.append([sim.paddle(0), true, UI.PINK, 190.0])
	if sim.recall_side >= 0:
		em.append([sim.paddle(sim.recall_side), true, UI.CYAN if sim.recall_side == 0 else _pad_col, 230.0])
	if sim.her_magnet_left > 0.0 and sim.her_magnet_pad != null:
		em.append([sim.her_magnet_pad, true, _her_col.lightened(0.25), 190.0])
	for k in 2:
		if sim.repel_left[k] > 0.0 and sim.repel_pad[k] != null:
			em.append([sim.repel_pad[k], false, UI.CYAN if k == 0 else UI.NYX_LIGHT if _twins() else _her_col, PuckSim.REPEL_R])
	for e in WAVE_EMITTERS:
		for j in WAVE_RINGS:
			var ring: MeshInstance3D = wave_rings[e * WAVE_RINGS + j]
			ring.visible = e < em.size()
			if not ring.visible:
				continue
			var spec: Array = em[e]
			var pad: PuckSim.Paddle = spec[0]
			var inward: bool = spec[1]
			var col: Color = spec[2]
			var ph := fmod(t * 1.6 + float(j) / WAVE_RINGS, 1.0)
			var f := 1.0 - ph if inward else ph
			var rr: float = (pad.radius + 6.0 + (float(spec[3]) - pad.radius) * f) * S
			ring.position = sim_to_world(pad.pos, TOP_Y + 0.015)
			ring.scale = Vector3(rr, rr * 0.4, rr)
			# Brightest where the wave is going: at the paddle for a pull,
			# at the start for a push.
			var a := (0.15 + 0.7 * ph) if inward else (0.85 * (1.0 - ph))
			(ring.material_override as StandardMaterial3D).albedo_color = Color(col.r * 2.2, col.g * 2.2, col.b * 2.2, a)


## A ring that grows from r0 to r1 px and fades over `dur` seconds.
func burst(p: Vector2, col: Color, r0: float, r1: float, dur: float = 0.35) -> void:
	for b: Dictionary in bursts:
		if b.life <= 0.0:
			b.life = dur
			b.dur = dur
			b.r0 = r0
			b.r1 = r1
			b.col = col
			var mi: MeshInstance3D = b.mi
			mi.position = sim_to_world(p, TOP_Y + 0.02)
			mi.visible = true
			return


func _tick_bursts(d: float) -> void:
	for b: Dictionary in bursts:
		if b.life <= 0.0:
			continue
		b.life -= d
		var mi: MeshInstance3D = b.mi
		if b.life <= 0.0:
			mi.visible = false
			continue
		var k: float = 1.0 - b.life / b.dur
		var e := 1.0 - pow(1.0 - k, 3.0)
		var rr: float = lerpf(b.r0, b.r1, e) * S
		mi.scale = Vector3(rr, rr * 0.4, rr)
		var c: Color = b.col
		(mi.material_override as StandardMaterial3D).albedo_color = Color(c.r * 2.4, c.g * 2.4, c.b * 2.4, 0.9 * (1.0 - k))


func _make_sparks() -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.emitting = false
	cp.one_shot = true
	cp.amount = 18
	cp.lifetime = 0.45
	cp.explosiveness = 1.0
	cp.direction = Vector3(0, 1, 0)
	cp.spread = 80.0
	cp.initial_velocity_min = 0.4
	cp.initial_velocity_max = 1.2
	cp.gravity = Vector3(0, -3.0, 0)
	cp.scale_amount_min = 0.6
	cp.scale_amount_max = 1.2
	var qm := SphereMesh.new()
	qm.radius = 0.011
	qm.height = 0.022
	qm.radial_segments = 6
	qm.rings = 3
	cp.mesh = qm
	var m := _mat(Color.WHITE, 1.0, null, true)
	m.albedo_color = Color(1, 1, 1)
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cp.material_override = m
	cp.lifetime = 0.5
	cp.scale_amount_min = 0.5
	cp.scale_amount_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	cp.scale_amount_curve = curve
	vp.add_child(cp)
	return cp


## A spray of sparks at a table point.
func spark(p: Vector2, col: Color, amount: int = 18, power: float = 1.0, dir: Vector2 = Vector2.ZERO) -> void:
	var cp: CPUParticles3D = sparks[_spark_i]
	_spark_i = (_spark_i + 1) % sparks.size()
	cp.position = sim_to_world(p, TOP_Y + 0.02)
	cp.amount = amount
	cp.color = Color(col.r * 1.2, col.g * 1.2, col.b * 1.2)
	cp.initial_velocity_min = 0.35 * power
	cp.initial_velocity_max = 1.3 * power
	if dir != Vector2.ZERO:
		# A fan of sparks thrown off the hit, skimming the table.
		var dn := dir.normalized()
		cp.direction = Vector3(dn.x, 0.35, dn.y)
		cp.spread = 55.0
		cp.gravity = Vector3(0, -1.5, 0)
		cp.damping_min = 1.5
		cp.damping_max = 3.0
	else:
		cp.direction = Vector3(0, 1, 0)
		cp.spread = 80.0
		cp.gravity = Vector3(0, -3.0, 0)
		cp.damping_min = 0.0
		cp.damping_max = 0.0
	cp.restart()
	cp.emitting = true


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)



func _puck_glow(sim: PuckSim, pcol: Color, hidden: bool, d: float) -> void:
	if sim.last_hitter < 0:
		hit_col = hit_col.lerp(Color.WHITE, minf(1.0, d * 3.0))
	var col := pcol if sim.powered >= 0 else hit_col
	var sp := sim.puck_vel.length()
	var r := (PuckSim.PUCK_R * (3.4 + 0.25 * sin(t * 9.0)) + sp * 0.012) * S
	puck_glow.position = sim_to_world(sim.shown_puck(), TOP_Y + 0.003)
	puck_glow.scale = Vector3(r, 1, r)
	puck_glow.visible = not hidden and puck.visible and _drop < 0.0
	var a := (0.8 if _nyx_puck(sim) else 0.42) + (0.4 if sim.powered >= 0 else clampf(sp / 4000.0, 0.0, 0.25))
	(puck_glow.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, a)
	embers.position = sim_to_world(sim.shown_puck(), TOP_Y + 0.012)
	embers.emitting = not hidden and _drop < 0.0 and (sim.powered >= 0 or sp > 1100.0)
	embers.color = Color(col.r * 1.4, col.g * 1.4, col.b * 1.4)


# ---------------------------------------------------------------- animation

## Paddles lean into their movement, pop and flash on a hit, rear back while
## she winds up a shot, and hop when their side scores.
func _animate_paddles(sim: PuckSim, d: float) -> void:
	for side in 2:
		var p: PuckSim.Paddle = sim.paddle(side)
		var fx: Dictionary = pad_fx[side]
		var root: Node3D = paddles[side]
		root.position = sim_to_world(p.pos)
		var r: float = p.radius * S * (1.0 + 0.10 * float(fx.pop))
		root.scale = Vector3(r, 1.0, r)
		fx.pop = lerpf(fx.pop, 0.0, minf(1.0, d * 11.0))
		fx.flash = lerpf(fx.flash, 0.0, minf(1.0, d * 14.0))
		var lean := (p.vel / 2600.0).limit_length(1.0) * 0.26
		if side == 1 and _her_brain != null:
			lean.x += 0.30 * _her_brain.wind_amount
		fx.tilt = (fx.tilt as Vector2).lerp(lean, minf(1.0, d * 14.0))
		if float(fx.hop) > 0.0 or float(fx.hop_v) > 0.0:
			fx.hop_v -= d * 5.0
			fx.hop = maxf(0.0, float(fx.hop) + float(fx.hop_v) * d)
			fx.spin += d * 9.0
			if fx.hop == 0.0:
				fx.hop_v = 0.0
				fx.spin = 0.0
				fx.pop = 0.8
		var body: MeshInstance3D = fx.body
		var tl: Vector2 = fx.tilt
		# The body sits in a space squashed to the paddle's radius: undo that
		# for the tilt, so it leans as a solid.
		var solid := Basis(Vector3(0, 0, 1), -tl.x) * Basis(Vector3(1, 0, 0), tl.y) * Basis(Vector3.UP, float(fx.spin))
		var sc := Basis.from_scale(Vector3(r, 1.0, r))
		body.transform = Transform3D(sc.inverse() * solid * sc, Vector3(0, float(fx.hop) + tl.length() * r * 0.9, 0))
		(fx.mat as ShaderMaterial).set_shader_parameter("flash", fx.flash)
		var g: MeshInstance3D = pad_glows[side]
		var gs := 1.9 + 0.5 * float(fx.pop) - minf(0.8, float(fx.hop) * 6.0)
		g.scale = Vector3(gs, 1, gs)


## Called by the match screen when `side`'s paddle touches the puck.
func paddle_hit(side: int, speed: float) -> void:
	var fx: Dictionary = pad_fx[side]
	fx.pop = clampf(speed / 900.0, 0.4, 1.6)
	fx.flash = clampf(speed / 1500.0, 0.15, 0.8)
	_squash = clampf(speed / 1400.0, 0.2, 1.0)
	_spin_v = clampf(speed / 90.0, 2.0, 18.0) * (1.0 if randf() < 0.5 else -1.0)


## The puck spins, stretches along its line when fast, flattens on a hit, and
## drops onto its spot after a goal.
func _animate_puck(sim: PuckSim, d: float) -> void:
	var holder: Node3D = puck.get_parent()
	var at := sim_to_world(sim.shown_puck())
	_squash = lerpf(_squash, 0.0, minf(1.0, d * 12.0))
	_spin_v = lerpf(_spin_v, 0.0, minf(1.0, d * 0.8))
	_spin += _spin_v * d
	var pr := PuckSim.PUCK_R * S
	var hgt := 0.0
	var grow := 1.0
	if _drop >= 0.0:
		_drop += d
		var k := (_drop - 0.45) / 0.32
		if k < 0.0 or screen.get("ending") >= 0.0:
			# Not yet, or the match is over: no new puck.
			grow = 0.0
		elif k < 1.0:
			hgt = 0.35 * (1.0 - k * k)
			grow = minf(1.0, k * 3.0)
		else:
			_drop = -1.0
			_squash = 1.0
			ripple(sim.shown_puck(), Color.WHITE, 0.7)
			burst(sim.shown_puck(), Color.WHITE, 14.0, 70.0, 0.35)
	at.y += hgt
	holder.position = at
	var stretch := clampf(sim.puck_vel.length() / 1700.0, 0.0, 1.0) * 0.32 * (1.0 - _squash) - 0.22 * _squash
	var ang := -sim.puck_vel.angle()
	var b := Basis(Vector3.UP, ang) * Basis.from_scale(Vector3((1.0 + stretch) * pr * grow, maxf(0.001, grow * (1.0 - 0.3 * _squash)), (1.0 - stretch * 0.5) * pr * grow)) * Basis(Vector3.UP, _spin - ang)
	puck.transform = Transform3D(b, Vector3.ZERO)
	if _sunk_t >= 0.0:
		_sunk_t += d
		_sunk_vel.y -= 6.0 * d
		_sunk.position += _sunk_vel * d
		_sunk.rotation.z += d * 9.0 * signf(_sunk_vel.x)
		if _sunk_t > 0.5:
			_sunk_t = -1.0
			_sunk.visible = false


## A goal: the scored puck tips over the edge into the slot, the winner's
## paddle hops, the rail and the sign flare, and the new puck drops in.
func goal(scorer: int, entry_y: float, big: bool) -> void:
	var x := PuckSim.W if scorer == 0 else 0.0
	var dir := 1.0 if scorer == 0 else -1.0
	_sunk.position = sim_to_world(Vector2(x + dir * 10.0, entry_y), TOP_Y)
	_sunk.rotation = Vector3.ZERO
	_sunk_vel = Vector3(dir * 0.9, 0.35, 0.0)
	_sunk_t = 0.0
	_sunk.visible = true
	_drop = 0.0
	trail_pos.clear()
	pad_fx[scorer].hop_v = 1.0 if not big else 1.35
	pad_fx[scorer].hop = 0.001
	_pulse_rail(3 if scorer == 0 else 2, 0.0, 2.5)
	ripple(Vector2(x, entry_y), UI.CYAN if scorer == 0 else _her_col, 1.6)
	_kick = 4.0 if big else 2.5


## The winning shot: confetti, and the camera leans in on that goal.
func finish(scorer: int) -> void:
	_focus = 0.0
	_focus_at = Vector2(PuckSim.W if scorer == 0 else 0.0, PuckSim.H * 0.5)
	_drop = 0.0
	if scorer == 0:
		_confetti.position = sim_to_world(Vector2(PuckSim.W * 0.93, PuckSim.H * 0.5), TOP_Y + 0.05)
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
		gr.colors = PackedColorArray([UI.CYAN, UI.PINK, UI.GOLD, _her_col])
		gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		_confetti.color_initial_ramp = gr
		_confetti.restart()
		_confetti.emitting = true


func punch(deg: float) -> void:
	_kick = maxf(_kick, deg)


## A wave of light running out over the table from `p`.
func ripple(p: Vector2, col: Color, strength: float) -> void:
	var oldest: Dictionary = ripples[0]
	for r: Dictionary in ripples:
		if float(r.age) > float(oldest.age):
			oldest = r
	oldest.p = p
	oldest.age = 0.0
	oldest.k = strength
	oldest.col = col


## The puck hit a wall at `p`: the rail there lights up and the light runs
## out along it both ways.
func wall_hit(p: Vector2, speed: float) -> void:
	var k := clampf(speed / 1100.0, 0.25, 1.4)
	var w := sim_to_world(p)
	if p.y < PuckSim.PUCK_R + 4.0:
		_pulse_rail(0, w.x, k)
	elif p.y > PuckSim.H - PuckSim.PUCK_R - 4.0:
		_pulse_rail(1, w.x, k)
	else:
		_pulse_rail(2 if p.x < PuckSim.W * 0.5 else 3, 0.0, k)
	_squash = maxf(_squash, k * 0.6)


func _pulse_rail(i: int, at: float, k: float) -> void:
	rail_pulse[i].at = at
	rail_pulse[i].age = 0.0
	rail_pulse[i].k = k


## Feeds the table and rail shaders.
func _light_table(sim: PuckSim, beat: float, pcol: Color, hidden: bool, d: float) -> void:
	var energy := 0.85 + 0.55 * beat
	for i in rail_mats.size():
		var pl: Dictionary = rail_pulse[i]
		pl.age += d
		var m: ShaderMaterial = rail_mats[i]
		m.set_shader_parameter("energy", energy)
		m.set_shader_parameter("pulse", Vector3(pl.at, float(pl.age) * 2.6, float(pl.k) * maxf(0.0, 1.0 - float(pl.age) * 2.0)))
	var w := func(p: Vector2) -> Vector2: return (p - Vector2(PuckSim.W, PuckSim.H) * 0.5) * S
	var c := pcol if sim.powered >= 0 else hit_col
	var pk := 0.0 if hidden or _drop >= 0.0 else (1.5 if sim.powered >= 0 else 0.7)
	top_mat.set_shader_parameter("puck", w.call(sim.shown_puck()))
	top_mat.set_shader_parameter("puck_col", Vector3(c.r, c.g, c.b) * pk)
	top_mat.set_shader_parameter("pad_you", w.call(sim.paddle(0).pos))
	top_mat.set_shader_parameter("pad_her", w.call(sim.paddle(1).pos))
	top_mat.set_shader_parameter("you_power", 0.8 + 0.8 * float(pad_fx[0].flash) + 0.35 * sim.paddle(0).heat / PuckSim.HEAT_MAX)
	top_mat.set_shader_parameter("her_power", 0.8 + 0.8 * float(pad_fx[1].flash) + 0.35 * sim.paddle(1).heat / PuckSim.HEAT_MAX)
	top_mat.set_shader_parameter("energy", energy)
	var rv := PackedVector4Array()
	var rc := PackedVector3Array()
	for r: Dictionary in ripples:
		r.age += d
		var wp: Vector2 = w.call(r.p)
		rv.append(Vector4(wp.x, wp.y, float(r.age) * 1.7, float(r.k) * maxf(0.0, 1.0 - float(r.age) / 0.65)))
		var col: Color = r.col
		rc.append(Vector3(col.r, col.g, col.b))
	top_mat.set_shader_parameter("ripple", rv)
	top_mat.set_shader_parameter("ripple_col", rc)


## Her grip, made visible: Lily's on the puck, Vesper's on your Heat. Only in
## the matches where that passive has grown.
func _draw_beam(sim: PuckSim, hidden: bool, d: float) -> void:
	_beam_mesh.clear_surfaces()
	var on := false
	var to := sim.shown_puck()
	if sim.paused <= 0.0 and screen.countdown <= 0.0 and to.x > PuckSim.W * 0.5:
		if sim.clingy and sim.cling_pull > 520.0:
			on = not hidden and sim.powered != 1
		elif sim.drain and sim.drain_rate > 4.0:
			on = sim.paddle(0).heat > 0.0
	_beam_a = move_toward(_beam_a, 1.0 if on else 0.0, d * 6.0)
	if _beam_a <= 0.0:
		return
	var a := sim.paddle(1).pos
	if sim.drain:
		to = sim.paddle(0).pos
	var along := to - a
	if along.length() < 20.0:
		return
	var side := along.normalized().orthogonal()
	var grip := clampf(sim.cling_pull / 1350.0 if sim.clingy else sim.drain_rate / 10.0, 0.0, 1.0)
	for strand in 2:
		_beam_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 25:
			var k := i / 24.0
			var wave := sin(k * 9.0 + t * 7.0 + strand * PI) * 11.0 * sin(k * PI)
			var c := a + along * k + side * wave
			var wid := (2.0 + 3.0 * grip) * (0.7 + 0.3 * sin(k * 14.0 + t * 12.0))
			_beam_mesh.surface_set_color(Color(_her_col, 0.75 * _beam_a * grip))
			_beam_mesh.surface_add_vertex(sim_to_world(c + side * wid, TOP_Y + 0.006))
			_beam_mesh.surface_set_color(Color(_her_col, 0.75 * _beam_a * grip))
			_beam_mesh.surface_add_vertex(sim_to_world(c - side * wid, TOP_Y + 0.006))
		_beam_mesh.surface_end()


## The puck's trail: one ribbon that tapers to nothing.
func _draw_ribbon(sim: PuckSim, pcol: Color, hidden: bool) -> void:
	_ribbon_mesh.clear_surfaces()
	var n := trail_pos.size()
	if hidden or n < 3 or _drop >= 0.0:
		return
	# Start after the last jump (a portal, a new puck).
	var first := 0
	for i in range(1, n):
		if (trail_pos[i] as Vector2).distance_to(trail_pos[i - 1]) > 130.0:
			first = i
	if n - first < 3 or (trail_pos[n - 1] as Vector2).distance_to(trail_pos[first]) < 6.0:
		return
	var c := pcol if sim.powered >= 0 else hit_col
	var top_a := 0.85 if sim.powered >= 0 else 0.5
	var wid := PuckSim.PUCK_R * (1.05 if sim.powered >= 0 else 0.85)
	_ribbon_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := Vector2(0, 1)
	for i in range(first, n):
		var a: Vector2 = trail_pos[maxi(i - 1, first)]
		var b: Vector2 = trail_pos[mini(i + 1, n - 1)]
		if a.distance_squared_to(b) > 1.0:
			side = (b - a).normalized().orthogonal()
		var k := float(i - first) / float(n - 1 - first)
		var q: Vector2 = trail_pos[i]
		_ribbon_mesh.surface_set_color(Color(c.r, c.g, c.b, top_a * k * k))
		_ribbon_mesh.surface_add_vertex(sim_to_world(q + side * wid * k, TOP_Y + 0.0025))
		_ribbon_mesh.surface_set_color(Color(c.r, c.g, c.b, top_a * k * k))
		_ribbon_mesh.surface_add_vertex(sim_to_world(q - side * wid * k, TOP_Y + 0.0025))
	_ribbon_mesh.surface_end()
