# One 3D battle: a campaign stage or a hero trial, as set in Game.battle.
# Grey-box units, turn meter, basic + special with cooldown.
# Everything is built from Godot's built-in nodes; stats live in data/*.csv.
extends Node3D

const BattleRules := preload("res://scripts/battle_rules.gd")
const BattleLog := preload("res://scripts/battle_log.gd")
const T := preload("res://scripts/strings.gd")

var auto_play := false   # the smoke test turns this on so allies pick their own moves

var rules := BattleRules.new()
var bodies := {}         # unit id -> Node3D
var labels := {}         # unit id -> Label3D
var actor: Dictionary = {}
var target_id := ""
var waiting_for_player := false

var active_ring: MeshInstance3D
var target_ring: MeshInstance3D
var turn_label: Label
var log_label: Label
var history_label: Label   # the battle log's latest lines
var basic_button: Button
var special_button: Button
var result_panel: PanelContainer
var result_label: Label


func _ready() -> void:
	rules.setup(Game.battle_enemies(), Game.hero_bonuses(), Game.battle_enemy_scale(), Game.battle_heroes())
	_build_stage()
	_build_units()
	_build_ui()
	_refresh_labels()
	_run_turns()


# ---------- building the scene ----------

func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1b2030")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8090a8")
	env.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(18, 12)
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.material_override = _material(Color("3a3f4a"))
	add_child(ground)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 6.5, 9)
	add_child(camera)
	camera.look_at(Vector3(0, 0.8, 0))

	active_ring = _ring(Color("f2c94c"))
	target_ring = _ring(Color("eb5757"))


func _build_units() -> void:
	var slots := {"ally": 0, "enemy": 0}
	for u in rules.units:
		var count: int = rules.units.filter(func(x): return x.team == u.team).size()
		var spacing: float = min(3.5, 14.0 / count)
		var x: float = (slots[u.team] - (count - 1) / 2.0) * spacing
		slots[u.team] += 1
		var holder := Node3D.new()
		holder.position = Vector3(x, 0, 3.0 if u.team == "ally" else -3.0)
		add_child(holder)

		var box := BoxMesh.new()
		box.size = Vector3(1.0, 1.6, 1.0)
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.position.y = 0.8
		var palette: Dictionary = Game.current_palette(u.id) if u.team == "ally" else {}
		mesh.material_override = _material(Color(palette.get("primary", u.color)))
		holder.add_child(mesh)
		if not palette.is_empty():
			# The palette's accent colour as a band around the hero.
			var band_mesh := BoxMesh.new()
			band_mesh.size = Vector3(1.04, 0.22, 1.04)
			var band := MeshInstance3D.new()
			band.mesh = band_mesh
			band.position.y = 1.15
			band.material_override = _material(Color(palette.accent))
			holder.add_child(band)

		# Clicking an enemy box picks it as the target.
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box.size
		shape.position.y = 0.8
		body.add_child(shape)
		body.input_event.connect(_on_unit_clicked.bind(u.id))
		holder.add_child(body)

		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 2.0
		label.pixel_size = 0.006
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label.font_size = 40
		label.outline_size = 8
		holder.add_child(label)

		bodies[u.id] = holder
		labels[u.id] = label


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -150
	panel.offset_left = 20
	panel.offset_bottom = -16
	layer.add_child(panel)

	turn_label = Label.new()
	turn_label.add_theme_font_size_override("font_size", 22)
	panel.add_child(turn_label)

	var buttons := HBoxContainer.new()
	panel.add_child(buttons)
	basic_button = Button.new()
	basic_button.pressed.connect(_on_ability_pressed.bind("basic"))
	buttons.add_child(basic_button)
	special_button = Button.new()
	special_button.pressed.connect(_on_ability_pressed.bind("special"))
	buttons.add_child(special_button)

	log_label = Label.new()
	log_label.add_theme_color_override("font_color", Color("c8d0e0"))
	panel.add_child(log_label)

	history_label = Label.new()
	history_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	history_label.position = Vector2(20, 16)
	history_label.add_theme_color_override("font_color", Color("9aa4b8"))
	layer.add_child(history_label)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE   # let clicks reach the 3D units
	layer.add_child(center)
	result_panel = PanelContainer.new()
	result_panel.custom_minimum_size = Vector2(580, 0)
	result_panel.visible = false
	center.add_child(result_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	result_panel.add_child(box)
	result_label = Label.new()
	result_label.add_theme_font_size_override("font_size", 22)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.custom_minimum_size = Vector2(560, 0)
	box.add_child(result_label)
	var again := Button.new()
	again.text = T.t("battle.fightAgain")
	again.pressed.connect(func(): get_tree().reload_current_scene())
	box.add_child(again)
	var back := Button.new()
	back.text = T.t("battle.back")
	back.pressed.connect(func(): get_tree().change_scene_to_file(
		"res://trials.tscn" if Game.battle.kind == "trial" else "res://stage_select.tscn"))
	box.add_child(back)

	_show_buttons(false)


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


func _ring(color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 0.95
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = _material(color)
	ring.position.y = 0.05
	ring.visible = false
	add_child(ring)
	return ring


# ---------- turn flow ----------

func _run_turns() -> void:
	while true:
		var outcome: String = rules.result()
		if outcome != "":
			_finish(outcome)
			return
		actor = rules.next_actor()
		_refresh_labels()
		_place_ring(active_ring, actor.id)
		turn_label.text = T.t("battle.turn", {"title": Game.battle_title(), "name": actor.name})
		if actor.team == "ally" and not auto_play:
			_pick_default_target()
			_show_buttons(true)
			waiting_for_player = true
			return   # resumes in _on_ability_pressed
		await get_tree().create_timer(0.5).timeout
		var choice: Dictionary
		if actor.team == "ally":
			_pick_default_target()
			var id: String = actor.special if rules.can_use(actor, actor.special) else "basic"
			choice = {"ability": id, "target": _unit(target_id)}
		else:
			choice = rules.enemy_choice(actor)
		await _perform(actor, choice.ability, choice.target)


func _on_ability_pressed(which: String) -> void:
	if not waiting_for_player:
		return
	var ability_id: String = actor.special if which == "special" else "basic"
	if not rules.can_use(actor, ability_id):
		return
	waiting_for_player = false
	_show_buttons(false)
	await _perform(actor, ability_id, _unit(target_id))
	_run_turns()


func _on_unit_clicked(_camera, event, _pos, _normal, _shape, unit_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var u: Dictionary = _unit(unit_id)
		if u.team == "enemy" and u.hp > 0:
			target_id = unit_id
			_place_ring(target_ring, target_id)


func _perform(user: Dictionary, ability_id: String, target: Dictionary) -> void:
	var holder: Node3D = bodies[user.id]
	var home := holder.position
	var lunge: Vector3 = home.lerp(bodies[target.id].position, 0.6)
	var tween := create_tween()
	tween.tween_property(holder, "position", lunge, 0.18)
	await tween.finished

	var hit: Dictionary = rules.use_ability(user, ability_id, target)
	var line := T.t("battle.action", {"name": user.name, "ability": hit.ability, "target": target.name, "damage": hit.damage})
	if hit.absorbed > 0:
		line += T.t("battle.blocked", {"amount": hit.absorbed})
	if hit.defeated:
		line += T.t("battle.defeated", {"target": target.name})
		var fallen: Node3D = bodies[target.id]
		fallen.rotation_degrees.x = -80 if target.team == "enemy" else 80
		fallen.position.y = 0.5
		if target.id == target_id:
			target_ring.visible = false
	log_label.text = line
	_refresh_log()
	_refresh_labels()

	tween = create_tween()
	tween.tween_property(holder, "position", home, 0.18)
	await tween.finished


func _finish(outcome: String) -> void:
	active_ring.visible = false
	target_ring.visible = false
	_show_buttons(false)
	turn_label.text = ""
	result_label.text = T.t("battle.victory") if outcome == "won" else T.t("battle.defeat")
	rules.events.append({"type": "victory" if outcome == "won" else "defeat"})
	_refresh_log()
	if outcome == "won":
		for line in Game.finish_battle_win():
			result_label.text += "\n" + line
		_refresh_labels()
	result_label.text += "\n" + damage_summary()
	result_panel.visible = true


# ---------- helpers ----------

# Battle log: the last 5 lines, leaving out "X's turn" lines to save space.
func _refresh_log() -> void:
	var shown := rules.events.filter(func(e): return e.type != "turn")
	history_label.text = "\n".join(BattleLog.format_log(shown.slice(-5), rules.names()))


# "Damage dealt: Frontier Scout 120, ..." for the heroes, from the battle log.
func damage_summary() -> String:
	var totals := BattleLog.summarise(rules.events)
	var parts: Array = []
	for u in rules.units:
		if u.team == "ally":
			parts.append("%s %d" % [u.name, totals.get(u.id, {"dealt": 0}).dealt])
	return T.t("battle.damageDealt", {"list": ", ".join(parts)})


func _unit(id: String) -> Dictionary:
	for u in rules.units:
		if u.id == id:
			return u
	return {}


func _pick_default_target() -> void:
	var t: Dictionary = _unit(target_id)
	if t.is_empty() or t.hp <= 0:
		target_id = rules.alive("enemy")[0].id
	_place_ring(target_ring, target_id)


func _place_ring(ring: MeshInstance3D, id: String) -> void:
	var p: Vector3 = bodies[id].position
	ring.position = Vector3(p.x, 0.05, p.z)
	ring.visible = true


func _show_buttons(on: bool) -> void:
	basic_button.visible = on
	special_button.visible = on
	if not on or actor.is_empty():
		return
	basic_button.text = rules.abilities["basic"].name
	var special: Dictionary = rules.abilities[actor.special]
	special_button.text = special.name
	special_button.disabled = actor.cooldown > 0
	if actor.cooldown > 0:
		special_button.text += T.t("battle.cooldown", {"turns": actor.cooldown})


func _refresh_labels() -> void:
	for u in rules.units:
		var label: Label3D = labels[u.id]
		if u.hp <= 0:
			label.text = T.t("unit.defeated", {"name": u.name})
			label.modulate = Color(0.6, 0.6, 0.6)
			continue
		var title: String = u.name
		if u.team == "ally":
			title = T.t("unit.level", {"name": u.name, "level": Game.level_of(u.id)})
		label.text = T.t("unit.stats", {"name": title, "hp": u.hp, "maxHp": u.max_hp, "prot": u.protection,
			"meter": int(100.0 * u.turn_meter / BattleRules.TURN_METER_FULL)})
