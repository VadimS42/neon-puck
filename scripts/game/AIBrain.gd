## AIBrain.gd
##
## Drives one paddle. Written once in "her" frame (defending the right goal,
## shooting left) and mirrored for side 0, so the same brain also plays as
## the test bot in tools/sim_test.gd.
##
## Fairness rules, since "the AI returns everything" was the top complaint
## about the game this one learns from:
##   - She sees the puck `reaction` seconds late (a history buffer), so fast
##     shots and sharp banks really do beat her.
##   - Her paddle has a top speed and a size, both shown on screen, and each
##     outfit layer she loses lowers one of them.
##   - She misreads shots like a person: each shot you hit gets one honest
##     error (`read_err`), bigger for fast shots and banks, that shrinks as
##     the puck gets close. She lunges late instead of tracking perfectly.
##   - She winds up before a big hit (`windup`), so you can see it coming,
##     and moves at an easy pace while the puck is on your half.
##   - She relaxes when she is well ahead (`mood`), so a bad start isn't the
##     end of a match. Off on Hard.
##   - Her signature shot is announced ("Mila readies BULLET") the moment she
##     arms it, and it is always the same shot, so you can learn to block it.
## Her randomness (aim, misreads, fakes) comes from a seeded generator; your
## own shots are never rolled.
class_name AIBrain
extends RefCounted

var side := 1
## Seconds of lag between the puck's real state and what she reacts to.
var reaction := 0.14
## 0..1: how much she extrapolates the lagged puck forward (anticipation).
var anticipation := 0.5
## How far (px) her aim wanders from the middle of your goal.
var aim_spread := 55.0
## 0..1 chance a planned shot is a bank shot off a side wall.
var bank_pref := 0.25
## 0..1: how far up the table she guards when the puck is away.
var aggression := 0.4
## Seconds between her picking a new aim.
var replan_every := 0.9
## Pixels she misjudges a 900 px/s straight shot by, from across the table.
var read_err := 40.0
## 0..1: how much she aims at the side of the goal you are not covering.
var craft := 0.3
## Seconds she pulls back before striking a puck she has time on.
var windup := 0.16
## 0..1: how hard she swings (1 = her full paddle speed).
var strike := 0.9
## 0..1 chance she switches sides at the end of a wind-up.
var fake := 0.0
## How much she eases off when ahead (0 on Hard).
var ease_off := 1.0
var rng := RandomNumberGenerator.new()
## The twins: the second twin's brain drives an extra paddle and keeps to
## one lane (-1 top half, 1 bottom half, 0 whole table).
var pad_override: PuckSim.Paddle = null
var lane := 0
## The twins' roles: "defend" keeps to the goal mouth, "attack" plays up
## the table and takes every shot it can reach; "" plays both.
var role := ""
## Wormhole match: the long walls wrap, so she reads and shoots through them.
var portals := false

var _history: Array = []
var _aim_y := 0.0
var _bank := 0
var _replan := 0.0
var _shot := -1
var _err := 0.0
var _wind := -1.0      # seconds of wind-up left; -1 = not winding up
var _striking := 0.0   # seconds left in the current swing
var _mood := 0.0       # 0 focused .. 1 showing off
## 0..1 while she winds up, for the table to animate.
var wind_amount := 0.0


func setup(seed_value: int) -> void:
	rng.seed = seed_value
	_history.clear()
	_shot = -1
	_wind = -1.0


func _mx(v: Vector2) -> Vector2:
	return Vector2(PuckSim.W - v.x, v.y) if side == 0 else v


func _mv(v: Vector2) -> Vector2:
	return Vector2(-v.x, v.y) if side == 0 else v


func think(sim: PuckSim, dt: float) -> void:
	# A Phantom shot is invisible mid-table: she keeps reacting to where it
	# was last seen.
	# The same goes for Out of Sight, and your Ghost Pucks can fool her.
	if not sim.hidden_from(side) or _history.is_empty():
		var view: Array = sim.ai_view(side)
		_history.append([sim.time, view[0], view[1], sim.shot_no, sim.bounces_since_hit])
	var lead := sim.paddle(side).score - sim.paddle(1 - side).score
	_mood = clampf((lead - 1) * 0.34, 0.0, 1.0) * ease_off
	var lag := reaction + 0.035 * _mood
	while _history.size() > 2 and _history[1][0] <= sim.time - lag:
		_history.pop_front()
	var seen: Array = _history[0]
	var pp: Vector2 = seen[1] + seen[2] * lag * anticipation
	var pv: Vector2 = seen[2]
	if role != "" and sim.last_hitter == side:
		# The twins know each other's shots: no lag on a puck they hit.
		pp = sim.puck_pos
		pv = sim.puck_vel
	pp = _mx(pp)
	pv = _mv(pv)
	if int(seen[3]) != _shot:
		# A new shot: one honest misread, fixed until the next touch.
		_shot = int(seen[3])
		_err = clampf(rng.randfn(0.0, 1.0), -2.2, 2.2) * read_err * (1.0 + 0.6 * _mood)
	var me: PuckSim.Paddle = pad_override if pad_override != null else sim.paddle(side)
	var meter: PuckSim.Paddle = sim.paddle(side)
	var my_pos := _mx(me.pos)
	var r: float = me.radius
	var W := PuckSim.W
	var H := PuckSim.H
	var R := PuckSim.PUCK_R

	_replan -= dt
	if _replan <= 0.0 and _wind < 0.0 and _striking <= 0.0:
		_replan = replan_every
		_plan_shot(sim, pp)
	_striking = maxf(0.0, _striking - dt)
	wind_amount = move_toward(wind_amount, 0.0, dt * 8.0)

	var home := Vector2(W - 85, H * 0.5 + lane * H * 0.22)
	var target := home
	# Easy pace unless there is something to do.
	var pace := 0.55
	if sim.paused > 0.0:
		target = home
		_wind = -1.0
	else:
		var in_my_half := pp.x > W * 0.5 - R
		var incoming := pv.x > 140.0
		var dangerous := incoming and pv.x > 520.0
		if dangerous or (incoming and not in_my_half):
			var x_def := W - 80.0 - aggression * 60.0
			if pp.x > my_pos.x - r:
				# Level with her or past her: only reach sideways. Lunging
				# back after it would push it into her own net.
				x_def = my_pos.x
			pace = 1.0
			_wind = -1.0
			var y_hit := clampf(_read_y(pp, pv, x_def), R, H - R)
			# Lean toward the middle of the goal when unsure.
			target = Vector2(x_def, lerpf(y_hit, H * 0.5, 0.15))
		elif in_my_half:
			pace = maxf(strike, 0.7)
			target = _attack(pp, pv, my_pos, r, dt)
			# Signature shot: arm it when she is about to strike.
			if meter.heat >= PuckSim.HEAT_MAX and not meter.armed and pad_override == null and role == "":
				sim.arm(side)
		else:
			# The puck is yours: stand on the line from it to her goal, and
			# never quite still.
			_wind = -1.0
			var guard_x := W - 110.0 - aggression * 120.0
			var cover := clampf((W - guard_x) / maxf(W - pp.x, 1.0) * 1.35, 0.25, 0.8)
			target = Vector2(guard_x + 10.0 * sin(sim.time * 2.3), lerpf(home.y, pp.y, cover) + 12.0 * sin(sim.time * 3.1))
	if sim.paused > 0.0:
		pass
	elif role == "defend":
		pace = 1.0
		# Lux: never far off the goal line; she steps out only to clear a
		# puck sitting deep in her end.
		var deep := pp.x > W - 230.0 and pv.x < 300.0
		if not deep:
			target.x = maxf(target.x, W - 95.0)
			target.y = lerpf(H * 0.5, _read_y(pp, pv, W - 95.0) if pv.x > 60.0 else pp.y, 0.75)
			if pp.x > my_pos.x and pv.x > 0.0:
				# Already past her: lunging after it would knock it in.
				target = my_pos
		if meter.heat >= PuckSim.HEAT_MAX and sim.twins_ready() and _pull_helps(sim, pp, pv, my_pos, r):
			sim.arm(side)
	elif role == "attack":
		# Nyx: up the table, hunting the puck; she leaves the goal to Lux.
		target.x = minf(target.x, W - 210.0)
		if pp.x > W * 0.5 - R and pp.x < W - 160.0:
			pace = 1.0
			target = _attack(pp, pv, my_pos, r, dt)
			target.x = minf(target.x, W - 200.0)
		if pp.x > my_pos.x - r * 0.5 and pp.x > W * 0.5 and (pv.length() > 200.0 or pp.x > W - 230.0):
			# It got past her. Chasing it from behind would send it into
			# their own net: she steps off its line and leaves it to Lux.
			target = _step_aside(pp, pv, my_pos, r)
		elif sim.her_hold > 0.0:
			# Lux has it: out of her shot's way.
			target = _step_aside(pp, _aim_from(sim) - pp, my_pos, r)
		elif not (pp.x > W * 0.5 - R):
			target = Vector2(W * 0.5 + r + 40.0 + aggression * 60.0, lerpf(H * 0.5, pp.y, 0.7))
		if pv.x > 150.0:
			# Incoming: she slides across to block, never runs home with it.
			target.x = minf(target.x, my_pos.x)
		if target.x > my_pos.x + 20.0 and (pp - my_pos).length() < r + R + 120.0:
			# Backing up with the puck close: slowly, or she bats it home.
			pace = minf(pace, 0.45)
		if me.own_meter and me.heat >= PuckSim.HEAT_MAX and sim.twins_ready() and _push_helps(sim, pp, pv, my_pos):
			sim.arm_twin(me)
	if lane != 0:
		var r2 := r + 4.0
		if lane < 0:
			target.y = clampf(target.y, r2, H * 0.5 + r * 0.2)
		else:
			target.y = clampf(target.y, H * 0.5 - r * 0.2, H - r2)
	me.target = _mx(target)
	me.speed_scale = pace if _striking <= 0.0 else strike
	if pad_override != null:
		return
	if sim.steer_side == side and sim.steer_left > 0.0:
		sim.steer_target = _mx(_steer_point(sim, pp))
	var aim := _aim_point()
	if me.power_kind == "ricochet":
		# Her signature always banks off the far wall: it has room to land.
		aim = Vector2(-30.0, 2.0 * R - _aim_y if pp.y > H * 0.5 else 2.0 * (H - R) - _aim_y)
	if role == "defend" and sim.her_hold > 0.0:
		aim = _aim_from(sim)
	me.power_aim = _mx(aim)


## Off the puck's line, to whichever side she is already on.
func _step_aside(pp: Vector2, dir: Vector2, my_pos: Vector2, r: float) -> Vector2:
	var H := PuckSim.H
	var n := dir.normalized() if dir.length() > 40.0 else Vector2(-1, 0)
	var off := (my_pos - pp).cross(n)
	var perp := Vector2(n.y, -n.x) * (1.0 if off >= 0.0 else -1.0)
	var clear := r + PuckSim.PUCK_R + 45.0
	if absf(off) > clear:
		return my_pos
	var to := my_pos + perp * (clear - absf(off) + 10.0)
	if to.y < r or to.y > H - r:
		# No room on this side: up the table instead.
		to.x = my_pos.x - 80.0
	return to


## Lux fires the puck she caught at the side you leave open: either corner
## of your goal, straight or off a side wall, whichever you are furthest from.
func _aim_from(sim: PuckSim) -> Vector2:
	var H := PuckSim.H
	var R := PuckSim.PUCK_R
	var from := _mx(sim.puck_pos)
	var foe := _mx(sim.paddle(1 - side).pos)
	var reach := sim.goal_w(1 - side) * 0.5 - R - 12.0
	var best := Vector2(-30.0, H * 0.5)
	var best_room := -1.0
	for k: float in [-1.0, 1.0]:
		var y := H * 0.5 + k * reach
		for to: Vector2 in [Vector2(-30.0, y), Vector2(-30.0, 2.0 * R - y), Vector2(-30.0, 2.0 * (H - R) - y)]:
			var room := _path_room(from, to, foe)
			if to.y != y:
				room *= 0.8  # a bank takes longer: you have time to move
			if room > best_room:
				best_room = room
				best = to
	return best


## How far `foe` is from the path from -> to, folded at the side walls.
func _path_room(from: Vector2, to: Vector2, foe: Vector2) -> float:
	var top := PuckSim.PUCK_R
	var bot := PuckSim.H - PuckSim.PUCK_R
	if to.y >= top and to.y <= bot:
		return Geometry2D.get_closest_point_to_segment(foe, from, to).distance_to(foe)
	var wall := top if to.y < top else bot
	var hit := from.lerp(to, (wall - from.y) / (to.y - from.y))
	var end := Vector2(to.x, 2.0 * wall - to.y)
	return minf(Geometry2D.get_closest_point_to_segment(foe, from, hit).distance_to(foe),
		Geometry2D.get_closest_point_to_segment(foe, hit, end).distance_to(foe))


## Lux saves her Pull for the last moment, when a shot going in is about to
## beat her. Used earlier, or on a loose puck, it costs her as many goals as
## it saves (measured with tools/twins_test.gd).
func _pull_helps(sim: PuckSim, pp: Vector2, pv: Vector2, my_pos: Vector2, r: float) -> bool:
	if pv.x < 300.0 or my_pos.x - pp.x > pv.x * 0.1 or not _on_goal(sim, pp, pv):
		return false
	return absf(_read_y(pp, pv, my_pos.x) - my_pos.y) > r * 0.5 and _still_coming(sim)


## Nyx saves her Push for a shot on goal about to pass her, or for a puck
## right in front of her when it would fly at an open goal.
func _push_helps(sim: PuckSim, pp: Vector2, pv: Vector2, my_pos: Vector2) -> bool:
	var d := pp - my_pos
	if pv.x > 300.0:
		if pp.x > my_pos.x or not _on_goal(sim, pp, pv):
			return false
		var t := -d.dot(pv) / pv.length_squared()
		return t > 0.0 and t < 0.3 and (d + pv * t).length() < PuckSim.REPEL_R * 0.7 and _still_coming(sim)
	if d.x > -20.0 or d.length() > PuckSim.REPEL_R * 0.75 or pv.length() > 400.0:
		return false
	# The field throws it straight away from her.
	var y := my_pos.y + d.y / d.x * -my_pos.x
	if absf(y - PuckSim.H * 0.5) > sim.goal_w(1 - side) * 0.5 - PuckSim.PUCK_R:
		return false
	return _open_lane(sim, pp, Vector2(0.0, y)) and (_mx(sim.puck_pos) - my_pos).length() < PuckSim.REPEL_R


## She sees the puck a moment late. Before spending a meter, check the shot
## isn't already over (saved, or bounced away): that would look silly.
func _still_coming(sim: PuckSim) -> bool:
	var v := _mv(sim.puck_vel)
	return v.x > 200.0 and _mx(sim.puck_pos).x < PuckSim.W - PuckSim.PUCK_R and _on_goal(sim, _mx(sim.puck_pos), v)


## Is this shot going into her goal, as far as she can tell?
func _on_goal(sim: PuckSim, pp: Vector2, pv: Vector2) -> bool:
	return absf(_read_y(pp, pv, PuckSim.W) - PuckSim.H * 0.5) < sim.goal_w(side) * 0.5 + PuckSim.PUCK_R


## True when your paddle isn't standing in the straight line from -> to.
func _open_lane(sim: PuckSim, from: Vector2, to: Vector2) -> bool:
	var foe: PuckSim.Paddle = sim.paddle(1 - side)
	var p := _mx(foe.pos)
	return Geometry2D.get_closest_point_to_segment(p, from, to).distance_to(p) > foe.radius + PuckSim.PUCK_R + 12.0


## Remote Control: fly the puck at the goal, swinging round your paddle.
func _steer_point(sim: PuckSim, _pp: Vector2) -> Vector2:
	var real := _mx(sim.puck_pos)
	var foe := _mx(sim.paddle(1 - side).pos)
	var goal := Vector2(-40.0, _aim_y)
	var to_goal := goal - real
	var to_foe := foe - real
	var along := to_foe.dot(to_goal.normalized())
	var lateral := to_foe.cross(to_goal.normalized())
	if along > 0.0 and along < to_goal.length() and absf(lateral) < 95.0:
		# The paddle is in the way: curve round the side with more room.
		var perp := Vector2(-to_goal.normalized().y, to_goal.normalized().x)
		var sgn := -1.0 if lateral > 0.0 else 1.0
		return foe + perp * sgn * 150.0
	return goal


func _aim_point() -> Vector2:
	var H := PuckSim.H
	var R := PuckSim.PUCK_R
	var y := _aim_y
	if portals and _bank != 0:
		# Through the portal: out one long wall, in the other, at your goal.
		return Vector2(-30.0, y - H if _bank == 1 else y + H)
	if _bank == 1:
		y = 2.0 * R - y
	elif _bank == -1:
		y = 2.0 * (H - R) - y
	return Vector2(-30.0, y)


## Picks where the next shot goes: loose around the middle of your goal, or,
## the craftier she is, at the side you are leaving open. A bank when the
## straight line is blocked, or when she feels like it.
func _plan_shot(sim: PuckSim, pp: Vector2) -> void:
	var H := PuckSim.H
	var gw := sim.goal_w(1 - side)
	var foe := _mx(sim.paddle(1 - side).pos)
	var y := H * 0.5 + rng.randf_range(-aim_spread, aim_spread)
	if rng.randf() < craft:
		var open := -1.0 if foe.y > H * 0.5 else 1.0
		y = H * 0.5 + open * gw * 0.32 + rng.randf_range(-aim_spread, aim_spread) * 0.35
	_aim_y = clampf(y, H * 0.5 - gw * 0.4, H * 0.5 + gw * 0.4)
	_bank = 0
	var to_goal := (Vector2(-30.0, _aim_y) - pp).normalized()
	var blocked := absf((foe - pp).cross(to_goal)) < 60.0
	if rng.randf() < bank_pref * (1.0 + craft if blocked else 0.6):
		_bank = 1 if rng.randf() < 0.5 else -1


## Where she thinks the shot will cross `x_line`: the true path plus her
## misread, which is worse for fast shots and banks and fades as it nears.
func _read_y(p: Vector2, v: Vector2, x_line: float) -> float:
	var y := _predict_y(p, v, x_line, portals)
	if v.x < 1.0:
		return y
	var t := (x_line - p.x) / v.x
	var banked := 1.0
	if not portals and t > 0.0:
		var raw := p.y + v.y * t
		if raw < PuckSim.PUCK_R or raw > PuckSim.H - PuckSim.PUCK_R:
			banked = 1.8
	var far := clampf((x_line - p.x) / (PuckSim.W * 0.5), 0.3, 1.0)
	return y + _err * clampf(v.length() / 900.0, 0.4, 1.7) * banked * far


func _attack(pp: Vector2, pv: Vector2, me: Vector2, r: float, dt: float) -> Vector2:
	var R := PuckSim.PUCK_R
	var H := PuckSim.H
	var lead := pp + pv * 0.08
	var contact := r + R
	var dir := (_aim_point() - lead).normalized()
	var to_me := me - lead
	var along := to_me.dot(dir)
	var lateral := to_me.cross(dir)
	if _striking > 0.0:
		if along < contact * 0.2:
			return lead + dir * 90.0
		_striking = 0.0
	if me.x < lead.x + contact * 0.25:
		# The puck is between her and her own goal. Swing wide round it:
		# running straight back would knock it into her own net.
		_wind = -1.0
		var room := 1.0 if me.y > lead.y else -1.0
		if pv.x < -120.0 and pp.x > me.x:
			# It is bouncing back out past her: step out of its path.
			var out_y := _predict_y(pp, pv, me.x, portals)
			var away := 1.0 if me.y > out_y else -1.0
			if out_y + away * (contact + r) > H or out_y + away * (contact + r) < 0.0:
				away = -away
			return Vector2(me.x - 20.0, out_y + away * (contact + 34.0))
		if lead.y + room * (contact + r) > H or lead.y + room * (contact + r) < 0.0:
			room = -room
		var gap := absf(me.y - lead.y)
		if gap < contact + 6.0 and me.x < lead.x - contact * 0.4:
			return Vector2(me.x, lead.y + room * (contact + 26.0))
		return Vector2(lead.x + contact + 20.0, lead.y + room * (contact + 16.0))
	if along < -contact * 0.4 and absf(lateral) < r * 0.75:
		# Lined up behind it. With time on the puck she pulls back first.
		if _wind < 0.0 and windup > 0.0 and pv.length() < 260.0 and to_me.length() < contact + 60.0:
			_wind = windup * rng.randf_range(0.7, 1.4)
		if _wind > 0.0:
			_wind -= dt
			wind_amount = minf(1.0, wind_amount + dt * 14.0)
			if _wind > 0.0:
				return lead - dir * (contact + 46.0)
			if rng.randf() < fake:
				_aim_y = H - _aim_y
				_bank = 0
				dir = (_aim_point() - lead).normalized()
		_wind = -1.0
		_striking = 0.28
		return lead + dir * 90.0
	var behind := lead - dir * (contact + 16.0)
	if along > -contact * 0.2:
		# Beside the puck: go around it, not through it.
		var perp := Vector2(-dir.y, dir.x)
		var sgn := 1.0 if lateral < 0.0 else -1.0
		return behind + perp * sgn * (contact + 10.0)
	return behind


static func _predict_y(p: Vector2, v: Vector2, x_line: float, wrap := false) -> float:
	var H := PuckSim.H
	var R := PuckSim.PUCK_R
	if absf(v.x) < 1.0:
		return p.y
	var t := (x_line - p.x) / v.x
	if t < 0.0:
		return p.y
	var y := p.y + v.y * t
	if wrap:
		return fposmod(y, H)
	var span := H - 2.0 * R
	var m := fposmod(y - R, 2.0 * span)
	if m > span:
		m = 2.0 * span - m
	return m + R
