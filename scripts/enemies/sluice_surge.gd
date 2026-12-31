class_name SluiceSurge
extends RefCounted
## The Sluiceguard's room (step 679; GDD 18 "The boss arena standard"): every SLUICE_SURGE_REST s one of the geyser vents at the room's edge sends its
## water inward: SLUICE_SURGE_BURSTS geysers one after another, from the vent to where you stand beside the guard, each with the vents' own full
## warning. Parry a guard and the next one comes at once. Kept gentle: one march at a time however many guards there are (the first awake one runs
## it), and none begins while a red mark is on you.

const STEP := 0.4             # s from one burst's warning to the next
const FAR := 22.0             # m: a vent further than this is another room's
const AFTER := 0.9            # s a burst stays to be seen

var guard: Sluiceguard
var bursts: Array[FloorHazard] = []
var marches := 0              # begun (tests)
var _clock := RoomClock.new(Tuning.SLUICE_SURGE_FIRST)
var _at: Array = []           # the marks still to come: [s, share of the way]
var _from := Vector3.ZERO
var _to: Sluiceguard


func _init(p_guard: Sluiceguard) -> void:
	guard = p_guard


func tick(delta: float) -> void:
	if not guard.is_inside_tree():
		return
	for h in bursts:
		if is_instance_valid(h) and h.is_inside_tree():
			h.advance(delta)
	bursts = bursts.filter(func(h): return is_instance_valid(h) and not h.is_queued_for_deletion())
	for m in _at:
		m[0] -= delta
	while not _at.is_empty() and _at[0][0] <= 0.0:
		_burst(_at.pop_front()[1])
	var all := guards()
	if all.is_empty() or all[0] != guard or not is_instance_valid(guard.target):
		return
	var open := all.filter(func(g): return not g.guarded())
	var held := not _at.is_empty() or not RoomClock.has_room(guard, RoomClock.MOST_RED if not open.is_empty() else 1)
	if _clock.due(delta, not open.is_empty(), 1.0, held):
		_to = guard if open.is_empty() else open[0]
		_march()


## The guards of this fight that are up and awake.
func guards() -> Array:
	return guard.get_tree().get_nodes_in_group("enemies").filter(func(g): return g is Sluiceguard and not g.is_dead() and not g.is_asleep() \
		and g.get_parent() == guard.get_parent() and g.global_position.distance_to(guard.global_position) < FAR)


func _march() -> void:
	var vents := edge_vents()
	_from = vents[marches % vents.size()]
	marches += 1
	_clock.left = Tuning.SLUICE_SURGE_REST
	for i in Tuning.SLUICE_SURGE_BURSTS:
		_at.append([STEP * i, float(i + 1) / Tuning.SLUICE_SURGE_BURSTS])
	_burst(_at.pop_front()[1])


## The room's own vents; without any, three spots round the guard.
func edge_vents() -> Array:
	var out := guard.get_tree().get_nodes_in_group("hazards").filter(func(h): return h is FloorHazard and h.kind == FloorHazard.Kind.GEYSER \
		and h.lifetime <= 0.0 and h.global_position.distance_to(guard.global_position) < FAR).map(func(h): return h.global_position)
	return out if not out.is_empty() else range(3).map(func(i): return guard.global_position + Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0)) * 9.5)


func _burst(share: float) -> void:
	if not is_instance_valid(_to) or _to.is_dead() or not is_instance_valid(guard.target):
		_at.clear()
		return
	var mid := _to.global_position
	var d := guard.target.global_position - mid
	d.y = 0.0
	var beside := mid + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * minf(maxf(d.length(), _to.body_radius + 0.5), _to.hit_radius() + 1.0)
	var h := FloorHazard.make(FloorHazard.Kind.GEYSER, _from.lerp(beside, share), Vector2.ZERO, 0.0, guard.mode, guard.overload)
	h.phase_offset = h.geyser_period() - FloorHazard.GEYSER_WARN
	h.throws = false
	h.hurt_mult = Tuning.SLUICE_SURGE_HURT
	h.lifetime = FloorHazard.GEYSER_WARN + AFTER
	h.ready.connect(h.set_physics_process.bind(false))   # driven here
	bursts.append(h)
	if Engine.is_in_physics_frame():
		guard.get_parent().add_child.call_deferred(h)
	else:
		guard.get_parent().add_child(h)


func clear() -> void:
	_at.clear()
	for h in bursts:
		if is_instance_valid(h):
			h.queue_free()
	bursts.clear()
