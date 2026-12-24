## Headless check of the two touch controls: feeds finger events to a match
## screen and looks at where the paddle goes.
##   godot --headless --path . -s tools/touch_test.gd
extends SceneTree

var bad := 0
var ms


func _init() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.no_save = true
	gs.tutorial_seen = true
	for shape in [Vector2i(1280, 800), Vector2i(800, 1500)]:
		root.content_scale_size = shape
		root.size = shape
		for view in [0, 1]:
			gs.camera_view = view
			var tag := "%s view %d: " % [shape, view]
			await _open()
			gs.touch_control = "slide"
			gs.slide_speed = 1.0
			await _slide(tag, gs)
			gs.touch_control = "joystick"
			await _stick(tag)
			ms.queue_free()
			await process_frame
	print("touch test: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


func _open() -> void:
	ms = load("res://scripts/screens/MatchScreen.gd").new(null, "mila", 0)
	ms._touch = true
	ms.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ms)
	await process_frame
	# Frozen play: the paddle follows, nobody can score.
	ms.countdown = 1000.0


func _slide(tag: String, gs) -> void:
	var me = ms.rules.sim.paddle(0)
	var limits: Rect2 = ms.rules.sim.reach(me)
	var mid: Vector2 = limits.get_center()
	me.pos = mid
	me.target = mid
	var a := _spot()
	_touch(a, true)
	await _wait()
	_check(tag + "touching down moves nothing", me.pos.distance_to(mid) < 1.0)
	# The paddle covers the same distance on screen as the finger.
	for d: Vector2 in [Vector2(50, 0), Vector2(-50, 0), Vector2(0, -30), Vector2(0, 30)]:
		var from: Vector2 = ms.table._rest_to_screen(me.pos)
		_drag(a, a + d)
		a += d
		await _wait()
		var went: Vector2 = ms.table._rest_to_screen(me.pos) - from
		_check(tag + "slide %s moved %s" % [d, went.round()], went.distance_to(d) < 3.0)
	# Overshooting the edge is not stored up.
	_drag(a, a + Vector2(3000, 0))
	a += Vector2(3000, 0)
	await _wait()
	var edge: Vector2 = me.pos
	_drag(a, a + Vector2(-40, 0))
	await _wait()
	_check(tag + "turns back from the edge at once", me.pos.distance_to(edge) > 10.0)
	_check(tag + "stays on your half", limits.grow(1.0).has_point(me.pos))
	# Lifting and touching elsewhere doesn't jump.
	var rest: Vector2 = me.pos
	_touch(a, false)
	_touch(_spot() + Vector2(-150, 60), true)
	await _wait()
	_check(tag + "no jump on a new touch", me.pos.distance_to(rest) < 1.0)
	# Pausing with a finger down must not lock steering.
	ms._toggle_pause()
	_touch(_spot(), false)
	ms._toggle_pause()
	_touch(_spot(), true)
	_drag(_spot(), _spot() + Vector2(-60, 0))
	await _wait()
	_check(tag + "steers after a pause", me.pos.distance_to(rest) > 10.0)
	_touch(_spot(), false)
	# Remote Control: the finger flies the puck and leaves the paddle alone.
	var sim = ms.rules.sim
	sim.steer_side = 0
	sim.steer_left = 5.0
	sim.steer_target = sim.puck_pos
	var pad: Vector2 = me.target
	_touch(_spot(), true)
	_drag(_spot(), _spot() + Vector2(0, -40))
	_check(tag + "remote control moves the puck's point", sim.steer_target.distance_to(sim.puck_pos) > 10.0)
	_check(tag + "remote control leaves the paddle", me.target.distance_to(me.pos) < 1.0 or me.target == pad)
	_touch(_spot(), false)
	sim.steer_left = 0.0
	sim.steer_side = -1
	_check(tag + "joystick stays hidden", not ms.joy._active)


## The old control still works: holding the stick keeps the paddle moving.
func _stick(tag: String) -> void:
	_touch(_spot(), true)
	_drag(_spot(), _spot() + Vector2(100, 0))
	_check(tag + "joystick shows and pushes", ms.joy._active and ms.joy.value.x > 0.4)
	_touch(_spot(), false)
	_check(tag + "joystick lets go", not ms.joy._active and ms.joy.value == Vector2.ZERO)


## A point on the table clear of the buttons.
func _spot() -> Vector2:
	return ms.TABLE_POS + ms.VIEW_SIZE * Vector2(0.4, 0.4)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	ms._input(e)


func _drag(from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = to
	e.relative = to - from
	ms._input(e)


func _wait() -> void:
	for i in 60:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)
