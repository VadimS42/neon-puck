## HumanBot.gd: a stand-in for a real player, for tools/balance_test.gd.
##
## On purpose it shares no code with AIBrain: improving her brain must not
## improve the player it is measured against. It makes human mistakes: it
## reacts late, changes its mind only about ten times a second, misjudges
## where the puck is (worse when it is fast) and aims loosely.
##   phone: the floating joystick at its default speed (GameState.joy_speed)
##   mouse: full paddle speed, better aim
##   expert: a practised mouse player
extends RefCounted

var reaction := 0.24
var decide_every := 0.1
var misjudge := 16.0
var aim_spread := 90.0
var speed_scale := 1.0
var power_delay := 1.0
var rng := RandomNumberGenerator.new()
var _seen: Array = []
var _next := 0.0
var _target := Vector2(120, 270)
var _aim_y := 270.0
var _aim_t := 0.0
var _pow_t := 0.0


func setup(profile: String, seed_value: int) -> void:
	rng.seed = seed_value
	match profile:
		"phone":
			reaction = 0.25; misjudge = 18.0; aim_spread = 95.0; speed_scale = 0.45; power_delay = 1.4
		"mouse":
			reaction = 0.21; misjudge = 13.0; aim_spread = 75.0; decide_every = 0.08
		"expert":
			reaction = 0.16; misjudge = 7.0; aim_spread = 50.0; decide_every = 0.05; power_delay = 0.5


func think(rules: MatchRules, dt: float) -> void:
	var sim := rules.sim
	var me: PuckSim.Paddle = sim.paddle(0)
	me.speed_scale = speed_scale
	if sim.vanish_left <= 0.0 or sim.vanish_side == 0 or _seen.is_empty():
		_seen.append([sim.time, sim.puck_pos, sim.puck_vel])
	while _seen.size() > 2 and _seen[1][0] <= sim.time - reaction:
		_seen.pop_front()
	_power(rules, dt)
	_aim_t -= dt
	if _aim_t <= 0.0:
		_aim_t = 1.1
		_aim_y = PuckSim.H * 0.5 + rng.randf_range(-aim_spread, aim_spread)
	_next -= dt
	if _next <= 0.0:
		_next = decide_every
		_target = _decide(sim, me)
	me.target = _target
	if sim.steer_side == 0 and sim.steer_left > 0.0:
		sim.steer_target = Vector2(PuckSim.W + 30.0, _aim_y)


func _power(rules: MatchRules, dt: float) -> void:
	var sim := rules.sim
	var me: PuckSim.Paddle = sim.paddle(0)
	var need := MatchRules.STICKY_COST if me.power_kind == "sticky" else PuckSim.HEAT_MAX
	if sim.magnet_hold:
		_pow_t += dt
		if _pow_t > 0.6:
			_pow_t = 0.0
			rules.use_power()
	elif sim.swerve_window > 0.0 or sim.paused > 0.0 or me.armed or sim.sticky_left > 0.0:
		_pow_t = 0.0
	elif me.heat >= need:
		_pow_t += dt
		if _pow_t > power_delay and sim.puck_pos.x < PuckSim.W * 0.5:
			_pow_t = 0.0
			rules.use_power()


func _decide(sim: PuckSim, me: PuckSim.Paddle) -> Vector2:
	var W := PuckSim.W
	var H := PuckSim.H
	var p: Vector2 = _seen[0][1]
	var v: Vector2 = _seen[0][2]
	# People lead a moving puck, but not perfectly.
	var err := misjudge * (0.5 + v.length() / 900.0)
	p += v * reaction * 0.75 + Vector2(rng.randfn(0.0, err), rng.randfn(0.0, err))
	p.y = clampf(p.y, 0.0, H)
	var home := Vector2(120, H * 0.5)
	if sim.paused > 0.0:
		return home
	if p.x > W * 0.5 + 10.0 or v.x < -450.0:
		# Cover the goal, leaning the way the puck is heading.
		var y := p.y
		if v.x < -60.0:
			y = clampf(p.y + v.y * clampf((p.x - 120.0) / -v.x, 0.0, 0.5), 40.0, H - 40.0)
		return Vector2(125, lerpf(H * 0.5, y, 0.6))
	var dir := (Vector2(W + 20.0, _aim_y) - p).normalized()
	var reach := me.radius + PuckSim.PUCK_R
	if (me.pos - p).dot(dir) < -reach * 0.35:
		return p + dir * 80.0
	# On the wrong side of it: circle back toward the goal first.
	return p + Vector2(-reach - 30.0, (reach + 12.0) * (1.0 if me.pos.y > p.y else -1.0) * (1.0 if me.pos.x > p.x - 20.0 else 0.0))
