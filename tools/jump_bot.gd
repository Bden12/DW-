class_name JumpBot
extends RefCounted
## The bots' jump waypoint (step 124; GDD 09 Jump courses), shared by tests/smoke_arena.gd,
## tools/balance_run.gd and tools/jump_gallery.gd. A waypoint is one of JumpCourse.bot_waypoints():
## {"action": "jump", "at": takeoff, "to": landing, "course": JumpCourse, "link": k}.
## It walks to a run-up spot 1.5 m behind the takeoff, waits for the course (a log at the right
## end, a sinking pad's timing), runs at the player's real speed, presses and holds jump, and steers
## at the real air speed toward the landing. A vent link stands on the vent and steers once the puff
## has thrown it above the ledge. A fall (the course returns the player) starts the link over.
## One JumpBot per bot; step() returns true once the player stands on the landing.

const RUN_UP := 1.5

var phase := "approach"
var rewind := false        # set after a fall: the caller goes back to resume_index()
var landed := 0
var fell := 0
var _t := 0.0
var _falls_seen := -1
var _ran := 0.0


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## After a fall: the index in `wps` of the jump that starts on the pad the course put `player`
## back on (the first jump waypoint of that course when it knows of none).
## `cur` (the waypoint that was running) picks, among links leaving that pad, the one nearest to it:
## an out-and-back course has two (out and return); without `cur` the first wins.
static func resume_index(wps: Array, course: JumpCourse, player: PlayerController, cur: int = -1) -> int:
	var from: int = course.safe.get(player.get_instance_id(), 0)
	var first := -1
	var best := -1
	for i in wps.size():
		if wps[i].get("action", "") != "jump" or wps[i].course != course:
			continue
		if first < 0:
			first = i
		if course.links[wps[i].link].from == from:
			if cur < 0:
				return i
			if best < 0 or absi(i - cur) < absi(best - cur):
				best = i
	return best if best >= 0 else first


## One physics frame of waypoint `wp`. `walk` is the bot's own walker: Callable(player, point).
func step(player: PlayerController, wp: Dictionary, delta: float, walk: Callable) -> bool:
	var course: JumpCourse = wp.course
	var launch: bool = course.links[wp.link].kind == "launch"   # R3-03: stand on the pad, it throws you
	var lift: bool = course.links[wp.link].kind == "lift" or launch
	var act := PlayerInput.action(player.player_id, "jump")
	if _falls_seen < 0:
		_falls_seen = course.falls
	if course.falls > _falls_seen:
		_falls_seen = course.falls
		fell += 1
		phase = "approach"
		rewind = true
		Input.action_release(act)
		return false
	var at: Vector3 = wp.at + course.drift(wp.link, 0)
	var to: Vector3 = wp.to + course.drift(wp.link, 1)
	var dir := Vector3(to.x - at.x, 0, to.z - at.z).normalized()
	var start := at if lift else at - dir * RUN_UP
	_t += delta
	match phase:
		"approach":
			if _flat(player.global_position, start) > 0.25:
				walk.call(player, start)
				return false
			phase = "wait"
		"wait":
			player.rotation.y = atan2(-dir.x, -dir.z)
			if not course.ready_for(wp.link) or not player.is_on_floor():
				return false
			phase = "run"
			_ran = 0.0
			_t = 0.0
		"run":
			if lift:
				phase = "air"   # the vent throws us; nothing to press
				_t = 0.0
				return false
			var stride := player.move_speed() * delta
			player.global_position += dir * stride
			player.velocity.x = dir.x * player.move_speed()
			player.velocity.z = dir.z * player.move_speed()
			_ran += stride
			if _ran >= RUN_UP:
				Input.action_press(act)
				phase = "air"
				_t = 0.0
		"air":
			var air := player.move_speed() * Tuning.JUMP_AIR_MULT
			var steer := not launch and (not lift or player.global_position.y > to.y + 0.3)
			if steer and _flat(player.global_position, to) > 0.1:
				var d := Vector3(to.x - player.global_position.x, 0, to.z - player.global_position.z)
				player.global_position += d.normalized() * minf(air * delta, d.length())
				player.velocity.x = d.normalized().x * air
				player.velocity.z = d.normalized().z * air
			if _t > 0.15 and player.is_on_floor():
				if launch and _t < 6.0 and _flat(player.global_position, to) > 1.6:
					return false   # still on the pad: waiting for the pulse
				if lift and player.global_position.y < to.y - 0.5:
					if _t > 4.0:
						phase = "approach"   # the vent never threw us: walk back onto it
					return false
				Input.action_release(act)
				phase = "approach"
				if _flat(player.global_position, to) < 1.6 and absf(player.global_position.y - to.y) < 0.4:
					landed += 1
					return true
	return false
