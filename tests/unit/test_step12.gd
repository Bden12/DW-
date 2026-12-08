extends TestCase
## Step 12: floor hazards (shock panels, geyser vents, mire) and where the Drowned Spire puts them.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func test_shock_cycle() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3.ZERO)
	var pc := _player()
	eq(h.phase(), FloorHazard.Phase.OFF, "starts dead")
	h.advance(FloorHazard.SHOCK_OFF + 0.1, [pc])
	eq(h.phase(), FloorHazard.Phase.WARN, "then warns")
	eq(pc.hp, pc.max_hp, "a warning panel doesn't hurt")
	h.advance(FloorHazard.SHOCK_WARN, [pc])
	eq(h.phase(), FloorHazard.Phase.LIVE, "then goes live")
	check(pc.hp < pc.max_hp, "a live panel zaps you")
	var after_one := pc.hp
	h.advance(0.2, [pc])
	eq(pc.hp, after_one, "not every frame...")
	h.advance(0.35, [pc])
	check(pc.hp < after_one, "...but every half second")
	eq(h.hits, 2)
	var period := FloorHazard.SHOCK_OFF + FloorHazard.SHOCK_WARN + FloorHazard.SHOCK_LIVE
	h.advance(period - FloorHazard.SHOCK_OFF - FloorHazard.SHOCK_WARN - 0.55 + 0.1, [pc])
	eq(h.phase(), FloorHazard.Phase.OFF, "and back to dead: it loops")
	# Off the panel, nothing happens; phase offsets shift the cycle.
	var far := _player()
	far.position = Vector3(3.0, 0, 0)
	check(not h.covers(far.position), "a 5 m panel ends at 2.5 m")
	var late := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3.ZERO, Vector2(5, 5), FloorHazard.SHOCK_OFF + 0.1)
	eq(late.phase(), FloorHazard.Phase.WARN, "an offset panel is ahead in its cycle")
	pc.free()
	far.free()
	h.free()
	late.free()


func test_shock_damage_scales_with_resistance() -> void:
	var pc := _player()
	var base := FloorHazard.damage_for(pc, FloorHazard.SHOCK_DAMAGE, Enums.Element.THUNDER)
	near(base, pc.max_hp * FloorHazard.SHOCK_DAMAGE * DamageCalc.elem_mult(pc.stats.get_res(Enums.Element.THUNDER)), 0.01)
	pc.stats.resistances[Enums.Element.THUNDER] = 60.0
	check(FloorHazard.damage_for(pc, FloorHazard.SHOCK_DAMAGE, Enums.Element.THUNDER) < base,
		"Thunder resistance takes the edge off")
	pc.free()


func test_geyser_warns_then_throws() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.GEYSER, Vector3.ZERO)
	var pc := _player()
	pc.position = Vector3(1.0, 0, 0)
	h.advance(FloorHazard.GEYSER_PERIOD - FloorHazard.GEYSER_WARN - 0.05, [pc])
	eq(pc.hp, pc.max_hp, "quiet before the warning")
	h.advance(0.1, [pc])
	eq(pc.hp, pc.max_hp, "the warning circle itself doesn't hurt")
	h.advance(FloorHazard.GEYSER_WARN, [pc])
	check(pc.hp < pc.max_hp, "the burst hurts")
	check(pc._shove.x > 5.0 and absf(pc._shove.z) < 0.01, "and throws you away from the vent")
	eq(h.hits, 1)
	var outside := _player()
	outside.position = Vector3(FloorHazard.GEYSER_RADIUS + 0.3, 0, 0)
	h.advance(FloorHazard.GEYSER_PERIOD, [outside])
	eq(outside.hp, outside.max_hp, "outside the circle you're safe")
	# Never erupts unannounced, even with an offset that starts past the warning mark.
	var sneaky := FloorHazard.make(FloorHazard.Kind.GEYSER, Vector3.ZERO, Vector2.ZERO, FloorHazard.GEYSER_PERIOD - 0.1)
	var pc2 := _player()
	sneaky.advance(0.2, [pc2])
	eq(pc2.hp, pc2.max_hp, "no burst without a warning first")
	pc.free()
	pc2.free()
	outside.free()
	h.free()
	sneaky.free()


func test_mire_slows() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.MIRE, Vector3.ZERO)
	var pc := _player()
	var normal := pc.move_speed()
	h.advance(0.016, [pc])
	near(pc.move_speed(), normal * FloorHazard.MIRE_SLOW, 0.001, "wading at half speed")
	eq(pc.hp, pc.max_hp, "mire doesn't hurt")
	pc.revive()
	near(pc.move_speed(), normal, 0.001, "reset on revive")
	pc.free()
	h.free()


func test_spire_hazards() -> void:
	var l := DrownedSpire.make_layout(Enums.Mode.NORMAL)
	check(l.find("x").size() >= 6, "shock panels on the corridors")
	check(l.find("v").size() >= 3, "geyser vents")
	check(l.find("m").size() >= 6, "mire")
	# Hazard cells are corridor floor, not rooms: walls and doors don't change.
	for ch in ["x", "v", "m"]:
		for cell in l.find(ch):
			check(l.is_floor(cell.x, cell.y) and not l.is_room(cell.x, cell.y), "%s at %s is corridor" % [ch, cell])
	# The key path north of the hub has to cross charged panels.
	var d := DrownedSpire.new()
	d._build()
	d.floodgate_lever.interact(null)
	d.key_door.open()
	var path := d.nav_path(d.layout.room_center("r"), d.layout.room_center("C"))
	var shocks := d.hazards.filter(func(h): return h.kind == FloorHazard.Kind.SHOCK)
	check(path.any(func(p): return shocks.any(func(h): return h.covers(p))), "the long way to Ambush C crosses shock panels")
	check(d.hazards.size() >= 20, "%d hazards in all" % d.hazards.size())
	check(d.map_rects.any(func(r): return r.kind == "shock"), "shock panels show on the map")
	# Touching panels pulse together; the next run of panels is out of step.
	var a: FloorHazard = shocks[0]
	var b: FloorHazard = shocks.filter(func(h): return h.position.distance_to(a.position) < 5.1 and h != a)[0]
	eq(a.phase_offset, b.phase_offset, "a pair of panels shares a phase")
	check(shocks.any(func(h): return h.phase_offset != a.phase_offset), "other runs are staggered")
	d.free()


func test_poison_trap() -> void:
	var h := FloorHazard.make(FloorHazard.Kind.POISON, Vector3.ZERO)
	var pc := _player()
	pc.position = Vector3(6, 0, 0)
	h.advance(5.0, [pc])
	eq(h.trap, FloorHazard.Trap.ARMED, "waits until someone steps on it")
	pc.position = Vector3.ZERO
	h.advance(0.016, [pc])
	eq(h.trap, FloorHazard.Trap.HISSING, "stepping on it starts the hiss")
	check(not pc.statuses.has(Enums.Status.POISON), "the hiss itself is harmless: time to step off")
	# Off the plate but still inside the cloud's reach when it bursts.
	pc.position = Vector3(2.0, 0, 0)
	h.advance(FloorHazard.POISON_HISS, [pc])
	eq(h.trap, FloorHazard.Trap.CLOUD)
	h.advance(0.016, [pc])
	check(pc.statuses.has(Enums.Status.POISON), "the cloud poisons you")
	eq(h.hits, 1)
	# Damage over time: it keeps ticking after you've left the cloud.
	pc.position = Vector3(8, 0, 0)
	var dot := 0.0
	for i in 3:
		dot += pc.statuses.tick(1.0)
	near(dot, 3.0 * FloorHazard.damage_for(pc, FloorHazard.POISON_DPS, Enums.Element.DARK), 0.01,
		"%.1f%% of max HP a second" % (FloorHazard.POISON_DPS * 100))
	# It runs out, then re-arms.
	h.advance(FloorHazard.POISON_CLOUD, [pc])
	eq(h.trap, FloorHazard.Trap.SPENT)
	h.advance(FloorHazard.POISON_REARM + 0.01, [pc])
	eq(h.trap, FloorHazard.Trap.ARMED, "re-arms")
	var resistant := _player()
	resistant.stats.resistances[Enums.Element.DARK] = 60.0
	check(FloorHazard.damage_for(resistant, FloorHazard.POISON_DPS, Enums.Element.DARK)
		< FloorHazard.damage_for(pc, FloorHazard.POISON_DPS, Enums.Element.DARK), "Dark resistance helps")
	eq(h.map_kind(), "poison")
	pc.free()
	resistant.free()
	h.free()
