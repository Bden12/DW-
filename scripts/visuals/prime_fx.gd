class_name PrimeFx
extends RefCounted
## Step 730 (docs/PLAN-primes.md section 5): what a Prime weapon's every-4th-attack effect looks and sounds like. One sign runs through
## all of it: a pale four-pointed star, on the blow that flies, where one lands, and turning round a Prime on the ground. Each weapon
## type has a shape and a sound of its own besides (`prime_<type>` in SfxSynth, the same chime over its own body).
## Never orange or red: a Prime ring used to look like an enemy's warning. Visual only: no dice, no lights.

const COLOR := Color(0.55, 0.92, 1.0)
const CORE := Color(0.92, 1.0, 1.0)


static func _on() -> bool:
	return FinisherFx.enabled and SpellFx.enabled


## The type's sound, once an effect however many waves or rounds it has.
static func sound(t: Enums.WeaponType, at: Vector3) -> void:
	Sfx.play("prime_" + String(Enums.WEAPON_TYPE_NAMES[t]).to_lower(), at + Vector3(0, 0.6, 0), -9.0, 1.0, true)


static func _star(size: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = RoundFx._star_mesh(1.0, 0.2, 0.06)
	mi.material_override = ShotFx._mat(color, 0.9)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * size
	return mi


## The star opening flat where an effect goes off or lands.
static func mark(parent: Node, at: Vector3, size: float) -> void:
	if not _on() or parent == null:
		return
	var mi := _star(size * 0.3, COLOR)
	parent.add_child(mi)
	mi.global_position = at + Vector3(0, 0.12, 0)
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3.ONE * size, 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(mi, "rotation:y", PI * 0.25, 0.34)
	t.tween_property(mi.material_override, "albedo_color:a", 0.0, 0.2).set_delay(0.14)
	t.chain().tween_callback(mi.queue_free)


## The star riding on a wave, a spike or a round; `up` lifts it clear of a fat shell.
static func ride(shot: Projectile, size: float, up := 0.0) -> void:
	if not _on() or shot == null:
		return
	var pivot := Node3D.new()
	pivot.name = "PrimeStar"
	pivot.position.y = up
	DrawnFrame.of(shot).add_child(pivot)
	pivot.add_child(_star(size, COLOR))
	var core := _star(size * 0.5, CORE)
	core.position.y = 0.05
	pivot.add_child(core)
	var t := pivot.create_tween().set_loops()
	t.tween_property(pivot, "rotation:y", TAU, 0.45).from(0.0)


## Blunt: two rings racing out from under you, one after the other.
static func shockwave(parent: Node, at: Vector3, radius: float) -> void:
	if not _on() or parent == null:
		return
	mark(parent, at, minf(radius * 0.4, 1.6))
	RewardFx.ring(parent, at, CORE, radius * 0.6, 0.22)
	RewardFx.ring(parent, at, COLOR, radius, 0.36)


## Crush: the ground splits where the head landed, and chunks of it jump.
static func aftershock(parent: Node, at: Vector3, radius: float) -> void:
	if not _on() or parent == null:
		return
	var rng := RandomNumberGenerator.new()   # its own, so a seeded run's dice don't move
	rng.seed = hash(at)
	mark(parent, at, radius * 0.45)
	RewardFx.ring(parent, at, COLOR, radius, 0.3)
	FinisherFx._cracks(parent, at, radius, rng)
	FinisherFx._debris(parent, at, radius, rng)


## Force: crescents of pressure rolling out as wide and as far as the palm reaches.
static func palm(parent: Node, at: Vector3, dir: Vector3, reach: float, arc: float) -> void:
	if not _on() or parent == null:
		return
	for i in 3:
		var mat := FinisherFx._unshaded(Color(CORE if i == 0 else COLOR, 0.85 - i * 0.2), true)
		var mi := FinisherFx._put(parent, FinisherFx.arc_strip(0.82, 1.0, arc * 0.5, 20, false), mat, at + Vector3(0, 0.8, 0))
		mi.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
		mi.scale = Vector3.ONE * 0.5
		var t := mi.create_tween().set_parallel(true)
		t.tween_property(mi, "scale", Vector3.ONE * reach * (1.0 - i * 0.18), 0.24).set_delay(i * 0.05).set_ease(Tween.EASE_OUT)
		t.tween_property(mat, "albedo_color:a", 0.0, 0.26).set_delay(i * 0.05 + 0.12)
		t.chain().tween_callback(mi.queue_free)
	mark(parent, at + dir * 0.9 + Vector3(0, 0.7, 0), 0.9)


## A Prime on the ground: two thin rings crossing round the gem, turning, and the star under it. A shape, so it is told apart without
## colour, and its own colour whatever a loot filter's rule paints the rest.
static func drop_sign(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "PrimeSign"
	parent.add_child(root)
	var m := TorusMesh.new()
	m.inner_radius = 0.4
	m.outer_radius = 0.45
	m.rings = 28
	m.ring_segments = 6
	for tilt in [-0.95, 0.95]:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = ShotFx._mat(COLOR, 0.95)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.x = tilt
		root.add_child(mi)
	var star := _star(0.95, COLOR)
	star.position.y = -0.2
	root.add_child(star)
	return root
