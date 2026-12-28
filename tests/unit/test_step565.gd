extends TestCase
## Step 565 (revision 1, V1): the shared combo layer (ImpactFeel) and Shatter rebuilt on it (ShatterFx).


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
	pl.global_position = Vector3(0, 0, 9)
	return pl


func _shatter_of(r: Node3D) -> ShatterFx:
	for n in r.get_children():
		if n is ShatterFx:
			return n
	return null


func _run_for(fx: ShatterFx, seconds: float) -> void:
	var t := 0.0
	while t < seconds and not fx.is_queued_for_deletion():
		fx.step(1.0 / 60.0)
		t += 1.0 / 60.0


func test_only_the_first_combo_in_a_crowd_gets_the_pause() -> void:
	var r := _world()
	Reactions.clock_override = 50.0
	check(ImpactFeel.strike(r, Vector3.ZERO), "the first")
	Reactions.clock_override = 50.3
	check(not ImpactFeel.strike(r, Vector3.ZERO), "0.3 s later: no second pause, kick or light")
	Reactions.clock_override = 50.55
	check(ImpactFeel.strike(r, Vector3.ZERO), "half a second on")
	eq(r.get_children().filter(func(n): return n is OmniLight3D).size(), 2, "one light each, none for the second")
	Reactions.clock_override = -1.0
	ImpactFeel._resume(ImpactFeel._pauses)


func test_time_always_comes_back() -> void:
	var r := _world()
	var first := ImpactFeel.pause(tree, 0.1)
	near(Engine.time_scale, ImpactFeel.SLOW, 0.0001, "slow")
	near(first.time_left, 0.1 * Tuning.HITSTOP_SCALE, 0.001, "HITSTOP_SCALE applied")
	var second := ImpactFeel.pause(tree, 0.1)
	first.timeout.emit()
	near(Engine.time_scale, ImpactFeel.SLOW, 0.0001, "the newer pause still holds")
	second.timeout.emit()
	near(Engine.time_scale, 1.0, 0.0001, "and gives time back")
	first.timeout.emit()   # a stale one arriving late changes nothing
	near(Engine.time_scale, 1.0, 0.0001)
	r.free()


func test_the_kick_obeys_the_shake_setting() -> void:
	var r := _world()
	var rig := CameraRig.new()
	r.add_child(rig)
	var before := CameraRig.shake_scale
	for scale: float in [1.0, 0.0]:
		CameraRig.shake_scale = scale
		ImpactFeel.reset()
		rig.trauma = 0.0
		ImpactFeel.strike(r, Vector3.ZERO)
		check(rig.trauma > 0.0, "the kick goes through the camera rig")
		var was := rig.camera.position
		rig._apply_shake(1.0 / 60.0)
		eq(rig.camera.position != was, scale > 0.0, "shake %s" % scale)
	CameraRig.shake_scale = before
	ImpactFeel._resume(ImpactFeel._pauses)


func test_marks_are_capped() -> void:
	var r := _world()
	for i in ImpactFeel.MARKS_MAX + 3:
		ImpactFeel.mark(r, Vector3(i, 0, 0), 1.0, FxKit.frost_texture(), Color.WHITE)
	var live := r.get_children().filter(func(n): return n is Decal and not n.is_queued_for_deletion())
	eq(live.size(), ImpactFeel.MARKS_MAX)


## Looks only: the same damage lands, at once, whether the effects are on or off.
func test_damage_is_unchanged_and_lands_at_once() -> void:
	var lost := []
	for on in [true, false]:
		FxKit.enabled = on
		var r := _world()
		var pl := _player(r)
		var target := _mk(r, "Gristlehop", Vector3.ZERO)
		var close := _mk(r, "Gristlehop", Vector3(2, 0, 0))   # splashed
		var wide := _mk(r, "Gristlehop", Vector3(-3.5, 0, 0))   # in the burst only
		var was := [target.hp, close.hp, wide.hp]
		Reactions.run(pl, target, &"shatter", 8.0)
		lost.append([was[0] - target.hp, was[1] - close.hp, was[2] - wide.hp])
		check(lost[-1][0] > lost[-1][1] and lost[-1][1] > 0 and lost[-1][2] > 0, "everyone is hurt before a frame passes")
		eq(_shatter_of(r) != null, on, "the effect is there only when effects are on")
		r.free()
	FxKit.enabled = true
	eq(lost[0], lost[1])


func test_the_ice_locks_then_bursts_and_cleans_up() -> void:
	var r := _world()
	var pl := _player(r)
	var target := _mk(r, "Gristlehop", Vector3.ZERO)
	_mk(r, "Gristlehop", Vector3(2, 0, 0))
	Reactions.run(pl, target, &"shatter", 1.0)
	var fx := _shatter_of(r)
	fx.set_process(false)   # the test drives it
	check(fx._lock != null and not fx.burst_done, "locked first")
	_run_for(fx, ShatterFx.BURST_AT - 0.03)
	check(not fx.burst_done, "not before its beat")
	_run_for(fx, 0.05)
	check(fx.burst_done and fx._lock == null, "burst")
	check(fx.debris.chunks.size() >= 20 and fx.debris.spikes.size() > 16, "chunks, the ring and the run to the splashed one")
	eq(r.get_children().filter(func(n): return n is Decal).size(), 1, "a frost sheet")
	_run_for(fx, ShatterFx.LIFE)
	check(fx.is_queued_for_deletion(), "gone at the end")
	ImpactFeel._resume(ImpactFeel._pauses)


func test_a_kill_breaks_apart_but_a_death_blast_keeps_its_corpse() -> void:
	for kind in ["Gristlehop", "Rustcarapace"]:
		var r := _world()
		var pl := _player(r)
		var target := _mk(r, kind, Vector3.ZERO)
		var model: Node3D = target.model
		target.hp = 1.0
		Reactions.run(pl, target, &"shatter", 50.0)
		var fx := _shatter_of(r)
		fx.set_process(false)
		_run_for(fx, ShatterFx.BURST_AT + 0.05)
		var breaks: bool = kind == "Gristlehop"   # Rustcarapace's corpse holds the warning of its death blast
		eq(not fx.debris.parts.is_empty(), breaks, "%s breaks apart" % kind)
		eq(model.visible, not breaks, "%s: its corpse is hidden only if it broke" % kind)
		r.free()
		ImpactFeel._resume(ImpactFeel._pauses)


func test_a_boss_is_cracked_not_frozen() -> void:
	var r := _world()
	var pl := _player(r)
	var boss := _mk(r, "Thornwarden", Vector3.ZERO)
	Reactions.run(pl, boss, &"shatter", 1.0)
	var fx := _shatter_of(r)
	fx.set_process(false)
	check(fx._lock == null, "no ice block")
	_run_for(fx, ShatterFx.BURST_AT + 0.02)
	check(not fx._skins.is_empty() and fx._skins[0].get_parent() is MeshInstance3D,
		"its own skin is cracked, past the burst")
	check(fx.debris.parts.is_empty(), "nothing breaks off it whole")
	var skin: MeshInstance3D = fx._skins[0]
	fx.free()
	check(skin.is_queued_for_deletion(), "and the cracks leave with the effect")
	ImpactFeel._resume(ImpactFeel._pauses)
