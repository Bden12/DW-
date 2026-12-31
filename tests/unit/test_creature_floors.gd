extends TestCase
## Step 683: a leech on another creature's back (and the player on a leech's) was flung hundreds of metres up: Godot hands whatever
## stands on a moving body that body's speed, and a creature put somewhere else moves metres in one tick. Only a moving
## platform carries a creature. How it looks in a real fight: tools/leech_release.gd.

const FAR := Vector3(-2350, 0, 1350)
const JOLT := 100.0   # m/s: 1.7 m in one tick
const HOP := 2.0


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _leech(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup("Splicerling", 16, Enums.Variant.NORMAL, 17)
	e.position = at   # before it goes in: a later move only reaches the physics on the next tick
	_root().add_child(e)
	return e


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.position = at
	_root().add_child(pc)
	return pc


## `top` stands on `under`, which is jolted up as `top` steps off: the speed it takes along (m/s). Nothing here depends on how
## long a frame is (the first one of a run lasts no time at all).
func _taken(top: CharacterBody3D, under: PhysicsBody3D) -> float:
	top.floor_snap_length = 2.0
	top.apply_floor_snap()
	check(top.is_on_floor(), "it stands on the other's back")
	PhysicsServer3D.body_set_state(under.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3(0, JOLT, 0))
	top.velocity = Vector3(0, HOP, 0)
	top.move_and_slide()
	check(not top.is_on_floor(), "and steps off")
	return top.velocity.y - HOP


func test_a_creature_never_carries_another() -> void:
	var low := _leech(FAR)
	var top := _leech(FAR + Vector3(0, 1.3, 0))
	check(_taken(top, low) < 1.0, "a leech on a leech's back stays there when that one is jolted")
	top.free()
	var pc := _player(FAR + Vector3(0, 1.3, 0))
	check(_taken(pc, low) < 1.0, "so does the player")
	pc.free()
	low.free()


func test_a_platform_still_carries() -> void:
	var plat := JumpPlatform.new()
	plat.position = FAR + Vector3(30, 0, 0)
	_root().add_child(plat)
	var pc := _player(FAR + Vector3(30, 1.0, 0))
	check(_taken(pc, plat) > JOLT * 0.9, "a moving platform carries whoever stands on it")
	pc.free()
	plat.free()
