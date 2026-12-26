class_name SpellFx
## Spell and status effects (GDD 21 §5, V3 and V4). Clarity first: routine effects are small, short
## and low in alpha so they never hide an enemy's telegraph (red outlines, held tells); weight goes
## to what is big (a nova bursts wide, a bolt only pops). Glow stays on aether: these are additive
## unshaded particles, never lights. Everything frees itself. EVOSHARD_NO_SPELLFX turns it off
## (for before/after renders and benchmarks).

static var enabled := not OS.has_environment("EVOSHARD_NO_SPELLFX")

## Per element: the spark colours (core, edge) and how its trail moves.
const LOOK := {
	Enums.Element.FIRE: {"core": Color(1.0, 0.9, 0.55), "edge": Color(1.0, 0.45, 0.12), "rise": 1.6},
	Enums.Element.THUNDER: {"core": Color(1.0, 1.0, 0.85), "edge": Color(1.0, 0.92, 0.3), "rise": 0.0},
	Enums.Element.WATER: {"core": Color(0.9, 1.0, 1.0), "edge": Color(0.45, 0.8, 1.0), "rise": -2.0},
	Enums.Element.DARK: {"core": Color(0.85, 0.7, 1.0), "edge": Color(0.5, 0.3, 0.8), "rise": 0.5},
	Enums.Element.GROUND: {"core": Color(0.9, 0.8, 0.6), "edge": Color(0.65, 0.5, 0.3), "rise": -1.0},
	Enums.Element.NEUTRAL: {"core": Color(1, 1, 1), "edge": Color(0.8, 0.85, 0.95), "rise": 0.0},
}


static func look(element: int) -> Dictionary:
	return LOOK.get(element, LOOK[Enums.Element.NEUTRAL])


## How big a spell reads (0.3 a bolt .. 1.0 a big burst): shape, then its power and radius.
static func weight(s: SpellDef) -> float:
	match s.shape:
		SpellDef.Shape.BURST:
			return clampf(0.6 + s.radius * 0.1 + s.mult * 0.04, 0.6, 1.0)
		SpellDef.Shape.LINE, SpellDef.Shape.STAR:
			return 0.8
		SpellDef.Shape.HEAL:
			return 0.4
	return clampf(0.2 + s.mult * 0.05, 0.2, 0.45)


## Cast flash at the hands: a short bright puff in the spell's colours; bigger for a heavy spell.
static func cast_flash(parent: Node, at: Vector3, element: int, w: float) -> void:
	if not enabled or parent == null:
		return
	var l := look(element)
	var p := _puff(int(6 + 10 * w), 0.22, 0.2 + 0.2 * w, l, 1.5 + 2.0 * w, 0.08)
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## A trail behind a projectile: a thin stream of motes in the element's way (embers climb, drops
## fall, sparks crackle short, motes drift). A child of the projectile; stops with it.
static func trail(shot: Node3D, element: int) -> void:
	if not enabled or shot == null:
		return
	var l := look(element)
	var p := GroundFx._particles(14, 0.35, 0.11, true)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.08
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.6 if element != Enums.Element.THUNDER else 1.6
	pm.gravity = Vector3(0, l.rise, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.color_ramp = GroundFx._ramp([Color(l.core, 0.8), Color(l.edge, 0.55), Color(l.edge, 0.0)])
	p.local_coords = false    # the motes stay where the shot was: that is the trail
	DrawnFrame.of(shot).add_child(p)
	p.emitting = true


## The Ember Bolt's body (instead of the plain ball): a small hot core at the front (the brightest,
## sharpest part, so the eye reads the direction), a teardrop flame streaming behind it (crossed flat
## and upright, so it reads from any camera angle) and a darker red tail behind that. Three alpha
## shapes at most, the tail lower in value (Riot's "primary vs secondary" rule). The flame flickers in
## length. Visual only: the hit radius still comes from the shot's size. `dir` is the flight direction.
static func fire_bolt(shot: Node3D, dir: Vector3, s: float = 1.0) -> void:
	if not enabled or shot == null:
		return
	FinisherFx._hide_orb(shot)
	var pivot := Node3D.new()
	pivot.rotation.y = atan2(-dir.x, -dir.z)   # local -Z is the flight direction
	pivot.scale = Vector3.ONE * s   # a charged bolt is bigger (step 528)
	DrawnFrame.of(shot).add_child(pivot)
	var tex := FinisherFx.flame_texture()
	var flicker: Array = []
	# [length, width, colour, additive, crossed]
	for layer in [
			[2.3, 0.62, Color(0.62, 0.1, 0.03, 0.5), false, false],   # the dark red tail, behind
			[1.5, 0.55, Color(1.0, 0.48, 0.1, 0.85), true, true],      # the orange flame
			[0.7, 0.3, Color(1.0, 0.9, 0.55, 0.95), true, true]]:      # the pale-yellow heart
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if layer[3] else BaseMaterial3D.BLEND_MODE_MIX
		mat.albedo_texture = tex
		mat.albedo_color = layer[2]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_receive_shadows = true
		for crossed in (2 if layer[4] else 1):
			var q := QuadMesh.new()
			q.size = Vector2(layer[1], layer[0])
			q.center_offset = Vector3(0, layer[0] * 0.5, 0)   # the round base at the head, the tip streaming back
			var mi := MeshInstance3D.new()
			mi.mesh = q
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var side := Vector3.RIGHT if crossed == 0 else Vector3.UP
			var tip := Vector3.BACK                      # the quad's tip points backwards
			mi.transform.basis = Basis(side, tip, side.cross(tip))
			mi.position = Vector3(0, 0, 0.12)
			pivot.add_child(mi)
			flicker.append(mi)
	# The hot core: a small bright ball at the front, the sharpest edge of the shape.
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	core.mesh = sm
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color(1.0, 0.93, 0.62)
	core.material_override = cm
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(core)
	# Flicker: the flame's length breathes, each shape out of step with the others.
	for i in flicker.size():
		var mi: MeshInstance3D = flicker[i]
		var t := mi.create_tween().set_loops()
		var a := 1.0 + 0.16 * (1 + i % 3)
		t.tween_property(mi, "scale:y", a, 0.07 + 0.015 * i)
		t.tween_property(mi, "scale:y", 2.0 - a, 0.09 + 0.01 * i)


## Minor Mend, in phases (realtimevfx heal feedback: activation, buildup, release, aftermath; calm
## parts and one punchy one). Buildup: soft motes are drawn in to the chest. Release (as the cast
## ends): a mint ring pulse and a soft glow on the body, the brightest moment. Aftermath: a few motes
## rise slowly off the body. Calm on purpose: few, soft, round, slow, nothing pure white (Riot's
## support-spell rule); cool mint with rising round motes, so it never reads as poison's falling
## bubbles. `body` is the caster; `delay` is the cast time. Visual only.
static func mend(body: Node3D, delay: float = 0.4) -> void:
	if not enabled or body == null:
		return
	var mint := Color(0.5, 1.0, 0.68)
	var chest := Vector3(0, 1.0, 0)
	# Buildup: motes on a sphere around the body, pulled in to the chest.
	var gather := GroundFx._particles(14, delay, 0.2, true)
	var gm: ParticleProcessMaterial = gather.process_material
	gm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	gm.emission_sphere_radius = 1.3
	gm.direction = Vector3.ZERO
	gm.spread = 0.0
	gm.initial_velocity_min = 0.0
	gm.initial_velocity_max = 0.0
	gm.radial_accel_min = -9.0
	gm.radial_accel_max = -9.0
	gm.scale_min = 0.6
	gm.scale_max = 1.0
	gm.color_ramp = GroundFx._ramp([Color(mint, 0.0), Color(mint, 0.65), Color(mint.lightened(0.3), 0.0)])
	body.add_child(gather)
	gather.position = chest
	gather.emitting = true
	gather.get_tree().create_timer(delay + 0.2, false).timeout.connect(gather.queue_free)
	var who: WeakRef = weakref(body)   # the caster may be gone by then (a region change mid-cast)
	body.get_tree().create_timer(delay, false).timeout.connect(func():
		if who.get_ref() != null:
			mend_release(who.get_ref()))


## Minor Mend's release (a mint ring pulse, a soft glow) and aftermath (motes rising off the body).
static func mend_release(body: Node3D) -> void:
	if not enabled or not is_instance_valid(body) or not body.is_inside_tree():
		return
	var mint := Color(0.5, 1.0, 0.68)
	RewardFx.ring(body.get_parent(), body.global_position, mint, 2.6, 0.7)
	FinisherFx.flash(body, body.global_position + Vector3(0, 1.0, 0), mint, 1.25, 0.3)
	var rise := GroundFx._particles(16, 1.2, 0.22, true)
	var rm: ParticleProcessMaterial = rise.process_material
	rm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	rm.emission_sphere_radius = 0.55
	rm.direction = Vector3.UP
	rm.spread = 20.0
	rm.initial_velocity_min = 0.5
	rm.initial_velocity_max = 0.9
	rm.gravity = Vector3.ZERO
	rm.scale_min = 0.6
	rm.scale_max = 1.0
	rm.color_ramp = GroundFx._ramp([Color(mint.lightened(0.25), 0.7), Color(mint, 0.45), Color(mint, 0.0)])
	rise.one_shot = true
	rise.explosiveness = 0.35
	body.add_child(rise)
	rise.position = Vector3(0, 0.5, 0)
	rise.emitting = true
	rise.finished.connect(rise.queue_free)


## The impact, sized to the spell's weight: a bolt pops small, a nova bursts wide with a ring.
static func impact(parent: Node, at: Vector3, element: int, w: float) -> void:
	if not enabled or parent == null:
		return
	var l := look(element)
	var p := _puff(int(8 + 40 * w), 0.4 + 0.3 * w, 0.14 + 0.06 * w, l, 2.5 + 4.5 * w, 0.25 + 0.4 * w)
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	if w >= 0.55:
		RewardFx.ring(parent, Vector3(at.x, 0.0, at.z), l.edge, 1.4 + 3.0 * w, 0.35)


## Step 539 (Inferno Pillar): one pillar of flame, `r` m to a side: torn tongues (the evolution films' fire) racing up out of a glowing patch of
## ground, a darker orange body behind them so it reads against a bright field, and embers climbing off it.
static var _tongue: ShaderMaterial

static func pillar(parent: Node, at: Vector3, r: float) -> void:
	if not enabled or parent == null:
		return
	if _tongue == null:
		_tongue = ShaderMaterial.new()
		_tongue.shader = load("res://scripts/visuals/shaders/evolve_flame.gdshader")
		_tongue.set_shader_parameter(&"bright", 0.8)
	var glow := FinisherFx._unshaded(Color(1.0, 0.42, 0.08, 0.0), true)
	glow.albedo_texture = GroundFx.soft_texture()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * r * 2.2
	var patch := FinisherFx._put(parent, disc, glow, at + Vector3(0, 0.05, 0))
	var t := patch.create_tween()
	t.tween_property(glow, "albedo_color:a", 0.45, 0.06)
	t.tween_property(glow, "albedo_color:a", 0.0, 0.7)
	t.tween_callback(patch.queue_free)
	for layer in [[9, 1.5, 0.35, null], [8, 2.3, 0.5, _tongue]]:   # [tongues, height, how far they start apart, the fire (null = the darker body)]
		var p := GroundFx._particles(layer[0], 0.95, 1.0, false)
		p.one_shot = true
		p.explosiveness = 0.8
		p.local_coords = false
		var q := p.draw_pass_1 as QuadMesh
		var h: float = layer[1] * r / 1.3
		q.size = Vector2(h * 0.8, h)
		q.center_offset = Vector3(0, h * 0.42, 0)
		if layer[3] != null:
			q.material = layer[3]
		else:
			(q.material as StandardMaterial3D).albedo_texture = FinisherFx.flame_texture()
		var pm: ParticleProcessMaterial = p.process_material
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = r * layer[2]
		pm.direction = Vector3.UP
		pm.spread = 6.0   # rooted: they stand and tear, they don't fly off
		pm.initial_velocity_min = 0.1
		pm.initial_velocity_max = 0.7
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.6
		pm.scale_max = 1.2
		if layer[3] == null:
			pm.color_ramp = GroundFx._ramp([Color(0.95, 0.35, 0.05, 0.0), Color(0.9, 0.3, 0.04, 0.6), Color(0.55, 0.12, 0.02, 0.35), Color(0.3, 0.07, 0.02, 0.0)])
		parent.add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)
	var e := _puff(10, 0.7, 0.13, look(Enums.Element.FIRE), 5.0, r)
	(e.process_material as ParticleProcessMaterial).spread = 30.0   # up, not out
	parent.add_child(e)
	e.global_position = at + Vector3(0, 0.3, 0)
	e.emitting = true
	e.finished.connect(e.queue_free)


# --- Step 548: the learned spells ------------------------------------------------------------

## Maelstrom: arms of water winding in to the middle, over a wide splash.
static func whirl(parent: Node, at: Vector3, r: float, element: int) -> void:
	if not enabled or parent == null:
		return
	var l := look(element)
	var root := FxKit.root_at(parent, at + Vector3(0, 0.25, 0), 1.2)
	for ring in 2:
		for i in 4:
			var pts := []
			for k in 13:   # an arm: from the rim in to the middle, half a turn on
				var t := k / 12.0
				var a := TAU * i / 4.0 + ring * 0.8 + t * PI
				pts.append(Vector3(cos(a), 0, sin(a)) * lerpf(r * (1.0 - 0.25 * ring), 0.3, t) + Vector3(0, 0.15 + 0.5 * t + 0.25 * ring, 0))
			var arm := FxKit.part(root, FxKit.ribbon(pts, 0.5, 0.8), FxKit.RIBBON, l.core, l.edge)
			FxKit.life(arm, 0.12 + 0.08 * ring, 0.2, 0.4, 1.15, Vector3.ZERO, 2.6, true)
	var drops := GroundFx.spray(r, 5.0, 30)
	root.add_child(drops)
	drops.restart()


## Dread Howl: two dark rings rushing out over the ground to its whole reach.
static func howl(parent: Node, at: Vector3, r: float, color: Color) -> void:
	if not enabled or parent == null:
		return
	RewardFx.ring(parent, at, color, r, 0.45)
	RewardFx.ring(parent, at + Vector3(0, 0.6, 0), color.darkened(0.35), r * 0.8, 0.6)
	var l := look(Enums.Element.DARK)
	impact(parent, at + Vector3(0, 1.0, 0), Enums.Element.DARK, 0.5)
	var root := FxKit.root_at(parent, at + Vector3(0, 1.0, 0), 0.9)
	for i in 8:
		var way := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		var streak := FxKit.part(root, FxKit.ribbon([way * 0.6, way * 1.3, way * 2.0], 0.3, 0.9), FxKit.RIBBON, l.core, l.edge)
		FxKit.life(streak, 0.08, 0.05, 0.35, 0.6, way * (r - 2.0))


## Chain Spark: a bolt from point to point, each leap a beat after the last, each drawn along two paths so it crackles.
static func chain(parent: Node, pts: Array, element: int, big: float = 1.0) -> void:
	if not enabled or parent == null or pts.size() < 2:
		return
	var l := look(element)
	var root := FxKit.root_at(parent, pts[0], 1.2)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i] - pts[0]
		var b: Vector3 = pts[i + 1] - pts[0]
		for k in 2:
			var bolt := FxKit.part(root, FxKit.ribbon(FxKit.bolt_points(a, b, 7, 0.32), (0.26 - 0.1 * k) * big), FxKit.RIBBON, l.core, l.edge)
			_after(bolt, 0.05 * i + 0.05 * k, func(n): FxKit.life(n, 0.04, 0.1, 0.2))
		var spark := FxKit.part(root, FxKit.puff(), FxKit.PUFF, l.core, l.edge, b)
		spark.scale = Vector3.ONE * 1.2 * big
		_after(spark, 0.05 * i + 0.02, func(n): FxKit.life(n, 0.05, 0.06, 0.25, 0.3))


## Shows `n` after `wait` seconds and starts it off; nothing if it is gone by then.
static func _after(n: Node3D, wait: float, start: Callable) -> void:
	if wait <= 0.0:
		start.call(n)
		return
	n.visible = false
	var ref: WeakRef = weakref(n)
	n.get_tree().create_timer(wait, false).timeout.connect(func():
		var there = ref.get_ref()
		if there != null:
			there.visible = true
			start.call(there))


## Falling Star on its way down: a pale core with a violet tail, slow at first and fast at the end. `zone` is the spot it lands on.
static func star_fall(zone: Node3D, secs: float) -> void:
	if not enabled or zone == null:
		return
	var l := look(Enums.Element.DARK)
	var star := Node3D.new()
	zone.add_child(star)
	star.position = Vector3(2.5, 15.0, -4.0)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.68
	core.mesh = sm
	core.material_override = FinisherFx._unshaded(Color(0.97, 0.92, 1.0), false)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.add_child(core)
	var halo := FxKit.part(star, FxKit.puff(), FxKit.PUFF, l.core, l.edge)
	halo.scale = Vector3.ONE * 1.9
	var back := star.position.normalized()
	FxKit.part(star, FxKit.ribbon([Vector3.ZERO, back * 1.8, back * 4.2], 0.7, 0.7), FxKit.RIBBON, l.core, l.edge)
	var tw := star.create_tween()
	tw.tween_property(star, "position", Vector3(0, 0.3, 0), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(star.queue_free)


## Falling Star lands: a flash, shards of light thrown up and a ring to its whole reach.
static func star_hit(parent: Node, at: Vector3, r: float, element: int) -> void:
	if not enabled or parent == null:
		return
	var l := look(element)
	FinisherFx.flash(parent, at + Vector3(0, 0.8, 0), l.core, 2.2, 0.2)
	impact(parent, at + Vector3(0, 0.4, 0), element, 1.0)
	RewardFx.ring(parent, at, l.edge, r, 0.5)
	var root := FxKit.root_at(parent, at, 1.2)
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var way := Vector3(cos(a), 1.5, sin(a)).normalized()
		var shard := FxKit.part(root, FxKit.ribbon([way * 0.4, way * 1.5, way * 2.8], 0.4, 0.9), FxKit.RIBBON, l.core, l.edge)
		FxKit.life(shard, 0.07, 0.08, 0.4, 0.4, way * 0.8)


## Rot Cloud: low green puffs rolling over its circle and bubbles bursting in them. Thin enough to see a tell through.
static func rot(zone: Node3D, r: float) -> void:
	if not enabled or zone == null:
		return
	var col := GroundFx.TOXIC
	var p := GroundFx.spores(r, 1.0, 26)
	p.preprocess = 0.4
	(p.process_material as ParticleProcessMaterial).color_ramp = GroundFx._ramp([Color(col, 0.0), Color(col.darkened(0.3), 0.6), Color(col.darkened(0.5), 0.45), Color(col.darkened(0.5), 0.0)])
	zone.add_child(p)
	p.emitting = true
	var b := GroundFx.bubbles(r * 0.9, 12)
	zone.add_child(b)
	b.emitting = true


const MINT := Color(0.5, 1.0, 0.68)

## Mending Ring: a few mint motes climbing off its circle.
static func mending(zone: Node3D, r: float) -> void:
	if not enabled or zone == null:
		return
	var p := GroundFx.bubbles(r * 0.95, 16)
	p.lifetime = 1.6
	(p.process_material as ParticleProcessMaterial).color_ramp = GroundFx._ramp([Color(MINT, 0.0), Color(MINT.lightened(0.25), 0.75), Color(MINT, 0.0)])
	(p.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.2, 0)
	zone.add_child(p)
	p.emitting = true


## One pulse of it on a body: a small soft glow, no ring (it comes every second).
static func mend_mote(body: Node3D) -> void:
	if enabled and body != null and body.is_inside_tree():
		FinisherFx.flash(body, body.global_position + Vector3(0, 0.9, 0), MINT, 0.7, 0.25)


static func _puff(amount: int, life: float, quad: float, l: Dictionary, speed: float, radius: float) -> GPUParticles3D:
	var p := GroundFx._particles(amount, life, quad, true)
	p.one_shot = true
	p.explosiveness = 0.95
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.4
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, l.rise * 0.5, 0)
	pm.damping_min = 3.0
	pm.damping_max = 6.0
	pm.color_ramp = GroundFx._ramp([Color(l.core, 0.9), Color(l.edge, 0.7), Color(l.edge, 0.0)])
	return p


# --- V4: statuses on the body ----------------------------------------------------------------

## Per status: sparks (Jolt/Shock), frost (Chill/Numb), bubbles (Poison), embers (Burn). Few, small,
## close to the body and low in alpha: they say "this one is Jolted" at a glance, never cover it.
const STATUS_LOOK := {
	Enums.Status.SHOCK: {"kind": "sparks", "col": Color(1.0, 0.95, 0.4), "n": 6},
	Enums.Status.CHILL: {"kind": "frost", "col": Color(0.7, 0.92, 1.0), "n": 6},
	Enums.Status.NUMB: {"kind": "frost", "col": Color(0.55, 0.8, 1.0), "n": 8},
	Enums.Status.POISON: {"kind": "bubbles", "col": Color(0.6, 0.85, 0.3), "n": 6},
	Enums.Status.BURN: {"kind": "embers", "col": Color(1.0, 0.5, 0.15), "n": 6},
}


## A small looping effect for a status, to be a child of the body (null if it has none).
static func status_effect(kind: int, height: float, radius: float) -> GPUParticles3D:
	if not enabled or not STATUS_LOOK.has(kind):
		return null
	var s: Dictionary = STATUS_LOOK[kind]
	var col: Color = s.col
	var life := 0.9
	var quad := 0.1
	match s.kind:
		"sparks": life = 0.35; quad = 0.12
		"frost": life = 1.3; quad = 0.14
		"bubbles": life = 1.1; quad = 0.18
		"embers": life = 0.8; quad = 0.12
	var p := GroundFx._particles(s.n, life, quad, s.kind != "bubbles")
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE   # on the skin, not inside the body
	pm.emission_sphere_radius = maxf(radius, 0.3)
	pm.direction = Vector3.UP
	pm.scale_min = 0.6
	pm.scale_max = 1.1
	match s.kind:
		"sparks":   # short, jittery, hop off the body
			pm.spread = 180.0
			pm.initial_velocity_min = 1.0
			pm.initial_velocity_max = 2.4
			pm.gravity = Vector3.ZERO
			pm.damping_min = 4.0
			pm.damping_max = 7.0
			pm.color_ramp = GroundFx._ramp([Color(1, 1, 0.9, 0.95), Color(col, 0.8), Color(col, 0.0)])
		"frost":    # pale flakes sink slowly
			pm.spread = 60.0
			pm.direction = Vector3.DOWN
			pm.initial_velocity_min = 0.1
			pm.initial_velocity_max = 0.3
			pm.gravity = Vector3(0, -0.4, 0)
			pm.color_ramp = GroundFx._ramp([Color(col, 0.0), Color(col, 0.75), Color(col, 0.0)])
		"bubbles":  # rise, wobble out, pop
			pm.spread = 25.0
			pm.initial_velocity_min = 0.3
			pm.initial_velocity_max = 0.6
			pm.gravity = Vector3(0, 0.25, 0)
			pm.color_ramp = GroundFx._ramp([Color(col, 0.0), Color(col, 0.6), Color(col.lightened(0.3), 0.0)])
		"embers":
			pm.spread = 40.0
			pm.initial_velocity_min = 0.4
			pm.initial_velocity_max = 0.9
			pm.gravity = Vector3(0, 0.8, 0)
			pm.color_ramp = GroundFx._ramp([Color(1, 0.9, 0.5, 0.9), Color(col, 0.7), Color(col, 0.0)])
	p.position = Vector3(0, height * 0.55, 0)
	p.emitting = true
	return p
