## MatchScreen.gd: one air hockey match.
##
## Layout (1280x800): score bar on top, the table on the left, her card on
## the right (portrait at her current strip stage, outfit layers and what
## each one does, Composure pips, her signature meter), your Heat meter and
## the SMASH button along the bottom.
class_name MatchScreen
extends Control

const TABLE_POS := Vector2(24, 92)
## The 3D table's on-screen box (Table3D draws into it).
const VIEW_SIZE := Vector2(864, 500)

var main
var heroine_id := ""
var match_index := 0
var rules := MatchRules.new()
var debug_stage := 0
## Debug: a bot plays your side (screenshots, soak tests).
var autoplay := false
var _bot: AIBrain

var table: Table3D
var view_btn: Button
var portrait: HeroinePortrait
var score_lbl: Label
var target_lbl: Label
var composure_box: HBoxContainer
var layer_rows: Array = []
var her_bar: ProgressBar
var her_sig_lbl: Label
var my_bar: ProgressBar
var smash_btn: Button
var hint_lbl: Label
var banners: VBoxContainer
var pause_layer: Control
var bubble: PanelContainer
var bubble_lbl: Label
var bubble_t := 0.0
var _bark_i := 0

var countdown := 3.2
var paused := false
var ending := -1.0
var use_keys := false
## Touch screens: which finger steers, and whether to ignore emulated clicks
## (on a phone every touch is also a click, which would arm the smash).
var _drag_idx := -1
var _touch := DisplayServer.is_touchscreen_available()
var _h: Dictionary


var ctx: Dictionary = {}


func _init(m, id: String, mi: int, context: Dictionary = {}) -> void:
	main = m
	ctx = context
	heroine_id = id
	match_index = mi


func _ready() -> void:
	_h = GameState.heroine(heroine_id)
	rules.setup(heroine_id, match_index, ctx)
	add_child(UI.background())
	_build_top()
	table = Table3D.new()
	table.screen = self
	table.position = TABLE_POS
	table.size = VIEW_SIZE
	add_child(table)
	banners = VBoxContainer.new()
	banners.position = TABLE_POS + Vector2(0, 30)
	banners.size = Vector2(VIEW_SIZE.x, 200)
	banners.alignment = BoxContainer.ALIGNMENT_BEGIN
	banners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banners)
	_build_side()
	_build_bubble()
	_build_bottom()
	_build_pause()
	view_btn.text = table.view_name()
	if debug_stage > 0:
		call_deferred("_apply_debug_stage")
	_refresh_side()


func _apply_debug_stage() -> void:
	rules.layers_lost = debug_stage
	rules.apply_her(debug_stage)
	portrait.set_stage(debug_stage)
	rules.sim.paddle(0).heat = 100.0
	countdown = 0.0
	_refresh_side()


func _build_top() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(24, 14)
	bar.size = Vector2(864, 60)
	bar.add_theme_constant_override("separation", 20)
	add_child(bar)
	score_lbl = UI.label("", 40, UI.INK)
	bar.add_child(score_lbl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	target_lbl = UI.label(_mode_text(), 20, UI.INK_SOFT)
	target_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(target_lbl)
	view_btn = UI.button("VIEW", _toggle_view, 18, UI.CYAN)
	view_btn.focus_mode = Control.FOCUS_NONE
	view_btn.tooltip_text = "Switch between top view and player view (V)"
	bar.add_child(view_btn)
	var pause_btn := UI.button("Pause", _toggle_pause, 18, UI.LINE)
	pause_btn.focus_mode = Control.FOCUS_NONE
	bar.add_child(pause_btn)


func _build_side() -> void:
	var col := UI.hcolor(heroine_id)
	var p := UI.panel(UI.PANEL, 16, col)
	p.position = Vector2(906, 14)
	p.size = Vector2(354, 772)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(UI.label(String(_h.get("name", "")), 26, col))
	portrait = HeroinePortrait.new(heroine_id, 0, "stage")
	portrait.custom_minimum_size = Vector2(322, 330)
	v.add_child(portrait)
	var crow := HBoxContainer.new()
	crow.add_child(UI.label("Composure ", 17, UI.INK_SOFT))
	composure_box = HBoxContainer.new()
	composure_box.add_theme_constant_override("separation", 4)
	crow.add_child(composure_box)
	v.add_child(crow)
	v.add_child(UI.label("Outfit (each layer off weakens her)", 15, UI.INK_SOFT))
	for L in _h.get("layers", []):
		var row := HBoxContainer.new()
		var n := UI.label(String(L.get("name", "")), 18, UI.INK)
		n.custom_minimum_size = Vector2(140, 0)
		row.add_child(n)
		var e := UI.label(String(L.get("effect", "")), 15, UI.INK_SOFT)
		row.add_child(e)
		v.add_child(row)
		layer_rows.append([n, e])
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	her_sig_lbl = UI.label("Signature: %s" % String(_h.get("signature_name", "")), 18, col)
	v.add_child(her_sig_lbl)
	her_bar = _bar(col)
	v.add_child(her_bar)
	var tip := UI.wrap_label(String(_h.get("signature_tip", "")), 14, UI.INK_SOFT)
	tip.custom_minimum_size = Vector2(320, 0)
	v.add_child(tip)


## Her speech bubble over the portrait: taunts, reactions, strip lines.
func _build_bubble() -> void:
	bubble = UI.panel(Color(UI.BG, 0.92), 12, UI.hcolor(heroine_id))
	bubble.position = Vector2(922, 64)
	bubble.custom_minimum_size = Vector2(322, 0)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.visible = false
	add_child(bubble)
	bubble_lbl = UI.wrap_label("", 17, UI.INK)
	bubble_lbl.custom_minimum_size = Vector2(294, 0)
	bubble.add_child(bubble_lbl)


func _bark(key: String) -> void:
	var tier := "hostile" if match_index < 2 else "warm"
	var set_: Dictionary = _h.get("barks", {}).get(tier, {})
	var line = set_.get(key, "")
	if line is Array:
		if line.is_empty():
			return
		line = line[_bark_i % line.size()]
		_bark_i += 1
	if String(line) == "":
		return
	bubble_lbl.text = "\"%s\"" % String(line)
	bubble.visible = true
	bubble.size = Vector2(322, 0)
	bubble_t = 2.8


func _build_bottom() -> void:
	var p := UI.panel(UI.PANEL, 16, UI.CYAN)
	p.position = Vector2(24, 600)
	p.size = Vector2(864, 186)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	left.add_child(UI.label("Your Heat", 20, UI.CYAN))
	my_bar = _bar(UI.CYAN)
	my_bar.custom_minimum_size = Vector2(560, 26)
	left.add_child(my_bar)
	smash_btn = UI.button("SMASH", _try_arm, 26, UI.GOLD)
	smash_btn.custom_minimum_size = Vector2(220, 70)
	smash_btn.focus_mode = Control.FOCUS_NONE
	row.add_child(smash_btn)
	hint_lbl = UI.wrap_label("", 16, UI.INK_SOFT)
	v.add_child(hint_lbl)


func _bar(col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = PuckSim.HEAT_MAX
	b.show_percentage = false
	b.custom_minimum_size = Vector2(320, 18)
	b.add_theme_stylebox_override("background", UI.box(UI.BG, 8, UI.LINE, 1))
	var f := UI.box(col, 8)
	f.content_margin_top = 0
	f.content_margin_bottom = 0
	b.add_theme_stylebox_override("fill", f)
	return b


func _mode_text() -> String:
	var t := "First to %d" % rules.target
	match String(ctx.get("mode", "story")):
		"pickup":
			t += " · pickup game"
			if GameState.pickup_streak > 0:
				t += " · streak %d" % GameState.pickup_streak
		"cup":
			var c := GameState.cup(String(ctx.get("cup", "")))
			t += " · %s round %d of %d" % [String(c.get("name", "Cup")), int(ctx.get("round", 0)) + 1, int(c.get("rounds", 3))]
		"replay":
			t += " · replay of match %d" % (match_index + 1)
		"finale":
			t += " · CHAMPIONSHIP round %d of %d" % [int(ctx.get("round", 0)) + 1, GameState.finale().get("rounds", []).size()]
		_:
			t += " · match %d of %d" % [match_index + 1, GameState.match_count(heroine_id)]
	var pu: Array = ctx.get("powerups", [])
	if not pu.is_empty():
		var names := []
		for pid in pu:
			names.append(String(GameState.powerup(pid).get("name", pid)))
		t += "\n" + ", ".join(names)
	return t


func _restart() -> void:
	# A restart keeps the match type but not the power-ups (they were spent).
	var c := ctx.duplicate()
	c["powerups"] = []
	main.play_match(heroine_id, match_index, c)


func _build_pause() -> void:
	pause_layer = ColorRect.new()
	(pause_layer as ColorRect).color = Color(0, 0, 0, 0.6)
	UI.fill(pause_layer)
	pause_layer.visible = false
	add_child(pause_layer)
	var c := CenterContainer.new()
	UI.fill(c)
	pause_layer.add_child(c)
	var p := UI.panel(UI.PANEL, 18, UI.PINK)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(340, 0)
	p.add_child(v)
	v.add_child(UI.label("Paused", 34, UI.PINK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.button("Resume", _toggle_pause))
	v.add_child(UI.button("Restart match", _restart, 22, UI.CYAN))
	v.add_child(UI.button("Forfeit to roster", func(): main.forfeit(ctx), 22, UI.LINE))


func _toggle_pause() -> void:
	if ending >= 0.0:
		return
	paused = not paused
	pause_layer.visible = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if paused:
		(pause_layer.get_child(0).get_child(0).get_child(0).get_child(1) as Button).grab_focus()


var _last_power_ms := -1000


func _try_arm() -> void:
	if paused or countdown > 0.0 or ending >= 0.0:
		return
	# A tap on SMASH arrives twice on touch screens (touch + emulated click):
	# without this the magnet would switch on and straight off again.
	var now := Time.get_ticks_msec()
	if now - _last_power_ms < 200:
		return
	_last_power_ms = now
	rules.use_power()


# ---------------------------------------------------------------- input

func to_table(screen_pos: Vector2) -> Vector2:
	return table.screen_to_sim(screen_pos - TABLE_POS, rules.sim.paddle(0).target)


func _on_table(pos: Vector2) -> bool:
	return Rect2(TABLE_POS, VIEW_SIZE).grow(20).has_point(pos)


func _toggle_view() -> void:
	table.toggle_view()
	view_btn.text = table.view_name()


func _input(e: InputEvent) -> void:
	if paused:
		if e.is_action_pressed("ui_cancel"):
			_toggle_pause()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		use_keys = false
		rules.sim.paddle(0).target = to_table(e.position)
	elif e is InputEventScreenTouch:
		# Touch: the first finger on the table steers the paddle; a tap on
		# SMASH, or a second finger anywhere on the table, arms the smash.
		use_keys = false
		var on_table: bool = _on_table(e.position)
		if e.pressed:
			if smash_btn.get_global_rect().has_point(e.position):
				_try_arm()
			elif on_table and _drag_idx < 0:
				_drag_idx = e.index
				rules.sim.paddle(0).target = to_table(e.position)
			elif on_table:
				_try_arm()
		elif e.index == _drag_idx:
			_drag_idx = -1
	elif e is InputEventScreenDrag:
		use_keys = false
		if e.index == _drag_idx or (_drag_idx < 0 and _on_table(e.position)):
			_drag_idx = e.index
			rules.sim.paddle(0).target = to_table(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not _touch:
		if Rect2(TABLE_POS, VIEW_SIZE).has_point(e.position):
			_try_arm()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		_try_arm()
	elif e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_V, KEY_C, KEY_TAB]) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK):
		_toggle_view()
		get_viewport().set_input_as_handled()
	elif (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A):
		_try_arm()
		get_viewport().set_input_as_handled()



func _key_vector() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.2:
		v += joy
	return v.limit_length(1.0)


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	if paused:
		return
	if countdown > 0.0:
		countdown -= delta
		if countdown <= 0.0:
			_banner("GO!", UI.GOLD)
		# Your paddle follows you during the countdown, and pushes the puck
		# aside rather than sliding through it.
		rules.sim.step_frozen(delta)
		return
	var kv := table.key_dir(_key_vector())
	if kv != Vector2.ZERO:
		use_keys = true
	if use_keys:
		var me: PuckSim.Paddle = rules.sim.paddle(0)
		me.target = me.pos + kv * 220.0
	if autoplay:
		if _bot == null:
			_bot = AIBrain.new()
			_bot.side = 0
			_bot.setup(5)
		_bot.think(rules.sim, delta)
	rules.step(delta)
	for e in rules.events:
		_on_event(e)
	rules.events.clear()
	if ending >= 0.0:
		ending -= delta
		if ending < 0.0:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			main.match_finished(heroine_id, match_index, rules.player_won, rules, ctx)


func _process(_d: float) -> void:
	if bubble_t > 0.0:
		bubble_t -= _d
		if bubble_t <= 0.0:
			bubble.visible = false
	var a: int = rules.sim.paddle(0).score
	var b: int = rules.sim.paddle(1).score
	score_lbl.text = "YOU  %d : %d  %s" % [a, b, UI.first_name(heroine_id).to_upper()]
	var me: PuckSim.Paddle = rules.sim.paddle(0)
	var her: PuckSim.Paddle = rules.sim.paddle(1)
	my_bar.value = me.heat
	her_bar.value = her.heat
	var sim := rules.sim
	var need := MatchRules.STICKY_COST if me.power_kind == "sticky" else PuckSim.HEAT_MAX
	smash_btn.disabled = me.heat < need and not me.armed and sim.magnet_left <= 0.0 and not sim.magnet_hold
	if sim.magnet_hold:
		smash_btn.text = "LAUNCH!"
	elif sim.sticky_left > 0.0:
		smash_btn.text = "STICKY %.1f" % sim.sticky_left
	elif sim.magnet_left > 0.0:
		smash_btn.text = "LET GO" if sim.magnet_hold else "MAGNET %.1f" % sim.magnet_left
	elif sim.slow_left > 0.0:
		smash_btn.text = "SLOW %.1f" % sim.slow_left
	else:
		smash_btn.text = "ARMED!" if me.armed else _shot_name().to_upper()
	if countdown > 0.0:
		hint_lbl.text = "Get ready... %d" % int(ceil(countdown - 0.2))
	elif rules.sim.magnet_hold:
		hint_lbl.text = "The puck is stuck to your paddle. Line up, then press Space (or LAUNCH) to fire it at her goal."
	elif rules.sim.sticky_left > 0.0:
		hint_lbl.text = "Sticky paddle! Touch the puck to catch it."
	elif rules.sim.burnout_left > 0.0:
		hint_lbl.text = ("BURNOUT: her goal is wide open and yours is tiny. Shoot now!" if rules.sim.burnout_side == 0 else "%s's BURNOUT: your goal is huge and hers is tiny for a few seconds. Defend!" % UI.first_name(heroine_id))
	elif rules.sim.swerve_window > 0.0:
		hint_lbl.text = "LAST ROUND: hands off Space! Pressing it now swerves the puck into YOUR goal."
	elif rules.sim.vanish_left > 0.0:
		hint_lbl.text = "OUT OF SIGHT: the puck is invisible. Remember its line." if rules.sim.vanish_side == 1 else "OUT OF SIGHT: she can't see it either. Shoot!"
	elif rules.sim.hex_left[0] > 0.0:
		hint_lbl.text = "HEXED: your paddle is slow and heavy. Stay in front of your goal."
	elif rules.sim.hex_left[1] > 0.0:
		hint_lbl.text = "HEX: her paddle is slow. Attack now!"
	elif not rules.sim.decoys.is_empty() and rules.sim.decoy_owner == 1:
		hint_lbl.text = "GHOST PUCKS: only one is real. Fakes pop when you touch them."
	elif rules.sim.intercept_left[1] > 0.0:
		hint_lbl.text = "FLASH STEP: she snaps behind anything on her side. Keep it on yours."
	elif rules.sim.intercept_left[0] > 0.0:
		hint_lbl.text = "FLASH STEP: your paddle snaps behind the puck on your side."
	elif rules.sim.recall_side == 1 or rules.sim.her_hold > 0.0:
		hint_lbl.text = "The puck is going back to her paddle. Get between it and your goal!"
	elif rules.sim.repel_left[0] > 0.0:
		hint_lbl.text = "REPEL: the puck is batted away from your paddle."
	elif rules.sim.magnet_left > 0.0:
		hint_lbl.text = "Magnet on: the puck is pulled to your paddle while it's on your side."
	elif rules.sim.slow_left > 0.0:
		hint_lbl.text = "Slow-mo: the puck and her paddle crawl, you don't."
	elif me.armed:
		hint_lbl.text = ("Smash armed: your next hit flies at top speed." if rules.sim.paddle(0).power_kind == "smash" else "%s armed: your next touch fires it at her goal." % _shot_name()) + " Score with it to take a whole layer."
	elif me.power_kind == "sticky" and me.heat >= MatchRules.STICKY_COST:
		hint_lbl.text = "Sticky ready: press Space, click the table, or tap STICKY. Catch the puck, then Space again to launch."
	elif me.heat >= PuckSim.HEAT_MAX and (me.power_kind in ["magnet", "slowmo"] or me.power_kind in PuckSim.INSTANT_KINDS):
		hint_lbl.text = "Heat full! Press Space, click the table, or tap %s to use it." % _shot_name().to_upper()
	elif me.heat >= PuckSim.HEAT_MAX:
		hint_lbl.text = "Heat full! Click the table, press Space / A, or tap SMASH to arm a power smash."
	elif her.armed:
		hint_lbl.text = "%s armed her %s. %s" % [UI.first_name(heroine_id), String(_h.get("signature_name", "")), String(_h.get("signature_tip", ""))]
	elif String(_h.get("passive_name", "")) != "":
		hint_lbl.text = "%s: %s" % [String(_h.get("passive_name", "")).to_upper(), String(_h.get("passive_tip", ""))]
	else:
		hint_lbl.text = "Hits, saves and goals build Heat. Bank shots off the wall build it fastest."
	# Hide the system cursor over the table: your paddle is the cursor.
	var over := Rect2(TABLE_POS, VIEW_SIZE).has_point(get_local_mouse_position())
	var want := Input.MOUSE_MODE_HIDDEN if over and not paused and ending < 0.0 else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want and DisplayServer.get_name() != "headless":
		Input.mouse_mode = want


func _on_event(e: Dictionary) -> void:
	var her_name := UI.first_name(heroine_id)
	var sig := String(_h.get("signature_name", ""))
	match String(e.kind):
		"hit":
			SFX.play("hit", clampf(0.7 + float(e.speed) / 2000.0, 0.7, 1.6))
		"wall":
			SFX.play("wall")
		"armed":
			if String(e.get("power", "")) == "burnout":
				if e.side == 1:
					_banner("%s hits BURNOUT! Your goal grows, hers shrinks." % her_name, UI.hcolor(heroine_id), 2.2)
					SFX.play("warn")
					_bark("signature")
				else:
					_banner("BURNOUT! Her goal is wide open.", UI.GOLD, 2.2)
			elif e.get("instant", false):
				var pname := _power_label(String(e.get("power", "")))
				if e.side == 1:
					_banner("%s uses %s!" % [her_name, pname], UI.hcolor(heroine_id), 1.8)
					SFX.play("warn")
					_bark("signature")
				else:
					_banner(pname, UI.GOLD, 1.4)
			elif e.side == 1:
				_banner("%s readies %s!" % [her_name, sig.to_upper()], UI.hcolor(heroine_id))
				SFX.play("warn")
				_bark("signature")
			else:
				_banner("%s ARMED" % _shot_name().to_upper(), UI.GOLD)
		"power_shot":
			SFX.play("smash")
		"sticky_on":
			_banner("STICKY", UI.PINK, 0.9)
		"burnout_end":
			_banner("Goals back to normal", UI.INK_SOFT, 1.0)
		"magnet_on":
			_banner("MAGNET", UI.PINK, 1.0)
		"magnet_catch":
			SFX.play("hit", 0.6)
		"slow_on":
			_banner("SLOW-MO", UI.CYAN, 1.0)
		"stutter":
			SFX.play("warn")
		"swerve":
			SFX.play("warn")
		"knocked":
			SFX.play("wall", 0.6)
			if e.side == 0 and e.get("strong", false):
				_banner("POWER STRIKE! Your paddle got blown back.", UI.hcolor(heroine_id), 1.2)
		"decoy_pop":
			SFX.play("hit", 1.5)
		"power_saved":
			if e.side == 0:
				_banner("Blocked her %s! +Heat" % sig, UI.CYAN)
		"save":
			pass
		"second_wind":
			_banner("SECOND WIND! Heat full.", UI.GOLD)
		"flustered":
			_banner("Her %s went in. Your Heat drained." % sig, UI.BAD)
		"goal":
			if e.scorer == 0:
				SFX.play("goal")
				_bark("your_goal")
				if e.power:
					_banner("SMASH GOAL!", UI.GOLD)
				elif e.bank:
					_banner("BANK SHOT GOAL!", UI.CYAN)
				elif e.own_goal:
					_banner("Own goal! Thanks, %s." % her_name, UI.CYAN)
				else:
					_banner("GOAL!", UI.CYAN)
			else:
				SFX.play("goal_against")
				_bark("her_goal")
				_banner("%s scores" % her_name, UI.hcolor(heroine_id))
			_refresh_side()
		"strip":
			var stage := int(e.stage)
			var L: Dictionary = _h.get("layers", [])[stage - 1]
			_banner("%s off! %s" % [String(L.get("name", "")), String(L.get("effect", ""))], UI.PINK, 2.6)
			portrait.set_stage(stage)
			_bark("strip%d" % stage)
			portrait.flash = 0.6
			rules.sim.paused = maxf(rules.sim.paused, 2.2)
			SFX.play("strip")
			_refresh_side()
		"match_over":
			ending = 2.0
			if e.won:
				_banner("YOU WIN!", UI.GOLD, 2.5)
				SFX.play("win")
			else:
				_banner("%s wins this one" % her_name, UI.BAD, 2.5)
				SFX.play("lose")


func _power_label(kind: String) -> String:
	match kind:
		"twin_pull":
			return "LUX'S PULL"
		"twin_push":
			return "NYX'S PUSH"
		"burnout":
			return "BURNOUT"
		"swerve":
			return "LAST ROUND"
		"vanish":
			return "OUT OF SIGHT"
		"recall":
			return "COME BACK"
		"repel":
			return "REPEL"
		"hex":
			return "HEX"
		"intercept":
			return "FLASH STEP"
	return kind.to_upper()


func _shot_name() -> String:
	var k: String = rules.sim.paddle(0).power_kind
	for sh in GameState.shots():
		if sh["kind"] == k:
			return String(sh["name"])
	return "Smash"


func _refresh_side() -> void:
	for c in composure_box.get_children():
		c.queue_free()
	var col := UI.hcolor(heroine_id)
	if rules.layers_lost >= rules.layer_count:
		composure_box.add_child(UI.label("none left", 16, UI.INK_SOFT))
	else:
		for i in rules.composure_per_layer:
			var full := i < rules.composure
			if ArtAssets.icon("heart_full"):
				composure_box.add_child(UI.icon_rect("heart_full" if full else "heart_empty", 30))
			else:
				composure_box.add_child(UI.label("♥" if full else "♡", 20, col if full else UI.LINE))
	for i in layer_rows.size():
		var off := i < rules.layers_lost
		var n: Label = layer_rows[i][0]
		var ef: Label = layer_rows[i][1]
		n.add_theme_color_override("font_color", UI.LINE if off else UI.INK)
		ef.add_theme_color_override("font_color", UI.GOOD if off else UI.INK_SOFT)
		var base := String(_h["layers"][i].get("name", ""))
		n.text = ("✗ " + base) if off else base


func _banner(text: String, color: Color, life: float = 1.6) -> void:
	var l := UI.label(text, 34, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	banners.add_child(l)
	while banners.get_child_count() > 3:
		banners.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(life)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
