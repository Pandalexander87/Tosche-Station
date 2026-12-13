# Run from the project folder:
#   godot --headless --script res://tests/test_battle.gd
# Prints PASS/FAIL for each check and exits with code 0 only if all pass.
extends SceneTree

const BattleRules := preload("res://scripts/battle_rules.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func fresh() -> RefCounted:
	var r := BattleRules.new()
	r.setup()
	return r


func find(r, id: String) -> Dictionary:
	for u in r.units:
		if u.id == id:
			return u
	return {}


func _initialize() -> void:
	_rules_checks()
	await _scene_check()
	await _player_check()
	print("\n%s" % ("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures))
	quit(0 if failures == 0 else 1)


func _rules_checks() -> void:
	var r := fresh()
	check(r.alive("ally").size() == 3 and r.alive("enemy").size() == 3, "tables load 3 allies and 3 enemies")
	check(r.abilities.has("basic") and r.abilities["aimed_shot"].cooldown == 2, "abilities table loads")

	# Fastest unit (Captain, speed 115) acts first; then Frontier Scout (110).
	check(r.next_actor().id == "captain", "fastest unit acts first")
	check(r.next_actor().id == "scout", "second fastest acts next")

	# Over a long stretch, turns are shared out in proportion to speed.
	r = fresh()
	var turns := {}
	for i in 600:
		var a: Dictionary = r.next_actor()
		turns[a.id] = turns.get(a.id, 0) + 1
	check(turns.captain > turns.guard, "faster units get more turns (captain %d vs guard %d)" % [turns.captain, turns.guard])

	# Protection soaks damage before health.
	r = fresh()
	var scout := find(r, "scout")
	var drone := find(r, "drone")   # 65 HP, 10 protection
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
		if r.next_actor().id == "drone":
			drone_acted = true
	check(not drone_acted, "defeated units get no turns")

	# Enemy AI hits the weakest ally.
	find(r, "medic").hp = 5
	var choice: Dictionary = r.enemy_choice(find(r, "captain"))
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
	check(scene.result_panel.visible and scene.result_label.text in ["Victory!", "Defeat"],
		"3D scene plays a full battle to the end (%s)" % scene.result_label.text)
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
		"player buttons play a full battle (%d presses, %s)" % [presses, scene.result_label.text])
	scene.queue_free()
