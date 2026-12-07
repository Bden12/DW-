extends SceneTree
## Headless gameplay smoke test: a bot fights the test arena for ~60 simulated seconds,
## switching through a blade, an axe (with charge attacks) and a gun, and casting spells.
##   godot --headless --path . --script res://tests/smoke_arena.gd

var arena: Node
var frames := 0
var took_damage := false
var dot_ticks := 0
var charged := 0
var max_frames := 3700
var phase := ""
var burn_applied := false


func _initialize() -> void:
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _set_phase(name: String, family: String, relic_id: StringName) -> void:
	phase = name
	var player: PlayerController = arena.player
	for w in player.weapons:
		if w.family == family and w.grade == Enums.Grade.ALPHA:
			player.equip_weapon(w)
	for r in player.relics:
		if r.id == relic_id:
			player.relic = r


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	if frames == 2:
		player.damaged.connect(func(_w, r): took_damage = true)
		player.max_hp = 1.0e9
		player.hp = 1.0e9
		_set_phase("blade", "Longblade", &"echo_edge")
	if frames == 1200:
		_set_phase("axe", "Double-Head Axe", &"quake_brand")
	if frames == 2400:
		_set_phase("gun", "Handcannon", &"split_chamber")
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.damaged.is_connected(_on_enemy_damaged):
			e.damaged.connect(_on_enemy_damaged)

	var nearest: Node3D = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest:
		var to: Vector3 = nearest.global_position - player.global_position
		to.y = 0
		player.rotation.y = atan2(-to.x, -to.z)
		var want := 6.0 if player.weapon.ranged else 1.8
		if to.length() > want:
			player.global_position += to.normalized() * 0.12
		elif player._swing_cd <= 0.0:
			if phase == "axe" and frames % 2 == 0:
				player.charge_attack()
				charged += 1
			else:
				player.attack_once()
		if frames % 90 == 0:
			player.caster.mp = player.caster.max_mp
			player.cast(SliceContent.spell(&"ember_bolt"))
	# Deterministic DoT check: a sturdy, burning enemy should take tick damage.
	if frames >= 3000 and not burn_applied and nearest:
		burn_applied = true
		nearest.max_hp = 1.0e6
		nearest.hp = 1.0e6
		nearest.statuses.apply_from_hit(Enums.Status.BURN, 40.0)
	if frames == 3000:
		player.caster.mp = player.caster.max_mp
		player.cast(SliceContent.spell(&"minor_mend"))
	if frames >= max_frames:
		_report()
		return true
	return false


func _on_enemy_damaged(_who, result: Dictionary) -> void:
	if result.get("dot", false):
		dot_ticks += 1


func _report() -> void:
	var p: PlayerProgress = arena.progress
	var t := p.tech
	var ok := true
	var checks := {
		"waves spawned": arena.wave >= 2,
		"player levelled": p.level > 1,
		"slash tech gained (blade)": t.get_tech(Enums.WeaponType.SLASH) > 0.0,
		"blunt tech gained (axe)": t.get_tech(Enums.WeaponType.BLUNT) > 0.0,
		"shot tech gained (gun)": t.get_tech(Enums.WeaponType.SHOT) > 0.0,
		"cast tech gained (spells)": t.get_tech(Enums.WeaponType.CAST) > 0.0,
		"pierce tech untouched": t.get_tech(Enums.WeaponType.PIERCE) == 0.0,
		"charge attacks used": charged > 0,
		"damage-over-time ticked": dot_ticks > 0,
		"shards collected": p.shards_carried > 0,
		"enemies dealt damage": took_damage,
	}
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("wave %d, Lv %d, tech Slash %d / Blunt %d / Shot %d / Cast %d, DoT ticks %d, shards %d" % [
		arena.wave, p.level, t.display(Enums.WeaponType.SLASH), t.display(Enums.WeaponType.BLUNT),
		t.display(Enums.WeaponType.SHOT), t.display(Enums.WeaponType.CAST), dot_ticks, p.shards_carried])
	Engine.time_scale = 1.0
	quit(0 if ok else 1)
