class_name FieldEventKit
extends RefCounted
## Step 68, reworked in step 513: what stands at every field event's spot (GDD 09, Field events).
## `set_up` builds it, `fire` starts it when you come near, `tick` runs its clock, `pay` is the reward,
## given once (FieldArea.finish_event guards that). Each event asks for one thing you do, shows it, and
## ends in something you can see. Knobs: the consts here and on HoardRunner, StarShower, BloomSurge,
## CairnLights and WispRun. Staging (props, warnings, payoffs): EventStage. The fights' own staging
## (the Elite's banner, the altar, the rocks): FieldFights.

const KINDS: Array[StringName] = [&"surge", &"scout", &"cairns", &"trader", &"satchel", &"well", &"wisp"]
const CAGE_GIFT_HP_DISKS := 2
const CAGE_CHEST_FROM := 10.0
const CAGE_CHEST_TO := 18.0
const TRADER_DISCOUNT := 0.5
const TRADER_OFFERS := 3
## The runaway hoard (HoardRunner): what each of its three hits spills, and the diggers a wrong mound lets out.
const HOARD_SHARDS := 15
const HOARD_GOLD := 20
const HOARD_DECOY := 2
const METEOR_BIT := 4       # shards where each small star lands
const TRAVELER_FOES := 3
const WISP_SHARDS := 6      # a ring
const WISH_GOLD := 60
const WISH_LUCK := 0.65
const WELL_SECONDS := 180.0
const WELL_REFRESH := 3.0
## The well's three gifts: label, what it does, the status it keeps up for WELL_SECONDS.
const WELL_CHOICES := [
	{"id": "swift", "text": "Swift Stream", "desc": "+30% move speed for 3 minutes", "status": Enums.Status.HASTENED},
	{"id": "ward", "text": "Warding Pool", "desc": "25% less damage taken for 3 minutes", "status": Enums.Status.FORTIFIED},
	{"id": "fury", "text": "Roaring Spring", "desc": "+25% attack speed and +15% move speed for 3 minutes", "status": Enums.Status.RALLIED},
]
## The lights over the water, in WELL_CHOICES' order.
const WELL_COLORS := [Color(0.45, 0.95, 0.75), Color(0.45, 0.7, 1.0), Color(1.0, 0.62, 0.3)]
## What a rescued traveller offers: one of them is yours.
const THANKS := [
	{"id": "disks", "text": "Take the medicine", "desc": "2 HP Disks and an MP Disk"},
	{"id": "keepsake", "text": "Take the keepsake", "desc": "A piece of gear, Rare or better"},
	{"id": "luck", "text": "Ask for a blessing", "desc": "25% less damage taken for 3 minutes"},
]
## The small fry of each region, for what an event lets loose.
const SMALL_FRY := {"gloamfen": "Leechling", "aetherworks": "Splicerling", "skyreach": "Starmote"}

const TITLES := {&"meteor": "shard meteor", &"traveler": "lost traveller", &"elite": "Elite pack",
	&"rockslide": "rockslide", &"burrow": "burrow ambush", &"colour": "colour pack", &"surge": "bloom surge",
	&"scout": "caged scout", &"cairns": "cairn lights", &"trader": "wandering trader",
	&"satchel": "runaway hoard", &"well": "aether well", &"wisp": "will-o'-wisp", &"hunt": "the hunt",
	&"supply": "supply drop", &"specimen": "escaped specimen", &"malfunction": "malfunction", &"cache": "data cache"}


## Step 721: what an event puts in its chest, said when it starts. The same words as DROP_TABLE's `event` and `event_rich`.
const RICH: Array[StringName] = [&"elite", &"surge", &"cairns", &"satchel", &"wisp", &"specimen"]
const NO_CHEST: Array[StringName] = [&"trader", &"well"]   # a bargain and a boon: their own text says what you get
const PRIZE := "a piece of gear, Rare or better"
const PRIZE_RICH := "a piece of gear, Rare or better, with a good chance of Epic"


## " Prize: ..." for the line an event starts with ("" where its own text says it).
static func prize_line(kind: StringName) -> String:
	if kind in NO_CHEST or kind == &"traveler" or not TITLES.has(kind):
		return ""
	return " Prize: %s." % (PRIZE_RICH if kind in RICH else PRIZE)


## What is left to do for the prize once the event is won ("" if nothing).
static func claim_line(ev: Dictionary) -> String:
	if ev.kind == &"rockslide":
		return " Break the seam: your prize is under it."
	if ev.has("reward_chest") or ev.kind == &"scout":
		return " Open the chest for your prize."
	return ""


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
		&"wisp": _wisp(f, ev)
		&"supply", &"specimen", &"malfunction", &"cache": GroundsEvents.set_up(f, ev)   # step 227 (R3-09)


## Starts what needs starting when a player first comes near.
static func fire(f: FieldArea, ev: Dictionary) -> void:
	match ev.kind:
		&"surge":
			(ev.node as BloomSurge).start()
		&"meteor":
			_meteor(f, ev)
		&"elite":
			if f.is_inside_tree():
				Sfx.play("war_horn", ev.at + Vector3(0, 1.5, 0), -4.0)


## Runs a started event's clock (FieldArea._process; tests step it).
static func tick(f: FieldArea, ev: Dictionary, delta: float) -> void:
	var players: Array = EventStage.players_in(f.get_tree()) if f.is_inside_tree() else []
	match ev.kind:
		&"satchel":
			(ev.node as HoardRunner).tick(delta, EventStage.spots(players))
		&"wisp":
			(ev.node as WispRun).tick(delta, EventStage.spots(players))
		&"meteor":
			(ev.shower as StarShower).tick(delta, players)
		&"elite":
			FieldFights.banner_tick(ev, delta)
		&"colour":
			FieldFights.altar_tick(f, ev)
		&"traveler":
			if not ev.safe and guards_down(ev):
				ev.safe = true
				ev.node.enabled = true
				if ev.node.person:
					ev.node.person.trigger("cheer")
				f.field_event.emit(&"traveler_safe", "The traveller is safe, and wants to thank you.", ev.at)
		&"rockslide":
			FieldFights.slide_tick(f, ev, delta, players)


## The reward. `p` is who finished it (null in tests that skip a player).
static func pay(f: FieldArea, ev: Dictionary, p: PlayerController) -> void:
	match ev.kind:
		&"surge":
			var b: AetherBloom = ev.bloom
			b.shards = f.worth(BloomSurge.SHARDS)
			b.enabled = true
			var big := Vector3.ONE * AetherBloom.size_for(BloomSurge.SHARDS)   # step 721: it grows when you win it (it shrank)
			if b.is_inside_tree():
				b.create_tween().tween_property(b, "scale", big, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				b.scale = big
			_reward_chest(f, ev, f.settle(ev.at + Vector3(2.2, 0, 1.2), ev.at), "event_rich")
		&"scout":
			if p:
				p.progress.inventory.add_disk(SliceContent.disk(&"hp_disk_a"), CAGE_GIFT_HP_DISKS)
				p.progress.inventory.add_disk(SliceContent.disk(&"mp_disk_a"), 1)
			f.reveal_requested.emit(ev.chest.position)
			var to: Vector3 = ev.chest.position
			ev.cage.lead_to(to + (ev.at - to).normalized() * 1.8)
			var mark := EventStage.beacon(f, to)
			ev.chest.used.connect(func(_p): mark.queue_free(), CONNECT_ONE_SHOT)
		&"cairns":
			_reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 2.2), ev.at), "event_rich")
		&"supply", &"specimen", &"malfunction", &"cache":
			GroundsEvents.pay(f, ev, p)   # step 227 (R3-09)
		&"satchel":
			var at: Vector3 = ev.get("caught_at", ev.at)
			_reward_chest(f, ev, at, "event_rich", 3.4)
			EventStage.payoff(f, at, EventStage.GOLD, 1)
		&"wisp":
			var last: Vector3 = ev.node.rings[-1]
			_reward_chest(f, ev, last, "event_rich")
			EventStage.payoff(f, last, EventStage.AETHER, 2)
		&"meteor":
			_reward_chest(f, ev, f.settle(ev.at + Vector3(2.0, 0, 1.2), ev.at), "event")   # thrown clear of the crater
		&"elite", &"colour", &"burrow", &"rockslide":
			FieldFights.pay(f, ev)


## A chest that comes up out of the ground at `at` (kept on the event as "reward_chest").
static func _reward_chest(f: FieldArea, ev: Dictionary, at: Vector3, table: String, high := 2.6) -> Chest:
	var c := f._chest(Vector3(at.x, ev.at.y + 0.1, at.z), table)
	ev["reward_chest"] = c
	EventStage.toss(c, high)
	return c


## True once nothing of the event's `enemies` is left standing.
static func guards_down(ev: Dictionary) -> bool:
	for e in ev.get("enemies", []):
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


static func light_kind(f: FieldArea) -> String:
	return SMALL_FRY.get(f.def.key if f.def != null else "", "Gristlehop")


## One event enemy of the field's level near `at`, on open ground.
static func foe(f: FieldArea, kind: String, at: Vector3, round_what: Vector3, variant := Enums.Variant.NORMAL) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, Difficulty.enemy_level(f.zone_min, f.zone_max, f.entry_level, f.mode), variant,
		f.rng.randi() | 1, f.mode, Affinity.roll(f.rng, variant, f.mode, f.affinity_weights))
	f.add_child(e)
	e.position = f.settle(at, round_what) + Vector3(0, 0.1, 0)
	f.event_enemies.append(e)
	f.enemy_spawned.emit(e)
	return e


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


# --- Bloom surge -----------------------------------------------------------------------------------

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
	s.pod_due.connect(func(): _surge_pod(f, ev))
	s.completed.connect(func(): f.finish_event(ev, f.nearest_player(ev.at)))
	ev.text = "An aether bloom is overgrowing! Hold the ring for %d seconds. Root pods feed its waves: smash them to calm it faster." \
		% int(BloomSurge.SECONDS)


static func _surge_wave(f: FieldArea, ev: Dictionary) -> void:
	for i in BloomSurge.WAVE_SIZE + (ev.node as BloomSurge).live_pods():
		var a: float = f.rng.randf() * TAU
		foe(f, light_kind(f), ev.at + Vector3(cos(a), 0, sin(a)) * (BloomSurge.RADIUS - 1.0), ev.at)


static func _surge_pod(f: FieldArea, ev: Dictionary) -> void:
	var a: float = f.rng.randf() * TAU
	for k in 8:
		var off := Vector3(cos(a + k * 0.8), 0, sin(a + k * 0.8)) * (BloomSurge.RADIUS + 0.8)
		if f.open_at(ev.at + off):
			(ev.node as BloomSurge).add_pod(off)
			return


# --- The caged scout ---------------------------------------------------------------------------------

static func _scout(f: FieldArea, ev: Dictionary) -> void:
	# The cage first, so the guard's spots clear its bars (step 192).
	var cage := ScoutCage.new()
	cage.position = ev.at
	f.add_child(cage)
	var made := f._pack_recipe(f.settle(ev.at + Vector3(3.5, 0, 0), ev.at), "guard", &"field_event")
	for e in made:
		f.pack_enemies.erase(e)
		e.make_sentry(2.5, 1.15)
		f.event_enemies.append(e)
	var chest := f._chest(spot_near(f, ev.at, CAGE_CHEST_FROM, CAGE_CHEST_TO), "event")
	ev["node"] = cage
	ev["cage"] = cage
	ev["chest"] = chest
	ev["enemies"] = made
	cage.guard_down = func() -> bool: return scout_guard_down(ev)
	cage.broken.connect(func(_c): f.finish_event(ev, f.nearest_player(ev.at)))
	ev.text = "A scout is caged here, and a pack guards the cage. Clear it, then smash the bars."


## True once nothing of the scout's guard is left (the cage can then be smashed).
static func scout_guard_down(ev: Dictionary) -> bool:
	return guards_down(ev)


# --- Cairn lights ------------------------------------------------------------------------------------

static func _cairns(f: FieldArea, ev: Dictionary) -> void:
	var c := CairnLights.new()
	c.position = ev.at
	f.add_child(c)
	for i in CairnLights.COUNT:
		var p := EventProp.new()
		p.style = "cairn"
		p.theme = f.theme
		p.text = "light the cairn"
		p.position = spot_near(f, ev.at, 6.0 + 4.0 * i, CairnLights.RANGE - 3.0, i * 5)
		f.add_child(p)
		c.cairns.append(p)
		p.used.connect(func(_pl): c.light(p))
	ev["node"] = c
	c.completed.connect(func(): f.finish_event(ev, f.nearest_player(ev.at)))
	ev.text = "Three cairns stand dark round a sleeping stone. Light all of them within %d seconds to wake it." \
		% int(CairnLights.SECONDS)


# --- The wandering trader ----------------------------------------------------------------------------

## Three bargains, all different; you may take one.
static func _trader(f: FieldArea, ev: Dictionary) -> void:
	var stock: Array = Shop.disk_shop().entries + Shop.chip_shop().entries
	f._shuffle(stock)
	var offers: Array = []
	var names := {}
	for s in stock:
		if offers.size() >= TRADER_OFFERS:
			break
		if names.has(s.name):
			continue
		names[s.name] = true
		var entry: Dictionary = (s as Dictionary).duplicate()
		entry["was"] = entry.price
		entry["price"] = maxi(1, roundi(entry.price * TRADER_DISCOUNT))
		offers.append(entry)
	var t := EventProp.new()
	t.style = "trader"
	t.theme = f.theme
	t.text = "trade with the wanderer"
	t.position = ev.at
	f.add_child(t)
	t.used.connect(func(p): f.trade_requested.emit(ev, p))
	ev["node"] = t
	ev["offers"] = offers
	ev["offer"] = offers[0]
	ev.text = "A wandering trader has stopped here. Everything on the cart is half price, but you may take only one."


# --- The runaway hoard -------------------------------------------------------------------------------

static func _satchel(f: FieldArea, ev: Dictionary) -> void:
	var h := HoardRunner.new()
	h.position = ev.at
	h.rng.seed = f.rng.randi()
	h.open_at = f.open_at
	f.add_child(h)
	ev["node"] = h
	h.woke.connect(func(): f.field_event.emit(&"hoard", "The chest is moving! Something is dragging it off. Hit it whenever it surfaces.", ev.at))
	h.spilled.connect(func(_left, at): f.event_reward.emit(HOARD_SHARDS, HOARD_GOLD, at + Vector3(0, 0.5, 0)))
	h.decoy.connect(func(at):
		for i in HOARD_DECOY:
			foe(f, light_kind(f), at + Vector3(1.6 if i else -1.6, 0, 0), at))
	h.caught.connect(func(at):
		ev["caught_at"] = at
		foe(f, light_kind(f), at + Vector3(2.0, 0, 0), at)   # the thief comes up with it
		f.finish_event(ev, f.nearest_player(at)))
	h.escaped.connect(func():
		f.field_event.emit(&"hoard", "The ground goes quiet. It got away with the chest.", ev.at)
		f.lose_event(ev))
	ev.text = "A chest lies half buried in the grass, coins all round it. The earth under it is breathing."


# --- The will-o'-wisp --------------------------------------------------------------------------------

static func _wisp(f: FieldArea, ev: Dictionary) -> void:
	var w := WispRun.new()
	w.rings = wisp_rings(f, ev.at)
	f.add_child(w)
	ev["node"] = w
	ev["all"] = false
	w.ringed.connect(func(i, at):
		if i > 0:   # the first is the start
			f.event_reward.emit(WISP_SHARDS, 0, at + Vector3(0, 0.6, 0)))
	w.over.connect(func(_n, all):
		ev.all = all
		if not all:
			f.field_event.emit(&"wisp_out", "The wisp gutters out. You keep the light you caught.", ev.at)
			f.lose_event(ev)
			return
		f.finish_event(ev, null))
	ev.text = "A wisp hangs over the grass. Touch it, then run through every ring of light before it fades."


## The wisp's way: along the field's own paths, a ring about every 8 m, toward whichever spot gives the
## longest line of them.
static func wisp_rings(f: FieldArea, at: Vector3) -> Array[Vector3]:
	var goals: Array[Vector3] = f.hunt_spots()
	goals.sort_custom(func(a, b): return absf(EventStage.flat(a, at) - 60.0) < absf(EventStage.flat(b, at) - 60.0))
	var best: Array[Vector3] = [at]
	for g in goals.slice(0, 6):
		var out: Array[Vector3] = [at]
		for q in f.nav_path(at, g):
			if EventStage.flat(q, out[-1]) >= 6.8 and f.open_at(q):
				out.append(Vector3(q.x, at.y, q.z))
			if out.size() >= WispRun.RINGS_MAX:
				break
		if out.size() > best.size():
			best = out
		if best.size() >= WispRun.RINGS_MAX:
			break
	return best


# --- The shard meteor --------------------------------------------------------------------------------

static func _meteor(f: FieldArea, ev: Dictionary) -> void:
	var s := StarShower.new()
	s.position = ev.at
	s.mode = f.mode
	s.rng.seed = f.rng.randi()
	s.open_at = f.open_at
	s.theme = f.theme
	f.add_child(s)
	ev["shower"] = s
	var b := AetherBloom.new()
	b.shards = f.worth(30 + f.rng.randi_range(0, 10))
	b.position = ev.at
	b.enabled = false
	b.visible = false
	f.add_child(b)
	b.harvested.connect(func(x, p, n): f.bloom_harvested.emit(x, p, n))
	f.event_blooms.append(b)
	ev["node"] = b
	s.scattered.connect(func(at): f.event_reward.emit(METEOR_BIT, 0, at + Vector3(0, 0.4, 0)))
	s.landed.connect(func(): f.field_event.emit(&"crust", "The heart of it is down. Break the crust to reach the crystal!", ev.at))
	s.opened.connect(func():
		b.enabled = true
		b.visible = true
		if b.is_inside_tree():
			b.scale = Vector3.ONE * 0.2
			b.create_tween().tween_property(b, "scale", Vector3.ONE * AetherBloom.size_for(35), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


# --- The lost traveller ------------------------------------------------------------------------------

## The traveller is cornered: a few of the valley's small fry have them. Then a choice of thanks.
static func beset(f: FieldArea, ev: Dictionary) -> void:
	ev["enemies"] = []
	ev["safe"] = false
	ev.node.enabled = false
	EventStage.deep(f, &"stores", ev.at + Vector3(-1.9, 0, -1.6), 0.8, 0.8)
	for i in TRAVELER_FOES:
		var a := TAU * i / TRAVELER_FOES + 0.4
		var e := foe(f, light_kind(f), ev.at + Vector3(cos(a), 0, sin(a)) * 2.8, ev.at)
		e.make_sentry(1.0, 1.15)
		ev.enemies.append(e)


## The traveller's thanks, once.
static func thank(f: FieldArea, ev: Dictionary, p: PlayerController, id: String) -> void:
	if ev.gifted or p == null:
		return
	ev.gifted = true
	match id:
		"keepsake":   # step 720: was a purse of 70 gold
			_reward_chest(f, ev, f.settle(ev.at + Vector3(0, 0, 2.0), ev.at), "event")
			f.field_event.emit(&"gift", "The traveller unearths the one good thing they buried. It is yours.", ev.at)
		"luck":
			f.start_boon(Enums.Status.FORTIFIED)
			f.field_event.emit(&"gift", "The traveller's blessing goes with you: 25% less damage taken for 3 minutes.", ev.at)
		_:
			p.progress.inventory.add_disk(SliceContent.disk(&"hp_disk_a"), 2)
			p.progress.inventory.add_disk(SliceContent.disk(&"mp_disk_a"), 1)
			f.field_event.emit(&"gift", "The traveller gives you 2 HP Disks and an MP Disk.", ev.at)


# --- The aether well ---------------------------------------------------------------------------------

static func _well(f: FieldArea, ev: Dictionary) -> void:
	var w := EventProp.new()
	w.style = "well"
	w.theme = f.theme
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
		opts.append({"text": "Make a wish (%d gold)" % WISH_GOLD, "desc": "The well gives up a hidden chest, or wakes the Elite that keeps it",
			"action": func(): f.take_well(ev, p, "wish")})
		f.choice_requested.emit("Aether Well", "Drink once: the gift lasts %d minutes of this trip. Or throw in some gold." % int(WELL_SECONDS / 60.0), opts))
	ev.text = "An aether well glows here. Drink for a three-minute boon, or throw in some gold and wish."


## Gold into the well: mostly a hidden chest, sometimes the well's keeper, which gives up the chest once it
## is down. Returns false (nothing spent) without the gold.
static func wish(f: FieldArea, ev: Dictionary, p: PlayerController) -> bool:
	if p == null or p.progress.gold < WISH_GOLD:
		f.field_event.emit(&"wish", "The well wants %d gold for a wish." % WISH_GOLD, ev.at)
		return false
	p.progress.gold -= WISH_GOLD
	var at := f.settle(ev.at + Vector3(0, 0, 3.0), ev.at)
	var lucky := f.rng.randf() < WISH_LUCK
	EventStage.payoff(f, ev.at, WELL_COLORS[1], 2 if lucky else 0)
	if lucky:
		_reward_chest(f, ev, at, "event_rich")
		f.field_event.emit(&"wish", "The well answers. A chest rises out of the light.", ev.at)
		return true
	var k := foe(f, light_kind(f), at, ev.at, Enums.Variant.ELITE)
	ev["keeper"] = k
	k.died.connect(func(_who): _reward_chest(f, ev, at, "event_rich"))
	f.field_event.emit(&"wish", "The well answers, but its keeper comes first!", ev.at)
	return true
