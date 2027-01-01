class_name CrucibleEvents
extends RefCounted
## The Crucible's six dungeon events (step 244, plan row R3-14; PLAN-region3 "Dungeon events"). DungeonEventKit hands
## these kinds here when the dungeon's event set is "aetherworks"; the contract is the kit's (set_up / fire / tick /
## is_done / pay, each once, every clock through delta). Reuses the kit's props and helpers.
##   breach      three cracked tanks pulse: smash them within 20 s or a Splicerling swarm hatches (shards; a chest if none)
##   surge       the room's grating goes live for 30 s after a red warning: fight from the crates (a chest on them)
##   researcher  a delver pinned under a lab rack, a robot squad guarding: clear it, free them (disks, gold, a lab log)
##   racks       a row of Bulwarks, one awake (a faint amber eye): leave the rest asleep or wake them (the rack's cache)
##   drone       a friendly old drone (blue light) selling Cure disks and Fire / Thunder chips at half price
##   overclock   an Elite Sentry in a gallery of cover with a robot squad: an extra roll when it falls

const KINDS: Array[StringName] = [&"breach", &"surge", &"researcher", &"racks", &"drone", &"overclock"]
const TITLES := {&"breach": "containment breach", &"surge": "power surge", &"researcher": "lost researcher",
	&"racks": "dormant racks", &"drone": "salvage drone", &"overclock": "overclocked Sentry"}
const BREACH_SHARDS := 45
const SURGE_SHARDS := 30
const RESEARCHER_DISKS := 2
const RESEARCHER_GOLD := 70
const RACKS_SHARDS := 50
const OVERCLOCK_SHARDS := 60
const RACK_WAKE := 4.5
const RACK_SLOT := 3.0
const CLUSTERS := 3
const RESEARCHER_LOG := {"kind": "study", "target": "Overseer",
	"text": "Pinned notes: the Overseer's relay coil keeps the wrecks rebooting. Hit the coil and the pulse stalls."}


static func set_up(h: DungeonEvents, ev: Dictionary) -> void:
	match ev.kind:
		&"breach": _breach(h, ev)
		&"surge": _surge(h, ev)
		&"researcher": _researcher(h, ev)
		&"racks": _racks(h, ev)
		&"drone": _drone(h, ev)
		&"overclock": _overclock(h, ev)


static func fire(h: DungeonEvents, ev: Dictionary) -> void:
	match ev.kind:
		&"breach":
			for c in ev.clusters:
				c.arm(Tuning.DEVENT_CLUTCH_SECONDS)
			h.say("The tanks crack! Smash them all before they drain (%d s)." % int(Tuning.DEVENT_CLUTCH_SECONDS))
		&"surge":
			ev.phase = "warn"
			ev.t = 0.0
			ev.flood.visible = true
			h.say("The grating hums. When it surges, get up on the crates!")


static func tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	match ev.kind:
		&"surge": DungeonEventKit._tide_tick(h, ev, delta)
		&"researcher":
			var down: bool = DungeonEventKit._all_down(ev.enemies)
			ev.prop.enabled = down and not ev.done
			ev.prop.text = "free the researcher" if down else "the guard still stands"
		&"racks": _racks_tick(h, ev)


static func is_done(_h: DungeonEvents, ev: Dictionary) -> bool:
	match ev.kind:
		&"breach":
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
		&"surge":
			return ev.phase == "ebb" and DungeonEventKit._all_down(ev.get("enemies", []))
		&"racks":
			if ev.woken:
				return DungeonEventKit._all_down(ev.enemies)
			return DungeonEventKit._all_down([ev.awake])
		&"overclock":
			return DungeonEventKit._all_down(ev.enemies)
	return false


static func pay(h: DungeonEvents, ev: Dictionary, p: PlayerController) -> void:
	match ev.kind:
		&"breach":
			h.event_reward.emit(h.shards(BREACH_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			if ev.hatched == 0:
				ev["chest"] = h.spawn_chest(ev.at + Vector3(0, 0.1, 0), "event")
				EventStage.toss(ev.chest)
				EventStage.payoff(h, ev.at, EventStage.GOLD, 1)
				h.say("Not one hatched. A chest lay under the tanks.")
		&"surge":
			h.event_reward.emit(h.shards(SURGE_SHARDS), 0, ev.top + Vector3(0, 0.5, 0))
			ev["chest"] = h.spawn_chest(ev.top + Vector3(0, 0.08, 0), "event")
			EventStage.payoff(h, ev.top, EventStage.GOLD, 1)
			h.say("The grating dies. A chest sits on the crates.")
		&"researcher":
			if p:
				p.progress.inventory.add_disk(SliceContent.disk(&"cure_disk"), RESEARCHER_DISKS)
				ev["log"] = LabTerminal.apply(p.progress, RESEARCHER_LOG)
			h.event_reward.emit(0, h.scaled(RESEARCHER_GOLD), ev.at + Vector3(0, 0.5, 0))
			ev.prop.enabled = false
			ev.person.rotation = Vector3.ZERO
			ev.person.position = Vector3.ZERO
			ev.shell.position.z = -1.2   # heaved off them
			DungeonEventKit._freed(h, ev)
			DungeonEventKit._prize(h, ev, ev.at + Vector3(0, 0, 1.8))
			h.say("The researcher gets up and presses a lab log into your hand.")
		&"racks":
			h.event_reward.emit(h.shards(RACKS_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			ev["chest"] = h.spawn_chest(ev.at + Vector3(0, 0.1, 3.0), "event")
			EventStage.toss(ev.chest)
			EventStage.payoff(h, ev.at, EventStage.GOLD, 2 if ev.woken else 1)
			h.say("The rack's cache lies open.")
		&"drone":
			pass   # buying is the reward (trade_buy)
		&"overclock":
			h.event_reward.emit(h.shards(OVERCLOCK_SHARDS), 0, ev.at + Vector3(0, 0.5, 0))
			ev["chest"] = h.spawn_chest(ev.at + Vector3(0, 0.1, 2.5), "event")
			EventStage.toss(ev.chest)
			EventStage.payoff(h, ev.at, EventStage.GOLD, 1)
			h.say("The module goes dark. It was guarding a cache.")


# --- Containment breach -------------------------------------------------------------------------------

static func _breach(h: DungeonEvents, ev: Dictionary) -> void:
	var tag := StringName("devent_%d_%d" % [ev.cell.x, ev.cell.y])
	ev["tag"] = tag
	ev["clusters"] = []
	ev["hatched"] = 0
	var level := Difficulty.enemy_level(h.zone_min, h.zone_max, h.entry_level, h.mode)
	for i in CLUSTERS:
		var a := TAU * i / CLUSTERS + 0.5
		var c := EggCluster.place(h, ev.at + Vector3(cos(a), 0, sin(a)) * 2.4, "Splicerling", 3, level, h.mode, tag)
		c.make = func(at: Vector3) -> Enemy: return h.spawn_enemy("Splicerling", Enums.Variant.NORMAL, at)
		c.hatched.connect(func(_c, _e): ev.hatched += 1)
		ev.clusters.append(c)
	ev.text = "Three specimen tanks have cracked. Once they start to pulse, smash every one within %d seconds or the Splicerlings hatch as a swarm." \
		% int(Tuning.DEVENT_CLUTCH_SECONDS)


# --- Power surge ----------------------------------------------------------------------------------------

static func _surge(h: DungeonEvents, ev: Dictionary) -> void:
	DungeonEventKit._tide(h, ev, FloorHazard.Kind.SHOCK)
	ev.text = "The grating is wired to a failing breaker. When it surges the floor goes live for %d seconds: get up on the crates and fight from there." \
		% int(Tuning.DEVENT_TIDE_SECONDS)


# --- Lost researcher ------------------------------------------------------------------------------------

static func _researcher(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := DungeonEventKit._prop(h, ev.at, "free the researcher")
	var person := DungeonEventKit._person(prop, &"scout_wren")   # step 514: on their back under a real rack
	person.position = Vector3(0, 0.25, -0.5)   # head and shoulders toward you, legs under it
	person.rotation = Vector3(-PI * 0.5, PI, 0)
	ev["person"] = person
	var rack := Node3D.new()
	prop.add_child(rack)
	EventStage.lab(rack, &"server_fallen", Vector3(0, 0.15, -0.9), 0.7)
	EventStage.lab(prop, &"debris", Vector3(1.2, 0, 0.6), 0.6, 1.0)
	ev["shell"] = rack
	prop.enabled = false
	prop.used.connect(func(p): h.finish_event(ev, p))
	ev["prop"] = prop
	ev["enemies"] = []
	DungeonEventKit._wave(h, ev, "aw_guard", ev.at, 3.4, true)
	ev.text = "A researcher lies pinned under a toppled lab rack, and a robot squad still guards the room. Clear them, then lift the rack."


# --- Dormant racks ----------------------------------------------------------------------------------------

static func _racks(h: DungeonEvents, ev: Dictionary) -> void:
	ev["woken"] = false
	ev["awake_i"] = h.rng.randi_range(0, 2)
	ev["enemies"] = []
	ev["slots"] = []
	for i in 3:
		var at: Vector3 = ev.at + Vector3((i - 1) * RACK_SLOT, 0, -2.0)
		ev.slots.append(at)
		var rack := Node3D.new()
		rack.position = at
		h.add_child(rack)
		if i == ev.awake_i:   # out of its cradle already, lit by its own amber eye
			DungeonEventKit._mesh(rack, BoxMesh.new(), Vector3(0, 0.08, 0), EnvMaterials.flat(Color(0.16, 0.18, 0.18))).scale = Vector3(1.5, 0.16, 1.1)
			EventStage.light(rack, Color(1.0, 0.7, 0.2), 1.0, 4.0, 2.0)
		else:   # step 514: two Bulwarks you can see, switched off in their racks
			SpawnStyle.rack_look(rack, false).rotation.y = PI
			ev["sleepers"] = ev.get("sleepers", []) + [rack]
	var e := h.spawn_enemy("Bulwark", Enums.Variant.NORMAL, ev.slots[ev.awake_i])
	if e:
		e.make_sentry(2.5, 1.15)
	ev["awake"] = e
	ev.enemies.append(e)
	ev.text = "A rack of Bulwarks stands switched off. One has a faint amber eye: it is awake. Take it alone, or wake the rest for the cache."


static func _racks_tick(h: DungeonEvents, ev: Dictionary) -> void:
	if ev.woken or h.players_near(ev.at, RACK_WAKE).is_empty():
		return
	ev.woken = true
	for r in ev.get("sleepers", []):
		r.visible = false
		EventStage.thud(h, r.position, 1.2, Color(1.0, 0.7, 0.3))
	if h.is_inside_tree():
		Sfx.play("iron_burst", ev.at + Vector3(0, 1.5, -2.0), -2.0, 0.85)
	for i in 3:
		if i != ev.awake_i:
			var e := h.spawn_enemy("Bulwark", Enums.Variant.NORMAL, ev.slots[i])
			if e:
				ev.enemies.append(e)
	h.say("The racks wake: two more Bulwarks step out!")


# --- Salvage drone -----------------------------------------------------------------------------------------

## The drone's stock at the hermit's discount: Cure disks and the lab's resistance chips (Fire, Thunder).
static func drone_shop() -> Shop:
	var s := Shop.new()
	s.id = &"salvage_drone"
	s.display_name = "Salvage Drone"
	s.greeting = "Insulation and coolant stock, half price. The lab is not billing anyone."
	var cure := SliceContent.disk(&"cure_disk")
	var base: Array = [{"name": cure.display_name, "price": cure.price, "desc": cure.description, "type": "disk",
		"make": func(): return SliceContent.disk(&"cure_disk")}]
	for c in [ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.FIRE), ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.THUNDER),
			ChipDef.make(ChipDef.Family.RESIST, 1, Enums.Element.THUNDER)]:
		base.append({"name": c.display_name(), "price": c.price(), "desc": c.describe(), "type": "chip",
			"make": func(): return ChipDef.make(c.family, c.grade, c.element)})
	for e in base:
		e["was"] = e.price
		e["price"] = maxi(1, roundi(e.price * Tuning.DEVENT_HERMIT_DISCOUNT))
		s.entries.append(e)
	return s


static func _drone(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := DungeonEventKit._prop(h, ev.at, "trade with the salvage drone")
	var drone := ModelLibrary.build(&"repair_drone", Color(0.4, 0.55, 0.6), Enums.Element.WATER)   # step 514: a real one, and its stock
	drone.position.y = 0.4
	prop.add_child(drone)
	EventStage.lab(prop, &"drums", Vector3(-1.6, 0, -0.4), 0.7)
	EventStage.lab(prop, &"lockers", Vector3(1.6, 0, -0.9), 0.7)
	EventStage.light(prop, EventStage.AETHER, 1.6, 5.0, 1.8)   # blue: friendly
	EventStage.solid(prop, 0.6, 1.6)
	prop.used.connect(func(p): h.shop_requested.emit(ev, p))
	ev["prop"] = prop
	ev["shop"] = drone_shop()
	ev.text = "An old salvage drone hovers here with a rack of Cure disks and resistance chips, all at half price. Blue light: it is friendly."


# --- Overclocked Sentry ------------------------------------------------------------------------------------

static func _overclock(h: DungeonEvents, ev: Dictionary) -> void:
	ev["enemies"] = []
	var elite := h.spawn_enemy("Sentry", Enums.Variant.ELITE, ev.at)
	if elite:
		elite.make_sentry(2.5, 1.15)
		ev.enemies.append(elite)
	for i in 3:   # cover: low crates round it
		var a := TAU * i / 3.0 + 0.9
		# Step 514: cover that is really there (the crates had no collider).
		var at: Vector3 = ev.at + Vector3(cos(a) * 3.6, 0, sin(a) * 3.6)
		var wall := EventStage.lab(h, &"barrier", at, 1.0, PI * 0.5 - a)
		var bulk: Vector3 = wall.mesh.get_aabb().size if wall.mesh else Vector3(1.6, 1.0, 0.5)
		var body := LevelGeometry.box(h, at + Vector3(0, bulk.y * 0.5, 0), bulk, Color.GRAY)
		body.rotation.y = PI * 0.5 - a
		body.get_child(0).visible = false
	DungeonEventKit._wave(h, ev, "aw_skirmish", ev.at, 5.5, true)
	ev.text = "An Elite Sentry has been overclocked: its module glows. A squad holds the gallery with it. Take the module down for the cache."
