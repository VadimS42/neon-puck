## UI.gd
##
## Shared look for every screen (all built in code, like Charm Combo): a
## dark neon palette and a few builders for labels, buttons and panels.
class_name UI
extends RefCounted

const BG := Color("#0E0A18")
const BG_2 := Color("#1A1230")
const PANEL := Color("#21173B")
const PANEL_2 := Color("#2C1F4D")
const INK := Color("#F6EEFF")
const INK_SOFT := Color("#B8A8D8")
const PINK := Color("#FF4F8B")
const CYAN := Color("#3FD7FF")
const GOLD := Color("#FFC94F")
const GOOD := Color("#5BE38F")
const BAD := Color("#FF6363")
const LINE := Color("#4A3A75")
## The twins' mallets and meters: Lux white, Nyx black. NYX_LIGHT is for what
## has to show up on a dark background (her outline, name, sparks).
const LUX := Color("#F7F4FF")
const NYX := Color("#121016")
const NYX_LIGHT := Color("#A9A2BC")
## Their dialogue boxes, after their outfits: lavender and dark red.
const LUX_VOICE := Color("#D6BEF5")
const LUX_BOX := Color("#45375F")
const NYX_VOICE := Color("#E0526F")
const NYX_BOX := Color("#3A101D")
static var _voice_tag: RegEx

## Type: Rajdhani (display, buttons, headings) and Monoton (the neon sign
## logo), both SIL OFL; body text keeps the engine's default sans for
## readability. See assets/FREE_ASSETS.md.
static var _fonts := {}


static func font(name: String) -> Font:
	if not _fonts.has(name):
		var path := "res://art/fonts/%s.ttf" % name
		_fonts[name] = load(path) if ResourceLoader.exists(path) else null
	return _fonts[name]


## A big display line (screen titles, scores, the logo).
static func heading(text: String, size: int = 40, color: Color = INK, face: String = "Rajdhani-Bold") -> Label:
	var l := label(text, size, color)
	var f := font(face)
	if f:
		l.add_theme_font_override("font", f)
	return l


static func label(text: String, size: int = 20, color: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size >= 26 and font("Rajdhani-Bold"):
		# Big lines are headings: set them in the display face.
		l.add_theme_font_override("font", font("Rajdhani-Bold"))
	return l


static func wrap_label(text: String, size: int = 18, color: Color = INK) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func box(color: Color, radius: int = 14, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	# Chamfered corners (a corner_detail of 1 cuts them straight), like
	# arcade cabinet bezels, instead of soft app-style rounding.
	s.set_corner_radius_all(mini(radius, 10))
	s.corner_detail = 1
	s.anti_aliasing = true
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func panel(color: Color = PANEL, radius: int = 16, border: Color = LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(color, radius, border))
	return p


static func panel_style(color: Color, radius: int, border: Color) -> StyleBoxFlat:
	var st := box(Color(color, 0.94), radius, border, 1)
	# A lit top edge, like a strip of neon along the frame.
	st.border_width_top = 3
	st.shadow_color = Color(border, 0.18)
	st.shadow_size = 10
	return st


## The twins share a line in the data ("LUX: Hi! NYX: Hello."). This splits it
## into who says what: [[name, border colour, box colour, text], ...]. Empty for
## any other line.
static func voices(text: String) -> Array:
	var out := []
	if _voice_tag == null:
		_voice_tag = RegEx.create_from_string("\\b(LUX|NYX|BOTH): ")
	var tags := _voice_tag.search_all(text)
	for i in tags.size():
		var m: RegExMatch = tags[i]
		var end := tags[i + 1].get_start() if i + 1 < tags.size() else text.length()
		var said := text.substr(m.get_end(), end - m.get_end()).strip_edges()
		match m.get_string(1):
			"LUX": out.append(["Lux", LUX_VOICE, LUX_BOX, said])
			"NYX": out.append(["Nyx", NYX_VOICE, NYX_BOX, said])
			_: out.append(["Lux & Nyx", CYAN, PANEL, said])
	return out


static func button(text: String, cb: Callable, size: int = 22, accent: Color = PINK, icon_name: String = "") -> Button:
	var b := Button.new()
	b.text = text
	if icon_name != "":
		b.icon = ArtAssets.icon(icon_name)
		b.add_theme_constant_override("icon_max_width", size + 6)
		b.add_theme_constant_override("h_separation", 10)
	b.focus_mode = Control.FOCUS_ALL
	if font("Rajdhani-Bold"):
		b.add_theme_font_override("font", font("Rajdhani-Bold"))
		size = int(size * 1.12)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(INK_SOFT, 0.5))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.6))
	var normal := box(Color(PANEL_2, 0.92), 8, Color(accent, 0.75), 1)
	normal.border_width_left = 4
	var hover := box(accent.darkened(0.55), 8, accent, 1)
	hover.border_width_left = 4
	hover.shadow_color = Color(accent, 0.45)
	hover.shadow_size = 12
	var pressed := box(accent.darkened(0.3), 8, accent, 1)
	pressed.border_width_left = 4
	var focus := box(Color(0, 0, 0, 0), 8, Color.WHITE, 1)
	focus.border_width_left = 4
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("disabled", box(Color(PANEL, 0.8), 8, LINE, 1))
	b.mouse_entered.connect(func():
		if not b.disabled:
			SFX.play("ui_hover"))
	b.pressed.connect(func():
		SFX.play("ui_confirm")
		cb.call())
	return b


## A main-menu entry: bare text with a neon bar that lights up on hover or
## focus, the way arcade cabinets list their modes.
static func menu_item(text: String, cb: Callable, size: int = 30, accent: Color = CYAN, sub: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	if font("Rajdhani-Bold"):
		b.add_theme_font_override("font", font("Rajdhani-Bold"))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK_SOFT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", accent)
	var idle := StyleBoxFlat.new()
	idle.bg_color = Color(0, 0, 0, 0)
	idle.content_margin_left = 22
	idle.content_margin_right = 16
	idle.content_margin_top = 2
	idle.content_margin_bottom = 2
	var lit := idle.duplicate() as StyleBoxFlat
	lit.bg_color = Color(accent, 0.12)
	lit.border_color = accent
	lit.border_width_left = 5
	lit.content_margin_left = 30
	lit.shadow_color = Color(accent, 0.25)
	lit.shadow_size = 8
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.tooltip_text = sub
	b.mouse_entered.connect(func():
		SFX.play("ui_hover")
		b.grab_focus())
	b.focus_entered.connect(func(): SFX.play("ui_hover"))
	b.pressed.connect(func():
		SFX.play("ui_confirm")
		cb.call())
	return b


static func fill(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	if c is TextureRect:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## The full-window backdrop. Main adds it once, behind every screen.
static func background(color_a: Color = BG, color_b: Color = BG_2) -> Control:
	var tex := ArtAssets.background("lounge")
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.modulate = Color(0.55, 0.55, 0.6)
		return fill(tr)
	var g := Gradient.new()
	g.set_color(0, color_a)
	g.set_color(1, color_b)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0.4, 1)
	var tr2 := TextureRect.new()
	tr2.texture = gt
	tr2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill(tr2)
	tr2.add_child(fill(_GridFloor.new()))
	return tr2


## A faint synthwave scene behind every screen: stars, a striped sun, wire
## mountains, palms, the floor grid and scanlines. All of it is drawn once
## (and again only on resize); only the grid's cross lines move, in a small
## child of their own, and they stay still on low graphics.
class _GridFloor extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		if not GameState.low_graphics():
			var sc := _GridScroll.new()
			add_child(UI.fill(sc))
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var hz := h * 0.62
		var col := Color(UI.PINK, 0.10)
		Retro.draw_stars(self, Rect2(0, 0, w, hz * 0.7), 0.0, 0.45)
		var r := minf(w * 0.13, hz * 0.55)
		Retro.draw_sun(self, Vector2(w * 0.5, hz - r * 0.3), r, 0.32, 0.0, hz)
		Retro.draw_mountains(self, 0.0, w * 0.4, hz, r * 0.5, 0.45, UI.CYAN)
		Retro.draw_mountains(self, w * 0.6, w * 0.4, hz, r * 0.45, 0.45, UI.PINK)
		Retro.draw_palm(self, Vector2(w * 0.05, hz + h * 0.1), h * 0.55, 0.35, 0.6, UI.PINK)
		Retro.draw_palm(self, Vector2(w * 0.95, hz + h * 0.1), h * 0.5, -0.4, 0.6, UI.CYAN)
		draw_rect(Rect2(0, hz - 2, w, 2), Color(UI.PINK, 0.25))
		var cx := w * 0.5
		for i in range(-14, 15):
			var x := cx + i * w * 0.09
			draw_line(Vector2(cx + i * 18.0, hz), Vector2(x, h), col, 1.0)
		if GameState.low_graphics():
			for j in 12:
				var f := float(j) / 12.0
				var y := hz + (h - hz) * f * f
				draw_line(Vector2(0, y), Vector2(w, y), Color(UI.CYAN, 0.04 + 0.08 * f), 1.0)
		var y2 := 0.0
		while y2 < h:
			draw_line(Vector2(0, y2), Vector2(w, y2), Color(0, 0, 0, 0.12), 1.0)
			y2 += 4.0


## The grid's cross lines scrolling toward you: a dozen lines a frame.
class _GridScroll extends Control:
	var t := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var hz := h * 0.62
		var k := fmod(t * 0.25, 1.0)
		for j in 12:
			var f := (float(j) + k) / 12.0
			var y := hz + (h - hz) * f * f
			draw_line(Vector2(0, y), Vector2(w, y), Color(UI.CYAN, 0.04 + 0.08 * f), 1.0)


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


## An icon with a word or two after it.
static func icon_label(icon_name: String, text: String, size: int = 20, color: Color = INK, px: int = 0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(icon_rect(icon_name, px if px > 0 else size + 10))
	var l := label(text, size, color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return h


## Her signature power, and her passive if she has one, as icons that explain themselves on hover.
## A girl you haven't reached yet gets one question mark instead.
static func her_icons(id: String, px: int) -> Array:
	var h := GameState.heroine(id)
	var out := []
	if not GameState.is_unlocked(id):
		var q := icon_rect("question", px)
		InfoTip.attach(q, "question", "Secret powers", "Locked.", about(id, "You'll see what she can do once you reach her in the story."), hcolor(id))
		return [q]
	var sig := icon_rect("powers/" + String(h.get("signature", "")), px)
	InfoTip.attach(sig, "powers/" + String(h.get("signature", "")), String(h.get("signature_name", "")), "Signature power. Used when the meter fills.", String(h.get("signature_tip", "")), hcolor(id))
	out.append(sig)
	if String(h.get("passive", "")) != "":
		var pas := icon_rect("passives/" + String(h["passive"]), px)
		InfoTip.attach(pas, "passives/" + String(h["passive"]), String(h.get("passive_name", "")), "Passive. Always on.", passive_text(id), hcolor(id))
		out.append(pas)
	return out


## The card's text: what it does, then how it grows in her later matches.
static func passive_text(id: String) -> String:
	var out := String(GameState.heroine(id).get("passive_tip", ""))
	for mi in GameState.match_count(id):
		var g := GameState.passive_growth(id, mi)
		if g != "":
			out += "\nMatch %d: %s" % [mi + 1, g]
	return out


static func hcolor(id: String) -> Color:
	return Color(String(GameState.heroine(id).get("color", "#FF4F8B")))


static func first_name(id: String) -> String:
	var h := GameState.heroine(id)
	if h.has("short_name"):
		return String(h["short_name"])
	return String(h.get("name", id)).split(" ")[0]


## Menu and match text is written for one girl. The twins ("plural" in
## heroines.json) get the same text with them / their / they.
const PLURAL := [
	["she's", "they're"], ["she gets", "they get"], ["she reaches", "they reach"],
	["she snaps", "they snap"], ["she", "they"], ["hers", "theirs"],
	["Challenge her", "Challenge them"], ["reach her", "reach them"],
	["makes her", "makes them"], ["strips her", "strips them"], ["her", "their"],
	["Twins uses", "Twins use"], ["Twins readies", "Twins ready"],
	["Twins scores", "Twins score"], ["Twins wins", "Twins win"],
	["^Thinks", "Think"], ["^Hates", "Hate"], ["^Mocks", "Mock"], ["^Tolerates", "Tolerate"], ["^Asks", "Ask"],
]


static func about(id: String, text: String) -> String:
	if not GameState.heroine(id).get("plural", false):
		return text
	for p: Array in PLURAL:
		for cap in [false, true]:
			var from := String(p[0])
			var to := String(p[1])
			if cap:
				from = from.left(1).to_upper() + from.substr(1)
				to = to.left(1).to_upper() + to.substr(1)
			text = RegEx.create_from_string(from + "\\b" if from.begins_with("^") else "\\b" + from + "\\b").sub(text, to, true)
	return text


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


## Dialogue as shown: in All-ages mode the swearing is starred out.
static var _swears: RegEx


static func clean(text: String) -> String:
	if not GameState.sfw:
		return text
	if _swears == null:
		_swears = RegEx.create_from_string("(?i)(fuck|shit|bitch|asshole|dumbass|\\bass\\b)")
	var out := text
	for m in _swears.search_all(text):
		var w := m.get_string()
		out = out.substr(0, m.get_start()) + w[0] + "*".repeat(w.length() - 1) + out.substr(m.get_end())
	return out
