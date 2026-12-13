# Autoload "Game": the stage list and which stages you've cleared.
# Progress is saved to user://progress.cfg (Godot keeps this per project, so it
# never touches v22's or any older save).
extends Node

const BattleRules := preload("res://scripts/battle_rules.gd")

var save_path := "user://progress.cfg"
var stages: Array = []   # [{id, name, enemies: [unit ids]}]
var cleared := 0         # how many stages, from the first, you've beaten
var selected := 0        # index of the stage being played


func _ready() -> void:
	load_stages()
	load_progress()


func load_stages(path := "res://data/stages.csv") -> void:
	stages.clear()
	for row in BattleRules.load_csv(path):
		stages.append({"id": row.id, "name": row.name, "enemies": Array(row.enemies.split(" ", false))})


func is_unlocked(index: int) -> bool:
	return index <= cleared


func record_win(index: int) -> void:
	if index + 1 > cleared:
		cleared = min(index + 1, stages.size())
		save_progress()


func load_progress() -> void:
	var cfg := ConfigFile.new()
	cleared = 0
	if cfg.load(save_path) == OK:
		cleared = clampi(int(cfg.get_value("progress", "cleared", 0)), 0, stages.size())


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "cleared", cleared)
	cfg.save(save_path)
