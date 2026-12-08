extends Node3D
## Gray-box test map (steps 5–6):
##   Frontier Camp (shops + Shardkeeper) → corridor → Room A (2 waves) → corridor → Room B (3 waves,
##   a guaranteed Elite). Rooms seal when you step in and open when cleared. Enemies drop shards,
##   gold and items as pickups. I / Start opens the bag; F / A talks to a stall.
## Dev keys: F1–F4 spawn a Normal / Rare / Elite / Super Elite of a random kind next to you.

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
var menu: MenuScreen
var vendors: Array[Vendor] = []
var shops: Dictionary = {}
const CAMP_SPAWN := Vector3(0, 0.1, 21)


func _ready() -> void:
	rng.randomize()
	_build_environment()
	_build_level()
	progress.player_id = 0
	progress.form_id = &"cindrel"
	SliceContent.starter_kit(progress)
	player = PlayerController.new()
	player.relics = SliceContent.relics()
	player.setup(progress, SliceContent.cindrel())
	add_child(player)
	player.global_position = CAMP_SPAWN
	player.died.connect(_on_player_died)
	player.menu_requested.connect(_on_menu_requested)
	player.interact_requested.connect(_on_interact)
	player.gate_requested.connect(_on_gate_requested)
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	rig.global_position = player.global_position
	player.camera_rig = rig
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	player.notify.connect(func(t): hud.message(t, 5.0))
	hud.prompt_source = _prompt
	menu = MenuScreen.new()
	add_child(menu)
	hud.message("Frontier Camp. Gear up at the stalls (F), check your bag (I), then head north.", 10.0)


func _process(_delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k >= KEY_F1 and k <= KEY_F4:
			spawn_test_enemy(ENEMY_KINDS[rng.randi() % ENEMY_KINDS.size()], k - KEY_F1)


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
	# Frontier Camp (safe): shop stalls and the Shardkeeper, with a doorway north.
	LevelGeometry.floor_rect(self, Vector3(0, 0, 21), Vector2(22, 12))
	LevelGeometry.room_walls(self, Vector3(0, 0, 21), Vector2(22, 12), {"n": [0.0]})
	_build_camp()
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


func _build_camp() -> void:
	shops = {&"disk_shop": Shop.disk_shop(), &"chip_shop": Shop.chip_shop(),
		&"armory": Shop.armory(), &"arms_dealer": Shop.arms_dealer()}
	var stalls := [
		[&"shardkeeper", "Shardkeeper", Color(0.3, 0.8, 0.9), Vector3(0, 0, 25.5), 0.0],
		[&"disk_shop", "Disk Shop", Color(0.4, 0.8, 0.4), Vector3(-8.5, 0, 24), PI / 2],
		[&"chip_shop", "Chip Shop", Color(0.4, 0.9, 0.8), Vector3(-8.5, 0, 18.5), PI / 2],
		[&"armory", "Armory", Color(0.75, 0.6, 0.4), Vector3(8.5, 0, 24), -PI / 2],
		[&"arms_dealer", "Arms Dealer", Color(0.85, 0.45, 0.35), Vector3(8.5, 0, 18.5), -PI / 2],
	]
	for st in stalls:
		var v := Vendor.new()
		v.vendor_id = st[0]
		v.display_name = st[1]
		v.color = st[2]
		v.position = st[3]
		v.rotation.y = st[4]
		add_child(v)
		vendors.append(v)


func _near_vendor(p: Node3D) -> Vendor:
	for v in vendors:
		if v.in_range(p):
			return v
	return null


func _prompt() -> String:
	if menu.is_open() or not is_instance_valid(player):
		return ""
	var v := _near_vendor(player)
	return "F / A: talk to %s" % v.display_name if v else ""


func _on_menu_requested(p: PlayerController) -> void:
	if not menu.is_open() and not p.is_dead():
		GameMenus.open_bag(menu, p)


func _on_interact(p: PlayerController) -> void:
	var v := _near_vendor(p)
	if v == null or menu.is_open() or p.is_dead():
		return
	if v.vendor_id == &"shardkeeper":
		GameMenus.open_shardkeeper(menu, p)
	else:
		GameMenus.open_shop(menu, p, shops[v.vendor_id])


func _on_gate_requested(p: PlayerController) -> void:
	for r in rooms:
		if r.is_sealed():
			hud.message("The ambush seal blocks the Gate Disk!", 3.0)
			return
	p.progress.inventory.take_disk(&"gate_disk")
	p.global_position = CAMP_SPAWN
	p.velocity = Vector3.ZERO
	rig.clear_frame()
	rig.global_position = CAMP_SPAWN
	hud.message("The Gate Disk carries you back to camp.", 4.0)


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
	_drop_currency(e.global_position, roundi(4 * e.level * e.reward_mult), roundi(3 * e.level * e.reward_mult))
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
		drop_item(e.global_position, LootFactory.make(rng, d, mode))


## Shards split into a few crystals; gold is one coin pile.
func _drop_currency(at: Vector3, shards: int, gold: int) -> void:
	var pieces := clampi(shards / 6 + 1, 1, 6)
	for i in pieces:
		var n := shards / pieces + (1 if i < shards % pieces else 0)
		Pickup.spawn(self, at, Pickup.Kind.SHARDS, n, {}, func(p): return _collect_shards(p, n), rng)
	if gold > 0:
		Pickup.spawn(self, at, Pickup.Kind.GOLD, gold, {}, func(p): return _collect_gold(p, gold), rng)


func _collect_gold(p: PlayerController, n: int) -> bool:
	p.progress.gold += n
	return true


func _collect_shards(p: PlayerController, n: int) -> bool:
	p.progress.shards_carried += n
	return true


## Drops an item (from LootFactory.make) on the floor.
func drop_item(at: Vector3, item: Dictionary) -> Pickup:
	return Pickup.spawn(self, at, Pickup.Kind.ITEM, 1, item, func(p): return _collect_item(p, item), rng)


func _collect_item(p: PlayerController, item: Dictionary) -> bool:
	var inv := p.progress.inventory
	match item.type:
		"gear":
			if not inv.add_gear(item.item):
				hud.message("Bag full! (%d / %d) Sell something at camp." % [inv.gear.size(), Tuning.BAG_SIZE], 3.0)
				return false
			var g: GearItem = item.item
			hud.message("Picked up %s  [%d chip slots]" % [g.full_name(), g.chip_slots], 6.0)
		"chip":
			inv.add_chip(item.item)
			hud.message("Picked up %s" % item.name, 5.0)
		"disk":
			inv.add_disk(item.item)
			hud.message("Picked up %s" % item.name, 4.0)
	return true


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
