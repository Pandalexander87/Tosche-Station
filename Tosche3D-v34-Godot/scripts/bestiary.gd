# Enemy bestiary (from Codex's js/bestiary.js and data/enemies.json, now
# data/bestiary.csv). It only describes enemies: no effect on battles or saves.
extends RefCounted

const BattleRules := preload("res://scripts/battle_rules.gd")
const STATS := ["hp", "speed", "attack", "protection"]


static func load_list(path := "res://data/bestiary.csv") -> Array:
	var out: Array = []
	for row in BattleRules.load_csv(path):
		var entry: Dictionary = row.duplicate()
		for stat in STATS:
			entry[stat] = float(row.get(stat, "")) if str(row.get(stat, "")).is_valid_float() else NAN
		out.append(entry)
	return out


# Every problem at once, so the table can be fixed in one go. Empty means OK.
static func validate(list: Array) -> Array:
	if list.is_empty():
		return ["Expected at least one enemy."]
	var errors: Array = []
	var ids := {}
	var families := {}
	for i in list.size():
		var e: Dictionary = list[i]
		var label: String = e.get("id", "") if str(e.get("id", "")).strip_edges() != "" else "Enemy #%d" % (i + 1)
		for field in ["id", "name", "family", "role", "description", "passive"]:
			if str(e.get(field, "")).strip_edges() == "":
				errors.append("%s needs a non-empty %s." % [label, field])
		var id := str(e.get("id", ""))
		if ids.has(id):
			errors.append("Duplicate enemy id \"%s\"." % id)
		ids[id] = true
		var family := str(e.get("family", ""))
		if family != "":
			families[family] = families.get(family, 0) + 1
		for stat in STATS:
			var v = e.get(stat, NAN)
			if not (v is float or v is int) or is_nan(v) or v < 0.5 or v > 3:
				errors.append("%s needs a numeric %s multiplier between 0.5 and 3 inclusive." % [label, stat])
	for family in families:
		if families[family] < 3:
			errors.append("Family \"%s\" needs at least 3 enemies (found %d)." % [family, families[family]])
	return errors


static func by_id(list: Array, id: String) -> Dictionary:
	for e in list:
		if e.id == id:
			return e
	return {}


static func by_family(list: Array, family: String) -> Array:
	return list.filter(func(e): return e.family == family)


static func families(list: Array) -> Array:
	var out: Array = []
	for e in list:
		if not e.family in out:
			out.append(e.family)
	return out
