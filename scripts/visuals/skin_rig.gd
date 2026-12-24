class_name SkinRig
extends RefCounted
## A creature drawn as skinned meshes (Cindrel, step 483): CreatureModel moves the same joints as on any creature, and the
## skeleton's bones, named after them, copy each joint, so shoulders, hips and tail bend instead of parting.
## Adds what only a skinned face has: blinking (the lids' "blink" shape), ears that trail the head and flatten in a fight, and a
## mane ("Mane" bone, Ashveil) that streams behind.

const BLINK := 0.13                  # s: one blink, shut and open
const BLINK_EVERY := Vector2(1.8, 5.0)
const EARS_BACK := ["hit", "die", "guard", "windup"]

var skeleton: Skeleton3D
var _bones: Array = []               # [bone index, joint]
var _ears: Array = []                # [bone index, side, CreatureModel.Spring pitch, Spring roll]
var _mane: Array = []                # [bone index, CreatureModel.Spring pitch, Spring yaw]
var _lids: Array = []                # [MeshInstance3D, blend shape index]
var _rng := RandomNumberGenerator.new()
var _wait := 1.0
var _shut := 0.0
var lids := 0.0                      # 0..1: held shut by a scene (the evolution films)


## Hangs `art` (an instanced glb with a Skeleton3D) in `model`. joints: name -> Node3D.
static func fit(model: CreatureModel, art: Node, joints: Dictionary) -> SkinRig:
	var r := SkinRig.new()
	r.skeleton = art.find_children("*", "Skeleton3D", true, false)[0]
	var at := ModelLibrary.rest_in_model(r.skeleton, art)
	r.skeleton.get_parent().remove_child(r.skeleton)
	r.skeleton.owner = null
	for c in r.skeleton.find_children("*", "", true, false):
		c.owner = null
	model.add_child(r.skeleton)
	r.skeleton.transform = at
	for b in r.skeleton.get_bone_count():
		var n := r.skeleton.get_bone_name(b)
		if joints.has(n):
			r._bones.append([b, joints[n]])
		elif n.begins_with("Ear"):
			r._ears.append([b, 1.0 if n == "Ear0" else -1.0, CreatureModel.Spring.new(), CreatureModel.Spring.new()])
		elif n == "Mane":
			r._mane.append([b, CreatureModel.Spring.new(), CreatureModel.Spring.new()])
	for mi: MeshInstance3D in r.skeleton.find_children("*", "MeshInstance3D", true, false):
		var k := mi.find_blend_shape_by_name("blink")
		if k >= 0:
			r._lids.append([mi, k])
	r._rng.randomize()
	return r


## No blinks of its own for a while: a scene that shuts and opens the eyes (`lids`) calls it every frame.
func hold_blinks() -> void:
	_wait = 1.0
	_shut = 0.0


## Called after the joints are posed.
func follow(model: CreatureModel, dt: float) -> void:
	for e in _bones:
		var j: Node3D = e[1]
		skeleton.set_bone_pose(e[0], j.transform)
	var act := model.current_action()
	var back := 0.45 if act in EARS_BACK else (0.2 if act != "" else 0.0)
	var head := model.head.rotation
	for e in _ears:
		var side: float = e[1]
		var pitch: float = e[2].step(back + 0.22 * model.pace() - head.x * 0.5, 160.0, 11.0, dt)
		var roll: float = e[3].step(side * back * 0.35 + head.y * 0.3, 160.0, 11.0, dt)
		skeleton.set_bone_pose_rotation(e[0], Quaternion.from_euler(Vector3(pitch, 0.0, -roll)))
	for e in _mane:      # lifted by the wind of a run, thrown up by a blow, a beat behind the hips and the head
		var hips := (model.head.get_parent() as Node3D).rotation
		var lift: float = e[1].step(-0.20 * model.pace() - back * 0.4 - hips.x * 0.5 - head.x * 0.3, 90.0, 7.0, dt)
		var yaw: float = e[2].step(head.y * 0.4 - hips.y * 0.5, 90.0, 7.0, dt)
		skeleton.set_bone_pose_rotation(e[0], Quaternion.from_euler(Vector3(clampf(lift, -0.5, 0.35), clampf(yaw, -0.5, 0.5), 0.0)))
	_wait -= dt
	if _wait <= 0.0:
		_shut = BLINK
		_wait = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y) if _rng.randf() > 0.15 else BLINK * 1.6   # now and then twice
	_shut = maxf(_shut - dt, 0.0)
	var k := sin(_shut / BLINK * PI)
	if model.is_dead() or act == "hit":
		k = 1.0
	k = maxf(k, lids)
	for e in _lids:
		(e[0] as MeshInstance3D).set_blend_shape_value(e[1], k)
