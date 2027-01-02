## MatchRules.gd
##
## One match against one heroine: the table, her brain, the score and her
## outfit. MatchScreen drives it with your input and draws it; the headless
## test drives it with a bot. Both get the same rules.
##
## Stripping: she has Composure, LAYER_HEARTS points per outfit layer. Matches
## are first to 3, so three plain goals take two layers and the last one needs
## a power goal. Every goal you score knocks off 1; a power smash goal knocks off a
## whole layer at once. When it runs out a layer comes off, and that layer's
## stat (paddle speed, size or reactions) drops for the rest of the match.
## Her goals win back 1 Composure (never a layer).
##
## Clean goals (heroines.json "clean_goals"): a goal that goes straight in off
## your paddle, touching no wall, post or paddle of hers, moves her picture on
## one stage: 0 intact, 1 torn, 2 the last. It starts over every match and has
## no effect on her stats. For these girls a lost layer is stats only.
class_name MatchRules
extends RefCounted

var sim := PuckSim.new()
var brain := AIBrain.new()
var heroine_id := ""
var match_index := 0
var target := 3
var layers_lost := 0
var layer_count := 3
## Her picture's stage in a clean-goal match, and how many clean goals you got.
const CLEAN_STAGES := 2
var clean_on := false
var clean_stage := 0
var clean_goals := 0
const LAYER_HEARTS := [1, 1, 2]
## Hearts on the layer she's wearing now.
var composure_per_layer := 1
var composure := 1
## The Spotlight power-up: 1 heart fewer per layer, down to 1.
var _spotlight := false
var over := false
var player_won := false
## Game-level events for the screen: strip, goal, power, signature_ready...
var events: Array = []
## Stats for the end screen.
var smash_goals := 0
var bank_goals := 0
var saves := 0
var her_signature_goals := 0
## How this match was started: {"mode": "story"|"replay"|"pickup"|"cup",
## "powerups": [ids], "cup", "round", "boost", "target"}.
var ctx: Dictionary = {}
## Cup rounds make her sharper: + this fraction of speed, faster reactions.
var boost := 0.0
var _comeback_ready := false
## You are on the touch joystick, which moves at under half of mouse speed:
## she plays at a matching pace. Set it, then call apply_her().
var touch_ease := false
const TOUCH_SPEED := 0.82
const TOUCH_REACTION := 0.035
const TOUCH_READ := 1.25
## Her passive (heroines.json "passive"): knockback, twins, drunk, flicker,
## clingy, shadow, drain, portals, or "".
var passive := ""
## The twins: the second twin's paddle and brain.
var twin: PuckSim.Paddle = null
var twin_brain: AIBrain = null
## The shy girl's matches: the yandere's paddle on your half.
var shadow: PuckSim.Paddle = null


## The GameState autoload, looked up at run time so the headless test can
## load this script too.
var gs: Node


func setup(id: String, mi: int, context: Dictionary = {}) -> void:
	ctx = context
	gs = (Engine.get_main_loop() as SceneTree).root.get_node("GameState")
	heroine_id = id
	match_index = mi
	var h: Dictionary = gs.heroine(id)
	var m: Dictionary = h.get("matches", [])[mi]
	target = int(ctx.get("target", m.get("target", 3)))
	boost = float(ctx.get("boost", 0.0))
	layer_count = h.get("layers", []).size()
	brain.side = 1
	brain.setup(hash(id) + mi * 7919)
	gs.apply_player(sim.paddle(0))
	sim.paddle(1).heat_mult = gs.her_meter_rate(heroine_id, match_index)
	_apply_powerups(ctx.get("powerups", []))
	_dress_layer()
	# Adults only, and never in All-ages mode.
	clean_on = bool(h.get("clean_goals", false)) and int(h.get("age", 0)) >= 18 and not gs.sfw
	passive = String(h.get("passive", ""))
	_setup_passive()
	apply_her(0)


## How strong her passive is in this match: heroines.json "passive_by_match"
## has one list per number, one entry per match.
func _grown(key: String, fallback: float) -> float:
	var steps: Array = gs.heroine(heroine_id).get("passive_by_match", {}).get(key, [fallback])
	return float(steps[mini(match_index, steps.size() - 1)])


func _setup_passive() -> void:
	match passive:
		"knockback":
			sim.knockback_from = 1
			sim.knockback_mult = _grown("hit", 1.0)
		"drunk":
			sim.drunk = true
			sim.drunk_sway = _grown("sway", 1.0)
			sim.tilt_pull = _grown("tilt", 0.0)
		"flicker":
			sim.lag_time = _grown("lag", 0.0)
			sim.lag_every = _grown("lag_every", 5.0)
		"clingy":
			sim.clingy = true
			sim.cling_pull = _grown("pull", 520.0)
		"drain":
			sim.drain = true
			sim.drain_rate = _grown("rate", 4.0)
			sim.drain_steal = _grown("steal", 0.0)
		"portals":
			sim.portals = true
			brain.portals = true
			sim.end_portals = _grown("ends", 0.0) > 0.0
			sim.portal_boost = _grown("boost", 1.0)
		"twins":
			twin = sim.add_extra(1, 1, 30.0)
			twin_brain = AIBrain.new()
			twin_brain.side = 1
			twin_brain.setup(hash(heroine_id) + 31)
			twin_brain.pad_override = twin
			twin.own_meter = true
			twin.heat_mult = sim.paddle(1).heat_mult
			# Lux (Pull) hangs back on goal; Nyx (Push) presses forward.
			brain.role = "defend"
			twin_brain.role = "attack"
			twin_brain.aggression = minf(1.0, brain.aggression + 0.3)
		"shadow":
			shadow = sim.add_extra(0, 1, _grown("size", 28.0))
			shadow.power_mult = 0.6
			shadow.max_speed = _grown("speed", 900.0)
			shadow.max_accel = 3200.0


func has_powerup(pid: String) -> bool:
	return ctx.get("powerups", []).has(pid)


func _apply_powerups(ids: Array) -> void:
	var me: PuckSim.Paddle = sim.paddle(0)
	for pid in ids:
		match String(pid):
			"energy":
				me.heat = PuckSim.HEAT_MAX
			"grip":
				me.radius *= 1.2
			"spotlight":
				_spotlight = true
			"hype":
				me.heat_mult *= 1.4
			"wink":
				sim.paddle(1).heat_mult *= 0.5
			"sugar":
				me.max_speed *= 1.15
				me.power_mult *= 1.1
			"comeback":
				_comeback_ready = true


## Her paddle and brain with `layers` layers off, plus any cup boost.
func apply_her(layers: int) -> void:
	gs.apply_opponent(heroine_id, match_index, layers, brain, sim.paddle(1))
	# The champion plays straight until her last story match (and the
	# championship): no power at all before that.
	var h: Dictionary = gs.heroine(heroine_id)
	if h.has("power_from_match") and match_index < int(h["power_from_match"]) and String(ctx.get("mode", "")) != "finale":
		sim.paddle(1).power_kind = "none"
	if boost > 0.0:
		var her: PuckSim.Paddle = sim.paddle(1)
		her.max_speed *= 1.0 + boost
		her.max_accel *= 1.0 + boost
		brain.reaction = maxf(0.04, brain.reaction - boost * 0.15)
	if touch_ease and not gs.difficulty == "hard":
		var her1: PuckSim.Paddle = sim.paddle(1)
		her1.max_speed *= TOUCH_SPEED
		her1.max_accel *= TOUCH_SPEED
		brain.reaction += TOUCH_REACTION
		brain.read_err *= TOUCH_READ
	if twin != null:
		# Two small paddles instead of one big one.
		var her2: PuckSim.Paddle = sim.paddle(1)
		her2.radius *= 0.74
		if touch_ease and gs.difficulty != "hard":
			# Two paddles are a lot to beat with a thumb.
			her2.max_speed *= 0.88
			her2.max_accel *= 0.88
			brain.reaction += 0.02
			brain.read_err *= 1.2
		twin.radius = her2.radius
		twin.max_speed = her2.max_speed
		twin.max_accel = her2.max_accel
		for k in ["reaction", "anticipation", "aim_spread", "bank_pref", "aggression", "read_err", "craft", "windup", "strike", "fake", "ease_off"]:
			twin_brain.set(k, brain.get(k))


func step(dt: float) -> void:
	if over:
		return
	# Her brain runs on world time, so slow-time slows her thinking too.
	if gs.test_power:
		sim.paddle(0).heat = PuckSim.HEAT_MAX
	brain.think(sim, dt * sim.world_scale())
	if twin_brain != null:
		twin_brain.think(sim, dt * sim.world_scale())
	if shadow != null:
		_drive_shadow()
	_aim_player_signature()
	sim.step(dt)
	for e in sim.events:
		_on_sim_event(e)
	sim.events.clear()


## Space / SMASH. With Smash or a learned signature picked, a full Heat
## meter arms it. With Magnet or Slow-mo picked (player-only powers), a full
## meter fires it at once; Space again lets go of a held puck.
func use_power() -> bool:
	if over:
		return false
	var me: PuckSim.Paddle = sim.paddle(0)
	# Anything held on your paddle (Sticky, Magnet, Come Back) launches.
	if sim.magnet_hold:
		sim.release_magnet()
		return true
	match me.power_kind:
		"sticky":
			if sim.sticky_left > 0.0 or me.heat < STICKY_COST:
				return false
			me.heat -= STICKY_COST
			sim.start_sticky(_power_seconds("sticky", 5.0))
			return true
		"magnet":
			if sim.magnet_left > 0.0:
				sim.release_magnet()
				return true
			if me.heat < PuckSim.HEAT_MAX:
				return false
			me.heat = 0.0
			sim.start_magnet(_power_seconds("magnet", 3.0))
			return true
		"slowmo":
			if sim.slow_left > 0.0 or me.heat < PuckSim.HEAT_MAX:
				return false
			me.heat = 0.0
			sim.start_slow(_power_seconds("slowmo", 3.5))
			return true
		_:
			return sim.arm(0)


## Sticky costs a third of the Heat meter: weak, but you get it often.
const STICKY_COST := 35.0


func _power_seconds(kind: String, fallback: float) -> float:
	return float(gs.power_info(kind).get("seconds", fallback))


func _on_sim_event(e: Dictionary) -> void:
	events.append(e)
	match String(e.kind):
		"save":
			if e.side == 0:
				saves += 1
		"goal":
			if e.scorer == 0:
				if e.bank:
					bank_goals += 1
				var dmg := 1
				if e.power:
					smash_goals += 1
					dmg = composure_per_layer
				_hit_composure(dmg)
				if clean_on and e.get("clean", false):
					clean_goals += 1
					if clean_stage < CLEAN_STAGES:
						clean_stage += 1
						events.append({"kind": "rip", "stage": clean_stage})
			else:
				if e.power:
					her_signature_goals += 1
					sim.paddle(0).heat = 0.0
					events.append({"kind": "flustered"})
				if layers_lost < layer_count:
					composure = mini(composure_per_layer, composure + 1)
				if _comeback_ready and sim.paddle(1).score == target - 1:
					_comeback_ready = false
					sim.paddle(0).heat = PuckSim.HEAT_MAX
					events.append({"kind": "second_wind"})
			if sim.paddle(0).score >= target or sim.paddle(1).score >= target:
				over = true
				player_won = sim.paddle(0).score >= target
				events.append({"kind": "match_over", "won": player_won})


## Full hearts for the layer she's down to.
func _dress_layer() -> void:
	composure_per_layer = int(LAYER_HEARTS[mini(layers_lost, LAYER_HEARTS.size() - 1)])
	if _spotlight:
		composure_per_layer = maxi(1, composure_per_layer - 1)
	composure = composure_per_layer


func _hit_composure(dmg: int) -> void:
	if layers_lost >= layer_count:
		return
	composure -= dmg
	if composure <= 0:
		layers_lost += 1
		_dress_layer()
		apply_her(layers_lost)
		gs.see_stage(heroine_id, layers_lost)
		events.append({"kind": "strip", "stage": layers_lost})


## A learned signature shot aims itself at her goal; a ricochet uses the
## far wall so it has room to bank.
func _aim_player_signature() -> void:
	var me: PuckSim.Paddle = sim.paddle(0)
	if me.power_kind in ["smash", "magnet", "slowmo", "sticky"] or me.power_kind in PuckSim.INSTANT_KINDS:
		return
	var H := PuckSim.H
	var R := PuckSim.PUCK_R
	var aim := Vector2(PuckSim.W + 30.0, H * 0.5)
	if me.power_kind == "ricochet":
		aim.y = 2.0 * R - aim.y if sim.puck_pos.y > H * 0.5 else 2.0 * (H - R) - aim.y
	me.power_aim = aim


## Hana's matches: Lily plays on YOUR half and tries to knock the puck into
## your own goal. She is slower than you, so you can shove past her.
func _drive_shadow() -> void:
	var W := PuckSim.W
	var H := PuckSim.H
	var pp := sim.puck_pos
	if sim.paused > 0.0 or sim.last_hitter < 0 or pp.x > W * 0.5 + 20.0 or pp.x < 170.0:
		shadow.target = Vector2(W * 0.4, H * 0.5 + sin(sim.time * 0.9) * 150.0)
		return
	var goal := Vector2(-20.0, H * 0.5)
	var dir := (goal - pp).normalized()
	var contact: float = shadow.radius + PuckSim.PUCK_R
	var behind := pp - dir * (contact + 12.0)
	if shadow.pos.distance_to(behind) < 22.0:
		shadow.target = pp + dir * 70.0
	else:
		shadow.target = behind
