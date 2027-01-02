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
const GOAL_PAUSE := 1.1
## Smash: a paddle that gets in its way is flung back at SMASH_KNOCK (px/s)
## and out of control for SMASH_STUN seconds.
const SMASH_SPEED := 1700.0
const SMASH_KNOCK := 1500.0
const SMASH_STUN := 0.6
## How far the paddle turns the puck (0 = not at all, 1 = a normal bounce)
## and how much of its speed is left afterwards.
const SMASH_GLANCE := 0.3
const SMASH_KEEP := 0.75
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
## Powers that act the moment the meter is spent (no shot to aim).
const INSTANT_KINDS := ["burnout", "swerve", "vanish", "recall", "repel", "twins", "hex", "intercept", "steer"]
const HEX_TIME := 4.5
const INTERCEPT_TIME := 2.5
const VANISH_TIME := 2.5
const REPEL_TIME := 3.0
const REPEL_R := 170.0
const DECOY_LIFE := 4.0
## Remote Control: the user steers the puck itself; paddles only nudge it.
const STEER_TIME := 5.0
const STEER_SPEED := 820.0
const STEER_GRIP := 3.2
const STEER_PADDLE_E := 0.2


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
	## Who a hit counts for (heat, last hitter). Same as side, except for
	## the shy girl's match, where the yandere's paddle on YOUR half plays
	## for her.
	var team := 0
	## The twins: this paddle fills and spends her own meter (heat) instead
	## of her team's.
	var own_meter := false
	## Seconds the paddle is knocked out of control (Power Strike, Shoulder
	## Check): it slides with `vel` and ignores its target.
	var stun := 0.0
	## Touch joystick: caps speed and acceleration (1 = full).
	var speed_scale := 1.0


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
## True from your hit until the puck touches a wall, a post or one of her
## paddles. Still true at her goal line: a clean goal.
var shot_clean := false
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
## Counts every touch that changes the puck's path (her brain re-reads the
## shot when it moves on).
var shot_no := 0
## A shot that clipped the defender on its way in still belongs to whoever
## shot it: {side, kind, time} of the last such touch.
var tip: Dictionary = {}
## Extra paddles: the second twin (side 1), or the yandere's paddle on your
## half in the shy girl's matches (side 0 bounds, team 1).
var extras: Array = []
## Passives (set per heroine by MatchRules).
var knockback_from := -1   # Shoulder Check: her passes knock your paddle back
var knockback_mult := 1.0  # how hard and how long; grows over her matches
var drunk := false         # Tipsy: your paddle sways and responds late
var drunk_sway := 1.0      # how far it sways
var tilt_pull := 0.0       # later matches: the table tips and the puck rolls (px/s^2)
var clingy := false        # Clingy: the puck drifts toward her paddle on her half
var cling_pull := 520.0    # how hard (px/s^2)
## Actives in play.
var vanish_left := 0.0     # Out of Sight: the puck is invisible
var vanish_side := -1
var repel_left := [0.0, 0.0]
var repel_pad: Array = [null, null]
var her_magnet_left := 0.0
var her_magnet_pad: Paddle
## The twins take turns: seconds since either one's power last ended.
var twin_rest := 99.0
const TWIN_GAP := 1.0
var recall_side := -1      # Come Back: the puck homes to this side's paddle
var recall_left := 0.0
var her_hold := 0.0        # seconds left before she fires a held puck
var her_hold_pad: Paddle
## Ghost Pucks: decoys that look like the puck; they never score.
var decoys: Array = []
var decoy_owner := -1
var decoy_pending := -1    # the side whose next hit spawns them
var ai_fooled := -1        # which decoy her brain is chasing (your Ghost Pucks)
## Hex: seconds this team's paddles are slowed. Flash Step: seconds this
## side's paddle snaps behind the puck on its own half.
var hex_left := [0.0, 0.0]
var intercept_left := [0.0, 0.0]
var drain := false         # Withering: your Heat drains while the puck is on her half
var drain_rate := 4.0      # Heat a second
var drain_steal := 0.0     # the share of it that fills her meter
## Wormhole: the long walls are portals, the puck wraps top <-> bottom.
var portals := false
## Later matches: so are the end walls beside the goals (left <-> right), and
## every trip multiplies the puck's speed.
var end_portals := false
var portal_boost := 1.0
## Glitch, later matches: the picture of the puck freezes for `lag_time`
## seconds about every `lag_every`, then jumps to where the puck really is.
var lag_time := 0.0
var lag_every := 0.0
var lag_left := 0.0
var _lag_wait := 3.0
var _lag_no := 0
var _lag_pos := Vector2.ZERO
var _lag_shot := 0
## Remote Control: who steers the puck, seconds left, and where to.
var steer_side := -1
var steer_left := 0.0
var steer_target := Vector2.ZERO


func _init() -> void:
	for s in 2:
		var p := Paddle.new()
		p.side = s
		p.team = s
		paddles.append(p)
	reset_positions(0)


func paddle(side: int) -> Paddle:
	return paddles[side]


## Every paddle on the table, extras included.
func all_paddles() -> Array:
	return paddles + extras


## A small extra paddle. side = which half it lives on, team = who it plays for.
func add_extra(side: int, team: int, radius: float) -> Paddle:
	var p := Paddle.new()
	p.side = side
	p.team = team
	p.radius = radius
	p.pos = Vector2(W - 90, H * 0.75) if side == 1 else Vector2(W * 0.3, H * 0.2)
	p.target = p.pos
	extras.append(p)
	return p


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
	for e: Paddle in extras:
		e.vel = Vector2.ZERO
		if e.side == 1:
			# The twins: Lux on the goal, Nyx up the table.
			e.pos = Vector2(W - 260, H * 0.5)
		else:
			e.pos = Vector2(W * 0.33, H * 0.5)
		e.target = e.pos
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
	shot_clean = false
	rally_hits = 0
	shot_no += 1
	tip = {}
	magnet_hold = false
	stutter_state = 0
	her_hold = 0.0
	lag_left = 0.0
	recall_side = -1
	decoys.clear()
	ai_fooled = -1


## Spends a full meter: the side's next hit becomes its power shot.
func arm(side: int) -> bool:
	var p: Paddle = paddles[side]
	if p.heat < HEAT_MAX or p.armed or p.power_kind == "none":
		return false
	if p.power_kind == "twins" and not twins_ready():
		return false
	p.heat = 0.0
	if p.power_kind in INSTANT_KINDS:
		_instant(side, p)
		return true
	p.armed = true
	events.append({"kind": "armed", "side": side, "power": p.power_kind})
	return true


## True while Lux's Pull (or the puck she caught with it) or Nyx's Push runs.
func twins_busy() -> bool:
	return her_magnet_left > 0.0 or her_hold > 0.0 or repel_left[1] > 0.0


## The twins never overlap: Pull and Push would fight over the puck.
func twins_ready() -> bool:
	return not twins_busy() and twin_rest >= TWIN_GAP


## Nyx (the second twin) fires her Push from her own meter.
func arm_twin(pad: Paddle) -> bool:
	if pad.heat < HEAT_MAX or not twins_ready():
		return false
	pad.heat = 0.0
	repel_left[pad.side] = REPEL_TIME
	repel_pad[pad.side] = pad
	events.append({"kind": "armed", "side": pad.side, "power": "twin_push", "instant": true})
	return true


## Powers that happen the moment they're used.
func _instant(side: int, p: Paddle) -> void:
	var kind := p.power_kind
	match kind:
		"burnout":
			start_burnout(side)
		"swerve":
			swerve(side)
		"vanish":
			vanish_left = VANISH_TIME
			vanish_side = side
		"recall":
			recall_side = side
			recall_left = 1.6
			magnet_hold = false
		"hex":
			hex_left[1 - side] = HEX_TIME
		"intercept":
			intercept_left[side] = INTERCEPT_TIME
		"steer":
			steer_side = side
			steer_left = STEER_TIME
			steer_target = puck_pos
			magnet_hold = false
			her_hold = 0.0
		"repel":
			repel_left[side] = REPEL_TIME
			repel_pad[side] = p
		"twins":
			# Lux's meter (the main paddle): Pull. Nyx has her own meter
			# and her own Push, fired by arm_twin().
			kind = "twin_pull"
			her_magnet_left = 2.5
			her_magnet_pad = p
	events.append({"kind": "armed", "side": side, "power": kind, "instant": true})


## Last Round: the puck turns and heads for the middle of the other goal.
func swerve(side: int) -> void:
	if magnet_hold or her_hold > 0.0:
		return
	var goal := Vector2(W + 20.0, H * 0.5) if side == 0 else Vector2(-20.0, H * 0.5)
	var sp := maxf(puck_vel.length(), 950.0)
	puck_vel = (goal - puck_pos).normalized() * minf(sp, puck_cap)
	powered = side
	power_kind = "swerve"
	shot_no += 1
	events.append({"kind": "swerve", "side": side})


## What `side`'s brain sees: the real puck, or a Ghost Puck it was fooled by.
func ai_view(side: int) -> Array:
	if decoy_owner >= 0 and decoy_owner != side and ai_fooled >= 0 and ai_fooled < decoys.size():
		var d: Dictionary = decoys[ai_fooled]
		return [d.pos, d.vel]
	return [puck_pos, puck_vel]


## True when `side`'s brain can't see the puck (Phantom, or your Out of Sight).
func hidden_from(side: int) -> bool:
	if phantom_hidden() and powered != side:
		return true
	return vanish_left > 0.0 and vanish_side != side


## Before the puck is live (countdown, pause after a goal): paddles move,
## and a paddle that reaches the puck nudges it aside instead of passing
## through it.
func step_frozen(dt: float) -> void:
	var h := dt / SUBSTEPS
	for i in SUBSTEPS:
		_move_paddles(h, 1.0)
		if not extras.is_empty():
			_bump_paddles()
		_separate()


func _separate(hold_puck: bool = false) -> void:
	for p: Paddle in all_paddles():
		var d := puck_pos - p.pos
		var dist := d.length()
		var min_d: float = PUCK_R + p.radius
		if dist >= min_d:
			continue
		var n := d / dist if dist > 0.001 else Vector2(1 if p.side == 0 else -1, 0)
		if hold_puck:
			p.pos = puck_pos - n * min_d
			p.vel = p.vel - n * maxf(0.0, p.vel.dot(n))
			continue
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
	shot_no += 1
	var p: Paddle = paddles[0]
	var aim := (Vector2(W + 20.0, H * 0.5) - puck_pos).normalized()
	var fling := p.vel + aim * _hold_fling
	shot_clean = true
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
	twin_rest = 0.0 if twins_busy() else twin_rest + dt
	for sd in 2:
		if repel_left[sd] > 0.0:
			repel_left[sd] -= dt
		if hex_left[sd] > 0.0:
			hex_left[sd] -= dt
		if intercept_left[sd] > 0.0:
			intercept_left[sd] -= dt
	if drain and paused <= 0.0 and puck_pos.x > W * 0.5:
		var me0: Paddle = paddles[0]
		var lost := minf(me0.heat, drain_rate * dt)
		me0.heat -= lost
		var her0: Paddle = paddles[1]
		if drain_steal > 0.0 and not her0.armed:
			her0.heat = minf(HEAT_MAX, her0.heat + lost * drain_steal)
	if lag_time > 0.0:
		_tick_lag(dt * ws)
	if vanish_left > 0.0:
		vanish_left -= dt
	if steer_left > 0.0:
		steer_left -= dt
		if steer_left <= 0.0:
			steer_side = -1
			events.append({"kind": "steer_off"})
	if her_magnet_left > 0.0:
		her_magnet_left -= dt
	if recall_left > 0.0:
		recall_left -= dt
		if recall_left <= 0.0:
			recall_side = -1
	for i in range(decoys.size() - 1, -1, -1):
		var dc: Dictionary = decoys[i]
		dc.life -= dt * ws
		if dc.hit_t > 0.0:
			dc.hit_t -= dt * ws
			if dc.hit_t <= 0.0:
				dc.life = 0.0
		if dc.life <= 0.0:
			decoys.remove_at(i)
	if decoys.is_empty():
		ai_fooled = -1
	if burnout_left > 0.0:
		burnout_left -= dt
		if burnout_left <= 0.0:
			goal_scale = [1.0, 1.0]
			events.append({"kind": "burnout_end", "side": burnout_side})
	var h := dt / SUBSTEPS
	for i in SUBSTEPS:
		_move_paddles(h, ws)
		if not extras.is_empty():
			_bump_paddles()
		if paused > 0.0:
			# The puck waits on its spot after a goal: paddles stop against
			# it instead of shoving it around, so it is exactly where it
			# appeared (and still) when play resumes.
			_separate(true)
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


## Where the puck LOOKS to be: the real spot, except in one of Ada's lag spikes.
func shown_puck() -> Vector2:
	return _lag_pos if lag_left > 0.0 else puck_pos


## A lag spike never hides a touch: it ends when anyone hits the puck, when
## it nears your paddle and at the goal line.
func _tick_lag(dt: float) -> void:
	var me: Paddle = paddles[0]
	var clear := paused <= 0.0 and not magnet_hold and her_hold <= 0.0 and steer_left <= 0.0 \
		and puck_pos.distance_to(me.pos) > me.radius + 110.0 and puck_pos.x > 150.0 and puck_pos.x < W - 60.0
	if lag_left > 0.0:
		lag_left -= dt
		if lag_left <= 0.0 or not clear or shot_no != _lag_shot:
			lag_left = 0.0
			events.append({"kind": "lag_end", "from": _lag_pos, "pos": puck_pos})
		return
	_lag_wait -= dt
	if _lag_wait <= 0.0 and clear and puck_vel.length() > 300.0:
		_lag_no += 1
		# Uneven gaps (0.7 to 1.3 of the usual), so you can't count them out.
		_lag_wait = lag_every * (0.7 + 0.6 * fposmod(_lag_no * 0.618, 1.0))
		lag_left = lag_time
		_lag_pos = puck_pos
		_lag_shot = shot_no
		events.append({"kind": "lag", "pos": puck_pos})


## Tipsy: how far the table is tipped right now, -1 (toward the top wall)
## to 1 (toward the bottom one).
func tilt() -> float:
	return sin(time * 0.8) if tilt_pull > 0.0 else 0.0


## Where this paddle's centre can go.
func reach(p: Paddle) -> Rect2:
	return _bounds(p)


func _bounds(p: Paddle) -> Rect2:
	var r := p.radius
	if p.side == 0:
		return Rect2(r, r, W * 0.5 - 2.0 * r, H - 2.0 * r)
	return Rect2(W * 0.5 + r, r, W * 0.5 - 2.0 * r, H - 2.0 * r)


func _move_paddles(real_h: float, ws: float = 1.0) -> void:
	for p: Paddle in all_paddles():
		# Your paddle ignores slow-time; hers slows with the world.
		var h := real_h if p.team == 0 else real_h * ws
		var b := _bounds(p)
		if p.stun > 0.0:
			# Knocked: slide, slow down, no control.
			p.stun -= h
			p.vel *= maxf(0.0, 1.0 - 5.0 * h)
			var np := p.pos + p.vel * h
			var cp := Vector2(clampf(np.x, b.position.x, b.end.x), clampf(np.y, b.position.y, b.end.y))
			if cp.x != np.x:
				p.vel.x = -p.vel.x * 0.4
			if cp.y != np.y:
				p.vel.y = -p.vel.y * 0.4
			p.pos = cp
			p.hit_cool = maxf(0.0, p.hit_cool - h)
			continue
		var tgt := p.target
		if steer_left > 0.0 and p.team == steer_side and p == paddles[p.side]:
			# Remote Control: your hand is on the puck, not the paddle.
			tgt = p.pos
		var accel_cap: float = p.max_accel
		var top_speed: float = p.max_speed * p.speed_scale
		if p.speed_scale < 1.0:
			accel_cap = minf(accel_cap, 9000.0)
		if hex_left[p.team] > 0.0:
			# Hex: heavy, slow paddle.
			top_speed *= 0.3
			accel_cap *= 0.22
		if p == paddles[p.side] and p.side == p.team and intercept_left[p.side] > 0.0 and paused <= 0.0 and (puck_pos.x < W * 0.5) == (p.side == 0):
			# Flash Step: snap behind the puck, lined up on the other goal.
			tgt = _intercept_target(p)
			top_speed = maxf(top_speed, 4200.0)
			accel_cap = maxf(accel_cap, 90000.0)
		if drunk and p == paddles[0]:
			# Tipsy: your paddle sways off your aim and answers late.
			tgt += Vector2(sin(time * 1.7) * 30.0, cos(time * 1.3) * 24.0) * drunk_sway
			accel_cap = minf(accel_cap, 7000.0)
		var want := Vector2(clampf(tgt.x, b.position.x, b.end.x), clampf(tgt.y, b.position.y, b.end.y))
		var d := want - p.pos
		var dist := d.length()
		# Arrive: fastest speed that can still stop on the target.
		var top := minf(top_speed, sqrt(2.0 * accel_cap * dist) + 1.0)
		var desired := d / dist * top if dist > 0.5 else Vector2.ZERO
		if dist / h < top:
			desired = d / h
		var dv := desired - p.vel
		var max_dv: float = accel_cap * h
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


func _intercept_target(p: Paddle) -> Vector2:
	var goal := Vector2(W + 20.0, H * 0.5) if p.side == 0 else Vector2(-20.0, H * 0.5)
	var dir := (goal - puck_pos).normalized()
	var behind := puck_pos - dir * (p.radius + PUCK_R + 10.0)
	if p.pos.distance_to(behind) < 18.0:
		return puck_pos + dir * 70.0
	return behind


## Paddles on the same half (the twins; you and Lily) bump instead of
## overlapping.
func _bump_paddles() -> void:
	var all := all_paddles()
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a: Paddle = all[i]
			var b: Paddle = all[j]
			if a.side != b.side:
				continue
			var d := b.pos - a.pos
			var dist := d.length()
			var min_d := a.radius + b.radius
			if dist >= min_d:
				continue
			var n := d / dist if dist > 0.001 else Vector2(0, 1)
			var push := (min_d - dist) * 0.5
			a.pos -= n * push
			b.pos += n * push
			var rel := (b.vel - a.vel).dot(n)
			if rel < 0.0:
				a.vel += n * rel * 0.5
				b.vel -= n * rel * 0.5
			for p: Paddle in [a, b]:
				var r := _bounds(p)
				p.pos = Vector2(clampf(p.pos.x, r.position.x, r.end.x), clampf(p.pos.y, r.position.y, r.end.y))


## Returns true when a goal ended the rally.
func _move_puck(h: float) -> bool:
	if magnet_hold:
		var me: Paddle = paddles[0]
		puck_pos = me.pos + _hold_off
		puck_vel = me.vel
		puck_pos.y = clampf(puck_pos.y, PUCK_R, H - PUCK_R)
		puck_pos.x = clampf(puck_pos.x, PUCK_R, W * 0.5 + PUCK_R)
		return false
	if her_hold > 0.0 and her_hold_pad != null:
		_ride_her_hold(h)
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
				for p: Paddle in all_paddles():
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
	elif steer_left > 0.0 and paused <= 0.0:
		# Remote Control: the puck flies toward where its user points.
		var to := steer_target - puck_pos
		if portals and absf(to.y) > H * 0.5:
			to.y -= signf(to.y) * H
		var want := Vector2.ZERO
		if to.length() > 12.0:
			want = to.normalized() * minf(STEER_SPEED, to.length() * 4.0)
		puck_vel += (want - puck_vel) * minf(1.0, STEER_GRIP * h)
	else:
		puck_vel *= maxf(0.0, 1.0 - FRICTION * h)
	_power_fields(h)
	puck_pos += puck_vel * h
	_collide_walls()
	for p: Paddle in all_paddles():
		_collide_paddle(p)
	_move_decoys(h)
	if puck_vel.length() > puck_cap:
		puck_vel = puck_vel.normalized() * puck_cap
	if puck_pos.x < -PUCK_R:
		_goal(1)
		return true
	if puck_pos.x > W + PUCK_R:
		_goal(0)
		return true
	return false


## The puck rides her paddle (Come Back, the twins' Pull), then she fires it.
func _ride_her_hold(h: float) -> void:
	var hp := her_hold_pad
	var dir := -1.0 if hp.side == 1 else 1.0
	puck_pos = hp.pos + Vector2(dir * (hp.radius + PUCK_R + 1.0), 0.0)
	puck_pos.y = clampf(puck_pos.y, PUCK_R, H - PUCK_R)
	puck_vel = hp.vel
	shot_clean = false
	her_hold -= h
	if her_hold > 0.0:
		return
	her_hold = 0.0
	var owner: Paddle = paddles[hp.team]
	var aim := owner.power_aim
	var goal_x := -20.0 if hp.team == 1 else W + 20.0
	if aim == Vector2.ZERO or signf(aim.x - puck_pos.x) != signf(goal_x - puck_pos.x):
		aim = Vector2(goal_x, H * 0.5 + (H * 0.5 - hp.pos.y) * 0.3)
	puck_vel = (aim - puck_pos).normalized() * 1150.0
	powered = hp.team
	power_kind = "recall"
	last_hitter = hp.team
	shot_no += 1
	bounces_since_hit = 0
	events.append({"kind": "power_shot", "side": hp.team, "power": "recall"})


## Fields that bend the puck: Come Back homing, the twins' Pull and Push
## (and your Repel), and the yandere's Clingy drift.
func _power_fields(h: float) -> void:
	if tilt_pull > 0.0:
		puck_vel.y += tilt_pull * tilt() * h
	if recall_side >= 0:
		var rp: Paddle = paddles[recall_side]
		var d := rp.pos - puck_pos
		var dist := d.length()
		if dist < rp.radius + PUCK_R + 10.0:
			_recall_arrive(rp)
		elif dist > 0.01:
			puck_vel = puck_vel.lerp(d / dist * 1150.0, minf(1.0, 7.0 * h))
	if her_magnet_left > 0.0 and her_magnet_pad != null and puck_pos.x > W * 0.5 - 40.0:
		var mp := her_magnet_pad
		var d2 := mp.pos - puck_pos
		var dist2 := d2.length()
		if dist2 < mp.radius + PUCK_R + 10.0 and (puck_vel - mp.vel).length() < 950.0:
			if powered == 0:
				events.append({"kind": "power_saved", "side": 1, "power": power_kind})
			_clear_power()
			her_magnet_left = 0.0
			her_hold = 0.6
			her_hold_pad = mp
			last_hitter = 1
		elif dist2 > 0.01:
			var toward := d2 / dist2
			puck_vel += toward * MAGNET_ACCEL * h
			var along := puck_vel.dot(toward)
			puck_vel = toward * along + (puck_vel - toward * along) * maxf(0.0, 1.0 - 4.0 * h)
	for sd in 2:
		if repel_left[sd] <= 0.0 or repel_pad[sd] == null:
			continue
		var pad: Paddle = repel_pad[sd]
		var d3 := puck_pos - pad.pos
		var dist3 := d3.length()
		if dist3 < REPEL_R and dist3 > 0.01:
			var push := d3 / dist3
			# Always push toward the other side's half, never into your own goal.
			if (sd == 0 and push.x < 0.2) or (sd == 1 and push.x > -0.2):
				push = (push + Vector2(0.9 if sd == 0 else -0.9, 0.0)).normalized()
			puck_vel += push * (3000.0 + 9000.0 * (1.0 - dist3 / REPEL_R)) * h
	if clingy and puck_pos.x > W * 0.5 and powered != 1:
		var d4: Vector2 = paddles[1].pos - puck_pos
		if d4.length() > 1.0:
			puck_vel += d4.normalized() * cling_pull * h


func _recall_arrive(rp: Paddle) -> void:
	recall_side = -1
	recall_left = 0.0
	if rp.side == 0:
		_catch()
		_hold_fling = STICKY_FLING * 1.4
		sticky_left = 3.0
	else:
		if powered == 0:
			events.append({"kind": "power_saved", "side": 1, "power": power_kind})
		_clear_power()
		her_hold = 0.5
		her_hold_pad = rp
		last_hitter = 1


func _clear_power() -> void:
	powered = -1
	power_kind = ""
	hook_time = 0.0
	puck_cap = PUCK_MAX
	bounces_since_hit = 0


## Ghost Pucks glide, bounce off the side walls, vanish at the goal lines
## (they never score) and fade right after a paddle touches them.
func _move_decoys(h: float) -> void:
	for dc: Dictionary in decoys:
		if dc.life <= 0.0:
			continue
		dc.vel *= maxf(0.0, 1.0 - FRICTION * h)
		dc.pos += dc.vel * h
		if portals:
			dc.pos.y = fposmod(dc.pos.y, H)
		elif dc.pos.y < PUCK_R:
			dc.pos.y = PUCK_R
			dc.vel.y = absf(dc.vel.y)
		elif dc.pos.y > H - PUCK_R:
			dc.pos.y = H - PUCK_R
			dc.vel.y = -absf(dc.vel.y)
		if dc.pos.x < PUCK_R or dc.pos.x > W - PUCK_R:
			if _in_mouth(dc.pos.y, 0 if dc.pos.x < W * 0.5 else 1):
				dc.life = 0.0
				continue
			if end_portals:
				if dc.pos.x < 0.0 or dc.pos.x > W:
					dc.pos.x = fposmod(dc.pos.x, W)
				continue
			dc.pos.x = clampf(dc.pos.x, PUCK_R, W - PUCK_R)
			dc.vel.x = -dc.vel.x
		for p: Paddle in all_paddles():
			if p.team == decoy_owner:
				continue
			var d: Vector2 = dc.pos - p.pos
			var dist := d.length()
			var min_d: float = PUCK_R + p.radius
			if dist < min_d and dist > 0.001:
				var n := d / dist
				dc.pos = p.pos + n * min_d
				var vn: float = (dc.vel - p.vel).dot(n)
				if vn < 0.0:
					dc.vel -= (1.0 + PADDLE_E) * vn * n
				if dc.hit_t <= 0.0:
					dc.hit_t = 0.25
					events.append({"kind": "decoy_pop", "pos": dc.pos})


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
	if portals:
		# Wormhole: out of the top, in at the bottom, same speed.
		if puck_pos.y < 0.0:
			puck_pos.y += H
			_through_portal(false)
		elif puck_pos.y > H:
			puck_pos.y -= H
			_through_portal(false)
	elif puck_pos.y < PUCK_R:
		puck_pos.y = PUCK_R
		puck_vel.y = absf(puck_vel.y) * e
		bounced = true
	elif puck_pos.y > H - PUCK_R:
		puck_pos.y = H - PUCK_R
		puck_vel.y = -absf(puck_vel.y) * e
		bounced = true
	var mouth_open := _in_mouth(puck_pos.y)
	if end_portals:
		# Beside a goal: out of that end, in at the other, still flying the
		# same way. A miss at one goal comes back round for a second try.
		if (puck_pos.x < 0.0 or puck_pos.x > W) and not mouth_open and not _at_post():
			puck_pos.x += W if puck_pos.x < 0.0 else -W
			_through_portal(true)
	elif not mouth_open:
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
		shot_clean = false
		if absf(puck_vel.length()) > 250.0:
			events.append({"kind": "wall", "speed": puck_vel.length()})


## Touching a goal post (it bounces off those, portal or not).
func _at_post() -> bool:
	var x := 0.0 if puck_pos.x < W * 0.5 else W
	var half := goal_w(0 if x == 0.0 else 1) * 0.5
	return minf(puck_pos.distance_to(Vector2(x, H * 0.5 - half)), puck_pos.distance_to(Vector2(x, H * 0.5 + half))) < PUCK_R


func _through_portal(end: bool) -> void:
	if portal_boost > 1.0 and puck_vel.length() < puck_cap:
		puck_vel = (puck_vel * portal_boost).limit_length(puck_cap)
	events.append({"kind": "portal", "pos": puck_pos, "end": end})


func _collide_paddle(p: Paddle) -> void:
	var d := puck_pos - p.pos
	var dist := d.length()
	var min_d: float = PUCK_R + p.radius
	if dist >= min_d or dist < 0.001:
		return
	# A knocked paddle has lost control: the puck slips past it.
	if p.stun > 0.0:
		return
	# Sticky catches anything slower than a power shot; a really hot puck
	# just bounces off (it's the starter power, not a magnet).
	if p == paddles[0] and sticky_left > 0.0 and not magnet_hold and (puck_vel - p.vel).length() < 1300.0:
		_catch()
		if sticky_left < 2.5:
			sticky_left = 2.5
		return
	var n := d / dist
	puck_pos = p.pos + n * min_d
	shot_clean = p.team == 0
	_unpin(p, min_d)
	var before := puck_vel
	var rel := puck_vel - p.vel
	var vn := rel.dot(n)
	if vn < 0.0 and steer_left > 0.0:
		# Remote Control: paddles barely push it.
		puck_vel = puck_vel - (1.0 + STEER_PADDLE_E) * vn * n
		puck_vel = puck_vel.limit_length(maxf(before.length(), 420.0))
	elif vn < 0.0:
		puck_vel = puck_vel - (1.0 + PADDLE_E) * vn * n
		if p.power_mult != 1.0 and p.hit_cool <= 0.0:
			puck_vel *= p.power_mult
	if p.hit_cool > 0.0:
		return
	p.hit_cool = 0.1
	# Power Strike: the paddle in the way is blown back and the puck keeps
	# almost all of its line.
	if powered >= 0 and power_kind == "powerstrike" and p.team != powered and before.length() > 300.0:
		p.stun = 0.3
		p.vel = before.normalized() * 1200.0
		puck_vel = (before.normalized().lerp(puck_vel.normalized(), 0.5)).normalized() * before.length() * 0.6
		p.hit_cool = 0.4
		events.append({"kind": "knocked", "side": p.team, "strong": true, "pos": p.pos})
		return
	# Smash: the paddle that gets in the way goes flying and the puck glances
	# off it toward the goal. You aim it, so an off-line smash can still miss.
	# It is not a save (no Heat for her) and a goal off it is a power goal.
	if powered >= 0 and power_kind == "smash" and p.team != powered and before.length() > 300.0:
		p.stun = SMASH_STUN
		p.vel = before.normalized() * SMASH_KNOCK
		p.hit_cool = SMASH_STUN
		puck_vel = before.normalized().lerp(puck_vel.normalized(), SMASH_GLANCE).normalized() * before.length() * SMASH_KEEP
		shot_no += 1
		events.append({"kind": "knocked", "side": p.team, "strong": true, "pos": p.pos})
		return
	# Shoulder Check: returning her passes jars your paddle back.
	if knockback_from >= 0 and p.team != knockback_from and last_hitter == knockback_from and before.length() > 350.0:
		_on_hit(p, before)
		p.stun = 0.1 * knockback_mult
		p.vel = -n * minf(650.0, before.length() * 0.5) * knockback_mult
		events.append({"kind": "knocked", "side": p.team, "strong": false, "mult": knockback_mult, "pos": p.pos})
		return
	_on_hit(p, before)


## A paddle pressing the puck into a wall squeezes it out along the wall
## (like a real table) instead of trapping it there.
func _unpin(p: Paddle, min_d: float) -> void:
	for pass_i in 2:
		if not portals and (puck_pos.y < PUCK_R or puck_pos.y > H - PUCK_R):
			var wy := PUCK_R if puck_pos.y < PUCK_R else H - PUCK_R
			puck_pos.y = wy
			shot_clean = false
			var dy := wy - p.pos.y
			var need := sqrt(maxf(0.0, min_d * min_d - dy * dy))
			var sx := signf(W * 0.5 - p.pos.x) if absf(puck_pos.x - p.pos.x) < 1.0 else signf(puck_pos.x - p.pos.x)
			if (puck_pos.x < 2.0 * PUCK_R and sx < 0.0) or (puck_pos.x > W - 2.0 * PUCK_R and sx > 0.0):
				sx = -sx
			puck_pos.x = p.pos.x + sx * (need + 0.5)
			puck_vel.x = sx * maxf(absf(puck_vel.x), p.vel.length() + 300.0)
		if not end_portals and not _in_mouth(puck_pos.y) and (puck_pos.x < PUCK_R or puck_pos.x > W - PUCK_R):
			var wx := PUCK_R if puck_pos.x < PUCK_R else W - PUCK_R
			puck_pos.x = wx
			shot_clean = false
			var dx := wx - p.pos.x
			var need2 := sqrt(maxf(0.0, min_d * min_d - dx * dx))
			var sy := signf(H * 0.5 - p.pos.y) if absf(puck_pos.y - p.pos.y) < 1.0 else signf(puck_pos.y - p.pos.y)
			if (puck_pos.y < 2.0 * PUCK_R and sy < 0.0) or (puck_pos.y > H - 2.0 * PUCK_R and sy > 0.0):
				sy = -sy
			puck_pos.y = p.pos.y + sy * (need2 + 0.5)
			puck_vel.y = sy * maxf(absf(puck_vel.y), p.vel.length() + 300.0)


func _on_hit(hitter: Paddle, before: Vector2) -> void:
	# A hit counts for the paddle's team (the second twin keeps her own meter).
	var p: Paddle = paddles[hitter.team]
	shot_no += 1
	# Heading at the goal, or rebounding round it off the end wall.
	var incoming := before.length() > 250.0 and (puck_pos.x < W * 0.25 if p.side == 0 else puck_pos.x > W * 0.75)
	if last_hitter == 1 - p.side and incoming:
		tip = {"side": 1 - p.side, "kind": power_kind if powered == 1 - p.side else "", "time": time}
	elif last_hitter != p.side or not incoming:
		tip = {}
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
	var m: Paddle = hitter if hitter.own_meter else p
	var was_full := m.heat >= HEAT_MAX
	m.heat = minf(HEAT_MAX, m.heat + gain * p.heat_mult)
	events.append({"kind": "hit", "side": p.side, "speed": speed})
	if not was_full and m.heat >= HEAT_MAX:
		events.append({"kind": "heat_full", "side": p.side})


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
			puck_vel = dir * clampf(maxf(speed * 1.6, SMASH_SPEED) * k, 0.0, puck_cap)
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
		"powerstrike":
			puck_vel = (p.power_aim - puck_pos).normalized() * 1150.0 * k
		"decoy":
			var v := (p.power_aim - puck_pos).normalized() * 1250.0 * k
			puck_vel = v
			decoys.clear()
			for a: float in [-0.32, 0.3]:
				decoys.append({"pos": puck_pos, "vel": v.rotated(a) * 0.97, "life": DECOY_LIFE, "hit_t": 0.0})
			decoy_owner = p.side
			# Your Ghost Pucks: her eyes lock onto one of the three.
			ai_fooled = (int(time * 7.0) % 3) - 1 if p.side == 0 else -1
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
		"clean": scorer == 0 and shot_clean,
	}
	if last_hitter != scorer and int(tip.get("side", -1)) == scorer and time - float(tip.time) < 0.9:
		# In off the defender: a goal for the shooter, not an own goal, and
		# a power shot that was only half stopped still counts as one.
		info["own_goal"] = false
		info["tipped"] = true
		if String(tip.kind) != "":
			info["power"] = true
			info["power_kind"] = tip.kind
	if steer_left > 0.0:
		# A steered goal counts as a power goal for whoever steered it.
		if steer_side == scorer:
			info["power"] = true
			info["power_kind"] = "steer"
		steer_left = 0.0
		steer_side = -1
		events.append({"kind": "steer_off"})
	if not info["power"]:
		p.heat = minf(HEAT_MAX, p.heat + (22.0 if info["bank"] else 12.0) * p.heat_mult)
	events.append(info)
	place_puck(1 - scorer)
	paused = GOAL_PAUSE
