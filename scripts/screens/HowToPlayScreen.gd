## HowToPlayScreen.gd: the rules on one page.
class_name HowToPlayScreen
extends Control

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
		["Story", "Celeste, number one on the Afterglow's board, walked into you, spilled your beer and made fun of your towel. You're number eleven on a list of ten. Beat your way up: three matches against each girl to win her over. Every win changes what she thinks of you and unlocks a scene, and winning her over completely teaches you her signature shot."],
		["Level up", "Every match pays XP and tips, win or lose. Later story matches need a level: pickup games and cups get you there. Spend tips in the Pro Shop on gear (for good) and power-ups (one match each)."],
		["Move", "Your paddle follows the mouse. On a phone, touch anywhere and a joystick appears under your thumb, or switch Touch control to Slide finger (Settings or the pause menu) and the paddle copies your finger. Keys / left stick work too. You can't cross the centre line."],
		["Score", "First to the match target wins. Shots are pure physics: where and how hard you hit is where the puck goes. Nothing is rolled."],
		["Heat", "Hits, saves and goals fill your Heat meter. Your starter power, STICKY, costs a third of it: press Space (or click, or tap the button) and your paddle turns sticky; touch the puck and it sticks; press Space again to launch it. Smash (level 2) and the others need a full meter."],
		["Powers", "Unlock SMASH at level 2, MAGNET at level 3 and SLOW-MO at level 5, then pick one on the roster. Space with full Heat fires it. Magnet pulls the puck to your paddle and holds it (Space again flings it at her goal); Slow-mo makes the puck and her paddle crawl while you keep full speed. Only you get these."],
		["Strip", "She has Composure pips. Each goal you score knocks one off; a smash that scores knocks off a whole layer. Each layer she loses lowers one of her stats (shown on her card), so she gets weaker as she strips."],
		["Her shot", "When her meter fills she arms her signature shot and the game tells you. Each heroine always uses the same one, so you can learn to stop it. Block it and you gain Heat; let it in and your Heat drains."],
		["Difficulty", "Story, Normal or Hard in Settings, any time. Story slows her down and fills your Heat faster. The gallery can be unlocked outright in Settings."],
	]
	for r in rows:
		var p := UI.panel(UI.PANEL, 12)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		p.add_child(h)
		var t := UI.label(r[0], 20, UI.CYAN)
		t.custom_minimum_size = Vector2(130, 0)
		h.add_child(t)
		var d := UI.wrap_label(r[1], 16)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(d)
		v.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var b := UI.button("Back", main.show_menu)
	row.add_child(b)
	row.add_child(UI.button("Show the tutorial", func(): add_child(TutorialPanel.new()), 22, UI.GOLD))
	b.call_deferred("grab_focus")


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		main.show_menu()
