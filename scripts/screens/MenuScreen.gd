## MenuScreen.gd: the title screen.
##
## Built like an arcade cabinet's attract mode: the real 3D table plays
## itself in the background (two house bots, one of them a girl you've met)
## while the camera circles, a flickering neon sign carries the name, and
## the modes sit on the left as a plain lit list. "Play" says who is next,
## so the menu points straight at the next bit of story.
class_name MenuScreen
extends Control

## The title block (sunset, OVERDRIVE/ANGELS sign, tagline) is off for now: the
## look is being reworked. Set true to bring it back as it was.
const SHOW_TITLE := false

var main
var _demo: _Demo
var _sign: Array = []
var _t := 0.0
var _flick_at := 2.0


func _init(m) -> void:
	main = m


func _ready() -> void:
	add_child(UI.background())
	# Attract mode: a live table behind everything.
	_demo = _Demo.new()
	var pool: Array = GameState.unlocked_heroines()
	if pool.is_empty():
		pool = ["mila"]
	_demo.heroine_id = String(pool[randi() % pool.size()])
	_demo.start()
	var table := Table3D.new()
	table.screen = _demo
	table.orbit = true
	table.orbit_offset = 0.0
	# The screen is laid out at 1280x800 and centred; the table covers the
	# whole window, wide phones included.
	var vs := get_viewport_rect().size
	var tall := vs.y > vs.x
	vs = Vector2(maxf(vs.x, 1280.0), maxf(vs.y, 800.0)) if not tall else vs
	var off := (vs - Vector2(1280, 800)) * 0.5 if not tall else Vector2.ZERO
	table.position = -off
	table.size = vs
	add_child(table)
	_demo.table = table
	# Darken the top and bottom so the sign and the bar read over the table.
	var g := Gradient.new()
	g.set_color(0, Color(UI.BG, 0.85))
	g.set_color(1, Color(UI.BG, 0.9))
	g.add_point(0.3, Color(UI.BG, 0.0))
	g.add_point(0.62, Color(UI.BG, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = -off
	shade.size = vs
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# A synthwave sunset behind the sign: sun, mountains, palms.
	var scape := Retro.Scape.new()
	scape.position = -off
	scape.size = Vector2(vs.x, (330.0 if not tall else 470.0) + off.y)
	scape.horizon = 0.97
	scape.alpha = 0.9
	scape.sun_r = 150.0 if not tall else 160.0
	scape.visible = SHOW_TITLE
	add_child(scape)

	# Title: the neon sign, centred over the table.
	var top := VBoxContainer.new()
	top.position = Vector2(340, 26) if not tall else Vector2(vs.x * 0.5 - 300.0, 110)
	top.size = Vector2(600, 0)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", -34)
	top.visible = SHOW_TITLE
	add_child(top)
	var logo := ArtAssets.ui("logo")
	if logo:
		var lt := TextureRect.new()
		lt.texture = logo
		lt.custom_minimum_size = Vector2(600, 220)
		lt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top.add_child(lt)
	else:
		# OVERDRIVE: a pink tube in Monoton. ANGELS: slanted 80s chrome over a
		# pink neon rim.
		var l := UI.heading("OVERDRIVE", 76, UI.PINK.lightened(0.35), "Monoton-Regular")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(UI.PINK, 0.85))
		l.add_theme_constant_override("shadow_outline_size", 16)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 0)
		top.add_child(l)
		_sign.append(l)
		top.add_theme_constant_override("separation", -18)
		var chrome := Control.new()
		chrome.custom_minimum_size = Vector2(600, 128)
		top.add_child(chrome)
		for front in [false, true]:
			var c := UI.heading("ANGELS", 128, UI.INK, "Rajdhani-Bold")
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			c.position = Vector2(-22, 0)
			c.size = Vector2(600, 128)
			var m := Retro.chrome_material(0.2, front)
			m.set_shader_parameter("height", 128.0)
			c.material = m
			if not front:
				c.add_theme_color_override("font_color", Color("#1B0B33"))
				c.add_theme_color_override("font_outline_color", UI.PINK.lightened(0.2))
				c.add_theme_constant_override("outline_size", 10)
				c.add_theme_color_override("font_shadow_color", Color(UI.PINK, 0.7))
				c.add_theme_constant_override("shadow_outline_size", 22)
				c.add_theme_constant_override("shadow_offset_x", 0)
				c.add_theme_constant_override("shadow_offset_y", 0)
			chrome.add_child(c)
		_sign.append(chrome)
	var tag := UI.heading("AFTER HOURS  ·  ONE TABLE  ·  NO LUCK", 20, UI.INK_SOFT, "Rajdhani-SemiBold")
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(340, 300) if not tall else Vector2(vs.x * 0.5 - 300.0, 400)
	tag.size = Vector2(600, 24)
	tag.visible = SHOW_TITLE
	add_child(tag)

	# The bar: a dark slanted plate along the bottom with big icon tiles,
	# PLAY raised in the middle.
	var plate := _Plate.new()
	plate.position = Vector2(150, 560)
	plate.size = Vector2(980, 196)
	add_child(plate)
	var row := HBoxContainer.new()
	row.position = Vector2(150, 528)
	row.size = Vector2(980, 228)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var row2: HBoxContainer = null
	if tall:
		# Portrait: PLAY on its own row, the rest in a row under it.
		plate.position = Vector2(16, vs.y - 520.0)
		plate.size = Vector2(vs.x - 32.0, 440)
		row.position = Vector2(16, vs.y - 560.0)
		row.size = Vector2(vs.x - 32.0, 240)
		row2 = HBoxContainer.new()
		row2.position = Vector2(16, vs.y - 300.0)
		row2.size = Vector2(vs.x - 32.0, 190)
		row2.alignment = BoxContainer.ALIGNMENT_CENTER
		row2.add_theme_constant_override("separation", 12)
		add_child(row2)
	var items := [
		["howto", "How to play", main.show_how_to_play, UI.GOLD, false],
		["gallery", "Gallery", main.show_gallery, UI.CYAN, false],
		["play", "Play", main.show_roster, UI.PINK, true],
		["settings", "Settings", func(): main.show_settings(), UI.CYAN, false],
		["credits", "Credits", main.show_credits, UI.GOLD, false],
	]
	if not OS.has_feature("web"):
		items.append(["quit", "Quit", func(): get_tree().quit(), UI.PINK, false])
	var play: Button
	for it in items:
		var b := _tile(String(it[0]), String(it[1]), it[2], it[3], bool(it[4]))
		if row2 != null and not bool(it[4]):
			b.custom_minimum_size.x = 172.0
			row2.add_child(b)
		else:
			row.add_child(b)
		if it[0] == "play":
			play = b
	play.call_deferred("grab_focus")
	if BugReport.enabled():
		var rep := UI.button("Report a problem" if GameState.touch_ui() else "Report a problem (F8)", BugReport.open, 18, UI.LINE, "talk")
		add_child(rep)
		rep.position = Vector2(-off.x + vs.x - rep.get_combined_minimum_size().x - 20.0, -off.y + 20.0)
	var next := _next_up()
	if next != "":
		var nl := UI.heading(next.to_upper(), 18, UI.GOLD, "Rajdhani-Bold")
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = Vector2(340, 762) if not tall else Vector2(vs.x * 0.5 - 300.0, vs.y - 100.0)
		nl.size = Vector2(600, 24)
		add_child(nl)

	var now := UI.heading("NOW PLAYING  ·  %s vs. THE HOUSE" % UI.first_name(_demo.heroine_id).to_upper(), 15, Color(UI.hcolor(_demo.heroine_id), 0.9), "Rajdhani-Bold")
	now.position = Vector2(900, 768) if not tall else Vector2(vs.x - 380.0, vs.y - 40.0)
	now.size = Vector2(360, 24)
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(now)
	var ver := UI.label("v%s  ·  placeholder art  ·  %s" % [ProjectSettings.get_setting("application/config/version"), String(GameState.diff().get("label", "Normal"))], 14, Color(UI.INK_SOFT, 0.8))
	ver.position = Vector2(20, 768) if not tall else Vector2(20, vs.y - 40.0)
	add_child(ver)


## One big tile of the bar: icon over a label, lifts and glows on hover.
func _tile(icon: String, text: String, cb: Callable, accent: Color, big: bool) -> Button:
	var b := Button.new()
	var w := 196.0 if big else 150.0
	b.custom_minimum_size = Vector2(w, 228.0 if big else 176.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	b.text = text.to_upper()
	b.icon = ArtAssets.ui("menu/" + icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 150 if big else 104)
	if UI.font("Rajdhani-Bold"):
		b.add_theme_font_override("font", UI.font("Rajdhani-Bold"))
	b.add_theme_font_size_override("font_size", 30 if big else 22)
	b.add_theme_color_override("font_color", UI.INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	var idle := UI.box(Color(UI.BG_2, 0.95), 18, Color(accent, 0.55), 2)
	idle.content_margin_top = 14
	idle.content_margin_bottom = 12
	var lit := UI.box(accent.darkened(0.6), 18, accent, 3)
	lit.content_margin_top = 14
	lit.content_margin_bottom = 12
	lit.shadow_color = Color(accent, 0.55)
	lit.shadow_size = 18
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.mouse_entered.connect(func(): b.grab_focus())
	b.focus_entered.connect(func():
		SFX.play("ui_hover")
		b.pivot_offset = b.size * 0.5
		create_tween().tween_property(b, "scale", Vector2(1.07, 1.07), 0.12))
	b.focus_exited.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.pressed.connect(func():
		SFX.play("ui_confirm")
		cb.call())
	return b


## "Next up: Brooke, match 2 of 3" for the PLAY line.
func _next_up() -> String:
	for id in GameState.order():
		var sid := String(id)
		if not GameState.is_unlocked(sid) or GameState.story_done(sid):
			continue
		return "Next up: %s, match %d of %d" % [UI.first_name(sid), GameState.wins(sid) + 1, GameState.match_count(sid)]
	return "Every girl won over. The championship is waiting." if GameState.order().size() > 0 else ""


func _process(d: float) -> void:
	_t += d
	_demo.step(d)
	# The sign hums, and now and then a tube stutters.
	_flick_at -= d
	var a := 1.0
	if _flick_at < 0.0:
		a = 0.35 if fmod(_t * 23.0, 1.0) < 0.5 else 1.0
		if _flick_at < -0.35:
			_flick_at = randf_range(2.5, 6.0)
	for i in _sign.size():
		var l: Control = _sign[i]
		var hum := 0.92 + 0.08 * sin(_t * 3.0 + i)
		l.modulate = Color(1, 1, 1, (a if i == 0 else 1.0) * (hum if i == 0 else 1.0))


## Two house bots playing a real match, for the attract mode. Table3D reads
## `rules.sim`, `rules.passive`, `countdown` and `heroine_id` from it.
class _Demo extends RefCounted:
	var heroine_id := "mila"
	var countdown := 0.0
	var rules := _DemoRules.new()
	var table: Table3D
	var bots: Array = []

	func start() -> void:
		var sim: PuckSim = rules.sim
		sim.reset_positions(randi() % 2)
		for s in 2:
			var b := AIBrain.new()
			b.side = s
			b.setup(randi())
			b.reaction = 0.11
			b.aggression = 0.6
			b.bank_pref = 0.35
			bots.append(b)
			sim.paddle(s).power_kind = "none"
			sim.paddle(s).max_speed = 2100.0

	func step(d: float) -> void:
		var sim: PuckSim = rules.sim
		var dt := minf(d, 1.0 / 30.0)
		for b: AIBrain in bots:
			b.think(sim, dt)
		sim.step(dt)
		if table == null:
			sim.events.clear()
			return
		var her := UI.hcolor(heroine_id)
		for e: Dictionary in sim.events:
			match String(e.kind):
				"hit":
					var c := UI.CYAN if int(e.side) == 0 else her
					table.hit_col = c
					table.spark(sim.puck_pos, c, 12, 0.8)
				"goal":
					var g := Vector2(PuckSim.W if int(e.scorer) == 0 else 0.0, PuckSim.H * 0.5)
					var gc := UI.CYAN if int(e.scorer) == 0 else her
					table.burst(g, gc, 30.0, 240.0, 0.6)
					table.spark(g, gc, 24, 1.4)
		sim.events.clear()


## The bar's backing: a dark plate with slanted ends and a neon stripe.
class _Plate extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var k := 46.0
		var pts := PackedVector2Array([Vector2(k, 0), Vector2(w - k, 0), Vector2(w, h * 0.5), Vector2(w - k * 0.6, h), Vector2(k * 0.6, h), Vector2(0, h * 0.5)])
		draw_colored_polygon(pts, Color(0.06, 0.04, 0.1, 0.88))
		pts.append(pts[0])
		draw_polyline(pts, Color(UI.LINE, 0.9), 2.0, true)
		draw_line(Vector2(k * 0.6, h - 4), Vector2(w - k * 0.6, h - 4), UI.PINK, 6.0)
		draw_line(Vector2(k * 0.6, h - 4), Vector2(w - k * 0.6, h - 4), Color(UI.PINK, 0.3), 16.0)


class _DemoRules extends RefCounted:
	var sim := PuckSim.new()
	var passive := ""
