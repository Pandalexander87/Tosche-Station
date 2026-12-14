# Battle rules. No nodes, no drawing, so the test can run it on its own.
# Stats come from data/units.csv and data/abilities.csv.
extends RefCounted

const TURN_METER_FULL := 1000.0

var units: Array = []       # one Dictionary per unit, in table order
var abilities := {}         # ability id -> Dictionary
var events: Array = []      # battle log events (see battle_log.gd)


static func load_csv(path: String) -> Array:
	var rows: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot open " + path)
		return rows
	var header := file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() < header.size() or line[0].strip_edges() == "":
			continue
		var row := {}
		for i in header.size():
			row[header[i].strip_edges()] = line[i].strip_edges()
		rows.append(row)
	return rows


# Heroes are every "ally" row in units.csv. Enemies come from the stage's list of
# unit ids; the same id can appear twice, so each copy gets its own id (drone_1, drone_2...).
# hero_bonus: hero id -> percent added to health, protection and attack (from levels).
# enemy_scale: multipliers for enemy hp, attack, speed and protection (from the difficulty mode).
# only_heroes: hero ids to field; empty means every hero (hero trials field one).
func setup(enemy_ids: Array, hero_bonus := {}, enemy_scale := {}, only_heroes := [], units_path := "res://data/units.csv", abilities_path := "res://data/abilities.csv") -> void:
	abilities.clear()
	for row in load_csv(abilities_path):
		abilities[row.id] = {
			"id": row.id, "name": row.name,
			"power": float(row.power), "cooldown": int(row.cooldown),
		}
	var rows := {}
	for row in load_csv(units_path):
		rows[row.id] = row
	units.clear()
	events.clear()
	for row in rows.values():
		if row.team == "ally" and (only_heroes.is_empty() or row.id in only_heroes):
			var hero := _make_unit(row, row.id)
			var scale := 1.0 + float(hero_bonus.get(row.id, 0)) / 100.0
			for stat in ["max_hp", "max_protection", "attack"]:
				hero[stat] = int(round(hero[stat] * scale))
			hero.hp = hero.max_hp
			hero.protection = hero.max_protection
			units.append(hero)
	for i in enemy_ids.size():
		var id: String = enemy_ids[i]
		if not rows.has(id):
			push_error("Stage lists unknown enemy '%s'" % id)
			continue
		var enemy := _make_unit(rows[id], "%s_%d" % [id, i + 1])
		for stat in enemy_scale:
			var key: String = {"hp": "max_hp", "protection": "max_protection"}.get(stat, stat)
			enemy[key] = int(round(enemy[key] * float(enemy_scale[stat])))
		enemy.hp = enemy.max_hp
		enemy.protection = enemy.max_protection
		units.append(enemy)


func _make_unit(row: Dictionary, unit_id: String) -> Dictionary:
	return {
		"id": unit_id, "name": row.name, "team": row.team,
		"max_hp": int(row.max_hp), "hp": int(row.max_hp),
		"max_protection": int(row.protection), "protection": int(row.protection),
		"attack": int(row.attack), "speed": int(row.speed),
		"special": row.special, "color": row.color,
		"turn_meter": 0.0, "cooldown": 0,
	}


func alive(team: String) -> Array:
	return units.filter(func(u): return u.team == team and u.hp > 0)


func result() -> String:
	if alive("enemy").is_empty():
		return "won"
	if alive("ally").is_empty():
		return "lost"
	return ""


func names() -> Dictionary:
	var out := {}
	for u in units:
		out[u.id] = u.name
	return out


# Fill every living unit's turn meter by its speed until someone reaches full.
# That unit's meter is emptied and its special's cooldown ticks down by one.
func next_actor() -> Dictionary:
	var living := units.filter(func(u): return u.hp > 0)
	if living.is_empty():
		return {}
	var wait := INF
	for u in living:
		wait = min(wait, max(0.0, (TURN_METER_FULL - u.turn_meter) / u.speed))
	for u in living:
		u.turn_meter += wait * u.speed
	var actor: Dictionary = living[0]
	for u in living:
		if u.turn_meter > actor.turn_meter:
			actor = u
	actor.turn_meter = max(0.0, actor.turn_meter - TURN_METER_FULL)
	actor.cooldown = max(0, actor.cooldown - 1)
	events.append({"type": "turn", "by": actor.id})
	return actor


func can_use(user: Dictionary, ability_id: String) -> bool:
	if ability_id == "basic":
		return true
	return ability_id == user.special and user.cooldown == 0


# Hits the target. Protection soaks damage before health, as in the v21 rules.
func use_ability(user: Dictionary, ability_id: String, target: Dictionary) -> Dictionary:
	var ability: Dictionary = abilities[ability_id]
	var damage := int(round(user.attack * ability.power))
	var absorbed: int = min(target.protection, damage)
	target.protection -= absorbed
	target.hp = max(0, target.hp - (damage - absorbed))
	if ability_id != "basic":
		user.cooldown = ability.cooldown
	events.append({"type": "hit", "by": user.id, "target": target.id, "amount": damage})
	if target.hp == 0:
		events.append({"type": "ko", "by": user.id, "target": target.id})
	return {"ability": ability.name, "damage": damage, "absorbed": absorbed, "defeated": target.hp == 0}


# Enemies use their special when it's ready, and always hit the weakest ally.
func enemy_choice(user: Dictionary) -> Dictionary:
	var targets := alive("ally")
	var target: Dictionary = targets[0]
	for t in targets:
		if t.hp < target.hp:
			target = t
	var ability_id: String = user.special if can_use(user, user.special) else "basic"
	return {"ability": ability_id, "target": target}
