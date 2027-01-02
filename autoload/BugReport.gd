## BugReport.gd (autoload "BugReport")
##
## The "Report a problem" window: F8 on any screen, or the buttons on the
## title screen and in the pause menu. A report goes to the small mail server
## in the bug report kit (D:\game5\bug-report-kit), which emails it on and
## keeps nothing. Nothing is ever sent unless the player presses Send.
## What a report contains is listed for players in data/credits.txt (PRIVACY):
## keep that text and NOTE below true if you change what is sent.
extends CanvasLayer

## The address deploy.cmd shows, with /report at the end, for example
## "https://game-reports.NAME.workers.dev/report". While this is empty the
## window, its buttons and F8 are all switched off.
const ADDRESS := ""
## Spelled exactly as in GAMES in the kit's server/wrangler.toml.
const GAME := "Overdrive Angels"
const KINDS := ["Bug", "Text mistake", "Idea"]
const NOTE := "Sends your text, a picture of the game as it looked just now, the game's log, and your system, graphics card and processor."

## The window is about to cover the game. A running match pauses itself.
signal opened

var address := ADDRESS
var _root: Control
var _text: TextEdit
var _note: Label
var _send: Button
var _kinds: Array[Button] = []
var _http := HTTPRequest.new()
var _picture := ""
var _opening := false
var _sending := false
var _was_paused := false
var _focus: Control


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Its buttons should still click while the game behind is stopped.
	SFX.process_mode = Node.PROCESS_MODE_ALWAYS
	_http.timeout = 40.0
	add_child(_http)
	_build()


func enabled() -> bool:
	return address != ""


func is_open() -> bool:
	return _root.visible


func _build() -> void:
	_root = Control.new()
	UI.fill(_root)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	_root.add_child(UI.fill(dim))
	var m := MarginContainer.new()
	UI.fill(m)
	m.add_theme_constant_override("margin_top", 24)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(m)
	var p := UI.panel(UI.PANEL, 18, UI.CYAN)
	p.custom_minimum_size = Vector2(680, 0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Phones: at the top, clear of the on-screen keyboard.
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if GameState.is_phone() else Control.SIZE_SHRINK_CENTER
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("Report a problem", 34, UI.CYAN))
	var kr := HBoxContainer.new()
	kr.add_theme_constant_override("separation", 10)
	v.add_child(kr)
	var group := ButtonGroup.new()
	for k: String in KINDS:
		var b := UI.button(k, func(): pass, 20, UI.PINK)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kr.add_child(b)
		_kinds.append(b)
	_kinds[0].button_pressed = true
	_text = TextEdit.new()
	_text.custom_minimum_size = Vector2(0, 190)
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.placeholder_text = "What happened, and what did you do just before?"
	_text.add_theme_font_size_override("font_size", 20)
	_text.add_theme_color_override("font_color", UI.INK)
	_text.add_theme_color_override("font_placeholder_color", Color(UI.INK_SOFT, 0.7))
	_text.add_theme_stylebox_override("normal", UI.box(UI.BG, 8, UI.LINE, 1))
	_text.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 8, UI.CYAN, 1))
	v.add_child(_text)
	_note = UI.wrap_label(NOTE, 16, UI.INK_SOFT)
	# Two lines tall whatever it says, so the buttons don't jump.
	_note.custom_minimum_size = Vector2(0, 48)
	v.add_child(_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_send = UI.button("Send", _on_send, 22, UI.PINK, "forward")
	row.add_child(_send)
	row.add_child(UI.button("Close", close, 22, UI.LINE, "close"))
	for b: Button in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## F8 opens and closes it; Esc (or Android's Back) closes it.
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F8:
		get_viewport().set_input_as_handled()
		if is_open():
			close()
		else:
			open()
	elif is_open() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	if not enabled() or is_open() or _opening:
		return
	_opening = true
	# The picture is taken before this window covers the game.
	_picture = ""
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_picture = _shrink(get_viewport().get_texture().get_image())
	_opening = false
	opened.emit()
	_focus = get_viewport().gui_get_focus_owner()
	_was_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _sending:
		_say(NOTE, UI.INK_SOFT)
	_root.show()
	_text.grab_focus()


func close() -> void:
	if not is_open():
		return
	_root.hide()
	get_tree().paused = _was_paused
	if is_instance_valid(_focus) and _focus.is_visible_in_tree():
		_focus.grab_focus()


func _say(text: String, color: Color) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", color)


static func _shrink(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var k := 1280.0 / maxi(img.get_width(), img.get_height())
	if k < 1.0:
		img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)))
	return Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.8))


func _on_send() -> void:
	if _sending:
		return
	var said := _text.text.strip_edges()
	if said == "":
		_say("Write what happened first.", UI.GOLD)
		_text.grab_focus()
		return
	_sending = true
	_send.disabled = true
	_say("Sending...", UI.INK_SOFT)
	var kind := 0
	for i in _kinds.size():
		if _kinds[i].button_pressed:
			kind = i
	# The server takes 8000 characters at most, these lines included.
	var t := said.left(6000) + "\n\n%s %s\n%s %s, %s, %s\n" % [
		GAME, ProjectSettings.get_setting("application/config/version", ""),
		OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), OS.get_processor_name()]
	var body := {"game": GAME, "kind": KINDS[kind], "text": t, "log": _log(), "picture": _picture}
	var ok := _http.request(address, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) == OK
	if ok:
		var a: Array = await _http.request_completed
		ok = a[0] == HTTPRequest.RESULT_SUCCESS and a[1] == 204
		if not ok:
			print("report not sent: result %d, code %d" % [a[0], a[1]])
	_sending = false
	_send.disabled = false
	if ok:
		# Anything typed while it was on its way stays.
		if _text.text.strip_edges() == said:
			_text.text = ""
		_say("It's sent. Thank you!", UI.GOOD)
	else:
		_say("It couldn't be sent. Are you online? Your text is still here, so you can try again.", UI.BAD)


## The end of the log, without the player's name (it is in the folder names).
static func _log() -> String:
	var t := FileAccess.get_file_as_string("user://logs/godot.log").right(10000)
	for who in ["USERNAME", "USER"]:
		var n := OS.get_environment(who)
		if n.length() > 1:
			t = t.replace(n, "somebody")
	return t
