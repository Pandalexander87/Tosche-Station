# Autoload "Game": the stage list, difficulty modes, which stages you've cleared
# in each mode, and hero XP.
# Progress is saved to user://progress.cfg (Godot keeps this per project, so it
# never touches v22's or any older save).
extends Node

const BattleRules := preload("res://scripts/battle_rules.gd")
const T := preload("res://scripts/strings.gd")

var save_path := "user://progress.cfg"
var stages: Array = []   # [{id, name, enemies: [unit ids]}]
var cleared := 0         # how many stages, from the first, you've beaten
var selected := 0        # index of the stage being played
var levels: Array = []   # [{level, total_xp, stat_bonus}] from data/levels.csv
var hero_xp := {}        # hero id -> total XP earned
var modes: Array = []    # rows of data/difficulty.csv, in unlock order
var mode := "normal"     # the difficulty being played
var mode_cleared := {}   # mode id -> stages cleared in that mode (normal uses `cleared`)
var reward_values := {}  # reward id -> {name, xp_each} from data/reward_values.csv
var trials: Array = []   # rows of data/trials.csv
var trial_state := {}    # "hero:tier" -> "won" or "claimed"
# What the battle scene should fight: {"kind": "stage"} uses `selected`;
# {"kind": "trial", "hero": id, "tier": n} is a hero trial.
var battle := {"kind": "stage"}
var palettes: Array = []  # rows of data/palettes.csv
var palette_choice := {}  # hero id -> palette id
var wins := 0            # every battle won, campaign and trials
var history: Array = []  # progress history rows (see history.gd)
var inbox: Array = []    # reward inbox items (see inbox.gd)
var camp_last = null     # Unix time of the last camp collection
var season := {}         # season track progress {season, xp, claimed}
var guild := {}          # {day, total, member_totals, claimed_week}
var notice := ""         # a one-off message for the next screen to show


func _ready() -> void:
	load_all()


# Reads every table, then the save file.
func load_all() -> void:
	load_stages()
	load_levels()
	load_modes()
	load_rewards()
	load_trials()
	load_palettes()
	load("res://scripts/inbox.gd").load_settings()
	load("res://scripts/camp.gd").load_tables()
	load("res://scripts/season.gd").load_tables()
	load("res://scripts/guild.gd").load_tables()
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


func load_modes(path := "res://data/difficulty.csv") -> void:
	modes.clear()
	for row in BattleRules.load_csv(path):
		modes.append({
			"id": row.id, "name": row.name, "unlock_after": row.unlock_after,
			"enemy": {"hp": float(row.hp), "attack": float(row.attack),
				"speed": float(row.speed), "protection": float(row.protection)},
			"reward_multiplier": float(row.reward_multiplier),
		})


func mode_row(id := mode) -> Dictionary:
	for row in modes:
		if row.id == id:
			return row
	return modes[0]


func cleared_in(id: String) -> int:
	return cleared if id == "normal" else int(mode_cleared.get(id, 0))


# A mode opens once every stage is cleared in the mode it unlocks after.
func is_mode_unlocked(id: String) -> bool:
	var row := mode_row(id)
	if row.id != id:
		return false
	if row.unlock_after == "":
		return true
	return is_mode_unlocked(row.unlock_after) and cleared_in(row.unlock_after) >= stages.size()


func set_mode(id: String) -> void:
	if is_mode_unlocked(id):
		mode = id
		save_progress()


# XP for winning a stage in the current mode.
func stage_xp(index: int) -> int:
	return int(round(stages[index].xp * mode_row().reward_multiplier))


# ---------- rewards ----------
# Codex's rewards (credits, gear, shards, sim tickets) are paid as XP to every
# hero, at the rates in data/reward_values.csv. Alex chose this on 14 Dec 2026.

func load_rewards(path := "res://data/reward_values.csv") -> void:
	reward_values.clear()
	for row in BattleRules.load_csv(path):
		reward_values[row.reward] = {"name": row.name, "xp_each": int(row.xp_each)}


# "credits:30 gear:2" -> {"credits": 30, "gear": 2}
static func parse_rewards(text: String) -> Dictionary:
	var out := {}
	for part in text.split(" ", false):
		var bits := part.split(":")
		if bits.size() == 2:
			out[bits[0]] = int(bits[1])
	return out


func rewards_xp(rewards: Dictionary) -> int:
	var xp := 0
	for id in rewards:
		xp += int(rewards[id]) * int(reward_values.get(id, {"xp_each": 0}).xp_each)
	return xp


func describe_rewards(rewards: Dictionary) -> String:
	var parts: Array = []
	for id in rewards:
		parts.append("%d %s" % [rewards[id], reward_values.get(id, {"name": id}).name])
	return ", ".join(parts)


# Pays rewards as XP to every hero. Returns lines to show the player.
func pay(rewards: Dictionary) -> Array:
	var xp := rewards_xp(rewards)
	var lines: Array = [T.t("rewards.paid", {"rewards": describe_rewards(rewards), "xp": xp})]
	for id in award_xp(xp):
		lines.append(T.t("rewards.levelUp", {"name": hero_name(id), "level": level_of(id)}))
	return lines


# ---------- hero trials (from Codex's hero-trials.json) ----------
# Each hero has a solo trial with 3 tiers that open at hero levels 3, 8 and 15
# (Codex used ranks 3, 8 and 15). Retries are free. Each tier pays once.

func load_trials(path := "res://data/trials.csv") -> void:
	trials.clear()
	for row in BattleRules.load_csv(path):
		trials.append({"hero": row.hero, "name": row.name, "tier": int(row.tier), "level": int(row.level),
			"enemies": Array(row.enemies.split(" ", false)), "rewards": parse_rewards(row.rewards)})


func trial(hero: String, tier: int) -> Dictionary:
	for t in trials:
		if t.hero == hero and t.tier == tier:
			return t
	return {}


func trial_unlocked(hero: String, tier: int) -> bool:
	var t := trial(hero, tier)
	return not t.is_empty() and level_of(hero) >= t.level


func trial_status(hero: String, tier: int) -> String:
	return trial_state.get("%s:%d" % [hero, tier], "")


func record_trial_win(hero: String, tier: int) -> void:
	if trial_unlocked(hero, tier) and trial_status(hero, tier) == "":
		trial_state["%s:%d" % [hero, tier]] = "won"
		save_progress()


# Returns the reward lines, or [] if the tier isn't won or was already claimed.
func claim_trial(hero: String, tier: int) -> Array:
	if trial_status(hero, tier) != "won":
		return []
	trial_state["%s:%d" % [hero, tier]] = "claimed"
	return pay(trial(hero, tier).rewards)   # pay() saves


# ---------- colour palettes (from Codex's palettes.json) ----------
# Cosmetic only. Each hero has 3; the first is free, the others open at hero
# level 5 and 10 (Codex used ranks 5 and 10).

func load_palettes(path := "res://data/palettes.csv") -> void:
	palettes.clear()
	for row in BattleRules.load_csv(path):
		palettes.append({"hero": row.hero, "id": row.id, "name": row.name, "primary": row.primary,
			"accent": row.accent, "unlock_level": int(row.unlock_level)})


func palettes_for(hero: String) -> Array:
	var out: Array = []
	for p in palettes:
		if p.hero == hero:
			var copy: Dictionary = p.duplicate()
			copy.unlocked = p.unlock_level == 0 or level_of(hero) >= p.unlock_level
			out.append(copy)
	return out


func equip_palette(hero: String, palette_id: String) -> bool:
	for p in palettes_for(hero):
		if p.id == palette_id and p.unlocked:
			palette_choice[hero] = palette_id
			save_progress()
			return true
	return false


# The chosen palette if it's still open, else the free one, else {} (no palettes).
func current_palette(hero: String) -> Dictionary:
	var choices := palettes_for(hero)
	for p in choices:
		if p.id == palette_choice.get(hero, "") and p.unlocked:
			return p
	for p in choices:
		if p.unlock_level == 0:
			return p
	return {}


# ---------- progress history ----------

func totals() -> Dictionary:
	var levels_sum := 0
	var xp_sum := 0
	for id in hero_ids():
		levels_sum += level_of(id)
		xp_sum += int(hero_xp.get(id, 0))
	return {"cleared": cleared, "wins": wins, "heroes": hero_ids().size(),
		"total_levels": levels_sum, "total_xp": xp_sum}


# ---------- reward inbox ----------

func send_to_inbox(id: String, from: String, title: String, rewards: Dictionary) -> void:
	inbox = load("res://scripts/inbox.gd").send(inbox, id, from, title, rewards, int(Time.get_unix_time_from_system()))
	save_progress()


# Claims one item (or all, with id null) and pays it as XP. Returns message lines.
func claim_inbox(id) -> Array:
	var result: Dictionary = load("res://scripts/inbox.gd").claim(inbox, id, int(Time.get_unix_time_from_system()))
	if result.paid.is_empty():
		return []
	inbox = result.inbox
	return pay(result.paid)   # pay() saves


# ---------- camp ----------

# What's waiting at camp. Opening camp for the first time starts its clock.
func camp_preview(now := Time.get_unix_time_from_system()) -> Dictionary:
	var result: Dictionary = load("res://scripts/camp.gd").pending(camp_last, int(now), cleared)
	if result.last != camp_last:
		camp_last = result.last
		save_progress()
	return result.pending


func collect_camp(now := Time.get_unix_time_from_system()) -> Array:
	var result: Dictionary = load("res://scripts/camp.gd").collect(camp_last, int(now), cleared)
	camp_last = result.last
	var rewards := {}
	for k in result.paid:
		if result.paid[k] > 0:
			rewards[k] = result.paid[k]
	if rewards.is_empty():
		save_progress()
		return []
	return pay(rewards)   # pay() saves


# ---------- season track ----------

# Starts a new season's progress if the season has rolled over.
func refresh_season(date := "") -> void:
	var Season = load("res://scripts/season.gd")
	season = Season.add_xp(season, 0, date if date != "" else Season.today())


func add_season_xp(amount: int, date := "") -> void:
	var Season = load("res://scripts/season.gd")
	season = Season.add_xp(season, amount, date if date != "" else Season.today())


func claim_season_tier(tier: int, date := "") -> Array:
	refresh_season(date)
	var result: Dictionary = load("res://scripts/season.gd").claim(season, tier)
	if result.is_empty():
		return []
	season = result.progress
	return pay(result.rewards)   # pay() saves


# ---------- guild ----------

# Catches the guild up to today and sends this week's reward to the Inbox once.
# Returns a message if a reward was sent.
func visit_guild(date := "") -> String:
	var Guild = load("res://scripts/guild.gd")
	var today: String = date if date != "" else load("res://scripts/season.gd").today()
	var updated: Dictionary = Guild.update(guild, today)
	if updated.is_empty():
		return ""
	guild = updated
	var message := ""
	var weekly: Dictionary = Guild.weekly_reward(guild)
	if not weekly.is_empty():
		guild = weekly.guild
		inbox = load("res://scripts/inbox.gd").send(inbox, "guild-week-%d" % guild.claimed_week, "Guild",
			"Weekly reward (guild level %d)" % Guild.level(guild), weekly.rewards, int(Time.get_unix_time_from_system()))
		message = "This week's guild reward is in your Inbox."
	save_progress()
	return message


# ---------- the battle being fought ----------

func battle_title() -> String:
	if battle.kind == "trial":
		return T.t("title.trial", {"trial": trial(battle.hero, battle.tier).name, "tier": battle.tier})
	return T.t("title.stage", {"stage": stages[selected].name, "mode": mode_row().name})


func battle_enemies() -> Array:
	if battle.kind == "trial":
		return trial(battle.hero, battle.tier).enemies
	return stages[selected].enemies


func battle_heroes() -> Array:
	return [battle.hero] if battle.kind == "trial" else hero_ids()


func battle_enemy_scale() -> Dictionary:
	return {} if battle.kind == "trial" else mode_row().enemy


# Records a win and pays out. Returns lines for the victory panel.
func finish_battle_win() -> Array:
	wins += 1
	if battle.kind == "trial":
		record_trial_win(battle.hero, battle.tier)
		save_progress()
		return [T.t("trial.won")]
	var cleared_before := cleared
	record_win(selected)
	var xp := stage_xp(selected)
	add_season_xp(xp)
	var lines: Array = [T.t("rewards.xpEach", {"xp": xp})]
	var Atlas = load("res://scripts/atlas.gd")
	for entry in Atlas.newly_revealed(cleared_before, cleared, Atlas.load_data()):
		lines.append(Atlas.toast(entry))
	for id in award_xp(xp):
		lines.append(T.t("rewards.levelUp", {"name": hero_name(id), "level": level_of(id)}))
	return lines


func hero_name(id: String) -> String:
	for row in BattleRules.load_csv("res://data/units.csv"):
		if row.id == id:
			return row.name
	return id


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
	return index <= cleared_in(mode)


func record_win(index: int) -> void:
	if index + 1 > cleared_in(mode):
		var count: int = min(index + 1, stages.size())
		if mode == "normal":
			cleared = count
		else:
			mode_cleared[mode] = count
		save_progress()


func load_progress() -> void:
	var cfg := ConfigFile.new()
	cleared = 0
	if cfg.load(save_path) == OK:
		cleared = clampi(int(cfg.get_value("progress", "cleared", 0)), 0, stages.size())
	mode_cleared = {}
	for row in modes:
		if row.id != "normal":
			mode_cleared[row.id] = clampi(int(cfg.get_value("mode_cleared", row.id, 0)), 0, stages.size())
	hero_xp = {}
	for id in hero_ids():
		hero_xp[id] = maxi(0, int(cfg.get_value("hero_xp", id, 0)))
	wins = maxi(0, int(cfg.get_value("progress", "wins", 0)))
	camp_last = cfg.get_value("camp", "last_collect") if cfg.has_section_key("camp", "last_collect") else null
	var saved_season = cfg.get_value("season", "progress", {})
	season = saved_season if saved_season is Dictionary else {}
	var saved_guild = cfg.get_value("guild", "state", {})
	guild = saved_guild if saved_guild is Dictionary else {}
	var saved_inbox = cfg.get_value("inbox", "items", [])
	inbox = saved_inbox if saved_inbox is Array else []
	var saved_history = cfg.get_value("history", "rows", [])
	history = saved_history if saved_history is Array else []
	palette_choice = {}
	for id in hero_ids():
		var pick := str(cfg.get_value("palettes", id, ""))
		if pick != "":
			palette_choice[id] = pick
	trial_state = {}
	for t in trials:
		var key := "%s:%d" % [t.hero, t.tier]
		var value := str(cfg.get_value("trials", key.replace(":", "_"), ""))
		if value in ["won", "claimed"]:
			trial_state[key] = value
	var saved_mode := str(cfg.get_value("progress", "mode", "normal"))
	mode = saved_mode if is_mode_unlocked(saved_mode) else "normal"


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "cleared", cleared)
	cfg.set_value("progress", "mode", mode)
	cfg.set_value("progress", "wins", wins)
	cfg.set_value("inbox", "items", inbox)
	cfg.set_value("season", "progress", season)
	cfg.set_value("guild", "state", guild)
	if camp_last != null:
		cfg.set_value("camp", "last_collect", camp_last)
	# Every save also records today's totals in the progress history.
	history = load("res://scripts/history.gd").snapshot(history, totals(), Time.get_unix_time_from_system())
	cfg.set_value("history", "rows", history)
	for id in mode_cleared:
		cfg.set_value("mode_cleared", id, mode_cleared[id])
	for id in hero_xp:
		cfg.set_value("hero_xp", id, hero_xp[id])
	for id in palette_choice:
		cfg.set_value("palettes", id, palette_choice[id])
	for key in trial_state:
		cfg.set_value("trials", key.replace(":", "_"), trial_state[key])
	cfg.save(save_path)
