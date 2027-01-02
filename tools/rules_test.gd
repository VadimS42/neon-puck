## Checks the rules players rely on: what Smash does to a paddle in its way,
## first to 3, how layers come off, and how the girls' powers unlock.
##   godot --headless --path . -s tools/rules_test.gd
extends SceneTree

var fails := 0
var gs


func _init() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.no_save = true
	gs.reset_progress()
	gs.unlock_all = false
	_smash()
	_last_round()
	_meters()
	_targets()
	_layers()
	_powers()
	_shoulder_check()
	_clean_goals()
	print("rules_test: %s" % ("all passed" if fails == 0 else "%d FAILED" % fails))
	quit(mini(fails, 1))


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


## Your smash is on its way at her paddle, slightly off centre.
func _smash() -> void:
	var sim := PuckSim.new()
	var her: PuckSim.Paddle = sim.paddle(1)
	her.pos = Vector2(760, 270)
	her.target = her.pos
	sim.puck_pos = Vector2(600, 280)
	sim.puck_vel = Vector2(1700, 0)
	sim.last_hitter = 0
	sim.powered = 0
	sim.power_kind = "smash"
	var knocked := false
	var goal := {}
	var far := her.pos.x
	for i in 60:
		sim.step(1.0 / 120.0)
		far = maxf(far, her.pos.x)
		for e in sim.events:
			if e.kind == "knocked" and e.side == 1:
				knocked = true
			elif e.kind == "goal":
				goal = e
		sim.events.clear()
		if not goal.is_empty():
			break
	_check("smash knocks her paddle", knocked)
	_check("her paddle is flung back", far > 800.0)
	_check("blocking a smash gives her no heat", her.heat == 0.0)
	_check("the puck carries on into the goal", int(goal.get("scorer", -1)) == 0)
	_check("and counts as a power goal", bool(goal.get("power", false)))


## Roxie's Last Round turns the puck and does nothing to your Space.
func _last_round() -> void:
	gs.player_shot = "sticky"
	var r := MatchRules.new()
	r.setup("roxie", 1, {"mode": "pickup"})
	var me: PuckSim.Paddle = r.sim.paddle(0)
	r.sim.puck_pos = Vector2(PuckSim.W * 0.5, PuckSim.H * 0.5)
	r.sim.puck_vel = Vector2(600, 0)
	r.sim.paddle(1).heat = PuckSim.HEAT_MAX
	r.sim.arm(1)
	_check("Last Round sends the puck at your goal", r.sim.puck_vel.x < 0.0)
	r.sim.puck_vel = Vector2(600, 0)
	me.heat = PuckSim.HEAT_MAX
	r.use_power()
	_check("Space right after is just your own power", r.sim.puck_vel.x > 0.0 and r.sim.sticky_left > 0.0)


## Her meter fills faster in each of her matches, and for each later girl.
func _meters() -> void:
	var ok := true
	for i in gs.order().size():
		var id: String = gs.order()[i]
		for mi in gs.match_count(id):
			if mi > 0:
				ok = ok and gs.her_meter_rate(id, mi) > gs.her_meter_rate(id, mi - 1)
			if i > 0:
				ok = ok and gs.her_meter_rate(id, mi) > gs.her_meter_rate(gs.order()[i - 1], mi)
	_check("her meter: faster each match and each girl", ok)


func _targets() -> void:
	var ok := true
	for id in gs.order():
		for m in gs.heroine(id)["matches"]:
			ok = ok and int(m["target"]) == 3
	for c in gs.prog["tournaments"]:
		ok = ok and int(c["target"]) == 3
	ok = ok and int(gs.prog["pickup"]["target"]) == 3 and int(gs.finale()["target"]) == 3
	_check("every match is first to 3", ok)


func _win(power_on: int, ctx: Dictionary = {}) -> MatchRules:
	var r := MatchRules.new()
	r.setup("mila", 0, ctx)
	for g in 3:
		_check("still playing at %d goals" % g, not r.over) if g == 2 else null
		r.sim.paddle(0).score += 1
		r._on_sim_event({"kind": "goal", "scorer": 0, "bank": false, "power": g == power_on})
	return r


func _layers() -> void:
	var plain := _win(-1)
	_check("3 goals win the match", plain.over and plain.player_won)
	_check("3 plain goals take 2 layers", plain.layers_lost == 2)
	_check("a power goal takes the last layer", _win(2).layers_lost == 3)
	_check("Spotlight: 3 plain goals take all 3", _win(-1, {"powerups": ["spotlight"]}).layers_lost == 3)


func _has(kind: String) -> bool:
	for s in gs.shots():
		if s["kind"] == kind:
			return true
	return false


func _powers() -> void:
	gs.level = gs.max_level()
	var leaked := false
	for id in gs.order():
		var h: Dictionary = gs.heroine(id)
		leaked = leaked or _has(String(h.get("player_power", h["signature"])))
	_check("max level alone unlocks no girl's power", not leaked)
	for id in gs.order():
		var h: Dictionary = gs.heroine(id)
		var kind := String(h.get("player_power", h["signature"]))
		gs.record_win(id, 0)
		gs.record_win(id, 1)
		var early := _has(kind)
		gs.record_win(id, 2)
		_check("%s: %s after 3 wins, not 2" % [id, kind], not early and _has(kind))


## How far your paddle is thrown back by returning one of Brooke's shots.
func _jarred(mi: int) -> float:
	var r := MatchRules.new()
	r.setup("brooke", mi)
	var sim := r.sim
	var me: PuckSim.Paddle = sim.paddle(0)
	me.pos = Vector2(250, 270)
	me.target = me.pos
	sim.puck_pos = Vector2(400, 270)
	sim.puck_vel = Vector2(-1100, 0)
	sim.last_hitter = 1
	var back := 0.0
	for i in 60:
		sim.step(1.0 / 120.0)
		back = maxf(back, 250.0 - me.pos.x)
	return back


func _shoulder_check() -> void:
	var d := [_jarred(0), _jarred(1), _jarred(2)]
	print("      Shoulder Check throws you back %d, %d, %d px" % d)
	_check("Brooke's knockback grows with each match", d[0] > 5.0 and d[1] > d[0] * 1.3 and d[2] > d[1] * 1.3)


## The puck leaves `from` at `vel`, off your paddle, with hers at `her`.
func _shot(from: Vector2, vel: Vector2, her: Vector2) -> Dictionary:
	var sim := PuckSim.new()
	var you: PuckSim.Paddle = sim.paddle(0)
	you.pos = from - vel.normalized() * (you.radius + PuckSim.PUCK_R - 8.0)
	you.target = you.pos
	sim.paddle(1).pos = her
	sim.paddle(1).target = her
	sim.puck_pos = from
	sim.puck_vel = vel
	for i in 240:
		sim.step(1.0 / 120.0)
		for e in sim.events:
			if e.kind == "goal":
				return e
		sim.events.clear()
	return {}


func _stage_after(clean: Array, id := "brooke") -> int:
	var r := MatchRules.new()
	r.setup(id, 0)
	for c in clean:
		r._on_sim_event({"kind": "goal", "scorer": 0, "bank": false, "power": false, "clean": c})
	return r.clean_stage


func _clean_goals() -> void:
	var away := Vector2(880, 60)
	var g := _shot(Vector2(400, 270), Vector2(1200, 0), away)
	_check("straight in is a clean goal", int(g.get("scorer", -1)) == 0 and g.clean)
	# Up into the top wall and down into her goal.
	g = _shot(Vector2(400, 270), Vector2(560, -490).normalized() * 1400.0, Vector2(880, 480))
	_check("off a wall is not", int(g.get("scorer", -1)) == 0 and not g.clean)
	# Clipping a post, or the edge of her paddle, on the way in: try a few
	# lines and check every one that still goes in.
	var post := 0
	var pad := 0
	var wrong := 0
	for off in range(0, 17, 2):
		g = _shot(Vector2(700, 270 - PuckSim.GOAL_W * 0.5 + off), Vector2(1200, 0), Vector2(880, 480))
		if int(g.get("scorer", -1)) == 0:
			post += 1
			wrong += 1 if g.clean else 0
	for off in range(30, 56, 2):
		g = _shot(Vector2(600, 270), Vector2(1400, 0), Vector2(800, 270 + off))
		if int(g.get("scorer", -1)) == 0:
			pad += 1
			wrong += 1 if g.clean else 0
	_check("off a post or her paddle is not (%d and %d goals)" % [post, pad], post > 0 and pad > 0 and wrong == 0)
	_check("clean goals: torn, then the last stage, then no further", _stage_after([true]) == 1 and _stage_after([true, false, true]) == 2)
	_check("other goals change nothing", _stage_after([false, false]) == 0)
	_check("a new match starts intact", _stage_after([]) == 0)
	_check("girls without clean_goals are untouched", _stage_after([true, true], "mila") == 0)
	gs.sfw = true
	_check("All-ages mode turns it off", _stage_after([true]) == 0)
	gs.sfw = false
	var adults := true
	for id in gs.order():
		adults = adults and int(gs.heroine(id).get("age", 0)) >= 18
	_check("every girl is an adult", adults)
