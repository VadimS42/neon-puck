## Headless check that menu and match text says "them" for the twins and stays
## "her" for everyone else. Prints what the twins' text turns into.
##   godot --headless --path . -s tools/plural_test.gd
extends SceneTree


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	var ui = load("res://scripts/UI.gd")
	var bad := 0
	# Every quoted line on the screens that passes through UI.about, plus the
	# power and power-up descriptions.
	var lines := []
	var quoted := RegEx.create_from_string("\"([^\"]*)\"")
	for f in ["MatchScreen", "RosterScreen", "ResultScreen"]:
		for row in FileAccess.get_file_as_string("res://scripts/screens/%s.gd" % f).split("\n"):
			if row.contains("UI.about("):
				for m in quoted.search_all(row):
					lines.append(m.get_string(1).replace("%s", "Twins"))
	for p in gs.prog["powerups"] + gs.prog["powers"] + [gs.prog["starter_power"]]:
		lines.append(String(p["desc"]))
	for a in gs.data["attitude"]:
		lines.append(String(a))
	var single := RegEx.create_from_string("(?i)\\b(her|hers|she|she's)\\b")
	for line in lines:
		var t: String = ui.about("twins", line)
		if t != line:
			print("  ", t)
		if single.search(t) != null or ui.about("mila", line) != line:
			bad += 1
			print("FAIL ", t)
	if ui.about("twins", "Challenge her") != "Challenge them":
		bad += 1
	print("plural test: %s (%d lines)" % ["OK" if bad == 0 else "%d FAILED" % bad, lines.size()])
	quit(mini(bad, 1))
