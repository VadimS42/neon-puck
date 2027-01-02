## Headless check that a girl's scene only comes after her last match: every
## story win is clicked through the real screens.
##   godot --headless --path . -s tools/scene_test.gd
extends SceneTree

var bad := 0
var main


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.reset_progress()
	gs.age_ok = true
	gs.prologue_seen = true
	root.size = Vector2i(1280, 800)
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait()
	for id in gs.order():
		var ms: Array = gs.heroine(id)["matches"]
		for mi in ms.size():
			var last: bool = mi == ms.size() - 1
			var rules := MatchRules.new()
			rules.setup(id, mi)
			rules.player_won = true
			main.match_finished(id, mi, true, rules, {"mode": "story"})
			await _wait()
			var who := "%s match %d" % [id, mi + 1]
			_check(who + ": result names a scene only at the end", _has("Scene unlocked") == last)
			_button("Continue").pressed.emit()
			await _wait()
			_check(who + ": dialogue plays", _at("VNScreen"))
			main.current._finish()
			await _wait()
			_check(who + ": then " + ("her scene" if last else "the roster"), _at("SceneViewer" if last else "RosterScreen"))
	_check("one scene seen per girl", gs.scenes_seen.size() == gs.order().size())
	print("scene test: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


func _wait() -> void:
	for i in 4:
		await process_frame


func _at(cls: String) -> bool:
	return main.current.get_script().resource_path.get_file().get_basename() == cls


func _has(text: String) -> bool:
	for l in main.current.find_children("*", "Label", true, false):
		if text in l.text:
			return true
	return false


func _button(text: String) -> Button:
	for b in main.current.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _check(what: String, ok: bool) -> void:
	if not ok:
		bad += 1
		print("FAILED  " + what)
