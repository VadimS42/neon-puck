## Headless check on the story text: plays every conversation, both answers of
## every choice, and fails on a line too long for the dialogue box or on a
## phrase the style guide bans (docs/DIALOGUE_STYLE.md).
##   godot --headless --path . -s tools/dialogue_test.gd
extends SceneTree

const MAX_BOX := 280.0
const MAX_BARK := 70
const BANNED := ["honestly", "here's the thing", "the thing is", "let that sink in", "—", "–"]

var bad := 0
var tallest := 0.0
var count := 0


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.age_ok = true
	gs.prologue_seen = true
	root.size = Vector2i(1280, 800)
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var vn_script = load("res://scripts/screens/VNScreen.gd")
	var d: Dictionary = gs.data
	var scenes := [["celeste", d.prologue], ["celeste", d.finale.before], ["celeste", d.finale.after]]
	for r in d.finale.rounds:
		scenes.append([r.id, r.before])
	for id in d.order:
		for m in d.heroines[id].matches:
			scenes.append([id, m.before])
			scenes.append([id, m.after])
		for tier in d.heroines[id].barks.values():
			for b in tier.values():
				for line in (b if b is Array else [b]):
					_text(line)
					if String(line).length() > MAX_BARK:
						_fail("in-match line too long", line)
	for s in scenes:
		for pick in 2:
			var over := [false]
			var vn = vn_script.new(main, s[0], s[1], func(): over[0] = true)
			main.add_child(vn)
			while not over[0]:
				if vn._choices != null:
					vn._choose(vn.lines[vn.idx].options[pick])
					continue
				await process_frame
				count += 1
				_text(vn.text_lbl.text)
				for tag in ["LUX:", "NYX:", "BOTH:"]:
					if vn.text_lbl.text.contains(tag):
						_fail("twins sharing a box", vn.text_lbl.text)
				var h: float = vn.box.get_combined_minimum_size().y
				tallest = maxf(tallest, h)
				if h > MAX_BOX:
					_fail("line too long for the box", vn.text_lbl.text)
				vn._next()
			vn.free()
	print("dialogue test: %s (%d lines shown, tallest box %d px)" % ["OK" if bad == 0 else "%d FAILED" % bad, count, tallest])
	quit(mini(bad, 1))


func _text(line: String) -> void:
	for b in BANNED:
		if line.to_lower().contains(b):
			_fail("banned: " + b, line)


func _fail(why: String, line: String) -> void:
	bad += 1
	print("FAIL %s | %s" % [why, line])
