# Season screen: season XP, the 30 tiers and their Claim buttons.
extends Control

const Season := preload("res://scripts/season.gd")
const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "Season Track")
	if Game.notice != "":
		UI.text(list, Game.notice, 16, Color("f2c94c"), 800)
		Game.notice = ""
	var now := Season.season_for(Season.today())
	if now.is_empty():
		UI.text(list, "The first season starts on %s." % Season.start_date, 16)
		UI.back_button(list)
		return
	Game.refresh_season()
	var p: Dictionary = Game.season
	UI.text(list, "Season %d, day %d of %d   |   %d season XP   |   tier %d of %d" % [now.season, now.day,
		Season.season_days, p.get("xp", 0), Season.tier_reached(p), Season.tiers.size()], 18)
	UI.text(list, "Win campaign stages to earn season XP. Battles are never limited.", 14, Color("9aa4b8"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	list.add_child(grid)
	for t in Season.tiers:
		var b := Button.new()
		b.custom_minimum_size = Vector2(290, 0)
		var label := "Tier %d (%d XP): %s" % [t.tier, t.xp, Game.describe_rewards(t.rewards)]
		if t.tier in p.get("claimed", []):
			b.text = label + " ✓"
			b.disabled = true
		elif t.tier > Season.tier_reached(p):
			b.text = label
			b.disabled = true
		else:
			b.text = "Claim " + label
			b.pressed.connect(func():
				Game.notice = "\n".join(Game.claim_season_tier(t.tier))
				get_tree().reload_current_scene())
		grid.add_child(b)
	UI.back_button(list)
