class_name SunCourt
extends Node3D
## The Solarch's arena (R4-15, steps 329 and 365; its own node since step 432, so an Aether Fault's hall can have it): a round court
## with four shade pillars on the diagonals, four turnable mirrors on the axes, and the flares and sun-eyes that wake with its
## phases. The Solarch reads it as its `arena`. The numbers are DawnSanctum's (COURT_*, FLARE_*).

var court_posts: Array[MirrorPost] = []
var court_pillars: Array[Vector3] = []
var shades: Array[Rect2] = []
var stones: Array[StaticBody3D] = []
var court_live: Array[bool] = []          # a pillar that has fallen casts no shade (the Solarch's phase 3)
var flares: Array[SunHazard] = []   # asleep until the Solarch's phases wake them
var eyes: Array[SunHazard] = []     # the sun-eyes, the same


## `host` owns the hazards (they count as the place's own); `c` is the court's middle.
static func build(host: DungeonBase, c: Vector3) -> SunCourt:
	var out := SunCourt.new()
	host.add_child(out)
	out._lay(host, c)
	return out


func _lay(host: DungeonBase, c: Vector3) -> void:
	# A pale disc and a gold ring: a round sun-court inside the square room.
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 20.0
	cm.bottom_radius = 20.0
	cm.height = 0.02   # its top stays at 1 cm: any higher hides the red tells drawn on the floor (step 365)
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.82, 0.8, 0.72)
	disc.material_override = dm
	disc.position = c
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 19.4
	tm.outer_radius = 20.0
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.74, 0.28)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.74, 0.28)
	rm.emission_energy_multiplier = 0.5
	ring.material_override = rm
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = c + Vector3(0, 0.05, 0)
	add_child(ring)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at: Vector3 = c + Vector3(sx * DawnSanctum.COURT_PILLAR, 0, sz * DawnSanctum.COURT_PILLAR)
			stones.append(_stone(at))
			court_live.append(true)
			court_pillars.append(at)
			shades.append(Rect2(at.x - DawnSanctum.COURT_SHADE * 0.5, at.z - DawnSanctum.COURT_SHADE * 0.5, DawnSanctum.COURT_SHADE, DawnSanctum.COURT_SHADE))
	# The four mirrors face the middle (yaw: 90 faces west, -90 east, 0 north, 180 south).
	for e in [[Vector3(DawnSanctum.COURT_MIRROR, 0, 0), 90.0], [Vector3(-DawnSanctum.COURT_MIRROR, 0, 0), -90.0],
			[Vector3(0, 0, DawnSanctum.COURT_MIRROR), 0.0], [Vector3(0, 0, -DawnSanctum.COURT_MIRROR), 180.0]]:
		var p := MirrorPost.new()
		p.mirror_name = "court mirror"
		p.start_yaw = e[1]
		p.half_width = 2.0
		p.position = c + e[0]
		add_child(p)
		court_posts.append(p)
	for at in DawnSanctum.FLARE_AT:
		var f := host._sun(SunHazard.flare(c + at, 0.0, host.mode))
		f.set_active(false)
		flares.append(f)
	var mirrors: Array = court_posts.map(func(p): return p.mirror)
	for e in DawnSanctum.COURT_EYES:
		var d: Vector3 = e.to - e.at
		var h := host._sun(SunHazard.beam(c + e.at, atan2(-d.x, -d.z), 0.0, host.mode))
		h.mirrors_override = mirrors
		h.range_m = DawnSanctum.COURT_EYE_RANGE
		h.set_active(false)
		eyes.append(h)


func _stone(at: Vector3) -> StaticBody3D:
	return LevelGeometry.box(self, at + Vector3(0, 2.5, 0), Vector3(2.4, 5.0, 2.4), Color(0.7, 0.68, 0.62))


## For a new try at it: every pillar stands again and the hazards sleep.
func mend() -> void:
	for i in court_live.size():
		if not court_live[i]:
			stones[i] = _stone(court_pillars[i])
			court_live[i] = true
	wake_court(0)


## The court's shade right now: one rect per pillar still standing.
func live_shades() -> Array:
	var out: Array = []
	for i in shades.size():
		if court_live[i]:
			out.append(shades[i])
	return out


## Phase 3: pillar `i` falls (its stone and its shade go). Never the last one: a Glare always has one cool place.
func fall_pillar(i: int) -> void:
	if i < 0 or i >= court_live.size() or not court_live[i] or court_live.count(true) <= 1:
		return
	court_live[i] = false
	var n := stones[i]
	if is_instance_valid(n):
		n.collision_layer = 0   # the way is clear at once; only the stone takes its time
		if not n.is_inside_tree():
			n.queue_free()
			return
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "position:y", n.position.y - 5.4, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation", Vector3(0.16, 0.0, 0.2 if i % 2 == 0 else -0.2), 0.55)
		tw.chain().tween_callback(n.queue_free)
		WaveRing.pulse(self, court_pillars[i], 1.2, 5.0, 0.6, Color(0.75, 0.7, 0.62), 0.6)


## The warning before it falls: the stone trembles harder and harder (looks only).
func shake_pillar(i: int, seconds: float) -> void:
	var n := stones[i]
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var stone := n.get_child(0) as Node3D
	if stone == null:
		return
	var tw := n.create_tween()
	tw.tween_method(func(k: float): stone.position = Vector3(sin(k * 90.0), 0.0, cos(k * 71.0)) * 0.09 * k, 0.0, 1.0, seconds)
	tw.tween_callback(func(): stone.position = Vector3.ZERO)


func pillars_standing() -> int:
	return court_live.count(true)


## The sanctum's own hazards join the fight as it goes on (step 365): `level` is the Solarch's phase, 0 puts them all to sleep.
## `beams` false rests the sun-eyes alone (a Glare: their bounces could cross the shade you must stand in). One that wakes
## always starts with its quiet part, then its whole warning (SunHazard.wake).
func wake_court(level: int, beams: bool = true) -> void:
	for i in flares.size():
		if i < Tuning.SOL_FLARES[level]:
			flares[i].wake(DawnSanctum.FLARE_SHARE_AT[i])
		else:
			flares[i].set_active(false)
	for i in eyes.size():
		if beams and i < Tuning.SOL_EYES[level]:
			eyes[i].wake(0.5 * i)
		else:
			eyes[i].set_active(false)
