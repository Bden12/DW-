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
var _press_frame := 0
var _delta_ms := 0.0
var _seen_ms := 0


## True while the bot is still settling a chain's last hop (flying down to `to`): a fight must not take the frame
## from it, or the landing is judged after the fight has carried the bot elsewhere (step 345).
func landing() -> bool:
	return phase == "land"


func step(player: PlayerController, wp: Dictionary, delta: float, walk: Callable) -> bool:
	var act := PlayerInput.action(player.player_id, "tool")
	var anchor: StarAnchor = wp.anchor
	_t += delta
	_delta_ms = delta * 1000.0
	match phase:
		"approach":
			if wp.has("at") and not player.is_hooked() and Vector2(player.global_position.x - wp.at.x, player.global_position.z - wp.at.z).length() > 0.5:
				walk.call(player, wp.at)
				return false
			# Step 345: a Tool button still held from an earlier tap (the latch pull's last frame leaves it down) makes the
			# press that follows no new press at all: the first hook after the pull was lost every run. Let go a frame first.
			Input.action_release(act)
			phase = "press"
		"press":
			var d: Vector3 = anchor.global_position - player.global_position
			player.rotation.y = atan2(-d.x, -d.z)
			Input.action_press(act)
			if player.is_hooked():   # step 345: how much of the 0.6 s hang a chained press leaves
				print("  hook chain press: %.2f s of the hang left (frame %.0f ms, hang seen %.0f ms ago)" % [player.hook_hang_left(), _delta_ms,
					(Time.get_ticks_msec() - _seen_ms)])
			_press_frame = Engine.get_physics_frames()
			phase = "release"
			_t = 0.0
		"release":
			# Step 345: the bot runs once per render frame, and a render frame can come with no physics tick between
			# (a fast frame): a press released before a tick is never seen, the hang runs out and the chain breaks.
			# Hold it until a physics tick has run with it down, as a key held for a tick would be.
			if Engine.get_physics_frames() <= _press_frame:
				return false
			Input.action_release(act)
			phase = "flying"
		"flying":
			if player.hook_anchor() == anchor and player.hook_hanging():
				hooks += 1
				_seen_ms = Time.get_ticks_msec()
				if not wp.has("to"):
					phase = "approach"
					return true   # chain on: the next waypoint presses during this hang
				phase = "land"
				_t = 0.0
			elif _t > 1.0 and not player.is_hooked():
				failed += 1
				if failed <= 12 or failed % 20 == 0:   # step 345: why nothing grabbed (the first few and every 20th)
					var face := -player.global_transform.basis.z.slide(Vector3.UP).normalized()
					var anchors := player.get_tree().get_nodes_in_group(StarAnchor.GROUP)
					print("  hook miss #%d: player %s anchor %s (%.1f m), floor %s, pick %s, pick without walls %s, pull %s, jolted %s, last end: %s" % [failed,
						player.global_position, anchor.global_position, player.global_position.distance_to(anchor.global_position), player.is_on_floor(),
						Starhook.pick(player.get_world_3d(), player.global_position, face, anchors),
						Starhook.pick(null, player.global_position, face, anchors),
						Starhook.pick_pull(player.get_world_3d(), player.global_position, face, player.get_tree().get_nodes_in_group("enemies")),
						player.is_jolted(), player.hook_last_end()])
				phase = "approach"   # nothing grabbed: try again from `at`
		"land":
			var to: Vector3 = wp.to
			if not player.is_hooked() and not player.is_on_floor():
				var d := Vector3(to.x - player.global_position.x, 0, to.z - player.global_position.z)
				var air := player.move_speed() * Tuning.JUMP_AIR_MULT
				player.global_position += d.normalized() * minf(air * delta, d.length())
			elif not player.is_hooked() and player.is_on_floor() and _t > 0.3:
				phase = "approach"
				var off := Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length()
				if off >= 2.0:
					print("  hook landed %.1f m off: player %s, wanted %s" % [off, player.global_position, to])
				return off < 2.0
	return false
