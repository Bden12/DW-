class_name HookBot
extends RefCounted
## The bots' "hook" waypoint (step 299, plan row R4-02; GDD 03 "Tools"), shared by tests/smoke_arena.gd and
## tools/hook_gallery. A waypoint: {"action": "hook", "at": the spot to start from (first of a chain only),
## "anchor": StarAnchor, "to": where to land (last of a chain only; absent = the next hook follows)}.
## It faces the anchor, presses the Tool action, waits for the hang and, on the last hook of a chain, steers
## the fall onto `to`. step() returns true when the waypoint is done. If the hook never starts it retries.

var phase := "approach"
var hooks := 0
var failed := 0
var _t := 0.0


func step(player: PlayerController, wp: Dictionary, delta: float, walk: Callable) -> bool:
	var act := PlayerInput.action(player.player_id, "tool")
	var anchor: StarAnchor = wp.anchor
	_t += delta
	match phase:
		"approach":
			if wp.has("at") and not player.is_hooked() and Vector2(player.global_position.x - wp.at.x, player.global_position.z - wp.at.z).length() > 0.5:
				walk.call(player, wp.at)
				return false
			phase = "press"
		"press":
			var d: Vector3 = anchor.global_position - player.global_position
			player.rotation.y = atan2(-d.x, -d.z)
			Input.action_press(act)
			phase = "release"
			_t = 0.0
		"release":
			Input.action_release(act)
			phase = "flying"
		"flying":
			if player.hook_anchor() == anchor and player.hook_hanging():
				hooks += 1
				if not wp.has("to"):
					phase = "approach"
					return true   # chain on: the next waypoint presses during this hang
				phase = "land"
				_t = 0.0
			elif _t > 1.0 and not player.is_hooked():
				failed += 1
				phase = "approach"   # nothing grabbed: try again from `at`
		"land":
			var to: Vector3 = wp.to
			if not player.is_hooked() and not player.is_on_floor():
				var d := Vector3(to.x - player.global_position.x, 0, to.z - player.global_position.z)
				var air := player.move_speed() * Tuning.JUMP_AIR_MULT
				player.global_position += d.normalized() * minf(air * delta, d.length())
			elif not player.is_hooked() and player.is_on_floor() and _t > 0.3:
				phase = "approach"
				return Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() < 2.0
	return false
