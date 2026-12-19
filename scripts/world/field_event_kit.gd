class_name FieldEventKit
extends RefCounted
## Step 68: the six small field events beyond the fights (GDD 09, Field events): bloom surge,
## caged scout, cairn lights, wandering trader, fallen satchel and aether well. `set_up` builds
## what stands there, `fire` starts it when you come near, `pay` is the reward, given once
## (FieldArea.finish_event guards that). Knobs: the consts here and on BloomSurge / CairnLights.

const KINDS: Array[StringName] = [&"surge", &"scout", &"cairns", &"trader", &"satchel", &"well"]
const CAGE_GIFT_HP_DISKS := 2
const CAGE_CHEST_FROM := 10.0
const CAGE_CHEST_TO := 18.0
const TRADER_DISCOUNT := 0.5
const SATCHEL_FROM := 9.0
const SATCHEL_TO := 15.0
const SATCHEL_SHARDS := 50
const SATCHEL_GOLD := 60
## Two decoy dig spots beside the real cache: one holds a small stash, one wakes an ambush.
const DECOY_STASH_SHARDS := 10
const DECOY_STASH_GOLD := 12
const DECOY_AMBUSH_SIZE := 3
const WELL_SECONDS := 180.0
const WELL_REFRESH := 3.0
## The well's three gifts: label, what it does, the status it keeps up for WELL_SECONDS.
const WELL_CHOICES := [
	{"id": "swift", "text": "Swift Stream", "desc": "+30% move speed for 3 minutes", "status": Enums.Status.HASTENED},
	{"id": "ward", "text": "Warding Pool", "desc": "25% less damage taken for 3 minutes", "status": Enums.Status.FORTIFIED},
	{"id": "fury", "text": "Roaring Spring", "desc": "+25% attack speed and +15% move speed for 3 minutes", "status": Enums.Status.RALLIED},
]


const TITLES := {&"meteor": "shard meteor", &"traveler": "lost traveller", &"elite": "Elite pack",
	&"rockslide": "rockslide", &"burrow": "burrow ambush", &"colour": "colour pack", &"surge": "bloom surge",
	&"scout": "caged scout", &"cairns": "cairn lights", &"trader": "wandering trader",
	&"satchel": "fallen satchel", &"well": "aether well", &"hunt": "the hunt",
	&"supply": "supply drop", &"specimen": "escaped specimen", &"malfunction": "malfunction", &"cache": "data cache"}


static func title_of(kind: StringName) -> String:
	return TITLES.get(kind, String(kind))


static func set_up(f: FieldArea, ev: Dictionary) -> void:
	match ev.kind:
		&"surge": _surge(f, ev)
		&"scout": _scout(f, ev)
		&"cairns": _cairns(f, ev)
		&"trader": _trader(f, ev)
		&"satchel": _satchel(f, ev)
		&"well": _well(f, ev)
		&"supply", &"specimen", &"malfunction", &"cache": GroundsEvents.set_up(f, ev)   # step 227 (R3-09)


## Starts what needs starting when a player first comes near.
static func fire(_f: FieldArea, ev: Dictionary) -> void:
	if ev.kind == &"surge":
		(ev.node as BloomSurge).start()


## The reward. `p` is who finished it (null in tests that skip a player).
static func pay(f: FieldArea, ev: Dictionary, p: PlayerController) -> void:
	match ev.kind:
		&"surge":
			var b: AetherBloom = ev.bloom
			b.shards = BloomSurge.SHARDS
			b.enabled = true
			b.scale = Vector3.ONE
		&"scout":
			if p:
				p.progress.inventory.add_disk(SliceContent.disk(&"hp_disk_a"), CAGE_GIFT_HP_DISKS)
				p.progress.inventory.add_disk(SliceContent.disk(&"mp_disk_a"), 1)
			f.reveal_requested.emit(ev.chest.global_position)
		&"cairns":
			ev["reward_chest"] = f._chest(ev.at + Vector3(0, 0.1, 0), "hidden_chest")
		&"supply", &"specimen", &"malfunction", &"cache":
			GroundsEvents.pay(f, ev, p)   # step 227 (R3-09)
		&"satchel":
			f.event_reward.emit(SATCHEL_SHARDS, SATCHEL_GOLD, ev.cache.global_position + Vector3(0, 0.5, 0))


## An open, off-track spot between `lo` and `hi` metres from `at` (the first of 16 bearings).
static func spot_near(f: FieldArea, at: Vector3, lo: float, hi: float, salt: int = 0) -> Vector3:
	var start := f.rng.randf() * TAU
	for k in 32:
		var a := start + TAU * (k + salt) / 16.0
		var d := lo + (hi - lo) * float((k * 7) % 5) / 4.0
		var q := at + Vector3(cos(a), 0, sin(a)) * d
		if f.open_at(q) and not f.on_track(q) and f.open_at(q + Vector3(1.5, 0, 0)) and f.open_at(q - Vector3(1.5, 0, 0)):
			return q
	return at + Vector3(lo, 0, 0)


static func _surge(f: FieldArea, ev: Dictionary) -> void:
	var s := BloomSurge.new()
	s.position = ev.at
	f.add_child(s)
	var b := AetherBloom.new()
	b.position = ev.at
	b.shards = 0
	b.enabled = false
	f.add_child(b)
	b.scale = Vector3(1.8, 1.8, 1.8)   # overgrown until the surge is held (then it settles)
	b.harvested.connect(func(x, p, n): f.bloom_harvested.emit(x, p, n))
	f.event_blooms.append(b)
	ev["node"] = s
	ev["bloom"] = b
	s.wave_due.connect(func(): _surge_wave(f, ev))
	s.completed.connect(func(): f.finish_event(ev, f.nearest_player(ev.at)))
	ev.text = "An aether bloom is overgrowing! Hold the ring around it for %d seconds against what it spawns." \
		% int(BloomSurge.SECONDS)


static func _surge_wave(f: FieldArea, ev: Dictionary) -> void:
	for i in BloomSurge.WAVE_SIZE:
		var e := SliceContent.make_enemy("Gristlehop")
		e.setup("Gristlehop", Difficulty.enemy_level(f.zone_min, f.zone_max, f.entry_level, f.mode), Enums.Variant.NORMAL,
			f.rng.randi() | 1, f.mode, Affinity.roll(f.rng, Enums.Variant.NORMAL, f.mode, f.affinity_weights))
		var a: float = f.rng.randf() * TAU
		f.add_child(e)
		e.position = f.settle(ev.at + Vector3(cos(a), 0, sin(a)) * (BloomSurge.RADIUS - 1.0) + Vector3(0, 0.1, 0), ev.at)
		f.event_enemies.append(e)
		f.enemy_spawned.emit(e)


static func _scout(f: FieldArea, ev: Dictionary) -> void:
	# The cage first, so the guard's spots clear its bars (step 192).
	var cage := ScoutCage.new()
	cage.position = ev.at
	f.add_child(cage)
	var made := f._pack_recipe(f.settle(ev.at + Vector3(3.5, 0, 0), ev.at), "guard")
	for e in made:
		f.pack_enemies.erase(e)
		e.make_sentry(2.5, 1.15)
		f.event_enemies.append(e)
	var chest := f._chest(spot_near(f, ev.at, CAGE_CHEST_FROM, CAGE_CHEST_TO), "chest")
	ev["node"] = cage
	ev["cage"] = cage
	ev["chest"] = chest
	ev["enemies"] = made
	cage.guard_down = func() -> bool: return scout_guard_down(ev)
	cage.broken.connect(func(_c): f.finish_event(ev, f.nearest_player(ev.at)))
	ev.text = "A scout is caged here, and a pack guards the cage. Clear it, then smash the bars."


## True once nothing of the scout's guard is left (the cage can then be smashed).
static func scout_guard_down(ev: Dictionary) -> bool:
	for e in ev.get("enemies", []):
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


static func _cairns(f: FieldArea, ev: Dictionary) -> void:
	var c := CairnLights.new()
	c.position = ev.at
	f.add_child(c)
	for i in CairnLights.COUNT:
		var p := EventProp.new()
		p.style = "cairn"
		p.text = "light the cairn"
		p.position = spot_near(f, ev.at, 6.0 + 4.0 * i, CairnLights.RANGE - 3.0, i * 5)
		f.add_child(p)
		c.cairns.append(p)
		p.used.connect(func(_pl): c.light(p))
	ev["node"] = c
	c.completed.connect(func(): f.finish_event(ev, f.nearest_player(ev.at)))
	ev.text = "Three cairns stand dark on this ground. Light all of them within %d seconds for a hidden cache." \
		% int(CairnLights.SECONDS)


static func _trader(f: FieldArea, ev: Dictionary) -> void:
	var entries: Array = Shop.disk_shop().entries + Shop.chip_shop().entries
	var entry: Dictionary = (entries[f.rng.randi_range(0, entries.size() - 1)] as Dictionary).duplicate()
	entry["was"] = entry.price
	entry["price"] = maxi(1, roundi(entry.price * TRADER_DISCOUNT))
	var t := EventProp.new()
	t.style = "trader"
	t.text = "trade with the wanderer"
	t.position = ev.at
	f.add_child(t)
	t.used.connect(func(p): f.trade_requested.emit(ev, p))
	ev["node"] = t
	ev["offer"] = entry
	ev.text = "A wandering trader has set up here with one bargain: %s, half price." % entry.name


static func _satchel(f: FieldArea, ev: Dictionary) -> void:
	# Three dig spots round the trail's end; the real cache is picked by the field's rng.
	var spots: Array[Vector3] = []
	for k in 3:
		spots.append(spot_near(f, ev.at, SATCHEL_FROM, SATCHEL_TO, k * 5 + (0 if k == 0 else 3)))
	var real := f.rng.randi() % 3
	var trail := Node3D.new()
	f.add_child(trail)
	var decoys: Array = []
	var stash_given := false
	for k in 3:
		var prop := EventProp.new()
		prop.style = "cache"
		prop.text = "dig here"
		prop.position = spots[k]
		f.add_child(prop)
		# The true trail glints gold; the false ones are paler, a clue for the careful.
		var gold := k == real
		for i in 6:
			var g := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.12 if gold else 0.09
			sm.height = sm.radius * 2.0
			g.mesh = sm
			g.material_override = EnvMaterials.flat(Color(1.0, 0.9, 0.5), Color(1.0, 0.8, 0.3), 1.8, 0.3) if gold \
				else EnvMaterials.flat(Color(0.8, 0.85, 0.8), Color(0.7, 0.8, 0.75), 0.7, 0.3)
			g.position = ev.at.lerp(spots[k], float(i + 1) / 7.0) + Vector3(0, 0.25, 0)
			trail.add_child(g)
		if gold:
			ev["node"] = prop
			ev["cache"] = prop
			prop.text = "dig up the cache"
			prop.used.connect(func(p):
				for d in decoys:
					d.enabled = false
					d.visible = false
				prop.enabled = false
				prop.visible = false
				trail.visible = false
				f.finish_event(ev, p))
		else:
			decoys.append(prop)
			var ambush := decoys.size() == 2   # the second decoy is the trap
			prop.used.connect(func(_p):
				prop.enabled = false
				prop.visible = false
				if ambush:
					_decoy_ambush(f, ev, prop.position)
				else:
					f.event_reward.emit(DECOY_STASH_SHARDS, DECOY_STASH_GOLD, prop.global_position + Vector3(0, 0.5, 0)))
	ev["trail"] = trail
	ev["decoys"] = decoys
	ev.text = "A satchel lies in the grass, glinting trails leading off the track to three dig spots. Only the golden trail is true; the others may hold a trap."


static func _decoy_ambush(f: FieldArea, ev: Dictionary, at: Vector3) -> void:
	for i in DECOY_AMBUSH_SIZE:
		var e := SliceContent.make_enemy("Gristlehop")
		e.setup("Gristlehop", Difficulty.enemy_level(f.zone_min, f.zone_max, f.entry_level, f.mode), Enums.Variant.NORMAL,
			f.rng.randi() | 1, f.mode, Affinity.roll(f.rng, Enums.Variant.NORMAL, f.mode, f.affinity_weights))
		var a := TAU * i / DECOY_AMBUSH_SIZE
		f.add_child(e)
		e.position = f.settle(at + Vector3(cos(a), 0, sin(a)) * 3.2 + Vector3(0, 0.1, 0), at)
		f.event_enemies.append(e)
		f.enemy_spawned.emit(e)


static func _well(f: FieldArea, ev: Dictionary) -> void:
	var w := EventProp.new()
	w.style = "well"
	w.text = "drink from the aether well"
	w.position = ev.at
	f.add_child(w)
	ev["node"] = w
	w.used.connect(func(p):
		if ev.done:
			return
		var opts: Array = []
		for c in WELL_CHOICES:
			opts.append({"text": c.text, "desc": c.desc, "action": func(): f.take_well(ev, p, c.id)})
		f.choice_requested.emit("Aether Well", "Drink once. The gift lasts %d minutes of this trip." % int(WELL_SECONDS / 60.0), opts))
	ev.text = "An aether well glows here. Drink for a three-minute boon: speed, warding or fury."
