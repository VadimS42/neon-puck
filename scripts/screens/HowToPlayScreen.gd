## HowToPlayScreen.gd: the rules on one page.
class_name HowToPlayScreen
extends Control

const HEAD_ICONS := {
	"Story": "talk", "Level up": "star", "Move": "touch", "Score": "trophy", "Heat": "heat", "Powers": "powers/smash",
	"Strip": "heart_full", "Her shot": "powers/hex", "Difficulty": "gear",
}

var main


func _init(m) -> void:
	main = m


func _ready() -> void:
	add_child(UI.background())
	var m := MarginContainer.new()
	UI.fill(m)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 28 if k in ["top", "bottom"] else 50)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	v.add_child(UI.label("How to play", 34, UI.PINK))
	var rows := [
		["Story", "Celeste, number one on the board, spilled your beer and insulted your shirt. Beat your way up to her, three matches per girl. Every win unlocks a scene, and the third teaches you her signature shot."],
		["Level up", "Every match pays XP and tips, win or lose. Later story matches need a level: pickup games and cups get you there. Spend tips in the Pro Shop on gear (for good) and power-ups (one match each)."],
		["Move", "Your paddle follows the mouse. " + ("" if GameState.is_desktop() else "On a phone, touch anywhere and a joystick appears under your thumb, or switch Touch control to Slide finger (Settings or the pause menu) and the paddle copies your finger. ") + "Keys / left stick work too."],
		["Score", "First to 3 goals wins. Shots are pure physics: where and how hard you hit is where the puck goes. Nothing is rolled."],
		["Heat", "Hits, saves and goals fill your Heat meter. Your starter power, STICKY, costs a third of it: press Space (or click, or tap the button), touch the puck and it sticks; press Space again to launch it. Smash (level 2) and the others need a full meter."],
		["Powers", "Pick one on the roster. SMASH (level 2) is your fastest shot and sends her paddle flying if she gets in the way. MAGNET (level 3) pulls in the puck and holds it until you press Space again. SLOW-MO (level 5) slows the puck and her paddle. Beat all three of a girl's matches to get her power."],
		["Strip", "Each goal takes one of her hearts, a power goal takes the whole layer. Her first two layers have 1 heart each, the last has 2. Every layer she loses makes her weaker (see her card in the pause menu)."],
		["Her shot", "When her meter fills she arms her signature shot and the game tells you. Each heroine always uses the same one, so you can learn to stop it. Block it and you gain Heat; let it in and your Heat drains."],
		["Difficulty", "Story, Normal or Hard in Settings, any time. Story slows her down and fills your Heat faster. The gallery can be unlocked outright in Settings."],
	]
	for r in rows:
		var p := UI.panel(UI.PANEL, 12)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		p.add_child(h)
		h.add_child(UI.icon_rect(HEAD_ICONS[r[0]], 34))
		var t := UI.label(r[0], 20, UI.CYAN)
		t.custom_minimum_size = Vector2(100, 0)
		h.add_child(t)
		var d := UI.wrap_label(r[1], 16)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(d)
		v.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var b := UI.button("Back", main.show_menu, 22, UI.PINK, "back")
	row.add_child(b)
	row.add_child(UI.button("Show the tutorial", func(): add_child(TutorialPanel.new()), 22, UI.GOLD, "question"))
	b.call_deferred("grab_focus")


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		main.show_menu()
