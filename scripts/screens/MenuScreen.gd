## MenuScreen.gd: the title screen.
##
## Built like an arcade cabinet's attract mode: the real 3D table plays
## itself in the background (two house bots, one of them a girl you've met)
## while the camera circles, a flickering neon sign carries the name, and
## the modes sit on the left as a plain lit list. "Play" says who is next,
## so the menu points straight at the next bit of story.
class_name MenuScreen
extends Control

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
	# The screen is laid out at 1280x800 and centred; the table covers the
	# whole window, wide phones included.
	var vs := get_viewport_rect().size
	# Portrait: Main shrinks this screen to the window's width.
	vs /= minf(1.0, vs.x / 1280.0)
	vs = Vector2(maxf(vs.x, 1280.0), maxf(vs.y, 800.0))
	var off := (vs - Vector2(1280, 800)) * 0.5
	table.position = -off
	table.size = vs
	add_child(table)
	_demo.table = table
	# Shade the left side so the menu reads over the table.
	var g := Gradient.new()
	g.set_color(0, Color(UI.BG, 0.96))
	g.set_color(1, Color(UI.BG, 0.0))
	g.add_point(0.45, Color(UI.BG, 0.82))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = Vector2(-off.x, -off.y)
	shade.size = Vector2(820 + off.x, vs.y)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var v := VBoxContainer.new()
	v.position = Vector2(84, 64)
	v.custom_minimum_size = Vector2(460, 0)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var logo := ArtAssets.ui("logo")
	if logo:
		var lt := TextureRect.new()
		lt.texture = logo
		lt.custom_minimum_size = Vector2(460, 170)
		lt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		v.add_child(lt)
	else:
		# The neon sign: Monoton's tube letters, a coloured glow behind them.
		var sign := VBoxContainer.new()
		sign.add_theme_constant_override("separation", -34)
		v.add_child(sign)
		for pair in [["NEON", UI.PINK], ["PUCK", UI.CYAN]]:
			var l := UI.heading(pair[0], 96, Color(pair[1]).lightened(0.35), "Monoton-Regular")
			l.add_theme_color_override("font_shadow_color", Color(pair[1], 0.85))
			l.add_theme_constant_override("shadow_outline_size", 14)
			l.add_theme_constant_override("shadow_offset_x", 0)
			l.add_theme_constant_override("shadow_offset_y", 0)
			sign.add_child(l)
			_sign.append(l)
	var tag := UI.heading("AFTER HOURS  ·  ONE TABLE  ·  NO LUCK", 20, UI.INK_SOFT, "Rajdhani-SemiBold")
	v.add_child(tag)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 26)
	v.add_child(sp)

	var play := UI.menu_item("PLAY", main.show_roster, 44, UI.PINK)
	v.add_child(play)
	var next := _next_up()
	if next != "":
		var nl := UI.label(next, 17, UI.GOLD)
		nl.add_theme_constant_override("line_spacing", 0)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 24)
		pad.add_theme_constant_override("margin_bottom", 10)
		pad.add_child(nl)
		v.add_child(pad)
	v.add_child(UI.menu_item("HOW TO PLAY", main.show_how_to_play, 30, UI.CYAN))
	v.add_child(UI.menu_item("GALLERY", main.show_gallery, 30, UI.CYAN))
	v.add_child(UI.menu_item("SETTINGS", func(): main.show_settings(), 30, UI.CYAN))
	v.add_child(UI.menu_item("CREDITS", main.show_credits, 30, UI.CYAN))
	if not OS.has_feature("web"):
		v.add_child(UI.menu_item("QUIT", func(): get_tree().quit(), 30, UI.LINE))
	play.call_deferred("grab_focus")

	var now := UI.heading("NOW PLAYING  ·  %s vs. THE HOUSE" % UI.first_name(_demo.heroine_id).to_upper(), 16, Color(UI.hcolor(_demo.heroine_id), 0.9), "Rajdhani-Bold")
	now.position = Vector2(900, 764)
	now.size = Vector2(356, 24)
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(now)
	var ver := UI.label("v%s  ·  placeholder art  ·  %s" % [ProjectSettings.get_setting("application/config/version"), String(GameState.diff().get("label", "Normal"))], 15, Color(UI.INK_SOFT, 0.8))
	ver.position = Vector2(88, 762)
	add_child(ver)


## "Next up: Brooke, match 3 of 6" for the PLAY line.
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
		var l: Label = _sign[i]
		var hum := 0.92 + 0.08 * sin(_t * 3.0 + i)
		l.modulate = Color(1, 1, 1, (a if i == 1 else 1.0) * hum)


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


class _DemoRules extends RefCounted:
	var sim := PuckSim.new()
	var passive := ""
