class_name ScorePlayer
extends Node
## Plays an area's adaptive score (AreaScore; docs/audio/README.md "The adaptive score"): all of
## an area's stems start in the same frame on the Music bus and stay playing, and the combat
## state only moves their gains (explore → combat → boss), each stem over FADE seconds.
## The camp has no score: it plays the owner's own track (MusicPlayer.CAMP).
## With `audible = false` (headless runs) nothing is rendered or played, but `log` still records
## every area and state switch, so tests and bots can read them.

const BUS := &"Music"
const FADE := 2.0        # seconds for a stem to reach its new gain
const HOLD := 6.0        # a state is kept at least this long before the next change
const RELEASE := 4.0     # the fight must read over this long before the score drops a state
const RADIUS := 32.0     # awake enemies this close to the player count as a fight
const LEVEL_DB := -6.0   # the same as the camp track (MusicPlayer.LOUD_DB): no jump at the portal
const SILENT_DB := -60.0
const AREAS := {"field": &"flats", "dungeon": &"spire"}
## The places outside the regions, by `TestArena.region`: each has its own score (step 592). Their ambience is still the Spire's.
const PLACES := {&"deep": &"deep", &"fault": &"fault", &"wager": &"wager"}
const RANK := {&"explore": 0, &"combat": 1, &"boss": 2}

var audible := true
var area: StringName = &""
var state: StringName = &"explore"
@warning_ignore("shadowed_global_identifier")
var log: Array = []

var _clock := 0.0
var _state_since := -100.0
var _sensed: StringName = &"explore"
var _lower_since := -1.0
var _players := {}       # area → {stem → {"player", "gain"}}; the current area is the only one in use
var _master := {}        # area → 0..1, the whole area's fade in and out
var _streams := {}       # area → {stem → AudioStreamWAV}
var _results := {}
var _tasks := {}
var _mutex := Mutex.new()


func _ready() -> void:
	GameSettings.bus(BUS)
	GameSettings.apply_bus(BUS)


func _exit_tree() -> void:
	for id in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(id)


## The score area for an arena zone ("field", "dungeon"): the region's own (RegionDef.sound) if it has one, else
## region 1's; &"" for the camp and anything else. `place` is `TestArena.region`: the Deep, a Fault and the Wager have no
## RegionDef and play their own (PLACES).
static func area_of(zone: String, own: Dictionary = {}, place: StringName = &"") -> StringName:
	if zone == "dungeon" and PLACES.has(place):
		return PLACES[place]
	return own.get(zone, AREAS.get(zone, &""))


## The fight an enemy list makes round `at`: each entry is {"dist", "boss"} of an enemy that is
## alive and awake. Any boss → boss, anyone else → combat, nobody → explore.
static func state_of(p_entries: Array) -> StringName:
	var s: StringName = &"explore"
	for e: Dictionary in p_entries:
		if float(e["dist"]) > RADIUS:
			continue
		if bool(e["boss"]):
			return &"boss"
		s = &"combat"
	return s


## Reads the live enemies: alive, awake (not dormant; a sleeping pack is not a fight yet) and
## near. `at` is the player's position.
static func entries(enemies: Array, at: Vector3) -> Array:
	var out := []
	for e in enemies:
		# Not every body in the group is an Enemy (the siege's RotHeart is a Combatant), so the
		# Enemy-only fields are read with get(): missing means 0 / not a ranked boss.
		if not is_instance_valid(e) or e.is_dead() or float(e.get("aggro_range") if e.get("aggro_range") != null else 0.0) > 0.0:
			continue
		var d := Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length()
		out.append({"dist": d, "boss": e.get("boss_rank") == "boss"})
	return out


## Switches the area's score (&"" for none). The same area is a no-op.
func set_area(a: StringName) -> void:
	if a == area:
		return
	log.append({"t": _clock, "kind": "area", "area": a, "from": area})
	area = a
	state = &"explore"
	_sensed = &"explore"
	_state_since = -100.0
	_lower_since = -1.0
	if a != &"" and audible and not _streams.has(a) and not _tasks.has(a):
		_tasks[a] = WorkerThreadPool.add_task(_render.bind(a))


## What the enemies near the player say the state should be; the player tick decides when to
## follow it.
func sense(s: StringName) -> void:
	_sensed = s


func _process(delta: float) -> void:
	tick(delta)


## Advances by `delta` seconds (the tests call it directly).
func tick(delta: float) -> void:
	_clock += delta
	if area != &"":
		_follow()
	if not audible:
		return
	_start_ready()
	_fade(delta)


## The hold and release rules: climbing is quick once the hold is met; dropping waits until the
## fight has read lower for RELEASE seconds, so a straggler re-waking a moment later does not
## make the score fall and rise again.
func _follow() -> void:
	var up: int = int(RANK[_sensed]) - int(RANK[state])
	if up >= 0:
		_lower_since = -1.0
	elif _lower_since < 0.0:
		_lower_since = _clock
	if up == 0:
		return
	var held: bool = _clock - _state_since >= HOLD
	var released: bool = up > 0 or (_lower_since >= 0.0 and _clock - _lower_since >= RELEASE)
	if held and released:
		log.append({"t": _clock, "kind": "state", "state": _sensed, "from": state, "area": area})
		state = _sensed
		_state_since = _clock
		_lower_since = -1.0


func _render(a: StringName) -> void:
	var st := AreaScore.stems(a)
	var out := {}
	for k in st:
		out[k] = AreaScore.to_stream(st[k])
	_mutex.lock()
	_results[a] = out
	_mutex.unlock()


## Starts all of an area's stems in one frame once its render is done, so they stay in step.
func _start_ready() -> void:
	if area == &"" or _players.has(area):
		return
	_mutex.lock()
	var got = _results.get(area)
	_mutex.unlock()
	if got == null:
		return
	_streams[area] = got
	if _tasks.has(area):
		WorkerThreadPool.wait_for_task_completion(_tasks[area])
		_tasks.erase(area)
	var voices := {}
	for k in AreaScore.STEMS:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		p.stream = got[k]
		p.volume_db = SILENT_DB
		add_child(p)
		voices[k] = {"player": p, "gain": float(AreaScore.STATES[state][k])}
	for k in voices:
		voices[k].player.play(0.0)
	_players[area] = voices
	_master[area] = 0.0
	log.append({"t": _clock, "kind": "start", "area": area})


func _fade(delta: float) -> void:
	var step := delta / FADE
	for a in _players.keys():
		_master[a] = move_toward(float(_master[a]), 1.0 if a == area else 0.0, step)
		var done: bool = a != area and float(_master[a]) <= 0.0
		for k in _players[a]:
			var info: Dictionary = _players[a][k]
			var target: float = float(AreaScore.STATES[state][k]) if a == area else float(info.gain)
			info.gain = move_toward(float(info.gain), target, step)
			var lin: float = float(info.gain) * float(_master[a])
			MusicPlayer.level(info.player, SILENT_DB if lin <= 0.001 else LEVEL_DB + linear_to_db(lin))
			if done:
				info.player.queue_free()
		if done:
			_players.erase(a)
			_master.erase(a)
