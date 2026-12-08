extends SceneTree
## Headless gameplay smoke test. A bot shops at camp (armor, chip, disk) and opens every menu,
## walks north, fights through Room A (2 waves) and Room B (3 waves) cycling blade → axe
## (charging) → gun and casting, collects the loot on the floor, uses an HP Disk and a Gate
## Disk, spends shards at the Shardkeeper, then runs deterministic checks on the Hexlantern
## ward, Super Elite summons and Volatile.
##   godot --headless --path . --script res://tests/smoke_arena.gd

const MAX_FRAMES := 12000

var arena: Node
var frames := 0
var phase := "camp"
var phase_frame := 0
var phase_time := 0.0
var took_damage := false
var charged := 0
var saw_sealed_gates := false
var saw_camera_frame := false
var gates_open_after_clear := false
var elite_with_traits := false
var ward_applied := false
var summons := 0
var volatile_hits := 0
var _weapon_cycle := 0
var _ward_target: Enemy
var _super: Enemy
var _volatile: Enemy
var _summon_count_before := 0
var immortal := true
var shopped := false
var gear_boost := false
var menus_built := false
var items_before := 0
var items_picked := 0
var shards_from_pickups := false
var disk_healed := false
var gated_home := false
var stat_bought := false
var _gate_frame := -1
var _swings := 0


func _initialize() -> void:
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	phase_frame += 1
	phase_time += delta
	var player: PlayerController = arena.player
	if frames == 2:
		player.damaged.connect(_on_player_damaged)
	# The bot is immortal (levelling recomputes max HP, so top it up every frame).
	if immortal:
		player.max_hp = 1.0e9
		player.hp = 1.0e9
	match phase:
		"camp":
			_camp_phase(player)
		"loot":
			_loot_phase(player)
		"disks":
			_disk_phase(player)
		"rooms":
			_rooms_phase(player)
		"ward":
			_ward_phase(player)
		"summon":
			_summon_phase(player)
		"volatile":
			_volatile_phase(player)
		"done":
			_report()
			return true
	if frames >= MAX_FRAMES:
		print("timed out in phase ", phase, " player ", player.global_position)
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			print("  left: ", e.kind, " v", e.variant, " ", e.global_position, " hp ", e.hp, "/", e.max_hp, " dead ", e.is_dead(), " traits ", e.traits, " groups ", e.get_groups())
		print("  weapon ", player.weapon.family, " cd ", player._swing_cd, " lock ", player._cast_lock, " dead ", player.is_dead(), " rot ", player.rotation)
		for r in arena.rooms:
			print("  room ", r.room_id, " state ", r.logic.state, " pending ", r._pending)
		_report()
		return true
	return false


func _on_player_damaged(_w, _r) -> void:
	took_damage = true
	if phase == "volatile":
		volatile_hits += 1


# --- Phase 1: fight through the rooms -------------------------------------------------------

func _rooms_phase(player: PlayerController) -> void:
	var rooms: Array = arena.rooms
	for r in rooms:
		if r.is_sealed():
			if r.gates_closed():
				saw_sealed_gates = true
			if arena.rig._framing:
				saw_camera_frame = true
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e.variant >= Enums.Variant.ELITE and not e.traits.is_empty():
			elite_with_traits = true
	# Cycle weapons every 900 frames: blade, axe (with charge attacks), gun.
	if frames % 900 == 1:
		var fam: String = ["Longblade", "Double-Head Axe", "Handcannon"][_weapon_cycle % 3]
		_weapon_cycle += 1
		for g in player.progress.inventory.weapons():
			if g.weapon.family == fam and g.weapon.grade == Enums.Grade.ALPHA:
				player.equip_weapon(g)
	var nearest := _nearest_enemy(player)
	if nearest:
		_fight(player, nearest)
		return
	var next: AmbushRoom = null
	for r in rooms:
		if r.logic.state != AmbushRoomState.State.CLEARED:
			next = r
			break
	if next == null:
		await_frames_then("loot")
		gates_open_after_clear = not rooms[0].gates_closed() and not rooms[1].gates_closed()
		return
	if not next.is_sealed():
		# Every doorway is on the x = 0 line: line up with it before heading north.
		if absf(player.global_position.x) > 0.8 and absf(player.global_position.z - next.global_position.z) > 3.0:
			_walk_to(player, Vector3(0, 0, player.global_position.z))
		else:
			_walk_to(player, next.global_position)


func _nearest_enemy(player: Node3D) -> Node3D:
	var nearest: Node3D = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	return nearest


func _walk_to(player: Node3D, p: Vector3) -> void:
	var to := p - player.global_position
	to.y = 0
	if to.length() > 0.3:
		player.global_position += to.normalized() * minf(0.15, to.length())


func _fight(player: PlayerController, target: Node3D) -> void:
	var to: Vector3 = target.global_position - player.global_position
	to.y = 0
	player.rotation.y = atan2(-to.x, -to.z)
	var want := 6.0 if player.weapon.ranged else 1.8
	if to.length() > want:
		player.global_position += to.normalized() * 0.12
	elif player._swing_cd <= 0.0:
		_swings += 1
		if player.weapon.family == "Double-Head Axe" and _swings % 2 == 0:
			player.charge_attack()
			charged += 1
		else:
			player.attack_once()
	if frames % 90 == 0:
		player.caster.mp = player.caster.max_mp
		player.cast(SliceContent.spell(&"ember_bolt"))


func await_frames_then(next_phase: String) -> void:
	phase = next_phase
	phase_frame = 0
	phase_time = 0.0


# --- Phase 0: shop at camp and open every menu ----------------------------------------------

func _camp_phase(player: PlayerController) -> void:
	if phase_frame != 2:
		return
	var p := player.progress
	p.gold = 2000
	var def_before := player.stats.defense
	var str_before := player.stats.strength
	var ok := Shop.buy(p, _entry(arena.shops[&"armory"], "Bark Plate Alpha")) == "" \
		and Shop.buy(p, _entry(arena.shops[&"chip_shop"], "Power Chip Alpha")) == "" \
		and Shop.buy(p, _entry(arena.shops[&"disk_shop"], "HP Disk Alpha")) == ""
	shopped = ok and p.inventory.disk_count(&"hp_disk_a") == 4
	var core: GearItem = p.inventory.armor(ArmorDef.Slot.CORE)[0]
	player.toggle_armor(core)
	var c := p.inventory.take_chip(&"power_0")
	core.socket(c, 0)
	player.recompute_stats()
	gear_boost = player.stats.defense >= def_before + 18 and player.stats.strength >= str_before + 8
	# Every menu builds without errors (then closes again).
	var m: MenuScreen = arena.menu
	GameMenus.open_bag(m, player)
	var n := m._list.get_child_count()
	m.close()
	GameMenus.open_shop(m, player, arena.shops[&"arms_dealer"])
	m.close()
	GameMenus.open_shardkeeper(m, player)
	m.close()
	menus_built = n >= 7 and not arena.get_tree().paused
	await_frames_then("rooms")


func _entry(shop: Shop, item_name: String) -> Dictionary:
	for e in shop.entries:
		if e.name == item_name:
			return e
	return {}


# --- Loot on the floor ----------------------------------------------------------------------

func _loot_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		items_before = _bag_items(player)
		shards_from_pickups = player.progress.shards_carried > 0
	var item: Pickup = null
	for n in arena.get_children():
		if n is Pickup and n.kind == Pickup.Kind.ITEM and not n.is_queued_for_deletion():
			if item == null or n.global_position.distance_to(player.global_position) < item.global_position.distance_to(player.global_position):
				item = n
	if item and phase_time < 30.0:
		var to := item.global_position - player.global_position
		to.y = 0
		# Doorways are on x = 0: line up before crossing between rooms.
		if absf(to.z) > 6.0 and absf(player.global_position.x) > 0.8:
			_walk_to(player, Vector3(0, 0, player.global_position.z))
		else:
			_walk_to(player, item.global_position)
		return
	items_picked = _bag_items(player) - items_before
	await_frames_then("disks")


func _bag_items(player: PlayerController) -> int:
	var inv := player.progress.inventory
	var n := inv.gear.size()
	for id in inv.chip_counts:
		n += inv.chip_counts[id]
	for id in inv.disk_counts:
		n += inv.disk_counts[id]
	return n


# --- Disks and the Shardkeeper ----------------------------------------------------------------

func _disk_phase(player: PlayerController) -> void:
	var inv := player.progress.inventory
	if phase_frame == 1:
		immortal = false
		player.max_hp = 500.0
		player.hp = 10.0
		player.use_disk(inv.quick_slots.find(&"hp_disk_a"))
		disk_healed = player.hp > 400.0
		immortal = true
	# Disks share a 1 s cooldown, so wait before the Gate Disk.
	if phase_frame > 1 and phase_time > 1.2 and _gate_frame < 0:
		player.global_position = Vector3(0, 0.1, -5)
		player.use_disk(inv.quick_slots.find(&"gate_disk"))
		_gate_frame = phase_frame
	if _gate_frame > 0 and phase_frame == _gate_frame + 2:
		gated_home = player.global_position.distance_to(arena.CAMP_SPAWN) < 1.0 and inv.disk_count(&"gate_disk") == 0
		var p := player.progress
		var before := p.bought_stats.strength
		p.shards_carried = maxi(p.shards_carried, 100)
		stat_bought = Shardkeeper.buy_stat(p, Enums.Stat.STR) and p.bought_stats.strength == before + 1
		await_frames_then("ward")


# --- Phase 2: Hexlantern ward ---------------------------------------------------------------

func _ward_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		var hex: Enemy = arena.spawn_test_enemy("Hexlantern", Enums.Variant.NORMAL)
		_ward_target = arena.spawn_test_enemy("Gristlehop", Enums.Variant.NORMAL)
		_ward_target.global_position = hex.global_position + Vector3(1.5, 0, 0)
		hex._start_special()
	if is_instance_valid(_ward_target) and _ward_target.barrier > 0.0:
		ward_applied = true
	if phase_time > 2.0:
		_clear_enemies()
		await_frames_then("summon")


# --- Phase 3: Super Elite summons at half HP ------------------------------------------------

func _summon_phase(_player: PlayerController) -> void:
	if phase_frame == 1:
		_super = arena.spawn_test_enemy("Gristlehop", Enums.Variant.SUPER_ELITE)
		_super.shield = 0.0
		_summon_count_before = arena.get_tree().get_nodes_in_group("enemies").size()
	if phase_frame == 5:
		_super.receive({"damage": int(_super.max_hp * 0.6), "crit": false, "blocked": false})
	if phase_frame > 5 and phase_time > 0.5:
		summons = arena.get_tree().get_nodes_in_group("enemies").size() - _summon_count_before
		_clear_enemies()
		await_frames_then("volatile")


# --- Phase 4: Volatile explodes after death ---------------------------------------------------

func _volatile_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		_volatile = arena.spawn_test_enemy("Gristlehop", Enums.Variant.ELITE)
		_volatile.traits = [EliteTraits.Trait.VOLATILE]
		_volatile.shield = 0.0
		_volatile.set_physics_process(false)
		_volatile.global_position = player.global_position + Vector3(1.0, 0, 0)
	if phase_frame == 5:
		volatile_hits = 0
		_volatile.receive({"damage": int(_volatile.max_hp * 2), "crit": false, "blocked": false})
	if phase_frame > 5 and phase_time > 2.5:
		await_frames_then("done")


func _clear_enemies() -> void:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()


# --- Report --------------------------------------------------------------------------------

func _report() -> void:
	var p: PlayerProgress = arena.progress
	var t := p.tech
	var rooms: Array = arena.rooms
	var ok := true
	var checks := {
		"room A cleared": rooms[0].logic.state == AmbushRoomState.State.CLEARED,
		"room B cleared": rooms[1].logic.state == AmbushRoomState.State.CLEARED,
		"5 waves fought (2 + 3)": arena.wave == 5,
		"gates closed while sealed": saw_sealed_gates,
		"gates open after clearing": gates_open_after_clear,
		"camera framed the room": saw_camera_frame,
		"all 5 enemy kinds appeared": arena.kinds_seen.size() == 5,
		"guaranteed elite had a trait": elite_with_traits,
		"hexlantern ward gave a barrier": ward_applied,
		"super elite summoned 3 adds": summons == EliteTraits.SUPER_SUMMON_COUNT,
		"volatile blast hit the player": volatile_hits > 0,
		"weapons, charge and spells used": t.get_tech(Enums.WeaponType.SLASH) > 0 and t.get_tech(Enums.WeaponType.BLUNT) > 0 and charged > 0 and t.get_tech(Enums.WeaponType.CAST) > 0,
		"enemies dealt damage": took_damage,
		"player levelled": p.level > 1,
		"shops sold armor, chip and disk": shopped,
		"armor + chip raised DEF and STR": gear_boost,
		"bag, shop and keeper menus built": menus_built,
		"shards picked up from the floor": shards_from_pickups,
		"dropped items picked up": items_picked > 0,
		"HP disk healed": disk_healed,
		"gate disk returned to camp": gated_home,
		"shardkeeper sold a stat": stat_bought,
	}
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("items picked %d, bag %d gear, gold %d" % [items_picked, p.inventory.gear.size(), p.gold])
	print("frames %d, waves %d, kinds %s, Lv %d, tech Slash %d / Blunt %d / Shot %d / Cast %d, shards %d" % [
		frames, arena.wave, str(arena.kinds_seen.keys()), p.level, t.display(Enums.WeaponType.SLASH),
		t.display(Enums.WeaponType.BLUNT), t.display(Enums.WeaponType.SHOT), t.display(Enums.WeaponType.CAST),
		p.shards_carried])
	Engine.time_scale = 1.0
	quit(0 if ok else 1)
