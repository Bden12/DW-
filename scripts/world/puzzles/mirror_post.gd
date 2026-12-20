class_name MirrorPost
extends Interactable
## A mirror on a post you turn by hand (step 322, plan row R4-15; GDD 14 Puzzles). Each press of the interact button
## steps the mirror one notch (SunMirror.TURN_DEG, 45 degrees) clockwise seen from above. The sanctums' sunbeams and the
## Sunlens' beam bounce off it. The post's stone base is kept under the beam's height and passes shots, so it never
## shadows a puzzle; the Solarch's court uses four of these (R4-16 turns them on their own in phase 2).
signal turned(post: MirrorPost)

## The yaw the mirror starts at, in degrees (0 faces -Z, like SunMirror.normal()).
var start_yaw := 0.0
var mirror_name := "mirror"
var half_width := 1.0
var presses := 0
var mirror: SunMirror


func _ready() -> void:
	talk_range = 2.8
	add_to_group("mirror_posts")
	var base := StaticBody3D.new()
	base.set_meta(Projectile.SHOTS_PASS, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 0.6, 0.9)
	shape.shape = box
	base.add_child(shape)
	base.position.y = 0.3
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.72, 0.66)
	mesh.material_override = m
	base.add_child(mesh)
	add_child(base)
	mirror = SunMirror.new()
	mirror.half_width = half_width
	mirror.rotation.y = deg_to_rad(start_yaw)
	add_child(mirror)
	Interactable.label(self, mirror_name.capitalize(), Color(1.0, 0.9, 0.6), 2.5, 40)


func prompt() -> String:
	return "turn the %s" % mirror_name


func interact(p: PlayerController) -> void:
	turn_once()
	used.emit(p)


func turn_once() -> void:
	presses += 1
	mirror.turn(1)
	turned.emit(self)


## The mirror's facing as a notch 0..7 (45-degree steps from -Z, counter-clockwise from above like `rotation.y`).
func notch() -> int:
	return posmod(roundi(rad_to_deg(mirror.rotation.y) / SunMirror.TURN_DEG), 8)


func map_icon() -> String:
	return ""
