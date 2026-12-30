class_name RideBot
extends RefCounted
## The bots' way over a MereRide (step 623): walks onto the waiting leaf, steers for the next light with the movement
## keys, hops the low roots, keeps off the knots and walks ashore at the far end. Shared by tests/smoke_arena.gd
## (waypoint {"action": "ride", "at": the bank before the landing}) and tools/ride_play.gd.
## step() returns true once the player stands ashore past the far landing.

var phase := "approach"
var hands_off := false      # ride without steering or jumping (ride_play)
var _from := 0
var _t := 0.0
var _held: Array[StringName] = []


## One frame. `walk` is the bot's own walker: Callable(player, point).
func step(p: PlayerController, ride: MereRide, delta: float, walk: Callable) -> bool:
	_t += delta
	if p.ride == ride:
		phase = "riding"
		_steer(p, ride)
		return false
	release()
	match phase:
		"approach":
			_from = 0 if Wayside.flat(p.global_position, ride.landing_at(0)) < Wayside.flat(p.global_position, ride.landing_at(1)) else 1
			var leaf := ride.landing_at(_from)
			if Wayside.flat(p.global_position, leaf) > 0.4:
				walk.call(p, leaf)
		"riding":
			phase = "ashore"
		"ashore":
			var end := ride.gate(p.global_position, 0.4)
			if end < 0:
				phase = "approach"
				return true   # landed and off, or put back on a bank by a fall
			walk.call(p, ride.landing_at(end) + (MereRide.LANDINGS[end] as Vector3) * (MereRide.SHORE + 1.6))
	return false


func _steer(p: PlayerController, ride: MereRide) -> void:
	release()
	if hands_off:
		return
	var want := 0.0
	for i in ride.lights.size():
		var at_s: float = MereRide.LIGHTS[i][0] * ride.length
		if not ride.caught[i] and (at_s - ride.s) * ride.way > -0.5:
			if (at_s - ride.s) * ride.way < 13.0:
				want = MereRide.LIGHTS[i][1]
			if ride.way > 0:
				break   # southward the list runs with us; northward the last one that fits is the nearest
	var d := ride.along(ride.s)
	var side := clampf((want - ride.off) * 1.6, -1.0, 1.0)
	press(p, Vector3(d.z, 0, -d.x) * side)
	for b in MereRide.BAR_ROOTS:
		var gap: float = (b * ride.length - ride.s) * ride.way
		if gap > 0.0 and gap < ride.pace * 0.32:
			hold(PlayerInput.action(p.player_id, "jump"), 1.0)


## Holds the movement keys toward `dir` (world, up to 1 long).
func press(p: PlayerController, dir: Vector3) -> void:
	for pair in [["right", Vector2(1, 0)], ["left", Vector2(-1, 0)], ["down", Vector2(0, 1)], ["up", Vector2(0, -1)]]:
		var share: float = dir.dot(p.camera_rig.to_world(pair[1]))
		if share > 0.05:
			hold(PlayerInput.action(p.player_id, pair[0]), share)


func hold(act: StringName, share: float) -> void:
	Input.action_press(act, minf(share, 1.0))
	_held.append(act)


func release() -> void:
	for a in _held:
		Input.action_release(a)
	_held.clear()
