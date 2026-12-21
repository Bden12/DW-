extends TestCase
## Playtest 3 B2 (widened): every slot-1 relic effect fires with a matching weapon, and does nothing with a
## mismatched one. Melee and shots resolve synchronously in tests (no model: no contact wait).

const FAR := Vector3(1200, 0, 1200)
const FAMILY := {Enums.WeaponType.SLASH: "Longblade", Enums.WeaponType.PIERCE: "Spear",
	Enums.WeaponType.BLUNT: "Honed Axe", Enums.WeaponType.CRUSH: "Warhammer",
	Enums.WeaponType.SHOT: "Handcannon", Enums.WeaponType.BLAST: "Launcher",
	Enums.WeaponType.FORCE: "Gauntlets"}


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _relic(id: StringName) -> RelicDef:
	for r in SliceContent.relics():
		if r.id == id:
			return r
	return null


func _pc(family: String, relic_id: StringName) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon(family)
	pc.weapon_item = GearItem.of_weapon(pc.weapon)
	_root().add_child(pc)
	pc.global_position = FAR
	pc.model = null   # no contact wait: blows resolve at once
	pc.relic = _relic(relic_id) if relic_id != &"" else null
	# Same rolls (variance, block, crit, stun) for every compared run, so only the relic differs: unseeded,
	# a block-free crit run without the relic could out-hit a blocked run with it (~1 in 100 pairs).
	pc.rng.seed = 338
	return pc


func _enemy(at: Vector3, hp_frac: float = 1.0) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0 * hp_frac
	_root().add_child(e)
	e.global_position = at
	return e


func _free(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()


func _projectiles() -> int:
	var n := 0
	for c in _root().get_children():
		if c is Projectile:
			n += 1
	return n


## Total HP lost by `ens` over one charged blow with `relic_id` (or none), three enemies ahead and one behind.
func _charge_damage(family: String, relic_id: StringName) -> float:
	var pc := _pc(family, relic_id)
	var f := pc.forward()
	var ens: Array = [_enemy(FAR + f * 1.6), _enemy(FAR + f * 3.0 + Vector3(1, 0, 0)),
		_enemy(FAR + f * 4.2), _enemy(FAR - f * 2.0)]
	pc.charge_attack()
	var lost := 0.0
	for e in ens:
		lost += 100000.0 - e.hp
	_free(ens + [pc])
	return lost


func test_every_slot1_relic_effect_fires() -> void:
	var seen := 0
	for r in SliceContent.relics():
		if r.slot != 1 or not FAMILY.has(r.weapon_type):
			continue
		seen += 1
		var fam: String = FAMILY[r.weapon_type]
		match r.effect:
			RelicDef.Effect.ECHO_FINISHER:
				var types: Array = [int(r.weapon_type)] + r.also_types   # Drumroll: axes and hammers
				for t in types:
					var pc := _pc(FAMILY[t], r.id)
					var e := _enemy(FAR + pc.forward() * 1.5)
					check(pc._relic_is(r.effect), "%s: active on %s" % [r.id, FAMILY[t]])
					check(pc._echo_blow(1.0 * r.power) and e.hp < e.max_hp, "%s: the echo blow lands on %s" % [r.id, FAMILY[t]])
					_free([pc, e])
			RelicDef.Effect.EXECUTE:
				var dmg := {}
				for rid in [r.id, &""]:
					var pc := _pc(fam, rid)
					var e := _enemy(FAR + pc.forward() * 1.5, 0.2)
					pc.weapon_strike(e, 1.0, false, true)
					dmg[rid] = e.hp
					_free([pc, e])
				check(dmg[r.id] < dmg[&""], "%s: the wounded take more with it (%s vs %s)" % [r.id, dmg[r.id], dmg[&""]])
			RelicDef.Effect.QUAKE_RING, RelicDef.Effect.CHAIN_ARC, RelicDef.Effect.VORTEX:
				check(_charge_damage(fam, r.id) > _charge_damage(fam, &""), "%s: the charged blow does more with it" % r.id)
			RelicDef.Effect.WIND_WAVE:
				var pc := _pc(fam, r.id)
				var p0 := _projectiles()
				pc.charge_attack()
				check(_projectiles() > p0, "%s: the charged blow sends a wave" % r.id)
				_free([pc])
			RelicDef.Effect.SPLIT_SHOT:
				var counts := {}
				for rid in [r.id, &""]:
					var pc := _pc(fam, rid)
					pc._shots_fired = r.every_n - 1   # the next shot is the Nth
					var p0 := _projectiles()
					pc.shoot()
					counts[rid] = _projectiles() - p0
					_free([pc])
				check(counts[r.id] > counts[&""], "%s: every %dth shot fires more (%s vs %s)" % [r.id, r.every_n, counts[r.id], counts[&""]])
			RelicDef.Effect.RICOCHET:
				var pc := _pc(fam, r.id)
				var a := _enemy(FAR + pc.forward() * 3.0)
				var b := _enemy(FAR + pc.forward() * 3.0 + Vector3(3, 0, 0))
				if r.weapon_type == Enums.WeaponType.BLAST:
					check(pc._hop_target(a.global_position, 1.5) != Vector3.INF, "%s: the burst finds a second target" % r.id)
				else:
					var p0 := _projectiles()
					pc._ricochet(a, 1.0 * r.power, r.every_n, [a])
					check(_projectiles() > p0, "%s: a round jumps on towards the next enemy" % r.id)
				_free([pc, a, b])
	check(seen >= 15, "walked the slot-1 relics (%d)" % seen)


func test_a_mismatched_weapon_gets_nothing() -> void:
	for r in SliceContent.relics():
		if r.slot != 1:
			continue
		var other: String = "Longblade" if r.weapon_type != Enums.WeaponType.SLASH else "Spear"
		var pc := _pc(other, &"")
		check(not r.active_for(pc.weapon), "%s: inactive on a %s" % [r.id, other])
		check(not pc.set_relic(r), "%s: cannot be equipped on a %s" % [r.id, other])
		_free([pc])
