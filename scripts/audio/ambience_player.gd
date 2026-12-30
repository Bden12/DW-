class_name AmbiencePlayer
extends Node
## Plays the ambience beds and stingers (AmbienceSynth; docs/audio/README.md, "Ambience and
## stingers"). Beds go on the `Ambience` bus, stingers on `Music`. `set_area` switches the bed
## (cross-fade, minimum hold); one-shots fall at random round the listener. Everything is
## synthesised on a worker thread the first time an area is entered. With `audible = false`
## (headless runs) nothing is rendered or played, but `log` still records the switches.

const BUS := &"Ambience"
const STINGER_BUS := &"Music"
const FADE := 2.0           # seconds to cross-fade
const HOLD := 3.0           # an area is kept at least this long before the next switch
const DUCK_DB := -4.0       # beds sink this far under a stinger
const DUCK_SECONDS := 1.5
const SHOT_GAP := Vector2(3.0, 9.0)
const SHOT_RING := Vector2(8.0, 24.0)
const WATER_NEAR := 12.0
const SILENT_DB := -60.0
const STINGER_GAP := 0.4
const MAX_STINGERS := 2
const AREAS := {"camp": &"camp", "field": &"flats", "dungeon": &"spire"}

## Bots and tests read what played.
static var played := {}

## False headless: log switches only.
var audible := true
## Where the listener is (the player) and how much water lies round a point (0..1), and where
## the Realm Portal stands (camp). Set by the owner.
var listener: Callable = func(): return Vector3.ZERO
var water_probe: Callable = func(_p): return 0.0
var portal_at := Vector3.ZERO

var area: StringName = &""
@warning_ignore("shadowed_global_identifier")
var log: Array = []
var _clock := 0.0
var _switched_at := -100.0
var _pending: StringName = &""
var _layers: Array = []          # {player, base, fade, target, kind, area}
var _streams := {}               # area → {"loops", "shots"}
var _tasks := {}                 # area → worker task id
var _results := {}               # area → streams, written by the worker
var _mutex := Mutex.new()
var _next_shot := 4.0
var _shot_players: Array[AudioStreamPlayer3D] = []
var _stingers := {}              # name → stream
var _stinger_task := -1
var _stinger_players: Array[AudioStreamPlayer] = []
var _stinger_last := {}
var _duck := 0.0                 # 1 just after a stinger, falling to 0
var _water := 0.0
var _water_clock := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	GameSettings.bus(BUS)
	GameSettings.apply_bus(BUS)
	GameSettings.bus(STINGER_BUS)
	GameSettings.apply_bus(STINGER_BUS)
	if audible:
		_stinger_task = WorkerThreadPool.add_task(_render_stingers)


func _exit_tree() -> void:
	for id in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(id)
	if _stinger_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_stinger_task)
		_stinger_task = -1


## The ambience area for an arena zone ("camp", "field", "dungeon"): the region's own (RegionDef.sound) if it has one,
## else region 1's; &"" if unknown.
static func area_of(zone: String, own: Dictionary = {}) -> StringName:
	return own.get(zone, AREAS.get(zone, &""))


## Asks for an area's bed. The same area is a no-op; a different one waits out the hold.
func set_area(a: StringName) -> void:
	if a == &"" or (a == area and _pending == &""):
		return
	_pending = &"" if a == area else a


func _process(delta: float) -> void:
	tick(delta)


## Advances the beds by `delta` seconds (the tests call it directly).
func tick(delta: float) -> void:
	_clock += delta
	if _pending != &"" and _clock - _switched_at >= HOLD:
		_switch(_pending)
		_pending = &""
	_duck = maxf(0.0, _duck - delta / DUCK_SECONDS)
	if not audible:
		return
	_start_ready()
	_update_layers(delta)
	_update_shots()


func _switch(a: StringName) -> void:
	log.append({"t": _clock, "kind": "area", "area": a, "from": area})
	area = a
	_switched_at = _clock
	_next_shot = _clock + 2.0
	for l in _layers:
		l.target = 0.0
	if audible and not _streams.has(a) and not _tasks.has(a):
		_tasks[a] = WorkerThreadPool.add_task(_render_area.bind(a))


func _render_area(a: StringName) -> void:
	var s := AmbienceSynth.area_streams(a)
	_mutex.lock()
	_results[a] = s
	_mutex.unlock()


func _render_stingers() -> void:
	var out := {}
	for nm in AmbienceSynth.STINGERS:
		out[nm] = AmbienceSynth.to_wav(AmbienceSynth.stinger(nm), false)
	_mutex.lock()
	_stingers = out
	_mutex.unlock()


## Starts the layers of the current area once its render is done.
func _start_ready() -> void:
	if area == &"":
		return
	_mutex.lock()
	var got = _results.get(area)
	_mutex.unlock()
	if got != null and not _streams.has(area):
		_streams[area] = got
		if _tasks.has(area):
			WorkerThreadPool.wait_for_task_completion(_tasks[area])
			_tasks.erase(area)
		_begin_layers(area)


func _begin_layers(a: StringName) -> void:
	var loops: Dictionary = AmbienceSynth.BEDS[a].loops
	for nm in loops:
		var info: Dictionary = loops[nm]
		var stream: AudioStreamWAV = _streams[a].loops[nm]
		var p: Node
		if info.kind == "portal":
			var p3 := AudioStreamPlayer3D.new()
			p3.unit_size = 5.0
			p3.max_distance = 22.0
			p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
			p3.position = portal_at
			p3.bus = BUS
			p3.stream = stream
			p = p3
		else:
			var p2 := AudioStreamPlayer.new()
			p2.bus = BUS
			p2.stream = stream
			p = p2
		p.volume_db = SILENT_DB
		add_child(p)
		p.play(_rng.randf() * stream.get_length())   # beds start at different points
		_layers.append({"player": p, "base": info.db, "fade": 0.0, "target": 1.0, "kind": info.kind, "area": a})
	log.append({"t": _clock, "kind": "start", "area": a})


func _update_layers(delta: float) -> void:
	_water_clock -= delta
	if _water_clock <= 0.0:
		_water_clock = 0.4
		_water = river_level(water_probe, listener.call())
	var step := delta / FADE
	for l in _layers.duplicate():
		l.fade = move_toward(l.fade, l.target, step)
		if l.target == 0.0 and l.fade <= 0.0:
			l.player.queue_free()
			_layers.erase(l)
			continue
		var db: float = SILENT_DB if l.fade <= 0.001 else l.base + linear_to_db(l.fade) + DUCK_DB * _duck
		if l.kind == "river":
			db += lerpf(-34.0, 0.0, _water)
		MusicPlayer.level(l.player, db)


## How loud the river is for a water amount: 0 (none near) → -34 dB lower, 1 → full.
static func river_level(probe: Callable, at: Vector3) -> float:
	var sum := 0.0
	var count := 0
	for ring in [4.0, WATER_NEAR]:
		for k in 8:
			var a := TAU * k / 8.0
			sum += float(probe.call(at + Vector3(cos(a), 0, sin(a)) * ring))
			count += 1
	sum += float(probe.call(at))
	return clampf(sum / (count + 1) * 2.5, 0.0, 1.0)


func _update_shots() -> void:
	if area == &"" or not _streams.has(area) or _clock < _next_shot:
		return
	_next_shot = _clock + _rng.randf_range(SHOT_GAP.x, SHOT_GAP.y)
	var shots: Dictionary = _streams[area].shots
	var names := shots.keys()
	var nm: String = names[_rng.randi() % names.size()]
	var list: Array = shots[nm]
	play_shot(nm, list[_rng.randi() % list.size()], listener.call())


## One random-spot one-shot round `centre`: pitch ±6 %, volume ±2 dB.
func play_shot(nm: String, stream: AudioStream, centre: Vector3) -> void:
	var p: AudioStreamPlayer3D = null
	for q in _shot_players:
		if not q.playing:
			p = q
			break
	if p == null:
		if _shot_players.size() >= 4:
			return
		p = AudioStreamPlayer3D.new()
		p.bus = BUS
		p.unit_size = 8.0
		p.max_distance = 40.0
		add_child(p)
		_shot_players.append(p)
	var ang := _rng.randf() * TAU
	var dist := _rng.randf_range(SHOT_RING.x, SHOT_RING.y)
	p.position = centre + Vector3(cos(ang), 1.0, sin(ang)) * Vector3(dist, 1.0, dist)
	p.stream = stream
	p.pitch_scale = _rng.randf_range(0.94, 1.06)
	p.volume_db = -6.0 + _rng.randf_range(-2.0, 2.0)
	p.play()
	played["shot_" + nm] = played.get("shot_" + nm, 0) + 1


## Plays a stinger (ambush, cleared, boss_phase, level_up, evolution, chest). Returns whether
## it started: a stinger doesn't repeat within STINGER_GAP, and at most MAX_STINGERS overlap.
func stinger(nm: StringName) -> bool:
	if not AmbienceSynth.STINGERS.has(nm):
		return false
	if _clock - _stinger_last.get(nm, -100.0) < STINGER_GAP:
		return false
	var busy := 0
	for q in _stinger_players:
		if q.playing:
			busy += 1
	if busy >= MAX_STINGERS and audible:
		return false
	_stinger_last[nm] = _clock
	log.append({"t": _clock, "kind": "stinger", "name": nm})
	played[nm] = played.get(nm, 0) + 1
	_duck = 1.0
	if not audible:
		return true
	_mutex.lock()
	var s = _stingers.get(nm)
	_mutex.unlock()
	if s == null:
		s = AmbienceSynth.to_wav(AmbienceSynth.stinger(nm), false)   # not ready yet: render now
	var p: AudioStreamPlayer = null
	for q in _stinger_players:
		if not q.playing:
			p = q
			break
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = STINGER_BUS
		add_child(p)
		_stinger_players.append(p)
	p.stream = s
	p.volume_db = -3.0
	p.play()
	return true
