## MatchScreen.gd: one air hockey match.
##
## Layout (1280x800): score bar on top, the table across the whole width, your
## Heat meter and the SMASH button along the bottom. Her card (portrait at her
## current strip stage, outfit layers, Composure pips, her signature meter) is
## in the pause menu.
class_name MatchScreen
extends Control

## Layout for a 1280x800 screen; wider screens widen the table (see _layout).
var TABLE_POS := Vector2(24, 92)
## The 3D table's on-screen box (Table3D draws into it).
var VIEW_SIZE := Vector2(1232, 590)
## Extra width beyond 16:10, and the vertical offset on taller screens.
var wide := 0.0
var off_y := 0.0
## Portrait phones: the table stands on end (your goal at the bottom), and in
## the pause menu her card is a strip above the buttons.
var tall := false
var _rebuilding := false
## The joke open-world HUD (first story match against Mila only).
var owhud: OpenWorldHUD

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
## The twins: Nyx's own meter under Lux's.
var twin_bar: ProgressBar = null
## Her power meter over the table, on screen all match: one row per meter,
## [row, bar, name label].
var her_meter: PanelContainer
var her_rows: Array = []
var her_sig_lbl: Label
var my_bar: ProgressBar
var smash_btn: Button
var hint_lbl: Label
var _calm_t := 0.0  # seconds of play, for the idle tips
var banners: VBoxContainer
var pause_layer: Control
var resume_btn: Button
var bubble: PanelContainer
var bubble_lbl: Label
var bubble_t := 0.0
var _bark_i := 0

## Seconds the table is frozen on a hard hit.
var _hitstop := 0.0
## A clean goal stops the match for a moment while her picture changes. The
## events after it (YOU WIN!) wait until it is over.
const RIP_SECONDS := 1.9
const RIP_SWAP := 0.5  # seconds in: the flash, and the next picture
var _rip_t := 0.0
var _rip_swapped := false
var _rip_from := 0
var _rip_held: Array = []
var rip_layer: ColorRect
var rip_frame: PanelContainer
var rip_pic: HeroinePortrait
var rip_flash: ColorRect
## Where the puck crossed the goal line (the sim respots it at once).
var _last_puck_y := PuckSim.H * 0.5
var _edge: ColorRect
## The power-ups in play, as icons in the top bar.
var boosts: HBoxContainer

var countdown := 3.2
var paused := false
var ending := -1.0
var use_keys := false
## Touch screens: which finger steers, and whether to ignore emulated clicks
## (on a phone every touch is also a click, which would arm the smash).
var _drag_idx := -1
var _touch := GameState.touch_ui()
## Mobile: a floating joystick (appears under the thumb) steers the paddle.
var joy: Joystick
var power_pad: Button
var _joy_idx := -1
## Slide steering: where the steering finger was last.
var _slide_last := Vector2.ZERO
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
	_build_ui()
	_announce_passive()
	_maybe_tutorial()
	BugReport.opened.connect(_on_report_opened)


## The report window stops the game; leave the match paused behind it so it
## doesn't run on the moment the window closes.
func _on_report_opened() -> void:
	if not paused and not _rebuilding:
		_toggle_pause()


## Her passive is stronger than last time: say so while the match counts in.
func _announce_passive() -> void:
	if GameState.passive_growth(heroine_id, match_index) == "":
		return
	var level: String = ["I", "II", "III"][clampi(match_index, 0, 2)]
	_banner("%s %s" % [String(_h["passive_name"]).to_upper(), level], UI.hcolor(heroine_id), countdown, "passives/" + String(_h["passive"]))


## First time on the table: the paged tutorial, before the countdown.
func _maybe_tutorial() -> void:
	if GameState.tutorial_seen or autoplay:
		return
	_rebuilding = true
	var tut := TutorialPanel.new()
	tut.closed.connect(func(): _rebuilding = false)
	add_child(tut)


## The phone turned mid-match: throw the widgets away and build them again
## for the new shape. The match itself (rules, score, puck) carries on.
func relayout() -> void:
	for c in get_children():
		remove_child(c)
		if c != owhud:
			c.queue_free()
	layer_rows = []
	joy = null
	power_pad = null
	boosts = null
	_joy_idx = -1
	_drag_idx = -1
	_rebuilding = true
	await get_tree().process_frame
	_build_ui()
	portrait.set_stage(rules.layers_lost)
	if rules.clean_on:
		portrait.set_rip(rules.clean_stage)
		_show_rip()
	_rebuilding = false
	pause_layer.visible = paused
	_maybe_tutorial()


func _build_ui() -> void:
	var vs := get_viewport_rect().size
	tall = vs.y > vs.x * 1.05
	wide = maxf(0.0, vs.x - 1280.0)
	off_y = maxf(0.0, (vs.y - 800.0) * 0.5)
	TABLE_POS = Vector2(24, 92 + off_y)
	VIEW_SIZE = Vector2(1232 + wide, 590)
	if tall:
		wide = vs.x - 1280.0
		off_y = 0.0
		TABLE_POS = Vector2(16, 134)  # leaves her a line to talk on
		VIEW_SIZE = Vector2(vs.x - 32.0, vs.y - TABLE_POS.y - 112.0)
	add_child(UI.background())
	_build_top()
	table = Table3D.new()
	table.screen = self
	table.position = TABLE_POS
	table.size = VIEW_SIZE
	add_child(table)
	_edge = ColorRect.new()
	_edge.position = TABLE_POS
	_edge.size = VIEW_SIZE
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var em := ShaderMaterial.new()
	em.shader = TableFX.shader(EDGE_CODE)
	_edge.material = em
	_edge.visible = false
	add_child(_edge)
	_build_her_meter()
	banners = VBoxContainer.new()
	# Portrait: over the empty floor behind the table.
	banners.position = TABLE_POS + Vector2(0, 50 if not tall else VIEW_SIZE.y * 0.17)
	banners.size = Vector2(VIEW_SIZE.x, 200)
	banners.alignment = BoxContainer.ALIGNMENT_BEGIN
	banners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banners)
	_build_bubble()
	_build_bottom()
	if heroine_id == "mila" and match_index == 0 and String(ctx.get("mode", "story")) == "story" and not autoplay:
		if owhud == null:
			owhud = OpenWorldHUD.new()
			owhud.screen = self
		owhud.area = Rect2(TABLE_POS, VIEW_SIZE)
		if tall:
			# Upright, her meter runs across the top of the view.
			owhud.area = owhud.area.grow_side(SIDE_TOP, -52.0)
		add_child(owhud)
	if rules.clean_on:
		_build_rip()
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
	bar.position = Vector2(24, 14 + off_y) if not tall else Vector2(16, 10)
	bar.size = Vector2(1232 + wide, 60) if not tall else Vector2(get_viewport_rect().size.x - 32.0, 60)
	bar.add_theme_constant_override("separation", 20)
	add_child(bar)
	score_lbl = UI.label("", 40, UI.INK)
	bar.add_child(score_lbl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	target_lbl = UI.label(_mode_text(), 20, UI.INK_SOFT)
	target_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not tall:
		bar.add_child(target_lbl)
		boosts = HBoxContainer.new()
		boosts.add_theme_constant_override("separation", 4)
		for pid in ctx.get("powerups", []):
			var info := GameState.powerup(pid)
			var bi := UI.icon_rect("powerups/" + String(info.get("icon", pid)), 44)
			InfoTip.attach(bi, "powerups/" + String(info.get("icon", pid)), String(info.get("name", pid)), "Your power-up for this match.", String(info.get("desc", "")))
			boosts.add_child(bi)
		boosts.visible = boosts.get_child_count() > 0
		bar.add_child(boosts)
	view_btn = UI.button("VIEW", _toggle_view, 18, UI.CYAN, "view")
	view_btn.focus_mode = Control.FOCUS_NONE
	view_btn.tooltip_text = "Switch between top view and player view (V)"
	bar.add_child(view_btn)
	var pause_btn := UI.button("Pause", _toggle_pause, 18, UI.LINE, "pause")
	pause_btn.focus_mode = Control.FOCUS_NONE
	bar.add_child(pause_btn)


## Her power meter, in the top left corner of the table (right across it on
## upright phones). The twins have one each. On wide screens it is one slim
## line that stays on the rail, so the top view never loses the puck under it.
func _build_her_meter() -> void:
	her_rows = []
	her_meter = UI.panel(Color(UI.BG, 0.9), 8, UI.hcolor(heroine_id))
	var st := (her_meter.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	st.set_content_margin_all(4 if tall else 1)
	st.content_margin_left = 8
	st.content_margin_right = 10
	st.border_width_top = 1
	st.shadow_size = 0
	her_meter.add_theme_stylebox_override("panel", st)
	her_meter.position = TABLE_POS + (Vector2(8, 6) if tall else Vector2.ZERO)
	her_meter.custom_minimum_size = Vector2(VIEW_SIZE.x - 16.0 if tall else 336.0 if rules.twin == null else 520.0, 0)
	var v := BoxContainer.new()
	v.vertical = tall
	v.add_theme_constant_override("separation", 4 if tall else 18)
	her_meter.add_child(v)
	var meters := [["powers/" + String(_h.get("signature", "")), String(_h.get("signature_name", "")), UI.hcolor(heroine_id)]]
	if rules.twin != null:
		meters = [["powers/twin_pull", "Lux · Pull", UI.LUX], ["powers/twin_push", "Nyx · Push", UI.NYX_LIGHT]]
	for m in meters:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(row)
		row.add_child(UI.icon_rect(m[0], 26 if tall else 24))
		var n := UI.heading(m[1], 17 if tall else 16, m[2])
		n.custom_minimum_size = Vector2(118 if rules.twin == null else 78, 0)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
		var b := _bar(m[2]) if m[2] != UI.NYX_LIGHT else _nyx_bar()
		b.custom_minimum_size = Vector2(80, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		her_rows.append([row, b, n])
	InfoTip.ignore_mouse(her_meter)
	add_child(her_meter)


## Her card, shown in the pause menu.
func _build_card() -> Control:
	var col := UI.hcolor(heroine_id)
	var p := UI.panel(UI.PANEL, 16, col)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	portrait = HeroinePortrait.new(heroine_id, 0, "stage")
	portrait.custom_minimum_size = Vector2(322, 440)
	if rules.clean_on:
		portrait.rip = 0
	if tall:
		# A strip: her picture left, the rest beside it.
		p.custom_minimum_size = Vector2(get_viewport_rect().size.x - 32.0, 210)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		p.add_child(h)
		portrait.custom_minimum_size = Vector2(150, 184)
		h.add_child(portrait)
		v.add_theme_constant_override("separation", 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UI.label(String(_h.get("name", "")), 24, col))
	else:
		p.add_child(v)
		v.add_child(UI.label(String(_h.get("name", "")), 26, col))
		v.add_child(portrait)
	var crow := HBoxContainer.new()
	crow.add_child(UI.label("Composure ", 17, UI.INK_SOFT))
	composure_box = HBoxContainer.new()
	composure_box.add_theme_constant_override("separation", 4)
	crow.add_child(composure_box)
	v.add_child(crow)
	# Her outfit as one compact row of names; what each layer does is in
	# the tooltip, and shows up in the row once that layer is off.
	var lrow := HFlowContainer.new()
	lrow.add_theme_constant_override("h_separation", 14)
	v.add_child(lrow)
	for L in _h.get("layers", []):
		var n := UI.label(String(L.get("name", "")), 16, UI.INK)
		n.tooltip_text = String(L.get("effect", ""))
		n.mouse_filter = Control.MOUSE_FILTER_PASS
		lrow.add_child(n)
		var e := UI.label("", 14, UI.GOOD)
		e.visible = false
		layer_rows.append([n, e])
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6 if not tall else 2)
	v.add_child(sp)
	var kit := HBoxContainer.new()
	kit.add_theme_constant_override("separation", 8)
	v.add_child(kit)
	for r: Control in UI.her_icons(heroine_id, 48 if not tall else 34):
		kit.add_child(r)
	her_sig_lbl = UI.label("Signature: %s" % String(_h.get("signature_name", "")), 18, col)
	her_sig_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kit.add_child(her_sig_lbl)
	her_bar = _bar(col if rules.twin == null else UI.LUX)
	twin_bar = null
	if rules.twin != null:
		# Two meters: Lux fires Pull, Nyx fires Push.
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		v.add_child(hb)
		var l1 := UI.label("Lux · Pull", 14, UI.LUX)
		l1.custom_minimum_size = Vector2(84, 0)
		hb.add_child(UI.icon_rect("powers/twin_pull", 26))
		hb.add_child(l1)
		her_bar.custom_minimum_size.x = 194.0
		her_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(her_bar)
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 8)
		v.add_child(hb2)
		var l2 := UI.label("Nyx · Push", 14, UI.NYX_LIGHT)
		l2.custom_minimum_size = Vector2(84, 0)
		hb2.add_child(UI.icon_rect("powers/twin_push", 26))
		hb2.add_child(l2)
		twin_bar = _nyx_bar()
		twin_bar.custom_minimum_size.x = 194.0
		twin_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb2.add_child(twin_bar)
	else:
		v.add_child(her_bar)
	her_sig_lbl.tooltip_text = String(_h.get("signature_tip", ""))
	her_sig_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


## What she says: taunts, reactions, strip lines. It sits in the score bar, or
## just under it on upright phones, so it never covers the puck.
const BUBBLE_X := 350.0


func _build_bubble() -> void:
	bubble = UI.panel(Color(UI.BG, 0.92), 12, UI.hcolor(heroine_id))
	bubble.position = Vector2(BUBBLE_X, 10 + off_y) if not tall else Vector2(16, 78)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.visible = false
	add_child(bubble)
	bubble_lbl = UI.wrap_label("", 17, UI.INK)
	bubble.add_child(bubble_lbl)


## The room between the score and the match text. When a cup's text leaves too
## little, she talks over it.
func _bubble_w() -> float:
	if tall:
		return get_viewport_rect().size.x - 32.0
	var free := target_lbl.global_position.x - 16.0 - BUBBLE_X
	return free if free >= 300.0 else view_btn.global_position.x - 16.0 - BUBBLE_X


func _bark(key: String) -> void:
	var tier := "hostile" if match_index < 1 else "warm"
	var set_: Dictionary = _h.get("barks", {}).get(tier, {})
	var line = set_.get(key, "")
	if line is Array:
		if line.is_empty():
			return
		line = line[_bark_i % line.size()]
		_bark_i += 1
	if String(line) == "":
		return
	bubble_lbl.text = "%s: \"%s\"" % [UI.first_name(heroine_id), UI.clean(String(line))]
	var w := _bubble_w()
	bubble_lbl.custom_minimum_size.x = w - 28.0
	bubble.custom_minimum_size.x = w
	bubble.visible = true
	bubble.size = Vector2(w, 0)
	target_lbl.modulate.a = 0.0 if not tall and bubble.get_rect().end.x > target_lbl.global_position.x else 1.0
	if boosts != null:
		boosts.modulate.a = target_lbl.modulate.a
	bubble_t = 2.8


func _build_bottom() -> void:
	var p := UI.panel(UI.PANEL, 16, UI.CYAN)
	p.position = Vector2(24, TABLE_POS.y + VIEW_SIZE.y + 8.0)
	p.size = Vector2(1232 + wide, 800.0 + off_y - p.position.y - 10.0)
	if tall:
		p.position.x = 16.0
		p.size = Vector2(VIEW_SIZE.x, get_viewport_rect().size.y - p.position.y - 10.0)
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
	my_bar = _bar(UI.CYAN)
	my_bar.custom_minimum_size = Vector2(560 if not tall else 380, 20)
	left.add_child(my_bar)
	smash_btn = UI.button("SMASH", _try_arm, 20, UI.GOLD)
	smash_btn.custom_minimum_size = Vector2(200, 48)
	smash_btn.focus_mode = Control.FOCUS_NONE
	smash_btn.icon = ArtAssets.power_icon(rules.sim.paddle(0).power_kind)
	smash_btn.add_theme_constant_override("icon_max_width", 42)
	row.add_child(smash_btn)
	hint_lbl = UI.wrap_label("", 14 if _touch else 16, UI.INK_SOFT)
	left.add_child(hint_lbl)
	if _touch or OS.has_feature("mobile"):
		_build_touch_controls()
		# The round POWER pad does the same job: one button is enough.
		smash_btn.modulate.a = 0.0
		smash_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Touch screens: a floating joystick that appears wherever your thumb
## lands (anywhere but the buttons) and vanishes when you lift it, plus a
## big round power button over the right side at thumb height. With slide
## steering the joystick stays hidden and the finger moves the paddle itself.
func _build_touch_controls() -> void:
	joy = Joystick.new()
	joy.position = Vector2.ZERO
	joy.size = get_viewport_rect().size
	add_child(joy)
	power_pad = UI.button("POWER", _try_arm, 24, UI.GOLD)
	power_pad.focus_mode = Control.FOCUS_NONE
	power_pad.custom_minimum_size = Vector2(190, 190)
	power_pad.size = Vector2(190, 190)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UI.GOLD, 0.18)
	sb.border_color = UI.GOLD
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(95)
	for st in ["normal", "hover", "pressed", "focus"]:
		power_pad.add_theme_stylebox_override(st, sb)
	var sbd := sb.duplicate() as StyleBoxFlat
	sbd.bg_color = Color(UI.LINE, 0.12)
	sbd.border_color = Color(UI.LINE, 0.6)
	power_pad.add_theme_stylebox_override("disabled", sbd)
	power_pad.icon = ArtAssets.power_icon(rules.sim.paddle(0).power_kind)
	power_pad.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_pad.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	power_pad.add_theme_constant_override("icon_max_width", 92)
	power_pad.position = Vector2(TABLE_POS.x + VIEW_SIZE.x - 190.0 - 24.0, TABLE_POS.y + VIEW_SIZE.y * 0.5 - 40.0)
	if tall:
		power_pad.position = Vector2(TABLE_POS.x + VIEW_SIZE.x - 190.0 - 16.0, TABLE_POS.y + VIEW_SIZE.y - 190.0 - 150.0)
	add_child(power_pad)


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


## Nyx's meter fills near-black, with a light outline so it shows on the dark bar.
func _nyx_bar() -> ProgressBar:
	var b := _bar(UI.NYX)
	var f := UI.box(UI.NYX.lightened(0.2), 8, UI.NYX_LIGHT, 2)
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
	return t


func _restart() -> void:
	# A restart keeps the match type but not the power-ups (they were spent).
	var c := ctx.duplicate()
	c["powerups"] = []
	main.play_match(heroine_id, match_index, c)


func _build_pause() -> void:
	pause_layer = ColorRect.new()
	(pause_layer as ColorRect).color = Color(0, 0, 0, 0.6)
	# This screen has no size of its own: cover the window, or the menu ends up
	# in the top-left corner.
	pause_layer.size = get_viewport_rect().size
	pause_layer.visible = false
	add_child(pause_layer)
	var c := CenterContainer.new()
	UI.fill(c)
	pause_layer.add_child(c)
	# Her card next to the buttons, or above them on upright phones.
	var both := BoxContainer.new()
	both.vertical = tall
	both.add_theme_constant_override("separation", 20)
	c.add_child(both)
	both.add_child(_build_card())
	var p := UI.panel(UI.PANEL, 18, UI.PINK)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	both.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(340, 0)
	p.add_child(v)
	v.add_child(UI.label("Paused", 34, UI.PINK, HORIZONTAL_ALIGNMENT_CENTER))
	resume_btn = UI.button("Resume", _toggle_pause, 22, UI.PINK, "play")
	v.add_child(resume_btn)
	v.add_child(UI.button("Restart match", _restart, 22, UI.CYAN, "restart"))
	if _touch or OS.has_feature("mobile"):
		var tc := UI.button(GameState.touch_control_text(), func(): pass, 22, UI.GOLD, "touch")
		tc.pressed.connect(func():
			GameState.toggle_touch_control()
			tc.text = GameState.touch_control_text()
			if rules.touch_ease:
				# She only slows down for the joystick, which sets this again.
				rules.touch_ease = false
				rules.apply_her(rules.layers_lost))
		v.add_child(tc)
	if BugReport.enabled():
		v.add_child(UI.button("Report a problem", BugReport.open, 22, UI.GOLD, "talk"))
	v.add_child(UI.button("Forfeit to roster", func(): main.forfeit(ctx), 22, UI.LINE, "exit"))


func _toggle_pause() -> void:
	if ending >= 0.0:
		return
	paused = not paused
	pause_layer.visible = paused
	# Let go: a finger lifted while paused is never reported.
	_joy_idx = -1
	if joy != null:
		joy.release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if paused:
		resume_btn.grab_focus()


## Alt-Tab on a computer pauses the match.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and GameState.is_desktop() and is_inside_tree() and not _rebuilding and not paused and not autoplay:
		_toggle_pause()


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
	if rules.use_power() and owhud:
		owhud.power_used()


# ---------------------------------------------------------------- input

func to_table(screen_pos: Vector2) -> Vector2:
	return table.screen_to_sim(screen_pos - TABLE_POS, rules.sim.paddle(0).target)


func _on_table(pos: Vector2) -> bool:
	return Rect2(TABLE_POS, VIEW_SIZE).grow(20).has_point(pos)


func _toggle_view() -> void:
	table.toggle_view()
	if owhud:
		owhud.viewpoint()
	view_btn.text = table.view_name()


func _input(e: InputEvent) -> void:
	if _rebuilding:
		return
	if paused:
		if e.is_action_pressed("ui_cancel"):
			_toggle_pause()
			get_viewport().set_input_as_handled()
		return
	if joy != null and _joy_input(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		# Touch screens also send mouse moves: only the table steers.
		if _touch or joy != null:
			return
		use_keys = false
		rules.sim.paddle(0).target = to_table(e.position)
	elif e is InputEventScreenTouch:
		# Touch: the first finger on the table steers the paddle; a tap on
		# SMASH, or a second finger anywhere on the table, arms the smash.
		use_keys = false
		var on_table: bool = _on_table(e.position)
		if e.pressed:
			if smash_btn.get_global_rect().has_point(e.position) or (power_pad != null and power_pad.get_global_rect().has_point(e.position)):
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



## Steering touches (joystick or slide): the finger that starts steering keeps
## it until it lifts. Returns true when the event belonged to steering.
func _joy_input(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		if e.pressed and _joy_blocked(e.position):
			return false
		if e.pressed and _joy_idx < 0:
			_joy_idx = e.index
			if GameState.touch_control == "slide":
				_slide_start(e.position)
			else:
				joy.press(e.position)
			return true
		if not e.pressed and e.index == _joy_idx:
			_joy_idx = -1
			joy.release()
			return true
		# A second finger while steering: ignored (POWER has its own button).
		return true
	elif e is InputEventScreenDrag:
		if e.index == _joy_idx:
			if GameState.touch_control == "slide":
				_slide_to(e.position)
			else:
				joy.set_finger(e.position)
		return e.index == _joy_idx or not _joy_blocked(e.position)
	elif e is InputEventMouseButton or e is InputEventMouseMotion:
		# The mouse copies of touches: let the buttons have theirs.
		return not _joy_blocked(e.position)
	return false


## Slide steering: touching down moves nothing, the paddle waits for the finger
## to move, so you can lift it and start again anywhere.
func _slide_start(pos: Vector2) -> void:
	use_keys = false
	_slide_last = pos
	var me: PuckSim.Paddle = rules.sim.paddle(0)
	me.target = me.pos


func _slide_to(pos: Vector2) -> void:
	var move := (pos - _slide_last) * GameState.slide_speed
	_slide_last = pos
	use_keys = false
	var sim := rules.sim
	if sim.steer_side == 0 and sim.steer_left > 0.0:
		# Remote Control: the finger moves the point the puck flies to.
		sim.steer_target = table.slide_sim(sim.steer_target, move, Rect2(0, 0, PuckSim.W + 30.0, PuckSim.H))
		return
	var me: PuckSim.Paddle = sim.paddle(0)
	me.target = table.slide_sim(me.target, move, sim.reach(me))


## Points the joystick leaves alone: the POWER button and the top bar.
func _joy_blocked(p: Vector2) -> bool:
	if power_pad != null and power_pad.visible and power_pad.get_global_rect().grow(12.0).has_point(p):
		return true
	if view_btn != null and view_btn.get_parent() is Control and (view_btn.get_parent() as Control).get_global_rect().grow(8.0).has_point(p):
		return true
	if smash_btn != null and smash_btn.is_visible_in_tree() and smash_btn.get_global_rect().has_point(p):
		return true
	return false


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
	if _rebuilding:
		return
	if paused:
		return
	if countdown > 0.0:
		countdown -= delta
		if countdown <= 0.0:
			_banner("GO!", UI.GOLD, 0.6)
		# Your paddle follows you during the countdown, and pushes the puck
		# aside rather than sliding through it.
		rules.sim.step_frozen(delta)
		return
	var kv := table.key_dir((_key_vector() + (joy.value if joy != null else Vector2.ZERO)).limit_length(1.0))
	if kv != Vector2.ZERO:
		use_keys = true
	var me0: PuckSim.Paddle = rules.sim.paddle(0)
	if joy != null and joy.value != Vector2.ZERO:
		if not rules.touch_ease and GameState.joy_speed < 0.7:
			# The joystick is slower than a mouse: she matches your pace.
			rules.touch_ease = true
			rules.apply_her(rules.layers_lost)
		# Joystick: the push sets the speed (up to the Settings choice),
		# with gentler acceleration so it's easy to steer.
		me0.speed_scale = clampf(GameState.joy_speed * kv.length(), 0.08, 1.0)
		me0.target = me0.pos + kv.normalized() * 200.0
	else:
		me0.speed_scale = 1.0
		if use_keys:
			me0.target = me0.pos + kv * 220.0
	if rules.sim.steer_side == 0 and rules.sim.steer_left > 0.0:
		# Remote Control: your input flies the puck instead of the paddle.
		var sim := rules.sim
		if kv != Vector2.ZERO:
			sim.steer_target = sim.puck_pos + kv.normalized() * 320.0 * maxf(kv.length(), 0.4)
		elif joy != null and GameState.touch_control == "slide" and not use_keys:
			me0.target = me0.pos  # _slide_to moves the puck's point instead
		elif not use_keys and not _touch:
			sim.steer_target = me0.target
		else:
			sim.steer_target = sim.puck_pos
	if autoplay:
		if _bot == null:
			_bot = AIBrain.new()
			_bot.side = 0
			_bot.setup(5)
		_bot.think(rules.sim, delta)
	if _rip_t > 0.0:
		_rip_t -= delta
		_show_rip()
		if _rip_t <= 0.0:
			var held := _rip_held
			_rip_held = []
			_handle(held)
		return
	if _hitstop > 0.0:
		# A few still frames on the hardest hits, so they land.
		_hitstop -= delta
		return
	_last_puck_y = rules.sim.puck_pos.y
	rules.step(delta)
	var evs := rules.events.duplicate()
	rules.events.clear()
	_handle(evs)
	if ending >= 0.0:
		ending -= delta
		if ending < 0.0:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			main.match_finished(heroine_id, match_index, rules.player_won, rules, ctx)


func _handle(evs: Array) -> void:
	for i in evs.size():
		_on_event(evs[i])
		if String(evs[i].kind) == "rip":
			_rip_held = evs.slice(i + 1)
			return


func _process(_d: float) -> void:
	if _rebuilding:
		return
	if bubble_t > 0.0:
		bubble_t -= _d
		if bubble_t <= 0.0:
			bubble.visible = false
			target_lbl.modulate.a = 1.0
	var a: int = rules.sim.paddle(0).score
	var b: int = rules.sim.paddle(1).score
	score_lbl.text = "YOU  %d : %d  %s" % [a, b, UI.first_name(heroine_id).to_upper()]
	var me: PuckSim.Paddle = rules.sim.paddle(0)
	var her: PuckSim.Paddle = rules.sim.paddle(1)
	var glide := minf(1.0, _d * 12.0)
	my_bar.value = lerpf(my_bar.value, me.heat, glide)
	her_bar.value = lerpf(her_bar.value, her.heat, glide)
	# A full meter breathes, so you notice it without reading it.
	var pulse := 1.0 + 0.35 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009))
	my_bar.modulate = Color(pulse, pulse, pulse) if me.heat >= PuckSim.HEAT_MAX else Color.WHITE
	her_bar.modulate = Color(pulse, pulse, pulse) if her.heat >= PuckSim.HEAT_MAX or her.armed else Color.WHITE
	if power_pad != null:
		power_pad.pivot_offset = power_pad.size * 0.5
		power_pad.scale = Vector2.ONE * (1.0 + 0.03 * (pulse - 1.0) / 0.35 if not power_pad.disabled else 1.0)
	if twin_bar != null and rules.twin != null:
		twin_bar.value = rules.twin.heat
	# Celeste has no power until her last match: no meter to watch.
	her_meter.visible = her.power_kind != "none"
	for i in her_rows.size():
		var p: PuckSim.Paddle = her if i == 0 else rules.twin
		var mb: ProgressBar = her_rows[i][1]
		mb.value = lerpf(mb.value, p.heat, glide)
		var hot := p.heat >= PuckSim.HEAT_MAX or p.armed
		(her_rows[i][0] as Control).modulate = Color(pulse, pulse, pulse) if hot else Color.WHITE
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
	elif sim.steer_side == 0 and sim.steer_left > 0.0:
		smash_btn.text = "STEER %.1f" % sim.steer_left
	else:
		smash_btn.text = "ARMED!" if me.armed else _shot_name().to_upper()
	if power_pad != null:
		power_pad.disabled = smash_btn.disabled
		power_pad.text = smash_btn.text
	_calm_t += get_process_delta_time()
	if countdown > 0.0:
		hint_lbl.text = "Get ready... %d" % int(ceil(countdown - 0.2))
	elif rules.sim.magnet_hold:
		hint_lbl.text = "The puck is stuck to your paddle. Line up, then press Space (or LAUNCH) to fire it at her goal."
	elif rules.sim.sticky_left > 0.0:
		hint_lbl.text = "Sticky paddle! Touch the puck to catch it."
	elif rules.sim.burnout_left > 0.0:
		hint_lbl.text = ("BURNOUT: her goal is wide open and yours is tiny. Shoot now!" if rules.sim.burnout_side == 0 else "%s's BURNOUT: your goal is huge and hers is tiny for a few seconds. Defend!" % UI.first_name(heroine_id))
	elif rules.sim.steer_left > 0.0:
		hint_lbl.text = ("REMOTE CONTROL: you're flying the puck. Steer it round her paddle and into her goal!" if rules.sim.steer_side == 0 else "REMOTE CONTROL: she's flying the puck and paddles barely push it. Get in its way!")
	elif rules.sim.vanish_left > 0.0:
		hint_lbl.text = "OUT OF SIGHT: the puck is invisible. Remember its line." if rules.sim.vanish_side == 1 else "OUT OF SIGHT: she can't see it. Follow the ghost and shoot!"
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
		hint_lbl.text = ("Smash armed: your next hit flies at top speed and knocks her paddle away." if rules.sim.paddle(0).power_kind == "smash" else "%s armed: your next touch fires it at her goal." % _shot_name()) + " Score with it to take a whole layer."
	elif me.power_kind == "sticky" and me.heat >= MatchRules.STICKY_COST:
		hint_lbl.text = "Sticky ready: press Space, click the table, or tap STICKY. Catch the puck, then Space again to launch."
	elif me.heat >= PuckSim.HEAT_MAX and (me.power_kind in ["magnet", "slowmo"] or me.power_kind in PuckSim.INSTANT_KINDS):
		hint_lbl.text = "Heat full! Press Space, click the table, or tap %s to use it." % _shot_name().to_upper()
	elif me.heat >= PuckSim.HEAT_MAX:
		hint_lbl.text = "Heat full! Click the table, press Space / A, or tap SMASH to arm a power smash."
	elif her.armed:
		hint_lbl.text = "%s armed her %s. %s" % [UI.first_name(heroine_id), String(_h.get("signature_name", "")), String(_h.get("signature_tip", ""))]
	elif _calm_t < 8.0 and String(_h.get("passive_name", "")) != "":
		# Idle tips show for the first few seconds only, then the bar stays quiet.
		var grown := GameState.passive_growth(heroine_id, match_index)
		hint_lbl.text = "%s: %s" % [String(_h.get("passive_name", "")).to_upper(), grown if grown != "" else String(_h.get("passive_tip", ""))]
	elif _calm_t < 8.0:
		hint_lbl.text = "Hits, saves and goals build Heat. Bank shots off the wall build it fastest."
	elif rules.clean_on and _calm_t < 16.0:
		hint_lbl.text = "CLEAN GOAL: score without touching a wall or her paddle, and her clothes rip."
	else:
		hint_lbl.text = ""
	# Hide the system cursor over the table: your paddle is the cursor.
	var over := Rect2(TABLE_POS, VIEW_SIZE).has_point(get_local_mouse_position())
	var want := Input.MOUSE_MODE_HIDDEN if over and not paused and ending < 0.0 else Input.MOUSE_MODE_VISIBLE
	if GameState.is_desktop() and GameState.fullscreen and not paused and ending < 0.0:
		# Fullscreen with a second monitor: a fast swing must not leave the game.
		want = Input.MOUSE_MODE_CONFINED_HIDDEN if over else Input.MOUSE_MODE_CONFINED
	if Input.mouse_mode != want and DisplayServer.get_name() != "headless":
		Input.mouse_mode = want


func _on_event(e: Dictionary) -> void:
	if owhud:
		owhud.on_event(e)
	var her_name := UI.first_name(heroine_id)
	var sig := String(_h.get("signature_name", ""))
	var sig_icon := "powers/" + String(_h.get("signature", ""))
	_fx(e)
	match String(e.kind):
		"hit":
			SFX.play("hit", clampf(0.7 + float(e.speed) / 2000.0, 0.7, 1.6))
		"wall":
			SFX.play("wall")
		"armed":
			if String(e.get("power", "")) == "burnout":
				if e.side == 1:
					_banner("%s hits BURNOUT! Your goal grows, hers shrinks." % her_name, UI.hcolor(heroine_id), 2.2, "powers/burnout")
					SFX.play("warn")
					_bark("signature")
				else:
					_banner("BURNOUT! Her goal is wide open.", UI.GOLD, 2.2, "powers/burnout")
			elif e.get("instant", false):
				var pname := _power_label(String(e.get("power", "")))
				var picon := "powers/" + String(e.get("power", ""))
				if e.side == 1:
					_banner("%s uses %s!" % [her_name, pname], UI.hcolor(heroine_id), 1.8, picon)
					SFX.play("warn")
					_bark("signature")
				else:
					_banner(pname, UI.GOLD, 1.4, picon)
			elif e.side == 1:
				_banner("%s readies %s!" % [her_name, sig.to_upper()], UI.hcolor(heroine_id), 1.6, sig_icon)
				SFX.play("warn")
				_bark("signature")
			else:
				_banner("%s ARMED" % _shot_name().to_upper(), UI.GOLD, 1.6, "powers/" + String(rules.sim.paddle(0).power_kind))
		"power_shot":
			SFX.play("smash")
		"sticky_on":
			_banner("STICKY", UI.PINK, 0.9, "powers/sticky")
		"burnout_end":
			_banner("Goals back to normal", UI.INK_SOFT, 1.0)
		"magnet_on":
			_banner("MAGNET", UI.PINK, 1.0, "powers/magnet")
		"magnet_catch":
			SFX.play("catch")
		"slow_on":
			_banner("SLOW-MO", UI.CYAN, 1.0, "powers/slowmo")
		"stutter":
			SFX.play("warn")
		"swerve":
			SFX.play("swerve")
		"knocked":
			SFX.play("knock", 1.0 if e.get("strong", false) else 1.4)
			if e.side == 0 and e.get("strong", false):
				_banner("POWER STRIKE! Your paddle got blown back.", UI.hcolor(heroine_id), 1.2, "powers/powerstrike")
			elif e.side == 1 and rules.sim.power_kind == "smash":
				_banner("SMASHED!", UI.GOLD, 0.8, "powers/smash")
		"decoy_pop":
			SFX.play("decoy")
		"power_saved":
			if e.side == 0:
				_banner("Blocked her %s! +Heat" % sig, UI.CYAN, 1.6, "shield")
		"save":
			pass
		"second_wind":
			_banner("SECOND WIND! Heat full.", UI.GOLD, 1.6, "powerups/comeback")
		"flustered":
			_banner("Her %s went in. Your Heat drained." % sig, UI.BAD, 1.6, sig_icon)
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
			if rules.clean_on:
				# Her clothes only go on clean goals; this is just her stats.
				_banner("She's losing it! %s" % String(L.get("effect", "")), UI.PINK, 2.6)
			else:
				_banner("%s off! %s" % [String(L.get("name", "")), String(L.get("effect", ""))], UI.PINK, 2.6)
				_bark("strip%d" % stage)
			portrait.set_stage(stage)
			portrait.flash = 0.6
			if not rules.clean_on:
				rules.sim.paused = maxf(rules.sim.paused, 2.2)
			SFX.play("strip")
			_refresh_side()
		"rip":
			_start_rip(int(e.stage))
		"match_over":
			ending = 2.4
			table.finish(0 if e.won else 1)
			for old in banners.get_children():
				old.queue_free()
			if e.won:
				_banner("YOU WIN!", UI.GOLD, 2.5)
				SFX.play("win")
			else:
				_banner("%s wins this one" % her_name, UI.BAD, 2.5)
				SFX.play("lose")


## Her picture over the dimmed table, hidden until a clean goal.
func _build_rip() -> void:
	rip_layer = ColorRect.new()
	rip_layer.color = Color(0, 0, 0, 0.72)
	rip_layer.size = get_viewport_rect().size
	rip_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rip_layer.visible = false
	add_child(rip_layer)
	rip_frame = UI.panel(UI.PANEL, 16, UI.hcolor(heroine_id))
	rip_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rip_layer.add_child(rip_frame)
	var v := VBoxContainer.new()
	rip_frame.add_child(v)
	v.add_child(UI.label("CLEAN GOAL!", 34, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	rip_pic = HeroinePortrait.new(heroine_id, 0, "stage")
	rip_pic.rip = 0
	var vs := get_viewport_rect().size
	var ph := minf(vs.y - 130.0, (vs.x - 80.0) * 1.44)
	rip_pic.custom_minimum_size = Vector2(ph / 1.44, ph)
	v.add_child(rip_pic)
	rip_flash = ColorRect.new()
	rip_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	rip_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rip_pic.add_child(rip_flash)


func _start_rip(stage: int) -> void:
	_rip_t = RIP_SECONDS
	_rip_swapped = false
	_rip_from = stage - 1
	# A short beat to get back to your paddle once the picture is gone.
	rules.sim.paused = 0.8
	# What she says about the first and the last piece of clothing.
	_bark("strip1" if stage < MatchRules.CLEAN_STAGES else "strip3")
	_show_rip()


## One frame of the clean-goal pause: her picture shakes harder and harder, a
## white flash, and the next picture is there.
func _show_rip() -> void:
	rip_layer.visible = _rip_t > 0.0
	if _rip_t <= 0.0:
		return
	var t := RIP_SECONDS - _rip_t
	var after := t >= RIP_SWAP
	var want := rules.clean_stage if after else _rip_from
	if rip_pic.rip != want:
		rip_pic.set_rip(want)
	if after and not _rip_swapped:
		_rip_swapped = true
		portrait.set_rip(want)
		SFX.play("strip")
	rip_flash.color = Color(1, 1, 1, clampf(1.0 - (t - RIP_SWAP) / 0.45, 0.0, 1.0) if after else 0.0)
	rip_layer.modulate.a = minf(minf(t / 0.12, _rip_t / 0.2), 1.0)
	var shake := 9.0 * t / RIP_SWAP if not after else 16.0 * maxf(0.0, 1.0 - (t - RIP_SWAP) / 0.3)
	rip_frame.position = (rip_layer.size - rip_frame.size) * 0.5 + Vector2(sin(t * 91.0), cos(t * 73.0)) * shake


const EDGE_CODE := """
shader_type canvas_item;
uniform vec4 col : source_color = vec4(1.0);
uniform float k = 0.0;
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float e = pow(max(q.x, q.y), 5.0) * 0.8 + pow(q.x * q.y, 2.0) * 0.4;
	COLOR = vec4(col.rgb, e * k);
}
"""


## The edges of the view light up in the scorer's colour.
func _flash_edges(col: Color, amount: float) -> void:
	var m := _edge.material as ShaderMaterial
	m.set_shader_parameter("col", col)
	_edge.visible = true
	var tw := _edge.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("k", v), amount, 0.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): _edge.visible = false)


func _pop_score() -> void:
	score_lbl.pivot_offset = Vector2(0, score_lbl.size.y * 0.5)
	score_lbl.scale = Vector2(1.22, 1.22)
	score_lbl.create_tween().tween_property(score_lbl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Table effects for game events: rings, sparks and a little shake.
func _fx(e: Dictionary) -> void:
	var sim := rules.sim
	var pp := sim.puck_pos
	var her_col := UI.hcolor(heroine_id)
	var side_col := UI.GOLD if int(e.get("side", 0)) == 0 else her_col if rules.twin == null else UI.LUX
	match String(e.kind):
		"hit":
			# Neon sparks in the hitter's colour, thrown the way the puck went.
			var sp := float(e.speed)
			var pad_col := UI.CYAN if int(e.side) == 0 else her_col if rules.twin == null else UI.LUX
			table.hit_col = pad_col
			var hp: PuckSim.Paddle = sim.paddle(int(e.side))
			var away := pp - hp.pos
			for x: PuckSim.Paddle in sim.extras:
				if x.team == int(e.side) and x.pos.distance_to(pp) < away.length():
					away = pp - x.pos
					if x.side != x.team:
						pad_col = UI.hcolor("lily")
					elif x == rules.twin:
						pad_col = UI.NYX_LIGHT
					table.hit_col = pad_col
			var power := clampf(sp / 1100.0, 0.5, 1.6)
			table.spark(pp, pad_col, int(clampf(sp / 60.0, 10.0, 34.0)), power, away)
			table.spark(pp, Color.WHITE, 6, power * 0.7, away)
			table.burst(pp, pad_col, 16.0, 45.0 + sp * 0.03, 0.22)
			if away == pp - hp.pos:
				table.paddle_hit(int(e.side), sp)
			if sp > 650.0:
				table.ripple(pp, pad_col, clampf(sp / 1500.0, 0.3, 1.0))
			if sp > 1350.0:
				_hitstop = 0.035
		"wall":
			table.wall_hit(pp, float(e.speed))
			if float(e.speed) > 700.0:
				table.spark(pp, Color(0.6, 0.9, 1.0), 6, 0.6)
		"power_shot":
			if int(e.side) == 1:
				table.hit_col = her_col if rules.twin == null else UI.LUX
			table.burst(pp, side_col, 25.0, 170.0, 0.45)
			table.burst(pp, Color.WHITE, 10.0, 90.0, 0.3)
			table.spark(pp, side_col, 34, 1.8, sim.puck_vel)
			table.spark(pp, side_col, 20, 1.2)
			table.ripple(pp, side_col, 1.5)
			table.paddle_hit(int(e.side), 1700.0)
			table.shake(5.0)
			table.punch(3.0)
			_hitstop = 0.07
		"goal":
			var g := Vector2(PuckSim.W if int(e.scorer) == 0 else 0.0, PuckSim.H * 0.5)
			var gc := UI.CYAN if int(e.scorer) == 0 else her_col
			table.burst(g, gc, 30.0, 260.0, 0.6)
			table.burst(g, Color.WHITE, 10.0, 140.0, 0.4)
			table.spark(g, gc, 34, 2.0, Vector2(-1 if int(e.scorer) == 0 else 1, 0))
			table.spark(g, Color.WHITE, 16, 1.4)
			table.spark(g, gc, 24, 1.6)
			table.shake(9.0 if e.get("power", false) else 6.0)
			table.goal(int(e.scorer), _last_puck_y, e.get("power", false))
			_flash_edges(gc, 0.55 if e.get("power", false) else 0.38)
			_pop_score()
			portrait.react("sulk" if int(e.scorer) == 0 else "cheer")
		"heat_full":
			if int(e.side) == 0:
				SFX.play("ready")
		"magnet_on":
			SFX.play("pull")
		"armed":
			var kind := String(e.get("power", ""))
			var who: PuckSim.Paddle = sim.paddle(int(e.side))
			match kind:
				"twin_pull", "recall":
					SFX.play("pull")
				"twin_push", "repel":
					SFX.play("push")
				"hex", "vanish":
					SFX.play(kind)
				"steer":
					SFX.play("steer")
			match kind:
				"hex":
					var tgt: PuckSim.Paddle = sim.paddle(1 - int(e.side))
					table.burst(tgt.pos, Color(0.7, 0.2, 1.0), 120.0, 20.0, 0.5)
					table.burst(tgt.pos, Color(0.7, 0.2, 1.0), 160.0, 30.0, 0.7)
				"vanish":
					table.burst(pp, Color(1, 1, 1), 15.0, 110.0, 0.4)
					table.spark(pp, side_col, 20, 0.8)
				"swerve":
					table.burst(pp, side_col, 15.0, 90.0, 0.3)
				"burnout":
					table.burst(Vector2(0, PuckSim.H * 0.5), side_col, 20.0, 200.0, 0.6)
					table.burst(Vector2(PuckSim.W, PuckSim.H * 0.5), side_col, 20.0, 200.0, 0.6)
					table.shake(4.0)
				"intercept":
					table.burst(who.pos, Color.WHITE, 60.0, 15.0, 0.3)
				"steer":
					table.burst(pp, side_col, 70.0, 12.0, 0.45)
					table.burst(pp, Color.WHITE, 12.0, 70.0, 0.35)
					table.spark(pp, side_col, 18, 0.9)
				_:
					table.burst(who.pos, side_col, 30.0, 110.0, 0.4)
		"swerve":
			table.spark(pp, side_col, 14, 1.0)
		"portal":
			SFX.play("portal")
			var mint := Table3D.PORTAL_COL
			var py: float = e.pos.y
			if e.get("end", false):
				# Beside a goal: in at one end of the table, out at the other.
				var in_x := 0.0 if e.pos.x < PuckSim.W * 0.5 else PuckSim.W
				table.burst(Vector2(in_x, py), mint, 10.0, 100.0, 0.35)
				table.burst(Vector2(PuckSim.W - in_x, py), mint, 100.0, 10.0, 0.35)
				table.spark(Vector2(in_x, py), mint, 18, 1.0, Vector2(1 if in_x == 0.0 else -1, 0))
				return
			var exit_y := 0.0 if py < PuckSim.H * 0.5 else PuckSim.H
			var x: float = e.pos.x
			table.burst(Vector2(x, exit_y), mint, 10.0, 70.0, 0.3)
			table.burst(Vector2(x, PuckSim.H - exit_y), mint, 70.0, 10.0, 0.3)
			table.spark(Vector2(x, exit_y), mint, 10, 0.7, Vector2(0, 1 if exit_y == 0.0 else -1))
		"lag":
			table.burst(e.pos, her_col, 14.0, 40.0, 0.2)
		"lag_end":
			# Where the picture froze, and where the puck really is.
			table.burst(e.from, her_col, 40.0, 10.0, 0.25)
			table.burst(e.pos, her_col, 50.0, 14.0, 0.25)
			table.spark(e.pos, her_col, 14, 0.8)
		"decoy_pop":
			table.burst(e.pos, Color(0.5, 1.0, 0.4), 10.0, 60.0, 0.25)
			table.spark(e.pos, Color(0.5, 1.0, 0.4), 12, 0.7)
		"knocked":
			table.burst(e.pos, Color.WHITE, 20.0, 120.0 if e.get("strong", false) else 60.0, 0.35)
			if e.get("strong", false):
				table.shake(7.0)
			elif float(e.get("mult", 1.0)) > 1.0:
				# Shoulder Check in her later matches: you feel this one.
				var m := float(e.mult)
				table.burst(e.pos, her_col, 30.0, 70.0 * m, 0.4)
				table.spark(e.pos, her_col, int(12.0 * m), 0.6 * m)
				table.ripple(e.pos, her_col, 0.6 * m)
				table.shake(3.0 * m)
		"magnet_catch":
			table.burst(pp, UI.PINK, 40.0, 10.0, 0.25)
		"power_saved":
			table.burst(pp, UI.CYAN, 20.0, 120.0, 0.4)
			table.spark(pp, UI.CYAN, 16, 1.0)
		"strip":
			table.burst(Vector2(PuckSim.W * 0.5, PuckSim.H * 0.5), UI.PINK, 40.0, 320.0, 0.8)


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
		"steer":
			return "REMOTE CONTROL"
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
		if rules.clean_on:
			base = String({"speed": "Speed", "reaction": "Reactions", "size": "Paddle size"}.get(String(_h["layers"][i].get("stat", "")), base))
		n.text = ("✗ " + base) if off else base


## The short shouts (GOAL!, YOU WIN!, GO!) come out as big slanted 80s
## chrome; everything else is a plain coloured line.
const CHROME_BANNERS := ["GO!", "GOAL!", "SMASH GOAL!", "BANK SHOT GOAL!", "YOU WIN!"]


## `icon` (an ArtAssets.icon name) goes in front of the text.
func _banner(text: String, color: Color, life: float = 1.6, icon: String = "") -> void:
	var l := UI.label(text, 34, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	if text in CHROME_BANNERS:
		l = UI.heading(text, 72, UI.INK, "Rajdhani-Bold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", color.lightened(0.1))
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_shadow_color", Color(color, 0.8))
		l.add_theme_constant_override("shadow_outline_size", 18)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 0)
		var m := Retro.chrome_material(0.2, true)
		m.set_shader_parameter("height", 86.0)
		l.material = m
		l.resized.connect(func(): l.pivot_offset = l.size * 0.5)
		l.scale = Vector2(1.4, 1.4)
		l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var row: Control = l
	if icon != "" and ArtAssets.icon(icon):
		row = HBoxContainer.new()
		(row as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		var pic := UI.icon_rect(icon, 64)
		row.add_child(pic)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		pic.pivot_offset = Vector2(32, 32)
		pic.scale = Vector2(1.5, 1.5)
		pic.create_tween().tween_property(pic, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banners.add_child(row)
	while banners.get_child_count() > 3:
		banners.get_child(0).free()
	var tw := row.create_tween()
	tw.tween_interval(life)
	tw.tween_property(row, "modulate:a", 0.0, 0.4)
	tw.tween_callback(row.queue_free)



## On-screen stick for touch screens. Floating: the base appears where
## your thumb lands inside its zone, so you never have to find the centre.
## `value` is -1..1 on each axis in screen directions (up is up), with a soft
## response curve so small moves are precise and a full push is full speed.
class Joystick:
	extends Control
	const BASE_R := 140.0
	const KNOB_R := 58.0
	var value := Vector2.ZERO
	var _knob := Vector2.ZERO
	var _center := Vector2.ZERO
	var _active := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func press(global_pos: Vector2) -> void:
		var lp := global_pos - global_position
		# Centre on the thumb; only nudge in so the ring isn't cut in half.
		_center = Vector2(clampf(lp.x, BASE_R * 0.6, size.x - BASE_R * 0.6), clampf(lp.y, BASE_R * 0.6, size.y - BASE_R * 0.6))
		_active = true
		set_finger(global_pos)

	func set_finger(global_pos: Vector2) -> void:
		var d := (global_pos - global_position - _center)
		var reach := BASE_R
		if d.length() > reach * 1.25:
			# Thumb slid far past the edge: drag the base along behind it.
			_center += d.normalized() * (d.length() - reach * 1.25)
			d = d.normalized() * reach * 1.25
		_knob = d.limit_length(reach)
		var v := _knob / reach
		var m := v.length()
		if m < 0.08:
			value = Vector2.ZERO
		else:
			value = v / m * pow((m - 0.08) / 0.92, 1.7)
		queue_redraw()

	func release() -> void:
		value = Vector2.ZERO
		_knob = Vector2.ZERO
		_active = false
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		var c := _center
		var a := 1.0
		draw_circle(c, BASE_R, Color(0.05, 0.9, 1.0, 0.10 * a))
		draw_arc(c, BASE_R - 2.0, 0.0, TAU, 72, Color(0.2, 0.9, 1.0, 0.8 * a), 4.0, true)
		draw_arc(c, BASE_R * 0.5, 0.0, TAU, 48, Color(0.2, 0.9, 1.0, 0.25 * a), 2.0, true)
		for k in 4:
			var dir := Vector2.RIGHT.rotated(k * PI * 0.5)
			draw_line(c + dir * (BASE_R - 18.0), c + dir * (BASE_R - 8.0), Color(0.2, 0.9, 1.0, 0.6 * a), 3.0, true)
		var kc := c + _knob
		draw_circle(kc, KNOB_R + 8.0, Color(0.2, 0.95, 1.0, 0.15 * a))
		draw_circle(kc, KNOB_R, Color(0.2, 0.95, 1.0, 0.9 if value != Vector2.ZERO else 0.6))
		draw_arc(kc, KNOB_R, 0.0, TAU, 48, Color(1, 1, 1, 0.9), 3.0, true)
