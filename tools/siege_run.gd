extends "res://tools/balance_run.gd"
## Siege readout (step 429, GDD 19 "Siege measurements"): plays one region's siege with a BuildStages build and prints one
## "SIEGE " JSON line per run; `python tools/siege_report.py <logs>` turns them into tables.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/siege_run.gd -- --region <saltmere|gloamfen|aetherworks> --at siege
##        --stage <key>[:thin|:strong] [--lv N] [--wards spend|none|stock] [--tries 3] [--bot hold|chase] [--rejoin] [--heart-hp 2.5] [--siege-lv 8] [--trace]
## `--offer <deal>` (step 471): the bot takes that deal (SiegeOffers.ORDER) at the first offer where it is worth anything, on the table or not;
## without it no deal is taken. `--forks`: once every plinth is tier 2, leftover sap buys tier 3 (each ward's first fork).
## `--at field` plays the region's route first (to read the level a player arrives with).
## The bot (`--bot hold`, the default): stands by the Wardheart, takes the walker closest to it once it is within HOLD m, gathers sap
## pods and pickups while nothing is near. `--bot chase` is the smoke bot, which runs out to the lanes and is caught by whatever it
## meets there: it lets whole columns past, so don't judge leaks by it. Both walk at the player's real speed (the smoke bot's 0.18 m
## a frame is 10.8 m/s), swing without pause, never dodge and can't be knocked out; the damage is worked out for the skilled player too (balance_run). `--wards spend` (default): sap goes
## into wards the moment it is there, nearest plinths to the Wardheart first, then tier 2 (built from anywhere: no walk to the plinth).
## `--rejoin` was the trial of the lane fix now in the game (step 437, `SiegeLane.rejoin_index`); `jams` counts walkers standing still.
## Times are game seconds. A wave's `len` runs to the next wave's start (the heart's rise for the last), `clear` to its own last walker.

const FIGHT_CAP := 2400.0
const HOLD := 16.0        # a walker this close to the Wardheart is fought
const GATHER := 30.0      # a pod this close to it is worth the walk...
const ALERT := 30.0       # ...while every walker is further out than this
const STILL := 7.0        # seconds without a step on the lane that count as a jam (not fenced, latched or fighting)
const CLEAR := 70.0       # the packs this close were beaten on the way in (`--at siege` skips the way in)

var _tries: Array = []
var _try := {}
var _seg := ""            # w1..w8, h1..h3
var _tagged: Array = []   # [walker, wave]
var _choked := {}         # ward instance id -> choked last frame
var _won_at := -1.0
var _bot_wards := "spend"
var _max_tries := 3
var _arrival_lv := 0
var _traced := -1
var _bot := "hold"
var _still := {}   # walker instance id -> [seconds without a step, where, jam counted, furthest lane point]
var _wedge_t := 0.0
var _wedge_at := Vector3.INF
var _unwedged := 0
var _offer := &""
var _forks := false
var _came := {}   # walker instance id -> [when it came out, how close it has come to the Wardheart]


func _initialize() -> void:
	_hard_done = true   # no Hard run after this
	if _flag_value("--wards") != "":
		_bot_wards = _flag_value("--wards")
	if _flag_value("--bot") != "":
		_bot = _flag_value("--bot")
	_offer = StringName(_flag_value("--offer"))
	assert(_offer == &"" or SiegeOffers.ORDER.has(_offer), "no such deal")
	_forks = OS.get_cmdline_user_args().has("--forks")
	if _flag_value("--tries") != "":
		_max_tries = int(_flag_value("--tries"))
	super()


func _max_seconds() -> float:
	return FIGHT_CAP


func _siege_spends(sg: GateSiege) -> bool:
	match _bot_wards:
		"none": return false
		"stock": return super(sg)
	return sg.state == GateSiege.State.BREATHER or sg.state == GateSiege.State.WAVE


func _field_phase(player: PlayerController) -> void:
	var sg: GateSiege = _field.siege
	if _bot != "hold" or not (sg.state == GateSiege.State.WAVE or sg.state == GateSiege.State.BREATHER):
		super(player)
		return
	siege_total = sg.total_waves()
	_siege_upkeep(sg)
	var first: Enemy = null
	for e in sg.walkers:
		if is_instance_valid(e) and not e.is_dead() and not e.buried \
				and (first == null or _flat_dist(e.global_position, sg.heart) < _flat_dist(first.global_position, sg.heart)):
			first = e
	var off := INF if first == null else _flat_dist(first.global_position, sg.heart)
	if off <= HOLD or (first != null and _still.get(first.get_instance_id(), [0.0])[0] > STILL and off < INF):   # or it has stopped: go to it
		_fight(player, first)
		return
	if off > ALERT:
		var pod: SapPod = null
		for p in sg._pods + sg._lane_pods:
			if is_instance_valid(p) and not p.gathered and _flat_dist(p.global_position, sg.heart) <= GATHER \
					and (pod == null or _flat_dist(p.global_position, player.global_position) < _flat_dist(pod.global_position, player.global_position)):
				pod = p
		if pod != null:
			if _flat_dist(pod.global_position, player.global_position) <= pod.talk_range:
				pod.interact(player)
			else:
				_walk_to(player, pod.global_position)
			return
	var post := sg.heart + Vector3(0, 0, 2.2)
	if first != null:   # towards the next one, a few metres out
		var d := first.global_position - sg.heart
		d.y = 0.0
		post = sg.heart + d.normalized() * 4.0
	if _flat_dist(player.global_position, post) > 1.0:
		_walk_to(player, post)


## The smoke bot's shopping, at the price the deals make it, and tier 3 with `--forks`.
func _siege_upkeep(sg: GateSiege) -> void:
	super(sg)
	if not _siege_spends(sg):
		return
	for i in sg.plinths.size():   # Thrifty Roots: what the smoke bot thinks it can't pay for
		var w := sg.ward_at(i)
		if w != null and w.tier < 2 and sg.sap >= sg.offers.ward_cost(2):
			sg.upgrade_ward(i)
	if not _forks or range(sg.plinths.size()).any(func(i): return sg.ward_at(i) == null or sg.ward_at(i).tier < 2):
		return
	for i in sg.plinths.size():
		var w := sg.ward_at(i)
		if w.tier == 2 and sg.sap >= sg.offers.ward_cost(3):
			sg.upgrade_ward(i, WardDef.forks(w.id).keys()[0])


func _take_offer(sg: GateSiege) -> void:
	if _offer == &"" or _try.is_empty() or _try.has("deal") or not sg.offers.is_open() or not sg.offers.useful(_offer):
		return
	if not sg.offers.options.has(_offer):
		sg.offers.options[0] = _offer
	if sg.take_offer(_offer):
		_try.deal = {"id": String(_offer), "wave": sg.wave, "wardheart": sg.heart_hp}


func _walk_to(player: Node3D, p: Vector3) -> void:
	var from := player.global_position
	super(player, p)
	var step := player.global_position - from
	var flat := Vector2(step.x, step.z)
	var most := (player as PlayerController).move_speed() * _last_delta
	if flat.length() > most and flat.length() < 0.5:
		flat = flat.normalized() * most
		player.global_position = Vector3(from.x + flat.x, player.global_position.y, from.z + flat.y)
		(player as CharacterBody3D).velocity = Vector3(flat.x, 0, flat.y) / maxf(_last_delta, 0.0001)
	# Wedged in a corner for 4 s (a person steps out of it): set back on the path.
	_wedge_t += _last_delta
	if _wedge_at == Vector3.INF or _flat_dist(player.global_position, _wedge_at) > 1.0:
		_wedge_at = player.global_position
		_wedge_t = 0.0
	elif _wedge_t > 4.0 and _flat_dist(player.global_position, p) > 3.0:
		var path: Array = _field.nav_path(player.global_position, p)
		player.global_position = (path[mini(1, path.size() - 1)] if not path.is_empty() else p) + Vector3(0, 0.1, 0)
		_wedge_t = 0.0
		_unwedged += 1


func _hook_region() -> void:
	super()
	var sg: GateSiege = _field.siege
	if region_at == "siege":
		for e in _field.pack_enemies + _field.event_enemies:
			if is_instance_valid(e) and _flat_dist(e.global_position, sg.heart) < CLEAR:
				e.remove_from_group("enemies")
				e.queue_free()
	if _flag_value("--siege-lv") != "":   # try the siege this many levels up (Normal: Hard and up follow the player's level)
		sg.zone_min += int(_flag_value("--siege-lv"))
		sg.zone_max += int(_flag_value("--siege-lv"))
	sg.state_changed.connect(_on_state.bind(sg))
	sg.wave_started.connect(func(n, _total):
		_try.waves.append({"n": n, "t": _clock, "clear": -1.0, "walkers": 0})
		_open_seg("w%d" % n))
	sg.enemy_spawned.connect(func(e):
		if sg.state == GateSiege.State.WAVE and not _try.is_empty() and not _try.waves.is_empty():
			_tagged.append([e, sg.wave, e.get_instance_id()])
			_came[e.get_instance_id()] = [_clock, INF]
			_try.waves[sg.wave - 1].walkers += 1)
	sg.heart_leaked.connect(func(n):
		if _try.has("segs") and _try.segs.has(_seg):
			_try.segs[_seg].wardheart += n)
	sg.ward_built.connect(func(_i, _w): _spend(sg.offers.ward_cost(1), "built"))
	sg.ward_upgraded.connect(func(_i, w): _spend(sg.offers.ward_cost(w.tier), "upgraded"))
	sg.heart_risen.connect(_on_heart)


func _near_text(p: PlayerController) -> String:
	var e := _nearest_enemy(p, 22.0)
	return "-" if e == null else "%s %.0f m off" % [e.get("kind"), _flat_dist(e.global_position, p.global_position)]


func _spend(n: int, what: String) -> void:
	_try.spent += n
	_try[what] += 1


func _open_seg(s: String) -> void:
	_seg = s
	_try.segs[s] = {"t": _clock, "bot": 0.0, "skilled": 0.0, "wardheart": 0.0, "open": 0.0, "locked": 0.0}


func _on_state(s: GateSiege.State, sg: GateSiege) -> void:
	if s == GateSiege.State.BREATHER and sg.wave == 0:
		_try = {"t": _clock, "lv": arena.progress.level, "enemy_lv": Difficulty.enemy_level(sg.zone_min, sg.zone_max, sg.entry_level, sg.mode),
			"waves": [], "segs": {}, "spent": 0, "built": 0, "upgraded": 0, "chokes": 0, "choked_s": 0.0, "jams": 0, "ward_s": 0.0, "heart": {}, "lived": [], "near": []}
		if _arrival_lv == 0:
			_arrival_lv = arena.progress.level
		_tagged.clear()
		_came.clear()
		_still.clear()
		_choked.clear()
		_reset_sims()
	elif (s == GateSiege.State.LOST or s == GateSiege.State.WON) and not _try.is_empty():
		_try.result = GateSiege.State.keys()[s]
		_try.len = _clock - _try.t
		_try.wave = sg.wave
		_try.leaks = sg.leaks
		_try.wardheart = sg.heart_hp
		_try.sap_left = sg.sap
		_try.earned = sg.sap + _try.spent - sg.start_sap
		_try.start_sap = sg.start_sap
		_try.sims = _sims.duplicate(true)
		_try.pods = sg.pods_landed
		_try.lv_end = arena.progress.level
		if s == GateSiege.State.WON and not _try.heart.is_empty():
			_try.heart.died = _clock
		_tries.append(_try)
		_try = {}
		_seg = ""
		if s == GateSiege.State.WON or _tries.size() >= _max_tries:
			_won_at = _clock


func _on_heart(h: RotHeart) -> void:
	var k := float(_flag_value("--heart-hp")) if _flag_value("--heart-hp") != "" else 1.0
	if k != 1.0:   # try a longer fight without touching the game
		h.max_hp *= k
		h.hp = h.max_hp
		h.break_max *= k
	var rec := {"rise": _clock, "hp": h.max_hp, "first": -1.0, "phases": [], "died": -1.0, "moves": {}, "hits": {}, "opens": 0}
	_try.heart = rec
	_open_seg("h1")
	h.damaged.connect(func(_w, r):
		if rec.first < 0.0 and float(r.get("damage", 0)) > 0.0:
			rec.first = _clock)
	h.phase_changed.connect(func(p):
		rec.phases.append([p, _clock])
		_open_seg("h%d" % p))
	rec.merge({"ref": h.get_instance_id()})


func _area() -> String:
	if phase == "field" and is_instance_valid(_field) and _field.siege != null and _field.siege.active():
		return "siege:heart" if _field.siege.state == GateSiege.State.HEART else "siege:waves"
	return super()


func _on_hit_taken(w, r: Dictionary, landed: bool = true) -> void:
	var a := _area()
	var before: Dictionary = _hits.get(a, {}).duplicate()
	super(w, r, landed)
	if _seg == "" or not _try.has("segs") or not _hits.has(a):
		return
	_try.segs[_seg].bot += _hits[a].all - before.get("all", 0.0)
	_try.segs[_seg].skilled += _hits[a].skilled - before.get("skilled", 0.0)


func _process(delta: float) -> bool:
	var out: bool = super(delta)
	if out:
		return true
	if not _try.is_empty():
		_watch(delta)
	if _won_at >= 0.0 and phase != "done" and _clock > _won_at + 0.5:
		next_phase("done")
	return false


func _watch(delta: float) -> void:
	var sg: GateSiege = _field.siege
	_take_offer(sg)
	if OS.get_cmdline_user_args().has("--trace") and int(_clock) != _traced:
		_traced = int(_clock)
		var p: PlayerController = arena.player
		print("trace %d s %s w%d: player %.0f m from the stone, chasing %s; walkers (metres to go, hp%%) %s" % [_traced, GateSiege.State.keys()[sg.state], sg.wave,
			_flat_dist(p.global_position, sg.heart), _near_text(p), sg.walkers.filter(func(e): return is_instance_valid(e)).map(func(e):
				return "%s %.0f %d%%" % [e.kind, _flat_dist(e.global_position, sg.heart), roundi(100.0 * e.hp / e.max_hp)])])
	for row in _tagged.duplicate():
		if not is_instance_valid(row[0]) or row[0].is_dead():
			_tagged.erase(row)
			_try.waves[row[1] - 1].clear = _clock
			var was: Array = _came.get(row[2], [])
			if not was.is_empty():
				_try.lived.append(snappedf(_clock - was[0], 0.1))
				_try.near.append(snappedf(minf(was[1], 99.0), 0.1))   # one freed as it came out was never measured
		elif _came.has(row[2]):
			_came[row[2]][1] = minf(_came[row[2]][1], _flat_dist(row[0].global_position, sg.heart))
	for e in sg.walkers:
		if not is_instance_valid(e) or e.is_dead():
			continue
		var row: Array = _still.get(e.get_instance_id(), [0.0, e.global_position, false, 0])
		if e.global_position.distance_to(row[1]) > 0.3:
			row[0] = 0.0
			row[1] = e.global_position
		else:
			row[0] += delta
		if row[0] > STILL and not row[2] and not e._lane_engaged and e.lane_hold <= 0.0 and not e.is_latched() and e._state == Enemy.State.MOVE \
				and _flat_dist(e.global_position, sg.heart) > 8.0:
			row[2] = true
			_try.jams += 1
		if OS.get_cmdline_user_args().has("--rejoin"):
			e.lane_i = maxi(e.lane_i, row[3])
			row[3] = e.lane_i
		_still[e.get_instance_id()] = row
	for i in sg.wards.keys():
		var w := sg.ward_at(i)
		if w == null:
			continue
		var id := w.get_instance_id()
		_try.ward_s += delta
		if w.is_choked():
			_try.choked_s += delta
			if not _choked.get(id, false):
				_try.chokes += 1
		_choked[id] = w.is_choked()
	var h := sg.rot_heart
	if is_instance_valid(h) and _try.segs.has(_seg):
		if h.stage == RotHeart.Stage.OPEN:
			_try.segs[_seg].open += delta
		if h._locked:
			_try.segs[_seg].locked += delta
		_try.heart.moves = h.moves_thrown.duplicate()
		_try.heart.hits = h.player_hits.duplicate()
		_try.heart.opens = h.opens
		_try.heart.coils = h.coils_broken
		_try.heart.reboots = h.reboots_landed


func _report() -> void:
	if not _try.is_empty():   # timed out or stalled mid-siege
		_try.result = "UNFINISHED"
		_try.len = _clock - _try.t
		_tries.append(_try)
	SaveService.erase(SMOKE_SAVE)
	print("SIEGE " + JSON.stringify({"region": region_key, "stage": _flag_value("--stage"), "mode": int(arena.mode), "wards": _bot_wards, "bot": _bot, "offer": String(_offer), "forks": _forks, "unwedged": _unwedged, "heart_hp": _flag_value("--heart-hp"), "siege_lv": _flag_value("--siege-lv"), "rejoin": OS.get_cmdline_user_args().has("--rejoin"),
		"arrival_lv": _arrival_lv, "speed": snappedf(arena.player.move_speed(), 0.01), "max_hp": arena.player.stats.hp,
		"weapon": arena.player.weapon_item.full_name(), "tries": _tries, "by": _hits}))
	quit(0)
