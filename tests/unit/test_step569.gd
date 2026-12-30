extends TestCase
## Step 569 (revision 1, V2): the other five combos and the two ground reactions have moments of their own
## (ComboFx), and an enemy your weapon or a ready spell would set off shows a quiet "primed" gem.

var MOMENTS := {&"conduct": ConductFx, &"blight": BlightFx, &"sunder": SunderFx, &"arc_bleed": ArcBleedFx,
	&"overload": OverloadFx, &"cauterize": CauterizeFx, &"septic": SepticFx, &"rupture": RuptureFx, &"immolate": ImmolateFx,
	&"frostbite": FrostbiteFx, &"exsanguinate": ExsanguinateFx,
	&"slag": SlagFx, &"black_ice": BlackIceFx, &"deep_freeze": DeepFreezeFx,
	&"brittle": BrittleFx, &"neurotoxin": NeurotoxinFx, &"short_out": ShortOutFx,
	&"lightning_rod": LightningRodFx, &"wither": WitherFx, &"blister": BlisterFx}


func _world() -> Node3D:
	var r := Node3D.new()
	tree.root.add_child(r)
	own(r)
	ImpactFeel.reset()
	return r


func _mk(r: Node3D, kind: String, at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.can_leash = false
	r.add_child(e)
	e.global_position = at
	return e


func _player(r: Node3D) -> PlayerController:
	var pl := PlayerController.new()
	r.add_child(pl)
	if pl.build == null:
		pl.build = BuildEvents.new(pl)
	pl.hp = 100.0   # not set up as a real one: alive and in the party is all the primed look needs
	pl.add_to_group("players")
	pl.global_position = Vector3(0, 0, 9)
	return pl


func _moment(r: Node3D) -> ComboFx:
	for n in r.get_children():
		if n is ComboFx and not n.is_queued_for_deletion():
			return n
	return null


func _run_for(fx: ComboFx, seconds: float) -> void:
	var at := 0.0
	while at < seconds and not fx.is_queued_for_deletion():
		fx.step(1.0 / 60.0)
		at += 1.0 / 60.0


func _done() -> void:
	ImpactFeel._resume(ImpactFeel._pauses)


## Looks only: the same damage and statuses land, at once, whether the moments are on or off; each combo has its own.
func test_every_combo_has_its_moment_and_damage_is_unchanged() -> void:
	for id: StringName in MOMENTS:
		var lost := []
		for on in [true, false]:
			FxKit.enabled = on
			var r := _world()
			var pl := _player(r)
			var target := _mk(r, "Gristlehop", Vector3.ZERO)
			var close := _mk(r, "Gristlehop", Vector3(2, 0, 0))
			var wide := _mk(r, "Gristlehop", Vector3(-3.5, 0, 0))
			close.apply_status(Enums.Status.CHILL)
			var was := [target.hp, close.hp, wide.hp]
			Reactions.run(pl, target, id, 8.0)
			lost.append([was[0] - target.hp, was[1] - close.hp, was[2] - wide.hp, close.statuses.has(Enums.Status.BLEED),
				close.statuses.has(Enums.Status.BURN)])
			var fx := _moment(r)
			eq(fx != null, on, "%s: a moment only when effects are on" % id)
			if fx != null:
				check(is_instance_of(fx, MOMENTS[id]), "%s: its own" % id)
				fx.set_process(false)
				_run_for(fx, fx.life + 0.1)
				check(fx.is_queued_for_deletion(), "%s: gone at the end" % id)
			_done()
			r.free()
		FxKit.enabled = true
		eq(lost[0], lost[1], "%s: unchanged" % id)


func test_each_kill_breaks_apart_but_a_death_blast_keeps_its_corpse() -> void:
	for id: StringName in MOMENTS:
		for kind in ["Gristlehop", "Rustcarapace"]:
			var r := _world()
			var pl := _player(r)
			var target := _mk(r, kind, Vector3.ZERO)
			var model: Node3D = target.model
			target.hp = 1.0
			Reactions.run(pl, target, id, 50.0)
			var fx := _moment(r)
			fx.set_process(false)
			_run_for(fx, 0.7)
			var breaks: bool = kind == "Gristlehop"
			eq(not fx.debris.parts.is_empty(), breaks, "%s: %s breaks apart" % [id, kind])
			eq(model.visible, not breaks, "%s: %s's corpse is hidden only if it broke" % [id, kind])
			_done()
			r.free()


func test_a_boss_is_struck_not_broken() -> void:
	for id: StringName in MOMENTS:
		var r := _world()
		var pl := _player(r)
		var boss := _mk(r, "Thornwarden", Vector3.ZERO)
		boss.hp = 1.0
		Reactions.run(pl, boss, id, 50.0)
		var fx := _moment(r)
		fx.set_process(false)
		_run_for(fx, 0.7)
		check(fx.debris.parts.is_empty(), "%s: nothing breaks off a boss" % id)
		var skins := fx._skins.duplicate()
		fx.free()
		for s in skins:
			check(not is_instance_valid(s) or s.is_queued_for_deletion(), "%s: no skin left on it" % id)
		_done()


func test_arc_bleed_leaps_are_capped_and_a_beat_apart() -> void:
	var r := _world()
	var pl := _player(r)
	var target := _mk(r, "Gristlehop", Vector3.ZERO)
	for i in 8:
		_mk(r, "Gristlehop", Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 2.5)
	Reactions.run(pl, target, &"arc_bleed", 4.0)
	var fx := _moment(r)
	var lands: Array = fx._events.filter(func(e): return (e.run as Callable).get_method() == &"_land").map(func(e): return e.t)
	eq(lands.size(), ArcBleedFx.LEAPS_MAX, "no more than the rhythm can hold")
	for i in range(1, lands.size()):
		near(lands[i] - lands[i - 1], ArcBleedFx.LEAP_GAP, 0.001, "one beat apart")
	_done()


func test_exsanguinate_streams_to_whoever_set_it_off_even_if_they_move() -> void:
	var r := _world()
	var pl := _player(r)
	var target := _mk(r, "Gristlehop", Vector3.ZERO)
	Reactions.run(pl, target, &"exsanguinate", 4.0)
	var fx := _moment(r) as ExsanguinateFx
	fx.set_process(false)
	near(fx._drinker().z, 9.0, 0.01, "to the player")
	pl.global_position = Vector3(5, 0, 0)
	near(fx._drinker().x, 5.0, 0.01, "and after them")
	pl.free()
	near(fx._drinker().x, 5.0, 0.01, "their last place if they are gone")
	_run_for(fx, fx.life + 0.1)
	check(fx.is_queued_for_deletion(), "and it still ends")
	_done()


func test_brittle_strikes_harder_on_a_reeling_enemy_and_looks_it() -> void:
	var lost := []
	for reeling in [false, true]:
		var r := _world()
		var e := _mk(r, "Gristlehop", Vector3.ZERO)
		e.max_hp = 100000.0
		e.hp = e.max_hp
		if reeling:
			e.stun(2.0)
		check(e.is_stunned() == reeling, "set up")
		Reactions.run(_player(r), e, &"brittle", 40.0)
		check((_moment(r) as BrittleFx).strong == reeling, "the cut is bolder only when it hit harder")
		lost.append(e.max_hp - e.hp)
		_done()
	check(lost[1] > lost[0], "and it did hit harder")


func test_frostbite_holds_as_long_as_the_bind() -> void:
	var r := _world()
	var pl := _player(r)
	Reactions.run(pl, _mk(r, "Gristlehop", Vector3.ZERO), &"frostbite", 4.0)
	near((_moment(r) as FrostbiteFx)._hold_for, float(Tuning.REACTIONS[&"frostbite"].secs), 0.001, "the ice says how long")
	_done()


func test_overload_throws_a_robots_plates() -> void:
	var r := _world()
	var pl := _player(r)
	var robot := _mk(r, "Bulwark", Vector3.ZERO)
	check(RobotRules.plates_left(robot) > 0, "plated")
	Reactions.run(pl, robot, &"overload", 4.0)
	var fx := _moment(r) as OverloadFx
	fx.set_process(false)
	_run_for(fx, OverloadFx.BLAST_AT + 0.05)
	check(not fx._plates.chunks.is_empty(), "its lost plates fly")
	_done()


func _field(r: Node3D, at: Vector3, kind: Enums.Status) -> FieldEffect:
	var f := FieldEffect.place(r, null, at, kind, 2.2, 1.0, 8.0, 4.0)
	f.set_process(false)
	return f


func test_flashfire_keeps_its_warning_and_gets_its_moment_when_it_lands() -> void:
	var r := _world()
	var e := _mk(r, "Gristlehop", Vector3(0.5, 0, 0))
	e.hp = 1.0
	var model: Node3D = e.model
	var t := GroupTactics.react("flashfire", _field(r, Vector3(-1, 0, 0), Enums.Status.BURN),
		_field(r, Vector3(1, 0, 0), Enums.Status.POISON))
	near(t.duration, GroupTactics.REACT_WARN, 0.001, "the warning is as long as it was")
	check(t.has_meta(&"no_parry") and _moment(r) == null, "nothing before it lands")
	t.set_process(false)
	t.landed.emit(t.global_position, t.radius)
	var fx := _moment(r) as GroundReactionFx
	check(fx != null and e.is_dead(), "the blast, its damage and its moment")
	fx.set_process(false)
	_run_for(fx, 0.4)
	check(not model.visible and not fx.debris.parts.is_empty(), "a kill burns to ash")
	_done()


func test_steam_puts_both_fields_out_with_a_moment_and_no_warning() -> void:
	var r := _world()
	var f := _field(r, Vector3(-1, 0, 0), Enums.Status.BURN)
	var g := _field(r, Vector3(1, 0, 0), Enums.Status.CHILL)
	check(GroupTactics.react("steam", f, g) == null, "no circle")
	check(_moment(r) is GroundReactionFx, "its moment")
	check(f.phase == FieldEffect.Phase.FADE and g.phase == FieldEffect.Phase.FADE, "both end")
	near(Engine.time_scale, 1.0, 0.0001, "nothing hit, so no hit pause")


func _primed(r: Node3D) -> Array:
	return r.get_tree().get_nodes_in_group(StatusFx.PRIMED_GROUP).filter(func(n): return not n.is_queued_for_deletion() and n.name == "Primed")


func _burning_weapon(pl: PlayerController) -> void:
	pl.build.clear_source(&"family")
	pl.build.add_rule({"trigger": BuildEvents.HIT, "chance": 0.2, "conds": [], "source": &"family",
		"effect": {"kind": "apply_status", "status": Enums.Status.BURN}})


func test_primed_marks_at_most_three_and_only_what_you_can_set_off() -> void:
	var r := _world()
	var pl := _player(r)
	pl.global_position = Vector3.ZERO
	pl.caster.slots.clear()
	_burning_weapon(pl)
	check(Enums.Status.BURN in StatusFx.combo_kinds(pl), "the weapon's status")
	var chilled: Array = []
	for i in 5:
		var e := _mk(r, "Gristlehop", Vector3(i + 1, 0, 0))
		e.apply_status(Enums.Status.CHILL)
		chilled.append(e)
	var bleeding := _mk(r, "Gristlehop", Vector3(0.5, 0, 0))
	bleeding.apply_status(Enums.Status.BURN)   # Burn sets nothing off with itself (with Bleed it does since step 597)
	Reactions.clock_override = 100.0
	StatusFx.sync_primed(tree)
	eq(_primed(r).size(), StatusFx.PRIMED_MAX, "three at once")
	for n in _primed(r):
		check(chilled.slice(0, 3).any(func(e): return e.is_ancestor_of(n)), "on the nearest it can set off")
	for e: Enemy in chilled:
		e.statuses.active.clear()
	Reactions.clock_override = 101.0
	StatusFx.sync_primed(tree)
	eq(_primed(r).size(), 0, "gone with the status")
	Reactions.clock_override = -1.0
