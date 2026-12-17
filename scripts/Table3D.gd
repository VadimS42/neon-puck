## Table3D.gd: the match table in 3D.
##
## A SubViewportContainer holding a small 3D scene built in code: lounge
## floor, back walls and neon sign, the table (surface, rails, goals, legs),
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
var halos: Array = []    # armed glow under each paddle
var puck: MeshInstance3D
var puck_mat: StandardMaterial3D
var trail: Array = []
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
var _base_pos := Vector2.INF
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
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.own_world_3d = true
	vp.transparent_bg = false
	add_child(vp)
	_her_col = UI.hcolor(screen.heroine_id)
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
	var o := cam.project_ray_origin(local)
	var n := cam.project_ray_normal(local)
	if absf(n.y) < 0.0001:
		return fallback
	var k := (TOP_Y - o.y) / n.y
	if k <= 0.0:
		return fallback
	return world_to_sim(o + n * k)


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
		cam.global_transform = target
		cam.fov = v[3]
		return
	_cam_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(cam, "global_transform", target, 0.45)
	_cam_tw.tween_property(cam, "fov", v[3], 0.45)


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


func _plane(size: Vector2, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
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
	var floor_m := _mat(Color(1, 1, 1), 1.4, ArtAssets.tex3d("floor"))
	floor_m.uv1_scale = Vector3(10, 10, 1)
	floor_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_plane(Vector2(16, 16), Vector3.ZERO, floor_m)
	var wall_m := _mat(Color(1, 1, 1), 1.0, ArtAssets.tex3d("wall"))
	wall_m.uv1_scale = Vector3(4, 1, 1)
	# Back wall (behind her) and side walls.
	var back := _box(Vector3(0.2, 4.0, 16.0), Vector3(6.0, 2.0, 0), wall_m)
	back.name = "BackWall"
	_box(Vector3(16.0, 4.0, 0.2), Vector3(0, 2.0, -4.5), wall_m)
	_box(Vector3(16.0, 4.0, 0.2), Vector3(0, 2.0, 4.5), wall_m)
	# Synthwave sunset mural on the back wall (tools/make_sunset_mural.py),
	# framed by two neon tubes, with the sign lit over it.
	var mural_tex := ArtAssets.tex3d("sunset")
	if mural_tex:
		var mm := _mat(Color(0.95, 0.9, 1.0), 1.0, mural_tex)
		mm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var mural := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(7.6, 2.97)
		mural.mesh = q
		mural.material_override = mm
		mural.position = Vector3(5.89, 1.95, 0)
		mural.rotation_degrees = Vector3(0, -90, 0)
		vp.add_child(mural)
		var frame_m := _mat(UI.PINK, 2.6, null, true)
		_box(Vector3(0.04, 0.04, 7.7), Vector3(5.87, 3.45, 0), frame_m)
		_box(Vector3(0.04, 0.04, 7.7), Vector3(5.87, 0.45, 0), _mat(UI.CYAN, 2.6, null, true))
	# Neon sign on the back wall and two tube strips.
	var sign := Label3D.new()
	sign.text = "AFTERGLOW"
	sign.font_size = 160
	sign.pixel_size = 0.006
	sign.modulate = UI.PINK * 1.6
	sign.outline_modulate = Color(UI.PINK, 0.35)
	sign.outline_size = 24
	sign.shaded = false
	sign.position = Vector3(5.88, 1.3, 0)
	sign.rotation_degrees = Vector3(0, -90, 0)
	vp.add_child(sign)
	var tube_c := _mat(UI.CYAN, 3.0, null, true)
	var tube_p := _mat(UI.PINK, 3.0, null, true)
	_box(Vector3(10.0, 0.04, 0.04), Vector3(0, 3.2, -4.36), tube_p)
	_box(Vector3(10.0, 0.04, 0.04), Vector3(0, 3.2, 4.36), tube_c)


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
	var top_m := _mat(Color(1, 1, 1), 1.3, ArtAssets.tex3d("table_top"))
	top_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_plane(Vector2(tw, td), Vector3(0, TOP_Y, 0), top_m)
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
	var mid := UI.CYAN.lerp(_her_col, 0.5)
	var long_m := _mat(mid, 1.6, rail_tex)
	_beat_mats.append([long_m, long_m.albedo_color])
	var wormhole: bool = screen.rules.sim.portals
	for sz in [-1, 1]:
		if wormhole:
			# Wormhole: the long walls are portals, low glowing gates the
			# puck slides through (out one side, in the other).
			var pm := _mat(Color("#7CFFCB"), 3.2, null, true)
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			portal_strips.append(_box(Vector3(tw, 0.008, RAIL_W * 0.9), Vector3(0, TOP_Y - 0.002, sz * (td + RAIL_W * 0.9) * 0.5), pm))
			for sx in [-1, 1]:
				_box(Vector3(RAIL_W, RAIL_H, RAIL_W), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y + RAIL_H * 0.5, sz * (td + RAIL_W) * 0.5), long_m)
		else:
			_box(Vector3(tw + 2 * RAIL_W, RAIL_H, RAIL_W), Vector3(0, TOP_Y + RAIL_H * 0.5, sz * (td + RAIL_W) * 0.5), long_m)
	var seg := (td - gw) * 0.5
	_seg0 = seg
	_gw0 = gw
	for sx in [-1, 1]:
		var col := UI.CYAN if sx < 0 else _her_col
		var end_m := _mat(col, 1.6, rail_tex)
		_beat_mats.append([end_m, end_m.albedo_color])
		var side := 0 if sx < 0 else 1
		for sz in [-1, 1]:
			ends[side].append(_box(Vector3(RAIL_W, RAIL_H, seg), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y + RAIL_H * 0.5, sz * (gw + seg) * 0.5), end_m))
		# Goal slot: a glowing bar low in the mouth.
		ends[side].append(_box(Vector3(RAIL_W * 0.6, 0.012, gw), Vector3(sx * (tw + RAIL_W) * 0.5, TOP_Y - 0.01, 0), _mat(col, 3.0, null, true)))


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


func _make_paddle(col: Color, gold_halo: bool) -> Array:
	var root := Node3D.new()
	vp.add_child(root)
	var base := _disc(1.0, 0.03, _mat(col.darkened(0.45)), root)
	base.position.y = 0.015
	var top := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(2.0, 2.0)
	top.mesh = qm
	var top_m := _mat(col, 1.7, _ptex)
	top_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	top.material_override = top_m
	top.position.y = 0.031
	root.add_child(top)
	var knob := _disc(0.38, 0.07, _mat(col.lightened(0.3), 1.3), root)
	knob.position.y = 0.065
	var halo_m := _mat(UI.GOLD if gold_halo else col, 2.5, null, true)
	halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_m.albedo_color.a = 0.35
	var halo := _disc(1.4, 0.004, halo_m, root)
	halo.position.y = 0.003
	halo.visible = false
	return [root, halo]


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
		var col := UI.CYAN if side == 0 else _her_col
		var root := Node3D.new()
		vp.add_child(root)
		# Base disc, then the handle knob. Radius 1 m, scaled per frame to the
		# sim radius so gear, power-ups and lost layers show.
		var base := _disc(1.0, 0.03, _mat(col.darkened(0.45)), root)
		base.position.y = 0.015
		var top := MeshInstance3D.new()
		var qm := PlaneMesh.new()
		qm.size = Vector2(2.0, 2.0)
		top.mesh = qm
		var top_m := _mat(col, 1.7, ptex)
		top_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		top.material_override = top_m
		top.position.y = 0.031
		root.add_child(top)
		var knob := _disc(0.38, 0.07, _mat(col.lightened(0.3), 1.3), root)
		knob.position.y = 0.065
		paddles.append(root)
		var halo_m := _mat(UI.GOLD if side == 0 else col, 2.5, null, true)
		halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_m.albedo_color.a = 0.35
		var halo := _disc(1.4, 0.004, halo_m, root)
		halo.position.y = 0.003
		halo.visible = false
		halos.append(halo)
	var pr := PuckSim.PUCK_R * S
	var holder := Node3D.new()
	vp.add_child(holder)
	puck_mat = _mat(Color.WHITE, 1.6, ArtAssets.tex3d("puck_top"))
	puck_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puck = _disc(pr, 0.012, puck_mat, holder)
	puck.position.y = 0.006
	puck_twin = _disc(pr, 0.012, puck_mat, vp)
	puck_twin.visible = false
	for i in 2:
		var dm := _disc(pr, 0.012, puck_mat, vp)
		dm.visible = false
		decoy_meshes.append(dm)
	for i in WAVE_EMITTERS * WAVE_RINGS:
		wave_rings.append(_ring(Color.WHITE))
	for i in 18:
		bursts.append({"mi": _ring(Color.WHITE), "life": 0.0})
	for i in 8:
		sparks.append(_make_sparks())
	# Puck glow: a soft disc under the puck in the colour of whoever hit it
	# last, and a stream of embers behind it when it's fast or powered.
	var gm := _mat(Color.WHITE, 2.0, null, true)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	puck_glow = _disc(1.0, 0.002, gm, vp)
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
	for i in 10:
		var tm := _mat(Color(1, 1, 1, 0.0), 1.5, null, true)
		tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var d := _disc(pr, 0.002, tm, vp)
		trail.append(d)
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
	for side in 2:
		var p: PuckSim.Paddle = sim.paddle(side)
		var root: Node3D = paddles[side]
		root.position = sim_to_world(p.pos)
		var r := p.radius * S
		root.scale = Vector3(r, 1.0, r)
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
		pcol = _her_col
	pcol.a = (0.06 + 0.06 * sin(t * 40.0)) if hidden else 1.0
	if vanished:
		pcol.a = 0.0
	elif ghosted:
		hidden = true
		pcol = Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.28 + 0.1 * sin(t * 12.0))
	puck_mat.albedo_color = pcol if hidden else Color(pcol.r * 1.6, pcol.g * 1.6, pcol.b * 1.6, 1.0)
	puck.get_parent().position = sim_to_world(sim.puck_pos)
	puck_twin.visible = false
	if sim.portals and not vanished:
		var py := sim.puck_pos.y
		if py < PuckSim.PUCK_R:
			puck_twin.visible = true
			puck_twin.position = sim_to_world(sim.puck_pos + Vector2(0, PuckSim.H), TOP_Y + 0.006)
		elif py > PuckSim.H - PuckSim.PUCK_R:
			puck_twin.visible = true
			puck_twin.position = sim_to_world(sim.puck_pos - Vector2(0, PuckSim.H), TOP_Y + 0.006)
		for st: MeshInstance3D in portal_strips:
			(st.material_override as StandardMaterial3D).albedo_color.a = 0.55 + 0.35 * sin(t * 3.0 + st.position.z * 20.0)
	# Ghost Pucks look exactly like the real one (same material).
	for i in decoy_meshes.size():
		var dm: MeshInstance3D = decoy_meshes[i]
		dm.visible = i < sim.decoys.size() and not vanished
		if dm.visible:
			var dc: Dictionary = sim.decoys[i]
			dm.position = sim_to_world(dc.pos, TOP_Y + 0.006)
	_effects(sim, d)
	trail_pos.append(sim.puck_pos)
	_puck_glow(sim, pcol, hidden, d)
	if trail_pos.size() > trail.size():
		trail_pos.pop_front()
	for i in trail.size():
		var tr: MeshInstance3D = trail[i]
		if hidden or i >= trail_pos.size():
			tr.visible = false
			continue
		tr.visible = true
		var a := float(i + 1) / trail.size()
		tr.position = sim_to_world(trail_pos[i], TOP_Y + 0.001)
		tr.scale = Vector3(0.5 + 0.5 * a, 1, 0.5 + 0.5 * a)
		var tm: StandardMaterial3D = tr.material_override
		var c := pcol if sim.powered >= 0 else hit_col
		c.a = (0.5 if sim.powered >= 0 else 0.22) * a
		tm.albedo_color = c
	# Magnet: a pulsing ring around your paddle.
	# Remote Control: a pulsing ring locks onto the puck in the colour of
	# whoever is steering it.
	magnet_ring.visible = sim.steer_left > 0.0 and not vanished
	if magnet_ring.visible:
		var ph := fmod(t * 2.5, 1.0)
		var rr := (PuckSim.PUCK_R + 10.0 + 40.0 * (1.0 - ph)) * S
		magnet_ring.position = sim_to_world(sim.puck_pos, TOP_Y + 0.02)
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
		var col := _her_col if e.side == 1 else UI.hcolor("lily")
		extra_nodes.append(_make_paddle(col, false))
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
				m.albedo_color = Color(_her_col.r * 2.5, _her_col.g * 2.5, _her_col.b * 2.5, 0.35)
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
			m.albedo_color = Color(_her_col.r * 2.5, _her_col.g * 2.5, _her_col.b * 2.5, 0.35)


## Fields, the drunk sway and the hacker's flicker.
func _effects(sim: PuckSim, d: float) -> void:
	_waves(sim)
	_tick_bursts(d)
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
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - d * 30.0)
		position = _base_pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	elif position != _base_pos and _base_pos != Vector2.INF:
		position = _base_pos
	var passive: String = screen.rules.passive
	if sim.drunk:
		# Tipsy: the whole view rolls and breathes.
		pivot_offset = size * 0.5
		rotation = sin(t * 0.8) * 0.03
		scale = Vector2.ONE * (1.03 + 0.015 * sin(t * 1.3))
	if passive == "flicker":
		_flick -= d
		if _flick <= -0.15 and randf() < 0.035:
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
		em.append([sim.paddle(sim.recall_side), true, UI.CYAN if sim.recall_side == 0 else _her_col, 230.0])
	if sim.her_magnet_left > 0.0 and sim.her_magnet_pad != null:
		em.append([sim.her_magnet_pad, true, _her_col.lightened(0.25), 190.0])
	for k in 2:
		if sim.repel_left[k] > 0.0 and sim.repel_pad[k] != null:
			em.append([sim.repel_pad[k], false, UI.CYAN if k == 0 else _her_col, PuckSim.REPEL_R])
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
	if _base_pos == Vector2.INF:
		_base_pos = position
	_shake = maxf(_shake, amount)



func _puck_glow(sim: PuckSim, pcol: Color, hidden: bool, d: float) -> void:
	if sim.last_hitter < 0:
		hit_col = hit_col.lerp(Color.WHITE, minf(1.0, d * 3.0))
	var col := pcol if sim.powered >= 0 else hit_col
	var sp := sim.puck_vel.length()
	var r := (PuckSim.PUCK_R * (1.6 + 0.15 * sin(t * 9.0)) + sp * 0.004) * S
	puck_glow.position = sim_to_world(sim.puck_pos, TOP_Y + 0.003)
	puck_glow.scale = Vector3(r, 1, r)
	puck_glow.visible = not hidden and puck.visible
	var a := 0.1 + (0.18 if sim.powered >= 0 else clampf(sp / 6000.0, 0.0, 0.12))
	(puck_glow.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, a)
	embers.position = sim_to_world(sim.puck_pos, TOP_Y + 0.012)
	embers.emitting = not hidden and (sim.powered >= 0 or sp > 1100.0)
	embers.color = Color(col.r * 1.4, col.g * 1.4, col.b * 1.4)
	embers.amount = 40
