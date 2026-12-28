## Checks how the girls' passives grow over their three matches.
##   godot --headless --path . -s tools/passive_test.gd
extends SceneTree

const DT := 1.0 / 120.0
var fails := 0
var gs


func _init() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.no_save = true
	_end_portals()
	_tilt()
	_lag()
	_cling()
	_drain()
	_lily()
	_texts()
	print("passive_test: %s" % ("all passed" if fails == 0 else "%d FAILED" % fails))
	quit(mini(fails, 1))


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


## A table with both paddles parked in the top left and right corners.
func _table(id: String, mi: int, pos: Vector2, vel: Vector2) -> PuckSim:
	var r := MatchRules.new()
	r.setup(id, mi)
	for s in 2:
		var p: PuckSim.Paddle = r.sim.paddle(s)
		p.pos = Vector2(60 if s == 0 else PuckSim.W - 60, 60)
		p.target = p.pos
	r.sim.puck_pos = pos
	r.sim.puck_vel = vel
	r.sim.last_hitter = 0 if vel.x > 0.0 else 1
	return r.sim


## Steps up to `secs`; returns the kinds of events seen, goals with scorer.
func _run(sim: PuckSim, secs: float, stop_at := "") -> Array:
	var seen := []
	for i in int(secs / DT):
		sim.step(DT)
		for e in sim.events:
			seen.append("goal%d" % e.scorer if e.kind == "goal" else "end_portal" if e.get("end", false) else String(e.kind))
		sim.events.clear()
		if stop_at in seen:
			break
	return seen


func _end_portals() -> void:
	var wide := Vector2(700, 450)
	var s := _table("nova", 0, wide, Vector2(900, 0))
	_check("Nova match 1: the wall beside the goal is a wall", not "end_portal" in _run(s, 0.6) and s.puck_vel.x < 0.0)
	for mi in [1, 2]:
		for dir: float in [1.0, -1.0]:
			s = _table("nova", mi, Vector2(700 if dir > 0.0 else 260, 450), Vector2(900 * dir, 0))
			var seen := _run(s, 1.0, "end_portal")
			var far := s.puck_pos.x < 40.0 if dir > 0.0 else s.puck_pos.x > PuckSim.W - 40.0
			_check("Nova match %d: a miss %s comes back in from the other end" % [mi + 1, "at her goal" if dir > 0.0 else "at yours"], "end_portal" in seen and far and signf(s.puck_vel.x) == dir)
		s = _table("nova", mi, Vector2(700, 270), Vector2(900, 0))
		_check("Nova match %d: a shot in the mouth still scores" % (mi + 1), "goal0" in _run(s, 1.0, "goal0"))
	s = _table("nova", 2, wide, Vector2(900, 0))
	_run(s, 1.0, "end_portal")
	_check("Nova match 3: a trip speeds the puck up", s.puck_vel.length() > 900.0)
	# Every height, straight and slanted, both ways: never stuck outside.
	var lost := 0
	for y in range(20, 525, 5):
		for vy: float in [-500.0, 0.0, 500.0]:
			for vx: float in [-1100.0, 1100.0]:
				s = _table("nova", 2, Vector2(480, y), Vector2(vx, vy))
				for i in 240:
					s.step(DT)
					if s.paused <= 0.0 and (s.puck_pos.x < -PuckSim.PUCK_R or s.puck_pos.x > PuckSim.W + PuckSim.PUCK_R or s.puck_pos.y < 0.0 or s.puck_pos.y > PuckSim.H):
						lost += 1
				s.events.clear()
	_check("Nova match 3: the puck never leaves the table (%d)" % lost, lost == 0)


func _tilt() -> void:
	var d := []
	for mi in 3:
		var s := _table("roxie", mi, Vector2(480, 270), Vector2.ZERO)
		s.last_hitter = 0
		_run(s, 1.0)
		d.append(absf(s.puck_pos.y - 270.0))
	print("      Roxie's table rolls a still puck %d, %d, %d px in a second" % d)
	_check("Roxie: no roll in match 1, more each match", d[0] < 1.0 and d[1] > 8.0 and d[2] > d[1] * 1.4)


func _lag() -> void:
	var n := []
	var worst := 0.0
	for mi in 3:
		var s := _table("ada", mi, Vector2(480, 400), Vector2(500, 320))
		var c := 0
		for i in int(60.0 / DT):
			if s.puck_vel.length() < 400.0 and s.paused <= 0.0:
				s.puck_vel = Vector2(500, 320)
			s.step(DT)
			for e in s.events:
				c += int(e.kind == "lag")
			s.events.clear()
			if s.lag_left > 0.0 and s.puck_pos.distance_to(s.paddle(0).pos) < s.paddle(0).radius + 100.0:
				worst = maxf(worst, s.lag_left)
		n.append(c)
	print("      Ada's lag spikes in a minute: %d, %d, %d" % n)
	_check("Ada: none in match 1, more each match", n[0] == 0 and n[1] > 0 and n[2] > n[1])
	_check("Ada: never frozen when the puck is at your paddle", worst == 0.0)


func _cling() -> void:
	var d := []
	for mi in 3:
		var s := _table("lily", mi, Vector2(600, 400), Vector2.ZERO)
		_run(s, 0.3)
		d.append(s.puck_vel.length())
	_check("Lily: the pull grows (%d, %d, %d px/s)" % d, d[1] > d[0] * 1.3 and d[2] > d[1] * 1.3)


func _drain() -> void:
	var left := []
	var hers := []
	for mi in 3:
		var s := _table("vesper", mi, Vector2(700, 400), Vector2.ZERO)
		s.paddle(0).heat = 50.0
		_run(s, 1.0)
		left.append(s.paddle(0).heat)
		hers.append(s.paddle(1).heat)
	_check("Vesper: drains faster each match (%.0f, %.0f, %.0f left)" % left, left[1] < left[0] and left[2] < left[1])
	_check("Vesper: only match 3 feeds her meter", hers[0] == 0.0 and hers[1] == 0.0 and hers[2] > 0.0)


func _lily() -> void:
	var r := []
	for mi in 3:
		var s := _table("hana", mi, Vector2(700, 400), Vector2.ZERO)
		r.append(s.extras[0].radius)
	_check("Hana: Lily's paddle grows (%d, %d, %d)" % r, r[1] > r[0] and r[2] > r[1])


## Every passive that grows tells the player so, and only then.
func _texts() -> void:
	var ok := true
	for id in gs.order():
		var grows: bool = gs.heroine(id).has("passive_by_match")
		ok = ok and gs.passive_growth(id, 0) == ""
		for mi in [1, 2]:
			ok = ok and (gs.passive_growth(id, mi) != "") == grows
	_check("every grown passive has its text", ok)
