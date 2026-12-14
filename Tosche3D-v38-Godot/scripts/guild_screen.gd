# Guild screen: level, total, this week's reward and each member's contributions.
extends Control

const Guild := preload("res://scripts/guild.gd")
const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "Guild")
	var news := Game.visit_guild()
	if news != "":
		UI.text(list, news, 16, Color("f2c94c"), 800)
	var g: Dictionary = Game.guild
	var lv := Guild.level(g)
	var next_text := "max level"
	if lv < Guild.levels.size():
		next_text = "%d to level %d" % [Guild.levels[lv].threshold - int(g.get("total", 0)), lv + 1]
	UI.text(list, "Level %d   |   total %d   |   %s" % [lv, g.get("total", 0), next_text], 20)
	UI.text(list, "Weekly reward at this level: %s (+%d XP for each hero), sent to your Inbox each Monday week." % [
		Game.describe_rewards(Guild.levels[lv - 1].rewards), Game.rewards_xp(Guild.levels[lv - 1].rewards)],
		15, Color("9aa4b8"), 800)
	var totals: Array = g.get("member_totals", [])
	for i in Guild.members.size():
		var m: Dictionary = Guild.members[i]
		UI.text(list, "%s, %s: %d" % [m.name, m.title, totals[i] if i < totals.size() else 0], 15, Color("dfe5f0"))
	UI.back_button(list)
