# Camp (from Codex's js/camp.js and data/camp.json, now data/camp.csv and
# data/camp_settings.csv). Camp builds up credits and gear by the hour, for up
# to cap_hours between collections. The hourly rate depends on how many Normal
# stages you've cleared (the last row covers anything higher). Partial hours
# count; each reward rounds down. Times are Unix seconds.
extends RefCounted

const BattleRules := preload("res://scripts/battle_rules.gd")

static var rates: Array = []   # index = stages cleared -> {credits, gear}
static var cap_hours := 12


static func load_tables(rates_path := "res://data/camp.csv", settings_path := "res://data/camp_settings.csv") -> void:
	rates.clear()
	for row in BattleRules.load_csv(rates_path):
		rates.append({"credits": int(row.credits_per_hour), "gear": int(row.gear_per_hour)})
	for row in BattleRules.load_csv(settings_path):
		if row.setting == "cap_hours":
			cap_hours = int(row.value)


static func rate_for(cleared: int) -> Dictionary:
	return rates[clampi(cleared, 0, rates.size() - 1)]


static func _valid(t) -> bool:
	return (t is int or t is float) and t >= 0


# {"last": clock to keep, "pending": {credits, gear}}. A first visit, a bad saved
# time or a clock that went backwards restarts the clock at now with nothing pending.
static func pending(last, now, cleared: int) -> Dictionary:
	var none := {"credits": 0, "gear": 0}
	if not _valid(now):
		return {"last": last, "pending": none}
	if not _valid(last) or now < last:
		return {"last": now, "pending": none}
	var rate := rate_for(cleared)
	var elapsed: float = min(now - last, cap_hours * 3600)
	return {"last": last, "pending": {
		"credits": int(floor(elapsed * rate.credits / 3600.0)),
		"gear": int(floor(elapsed * rate.gear / 3600.0))}}


# Pays what's pending and restarts the clock (fractions and time past the cap are lost).
static func collect(last, now, cleared: int) -> Dictionary:
	var p := pending(last, now, cleared)
	return {"last": now if _valid(now) else last, "paid": p.pending}
