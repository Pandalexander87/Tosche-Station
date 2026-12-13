# Autoload "Game": the stage list, which stages you've cleared, and hero XP.
# Progress is saved to user://progress.cfg (Godot keeps this per project, so it
# never touches v22's or any older save).
extends Node

const BattleRules := preload("res://scripts/battle_rules.gd")

var save_path := "user://progress.cfg"
var stages: Array = []   # [{id, name, enemies: [unit ids]}]
var cleared := 0         # how many stages, from the first, you've beaten
var selected := 0        # index of the stage being played
var levels: Array = []   # [{level, total_xp, stat_bonus}] from data/levels.csv
var hero_xp := {}        # hero id -> total XP earned


func _ready() -> void:
	load_stages()
	load_levels()
	load_progress()


func load_stages(path := "res://data/stages.csv") -> void:
	stages.clear()
	for row in BattleRules.load_csv(path):
		stages.append({"id": row.id, "name": row.name, "xp": int(row.xp),
			"enemies": Array(row.enemies.split(" ", false))})


func load_levels(path := "res://data/levels.csv") -> void:
	levels.clear()
	for row in BattleRules.load_csv(path):
		levels.append({"level": int(row.level), "total_xp": int(row.total_xp), "stat_bonus": int(row.stat_bonus)})


func hero_ids() -> Array:
	var ids: Array = []
	for row in BattleRules.load_csv("res://data/units.csv"):
		if row.team == "ally":
			ids.append(row.id)
	return ids


# The highest row of levels.csv whose total_xp the hero has reached.
func level_row(hero_id: String) -> Dictionary:
	var xp: int = hero_xp.get(hero_id, 0)
	var best: Dictionary = levels[0]
	for row in levels:
		if xp >= row.total_xp:
			best = row
	return best


func level_of(hero_id: String) -> int:
	return level_row(hero_id).level


# XP still needed for the next level, or -1 at max level.
func xp_to_next(hero_id: String) -> int:
	var xp: int = hero_xp.get(hero_id, 0)
	for row in levels:
		if row.total_xp > xp:
			return row.total_xp - xp
	return -1


func hero_bonuses() -> Dictionary:
	var out := {}
	for id in hero_ids():
		out[id] = level_row(id).stat_bonus
	return out


# Gives every hero the XP (capped at max level) and returns the ids of heroes who levelled up.
func award_xp(amount: int) -> Array:
	var levelled: Array = []
	var cap: int = levels[-1].total_xp
	for id in hero_ids():
		var before := level_of(id)
		hero_xp[id] = min(int(hero_xp.get(id, 0)) + amount, cap)
		if level_of(id) > before:
			levelled.append(id)
	save_progress()
	return levelled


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
	hero_xp = {}
	for id in hero_ids():
		hero_xp[id] = maxi(0, int(cfg.get_value("hero_xp", id, 0)))


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "cleared", cleared)
	for id in hero_xp:
		cfg.set_value("hero_xp", id, hero_xp[id])
	cfg.save(save_path)
