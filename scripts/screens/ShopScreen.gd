## ShopScreen.gd: the Pro Shop. Gear (paddle, glove, sneakers, lucky charm)
## is bought once and equipped for good; power-ups are one-match
## consumables you stock up on. Everything costs tips and some items need a
## level. Prices and stats live in data/progression.json.
class_name ShopScreen
extends Control

const CARD_H := 106
## The light behind an item, by stars: one star is plain steel, five is pink.
const TIER_COLORS: Array[Color] = [Color("#8E86B8"), Color("#5BE38F"), Color("#3FD7FF"), Color("#FFC94F"), Color("#FF4F8B")]

var main
var back: Callable
var tab := "gear"
var body: Control
var status: Control
var tab_btns := {}


func _init(m, on_back: Callable) -> void:
	main = m
	back = on_back


func _ready() -> void:
	add_child(UI.background())
	var t := UI.label("Pro Shop", 38, UI.GOLD)
	t.position = Vector2(40, 18)
	add_child(t)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(260, 24)
	tabs.add_theme_constant_override("separation", 10)
	add_child(tabs)
	for k in [["gear", "Gear"], ["powerups", "Power-ups"]]:
		var key: String = k[0]
		var b := UI.button(k[1], func(): _tab(key), 18, UI.CYAN, "gear/paddle_4" if key == "gear" else "powerups/energy")
		b.toggle_mode = true
		tabs.add_child(b)
		tab_btns[key] = b
	var bk := UI.button("Back", back, 20, UI.LINE, "back")
	bk.position = Vector2(1150, 735)
	add_child(bk)
	_tab("gear")
	(tab_btns["gear"] as Button).call_deferred("grab_focus")


func _tab(k: String) -> void:
	tab = k
	for key in tab_btns:
		(tab_btns[key] as Button).button_pressed = key == k
	_refresh()


func _refresh() -> void:
	if status:
		status.queue_free()
	status = UI.status_bar(Vector2(760, 18))
	add_child(status)
	if body:
		body.queue_free()
	if tab == "gear":
		body = _gear()
	else:
		body = _powerups()
	body.position = Vector2(40, 90)
	add_child(body)


func _gear() -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 8)
	var g := GameState.gear_stats()
	var parts := []
	for k in ["speed", "size", "power", "heat", "smash"]:
		parts.append("%s +%d%%" % [k.capitalize(), int(g[k])])
	wrap.add_child(UI.label("Your bonuses: " + "   ".join(parts), 17, UI.INK_SOFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	wrap.add_child(row)
	for slot in GameState.prog.get("gear_slots", []):
		var sid := String(slot["id"])
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(290, 0)
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)
		col.add_child(UI.heading(String(slot["name"]), 25, UI.CYAN))
		for item in GameState.prog.get("gear", []):
			if String(item["slot"]) != sid:
				continue
			col.add_child(_gear_card(item))
	return wrap


## One item: its picture on a lit display on the left, what it does and how to
## get it on the right.
func _gear_card(item: Dictionary) -> Control:
	var gid := String(item["id"])
	var owned := GameState.owned_gear.has(gid)
	var on := String(GameState.equipped.get(String(item["slot"]), "")) == gid
	var locked := not owned and GameState.level < int(item.get("level", 1))
	var tier := int(item.get("tier", 1))
	var p := UI.panel(UI.PANEL_2 if on else UI.PANEL, 12, UI.GOLD if on else UI.LINE)
	p.custom_minimum_size = Vector2(290, CARD_H)
	var st_box := p.get_theme_stylebox("panel") as StyleBoxFlat
	st_box.content_margin_left = 4
	st_box.content_margin_top = 5
	st_box.content_margin_bottom = 4
	st_box.content_margin_right = 10
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var case := DisplayCase.new("gear/" + gid, TIER_COLORS[clampi(tier, 1, TIER_COLORS.size()) - 1], tier, locked)
	h.add_child(case)
	p.mouse_entered.connect(case.lift.bind(true))
	p.mouse_exited.connect(case.lift.bind(false))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(UI.heading(String(item["name"]), 20, UI.INK if not locked else UI.INK_SOFT))
	var st: Dictionary = item.get("stats", {})
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	v.add_child(stats)
	if st.is_empty():
		stats.add_child(UI.label("No bonus", 14, UI.INK_SOFT))
	for k in st:
		if stats.get_child_count() > 0:
			stats.add_child(Control.new())
		stats.add_child(UI.label(String(k).capitalize(), 14, UI.INK_SOFT))
		stats.add_child(UI.label("+%d%%" % int(st[k]), 14, UI.GOOD if not locked else UI.INK_SOFT))
	if on:
		v.add_child(UI.icon_label("check", "Equipped", 15, UI.GOLD, 20))
	elif owned:
		v.add_child(_slim(UI.button("Equip", _equip.bind(gid), 14, UI.CYAN)))
	elif locked:
		v.add_child(UI.icon_label("lock", "Level %d · %d tips" % [int(item["level"]), int(item["price"])], 14, UI.INK_SOFT, 20))
	else:
		var b := _slim(UI.button("Buy · %d tips" % int(item["price"]), _buy_gear.bind(gid), 14, UI.GOLD, "coin"))
		b.disabled = GameState.tips < int(item["price"])
		v.add_child(b)
	return p


## Keeps a card with a button as tall as one without.
func _slim(b: Button) -> Button:
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var s := b.get_theme_stylebox(k)
		s.content_margin_top = 4
		s.content_margin_bottom = 4
	return b


## The lit alcove an item stands in: a glow in its tier's colour, a floor with
## a ring of light, and its stars underneath.
class DisplayCase extends Control:
	var col: Color
	var tier: int
	var locked: bool
	var pic: TextureRect
	var tw: Tween

	func _init(icon: String, c: Color, t: int, is_locked: bool) -> void:
		col = c
		tier = t
		locked = is_locked
		custom_minimum_size = Vector2(92, CARD_H - 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		var back := TextureRect.new()
		var g := Gradient.new()
		g.set_color(0, Color(col, 0.16 if locked else 0.5))
		g.set_color(1, Color(col, 0.0))
		g.add_point(0.55, Color(col, 0.05 if locked else 0.15))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.45)
		gt.fill_to = Vector2(0.5, 1.0)
		back.texture = gt
		back.show_behind_parent = true
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(UI.fill(back))
		pic = UI.icon_rect(icon, 80)
		pic.size = Vector2(80, 80)
		pic.position = Vector2(6, 1)
		pic.pivot_offset = Vector2(40, 44)
		if locked:
			pic.modulate = Color(0.5, 0.46, 0.68)
		add_child(pic)

	func lift(up: bool) -> void:
		if tw:
			tw.kill()
		tw = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(pic, "scale", Vector2.ONE * (1.1 if up else 1.0), 0.18)

	func _draw() -> void:
		var k := 0.35 if locked else 1.0
		draw_set_transform(Vector2(size.x * 0.5, 74), 0.0, Vector2(1, 0.26))
		draw_circle(Vector2.ZERO, 40, Color(col, 0.10 * k))
		draw_arc(Vector2.ZERO, 40, 0, TAU, 48, Color(col, 0.75 * k), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		draw_line(Vector2(size.x - 1, 6), Vector2(size.x - 1, size.y - 6), Color(col, 0.45 * k), 1.0)
		for i in tier:
			var c := Vector2(size.x * 0.5 + (i - (tier - 1) * 0.5) * 13.0, size.y - 8)
			var pts := PackedVector2Array()
			for j in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + j * PI / 5) * (5.5 if j % 2 == 0 else 2.4))
			draw_colored_polygon(pts, UI.GOLD if not locked else Color(UI.INK_SOFT, 0.7))


func _powerups() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(UI.label("One-match boosts. You can bring %d into a match at your level (more at levels 3 and 8)." % GameState.powerup_slots(), 17, UI.INK_SOFT))
	for p in GameState.prog.get("powerups", []):
		var pid := String(p["id"])
		var locked := GameState.level < int(p.get("level", 1))
		var panel := UI.panel(UI.PANEL, 12, UI.LINE)
		panel.custom_minimum_size = Vector2(1000, 0)
		v.add_child(panel)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 16)
		panel.add_child(r)
		r.add_child(UI.icon_rect("powerups/" + String(p.get("icon", "")), 60))
		var info := VBoxContainer.new()
		info.custom_minimum_size = Vector2(600, 0)
		info.add_child(UI.label(String(p["name"]), 19, UI.INK if not locked else UI.INK_SOFT))
		info.add_child(UI.label(String(p.get("desc", "")), 14, UI.INK_SOFT))
		r.add_child(info)
		var own := UI.label("Owned x%d" % int(GameState.powerups.get(pid, 0)), 17, UI.GOLD)
		own.custom_minimum_size = Vector2(110, 0)
		own.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(own)
		if locked:
			r.add_child(UI.icon_label("lock", "Level %d" % int(p["level"]), 17, UI.INK_SOFT))
		else:
			var b := UI.button("Buy · %d tips" % int(p["price"]), _buy_powerup.bind(pid), 15, UI.GOLD, "coin")
			b.disabled = GameState.tips < int(p["price"])
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.add_child(b)
	return v


func _equip(gid: String) -> void:
	GameState.equip(gid)
	_refresh()


func _buy_gear(gid: String) -> void:
	if GameState.buy_gear(gid):
		SFX.play("win")
		_refresh()


func _buy_powerup(pid: String) -> void:
	if GameState.buy_powerup(pid):
		_refresh()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		back.call()
