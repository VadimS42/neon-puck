## VNScreen.gd: dialogue before and after each match.
## Click / Enter / Space advances; Skip jumps to the end. A line can also be
## a choice: pick an option, hear its lines, and the scene carries on.
class_name VNScreen
extends Control

var main
var heroine_id := ""
var lines: Array = []
var done: Callable
var idx := -1
var portrait: HeroinePortrait
var name_lbl: Label
var text_lbl: Label
var _finished := false
var _spoken := true
## The option buttons while you are choosing, or null.
var _choices: VBoxContainer
var hint: Label
var skip_btn: Button
var box: PanelContainer

## The dialogue box: its bottom edge stays put and long lines grow it upwards.
const BOX_BOTTOM := 760.0
const BOX_H := 200.0


func _init(m, id: String, ls: Array, on_done: Callable) -> void:
	main = m
	heroine_id = id
	lines = _split(ls)
	done = on_done


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.background())
	portrait = HeroinePortrait.new(heroine_id, 0, "vn")
	portrait.position = Vector2(390, 30)
	portrait.size = Vector2(500, 560)
	add_child(portrait)
	box = UI.panel(Color(UI.PANEL, 0.95), 18, UI.hcolor(heroine_id) if heroine_id != "" else UI.PINK)
	box.position = Vector2(80, BOX_BOTTOM - BOX_H)
	box.size = Vector2(1120, BOX_H)
	box.resized.connect(func(): box.position.y = BOX_BOTTOM - box.size.y)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	name_lbl = UI.label("", 26, UI.hcolor(heroine_id))
	v.add_child(name_lbl)
	text_lbl = UI.wrap_label("", 24)
	text_lbl.custom_minimum_size = Vector2(1080, 0)
	v.add_child(text_lbl)
	skip_btn = UI.button("Skip scene", _finish, 26, UI.CYAN, "forward")
	add_child(skip_btn)
	_fit_skip()
	get_viewport().size_changed.connect(_fit_skip)
	hint = UI.label("Click or press Space to continue", 15, UI.INK_SOFT)
	hint.position = Vector2(960, 770)
	add_child(hint)
	_next()


## Finger-sized in the top right corner. Upright phones shrink this screen to
## their width, so the button is drawn bigger there.
func _fit_skip() -> void:
	var tall: bool = main.is_portrait_window(get_window())
	var s := Vector2(330, 130) if tall else Vector2(200, 76)
	skip_btn.add_theme_font_size_override("font_size", 50 if tall else 29)
	skip_btn.custom_minimum_size = s
	skip_btn.size = s
	skip_btn.position = Vector2(1256 - s.x, 20)


## Gives each twin her own line, so she gets her own box.
func _split(ls: Array) -> Array:
	var out := []
	for L: Dictionary in ls:
		var said := UI.voices(String(L.get("text", ""))) if String(L.get("who", "")) == "twins" else []
		if said.is_empty():
			out.append(L)
		for v: Array in said:
			var part := L.duplicate()
			part["text"] = v[3]
			part["voice"] = v
			out.append(part)
	return out


func _next() -> void:
	idx += 1
	if idx >= lines.size():
		_finish()
		return
	var L: Dictionary = lines[idx]
	var who := String(L.get("who", heroine_id))
	if who == "choice":
		_ask(L.get("options", []))
		return
	text_lbl.add_theme_color_override("font_color", UI.INK)
	var voice: Array = L.get("voice", [])
	box.add_theme_stylebox_override("panel", UI.panel_style(voice[2], 18, voice[1]) if not voice.is_empty() \
			else UI.panel_style(UI.PANEL, 18, UI.hcolor(heroine_id) if heroine_id != "" else UI.PINK))
	if who == "narrator":
		name_lbl.text = ""
		portrait.visible = false
		text_lbl.add_theme_color_override("font_color", UI.INK_SOFT)
	elif who == "you":
		name_lbl.text = "You"
		name_lbl.add_theme_color_override("font_color", UI.CYAN)
		# Whoever spoke last is still there, dimmed, also right after narration.
		portrait.visible = _spoken
		portrait.modulate = Color(0.6, 0.6, 0.65)
	elif who == "extra":
		# Side characters have a name but no art. "alone" clears the screen.
		if L.get("alone", false):
			_spoken = false
		name_lbl.text = String(L.get("name", ""))
		name_lbl.add_theme_color_override("font_color", UI.GOLD)
		portrait.visible = _spoken
		portrait.modulate = Color(0.6, 0.6, 0.65)
	else:
		name_lbl.text = String(voice[0]) if not voice.is_empty() else UI.first_name(who)
		name_lbl.add_theme_color_override("font_color", voice[1] if not voice.is_empty() else UI.hcolor(who))
		_spoken = true
		portrait.visible = true
		portrait.modulate = Color.WHITE
		if portrait.heroine_id != who:
			portrait.heroine_id = who
		portrait.set_expression(String(L.get("e", "neutral")))
	text_lbl.text = UI.clean(String(L.get("text", "")))
	# Containers never shrink by themselves: go back to the normal height.
	box.set_deferred("size", Vector2(1120, BOX_H))


## Shows the options over the portrait; the last line stays readable below.
func _ask(options: Array) -> void:
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 14)
	add_child(_choices)
	hint.hide()
	for o: Dictionary in options:
		var b := UI.button(UI.clean(String(o.get("text", ""))), _choose.bind(o), 24, UI.PINK)
		b.custom_minimum_size = Vector2(760, 64)
		_choices.add_child(b)
	var h := options.size() * 78.0 - 14.0
	_choices.position = Vector2(260, box.position.y - h - 24.0)
	_choices.size = Vector2(760, h)
	(_choices.get_child(0) as Button).call_deferred("grab_focus")


func _choose(option: Dictionary) -> void:
	_choices.queue_free()
	_choices = null
	hint.show()
	# A new array: the story data itself must stay as it is.
	lines = lines.slice(0, idx + 1) + _split(option.get("lines", [])) + lines.slice(idx + 1)
	_next()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	done.call()


## Clicks are read in _input, before any Control can swallow them: the
## portrait and the screen host would otherwise eat every click, which is
## why clicking did nothing in the browser build.
func _input(e: InputEvent) -> void:
	if _finished or _choices != null:
		return
	var click := false
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		click = true
	elif e is InputEventScreenTouch and e.pressed and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true):
		click = true
	if click:
		if skip_btn and skip_btn.get_global_rect().has_point(e.position):
			return
		_next()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_accept") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE):
		_next()
		get_viewport().set_input_as_handled()
