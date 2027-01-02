## RosterScreen.gd: pick who to challenge. Each heroine starts out hating
## you; three matches win her over, and each win plays her next story beat
## and her last one unlocks her scene. No levels, no grind: winning is the only gate.
## Finishing a heroine's story teaches you her signature shot, which you
## can pick as your power shot along the bottom.
class_name RosterScreen
extends Control

var main
var shot_btns := {}
var scroll: ScrollContainer
var shot_scroll: ScrollContainer
var _drag_x := 0.0
var _dragging := false
var _drag_used := false


func _init(m) -> void:
	main = m


func _ready() -> void:
	add_child(UI.background())
	var title := UI.label("Last Call League", 38, UI.PINK)
	title.position = Vector2(40, 12)
	add_child(title)
	var sub := UI.label("Win them over one match at a time. Difficulty: %s" % String(GameState.diff().get("label", "Normal")), 18, UI.INK_SOFT)
	sub.position = Vector2(42, 62)
	add_child(sub)
	add_child(UI.status_bar(Vector2(720, 8)))
	var hub := HBoxContainer.new()
	hub.position = Vector2(860, 62)
	hub.add_theme_constant_override("separation", 10)
	add_child(hub)
	hub.add_child(UI.button("Pro Shop", func(): main.show_shop(), 18, UI.GOLD, "shop"))
	var cups := UI.button("Cups" + (" · in progress" if not GameState.cup_run.is_empty() else ""), main.show_cups, 18, UI.CYAN, "trophy")
	hub.add_child(cups)
	if GameState.finale_open():
		var fin := GameState.finale()
		var fl := int(fin.get("level", 1))
		var ftext := String(fin.get("title", "Finale"))
		if GameState.finale_done:
			ftext += " (won)"
		elif GameState.level < fl and not GameState.unlock_all:
			ftext += " · level %d" % fl
		var fb := UI.button(ftext, main.start_finale, 18, UI.PINK, "trophy")
		fb.disabled = GameState.level < fl and not GameState.unlock_all
		hub.add_child(fb)
		hub.position.x = 560
	# Seven heroines don't fit side by side: the cards scroll sideways
	# (mouse wheel, drag, or the arrow buttons).
	scroll = ScrollContainer.new()
	scroll.position = Vector2(40, 112)
	scroll.size = Vector2(1200, 614)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	scroll.add_child(row)
	var la := UI.button("", func(): _scroll_by(-608), 22, UI.LINE, "left")
	la.position = Vector2(4, 380)
	la.add_theme_constant_override("icon_max_width", 14)
	la.focus_mode = Control.FOCUS_NONE
	add_child(la)
	var ra := UI.button("", func(): _scroll_by(608), 22, UI.LINE, "right")
	ra.position = Vector2(1236, 380)
	ra.add_theme_constant_override("icon_max_width", 14)
	ra.focus_mode = Control.FOCUS_NONE
	add_child(ra)
	var first: Button = null
	for id in GameState.order():
		var b := _card(row, id)
		if first == null and b:
			first = b
	_shot_picker()
	var back := UI.button("Back", main.show_menu, 20, UI.LINE, "back")
	back.position = Vector2(1160, 740)
	add_child(back)
	if first:
		first.call_deferred("grab_focus")


func _card(row: HBoxContainer, id: String) -> Button:
	var h := GameState.heroine(id)
	var col := UI.hcolor(id)
	var unlocked := GameState.is_unlocked(id)
	var wins := GameState.wins(id)
	var total := GameState.match_count(id)
	var p := UI.panel(UI.PANEL, 18, col)
	p.custom_minimum_size = Vector2(288, 610)
	row.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var por := HeroinePortrait.new(id, 0, "card")
	por.custom_minimum_size = Vector2(258, 200)
	por.silhouette = not unlocked
	v.add_child(por)
	var name_row := HBoxContainer.new()
	name_row.add_child(UI.label(String(h.get("name", id)), 22, col))
	name_row.add_child(UI.label("  %d" % int(h.get("age", 21)), 16, UI.INK_SOFT))
	v.add_child(name_row)
	var tl := UI.wrap_label(String(h.get("tagline", "")), 14, UI.INK)
	tl.custom_minimum_size = Vector2(258, 0)
	v.add_child(tl)
	var kit := HBoxContainer.new()
	kit.add_theme_constant_override("separation", 6)
	v.add_child(kit)
	for r: Control in UI.her_icons(id, 44):
		kit.add_child(r)
	# Her style gives her powers away too ("Two paddles", "Curses").
	var kl := UI.label("%s\n%s style" % [h.get("signature_name", ""), h.get("style", "")] if unlocked else "Powers: ???", 14, UI.INK_SOFT)
	kl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kit.add_child(kl)
	# What she thinks of you.
	var att := HBoxContainer.new()
	att.add_child(UI.label(UI.about(id, "Thinks: "), 14, UI.INK_SOFT))
	var att_col := UI.BAD.lerp(col, float(wins) / maxf(1.0, float(total)))
	att.add_child(UI.label(GameState.attitude(id), 16, att_col))
	v.add_child(att)
	var meter := ProgressBar.new()
	meter.max_value = total
	meter.value = wins
	meter.show_percentage = false
	meter.custom_minimum_size = Vector2(258, 12)
	meter.add_theme_stylebox_override("background", UI.box(UI.BG, 6, UI.LINE, 1))
	var fill := UI.box(att_col, 6)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	meter.add_theme_stylebox_override("fill", fill)
	v.add_child(meter)
	var pips := UI.label("%d / %d won · %s" % [wins, total, "scene unlocked" if wins >= total else "scene on the last win"], 14, UI.INK_SOFT)
	v.add_child(pips)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if not unlocked:
		var lk := UI.wrap_label("Locked: " + String(h.get("unlock", "")), 15, UI.GOLD)
		lk.custom_minimum_size = Vector2(258, 0)
		v.add_child(lk)
		return null
	var main_btn: Button
	if wins < total:
		var need := GameState.match_level(id, wins)
		if GameState.can_play_story(id, wins):
			var label := "Story match %d" % (wins + 1) if wins > 0 else UI.about(id, "Challenge her")
			main_btn = UI.button(label, func(): main.start_story_match(id, wins), 18, col)
			v.add_child(main_btn)
		else:
			var lk2 := UI.button("Match %d: level %d" % [wins + 1, need], func(): pass, 17, UI.LINE)
			lk2.disabled = true
			v.add_child(lk2)
			v.add_child(UI.label("%d XP to go (pickups, cups)" % _xp_until(need), 13, UI.INK_SOFT))
	else:
		v.add_child(UI.label("Won over! %s learned." % String(h.get("player_power_name", h.get("signature_name", ""))), 15, UI.GOOD))
	# Test mode (Settings): jump straight to any of her matches.
	var picks: int = (h.get("matches", []) as Array).size() if GameState.unlock_all else wins
	if picks > 0:
		var rr := HBoxContainer.new()
		rr.add_theme_constant_override("separation", 4)
		rr.add_child(UI.label("Test" if GameState.unlock_all else "Replay", 13, UI.GOLD if GameState.unlock_all else UI.INK_SOFT))
		for i in picks:
			var mi := i
			rr.add_child(UI.button("%d" % (i + 1), func(): main.start_story_match(id, mi), 13, UI.LINE))
		v.add_child(rr)
	var pk := UI.button("Pickup game", func(): main.start_pickup(id), 16, UI.CYAN)
	v.add_child(pk)
	if main_btn == null:
		main_btn = pk
	return main_btn


func _scroll_by(px: int) -> void:
	scroll.scroll_horizontal += px


## The mouse wheel scrolls the cards sideways.
func _input(e: InputEvent) -> void:
	# Finger-drag the power strip (and the cards) sideways on touch screens.
	if e is InputEventScreenTouch and e.pressed:
		_drag_x = 0.0
		_dragging = false
		_drag_used = false
	elif e is InputEventScreenDrag:
		for sc: ScrollContainer in [shot_scroll, scroll]:
			if sc and sc.get_global_rect().has_point(e.position):
				_drag_x += absf(e.relative.x)
				if _drag_x > 12.0:
					_dragging = true
				if _dragging:
					_drag_used = true
					sc.scroll_horizontal -= int(e.relative.x)
					get_viewport().set_input_as_handled()
				return
	elif e is InputEventMouseButton and not e.pressed and _dragging:
		# A drag isn't a tap: release off-screen so the button under the
		# finger lets go without firing.
		_dragging = false
		get_viewport().set_input_as_handled()
		var off := (e as InputEventMouseButton).duplicate() as InputEventMouseButton
		off.position = Vector2(-5000, -5000)
		off.global_position = off.position
		Input.parse_input_event(off)
		return
	if e is InputEventMouseButton and e.pressed and scroll and scroll.get_global_rect().has_point(get_global_mouse_position()):
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(80)
			get_viewport().set_input_as_handled()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_by(-80)
			get_viewport().set_input_as_handled()


func _xp_until(lv: int) -> int:
	var n := GameState.xp_to_next() - GameState.xp
	for l in range(GameState.level + 1, lv):
		n += GameState.xp_to_next(l)
	return maxi(0, n)


func _shot_picker() -> void:
	# Thirteen powers don't fit in one row: it scrolls sideways.
	var touch := GameState.touch_ui()
	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 728) if not touch else Vector2(84, 722)
	sc.size = Vector2(1108, 58) if not touch else Vector2(1000, 74)
	shot_scroll = sc
	if touch:
		# Arrows either side, and the strip drags with a finger (_input).
		var lb := UI.button("", func(): sc.scroll_horizontal -= 320, 26, UI.CYAN, "left")
		lb.position = Vector2(20, 726)
		lb.custom_minimum_size = Vector2(56, 60)
		add_child(lb)
		var rb := UI.button("", func(): sc.scroll_horizontal += 320, 26, UI.CYAN, "right")
		rb.position = Vector2(1092, 726)
		rb.custom_minimum_size = Vector2(56, 60)
		add_child(rb)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var row := HBoxContainer.new()
	sc.add_child(row)
	row.add_theme_constant_override("separation", 6)
	row.add_child(UI.label("Power shot:", 16, UI.INK_SOFT))
	var learned := {}
	for sh in GameState.shots():
		learned[sh["kind"]] = true
	var all := [{"kind": "sticky", "name": "Sticky", "from": ""}]
	for pw in GameState.powers():
		all.append({"kind": String(pw["kind"]), "name": String(pw["name"]), "from": "", "level": int(pw["level"])})
	for id in GameState.order():
		var h := GameState.heroine(id)
		all.append({"kind": String(h.get("player_power", h.get("signature", ""))), "name": String(h.get("player_power_name", h.get("signature_name", ""))), "from": id})
	for sh in all:
		var kind: String = sh["kind"]
		var ok := learned.has(kind)
		var b := UI.button(String(sh["name"]), func(): _pick(kind), 18 if touch else 14, UI.GOLD if ok else UI.LINE)
		if touch:
			b.custom_minimum_size = Vector2(0, 58)
			b.add_theme_constant_override("icon_max_width", 46)
		b.toggle_mode = true
		b.icon = ArtAssets.power_icon(kind)
		if not touch:
			b.add_theme_constant_override("icon_max_width", 34)
		b.disabled = not ok
		b.button_pressed = ok and GameState.player_shot == kind
		var how := "Yours to use."
		var icon := "powers/" + kind
		var title := String(sh["name"])
		var desc := GameState.power_desc(kind)
		if not ok and sh.has("level"):
			b.text = "%s Lv%d" % [sh["name"], sh["level"]]
			how = "Locked. Unlocks at level %d." % sh["level"]
		elif not ok:
			# Only beating her unlocks it. Powers of girls you haven't reached stay secret.
			var from := String(sh["from"])
			var total := GameState.match_count(from)
			if GameState.is_unlocked(from):
				b.text = "%s %d/%d" % [sh["name"], GameState.wins(from), total]
				how = "Locked. Beat %s in all %d story matches." % [UI.first_name(from), total]
			else:
				icon = "question"
				title = "Secret power"
				how = "Locked."
				desc = "It belongs to a girl you haven't reached yet. Keep going in the story to find out."
				b.text = "???"
				b.icon = ArtAssets.icon(icon)
		InfoTip.attach(b, icon, title, how, desc, UI.GOLD if ok else UI.INK_SOFT)
		row.add_child(b)
		shot_btns[kind] = b
	if not learned.has(GameState.player_shot):
		(shot_btns["sticky"] as Button).button_pressed = true


func _pick(kind: String) -> void:
	if _drag_used:
		# The finger was scrolling the strip, not choosing: put the picks back.
		kind = GameState.player_shot if shot_btns.has(GameState.player_shot) else "sticky"
	GameState.player_shot = kind
	GameState.save()
	for k in shot_btns:
		(shot_btns[k] as Button).button_pressed = k == kind


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		main.show_menu()
