# Reward inbox (from Codex's js/reward-inbox.js). Features queue rewards here to
# be claimed later. Items: {id, from, title, rewards, sent_at} with times in Unix
# seconds; a claimed item becomes a receipt {id, sent_at, claimed: true} so the
# same id can't be delivered twice. Items expire after expiry_days; the newest
# max_items are kept (data/inbox_settings.csv). The inbox never pays anything
# itself: claim() returns what to pay, and the game pays it (as hero XP).
extends RefCounted

const BattleRules := preload("res://scripts/battle_rules.gd")
const REWARD_KEYS := ["credits", "gear", "shards", "simTickets"]

static var expiry_days := 30
static var max_items := 100


static func load_settings(path := "res://data/inbox_settings.csv") -> void:
	for row in BattleRules.load_csv(path):
		if row.setting == "expiry_days":
			expiry_days = int(row.value)
		elif row.setting == "max_items":
			max_items = int(row.value)


static func _text(v) -> bool:
	return v is String and v.strip_edges() != ""


static func _time(v) -> bool:
	return (v is int or v is float) and v >= 0 and v == floor(v)


static func valid(item) -> bool:
	if not item is Dictionary or not _text(item.get("id")) or not _time(item.get("sent_at")):
		return false
	if item.get("claimed") == true:
		return true
	var rewards = item.get("rewards")
	if not _text(item.get("from")) or not _text(item.get("title")) or not rewards is Dictionary or rewards.is_empty():
		return false
	for k in rewards:
		if not k in REWARD_KEYS or not (rewards[k] is int) or rewards[k] <= 0:
			return false
	return true


# Valid, unexpired, newest first, one per id, at most max_items.
static func _entries(inbox: Array, now) -> Array:
	var items := inbox.filter(valid)
	items.sort_custom(func(a, b): return a.sent_at > b.sent_at)
	if now == null:
		now = items[0].sent_at if not items.is_empty() else null
	if not _time(now):
		return []
	var seen := {}
	var out: Array = []
	for item in items:
		if now - item.sent_at >= expiry_days * 86400 or seen.has(item.id):
			continue
		seen[item.id] = true
		out.append(item)
	return out.slice(0, max_items)


# Returns the new inbox. Invalid messages and repeated ids are ignored.
static func send(inbox: Array, id: String, from: String, title: String, rewards: Dictionary, now: int) -> Array:
	var item := {"id": id, "from": from, "title": title, "rewards": rewards.duplicate(), "sent_at": now}
	if not valid(item) or inbox.any(func(e): return valid(e) and e.id == id):
		return inbox
	return _entries([item] + inbox, now)


# Unclaimed, unexpired items, newest first.
static func list(inbox: Array, now) -> Array:
	return _entries(inbox, now).filter(func(i): return i.get("claimed") != true)


# {"inbox": new inbox, "paid": combined rewards} or paid = {} if nothing matched.
static func claim(inbox: Array, id, now) -> Dictionary:
	var paid := {}
	var out: Array = []
	for item in _entries(inbox, now):
		if item.get("claimed") == true or (id != null and item.id != id):
			out.append(item)
			continue
		for k in item.rewards:
			paid[k] = paid.get(k, 0) + item.rewards[k]
		out.append({"id": item.id, "sent_at": item.sent_at, "claimed": true})
	if paid.is_empty():
		return {"inbox": inbox, "paid": {}}
	return {"inbox": out, "paid": paid}


static func claim_all(inbox: Array, now) -> Dictionary:
	return claim(inbox, null, now)
