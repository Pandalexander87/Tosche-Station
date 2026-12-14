# Inbox screen: rewards waiting to be claimed, newest first.
extends Control

const Inbox := preload("res://scripts/inbox.gd")
const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "Inbox")
	if Game.notice != "":
		UI.text(list, Game.notice, 16, Color("f2c94c"), 800)
		Game.notice = ""
	var now := int(Time.get_unix_time_from_system())
	var items := Inbox.list(Game.inbox, now)
	if items.is_empty():
		UI.text(list, "Nothing to claim.", 16, Color("9aa4b8"))
	for item in items:
		var row := HBoxContainer.new()
		var days_left := Inbox.expiry_days - int((now - item.sent_at) / 86400)
		UI.text(row, "%s: %s  |  %s (+%d XP)  |  %d days left" % [item.from, item.title,
			Game.describe_rewards(item.rewards), Game.rewards_xp(item.rewards), days_left], 15, Color("dfe5f0"), 640)
		var b := Button.new()
		b.text = "Claim"
		b.pressed.connect(func(): _claim(item.id))
		row.add_child(b)
		list.add_child(row)
	if items.size() > 1:
		var all := Button.new()
		all.text = "Claim all"
		all.pressed.connect(func(): _claim(null))
		list.add_child(all)
	UI.back_button(list)


func _claim(id) -> void:
	Game.notice = "\n".join(Game.claim_inbox(id))
	get_tree().reload_current_scene()
