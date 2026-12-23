class_name StrikeKit
extends RefCounted
## Blackened iron, copper bus-bars, brass, porcelain and work light for the Strike Floor (step 438): the works under the Crucible where everything was
## struck, wound and proofed before the laboratory was built on top of it. Older and heavier than the lab above. Meshes and materials are shared;
## BellKit places the parts.

const CURRENT := Color(0.55, 0.85, 1.0)      # power where it belongs: safe, so pale blue
const HOT := Color(1.0, 0.62, 0.3)           # work light and warm metal

static var _disc := {}


static func iron(shade := 1.0) -> Material:
	return EnvMaterials.flat(Color(0.17, 0.175, 0.185) * shade, Color.BLACK, 0.0, 0.55, 0.35)


static func steel() -> Material:
	return EnvMaterials.flat(Color(0.42, 0.43, 0.44), Color.BLACK, 0.0, 0.38, 0.45)


static func copper(shade := 1.0) -> Material:
	return EnvMaterials.flat(Color(0.42, 0.285, 0.175) * shade, Color.BLACK, 0.0, 0.42, 0.4)


static func brass() -> Material:
	return EnvMaterials.flat(Color(0.58, 0.44, 0.19), Color.BLACK, 0.0, 0.4, 0.4)


static func porcelain() -> Material:
	return EnvMaterials.flat(Color(0.72, 0.7, 0.64), Color.BLACK, 0.0, 0.25)


static func enamel(color: Color) -> Material:
	return EnvMaterials.flat(color, Color.BLACK, 0.0, 0.5)


## Copper with current in it.
static func live() -> Material:
	return EnvMaterials.flat(CURRENT * 0.75, CURRENT, 1.5)


static func lamp(color: Color, energy := 2.0) -> Material:
	return EnvMaterials.flat(color * 0.8, color, energy)


## A short upright drum: radius at the foot and the top, height.
static func drum(r0: float, r1: float, h: float, sides := 18) -> CylinderMesh:
	var key := [r0, r1, h, sides]
	if not _disc.has(key):
		var c := CylinderMesh.new()
		c.bottom_radius = r0
		c.top_radius = r1
		c.height = h
		c.radial_segments = sides
		c.rings = 1
		_disc[key] = c
	return _disc[key]


## A stack of porcelain skirts on an iron pin, standing on `at`.
static func insulator(parent: Node3D, at: Vector3, size := 1.0, skirts := 3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.scale = Vector3.ONE * size
	parent.add_child(n)
	BellKit.part(n, drum(0.09, 0.09, 0.34 * skirts + 0.2, 8), iron(), Vector3(0, 0.17 * skirts + 0.1, 0))
	for i in skirts:
		BellKit.part(n, drum(0.3 - 0.03 * i, 0.15, 0.2, 14), porcelain(), Vector3(0, 0.16 + 0.32 * i, 0))
	BellKit.part(n, drum(0.13, 0.13, 0.12, 10), copper(), Vector3(0, 0.34 * skirts + 0.2, 0))
	return n


## Rivet heads along a line.
static func rivets(parent: Node3D, a: Vector3, b: Vector3, count: int, r := 0.07) -> void:
	for i in count:
		BellKit.part(parent, BarrowKit.ball(), iron(1.5), a.lerp(b, float(i) / maxi(count - 1, 1)), Vector3(r, r * 0.6, r) * 2.0)


## A round gauge on its back plate, its face to +z. Returns the needle (turn it on z).
static func gauge(parent: Node3D, at: Vector3, r: float, yaw := 0.0, reading := 0.4) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	BellKit.part(n, drum(r, r, 0.14, 20), brass(), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	BellKit.part(n, drum(r * 0.84, r * 0.84, 0.16, 20), enamel(Color(0.8, 0.78, 0.68)), Vector3(0, 0, 0.01), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for i in 7:
		var a := lerpf(-2.2, 2.2, i / 6.0)
		BellKit.box(n, Vector3(0.03, r * 0.16, 0.02), iron(), Vector3(sin(a) * r * 0.7, cos(a) * r * 0.7, 0.1), Vector3(0, 0, -a))
	var needle := Node3D.new()
	needle.position.z = 0.115
	needle.rotation.z = lerpf(2.2, -2.2, reading)
	n.add_child(needle)
	BellKit.box(needle, Vector3(0.045, r * 0.72, 0.02), enamel(Color(0.5, 0.1, 0.06)), Vector3(0, r * 0.3, 0))
	return needle


## A floor lever in its quadrant: returns the arm (turn it on z).
static func lever(parent: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	BellKit.box(n, Vector3(0.9, 0.3, 0.6), iron(), Vector3(0, 0.15, 0))
	BellKit.part(n, drum(0.42, 0.42, 0.12, 18), brass(), Vector3(0, 0.36, -0.12), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	var arm := Node3D.new()
	arm.position.y = 0.36
	n.add_child(arm)
	BellKit.rod(arm, Vector3.ZERO, Vector3(0, 1.05, 0), 0.055, steel())
	BellKit.part(arm, BarrowKit.ball(), enamel(Color(0.55, 0.12, 0.08)), Vector3(0, 1.1, 0), Vector3.ONE * 0.24)
	return arm


## A caged lamp: work light, with a small real light when `lit`.
static func worklamp(parent: Node3D, at: Vector3, lit := true, color := HOT) -> void:
	BellKit.part(parent, drum(0.2, 0.26, 0.14, 12), iron(), at + Vector3(0, 0.26, 0))
	BellKit.part(parent, BarrowKit.ball(), lamp(color, 2.2), at, Vector3(0.28, 0.36, 0.28))
	for i in 4:
		var a := TAU * i / 4.0
		BellKit.rod(parent, at + Vector3(cos(a) * 0.2, 0.22, sin(a) * 0.2), at + Vector3(cos(a) * 0.1, -0.24, sin(a) * 0.1), 0.018, iron())
	if lit:
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 1.0
		l.omni_range = 7.0
		l.position = at
		parent.add_child(l)


## A burning beam from a to b, as the Crucible's lasers are: a pale core in a red sheath, and red on the deck under it, `wide` across (where it burns).
static func hot_beam(parent: Node3D, a: Vector3, b: Vector3, wide: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	BellKit.rod(n, a, b, 0.045, _light(Color(1.0, 0.9, 0.8), false))
	BellKit.rod(n, a, b, 0.19, _light(Color(1.0, 0.16, 0.08, 0.85), true))
	var strip := BoxMesh.new()
	strip.size = Vector3(wide, 0.02, a.distance_to(b))
	var m := BellKit.part(n, strip, _light(Color(1.0, 0.1, 0.06, 0.45), false), Vector3((a.x + b.x) * 0.5, 0.05, (a.z + b.z) * 0.5))
	m.rotation.y = atan2(b.x - a.x, b.z - a.z)
	for c in n.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _light(color: Color, glow: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## The word a puzzle says at a place: read from the pulled-back camera too.
static func sign_text(parent: Node3D, text: String, height: float, color := Color(0.98, 0.86, 0.62), size := 72) -> Label3D:
	return BarrowKit.sign_text(parent, text, color, height, size)


## A wrong puzzle's blow on one player: a share of max HP (x the mode), as every hazard. Returns the damage.
static func hurt(p: PlayerController, share: float, element: Enums.Element, mode: Enums.Mode) -> float:
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, 0), element)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	return dmg
