extends TestCase
## Playtest 3 B2 (widened), step 287: every slot-2 relic (universal trigger relics) fires its rule when its
## trigger comes with the right context, and does nothing without it.

const FAR := Vector3(1400, 0, 1400)
const St := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _pc(r: RelicDef) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon("Longblade")
	pc.weapon_item = GearItem.of_weapon(pc.weapon)
	_root().add_child(pc)
	pc.model = null
	pc.global_position = FAR
	pc.hp = pc.max_hp * 0.4   # low: room to heal, and "under half HP" holds
	pc.build.clear_source(&"relic2")
	for rule in r.rules():
		pc.build.add_rule(rule)
	return pc


func _enemy(kind: String, at: Vector3, variant: int = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, variant, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	_root().add_child(e)
	e.global_position = at
	return e


func _free(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()


## The context a rule's conditions need (and the enemy shaped to match).
func _ctx(r: RelicDef, e: Enemy) -> Dictionary:
	var ctx := {"enemy": e, "result": {"damage": 100, "crit": false, "blocked": false}, "raw": 100}
	for c in r.rule.get("conds", []):
		match str(c.k):
			"enemy_has":
				e.apply_status(int(c.status), 0.0, true, 20.0)
			"enemy_hp_below":
				e.hp = e.max_hp * 0.1
			"status_is":
				ctx["status"] = int(c.status)
			"reaction_is":
				ctx["reaction"] = StringName(c.id)
				ctx["base"] = 100.0
	return ctx


## Fires the relic's trigger (up to its `every` count, and enough tries for a chance) until `done` is true.
func _fire_until(pc: PlayerController, r: RelicDef, ctx: Dictionary, done: Callable) -> bool:
	var trig = r.rule.trigger
	var t: StringName = StringName(trig[0] if trig is Array else trig)
	for i in 120:
		pc.build.fire(t, ctx)
		if done.call():
			return true
	return false


func test_every_slot2_relic_fires() -> void:
	var seen := 0
	for r in SliceContent.relics():
		if r.slot != 2:
			continue
		seen += 1
		var kind: String = r.rule.effect.kind
		var robot := false
		for c in r.rule.get("conds", []):
			robot = robot or str(c.k) == "robot"
		var pc := _pc(r)
		var e := _enemy("Sentry" if robot else "Gristlehop", FAR + Vector3(2, 0, 0),
			Enums.Variant.ELITE if r.rule.get("conds", []).any(func(c): return str(c.k) == "elite_or_boss") else Enums.Variant.NORMAL)
		var other := _enemy("Gristlehop", FAR + Vector3(4, 0, 0))
		var ctx := _ctx(r, e)
		var ok := false
		match kind:
			"damage_buff":
				ok = _fire_until(pc, r, ctx, func(): return pc.chip_dmg_t > 0.0)
			"heal":
				var h0 := pc.hp
				ok = _fire_until(pc, r, ctx, func(): return pc.hp > h0)
			"barrier":
				ok = _fire_until(pc, r, ctx, func(): return pc.barrier > 0.0)
			"buff_self":
				ok = _fire_until(pc, r, ctx, func(): return pc.statuses.has(int(r.rule.effect.status)))
			"mp":
				pc.caster.mp = 0.0
				ok = _fire_until(pc, r, ctx, func(): return pc.caster.mp > 0.0)
			"apply_status":
				var st := int(r.rule.effect.status)
				e.statuses.active.erase(st)
				ok = _fire_until(pc, r, ctx, func(): return e.statuses.has(st) or pc.last_reaction != &"")   # step 597: Breach Lens Exposes a Burning enemy: an Immolate
			"chain_status":
				ok = _fire_until(pc, r, ctx, func(): return other.statuses.has(int(r.rule.effect.status)))
			"nova":
				ok = _fire_until(pc, r, ctx, func(): return other.hp < other.max_hp and other.statuses.has(int(r.rule.effect.status)))
			"reaction_blast":
				ok = _fire_until(pc, r, ctx, func(): return e.hp < e.max_hp)
			"scrap_wreck":
				var s0 := pc.progress.shards_carried
				ok = _fire_until(pc, r, ctx, func(): return pc.progress.shards_carried > s0)
			"extra_strike":
				# The ring lands after a delay; check the rule reaches it, then the ring itself.
				var hit := {"v": false}   # a lambda copies plain locals
				pc.build.fired.connect(func(_t, _c): hit.v = true)
				ok = _fire_until(pc, r, ctx, func(): return hit.v and pc.build.conditions_hold(r.rule.get("conds", []), ctx))
				var hp0 := e.hp
				pc.extra_strike_now(e, null, {"damage": 100, "crit": false, "blocked": false}, float(r.power))
				ok = ok and e.hp < hp0
			"wager_relic":   # step 736: a charged blow, or an Elite's death
				ctx["charged"] = true
				var w := pc.wager_relics
				ok = _fire_until(pc, r, ctx, func(): return w.crowned() or is_instance_valid(w.shadow) or w.live_storms() > 0)
				w.reset()
			_:
				check(false, "%s: no test for effect kind %s" % [r.id, kind])
				ok = true
		check(ok, "%s (%s on %s) did not fire" % [r.id, kind, r.rule.trigger])
		_free([pc, e, other])
	check(seen >= 20, "walked the slot-2 relics (%d)" % seen)


func test_conditions_gate_the_rule() -> void:
	# Mire Heart needs a Poisoned enemy; Brood Fang an Elite; Drowned Crown under half HP.
	for id in [&"mire_heart", &"brood_fang", &"drowned_crown"]:
		var r: RelicDef
		for x in SliceContent.relics():
			if x.id == id:
				r = x
		var pc := _pc(r)
		var e := _enemy("Gristlehop", FAR + Vector3(2, 0, 0))
		var plain := {"enemy": e, "result": {"damage": 10, "blocked": false}}
		if id == &"drowned_crown":
			pc.hp = pc.max_hp
		check(not pc.build.conditions_hold(r.rule.get("conds", []), plain), "%s: no effect without its condition" % id)
		_free([pc, e])
