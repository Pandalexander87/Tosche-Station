# Battle log (from Codex's js/battle-log.js): turns battle events into plain text.
# Events are Dictionaries: {type: "hit"|"heal"|"ko"|"buff"|"turn"|"victory"|"defeat",
# by, target, amount, crit, buff, turn}. Nothing here changes the battle.
extends RefCounted


static func _name(id, names: Dictionary) -> String:
	if id != null and names.has(id) and str(names[id]) != "":
		return str(names[id])
	return "Someone" if id == null else str(id)


static func format_event(event: Dictionary, names := {}) -> String:
	var by = event.get("by")
	var target = event.get("target")
	match event.get("type", ""):
		"hit":
			return "%s hits %s for %s damage%s." % [_name(by, names), _name(target, names),
				str(event.get("amount")), " (critical)" if event.get("crit", false) else ""]
		"heal":
			if by == null:
				return "%s recovers %s HP." % [_name(target, names), str(event.get("amount"))]
			return "%s heals %s for %s HP." % [_name(by, names), _name(target, names), str(event.get("amount"))]
		"ko":
			if by == null:
				return "%s is knocked out." % _name(target, names)
			return "%s knocks out %s." % [_name(by, names), _name(target, names)]
		"buff":
			var label = event.get("buff")
			return "%s gains %s." % [_name(target, names), label if label else "a buff"]
		"turn":
			if by != null:
				return "%s's turn." % _name(by, names)
			return "Next turn." if event.get("turn") == null else "Turn %s." % str(event.get("turn"))
		"victory":
			return "Victory!"
		"defeat":
			return "Defeat."
	return "The battle continues."


static func format_log(events: Array, names := {}) -> Array:
	return events.map(func(e): return format_event(e, names))


# Damage dealt and taken per unit id, from hit events only.
static func summarise(events: Array) -> Dictionary:
	var totals := {}
	for e in events:
		if e.get("type") != "hit":
			continue
		var by = e.get("by")
		var target = e.get("target")
		var amount = e.get("amount")
		if by == null or target == null or not (amount is int or amount is float) or amount < 0:
			continue
		for id in [by, target]:
			if not totals.has(id):
				totals[id] = {"dealt": 0, "taken": 0}
		totals[by].dealt += amount
		totals[target].taken += amount
	return totals
