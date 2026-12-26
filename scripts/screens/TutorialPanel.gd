## TutorialPanel.gd: the paged "how it works" panel.
##
## Shown over the first match the first time you play, and from How to play.
## Each page is a picture (res://art/ui/tutorial/<n>.png, placeholders taken
## from the game itself; see docs/ART_BRIEF_MENU.md) next to a short text.
## Arrows, A/D, left/right or a swipe turn pages; the last page's button
## closes it.
class_name TutorialPanel
extends Control

signal closed

## Left out of the first page on desktop.
const PHONE_TIP := "On a phone, put your thumb down anywhere and a joystick appears under it. Prefer to slide your finger? Pause and tap Touch control. "
const PAGES := [
	{"title": "MOVE AND SHOOT", "img": "move", "text": "Your paddle follows the mouse. On a phone, put your thumb down anywhere and a joystick appears under it. Prefer to slide your finger? Pause and tap Touch control. Arrow keys and WASD work too.\n\nHit the puck into her goal. Banks off the walls beat her more often than raw speed, and she can't cover every angle.\n\nPress [color=#FFC94F]V[/color] or the view button to swap between the player view and the top view."},
	{"title": "HEAT AND POWERS", "img": "heat", "text": "Every hit, save and bank shot fills your [color=#3FD7FF]Heat[/color] bar.\n\nWhen it's full, press [color=#FFC94F]Space[/color], click the table or tap [color=#FFC94F]POWER[/color] to fire the power you picked on the roster.\n\nYou start with Sticky, which costs a third of the bar. Level up for more, and beat a girl in all three of her matches to learn hers."},
	{"title": "WIN HER OVER", "img": "strip", "text": "Her hearts are her [color=#FF4F8B]Composure[/color]. Every goal you score knocks one off, and a power goal knocks off a whole layer.\n\nWhen her hearts run out, a layer of her outfit comes off and she gets weaker: slower paddle, slower reactions, smaller paddle.\n\nWin three matches against a girl to win her over."},
	{"title": "HER TRICKS", "img": "tricks", "text": "Every girl has a passive that's always on and a signature move she fires when her meter fills.\n\nYou'll see a warning when she readies it, with a tip on how to counter it. Pause to see her card: hearts, outfit and meter.\n\nFirst to 3 goals wins. Good luck."},
]

var page := 0
var _title: Label
var _pic: TextureRect
var _text: RichTextLabel
var _count: Label
var _prev: Button
var _next: Button
var _swipe_x := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.78)
	UI.fill(dim)
	add_child(dim)
	var vs := get_viewport_rect().size
	var tall := vs.y > vs.x * 1.05
	var w := minf(1120.0, vs.x - 40.0)
	var h := 600.0 if not tall else minf(1040.0, vs.y - 120.0)
	var card := _Card.new()
	card.size = Vector2(w, h)
	card.position = ((vs - card.size) * 0.5).floor()
	add_child(card)
	_title = UI.heading("", 54 if not tall else 46, Color.WHITE, "Rajdhani-Bold")
	_title.position = Vector2(40, 8)
	_title.size = Vector2(w - 80, 70)
	_title.add_theme_color_override("font_shadow_color", Color(UI.PINK, 0.9))
	_title.add_theme_constant_override("shadow_offset_x", 4)
	_title.add_theme_constant_override("shadow_offset_y", 4)
	card.add_child(_title)
	var body: BoxContainer = HBoxContainer.new() if not tall else VBoxContainer.new()
	body.position = Vector2(40, 96)
	body.size = Vector2(w - 80, h - 190)
	body.add_theme_constant_override("separation", 30)
	card.add_child(body)
	var frame := PanelContainer.new()
	var fs := UI.box(Color(0, 0, 0, 0.6), 6, UI.CYAN, 2)
	fs.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", fs)
	body.add_child(frame)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.custom_minimum_size = Vector2(520, 330) if not tall else Vector2(w - 90, 420)
	frame.add_child(_pic)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text.add_theme_font_size_override("normal_font_size", 21 if not tall else 24)
	_text.add_theme_color_override("default_color", UI.INK)
	body.add_child(_text)
	var nav := HBoxContainer.new()
	nav.position = Vector2(w - 470, h - 86)
	nav.size = Vector2(430, 64)
	nav.alignment = BoxContainer.ALIGNMENT_END
	nav.add_theme_constant_override("separation", 16)
	card.add_child(nav)
	_prev = UI.button("", func(): _turn(-1), 30, UI.CYAN, "left")
	_prev.custom_minimum_size = Vector2(70, 56)
	nav.add_child(_prev)
	_count = UI.heading("", 40, Color.WHITE, "Rajdhani-Bold")
	_count.custom_minimum_size = Vector2(90, 0)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(_count)
	_next = UI.button("NEXT", func(): _turn(1), 26, UI.PINK, "right")
	_next.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next.custom_minimum_size = Vector2(140, 56)
	nav.add_child(_next)
	var skip := UI.button("Skip", _close, 18, UI.LINE, "forward")
	skip.position = Vector2(40, h - 80)
	card.add_child(skip)
	_show()
	_next.call_deferred("grab_focus")


func _turn(d: int) -> void:
	if page + d >= PAGES.size():
		_close()
		return
	page = clampi(page + d, 0, PAGES.size() - 1)
	_show()


func _show() -> void:
	var p: Dictionary = PAGES[page]
	_title.text = String(p.title)
	_pic.texture = ArtAssets.ui("tutorial/" + String(p.img))
	_text.text = String(p.text).replace(PHONE_TIP, "") if GameState.is_desktop() else String(p.text)
	_count.text = "%d/%d" % [page + 1, PAGES.size()]
	_prev.disabled = page == 0
	var last := page == PAGES.size() - 1
	_next.text = "GOT IT" if last else "NEXT"
	_next.icon = ArtAssets.icon("check" if last else "right")


func _close() -> void:
	GameState.tutorial_seen = true
	GameState.save()
	closed.emit()
	queue_free()


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_right") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_D):
		_turn(1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_left") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_A):
		_turn(-1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenTouch:
		if e.pressed:
			_swipe_x = e.position.x
		elif absf(e.position.x - _swipe_x) > 90.0:
			_turn(-1 if e.position.x > _swipe_x else 1)


## The panel: a dark slab with a pink slab behind it at an angle.
class _Card extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_colored_polygon(PackedVector2Array([Vector2(-14, 26), Vector2(w - 40, -10), Vector2(w + 12, h - 30), Vector2(10, h + 14)]), UI.PINK)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 12), Vector2(w, 0), Vector2(w - 8, h), Vector2(6, h - 6)]), Color("#1E1A26"))
		draw_line(Vector2(0, 12), Vector2(w, 0), Color(UI.CYAN, 0.8), 3.0)
