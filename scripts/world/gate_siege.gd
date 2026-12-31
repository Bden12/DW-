class_name GateSiege
extends Node3D
## The Gate Siege (GDD 19, step 8, the core): the Rotbloom chokes the Drowned Spire's gate until
## you hold the Wardheart (the gate's waystone) through every wave.
##
## Flow: touch the waystone (the Wardheart) â†’ a build breather â†’ waves. Each wave comes out of
## the Rotbloom's maws (SpawnStyle "swarm", with its tell) and the rot-touched creatures walk their
## lane to the Wardheart (Enemy.lane). One that gets there hits it and is gone (a leak). Clear
## every wave and the Rotbloom withers: `won`; the scene saves FLAG and the gate opens. Lose the
## Wardheart and it regrows: `lost`; touch the stone to try again at once.
## Wards (step 9): built on the plinths with sap (`build_ward`, `upgrade_ward`, `sell_ward`); they
## crumble when the siege is lost. Still to come: the heart wave, rewards and replays (step 10).

signal state_changed(state: State)
signal wave_started(n: int, total: int)
signal heart_leaked(amount: float)
signal won
signal lost
signal enemy_spawned(e: Enemy)
signal heart_risen(h: RotHeart)
signal cache_spawned(c: RotCache)
signal ward_built(i: int, w: Ward)
signal ward_upgraded(i: int, w: Ward)
signal ward_sold(i: int)
## Step 199: the next wave was called early at the Wardheart (`sap` paid for the seconds skipped).
signal called_early(sap: int)
## Step 199: the sap-swollen walker came out on `lane` / was slain before it leaked.
signal bounty_spawned(e: Enemy, lane: int)
signal bounty_slain(lane: int)
## The Wardheart offers its deals (`SiegeOffers`); one was taken.
signal offer_opened
signal deal_taken(id: StringName)

## The save flag (progress.quests_done) for Saltmere's siege: set on a win, and on every save that
## predates the siege (SaveService.from_dict).
const FLAG := &"siege_saltmere"
enum State { DORMANT, BREATHER, WAVE, HEART, WON, LOST }

const FIRST_BREATHER := 10.0
const BREATHER := 6.0   # step 199: was 8 (playtest: too slow); call it early at the stone
## Lanes pulse red this long before a wave comes out, so every route shows first.
const PULSE := 3.0
const HEART_MAX := 100.0
const START_SAP := 40
const POD_SAP := 15
## Share of the Wardheart's HP a walker takes when it leaks, by role (GDD 19: 5-15%).
const LEAK := {"swarm": 5.0, "skirmisher": 6.0, "emerger": 7.0, "ranged": 8.0, "caster": 8.0,
	"support": 8.0, "brute": 12.0, "commander": 15.0}
const SAP := {"swarm": 1, "skirmisher": 2, "emerger": 2, "ranged": 3, "caster": 3, "support": 3,
	"brute": 5, "commander": 6}
## Walkers are ground creatures of the region (flyers and rooted kinds come with the wards step).
## Wave 1 uses one lane only: teach, then combine (hazard rule 4). Lane 0 is the west maw, 1 the
## north-east one, 2 the south-east one.
const WAVES := [
	[{"lane": 0, "kind": "Gristlehop", "count": 4}],
	[{"lane": 0, "kind": "Gristlehop", "count": 3}, {"lane": 1, "kind": "Gristlehop", "count": 3}],
	[{"lane": 1, "kind": "Gristlehop", "count": 2}, {"lane": 1, "kind": "Rustcarapace", "count": 1},
		{"lane": 2, "kind": "Gristlehop", "count": 4}],
	[{"lane": 0, "kind": "Brinecrab Sentinel", "count": 1}, {"lane": 1, "kind": "Gristlehop", "count": 3},
		{"lane": 2, "kind": "Gristlehop", "count": 3}],
	[{"lane": 0, "kind": "Rustcarapace", "count": 1}, {"lane": 0, "kind": "Gristlehop", "count": 3},
		{"lane": 1, "kind": "Brinecrab Sentinel", "count": 1}, {"lane": 1, "kind": "Gristlehop", "count": 2},
		{"lane": 2, "kind": "Rustcarapace", "count": 1}, {"lane": 2, "kind": "Gristlehop", "count": 3}],
]
## Hard adds a wave (a heavier copy of the last) and walkers 20% faster (GDD 19).
const HARD_SPEED := 1.2
## P1: Very Hard walkers are faster still.
const VERY_HARD_SPEED := 1.35
const NIGHTMARE_SPEED := 1.5


static func walker_speed_mult(m: Enums.Mode) -> float:
	if m == Enums.Mode.NIGHTMARE:
		return NIGHTMARE_SPEED
	return VERY_HARD_SPEED if m == Enums.Mode.VERY_HARD else (HARD_SPEED if m >= Enums.Mode.HARD else 1.0)
## The Blight Siege (step 130, GDD 09 "The Blight Siege"): region 2's rules, all switched on by its RegionDef
## slot, so region 1's siege is untouched. The flooding lane: from this wave on, at each breather one lane is
## marked and floods (a toxic pool along the middle of it) while the wave lasts; no flood before it (teach, then combine).
const FLOOD_FIRST_WAVE := 3
const FLOOD_FROM := 0.25
const FLOOD_TO := 0.85
const FLOOD_SPACING := 5.5
const FLOOD_RADIUS := 3.0
## A walker that wades the flood is Venom: its leak costs this much more.
const VENOM_LEAK := 1.5
## The Bogmarshal wave: a burrowing column sinks at its maw, runs under the mud and surfaces this far down
## its lane (a share of its length), the ripples showing RIPPLE_WARN seconds before.
const BURROW_AT := 0.5
const BURROW_SPEED := 4.5
const RIPPLE_WARN := 1.5
## A Leechling column goes for a ward this close to it, instead of walking on.
const LEECH_REACH := 10.0
const ROT := Color(0.13, 0.19, 0.08)
const LANE_RED := Color(1.0, 0.25, 0.15)
const SAP_GLOW := Color(0.62, 0.92, 0.3)   # the sap pickups' green (Pickup)

var mode: Enums.Mode = Enums.Mode.NORMAL
var zone_min := 1
var zone_max := 6
## The player's level when the place was built (TestArena sets it through Difficulty.entry_level): what Hard
## and up scale to, so a level-up mid-trip never moves the enemies. 1 on Normal, whose bands stay fixed.
var entry_level := 1
## The siege slot of the region's RegionDef (step 122): the scene that builds the siege assigns
## these; the defaults are region 1's own constants. Lane counts are checked in `build`.
var waves: Array = WAVES
var phase_elites: Dictionary = PHASE_ELITE
var heart_kind: StringName = &"rotbloom"
var expected_lanes := 0
## Region 2 extras from the slot (step 130): the sap you start with, the flooding lane, the save flag.
var start_sap := START_SAP
var flood_lanes := false
## Step 230 (the Lockdown Siege, region 3): drop pods land walkers mid-lane (a wave entry with "pod": true) and
## each lane has a switch that raises a security fence across it.
var fences_on := false
var fences: Array[LaneFence] = []
var switches: Array[FenceSwitch] = []
var _drops: Array = []         # [{t, at, lane, kind, count, warned, ring}]
var pods_landed := 0
var fence_holds := 0           # walkers a fence has stopped (counted once each, for tests and the bot)
var flag: StringName = FLAG
var _flood_lane := -1          # the lane marked for (or flooded in) the coming wave
var _flood_pools: Array[FloorHazard] = []
var _flood_marks: Array[Node3D] = []
var _flooding := false
var _burrows: Array = []       # [{t, at, lane, kind, count, warned, ring}]
var rng := Sim.dice()
var layout: TileLayout
## How far from the heart its runners come up (its body is about 2 m wide).
const RUNNER_CLEARANCE := 5.0
var heart := Vector3.ZERO
var lanes: Array[SiegeLane] = []
var maws: Array[Vector3] = []
var plinths: Array[Vector3] = []
var plinth_nodes: Array[WardPlinth] = []
## Plinth index -> the Ward standing on it (step 9).
var wards := {}
## The scene supplies these: menu_open(title, items_fn, subtitle) and menu_close().
var menu_open := Callable()
var menu_close := Callable()
var offers := SiegeOffers.new(self)
var _offer_ring: MeshInstance3D
var state: State = State.DORMANT
## The Rotbloom's heart, the last stage (step 10); null before it rises.
var rot_heart: RotHeart
## How many times it has been won before (the scene sets it from the save): replays are harder and
## pay sapstones. `gate_open` stays true once it has been won, so a lost replay doesn't shut the door.
var wins_before := 0
var gate_open := false
## Leaks by lane this run, the caches grown at the maws on a win, and what the win paid:
## {stones: [rough, clear, radiant], first: bool, clean: Array[bool], leaks: int}.
var lane_leaks: Array[int] = []
## The lane behind the latest `heart_leaked` (-1: not a lane's doing, e.g. the heart's root). For the alert.
var last_leak_lane := -1
var caches: Array[RotCache] = []
var reward := {}
var _pod_cells: Array[Vector3] = []
var wave := 0
var heart_hp := HEART_MAX
var sap := 0
var walkers: Array[Enemy] = []
var leaks := 0
## Seconds left in the breather (or until the wave comes out).
var timer := 0.0
var _launched_t := 0.0
## Step 199: seconds until the next wave comes out while this one is still on the lanes (< 0: none
## queued). The lanes pulse meanwhile, as in a breather's last PULSE seconds.
var _queued := -1.0
## Lanes whose sap-swollen walker was slain before it leaked (their caches get the better table).
var bounty_lanes: Array[int] = []
var _runner_lane := 0
var _pods: Array[SapPod] = []
var _lane_pods: Array[SapPod] = []
var _lane_mats: Array[Material] = []
var _maw_nodes: Array[Node3D] = []
var _decor: Array[Node] = []
var _aura: MeshInstance3D
var _flash := 0.0
var _t := 0.0


## Builds the lanes, maws, plinths and pods from the field's map: `M` maws, '1'-'4' lanes, `P`
## plinths, `S` sap pods; the Wardheart stands at `heart_at`.
func _init() -> void:
	add_to_group("gate_siege")   # the map asks it for its marks


## What the map shows of the siege (step 416, GDD 19 "Shown on the map"): the Wardheart, the maws and the plinths, until
## it is won (and again in a replay). The map draws only what you have uncovered. Each: {kind, at} and, for a maw,
## `heart` (the heart has risen there), for a plinth `built` and `choked`, for the Wardheart `hit` (0..1, a leak's flash).
func map_marks() -> Array:
	var out := []
	if is_won():
		return out
	for i in plinths.size():
		var w := ward_at(i)
		out.append({"kind": "plinth", "at": _on_map(plinths[i]), "built": w != null, "choked": w != null and w.is_choked()})
	for i in maws.size():
		out.append({"kind": "maw", "at": _on_map(maws[i]), "heart": state == State.HEART and i == heart_maw()})
	out.append({"kind": "wardheart", "at": _on_map(heart), "hit": clampf(_flash / 0.6, 0.0, 1.0)})
	var h := target_heart()
	if h != null:
		out.append({"kind": "target", "at": _on_map(WorldPos.of(h))})
	if active() and offers.is_open():   # step 649: until it is taken or closes
		out.append({"kind": "offer", "at": _on_map(heart), "wave": offers.closes_at})
	return out


## The lanes as lines for the map, while their maws stand.
func map_lanes() -> Array:
	return [] if is_won() else lanes.map(func(l): return l.points.map(_on_map))


func _on_map(p: Vector3) -> Vector3:
	return to_global(p) if is_inside_tree() else p


func build(p_layout: TileLayout, heart_at: Vector3) -> void:
	layout = p_layout
	heart = heart_at
	var mcells := layout.find("M")
	for digit in "1234":
		var cells := layout.find(digit)
		if cells.is_empty():
			continue
		var maw := mcells[0]
		var best := 99
		for m in mcells:
			for c in cells:
				var d := maxi(absi(c.x - m.x), absi(c.y - m.y))
				if d < best:
					best = d
					maw = m
		lanes.append(SiegeLane.build(layout, digit, maw, heart))
		maws.append(layout.center_v(maw))
	if expected_lanes > 0 and lanes.size() != expected_lanes:
		push_error("GateSiege: the map has %d lanes, the region expects %d" % [lanes.size(), expected_lanes])
	for c in layout.find("P"):
		plinths.append(layout.center_v(c))
	_build_visuals()
	if fences_on:
		_build_fences()
	for c in layout.find("S"):
		_pod_cells.append(layout.center_v(c))
		_add_pod(layout.center_v(c), _pods)
	_build_aura()


## Replays add a wave each time (GDD 19), up to MAX_REPLAY_WAVES, on top of Hard's extra one.
const MAX_REPLAY_WAVES := 3
## Elite odds of a walker: 10% a replay, up to 50%.
const REPLAY_ELITE := 0.10


func replay_waves() -> int:
	return clampi(wins_before, 0, MAX_REPLAY_WAVES)


func total_waves() -> int:
	return waves.size() + (1 if mode >= Enums.Mode.HARD else 0) + replay_waves()


func elite_odds() -> float:
	return clampf(REPLAY_ELITE * wins_before, 0.0, 0.5)


## The waves as authored: the extra ones (Hard's, a replay's) repeat the last wave's lineup with one
## more of each per extra wave.
func wave_entries(n: int) -> Array:
	var i := clampi(n - 1, 0, waves.size() - 1)
	var out: Array = []
	for e in waves[i]:
		var c: Dictionary = (e as Dictionary).duplicate()
		if n > waves.size():
			c.count += n - waves.size()
		out.append(c)
	var extra := offers.extra_walkers(n)
	if extra > 0 and not out.is_empty():
		var big: Dictionary = out[0]
		for c in out:
			if c.count > big.count:
				big = c
		big.count += extra
	_add_extra(out)
	return out


## Step 570: the one more walker every wave brings (Tuning.EXTRA_BODIES.siege), in its largest group of regulars that walks the lane from
## its maw (else one that burrows or lands). The heart stage sends no waves of its own, so it gets none.
func _add_extra(entries: Array) -> void:
	var n := Tuning.extra_bodies(&"siege")
	var best: Dictionary = {}
	for walks in [true, false]:
		for e in entries:
			if (lanes.is_empty() or e.lane < lanes.size()) and Encounter.role(e.kind) not in ["commander", "underling", "mimic"] \
					and (not walks or not (e.get("burrow", false) or e.get("pod", false))) and (best.is_empty() or e.count > best.count):
				best = e
		if not best.is_empty():
			break
	if n > 0 and not best.is_empty():
		best.count += n
		best["extra"] = n


func is_won() -> bool:
	return state == State.WON


func active() -> bool:
	return state == State.BREATHER or state == State.WAVE or state == State.HEART


## The waystone's `before_attune`: true only once the siege is won. Touching it wakes the Rotbloom
## (or starts again after a loss).
func touch(_p: PlayerController) -> bool:
	if state == State.WON:
		return true
	if state == State.DORMANT or state == State.LOST:
		start()
	return false


## What the waystone's prompt says while the siege stands in the way.
func prompt_text() -> String:
	match state:
		State.DORMANT: return "wake the Wardheart"
		State.LOST: return "wake the Wardheart again"
	return ""


## A replay (GDD 19): the Rotbloom regrows, the maws and lanes and pods come back, the wards you built
## stay standing, and the siege starts again one notch harder (`wins_before` waves, elites).
func start_replay() -> bool:
	if not (gate_open and (state == State.WON or state == State.LOST)):
		return false
	_restore_visuals()
	start(true)
	return true


func can_replay() -> bool:
	return gate_open and (state == State.WON or state == State.LOST)


func _restore_visuals() -> void:
	for m in _maw_nodes:
		m.visible = true
		m.scale = Vector3.ONE
	for n in _decor:
		if n is Node3D and n.is_in_group("siege_lane"):
			n.visible = true
	for p in _pods + _lane_pods:
		if is_instance_valid(p):
			p.queue_free()
	_pods.clear()
	_lane_pods.clear()
	for at in _pod_cells:
		_add_pod(at, _pods)


func _clear_caches() -> void:
	for c in caches:
		if is_instance_valid(c):
			c.queue_free()
	caches.clear()


func start(keep_wards: bool = false) -> void:
	_clear_walkers()
	_clear_flood()
	_clear_heart()
	_clear_caches()
	if not keep_wards:
		clear_wards()
	lane_leaks.clear()
	for i in lanes.size():
		lane_leaks.append(0)
	reward = {}
	bounty_lanes.clear()
	_queued = -1.0
	offers.clear()
	offers.rng.seed = hash(rng.state)   # read, not rolled: the siege's own dice stay as they were
	heart_hp = HEART_MAX
	sap = start_sap
	wave = 0
	leaks = 0
	timer = FIRST_BREATHER
	_set_state(State.BREATHER)


## Marks it won already (a save that has FLAG): the rot is gone from the first frame.
func apply_won() -> void:
	_clear_walkers()
	gate_open = true
	_set_state(State.WON)
	for m in _maw_nodes:
		m.visible = false
	for n in _decor:
		if n is Node3D and n.is_in_group("siege_lane"):
			n.visible = false
	for p in _pods:
		if is_instance_valid(p):
			p.queue_free()
	_pods.clear()
	if _aura:
		_aura.visible = false


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_lane_pulse = maxf(_lane_pulse - delta, 0.0)
	_animate_lanes()
	_tick_wards(delta)
	if _aura:
		_aura.visible = active()
		var m := _aura.material_override as StandardMaterial3D
		m.emission_energy_multiplier = 0.8 + 0.3 * sin(_t * 2.0) + _flash * 4.0
	if _offer_ring:
		_offer_ring.visible = active() and offers.is_open()
		_offer_ring.rotation = Vector3(0.3, _t * 1.6, 0.0)
	match state:
		State.BREATHER:
			timer -= delta
			if timer <= 0.0:
				_launch(wave + 1)
		State.WAVE:
			_launched_t += delta
			walkers = walkers.filter(func(e): return is_instance_valid(e) and not e.is_dead())
			_tick_burrows(delta)
			_tick_drops(delta)
			_tick_walkers()
			var clear := _launched_t > 1.0 and walkers.is_empty() and not _emerging()
			if _queued >= 0.0:
				_queued -= delta
				if _queued <= 0.0:
					_queued = -1.0
					_launch(wave + 1)
			elif clear:
				_wave_done()
			elif wave < total_waves() and _launched_t >= wave_gap():
				_queue_next(PULSE)
		State.HEART:
			walkers = walkers.filter(func(e): return is_instance_valid(e) and not e.is_dead())
			_tick_walkers()


func _emerging() -> bool:
	if not _burrows.is_empty() or not _drops.is_empty():
		return true
	if not is_inside_tree():
		return false
	for s in get_tree().get_nodes_in_group("emerging"):
		if s.room == &"siege":
			return true
	return false


## Seconds after a wave comes out until the next is queued.
func wave_gap() -> float:
	return Tuning.SIEGE_WAVE_OVERLAP + offers.wave_delay()


## The next wave comes out in `seconds` while this one is still on the lanes (step 199): the flood
## lane is marked and the lanes pulse, as at the end of a breather.
func _queue_next(seconds: float) -> void:
	_queued = seconds
	_drain_flood()
	_mark_flood(wave + 1)


## True when the next wave can be called early at the Wardheart: in a breather before its lanes
## pulse, or mid-wave before the next is queued (never past the last wave).
func can_call_early() -> bool:
	if state == State.BREATHER:
		return timer > PULSE + 0.5
	if state == State.WAVE:
		return _queued < 0.0 and wave < total_waves() and _launched_t > 1.0
	return false


## The sap a call now would pay: a share of the seconds it skips, capped.
func call_early_sap() -> int:
	var skipped := 0.0
	if state == State.BREATHER:
		skipped = timer - PULSE
	elif state == State.WAVE:
		skipped = wave_gap() - _launched_t
	return clampi(floori(maxf(skipped, 0.0) * Tuning.SIEGE_CALL_SAP_PER_S), 0, Tuning.SIEGE_CALL_SAP_MAX)


## The Wardheart's early call (GDD 19, step 199): the next wave's lanes pulse now and it comes out
## PULSE s later (never without its warning), and the skipped seconds pay sap.
func call_early() -> bool:
	if not can_call_early():
		return false
	var n := call_early_sap()
	add_sap(n)
	if state == State.BREATHER:
		timer = PULSE
	else:
		_queue_next(PULSE)
	called_early.emit(n)
	return true


## Using the Wardheart mid-siege: its offer's page while one is open (the call is a row there), else the early call.
func use_stone() -> bool:
	if active() and offers.is_open() and menu_open.is_valid():
		menu_open.call("The Wardheart's offer", offer_items, "One deal, until the siege ends")
		return true
	return call_early()


func take_offer(id: StringName) -> bool:
	if not active() or not offers.take(id):
		return false
	for e in walkers:
		if is_instance_valid(e):
			e.hunted = offers.hunter()
	_play("plinth_upgrade", heart)
	deal_taken.emit(id)
	return true


## The offer page's rows: the deals, the early call when there is one to make, and a way out.
func offer_items() -> Array:
	var items: Array = []
	var shut := func() -> void:
		if menu_close.is_valid():
			menu_close.call()
	for id in offers.options:
		var deal: StringName = id
		items.append({"text": SiegeOffers.deal_name(deal), "desc": "Boon: %s\n\nDrawback: %s" % [offers.boon_text(deal), offers.price_text(deal)],
			"action": func():
				take_offer(deal)
				shut.call()})
	if can_call_early():
		var n := call_early_sap()
		items.append({"text": "Call the next wave now" + ("  ·  +%d sap" % n if n > 0 else ""),
			"desc": "The offer stays open until wave %d comes out." % offers.closes_at,
			"action": func():
				call_early()
				shut.call()})
	items.append({"text": "Leave it", "desc": "The offer stays open until wave %d comes out." % offers.closes_at,
		"action": func(): shut.call()})
	return items


## The waystone's prompt while an offer is open or a call is possible, else "".
func call_text() -> String:
	if active() and offers.is_open():
		return "hear the Wardheart's offer"
	if not can_call_early():
		return ""
	var n := call_early_sap()
	return "call the next wave now" + (" (+%d sap)" % n if n > 0 else "")


func _wave_done() -> void:
	if wave >= total_waves():
		_start_heart()
		return
	timer = BREATHER + offers.wave_delay()
	_drain_flood()
	_mark_flood(wave + 1)
	_set_state(State.BREATHER)
	_grow_lane_pods()


## The last stage (GDD 19, step 10): the heart rises at the largest maw (the one with the longest
## lane) and keeps sending runners down the lanes until it dies.
func blight() -> bool:
	return heart_kind == &"blightheart"


## Region 3's Door Core (step 230): the station's security core, `RotHeart.core`.
func core() -> bool:
	return heart_kind == &"doorcore"


## Whether this siege needs two built wards for the bot to hold (the leeches and the pods' walkers).
func wants_bot_wards() -> bool:
	return blight() or core()


## "The Blightheart" or "The Rotbloom heart", for the HUD and the messages.
func heart_name() -> String:
	if core():
		return "THE DOOR CORE"
	return "THE BLIGHTHEART" if blight() else "THE ROTBLOOM HEART"


## Step 500: the last stage's order, in each region's words: the banner when the heart rises, and the line that stays.
func order_banner() -> String:
	if core():
		return "ATTACK THE DOOR CORE"
	return "ATTACK THE BLIGHTHEART" if blight() else "ATTACK THE ROTBLOOM"


func order_text() -> String:
	if core():
		return "Attack the Door Core: break its capacitors, then strike its open side"
	if blight():
		return "Attack the Blightheart: burst its venom sacs, then strike its bare side"
	return "Attack the Rotbloom: break its spore sacs, then strike its bare side"


## The heart to go and hit, while it stands.
func target_heart() -> RotHeart:
	return rot_heart if state == State.HEART and is_instance_valid(rot_heart) and not rot_heart.is_dead() else null


func heart_maw() -> int:
	var best := 0
	for i in lanes.size():
		if lanes[i].length > lanes[best].length:
			best = i
	return best


## Open ground the heart needs all round it (step 574): room to walk to each of its sides, and for the root that sweeps.
const HEART_ROOM := 6.0
const HEART_WALK := 14        # it rises at most this far from its maw


## Where the heart rises: the nearest spot to its maw with open floor all round. Two of the three maws stand against a wall
## or in a corner, where a third or more of the ground round the heart could not be stood on.
func heart_spot() -> Vector3:
	var maw := maws[heart_maw()]
	if layout == null:
		return maw
	var best := maw
	var most := _open_round(maw)
	var near := 0.0
	for x in range(-HEART_WALK, HEART_WALK + 1):
		for z in range(-HEART_WALK, HEART_WALK + 1):
			var off := Vector3(x, 0, z)
			if off.length() > HEART_WALK or (most == 32 and off.length() >= near):
				continue
			var c := layout.cell_of(maw + off)
			if not layout.is_floor(c.x, c.y):
				continue
			var n := _open_round(maw + off)
			if n > most or (n == most and off.length() < near):
				most = n
				near = off.length()
				best = maw + off
	return best


## Where lane `i` brings up walkers in the heart's stage: at its maw, or further down where the heart is in the way.
func _clear_start(i: int) -> Vector3:
	if not is_instance_valid(rot_heart):
		return maws[i]
	var d := 0.0
	while d < lanes[i].length * 0.5 and _flat_dist(lanes[i].point_at(d), rot_heart.position) < RUNNER_CLEARANCE:
		d += 1.0
	return maws[i] if d == 0.0 else lanes[i].point_at(d)


## How many of the 32 points round `p` (at a blade's distance and at HEART_ROOM) are open floor clear of the plinths.
func _open_round(p: Vector3) -> int:
	var n := 0
	for k in 32:
		var a := TAU * k / 16.0
		var q := p + Vector3(cos(a), 0, sin(a)) * (HEART_ROOM if k < 16 else 3.8)
		var c := layout.cell_of(q)
		if layout.is_floor(c.x, c.y) and not plinths.any(func(w): return _flat_dist(w, q) < 1.6):
			n += 1
	return n


func _start_heart() -> void:
	_clear_drops()
	_set_state(State.HEART)
	_runner_lane = 0
	var i := heart_maw()
	var h := RotHeart.new()
	h.blight = blight()
	h.core = core()
	var lv := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	h.hp_deal = offers.heart_hp()
	h.setup(heart_spot(), lv, mode, rng.randi() | 1)
	h.send_runners = _send_runners
	h.siege = self
	_heart_phase = 1
	h.died.connect(_on_heart_died)
	add_child(h)
	rot_heart = h
	heart_risen.emit(h)


## A pack of runners from the next lane (the heart's order).
func _send_runners(count: int) -> void:
	if state != State.HEART or lanes.is_empty():
		return
	var lane_i := _runner_lane % lanes.size()
	_runner_lane += 1
	var lv := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	var maker := _maker("Gristlehop", lanes[lane_i], lv)
	# The heart stands on its lane's maw: runners that came up inside its body were pushed through
	# the floor and fell for ever. There they come up a few metres down the lane instead.
	var at := _clear_start(lane_i)
	SpawnStyle.start(self, "swarm", at, maker, count, &"siege")


func _on_heart_died(_who: Combatant) -> void:
	if state == State.HEART:
		_win()


func _clear_heart() -> void:
	_heart_phase = 1
	_lane_pulse = 0.0
	for w in wards.values():
		if is_instance_valid(w):
			w.clear_choke()
	if is_instance_valid(rot_heart):
		rot_heart.cleanup()
		for s in rot_heart.sacs:
			if is_instance_valid(s):
				s.remove_from_group("enemies")
				s.queue_free()
		rot_heart.remove_from_group("enemies")
		rot_heart.queue_free()
	rot_heart = null


func _launch(n: int) -> void:
	wave = n
	_launched_t = 0.0
	var lv := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	for entry in wave_entries(n):
		var lane_i: int = entry.lane
		if lane_i >= lanes.size():
			continue
		if entry.get("burrow", false):
			_sink_column(lane_i, entry)
			continue
		if entry.get("pod", false):
			_schedule_drop(lane_i, entry)
			continue
		var maker := _maker(entry.kind, lanes[lane_i], lv)
		_column(SpawnStyle.start(self, "swarm", maws[lane_i], maker, entry.count, &"siege"))
	var prize_lane := -1
	if n == bounty_wave():
		prize_lane = _send_bounty(n, lv)
	if offers.prize_wave(n):
		_send_bounty(n, lv, prize_lane)
	_start_flood()
	for p in _lane_pods:
		if is_instance_valid(p):
			p.queue_free()
	_lane_pods.clear()
	var offered := offers.on_wave(n, total_waves())
	_set_state(State.WAVE)
	wave_started.emit(n, total_waves())
	if offered:
		_play("siege_offer", heart)
		offer_opened.emit()


## A lane's group comes out as a column: one every 0.6-1.2 s (Tuning), each gap jittered. A wave is
## still over only when every owed member is out and dead (`SpawnStyle.owed` keeps `_emerging` true).
func _column(s: SpawnStyle) -> SpawnStyle:
	s.stream_gap = rng.randf_range(Tuning.SIEGE_STAGGER_MIN, Tuning.SIEGE_STAGGER_MAX)
	s.stream_jitter = Tuning.SIEGE_STAGGER_JITTER
	s.stream_rng = rng
	return s


## `from_wave`: the wave it belongs to (a column that surfaces or lands late may come out in the next one).
func _maker(kind: String, lane: SiegeLane, lv: int, forced := -1, from_at := Vector3.INF, from_wave := -1) -> Callable:
	var n := from_wave if from_wave > 0 else wave
	return func(at: Vector3) -> Enemy:
		var e := SliceContent.make_enemy(kind)
		var variant := Enums.Variant.ELITE if rng.randf() < elite_odds() + offers.extra_elites(n) else Enums.Variant.NORMAL
		if forced >= 0:
			variant = forced as Enums.Variant
		e.setup(kind, lv, variant, rng.randi() | 1, mode, 0)
		e.can_leash = false
		e.lane = lane
		e.lane_i = 1
		if from_at != Vector3.INF:   # surfaced mid-lane: on to the next point down
			e.lane_i = mini(lane.nearest_index(from_at) + 1, lane.points.size() - 1)
		e.lane_leak = _on_leak
		e.move_speed *= offers.walker_speed(n)
		e.hunted = offers.hunter()
		if offers.bites(&"golden_lanes", n):
			e.gain_trait(EliteTraits.Trait.SHIELDED)
		add_child(e)
		var on_floor := floor_point(at)
		e.global_position = Vector3(on_floor.x, maxf(at.y, 0.1), on_floor.z)
		e.make_rot()
		e.died.connect(_on_walker_died)
		walkers.append(e)
		enemy_spawned.emit(e)
		return e


## The wave that carries the sap-swollen walker: halfway (wave 3 of 5 or 6).
func bounty_wave() -> int:
	@warning_ignore("integer_division")
	return (total_waves() + 1) / 2


## The mid-siege target (step 199; GDD 19): one forced Elite of the wave's biggest walking group,
## glowing with sap, at the back of its lane's column. Slay it before it leaks for a pile of sap
## and the better cache on its lane.
## Returns its lane (-1 if none could come); `not_lane` is left out when another lane has walkers this wave.
func _send_bounty(n: int, lv: int, not_lane := -1) -> int:
	var best: Dictionary = {}
	var elsewhere := wave_entries(n).any(func(e): return e.lane != not_lane and e.lane < lanes.size() and e.kind != "Leechling" and not e.get("burrow", false))
	for entry in wave_entries(n):
		if entry.get("burrow", false) or entry.kind == "Leechling" or entry.lane >= lanes.size():
			continue
		if entry.lane == not_lane and elsewhere:
			continue
		if best.is_empty() or entry.count > best.count:
			best = entry
	if best.is_empty():
		return -1
	var li: int = best.lane
	var base := _maker(best.kind, lanes[li], lv, Enums.Variant.ELITE)
	var maker := func(at: Vector3) -> Enemy:
		var e: Enemy = base.call(at)
		_mark_bounty(e, li)
		e.set_meta(&"bounty_leak", offers.prize_leak(n))
		return e
	_column(SpawnStyle.start(self, "swarm", maws[li], maker, 1, &"siege"))
	return li


func _mark_bounty(e: Enemy, li: int) -> void:
	e.set_meta(&"bounty", li)
	var orb := MeshInstance3D.new()
	orb.mesh = SiegeKit.mesh("sap_pod/drop")
	if orb.mesh == null:
		var m := SphereMesh.new()
		m.radius = 0.28
		m.height = 0.56
		orb.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = SAP_GLOW
		mat.emission_enabled = true
		mat.emission = SAP_GLOW
		mat.emission_energy_multiplier = 2.0
		orb.material_override = mat
	orb.position = Vector3(0, 2.4, 0)
	orb.name = "SapOrb"
	e.add_child(orb)
	bounty_spawned.emit(e, li)


func _on_walker_died(who: Combatant) -> void:
	var e := who as Enemy
	if e.has_meta(&"bounty"):
		var li: int = e.get_meta(&"bounty")
		if not bounty_lanes.has(li):
			bounty_lanes.append(li)
		bounty_slain.emit(li)
		var prize := offers.sap(Tuning.SIEGE_BOUNTY_SAP)
		Pickup.spawn(self, WorldPos.of(e), Pickup.Kind.SAP, prize, {}, func(_p) -> bool:
			add_sap(prize)
			return true, rng)
	var n := offers.sap(int(SAP.get(Encounter.role(e.kind), 2)))
	Pickup.spawn(self, WorldPos.of(e), Pickup.Kind.SAP, n, {}, func(_p) -> bool:
		add_sap(n)
		return true, rng)


func add_sap(n: int) -> void:
	sap += n


## A walker reached the Wardheart: it hits it and is gone.
func _on_leak(e: Enemy) -> void:
	if state != State.WAVE and state != State.HEART:
		return
	var amount: float = LEAK.get(Encounter.role(e.kind), 6.0)
	if e.has_meta(&"venom"):
		amount *= VENOM_LEAK
	amount *= float(e.get_meta(&"bounty_leak", 1.0))
	leaks += 1
	var li := lanes.find(e.lane)
	if li >= 0 and li < lane_leaks.size():
		lane_leaks[li] += 1
	_damage_heart(amount, li)


## On Normal the last stage can't lose the siege (step 574, owner: failing there "would be annoying"): while the heart
## stands, the Wardheart never falls below this. From Hard up it still can. The waves keep their risk on every mode.
const LAST_STAGE_FLOOR := 10.0


func _damage_heart(amount: float, lane: int = -1) -> void:
	last_leak_lane = lane
	var floor_hp := minf(heart_hp, LAST_STAGE_FLOOR) if state == State.HEART and mode == Enums.Mode.NORMAL else 0.0
	heart_hp = maxf(heart_hp - amount, floor_hp)
	_flash = 0.6
	heart_leaked.emit(amount)
	if heart_hp <= 0.0 and state != State.LOST:
		_lose()


# --- The final heart's reach into the siege (step 75) ---------------------------------------------

## The elites the heart sends at each phase change (phase -> kind), down the lane farthest from you.
const PHASE_ELITE := {2: "Rustcarapace", 3: "Brinecrab Sentinel"}
var _heart_phase := 1
var _lane_pulse := 0.0


## The heart took a root on the Wardheart itself (not a walker's leak: no lane is blamed).
func strike_wardheart(amount: float) -> void:
	if state == State.HEART:
		_damage_heart(amount)


## The heart entered phase `p`: the lanes burn brighter and an elite comes down the lane farthest
## from the player.
func heart_phase(p: int) -> void:
	_heart_phase = p
	var kind: String = phase_elites.get(p, "")
	if kind == "" or lanes.is_empty() or state != State.HEART:
		return
	var from := Vector3.ZERO
	if is_inside_tree():
		for pl in get_tree().get_nodes_in_group("players"):
			from = (pl as Node3D).global_position
			break
	var best := 0
	var bd := -1.0
	for i in lanes.size():
		var d := Vector2(maws[i].x - from.x, maws[i].z - from.z).length()
		if d > bd:
			bd = d
			best = i
	var lv := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	var at := _clear_start(best)
	SpawnStyle.start(self, "swarm", at, _maker(kind, lanes[best], lv, Enums.Variant.ELITE), 1, &"siege")


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The built ward nearest `p`, or null.
func nearest_ward_pos(p: Vector3) -> Variant:
	var best: Variant = null
	var bd := INF
	for i in wards.keys():
		var w := ward_at(i)
		if w == null:
			continue
		var at := WorldPos.of(w)
		var d := Vector2(at.x - p.x, at.z - p.z).length()
		if d < bd:
			bd = d
			best = at
	return best


## Where the built wards stand (the places a seed pod can be sown).
func ward_spots() -> Array:
	var out: Array = []
	for i in wards.keys():
		var w := ward_at(i)
		if w:
			out.append(WorldPos.of(w))
	return out


## Chokes every ward within `radius` of `p`; returns how many.
func choke_wards_near(p: Vector3, radius: float, seconds: float) -> int:
	var n := 0
	for i in wards.keys():
		var w := ward_at(i)
		if w and _flat_dist(WorldPos.of(w), p) <= radius:
			w.choke(offers.choke_time(seconds))
			n += 1
	return n


## A cut Leech Tether lets the ward it was draining go.
func free_wards_near(p: Vector3, radius: float) -> void:
	for i in wards.keys():
		var w := ward_at(i)
		if w and _flat_dist(WorldPos.of(w), p) <= radius:
			w.clear_choke()


## True when a working (unchoked, attacking) ward reaches some point of lane `i`.
func lane_held(i: int) -> bool:
	if i < 0 or i >= lanes.size():
		return false
	for k in wards.keys():
		var w := ward_at(k)
		if w == null or w.is_choked() or not WardDef.attacks(w.id):
			continue
		var d := 0.0
		while d <= lanes[i].length:
			var q := lanes[i].point_at(d)
			if Vector2(q.x - w.global_position.x, q.z - w.global_position.z).length() <= w.reach():
				return true
			d += 2.0
	return false


## The Rot Tide lands: each lane no working ward holds hits the Wardheart for `cost`.
func resolve_tide(cost: float) -> void:
	if state != State.HEART:
		return
	for i in lanes.size():
		if lane_held(i):
			ImpactFx.burst(self, lanes[i].point_at(maxf(lanes[i].length - 3.0, 0.0)) + Vector3(0, 0.8, 0),
				Vector3.UP, Color(0.6, 0.85, 1.0), 10)
		else:
			_damage_heart(cost, i)
			if state != State.HEART:
				return


## Every lane glows red for `seconds` (the Rot Tide's tell).
func pulse_lanes(seconds: float) -> void:
	_lane_pulse = seconds


func _lose() -> void:
	_clear_walkers()
	_clear_flood()
	_clear_heart()
	clear_wards()
	offers.clear()
	if is_inside_tree():
		for s in get_tree().get_nodes_in_group("emerging"):
			if s.room == &"siege":
				s.remove_from_group("emerging")
				s.queue_free()
	_set_state(State.LOST)
	lost.emit()


func _win() -> void:
	_clear_walkers()
	_clear_flood()
	if is_inside_tree():
		for s in get_tree().get_nodes_in_group("emerging"):
			if s.room == &"siege":
				s.remove_from_group("emerging")
				s.queue_free()
	_pay_out()
	offers.clear()
	gate_open = true
	_set_state(State.WON)
	for p in _pods + _lane_pods:
		if is_instance_valid(p):
			p.queue_free()
	_pods.clear()
	_lane_pods.clear()
	for m in _maw_nodes:
		if not is_inside_tree():
			m.hide()
			continue
		var tw := create_tween()
		tw.tween_property(m, "scale", Vector3(1, 0.02, 1), 3.0)
		tw.tween_callback(m.hide)
	for n in _decor:
		if n is Node3D and n.is_in_group("siege_lane"):
			n.visible = false
	won.emit()


## What a win pays (GDD 19): leftover sap as sapstones (the first win always gives one, a replay at
## least `wins_before` Rough ones), and a rot cache grown at each maw: richer where that lane never
## leaked. The scene hands the stones out and rolls the caches' loot.
func _pay_out() -> void:
	var stones := Sapstones.from_sap(sap)
	var first := wins_before == 0
	if first and stones[0] + stones[1] + stones[2] == 0:
		stones[0] = 1
	if not first:
		stones[0] += mini(wins_before, MAX_REPLAY_WAVES)
	var clean: Array = []
	for i in lanes.size():
		clean.append((i < lane_leaks.size() and lane_leaks[i] == 0) or bounty_lanes.has(i) or offers.has(&"golden_lanes"))
	reward = {"stones": stones, "first": first, "clean": clean, "leaks": leaks}
	_clear_caches()
	for i in lanes.size():
		var c := RotCache.new()
		c.lab = core()
		c.lane_i = i
		c.clean = clean[i]
		var toward := heart - maws[i]
		toward.y = 0.0
		c.position = maws[i] + toward.normalized() * 3.8
		add_child(c)
		caches.append(c)
		cache_spawned.emit(c)
		_play("cache_grow", c.position)


func _clear_walkers() -> void:
	_clear_burrows()
	_clear_drops()
	_reset_fences()
	for e in walkers:
		if is_instance_valid(e):
			e.remove_from_group("enemies")
			e.queue_free()
	walkers.clear()



# --- Region 2: the flooding lane, burrowing columns, leeches (step 130) --------------------------------

## At a breather, marks the lane that will flood in wave `n` (never the same one twice running; none
## before FLOOD_FIRST_WAVE or when the region has no flood).
func _mark_flood(n: int) -> void:
	_clear_marks()
	if not flood_lanes or n < FLOOD_FIRST_WAVE or n > total_waves() or lanes.is_empty():
		_flood_lane = -1
		return
	var pick := rng.randi() % lanes.size()
	if pick == _flood_lane:
		pick = (pick + 1) % lanes.size()
	_flood_lane = pick
	for at in flood_points(pick):
		var m := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = FLOOD_RADIUS
		bm.bottom_radius = FLOOD_RADIUS
		bm.height = 0.04
		m.mesh = bm
		m.material_override = EnvMaterials.flat(Color(0.16, 0.12, 0.2, 1.0), Color(0.55, 0.3, 0.85), 0.9)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = at + Vector3(0, 0.07, 0)
		add_child(m)
		_flood_marks.append(m)


## Where lane `i` floods: a pool every FLOOD_SPACING m along the middle of it.
func flood_points(i: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var l := lanes[i]
	var d := l.length * FLOOD_FROM
	while d <= l.length * FLOOD_TO:
		out.append(l.point_at(d))
		d += FLOOD_SPACING
	return out


func flooded_lane() -> int:
	return _flood_lane if _flooding else -1


func _start_flood() -> void:
	if _flood_lane < 0 or _flooding:
		return
	_clear_marks()
	_flooding = true
	for at in flood_points(_flood_lane):
		var h := FloorHazard.toxic_pool(at, FLOOD_RADIUS, 0.0, mode)
		h.position.y = 0.0
		add_child(h)
		_flood_pools.append(h)


## The wave is over: the flood sinks away.
func _drain_flood() -> void:
	_flooding = false
	for h in _flood_pools:
		if is_instance_valid(h):
			h.set_active(false)
			if is_inside_tree():
				var tw := create_tween()
				tw.tween_property(h, "scale", Vector3(0.05, 1.0, 0.05), 0.8)
				tw.tween_callback(h.queue_free)
			else:
				h.queue_free()
	_flood_pools.clear()


func _clear_marks() -> void:
	for m in _flood_marks:
		if is_instance_valid(m):
			m.queue_free()
	_flood_marks.clear()


func _clear_flood() -> void:
	for h in _flood_pools:
		if is_instance_valid(h):
			h.queue_free()
	_flood_pools.clear()
	_clear_marks()
	_flooding = false
	_flood_lane = -1


## The Bogmarshal wave: this entry's column sinks at its maw, runs under the mud and comes up halfway
## down its lane, ripples marking the spot RIPPLE_WARN s before.
func _sink_column(lane_i: int, entry: Dictionary) -> void:
	var l := lanes[lane_i]
	var at := l.point_at(l.length * BURROW_AT)
	var run := l.length * BURROW_AT / (BURROW_SPEED * walker_speed_mult(mode))
	_burrows.append({"t": maxf(run, RIPPLE_WARN + 0.5), "at": at, "lane": lane_i, "kind": entry.kind,
		"count": entry.count, "warned": false, "ring": null, "wave": wave})


func _tick_burrows(delta: float) -> void:
	var lv := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	for b in _burrows.duplicate():
		b.t -= delta
		if not b.warned and b.t <= RIPPLE_WARN:
			b.warned = true
			b.ring = _ripple(b.at)
		if b.t <= 0.0:
			_burrows.erase(b)
			if is_instance_valid(b.ring):
				b.ring.queue_free()
			var maker := _maker(b.kind, lanes[b.lane], lv, -1, b.at, b.wave)
			_column(SpawnStyle.start(self, "swarm", b.at, maker, b.count, &"siege"))


## Mud ripples on the lane where a burrowing column will surface (not a hit zone: mud-coloured rings).
func _ripple(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at + Vector3(0, 0.08, 0)
	for k in 3:
		var m := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9 + 0.8 * k
		tm.outer_radius = 1.05 + 0.8 * k
		m.mesh = tm
		m.material_override = EnvMaterials.flat(Color(0.26, 0.22, 0.12), Color(0.5, 0.42, 0.18), 0.6)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	add_child(n)
	if is_inside_tree():
		var tw := n.create_tween().set_loops(3)
		tw.tween_property(n, "scale", Vector3(1.4, 1.0, 1.4), 0.5)
		tw.tween_property(n, "scale", Vector3.ONE, 0.5)
	return n


func _clear_burrows() -> void:
	for b in _burrows:
		if is_instance_valid(b.ring):
			b.ring.queue_free()
	_burrows.clear()


## Every frame of a wave: walkers on the flooded lane that wade it turn Venom; Leechlings in reach of a
## ward leave their lane to latch onto it (the player shakes them off by hitting them).
func _tick_walkers() -> void:
	for e in walkers:
		if not is_instance_valid(e) or e.is_dead():
			continue
		if not fences.is_empty() and e.lane != null:
			_hold_at_fence(e)
		if _flooding and _flood_lane >= 0 and e.lane == lanes[_flood_lane] and not e.has_meta(&"venom"):
			for at in flood_points(_flood_lane):
				if Vector2(at.x - e.global_position.x, at.z - e.global_position.z).length() <= FLOOD_RADIUS:
					e.set_meta(&"venom", true)
					e.apply_status(Enums.Status.POISON, 0.0, false)
					break
		if e.kind == "Leechling" and e.lane != null and not e.is_latched() and e.latch_goal == null:
			var w := _ward_near(e.global_position, LEECH_REACH)
			if w != null:
				e.lane = null
				e.latch_onto(w)


## The built ward nearest `p` within `reach` that a leech can still sit on, or null.
func _ward_near(p: Vector3, reach: float) -> Ward:
	var best: Ward = null
	var bd := reach
	for i in wards.keys():
		var w := ward_at(i)
		if w == null or not Latch.has_room(w):
			continue
		var d := Vector2(w.global_position.x - p.x, w.global_position.z - p.z).length()
		if d < bd:
			bd = d
			best = w
	return best


# --- Visuals -----------------------------------------------------------------------------------

func _build_visuals() -> void:
	for l in lanes:
		if SiegeKit.use_art:
			_build_root_lane(l)
			continue
		var mat := EnvMaterials.flat(Color(0.2, 0.08, 0.06), SignalPalette.get_color("lane"), 0.2)
		mat = mat.duplicate()
		_lane_mats.append(mat)
		for i in range(1, l.points.size()):
			var a := l.points[i - 1]
			var b := l.points[i]
			var seg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var len2 := Vector2(b.x - a.x, b.z - a.z).length()
			bm.size = Vector3(0.9, 0.04, len2 + 0.4)
			seg.mesh = bm
			seg.material_override = mat
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.position = (a + b) * 0.5 + Vector3(0, 0.05, 0)
			seg.rotation.y = atan2(b.x - a.x, b.z - a.z)
			seg.add_to_group("siege_lane")
			add_child(seg)
			_decor.append(seg)
	for at in maws:
		_maw_nodes.append(_build_maw(at))
	for i in plinths.size():
		var pl := WardPlinth.new()
		pl.siege = self
		pl.index = i
		pl.position = plinths[i]
		add_child(pl)
		plinth_nodes.append(pl)


## How far each side of its line a root-lane's glow reaches (looks only: walkers follow the line).
const LANE_HALF := 0.85


## One lane as a single ribbon of braided roots (step 414), mitred at its corners.
func _build_root_lane(l: SiegeLane) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(SiegeKit.LANE_SHADER)
	mat.set_shader_parameter(&"lane_color", SignalPalette.get_color("lane"))
	if core():
		mat.set_shader_parameter(&"cables", 1.0)
		mat.set_shader_parameter(&"root_color", LabKit.STEEL)
	mat.render_priority = -1   # telegraphs draw over it
	_lane_mats.append(mat)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var along := 0.0
	var n := l.points.size()
	for i in n:
		var p := l.points[i]
		var into := _flat_dir(l.points[maxi(i - 1, 0)], l.points[maxi(i, 1)])
		var out := _flat_dir(l.points[mini(i, n - 2)], l.points[mini(i + 1, n - 1)])
		var mid := (into + out).normalized() if (into + out).length() > 0.1 else out
		var side := Vector3(-mid.z, 0.0, mid.x) * LANE_HALF / maxf(mid.dot(out), 0.5)
		if i > 0:
			along += p.distance_to(l.points[i - 1])
		for s in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(along, s))
			st.add_vertex(p + side * s + Vector3(0, 0.06, 0))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_to_group("siege_lane")
	add_child(m)
	_decor.append(m)


static func _flat_dir(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()


func _set_lane_glow(i: int, energy: float) -> void:
	if _lane_mats[i] is ShaderMaterial:
		(_lane_mats[i] as ShaderMaterial).set_shader_parameter(&"energy", energy)
	else:
		(_lane_mats[i] as StandardMaterial3D).emission_energy_multiplier = energy


## The Rotbloom's palette here: region 2's Blight is violet.
## In region 3 the station's own machines stand in for the Rotbloom.
func rot_tint() -> Color:
	return SiegeKit.VENOM if blight() else SiegeKit.ROT


## A Rotbloom maw: a fleshy pod with a glowing throat and writhing roots, low and wide (region 3: a floor hatch
## forced from below).
func _build_maw(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var model := SiegeKit.place(root, "lab_hatch/maw" if core() else "rot_maw/maw", rot_tint())
	if model != null:
		model.rotation.y = 2.4 * _maw_nodes.size()   # no two stand alike
		_maw_light(root)
		add_child(root)
		return root
	var skin := EnvMaterials.flat(ROT, Color(0.2, 0.3, 0.05), 0.15, 0.7)
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.7
	sm.height = 2.2
	body.mesh = sm
	body.material_override = skin
	body.position.y = 0.3
	root.add_child(body)
	var mouth := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.1
	mouth.mesh = cm
	mouth.material_override = EnvMaterials.flat(Color(0.5, 0.12, 0.05), Color(1.0, 0.35, 0.1), 2.0)
	mouth.position.y = 1.15
	root.add_child(mouth)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var root_m := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.1
		rm.bottom_radius = 0.28
		rm.height = 2.2
		root_m.mesh = rm
		root_m.material_override = skin
		root_m.position = Vector3(cos(a), 0.4, sin(a)) * 1.9
		root_m.rotation = Vector3(sin(a) * 1.1, 0, -cos(a) * 1.1)
		root.add_child(root_m)
	_maw_light(root)
	add_child(root)
	return root


func _maw_light(root: Node3D) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.4, 0.2)
	light.light_energy = 1.2
	light.omni_range = 6.0
	light.position.y = 1.8
	root.add_child(light)


# --- Wards (step 9) ----------------------------------------------------------------------------

## The ward on plinth `i`, or null.
func ward_at(i: int) -> Ward:
	var w = wards.get(i)
	return w if is_instance_valid(w) else null


func can_build() -> bool:
	return active()


func ward_count() -> int:
	var n := 0
	for i in wards:
		if ward_at(i) != null:
			n += 1
	return n


## A sound at t (siege-local), only when the siege is in the tree.
func _play(sound: String, at: Vector3) -> void:
	if is_inside_tree():
		Sfx.play(sound, to_global(at) + Vector3(0, 1.0, 0), -3.0, 1.0)


## Stands a new tier-1 ward on plinth `i`. Returns "" or why it could not.
func build_ward(i: int, id: StringName) -> String:
	if not can_build():
		return "The Rotbloom is not awake."
	if i < 0 or i >= plinths.size() or not WardDef.has(id):
		return "No plinth there."
	if ward_at(i) != null:
		return "A ward stands here."
	var cost := offers.ward_cost(1)
	if sap < cost:
		return "Not enough sap (%d)." % cost
	sap -= cost
	var w := Ward.new()
	w.id = id
	w.lab = core()
	w.rng.seed = rng.randi()
	w.position = plinths[i] + Vector3(0, 0.25, 0)
	add_child(w)
	wards[i] = w
	ward_built.emit(i, w)
	_play("plinth_build", w.position)
	return ""


## Takes the ward on plinth `i` up one tier. Tier 3 needs a fork (&"rime" and so on).
func upgrade_ward(i: int, fork: StringName = &"") -> String:
	var w := ward_at(i)
	if w == null:
		return "Nothing stands here."
	if w.tier >= 3:
		return "Fully grown."
	var next := w.tier + 1
	if next == 3 and not WardDef.forks(w.id).has(fork):
		return "Choose a fork."
	var cost := offers.ward_cost(next)
	if sap < cost:
		return "Not enough sap (%d)." % cost
	sap -= cost
	w.set_level(next, fork)
	ward_upgraded.emit(i, w)
	_play("plinth_upgrade", w.position)
	return ""


## Sells the ward for half of everything spent on it.
func sell_ward(i: int) -> String:
	var w := ward_at(i)
	if w == null:
		return "Nothing stands here."
	sap += offers.sell_value(w.tier)
	wards.erase(i)
	_play("plinth_sell", w.position)
	w.queue_free()
	ward_sold.emit(i)
	return ""


## Every ward crumbles back to its plinth (a lost siege, or a fresh start).
func clear_wards() -> void:
	for i in wards.keys():
		var w := ward_at(i)
		if w:
			w.queue_free()
	wards.clear()


func plinth_prompt(i: int) -> String:
	if not can_build():
		return "wake the Wardheart to build" if state != State.WON else ""
	var w := ward_at(i)
	return "build a ward" if w == null else "%s" % w.ward_name()


## The plinth's choices for the menu: {text, desc, action}. `say(text)` reports a result.
func plinth_items(i: int, say: Callable = Callable()) -> Array:
	var items: Array = []
	var w := ward_at(i)
	var done := func(msg: String) -> void:
		if menu_close.is_valid():
			menu_close.call()
		if say.is_valid():
			say.call(msg if msg != "" else "")
	if w == null:
		for id in WardDef.ORDER:
			var ward_id: StringName = id
			var d: Dictionary = WardDef.DATA[ward_id]
			items.append({"text": "%s  ·  %d sap" % [d.name, offers.ward_cost(1)], "desc": d.desc,
				"action": func(): done.call(build_ward(i, ward_id))})
	else:
		if w.tier == 2:
			for fk in WardDef.forks(w.id):
				var fork_id: StringName = fk
				var f: Dictionary = WardDef.forks(w.id)[fork_id]
				items.append({"text": "Tier 3 · %s  ·  %d sap" % [f.name, offers.ward_cost(3)], "desc": f.desc,
					"action": func(): done.call(upgrade_ward(i, fork_id))})
		elif w.tier < 2:
			items.append({"text": "Upgrade to tier %d  ·  %d sap" % [w.tier + 1, offers.ward_cost(w.tier + 1)],
				"desc": WardDef.DATA[w.id].desc, "action": func(): done.call(upgrade_ward(i))})
		items.append({"text": "Sell  ·  +%d sap" % offers.sell_value(w.tier),
			"desc": "Thrifty Roots: a ward you let go gives nothing back." if offers.has(&"thrifty") else "Half of what it cost.",
			"action": func(): done.call(sell_ward(i))})
	items.append({"text": "Leave it", "desc": "", "action": func(): done.call("")})
	return items


## Interacting with plinth `i`: opens the choice menu (the scene supplies `menu_open`).
func open_plinth(i: int, p: PlayerController) -> void:
	if not can_build():
		if p:
			p.popup_text("The Wardheart sleeps", Color(0.62, 0.8, 1.0))
		return
	if not menu_open.is_valid():
		return
	var w := ward_at(i)
	var title := "Ward plinth" if w == null else w.ward_name()
	var say := func(msg: String) -> void:
		if msg != "" and p:
			p.popup_text(msg, Color(1.0, 0.82, 0.4))
	menu_open.call(title, func(): return plinth_items(i, say), "Sap: %d" % sap)


## What the wards can hit: the live walkers and, in the heart stage, the heart and its sacs (at a
## fraction of the damage).
func ward_targets() -> Array:
	# A plain Array on purpose: filter() on the typed walkers keeps its Array[Enemy] type, and the
	# heart (a Combatant) and its sacs could not then be appended (Godot 4.4 crash at the heart wave).
	var targets: Array = []
	for e in walkers:
		if is_instance_valid(e) and not e.is_dead():
			targets.append(e)
	if state == State.HEART and is_instance_valid(rot_heart) and not rot_heart.is_dead():
		targets.append(rot_heart)
		for sac in rot_heart.sacs:
			if is_instance_valid(sac) and not sac.is_dead():
				targets.append(sac)
	return targets


## Beacons lift the wards near them; the range ring shows while a player stands at a plinth.
func _tick_wards(delta: float) -> void:
	var live: Array[Ward] = []
	for i in wards.keys():
		var w := ward_at(i)
		if w == null:
			wards.erase(i)
		else:
			live.append(w)
			w.boost = {"power": 1.0, "range": 1.0, "rate": 1.0}
	for b in live:
		if b.id != &"beacon":
			continue
		var s := b.stats()
		for w in live:
			if w == b:
				continue
			if Vector2(w.position.x - b.position.x, w.position.z - b.position.z).length() <= float(s.range):
				w.boost.power = maxf(w.boost.power, float(s.power))
				w.boost.range = maxf(w.boost.range, float(s.nrange))
				w.boost.rate = minf(w.boost.rate, float(s.nrate))
	for w in live:
		w.boost.power *= offers.ward_power()
		w.boost.range *= offers.ward_range()
	var targets := ward_targets()
	var players: Array = []
	if is_inside_tree():
		players = get_tree().get_nodes_in_group("players")
	for w in live:
		w.tick(delta, targets)
		var near := false
		for p in players:
			if Vector2(p.global_position.x - w.global_position.x, p.global_position.z - w.global_position.z).length() < 3.2:
				near = true
		w.show_range(near)


## A blue ring under the Wardheart while the siege is on; it flares white on a leak.
func _build_aura() -> void:
	_aura = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 3.0
	_aura.mesh = tm
	_aura.material_override = EnvMaterials.flat(Color(0.3, 0.65, 1.0), Color(0.4, 0.75, 1.0), 1.0).duplicate()
	_aura.position = heart + Vector3(0, 0.15, 0)
	_aura.visible = false
	add_child(_aura)
	# A second, tilted ring turns round the stone while it has an offer.
	_offer_ring = MeshInstance3D.new()
	var om := TorusMesh.new()
	om.inner_radius = 1.75
	om.outer_radius = 1.87
	_offer_ring.mesh = om
	_offer_ring.material_override = EnvMaterials.flat(Color(0.6, 0.85, 1.0), Color(0.6, 0.88, 1.0), 2.2)
	_offer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_offer_ring.position = heart + Vector3(0, 2.6, 0)
	_offer_ring.visible = false
	add_child(_offer_ring)


func _animate_lanes() -> void:
	var up := 0.0
	if state == State.BREATHER:
		# Every route of the coming wave shows before anything moves (the last PULSE seconds
		# pulse fast).
		up = 1.0 if timer <= PULSE else 0.55
	elif state == State.WAVE and _queued >= 0.0:
		up = 1.0   # step 199: the next wave is queued over this one; its routes pulse fast
	elif state == State.WAVE or state == State.HEART:
		up = 0.45
	var fast := (state == State.BREATHER and timer <= PULSE) or (state == State.WAVE and _queued >= 0.0)
	var shown := up * (0.7 + 0.3 * sin(_t * (9.0 if fast else 3.0)))
	for i in _lane_mats.size():
		var use := state == State.WAVE or state == State.BREATHER or state == State.HEART
		var in_next := state == State.HEART
		if state == State.HEART:
			var tide := 1.6 + 1.5 * sin(_t * 12.0) if _lane_pulse > 0.0 else 1.0
			_set_lane_glow(i, shown * 2.2 * (1.0 + 0.3 * (_heart_phase - 1)) * maxf(tide, 1.0))
			continue
		for e in wave_entries(wave + 1 if state == State.BREATHER else wave):
			if e.lane == i:
				in_next = true
		if state == State.WAVE and _queued >= 0.0:
			for e in wave_entries(wave + 1):
				if e.lane == i:
					in_next = true
		_set_lane_glow(i, shown * 2.2 if in_next and use else 0.15)


func _add_pod(at: Vector3, into: Array[SapPod]) -> void:
	var pod := SapPod.new()
	pod.amount = POD_SAP
	pod.lab = core()
	pod.position = at
	pod.on_gather = func(n: int) -> void: add_sap(n)
	add_child(pod)
	into.append(pod)


## One pod beside each lane, between waves (breaking them pays, GDD 19).
func _grow_lane_pods() -> void:
	for l in lanes:
		var mid := l.point_at(l.length * 0.5)
		_add_pod(mid + Vector3(2.8, 0, 0), _lane_pods)


# --- HUD ---------------------------------------------------------------------------------------

func heart_fraction() -> float:
	return heart_hp / HEART_MAX


## "WAVE 2 / 5", or the breather's count ("NEXT WAVE IN 9 S").
func status_text() -> String:
	match state:
		State.BREATHER:
			return "WAVE %d / %d  ·  STARTS IN %d S" % [wave + 1, total_waves(), ceili(maxf(timer, 0.0))]
		State.WAVE:
			if _queued >= 0.0:
				return "WAVE %d / %d  ·  NEXT IN %d S%s" % [wave, total_waves(), ceili(_queued), _replay_tag()]
			if wave < total_waves():
				return "WAVE %d / %d  ·  NEXT IN %d S%s" % [wave, total_waves(),
					ceili(maxf(wave_gap() - _launched_t, 0.0) + PULSE), _replay_tag()]
			return "WAVE %d / %d%s" % [wave, total_waves(), _replay_tag()]
		State.HEART:
			return "%s%s" % [heart_name(), _replay_tag()]
	return ""


func _replay_tag() -> String:
	return "" if wins_before == 0 else "  ·  REPLAY %d" % wins_before


## What the next wave brings, by lane: "LANE 1: 4 Gristlehop  ·  LANE 2: ...".
func next_wave_text() -> String:
	if state == State.HEART:
		if not is_instance_valid(rot_heart):
			return ""
		if rot_heart.is_open():
			return ("IT IS ROOTED" if rot_heart.is_rooted else "IT IS OPEN") + "  ·  STRIKE ITS BARE SIDE  ·  MIND THE %s" % ("CABLE" if core() else "ROOT")
		var part := "CAPACITOR" if core() else ("VENOM SAC" if blight() else "SPORE SAC")
		return "PHASE %d  ·  BREAK THE %d %s%s  ·  FILL ITS BREAK GAUGE" % [rot_heart.phase,
			rot_heart.sacs_left(), part, "" if rot_heart.sacs_left() == 1 else "S"]
	var n := wave + 1 if state == State.BREATHER else wave + 1
	if n > total_waves():
		return ""
	var by_lane := {}
	for e in wave_entries(n):
		by_lane[e.lane] = by_lane.get(e.lane, []) + ["%d %s" % [e.count, e.kind]]
	var parts: Array[String] = []
	for k in by_lane:
		parts.append("LANE %d: %s" % [int(k) + 1, ", ".join(by_lane[k])])
	var flood := ""
	if flood_lanes and _flood_lane >= 0 and state == State.BREATHER:
		flood = "  ·  LANE %d FLOODS" % (_flood_lane + 1)
	return ("NEXT  ·  " if state == State.WAVE else "") + "  ·  ".join(parts) + flood


# --- Region 3: the Lockdown Siege's drop pods and lane fences (step 230) ----------------------------------

## Where on its lane a pod lands (a share of the lane's length), how long the landing is marked, and how long
## after the wave comes out it falls.
const POD_AT := 0.6
const POD_WARN := 1.5
const POD_DELAY := 7.0
const POD_RADIUS := 3.2
## Where a lane's fence stands (a share of its length: ahead of the pods' landing spot).
const FENCE_AT := 0.4


## A wave entry with "pod": true falls from the sky mid-lane POD_DELAY s after the wave starts.
## `p` moved onto open floor: a point whose cell is a wall (or hugs one) goes to the nearest floor
## cell, kept a margin off the cell edge so nothing spawns on a wall top. The map text is the floor
## truth here (the siege fields carry no navmesh).
func floor_point(p: Vector3) -> Vector3:
	if layout == null:
		return p
	var c := layout.nearest_floor(p)
	var ctr := layout.center_v(c)
	var half := TileLayout.CELL * 0.5 - 0.5
	return Vector3(ctr.x + clampf(p.x - ctr.x, -half, half), p.y, ctr.z + clampf(p.z - ctr.z, -half, half))


func _schedule_drop(lane_i: int, entry: Dictionary) -> void:
	var l := lanes[lane_i]
	_drops.append({"t": POD_DELAY, "at": floor_point(l.point_at(l.length * POD_AT)), "lane": lane_i, "kind": entry.kind,
		"count": entry.count, "warned": false, "ring": null, "pod": null, "wave": wave})


func _tick_drops(delta: float) -> void:
	var lv := Difficulty.enemy_level(zone_min, zone_max, entry_level, mode)
	for d in _drops.duplicate():
		d.t -= delta
		if not d.warned and d.t <= POD_WARN:
			d.warned = true
			d.ring = AttackTelegraph.circle(self, d.at, POD_RADIUS, maxf(d.t, 0.1), AttackTelegraph.SPAWN)
			d.pod = _pod_mesh(d.at)
			_play("drop_fall", d.at)
		if d.t <= 0.0:
			_drops.erase(d)
			pods_landed += 1
			_play("drop_land", d.at)
			if is_instance_valid(d.pod):
				d.pod.position.y = 0.0
				_open_pod(d.pod)
				var pod: Node3D = d.pod
				if is_inside_tree():
					var pod_ref: WeakRef = weakref(pod)
					get_tree().create_timer(6.0).timeout.connect(func():
						var pd = pod_ref.get_ref()
						if pd != null:
							pd.queue_free())
				else:
					pod.queue_free()
			ImpactFx.burst(self, d.at + Vector3(0, 0.5, 0), Vector3.UP, Color(1.0, 0.75, 0.3), 14)
			var maker := _maker(d.kind, lanes[d.lane], lv, -1, d.at, d.wave)
			_column(SpawnStyle.start(self, "swarm", d.at, maker, d.count, &"siege"))


## The pod itself: a squat alloy capsule that drops in from above while its landing is marked.
func _pod_mesh(at: Vector3) -> Node3D:
	var n := Node3D.new()
	if SiegeKit.place(n, "drop_pod/pod") == null:
		var m := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 1.3
		cm.height = 3.0
		m.mesh = cm
		m.material_override = EnvMaterials.flat(Color(0.3, 0.36, 0.33), Color(1.0, 0.72, 0.25), 0.4)
		m.position.y = 1.5
		n.add_child(m)
	n.position = at + Vector3(0, 30.0, 0)
	add_child(n)
	if is_inside_tree():
		var tw := n.create_tween()
		tw.tween_property(n, "position:y", at.y, POD_WARN).set_ease(Tween.EASE_IN)
	return n


## Down: its hull plates are thrown open.
func _open_pod(pod: Node3D) -> void:
	var shut := pod.get_node_or_null(^"pod") as MeshInstance3D
	if shut != null:
		shut.mesh = SiegeKit.mesh("drop_pod/open")


func _clear_drops() -> void:
	for d in _drops:
		if is_instance_valid(d.ring):
			d.ring.queue_free()
		if is_instance_valid(d.pod):
			d.pod.queue_free()
	_drops.clear()


## One fence per lane, `FENCE_AT` along it, and the nearest `X` cell's switch beside it.
func _build_fences() -> void:
	var wcells := layout.find("X")
	for i in lanes.size():
		var l := lanes[i]
		var at := l.point_at(l.length * FENCE_AT)
		var f := LaneFence.new()
		f.setup(i, at, l.point_at(l.length * FENCE_AT + 1.0) - l.point_at(l.length * FENCE_AT - 1.0))
		add_child(f)
		fences.append(f)
		var best := Vector3.ZERO
		var best_d := INF
		for c in wcells:
			var p := layout.center_v(c)
			var d := Vector2(p.x - at.x, p.z - at.z).length()
			if d < best_d:
				best_d = d
				best = p
		if wcells.is_empty():
			best = at + Vector3(4.0, 0, 0)
		var sw := FenceSwitch.new()
		sw.fence = f
		sw.position = best
		add_child(sw)
		switches.append(sw)


func _reset_fences() -> void:
	for f in fences:
		if is_instance_valid(f):
			f.reset()


## A walker that reaches a raised fence stands in front of it until it drops (never hurt: D3).
func _hold_at_fence(e: Enemy) -> void:
	for f in fences:
		if f.lane_i < lanes.size() and e.lane == lanes[f.lane_i] and f.holds(e.global_position):
			if e.lane_hold <= 0.0 and not e.has_meta(&"fence_held"):
				e.set_meta(&"fence_held", true)
				fence_holds += 1
			e.lane_hold = 0.25
			return
