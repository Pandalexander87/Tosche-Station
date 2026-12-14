# Free season track (from Codex's js/season-track.js and data/season-track.json,
# now data/season_track.csv and data/season_settings.csv). Seasons last
# season_days local calendar days from start_date. Winning campaign stages earns
# season XP (the same amount as the hero XP). Each of the 30 tiers can be
# claimed once per season, in any order. A new season starts XP and claims afresh.
extends RefCounted

const BattleRules := preload("res://scripts/battle_rules.gd")

static var tiers: Array = []   # [{tier, xp, rewards}]
static var start_date := "2026-12-13"
static var season_days := 28


static func load_tables(tiers_path := "res://data/season_track.csv", settings_path := "res://data/season_settings.csv") -> void:
	tiers.clear()
	for row in BattleRules.load_csv(tiers_path):
		tiers.append({"tier": int(row.tier), "xp": int(row.xp),
			"rewards": load("res://scripts/game.gd").parse_rewards(row.rewards)})
	for row in BattleRules.load_csv(settings_path):
		if row.setting == "start_date":
			start_date = row.value
		elif row.setting == "season_days":
			season_days = int(row.value)


# Local date "YYYY-MM-DD" -> {season, day} counting from 1, or {} before the start.
static func season_for(local_date: String) -> Dictionary:
	if local_date.length() != 10:
		return {}
	var days := int(round((Time.get_unix_time_from_datetime_string(local_date)
		- Time.get_unix_time_from_datetime_string(start_date)) / 86400.0))
	if days < 0:
		return {}
	return {"season": days / season_days + 1, "day": days % season_days + 1}


static func today() -> String:
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) + bias * 60)


# progress is {season, xp, claimed: [tiers]} or {}. Returns the new progress.
static func add_xp(progress: Dictionary, amount: int, local_date: String) -> Dictionary:
	var current := season_for(local_date)
	if current.is_empty() or amount < 0 or int(progress.get("season", 0)) > current.season:
		return progress
	var p := progress.duplicate(true)
	if int(p.get("season", 0)) != current.season:
		p = {"season": current.season, "xp": 0, "claimed": []}
	p.xp += amount
	return p


static func tier_reached(progress: Dictionary) -> int:
	return tiers.filter(func(t): return int(progress.get("xp", 0)) >= t.xp).size()


# {"progress": new progress, "rewards": {...}} or {} if the tier can't be claimed.
static func claim(progress: Dictionary, tier: int) -> Dictionary:
	if tier < 1 or tier > tier_reached(progress) or tier in progress.get("claimed", []):
		return {}
	var p := progress.duplicate(true)
	p.claimed.append(tier)
	return {"progress": p, "rewards": tiers[tier - 1].rewards.duplicate()}
