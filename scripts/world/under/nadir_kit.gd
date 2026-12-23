class_name NadirKit
extends RefCounted
## Night stone, silver, dull gold and star-glass for the Nadir (step 445): the observatory's underside, where everything that is above the orrery hangs
## upside down. Its one figure is the plumb bob, which points at the nadir. Meshes and materials are shared; BellKit places the parts.

const STARLIGHT := Color(0.72, 0.88, 1.0)     # safe light: pale blue
const LAMP := Color(1.0, 0.84, 0.58)          # lamps and gold


static func stone(shade := 1.0) -> Material:
	return EnvMaterials.flat(Color(0.2, 0.205, 0.27) * shade, Color.BLACK, 0.0, 0.7)


static func silver(shade := 1.0) -> Material:
	return EnvMaterials.flat(Color(0.56, 0.59, 0.66) * shade, Color.BLACK, 0.0, 0.36, 0.4)


static func gold(shade := 1.0) -> Material:
	return EnvMaterials.flat(Color(0.66, 0.5, 0.24) * shade, Color.BLACK, 0.0, 0.4, 0.45)


static func wood() -> Material:
	return EnvMaterials.flat(Color(0.2, 0.14, 0.13), Color.BLACK, 0.0, 0.7)


## Star-glass: dark, with a little of the sky left in it.
static func glass(glow := 0.35) -> Material:
	return EnvMaterials.flat(Color(0.12, 0.15, 0.3), STARLIGHT * 0.5, glow, 0.15)


static func star(energy := 2.0) -> Material:
	return EnvMaterials.flat(STARLIGHT * 0.8, STARLIGHT, energy)


static func lamp(energy := 2.0) -> Material:
	return EnvMaterials.flat(LAMP * 0.8, LAMP, energy)


## A plumb bob, its point at `at`: a turned gold weight on a silver line that runs up out of sight.
static func bob(parent: Node3D, at: Vector3, size := 1.0, line := 5.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	BellKit.part(n, StrikeKit.drum(0.0, 0.34, 0.95, 14), gold(), Vector3(0, 0.475, 0) * size, Vector3.ONE * size)
	BellKit.part(n, StrikeKit.drum(0.34, 0.2, 0.22, 14), gold(1.1), Vector3(0, 1.06, 0) * size, Vector3.ONE * size)
	BellKit.ring(n, 0.34 * size, 0.035 * size, silver(), Vector3(0, 0.94, 0) * size)
	BellKit.part(n, BarrowKit.ball(), glass(0.9), Vector3(0, 1.24, 0) * size, Vector3.ONE * 0.22 * size)
	BellKit.rod(n, Vector3(0, 1.3 * size, 0), Vector3(0, 1.3 * size + line, 0), 0.018, silver())
	return n


## An armillary sphere of `r`: rings one in another round a lit star. Returns the inner rings (turn them).
static func armillary(parent: Node3D, at: Vector3, r: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	BellKit.ring(n, r, r * 0.045, gold(), Vector3.ZERO)
	BellKit.ring(n, r, r * 0.04, silver(), Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	var inner := Node3D.new()
	n.add_child(inner)
	for k in 3:
		BellKit.ring(inner, r * (0.86 - 0.17 * k), r * 0.035, silver() if k % 2 == 0 else gold(), Vector3.ZERO, Vector3(0.5 + 0.9 * k, 0.4 * k, 0.7 - 0.8 * k))
	BellKit.part(inner, BarrowKit.ball(), star(1.6), Vector3.ZERO, Vector3.ONE * r * 0.36)
	return inner


## A small star on a pin: the points of a constellation let into a floor or a frame.
static func pin(parent: Node3D, at: Vector3, size := 0.12) -> MeshInstance3D:
	return BellKit.part(parent, BarrowKit.ball(), star(1.8), at, Vector3(size, size * 0.6, size) * 2.0)


## A light that costs no shadow.
static func glow(parent: Node3D, at: Vector3, color: Color, energy := 1.0, reach := 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	parent.add_child(l)
	return l


## A puzzle's blow on one player: a share of max HP (x the mode), never the one that kills. Returns the damage.
static func hurt(p: PlayerController, share: float, element: Enums.Element, mode: Enums.Mode) -> float:
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, 0), element)
	if p.hp > p.max_hp * MoonHazard.FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	return dmg
