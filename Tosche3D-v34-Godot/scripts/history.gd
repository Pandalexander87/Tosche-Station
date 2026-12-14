# Progress history (from Codex's js/progress-history.js). One row per local
# calendar day with that day's latest totals; the newest 90 days are kept.
# Godot fields: stages cleared (Normal), wins, heroes, total of hero levels,
# total hero XP (Codex had credits; rewards here are XP).
extends RefCounted

const FIELDS := ["cleared", "wins", "heroes", "total_levels", "total_xp"]
const KEEP_DAYS := 90


# Local "YYYY-MM-DD" for a Unix time in seconds, or "" if invalid.
static func day_key(unix: float) -> String:
	if is_nan(unix) or unix < 0:
		return ""
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	return Time.get_date_string_from_unix_time(int(unix) + bias * 60)


# Returns the history with today's row added or replaced, oldest first.
static func snapshot(history: Array, totals: Dictionary, unix: float) -> Array:
	var day := day_key(unix)
	if day == "":
		return history
	var entry := {"day": day}
	for f in FIELDS:
		var v = totals.get(f, 0)
		entry[f] = int(v) if (v is int or v is float) and v >= 0 else 0
	var by_day := {}
	for row in history:
		if row is Dictionary and row.get("day") is String:
			by_day[row.day] = row
	by_day[day] = entry
	var days := by_day.keys()
	days.sort()
	return days.slice(-KEEP_DAYS).map(func(d): return by_day[d])


# [{day, value}] in date order for one field, or [] for an unknown field.
static func series(history: Array, field: String) -> Array:
	if not field in FIELDS:
		return []
	return history.filter(func(r): return r.has(field)).map(func(r): return {"day": r.day, "value": r[field]})
