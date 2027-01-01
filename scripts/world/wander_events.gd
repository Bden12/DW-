class_name WanderEvents
extends RefCounted
## Step 514: the six dungeon events that turn up in every dungeon, whatever its theme (GDD 09 "Dungeon events").
## Each dungeon's own events are fights and rescues in its own dress; these are the odd things you meet anywhere,
## and each asks for something different. DungeonEventKit hands the kinds here; the contract is the kit's
## (set_up / fire / tick / is_done / pay, each once, every clock through delta).
##   runaway  a half-buried chest is dragged off through the floor: hit it as it surfaces (HoardRunner)
##   motes    lights fall into blue rings: catch them, and keep off the red ones. Enough of them opens a chest
##   wager    a brazier: every wave you beat raises the pot. Take it, or feed the fire again
##   altar    one bargain: blood, a limp or gold, each for something better
##   jaws     a beast's skull with jewels in its throat: reach in while it is open, out before it snaps
##   bound    an Elite in three chains: every chain you break pays, and wakes it stronger

const KINDS: Array[StringName] = [&"runaway", &"motes", &"wager", &"altar", &"jaws", &"bound"]
const TITLES := {&"runaway": "runaway hoard", &"motes": "falling lights", &"wager": "wager flame",
	&"altar": "bargain stone", &"jaws": "the hungry skull", &"bound": "bound champion"}
## Who a dungeon's events let loose, by its set: small fry, the Elite, and three waves in rising order.
const FOES := {
	"saltmere": {"small": "Gristlehop", "elite": "Rustcarapace", "waves": ["pass", "skirmish", "crossfire"]},
	"gloamfen": {"small": "Leechling", "elite": "Gloomtoad", "waves": ["fen_pass", "fen_skirmish", "fen_crossfire"]},
	"aetherworks": {"small": "Splicerling", "elite": "Voltoad", "waves": ["aw_containment", "aw_skirmish", "aw_crossfire"]},
	"skyreach": {"small": "Starmote", "elite": "Comet Toad", "waves": ["sky_swarm", "sky_skirmish", "sky_crossfire"]},
}

const HOARD_SHARDS := 15
const HOARD_GOLD := 15
const MOTES := 14            # how many fall; every third is an ember
const MOTES_NEED := 6        # of the good ones, for the chest
const MOTE_EVERY := 1.15
const MOTE_FALL := 1.9
const MOTE_R := 1.5
const MOTE_SHARDS := 6
const MOTE_REACH := 5.0
const EMBER_R := 2.0
const EMBER_SHARE := 0.1
const POT_SHARDS := [30, 75, 140]
const POT_GOLD := [25, 60, 110]
const BLOOD_SHARE := 0.35
const OFFER_GOLD := 80
const OFFER_SHARDS := 110
const JEWELS := 3
const JAW_OPEN := 2.6
const JAW_WARN := 1.0
const JAW_SHUT := 1.3
const JAW_PULL := 1.25       # seconds in its mouth per jewel: two an opening, so nobody empties it in one go
const JAW_SHARE := 0.22
const JAW_R := 1.5
const JEWEL_SHARDS := 25
const CHAINS := 3
const CHAIN_HITS := 3
const CHAIN_SHARDS := 25
const CHAIN_PATIENCE := 9.0  # after a chain breaks, it tears free by itself
const POST_R := 4.6


static func foes(h: DungeonEvents) -> Dictionary:
	return FOES.get(h.set_key, FOES.saltmere)


static func set_up(h: DungeonEvents, ev: Dictionary) -> void:
	match ev.kind:
		&"runaway": _runaway(h, ev)
		&"motes": _motes(h, ev)
		&"wager": _wager(h, ev)
		&"altar": _altar(h, ev)
		&"jaws": _jaws(h, ev)
		&"bound": _bound(h, ev)


static func fire(_h: DungeonEvents, _ev: Dictionary) -> void:
	pass


static func tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	match ev.kind:
		&"runaway": (ev.node as HoardRunner).tick(delta, EventStage.spots(h.players()))
		&"motes": _motes_tick(h, ev, delta)
		&"wager": _wager_tick(h, ev)
		&"jaws": _jaws_tick(h, ev, delta)
		&"bound": _bound_tick(h, ev, delta)


static func is_done(_h: DungeonEvents, ev: Dictionary) -> bool:
	match ev.kind:
		&"runaway": return (ev.node as HoardRunner).is_over()
		&"motes": return ev.sent >= MOTES and ev.falling.is_empty()
		&"jaws": return ev.taken >= JEWELS
		&"bound": return ev.loose and DungeonEventKit._all_down([ev.champion])
	return false   # the wager and the altar finish through a choice


static func pay(h: DungeonEvents, ev: Dictionary, p: PlayerController) -> void:
	match ev.kind:
		&"runaway":
			if ev.has("caught_at"):
				_chest(h, ev, ev.caught_at, "event")
				EventStage.payoff(h, ev.caught_at, EventStage.GOLD, 1)
				h.say("It lets go. The chest is yours.")
			else:
				ev["failed"] = true   # step 719: not "Event complete"
				h.say("The floor goes quiet. It got away with the chest.")
		&"motes":
			ev.bowl_light.light_energy = 2.4 if ev.caught >= MOTES_NEED else 0.0
			if ev.caught >= MOTES_NEED:
				_chest(h, ev, ev.at + Vector3(0, 0, 1.9), "event")
				EventStage.payoff(h, ev.at, EventStage.AETHER, 1)
				h.say("%d lights caught. The bowl overflows!" % ev.caught)
			else:
				ev["failed"] = true
				h.say("%d lights caught. The dark closes over again." % ev.caught)
		&"wager":
			var won: int = ev.beaten - 1
			h.event_reward.emit(h.shards(POT_SHARDS[won]), h.scaled(POT_GOLD[won]), ev.at + Vector3(0, 0.8, 1.4))
			ev.prop.enabled = false
			ev.pot.visible = false
			ev.fire_light.light_energy = 0.5
			EventStage.payoff(h, ev.at, EventStage.GOLD, won)
			if ev.beaten >= POT_SHARDS.size():
				_chest(h, ev, ev.at + Vector3(0, 0, 2.2), "hidden_chest")
				h.say("The flame bows to you. Everything it had is yours.")
			else:
				h.say("You take the pot. The flame burns low.")
		&"altar":
			_altar_pay(h, ev, p)
		&"jaws":
			_chest(h, ev, ev.at + Vector3(0, 0, 2.9), "event")
			EventStage.payoff(h, ev.at, EventStage.GOLD, 1)
			ev.eyes.visible = false
			h.say("Its throat is empty. The skull settles, and something it swallowed long ago rolls out.")
		&"bound":
			_chest(h, ev, ev.at + Vector3(0, 0, 1.5), "hidden_chest" if ev.broken >= CHAINS else "event")
			EventStage.payoff(h, ev.at, EventStage.GOLD, 2 if ev.broken >= CHAINS else 1)
			for c in ev.chains:
				c.live = false


static func _chest(h: DungeonEvents, ev: Dictionary, at: Vector3, table: String) -> void:
	ev["chest"] = h.spawn_chest(at + Vector3(0, 0.1, 0), table)
	EventStage.toss(ev.chest)


# --- The runaway hoard ---------------------------------------------------------------------------------

static func _runaway(h: DungeonEvents, ev: Dictionary) -> void:
	var r := HoardRunner.new()
	r.ring = 4.4
	r.earth = Color(0.27, 0.25, 0.24)   # broken floor, not turf
	r.position = ev.at
	r.rng.seed = h.rng.randi()
	r.open_at = h.open_at
	h.add_child(r)
	ev["node"] = r
	var small: String = foes(h).small
	r.woke.connect(func(): h.say("The chest is moving! Hit it whenever it surfaces."))
	r.spilled.connect(func(_left, at): h.event_reward.emit(h.shards(HOARD_SHARDS), h.scaled(HOARD_GOLD), at + Vector3(0, 0.5, 0)))
	r.decoy.connect(func(at):
		for i in 2:
			h.spawn_enemy(small, Enums.Variant.NORMAL, at + Vector3(1.2 if i else -1.2, 0, 0)))
	r.caught.connect(func(at):
		ev["caught_at"] = at
		h.spawn_enemy(small, Enums.Variant.ELITE if h.mode >= Enums.Mode.HARD else Enums.Variant.NORMAL, at + Vector3(1.6, 0, 0)))
	ev.text = "A chest sticks out of the broken floor, coins all round it. Something under it is breathing."


# --- Falling lights ------------------------------------------------------------------------------------

static func _motes(h: DungeonEvents, ev: Dictionary) -> void:
	EventStage.sky(h, &"star_anchor", ev.at, 0.85)
	EventStage.solid(h, 0.6, 2.0, ev.at)
	for i in 5:
		var a := TAU * i / 5.0
		EventStage.deep(h, &"quartz_chips", ev.at + Vector3(cos(a), 0, sin(a)) * 1.2, 0.7, a)
	ev["bowl_light"] = EventStage.light(h, EventStage.AETHER, 1.0, 9.0)
	ev.bowl_light.position = ev.at + Vector3(0, 2.4, 0)
	ev["begun"] = false
	ev["t"] = 0.0
	ev["sent"] = 0
	ev["caught"] = 0
	ev["falling"] = []
	ev.text = "Lights are gathering in the dark overhead. Stand by the stone and they will fall: catch them in the blue rings, keep off the red."


static func _motes_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	if not ev.begun:
		if h.players_near(ev.at, MOTE_REACH).is_empty():
			return
		ev.begun = true
		h.say("Here they come! Catch %d of them." % MOTES_NEED)
	ev.t += delta
	while ev.sent < MOTES and ev.t >= MOTE_EVERY * (ev.sent + 1):
		_mote_send(h, ev)
	for f in ev.falling.duplicate():
		f.t += delta
		EventStage.warn_to(f.ring, f.t / MOTE_FALL)
		if f.t < MOTE_FALL:
			continue
		ev.falling.erase(f)
		for n in f.nodes:
			n.queue_free()
		if f.ember:
			EventStage.hurt(h, h.players(), f.at, EMBER_R, EMBER_SHARE, h.mode, Enums.Element.FIRE)
			EventStage.thud(h, f.at, EMBER_R, Color(1.0, 0.45, 0.2))
			if h.is_inside_tree():
				Sfx.play("star_crash", f.at, -7.0)
		elif not h.players_near(f.at, MOTE_R).is_empty():
			ev.caught += 1
			ev.bowl_light.light_energy = 1.0 + 0.2 * ev.caught
			h.event_reward.emit(h.shards(MOTE_SHARDS), 0, f.at + Vector3(0, 0.8, 0))
			if h.is_inside_tree():
				Sfx.play("moon_chime", f.at + Vector3(0, 1, 0), 0.0, 0.8 + 0.08 * ev.caught)
				RewardFx.burst(h, f.at + Vector3(0, 1.0, 0), EventStage.AETHER, 18, 3.6, 0.6)
				WaveRing.pulse(h, f.at, 0.4, 2.6, 0.35, EventStage.AETHER, 0.2)
		elif h.is_inside_tree():
			Sfx.play("rift_tick", f.at, -8.0, 0.7)


static func _mote_send(h: DungeonEvents, ev: Dictionary) -> void:
	var ember: bool = ev.sent % 3 == 2
	ev.sent += 1
	# Good ones land a run apart from the last; embers land near where you are heading.
	var at: Vector3 = ev.at
	for k in 14:
		var a: float = h.rng.randf() * TAU
		at = ev.at + Vector3(cos(a), 0, sin(a)) * h.rng.randf_range(2.6, 5.6)
		if h.open_at(at) and (not ev.has("last") or EventStage.flat(at, ev.last) > (2.0 if ember else 3.4)):
			break
	if not ember:
		ev["last"] = at
	var nodes: Array = []
	var ring: MeshInstance3D
	if ember:
		ring = EventStage.warn(h, at, EMBER_R)
	else:   # a pillar stands in a blue ring, so the two never read alike
		ring = EventStage.safe_ring(h, at, MOTE_R)
		nodes.append(EventStage.beacon(h, at, EventStage.AETHER, 6.0))
	nodes.append(ring)
	if h.is_inside_tree():
		var light := MeshInstance3D.new()
		var col := Color(1.0, 0.4, 0.15) if ember else EventStage.AETHER
		if ember:
			var holder := Node3D.new()
			light.free()
			light = EventStage.deep(holder, &"boulder", Vector3.ZERO, 0.45)
			holder.remove_child(light)
			holder.free()
		else:
			var s := SphereMesh.new()
			s.radius = 0.22
			s.height = 0.44
			light.mesh = s
			light.material_override = EnvMaterials.flat(col, col, 2.2, 0.3)
		EventStage.fall(h, light, at, MOTE_FALL, col, Vector3(-1.5, 11, -2))
		Sfx.play("star_fall", at + Vector3(0, 4, 0), -10.0, 0.8 if ember else 1.3)
	ev.falling.append({"at": at, "t": 0.0, "ring": ring, "nodes": nodes, "ember": ember})


# --- The wager flame -----------------------------------------------------------------------------------

static func _wager(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := DungeonEventKit._prop(h, ev.at, "wager with the flame")
	var iron := EnvMaterials.flat(Color(0.2, 0.19, 0.2))
	DungeonEventKit._mesh(prop, DungeonEventKit._cyl(0.95, 0.5, 0.45), Vector3(0, 1.05, 0), iron)
	DungeonEventKit._mesh(prop, DungeonEventKit._cyl(0.18, 0.34, 0.85), Vector3(0, 0.42, 0), iron)
	for i in 7:
		var a := TAU * i / 7.0
		EventStage.deep(prop, &"boulder", Vector3(cos(a), -0.08, sin(a)) * 0.95, 0.24, a * 3.0)
	EventStage.solid(prop, 0.95, 1.3)
	var flame := Node3D.new()
	flame.position.y = 1.2
	prop.add_child(flame)
	for i in 5:   # tongues of fire
		var a := TAU * i / 5.0
		var r := 0.0 if i == 0 else 0.4
		var m := DungeonEventKit._mesh(flame, DungeonEventKit._cyl(0.0, 0.34 if i == 0 else 0.2, 1.3 if i == 0 else 0.8),
			Vector3(cos(a) * r, 0.6 if i == 0 else 0.36, sin(a) * r),
			EnvMaterials.flat(Color(1.0, 0.6, 0.2), Color(1.0, 0.5, 0.12), 2.0, 0.4))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pot := Node3D.new()   # the pot is a heap you can see grow
	pot.position = Vector3(0, 0, 1.5)
	prop.add_child(pot)
	for i in 26:
		var a := i * 2.4
		var r := 0.62 * sqrt(1.0 - i / 26.0)
		var c := DungeonEventKit._mesh(pot, DungeonEventKit._cyl(0.13, 0.13, 0.045), Vector3(cos(a) * r, 0.03 + 0.02 * i, sin(a) * r),
			EnvMaterials.flat(EventStage.GOLD, EventStage.GOLD, 0.35, 0.3, 0.8))
		c.rotation = Vector3(0.25 * sin(a), 0, 0.25 * cos(a))
	pot.visible = false
	prop.talk_range = 3.2
	ev["prop"] = prop
	ev["flame"] = flame
	ev["fire_light"] = EventStage.light(prop, Color(1.0, 0.6, 0.25), 2.0, 9.0, 2.2)
	ev["pot"] = pot
	ev["beaten"] = 0
	ev["fighting"] = false
	ev["round"] = []
	prop.used.connect(func(p): _wager_ask(h, ev, p))
	ev.text = "A flame burns here on its own and wants to bet. Every wave you beat raises the pot: take it, or feed the fire again."


static func _wager_ask(h: DungeonEvents, ev: Dictionary, p: PlayerController) -> void:
	if ev.done or ev.fighting:
		return
	var n: int = ev.beaten
	var opts: Array = []
	if n > 0:
		opts.append({"text": "Take the pot", "desc": "%d shards and %d gold" % [h.shards(POT_SHARDS[n - 1]), h.scaled(POT_GOLD[n - 1])],
			"action": func(): h.finish_event(ev, p)})
	opts.append({"text": "Feed the fire" if n == 0 else "Raise it",
		"desc": "Wave %d of %d. The pot becomes %d shards and %d gold%s" % [n + 1, POT_SHARDS.size(), h.shards(POT_SHARDS[n]),
			h.scaled(POT_GOLD[n]), ", and a hidden chest" if n == POT_SHARDS.size() - 1 else ""],
		"action": func(): wager_raise(h, ev)})
	h.choice_requested.emit("Wager Flame", "Every wave is harder than the last. What is in the pot waits for you.", opts)


## The next wave comes out of the fire.
static func wager_raise(h: DungeonEvents, ev: Dictionary) -> void:
	if ev.done or ev.fighting:
		return
	ev.fighting = true
	ev.prop.enabled = false
	ev.flame.scale = Vector3.ONE * (1.3 + 0.3 * ev.beaten)
	if h.is_inside_tree():
		Sfx.play("flame_take", ev.at + Vector3(0, 1.2, 0), 0.0, 1.0 - 0.1 * ev.beaten)
		WaveRing.pulse(h, ev.at, 1.0, 6.0, 0.6, Color(1.0, 0.55, 0.2), 0.4)
	# The last wave brings the Elite on every difficulty (Hard and up add theirs to each).
	ev.round = DungeonEventKit._wave(h, ev, foes(h).waves[ev.beaten], ev.at, 5.0)
	if ev.beaten == POT_SHARDS.size() - 1 and h.mode < Enums.Mode.HARD:
		var e := h.spawn_enemy(foes(h).elite, Enums.Variant.ELITE, ev.at + Vector3(0, 0, -5.0))
		if e:
			ev.round.append(e)


static func _wager_tick(h: DungeonEvents, ev: Dictionary) -> void:
	if not ev.fighting or not DungeonEventKit._all_down(ev.round):
		return
	ev.fighting = false
	ev.beaten += 1
	ev.pot.visible = true
	ev.pot.scale = Vector3.ONE * [0.6, 1.0, 1.5][ev.beaten - 1]
	ev.flame.scale = Vector3.ONE
	if h.is_inside_tree():
		RewardFx.burst(h, ev.at + Vector3(0, 0.6, 1.5), EventStage.GOLD, 24, 3.5, 0.8)
		Sfx.play("ember_lay", ev.at + Vector3(0, 1, 0), 0.0)
	if ev.beaten >= POT_SHARDS.size():
		h.finish_event(ev, h.nearest_player(ev.at))
		return
	ev.prop.enabled = true
	ev.prop.text = "take the pot, or raise it"
	h.say("The pot grows. Take it, or feed the flame again.")


# --- The bargain stone -----------------------------------------------------------------------------------

static func _altar(h: DungeonEvents, ev: Dictionary) -> void:
	var prop := DungeonEventKit._prop(h, ev.at, "hear the stone's bargain")
	EventStage.sky(prop, &"vein_crystal", Vector3(0, 0.55, -0.35), 0.6)
	var slab := EnvMaterials.flat(Color(0.23, 0.22, 0.26))
	DungeonEventKit._mesh(prop, DungeonEventKit._cyl(1.25, 1.45, 0.3), Vector3(0, 0.15, 0), slab)
	DungeonEventKit._mesh(prop, DungeonEventKit._cyl(0.85, 1.0, 0.4), Vector3(0, 0.5, 0), slab)
	EventStage.solid(prop, 1.2, 1.2)
	# Three offerings lie on the step: a red phial, an iron shackle, a heap of gold.
	DungeonEventKit._mesh(prop, DungeonEventKit._cyl(0.06, 0.13, 0.34), Vector3(-0.75, 0.47, 0.75), EnvMaterials.flat(Color(0.6, 0.05, 0.07), Color(0.7, 0.05, 0.05), 0.4, 0.2))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.2
	DungeonEventKit._mesh(prop, ring, Vector3(0, 0.36, 1.05), EnvMaterials.flat(Color(0.3, 0.3, 0.33)))
	for i in 6:
		DungeonEventKit._mesh(prop, DungeonEventKit._cyl(0.1, 0.1, 0.035), Vector3(0.75 + 0.1 * cos(i * 2.0), 0.32 + 0.03 * i, 0.75 + 0.1 * sin(i * 2.0)),
			EnvMaterials.flat(EventStage.GOLD, EventStage.GOLD, 0.35, 0.3, 0.8))
	for x: float in [-1.7, 1.7]:
		EventStage.deep(h, &"crook_lamp_lit", ev.at + Vector3(x, 0, -0.9), 0.8, 0.5 if x < 0 else -0.5)
	EventStage.light(prop, EventStage.AETHER, 1.4, 6.0, 1.8)
	prop.talk_range = 3.4
	ev["prop"] = prop
	ev["bargain"] = ""
	prop.used.connect(func(p): _altar_ask(h, ev, p))
	ev.text = "An old stone offers one bargain: your blood, your stride or your gold, each for something better."


static func _altar_ask(h: DungeonEvents, ev: Dictionary, p: PlayerController) -> void:
	if ev.done:
		return
	h.choice_requested.emit("Bargain Stone", "It takes one offering, and always pays.", [
		{"text": "Blood", "desc": "Lose %d%% of your health now. The stone gives a chest" % roundi(BLOOD_SHARE * 100),
			"action": func(): bargain(h, ev, p, "blood")},
		{"text": "Stride", "desc": "Limp until you leave (-15% move speed). The stone gives a hidden chest",
			"action": func(): bargain(h, ev, p, "stride")},
		{"text": "Gold", "desc": "Pay %d gold. The stone gives %d shards" % [OFFER_GOLD, h.shards(OFFER_SHARDS)],
			"action": func(): bargain(h, ev, p, "gold")}])


## Takes the price and finishes the event; false (nothing taken) when you can't pay it.
static func bargain(h: DungeonEvents, ev: Dictionary, p: PlayerController, what: String) -> bool:
	if ev.done or p == null:
		return false
	match what:
		"blood":
			p.hp = maxf(1.0, p.hp - p.max_hp * BLOOD_SHARE)   # it never kills
		"stride":
			p.statuses.add_lasting(&"injury")
		"gold":
			if p.progress.gold < OFFER_GOLD:
				h.say("The stone wants %d gold." % OFFER_GOLD)
				return false
			p.progress.gold -= OFFER_GOLD
	ev.bargain = what
	h.finish_event(ev, p)
	return true


static func _altar_pay(h: DungeonEvents, ev: Dictionary, _p: PlayerController) -> void:
	ev.prop.enabled = false
	var out: Vector3 = ev.at + Vector3(0, 0, 2.6)
	match ev.bargain:
		"blood":
			_chest(h, ev, out, "event")
			h.say("The stone drinks, and keeps its word.")
		"stride":
			_chest(h, ev, out, "hidden_chest")
			h.say("A cold ring closes on your ankle. The stone keeps its word.")
		"gold":
			h.event_reward.emit(h.shards(OFFER_SHARDS), 0, out + Vector3(0, 0.5, 0))
			h.say("The gold sinks into the stone. Shards rise in its place.")
	EventStage.payoff(h, ev.at, EventStage.AETHER, 1)


# --- The hungry skull -------------------------------------------------------------------------------------

static func _jaws(h: DungeonEvents, ev: Dictionary) -> void:
	var root := Node3D.new()
	root.position = ev.at
	h.add_child(root)
	var hinge := Node3D.new()   # the skull tips back on its neck to open
	hinge.position = Vector3(0, 0.1, -1.7)
	root.add_child(hinge)
	EventStage.deep(hinge, &"skull", Vector3(0, 0, 1.7), 1.25)
	EventStage.solid(root, 1.3, 2.4, Vector3(0, 0, -1.4))
	for x: float in [-1.5, 1.5]:
		EventStage.deep(root, &"boulder", Vector3(x, -0.1, -0.6), 0.6, x)
	var eyes := Node3D.new()
	hinge.add_child(eyes)
	ev["eyes"] = eyes
	EventStage.light(eyes, Color(1.0, 0.3, 0.15), 1.2, 4.0, 1.6)
	ev["jewels"] = []
	for i in JEWELS:
		var j := MeshInstance3D.new()
		j.mesh = DungeonEventKit._ball(0.17, 1.3)
		(j.mesh as SphereMesh).radial_segments = 6
		(j.mesh as SphereMesh).rings = 2
		j.material_override = EnvMaterials.flat(EventStage.GOLD, EventStage.GOLD, 1.3, 0.2, 0.3)
		j.position = Vector3((i - 1) * 0.45, 0.35, 1.0)
		root.add_child(j)
		ev.jewels.append(j)
	ev["hinge"] = hinge
	ev["reach_at"] = ev.at + Vector3(0, 0, 1.6)
	ev["ring"] = EventStage.warn(h, ev.reach_at, JAW_R)
	ev.ring.visible = false
	ev["safe"] = EventStage.safe_ring(h, ev.reach_at, JAW_R, EventStage.GOLD)
	ev["phase"] = "open"
	ev["t"] = 0.0
	ev["pull"] = 0.0
	ev["taken"] = 0
	ev.text = "A great skull lies here with three jewels in its throat. Reach in while it is open, and get out when the ground turns red."


static func _jaws_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	ev.t += delta
	var inside: Array = h.players_near(ev.reach_at, JAW_R)
	match ev.phase:
		"open":
			ev.hinge.rotation.x = lerpf(ev.hinge.rotation.x, -0.5, MoveFeel.smooth(8.0, delta))
			_jaw_pull(h, ev, inside, delta)
			# It only grows restless once somebody is in its mouth.
			if inside.is_empty() and ev.pull <= 0.0:
				ev.t = 0.0
			if ev.t >= JAW_OPEN:
				ev.phase = "warn"
				ev.t = 0.0
				ev.ring.visible = true
				ev.safe.visible = false
				if h.is_inside_tree():
					Sfx.play("mimic_breath", ev.at + Vector3(0, 1, 0), 2.0, 0.7)
		"warn":
			ev.hinge.rotation.x = -0.5 - 0.16 * ev.t / JAW_WARN + 0.02 * sin(ev.t * 50.0)
			EventStage.warn_to(ev.ring, ev.t / JAW_WARN)
			_jaw_pull(h, ev, inside, delta)   # greedy hands may stay to the last moment
			if ev.t >= JAW_WARN:
				ev.phase = "shut"
				ev.t = 0.0
				ev.pull = 0.0
				ev.hinge.rotation.x = 0.0
				ev.ring.visible = false
				EventStage.hurt(h, h.players(), ev.reach_at, JAW_R, JAW_SHARE, h.mode, Enums.Element.NEUTRAL)
				if h.is_inside_tree():
					Sfx.play("jaw_snap", ev.at + Vector3(0, 1, 0), 3.0, 0.75)
				EventStage.thud(h, ev.reach_at, JAW_R)
		"shut":
			if ev.t >= JAW_SHUT:
				ev.phase = "open"
				ev.t = 0.0
				ev.safe.visible = true
	for i in ev.jewels.size():
		ev.jewels[i].visible = i >= ev.taken and ev.phase != "shut"


static func _jaw_pull(h: DungeonEvents, ev: Dictionary, inside: Array, delta: float) -> void:
	if ev.taken >= JEWELS:
		return
	ev.pull = ev.pull + delta if not inside.is_empty() else 0.0
	EventStage.warn_to(ev.safe, ev.pull / JAW_PULL)
	if ev.pull < JAW_PULL:
		return
	ev.pull = 0.0
	ev.taken += 1
	h.event_reward.emit(h.shards(JEWEL_SHARDS), 0, ev.reach_at + Vector3(0, 0.8, 0.8))
	if h.is_inside_tree():
		RewardFx.burst(h, ev.reach_at + Vector3(0, 0.9, 0), EventStage.GOLD, 20, 3.6, 0.7)
		Sfx.play("star_node_charge", ev.reach_at + Vector3(0, 1, 0), 0.0, 1.0 + 0.15 * ev.taken)


# --- The bound champion ------------------------------------------------------------------------------------

static func _bound(h: DungeonEvents, ev: Dictionary) -> void:
	ev["chains"] = []
	ev["beams"] = []
	ev["broken"] = 0
	ev["loose"] = false
	ev["t"] = 0.0
	var iron := EnvMaterials.flat(Color(0.24, 0.23, 0.25), Color.BLACK, 0.0, 0.5, 0.6)
	for i in CHAINS:
		var a := TAU * i / CHAINS + PI / 2.0
		var at: Vector3 = ev.at + Vector3(cos(a), 0, sin(a)) * POST_R
		var post := StrikeProp.make(h, at, CHAIN_HITS, 0.75, "strike_metal")
		post.height = 2.2
		post.note = "chain broken"
		post.break_sound = "cable_snap"
		DungeonEventKit._mesh(post, DungeonEventKit._cyl(0.2, 0.34, 1.7), Vector3(0, 0.85, 0), iron)
		DungeonEventKit._mesh(post, DungeonEventKit._ball(0.24), Vector3(0, 1.75, 0), EnvMaterials.flat(EventStage.GOLD, EventStage.GOLD, 0.5, 0.3, 0.7))
		EventStage.deep(post, &"boulder", Vector3(0, -0.12, 0), 0.5, a)
		var links := Node3D.new()   # the chain: links from the post's head to its collar
		h.add_child(links)
		var from: Vector3 = at + Vector3(0, 1.5, 0)
		var to: Vector3 = ev.at + Vector3(cos(a) * 0.7, 1.1, sin(a) * 0.7)
		links.transform = Transform3D(Basis.looking_at(to - from), from)
		var n := 14
		for k in n:
			var link := TorusMesh.new()
			link.inner_radius = 0.07
			link.outer_radius = 0.13
			link.rings = 10
			link.ring_segments = 6
			var u := (k + 0.5) / n
			var m := DungeonEventKit._mesh(links, link, Vector3(0, -0.45 * sin(PI * u), -from.distance_to(to) * u), iron)
			m.scale = Vector3(1, 1, 1.5)
			m.rotation.z = PI * 0.5 * (k % 2)
		ev.chains.append(post)
		ev.beams.append(links)
		post.broken.connect(func(): _chain_broken(h, ev, i))
	var e := h.spawn_enemy(foes(h).elite, Enums.Variant.ELITE, ev.at)
	ev["champion"] = e
	ev["enemies"] = [e]
	if e:
		e.set_physics_process(false)   # held: it breathes, it does not act
		e.damaged.connect(func(_w, _r): _loose(h, ev))
	ev.text = "A champion hangs in three chains. Every chain you break pays and lets a little more of it out; break all three for the best of its hoard."


static func _chain_broken(h: DungeonEvents, ev: Dictionary, i: int) -> void:
	ev.broken += 1
	ev.t = 0.0
	ev.beams[i].visible = false
	h.event_reward.emit(h.shards(CHAIN_SHARDS), 0, ev.chains[i].position + Vector3(0, 0.6, 0))
	var e = ev.champion
	if is_instance_valid(e) and not e.is_dead() and ev.broken > 1:
		for t in [EliteTraits.Trait.HASTED, EliteTraits.Trait.SHIELDED, EliteTraits.Trait.FRENZIED]:
			if not e.traits.has(t):   # one more each time
				e.gain_trait(t)
				break
	if h.is_inside_tree():
		EventStage.thud(h, ev.chains[i].position, 1.2)
		WaveRing.pulse(h, ev.at, 0.8, 5.0, 0.6, Color(1.0, 0.35, 0.2), 0.3)
		Sfx.play("lion_roar", ev.at + Vector3(0, 1.5, 0), -6.0 + 3.0 * ev.broken)
	if ev.broken >= CHAINS:
		_loose(h, ev)
	elif not ev.loose:
		h.say("%d of %d chains gone. It strains at the rest!" % [ev.broken, CHAINS])


static func _loose(h: DungeonEvents, ev: Dictionary) -> void:
	if ev.loose:
		return
	ev.loose = true
	var e = ev.champion
	if is_instance_valid(e):
		e.set_physics_process(true)
	for b in ev.beams:
		b.visible = false
	for c in ev.chains:   # what is still standing holds nothing now
		c.live = false
	h.say("The champion is loose!")
	if h.is_inside_tree():
		Sfx.play("iron_burst", ev.at + Vector3(0, 1.2, 0), 1.0)
		EventStage.thud(h, ev.at, 2.4)


static func _bound_tick(h: DungeonEvents, ev: Dictionary, delta: float) -> void:
	if ev.loose or ev.broken == 0:
		return
	ev.t += delta
	if ev.t >= CHAIN_PATIENCE:
		_loose(h, ev)
