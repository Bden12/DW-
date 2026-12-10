extends TestCase
## Step E (combat overhaul): hazard and ground looks (GDD 14 "How hazards look and sound").
## Idle has no red; the warning is the hazard's own red outline; live is the element's motion.
## The looks run apart from the gameplay clock, so they can't change what a hazard does.

const FAR := Vector3(1600, 0, -1600)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _hazard(kind: FloorHazard.Kind, at: Vector3 = FAR) -> FloorHazard:
	var h := FloorHazard.make(kind, at)
	_root().add_child(h)
	h.set_physics_process(false)
	h.set_process(false)
	return h


func _param(m: MeshInstance3D, p: StringName) -> Variant:
	return (m.material_override as ShaderMaterial).get_shader_parameter(p)


func test_shock_states_show_on_the_grating() -> void:
	var h := _hazard(FloorHazard.Kind.SHOCK)
	h._animate(0.0)
	eq(_param(h._panel, &"warn"), 0.0, "dead: no red")
	check(not h._arcs.visible, "dead: no arcs")
	h._t = h.shock_off() + FloorHazard.SHOCK_WARN * 0.5
	h._animate(0.016)
	check(_param(h._panel, &"warn") > 0.3 and _param(h._panel, &"warn") < 0.7, "warning lights from the edges in")
	eq(_param(h._panel, &"live"), 0.0, "not live while warning")
	h._t = h.shock_off() + FloorHazard.SHOCK_WARN + 0.2
	h._animate(0.1)
	eq(_param(h._panel, &"live"), 1.0, "live")
	check(h._arcs.visible and h._arcs.mesh != null, "live arcs drawn")
	h.queue_free()


func test_geyser_ring_closes_only_while_warning() -> void:
	var h := _hazard(FloorHazard.Kind.GEYSER, FAR + Vector3(10, 0, 0))
	h._t = 0.5
	h._animate(0.0)
	check(not h._ring.visible, "quiet: no ring")
	h._t = h.geyser_period() - FloorHazard.GEYSER_WARN * 0.5
	h._animate(0.0)
	check(h._ring.visible, "warning: the red ring")
	check(absf(_param(h._ring, &"progress") - 0.5) < 0.05, "half closed halfway through the warning")
	h.queue_free()


func test_spore_trap_looks_follow_the_trap() -> void:
	var h := _hazard(FloorHazard.Kind.POISON, FAR + Vector3(20, 0, 0))
	h._animate(0.0)
	check(not h._ring.visible and not h._cloud_ring.visible, "armed: no red, no cloud")
	h._set_trap(FloorHazard.Trap.HISSING)
	h._trap_t = FloorHazard.POISON_HISS * 0.5
	h._animate(0.0)
	check(h._ring.visible, "hissing: the red ring at the cloud's reach")
	check(h._caps.scale.y > 1.1, "the caps swell")
	h._set_trap(FloorHazard.Trap.CLOUD)
	h._animate(0.0)
	check(h._cloud_ring.visible and h._spores.emitting, "the cloud")
	h._set_trap(FloorHazard.Trap.SPENT)
	h._trap_t = h.poison_rearm() * 0.5
	h._animate(0.0)
	check(h._caps.scale.y > 0.6 and h._caps.scale.y < 0.9, "spent caps fill again as it re-arms")
	check(not h._cloud_ring.visible and not h._spores.emitting, "the cloud stops")
	h.queue_free()


func test_looks_never_move_the_clock() -> void:
	for k in [FloorHazard.Kind.SHOCK, FloorHazard.Kind.GEYSER, FloorHazard.Kind.MIRE, FloorHazard.Kind.POISON]:
		var h := _hazard(k, FAR + Vector3(30 + 10 * k, 0, 0))
		var t := h._t
		var trap := h.trap
		for i in 20:
			h._animate(0.1)
		eq(h._t, t, "%d: the gameplay clock is untouched" % k)
		eq(h.trap, trap, "%d: the trap state is untouched" % k)
		h.queue_free()


func test_mire_ripples_fade() -> void:
	var h := _hazard(FloorHazard.Kind.MIRE, FAR + Vector3(80, 0, 0))
	h.ripple_at(h.global_position + Vector3(0.5, 0, 0))
	h._animate(0.1)
	eq(h._ripples.size(), 1, "a ripple")
	for i in 25:
		h._animate(0.1)
	eq(h._ripples.size(), 0, "gone after two seconds")
	h.queue_free()


func test_telegraph_fills_to_the_rim() -> void:
	var t := AttackTelegraph.circle(_root(), FAR + Vector3(0, 0, 20), 2.0, 1.0)
	var landed := [false]
	t.landed.connect(func(_c, _r): landed[0] = true)
	t._process(0.5)
	check(absf(_param(t._fill, &"progress") - 0.5) < 0.01, "half filled at half time")
	t._process(0.6)
	check(landed[0], "lands when the fill touches the rim")
