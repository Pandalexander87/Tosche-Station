# Run from the project folder:
#   godot --headless --script res://tests/test_battle.gd
# Prints PASS/FAIL for each check and exits with code 0 only if all pass.
extends SceneTree

const BattleRules := preload("res://scripts/battle_rules.gd")

var failures := 0
var scene_lost := false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func fresh() -> RefCounted:
	var r := BattleRules.new()
	r.setup(["captain", "guard", "drone"])   # the Relay Station line-up
	return r


func find(r, id: String) -> Dictionary:
	for u in r.units:
		if u.id == id:
			return u
	return {}


func _initialize() -> void:
	_rules_checks()
	_stage_checks()
	# The scene checks play real battles, which record wins. Point the Game
	# autoload at a throwaway save so your own progress is never touched.
	var game: Node = root.get_node("Game")
	game.save_path = "user://test_progress.cfg"
	game.cleared = 0
	game.mode_cleared = {}
	game.mode = "normal"
	game.hero_xp = {}
	game.battle = {"kind": "stage"}
	game.selected = 2   # Relay Station: 3 enemies
	await _scene_check()
	check(game.cleared == 3 or scene_lost, "winning a stage in the real scene records it")
	await _player_check()
	await _trial_scene_check()
	await _log_scene_check()
	await _screen_check("res://bestiary.tscn", "Vaultshell")
	await _screen_check("res://atlas.tscn", "regions")
	await _screen_check("res://palettes.tscn", "Frontier Scout")
	await _screen_check("res://history.tscn", "Wins")
	await _screen_check("res://save_doctor.tscn", "No problems found.")
	await _screen_check("res://inbox.tscn", "Nothing to claim.")
	await _screen_check("res://camp.tscn", "Ready: 0 credits")
	await _screen_check("res://season.tscn", "Season ")
	await _screen_check("res://guild.tscn", "Elska Fenwick")
	game.cleared = 1
	var select: Node = load("res://stage_select.tscn").instantiate()
	root.add_child(select)
	await process_frame
	var buttons := select.find_children("*", "Button", true, false)
	var open := buttons.filter(func(b): return not b.disabled).size()
	var stage_buttons := buttons.filter(func(b): return b.text.contains("enemies"))
	check(stage_buttons.size() == 5 and stage_buttons.filter(func(b): return not b.disabled).size() == 2,
		"stage screen: 5 stages, 2 open after clearing stage 1")
	select.queue_free()
	game.cleared = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("\n%s" % ("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures))
	quit(0 if failures == 0 else 1)


func _rules_checks() -> void:
	var r := fresh()
	check(r.alive("ally").size() == 3 and r.alive("enemy").size() == 3, "tables load 3 allies and 3 enemies")
	check(r.abilities.has("basic") and r.abilities["aimed_shot"].cooldown == 2, "abilities table loads")

	# Fastest unit (Captain, speed 115) acts first; then Frontier Scout (110).
	check(r.next_actor().id == "captain_1", "fastest unit acts first")
	check(r.next_actor().id == "scout", "second fastest acts next")

	# Over a long stretch, turns are shared out in proportion to speed.
	r = fresh()
	var turns := {}
	for i in 600:
		var a: Dictionary = r.next_actor()
		turns[a.id] = turns.get(a.id, 0) + 1
	check(turns.captain_1 > turns.guard_2, "faster units get more turns (captain %d vs guard %d)" % [turns.captain_1, turns.guard_2])

	# Protection soaks damage before health.
	r = fresh()
	var scout := find(r, "scout")
	var drone := find(r, "drone_3")   # 65 HP, 10 protection
	var hit: Dictionary = r.use_ability(scout, "basic", drone)   # 23 damage
	check(hit.damage == 23 and hit.absorbed == 10 and drone.protection == 0 and drone.hp == 52, "protection absorbs first, then health")

	# Special: 1.6x damage, then on cooldown for 2 of the user's turns.
	var hit2: Dictionary = r.use_ability(scout, "aimed_shot", drone)
	check(hit2.damage == 37 and drone.hp == 15, "special does its power multiplier")
	check(not r.can_use(scout, "aimed_shot"), "special is on cooldown after use")
	scout.cooldown = max(0, scout.cooldown - 1)   # what next_actor does at the start of a turn
	check(not r.can_use(scout, "aimed_shot"), "still cooling down one turn later")
	scout.cooldown = max(0, scout.cooldown - 1)
	check(r.can_use(scout, "aimed_shot"), "ready again two turns later")
	check(r.can_use(scout, "basic"), "basic attack is always usable")

	# Defeat, and defeated units stop taking turns.
	var hit3: Dictionary = r.use_ability(scout, "basic", drone)
	check(hit3.defeated and drone.hp == 0, "unit at 0 HP is defeated")
	var drone_acted := false
	for i in 50:
		if r.next_actor().id == "drone_3":
			drone_acted = true
	check(not drone_acted, "defeated units get no turns")

	# Enemy AI hits the weakest ally.
	find(r, "medic").hp = 5
	var choice: Dictionary = r.enemy_choice(find(r, "captain_1"))
	check(choice.target.id == "medic", "enemies target the lowest-health ally")

	# Win and loss.
	r = fresh()
	check(r.result() == "", "battle not over at start")
	for u in r.alive("enemy"):
		u.hp = 0
	check(r.result() == "won", "all enemies down = victory")
	r = fresh()
	for u in r.alive("ally"):
		u.hp = 0
	check(r.result() == "lost", "all allies down = defeat")


func _stage_checks() -> void:
	var game: Node = load("res://scripts/game.gd").new()
	game.save_path = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.load_all()
	check(game.stages.size() == 5 and game.stages[0].name == "Training Outpost", "stage table loads 5 stages")
	check(game.stages[4].enemies.size() == 5, "stage 5 has 5 enemies")

	var r := BattleRules.new()
	r.setup(["drone", "drone"])
	check(r.alive("enemy").size() == 2 and find(r, "drone_1").size() > 0 and find(r, "drone_2").size() > 0,
		"the same enemy can appear twice, each with its own id")
	check(r.alive("ally").size() == 3, "all heroes join every stage")
	for stage in game.stages:
		r.setup(stage.enemies)
		check(r.alive("enemy").size() == stage.enemies.size(), "stage %s enemies all exist in units.csv" % stage.id)

	check(game.cleared == 0 and game.is_unlocked(0) and not game.is_unlocked(1), "new game: only stage 1 is open")
	game.record_win(0)
	check(game.is_unlocked(1) and not game.is_unlocked(2), "winning stage 1 opens stage 2")
	game.record_win(0)
	check(game.cleared == 1, "replaying a cleared stage changes nothing")
	var reloaded: Node = load("res://scripts/game.gd").new()
	reloaded.save_path = game.save_path
	reloaded.load_all()
	check(reloaded.cleared == 1, "progress survives a restart (saved to disk)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.free()
	reloaded.free()
	_level_checks()
	_difficulty_checks()
	_trial_checks()
	_log_checks()
	_bestiary_checks()
	_atlas_checks()
	_palette_checks()
	_history_checks()
	_strings_checks()
	_doctor_checks()
	_random_checks()
	_inbox_checks()
	_camp_checks()
	_season_checks()
	_guild_checks()


func _level_checks() -> void:
	var game: Node = load("res://scripts/game.gd").new()
	game.save_path = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.load_all()
	check(game.levels.size() == 15 and game.stages[0].xp == 20, "level table and stage XP load")
	check(game.level_of("scout") == 1 and game.xp_to_next("scout") == 40, "new heroes start at level 1, 40 XP to level 2")
	check(game.award_xp(20).is_empty() and game.level_of("scout") == 1, "20 XP is not enough to level")
	var up: Array = game.award_xp(20)
	check(up.size() == 3 and game.level_of("warden") == 2, "40 XP: every hero reaches level 2")
	check(game.hero_bonuses().scout == 10, "level 2 gives +10% stats")
	game.award_xp(100000)
	check(game.level_of("medic") == 15 and game.xp_to_next("medic") == -1 and game.hero_xp.medic == 2400,
		"XP stops at max level 15")
	var reloaded: Node = load("res://scripts/game.gd").new()
	reloaded.save_path = game.save_path
	reloaded.load_all()
	check(reloaded.level_of("scout") == 15, "hero XP survives a restart")

	var r := BattleRules.new()
	r.setup(["drone"], {"scout": 50})
	var scout := find(r, "scout")
	check(scout.max_hp == 150 and scout.hp == 150 and scout.attack == 35 and scout.protection == 30 and scout.speed == 110,
		"+50% raises health, protection and attack, not speed")
	check(find(r, "warden").max_hp == 145, "heroes without a bonus keep base stats")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.free()
	reloaded.free()


# Loads the real 3D scene, lets both sides play automatically at high speed,
# and checks the battle reaches Victory or Defeat with the result shown.
func _scene_check() -> void:
	Engine.time_scale = 20.0
	var scene: Node = load("res://battle.tscn").instantiate()
	if not "auto_play" in scene:
		check(false, "3D scene script loads (see the error above)")
		return
	scene.auto_play = true
	root.add_child(scene)
	await process_frame
	if scene.result_panel == null:
		check(false, "3D scene builds (see the error above)")
		return
	var waited := 0.0
	while not scene.result_panel.visible and waited < 30.0:
		await create_timer(0.25, true, false, true).timeout
		waited += 0.25
	Engine.time_scale = 1.0
	check(scene.result_panel.visible and (scene.result_label.text.begins_with("Victory!") or scene.result_label.text == "Defeat"),
		"3D scene plays a full battle to the end (%s)" % scene.result_label.text.get_slice("\n", 0))
	scene_lost = scene.result_label.text == "Defeat"
	check(scene_lost or "+45 XP" in scene.result_label.text, "victory screen shows the XP earned")
	scene.queue_free()


# Same scene with the player's controls: presses Special when ready, otherwise Basic,
# the way a person would, and checks the buttons drive the battle to the end.
func _player_check() -> void:
	Engine.time_scale = 20.0
	var scene: Node = load("res://battle.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var presses := 0
	var waited := 0.0
	while not scene.result_panel.visible and waited < 30.0:
		if scene.waiting_for_player:
			if presses == 0:
				check(scene.basic_button.visible, "buttons show on an ally's turn")
			var button: Button = scene.basic_button if scene.special_button.disabled else scene.special_button
			button.pressed.emit()
			presses += 1
		await create_timer(0.1, true, false, true).timeout
		waited += 0.1
	Engine.time_scale = 1.0
	check(presses > 0 and scene.result_panel.visible,
		"player buttons play a full battle (%d presses, %s)" % [presses, scene.result_label.text.get_slice("\n", 0)])
	scene.queue_free()


func _difficulty_checks() -> void:
	var game: Node = load("res://scripts/game.gd").new()
	game.save_path = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.load_all()
	check(game.modes.size() == 3 and game.mode == "normal", "difficulty table loads; new game is on Normal")
	check(game.is_mode_unlocked("normal") and not game.is_mode_unlocked("hard") and not game.is_mode_unlocked("nightmare"),
		"only Normal is open at the start")
	game.set_mode("hard")
	check(game.mode == "normal", "can't pick a locked mode")

	for i in 4:
		game.record_win(i)
	check(not game.is_mode_unlocked("hard"), "Hard stays locked until all 5 Normal stages are cleared")
	game.record_win(4)
	check(game.is_mode_unlocked("hard") and not game.is_mode_unlocked("nightmare"), "clearing Normal opens Hard")
	game.set_mode("hard")
	check(game.mode == "hard" and game.is_unlocked(0) and not game.is_unlocked(1), "Hard has its own stage progress")
	game.record_win(0)
	check(game.cleared_in("hard") == 1 and game.cleared == 5, "a Hard win counts for Hard only")
	check(game.stage_xp(0) == 30 and game.stage_xp(4) == 120, "Hard gives 1.5x XP (20 -> 30, 80 -> 120)")
	for i in range(1, 5):
		game.record_win(i)
	check(game.is_mode_unlocked("nightmare"), "clearing Hard opens Nightmare")
	game.set_mode("nightmare")
	check(game.stage_xp(0) == 40, "Nightmare gives 2x XP")

	var reloaded: Node = load("res://scripts/game.gd").new()
	reloaded.save_path = game.save_path
	reloaded.load_all()
	check(reloaded.mode == "nightmare" and reloaded.cleared_in("hard") == 5 and reloaded.cleared == 5,
		"mode and per-mode progress survive a restart")

	var r := BattleRules.new()
	r.setup(["drone"], {}, game.mode_row("hard").enemy)
	var drone := find(r, "drone_1")   # 65 HP, 10 prot, 10 attack, 90 speed
	check(drone.max_hp == 81 and drone.hp == 81 and drone.attack == 13 and drone.speed == 99 and drone.protection == 13,
		"Hard scales enemy health, attack, speed and protection")
	check(find(r, "scout").max_hp == 100, "difficulty doesn't change heroes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.free()
	reloaded.free()


func _fresh_game() -> Node:
	var game: Node = load("res://scripts/game.gd").new()
	game.save_path = "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.load_all()
	return game


func _reload(game: Node) -> Node:
	var again: Node = load("res://scripts/game.gd").new()
	again.save_path = game.save_path
	again.load_all()
	return again


func _cleanup(nodes: Array) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_progress.cfg"))
	for n in nodes:
		n.free()


func _trial_checks() -> void:
	var game := _fresh_game()
	check(game.trials.size() == 9, "trial table loads 3 tiers for each of the 3 heroes")
	check(game.parse_rewards("credits:30 gear:2") == {"credits": 30, "gear": 2}, "reward text parses")
	check(game.rewards_xp({"credits": 30}) == 30 and game.rewards_xp({"gear": 5}) == 50
		and game.rewards_xp({"simTickets": 2}) == 100, "Codex rewards convert to XP (1 / 10 / 50 each)")
	for t in game.trials:
		var r := BattleRules.new()
		r.setup(t.enemies, {}, {}, [t.hero])
		check(r.alive("enemy").size() == t.enemies.size() and r.alive("ally").size() == 1,
			"%s tier %d: enemies exist and only %s fights" % [t.name, t.tier, t.hero])
	check(not game.trial_unlocked("scout", 1), "tier 1 is locked below level 3")
	game.hero_xp.scout = 100   # level 3
	check(game.trial_unlocked("scout", 1) and not game.trial_unlocked("scout", 2), "level 3 opens tier 1 only")
	check(game.claim_trial("scout", 1).is_empty(), "can't claim before winning")
	game.record_trial_win("scout", 2)
	check(game.trial_status("scout", 2) == "", "a locked tier can't be won")
	game.record_trial_win("scout", 1)
	check(game.trial_status("scout", 1) == "won", "winning tier 1 marks it won")
	var before: int = game.hero_xp.warden
	var lines: Array = game.claim_trial("scout", 1)
	check(lines.size() >= 1 and game.hero_xp.warden == before + 30 and game.trial_status("scout", 1) == "claimed",
		"claiming pays 30 credits as +30 XP to every hero")
	check(game.claim_trial("scout", 1).is_empty(), "each tier pays only once")
	var again := _reload(game)
	check(again.trial_status("scout", 1) == "claimed", "trial progress survives a restart")
	_cleanup([game, again])


# Play a trial in the real scene: one hero, the trial's enemies.
func _trial_scene_check() -> void:
	var g: Node = root.get_node("Game")
	g.hero_xp = {"scout": 2400, "warden": 0, "medic": 0}
	g.trial_state = {}
	g.battle = {"kind": "trial", "hero": "scout", "tier": 1}
	Engine.time_scale = 20.0
	var scene: Node = load("res://battle.tscn").instantiate()
	scene.auto_play = true
	root.add_child(scene)
	await process_frame
	check(scene.rules.alive("ally").size() == 1 and scene.rules.alive("enemy").size() == 1,
		"trial battle fields only the trial's hero against its enemy")
	var waited := 0.0
	while not scene.result_panel.visible and waited < 30.0:
		await create_timer(0.25, true, false, true).timeout
		waited += 0.25
	Engine.time_scale = 1.0
	check(scene.result_label.text.begins_with("Victory!") and g.trial_status("scout", 1) == "won",
		"a max-level Scout wins tier 1 and it's recorded")
	scene.queue_free()
	var screen: Node = load("res://trials.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	var claims := screen.find_children("*", "Button", true, false).filter(func(b): return b.text == "Claim" and not b.disabled)
	check(claims.size() == 1, "Hero Trials screen offers exactly one claim")
	screen.queue_free()
	g.hero_xp = {}
	g.trial_state = {}
	g.battle = {"kind": "stage"}


func _log_checks() -> void:
	var L = load("res://scripts/battle_log.gd")
	var names := {"scout": "Frontier Scout", "e0": "Drone"}
	check(L.format_event({"type": "hit", "by": "scout", "target": "e0", "amount": 12}, names)
		== "Frontier Scout hits Drone for 12 damage.", "log: hit line")
	check(L.format_event({"type": "hit", "by": "scout", "target": "e0", "amount": 30, "crit": true}, names)
		== "Frontier Scout hits Drone for 30 damage (critical).", "log: critical hit line")
	check(L.format_event({"type": "ko", "by": "scout", "target": "e0"}, names) == "Frontier Scout knocks out Drone.", "log: knock-out line")
	check(L.format_event({"type": "ko", "target": "e0"}, names) == "Drone is knocked out.", "log: knock-out with no attacker")
	check(L.format_event({"type": "heal", "target": "scout", "amount": 9}, names) == "Frontier Scout recovers 9 HP.", "log: heal line")
	check(L.format_event({"type": "buff", "target": "scout", "buff": "Guard"}, names) == "Frontier Scout gains Guard.", "log: buff line")
	check(L.format_event({"type": "turn", "by": "zz"}, names) == "zz's turn.", "log: unknown names fall back to the id")
	check(L.format_event({"type": "turn", "turn": 3}) == "Turn 3.", "log: numbered turn")
	check(L.format_event({"type": "victory"}) == "Victory!" and L.format_event({"type": "defeat"}) == "Defeat.", "log: victory and defeat")
	check(L.format_event({"type": "nonsense"}) == "The battle continues.", "log: unknown events")
	check(L.format_log([], names) == [] and L.summarise([]) == {}, "log: empty log")
	var t: Dictionary = L.summarise([
		{"type": "hit", "by": "scout", "target": "e0", "amount": 12},
		{"type": "hit", "by": "e0", "target": "scout", "amount": 5},
		{"type": "hit", "by": "scout", "target": "e0", "amount": -3},
		{"type": "heal", "target": "scout", "amount": 9}])
	check(t.scout.dealt == 12 and t.scout.taken == 5 and t.e0.dealt == 5 and t.e0.taken == 12,
		"log: damage totals count valid hits only")

	var r := BattleRules.new()
	r.setup(["drone"])
	var a: Dictionary = r.next_actor()
	var drone := find(r, "drone_1")
	drone.hp = 5
	drone.protection = 0
	r.use_ability(find(r, "scout"), "basic", drone)
	var types: Array = r.events.map(func(e): return e.type)
	check(types == ["turn", "hit", "ko"] and r.events[1].amount == 23, "battle records turn, hit and knock-out events")


func _log_scene_check() -> void:
	var g: Node = root.get_node("Game")
	g.battle = {"kind": "stage"}
	g.selected = 0
	Engine.time_scale = 20.0
	var scene: Node = load("res://battle.tscn").instantiate()
	scene.auto_play = true
	root.add_child(scene)
	var waited := 0.0
	while not scene.result_panel.visible and waited < 30.0:
		await create_timer(0.25, true, false, true).timeout
		waited += 0.25
	Engine.time_scale = 1.0
	check(scene.history_label.text.ends_with("Victory!") or scene.history_label.text.ends_with("Defeat."),
		"battle screen shows the log, ending with the result")
	check(scene.result_label.text.contains("Damage dealt: Frontier Scout"), "result panel shows damage dealt per hero")
	scene.queue_free()
	g.hero_xp = {}
	g.cleared = 0


func _bestiary_checks() -> void:
	var B = load("res://scripts/bestiary.gd")
	var list: Array = B.load_list()
	check(list.size() == 16 and B.validate(list).is_empty(), "bestiary: 16 enemies load and pass the checks")
	check(B.families(list).size() == 4 and B.by_family(list, "Kiln Brood").size() == 4, "bestiary: 4 families of 4")
	check(B.by_id(list, "flint-skitter").name == "Flint Skitter" and B.by_id(list, "nope").is_empty(), "bestiary: look up by id")
	check(B.by_family(list, "Nobody").is_empty(), "bestiary: unknown family is empty")
	var bad: Array = [list[0].duplicate(), list[0].duplicate()]
	bad[1].hp = 5.0
	bad[0].passive = " "
	var errors: Array = B.validate(bad)
	check(errors.has("Duplicate enemy id \"flint-skitter\".") and errors.has("flint-skitter needs a non-empty passive.")
		and errors.has("flint-skitter needs a numeric hp multiplier between 0.5 and 3 inclusive.")
		and errors.has("Family \"Kiln Brood\" needs at least 3 enemies (found 2)."),
		"bestiary: bad rows report every problem")
	check(B.validate([]) == ["Expected at least one enemy."], "bestiary: empty table is an error")


# Opens a menu screen and checks some expected text appears on it.
func _screen_check(path: String, expected: String) -> void:
	var screen: Node = load(path).instantiate()
	root.add_child(screen)
	await process_frame
	var found := false
	for label in screen.find_children("*", "Label", true, false):
		if label.text.contains(expected):
			found = true
	check(found, "%s opens and shows \"%s\"" % [path.get_file(), expected])
	screen.queue_free()


func _atlas_checks() -> void:
	var A = load("res://scripts/atlas.gd")
	var regions: Array = A.load_data()
	check(regions.size() == 6 and regions.all(func(r): return r.lore.size() == 2), "atlas: 6 regions with 2 lore each")
	check(A.state(0, regions).is_empty(), "atlas: nothing shows before the first clear")
	var one: Array = A.state(1, regions)
	check(one.size() == 2 and one.all(func(r): return r.lore.is_empty()), "atlas: first clear shows 2 regions, no lore")
	check(A.state(3, regions).size() == 6, "atlas: all 6 regions by the third clear")
	var all_lore := 0
	for r in A.state(5, regions):
		all_lore += r.lore.size()
	check(all_lore == 12, "atlas: all 12 lore entries by the fifth clear")
	check(A.newly_revealed(3, 3, regions).is_empty(), "atlas: replaying reveals nothing new")
	var news: Array = A.newly_revealed(1, 2, regions)
	check(news.size() == 4 and news[0].type == "region" and news[1].type == "region" and news[2].type == "lore",
		"atlas: second clear reveals 2 regions then 2 lore, regions first")
	check(A.newly_revealed(0, 5, regions).size() == 18, "atlas: 0 -> 5 clears reveals all 18 entries")
	check(A.toast(news[0]).begins_with("New region on the atlas: "), "atlas: region toast text")
	var g := _fresh_game()
	g.selected = 0
	g.battle = {"kind": "stage"}
	var lines: Array = g.finish_battle_win()
	check(lines.filter(func(l): return l.begins_with("New region")).size() == 2, "winning stage 1 announces 2 new regions")
	_cleanup([g])


func _palette_checks() -> void:
	var g := _fresh_game()
	check(g.palettes.size() == 9 and g.palettes_for("scout").size() == 3, "palettes: 3 for each hero")
	check(g.palettes_for("nobody").is_empty() and g.current_palette("nobody").is_empty(), "palettes: unknown hero has none")
	check(g.current_palette("scout").id == "scout-tide", "palettes: the free one is used by default")
	check(not g.equip_palette("scout", "scout-bracken") and g.current_palette("scout").id == "scout-tide",
		"palettes: a locked palette can't be picked")
	g.hero_xp.scout = 280   # level 5
	check(g.equip_palette("scout", "scout-bracken") and g.current_palette("scout").id == "scout-bracken",
		"palettes: level 5 opens the second palette")
	check(not g.equip_palette("scout", "warden-glacier"), "palettes: can't use another hero's palette")
	var again := _reload(g)
	check(again.current_palette("scout").id == "scout-bracken", "palettes: choice survives a restart")
	again.hero_xp.scout = 0
	check(again.current_palette("scout").id == "scout-tide", "palettes: falls back to the free one if the choice is locked")
	_cleanup([g, again])


func _history_checks() -> void:
	var H = load("res://scripts/history.gd")
	var t := {"cleared": 2, "wins": 7, "heroes": 3, "total_levels": 4, "total_xp": 40}
	var day1 := 1767225600.0 + 12 * 3600   # 1 Jan 2026, midday UTC
	var h: Array = H.snapshot([], t, day1)
	check(h.size() == 1 and h[0].wins == 7 and h[0].day.begins_with("2026-01-0"), "history: snapshot adds today's row")
	t.wins = 9
	h = H.snapshot(h, t, day1 + 60)
	check(h.size() == 1 and h[0].wins == 9, "history: a second snapshot the same day replaces it")
	h = H.snapshot(h, t, day1 + 86400 * 2)
	check(h.size() == 2 and h[0].day < h[1].day, "history: days stay in date order")
	check(H.snapshot(h, t, -5.0) == h, "history: a bad time changes nothing")
	var many: Array = []
	for i in 100:
		many = H.snapshot(many, t, day1 + 86400 * i)
	check(many.size() == 90, "history: keeps the newest 90 days")
	var s: Array = H.series(h, "wins")
	check(s.size() == 2 and s[1].value == 9 and H.series(h, "credits").is_empty(), "history: series for a field")
	var g := _fresh_game()
	g.selected = 0
	g.battle = {"kind": "stage"}
	g.finish_battle_win()
	var again := _reload(g)
	check(again.wins == 1 and again.history.size() == 1 and again.history[0].cleared == 1,
		"history: a win is counted and today's row is saved")
	_cleanup([g, again])


func _strings_checks() -> void:
	var T = load("res://scripts/strings.gd")
	var table: Dictionary = T.load_table()
	check(T.t("battle.turn", {"title": "Relay Station", "name": "Iron Warden"}) == "Relay Station  |  Iron Warden's turn",
		"strings: placeholders are filled")
	check(T.t("battle.turn", {"name": "Iron Warden"}) == "{title}  |  Iron Warden's turn", "strings: missing values stay visible")
	check(T.t("no.such.key") == "no.such.key", "strings: a missing key shows the key")
	check(T.missing_keys({"a": "x", "b": " ", "c": 3}, ["a", "b", "c", "d"]) == ["b", "c", "d"],
		"strings: missing_keys lists absent, blank and non-text entries in order")
	check(T.t("unit.defeated", {"name": "Drone"}) == "Drone\nDefeated", "strings: \\n in the table is a line break")
	# Every T.t("...") key used in the scripts must be in the table.
	var used: Array = []
	var re := RegEx.create_from_string("T\\.t\\(\"([a-zA-Z.]+)\"")
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for m in re.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				if not m.get_string(1) in used:
					used.append(m.get_string(1))
	for screen in ["nav.trials", "nav.bestiary", "nav.atlas", "nav.palettes", "nav.history", "nav.saveDoctor", "nav.inbox", "nav.camp", "nav.season", "nav.guild"]:
		used.append(screen)
	var missing: Array = T.missing_keys(table, used)
	check(used.size() > 20 and missing.is_empty(), "strings: all %d keys used by the scripts are in strings.csv %s" % [used.size(), missing])
	check(table["campaign.locked"] == "Locked: " and table["battle.cooldown"] == " (ready in {turns})",
		"strings: leading and trailing spaces are kept")
	check(table["campaign.stage"].ends_with("+{xp} XP)"), "strings: text containing commas is read whole")
	# Every row of every data table has the same number of columns as its header.
	for f in DirAccess.get_files_at("res://data"):
		if not f.ends_with(".csv"):
			continue
		var file := FileAccess.open("res://data/" + f, FileAccess.READ)
		var width := file.get_csv_line().size()
		var bad := 0
		while not file.eof_reached():
			var line := file.get_csv_line()
			if line.size() > 1 and line.size() != width:
				bad += 1
		check(bad == 0, "data/%s: every row has %d columns" % [f, width])
	var long_ones := table.keys().filter(func(k): return table[k].length() >= 120)
	check(long_ones.is_empty(), "strings: every entry is under 120 characters")


func _doctor_checks() -> void:
	var D = load("res://scripts/save_doctor.gd")
	var g := _fresh_game()
	check(D.check_file(g.save_path, g)[0].message == "There's no save file yet.", "save doctor: no file yet")
	g.hero_xp.scout = 300
	g.trial_state["scout:1"] = "won"
	g.palette_choice["scout"] = "scout-tide"
	g.save_progress()
	var clean: Array = D.check_file(g.save_path, g)
	check(clean.size() == 1 and clean[0].path == "$" and clean[0].message.contains("bytes"),
		"save doctor: a clean save has only the size note")
	var cfg := ConfigFile.new()
	cfg.load(g.save_path)
	cfg.set_value("progress", "cleared", 9)
	cfg.set_value("progress", "mode", "impossible")
	cfg.set_value("hero_xp", "medic", -4)
	cfg.set_value("hero_xp", "ghost", 10)
	cfg.set_value("trials", "scout_1", "maybe")
	cfg.set_value("palettes", "warden", "scout-tide")
	cfg.set_value("history", "rows", "oops")
	cfg.set_value("extras", "x", 1)
	var paths: Array = D.check(cfg, g).map(func(f): return "%s %s" % [f.level, f.path])
	for want in ["error progress.cleared", "error progress.mode", "error hero_xp.medic", "info hero_xp.ghost",
			"error trials.scout_1", "error palettes.warden", "error history.rows", "info extras"]:
		check(want in paths, "save doctor flags %s" % want)
	check(D.check(cfg, g).size() == 8, "save doctor: nothing else is flagged")
	var before := FileAccess.get_file_as_string(g.save_path)
	D.check_file(g.save_path, g)
	check(FileAccess.get_file_as_string(g.save_path) == before, "save doctor never changes the file")
	_cleanup([g])


# Expected values come from running Codex's js/seeded-random.js in Node.
func _random_checks() -> void:
	var R = load("res://scripts/seeded_random.gd")
	check(R.seed_from([3, "2026-12-13"]) == 1471465397, "seeded random: seed matches Codex's")
	check(R.seed_from(["3", "2026-12-13"]) == 3396546511, "seeded random: 3 and \"3\" give different seeds")
	check(R.seed_from([]) == 1947613349, "seeded random: empty parts match Codex's")
	var rng = R.new(1471465397)
	check(is_equal_approx(rng.next(), 0.5233907313086092) and is_equal_approx(rng.next(), 0.5408967440016568),
		"seeded random: next() matches Codex's sequence")
	check(rng.int_between(1, 5) == 5 and rng.pick(["gear", "credits", "shards"]) == "gear",
		"seeded random: int and pick match Codex's")
	var original := [1, 2, 3, 4, 5]
	check(rng.shuffle(original) == [1, 2, 3, 5, 4] and original == [1, 2, 3, 4, 5],
		"seeded random: shuffle matches Codex's and leaves the original alone")
	check(rng.pick([]) == null and rng.shuffle([]) == [], "seeded random: empty lists")
	var a = R.new(42)
	var b = R.new(42)
	var same := true
	for i in 100:
		if a.next() != b.next():
			same = false
	check(same, "seeded random: the same seed repeats exactly")


func _inbox_checks() -> void:
	var I = load("res://scripts/inbox.gd")
	var now := 1_800_000_000
	var box: Array = I.send([], "workshop-42", "Workshop", "Order complete", {"credits": 25, "simTickets": 2}, now)
	check(I.list(box, now).size() == 1 and box[0].sent_at == now, "inbox: a delivery arrives")
	check(I.send(box, "workshop-42", "Workshop", "Again", {"credits": 1}, now + 5) == box, "inbox: a repeated id is ignored")
	check(I.send(box, "x", "", "T", {"credits": 1}, now) == box and I.send(box, "x", "F", "T", {"credits": 0}, now) == box
		and I.send(box, "x", "F", "T", {"gems": 3}, now) == box, "inbox: invalid messages are ignored")
	box = I.send(box, "b", "Camp", "Supplies", {"gear": 3}, now + 10)
	var listed: Array = I.list(box, now + 10)
	check(listed.size() == 2 and listed[0].id == "b", "inbox: newest first")
	var r: Dictionary = I.claim(box, "workshop-42", now + 20)
	check(r.paid == {"credits": 25, "simTickets": 2} and I.list(r.inbox, now + 20).size() == 1, "inbox: claiming one pays it")
	check(I.claim(r.inbox, "workshop-42", now + 21).paid.is_empty(), "inbox: can't claim twice")
	check(I.send(r.inbox, "workshop-42", "Workshop", "Again", {"credits": 1}, now + 30) == r.inbox,
		"inbox: a claimed id still blocks a repeat")
	var all: Dictionary = I.claim_all(I.send(box, "c", "Guild", "Weekly", {"gear": 1}, now + 40), now + 40)
	check(all.paid == {"credits": 25, "simTickets": 2, "gear": 4}, "inbox: claim all adds everything up")
	check(I.list(box, now + 30 * 86400 + 5).size() == 1 and I.list(box, now + 30 * 86400 + 10).is_empty() and I.claim_all(box, now + 31 * 86400).paid.is_empty(),
		"inbox: items expire after 30 days")
	var many: Array = []
	for i in 120:
		many = I.send(many, "m%d" % i, "F", "T", {"credits": 1}, now + i)
	check(many.size() == 100 and many[0].id == "m119", "inbox: keeps the newest 100")

	var g := _fresh_game()
	g.send_to_inbox("gift-1", "Workshop", "Order complete", {"credits": 30})
	var again := _reload(g)
	check(again.inbox.size() == 1, "inbox: saved with your progress")
	var lines: Array = again.claim_inbox("gift-1")
	check(lines.size() >= 1 and again.hero_xp.scout == 30, "inbox: claiming pays 30 credits as +30 XP")
	check(again.claim_inbox("gift-1").is_empty(), "inbox: the game can't pay twice")
	_cleanup([g, again])


func _camp_checks() -> void:
	var C = load("res://scripts/camp.gd")
	var t0 := 1_800_000_000
	check(C.rates.size() == 6 and C.cap_hours == 12, "camp: tables load (6 rates, 12-hour cap)")
	var first: Dictionary = C.pending(null, t0, 0)
	check(first.last == t0 and first.pending == {"credits": 0, "gear": 0}, "camp: first visit starts the clock")
	check(C.pending(t0, t0 + 3600, 0).pending == {"credits": 10, "gear": 1}, "camp: 1 hour at 0 clears = 10 credits, 1 gear")
	check(C.pending(t0, t0 + 5400, 2).pending == {"credits": 45, "gear": 4}, "camp: partial hours count, rounded down")
	check(C.pending(t0, t0 + 3600, 99).pending == {"credits": 60, "gear": 6}, "camp: the last rate covers more clears")
	check(C.pending(t0, t0 + 100 * 3600, 0).pending == {"credits": 120, "gear": 12}, "camp: stops at 12 hours")
	var back: Dictionary = C.pending(t0, t0 - 50, 0)
	check(back.last == t0 - 50 and back.pending.credits == 0, "camp: a clock that went back restarts at now")
	var got: Dictionary = C.collect(t0, t0 + 7200, 1)
	check(got.last == t0 + 7200 and got.paid == {"credits": 40, "gear": 4}, "camp: collecting pays and restarts the clock")

	var g := _fresh_game()
	check(g.camp_preview(t0).credits == 0 and g.camp_last == t0, "camp: opening camp starts its clock")
	var lines: Array = g.collect_camp(t0 + 3600)
	check(lines.size() >= 1 and g.hero_xp.scout == 20 and g.camp_last == t0 + 3600,
		"camp: 10 credits + 1 gear are paid as +20 XP")
	var again := _reload(g)
	check(again.camp_last == t0 + 3600, "camp: the clock is saved")
	_cleanup([g, again])


func _season_checks() -> void:
	var S = load("res://scripts/season.gd")
	check(S.tiers.size() == 30 and S.tiers[0].xp == 100 and S.season_days == 28, "season: 30 tiers, 28-day seasons")
	check(S.season_for("2026-12-12").is_empty(), "season: nothing before the start date")
	check(S.season_for("2026-12-13") == {"season": 1, "day": 1} and S.season_for("2027-01-09") == {"season": 1, "day": 28}
		and S.season_for("2027-01-10") == {"season": 2, "day": 1}, "season: season and day numbers")
	var p: Dictionary = S.add_xp({}, 150, "2026-12-20")
	check(p == {"season": 1, "xp": 150, "claimed": []} and S.tier_reached(p) == 1, "season: XP reaches tier 1")
	check(S.claim(p, 2).is_empty(), "season: can't claim a tier not reached")
	var c: Dictionary = S.claim(p, 1)
	check(c.rewards == {"simTickets": 2} and c.progress.claimed == [1], "season: claiming tier 1")
	check(S.claim(c.progress, 1).is_empty(), "season: each tier once")
	var next: Dictionary = S.add_xp(c.progress, 0, "2027-01-10")
	check(next == {"season": 2, "xp": 0, "claimed": []}, "season: a new season starts afresh")
	check(S.add_xp(next, 50, "2026-12-20") == next and S.add_xp(p, -5, "2026-12-20") == p, "season: older dates and negative XP change nothing")

	var g := _fresh_game()
	g.selected = 2
	g.battle = {"kind": "stage"}
	g.cleared = 2
	g.finish_battle_win()   # 45 XP
	g.finish_battle_win()
	g.finish_battle_win()
	check(int(g.season.get("xp", 0)) == 135 or S.season_for(S.today()).is_empty(), "season: stage wins earn season XP")
	g.season = {"season": S.season_for("2026-12-20").season, "xp": 250, "claimed": []}
	var before: int = g.hero_xp.scout
	var lines: Array = g.claim_season_tier(2, "2026-12-20")
	check(lines.size() >= 1 and g.hero_xp.scout == before + 20, "season: tier 2 (20 credits) pays +20 XP")
	var again := _reload(g)
	check(again.season.claimed == [2], "season: progress is saved")
	_cleanup([g, again])


# Expected numbers come from running Codex's js/guild.js in Node.
func _guild_checks() -> void:
	var G = load("res://scripts/guild.gd")
	check(G.members.size() == 12 and G.levels.size() == 5, "guild: 12 members, 5 levels")
	var g: Dictionary = G.update({}, "2026-12-14")
	check(g.day == 20801 and g.total == 60 and g.member_totals == [5, 7, 2, 9, 1, 5, 8, 3, 2, 10, 4, 4],
		"guild: first visit matches Codex's numbers")
	check(G.level(g) == 1, "guild: level 1 to start")
	check(G.update(g, "2026-12-14") == g, "guild: a second visit the same day adds nothing")
	var later: Dictionary = G.update(g, "2026-12-16")
	check(later.total == 193 and later.member_totals[3] == 24, "guild: catching up two days matches Codex's numbers")
	check(G.update(later, "2026-12-15").is_empty(), "guild: an earlier date is refused")
	var gap: Dictionary = G.update(g, "2026-12-20")
	var daily: Dictionary = g
	for d in ["2026-12-15", "2026-12-16", "2026-12-17", "2026-12-18", "2026-12-19", "2026-12-20"]:
		daily = G.update(daily, d)
	check(gap.total == daily.total, "guild: catching up equals visiting daily")
	var long_gap: Dictionary = G.update(g, "2027-02-01")
	var week_only: Dictionary = G.update({"day": G.day_number("2027-01-25"), "total": 60,
		"member_totals": g.member_totals}, "2027-02-01")
	check(long_gap.total == week_only.total, "guild: after a long gap only the last 7 days count")
	var w: Dictionary = G.weekly_reward(later)
	check(w.rewards == {"credits": 10, "simTickets": 1} and w.guild.claimed_week == 2972, "guild: weekly reward matches Codex's")
	check(G.weekly_reward(w.guild).is_empty(), "guild: one reward per week")
	check(not G.weekly_reward(G.update(w.guild, "2026-12-21")).is_empty(), "guild: a new reward the next Monday week")
	check(G.level({"total": 1000}) == 3 and G.level({"total": 99999}) == 5, "guild: levels by total")

	var game := _fresh_game()
	var msg: String = game.visit_guild("2026-12-14")
	check(msg != "" and game.inbox.size() == 1 and game.inbox[0].from == "Guild", "guild: weekly reward goes to the Inbox")
	check(game.visit_guild("2026-12-15") == "" and game.inbox.size() == 1, "guild: not twice in one week")
	var again := _reload(game)
	check(again.guild.day == G.day_number("2026-12-15"), "guild: saved with your progress")
	_cleanup([game, again])
