class_name Sfx
extends Node
## Plays the synthesised sound effects (SfxSynth; docs/audio/README.md). One shared node holds a
## pool of positional voices on the "SFX" bus; game code just calls Sfx.play(name, where).
## - Each play picks a random variant and nudges pitch (±5%) and volume (±1.5 dB), so nothing
##   machine-guns.
## - Limits: at most MAX_SAME copies of one sound at once, and a sound fired again within
##   REPEAT_GAP of itself is dropped (a sweep through five enemies is one hit sound, not five).
##   When every voice is busy, the quietest-priority oldest one is cut.
## - The SFX bus has a reverb whose wet level follows how far indoors you are (set_indoor), so
##   the same footstep rings in the Spire and stays dry in the field.

const VOICES := 24
const MAX_SAME := {"step": 6, "hit": 4, "core": 5, "default": 3}
const REPEAT_GAP := 0.03
## Lower plays first to go when voices run out.
const PRIORITY := {"step": 0, "whoosh": 1, "swing": 1, "fire": 2, "hit": 2, "blast": 2, "block": 2, "crit": 3, "finish": 3, "hurt": 3, "kill": 3, "void": 4,
	"status": 3, "jolt": 3, "field": 2, "cleanse": 2, "buff": 1,
	# A commander's drum and horn are tells: they must always be heard.
	"war": 4, "banner": 2, "flask": 3,
	# Step 67: the Warden's shield turning a blow or shattering, the Mender's pulse.
	"ward": 3, "mend": 2,
	# Emergence tells (GDD 17 D): something is about to come out of the world.
	"burrow": 3, "rise": 3, "hatch": 3, "mimic": 2, "vent": 3,
	# Field reactions (GDD 17 H): the flashfire's catch is a tell.
	"flash": 3, "steam": 2, "ember": 1,
	# The boss's roar, breach and crash (GDD 18) are tells and openings: always heard.
	"lev": 4, "crystal": 4,
	# On-death blasts (GDD 08): a hit you must have dodged; always heard.
	"rust": 3, "spore": 3,
	# Step 132: a rot bulb swelling and bursting is a tell: always heard.
	"bulb": 3,
	# Step 412: a big body landing and a boss's roar are heard over the fight; so is your blow on an object.
	"slam": 4, "beast": 4, "jaw": 4, "strike": 3, "break": 3,
	# Step 449: the sieges. A ward firing is background; a ward choked, a pod falling and the Door Core are news.
	"siege": 1, "choke": 3, "fence": 2, "drop": 3, "core": 4}
const BUS := &"SFX"
## Step 412: the combat mix. Your blows, parries and wounds go to LEAD, and while they sound the air
## and movement on WORLD dip under them (a compressor on WORLD listening to LEAD), so the blow that
## matters is the one you hear. Tells, statuses and the rest go straight to SFX: never dipped.
## Both send to SFX, so the Options volume, the reverb and the limiter still cover everything.
const LEAD := &"SFXLead"
const WORLD := &"SFXWorld"
const LEAD_GROUPS := ["impact", "crit", "kill", "block", "parry", "hurt", "blast", "strike"]
const WORLD_GROUPS := ["step", "whoosh", "swing"]
## Sounds further than this from the camera aren't started (they'd be inaudible anyway).
const HEAR := 60.0
## Priority added to the player's own sounds: your footsteps and swings are never crowded out.
const OWN_BONUS := 2

static var _inst: Sfx
## Set false to silence everything.
static var enabled := true
## How many times each sound has started (the bot run checks these).
static var played := {}

var _voices: Array[AudioStreamPlayer3D] = []
## Flat (non-positional) voices for menu sounds; they keep playing while the game is paused.
var _ui_voices: Array[AudioStreamPlayer] = []
var _ui_next := 0
var _info: Array[Dictionary] = []   # per voice: {name, priority, started}
var _last: Dictionary = {}          # name → time it last played
var _last_variant: Dictionary = {}  # name → the variant it last played
## Its own dice, so sounds never shift the game's random rolls.
var _rng := RandomNumberGenerator.new()
var _reverb: AudioEffectReverb


## The shared player (created on first use under the scene root).
static func instance() -> Sfx:
	if is_instance_valid(_inst):
		return _inst
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	_inst = Sfx.new()
	_inst.name = "Sfx"
	tree.root.add_child.call_deferred(_inst)
	return _inst


## Plays `name` (an SfxSynth sound) at a world position. Returns whether it played.
## `own`: the player's sound. It skips the per-kind cap and repeat gap and outranks others.
static func play(p_name: String, at: Vector3, volume_db: float = 0.0, pitch: float = 1.0, own: bool = false) -> bool:
	if not enabled:
		return false
	var s := instance()
	if s == null or not s.is_inside_tree():
		return false
	return s._play(p_name, at, volume_db, pitch, own)


## Plays a menu sound (ui_*) flat, with no position; works while the game is paused.
static func ui(p_name: String, volume_db: float = 0.0) -> bool:
	if not enabled:
		return false
	var s := instance()
	if s == null or not s.is_inside_tree():
		return false
	return s._play_ui(p_name, volume_db)


## 0 = outdoors (dry), 1 = deep in a dungeon (stone reverb).
static func set_indoor(t: float) -> void:
	var s := instance()
	if s and s._reverb:
		s._reverb.wet = 0.28 * clampf(t, 0.0, 1.0)
		s._reverb.dry = 1.0


## The kind a sound belongs to, for limits and priority ("step_dirt" → "step").
static func group_of(p_name: String) -> String:
	return p_name.get_slice("_", 0)


## The bus a sound plays on. A gun's report leads and its round's hit sits under it; the shared
## `hit_blunt` and its like stay on SFX, and so do enemies' slams: you must hear those whole.
static func bus_of(p_name: String, own: bool = false) -> StringName:
	var g := group_of(p_name)
	if g == "hit":
		if SfxHits.is_shot_hit(p_name):
			return WORLD
		return LEAD if p_name in SfxHits.FAMILY.values() or p_name.begins_with("hit_spell_") else BUS
	if g == "fire":
		return LEAD if own else BUS
	if g in LEAD_GROUPS:
		return LEAD
	return WORLD if g in WORLD_GROUPS else BUS


## Makes LEAD and WORLD if they don't exist. LEAD must come after WORLD: buses are mixed last to
## first, so LEAD's sound is ready when WORLD's compressor listens for it.
static func _make_mix_buses() -> void:
	for n: StringName in [WORLD, LEAD]:
		if AudioServer.get_bus_index(n) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, n)
		AudioServer.set_bus_send(idx, BUS)
		if n == WORLD:
			var duck := AudioEffectCompressor.new()
			duck.sidechain = LEAD
			duck.threshold = -17.0
			duck.ratio = 4.0
			duck.attack_us = 500.0
			duck.release_ms = 80.0
			duck.mix = 0.6   # the other 40 % is never touched, so the dip stops at 8 dB
			AudioServer.add_bus_effect(idx, duck)


## Whether a new `name` may start, given the sounds playing now and when it last played.
static func may_start(p_name: String, playing: Array, last_time: float, now: float, own: bool = false) -> bool:
	if own:
		return true
	if now - last_time < REPEAT_GAP:
		return false
	var g := group_of(p_name)
	var same := 0
	for p in playing:
		if group_of(p) == g:
			same += 1
	return same < MAX_SAME.get(g, MAX_SAME["default"])


## A random variant that isn't the one just played (`roll` is any random int).
static func next_variant(last: int, roll: int, count: int = SfxSynth.VARIANTS) -> int:
	if last < 0:
		return roll % count
	return (last + 1 + roll % (count - 1)) % count


## Which voice to use: a free one, else the lowest-priority, oldest one (if it isn't more
## important than the new sound). -1 = none.
static func pick_voice(busy: Array, priorities: Array, started: Array, new_priority: int) -> int:
	var best := -1
	for i in busy.size():
		if not busy[i]:
			return i
		if priorities[i] <= new_priority and (best == -1 or priorities[i] < priorities[best]
				or (priorities[i] == priorities[best] and started[i] < started[best])):
			best = i
	return best


func _ready() -> void:
	_rng.randomize()
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, BUS)
		AudioServer.set_bus_send(idx, &"Master")
		_reverb = AudioEffectReverb.new()
		_reverb.room_size = 0.55
		_reverb.damping = 0.6
		_reverb.wet = 0.0
		AudioServer.add_bus_effect(idx, _reverb)
		# Step 50: the baked hits are hotter; a limiter keeps a pile of them from clipping.
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		lim.pre_gain_db = 0.0
		AudioServer.add_bus_effect(idx, lim)
	else:
		var idx := AudioServer.get_bus_index(BUS)
		if AudioServer.get_bus_effect_count(idx) > 0:
			_reverb = AudioServer.get_bus_effect(idx, 0) as AudioEffectReverb
	_make_mix_buses()
	GameSettings.apply_bus(BUS)
	process_mode = Node.PROCESS_MODE_ALWAYS   # menu sounds play while the game is paused
	for i in 4:
		var u := AudioStreamPlayer.new()
		u.bus = BUS
		add_child(u)
		_ui_voices.append(u)
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		p.bus = BUS
		p.unit_size = 12.0
		p.max_distance = 60.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.panning_strength = 0.6
		add_child(p)
		_voices.append(p)
		_info.append({"name": "", "priority": -1, "started": 0.0})


func _play(p_name: String, at: Vector3, volume_db: float, pitch: float, own: bool) -> bool:
	if not SfxSynth.SOUNDS.has(p_name):
		push_warning("Sfx: unknown sound " + p_name)
		return false
	var cam := get_viewport().get_camera_3d()
	if not own and cam and cam.global_position.distance_to(at) > HEAR:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	var playing: Array = []
	var busy: Array = []
	var prios: Array = []
	var started: Array = []
	for i in _voices.size():
		var on := _voices[i].playing
		busy.append(on)
		prios.append(_info[i].priority if on else -1)
		started.append(_info[i].started)
		if on:
			playing.append(_info[i].name)
	if not may_start(p_name, playing, _last.get(p_name, -1.0), now, own):
		return false
	var prio: int = PRIORITY.get(group_of(p_name), 1) + (OWN_BONUS if own else 0)
	var v := pick_voice(busy, prios, started, prio)
	if v < 0:
		return false
	var p := _voices[v]
	p.stop()
	var variant := next_variant(_last_variant.get(p_name, -1), _rng.randi(), SfxSynth.variants_of(p_name))
	_last_variant[p_name] = variant
	p.stream = SfxSynth.stream(p_name, variant)
	p.bus = bus_of(p_name, own)
	p.global_position = at
	p.volume_db = volume_db + _rng.randf_range(-1.5, 1.5)
	p.pitch_scale = maxf(pitch * _rng.randf_range(0.95, 1.05), 0.1)
	p.play()
	_info[v] = {"name": p_name, "priority": prio, "started": now}
	played[p_name] = played.get(p_name, 0) + 1
	_last[p_name] = now
	return true


func _play_ui(p_name: String, volume_db: float) -> bool:
	if not SfxSynth.SOUNDS.has(p_name):
		push_warning("Sfx: unknown sound " + p_name)
		return false
	var p := _ui_voices[_ui_next]
	_ui_next = (_ui_next + 1) % _ui_voices.size()
	var variant := next_variant(_last_variant.get(p_name, -1), _rng.randi(), SfxSynth.variants_of(p_name))
	_last_variant[p_name] = variant
	p.stream = SfxSynth.stream(p_name, variant)
	p.volume_db = volume_db + _rng.randf_range(-1.0, 1.0)
	p.pitch_scale = _rng.randf_range(0.997, 1.003)   # the menu family is tuned to the music (step 412)
	p.play()
	played[p_name] = played.get(p_name, 0) + 1
	return true
