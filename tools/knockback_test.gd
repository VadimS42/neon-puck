## Brooke's hits push your paddle back and it stays there: no snap back to the
## mouse, and the mouse moves it on from the pushed spot.
##   godot --headless --path . -s tools/knockback_test.gd
extends SceneTree

var bad := 0
var ms


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.tutorial_seen = true
	for view in [0, 1]:
		gs.camera_view = view
		for mi in 3:
			await _match("view %d match %d: " % [view, mi + 1], mi)
	print("knockback test: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


func _match(tag: String, mi: int) -> void:
	ms = load("res://scripts/screens/MatchScreen.gd").new(null, "brooke", mi)
	ms._touch = false
	ms.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ms)
	await process_frame
	if ms.joy != null:
		ms.joy.free()
		ms.joy = null
	ms.countdown = 0.0
	ms.set_physics_process(false)
	var sim = ms.rules.sim
	var me = sim.paddle(0)
	var spot := Vector2(330, 270)
	var at: Vector2 = ms.TABLE_POS + ms.table._rest_to_screen(spot)
	_mouse(at)
	me.pos = me.target
	var start: Vector2 = me.pos
	# Her pass, straight at you; the mouse keeps swinging forward a little.
	sim.paused = 0.0
	sim.last_hitter = 1
	sim.puck_pos = start + Vector2(90, 0)
	sim.puck_vel = Vector2(-1000, 0)
	var knocked := false
	for i in 60:
		ms._physics_process(1.0 / 60.0)
		knocked = knocked or me.stun > 0.0
		if me.stun > 0.0:
			at += Vector2(0, -1)
			_mouse(at)
		if knocked and me.stun <= 0.0:
			break
	var pushed: Vector2 = me.pos
	_check(tag + "pushed back %d px" % (start.x - pushed.x), knocked and start.x - pushed.x > 20.0)
	_clear(sim)
	_step(30)
	_check(tag + "stays there (moved %.1f px)" % me.pos.distance_to(pushed), me.pos.distance_to(pushed) < 6.0)
	# A small mouse move is a small paddle move.
	var rest: Vector2 = me.pos
	var to: Vector2 = at + Vector2(0, -12)
	var moved: float = ms.to_table(to).distance_to(ms.to_table(at))
	_mouse(to)
	_step(30)
	var went: float = me.pos.distance_to(rest)
	_check(tag + "a %.0f px mouse move moves it %.0f px" % [moved, went], went > moved * 0.6 and went < moved * 1.4)
	# Every corner of your half is still in reach, and the gap closes.
	var reach: Rect2 = sim.reach(me)
	for k in 3:
		for c: Vector2 in [reach.position, Vector2(reach.end.x, reach.position.y), reach.end, Vector2(reach.position.x, reach.end.y)]:
			var goal: Vector2 = ms.TABLE_POS + ms.table._rest_to_screen(c)
			while to.distance_to(goal) > 0.5:
				to = to.move_toward(goal, 15.0)
				_mouse(to)
			_step(30)
	_check(tag + "the paddle is back under the mouse after moving around", ms._aim_off.length() < 1.0 and me.pos.distance_to(Vector2(reach.position.x, reach.end.y)) < 3.0)
	ms.queue_free()
	await process_frame


func _mouse(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	ms._input(e)


## Puck parked away from both paddles.
func _clear(sim) -> void:
	sim.puck_pos = Vector2(900, 60)
	sim.puck_vel = Vector2.ZERO


func _step(n: int) -> void:
	for i in n:
		_clear(ms.rules.sim)
		ms._physics_process(1.0 / 60.0)


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)
