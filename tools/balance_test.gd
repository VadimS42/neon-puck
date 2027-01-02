## Balance and feel report: a human-like bot (tools/HumanBot.gd) against
## every girl, with numbers for how the match FEELS as well as who wins.
##   godot --headless --path . -s tools/balance_test.gd -- bot=phone games=20 [only=mila] [diff=normal] [power=none]
## Columns: win %, seconds, score, rally = paddle hits per goal, slow% = time
## the puck crawls, camp = longest she keeps the puck on her half (s),
## her power = signature uses / goals per match, own = own goals she scores
## on herself per match.
extends SceneTree

const HumanBot := preload("res://tools/HumanBot.gd")


func _init() -> void:
	var a := {"games": "20", "bot": "phone", "diff": "normal", "power": "powerstrike"}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.difficulty = a["diff"]
	for id in gs.order():
		if a.has("only") and not (id in String(a["only"]).split(",")):
			continue
		for mi in ([0, 2] if a.has("quick") else range(gs.match_count(id))):
			var n := int(a["games"])
			var s := {}
			for g in n:
				var r := _play(id, mi, g, a["bot"], a["power"])
				for k in r:
					s[k] = float(s.get(k, 0.0)) + float(r[k])
			for k in s:
				s[k] /= n
			print("%-8s m%d %-6s win %3d%%  %4.0fs  %.1f-%.1f  rally %4.1f  slow %4.1f%%  camp %4.1f  power %.1f/%.2f  own %.2f" % [
				id, mi + 1, a["bot"], roundi(s.win * 100), s.t, s.a, s.b, s.rally, s.slow * 100, s.camp, s.pow, s.sig, s.own])
	quit()


func _play(id: String, mi: int, seed_v: int, profile: String, power: String) -> Dictionary:
	var rules := MatchRules.new()
	rules.setup(id, mi)
	rules.brain.setup(seed_v * 7 + mi)
	if profile == "phone":
		rules.touch_ease = true
		rules.apply_her(0)
	if rules.twin_brain != null:
		rules.twin_brain.setup(seed_v * 11 + mi)
	rules.sim.paddle(0).power_kind = power
	var bot := HumanBot.new()
	bot.setup(profile, 1000 + seed_v * 13 + mi)
	var sim := rules.sim
	var dt := 1.0 / 120.0
	var live := 0.0
	var slow := 0.0
	var camp := 0.0
	var camp_max := 0.0
	var hits := 0
	var uses := 0
	var own := 0
	while sim.time < 600.0 and not rules.over:
		bot.think(rules, dt)
		rules.step(dt)
		if sim.paused <= 0.0:
			live += dt
			if sim.puck_vel.length() < 90.0 and not sim.magnet_hold:
				slow += dt
			camp = camp + dt if sim.puck_pos.x > PuckSim.W * 0.5 else 0.0
			camp_max = maxf(camp_max, camp)
		for e in rules.events:
			match String(e.kind):
				"hit":
					hits += 1
				"armed":
					uses += int(e.side == 1)
				"goal":
					own += int(e.scorer == 0 and e.own_goal)
		rules.events.clear()
	var goals: int = sim.paddle(0).score + sim.paddle(1).score
	return {"win": int(rules.player_won), "t": sim.time, "a": sim.paddle(0).score, "b": sim.paddle(1).score,
		"rally": float(hits) / maxi(goals, 1), "slow": slow / maxf(live, 0.1), "camp": camp_max,
		"pow": uses, "sig": rules.her_signature_goals, "own": own}
