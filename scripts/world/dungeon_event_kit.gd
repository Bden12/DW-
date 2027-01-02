class_name DungeonEventKit
extends RefCounted
## Step 134: the dungeon events (GDD 09 "Dungeon events"), the dungeon twin of FieldEventKit. The six here are the
## Hollow's: hatching clutch, rot bloom, cocooned delver, rising tide, stump circle and Mycel hermit; the lab's are
## CrucibleEvents, and the six any dungeon can roll are WanderEvents (step 514; `kinds_for` says who rolls what). All static;
## `h` is a DungeonEvents host. Per event: `set_up` builds what stands there, `fire` starts it when a
## player comes near, `tick` runs its clocks (every one through delta, never a Timer), `is_done`
## says its goal is met and `pay` is the reward; each runs once (`ev.calls` counts them).
## Telegraphs: nothing hurts without a red warning first (hatching pulse, spore-pulse discs, the
## tide's red flood plane); blue marks the safe ground (the bloom's ring). Knobs: Tuning "Dungeon
## events" and the consts here.

const KINDS: Array[StringName] = [&"clutch", &"bloom", &"cocoon", &"tide", &"stumps", &"hermit"]
const TITLES := {&"clutch": "hatching clutch", &"bloom": "rot bloom", &"cocoon": "cocooned delver",
	&"tide": "rising tide", &"stumps": "stump circle", &"hermit": "Mycel hermit"}
## The fight events' waves, drawn from Encounter.SETS.gloamfen (packs and "more").
const RECIPES := {&"bloom": ["fen_pass", "fen_skirmish"], &"cocoon": "fen_cocoon", &"tide": "fen_crossfire"}

const CLUTCH_CLUSTERS := 3
const CLUTCH_SHARDS := 45
const BLOOM_SHARDS := 80
const COCOON_DISKS := 2
const COCOON_GOLD := 70
const STUMP_SHARDS := 50
const STUMP_GOLD := 50
const TIDE_SHARDS := 30
const HERMIT_STOCK := 4
const STUMP_SHOW := 1.7      # seconds the gold shows before the stumps move
const STUMP_SWAPS := 5       # one more for each mode over Normal
const STUMP_R := 2.6
const DELVER_LORE := [
	"\"The vat did not always weep green. Follow the roots down; they remember the old gate.\"",
	"\"Three of us went in for the rot-key. The Thornwarden does not sleep, it only waits.\"",
	"\"Never trust a stump that weeps. The honest ones smell of turned earth.\"",
]


## The kinds a dungeon's set rolls from: its own, then the six that turn up anywhere (step 514).
static func kinds_for(set_key: String) -> Array[StringName]:
	var own: Array[StringName] = []
	match set_key:
		"aetherworks": own.assign(CrucibleEvents.KINDS)
		"saltmere": own.assign([&"tide", &"hermit"])
		"skyreach": own.assign([&"hermit"])
		_: own.assign(KINDS)
	return own + WanderEvents.KINDS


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
	return TITLES.get(kind, CrucibleEvents.TITLES.get(kind, WanderEvents.TITLES.get(kind, String(kind))))


## A fresh event record (the shape the minimap reads: `at`, `done`).
static func new_event(kind: StringName, cell: Vector2i, at: Vector3) -> Dictionary:
	return {"kind": kind, "cell": cell, "at": at, "fired": false, "done": false, "text": "",
		"calls": {"set_up": 0, "fire": 0, "pay": 0}}


## Which spots get which kind: pure (no scene), so tests call it alone. `forced` is one kind per spot
## in reading order, "" for none, taken literally. Otherwise `per_run` of the spots that are not
## `backtrack` cells get distinct kinds. Returns [{kind, cell}] in reading order.
static func roll(spots: Array, backtrack: Array, rng: RandomNumberGenerator, forced: Array = [],
		per_run: int = Tuning.DEVENT_PER_RUN, kinds: Array = KINDS, place := "dungeon") -> Array[Dictionary]:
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
	pool = EventStage.fresh_first(pool, place)   # step 514: what the last runs didn't show comes first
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
	if ev.kind in WanderEvents.KINDS:
		WanderEvents.set_up(h, ev)
		return
	match ev.kind:
		&"clutch": _clutch(h, ev)
		&"bloom": _bloom(h, ev)
		&"cocoon": _cocoon(h, ev)
		&"tide": _tide(h, ev, FloorHazard.Kind.SHOCK if h.set_key == "saltmere" else FloorHazard.Kind.TOXIC)
		&"stumps": _stumps(h, ev)
		&"hermit": _hermit(h, ev)


## Starts what needs starting when a player first comes near.
static func fire(h: DungeonEvents, ev: Dictionary) -> void:
	ev.calls.fire += 1
	if ev.kind in CrucibleEvents.KINDS:
		CrucibleEvents.fire(h, ev)
		return
	if ev.kind in WanderEvents.KINDS:
		WanderEvents.fire(h, ev)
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
			h.say("The floor is about to go live! Get up on the high crates!" if h.set_key == "saltmere"
				else "A flood is coming! Get up on the high crates!")
		&"stumps":
			ev.phase = "show"
			ev.t = 0.0
			h.say("Watch the gold!")


## Runs the event's clocks. (Egg clusters keep their own pulse clock; tests step them by hand.)
static func tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	if ev.done:
		return
	if ev.kind in CrucibleEvents.KINDS:
		CrucibleEvents.tick(h, ev, delta)
		return
	if ev.kind in WanderEvents.KINDS:
		WanderEvents.tick(h, ev, delta)
		return
	match ev.kind:
		&"bloom": _bloom_tick(h, ev, delta)
		&"cocoon": _cocoon_tick(ev)
		&"tide": _tide_tick(h, ev, delta)
		&"stumps": _stumps_tick(h, ev, delta)


## Whether the event's own goal is met (the ones that finish through a prop's use return false).
static func is_done(h: DungeonEvents, ev: Dictionary) -> bool:
	if ev.kind in CrucibleEvents.KINDS:
		return CrucibleEvents.is_done(h, ev)
	if ev.kind in WanderEvents.KINDS:
		return WanderEvents.is_done(h, ev)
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
	if ev.kind in WanderEvents.KINDS:
		WanderEvents.pay(h, ev, p)
		return
	match ev.kind:
		&"clutch":
			h.event_reward.emit(h.shards(CLUTCH_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			if ev.hatched == 0:
				ev["chest"] = h.spawn_chest(ev.at + Vector3(0, 0.1, 0), "event")
				EventStage.toss(ev.chest)
				EventStage.payoff(h, ev.at, EventStage.GOLD, 1)
				h.say("Not one hatched. A chest lay under the clutch.")
		&"bloom":
			h.event_reward.emit(h.shards(BLOOM_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			_clear_bloom(ev)
			_prize(h, ev, ev.at + Vector3(0, 0, 1.6))
			EventStage.payoff(h, ev.at, EventStage.AETHER, 1)
			h.say("The bloom settles, heavy with spores.")
		&"cocoon":
			if p:
				p.progress.inventory.add_disk(SliceContent.disk(&"cure_disk"), COCOON_DISKS)
			h.event_reward.emit(0, h.scaled(COCOON_GOLD), ev.at + Vector3(0, 0.5, 0))
			ev["lore"] = DELVER_LORE[h.rng.randi_range(0, DELVER_LORE.size() - 1)]
			ev.prop.enabled = false
			ev.shell.visible = false
			_freed(h, ev)
			_prize(h, ev, ev.at + Vector3(0, 0, 1.8))
			h.say("The delver steps free. %s" % ev.lore)
		&"tide":
			h.event_reward.emit(h.shards(TIDE_SHARDS), 0, ev.top + Vector3(0, 0.5, 0))
			ev["chest"] = h.spawn_chest(ev.top + Vector3(0, 0.08, 0), "event")
			EventStage.payoff(h, ev.top, EventStage.GOLD, 1)
			h.say("The tide ebbs. A chest sits on the crates.")
		&"stumps":
			h.event_reward.emit(h.shards(STUMP_SHARDS), h.scaled(STUMP_GOLD), ev.cache_at + Vector3(0, 0.5, 0))
			ev.phase = "over"
			ev.props[ev.cache_i].enabled = false
			ev.glint.visible = true
			_prize(h, ev, ev.cache_at + Vector3(0, 0, 1.4))
			EventStage.payoff(h, ev.cache_at, EventStage.GOLD, 1)
			h.say("Under the roots: a hidden cache!")
		&"hermit":
			pass   # buying is the reward (trade_buy); the first purchase marks the "!" done


## The piece an event throws up (EventPay), on open floor.
static func _prize(h: DungeonEvents, ev: Dictionary, at: Vector3) -> void:
	ev["chest"] = h.spawn_chest(h.settle(at) + Vector3(0, 0.1, 0), "event")
	EventStage.toss(ev.chest)


# --- Small shared helpers -----------------------------------------------------------------------

static func _all_down(enemies: Array) -> bool:
	for e in enemies:
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


## A wave from one of the set's recipes, spread round `at`, plus an Elite on Hard and up.
static func _wave(h: DungeonEvents, ev: Dictionary, recipe: String, at: Vector3, radius: float, sentry := false) -> Array:
	var made: Array = []
	var n := 0
	var wave: Array = Encounter.waves(recipe, h.rng, h.mode, h.affinity_weights(), &"dungeon")[0]
	var ring := maxi(6, wave.reduce(func(a, e): return a + int(e.get("count", 1)), 0))   # nobody on another's spot
	for entry in wave:
		for i in int(entry.get("count", 1)):
			var a := TAU * n / ring + 0.4
			n += 1
			var e := h.spawn_enemy(entry.kind, entry.get("variant", Enums.Variant.NORMAL),
				at + Vector3(cos(a), 0, sin(a)) * radius)
			if e:
				if sentry:
					e.make_sentry(2.5, 1.15)
				made.append(e)
	if h.mode >= Enums.Mode.HARD:
		var el := h.spawn_enemy(WanderEvents.foes(h).elite, Enums.Variant.ELITE, at + Vector3(radius, 0, 0))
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
	_mesh(root, _ball(1.6, 0.45), Vector3(0, 1.8, 0), EnvMaterials.flat(Color(0.34, 0.2, 0.42), Color(0.6, 0.9, 0.3), 0.04, 0.6))
	for i in 13:   # pale warts over the cap
		var u := i * 2.4
		var r := 1.35 * sqrt((i + 0.5) / 13.0)
		_mesh(root, _ball(0.13 + 0.05 * (i % 3), 0.6), Vector3(cos(u) * r, 1.8 + 0.72 * sqrt(maxf(0.0, 1.0 - r * r / 2.56)), sin(u) * r),
			EnvMaterials.flat(Color(0.8, 0.78, 0.6), Color(0.75, 0.95, 0.35), 0.25))
	for i in 9:   # its lamps, under the rim, and a crowd of small ones at its foot
		var a := TAU * i / 9.0
		_mesh(root, _ball(0.12), Vector3(cos(a) * 1.25, 1.55, sin(a) * 1.25), _glow(Color(0.75, 0.95, 0.35), 0.7))
		EventStage.field(root, &"glowcap", {}, Vector3(cos(a), 0, sin(a)) * (1.1 + 0.5 * (i % 3)), 0.8 + 0.3 * (i % 2), a)
	EventStage.solid(root, 0.6, 1.8)
	ev["ring"] = EventStage.safe_ring(root, Vector3.ZERO, Tuning.DEVENT_BLOOM_RADIUS)   # blue: safe to hold; it fills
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
	EventStage.warn_to(ev.ring, ev.held / Tuning.DEVENT_BLOOM_SECONDS)
	# Spore pulses: a red disc for DEVENT_PULSE_WARN s, then the cloud.
	ev.pulse_t += delta
	if ev.pulse_t >= Tuning.DEVENT_BLOOM_PULSE_EVERY and ev.held < Tuning.DEVENT_BLOOM_SECONDS:
		ev.pulse_t = 0.0
		var a: float = h.rng.randf() * TAU
		var at: Vector3 = ev.at + Vector3(cos(a), 0, sin(a)) * h.rng.randf_range(1.5, Tuning.DEVENT_BLOOM_RADIUS - 1.0)
		var warn := EventStage.warn(h, at, FloorHazard.POISON_RADIUS)
		ev.pulses.append({"at": at, "t": 0.0, "node": warn})
	for pu in ev.pulses.duplicate():
		pu.t += delta
		EventStage.warn_to(pu.node, pu.t / Tuning.DEVENT_PULSE_WARN)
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
	ev.ring.visible = false
	ev.label.visible = false
	ev.active = false


# --- Cocooned delver ------------------------------------------------------------------------------

static func _cocoon(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := _prop(h, ev.at, "cut the delver free")
	ev["person"] = _person(prop, &"scout_imre")
	var shell := Node3D.new()   # roots wound round them, close enough to see who is inside
	prop.add_child(shell)
	ev["shell"] = shell
	var bark := EnvMaterials.flat(Color(0.3, 0.22, 0.14))
	EventStage.light(shell, EventStage.AETHER, 1.6, 3.5, 1.1)   # so you can see who it holds
	for i in 8:
		if i == 2:   # a gap in front, toward the camera
			continue
		var a := TAU * i / 8.0
		var root := _mesh(shell, _cyl(0.05, 0.13, 2.3), Vector3(cos(a) * 0.55, 1.05, sin(a) * 0.55), bark)
		root.rotation = Vector3(-sin(a) * 0.12, 0.0, cos(a) * 0.12) + Vector3(cos(a), 0, sin(a)) * 0.28   # leaning in, and twisted
	for y: float in [0.3, 0.75]:
		var band := TorusMesh.new()
		band.inner_radius = 0.5
		band.outer_radius = 0.64
		_mesh(shell, band, Vector3(0, y, 0), bark).rotation = Vector3(0.2 * sin(y * 9.0), 0, 0.2 * cos(y * 7.0))
	EventStage.deep(shell, &"boulder", Vector3(0, -0.35, 0), 0.6)
	prop.enabled = false   # until the guard is down
	prop.used.connect(func(p): h.finish_event(ev, p))
	ev["prop"] = prop
	ev["enemies"] = []
	_wave(h, ev, RECIPES.cocoon, ev.at, 3.2, true)
	ev.text = "A delver hangs wrapped in roots, and Rootstalkers guard the cocoon. Clear them, then cut the delver free."


## Someone to rescue, standing in `parent` (the people of `ModelLibrary`; they breathe and look about by themselves).
static func _person(parent: Node3D, id: StringName) -> CreatureModel:
	var m := ModelLibrary.build(id, Color(0.7, 0.6, 0.45), Enums.Element.WATER)
	parent.add_child(m)
	return m


## The one you freed steps out of it and cheers.
static func _freed(h: DungeonEvents, ev: Dictionary) -> void:
	EventStage.payoff(h, ev.at, EventStage.AETHER, 0)
	EventStage.thud(h, ev.at, 1.4, Color(0.6, 0.45, 0.3))
	if h.is_inside_tree():
		Sfx.play("roots_creak", ev.at + Vector3(0, 1, 0), 0.0, 1.2)
	ev.person.trigger("cheer")


static func _cocoon_tick(ev: Dictionary) -> void:
	var down := _all_down(ev.enemies)
	ev.prop.enabled = down and not ev.done
	ev.prop.text = "cut the delver free" if down else "the guard still stands"


# --- Rot tide -------------------------------------------------------------------------------------

const TIDE_SIZE := Vector2(14.6, 14.6)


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
	# The pool stays inside its 15 m alcove (step 514: it was 26 m wide and reached through the wall).
	var pool := FloorHazard.make(pool_kind, ev.at, TIDE_SIZE, 0.0, h.mode)
	if pool_kind == FloorHazard.Kind.SHOCK and h.set_key == "aetherworks":
		pool.lab = true
	pool.safe_above = Tuning.DEVENT_TIDE_SAFE_ABOVE
	pool.tag = StringName("devent_tide_%d_%d" % [ev.cell.x, ev.cell.y])
	h.add_child(pool)
	pool.set_active(false)
	ev["pool"] = pool
	var flood := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.FILL, TIDE_SIZE * 0.5, GroundFx.DANGER, Color(GroundFx.DANGER, 0.3), 0.16, 0.05)
	flood.position = ev.at + Vector3(0, 0.08, 0)   # the red warning: exactly where the pool will be
	h.add_child(flood)
	flood.visible = false
	ev["flood"] = flood
	ev["phase"] = "idle"
	ev["t"] = 0.0
	ev["enemies"] = []
	ev.text = ("Storm charge is gathering under the grating. When it lets go the whole floor is live" if h.set_key == "saltmere"
		else "The vat is straining. When it surges the gallery floods with toxic rot") \
		+ " for %d seconds: get up on the high crates and fight from there." % int(Tuning.DEVENT_TIDE_SECONDS)


static func _tide_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	match ev.phase:
		"warn":
			ev.t += delta
			if ev.t >= Tuning.DEVENT_TIDE_WARN:
				ev.phase = "live"
				ev.t = 0.0
				ev.flood.visible = false
				ev.pool.set_active(true)
				_wave(h, ev, WanderEvents.foes(h).waves[2], ev.at + Vector3(-1.0, 0, 0), 5.5)
		"live":
			ev.t += delta
			if ev.t >= Tuning.DEVENT_TIDE_SECONDS:
				ev.phase = "ebb"
				ev.pool.set_active(false)
				h.say("The floor goes dead." if ev.pool.kind == FloorHazard.Kind.SHOCK else "The flood drains away.")


# --- Stump circle ---------------------------------------------------------------------------------

## Step 514: a shell game. The gold shows under one stump, then the three of them get up and change places, faster
## and faster, and you pick. All three look alike once they stand still; the only tell is having watched.
static func _stumps(h: DungeonEvents, ev: Dictionary) -> void:
	var roles := ["cache", "hollow", "empty"]
	_shuffle(roles, h.rng)
	ev["roles"] = roles
	ev["props"] = []
	ev["fighting"] = false
	ev["hollow_enemy"] = null
	ev["hollow_made"] = false   # true once the Hollowstump has come out of its stump
	ev["phase"] = "wait"
	ev["t"] = 0.0
	ev["swaps"] = 0
	ev["pair"] = []
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var at: Vector3 = ev.at + Vector3(cos(a), 0, sin(a)) * STUMP_R
		var prop := _prop(h, at, "search the stump")
		EventStage.field(prop, &"stump", {}, Vector3.ZERO, 1.15, a)
		for k in 5:   # root feet
			var b := TAU * k / 5.0
			_mesh(prop, _cyl(0.05, 0.14, 0.75), Vector3(cos(b) * 0.62, 0.16, sin(b) * 0.62), EnvMaterials.flat(Color(0.25, 0.19, 0.13))).rotation = \
				Vector3(sin(b) * 1.1, 0, -cos(b) * 1.1)
		prop.enabled = false
		ev.props.append(prop)
		if roles[i] == "cache":
			ev["cache_i"] = i
			ev["cache_at"] = at
			var glint := Node3D.new()
			prop.add_child(glint)
			_mesh(glint, _ball(0.17), Vector3(0, 1.15, 0), _glow(EventStage.GOLD, 1.4))
			EventStage.beacon(glint, Vector3(0, 0.8, 0), EventStage.GOLD, 3.0)
			glint.visible = false
			ev["glint"] = glint
		prop.used.connect(func(p): _stump_used(h, ev, i, p))
	ev.text = "Three stumps stand in a ring. One keeps gold under its roots, one keeps something worse, one nothing. Watch the gold!"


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
			ev.props[i].visible = false
			var v := Enums.Variant.ELITE if h.mode >= Enums.Mode.HARD else Enums.Variant.NORMAL
			var maker := func(at: Vector3) -> Enemy:
				ev.hollow_enemy = h.spawn_enemy("Hollowstump", v, at)
				ev.hollow_made = true
				return ev.hollow_enemy
			SpawnStyle.start(h, "unfold", ev.props[i].position, maker, 1)
			h.say("That one was never a stump: a Hollowstump!")
		_:
			ev.props[i].enabled = false
			h.say("Only moss and termites.")


static func _stumps_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	ev.t += delta
	match ev.phase:
		"show":
			ev.glint.visible = true
			if ev.t >= STUMP_SHOW:
				ev.glint.visible = false
				ev.phase = "swap"
				ev.t = 0.0
		"swap":
			_stumps_swap(h, ev)
	if not ev.fighting:
		return
	# The cache waits while a Hollowstump fight is on; beaten, it gives the right one away.
	var en = ev.hollow_enemy
	var over: bool = ev.hollow_made and (not is_instance_valid(en) or en.is_dead())
	ev.props[ev.cache_i].enabled = over and not ev.done
	ev.props[ev.cache_i].text = "dig up the cache" if over else "the stump's guardian stirs"
	ev.glint.visible = over


## Two stumps walk half round each other; each swap is a little quicker than the last.
static func _stumps_swap(h: DungeonEvents, ev: Dictionary) -> void:
	var secs := maxf(0.34, 0.72 - 0.06 * ev.swaps)
	if ev.pair.is_empty():
		var lone := h.rng.randi_range(0, 2)
		var two: Array = [0, 1, 2].filter(func(k): return k != lone)
		ev.pair = [two[0], two[1], ev.props[two[0]].position, ev.props[two[1]].position]
		if h.is_inside_tree():
			Sfx.play("stump_creak", ev.at + Vector3(0, 0.6, 0), -3.0, 0.9 + 0.06 * ev.swaps)
	var k := clampf(ev.t / secs, 0.0, 1.0)
	var mid: Vector3 = (ev.pair[2] + ev.pair[3]) * 0.5
	for n in 2:
		var off: Vector3 = (ev.pair[2 + n] as Vector3) - mid
		var prop: EventProp = ev.props[ev.pair[n]]
		prop.position = mid + off.rotated(Vector3.UP, PI * k * k * (3.0 - 2.0 * k)) + Vector3(0, 0.12 * absf(sin(k * PI * 3.0)), 0)
		prop.rotation.z = 0.12 * sin(k * PI * 4.0)
	if k < 1.0:
		return
	for n in 2:
		ev.props[ev.pair[n]].position = ev.pair[3 - n]
		ev.props[ev.pair[n]].rotation.z = 0.0
		EventStage.dust(h, ev.pair[3 - n], 0.7)
	ev.pair = []
	ev.swaps += 1
	ev.t = 0.0
	if ev.swaps < STUMP_SWAPS + h.mode:
		return
	ev.phase = "pick"
	ev.cache_at = ev.props[ev.cache_i].position
	for p in ev.props:
		p.enabled = true
		EventStage.solid(p, 0.6, 0.8)
	h.say("Which one? Pick well.")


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
	prop.trader = _person(prop, &"traveler")
	var cap := _mesh(prop, _ball(0.62, 0.42), Vector3(0, 1.98, 0), EnvMaterials.flat(Color(0.42, 0.25, 0.42)))   # the cap they grew
	for i in 6:
		var a := TAU * i / 6.0
		_mesh(cap, _ball(0.07), Vector3(cos(a) * 0.4, 0.16, sin(a) * 0.4), EnvMaterials.flat(Color(0.86, 0.82, 0.7)))
	EventStage.deep(prop, &"stores", Vector3(-1.3, 0, -0.3), 0.75, 0.4)
	EventStage.deep(prop, &"crook_lamp_lit", Vector3(1.2, 0, -0.5), 0.8, -0.5)
	for i in 5:
		EventStage.field(prop, &"glowcap", {}, Vector3(-1.6 + 0.8 * i, 0, 0.9 + 0.25 * (i % 2)), 0.8, i)
	EventStage.light(prop, EventStage.AETHER, 1.2, 5.0)   # blue: friendly
	EventStage.solid(prop, 0.5, 1.8)
	prop.used.connect(func(p): h.shop_requested.emit(ev, p))
	ev["prop"] = prop
	ev["shop"] = hermit_shop()
	ev.text = "A hooded Mycel hermit squats here with a pack of antidotes and venom wards, all at half price."
