## InfoTip.gd: the explanation card that pops up beside an icon.
##
## Godot's own tooltips wait half a second and print one long unwrapped line.
## This shows at once: icon, name, what kind of thing it is, what it does.
##   InfoTip.attach(icon, "powers/hex", "Hex", "Her signature power", "...", col)
## Mouse hover, keyboard focus (buttons) and a tap all open it.
class_name InfoTip
extends CanvasLayer

const WIDTH := 400.0
const GAP := 12.0

var owner_ctl: Control
var card: PanelContainer
static var _open: InfoTip


static func attach(c: Control, icon: String, title: String, kind: String, body: String, accent: Color = UI.GOLD) -> void:
	if body == "":
		return
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.tooltip_text = ""
	var show_it := func(): _show(c, icon, title, kind, body, accent)
	c.mouse_entered.connect(show_it)
	c.mouse_exited.connect(func(): _hide(c))
	if c is Button:
		c.focus_entered.connect(show_it)
		c.focus_exited.connect(func(): _hide(c))
	c.tree_exiting.connect(func(): _hide(c))


static func _hide(c: Control) -> void:
	if is_instance_valid(_open) and _open.owner_ctl == c:
		_open.queue_free()
		_open = null


static func _show(c: Control, icon: String, title: String, kind: String, body: String, accent: Color) -> void:
	if is_instance_valid(_open):
		if _open.owner_ctl == c:
			return
		_open.queue_free()
	if not c.is_visible_in_tree():
		return
	var t := InfoTip.new()
	t.layer = 60
	t.owner_ctl = c
	_open = t
	t.card = UI.panel(UI.PANEL, 12, accent)
	var st := (t.card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	st.bg_color = Color("#140C26")
	st.set_border_width_all(2)
	st.border_width_top = 4
	t.card.add_theme_stylebox_override("panel", st)
	t.card.modulate.a = 0.0
	t.add_child(t.card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	t.card.add_child(h)
	var pic := UI.icon_rect(icon, 64)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	h.add_child(v)
	v.add_child(UI.heading(title, 26, accent))
	v.add_child(UI.label(kind, 14, UI.INK_SOFT))
	var text := UI.wrap_label(body, 17)
	text.custom_minimum_size = Vector2(WIDTH - 106.0, 0)
	v.add_child(text)
	ignore_mouse(t.card)
	c.get_tree().root.add_child(t)
	t._place()


## Makes `n` and everything in it invisible to the mouse, so the card never
## sits under the pointer and steals the hover.
static func ignore_mouse(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children():
		ignore_mouse(k)


## Beside the icon (right, else left), or above/below when neither side fits.
func _place() -> void:
	# Wrapped text only knows its height after a layout pass.
	await get_tree().process_frame
	if not is_instance_valid(owner_ctl) or not is_inside_tree():
		return
	card.size = Vector2.ZERO
	var vs := get_viewport().get_visible_rect().size
	var r := owner_ctl.get_global_rect()
	var s := card.get_combined_minimum_size()
	var p := Vector2(r.end.x + GAP, r.position.y)
	if owner_ctl is Button or p.x + s.x > vs.x - 8.0:
		p.x = r.position.x - GAP - s.x
		if owner_ctl is Button or p.x < 8.0:
			p = Vector2(r.position.x, r.position.y - GAP - s.y)
			if p.y < 8.0:
				p.y = r.end.y + GAP
	card.position = p.clamp(Vector2(8, 8), (vs - s - Vector2(8, 8)).max(Vector2(8, 8)))
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.1)


func _process(_d: float) -> void:
	# A screen hidden or scrolled away under a still mouse sends no exit.
	if not is_instance_valid(owner_ctl) or not owner_ctl.is_visible_in_tree():
		queue_free()
