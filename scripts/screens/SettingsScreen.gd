## SettingsScreen.gd: difficulty, gallery unlock, display, sound, reset.
class_name SettingsScreen
extends Control

## Slide steering: paddle travel per finger travel.
const SLIDE_SPEEDS := {1.0: "Slow", 1.5: "Normal", 2.0: "Fast", 2.75: "Very fast"}

var main
var back: Callable
var diff_btns := {}
var unlock_btn: Button


func _init(m, b: Callable) -> void:
	main = m
	back = b


func _ready() -> void:
	add_child(UI.background())
	var c := CenterContainer.new()
	UI.fill(c)
	add_child(c)
	var p := UI.panel(UI.PANEL, 20, UI.CYAN)
	p.custom_minimum_size = Vector2(700, 0)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UI.label("Settings", 36, UI.CYAN))
	v.add_child(UI.label("Difficulty", 22))
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 10)
	v.add_child(dr)
	for key in ["story", "normal", "hard"]:
		var k: String = key
		var b := UI.button(String(GameState.data["difficulty"][k].get("label", k)), func(): _set_diff(k), 20, UI.PINK)
		b.toggle_mode = true
		dr.add_child(b)
		diff_btns[k] = b
	v.add_child(UI.wrap_label("Story: she's slower and your Heat fills faster. Hard: she's quicker and reads the puck sooner.", 16, UI.INK_SOFT))
	unlock_btn = UI.button("", _toggle_unlock, 20, UI.CYAN, "flask")
	v.add_child(unlock_btn)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	v.add_child(trow)
	var joy_btn := UI.button(_joy_text(), func(): pass, 20, UI.CYAN, "joystick")
	var tc_btn := UI.button(GameState.touch_control_text(), func(): pass, 20, UI.GOLD, "touch")
	tc_btn.pressed.connect(func():
		GameState.toggle_touch_control()
		tc_btn.text = GameState.touch_control_text()
		joy_btn.text = _joy_text())
	trow.add_child(tc_btn)
	joy_btn.pressed.connect(func():
		if GameState.touch_control == "slide":
			var s := SLIDE_SPEEDS.keys()
			GameState.slide_speed = s[(_slide_index() + 1) % s.size()]
			GameState.save()
			joy_btn.text = _joy_text()
			return
		var steps := [0.3, 0.45, 0.65, 0.9]
		var i := 0
		for k in steps.size():
			if absf(steps[k] - GameState.joy_speed) < 0.01:
				i = k
		GameState.joy_speed = steps[(i + 1) % steps.size()]
		GameState.save()
		joy_btn.text = _joy_text())
	trow.add_child(joy_btn)
	# Joystick and slide steering are for fingers.
	trow.visible = not GameState.is_desktop()
	for b: Button in [tc_btn, joy_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tp_btn := UI.button("", func(): pass, 20, UI.GOLD, "bolt")
	tp_btn.text = "Test: unlimited power %s" % ("ON" if GameState.test_power else "off")
	tp_btn.pressed.connect(func():
		GameState.test_power = not GameState.test_power
		GameState.save()
		tp_btn.text = "Test: unlimited power %s" % ("ON" if GameState.test_power else "off"))
	v.add_child(tp_btn)
	var sfw_btn := UI.button("All-ages mode: on" if GameState.sfw else "All-ages mode: off", func(): pass, 20, UI.CYAN, "shield")
	sfw_btn.pressed.connect(func():
		GameState.sfw = not GameState.sfw
		GameState.save()
		sfw_btn.text = "All-ages mode: on" if GameState.sfw else "All-ages mode: off")
	var talk_btn := UI.button(_talk_text(), func(): pass, 20, UI.PINK, "talk")
	talk_btn.pressed.connect(func():
		GameState.skip_dialogue = not GameState.skip_dialogue
		GameState.save()
		talk_btn.text = _talk_text())
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	v.add_child(srow)
	for b: Button in [sfw_btn, talk_btn]:
		srow.add_child(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fs := UI.button("Toggle fullscreen" if OS.has_feature("web") else "Toggle fullscreen (F11)", func():
		GameState.set_fullscreen(not GameState.fullscreen), 20, UI.CYAN, "screen")
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 10)
	v.add_child(grow)
	grow.add_child(fs)
	var gfx := UI.button("", func(): pass, 20, UI.GOLD, "graphics")
	gfx.text = "Graphics: %s" % ("Low (smoother)" if GameState.low_graphics() else "High")
	gfx.pressed.connect(func():
		GameState.graphics = "high" if GameState.low_graphics() else "low"
		GameState.save()
		main.show_settings(back))
	grow.add_child(gfx)
	for b: Button in [fs, gfx]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var snd := UI.button("Sound: on" if SFX.enabled else "Sound: off", func(): pass, 20, UI.CYAN, "sound_on" if SFX.enabled else "sound_off")
	snd.pressed.connect(func():
		SFX.enabled = not SFX.enabled
		snd.icon = ArtAssets.icon("sound_on" if SFX.enabled else "sound_off")
		snd.text = "Sound: on" if SFX.enabled else "Sound: off")
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 10)
	v.add_child(arow)
	arow.add_child(snd)
	var mus := UI.button("Music: on" if Music.enabled else "Music: off", func(): pass, 20, UI.CYAN, "music_on" if Music.enabled else "music_off")
	mus.pressed.connect(func():
		Music.set_enabled(not Music.enabled)
		mus.icon = ArtAssets.icon("music_on" if Music.enabled else "music_off")
		mus.text = "Music: on" if Music.enabled else "Music: off")
	arow.add_child(mus)
	var st := UI.button("", func(): pass, 20, UI.PINK, "track")
	st.text = "Soundtrack: %s" % ("Synthwave" if GameState.soundtrack == "synthwave" else "Classic")
	st.pressed.connect(func():
		GameState.soundtrack = "classic" if GameState.soundtrack == "synthwave" else "synthwave"
		GameState.save()
		Music.refresh()
		st.text = "Soundtrack: %s" % ("Synthwave" if GameState.soundtrack == "synthwave" else "Classic"))
	arow.add_child(st)
	for b: Button in [snd, mus, st]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.button("Reset story progress", func():
		GameState.reset_progress()
		main.show_settings(back), 18, UI.BAD, "trash"))
	var bk := UI.button("Back", back, 22, UI.LINE, "back")
	v.add_child(bk)
	_refresh()
	diff_btns[GameState.difficulty].call_deferred("grab_focus")


func _set_diff(k: String) -> void:
	GameState.difficulty = k
	GameState.save()
	_refresh()


func _toggle_unlock() -> void:
	GameState.unlock_all = not GameState.unlock_all
	GameState.save()
	_refresh()


func _refresh() -> void:
	for k in diff_btns:
		(diff_btns[k] as Button).button_pressed = k == GameState.difficulty
	unlock_btn.text = "Test mode ON: any girl, any match, every power" if GameState.unlock_all else "Test mode: off (click to unlock every girl, match and power)"


func _slide_index() -> int:
	var s := SLIDE_SPEEDS.keys()
	for i in s.size():
		if absf(float(s[i]) - GameState.slide_speed) < 0.01:
			return i
	return 1


func _talk_text() -> String:
	return "Story dialogue: %s" % ("always skip" if GameState.skip_dialogue else "on")


func _joy_text() -> String:
	if GameState.touch_control == "slide":
		return "Slide speed: %s" % SLIDE_SPEEDS.values()[_slide_index()]
	var names := {0.3: "Slow", 0.45: "Normal", 0.65: "Fast", 0.9: "Very fast"}
	var n := "Normal"
	for k in names:
		if absf(float(k) - GameState.joy_speed) < 0.01:
			n = names[k]
	return "Joystick speed: %s" % n


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		back.call()
