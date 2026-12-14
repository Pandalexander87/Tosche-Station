# Camp screen: shows what's built up and collects it as hero XP.
extends Control

const Camp := preload("res://scripts/camp.gd")
const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "Camp")
	if Game.notice != "":
		UI.text(list, Game.notice, 16, Color("f2c94c"), 800)
		Game.notice = ""
	var p: Dictionary = Game.camp_preview()
	var rate := Camp.rate_for(Game.cleared)
	UI.text(list, "Camp gathers %d credits and %d gear an hour (more as you clear stages), for up to %d hours." % [
		rate.credits, rate.gear, Camp.cap_hours], 15, Color("9aa4b8"), 800)
	var rewards := {}
	for k in p:
		if p[k] > 0:
			rewards[k] = p[k]
	UI.text(list, "Ready: %d credits, %d gear (+%d XP for each hero)" % [p.credits, p.gear, Game.rewards_xp(rewards)], 20)
	var b := Button.new()
	b.text = "Collect"
	b.disabled = rewards.is_empty()
	b.pressed.connect(func():
		Game.notice = "\n".join(Game.collect_camp())
		get_tree().reload_current_scene())
	list.add_child(b)
	UI.back_button(list)
