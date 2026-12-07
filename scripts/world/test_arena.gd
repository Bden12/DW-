extends Node3D
## Step-3 gray-box arena: one sealed "ambush room" that sends waves at you.
## Shows the camera, movement, Longblade combo, tech gain, variants, telegraphs and rewards.

const ARENA_HALF := 16.0
const ZONE_MIN := 1
const ZONE_MAX := 15

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var loot := LootRoller.new()
var progress := PlayerProgress.new()
var player: PlayerController
var rig: CameraRig
var hud: Hud
var wave: int = 0
var _next_wave_in: float = 2.0


func _ready() -> void:
	rng.randomize()
	_build_environment()
	progress.player_id = 0
	progress.form_id = &"cindrel"
	player = PlayerController.new()
	player.setup(progress, SliceContent.cindrel(), SliceContent.weapon("Longblade"))
	# Test loadout: every slice family at Alpha, plus higher Longblade grades to show tech gating.
	player.weapons.clear()
	for fam in SliceContent.FAMILIES:
		player.weapons.append(SliceContent.weapon(fam))
	player.weapons.insert(1, SliceContent.weapon("Longblade", Enums.Grade.BETA))
	player.weapons.insert(2, SliceContent.weapon("Longblade", Enums.Grade.GAMMA))
	player.weapon = player.weapons[0]
	player.relics = SliceContent.relics()
	player.relic = player.relics[0]
	add_child(player)
	player.global_position = Vector3(0, 0.1, 4)
	player.weapon_hit.connect(_on_weapon_hit)
	player.died.connect(_on_player_died)
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	rig.global_position = player.global_position
	player.camera_rig = rig
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	player.notify.connect(func(t): hud.message(t, 5.0))
	hud.message("The gates seal. Survive the waves!")
	hud.message("Tab: next weapon · G: next relic · K: cast · U: swap spell · hold attack to charge", 12.0)


func _process(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
		return
	if get_tree().get_nodes_in_group("enemies").is_empty() and not player.is_dead():
		_next_wave_in -= delta
		if _next_wave_in <= 0.0:
			_spawn_wave()
			_next_wave_in = 3.0


func _spawn_wave() -> void:
	wave += 1
	hud.banner("")
	hud.message("Wave %d!" % wave, 3.0)
	var count := 3 + wave
	var lv := Difficulty.enemy_level(ZONE_MIN, ZONE_MAX, progress.level, mode)
	for i in count:
		var kind := "Rustcarapace" if rng.randf() < 0.25 else "Gristlehop"
		var v := VariantRoller.roll(rng, mode)
		var e := Enemy.new()
		e.setup(kind, lv, v)
		e.target = player
		e.rng.seed = rng.randi()
		add_child(e)
		var ang := rng.randf() * TAU
		var r := rng.randf_range(8.0, ARENA_HALF - 2.0)
		var pos := player.global_position + Vector3(cos(ang), 0, sin(ang)) * r
		e.global_position = Vector3(clampf(pos.x, -ARENA_HALF + 2, ARENA_HALF - 2), 0.1,
			clampf(pos.z, -ARENA_HALF + 2, ARENA_HALF - 2))
		e.died.connect(_on_enemy_died)
		if v != Enums.Variant.NORMAL:
			hud.message("A %s %s appears!" % [Enums.VARIANT_NAMES[v], kind], 4.0)


func _on_weapon_hit(_target: Combatant, _result: Dictionary, _gained: float) -> void:
	pass


func _on_enemy_died(who: Combatant) -> void:
	var e := who as Enemy
	var xp := roundi(10 * e.level * e.reward_mult)
	var shards := roundi(4 * e.level * e.reward_mult)
	var gold := roundi(3 * e.level * e.reward_mult)
	progress.shards_carried += shards
	progress.gold += gold
	var st := {"level": progress.level, "xp": progress.xp}
	var ups := Leveling.add_xp(st, xp)
	progress.level = st.level
	progress.xp = st.xp
	if ups > 0:
		player.recompute_stats(true)
		hud.message("Level up! Lv %d" % progress.level, 4.0)
		player.popup_text("LEVEL UP", Color(0.5, 1.0, 0.5))
	if e.variant >= Enums.Variant.ELITE:
		progress.add_kill(&"elite" if e.variant == Enums.Variant.ELITE else &"super_elite")
	var source := VariantRoller.drop_key(e.variant)
	for d in loot.roll_drops(rng, source, e.level, mode):
		var fam: String = SliceContent.FAMILIES[rng.randi() % SliceContent.FAMILIES.size()]
		var w := SliceContent.weapon(fam, d.grade)
		var prime := "Prime " if d.prime else ""
		hud.message("Drop: %s %s%s  [%d chip slots]" % [Enums.RARITY_NAMES[d.rarity], prime,
			w.display_name(), d.chip_slots], 6.0)


func _on_player_died(_who: Combatant) -> void:
	player.statuses.active.clear()
	var lost := Shardkeeper.ko_loss(progress.shards_carried)
	progress.shards_carried -= lost
	hud.banner("Knocked out!  Lost %d shards.\nPress R to restart." % lost)


func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)
	_box(Vector3(0, -0.5, 0), Vector3(ARENA_HALF * 2, 1, ARENA_HALF * 2), Color(0.27, 0.33, 0.25))
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var size := Vector3(1, 2.5, ARENA_HALF * 2) if side.x != 0 else Vector3(ARENA_HALF * 2, 2.5, 1)
		_box(side * (ARENA_HALF + 0.5) + Vector3(0, 1.25, 0), size, Color(0.35, 0.33, 0.3))
	for p in [Vector3(-7, 1.5, -6), Vector3(7, 1.5, -5), Vector3(-6, 1.5, 7), Vector3(8, 1.5, 8)]:
		_box(p, Vector3(1.6, 3, 1.6), Color(0.42, 0.4, 0.45))
	# Aether veins: glowing strips for setting flavor.
	for i in 6:
		var vein := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.15, 0.02, rng.randf_range(4, 9))
		vein.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.1, 0.5, 0.6)
		m.emission_enabled = true
		m.emission = Color(0.2, 0.8, 0.95)
		m.emission_energy_multiplier = 0.6
		vein.material_override = m
		add_child(vein)
		vein.position = Vector3(rng.randf_range(-12, 12), 0.01, rng.randf_range(-12, 12))
		vein.rotation.y = rng.randf() * PI


func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	body.position = pos
