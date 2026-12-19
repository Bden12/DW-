class_name DungeonEventKit
extends RefCounted
## Step 134: the six dungeon events (GDD 09 "Dungeon events"), the dungeon twin of FieldEventKit:
## hatching clutch, rot bloom, cocooned delver, rot tide, stump circle and Mycel hermit. All static;
## `h` is a DungeonEvents host. Per event: `set_up` builds what stands there, `fire` starts it when a
## player comes near, `tick` runs its clocks (every one through delta, never a Timer), `is_done`
## says its goal is met and `pay` is the reward; each runs once (`ev.calls` counts them).
## Telegraphs: nothing hurts without a red warning first (hatching pulse, spore-pulse discs, the
## tide's red flood plane); blue marks the safe ground (the bloom's ring). Knobs: Tuning "Dungeon
## events" and the consts here.

const KINDS: Array[StringName] = [&"clutch", &"bloom", &"cocoon", &"tide", &"stumps", &"hermit"]
const TITLES := {&"clutch": "hatching clutch", &"bloom": "rot bloom", &"cocoon": "cocooned delver",
	&"tide": "rot tide", &"stumps": "stump circle", &"hermit": "Mycel hermit"}
## The fight events' waves, drawn from Encounter.SETS.gloamfen (packs and "more").
const RECIPES := {&"bloom": ["fen_pass", "fen_skirmish"], &"cocoon": "fen_cocoon", &"tide": "fen_crossfire"}

const CLUTCH_CLUSTERS := 3
const CLUTCH_SHARDS := 45
const BLOOM_SHARDS := 80
const BLOOM_MATERIAL := &"bog_spore"
const COCOON_DISKS := 2
const COCOON_GOLD := 70
const STUMP_SHARDS := 50
const STUMP_GOLD := 50
const TIDE_SHARDS := 30
const HERMIT_STOCK := 4
const HARD_ELITE := "Gloomtoad"
const DELVER_LORE := [
	"\"The vat did not always weep green. Follow the roots down; they remember the old gate.\"",
	"\"Three of us went in for the rot-key. The Thornwarden does not sleep, it only waits.\"",
	"\"Never trust a stump that weeps. The honest ones smell of turned earth.\"",
]


## The kinds a dungeon's set rolls from (step 244: the Crucible's own six, CrucibleEvents).
static func kinds_for(set_key: String) -> Array[StringName]:
	return CrucibleEvents.KINDS if set_key == "aetherworks" else KINDS


## Step 264 (GDD 09 Hidden-room events): what a sealed room can hold, by region. HR-0 has one
## placeholder, a chest in the middle, so the mechanism can be tested before any event exists;
## HR-1..HR-5 add the cave-in vault, mimic hoard, sinking sands, rift pocket, beast's den. Step 266
## (HR-1): the vault replaced the placeholder in the roll; `cache` still opens when forced (tests).
## Step 267 (HR-2): the mimic hoard (MimicHoard).
const SEALED_KINDS: Array[StringName] = [&"vault", &"hoard", &"sands", &"den", &"rift"]


static func sealed_kinds_for(_set_key: String) -> Array[StringName]:
	return SEALED_KINDS


## A sealed room's wall fell: set up what it holds.
static func open_sealed(h: DungeonEvents, room: Dictionary) -> void:
	match room.kind:
		&"cache":
			h.spawn_chest(room.at)
		&"vault":
			CaveInVault.set_up(h, room)
		&"hoard":
			MimicHoard.set_up(h, room)
		&"sands":
			SinkingSands.set_up(h, room)
		&"den":
			BeastsDen.set_up(h, room)
		&"rift":
			RiftPocket.set_up(h, room)


## An open sealed room's clock (DungeonEvents.advance): the vault's collapse, the hoard's tells and mimics.
static func tick_sealed(h: DungeonEvents, room: Dictionary, delta: float) -> void:
	match room.kind:
		&"vault":
			CaveInVault.tick(h, room, delta)
		&"hoard":
			MimicHoard.tick(h, room, delta)
		&"sands":
			SinkingSands.tick(h, room, delta)
		&"den":
			BeastsDen.tick(h, room, delta)
		&"rift":
			RiftPocket.tick(h, room, delta)


static func title_of(kind: StringName) -> String:
	return TITLES.get(kind, CrucibleEvents.TITLES.get(kind, String(kind)))


## A fresh event record (the shape the minimap reads: `at`, `done`).
static func new_event(kind: StringName, cell: Vector2i, at: Vector3) -> Dictionary:
	return {"kind": kind, "cell": cell, "at": at, "fired": false, "done": false, "text": "",
		"calls": {"set_up": 0, "fire": 0, "pay": 0}}


## Which spots get which kind: pure (no scene), so tests call it alone. `forced` is one kind per spot
## in reading order, "" for none, taken literally. Otherwise `per_run` of the spots that are not
## `backtrack` cells get distinct kinds. Returns [{kind, cell}] in reading order.
static func roll(spots: Array, backtrack: Array, rng: RandomNumberGenerator, forced: Array = [],
		per_run: int = Tuning.DEVENT_PER_RUN, kinds: Array = KINDS) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not forced.is_empty():
		for i in spots.size():
			var k: StringName = StringName(forced[i]) if i < forced.size() else &""
			if k != &"":
				out.append({"kind": k, "cell": spots[i]})
		return out
	var eligible: Array = []
	for i in spots.size():
		if not backtrack.has(spots[i]):
			eligible.append(i)
	_shuffle(eligible, rng)
	var pool: Array = kinds.duplicate()
	_shuffle(pool, rng)
	var picked: Array = []
	# Distinct kinds, unless more events than kinds are asked for (a Distorted run's Restless halls):
	# then kinds repeat round the shuffled pool.
	var n := mini(per_run, eligible.size()) if per_run > pool.size() else mini(per_run, mini(eligible.size(), pool.size()))
	for j in n:
		picked.append([eligible[j], pool[j % pool.size()]])
	picked.sort_custom(func(a, b): return a[0] < b[0])
	for pr in picked:
		out.append({"kind": pr[1], "cell": spots[pr[0]]})
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


# --- The contract: set_up / fire / tick / is_done / pay ---------------------------------------

static func set_up(h: DungeonEvents, ev: Dictionary) -> void:
	ev.calls.set_up += 1
	if ev.calls.set_up > 1:
		return
	if ev.kind in CrucibleEvents.KINDS:
		CrucibleEvents.set_up(h, ev)
		return
	match ev.kind:
		&"clutch": _clutch(h, ev)
		&"bloom": _bloom(h, ev)
		&"cocoon": _cocoon(h, ev)
		&"tide": _tide(h, ev)
		&"stumps": _stumps(h, ev)
		&"hermit": _hermit(h, ev)


## Starts what needs starting when a player first comes near.
static func fire(h: DungeonEvents, ev: Dictionary) -> void:
	ev.calls.fire += 1
	if ev.kind in CrucibleEvents.KINDS:
		CrucibleEvents.fire(h, ev)
		return
	match ev.kind:
		&"clutch":
			for c in ev.clusters:
				c.arm(Tuning.DEVENT_CLUTCH_SECONDS)
			h.say("The eggs begin to throb! Smash them all before they hatch (%d s)." % int(Tuning.DEVENT_CLUTCH_SECONDS))
		&"bloom":
			ev.active = true
			ev.label.visible = true
		&"tide":
			ev.phase = "warn"
			ev.t = 0.0
			ev.flood.visible = true
			Sfx.play("toxic_bubble", ev.at, -2.0)
			h.say("The vat surges! A flood is coming. Get up on the high crates!")


## Runs the event's clocks. (Egg clusters keep their own pulse clock; tests step them by hand.)
static func tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	if ev.done:
		return
	if ev.kind in CrucibleEvents.KINDS:
		CrucibleEvents.tick(h, ev, delta)
		return
	match ev.kind:
		&"bloom": _bloom_tick(h, ev, delta)
		&"cocoon": _cocoon_tick(ev)
		&"tide": _tide_tick(h, ev, delta)
		&"stumps": _stumps_tick(ev)


## Whether the event's own goal is met (the ones that finish through a prop's use return false).
static func is_done(h: DungeonEvents, ev: Dictionary) -> bool:
	if ev.kind in CrucibleEvents.KINDS:
		return CrucibleEvents.is_done(h, ev)
	match ev.kind:
		&"clutch":
			for c in ev.clusters:
				if c.is_live():
					return false
				if c.phase == EggCluster.Phase.HATCHED:
					if c.hatchlings.size() < c.count:
						return false
					for e in c.hatchlings:
						if is_instance_valid(e) and not e.is_dead():
							return false
			return true
		&"bloom":
			return ev.held >= Tuning.DEVENT_BLOOM_SECONDS
		&"tide":
			return ev.phase == "ebb" and _all_down(ev.get("enemies", []))
	return false


## The reward, once. `p` is who finished it (null in tests that skip a player).
static func pay(h: DungeonEvents, ev: Dictionary, p: PlayerController) -> void:
	ev.calls.pay += 1
	if ev.calls.pay > 1:
		return
	if ev.kind in CrucibleEvents.KINDS:
		CrucibleEvents.pay(h, ev, p)
		return
	match ev.kind:
		&"clutch":
			h.event_reward.emit(h.scaled(CLUTCH_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			if ev.hatched == 0:
				ev["chest"] = h.spawn_chest(ev.at + Vector3(0, 0.1, 0))
				h.say("Not one hatched. A chest lay under the clutch.")
		&"bloom":
			h.event_reward.emit(h.scaled(BLOOM_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			if p:
				p.progress.inventory.add_material(BLOOM_MATERIAL, 1)
			ev["material"] = BLOOM_MATERIAL
			_clear_bloom(ev)
			h.say("The bloom settles, heavy with spores.")
		&"cocoon":
			if p:
				p.progress.inventory.add_disk(SliceContent.disk(&"cure_disk"), COCOON_DISKS)
			h.event_reward.emit(0, h.scaled(COCOON_GOLD), ev.at + Vector3(0, 0.5, 0))
			ev["lore"] = DELVER_LORE[h.rng.randi_range(0, DELVER_LORE.size() - 1)]
			ev.prop.enabled = false
			ev.prop.visible = false
			h.say("The delver crawls free. %s" % ev.lore)
		&"tide":
			h.event_reward.emit(h.scaled(TIDE_SHARDS), 0, ev.top + Vector3(0, 0.5, 0))
			ev["chest"] = h.spawn_chest(ev.top + Vector3(0, 0.08, 0))
			h.say("The tide ebbs. A chest sits on the crates.")
		&"stumps":
			h.event_reward.emit(h.scaled(STUMP_SHARDS), h.scaled(STUMP_GOLD), ev.cache_at + Vector3(0, 0.5, 0))
			ev.props[ev.cache_i].enabled = false
			h.say("Under the roots: a hidden cache!")
		&"hermit":
			pass   # buying is the reward (trade_buy); the first purchase marks the "!" done


# --- Small shared helpers -----------------------------------------------------------------------

static func _all_down(enemies: Array) -> bool:
	for e in enemies:
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


## A wave from one of the gloamfen recipes, spread round `at`, plus an Elite on Hard and up.
static func _wave(h: DungeonEvents, ev: Dictionary, recipe: String, at: Vector3, radius: float, sentry := false) -> Array:
	var made: Array = []
	var n := 0
	for entry in Encounter.waves(recipe, h.rng, h.mode, h.affinity_weights())[0]:
		for i in int(entry.get("count", 1)):
			var a := TAU * n / 6.0 + 0.4
			n += 1
			var e := h.spawn_enemy(entry.kind, entry.get("variant", Enums.Variant.NORMAL),
				at + Vector3(cos(a), 0, sin(a)) * radius)
			if e:
				if sentry:
					e.make_sentry(2.5, 1.15)
				made.append(e)
	if h.mode >= Enums.Mode.HARD:
		var el := h.spawn_enemy("Voltoad" if h.set_key == "aetherworks" else HARD_ELITE, Enums.Variant.ELITE, at + Vector3(radius, 0, 0))
		ev["elites"] = ev.get("elites", 0) + 1
		if el:
			if sentry:
				el.make_sentry(2.5, 1.15)
			made.append(el)
	ev["enemies"] = ev.get("enemies", []) + made
	return made


static func _prop(h: DungeonEvents, at: Vector3, text: String) -> EventProp:
	var p := EventProp.new()
	p.style = "dungeon"   # no built-in look: the kit dresses it
	p.text = text
	p.position = at
	h.add_child(p)
	return p


static func _mesh(parent: Node3D, shape: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.position = at
	m.material_override = mat
	parent.add_child(m)
	return m


static func _cyl(r_top: float, r_bot: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = height
	return c


static func _ball(r: float, squash := 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * squash
	return s


static func _glow(color: Color, energy := 1.6) -> StandardMaterial3D:
	return EnvMaterials.flat(color, color, energy, 0.3)


static func _disc(parent: Node3D, at: Vector3, radius: float, color: Color, alpha := 0.28) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = alpha * 2.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mesh(parent, _cyl(radius, radius, 0.04), at, m)


# --- Hatching clutch ----------------------------------------------------------------------------

static func _clutch(h: DungeonEvents, ev: Dictionary) -> void:
	var tag := StringName("devent_%d_%d" % [ev.cell.x, ev.cell.y])
	ev["tag"] = tag
	ev["clusters"] = []
	ev["hatched"] = 0
	var level := Difficulty.enemy_level(h.zone_min, h.zone_max, h.entry_level, h.mode)
	for i in CLUTCH_CLUSTERS:
		var a := TAU * i / CLUTCH_CLUSTERS + 0.5
		var c := EggCluster.place(h, ev.at + Vector3(cos(a), 0, sin(a)) * 2.4, "Leechling", 3, level, h.mode, tag)
		c.make = func(at: Vector3) -> Enemy: return h.spawn_enemy("Leechling", Enums.Variant.NORMAL, at)
		c.hatched.connect(func(_c, _e): ev.hatched += 1)
		ev.clusters.append(c)
	ev.text = "Egg clusters throb in this chamber. Once they start to pulse, smash every one within %d seconds or the Leechlings hatch as a swarm." \
		% int(Tuning.DEVENT_CLUTCH_SECONDS)


# --- Rot bloom ------------------------------------------------------------------------------------

static func _bloom(h: DungeonEvents, ev: Dictionary) -> void:
	var root := Node3D.new()
	root.position = ev.at
	h.add_child(root)
	_mesh(root, _cyl(0.35, 0.5, 1.6), Vector3(0, 0.8, 0), EnvMaterials.flat(Color(0.55, 0.48, 0.6)))
	_mesh(root, _ball(1.6, 0.45), Vector3(0, 1.8, 0), EnvMaterials.flat(Color(0.42, 0.3, 0.5), Color(0.6, 0.9, 0.3), 0.5, 0.6))
	_disc(root, Vector3(0, 0.06, 0), Tuning.DEVENT_BLOOM_RADIUS, Color(0.3, 0.7, 1.0), 0.14)   # blue: safe to hold
	ev["root"] = root
	ev["label"] = Interactable.label(root, "", Color(0.7, 0.92, 1.0), 3.4, 44)
	ev.label.visible = false
	ev["active"] = false
	ev["held"] = 0.0
	ev["waves"] = 0
	ev["pulse_t"] = 0.0
	ev["pulses"] = []
	ev["clouds"] = []
	ev.text = "A giant fungus is opening. Hold the ring around it for %d seconds through its spore pulses and two waves." \
		% int(Tuning.DEVENT_BLOOM_SECONDS)


static func _bloom_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	if not ev.active:
		return
	if not h.players_near(ev.at, Tuning.DEVENT_BLOOM_RADIUS).is_empty():
		ev.held = minf(ev.held + delta, Tuning.DEVENT_BLOOM_SECONDS)
	ev.label.text = "%d" % ceili(Tuning.DEVENT_BLOOM_SECONDS - ev.held)
	# Spore pulses: a red disc for DEVENT_PULSE_WARN s, then the cloud.
	ev.pulse_t += delta
	if ev.pulse_t >= Tuning.DEVENT_BLOOM_PULSE_EVERY and ev.held < Tuning.DEVENT_BLOOM_SECONDS:
		ev.pulse_t = 0.0
		var a: float = h.rng.randf() * TAU
		var at: Vector3 = ev.at + Vector3(cos(a), 0, sin(a)) * h.rng.randf_range(1.5, Tuning.DEVENT_BLOOM_RADIUS - 1.0)
		var warn := _disc(h, at + Vector3(0, 0.08, 0), FloorHazard.POISON_RADIUS, Color(1.0, 0.2, 0.15), 0.4)
		ev.pulses.append({"at": at, "t": 0.0, "node": warn})
	for pu in ev.pulses.duplicate():
		pu.t += delta
		if pu.t >= Tuning.DEVENT_PULSE_WARN:
			ev.pulses.erase(pu)
			pu.node.queue_free()
			var cloud := FloorHazard.spore_cloud(pu.at, FloorHazard.POISON_RADIUS, h.mode)
			h.add_child(cloud)
			ev.clouds.append(cloud)
	var waves: Array = Tuning.DEVENT_BLOOM_WAVES
	for i in waves.size():
		if ev.waves == i and ev.held >= waves[i]:
			ev.waves = i + 1
			_wave(h, ev, RECIPES.bloom[i], ev.at, Tuning.DEVENT_BLOOM_RADIUS - 1.0)
			h.say("The bloom spits out a wave!")


static func _clear_bloom(ev: Dictionary) -> void:
	for pu in ev.pulses:
		if is_instance_valid(pu.node):
			pu.node.queue_free()
	ev.pulses.clear()
	ev.label.visible = false
	ev.active = false


# --- Cocooned delver ------------------------------------------------------------------------------

static func _cocoon(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := _prop(h, ev.at, "cut the delver free")
	_mesh(prop, _ball(0.75, 1.5), Vector3(0, 1.1, 0), EnvMaterials.flat(Color(0.5, 0.42, 0.3)))
	for i in 5:
		var a := TAU * i / 5.0
		_mesh(prop, _cyl(0.05, 0.12, 1.5), Vector3(cos(a) * 0.7, 0.75, sin(a) * 0.7), EnvMaterials.flat(Color(0.3, 0.22, 0.14)))
	prop.enabled = false   # until the guard is down
	prop.used.connect(func(p): h.finish_event(ev, p))
	ev["prop"] = prop
	ev["enemies"] = []
	_wave(h, ev, RECIPES.cocoon, ev.at, 3.2, true)
	ev.text = "A delver hangs wrapped in roots, and Rootstalkers guard the cocoon. Clear them, then cut the delver free."


static func _cocoon_tick(ev: Dictionary) -> void:
	var down := _all_down(ev.enemies)
	ev.prop.enabled = down and not ev.done
	ev.prop.text = "cut the delver free" if down else "the guard still stands"


# --- Rot tide -------------------------------------------------------------------------------------

## The crate stack: three stone pads the flood cannot reach from the top two (Tuning "Jump courses").
static func tide_course() -> JumpCourse:
	var c := JumpCourse.new()
	const D := 0.9
	var a := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(0, D, 0), Vector2(3, 3), D))
	var b := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(4.0, D * 2.0, 0), Vector2(3, 3), D * 2.0))
	var t := c.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3(8.0, D * 3.0, 0), Vector2(3.4, 3.4), D * 3.0))
	c.link(a, b)
	c.link(b, t)
	return c


static func _tide(h: DungeonEvents, ev: Dictionary, pool_kind: FloorHazard.Kind = FloorHazard.Kind.TOXIC) -> void:
	var course := tide_course()
	course.position = ev.at + Vector3(-4.0, 0, 0)
	h.add_child(course)
	ev["course"] = course
	ev["top"] = course.position + course.platforms[2].position
	var pool := FloorHazard.make(pool_kind, ev.at + Vector3(0, 0, 0), Vector2(26, 12), 0.0, h.mode)
	if pool_kind == FloorHazard.Kind.SHOCK:
		pool.lab = true
	pool.safe_above = Tuning.DEVENT_TIDE_SAFE_ABOVE
	pool.tag = StringName("devent_tide_%d_%d" % [ev.cell.x, ev.cell.y])
	h.add_child(pool)
	pool.set_active(false)
	ev["pool"] = pool
	var flood := _disc(h, ev.at + Vector3(0, 0.1, 0), 7.0, Color(1.0, 0.2, 0.15))   # the red warning
	flood.scale = Vector3(1.0, 1.0, 12.0 / 14.0)
	flood.visible = false
	ev["flood"] = flood
	ev["phase"] = "idle"
	ev["t"] = 0.0
	ev["enemies"] = []
	ev.text = "The vat is straining. When it surges the gallery floods with toxic rot for %d seconds: get up on the high crates and fight from there." \
		% int(Tuning.DEVENT_TIDE_SECONDS)


static func _tide_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	match ev.phase:
		"warn":
			ev.t += delta
			if ev.t >= Tuning.DEVENT_TIDE_WARN:
				ev.phase = "live"
				ev.t = 0.0
				ev.flood.visible = false
				ev.pool.set_active(true)
				_wave(h, ev, "aw_crossfire" if h.set_key == "aetherworks" else RECIPES.tide, ev.at + Vector3(-4.0, 0, 0), 6.0)
		"live":
			ev.t += delta
			if ev.t >= Tuning.DEVENT_TIDE_SECONDS:
				ev.phase = "ebb"
				ev.pool.set_active(false)
				h.say("The rot ebbs away.")


# --- Stump circle ---------------------------------------------------------------------------------

## What each stump shows: the tells. Cache: fresh dug soil and a warm gold glint. Hollow: rotten
## rim weeping green spores. Empty: plain moss and a toadstool.
static func _stump_look(prop: EventProp, role: String) -> void:
	_mesh(prop, _cyl(0.55, 0.7, 0.8), Vector3(0, 0.4, 0), EnvMaterials.flat(Color(0.34, 0.25, 0.17)))
	match role:
		"cache":
			_mesh(prop, _cyl(1.0, 1.0, 0.04), Vector3(0, 0.03, 0), EnvMaterials.flat(Color(0.2, 0.14, 0.1)))   # turned earth
			_mesh(prop, _ball(0.1), Vector3(0.15, 0.95, 0), _glow(Color(1.0, 0.85, 0.4)))
		"hollow":
			_mesh(prop, _cyl(0.4, 0.4, 0.05), Vector3(0, 0.82, 0), EnvMaterials.flat(Color(0.05, 0.07, 0.04)))   # the black hollow
			_mesh(prop, _ball(0.09), Vector3(0.1, 1.15, 0), _glow(Color(0.6, 1.0, 0.3), 2.0))
			_mesh(prop, _ball(0.07), Vector3(-0.15, 1.45, 0.1), _glow(Color(0.6, 1.0, 0.3), 2.0))
		_:
			_mesh(prop, _cyl(0.57, 0.57, 0.06), Vector3(0, 0.81, 0), EnvMaterials.flat(Color(0.3, 0.38, 0.22)))   # moss
			_mesh(prop, _ball(0.16, 0.7), Vector3(0.25, 0.95, 0), EnvMaterials.flat(Color(0.75, 0.72, 0.6)))   # toadstool


static func _stumps(h: DungeonEvents, ev: Dictionary) -> void:
	var roles := ["cache", "hollow", "empty"]
	_shuffle(roles, h.rng)
	ev["roles"] = roles
	ev["props"] = []
	ev["fighting"] = false
	ev["hollow_enemy"] = null
	ev["hollow_made"] = false   # true once the Hollowstump has come out of its stump
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var at: Vector3 = ev.at + Vector3(cos(a), 0, sin(a)) * 2.3
		var prop := _prop(h, at, "search the stump")
		_stump_look(prop, roles[i])
		ev.props.append(prop)
		if roles[i] == "cache":
			ev["cache_i"] = i
			ev["cache_at"] = at
		prop.used.connect(func(p): _stump_used(h, ev, i, p))
	ev.text = "Three stumps stand in a ring. One has fresh-turned earth and a gold glint, one is rotten and weeps green spores, one is only moss. Pick well."


static func _stump_used(h: DungeonEvents, ev: Dictionary, i: int, p: PlayerController) -> void:
	if ev.done:
		return
	match ev.roles[i]:
		"cache":
			h.finish_event(ev, p)
		"hollow":
			if ev.fighting:
				return
			ev.fighting = true
			ev.props[i].enabled = false
			var v := Enums.Variant.ELITE if h.mode >= Enums.Mode.HARD else Enums.Variant.NORMAL
			var maker := func(at: Vector3) -> Enemy:
				ev.hollow_enemy = h.spawn_enemy("Hollowstump", v, at)
				ev.hollow_made = true
				return ev.hollow_enemy
			SpawnStyle.start(h, "unfold", ev.props[i].position, maker, 1)
			h.say("The rotten stump unfolds: a Hollowstump!")
		_:
			ev.props[i].enabled = false
			h.say("Only moss and termites.")


## The cache waits while a Hollowstump fight is on: a fight, then the cache.
static func _stumps_tick(ev: Dictionary) -> void:
	if not ev.fighting:
		return
	var en = ev.hollow_enemy
	var over: bool = ev.hollow_made and (not is_instance_valid(en) or en.is_dead())
	ev.props[ev.cache_i].enabled = over and not ev.done
	ev.props[ev.cache_i].text = "dig up the cache" if over else "the stump's guardian stirs"


# --- Mycel hermit ---------------------------------------------------------------------------------

## The hermit's stock at DEVENT_HERMIT_DISCOUNT: antidotes (Cure disks) and venom gear (Dark resist
## and ward chips). Each entry keeps `was`, the usual price.
static func hermit_shop() -> Shop:
	var s := Shop.new()
	s.id = &"mycel_hermit"
	s.display_name = "Mycel Hermit"
	s.greeting = "Antidotes and venom wards, friend. Half price; the rot pays me in spores."
	var cure := SliceContent.disk(&"cure_disk")
	var base: Array = [{"name": cure.display_name, "price": cure.price, "desc": cure.description, "type": "disk",
		"make": func(): return SliceContent.disk(&"cure_disk")}]
	for c in [ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.DARK), ChipDef.make(ChipDef.Family.WARD),
			ChipDef.make(ChipDef.Family.RESIST, 1, Enums.Element.DARK)]:
		base.append({"name": c.display_name(), "price": c.price(), "desc": c.describe(), "type": "chip",
			"make": func(): return ChipDef.make(c.family, c.grade, c.element)})
	for e in base:
		e["was"] = e.price
		e["price"] = maxi(1, roundi(e.price * Tuning.DEVENT_HERMIT_DISCOUNT))
		s.entries.append(e)
	return s


static func _hermit(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := _prop(h, ev.at, "trade with the Mycel hermit")
	_mesh(prop, _cyl(0.3, 0.5, 1.5), Vector3(0, 0.75, 0), EnvMaterials.flat(Color(0.28, 0.22, 0.32)))   # the hooded robe
	_mesh(prop, _ball(0.95, 0.5), Vector3(0, 1.6, 0), EnvMaterials.flat(Color(0.4, 0.27, 0.45)))   # the cap-hood
	_mesh(prop, _ball(0.12), Vector3(0, 1.1, 0.35), _glow(Color(0.45, 0.8, 1.0)))   # blue: friendly
	prop.used.connect(func(p): h.shop_requested.emit(ev, p))
	ev["prop"] = prop
	ev["shop"] = hermit_shop()
	ev.text = "A hooded Mycel hermit squats here with a pack of antidotes and venom wards, all at half price."
