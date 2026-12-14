# Hero Trials screen: each hero's solo trial, 3 tiers opened by hero level.
# Fight an open tier with that hero alone; claim each tier's reward once.
extends Control

var message: Label


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1b2030")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	center.add_child(list)

	var title := Label.new()
	title.text = "Hero Trials"
	title.add_theme_font_size_override("font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)

	for hero in Game.hero_ids():
		var tiers := Game.trials.filter(func(t): return t.hero == hero)
		if tiers.is_empty():
			continue
		var head := Label.new()
		head.text = "%s (Lv %d): %s" % [Game.hero_name(hero), Game.level_of(hero), tiers[0].name]
		head.add_theme_font_size_override("font_size", 20)
		list.add_child(head)
		for t in tiers:
			list.add_child(_tier_row(t))

	message = Label.new()
	message.add_theme_color_override("font_color", Color("f2c94c"))
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.text = Game.notice   # e.g. what the last claim paid
	Game.notice = ""
	list.add_child(message)

	var back := Button.new()
	back.text = "Back to campaign"
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://stage_select.tscn"))
	list.add_child(back)


func _tier_row(t: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	var info := Label.new()
	var foes: Array = t.enemies.map(func(id): return Game.hero_name(id))
	info.text = "  Tier %d (Lv %d): %s  |  %s (+%d XP)" % [t.tier, t.level, ", ".join(foes),
		Game.describe_rewards(t.rewards), Game.rewards_xp(t.rewards)]
	info.custom_minimum_size = Vector2(680, 0)
	row.add_child(info)

	var status := Game.trial_status(t.hero, t.tier)
	var fight := Button.new()
	fight.custom_minimum_size = Vector2(110, 0)
	if not Game.trial_unlocked(t.hero, t.tier):
		fight.text = "Locked"
		fight.disabled = true
	else:
		fight.text = "Fight" if status == "" else "Fight again"
		fight.pressed.connect(_fight.bind(t.hero, t.tier))
	row.add_child(fight)

	var claim := Button.new()
	claim.custom_minimum_size = Vector2(110, 0)
	claim.text = "Claimed ✓" if status == "claimed" else "Claim"
	claim.disabled = status != "won"
	claim.pressed.connect(_claim.bind(t.hero, t.tier))
	row.add_child(claim)
	return row


func _fight(hero: String, tier: int) -> void:
	Game.battle = {"kind": "trial", "hero": hero, "tier": tier}
	get_tree().change_scene_to_file("res://battle.tscn")


func _claim(hero: String, tier: int) -> void:
	Game.notice = "\n".join(Game.claim_trial(hero, tier))
	get_tree().reload_current_scene()
