## Points a real mouse at every explained icon and checks a card comes up
## (nothing covers the icon) with text in it, inside the window.
##   godot --headless --path . -s tools/tip_test.gd [-- shots=/some/dir/]
## With shots=, run it with a display instead of --headless.
extends SceneTree

var bad := 0
var shots := ""
var main
var _tip_text := ""


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.substr(6)
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.reset_progress()
	gs.age_ok = true
	gs.tutorial_seen = true
	gs.prologue_seen = true
	gs.fullscreen = false
	gs.level = 4
	gs.progress = {"mila": 3, "brooke": 1}
	root.size = Vector2i(1280, 800)
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait(3)
	main._show(load("res://scripts/screens/PreMatchScreen.gd").new(main, "brooke", 1, {"mode": "story"}))
	await _wait(3)
	await _point("loadout", _icons(main.current, ["powers/powerstrike", "passives/knockback", "powers/sticky"]))
	main._show(load("res://scripts/screens/RosterScreen.gd").new(main))
	await _wait(3)
	await _point("roster", _icons(main.current, ["powers/powerstrike", "passives/knockback", "icons/question"]))
	_check(_tip_text.contains("Secret powers"), "locked girl: card keeps the secret")
	await _point("strip", [main.current.shot_btns["sticky"], main.current.shot_btns["slowmo"], main.current.shot_btns["powerstrike"], main.current.shot_btns["swerve"]])
	_check(_tip_text.contains("Secret power"), "locked power on the strip: card keeps the secret")
	_secrets(gs)
	gs.progress["roxie"] = 1
	_check(gs.is_unlocked("roxie") and not gs.is_unlocked("ada"), "Roxie reached, Ada not")
	main._show(load("res://scripts/screens/RosterScreen.gd").new(main))
	await _wait(3)
	_secrets(gs)
	gs.progress.erase("roxie")
	main.play_match("brooke", 1, {"mode": "story", "powerups": ["energy"]})
	await _wait(3)
	main.current.countdown = 1000.0
	await _point("match", _icons(main.current, ["powerups/energy"]))
	main.current._toggle_pause()
	await _wait(3)
	await _point("pause", _icons(main.current, ["powers/powerstrike", "passives/knockback"]))
	for id in gs.order():
		var h: Dictionary = gs.heroine(id)
		var k := String(h.get("player_power", h.get("signature", "")))
		_check(gs.power_desc(k).length() > 20, "%s has a description" % k)
	print("tip test: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


## Nothing on screen names or pictures a power of a girl you haven't reached.
func _secrets(gs) -> void:
	var seen := ""
	for n in main.current.find_children("*", "Control", true, false):
		if n is Label or n is Button:
			seen += n.text + "\n"
		if n is Button and n.icon:
			seen += n.icon.resource_path + "\n"
		if n is TextureRect and n.texture:
			seen += n.texture.resource_path + "\n"
		seen += n.tooltip_text + "\n"
	for id in gs.order():
		var h: Dictionary = gs.heroine(id)
		var leaks := false
		for w in [h["signature_name"], h.get("player_power_name", h["signature_name"]), "powers/%s.png" % h["signature"], "powers/%s.png" % h.get("player_power", h["signature"]), "passives/%s.png" % h.get("passive", "none")]:
			leaks = leaks or seen.contains(w)
		_check(leaks == gs.is_unlocked(id), "%s: powers %s" % [id, "shown" if gs.is_unlocked(id) else "hidden"])


func _icons(n: Node, names: Array) -> Array:
	var out := []
	var meter = n.get("her_meter")
	var banners = n.get("banners")
	for nm in names:
		var tex = load("res://art/ui/%s.png" % nm)
		for r in n.find_children("*", "TextureRect", true, false):
			# Her power meter and the match banners show the same icons but
			# are not hover targets.
			if r.texture == tex and r.is_visible_in_tree() and not (meter and meter.is_ancestor_of(r)) and not (banners and banners.is_ancestor_of(r)):
				out.append(r)
				break
	_check(out.size() == names.size(), "found %s" % [names])
	return out


func _point(where: String, ctls: Array) -> void:
	for i in ctls.size():
		var c: Control = ctls[i]
		_move(c.get_global_rect().get_center())
		await _wait(4)
		var tip = _tip()
		_check(tip != null, "%s %d: hovering shows a card" % [where, i])
		if tip:
			_tip_text = ""
			for l in tip.card.find_children("*", "Label", true, false):
				_tip_text += l.text + "\n"
			var r: Rect2 = tip.card.get_global_rect()
			_check(root.get_visible_rect().encloses(r) and not r.intersects(c.get_global_rect()), "%s %d: card on screen, beside the icon" % [where, i])
			if shots != "":
				await _wait(15)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s%s%d.png" % [shots, where, i])
		_move(Vector2(640, 798))
		await _wait(3)
		_check(_tip() == null, "%s %d: card goes away" % [where, i])


func _tip():
	for n in root.get_children():
		if n is CanvasLayer and n.get_script() == load("res://scripts/InfoTip.gd") and not n.is_queued_for_deletion():
			return n
	return null


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	root.push_input(e, true)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print(("ok   " if ok else "FAIL ") + what)


func _wait(n: int) -> void:
	for i in n:
		await process_frame
