# History screen: a bar chart of one total per day, plus the table.
extends Control

const History := preload("res://scripts/history.gd")
const UI := preload("res://scripts/ui.gd")
const LABELS := {"cleared": "Stages cleared", "wins": "Wins", "heroes": "Heroes",
	"total_levels": "Total hero levels", "total_xp": "Total hero XP"}

static var field := "wins"


func _ready() -> void:
	var list := UI.page(self, "Progress History")
	var rows: Array = Game.history
	if rows.is_empty():
		UI.text(list, "No history yet. Each day you play adds a row.", 16, Color("9aa4b8"))
		UI.back_button(list)
		return
	var picker := HBoxContainer.new()
	list.add_child(picker)
	for f in History.FIELDS:
		var b := Button.new()
		b.text = LABELS[f]
		b.toggle_mode = true
		b.button_pressed = f == field
		b.pressed.connect(func():
			field = f
			get_tree().reload_current_scene())
		picker.add_child(b)

	var points := History.series(rows, field)
	var top := 1
	for p in points:
		top = max(top, p.value)
	var chart := HBoxContainer.new()
	chart.custom_minimum_size = Vector2(0, 200)
	chart.alignment = BoxContainer.ALIGNMENT_CENTER
	chart.add_theme_constant_override("separation", 4)
	list.add_child(chart)
	for p in points.slice(-30):   # the last 30 days fit on screen
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.custom_minimum_size = Vector2(22, 200)
		var bar := ColorRect.new()
		bar.color = Color("4a90d9")
		bar.custom_minimum_size = Vector2(18, max(2.0, 170.0 * p.value / top))
		bar.tooltip_text = "%s: %d" % [p.day, p.value]
		col.add_child(bar)
		chart.add_child(col)

	var newest: Dictionary = rows[-1]
	UI.text(list, "%s, latest (%s): %d" % [LABELS[field], newest.day, newest[field]], 16)
	for r in rows.slice(-7):
		UI.text(list, "%s   cleared %d   wins %d   heroes %d   levels %d   XP %d" % [
			r.day, r.cleared, r.wins, r.heroes, r.total_levels, r.total_xp], 14, Color("c8d0e0"))
	UI.back_button(list)
