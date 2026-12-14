# Offline guild (from Codex's js/guild.js and data/guild.json, now
# data/guild_members.csv and data/guild_levels.csv). Twelve members contribute
# once per local calendar day; after a gap only the latest 7 days count, so
# visiting daily or catching up gives the same result. The guild's level comes
# from the combined total and sets the weekly reward (sent to the Inbox, paid as
# hero XP). Codex also let you donate credits; there are no credits here, so
# that part is left out. Keep the member order stable: totals are by position.
extends RefCounted

const BattleRules := preload("res://scripts/battle_rules.gd")

static var members: Array = []   # [{name, title, min, max}]
static var levels: Array = []    # [{level, threshold, rewards}]


static func load_tables(members_path := "res://data/guild_members.csv", levels_path := "res://data/guild_levels.csv") -> void:
	members.clear()
	for row in BattleRules.load_csv(members_path):
		members.append({"name": row.name, "title": row.title, "min": int(row.min), "max": int(row.max)})
	levels.clear()
	for row in BattleRules.load_csv(levels_path):
		levels.append({"level": int(row.level), "threshold": int(row.threshold),
			"rewards": load("res://scripts/game.gd").parse_rewards(row.weekly_rewards)})


# Local date "YYYY-MM-DD" -> whole days since 1 Jan 1970, or -1 if invalid.
static func day_number(local_date: String) -> int:
	if local_date.length() != 10:
		return -1
	return int(Time.get_unix_time_from_datetime_string(local_date)) / 86400


# Brings the guild up to today. Returns the new guild record, or {} if the date
# is invalid or earlier than the last visit (the caller then keeps the old one).
static func update(guild: Dictionary, local_date: String) -> Dictionary:
	var day := day_number(local_date)
	if day < 0:
		return {}
	var last: int = int(guild.get("day", day - 1))
	if last > day:
		return {}
	if last == day:
		return guild
	var first_day: int = max(last + 1, day - 6)
	var total: int = int(guild.get("total", 0))
	var old_totals: Array = guild.get("member_totals", [])
	var totals: Array = []
	for i in members.size():
		var m: Dictionary = members[i]
		var added := 0
		for d in range(first_day, day + 1):
			added += m.min + (17 * d + 31 * (i + 1)) % (m.max - m.min + 1)
		total += added
		totals.append((int(old_totals[i]) if i < old_totals.size() else 0) + added)
	var out := guild.duplicate()
	out.day = day
	out.total = total
	out.member_totals = totals
	return out


static func level(guild: Dictionary) -> int:
	return levels.filter(func(l): return int(guild.get("total", 0)) >= l.threshold).size()


# Weeks start on Monday (day 0 was a Thursday).
static func week(day: int) -> int:
	return (day + 3) / 7


# {"guild": ..., "rewards": ...} for this week's reward, or {} if already taken.
static func weekly_reward(guild: Dictionary) -> Dictionary:
	if not guild.has("day") or int(guild.get("claimed_week", -1)) >= week(guild.day):
		return {}
	var out := guild.duplicate()
	out.claimed_week = week(guild.day)
	return {"guild": out, "rewards": levels[level(guild) - 1].rewards.duplicate()}
