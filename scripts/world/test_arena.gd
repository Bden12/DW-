extends Node3D
## Gray-box ambush test map (step 5):
##   Start hall → corridor → Room A (2 waves) → corridor → Room B (3 waves, a guaranteed Elite).
## Rooms seal when you step in and open when cleared; the camera pulls back to frame them.
## Dev keys: 1–4 spawn a Normal / Rare / Elite / Super Elite of a random kind next to you.

const ZONE_MIN := 1
const ZONE_MAX := 15
const ENEMY_KINDS := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern"]

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var loot := LootRoller.new()
var progress := PlayerProgress.new()
var player: PlayerController
var rig: CameraRig
var hud: Hud
var rooms: Array[AmbushRoom] = []
## Waves started across all rooms (used by tests).
var wave: int = 0
var kinds_seen: Dictionary = {}


func _ready() -> void:
	rng.randomize()
	_build_environment()
	_build_level()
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
	player.global_position = Vector3(0, 0.1, 21)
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
	hud.message("Head north. The rooms ahead are not empty.", 8.0)
	hud.message("Tab weapon · G relic · K cast · U swap spell · hold attack to charge · 1-4 spawn test enemies", 12.0)


func _process(_delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k >= KEY_1 and k <= KEY_4:
			spawn_test_enemy(ENEMY_KINDS[rng.randi() % ENEMY_KINDS.size()], k - KEY_1)


## Dev helper: drops one enemy of a given rank near the player.
func spawn_test_enemy(kind: String, v: int) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, Difficulty.enemy_level(ZONE_MIN, ZONE_MAX, progress.level, mode), v)
	add_child(e)
	var ang := rng.randf() * TAU
	e.global_position = player.global_position + Vector3(cos(ang), 0, sin(ang)) * 5.0
	_track_enemy(e)
	return e


# --- Level ------------------------------------------------------------------------------

func _build_level() -> void:
	# Start hall (safe), with a doorway north.
	LevelGeometry.floor_rect(self, Vector3(0, 0, 20), Vector2(12, 10))
	LevelGeometry.room_walls(self, Vector3(0, 0, 20), Vector2(12, 10), {"n": [0.0]})
	LevelGeometry.corridor(self, Vector3(0, 0, 15), Vector3(0, 0, 9))
	var a := _room(&"a", Vector3(0, 0, 0), Vector2(18, 18), {"s": [0.0], "n": [0.0]}, [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Mirebulb", "count": 1}],
		[{"kind": "Gristlehop", "count": 2}, {"kind": "Rustcarapace", "count": 1}, {"kind": "Stormwing", "count": 1}],
	])
	LevelGeometry.corridor(self, Vector3(0, 0, -9), Vector3(0, 0, -15))
	var b := _room(&"b", Vector3(0, 0, -26), Vector2(24, 22), {"s": [0.0]}, [
		[{"kind": "Gristlehop", "count": 3}, {"kind": "Stormwing", "count": 2}],
		[{"kind": "Rustcarapace", "count": 2}, {"kind": "Hexlantern", "count": 1}, {"kind": "Mirebulb", "count": 2}],
		[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Hexlantern", "count": 1}, {"kind": "Gristlehop", "count": 2}],
	])
	# Cover pillars in Room B.
	for p in [Vector3(-6, 1.5, -24), Vector3(6, 1.5, -29)]:
		LevelGeometry.box(self, p, Vector3(1.6, 3, 1.6), Color(0.42, 0.4, 0.45))
	_veins()
	rooms = [a, b]


func _room(id: StringName, center: Vector3, size: Vector2, doors: Dictionary, waves: Array) -> AmbushRoom:
	var r := AmbushRoom.new()
	r.room_id = id
	r.size = size
	r.doors = doors
	r.waves = waves
	r.zone_min = ZONE_MIN
	r.zone_max = ZONE_MAX
	r.mode = mode
	r.rng.seed = rng.randi()
	r.position = center
	add_child(r)
	r.sealed.connect(_on_room_sealed)
	r.wave_started.connect(_on_wave_started)
	r.cleared.connect(_on_room_cleared)
	r.enemy_spawned.connect(_track_enemy)
	return r


func _on_room_sealed(r: AmbushRoom) -> void:
	hud.banner("Ambush!")
	hud.message("The gates slam shut!", 3.0)
	rig.frame_room(r.global_position, r.size)


func _on_wave_started(_r: AmbushRoom, i: int, total: int) -> void:
	wave += 1
	hud.banner("")
	hud.message("Wave %d / %d" % [i + 1, total], 3.0)


func _on_room_cleared(_r: AmbushRoom) -> void:
	rig.clear_frame()
	var left := rooms.filter(func(x): return x.logic.state != AmbushRoomState.State.CLEARED).size()
	if left == 0:
		hud.banner("All ambush rooms cleared!\nPress R to run it again.")
	else:
		hud.message("Room cleared. The gates open.", 4.0)


# --- Rewards ----------------------------------------------------------------------------

func _track_enemy(e: Enemy) -> void:
	kinds_seen[e.kind] = true
	if not e.died.is_connected(_on_enemy_died):
		e.died.connect(_on_enemy_died)
	if not e.summoned.is_connected(_track_enemy):
		e.summoned.connect(_track_enemy)
	if e.variant != Enums.Variant.NORMAL:
		var traits := "" if e.traits.is_empty() else " (%s)" % EliteTraits.describe(e.traits)
		hud.message("A %s %s appears!%s" % [Enums.VARIANT_NAMES[e.variant], e.kind, traits], 5.0)


func _on_enemy_died(who: Combatant) -> void:
	var e := who as Enemy
	var xp := roundi(10 * e.level * e.reward_mult)
	progress.shards_carried += roundi(4 * e.level * e.reward_mult)
	progress.gold += roundi(3 * e.level * e.reward_mult)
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
	for d in loot.roll_drops(rng, VariantRoller.drop_key(e.variant), e.level, mode):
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


# --- Look ---------------------------------------------------------------------------------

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


## Aether veins: glowing strips on the floor for setting flavor.
func _veins() -> void:
	for i in 10:
		var vein := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.15, 0.02, rng.randf_range(3, 7))
		vein.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.1, 0.5, 0.6)
		m.emission_enabled = true
		m.emission = Color(0.2, 0.8, 0.95)
		m.emission_energy_multiplier = 0.6
		vein.material_override = m
		add_child(vein)
		var in_b := i >= 5
		vein.position = Vector3(rng.randf_range(-8, 8), 0.01,
			rng.randf_range(-34, -18) if in_b else rng.randf_range(-7, 7))
		vein.rotation.y = rng.randf() * PI
