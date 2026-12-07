## UI.gd
##
## Shared look for every screen (all built in code, like Charm Combo): a
## dark neon palette and a few builders for labels, buttons and panels.
class_name UI
extends RefCounted

## Warm bar-room blacks instead of the stock purple-on-indigo, so the neon
## only shows up where it means something (your side, her side, money).
const BG := Color("#100D0C")
const BG_2 := Color("#181311")
const PANEL := Color("#1D1816")
const PANEL_2 := Color("#28211D")
const INK := Color("#F4ECDF")
const INK_SOFT := Color("#A99A88")
const PINK := Color("#FF3E7A")
const CYAN := Color("#36D0E8")
const GOLD := Color("#FFB938")
const GOOD := Color("#74D66B")
const BAD := Color("#FF5A4A")
const LINE := Color("#3B312B")

## Buttons are slanted like the score cards over the table; panels are
## square-cornered with a hard print shadow.
const SLANT := 0.16
const SHADOW := Color(0, 0, 0, 0.5)


const DISPLAY_FONT := preload("res://art/fonts/Bungee-Regular.ttf")
const BODY_FONT := preload("res://art/fonts/Barlow-SemiBold.ttf")
## Labels this size or bigger use the display face (titles, scores, banners).
const DISPLAY_MIN := 30


static func label(text: String, size: int = 20, color: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	if size >= DISPLAY_MIN:
		l.add_theme_font_override("font", DISPLAY_FONT)
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrap_label(text: String, size: int = 18, color: Color = INK) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func box(color: Color, radius: int = 14, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	# Square-ish corners. Meters (thin borders) keep a slight round.
	s.set_corner_radius_all(mini(radius, 3))
	s.corner_detail = 2
	if border_w == 1:
		s.border_color = border
		s.set_border_width_all(1)
	elif border_w > 1:
		# A strip of coloured tape along the top, not a glowing outline.
		s.border_color = border
		s.border_width_top = 3
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func panel(color: Color = PANEL, radius: int = 16, border: Color = LINE) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(color, radius, border, 2)
	s.shadow_color = SHADOW
	s.shadow_size = 1
	s.shadow_offset = Vector2(5, 6)
	p.add_theme_stylebox_override("panel", s)
	return p


## Slanted button with a lip along the bottom that flattens when pressed.
static func _btn_box(bg: Color, lip: Color, lip_w: int, pad: int, outline: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.skew = Vector2(SLANT, 0)
	s.set_corner_radius_all(2)
	s.corner_detail = 1
	s.border_color = lip
	s.border_width_bottom = lip_w
	if outline.a > 0:
		s.border_color = outline
		s.set_border_width_all(2)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 8 + (4 - lip_w)
	s.content_margin_bottom = 8 + lip_w - 4 + 4
	return s


static func button(text: String, cb: Callable, size: int = 22, accent: Color = PINK, icon_name: String = "") -> Button:
	var b := Button.new()
	b.text = text
	# The big call-to-action is filled; everything else is a dark key.
	var primary := size >= 26 and accent != LINE
	var pad := 12 if size < 20 else 16
	if icon_name != "":
		b.icon = ArtAssets.icon(icon_name)
		b.add_theme_constant_override("icon_max_width", size + 6)
		b.add_theme_constant_override("h_separation", 12)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	if size >= DISPLAY_MIN - 2:
		b.add_theme_font_override("font", DISPLAY_FONT)
	b.add_theme_font_size_override("font_size", size)
	b.resized.connect(func(): b.pivot_offset = b.size / 2)
	b.button_down.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2(0.97, 0.97), 0.04))
	b.button_up.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	var ink := BG if primary else INK
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, ink)
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color(INK_SOFT, 0.45))
	b.add_theme_color_override("icon_disabled_color", Color(INK_SOFT, 0.45))
	if primary:
		b.add_theme_stylebox_override("normal", _btn_box(accent, accent.darkened(0.5), 4, pad))
		b.add_theme_stylebox_override("hover", _btn_box(accent.lightened(0.15), accent.darkened(0.5), 4, pad))
		b.add_theme_stylebox_override("pressed", _btn_box(accent.darkened(0.1), accent.darkened(0.5), 1, pad))
	else:
		var lip := accent if accent != LINE else LINE.lightened(0.1)
		b.add_theme_stylebox_override("normal", _btn_box(PANEL_2, lip.darkened(0.15), 4, pad))
		b.add_theme_stylebox_override("hover", _btn_box(PANEL_2.lerp(accent, 0.22), lip, 4, pad))
		b.add_theme_stylebox_override("pressed", _btn_box(PANEL_2.lerp(accent, 0.32), lip, 1, pad))
	b.add_theme_stylebox_override("focus", _btn_box(Color(0, 0, 0, 0), INK, 0, pad, INK))
	b.add_theme_stylebox_override("disabled", _btn_box(PANEL, PANEL, 4, pad))
	b.pressed.connect(func():
		SFX.play("click")
		cb.call())
	return b


static func fill(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	if c is TextureRect:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func background(color_a: Color = BG, color_b: Color = BG_2) -> Control:
	var tex := ArtAssets.background("lounge")
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.modulate = Color(0.55, 0.55, 0.6)
		return fill(tr)
	return fill(_Backdrop.new())


## Placeholder backdrop until the lounge art exists: a flat dark wall,
## film grain, faint scanlines and the glow of a sign somewhere off-screen.
class _Backdrop extends Control:
	static var grain: NoiseTexture2D
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if grain == null:
			var n := FastNoiseLite.new()
			n.noise_type = FastNoiseLite.TYPE_VALUE
			n.frequency = 0.9
			n.seed = 7
			grain = NoiseTexture2D.new()
			grain.width = 256
			grain.height = 256
			grain.seamless = true
			grain.noise = n
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UI.BG)
		# Off-screen sign glow, top right, and a dimmer one bottom left.
		for i in 10:
			var k := float(i) / 10.0
			draw_circle(Vector2(size.x * 0.92, -size.y * 0.15), size.y * (0.95 - k * 0.7), Color(UI.PINK, 0.012))
			draw_circle(Vector2(-size.x * 0.05, size.y * 1.05), size.y * (0.6 - k * 0.45), Color(UI.CYAN, 0.01))
		if grain:
			draw_texture_rect(grain, Rect2(Vector2.ZERO, size), true, Color(1, 1, 1, 0.045))
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.18), 1.0)
			y += 3.0


## A small icon next to text, or an empty spacer if the file is missing.
static func icon_rect(name: String, px: int = 32) -> TextureRect:
	var r := TextureRect.new()
	r.texture = ArtAssets.icon(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func pin_top_right(c: Control, right: float, top: float) -> Control:
	c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.offset_right = -right
	c.offset_top = top
	c.offset_left = -right
	return c


static func hcolor(id: String) -> Color:
	return Color(String(GameState.heroine(id).get("color", "#FF4F8B")))


static func first_name(id: String) -> String:
	return String(GameState.heroine(id).get("name", id)).split(" ")[0]


## Your level, XP to the next level and tips, for the top of hub screens.
static func status_bar(pos: Vector2) -> Control:
	var p := panel(PANEL, 12, GOLD)
	p.position = pos
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(label("Lv %d" % GameState.level, 22, GOLD))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(150, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	var maxed := GameState.level >= GameState.max_level()
	bar.max_value = GameState.xp_to_next()
	bar.value = bar.max_value if maxed else GameState.xp
	bar.add_theme_stylebox_override("background", box(BG, 6, LINE, 1))
	var f := box(CYAN, 6)
	f.content_margin_top = 0
	f.content_margin_bottom = 0
	bar.add_theme_stylebox_override("fill", f)
	h.add_child(bar)
	h.add_child(label("MAX" if maxed else "%d / %d XP" % [GameState.xp, GameState.xp_to_next()], 15, INK_SOFT))
	var coin := ArtAssets.icon("coin")
	if coin:
		var ci := TextureRect.new()
		ci.texture = coin
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ci.custom_minimum_size = Vector2(36, 36)
		h.add_child(ci)
	h.add_child(label("%d tips" % GameState.tips, 22, GOLD))
	return p


static func popup(parent: Node, title: String, body: String, buttons: Array, accent: Color = PINK) -> Control:
	var o := ColorRect.new()
	o.color = Color(0, 0, 0, 0.7)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(o)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(c)
	var p := panel(PANEL, 20, accent)
	p.custom_minimum_size = Vector2(620, 0)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(label(title, 34, accent))
	if body != "":
		var b := wrap_label(body, 19)
		b.custom_minimum_size = Vector2(580, 0)
		v.add_child(b)
	var first: Button
	for bt in buttons:
		var cb: Callable = bt[1]
		var btn := button(String(bt[0]), func():
			o.queue_free()
			cb.call(), 20, bt[2] if bt.size() > 2 else accent, String(bt[3]) if bt.size() > 3 else "")
		btn.disabled = bt.size() > 4 and bool(bt[4])
		v.add_child(btn)
		if first == null and not btn.disabled:
			first = btn
	if first:
		first.call_deferred("grab_focus")
	return o


## A small card that slides in at the top right and fades (achievements).
static func toast(parent: Node, title: String, body: String, accent: Color = GOLD) -> void:
	var p := panel(PANEL_2, 12, accent)
	p.custom_minimum_size = Vector2(380, 0)
	p.position = Vector2(880, -120)
	p.z_index = 100
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	v.add_child(label(title, 16, accent))
	var b := wrap_label(body, 18)
	b.custom_minimum_size = Vector2(350, 0)
	v.add_child(b)
	parent.add_child(p)
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", 20.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
