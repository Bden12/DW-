class_name FieldFights
extends RefCounted
## Step 513: the staging of the field events that are fights (FieldArea makes their packs).
##   elite      a war banner stands in the pack: while it does they take less and hit faster. Break it.
##   colour     an altar crystal: every one of the pack that falls feeds it, and full it bursts in shards
##   rockslide  rocks come down on red circles through the ambush; the slide leaves an ore seam to break
##   burrow     the tunnel caves in when the last digger falls, and what they hoarded comes up

const SPOILS_SHARDS := 20   # an Elite's camp, beside its chest
const BANNER_HITS := 4
const BANNER_REACH := 9.0
const COLOUR_SHARDS := 45
const COLOUR_GOLD := 25
const BURROW_SHARDS := 25
const BURROW_GOLD := 30
const ORE_SHARDS := 35
const ORE_HITS := 3
const SLIDE_ROCKS := 6
const SLIDE_GAP := 0.9
const SLIDE_WARN := 1.2
const SLIDE_SHARE := 0.08
const SLIDE_RADIUS := 1.9


static func pay(f: FieldArea, ev: Dictionary) -> void:
	match ev.kind:
		&"elite":
			if ev.has("banner"):
				ev.banner.live = false
				_fell_banner(ev)
			f.event_reward.emit(SPOILS_SHARDS, 0, ev.at + Vector3(0, 0.5, 0))
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(2.0, 0, 0.6), ev.at), "event_rich")
			EventStage.payoff(f, ev.at, EventStage.GOLD, 1)
		&"colour":
			f.event_reward.emit(COLOUR_SHARDS, COLOUR_GOLD, ev.at + Vector3(0, 0.8, 1.4))
			EventStage.payoff(f, ev.at, ev.get("glow", EventStage.AETHER), 1)
			if f.is_inside_tree():
				Sfx.play("crystal_shatter", ev.at + Vector3(0, 1, 0), 0.0)
			if ev.has("crystal"):
				ev.crystal.queue_free()
				ev.crystal_solid.queue_free()
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 2.2), ev.at), "event")
		&"burrow":
			f.event_reward.emit(BURROW_SHARDS, BURROW_GOLD, ev.at + Vector3(0, 0.5, 0))
			EventStage.thud(f, ev.at, 2.6)
			EventStage.payoff(f, ev.at, EventStage.GOLD, 0)
			if f.is_inside_tree():
				Sfx.play("vault_rock_fall", ev.at, -3.0)
			FieldEventKit._reward_chest(f, ev, f.settle(ev.at + Vector3(1.6, 0, 1.0), ev.at), "event")
		&"rockslide":
			_ore(f, ev)


# --- The Elite's banner ------------------------------------------------------------------------------

static func banner(f: FieldArea, ev: Dictionary) -> void:
	var b := StrikeProp.make(f, ev.at, BANNER_HITS, 0.5, "strike_wood")
	b.height = 3.2
	b.note = "the banner falls!"
	b.break_sound = "banner_break"
	var pole := EnvMaterials.flat(Color(0.3, 0.22, 0.14))
	var red := EnvMaterials.flat(Color(0.52, 0.1, 0.07))
	_plank(b, Vector3(0.12, 3.4, 0.12), Vector3(0, 1.7, 0), pole)
	_plank(b, Vector3(1.25, 0.09, 0.09), Vector3(0, 3.1, 0), pole)
	_plank(b, Vector3(1.1, 1.5, 0.05), Vector3(0, 2.33, 0.03), red)
	for x: float in [-0.36, 0.36]:   # swallow-tailed
		_plank(b, Vector3(0.38, 0.5, 0.05), Vector3(x, 1.4, 0.03), red)
	_plank(b, Vector3(0.44, 0.44, 0.07), Vector3(0, 2.4, 0.03), EnvMaterials.flat(EventStage.GOLD)).rotation.z = PI * 0.25
	EventStage.deep(b, &"skull", Vector3(0, 3.4, 0.05), 0.2)
	for i in 6:   # stones packed round the foot
		var a := TAU * i / 6.0
		EventStage.rock(b, f.theme, Vector3(cos(a) * 0.34, -0.05, sin(a) * 0.34), 0.17, a * 2.0)
	EventStage.deep(f, &"stores", ev.at + Vector3(1.6, 0, -1.7), 0.8, -0.6)
	ev["banner"] = b
	ev["banner_t"] = 0.0
	b.broken.connect(func():
		_fell_banner(ev)
		f.field_event.emit(&"banner", "The war banner falls! The pack loses heart.", ev.at))


static func _plank(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.position = at
	m.material_override = mat
	parent.add_child(m)
	return m


static func _fell_banner(ev: Dictionary) -> void:
	var b: StrikeProp = ev.banner
	if not b.is_inside_tree() or b.has_meta(&"down"):
		return
	b.set_meta(&"down", true)
	var tw := b.create_tween()
	tw.tween_property(b, "rotation:x", PI * 0.46, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Every second the standing banner reaches the pack round it.
static func banner_tick(ev: Dictionary, delta: float) -> void:
	if not ev.has("banner") or not ev.banner.live:
		return
	ev.banner_t -= delta
	if ev.banner_t > 0.0:
		return
	ev.banner_t = 1.0
	for e in ev.enemies:
		if is_instance_valid(e) and not e.is_dead() and EventStage.flat(WorldPos.of(e), ev.at) <= BANNER_REACH:
			e.statuses.apply(Enums.Status.FORTIFIED, 0.0, 0.0, false, 1.6)
			e.statuses.apply(Enums.Status.RALLIED, 0.0, 0.0, false, 1.6)


# --- The colour pack's altar -------------------------------------------------------------------------

## The altar stands before the pack is made (its spots clear it); `light_altar` gives it the pack's colour.
static func altar(f: FieldArea, ev: Dictionary) -> void:
	var root := Node3D.new()
	root.position = ev.at
	f.add_child(root)
	for i in 6:
		var a := TAU * i / 6.0
		EventStage.rock(root, f.theme, Vector3(cos(a), -0.1, sin(a)) * 1.1, 0.34, a * 2.0)
	ev["altar"] = root
	ev["crystal_solid"] = EventStage.solid(root, 0.6, 2.0)


static func light_altar(ev: Dictionary) -> void:
	var glow: Color = Affinity.data(ev.affinity).get("glow", EventStage.AETHER) if ev.affinity != 0 else EventStage.AETHER
	var root: Node3D = ev.altar
	var mat := EnvMaterials.flat(glow.darkened(0.55), glow, 0.12, 0.25).duplicate() as StandardMaterial3D
	var crystal := Node3D.new()
	root.add_child(crystal)
	for i in 4:   # one tall, three leaning on it
		var s := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.0
		pm.bottom_radius = 0.34 if i == 0 else 0.2
		pm.height = 2.3 if i == 0 else 1.2
		pm.radial_segments = 6
		pm.rings = 1
		s.mesh = pm
		s.material_override = mat
		var a := TAU * i / 3.0
		if i == 0:
			s.position.y = 1.1
		else:
			s.position = Vector3(cos(a) * 0.36, 0.5, sin(a) * 0.36)
			s.rotation = Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4)
		crystal.add_child(s)
	ev["crystal"] = crystal
	ev["altar_mat"] = mat
	ev["altar_ring"] = EventStage.safe_ring(root, Vector3.ZERO, 1.9, glow)
	ev["altar_light"] = EventStage.light(root, glow, 0.0, 7.0, 1.6)
	ev["fed"] = {}
	ev["glow"] = glow


static func altar_tick(f: FieldArea, ev: Dictionary) -> void:
	if not ev.has("fed"):
		return
	var n: int = ev.enemies.size()
	for i in n:
		var e = ev.enemies[i]
		var here: bool = is_instance_valid(e)
		if ev.fed.has(i) or (here and not e.is_dead()):
			continue
		ev.fed[i] = true
		if here and f.is_inside_tree():
			RewardFx.motes_to(f, WorldPos.of(e), ev.altar, ev.glow, 7)
			Sfx.play("star_node_charge", ev.at + Vector3(0, 1.4, 0), -3.0, 0.8 + 0.5 * ev.fed.size() / n)
	var k := float(ev.fed.size()) / maxf(n, 1.0)
	EventStage.warn_to(ev.altar_ring, k)
	(ev.altar_mat as StandardMaterial3D).emission_energy_multiplier = lerpf(0.12, 1.8, k)
	ev.altar_light.light_energy = 2.4 * k


# --- The rockslide -----------------------------------------------------------------------------------

## Called when the ambush springs.
static func slide(ev: Dictionary) -> void:
	if not ev.has("slide"):
		ev["slide"] = {"t": 0.0, "sent": 0, "rocks": []}


## Real rocks come down on red circles through the ambush: every other one at a player, the rest about them.
static func slide_tick(f: FieldArea, ev: Dictionary, delta: float, players: Array) -> void:
	if not ev.has("slide"):
		return
	var s: Dictionary = ev.slide
	s.t += delta
	while s.sent < SLIDE_ROCKS and s.t >= 0.2 + SLIDE_GAP * s.sent:
		var a: float = f.rng.randf() * TAU
		var at: Vector3 = ev.at + Vector3(cos(a), 0, sin(a)) * f.rng.randf_range(1.0, 6.0)
		if s.sent % 2 == 0 and not players.is_empty():
			at = WorldPos.of(players[0])
			at.y = ev.at.y
		s.sent += 1
		if not f.open_at(at):
			continue
		var rock := Node3D.new()
		EventStage.field(rock, &"boulder_m", f.theme, Vector3(0, -0.3, 0), 0.8)
		EventStage.fall(f, rock, at, SLIDE_WARN, Color(0, 0, 0, 0), Vector3(-4, 16, -8))
		s.rocks.append({"at": at, "t": 0.0, "ring": EventStage.warn(f, at, SLIDE_RADIUS)})
	for r in s.rocks.duplicate():
		r.t += delta
		EventStage.warn_to(r.ring, r.t / SLIDE_WARN)
		if r.t < SLIDE_WARN:
			continue
		s.rocks.erase(r)
		r.ring.queue_free()
		EventStage.hurt(f, players, r.at, SLIDE_RADIUS, SLIDE_SHARE, f.mode)
		EventStage.thud(f, r.at, SLIDE_RADIUS)
		if f.is_inside_tree():
			Sfx.play("rock_crash", r.at, -2.0)
			for k in 3:   # what is left of it lies where it broke
				EventStage.field(f, &"boulder_s", f.theme, r.at + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.7, 0.3 + 0.08 * k, k)


## What the slide uncovered: a boulder with a crystal seam through it. Not needed for the check mark.
static func _ore(f: FieldArea, ev: Dictionary) -> void:
	if ev.has("slide"):
		for r in ev.slide.rocks:
			r.ring.queue_free()
		ev.slide.rocks.clear()
	var o := StrikeProp.make(f, f.settle(ev.at + Vector3(2.4, 0, 0), ev.at), ORE_HITS, 1.0, "strike_metal")
	o.note = "ore!"
	EventStage.sky(o, &"vein_crystal", Vector3(0, -0.1, 0), 0.75)
	EventStage.light(o, EventStage.AETHER, 1.3, 5.0)
	ev["ore"] = o
	o.broken.connect(func():
		f.event_reward.emit(ORE_SHARDS, 0, o.position + Vector3(0, 0.6, 0))
		EventStage.payoff(f, o.position, EventStage.AETHER, 0)
		FieldEventKit._reward_chest(f, ev, o.position, "event")
		o.queue_free())
	EventStage.thud(f, o.position, 2.2)
	f.field_event.emit(&"ore", "The slide has uncovered a crystal seam. Break it open!", o.position)
