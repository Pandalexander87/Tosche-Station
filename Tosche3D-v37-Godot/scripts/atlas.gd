# World atlas (from Codex's js/atlas.js and data/atlas.json, now
# data/atlas_regions.csv + data/atlas_lore.csv). Regions and lore are revealed
# by how many Normal campaign stages you've cleared. It never changes the save.
extends RefCounted

const BattleRules := preload("res://scripts/battle_rules.gd")


static func load_data(regions_path := "res://data/atlas_regions.csv", lore_path := "res://data/atlas_lore.csv") -> Array:
	var regions: Array = []
	for row in BattleRules.load_csv(regions_path):
		regions.append({"id": row.id, "name": row.name, "colour": row.colour,
			"reveal_at": int(row.reveal_at), "description": row.description, "lore": []})
	for row in BattleRules.load_csv(lore_path):
		for r in regions:
			if r.id == row.region:
				r.lore.append({"id": row.id, "reveal_at": int(row.reveal_at), "text": row.text})
	return regions


# The regions you've revealed, each with only its revealed lore.
static func state(cleared: int, regions: Array) -> Array:
	var out: Array = []
	for r in regions:
		if r.reveal_at <= max(cleared, 0):
			var copy: Dictionary = r.duplicate(true)
			copy.lore = r.lore.filter(func(l): return l.reveal_at <= cleared)
			out.append(copy)
	return out


# Everything revealed between two clear counts, in order; regions before lore on ties.
static func newly_revealed(before: int, after: int, regions: Array) -> Array:
	var entries: Array = []
	var shown := state(after, regions)
	for r in shown:
		entries.append({"type": "region", "id": r.id, "name": r.name, "reveal_at": r.reveal_at})
	for r in shown:
		for l in r.lore:
			entries.append({"type": "lore", "id": l.id, "region": r.id, "region_name": r.name,
				"text": l.text, "reveal_at": l.reveal_at})
	entries = entries.filter(func(e): return e.reveal_at > max(before, 0))
	# A stable sort by reveal_at keeps regions ahead of lore on the same clear.
	var sorted: Array = []
	for n in range(max(before, 0) + 1, after + 1):
		sorted.append_array(entries.filter(func(e): return e.reveal_at == n))
	return sorted


static func toast(entry: Dictionary) -> String:
	if entry.type == "region":
		return "New region on the atlas: %s" % entry.name
	return "Atlas lore (%s): %s" % [entry.region_name, entry.text]
