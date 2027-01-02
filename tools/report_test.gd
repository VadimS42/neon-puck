## Headless check of the "Report a problem" window against a stand-in server
## on this computer. Nothing leaves it.
##   godot --headless --path . -s tools/report_test.gd
extends SceneTree

const PORT := 18765
var bad := 0
var main
var rep
var server := TCPServer.new()
var got := ""


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.age_ok = true
	gs.prologue_seen = true
	gs.tutorial_seen = true
	root.size = Vector2i(1280, 800)
	rep = root.get_node("BugReport")
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait()

	rep.address = ""
	await _key(KEY_F8)
	main.show_menu()
	await _wait()
	_check("no address: F8 does nothing", not rep.is_open())
	_check("no address: no menu button", _button(main.current, "Report a problem") == null)

	rep.address = "http://127.0.0.1:%d/report" % PORT
	main.show_menu()
	await _wait()
	_button(main.current, "Report a problem").pressed.emit()
	await _wait()
	_check("menu button opens it", rep.is_open() and paused)
	await _key(KEY_ESCAPE)
	_check("Esc closes it, game runs", not rep.is_open() and not paused)

	main.play_match("mila", 0, {"mode": "pickup", "target": 3})
	await _wait()
	_check("pause menu has the button", _button(main.current, "Report a problem") != null)
	await _key(KEY_F8)
	_check("F8 opens it in a match", rep.is_open())
	await _key(KEY_ESCAPE)
	_check("match is still paused after it", not rep.is_open() and not paused and main.current.paused)
	await _key(KEY_F8)
	await _key(KEY_F8)
	_check("F8 closes it too", not rep.is_open())

	await _key(KEY_F8)
	rep._on_send()
	_check("empty text isn't sent", not rep._sending)
	server.listen(PORT, "127.0.0.1")
	rep._text.text = "The puck é fell"
	rep._kinds[2].button_pressed = true
	rep._picture = "QUJD"
	rep._on_send()
	await _answer("204 No Content")
	_check("posts to /report", got.begins_with("POST /report "))
	var b = JSON.parse_string(got.get_slice("\r\n\r\n", 1))
	_check("the server's fields", b is Dictionary and b.get("game") == "Overdrive Angels" and b.get("kind") == "Idea" \
			and b.get("picture") == "QUJD" and b.get("log") is String and String(b.get("text")).begins_with("The puck é fell"))
	_check("sent: text cleared", rep._text.text == "" and not rep._send.disabled)
	rep._text.text = "again"
	rep._on_send()
	await _answer("502 Bad Gateway")
	_check("refused: text kept, can retry", rep._text.text == "again" and not rep._send.disabled and "couldn't" in rep._note.text)
	rep.close()
	print("report test: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


## Takes one request, answers it, and waits for the window to notice.
func _answer(status: String) -> void:
	got = ""
	var raw := PackedByteArray()
	var peer: StreamPeerTCP
	var t0 := Time.get_ticks_msec()
	while rep._sending and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		if peer == null:
			if server.is_connection_available():
				peer = server.take_connection()
			continue
		peer.poll()
		if got == "" and peer.get_available_bytes() > 0:
			raw.append_array(peer.get_data(peer.get_available_bytes())[1])
			var s := raw.get_string_from_utf8()
			var cut := s.find("\r\n\r\n")
			if cut >= 0:
				var head := s.left(cut)
				var need := int(head.to_lower().get_slice("content-length:", 1).get_slice("\r\n", 0))
				if s.substr(cut + 4).to_utf8_buffer().size() >= need:
					got = s
					peer.put_data(("HTTP/1.1 %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % status).to_utf8_buffer())
	_check("answered (%s)" % status, got != "" and not rep._sending)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait()


func _button(from: Node, text: String) -> Button:
	for b: Button in from.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			return b
	return null


func _wait() -> void:
	for i in 4:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		bad += 1
