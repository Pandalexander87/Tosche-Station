# Save Doctor screen: lists anything odd in the save file. Read-only.
extends Control

const Doctor := preload("res://scripts/save_doctor.gd")
const UI := preload("res://scripts/ui.gd")
const COLOURS := {"error": Color("eb5757"), "warning": Color("f2c94c"), "info": Color("9aa4b8")}


func _ready() -> void:
	var list := UI.page(self, "Save Doctor")
	UI.text(list, "Checks your save file without changing it.\n" + ProjectSettings.globalize_path(Game.save_path),
		14, Color("9aa4b8"), 860)
	var findings := Doctor.check_file(Game.save_path, Game)
	var problems := findings.filter(func(f): return f.level != "info")
	UI.text(list, "No problems found." if problems.is_empty() else "%d problem(s) found." % problems.size(), 20)
	for f in findings:
		UI.text(list, "%s   %s: %s" % [f.level.to_upper(), f.path, f.message], 15, COLOURS[f.level], 860)
	UI.back_button(list)
