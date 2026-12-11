## PuckSim.gd
##
## The whole air hockey table as plain math: no nodes, no rendering, no
## randomness. MatchScreen steps it every physics tick and draws it;
## tools/sim_test.gd steps it headless to check balance.
##
## Side 0 (you) defends the LEFT goal and shoots right. Side 1 (her) defends
## the RIGHT goal. Paddles are kinematic: you set `target` and the paddle
## moves toward it at up to `max_speed`, so a paddle's real velocity is what
## hits the puck. Shots are pure physics: where and how hard you hit is where
## the puck goes. Nothing is rolled.
##
## Things that happen (hits, goals, power shots) are appended to `events` as
## dictionaries; the screen drains them each frame.
class_name PuckSim
extends RefCounted

const W := 960.0
const H := 540.0
const GOAL_W := 230.0
const PUCK_R := 17.0
const PUCK_MAX := 1700.0
## Fraction of the puck's speed lost per second (air table: low).
const FRICTION := 0.26
const WALL_E := 0.9
const PADDLE_E := 0.84
const HEAT_MAX := 100.0
const SUBSTEPS := 4
## Pause after a goal before the puck is live again.
const GOAL_PAUSE := 1.4
## Slingshot signature: launch speed and how fast it picks up (px/s^2).
const SLING_START := 420.0
const SLING_ACCEL := 1900.0
## Stutter signature: where it stops (fraction of the way), for how long,
## and how much faster it leaves again.
const STUTTER_HOLD := 0.38
const STUTTER_KICK := 1.6
## Knuckle signature: how far its heading swings (radians) and how fast.
const KNUCKLE_AMP := 0.25
const KNUCKLE_FREQ := 11.0
## Player-only powers. Slow-time runs the puck and her paddle at this
## fraction of normal speed while your paddle keeps full speed.
const SLOW_FACTOR := 0.4
## Magnet: pull (px/s^2) toward your paddle while the puck is on your half.
const MAGNET_ACCEL := 5200.0
## Speed a held puck is flung toward her goal when the magnet lets go.
const MAGNET_FLING := 900.0
## Sticky (your starter power): a held puck leaves a bit slower.
const STICKY_FLING := 750.0
## Burnout signature: the user's own goal shrinks to this, the other grows.
const BURNOUT_SHRINK := 0.6
const BURNOUT_GROW := 1.45
const BURNOUT_TIME := 6.0


class Paddle:
	var side := 0
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var target := Vector2.ZERO
	var radius := 38.0
	var max_speed := 2600.0
	## How fast the paddle can change velocity (px/s^2). Yours is high (it
	## follows the mouse); hers is lower, which is what fakes and banks beat.
	var max_accel := 40000.0
	var heat := 0.0
	## True once the meter was spent: the NEXT hit is a power shot.
	var armed := false
	## "smash" (yours: physics aims it), "bullet", "ricochet", "hook" (hers).
	var power_kind := "smash"
	## World point a signature shot is aimed at (hers only).
	var power_aim := Vector2.ZERO
	var score := 0
	var hit_cool := 0.0
	## Multiplies every meter gain (difficulty setting for your side).
	var heat_mult := 1.0
	## Gear: multiplies the puck speed your normal hits produce.
	var power_mult := 1.0
	## Gear: multiplies the speed (and cap) of your power shot.
	var smash_mult := 1.0


var puck_pos := Vector2(W * 0.5, H * 0.5)
var puck_vel := Vector2.ZERO
var paddles: Array = []
var last_hitter := -1
## Side whose power shot is in flight, or -1.
var powered := -1
var power_kind := ""
var hook_curv := 0.0
var hook_time := 0.0
## Puck speed cap; a geared power shot may lift it until the next hit.
var puck_cap := PUCK_MAX
var bounces_since_hit := 0
var paused := 0.0
var time := 0.0
var slow_time := 0.0
var events: Array = []
## Player-only powers (side 0): seconds left on each.
var slow_left := 0.0
var magnet_left := 0.0
## True while the magnet holds the puck against your paddle.
var magnet_hold := false
var _hold_off := Vector2.ZERO
var stutter_state := 0
var stutter_t := 0.0
var stutter_vel := Vector2.ZERO
var knuckle_t := 0.0
## Sticky: seconds left on your sticky paddle (catches the puck on contact).
var sticky_left := 0.0
var _hold_fling := MAGNET_FLING
## Goal mouth width multiplier per side (Burnout changes them for a while).
var goal_scale := [1.0, 1.0]
var burnout_left := 0.0
var burnout_side := -1
## The largest puck speed reached this rally (for the "fast goal" bonus).
var rally_hits := 0


func _init() -> void:
	for s in 2:
		var p := Paddle.new()
		p.side = s
		paddles.append(p)
	reset_positions(0)


func paddle(side: int) -> Paddle:
	return paddles[side]


## Puts both paddles at home and the puck in front of `serve_side`.
func reset_positions(serve_side: int) -> void:
	var a: Paddle = paddles[0]
	var b: Paddle = paddles[1]
	a.pos = Vector2(90, H * 0.5)
	b.pos = Vector2(W - 90, H * 0.5)
	a.target = a.pos
	b.target = b.pos
	a.vel = Vector2.ZERO
	b.vel = Vector2.ZERO
	place_puck(serve_side)


func place_puck(serve_side: int) -> void:
	puck_pos = Vector2(W * (0.3 if serve_side == 0 else 0.7), H * 0.5)
	puck_vel = Vector2.ZERO
	powered = -1
	power_kind = ""
	hook_time = 0.0
	puck_cap = PUCK_MAX
	last_hitter = -1
	bounces_since_hit = 0
	rally_hits = 0
	magnet_hold = false
	stutter_state = 0


## Spends a full meter: the side's next hit becomes its power shot.
func arm(side: int) -> bool:
	var p: Paddle = paddles[side]
	if p.heat < HEAT_MAX or p.armed:
		return false
	p.heat = 0.0
	if p.power_kind == "burnout":
		# Instant: no shot to aim, the goals change right away.
		start_burnout(side)
		events.append({"kind": "armed", "side": side, "power": "burnout"})
		return true
	p.armed = true
	events.append({"kind": "armed", "side": side, "power": p.power_kind})
	return true


## Before the puck is live (countdown, pause after a goal): paddles move,
## and a paddle that reaches the puck nudges it aside instead of passing
## through it.
func step_frozen(dt: float) -> void:
	var h := dt / SUBSTEPS
	for i in SUBSTEPS:
		_move_paddles(h, 1.0)
		_separate()


func _separate() -> void:
	for p: Paddle in paddles:
		var d := puck_pos - p.pos
		var dist := d.length()
		var min_d: float = PUCK_R + p.radius
		if dist >= min_d:
			continue
		var n := d / dist if dist > 0.001 else Vector2(1 if p.side == 0 else -1, 0)
		puck_pos = p.pos + n * min_d
		puck_pos.x = clampf(puck_pos.x, PUCK_R, W - PUCK_R)
		puck_pos.y = clampf(puck_pos.y, PUCK_R, H - PUCK_R)


## World speed: below 1 while your slow-time power runs.
func world_scale() -> float:
	return SLOW_FACTOR if slow_left > 0.0 else 1.0


func start_slow(seconds: float) -> void:
	slow_left = seconds
	events.append({"kind": "slow_on"})


## Your paddle turns sticky: the next touch catches the puck and holds it
## until you press again (or the time runs out).
func start_sticky(seconds: float) -> void:
	sticky_left = seconds
	_hold_fling = STICKY_FLING
	events.append({"kind": "sticky_on"})


func goal_w(side: int) -> float:
	return GOAL_W * float(goal_scale[side])


## Burnout: `side`'s own goal shrinks and the other goal grows for a while.
func start_burnout(side: int) -> void:
	burnout_side = side
	burnout_left = BURNOUT_TIME
	goal_scale[side] = BURNOUT_SHRINK
	goal_scale[1 - side] = BURNOUT_GROW


func start_magnet(seconds: float) -> void:
	_hold_fling = MAGNET_FLING
	magnet_left = seconds
	events.append({"kind": "magnet_on"})


## Lets go of a held puck: it flies with your paddle's swing plus a push
## toward her goal.
func release_magnet() -> void:
	magnet_left = 0.0
	sticky_left = 0.0
	if not magnet_hold:
		return
	magnet_hold = false
	var p: Paddle = paddles[0]
	var aim := (Vector2(W + 20.0, H * 0.5) - puck_pos).normalized()
	var fling := p.vel + aim * _hold_fling
	if fling.x < 200.0:
		fling.x = 200.0
	puck_vel = fling.limit_length(puck_cap)
	events.append({"kind": "magnet_release"})


func step(dt: float) -> void:
	var ws := world_scale()
	time += dt * ws
	if slow_left > 0.0:
		slow_left -= dt
		if slow_left <= 0.0:
			events.append({"kind": "slow_off"})
	if magnet_left > 0.0:
		magnet_left -= dt
		if magnet_left <= 0.0:
			release_magnet()
	if sticky_left > 0.0 and not magnet_hold:
		sticky_left -= dt
		if sticky_left <= 0.0:
			events.append({"kind": "sticky_off"})
	elif sticky_left > 0.0:
		# Holding: you get a few seconds to line it up, then it lets go.
		sticky_left -= dt
		if sticky_left <= 0.0:
			release_magnet()
	if burnout_left > 0.0:
		burnout_left -= dt
		if burnout_left <= 0.0:
			goal_scale = [1.0, 1.0]
			events.append({"kind": "burnout_end", "side": burnout_side})
	var h := dt / SUBSTEPS
	for i in SUBSTEPS:
		_move_paddles(h, ws)
		if paused > 0.0:
			_separate()
			continue
		if _move_puck(h * ws):
			break
	if paused > 0.0:
		paused -= dt
	# Unstick a puck that died where nobody is pushing it.
	if paused <= 0.0 and puck_vel.length() < 25.0 and not magnet_hold and stutter_state != 1:
		slow_time += dt * ws
		if slow_time > 3.5:
			slow_time = 0.0
			var c := Vector2(W * 0.5, H * 0.5)
			puck_vel = (c - puck_pos).normalized() * 160.0
	else:
		slow_time = 0.0


func _bounds(p: Paddle) -> Rect2:
	var r := p.radius
	if p.side == 0:
		return Rect2(r, r, W * 0.5 - 2.0 * r, H - 2.0 * r)
	return Rect2(W * 0.5 + r, r, W * 0.5 - 2.0 * r, H - 2.0 * r)


func _move_paddles(real_h: float, ws: float = 1.0) -> void:
	for p: Paddle in paddles:
		# Your paddle ignores slow-time; hers slows with the world.
		var h := real_h if p.side == 0 else real_h * ws
		var b := _bounds(p)
		var want := Vector2(clampf(p.target.x, b.position.x, b.end.x), clampf(p.target.y, b.position.y, b.end.y))
		var d := want - p.pos
		var dist := d.length()
		# Arrive: fastest speed that can still stop on the target.
		var top := minf(p.max_speed, sqrt(2.0 * p.max_accel * dist) + 1.0)
		var desired := d / dist * top if dist > 0.5 else Vector2.ZERO
		if dist / h < top:
			desired = d / h
		var dv := desired - p.vel
		var max_dv: float = p.max_accel * h
		if dv.length() > max_dv:
			dv = dv.normalized() * max_dv
		p.vel += dv
		var next := p.pos + p.vel * h
		var clamped := Vector2(clampf(next.x, b.position.x, b.end.x), clampf(next.y, b.position.y, b.end.y))
		if clamped.x != next.x:
			p.vel.x = 0.0
		if clamped.y != next.y:
			p.vel.y = 0.0
		p.pos = clamped
		p.hit_cool = maxf(0.0, p.hit_cool - h)


## Returns true when a goal ended the rally.
func _move_puck(h: float) -> bool:
	if magnet_hold:
		var me: Paddle = paddles[0]
		puck_pos = me.pos + _hold_off
		puck_vel = me.vel
		puck_pos.y = clampf(puck_pos.y, PUCK_R, H - PUCK_R)
		puck_pos.x = clampf(puck_pos.x, PUCK_R, W * 0.5 + PUCK_R)
		return false
	if magnet_left > 0.0 and puck_pos.x < W * 0.5 + 40.0:
		_magnet_pull(h)
		if magnet_hold:
			return false
	if powered >= 0 and power_kind == "stutter":
		if stutter_state == 0 and (puck_pos.x < W * 0.5 if powered == 1 else puck_pos.x > W * 0.5):
			stutter_state = 1
			stutter_t = STUTTER_HOLD
			stutter_vel = puck_vel * STUTTER_KICK
			puck_vel = Vector2.ZERO
			events.append({"kind": "stutter"})
		if stutter_state == 1:
			stutter_t -= h
			if stutter_t <= 0.0:
				stutter_state = 2
				puck_vel = stutter_vel.limit_length(puck_cap)
			else:
				_collide_walls()
				for p: Paddle in paddles:
					_collide_paddle(p)
				return false
	if powered >= 0 and power_kind == "knuckle":
		knuckle_t += h
		puck_vel = puck_vel.rotated(KNUCKLE_AMP * KNUCKLE_FREQ * cos(KNUCKLE_FREQ * knuckle_t) * h)
	if powered >= 0 and power_kind == "hook" and hook_time > 0.0:
		hook_time -= h
		puck_vel = puck_vel.rotated(hook_curv * puck_vel.length() * h)
	if powered >= 0 and power_kind == "slingshot":
		# Leaves slow and keeps accelerating: meet it early or not at all.
		var sp := puck_vel.length()
		if sp > 1.0:
			puck_vel = puck_vel / sp * minf(sp + SLING_ACCEL * h, puck_cap)
	else:
		puck_vel *= maxf(0.0, 1.0 - FRICTION * h)
	puck_pos += puck_vel * h
	_collide_walls()
	for p: Paddle in paddles:
		_collide_paddle(p)
	if puck_vel.length() > puck_cap:
		puck_vel = puck_vel.normalized() * puck_cap
	if puck_pos.x < -PUCK_R:
		_goal(1)
		return true
	if puck_pos.x > W + PUCK_R:
		_goal(0)
		return true
	return false


## Pulls the puck toward your paddle; close and slow enough, it sticks.
func _magnet_pull(h: float) -> void:
	var me: Paddle = paddles[0]
	var d := me.pos - puck_pos
	var dist := d.length()
	var contact := me.radius + PUCK_R
	if dist < contact + 10.0 and (puck_vel - me.vel).length() < 900.0:
		_catch()
		return
	if dist > 0.01:
		puck_vel += d / dist * MAGNET_ACCEL * h
		# Damp the part of its motion that is not toward you, so it homes in.
		var toward := d / dist
		var along := puck_vel.dot(toward)
		var side_v := puck_vel - toward * along
		puck_vel = toward * along + side_v * maxf(0.0, 1.0 - 4.0 * h)


## Magnet or sticky paddle: the puck stops against your paddle and rides
## with it.
func _catch() -> void:
	var me: Paddle = paddles[0]
	var d := me.pos - puck_pos
	var dist := d.length()
	var contact := me.radius + PUCK_R
	magnet_hold = true
	_hold_off = -d.normalized() * (contact + 1.0) if dist > 0.01 else Vector2(contact + 1.0, 0)
	if powered == 1:
		events.append({"kind": "power_saved", "side": 0, "power": power_kind})
		me.heat = minf(HEAT_MAX, me.heat + 15.0 * me.heat_mult)
	powered = -1
	power_kind = ""
	hook_time = 0.0
	puck_cap = PUCK_MAX
	last_hitter = 0
	bounces_since_hit = 0
	events.append({"kind": "magnet_catch"})


## True while a Phantom shot is in its invisible stretch (drawn faint, and
## the AI loses track of it).
func phantom_hidden() -> bool:
	if powered < 0 or power_kind != "phantom":
		return false
	var f := puck_pos.x / W
	return f > 0.22 and f < 0.78


func _in_mouth(y: float, side: int = -1) -> bool:
	if side < 0:
		side = 0 if puck_pos.x < W * 0.5 else 1
	return absf(y - H * 0.5) < goal_w(side) * 0.5


func _collide_walls() -> void:
	var e := 1.0 if (powered >= 0 and power_kind == "ricochet") else WALL_E
	var bounced := false
	if puck_pos.y < PUCK_R:
		puck_pos.y = PUCK_R
		puck_vel.y = absf(puck_vel.y) * e
		bounced = true
	elif puck_pos.y > H - PUCK_R:
		puck_pos.y = H - PUCK_R
		puck_vel.y = -absf(puck_vel.y) * e
		bounced = true
	var mouth_open := _in_mouth(puck_pos.y)
	if not mouth_open:
		if puck_pos.x < PUCK_R and puck_pos.x > -PUCK_R:
			puck_pos.x = PUCK_R
			puck_vel.x = absf(puck_vel.x) * e
			bounced = true
		elif puck_pos.x > W - PUCK_R and puck_pos.x < W + PUCK_R:
			puck_pos.x = W - PUCK_R
			puck_vel.x = -absf(puck_vel.x) * e
			bounced = true
	# Goal posts: points at the mouth's edges.
	var g0 := goal_w(0) * 0.5
	var g1 := goal_w(1) * 0.5
	for post: Vector2 in [Vector2(0, H * 0.5 - g0), Vector2(0, H * 0.5 + g0), Vector2(W, H * 0.5 - g1), Vector2(W, H * 0.5 + g1)]:
		var d: Vector2 = puck_pos - post
		var dist := d.length()
		if dist < PUCK_R and dist > 0.001:
			var n := d / dist
			puck_pos = post + n * PUCK_R
			var vn := puck_vel.dot(n)
			if vn < 0.0:
				puck_vel -= (1.0 + e) * vn * n
			bounced = true
	if bounced:
		bounces_since_hit += 1
		if absf(puck_vel.length()) > 250.0:
			events.append({"kind": "wall", "speed": puck_vel.length()})


func _collide_paddle(p: Paddle) -> void:
	var d := puck_pos - p.pos
	var dist := d.length()
	var min_d: float = PUCK_R + p.radius
	if dist >= min_d or dist < 0.001:
		return
	# Sticky catches anything slower than a power shot; a really hot puck
	# just bounces off (it's the starter power, not a magnet).
	if p.side == 0 and sticky_left > 0.0 and not magnet_hold and (puck_vel - p.vel).length() < 1300.0:
		_catch()
		if sticky_left < 2.5:
			sticky_left = 2.5
		return
	var n := d / dist
	puck_pos = p.pos + n * min_d
	_unpin(p, min_d)
	var before := puck_vel
	var rel := puck_vel - p.vel
	var vn := rel.dot(n)
	if vn < 0.0:
		puck_vel = puck_vel - (1.0 + PADDLE_E) * vn * n
		if p.power_mult != 1.0 and p.hit_cool <= 0.0:
			puck_vel *= p.power_mult
	if p.hit_cool > 0.0:
		return
	p.hit_cool = 0.1
	_on_hit(p, before)


## A paddle pressing the puck into a wall squeezes it out along the wall
## (like a real table) instead of trapping it there.
func _unpin(p: Paddle, min_d: float) -> void:
	for pass_i in 2:
		if puck_pos.y < PUCK_R or puck_pos.y > H - PUCK_R:
			var wy := PUCK_R if puck_pos.y < PUCK_R else H - PUCK_R
			puck_pos.y = wy
			var dy := wy - p.pos.y
			var need := sqrt(maxf(0.0, min_d * min_d - dy * dy))
			var sx := signf(W * 0.5 - p.pos.x) if absf(puck_pos.x - p.pos.x) < 1.0 else signf(puck_pos.x - p.pos.x)
			if (puck_pos.x < 2.0 * PUCK_R and sx < 0.0) or (puck_pos.x > W - 2.0 * PUCK_R and sx > 0.0):
				sx = -sx
			puck_pos.x = p.pos.x + sx * (need + 0.5)
			puck_vel.x = sx * maxf(absf(puck_vel.x), p.vel.length() + 300.0)
		if not _in_mouth(puck_pos.y) and (puck_pos.x < PUCK_R or puck_pos.x > W - PUCK_R):
			var wx := PUCK_R if puck_pos.x < PUCK_R else W - PUCK_R
			puck_pos.x = wx
			var dx := wx - p.pos.x
			var need2 := sqrt(maxf(0.0, min_d * min_d - dx * dx))
			var sy := signf(H * 0.5 - p.pos.y) if absf(puck_pos.y - p.pos.y) < 1.0 else signf(puck_pos.y - p.pos.y)
			if (puck_pos.y < 2.0 * PUCK_R and sy < 0.0) or (puck_pos.y > H - 2.0 * PUCK_R and sy > 0.0):
				sy = -sy
			puck_pos.y = p.pos.y + sy * (need2 + 0.5)
			puck_vel.y = sy * maxf(absf(puck_vel.y), p.vel.length() + 300.0)


func _on_hit(p: Paddle, before: Vector2) -> void:
	var opp: Paddle = paddles[1 - p.side]
	# Stopping the other side's power shot.
	if powered >= 0 and powered != p.side:
		events.append({"kind": "power_saved", "side": p.side, "power": power_kind})
		p.heat = minf(HEAT_MAX, p.heat + 15.0 * p.heat_mult)
	powered = -1
	power_kind = ""
	hook_time = 0.0
	puck_cap = PUCK_MAX
	# A save: stopping a fast puck in your own third.
	var toward_own := (before.x < -800.0 and puck_pos.x < W * 0.33) if p.side == 0 else (before.x > 800.0 and puck_pos.x > W * 0.67)
	last_hitter = p.side
	bounces_since_hit = 0
	rally_hits += 1
	if p.armed:
		p.armed = false
		_launch_power(p)
		return
	var speed := puck_vel.length()
	var gain := clampf(speed / 140.0, 1.5, 9.0)
	if toward_own:
		gain += 5.0
		events.append({"kind": "save", "side": p.side})
	var was_full := p.heat >= HEAT_MAX
	p.heat = minf(HEAT_MAX, p.heat + gain * p.heat_mult)
	events.append({"kind": "hit", "side": p.side, "speed": speed})
	if not was_full and p.heat >= HEAT_MAX:
		events.append({"kind": "heat_full", "side": p.side})
	var _unused := opp


func _launch_power(p: Paddle) -> void:
	powered = p.side
	power_kind = p.power_kind
	var speed := puck_vel.length()
	var k := p.smash_mult
	puck_cap = PUCK_MAX * maxf(1.0, k)
	match p.power_kind:
		"smash":
			# Yours: the direction is whatever your hit made it. Only faster.
			var dir := puck_vel.normalized() if speed > 1.0 else Vector2(1, 0)
			if p.side == 1 and dir.x > 0.0:
				dir.x = -dir.x
			puck_vel = dir * clampf(maxf(speed * 1.6, 1550.0) * k, 0.0, puck_cap)
		"bullet":
			puck_vel = (p.power_aim - puck_pos).normalized() * 1550.0 * k
		"ricochet":
			puck_vel = (p.power_aim - puck_pos).normalized() * 1350.0 * k
		"slingshot":
			puck_vel = (p.power_aim - puck_pos).normalized() * SLING_START * k
		"stutter":
			stutter_state = 0
			puck_vel = (p.power_aim - puck_pos).normalized() * 1080.0 * k
		"knuckle":
			knuckle_t = 0.0
			puck_vel = (p.power_aim - puck_pos).normalized() * 1180.0 * k
		"phantom":
			puck_vel = (p.power_aim - puck_pos).normalized() * 1250.0 * k
		"hook":
			# Leaves at an angle off the goal line and bends back into the
			# mouth on a constant-curvature arc.
			var to_goal := p.power_aim - puck_pos
			var theta := 0.5
			var sgn := 1.0 if puck_pos.y > H * 0.5 else -1.0
			if p.side == 1:
				sgn = -sgn
			var chord := to_goal.length()
			var radius := chord / (2.0 * sin(theta))
			puck_vel = to_goal.normalized().rotated(-sgn * theta) * 1080.0
			hook_curv = sgn / radius
			hook_time = radius * 2.0 * theta / 1080.0 * 1.4
		_:
			pass
	events.append({"kind": "power_shot", "side": p.side, "power": power_kind})


func _goal(scorer: int) -> void:
	var p: Paddle = paddles[scorer]
	p.score += 1
	var info := {
		"kind": "goal",
		"scorer": scorer,
		"power": powered == scorer,
		"power_kind": power_kind if powered == scorer else "",
		"bank": last_hitter == scorer and bounces_since_hit > 0,
		"own_goal": last_hitter != scorer and last_hitter >= 0,
	}
	if not info["power"]:
		p.heat = minf(HEAT_MAX, p.heat + (22.0 if info["bank"] else 12.0) * p.heat_mult)
	events.append(info)
	place_puck(1 - scorer)
	paused = GOAL_PAUSE
