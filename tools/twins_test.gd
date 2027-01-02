## The twins' powers: never both at once, and only when they help.
## Plays Lux & Nyx against a human-like bot and checks every Pull and Push.
##   godot --headless --path . -s tools/twins_test.gd [-- games=8 bot=mouse match=0 meter=4 dud=1]
## meter=4 fills their meters 4x as fast (more uses to measure); dud=1 spends the
## meter but switches the power off, to compare what it changes.
## "worked" = Pull caught the puck, or Push threw it back over the centre
## line; then what the next 3 s brought: a goal for them or one against.
extends SceneTree

const HumanBot := preload("res://tools/HumanBot.gd")
const DT := 1.0 / 120.0

var overlap := 0.0
var uses := {"twin_pull": 0, "twin_push": 0}
## Per power and situation (a shot at their goal, or a loose puck):
## [uses, worked, scored, conceded]
var stats := {}
var min_gap := 99.0
var meter := 1.0
var dud := false


func _init() -> void:
	var a := {"games": "8", "bot": "mouse"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.difficulty = "normal"
	meter = float(a.get("meter", "1"))
	dud = a.has("dud")
	var n := int(a["games"])
	var secs := 0.0
	var wins := 0
	var matches: Array = [int(a["match"])] if a.has("match") else range(gs.match_count("twins"))
	for mi in matches:
		for g in n:
			var r := _play(mi, g, a["bot"])
			secs += r[0]
			wins += int(r[1])
	var games: int = n * matches.size()
	for k in uses:
		print("%s: %.2f uses a match" % [k, float(uses[k]) / games])
	for k in stats:
		var st: Array = stats[k]
		print("  %-16s %4d uses: worked %3d%%, then scored %3d%%, conceded %3d%%" % [k, st[0], 100 * st[1] / st[0], 100 * st[2] / st[0], 100 * st[3] / st[0]])
	print("both at once: %.2f s in %d matches; shortest gap between powers %.2f s; bot wins %d%%, %.0f s a match" % [overlap, games, min_gap, roundi(100.0 * wins / games), secs / games])
	var ok: bool = overlap == 0.0 and uses["twin_pull"] > 0 and uses["twin_push"] > 0
	print("twins test: %s" % ("OK" if ok else "FAILED"))
	quit(0 if ok else 1)


func _play(mi: int, seed_v: int, profile: String) -> Array:
	var rules := MatchRules.new()
	rules.setup("twins", mi)
	rules.brain.setup(seed_v * 7 + mi)
	rules.twin_brain.setup(seed_v * 11 + mi)
	rules.sim.paddle(0).power_kind = "powerstrike"
	rules.sim.paddle(1).heat_mult *= meter
	rules.twin.heat_mult *= meter
	var bot := HumanBot.new()
	bot.setup(profile, 1000 + seed_v * 13 + mi)
	var sim := rules.sim
	var t := 0.0
	var ended := -99.0  # when the last power stopped
	var was_busy := false
	var open_uses: Array = []  # [kind, time, good]
	while not rules.over and t < 400.0:
		bot.think(rules, DT)
		rules.step(DT)
		t += DT
		var pull: bool = sim.her_magnet_left > 0.0 or (sim.her_hold > 0.0 and sim.her_hold_pad == sim.paddle(1))
		var push: bool = sim.repel_left[1] > 0.0
		if pull and push:
			overlap += DT
		for e in rules.events:
			var kind := String(e.kind)
			if kind == "armed" and uses.has(String(e.get("power", ""))):
				uses[e.power] += 1
				min_gap = minf(min_gap, 0.0 if was_busy else t - ended)
				var name := "%s %s" % [e.power, "shot" if sim.puck_vel.x > 300.0 else "loose"]
				if not stats.has(name):
					stats[name] = [0, 0, 0, 0]
				stats[name][0] += 1
				open_uses.append([name, t, false])
				if dud:
					sim.her_magnet_left = 0.0
					sim.repel_left[1] = 0.0
			elif kind == "goal":
				for u in open_uses:
					stats[u[0]][2 if int(e.scorer) == 1 else 3] += 1
				open_uses.clear()
		rules.events.clear()
		for u in open_uses.duplicate():
			var done: bool = sim.her_hold > 0.0 if String(u[0]).begins_with("twin_pull") else push and sim.puck_pos.x < PuckSim.W * 0.5 and sim.puck_vel.x < 0.0
			if done and not u[2]:
				u[2] = true
				stats[u[0]][1] += 1
			if t - u[1] > 3.0:
				open_uses.erase(u)
		if pull or push:
			ended = t
		was_busy = pull or push
	return [t, rules.player_won]
