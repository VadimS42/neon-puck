## Headless check that Back works in the Pro Shop from every way in, with a
## real mouse click and with Esc.
##   godot --headless --path . -s tools/back_test.gd
extends SceneTree

var bad := 0
var main


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.age_ok = true
	gs.prologue_seen = true
	gs.level = 4
	gs.tips = 1200
	gs.powerups = {"energy": 2}
	root.size = Vector2i(1280, 800)
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait()
	var ctx := {"mode": "pickup", "target": 3}
	for by in ["click", "Esc"]:
		main.show_roster()
		await _shop_and_back("roster", by, "RosterScreen")
		main.prematch("mila", 0, ctx)
		# A power-up picked before the visit is still picked after it.
		main.current.chosen.append("energy")
		await _shop_and_back("loadout", by, "PreMatchScreen")
		_check("loadout, %s: same match" % by, _at("PreMatchScreen") \
				and main.current.ctx.get("mode") == "pickup")
		_check("loadout, %s: picks kept" % by, _at("PreMatchScreen") \
				and main.current.chosen == ["energy"])
		main.show_shop(main.show_cups)
		await _wait()
		await _back(by)
		_check("cups, %s: Back leaves the shop" % by, _at("CupScreen"))
	print("back test: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


func _shop_and_back(from: String, by: String, want: String) -> void:
	await _wait()
	await _click("Pro Shop")
	_check("%s, %s: shop opens" % [from, by], _at("ShopScreen"))
	# Looking at both tabs rebuilds the page on top of the button.
	await _click("Power-ups")
	await _click("Gear")
	await _back(by)
	_check("%s, %s: Back goes to %s (got %s)" % [from, by, want, _name()], _at(want))


func _back(by: String) -> void:
	if by == "click":
		await _click("Back")
		return
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = "ui_cancel"
		e.pressed = down
		Input.parse_input_event(e)
	await _wait()


func _click(text: String) -> void:
	for b: Button in main.current.find_children("*", "Button", true, false):
		if b.text != text:
			continue
		var at := b.get_global_rect().get_center()
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = at
			e.global_position = at
			e.pressed = down
			root.push_input(e, true)
		await _wait()
		return
	_check("no %s button" % text, false)


## Screens by name: naming their classes here would compile them before the
## autoloads they use exist.
func _name() -> String:
	return main.current.get_script().get_global_name()


func _at(screen: String) -> bool:
	return _name() == screen


func _wait() -> void:
	for i in 4:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		bad += 1
