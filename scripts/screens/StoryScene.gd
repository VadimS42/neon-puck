## StoryScene.gd: a reward scene told as dialogue under its pictures.
## scene["pictures"] is a list of {id, brief, lines}. Each picture stays up
## while its lines play; one without a file shows the scene placeholder.
class_name StoryScene
extends VNScreen

var scene: Dictionary
var _pic: Control
var _pic_id := ""


func _init(m, id: String, sc: Dictionary, on_done: Callable) -> void:
	scene = sc
	var ls: Array = []
	for p: Dictionary in sc.get("pictures", []):
		for l: Dictionary in p.get("lines", []):
			if GameState.sfw and l.get("adult", false):
				continue
			var line := l.duplicate()
			line["pic"] = p
			ls.append(line)
	super(m, id, ls, on_done)


func _next() -> void:
	super()
	if _finished:
		return
	# The picture stands in for her dialogue portrait.
	portrait.hide()
	var p: Dictionary = lines[idx].get("pic", {})
	if p.is_empty() or String(p["id"]) == _pic_id:
		return
	_pic_id = String(p["id"])
	if _pic:
		_pic.queue_free()
	# Above the dialogue box, so the text never covers the picture.
	_pic = SceneViewer.picture(heroine_id, p, String(scene.get("title", "")), Rect2(140, 110, 1000, 420), Rect2(0, 0, 1280, BOX_BOTTOM - BOX_H))
	add_child(_pic)
	move_child(_pic, portrait.get_index())


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_finish()
