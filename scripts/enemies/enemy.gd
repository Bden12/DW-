class_name Enemy
extends Combatant
## An enemy (GDD 08, Behaviour). Each kind has its own profile (EnemyProfiles): how it notices
## you (sight cone, line of sight, hearing, a moment to notice), how far it chases (leash), how
## it moves between attacks (its pattern) and its attacks, each with a readable wind-up and a
## recovery to punish, animated with its own keyed moves (EnemyMoves):
##   Gristlehop   skirmish: darts in, bites, hops back out; leaps onto a circle
##   Rustcarapace brute: plods where it faces, turns slowly, horn jab; curls and rolls down a line
##   Mirebulb     caster: roots at mid range, spits, puffs you off up close; plants burst bulbs
##   Stormwing    orbit: circles you in the air, spits bolts; dives through along a line
##   Hexlantern   support: hides behind its allies, blinks away, wards them with a barrier
##   Warcaller    command: leads a squad from behind (orders, Squad), plants a war banner, throws
##                Torpor sigils and blight flasks, blows a rally horn; a staff string up close
## Only a couple may wind up on one player at once (attack tokens); the rest circle and wait.
## Variants are bigger, tougher and carry elite traits; Super Elites summon adds.
## An affinity (GDD 17 B, `Affinity`) is a second roll: a colour, an element and a status its blows
## carry, and a field its specials leave behind.

signal summoned(add: Enemy)
## Step 221: a Sentry saw a player first (the alarm hook; also the "alarm_listeners" group's `sentry_spotted`).
signal alarm_seen(by: Enemy)

enum State { MOVE, WINDUP, RECOVER, SPECIAL, TRAVEL, DAZED, EMERGE, LATCHED }

const GRAVITY := 20.0
const VARIANT_COLORS := [Color(), Color(0.35, 0.55, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.02, 0.1)]

var kind: String = ""
var role: String = "melee"
var element: Enums.Element = Enums.Element.NEUTRAL
var variant: Enums.Variant = Enums.Variant.NORMAL
var traits: Array = []
## Damage taken x from anything but a siege ward, a status or a hazard (a siege walker under the Lone Hunter deal).
var hunted := 1.0
## Affinity.Kind (NONE for most): rolled by whoever spawns it, passed to setup.
var affinity: int = 0
var shield: float = 0.0
var move_speed: float = 3.5
var reward_mult: float = 1.0
## Step 397: what it takes while a crowned ally wards it (The Long Wager's crown); 1.0 = no ward.
var ward_mult: float = 1.0
var dmg_mult: float = 1.0
var blow_cap_share := 1.0   # of Tuning.BLOW_CAP: a boss's called Elites have a lower one (step 703)
## The mode it was spawned for (scales HP and damage, Tuning.MODE_ENEMY_*); its summons share it.
var mode: Enums.Mode = Enums.Mode.NORMAL
## The Overload level it was spawned on (step 400): set it before `setup`. Its summons share it; rewards read it.
var overload := 0
var windup_mult: float = 1.0
## How fast attack and special cooldowns run down (Tuning.VARIANT_MULTS "cd": Elites sooner).
var cd_rate: float = 1.0
var target: Combatant
## "" for regular enemies, "mini_boss" or "boss" (also the drop table key).
var boss_rank: String = ""
var hard: HardMove   # a boss's extra attack from Hard up (step 388); made on its first pick
## Sentries (field packs, patrols) stay dormant until they see or hear a player (or are hit):
## this is how far they see (their profile's sight, scaled). 0 = awake (ambush rooms).
var aggro_range: float = 0.0
## This kind's behaviour (EnemyProfiles).
var profile: Dictionary = {}
## Field packs (step 15): while dormant, stroll within this many metres of where they were
## placed (0 = stand still). Waking one wakes its pack mates within PACK_LINK metres.
var wander_radius: float = 0.0
## False for enemies that drop into a sealed ambush room: the gates are shut, so they never give up
## the chase (GDD 08 Leash). A leashed one would walk home, heal and stand guard, and the room,
## still waiting for it, would never open.
var can_leash: bool = true
const PACK_LINK := 9.0
var _home := Vector3.INF
var _wander_to := Vector3.INF
var _wander_wait := 0.0
var rng := Sim.dice()
var _sway := float(Sim.roll() % 1000)   # where in its weave it starts, so no two enemies sway together (step 598: rolled, it was the object's id)
## A hunt's quarry (FieldArea, the hunt): its name, and while it's dormant it roams instead of
## wandering: `roam_next` gives the next leg (waypoints), `trail` is where it has been (the map).
var title := ""
var roam_next := Callable()
var trail: Array[Vector3] = []
const TRAIL_EVERY := 2.0
const TRAIL_MAX := 18
var _roam_path: Array[Vector3] = []
var _roam_wait := 0.0
var _roam_best := INF
var _roam_stuck := 0.0
var _trail_t := 0.0

var _state: State = State.MOVE
var _timer: float = 0.0
## Seconds until a weapon can stun it again (counts down through the stun, then STUN_GUARD).
var _stun_guard: float = 0.0
## A push still to play out (knock, step 163): spent a share per physics step, so it glides.
var _knock := Vector3.ZERO
var _attack_cd: float = 1.5
var _special_cd: float = 4.0
var _retarget: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _frenzied: bool = false
var _summoned_once: bool = false
var _shield_mesh: MeshInstance3D
var _sentry_range := 0.0          # aggro_range to go back to after giving up a chase
var _notice_t := -1.0             # counting down while it notices you ("?")
var _returning := false           # gave up the chase, walking home
var _hp_at_give_up := 0.0
var _home_best := INF            # closest it has got to home on the way back
var _home_stuck := 0.0           # seconds without getting closer
var _orbit_sign := 1.0
var _bolt_cd := 1.0
var _puff_cd := 0.0
var _blink_cd := 0.0
var _travel := {}                 # a move along a line: dir, speed, left, radius, hit, on_hit
var _after_travel := State.RECOVER
var _after_time := 0.4
var _queued := Callable()         # what a special does when its tell ends
var _field_on_arrival := false    # an affinity roll or dive leaves its field where it ends
var _plate: Label3D
var _plate_bar: MeshInstance3D        # H1: the thin HP bar under the name (Nameplate)
var _plate_k := 1.0                   # distance scale, within Nameplate limits
var _plate_alpha := 0.0
var veiled := false                   # the Hush hides it (DeepVeil, step 451): no nameplate, no dot on the map
var _plate_tween: Tween
var _plate_t := 0.0
var _plate_hurt_ms := -100000         # when it last lost or gained HP
var _plate_seen_hp := -1.0
var _plate_seen_ward := -1.0
## The squad it fights in (GDD 17 C): its commander's, or (a commander) its own.
var squad: Squad
## Pincer order: which side of you it takes (+1 / -1; 0 = not in the pincer).
var pincer_side := 0.0
var _pincer_done := false
var _parry_call: Label3D
var _heavy_said := false          # this blow's small parry sign has shown (step 660)
var _string: Array = []           # a staff string's blows still to come
var _blow_gen := 0                # bumped by a stun, so a pending blow never lands
var _banner_cd := 0.0
var _throw_turn := 0              # the commander's throws take turns: sigil, flask
var _order_mark: Sprite3D
## Its body's height (marks and icons go above it).
var body_top := 1.7
## Step 37 (GDD 17 E): attack patterns.
var tether: Tether                # a Hexlantern's link to another ally (shared damage)
var underling: WeakRef            # a commander's Warden or Mender (step 67)
var leader: WeakRef               # an underling's commander
var ward_link: Tether             # the gold beam between a Warden and its commander
var orphaned := false             # its commander has fallen (the Warden flees, the Mender halves)
var _shield_ping_t := 0.0
var _shield_mark: Sprite3D
var _pulse_t := 0.0               # the Mender's clock to its next pulse
var _skip_pulse := false          # hit or jolted: the next pulse is lost
var _pulse_cued := false
var _bind_t := 0.0
var _hex_turn := 0                # the Hexlantern's special: ward, tether by turns
var _bulb_turn := 0               # the Mirebulb's bulb patterns by turns
var _feinted := false             # a lone Stormwing on Hard feints only its first rear-up
## Tests stand in for the physics ray with this: (from, dir, length) -> {position, normal} or {}.
var wall_probe: Callable

# --- Lane walking (the Gate Siege, GDD 19) ---
## A rot-touched walker follows its lane's points to the Wardheart; it fights only when you stand
## in its way or hit it, and goes back to the lane once you are away. `lane_leak` is called with
## the walker when it reaches the Wardheart (it hits it and is gone).
var lane: SiegeLane
var lane_i := 0
var lane_leak := Callable()
## Step 230 (the Lockdown Siege's security fence): seconds the walker stands still on its lane (the siege
## refreshes it while a fence is up in front of it).
var lane_hold := 0.0
var rot_touched := false
var _lane_engaged := false
var _lane_struck := false          # you hit it yourself (step 500): wards, statuses and hazards don't count
var _lane_calm := 0.0             # engaged: seconds since you last hit it or stood against it
var _lane_still := 0.0            # walking: seconds without getting closer to its point
var _lane_best := INF             # ... the closest it has come to that point
var _lane_aim := -1               # ... which point that is
var _lane_stalls := 0             # ... how often it has got stuck on its way there
var _lane_side_t := 0.0           # stepping round what it is stuck on
var _lane_side := 1.0
var _lane_waiting := false        # in line behind a walker that is held or fighting
## Close enough in front of it to block its way (m); a fight that has drifted this far is dropped.
const LANE_BLOCK := 2.4
const LANE_DROP := 11.0
const LANE_CALM := 2.0            # s: left alone this long, it takes up its lane again
const LANE_STUCK := 2.0           # s without progress on the lane before it steps round
const LANE_SIDESTEP := 0.7        # s
## Rolls that have ricocheted off a wall (the bot run reports it).
static var ricochets := 0
static var _spawn_count := 0
const UNSTACK := 0.02   # m
var _unstacked := false
## Step 38: the Siltmaw under the ground (a ripple: no hits reach it, it passes under you).
var buried := false
var _surface_t := 0.0             # how long it has been up (it sinks after surface_time)
var _slam_turn := 0               # specials started: every scuttle_every-th is the scuttle
var _surface_turn := 0            # specials started: every heave_every-th is the tunnelling heave
var _sink_after := false          # its bite string is over: it sinks when it can
var _ripple: Node3D               # mounds of earth running along over it while it's buried
var _hidden: Array[Node3D] = []   # what burying hid (shown again when it surfaces)
var _layer := 1                   # its collision layer while it's up
var _sink_tw: Tween
var _emerge_tw: Tween             # the climb out of the ground (killed when anything cuts it short)
var _model_rest_scale := Vector3.ONE
var _model_rest := Vector3.INF    # the model's resting place (a sink moves it down)
## Surfacings (the bot run reports them).
static var surfacings := 0
static var heaves := 0
static var scuttles := 0
## Step 39: the Brinecrab's claw guard and the Gullrake's flock.
var _open_t := 0.0                # the claw is stuck in the ground after a slam: its front is open
var _claw_up := false             # the claw is raised for a slam: its front is open
## Step 221 (R3-05): the Sentry and the Bulwark.
var _track_line: SentryLine       # the Sentry's sight line while it tracks and locks
var _pound_turn := 0              # the Bulwark's specials started: every charge_every-th is the charge
var _post_fwd := Vector3.INF      # a Sentry's resting facing (its idle sweep turns round it)
var _hit_from := Vector3.INF      # where the last blow came from (plates only cover the front)
## The bot run reports them.
static var locks_fired := 0
static var pounds := 0
static var charges := 0
static var charges_stuck := 0
static var alarms_raised := 0
var raking := false               # this Gullrake is the one peeling off (its flock waits)
var _mates: Array = []            # its flock mates close by (refreshed now and then)
var _mates_t := 0.0
## Blows the claw blocked and rakes (the bot run reports them).
static var claw_blocks := 0
static var rakes := 0
## Step 40: the Tidepot (the urn mimic): clammed up in its urn (every blow blocked), and the run
## of blows that makes it clam up.
var _clam_t := 0.0
var _seized := false              # it took the extra slot a pinned player gives (an opening)
var _shooters: Array = []         # other shooters on its target (crossfire), refreshed now and then
var _shooters_t := 0.0
var _clam_cd := 0.0
# The Rampager (Rampage): it fights other enemies and learns from each kind it hits.
var rampager := false
var rampage_gains := 0
var rampage_kills := 0
var rampage_base_scale := 1.0
var rampage_seen: Array = []             # kinds it has already learned from
var rampage_abilities: Array = []        # specials it learned (profile slices), after its own
var _rampage_turn := 0                   # which special it uses next (0 = its own)
var _own_special := {}
var _clam_hits := 0
var _clam_window := 0.0
## Jets sprayed and clam-ups (the bot run reports them).
static var jets := 0
static var clams := 0
## Step 125: evolved kinds. Spore bombs bloomed (Sporewing), root bursts and lanes (Hollowstump).
static var spore_bombs := 0
static var root_bursts := 0
var _base_element: Enums.Element = Enums.Element.NEUTRAL   # its data element, before an affinity
var breaches := 0                # Cloudmaw (step 311)
var _shell_t := 0.0              # Starshell Sentinel: seconds its shell stays off (0 = on)
var reflect_until := -1.0
var shell_tears := 0
var reflects := 0
var crosses := 0                 # Skyrake: crossing dives started
var curtains_drawn := 0          # Aurorawing (step 304): curtains that stood
var _aspect_turn := 0            # Zenith Marshal: banners planted (the aspect cycles by it)
var aspect_hits := 0
var aspect_links := 0
var _flaring := false            # Starmote: a flare ring is filling on it
var flares := 0
var flare_blasts := 0
var _rain_turn := 0               # specials started: every rain_every-th is the spore rain
var _roots_turn := 0              # specials started: every roots_every-th is the root lane
## Step 127: the Gloomtoad (a leap, then a tongue-pull) and the Leechling (the latch).
static var toad_leaps := 0
static var toad_flops := 0
static var tongue_pulls := 0
static var latches := 0
static var shake_offs := 0
var drained := 0.0                # what this leech has drained, in all
var latch_goal: Node3D            # a host it was sent to latch onto (a ward), else it hunts its target
var _latch_host: Node3D
## Step 128: the Rootstalker (a root ridge under the ground; the grab springs a root snare).
static var root_grabs := 0        # snares sprung
static var root_binds := 0        # players a Rootstalker's snare caught
## target instance id → _now() before which no Rootstalker may grab it again (no chained Bind)
static var _grab_free_at := {}
var _latch_shake := 0             # points left before it is shaken off
var _drain_t := 0.0
var _relatch_cd := 0.0
var _latch_layer := 1
var _latch_mask := 1
var _tongue_owed := false         # the Gloomtoad's next special is its tongue
var _pull := {}                   # a tongue-pull in progress: who, left
var _pools: Array = []            # its toxic pools still lying
## Step 222 (R3-07): the evolved experiments. Voltoad croaks, Splicerling MP drained (share of max, summed),
## Cablestalker cables dragged.
static var volt_croaks := 0
static var mp_drained := 0.0
static var cable_drags := 0
static var comet_drops := 0        # step 312: Comet Toad comet drops started / landed
static var comet_landings := 0
static var edge_stops := 0         # step 312: Voidstalker drags that stopped at an edge's warn line
static var prism_beams := 0        # step 312: Prism Sentry beams fired / turned back on it
static var prism_backfires := 0
var _croak_turn := 0              # Voltoad specials started: every croak_every-th is the charged croak
var _cable := {}                   # a cable drag in progress: who, dir, left, speed
var floor_probe := Callable()      # (x, z, y) -> bool, a stand-in for the floor ray (tests)
var _comet := {}                   # a Comet Toad's drop in progress: phase, t, pos, home, ring, y
var _in_air := false               # out of sight and out of reach (a comet drop)
## Step 126: the Bogmarshal. Burrow orders given and members surfaced (the bot run reports them).
static var burrow_orders := 0
static var burrow_surfaces := 0
## Step 225: the Overseer. Lockdown rings raised and Focus calls made (the bot run reports them).
static var lockdowns := 0
## Step 305: the Royal guards (RoyalGuards): their moves in progress, and counters the bot reads.
var guard := {}
var ground_probe: Callable        # tests: (pos) -> bool, whether there is ground there
static var glare_burns := 0
static var lion_pounces := 0
static var moth_rings := 0
static var star_lines := 0
static var focus_calls := 0
var module: PrototypeModule       # a Prototype Elite's module (step 225)
var module_broken := false        # its module was broken: the kill pays one extra roll
var _overseer_turn := 0           # Overseer specials started: Lockdown, Focus, Lockdown...
var _lock_ring: WeakRef           # its standing Lockdown ring (one at a time)
var _burrow_turn := 0             # commander specials started: every burrow_every-th is the Burrow order
var _burrow_punish := 0.55        # the punish window a surfaced member gets
var _burrow_gen := 0              # a member's current burrow trip (a watchdog checks it)


## kind is a key in SliceContent.ENEMIES. seed 0 = random.
func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		Sim.reseed(rng)
	died.connect(func(_w):
		hide_parry_call()
		RoyalGuards.cancel(self)   # step 305: a ring or constellation ends with it
		if job != null:
			job.died()
		end_job())
	tree_exiting.connect(end_job)
	var d: Dictionary = SliceContent.enemy_data(p_kind)
	kind = p_kind
	role = d.role
	element = d.element
	level = p_level
	variant = p_variant
	mode = p_mode
	team = 1
	add_to_group("enemies")
	var s := StatBlock.make(d.stats[0], d.stats[1], d.stats[2], d.stats[3], d.stats[4], d.stats[5], d.stats[6])
	var g := StatBlock.make(d.growth[0], d.growth[1], d.growth[2], d.growth[3], d.growth[4], d.growth[5], d.growth[6])
	var at := StatBlock.at_level(s, g, level)
	var m := VariantRoller.mults(variant)
	at.hp *= m.hp * Difficulty.mode_hp_mult(mode) * Difficulty.rank_hp_mult(variant, mode) * Difficulty.overload_hp_mult(overload) * Tuning.by_mode(Tuning.BOSS_HP, p_kind, mode)
	if d.get("boss", "") == "" and Encounter.ROLES.has(p_kind):
		at.hp *= float(Tuning.KIND_HP.get(p_kind, Tuning.ROLE_HP.get(Encounter.role(p_kind), 1.0)))
	at.defense *= m.def
	at.spirit *= m.def
	dmg_mult = m.dmg * Difficulty.mode_dmg_mult(mode) * Difficulty.elite_dmg_mult(variant, mode) * Difficulty.overload_dmg_mult(overload)
	if d.get("boss", "") == "":
		dmg_mult *= Tuning.regular_dmg(level)
	else:
		dmg_mult *= Tuning.by_mode(Tuning.BOSS_OWN_DMG, p_kind, mode)   # step 703
	cd_rate = float(m.get("cd", 1.0))
	if d.get("boss", "") == "":
		cd_rate *= Tuning.REGULAR_CD
	reward_mult = m.reward * d.get("reward", 1.0)
	boss_rank = d.get("boss", "")
	if boss_rank == "mini_boss":
		cd_rate /= SpireLeviathan.gap_mult(mode)   # step 388: as the bosses' gaps
	affinity = p_affinity if boss_rank == "" else Affinity.Kind.NONE
	_base_element = element
	if affinity != Affinity.Kind.NONE:
		element = Affinity.data(affinity).element
		reward_mult *= Tuning.AFFINITY_REWARD
		Affinity.apply_res(affinity, at.resistances)
	move_speed = d.speed
	profile = EnemyProfiles.of(kind)
	traits = EliteTraits.roll(rng, variant)
	if has_trait(EliteTraits.Trait.WARDED):
		for i in range(1, at.resistances.size()):
			at.resistances[i] += EliteTraits.WARDED_RES
	if has_trait(EliteTraits.Trait.HASTED):
		move_speed *= EliteTraits.HASTE_MULT
		windup_mult = 0.7
	set_stats(at)
	if has_trait(EliteTraits.Trait.SHIELDED):
		shield = max_hp * EliteTraits.SHIELD_HP_SHARE
	var col: Color = d.color if variant == Enums.Variant.NORMAL else d.color.lerp(VARIANT_COLORS[variant], 0.65)
	col = Affinity.tint(affinity, col)
	var tall: float = d.get("height", 1.2 + d.radius)
	body_top = tall
	build_body(col, d.radius, tall)
	var model_id := ModelLibrary.id_for(kind)
	if ModelLibrary.has_recipe(model_id) or ModelLibrary.override_path(model_id) != "":
		var mdl := ModelLibrary.build(model_id, col, element)
		Affinity.dress_model(affinity, mdl)
		attach_model(mdl, tall)
	if _flyer():
		body_mesh.position.y += 0.9   # flyer: hovers above its shadow
	scale = Vector3.ONE * Tuning.VARIANT_SIZE[variant]
	# Where the model is wider than its capsule (a shell, wings), hits reach the model.
	hit_size = float(d.hit) * scale.x if d.has("hit") else 0.0
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1]) * 0.6
	_attack_cd = rng.randf_range(0.8, 2.0)
	_bolt_cd = rng.randf_range(0.8, 2.0)
	_orbit_sign = 1.0 if rng.randf() < 0.5 else -1.0
	if role == "commander":
		squad = Squad.new(self)
		_banner_cd = 2.0
	_build_markers()
	_build_sleeper()
	PrototypeModule.maybe_attach(self, rng)   # step 225: a Prototype Elite (Hard and above)


## A flyer hovers above its shadow (a ranged kind that circles you in the air, not a rooted plant).
func _flyer() -> bool:
	return role == "ranged" and profile.get("pattern", "") in ["orbit", "flock"] or bool(profile.get("hover", false))


## True for a creature that flies its lane over what roots and blocks (Thorn Snares, Sentinel posts).
func flies() -> bool:
	return _flyer()


func has_trait(t: EliteTraits.Trait) -> bool:
	return traits.has(t)


## Its name as the nameplate and messages give it: "Ember Elite Rustcarapace".
func display_name() -> String:
	var parts: Array = []
	if title != "":
		parts.append(title + ",")
	if affinity != Affinity.Kind.NONE:
		parts.append(Affinity.name_of(affinity))
	if variant != Enums.Variant.NORMAL:
		parts.append(Enums.VARIANT_NAMES[variant])
	parts.append(kind)
	return " ".join(parts)


## Distance sleeping (step 115, X1): a dormant sentry far from every player is frozen outright
## (its AI, animation and plate stop; nothing of it can be on screen) and picked up again as
## someone comes back. The whole world is loaded at once, so this is most of the enemies in any
## scene. Checked twice a second by a timer that keeps running while the enemy is disabled.
const SLEEP_DIST := 65.0
const SLEEP_WAKE_DIST := 55.0   # hysteresis: back in this range and it stirs again
var _asleep := false


func _build_sleeper() -> void:
	var t := Timer.new()
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.wait_time = rng.randf_range(0.4, 0.6)   # staggered: never every enemy on the same frame
	t.autostart = true
	t.timeout.connect(_sleep_check)
	add_child(t)


## Only a calm, untouched, ordinary sentry may sleep (never a boss, quarry, commander, rampager).
func _can_sleep() -> bool:
	return aggro_range > 0.0 and boss_rank == "" and title == "" and not rampager and role != "commander" \
		and not _returning and _notice_t < 0.0 and hp >= max_hp and not is_dead()


func is_asleep() -> bool:
	return _asleep


func _sleep_check() -> void:
	if not is_inside_tree():
		return
	var d := INF
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as Combatant
		if pc and not pc.is_dead():
			d = minf(d, pc.global_position.distance_to(global_position))
	_calm_far = d != INF and d > CALM_DIST and _can_sleep() and not roam_next.is_valid() and not profile.has("sweep")
	if d == INF:
		_set_asleep(false)   # nobody to sleep for
	elif _asleep:
		if d < SLEEP_WAKE_DIST or not _can_sleep():
			_set_asleep(false)
	elif d > SLEEP_DIST and _can_sleep():
		_set_asleep(true)


func _set_asleep(on: bool) -> void:
	if on == _asleep:
		return
	_asleep = on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## Cheaper crowds (step 522, docs/perf): thinking costs more than moving, so an ordinary enemy on the move picks what to
## do next every other tick, and a calm sentry far from everyone every CALM_TICKS. In between it holds its course: same
## walk, same turn, every tick, so it moves as smoothly as before. Cooldowns, tells, blows and recoveries never wait.
const CALM_DIST := 40.0        # past every kind's sight (16 m at most) and the usual edge of the screen
const CALM_TICKS := 4
const PACED := ["skirmish", "brute", "caster", "orbit", "support", "guard", "flock"]   # patterns that only steer and choose
static var _paced_count := 0
var _hold := false             # the next moving tick holds the course
var _course := Vector3.ZERO    # the walk last decided (x, z)
var _course_dir := Vector3.ZERO
var _course_turn := 0.0        # how fast it was turning to _course_dir (0: it wasn't)
var _deciding := false
var _since := 0.0              # time since it last decided: what its deciding code counts down by
var _tick := 0.0               # this physics tick
var _split := false            # its first decision is made (see _decide)
var _calm_far := false
var _calm_n := 0
var _calm_acc := 0.0


func _paced() -> bool:
	return profile.get("pattern", "") in PACED and boss_rank == "" and title == "" and not rampager


## The time a countdown inside deciding code has to take off.
func _dt() -> float:
	return _since if _deciding else get_physics_process_delta_time()


## Turning is done every tick, so while deciding it turns by one tick and remembers which way. A turn with a time of
## its own (a snap to face you) is left as it is.
func face(dir: Vector3, delta: float, turn_speed: float = 14.0) -> void:
	if _deciding and delta == _since:
		_course_dir = dir
		_course_turn = turn_speed
		delta = _tick
	super(dir, delta, turn_speed)


func _start_deciding(since: float) -> void:
	_since = since
	_deciding = true
	_course_turn = 0.0


func _end_deciding() -> void:
	_deciding = false
	_since = 0.0
	_course = Vector3(velocity.x, 0.0, velocity.z)


func _hold_course(delta: float) -> void:
	velocity.x = _course.x
	velocity.z = _course.z
	if _course_turn > 0.0:
		face(_course_dir, delta, _course_turn)


## A calm sentry's ticks between decisions. False: this tick is a full one, covering _calm_acc.
func _calm_rest(delta: float) -> bool:
	_calm_acc += delta
	_calm_n += 1
	if _calm_n >= CALM_TICKS or aggro_range <= 0.0 or hp < max_hp or _notice_t >= 0.0 or _returning or _state != State.MOVE \
			or not is_on_floor() or _knock.length_squared() > 0.0001:
		_calm_n = 0
		return false
	_hold_course(delta)
	if _course != Vector3.ZERO or get_platform_velocity() != Vector3.ZERO:   # standing still, there is nothing to move
		move_and_slide()
	return true


func _build_markers() -> void:
	if boss_rank != "boss":   # bosses keep the HUD boss bar
		_plate = Label3D.new()
		_plate.text = plate_text()
		_plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_plate.font_size = 44
		_plate.font = UiStyle.font(0.35, 1)
		_plate.outline_size = 22
		_plate.outline_modulate = Color(0.02, 0.04, 0.07, 1.0)
		_plate.no_depth_test = true   # never lost in the ground or ground effects
		_plate.shaded = false
		_plate.render_priority = 6
		_plate.outline_render_priority = 5
		_plate.pixel_size = 0.0050   # modest, so a pack of plates stays readable (GDD 16)
		_plate.position.y = maxf(2.6, float(SliceContent.enemy_data(kind).get("height", 0.0)) + 0.9) \
			+ (0.9 if _flyer() else 0.0)
		drawn().add_child(_plate)
		_plate.scale = Vector3.ONE / scale.x   # constant on-screen size (and see _plate_tick)
		_plate.modulate = VARIANT_COLORS[variant].lightened(0.35) if variant >= Enums.Variant.ELITE \
			else Affinity.data(affinity).rim.lightened(0.3) if affinity != Affinity.Kind.NONE \
			else Color(1.0, 0.78, 0.55)
		_plate_bar = Nameplate.build(_plate)
		_plate_bar.position.y = -(0.13 * (_plate.text.count("\n") + 1) + 0.12)
		_plate_refresh_bar()
		_plate_set_alpha(0.0)
		damaged.connect(func(_w, _r): _plate_tick())
		if affinity != Affinity.Kind.NONE:
			_plate_icon()
	if affinity != Affinity.Kind.NONE:
		_affinity_fx()
	if variant >= Enums.Variant.RARE:
		var aura := OmniLight3D.new()
		aura.light_color = VARIANT_COLORS[variant]
		aura.light_energy = 1.5 + variant
		aura.omni_range = 2.5
		aura.position.y = 1.0
		aura.name = "VariantAura"
		drawn().add_child(aura)
	if shield > 0.0:
		_build_shield_mesh()


func _build_shield_mesh() -> void:
	if _shield_mesh == null:
		_shield_mesh = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		_shield_mesh.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.8, 1.0, 0.25)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shield_mesh.material_override = mat
		_shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield_mesh.position.y = body_mesh.position.y
		drawn().add_child(_shield_mesh)


## Rampager: it is a free-roaming Elite that learns as it fights (see Rampage).
func make_rampager() -> void:
	rampager = true
	can_leash = false
	profile = profile.duplicate()    # DATA is shared: its borrowed keys stay its own
	_own_special = Rampage.own_ability(self)
	rampage_seen.append(kind)
	rampage_base_scale = scale.x
	var aura := get_node_or_null("Drawn/VariantAura") as OmniLight3D
	if aura:   # the rage look: a hot red-orange glow, wider than an Elite's gold, so it reads at range
		aura.light_color = Rampage.RAGE
		aura.light_energy = Rampage.AURA_ENERGY
		aura.omni_range = Rampage.AURA_RANGE
	if _plate:
		_plate.modulate = Rampage.RAGE.lightened(0.2)
		_plate_set_alpha(_plate_alpha)


## Takes a trait it didn't roll (a rampage gain): its effect starts at once.
func gain_trait(t: int) -> void:
	if traits.has(t):
		return
	traits.append(t)
	match t:
		EliteTraits.Trait.WARDED:
			for i in range(1, stats.resistances.size()):
				stats.resistances[i] += EliteTraits.WARDED_RES
		EliteTraits.Trait.HASTED:
			move_speed *= EliteTraits.HASTE_MULT
			windup_mult = 0.7
		EliteTraits.Trait.SHIELDED:
			shield = max_hp * EliteTraits.SHIELD_HP_SHARE
			_build_shield_mesh()


## Rampager: grows to `size` (a scale), its hit size and nameplate with it.
func grow_to(size: float) -> void:
	var from := scale.x
	if hit_size > 0.0:
		hit_size *= size / from
	if not is_inside_tree():
		scale = Vector3.ONE * size
		if _plate:
			_plate.scale = Vector3.ONE / size * _plate_k
		return
	var tw := create_tween()
	tw.tween_method(func(v: float):
		scale = Vector3.ONE * v
		if _plate:
			_plate.scale = Vector3.ONE / v * _plate_k, from, size, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func refresh_plate() -> void:
	if _plate:
		_plate.text = plate_text()


## Extra plate line (the bounty's "Next: Vampiric in 0:45").
var plate_note := ""


func plate_text() -> String:
	var txt := display_name()
	if not traits.is_empty():
		txt += "\n" + EliteTraits.describe(traits)
	if plate_note != "":
		txt += "\n" + plate_note
	return txt


## The bar's fill follows hp / max_hp; the barrier shows as a strip. Only called when they change.
func _plate_refresh_bar() -> void:
	_plate_seen_hp = hp
	_plate_seen_ward = barrier
	if _plate_bar:
		Nameplate.set_fill(_plate_bar, hp / maxf(max_hp, 1.0), barrier / maxf(max_hp, 1.0))


## The fill the plate shows now (tests).
func plate_fill() -> float:
	return Nameplate.fill_of(_plate_bar) if _plate_bar else -1.0


func plate_alpha() -> float:
	return _plate_alpha


func _plate_set_alpha(a: float) -> void:
	_plate_alpha = a
	if _plate == null:
		return
	_plate.visible = a > 0.01
	_plate.modulate.a = a
	_plate.outline_modulate.a = a
	if _plate_bar:
		Nameplate.set_alpha(_plate_bar, a)
	var ic := _plate.get_node_or_null("AffinityIcon") as Sprite3D
	if ic:
		ic.modulate.a = a


## Called on a short tick: notes HP changes, decides if the plate shows, scales it by distance.
func _plate_tick(force: bool = false) -> void:
	if _plate == null:
		return
	if hp != _plate_seen_hp or barrier != _plate_seen_ward:
		_plate_refresh_bar()
		_plate_hurt_ms = Sim.ms()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var dist := cam.global_position.distance_to(global_position) if cam else 0.0
	var since := float(Sim.ms() - _plate_hurt_ms) / 1000.0
	var want := not is_dead() and not veiled and Nameplate.wanted(since, dist)
	var target_a := 1.0 if want else 0.0
	if cam:
		_plate_k = Nameplate.scale_for(dist)
		_plate.scale = Vector3.ONE / scale.x * _plate_k
	if target_a != _plate_alpha and (force or _plate_tween == null or not _plate_tween.is_running()):
		if _plate_tween:
			_plate_tween.kill()
		if force or not is_inside_tree():
			_plate_set_alpha(target_a)
		else:
			_plate_tween = create_tween()
			_plate_tween.tween_method(_plate_set_alpha, _plate_alpha, target_a, 0.5 if want else 0.8)


## Step 451: it is winding up, striking, on the move with a blow, or was hurt within `since` seconds: the dark can't hide that.
func shows_itself(since: float) -> bool:
	return not _state in [State.MOVE, State.RECOVER] or Sim.ms() - _plate_hurt_ms < since * 1000.0


## The dark takes it, or gives it back: its look follows `k` (0..1), its nameplate and its dot on the map go at half way.
func set_veil(k: float) -> void:
	if model:
		model.set_veil(k)
	var on := k >= 0.5
	if on != veiled:
		veiled = on
		_plate_tick()


## Rampager: the next special in its rotation is the one its range and cooldown now describe.
func _rampage_rotate() -> void:
	if rampage_abilities.is_empty():
		return
	var all: Array = [_own_special] + rampage_abilities
	_rampage_turn = (_rampage_turn + 1) % all.size()
	for k in all[_rampage_turn]:
		profile[k] = all[_rampage_turn][k]


## Rampager: the other enemy it is tearing into, if any.
func _rampage_prey() -> Enemy:
	return target as Enemy if target is Enemy else null


## The affinity's glyph (its status's icon, in its colour) over the nameplate.
func _plate_icon() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var d := Affinity.data(affinity)
	vp.add_child(UiIcon.make(UiIcon.status_kind(d.status), d.rim, 64.0, 0, false))
	_plate.add_child(vp)
	var sp := Sprite3D.new()
	sp.name = "AffinityIcon"
	sp.texture = vp.get_texture()
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.pixel_size = 0.36 / 64.0
	sp.shaded = false
	sp.transparent = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	# Centred above the name: a side offset would swing round with the body as it turns.
	sp.position = Vector3(0, 0.3 + 0.14 * (_plate.text.count("\n")), 0)
	_plate.add_child(sp)


## Kinds whose blows come from their arms rather than their head (the joint that's set alight).
const AFFINITY_ARM_KINDS := ["Hexlantern"]


## The affinity's aura round the body and its striking joint alight (flaming jaws, dripping fangs,
## frost breath, smoking hands).
func _affinity_fx() -> void:
	var aura := Affinity.particles(affinity, false)
	aura.position.y = 0.9 + (body_mesh.position.y if body_mesh else 0.0)
	drawn().add_child(aura)
	var joints: Array = []
	if model:
		if kind in AFFINITY_ARM_KINDS and not model.arms.is_empty():
			joints = model.arms
		elif model.head:
			joints = [model.head]
	if joints.is_empty():
		var p := Affinity.particles(affinity, true)
		p.position = Vector3(0, 1.2 + (body_mesh.position.y if body_mesh else 0.0), -0.4)
		add_child(p)
		return
	for j in joints:
		var p := Affinity.particles(affinity, true)
		(j as Node3D).add_child(p)
		if kind in AFFINITY_ARM_KINDS:
			p.position = Vector3(0, -0.35, 0)   # at the hand, not the shoulder
		else:
			p.position = Vector3(0, 0, -0.25)   # at the jaw or horn


## Elements for its blows: an affinity turns every blow and special to its own element.
func _elem(default: Enums.Element) -> Enums.Element:
	return Affinity.data(affinity).element if affinity != Affinity.Kind.NONE else default


## An evolved kind (EnemyProfiles `base`) plays its own moves where its parent's brain names the
## parent's: `moves` maps one to the other.
func animate(action: String, duration: float = -1.0) -> void:
	if profile.has("moves"):
		action = String(profile.moves.get(action, action))
	super.animate(action, duration)


## The sound its parent's brain names, or its own (`sounds` in an evolved kind's profile).
func _snd(sound: String) -> String:
	return String(profile.get("sounds", {}).get(sound, sound))


## The element a special hits with: the parent's (`parent`), or its own data element when it is
## an evolved kind (Sporewing's dive is Dark, not Thunder); an affinity still wins.
func _special_elem(parent: Enums.Element) -> Enums.Element:
	return _elem(_base_element if profile.has("base") else parent)


## An affinity special leaves its field where it lands (warned like every field, GDD 17 A).
func _affinity_field(at: Vector3) -> void:
	if affinity == Affinity.Kind.NONE or not is_inside_tree() or is_dead():
		return
	var d := Affinity.data(affinity)
	FieldEffect.place(get_parent(), self, at, d.field, Affinity.FIELD_RADIUS * scale.x, Affinity.FIELD_WARN,
		d.field_time, stats.strength * dmg_mult * Affinity.ON_HIT_DOT)


# --- Damage in ---------------------------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	damage = RobotRules.incoming(self, damage, result)   # step 219: a robot's plates
	damage *= LabStudy.mult(kind)   # step 227: a studied kind takes +10% (a lab terminal's log)
	if hunted != 1.0 and not (result.get("ward", false) or result.get("dot", false) or result.get("hazard", false)):
		damage *= hunted   # step 463: the siege's Lone Hunter deal
	if ward_mult < 1.0:
		damage *= ward_mult
		if not result.get("dot", false):
			_flicker_shell()
	if module != null and not result.get("dot", false):
		damage *= module.damage_taken_mult()   # step 225: a shield emitter module
	# Tethered (step 37): a share of it goes down the beam to the other.
	if tether and is_instance_valid(tether) and not result.get("shared", false) and not result.get("dot", false):
		var other := tether.other(self)
		if other and not other.shielded():
			var passed := damage * tether.share
			damage -= passed
			other.receive({"damage": maxi(1, roundi(passed)), "crit": false, "blocked": false, "shared": true})
	if statuses.has(Enums.Status.FORTIFIED) and not result.get("dot", false):
		_flicker_shell()
	if shield > 0.0 and not result.get("dot", false):
		var r := EliteTraits.shielded_hit(damage, shield)
		shield = r[1]
		if shield <= 0.0:
			popup_text("Shield broken!", Color(0.6, 0.85, 1.0))
			if _shield_mesh:
				_shield_mesh.queue_free()
				_shield_mesh = null
		return r[0]
	return damage


# --- Buffs (GDD 17 A): what a buffed enemy looks like ---------------------------------------------

const BUFF_GOLD := Color(1.0, 0.82, 0.35)
const SUNDER_AMBER := Color(1.0, 0.55, 0.2)   # step 234: not red (red means danger to you)
var _marks: Node3D                # gold buff icons over its head
var _marks_key := ""              # which buffs they show (rebuilt only when that changes)
var _buff_fx := {}                # Enums.Status -> its particles
var _shell: MeshInstance3D        # Fortified's gold shell, flickering on hits


## Keeps the marks and particles in step with its buffs (they come and go with fields and orders).
func _update_buff_look() -> void:
	if statuses.active.is_empty() and _marks_key == "":
		return
	var buffs: Array = statuses.entries().filter(func(e): return e.buff).map(func(e): return e.kind)
	var marks := buffs.duplicate()
	if statuses.has(Enums.Status.SUNDERED):   # step 234: the one debuff with a mark over its head (your payoff window)
		marks.append(Enums.Status.SUNDERED)
	var key := str(marks) if not marks.is_empty() else ""
	if key == _marks_key:
		return
	_marks_key = key
	_refresh_marks(marks)
	for k in [Enums.Status.RALLIED, Enums.Status.HASTENED]:
		_buff_particles(k, k in buffs)


## A row of gold buff icons over its head (the HUD's glyphs; constant on-screen size); Sundered in amber.
func _refresh_marks(buffs: Array) -> void:
	if body_mesh == null or not is_inside_tree():
		return
	if _marks == null:
		_marks = Node3D.new()
		_marks.name = "BuffMarks"
		drawn().add_child(_marks)
	for c in _marks.get_children():
		c.queue_free()
	_marks.position.y = maxf(2.15, body_top + 0.35) + body_mesh.position.y
	_marks.scale = Vector3.ONE / maxf(scale.x, 0.1)
	for i in buffs.size():
		var vp := SubViewport.new()
		vp.size = Vector2i(64, 64)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		vp.add_child(UiIcon.make(UiIcon.status_kind(buffs[i]), SUNDER_AMBER if buffs[i] == Enums.Status.SUNDERED else BUFF_GOLD, 64.0, 0, false))
		_marks.add_child(vp)
		var sp := Sprite3D.new()
		sp.texture = vp.get_texture()
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.pixel_size = 0.4 / 64.0
		sp.no_depth_test = true
		sp.render_priority = 2
		sp.shaded = false
		sp.transparent = true
		sp.position.x = (i - (buffs.size() - 1) * 0.5) * 0.46
		_marks.add_child(sp)


## Rallied: gold motes drifting up round it. Hastened: streaks blown back from its feet.
func _buff_particles(p_kind: Enums.Status, on: bool) -> void:
	if not on:
		if _buff_fx.has(p_kind) and is_instance_valid(_buff_fx[p_kind]):
			var fx: CPUParticles3D = _buff_fx[p_kind]
			fx.emitting = false
			var fx_ref: WeakRef = weakref(fx)
			if is_inside_tree():
				get_tree().create_timer(1.2, false).timeout.connect(func():
					var f = fx_ref.get_ref()
					if f != null:
						f.queue_free())
			else:
				fx.queue_free()
		_buff_fx.erase(p_kind)
		return
	if _buff_fx.has(p_kind) and is_instance_valid(_buff_fx[p_kind]):
		return
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	p.local_coords = false
	p.color = BUFF_GOLD
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	p.gravity = Vector3.ZERO
	if p_kind == Enums.Status.RALLIED:
		mesh.size = Vector2(0.07, 0.07)
		p.amount = 14
		p.lifetime = 1.1
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.6
		p.direction = Vector3.UP
		p.spread = 15.0
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 0.9
		p.position.y = 0.9
	else:
		mesh.size = Vector2(0.05, 0.3)
		p.color = Color(1.0, 0.92, 0.65)
		p.amount = 10
		p.lifetime = 0.35
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.45
		p.emission_ring_inner_radius = 0.2
		p.emission_ring_height = 0.05
		p.direction = Vector3(0, 0.15, 1)
		p.spread = 10.0
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 2.5
		p.position.y = 0.12
	drawn().add_child(p)
	_buff_fx[p_kind] = p


## Fortified: a gold shell flickers round it as a blow lands.
func _flicker_shell() -> void:
	if body_mesh == null or not is_inside_tree():
		return
	if _shell == null:
		_shell = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.95
		sp.height = 1.9
		_shell.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(BUFF_GOLD, 0.0)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shell.material_override = mat
		_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shell.position.y = body_mesh.position.y
		drawn().add_child(_shell)
	var m := _shell.material_override as StandardMaterial3D
	m.albedo_color.a = 0.45
	_shell.create_tween().tween_property(m, "albedo_color:a", 0.0, 0.25)


func _on_barrier_broken() -> void:
	popup_text("Ward broken", Color(0.6, 0.6, 1.0))


func _on_died() -> void:
	_unlatch()
	_starmote_chain()
	RobotWreck.leave(self)   # step 219: a robot leaves a wreck (before the corpse is made)
	EnemyProfiles.drop_token(self)
	if squad and role == "commander":
		popup_text("The squad breaks!", Color(1.0, 0.85, 0.4))
		squad.break_squad(get_parent())
	if takes_underling():
		var u: Variant = underling.get_ref() if underling else null
		if u is Enemy and not (u as Enemy).is_dead():
			(u as Enemy).orphan()
	if EnemyProfiles.underling_duty(kind) == &"ward":
		_warden_fell()
	_clear_underling_fx()
	if has_trait(EliteTraits.Trait.VOLATILE) and is_inside_tree():
		_volatile_blast()
	GroupTactics.on_ally_down(self)
	# On-death effect (GDD 08, DeathEffect): the corpse stays for the fuse, then bursts.
	var death := DeathEffect.for_enemy(self) if is_inside_tree() else null
	if death:
		death.schedule()
		var at := global_position
		death.start(get_parent(), at, leave_corpse(death.blast_time() + DeathEffect.POP_LEN))
	else:
		leave_corpse()
	queue_free()


## Morale (GDD 17 H): an ally fell beside it. A brute takes it badly: Rallied (faster recoveries,
## never shorter tells).
func enrage() -> void:
	if is_dead() or statuses.has(Enums.Status.RALLIED):
		return
	popup_text("Enraged!", Color(1.0, 0.35, 0.2))
	apply_status(Enums.Status.RALLIED)


## A hurt skirmisher with few of its side left loses its nerve for a moment: a free punish.
func falter() -> void:
	if is_dead() or not can_be_stunned() or _state in [State.SPECIAL, State.TRAVEL, State.EMERGE]:
		return
	stun(GroupTactics.FALTER_TIME, "Falters!")


## Volatile: a telegraphed explosion where it died. Captures what it needs, since this enemy is freed.
func _volatile_blast() -> void:
	var tree := get_tree()
	var raw := stats.strength * dmg_mult * 2.0
	var elem := element
	var r := EliteTraits.VOLATILE_RADIUS * scale.x
	var t := AttackTelegraph.circle(get_parent(), global_position, r, EliteTraits.VOLATILE_DELAY)
	t.set_meta(&"no_parry", true)   # a parry can't answer it: no "parry now" cue (step 563)
	var hit_rng := RandomNumberGenerator.new()
	hit_rng.seed = rng.randi()
	t.landed.connect(func(center: Vector3, radius: float):
		for p in tree.get_nodes_in_group("players"):
			var pc := p as Combatant
			if pc and not pc.is_dead() and AttackTelegraph.point_in_circle(pc.global_position, center, radius, pc.telegraph_margin()):
				pc.receive(GroupTactics.blast_hit(pc, DamageCalc.roll(hit_rng,
					DamageCalc.unblockable(raw, pc.stats.spirit, pc.stats.get_res(elem)), false), "Volatile blast")))


# --- Brain --------------------------------------------------------------------------

## Two bodies on exactly the same spot can only be pushed apart upwards, every tick: a wave spawned from one gate
## point climbed over 200 m into the air and rained back down (step 389). So an enemy that finds another on its very spot
## as it starts steps 2 cm aside, each in its own direction (the golden angle keeps them all apart).
func _unstack() -> void:
	if _unstacked:
		return
	_unstacked = true
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < UNSTACK * 0.5:
			_spawn_count += 1
			global_position += Vector3(UNSTACK, 0, 0).rotated(Vector3.UP, _spawn_count * 2.39996)
			return


## Step 443: however it happened, an enemy that has dropped FELL_FOR under the last ground it stood on is put back there
## (or beside its target, when it never stood anywhere): one falling for ever kept its sealed room shut.
const FELL_FOR := 12.0
var _footing := Vector3.INF


func _mind_the_floor() -> void:
	if is_on_floor():
		_footing = global_position
		return
	var back := _footing
	if back == Vector3.INF:
		if not is_instance_valid(target):
			return
		back = target.global_position
	if global_position.y > back.y - FELL_FOR:
		return
	global_position = back + Vector3(0, 0.1, 0)
	velocity = Vector3.ZERO
	_knock = Vector3.ZERO
	snap_visual()


func _physics_process(delta: float) -> void:
	GroupTactics.run_clock(self, delta)
	_retry_t = maxf(_retry_t - delta, 0.0)
	if _state != State.WINDUP:
		hide_parry_call()
	if _state != State.TRAVEL and not _run_past.is_empty():
		_stop_run_past()
	_unstack()
	_tick = delta
	if _calm_far:
		if _calm_rest(delta):
			return
		delta = _calm_acc
	_calm_acc = 0.0
	_hurry_t -= delta
	if job != null and (_returning or _dormant() or not is_instance_valid(job.pc) or target != job.pc or job.pc.is_dead() or _state != State.MOVE):
		end_job()
	if _state != State.MOVE or _returning or _dormant():
		_hold = false   # it decides afresh the moment it is on the move again
		_since = 0.0
	if _state != State.LATCHED:
		_mind_the_floor()
	_plate_t -= delta
	if _plate_t <= 0.0:
		_plate_t = 0.25
		_plate_tick()
	_update_buff_look()
	_stun_guard = maxf(_stun_guard - delta, 0.0)
	_shield_ping_t = maxf(_shield_ping_t - delta, 0.0)
	if profile.get("underling", false):
		_bind_tick(delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if _state == State.LATCHED:   # clinging to a host (it needs no target of its own)
		_latch_step(delta)
		return
	if _knock.length_squared() > 0.0001:
		var step := _knock * MoveFeel.smooth(Tuning.KNOCKBACK_RATE, delta)
		_knock -= step
		if move_and_collide(step) != null:
			_knock = Vector3.ZERO   # a wall stops the push
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
		if rampager:
			target = Rampage.prey(self) if Rampage.prey(self) != null else target
	if not is_instance_valid(target):
		_stop()
		move_and_slide()
		return
	if _home == Vector3.INF:
		_home = global_position
	if rampager and not _rampage_awake():
		_stop()
		move_and_slide()
		return
	if role == "commander" and squad:
		squad.muster(get_tree(), delta)
		if not _dormant():
			squad.tick(delta)
	if _returning:
		_return_home(delta)
		move_and_slide()
		return
	if aggro_range > 0.0:
		_start_deciding(delta)
		_sentry(delta)
		_end_deciding()
		move_and_slide()
		return
	if can_leash and _state in [State.MOVE, State.WINDUP] and EnemyProfiles.past_leash(profile, _home, global_position, target.global_position):
		_give_up()
		move_and_slide()
		return
	_check_frenzy()
	_check_summon()
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var cd := delta * cd_rate * Tuning.ENEMY_CD_RATE   # an Elite's cooldowns run down faster (step 45 C)
	_special_cd -= cd
	_banner_cd -= cd
	_attack_cd -= cd
	_break_cd -= delta
	_bolt_cd -= cd
	_puff_cd -= cd
	_blink_cd -= cd
	_relatch_cd -= delta
	if statuses.has(Enums.Status.BLIND):   # step 303 (Sunlens): no new attack, special, bolt or blink while blind
		_attack_cd = maxf(_attack_cd, 0.2)
		_special_cd = maxf(_special_cd, 0.2)
		_bolt_cd = maxf(_bolt_cd, 0.2)
		_puff_cd = maxf(_puff_cd, 0.2)
		_blink_cd = maxf(_blink_cd, 0.2)
	if not _cable.is_empty():
		_cable_step(delta)
	if not _comet.is_empty():
		_comet_step(delta)
	if not guard.is_empty() or profile.has("glare_range"):
		RoyalGuards.tick(self, delta)
	if EnemyProfiles.underling_duty(kind) == &"mend":
		_mender_tick(delta)
	_open_t -= delta
	if _shell_t > 0.0:
		Ascended1.tick(self, delta)
	_clam_t -= delta
	_clam_cd -= cd
	_clam_window -= delta
	_timer -= delta
	match _state:
		State.MOVE:
			_since += delta
			if _hold:
				_hold = false
				_hold_course(delta)
			else:
				_decide(to, dist)
		State.WINDUP:
			_stop()
			face(to, delta, _turn() * 0.25)    # it tracks you a little while it winds up
			_say_heavy(dist)
			if _timer <= 0.0:
				_melee()
		State.RECOVER, State.DAZED:
			_stop()
			if _state == State.RECOVER and not _string.is_empty():
				face(to, delta, _turn() * 0.3)
			if _timer <= 0.0:
				if _state == State.RECOVER and not _string.is_empty():
					_next_blow()
				else:
					_state = State.MOVE
					EnemyProfiles.drop_token(self)
		State.SPECIAL:
			_stop()
			if not _pull.is_empty():
				_pull_step(delta)
			if _timer <= 0.0:
				EnemyProfiles.drop_token(self, "special")   # the tell is over: the next may start
				if _queued.is_valid():
					var q := _queued
					_queued = Callable()
					q.call()
				else:
					_state = State.MOVE
		State.TRAVEL:
			_travel_step(delta)
		State.EMERGE:
			# Climbing out (SpawnStyle): it can be hit, but it can't act yet.
			_stop()
			if _timer <= 0.0:
				_state = State.MOVE
	move_and_slide()


## What it does next while it is on the move (step 522: every other tick for the ordinary kinds). It counts down by
## _since, the time since it last decided.
func _decide(to: Vector3, dist: float) -> void:
	if job != null and _job_step(to, dist):
		return
	_start_deciding(_since)
	if lane != null and _lane_step(to, dist, _since):
		pass
	elif role == "commander" and _command(dist):
		pass
	elif squad and role != "commander" and squad.order != "" and _follow_order(to, dist, _since):
		pass
	elif _pack_play(to, _since):
		pass
	elif _break_cd <= 0.0 and profile.pattern in ["brute", "guard"] and GroupTactics.wants_guard_break(self, dist, _reach()) \
			and _facing_angle(to) < 40.0 and _token("special"):
		_start_guard_break()
	# The telegraph budget: only a couple of specials wind up on one player at once.
	elif _special_cd <= 0.0 and not (target is Enemy) and dist < _special_range() and dist >= profile.special_range[0] \
			and _special_ready(to) and _token("special"):
		_start_special()
	else:
		_pattern(to, dist, _since)
	_end_deciding()
	# A wave spawned at once would all decide on the same tick: every other one goes again on the next, then keeps step.
	if not _split:
		_split = true
		_paced_count += 1
		if _paced_count % 2 == 0:
			return
	_hold = _state == State.MOVE and _paced()


## One step of lane walking. True while it keeps to its lane (so nothing else moves it).
func _lane_step(to: Vector3, dist: float, delta: float) -> bool:
	if _lane_struck:
		_lane_struck = false
		_lane_waiting = false
		_lane_engaged = true
		_lane_calm = 0.0
	if lane_hold > 0.0 and not _lane_engaged:
		lane_hold -= delta
		_lane_still = 0.0
		_stop()
		return true
	if not _lane_engaged and dist < LANE_BLOCK and to.dot(_lane_heading()) > 0.0:
		_lane_engaged = true
		_lane_calm = 0.0
	if _lane_engaged:
		_lane_calm = 0.0 if dist < LANE_BLOCK else _lane_calm + delta
		if dist > LANE_DROP or _lane_calm > LANE_CALM:
			_lane_engaged = false
			lane_i = lane.rejoin_index(global_position)
			_lane_aim = -1
		else:
			return false
	var goal := lane.points[lane_i]
	var d := goal - global_position
	d.y = 0.0
	var last := lane_i == lane.points.size() - 1
	if d.length() < (3.0 if last else 1.4):
		if last:
			if lane_leak.is_valid():
				lane_leak.call(self)
			remove_from_group("enemies")
			queue_free()
		else:
			lane_i += 1
		return true
	if _lane_side_t > 0.0:
		_lane_side_t -= delta
		var side := Vector3(-d.z, 0.0, d.x).normalized() * _lane_side
		face(side, delta, _turn())
		_move_dir(side, 1.0)
		return true
	_lane_progress(d.length(), delta)
	face(d, delta, _turn())
	_move_dir(d.normalized(), 1.0)
	return true


## A walker pushed against a wall, prop or ward has nothing to free it (step 500): after LANE_STUCK s without getting
## closer to its point it takes up the lane again from where it stands and steps sideways, each time to the other side.
## Stuck twice on the way to one point, it gives that point up. Never a point behind it, and never past a fence's hold.
func _lane_progress(left: float, delta: float) -> void:
	if lane_i != _lane_aim:
		_lane_aim = lane_i
		_lane_best = left
		_lane_still = 0.0
		_lane_stalls = 0
		return
	if left < _lane_best - 0.3:
		_lane_best = left
		_lane_still = 0.0
		return
	_lane_waiting = _lane_queued()
	if _speed() <= 0.1 or _lane_waiting:
		return
	_lane_still += delta
	if _lane_still < LANE_STUCK:
		return
	_lane_still = 0.0
	_lane_best = INF
	_lane_stalls += 1
	var back := lane.rejoin_index(global_position)
	if back > lane_i:
		lane_i = back
	elif _lane_stalls > 1 and lane_i < lane.points.size() - 1:
		lane_i += 1
	_lane_side = -_lane_side
	_lane_side_t = LANE_SIDESTEP


## Waiting its turn: all that stops it is a walker that is held, fighting or itself waiting, so a column behind a fence
## or a fight stays in line. Two that merely jam each other are stuck like any other.
func _lane_queued() -> bool:
	var queued := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider() as Enemy
		if other != null and (other.lane_hold > 0.0 or other._lane_engaged or other._lane_waiting):
			queued = true
		elif c.get_normal().y < 0.7:
			return false
	return queued


func _lane_heading() -> Vector3:
	var d := lane.points[mini(lane_i, lane.points.size() - 1)] - global_position
	d.y = 0.0
	return d.normalized()


## The rot of the Rotbloom (GDD 19): a green-black crust over the creature and drifting spores.
func make_rot() -> void:
	rot_touched = true
	var crust := StandardMaterial3D.new()
	crust.albedo_color = Color(0.1, 0.17, 0.06, 0.55)
	crust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crust.roughness = 1.0
	for n in find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_overlay = crust
	var spores := CPUParticles3D.new()
	spores.amount = 10
	spores.lifetime = 1.8
	spores.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	spores.emission_sphere_radius = 0.5
	spores.direction = Vector3.UP
	spores.spread = 30.0
	spores.initial_velocity_min = 0.2
	spores.initial_velocity_max = 0.5
	spores.gravity = Vector3(0, 0.1, 0)
	spores.scale_amount_min = 0.05
	spores.scale_amount_max = 0.09
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 8   # 5-9 cm motes, ten a walker: a full sphere each drew over a million triangles in a siege (step 442)
	sm.rings = 4
	spores.mesh = sm
	var sp := StandardMaterial3D.new()
	sp.albedo_color = Color(0.38, 0.55, 0.18)
	sp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spores.material_override = sp
	spores.position.y = body_top * 0.6
	drawn().add_child(spores)


func _turn() -> float:
	return profile.get("turn", 8.0)


func _pattern(to: Vector3, dist: float, delta: float) -> void:
	match profile.pattern:
		"skirmish": _pattern_skirmish(to, dist, delta)
		"brute": _pattern_brute(to, dist, delta)
		"caster": _pattern_caster(to, dist, delta)
		"orbit": _pattern_orbit(to, dist, delta)
		"support": _pattern_support(to, dist, delta)
		"command": _pattern_command(to, dist, delta)
		"burrow": _pattern_burrow(to, dist, delta)
		"rooted": _pattern_rooted(to, dist, delta)
		"guard": _pattern_guard(to, dist, delta)
		"post": _pattern_post(to, dist, delta)
		"flock": _pattern_flock(to, dist, delta)
		"mimic": _pattern_mimic(to, dist, delta)
		"leech": _pattern_leech(to, dist, delta)
		"stalk": _pattern_stalk(to, dist, delta)


## How close it has to be to start a blow (bigger variants reach further).
func _reach() -> float:
	return profile.get("reach", 1.7) + scale.x * 0.4


## Darts in (zig-zagging), bites, hops back out; without an attack slot it circles at a distance.
func _pattern_skirmish(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var dir := to.normalized()
	var ring := float(profile.ring) * GroupTactics.ring_mult(self, _now())
	if dist < ring + 1.0 and not _token("melee"):
		if not _wait_turn(to):
			_circle(to, dist, ring, 0.8)
		return
	if dist < _reach():
		_begin_windup()
		return
	var zig := dir.rotated(Vector3.UP, 0.45 * sin(Sim.ms() * 0.006 + _sway))
	_move_dir(zig if dist > 2.5 else dir, 1.0)


## Walks where it faces and turns slowly, so you can get round its side.
func _pattern_brute(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var facing := _facing_angle(to)
	if dist < _reach() and facing < 40.0:
		if _token("melee"):
			_begin_windup()
			return
	if (dist < float(profile.ring) * GroupTactics.ring_mult(self, _now()) or blocking()) and not _token("melee"):
		if not _wait_turn(to):
			_stop()
		return
	if dist < _reach() * 0.8:
		_stop()
		return
	var fwd := forward()
	fwd.y = 0.0
	_move_dir(fwd.normalized(), clampf(1.0 - facing / 120.0, 0.2, 1.0))


## Roots itself at mid range; backs off if you come close and puffs you away if you get in.
func _pattern_caster(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var band: Array = profile.band
	if dist < float(profile.puff_range) and _puff_cd <= 0.0:
		_puff()
		return
	if dist > band[1]:
		_move_dir(to.normalized(), 1.0)
	elif dist < band[0]:
		_move_dir(-to.normalized(), 0.7)
	else:
		# Crossfire (GDD 17 H): shuffle round you, away from the other shooters' line.
		var drift := _crossfire()
		if drift != Vector3.ZERO and not profile.get("rooted", false):
			_move_dir(drift, 0.55)
		else:
			_stop()
	_try_bolt(dist)


## Which way to drift to keep its line of fire apart from the other shooters' (ZERO: it's clear).
func _crossfire() -> Vector3:
	if not is_inside_tree() or not is_instance_valid(target):
		return Vector3.ZERO
	_shooters_t -= _dt()
	if _shooters_t <= 0.0:
		_shooters_t = 0.5
		_shooters.clear()
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Enemy
			if e and e != self and not e.is_dead() and e.target == target and e.is_shooter() and not e._dormant():
				_shooters.append(weakref(e))
	var at: Array = []
	for w in _shooters:
		var e: Enemy = w.get_ref()
		if e and not e.is_dead():
			at.append(e.global_position)
	return GroupTactics.crossfire_drift(global_position, target.global_position, at)


## Circles you in the air at its orbit radius, now and then turning back the other way.
func _pattern_orbit(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(2.5, 4.0)
		_orbit_sign = -_orbit_sign
	var dir := to.normalized()
	var spread := _crossfire()
	if spread != Vector3.ZERO and (dir.cross(Vector3.UP) * _orbit_sign).dot(spread) < 0.0:
		_orbit_sign = -_orbit_sign   # crossfire: fly round the other way, away from the other shooter
		_strafe_timer = rng.randf_range(2.5, 4.0)
	var tangent := dir.cross(Vector3.UP) * _orbit_sign
	var radial := dir * clampf((dist - float(profile.orbit)) / 2.0, -1.0, 1.0)
	_move_dir((tangent + radial).normalized(), 1.0)
	_try_bolt(dist)


## Keeps its allies between itself and you; blinks away when you reach it.
func _pattern_support(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	if dist < float(profile.blink_range) and _blink_cd <= 0.0:
		_blink()
		return
	if orphaned and EnemyProfiles.underling_duty(kind) == &"ward":   # its commander fell: it runs
		_move_dir(-to.normalized(), 1.0)
		return
	var cover := hide_spot(global_position, target.global_position, _ally_positions())
	if cover != Vector3.INF:
		var go := cover - global_position
		go.y = 0.0
		if go.length() > 0.8:
			_move_dir(go.normalized(), 1.0)
		else:
			_stop()
	else:
		var band: Array = profile.band
		if dist > band[1]:
			_move_dir(to.normalized(), 1.0)
		elif dist < band[0]:
			_move_dir(-to.normalized(), 0.9)
		else:
			_stop()
	if not profile.get("no_bolt", false):
		_try_bolt(dist)


## Where a support hides: behind its allies' middle, as seen from the player (INF = no allies).
static func hide_spot(me: Vector3, player: Vector3, allies: Array) -> Vector3:
	if allies.is_empty():
		return Vector3.INF
	var mid := Vector3.ZERO
	for a in allies:
		mid += a
	mid /= allies.size()
	var away := mid - player
	away.y = 0.0
	if away.length() < 0.1:
		away = me - player
		away.y = 0.0
	return mid + away.normalized() * 3.0


func _ally_positions() -> Array:
	if EnemyProfiles.underling_duty(kind) == &"ward":
		var c := leader_enemy()
		if c:
			return [c.global_position]   # it keeps behind its commander, not the crowd
	var out := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Enemy and not e.is_dead() and e.aggro_range <= 0.0 \
				and e.global_position.distance_to(global_position) < 15.0:
			out.append(e.global_position)
	return out


## Holds a ring round you, sidestepping, while it waits for a turn to attack.
func _circle(to: Vector3, dist: float, ring: float, speed: float) -> void:
	var dir := to.normalized()
	_strafe_timer -= _dt()
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(1.2, 2.4)
		_strafe_sign = -_strafe_sign
	if dist > ring + 0.8:
		_move_dir(dir, speed)
	elif dist < ring - 0.8:
		_move_dir(-dir, speed)
	else:
		_move_dir(dir.cross(Vector3.UP) * _strafe_sign, speed * 0.7)


func _facing_angle(to: Vector3) -> float:
	var f := forward()
	f.y = 0.0
	return rad_to_deg(f.normalized().angle_to(to.normalized())) if to.length() > 0.01 else 0.0


func _token(p_kind: String) -> bool:
	if boss_rank != "":
		return true
	if conducted:
		return _retry_t <= 0.0
	if GroupTactics.holding(self, _now()):   # a pack play's shared tell: no blow starts yet
		return false
	var now := GroupTactics.now()
	var w: Array = _want.get(p_kind, [now, -10.0])   # [since, last asked]
	_want[p_kind] = [w[0] if now - float(w[1]) < WANT_KEEP else now, now]
	if _retry_t > 0.0:   # its last attack didn't fit the schedule: a moment, then again (step 562)
		return false
	if not EnemyProfiles.has_token(target, self, p_kind) and EnemyProfiles.must_wait(target, self, p_kind):
		return false
	var full := EnemyProfiles.holders(target, p_kind) >= EnemyProfiles.limit(p_kind) + EnemyProfiles.bonus(target, p_kind)
	var had := EnemyProfiles.take_token(target, self, p_kind)
	# Seizing an opening (GDD 17 H): it says so, so you learn why one more came in.
	if had and full and p_kind == "melee" and not _seized:
		_seized = true
		popup_text("Opening!", Color(1.0, 0.45, 0.2))
	elif not full:
		_seized = false
	return had


## How soon it should get a slot when they are short (EnemyProfiles.must_wait): 2 it has waited TOKEN_STARVE s, 1 you can see it,
## 0 you can't, -1 it isn't asking for one.
func want_rank(p_kind: String) -> int:
	if not _want.has(p_kind) or GroupTactics.now() - float(_want[p_kind][1]) > WANT_KEEP:
		return -1
	if GroupTactics.now() - float(_want[p_kind][0]) > Tuning.TOKEN_STARVE:
		return 2
	return 1 if _on_screen() else 0


func _on_screen() -> bool:
	if GroupTactics.now() >= _seen_next:
		_seen_next = GroupTactics.now() + 0.2
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		_seen = cam == null or cam.is_position_in_frustum(global_position + Vector3(0, 0.8, 0))
	return _seen


# --- Attack timing: booking (step 562, GDD 17 H; the rules are in GroupTactics) ----------------------

const WANT_KEEP := 0.5
## An Ordeal calls its blows (step 571, OrdealTideBell): it strikes only when `_retry_t` is let run out, takes no part in pack plays or
## jobs and needs no slot. `beat_at`: when its next blow should land, on GroupTactics' clock (-1: as soon as it can).
var conducted := false
var beat_at := -1.0
const BEAT_HOLD := 0.7
var _retry_t := 0.0          # its last attack didn't fit: s until it asks for a slot again
var _didnt_fit := false      # the special it just tried to start was refused
## Its own job while it waits for a turn (step 580, KindJob), and what jobs leave on it.
var job: KindJob
var _job_cd := 0.0           # on the game's clock: no new job before this
var petals := false          # a ripe bud wrapped it: the next blow is soaked up
var extra_star := false      # a Starstag's dim star came up: one more star in its next constellation
var _petal_fx: Node3D
var _flown_over: WeakRef     # the player it was spat over the head of
var _hurry := 1.0
var _hurry_t := 0.0
var _want := {}              # slot kind -> [since when it has wanted one, when it last asked] (GroupTactics.now)
var _seen := true
var _seen_next := -1.0


## Only blows on a player are booked. Bosses, and what fights a ward or another enemy, keep their own timing.
func _books() -> bool:
	return boss_rank == "" and target is PlayerController


## Books `parts` (GroupTactics.book): how much longer the tells are held, or -1 if they can't start now. Nothing else happens.
## `max_hold` 0: a tell that can't be held (a snare's own ring), so it waits for its moment instead.
func _fit(parts: Array, max_hold: float = GroupTactics.BEAT_MAX_HOLD) -> float:
	if not _books():
		return 0.0
	var hold := GroupTactics.book(target, parts, mode, max_hold)
	if hold >= 0.0:
		for p in parts:
			p.who._want.clear()
	elif _want.keys().any(func(k): return want_rank(k) == 2):   # it has waited long enough: the others make room
		GroupTactics.wait_for(target, self)
	return hold


## Books its own special before it starts: `hits` [[first, last]...] and `shapes` [[shown, lands, centre or INF, how many]...] in
## seconds from now (GroupTactics "Attack timing"). Returns the tell to use, held longer if the crowd's rhythm needs it, or -1:
## it can't start now; it has given its slot back and tries again shortly, so the caller just returns.
func _book(tell: float, hits: Array, shapes: Array, sure: bool = false) -> float:
	var hold := _fit([{"who": self, "hits": hits, "shapes": shapes, "sure": sure}])
	if hold < 0.0:
		_refuse("special")
		return -1.0
	return tell + hold


## The common case: it lands as its tell ends. `at`: its circle's centre (INF for a line or a cone).
func _book_tell(tell: float, at: Vector3 = Vector3.INF, sure: bool = false) -> float:
	return _book(tell, [[tell, tell]], [[0.0, tell, at, 1]], sure)


func _refuse(p_kind: String) -> void:
	EnemyProfiles.drop_token(self, p_kind)
	_retry_t = rng.randf_range(Tuning.ATTACK_RETRY[0], Tuning.ATTACK_RETRY[1])
	if p_kind == "ranged":   # it shoots on the move: whatever else it does goes on
		return
	_didnt_fit = true
	_state = State.MOVE
	_timer = 0.0
	_queued = Callable()


## Whose turn a kind's alternating specials are at: put back when the one it tried didn't fit, so it tries that one again.
const TURNS := [&"_rain_turn", &"_hex_turn", &"_surface_turn", &"_slam_turn", &"_pound_turn", &"_roots_turn", &"_croak_turn",
	&"_burrow_turn", &"_bulb_turn", &"_overseer_turn", &"_throw_turn", &"_tongue_owed", &"_feinted"]


## Where to lay a circle meant for the player, landing in `lands` s: under them; if another's live circle is there and they are on
## the move, ahead of them, to cut off the way out. (Nowhere clear: under them, and the booking makes it wait.)
func _circle_spot(lands: float) -> Vector3:
	var p := target.global_position
	if not _books() or not GroupTactics.crowded(target, self, p, lands):
		return p
	var v := Vector3(target.velocity.x, 0, target.velocity.z)
	if v.length() > 2.0:
		for ahead in [3.2, 4.6]:
			var spot: Vector3 = p + v.normalized() * ahead
			if not GroupTactics.crowded(target, self, spot, lands) and _wall_ahead(p, v, ahead + 0.5).is_empty():
				return spot
	return p


## Seconds into a run (`from`, along `dir`, `length` m at `speed`, catching within `radius`) until it reaches the target where it
## stands now; if it would pass it by, until it is nearest.
func _run_reach(from: Vector3, dir: Vector3, length: float, speed: float, radius: float) -> float:
	var to := target.global_position - from
	var flat := Vector2(to.x, to.z)
	var along := clampf(flat.dot(Vector2(dir.x, dir.z).normalized()), 0.0, length)
	var off := maxf(flat.length_squared() - along * along, 0.0)
	var r := radius + target.hit_radius() - 0.5
	return maxf(along - sqrt(maxf(r * r - off, 0.0)), 0.0) / maxf(speed, 0.01)


## The target has moved since it booked, or it has itself: how much faster (or slower) a run or a shot that would take `reach` s
## must go to arrive when it said, within `most` (so it never looks rushed; a shot, whose shooter drifts as it draws, has more play).
const BEAT_PACE := [0.8, 1.2]
const SHOT_PACE := [0.65, 1.45]
const SHOT_LATE := 0.05        # s after its booking a plain shot may land; one that would be later isn't fired

func _beat_pace(reach: float, most: Array = BEAT_PACE) -> float:
	var best := INF
	for b in (GroupTactics.booked_by(target, self) if _books() else []):
		for h in b.hits:
			var left: float = h[0] - GroupTactics.now()
			if absf(left - reach) < absf(best - reach):
				best = left
	if best == INF or reach < 0.05:
		return 1.0
	return clampf(reach / maxf(best, 0.01), most[0], most[1])


## What it booked for the plain shot it is drawing ({}: nothing).
func _shot_booking() -> Dictionary:
	if not is_instance_valid(target) or not _books():
		return {}
	for b in GroupTactics.booked_by(target, self):
		if b.sure and not b.flying and b.shapes.is_empty():
			return b
	return {}


## Whether a run down that line passes the target by.
func _run_misses(from: Vector3, dir: Vector3, length: float, radius: float) -> bool:
	var to := target.global_position - from
	var flat := Vector2(to.x, to.z)
	var d := Vector2(dir.x, dir.z).normalized()
	return (flat - d * clampf(flat.dot(d), 0.0, length)).length() > radius + target.hit_radius() - 0.5


## Seconds a shot of its takes to reach the target, starting `ahead` m in front of it.
func _flight(speed: float, size: float, ahead: float = 0.0) -> float:
	var to := target.global_position - global_position
	return maxf(Vector2(to.x, to.z).length() - ahead - size - Projectile.ENEMY_SHOT_GRACE - target.hit_radius() + 0.05, 0.0) / speed


## Whether there is a special slot free for a mate to join in (mates count toward the budget).
func _slot_free() -> bool:
	return not _books() or EnemyProfiles.holders(target, "special") - int(EnemyProfiles.has_token(target, self, "special")) \
		+ 2 <= EnemyProfiles.limit("special") + EnemyProfiles.bonus(target, "special")


## A pack move's mate takes its own special slot as its tell starts. None free: it gives its part up.
func _joins() -> bool:
	if not _books() or EnemyProfiles.take_token(target, self, "special"):
		return true
	GroupTactics.drop_part(self)
	_state = State.MOVE
	_special_cd = 0.5
	return false


func _special_tell() -> float:
	return float(profile.tell) * _tell_mult()


# --- Perception, leash --------------------------------------------------------------

## A dormant sentry: ambles about until it sees or hears you, takes a moment to notice ("?"),
## then commits ("!") and wakes its pack.
func _sentry(delta: float) -> void:
	if _home == Vector3.INF:
		_home = global_position
	_stop()
	if hp < max_hp:
		wake()
		return
	var p := target.global_position
	var mult := aggro_range / maxf(float(profile.sight), 0.1)
	var sees := EnemyProfiles.perceives(profile, global_position, forward(), p,
		Vector2(target.velocity.x, target.velocity.z).length(), _clear_line(target), mult)
	if _notice_t >= 0.0:
		var to := p - global_position
		to.y = 0.0
		face(to, delta, _turn())
		_notice_t -= delta
		if _notice_t <= 0.0:
			_notice_t = -1.0
			if sees or global_position.distance_to(p) <= aggro_range * 1.25:
				wake()
		return
	if sees:
		_notice_t = float(profile.notice) * windup_mult
		popup_text("?", Color(1.0, 0.95, 0.6))
		if profile.get("alarm", false):
			_raise_alarm()
		return
	if profile.has("sweep"):
		_post_sweep(delta)
	elif roam_next.is_valid():
		_roam(delta)
	elif wander_radius > 0.0:
		_wander(delta)


## A hunt's quarry on the move: leg after leg along the field's paths, a short pause at each end,
## leaving a trail. Home goes with it, so a chase that gives up ends where it was caught.
func _roam(delta: float) -> void:
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = TRAIL_EVERY
		trail.append(global_position)
		if trail.size() > TRAIL_MAX:
			trail.pop_front()
	if _roam_wait > 0.0:
		_roam_wait -= delta
		return
	if _roam_path.is_empty():
		_roam_path = roam_next.call()
		_roam_best = INF
		_roam_stuck = 0.0
		if _roam_path.is_empty():
			_roam_wait = 1.0
			return
	var to := _roam_path[0] - global_position
	to.y = 0.0
	if to.length() < 1.2:
		_roam_path.pop_front()
		_roam_best = INF
		if _roam_path.is_empty():
			_roam_wait = rng.randf_range(2.0, 4.0)
		return
	# Stuck on something (a rock, a pack mate): give up this leg and pick another.
	if to.length() < _roam_best - 0.05:
		_roam_best = to.length()
		_roam_stuck = 0.0
	else:
		_roam_stuck += delta
		if _roam_stuck > 3.0:
			_roam_path.clear()
			return
	face(to, delta, _turn())
	_move_dir(to.normalized(), 0.6)
	_home = global_position


## A clear line from its eyes to the target (walls and terrain block; other creatures don't).
func _clear_line(t: Node3D) -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), t.global_position + Vector3(0, 1.0, 0))
	q.exclude = [get_rid(), (t as CollisionObject3D).get_rid()] if t is CollisionObject3D else [get_rid()]
	var hit := space.intersect_ray(q)
	return hit.is_empty() or hit.collider is Combatant


## Makes this a dormant sentry with its kind's senses (range_mult scales them), ambling within
## `wander` metres of where it stands.
func make_sentry(wander: float = 0.0, range_mult: float = 1.0) -> void:
	aggro_range = float(profile.sight) * range_mult
	_sentry_range = aggro_range
	wander_radius = wander


## Step 345: it sank into a cloud sea (no wall rings an isle): the sky sets it back where it first stood.
func sky_return() -> void:
	if _home == Vector3.INF:
		return
	global_position = _home + Vector3(0, 0.1, 0)
	velocity = Vector3.ZERO
	_knock = Vector3.ZERO
	snap_visual()


## Too far from home: stop, walk back and heal up, and go back to watching.
func _give_up() -> void:
	if role == "commander" and squad:   # a commander that leashes takes its squad with it
		for e in squad.members():
			if e.can_leash and not e._returning and not e._dormant():
				e._give_up()
	_returning = true
	_hp_at_give_up = hp
	_home_best = INF
	_home_stuck = 0.0
	_state = State.MOVE
	EnemyProfiles.drop_token(self)
	GroupTactics.release(self)
	popup_text("...", Color(0.8, 0.8, 0.8))


func _return_home(delta: float) -> void:
	# Hit on the way back by someone near home: it turns and fights again.
	if hp < _hp_at_give_up and WorldPos.of(target).distance_to(_home) <= float(profile.leash) * 1.2:
		_returning = false
		return
	_hp_at_give_up = hp
	var here := WorldPos.of(self)
	var to := _home - here
	to.y = 0.0
	# Blocked on the way (a ledge, a rock): wherever it got to becomes home.
	if to.length() < _home_best - 0.1:
		_home_best = to.length()
		_home_stuck = 0.0
	else:
		_home_stuck += delta
	if _home_stuck > 1.5:
		_home = here
		to = Vector3.ZERO
	if to.length() < 0.6:
		_returning = false
		hp = max_hp
		aggro_range = _sentry_range if _sentry_range > 0.0 else float(profile.sight)
		_notice_t = -1.0
		_stop()
		return
	face(to, delta, _turn())
	_move_dir(to.normalized(), 1.2)


func _dormant() -> bool:
	return aggro_range > 0.0


## Wakes this enemy, and any dormant pack mates close by (they fight as a pack). A Hexlantern
## calls out to everything within its call range.
func wake() -> void:
	if aggro_range <= 0.0:
		return
	if _sentry_range <= 0.0:
		_sentry_range = aggro_range
	aggro_range = 0.0
	_notice_t = -1.0
	_set_asleep(false)
	if profile.has("first_rake"):
		# A flock comes at you at once: the first peels off moments after it wakes (one at a
		# time all the same: the rest wait for it).
		_special_cd = minf(_special_cd, rng.randf_range(profile.first_rake[0], profile.first_rake[1]))
	popup_text("!", Color(1.0, 0.85, 0.3))
	if not is_inside_tree():
		return
	var link: float = profile.get("call", PACK_LINK)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Enemy and e.aggro_range > 0.0 and e.global_position.distance_to(global_position) <= link:
			e.wake()


## A slow amble between random spots near home, with pauses.
func _wander(delta: float) -> void:
	_wander_wait -= delta
	if _wander_to == Vector3.INF or _wander_wait > 0.0:
		if _wander_wait <= 0.0:
			var a := rng.randf() * TAU
			_wander_to = _home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.3, 1.0) * wander_radius
		return
	var to := _wander_to - global_position
	to.y = 0.0
	if to.length() < 0.4:
		_wander_to = Vector3.INF
		_wander_wait = rng.randf_range(1.5, 4.0)
		return
	face(to, delta, 4.0)
	_move_dir(to.normalized(), 0.35)


func _nearest_player() -> Combatant:
	var best: Combatant = null
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as Combatant
		if pc and not pc.is_dead() and (best == null or
				pc.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = pc
	return best


## A Rampager idles until a player comes near (so it doesn't clear the field alone).
func _rampage_awake() -> bool:
	if _state != State.MOVE or rampage_gains > 0 or target is Enemy:
		return true
	for p in get_tree().get_nodes_in_group("players"):
		if p is Combatant and not p.is_dead() and p.global_position.distance_to(global_position) <= Rampage.WAKE_RANGE:
			return true
	return false


func _speed() -> float:
	return move_speed * (EliteTraits.FRENZY_SPEED if _frenzied else 1.0) * statuses.move_mult() * (_hurry if _hurry_t > 0.0 else 1.0)


## Tells and wind-ups: a status can slow them (Numb) but never shorten them (GDD 17 A: buffs
## never shorten a tell).
func _tell_mult() -> float:
	return windup_mult / minf(statuses.attack_speed_mult(), 1.0)


## Recoveries and cooldowns: Rallied shortens them (it punishes greed), Numb stretches them.
func _recover_mult() -> float:
	return windup_mult / statuses.attack_speed_mult()


## Shock at full stacks: it reels briefly (not a boss, and not again straight after a stun).
func _on_jolt(seconds: float) -> void:
	if RobotRules.is_robot(self):   # step 219: a robot short-circuits instead
		RobotRules.short_circuit(self)
		return
	if EnemyProfiles.underling_duty(kind) == &"mend":
		_skip_pulse = true
	if can_be_stunned():
		stun(seconds)


func _move_dir(dir: Vector3, mult: float) -> void:
	if profile.get("rooted", false) or (profile.get("pattern", "") in ["burrow", "stalk"] and not buried):
		_stop()   # a plant never moves; a burrower only moves under the ground
		return
	velocity.x = dir.x * _speed() * mult
	velocity.z = dir.z * _speed() * mult


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _check_frenzy() -> void:
	if has_trait(EliteTraits.Trait.FRENZIED) and not _frenzied and hp < max_hp * EliteTraits.FRENZY_HP:
		_frenzied = true
		dmg_mult *= EliteTraits.FRENZY_DMG
		popup_text("FRENZY!", Color(1.0, 0.3, 0.2))


## `at`, or the nearest spot to it on the way back to this enemy that is floor clear of the walls, or else one round it. Only a dungeon with
## walls of no straight line says which floor is open (`open_at`: the Lantern Deep's caves); anywhere else, `at`.
func _open_towards(at: Vector3) -> Vector3:
	var place := get_parent()
	if place == null or not place.has_method("open_at"):
		return at
	for k in 6:
		var p := at.lerp(global_position, k / 5.0)
		if place.open_at(p):
			return p
	var arm := at - global_position      # its back is to the wall: look round it, nearest to `at` first
	for k in range(1, 13):
		@warning_ignore("integer_division")
		var turn := (k + 1) / 2 * (1.0 if k % 2 else -1.0) * PI / 6.0
		var p := global_position + arm.rotated(Vector3.UP, turn)
		if place.open_at(p):
			return p
	return global_position


func _check_summon() -> void:
	if variant != Enums.Variant.SUPER_ELITE or _summoned_once or hp > max_hp * EliteTraits.SUPER_SUMMON_HP:
		return
	_summoned_once = true
	popup_text("Calls for help!", Color(1.0, 0.5, 0.5))
	for i in EliteTraits.SUPER_SUMMON_COUNT:
		var add := Enemy.new()
		add.overload = overload
		add.setup(kind, level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
		add.can_leash = can_leash      # where nobody may wander off (a sealed room, a stop in the Deep), the helpers don't either
		for g in get_groups():
			if String(g).begins_with("room_"):
				add.add_to_group(g)
		get_parent().add_child(add)
		var ang := TAU * i / EliteTraits.SUPER_SUMMON_COUNT
		add.global_position = _open_towards(global_position + Vector3(cos(ang), 0, sin(ang)) * 2.5 * scale.x)
		summoned.emit(add)


# --- Attacks ------------------------------------------------------------------------

func _special_range() -> float:
	return float(profile.special_range[1])


## Some specials need lining up first: the beetle only rolls where it's already facing.
func _special_ready(to: Vector3) -> bool:
	if profile.special == "roll":
		return _facing_angle(to) < 25.0
	if profile.special == "ward":
		return not _ally_positions().is_empty() or hp < max_hp
	if profile.special == "surface":
		return buried
	if profile.special == "lash":
		return _facing_angle(to) < float(profile.lash_angle) * 0.5
	if profile.special == "slam":
		return _facing_angle(to) < 30.0
	if profile.special == "lock" or profile.special == "prism":
		return _facing_angle(to) < 60.0 and _clear_line(target)
	if profile.special == "pound":   # the Bulwark: close for the pound, a run-up for the charge
		var due_charge: bool = int(profile.get("charge_every", 0)) > 0 and (_pound_turn + 1) % int(profile.charge_every) == 0
		if due_charge:
			return _facing_angle(to) < 25.0 and to.length() >= float(profile.charge_min)
		return to.length() <= float(profile.pound_range) + scale.x * 0.3
	if profile.special == "rake":
		return not flock_busy()
	if profile.special == "jet":
		return _facing_angle(to) < 35.0 and _clear_line(target)
	if profile.special == "grab":
		return buried and grab_free(target, _now())
	if profile.special == "latch":
		return _relatch_cd <= 0.0 and Latch.has_room(target) and _clear_line(target)
	return true


## The room an ambush enemy belongs to (&"" in the field).
func room_group() -> StringName:
	for g in get_groups():
		if String(g).begins_with("room_"):
			return g
	return &""


## Fights from range (casters, flyers, supports): the shooters of a squad.
func is_shooter() -> bool:
	return role in ["ranged", "caster", "support"]


## Step 651: what its hit on a player is worth by mode and level: regular enemies and Elites only (Tuning.BLOW_*).
func blow_mult(red: bool) -> float:
	return 1.0 if boss_rank != "" or variant == Enums.Variant.SUPER_ELITE else Tuning.blow_mult(red, level, int(mode))


## `expected` with that on it. A blow on Normal is raised to BLOW_CAP of `foe_hp` at most, and never lowered.
func raised_blow(expected: float, red: bool, foe_hp: float) -> float:
	var out := expected * blow_mult(red)
	if mode == Enums.Mode.NORMAL:
		out = clampf(out, expected, maxf(expected, foe_hp * Tuning.BLOW_CAP * blow_cap_share))
	return out


## A hit on a player. `guardable`: a raised shield blocks it (blows and shots; the telegraphed
## specials go through a guard, and only a parry or stepping out stops them).
func _deal(target_c: Combatant, expected: float, can_block: bool, guardable: bool = can_block, tag: String = "") -> void:
	if target_c is Enemy:   # a Rampager's blow on another enemy: lighter, and it learns from it
		expected *= Rampage.ENEMY_DMG
	else:
		expected = raised_blow(expected, not can_block and not guardable, target_c.max_hp)
	var result := DamageCalc.roll(rng, expected, can_block, target_c.stats.speed, stats.speed)
	# Unblockable hits are the telegraphed specials: a player can step out of them.
	result["telegraphed"] = not can_block
	result["guardable"] = guardable
	result["by"] = kind   # who dealt it (the balance report)
	if tag != "":
		result[tag] = true   # e.g. "guard_break" (a Bulwark Stance holds it, step 130)
	var before := target_c.hp
	target_c.receive(result, self)
	if rampager and target_c is Enemy:
		(target_c as Enemy).wake()
		Rampage.on_hit(self, target_c as Enemy)
		if target_c.is_dead():
			Rampage.on_kill(self)
	if affinity != Affinity.Kind.NONE and Affinity.landed(target_c, result, before):
		target_c.apply_status(Affinity.data(affinity).status, result.damage * Affinity.ON_HIT_DOT)
	if result.damage > 0.0 and not result.get("blocked", false):
		_aspect_hit(target_c, result.damage)
	if has_trait(EliteTraits.Trait.VAMPIRIC) and not is_dead():
		hp = minf(hp + result.damage * EliteTraits.VAMPIRIC_SHARE, max_hp)


func _players_where(pred: Callable) -> Array:
	return get_tree().get_nodes_in_group("players").filter(
		func(p): return p is Combatant and not p.is_dead() and pred.call(p))


## "Press block now", for a plain blow whose whole point is the parry: a flash and a shield-and-bang sign `up` over its head (a shape, not only
## a colour) with a chime (the Sluiceguard; step 651: the Ordeals' guardians too).
func show_parry_call(up := 0.8, flash_at := 1.8) -> void:
	Sfx.play("guard_up", global_position + Vector3(0, 1.6, 0), -2.0, Tuning.PARRY_CUE_PITCH)
	if not is_inside_tree():
		return
	ImpactFx.burst(get_parent(), global_position + Vector3(0, flash_at, 0), Vector3.UP, Color(1.0, 1.0, 0.85), 10)
	if _parry_call == null:
		_parry_call = _sign_label("◆ PARRY ◆", 56)
		_parry_call.position = Vector3(0, body_top + up, 0)
		add_child(_parry_call)
	_parry_call.visible = true


## Step 660: a slow, heavy hitter (a regular brute with one long wind-up, never a boss).
func is_heavy_hitter() -> bool:
	return boss_rank == "" and Encounter.ROLES.has(kind) and Encounter.role(kind) == "brute" and not profile.has("string") and float(profile.get("windup", 0.55)) >= Tuning.HEAVY_SIGN_WINDUP


## Its small sign, as long before the blow as the Sluiceguard's and true to a held one: one white diamond over its head and a soft tick, only
## for a player its blow would reach.
func _say_heavy(dist: float) -> void:
	if _heavy_said or _timer > Tuning.PARRY_WINDOW + Sluiceguard.CUE_LEAD or not is_heavy_hitter() \
			or not target is PlayerController or dist > _reach() + target.hit_radius():
		return
	_heavy_said = true
	Sfx.play("guard_up", global_position + Vector3(0, 1.2, 0), -8.0, Tuning.PARRY_CUE_PITCH)
	if _parry_call == null:
		_parry_call = _sign_label("◆", 72)
		_parry_call.position = Vector3(0, body_top + 0.45, 0)
		add_child(_parry_call)
	_parry_call.visible = true


func _sign_label(text: String, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.012
	l.font_size = size
	l.outline_size = 16
	l.modulate = Color(1.0, 1.0, 0.8)
	l.outline_modulate = Color(0.1, 0.12, 0.2)
	return l


func hide_parry_call() -> void:
	if _parry_call != null:
		_parry_call.visible = false


func _begin_windup() -> void:
	_state = State.WINDUP
	_heavy_said = false
	_timer = float(profile.get("windup", 0.55)) * _tell_mult()
	# A delay (GDD 17 E): now and then the blow is held a beat longer; the tell stays up all the
	# while, so it is still fair (it punishes mashing block, not reading).
	if profile.has("delay_chance") and rng.randf() < float(profile.delay_chance):
		_timer += float(profile.delay) * _tell_mult()
	# The schedule (GDD 17 H, step 562): the blow, or the whole string from its first to its last, is booked before it starts;
	# it holds its tell a little longer so it lands clear of the others', or it doesn't start.
	if beat_at > 0.0:   # an Ordeal's beat: the tell is only ever held longer for it
		_timer += clampf(beat_at - GroupTactics.now() - float(_blow_span(_timer)[0]), 0.0, BEAT_HOLD)
	var hold := _fit([{"who": self, "hits": [_blow_span(_timer)], "shapes": []}])
	if hold < 0.0:
		_refuse("melee")
		return
	_timer += hold
	var w := EnemyMoves.basic(kind, "windup", "windup")
	# A wind-up keyed with its contact frame (the tell inside the action) ends on the blow.
	animate(w, _timer / float(EnemyMoves.CONTACT[w]) if EnemyMoves.CONTACT.has(w) else _timer + 0.1)
	_stop()


## When its basic attack lands, from its wind-up's start: [first blow, last blow].
func _blow_span(windup: float) -> Array:
	var span := [windup, windup]
	var at := windup
	for i in (profile.get("string", []) as Array).size():
		var length: float = float(profile.string_time[i]) * (_recover_mult() if i > 0 else 1.0)
		span[1] = at + CreatureModel.contact_time(profile.string[i], length)
		if i == 0:
			span[0] = span[1]
		at += length + 0.02   # a tick goes by between two blows
	return span


## The basic blow at the end of the wind-up (blockable).
func _melee() -> void:
	_state = State.RECOVER
	_timer = float(profile.get("recover", 0.7)) * _recover_mult()
	if not is_instance_valid(target):
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if profile.has("string"):
		_string = (profile.string as Array).duplicate()
		_next_blow()
		return
	animate(EnemyMoves.basic(kind, "strike", "strike"), 0.4)
	Sfx.play("whoosh", global_position + Vector3(0, 1, 0), -13.0, 0.8 * size_pitch())
	if to.length() <= _reach() + target.hit_radius() and _facing_angle(to) < 70.0:
		_deal(target, DamageCalc.physical(0.0, stats.strength * dmg_mult, 0.0, 1.0,
			target.stats.defense, target.stats.get_res(element)), true)
		if profile.has("slow_time") and not target.is_dead():   # the Brood Frog's bite: Slow
			target.apply_status(Enums.Status.CHILL, 0.0, false, float(profile.slow_time))
		if profile.has("bash_shove") and _state != State.DAZED and target.has_method("shove"):   # a shield bash
			target.shove(to.normalized() * float(profile.bash_shove))
	if _state == State.DAZED:   # parried
		return
	if profile.pattern == "skirmish":
		# Bite and get out: a hop straight back.
		var back := -to.normalized() if to.length() > 0.01 else -forward()
		_begin_travel(back, float(profile.hop_back), float(profile.hop_back) / 0.4, "gh_hop_back",
			0.0, Callable(), State.RECOVER, _timer)


## A shot from range when its cooldown is up and it has a slot.
func _try_bolt(dist: float) -> void:
	if _bolt_cd > 0.0 or dist > 13.0 or not _clear_line(target):
		return
	if profile.has("thorns"):
		_thorns(dist)
		return
	if not _token("ranged"):
		return
	var lands := shot_lands()
	var hold := _fit([GroupTactics.part(self, lands, -1.0, Vector3.INF, true)])
	if hold < 0.0:
		_refuse("ranged")
		return
	_bolt_cd = float(profile.bolt_cd) * _recover_mult()
	_shoot(lands + hold)


func _bolt_speed() -> float:
	return float(profile.get("bolt_speed", 16.0 if role != "ranged" else 22.0))


## Seconds from starting a plain shot until it reaches the target.
func shot_lands() -> float:
	return CreatureModel.contact_time(EnemyMoves.basic(kind, "shot", "shoot"), 0.5) + _flight(_bolt_speed(), 0.2) \
		+ (JobGround.tide_delay(global_position, target.global_position, _bolt_speed()) if not JobGround.live.is_empty() else 0.0)


## The shot, drawn back longer if it is to reach the target later than it would (`lands` s from now).
func _shoot(lands: float) -> void:
	var shot := EnemyMoves.basic(kind, "shot", "shoot")
	var natural := CreatureModel.contact_time(shot, 0.5)
	var delay := maxf(lands - _flight(_bolt_speed(), 0.2), natural)
	animate(shot, 0.5 * delay / natural if natural > 0.0 else 0.5)
	if is_inside_tree() and delay > 0.0:
		get_tree().create_timer(delay, false).timeout.connect(_fire_bolt)
	else:
		_fire_bolt()


func _fire_bolt() -> void:
	var b := _shot_booking()
	if not b.is_empty() and is_inside_tree() and not is_dead():
		var left: float = b.hits[0][0] - GroupTactics.now()
		var flight := _flight(_bolt_speed(), 0.2)
		var early := left - flight / SHOT_PACE[0]
		if early > 0.02:   # you came closer while it drew: even its slowest shot would be early, so it holds it
			get_tree().create_timer(early, false).timeout.connect(_fire_bolt)
			return
		if flight / SHOT_PACE[1] - left > SHOT_LATE:   # it got too far away (a blink, a dive): it lets this one go and draws again
			GroupTactics.unbook(target, b)
			_refuse("ranged")
			_bolt_cd = 0.0
			return
	EnemyProfiles.drop_token(self, "ranged")
	GroupTactics.make_sure(self, Vector3.INF, true)
	if not is_inside_tree() or is_dead() or not is_instance_valid(target):
		return
	var aim := target.global_position - global_position
	aim.y = 0.0
	var color: Color = {"caster": Color(0.3, 0.7, 1.0), "ranged": Color(1.0, 1.0, 0.5),
		"support": Color(0.6, 0.3, 0.9)}.get(role, Color.WHITE)
	var spell_like := role != "ranged"
	var p := Projectile.fire(get_parent(), global_position + Vector3(0, 1.0 + body_mesh.position.y * 0.5, 0),
		aim, _bolt_speed() * _beat_pace(_flight(_bolt_speed(), 0.2), SHOT_PACE), 16.0, func(t: Combatant): _bolt_hit(t, spell_like),
		color, false, 0.2)
	p.target_group = &"enemies" if target is Enemy else &"players"
	p._hit[get_instance_id()] = true    # a Rampager's bolt never hits its own shooter


func _bolt_hit(t: Combatant, spell_like: bool) -> void:
	if spell_like:
		_deal(t, DamageCalc.spell(14.0, stats.wisdom * dmg_mult, 0.0, t.stats.spirit, t.stats.get_res(element)), false, true)
	else:
		_deal(t, DamageCalc.physical(0.0, stats.strength * dmg_mult * 0.8, 0.0, 1.0,
			t.stats.defense, t.stats.get_res(element)), true)


## The kind's telegraphed special (GDD 08 roster).
func _start_special() -> void:
	_state = State.SPECIAL
	_didnt_fit = false
	var turns: Array = TURNS.map(func(t): return get(t))
	var learned := rampager and not rampage_abilities.is_empty()
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1])
	var tell: float = float(profile.tell) * _tell_mult()
	match profile.special:
		"pounce": _pounce(tell, Vector3.INF, true)
		"roll": _roll(tell)
		"bulbs": _bulbs(tell)
		"dive":
			_rain_turn += 1
			if int(profile.get("curtain_every", 0)) > 0 and _rain_turn % int(profile.curtain_every) == 0:
				_aurora(float(profile.curtain_tell) * _tell_mult())
			elif int(profile.get("rain_every", 0)) > 0 and _rain_turn % int(profile.rain_every) == 0:
				_spore_rain(float(profile.rain_tell) * _tell_mult())
			else:
				_dive(tell)
		"ward":
			_hex_turn += 1
			if _hex_turn % 2 == 0 and _tether_pair().size() == 2:
				_tether(tell)
			else:
				_ward(tell)
		"overseer": _overseer_special()
		"command":
			_burrow_turn += 1
			if int(profile.get("burrow_every", 0)) > 0 and _burrow_turn % int(profile.burrow_every) == 0 \
					and _burrow_order():
				pass
			else:
				_command_special(tell)
		"surface":
			_surface_turn += 1
			if int(profile.get("heave_every", 0)) > 0 and _surface_turn % int(profile.heave_every) == 0:
				_heave(tell * 1.15)
			else:
				_surface(tell)
		"lash": _lash(tell)
		"lock": _lock(tell)
		"prism": _prism(tell)
		"pound":
			_pound_turn += 1
			if int(profile.get("charge_every", 0)) > 0 and _pound_turn % int(profile.charge_every) == 0:
				_charge(float(profile.charge_tell) * _tell_mult())
			else:
				_pound(tell)
		"slam":
			_slam_turn += 1
			if int(profile.get("scuttle_every", 0)) > 0 and _slam_turn % int(profile.scuttle_every) == 0:
				_scuttle(tell)
			else:
				_slam(tell)
		"rake":
			_rake(tell, true)
		"leap": _toad_special(tell)
		"lion_pounce": RoyalGuards.lion_pounce(self, tell)
		"gravity_ring": RoyalGuards.gravity_ring(self, tell)
		"constellation": RoyalGuards.constellation(self, tell)
		"latch": _latch_hop(tell)
		"grab": _root_grab(tell)
		"jet":
			_roots_turn += 1
			if int(profile.get("roots_every", 0)) > 0 and _roots_turn % int(profile.roots_every) == 0:
				_root_lane(float(profile.roots_tell) * _tell_mult())
			else:
				_jet(tell)
		_:
			_timer = 0.5
	if _didnt_fit:   # no room in the crowd's rhythm: its slot is back, it tries the same one again shortly
		for i in TURNS.size():
			set(TURNS[i], turns[i])
		_special_cd = 0.0
		return
	if learned:
		_rampage_rotate()


## Gristlehop: crouches, then leaps through the air onto the circle as it lands. A leader (`lead`)
## sets off a relay: up to relay_max pack mates close by follow it relay_gap apart, each with its
## own circle where you are when its tell starts, landing the mode's gap after the one before, and its own special slot
## (step 562). `at`: a spot to pounce on instead of you (a pack combo).
func _pounce(tell: float, at: Vector3 = Vector3.INF, lead: bool = false) -> void:
	if at == Vector3.INF:
		at = _circle_spot(tell)
	if lead:
		tell = _book_relay(tell, at)
		if tell < 0.0:
			return
	else:
		GroupTactics.make_sure(self, at)
	var t := AttackTelegraph.circle(get_parent(), at, 2.2 * scale.x, tell)
	t.landed.connect(_on_slam_landed)
	var flight := 0.35
	animate(EnemyMoves.basic(kind, "windup", "gh_coil"), tell - flight)
	_timer = maxf(tell - flight, 0.05)
	_queued = func():
		var to := at - global_position
		to.y = 0.0
		_begin_travel(to.normalized() if to.length() > 0.01 else forward(), to.length(), to.length() / flight,
			"gh_leap", 0.0, Callable(), State.RECOVER, 0.6 * _recover_mult())


## Books a pounce and its relay: as many mates as fit, each landing the relay's gap or the mode's after the one before,
## whichever is longer.
func _book_relay(tell: float, at: Vector3) -> float:
	var mates := _relay_mates()
	var apart := maxf(float(profile.get("relay_gap", 0.5)), GroupTactics.gap(mode) + Tuning.CONTACT_SLACK)
	for n in range(mates.size(), -1, -1):
		var parts := [GroupTactics.part(self, tell, tell, at, true)]
		var waits: Array = []
		var lands := tell
		for i in n:
			var its: float = mates[i]._special_tell()
			waits.append(maxf(lands + apart - its, 0.0))
			lands = waits[i] + its
			parts.append({"who": mates[i], "hits": [[lands, lands]], "shapes": [[waits[i], lands, at, 1]]})
		var hold := _fit(parts)
		if hold >= 0.0:
			for i in n:
				mates[i].relay_pounce(waits[i] + hold)
			return tell + hold
	_refuse("special")
	return -1.0


## Rustcarapace: curls up (the tell), then rolls down the line; anything in its way is hit once.
## A wall in the way turns it: it ricochets once (the telegraph shows both legs from the start).
## At the end, if you're within stomp_range, it rears and stomps a ring (its own tell); then it
## comes up dazed: the time to punish it.
func _roll(tell: float) -> void:
	var dir := forward()
	dir.y = 0.0
	dir = dir.normalized()
	var length := minf(global_position.distance_to(target.global_position) + 4.0, 11.0)
	var width := 1.6 * scale.x
	var legs := roll_legs(global_position, dir, length)
	var speed := float(profile.roll_speed)
	var catch := width * 0.5 + 0.3
	var reach := _run_reach(global_position, dir, legs[0].length, speed, catch)
	var bounce: float = legs[0].length / speed if legs.size() > 1 else 0.0
	if legs.size() > 1 and _run_misses(global_position, dir, legs[0].length, catch):
		reach = bounce + _run_reach(legs[1].start, legs[1].dir, legs[1].length, speed, catch)
	tell = _book(tell, [[tell + reach, tell + reach]], [[0.0, tell + bounce, Vector3.INF, 1]])
	if tell < 0.0:
		return
	AttackTelegraph.line(get_parent(), global_position, dir, legs[0].length, width, tell)
	if legs.size() > 1:
		# The second leg's line stays up until the beetle reaches the bounce.
		AttackTelegraph.line(get_parent(), legs[1].start, legs[1].dir, legs[1].length, width,
			tell + legs[0].length / speed)
	animate("rc_curl", tell)
	_timer = tell
	var hit_fn := func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.6,
		pc.stats.spirit, pc.stats.get_res(_elem(Enums.Element.GROUND))), false)
	var finish := func():
		_field_on_arrival = false
		_affinity_field(global_position)
		_roll_end()
	_queued = func():
		if legs.size() > 1:
			_begin_travel(dir, legs[0].length, speed, "rc_roll", width * 0.5 + 0.3, hit_fn,
				State.DAZED, 0.0, "", func():
					var already: Array = _travel.hit
					Sfx.play("slam_light", global_position + Vector3(0, 0.6, 0), -4.0)
					get_tree().call_group("camera_rig", "add_trauma", 0.15)
					_begin_travel(legs[1].dir, legs[1].length, speed, "rc_roll", width * 0.5 + 0.3, hit_fn,
						State.DAZED, 0.0, "", finish)
					_travel.hit = already)
		else:
			_begin_travel(dir, legs[0].length, speed, "rc_roll", width * 0.5 + 0.3, hit_fn,
				State.DAZED, 0.0, "", finish)


## Where a roll goes: one leg, or two if a wall is in the way (stopping short of it, then off it
## at the mirror angle for what's left, at most bounce_max, and short of any wall on that leg).
## Each {start, dir, length}.
func roll_legs(from: Vector3, dir: Vector3, length: float) -> Array:
	var hit := _wall_ahead(from, dir, length + 0.6)
	if hit.is_empty():
		return [{"start": from, "dir": dir, "length": length}]
	var first := maxf(from.distance_to(Vector3(hit.position.x, from.y, hit.position.z)) - 0.7, 0.0)
	var legs := [{"start": from, "dir": dir, "length": first}]
	var n: Vector3 = hit.normal
	n.y = 0.0
	if n.length() < 0.1:
		return legs
	var out := ricochet(dir, n)
	var start := from + dir * first
	var rest := minf(length - first, float(profile.get("bounce_max", 7.0)))
	var hit2 := _wall_ahead(start, out, rest + 0.6)
	if not hit2.is_empty():
		rest = minf(rest, maxf(start.distance_to(Vector3(hit2.position.x, start.y, hit2.position.z)) - 0.7, 0.0))
	if rest > 0.5:
		legs.append({"start": start, "dir": out, "length": rest})
		ricochets += 1
	return legs


## The direction off a wall with normal `n` (the mirror angle, flat).
static func ricochet(dir: Vector3, n: Vector3) -> Vector3:
	var nn := Vector3(n.x, 0, n.z).normalized()
	var d := Vector3(dir.x, 0, dir.z).normalized()
	return (d - 2.0 * d.dot(nn) * nn).normalized()


## The first wall (a static body) along a flat ray at body height, or {}.
func _wall_ahead(from: Vector3, dir: Vector3, length: float) -> Dictionary:
	if wall_probe.is_valid():
		return wall_probe.call(from, dir, length)
	if not is_inside_tree():
		return {}
	var space := get_world_3d().direct_space_state
	var a := from + Vector3(0, 0.6, 0)
	var b := a + Vector3(dir.x, 0, dir.z).normalized() * length
	var exclude: Array[RID] = [get_rid()]
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(a, b)
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return {}
		if hit.collider is StaticBody3D:
			return hit
		exclude.append(hit.rid)
	return {}


## The end of a roll: a stomp ring if you're close, otherwise straight into its daze.
func _roll_end() -> void:
	var dazed := float(profile.dazed) * _recover_mult()
	var stomp := float(profile.get("stomp_tell", 0.0)) * _tell_mult()
	var hold := 0.0
	var close: bool = is_instance_valid(target) and not target.is_dead() and \
			Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length() \
			<= float(profile.get("stomp_range", 0.0))
	if close:
		hold = _fit([GroupTactics.part(self, stomp, stomp, global_position, true)])   # no room for it: straight into its daze
	if close and hold >= 0.0:
		_stomp(stomp + hold, dazed)
	else:
		_state = State.DAZED
		_timer = dazed
		animate("rc_dazed", dazed)


## Rustcarapace's follow-up: rears up (the ring fills round it), then stomps it down.
func _stomp(tell: float, dazed_after: float) -> void:
	_state = State.SPECIAL
	_timer = tell
	var r := float(profile.stomp_radius) * scale.x
	animate("rc_stomp", tell / EnemyMoves.CONTACT["rc_stomp"])
	var t := AttackTelegraph.circle(get_parent(), global_position, r, tell)
	t.landed.connect(_on_slam_landed)
	_queued = func():
		_state = State.DAZED
		_timer = dazed_after
		animate("rc_dazed", dazed_after)


## Mirebulb: bulb patterns by turns (GDD 17 E, shaped volleys, each with a way out):
##   line   a row of bulbs from in front of it, through you and past you (step aside)
##   ring   one under you and a ring round you with one gap (walk out through it); a Gristlehop
##          close by pounces into the gap a beat later (a pack combo: both tells show at once)
##   trail  bulbs one after another where you are, every trail_gap s (keep moving)
## One burst hits you once per pattern; the first bulb leaves its affinity's field.
func _bulbs(tell: float) -> void:
	var pats: Array = profile.get("patterns", ["line"])
	var pat: String = pats[_bulb_turn % pats.size()]
	_bulb_turn += 1
	var aim := _circle_spot(tell)
	var spots := bulb_spots(pat, global_position, aim)
	var hit := {}
	match pat:
		"trail":
			var each := float(profile.trail_tell) * _tell_mult()
			var gap := maxf(float(profile.trail_gap), each * 0.55)   # no more than two of its circles lie at once: the whole budget
			var n := int(profile.trail_count)
			var ends := gap * (n - 1) + each
			var wait := _book(0.0, [[each, ends]], [[0.0, ends, aim, 2]], true)   # it holds the floor for as long as it runs
			if wait < 0.0:
				return
			animate("mb_chase", wait + gap * n + each)
			_timer = wait + gap * n + 0.3
			for i in n:
				var drop := func():
					if is_dead() or not is_inside_tree() or not is_instance_valid(target):
						return
					var t := AttackTelegraph.circle(get_parent(), target.global_position, 1.3 * scale.x, each)
					t.landed.connect(_on_bulb_burst)
				if wait + gap * i <= 0.0:
					drop.call()
				elif is_inside_tree():
					get_tree().create_timer(wait + gap * i, false).timeout.connect(drop)
			return
		"ring":
			tell = _book_combo(tell, aim, spots.gap)
			if tell < 0.0:
				return
			animate("mb_root", tell + 0.2)
			_timer = tell + 0.2
		_:
			tell = _book_tell(tell, aim, true)
			if tell < 0.0:
				return
			animate("mb_plant", 0.9)
			_timer = 1.0
	for i in spots.bulbs.size():
		var t := AttackTelegraph.circle(get_parent(), spots.bulbs[i], float(spots.radius) * scale.x, tell)
		t.landed.connect(func(center: Vector3, r: float): _bulb_burst_once(center, r, hit))
		if i == 0:
			t.landed.connect(func(center: Vector3, _r: float): _affinity_field(center))


## Where a pattern's bulbs go: {bulbs: [centres], radius, gap (the ring's way out, or INF)}.
func bulb_spots(pat: String, from: Vector3, at: Vector3) -> Dictionary:
	var out := {"bulbs": [], "radius": 1.6, "gap": Vector3.INF}
	match pat:
		"line":
			var to := Vector3(at.x - from.x, 0, at.z - from.z)
			var dir := to.normalized() if to.length() > 0.1 else forward()
			var far := to.length() + 2.5
			var n := 5
			out.radius = 1.2
			for i in n:
				out.bulbs.append(from + dir * lerpf(1.8, far, float(i) / (n - 1)))
		"ring":
			var r := float(profile.get("ring_radius", 3.0))
			var count := int(profile.get("ring_count", 6))
			var skip := rng.randi_range(0, count - 1)
			var a0 := rng.randf() * TAU
			out.radius = 1.3
			out.bulbs.append(at)
			for i in count:
				var a := a0 + TAU * i / count
				var p := at + Vector3(cos(a), 0, sin(a)) * r
				if i == skip:
					out.gap = p
				else:
					out.bulbs.append(p)
		_:
			out.bulbs.append(at)
	return out


func _bulb_burst_once(center: Vector3, radius: float, hit: Dictionary) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		if hit.has(pc):
			continue
		hit[pc] = true
		_deal(pc, DamageCalc.spell(30.0, stats.wisdom * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(_elem(Enums.Element.WATER))), false)


## The ring's pack combo: the nearest free Gristlehop, if there is a special slot for it, pounces into the gap combo_delay s after
## the bulbs burst, or the mode's gap if that is longer. Books both; no hop to join in, or no room for it: the ring alone.
func _book_combo(tell: float, at: Vector3, into: Vector3) -> float:
	var hops: Array = []
	if into != Vector3.INF and _slot_free():
		hops = _free_allies("Gristlehop", float(profile.get("combo_range", 10.0)), 1)
	if not hops.is_empty():
		var hop: Enemy = hops[0]
		var after := maxf(float(profile.combo_delay) * _tell_mult(), GroupTactics.gap(mode) + Tuning.CONTACT_SLACK)
		var lands := maxf(tell + after, hop._special_tell())
		var hold := _fit([GroupTactics.part(self, tell, tell, at, true), GroupTactics.part(hop, lands, lands, into, true)])
		if hold >= 0.0:
			hop.combo_pounce(into, lands + hold)
			return tell + hold
	return _book_tell(tell, at, true)


## Mirebulb up close: a quick squash-and-burst around itself that pushes you away.
func _puff() -> void:
	var tell := _book_tell(float(profile.puff_tell) * _tell_mult(), global_position, true)
	if tell < 0.0:
		_puff_cd = _retry_t
		return
	_state = State.SPECIAL
	_puff_cd = float(profile.puff_cd)
	var r: float = float(profile.puff_radius) * scale.x
	animate("mb_puff", tell / EnemyMoves.CONTACT["mb_puff"])
	_timer = tell + 0.3
	var t := AttackTelegraph.circle(get_parent(), global_position, r, tell)
	t.landed.connect(func(center: Vector3, radius: float):
		if not is_inside_tree() or is_dead():
			return
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.spell(10.0, stats.wisdom * dmg_mult * 0.6, 0.0, pc.stats.spirit,
				pc.stats.get_res(_elem(Enums.Element.WATER))), false)
			var away: Vector3 = pc.global_position - center
			away.y = 0.0
			if pc.has_method("shove"):
				pc.shove(away.normalized() * 9.0))


## Stormwing: rears up wings flared (the tell), then dives along the line and out the far end.
## A leader calls a second Stormwing close by to dive with it from its own side, the same tell,
## so the lines cross at you (an X). On Hard a lone one's first rear-up is a feint: it sags,
## rears again and dives `feint` s later (the line stays up the whole time).
func _dive(tell: float, lead: bool = true) -> void:
	var feint := false
	if lead:
		var reach := _dive_reach()
		var mate: Enemy = null
		var partners: Array = _free_allies(kind, float(profile.get("cross_range", 14.0)), 1) if _slot_free() else []
		if not partners.is_empty():
			# They cross you at the same moment (one parry answers both): the nearer one rears up a little longer.
			var its: float = partners[0]._dive_reach()
			var lands := tell + maxf(reach, its)
			var hold := _fit([_dive_part(lands, lands - reach, 1), partners[0]._dive_part(lands, lands - its, 1)])
			if hold >= 0.0:
				mate = partners[0]
				_bombs_on_you = 1
				mate._bombs_on_you = 1
				tell = lands + hold - reach
				mate.cross_dive(lands + hold - its)
		if mate == null:
			if mode >= Enums.Mode.HARD and not _feinted:
				_feinted = true
				feint = true
				tell += float(profile.get("feint", 0.6)) * _tell_mult()
			var alone := _dive_part(tell + reach, tell, EnemyProfiles.SPECIAL_TOKENS)
			tell = _book(tell, alone.hits, alone.shapes)
			if tell < 0.0:
				return
			_bombs_on_you = EnemyProfiles.SPECIAL_TOKENS
	var dir := target.global_position - global_position
	dir.y = 0.0
	dir = dir.normalized()
	var length := _dive_length()
	var width := 1.6 * scale.x
	AttackTelegraph.line(get_parent(), global_position, dir, length, width, tell)
	animate("sw_feint" if feint else "sw_rear", tell)
	_timer = tell
	_queued = func():
		_field_on_arrival = true
		var speed := float(profile.dive_speed) * _beat_pace(_run_reach(global_position, dir, length, float(profile.dive_speed), width * 0.5 + 0.3))
		_begin_travel(dir, length, speed, "sw_dive", width * 0.5 + 0.3,
			func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.6,
				pc.stats.spirit, pc.stats.get_res(_special_elem(Enums.Element.THUNDER))), false),
			State.RECOVER, 0.5 * _recover_mult())
		if profile.get("dive_spores", false):
			_drop_along(length / speed, int(profile.spore_count))


func _dive_length() -> float:
	return minf(global_position.distance_to(target.global_position) + 4.0, 14.0)


## A dive's part in the schedule: its line, and up to `bombs` of those a Sporewing drops on the way that come down on you.
func _dive_part(lands: float, tell: float, bombs: int) -> Dictionary:
	var out := GroupTactics.part(self, lands, tell)
	if profile.get("dive_spores", false):
		# The last that can reach you drops a bomb's radius past you (and the dive may be running a little slow: _beat_pace).
		var past := (global_position.distance_to(target.global_position) + float(profile.spore_radius) * scale.x
			+ target.telegraph_margin() + 0.3) / (float(profile.dive_speed) * BEAT_PACE[0])
		out.shapes.append([tell, tell + past + float(profile.spore_bloom) * _tell_mult(), Vector3.INF, bombs])
	return out


## Seconds from its dive's start until it reaches you.
func _dive_reach() -> float:
	return _run_reach(global_position, target.global_position - global_position, 14.0, float(profile.dive_speed), 0.8 * scale.x + 0.3)


## Hexlantern's tether: arms flung out to two allies (the tell), then a beam links them and they
## share the damage they take (Tether) until the line between them breaks or one dies.
func _tether(tell: float) -> void:
	var pair := _tether_pair()
	animate("hx_tether", tell + 0.2)
	_timer = tell + 0.2
	popup_text("Tether!", Color(1.0, 0.82, 0.35))
	_queued = func():
		var live := pair.filter(func(e): return is_instance_valid(e) and not e.is_dead())
		if live.size() == 2 and is_inside_tree():
			Tether.link(get_parent(), live[0], live[1], float(profile.tether_share), float(profile.tether_time))
		_state = State.RECOVER
		_timer = 0.4 * _recover_mult()


## The two allies (not itself, not a boss, not already tethered) closest to it within tether_range.
func _tether_pair() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var cands: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e == self or e.is_dead() or e.boss_rank != "" or e._dormant():
			continue
		if e.tether and is_instance_valid(e.tether):
			continue
		var d := e.global_position.distance_to(global_position)
		if d <= float(profile.get("tether_range", 10.0)):
			cands.append([d, e])
	cands.sort_custom(func(x, y): return x[0] < y[0])
	for c in cands.slice(0, 2):
		out.append(c[1])
	return out if out.size() == 2 else []


## Awake allies of `what` kind within `range_m`, free to join a pack move now (moving, not winding
## up, same target), nearest first, at most `count`.
func _free_allies(what: String, range_m: float, count: int) -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var cands: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e == self or e.kind != what or e.is_dead() or e._dormant() or e._state != State.MOVE:
			continue
		if e.target != target:
			continue
		var d := e.global_position.distance_to(global_position)
		if d <= range_m:
			cands.append([d, e])
	cands.sort_custom(func(x, y): return x[0] < y[0])
	for c in cands.slice(0, count):
		out.append(c[1])
	return out


func _relay_mates() -> Array:
	return _free_allies(kind, float(profile.get("relay_range", 0.0)), int(profile.get("relay_max", 0)))


## Joins a pack mate's pounce: waits `delay`, then its own pounce (its own tell and circle).
func relay_pounce(delay: float) -> void:
	_state = State.SPECIAL
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1])
	_timer = delay
	var tell := _special_tell()   # the one its landing was booked with
	_queued = func():
		if not _joins():
			return
		_state = State.SPECIAL
		_pounce(tell)


## A pack combo: pounces onto `at`, landing `land_in` s from now (at least its own tell).
func combo_pounce(at: Vector3, land_in: float) -> void:
	if not _joins():
		return
	_state = State.SPECIAL
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1])
	_pounce(maxf(land_in, float(profile.tell) * _tell_mult()), at)


## Joins a pack mate's dive from its own side (the same tell, so the two lines cross at you).
func cross_dive(tell: float) -> void:
	if not _joins():
		return
	_state = State.SPECIAL
	_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1])
	_dive(tell, false)


## Hexlantern: lifts its arms and wards every ally in range with a barrier.
func _ward(tell: float) -> void:
	animate("hx_ward", tell / EnemyMoves.CONTACT["hx_ward"])
	_timer = tell + 0.2
	var t := AttackTelegraph.circle(get_parent(), global_position, 7.0, tell, AttackTelegraph.BUFF)
	t.landed.connect(_on_ward_landed)


## Hexlantern: folds away to nothing and reappears out of reach, toward its allies.
func _blink() -> void:
	_state = State.SPECIAL
	_blink_cd = float(profile.blink_cd)
	var away := global_position - target.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	var cover := hide_spot(global_position, target.global_position, _ally_positions())
	var dir := away
	if cover != Vector3.INF:
		var h := cover - global_position
		h.y = 0.0
		if h.length() > 1.0 and h.normalized().dot(away) > -0.3:
			dir = h.normalized()
	animate("hx_blink", 0.6)
	_timer = 0.27
	_affinity_field(global_position)   # an affinity Hexlantern leaves its field where it stood
	_queued = func(): _begin_travel(dir, 7.0, 7.0 / 0.08, "", 0.0, Callable(), State.RECOVER, 0.3)


## Moves along a line at `speed` for `length` metres (it collides on the way), playing `action`
## over the trip; players within `radius` of it are hit once each by `on_hit`. Then `after`.
func _begin_travel(dir: Vector3, length: float, speed: float, action: String, radius: float,
		on_hit: Callable, after: State, after_time: float, after_action: String = "",
		then: Callable = Callable()) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var duration := length / maxf(speed, 0.01)
	_travel = {"dir": d, "speed": speed, "left": duration, "radius": radius, "hit": [], "on_hit": on_hit,
		"after_action": after_action, "then": then}
	_after_travel = after
	_after_time = after_time
	_state = State.TRAVEL
	if radius > 0.0:
		_pass_mates(length)
	face(d, 1.0, 1000.0)
	if action != "":
		animate(action, duration)


## An attacking run goes past its own side (step 562): stopped by a mate's body it came late, on top of the next one's blow.
## Walls and the player stop it as ever.
var _run_past: Array = []

func _pass_mates(length: float) -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Enemy and n != self and n.global_position.distance_to(global_position) < length + 3.0 and not n in _run_past:
			add_collision_exception_with(n)
			_run_past.append(n)


func _stop_run_past() -> void:
	for n in _run_past:
		if is_instance_valid(n):
			remove_collision_exception_with(n)
	_run_past.clear()


func _travel_step(delta: float) -> void:
	velocity.x = _travel.dir.x * _travel.speed
	velocity.z = _travel.dir.z * _travel.speed
	if _travel.radius > 0.0 and _travel.on_hit.is_valid():
		for pc in _players_where(func(p): return Vector2(p.global_position.x - global_position.x,
				p.global_position.z - global_position.z).length() <= _travel.radius + p.hit_radius() - 0.5):
			if not (pc in _travel.hit):
				_travel.hit.append(pc)
				_travel.on_hit.call(pc)
				if _state != State.TRAVEL:   # parried mid-run
					return
	_travel.left -= delta
	var drops: Array = _travel.get("drops", [])
	while not drops.is_empty() and _travel.left <= float(drops[0]):
		drops.pop_front()
		_travel.on_drop.call(global_position)
	if _travel.left <= 0.0:
		_stop()
		if _travel.get("then", Callable()).is_valid():
			# Chained (a ricochet's second leg, a stomp after a roll): the callable decides.
			var then: Callable = _travel.then
			_travel.then = Callable()
			then.call()   # it may start the next leg (which reads this leg's hit list first)
			return
		if _field_on_arrival:
			_field_on_arrival = false
			_affinity_field(global_position)
		_state = _after_travel
		_timer = _after_time
		if _travel.after_action != "":
			animate(_travel.after_action, _after_time)


## Weapon stuns (not parries) need it not to be a boss and not freshly stunned.
## Coming out of the world (GDD 17 D, SpawnStyle): for `seconds` it can be hit but can't act (the
## punish window), while its body comes up out of the ground (burrow bursts up, rise climbs out
## slowly) or grows out of a pod, a vent or a prop.
func emerge(how: String, seconds: float) -> void:
	_state = State.EMERGE
	_timer = seconds
	_stop()
	_attack_cd = maxf(_attack_cd, seconds + 0.3)
	_special_cd = maxf(_special_cd, seconds + 1.0)
	if buried:
		_set_buried(false)
	_surface_t = 0.0
	_sink_after = false
	animate(EnemyMoves.basic(kind, "emerge", "emerge"), seconds)
	var n: Node3D = body_mesh
	if model:
		n = model
	_settle_model()
	if n == null or not is_inside_tree():
		return
	var rest := n.position
	_model_rest = rest   # whatever cuts the climb short (a stun, a sink) puts it back here
	_model_rest_scale = n.scale
	var tw := create_tween()
	_emerge_tw = tw
	match how:
		"burrow":
			n.position.y = rest.y - body_top
			tw.tween_property(n, "position:y", rest.y + 0.3, seconds * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", rest.y, seconds * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"rise":
			n.position.y = rest.y - body_top * 0.95
			tw.tween_property(n, "position:y", rest.y, seconds * 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"unfold":
			n.scale = Vector3(1.25, 0.3, 1.25)
			tw.tween_property(n, "scale", Vector3.ONE, seconds * 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		"rack":   # a dormant rack waking: it jerks up out of its crouch in servo steps
			n.scale = Vector3(1.0, 0.8, 1.0)
			n.position.y = rest.y - 0.25
			tw.tween_property(n, "position:y", rest.y - 0.1, seconds * 0.3).set_trans(Tween.TRANS_CIRC)
			tw.tween_property(n, "scale", Vector3.ONE, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(n, "position:y", rest.y, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_:   # hatch, swarm: out of a pod or a vent, small at first
			n.scale = Vector3.ONE * 0.4
			tw.tween_property(n, "scale", Vector3.ONE, seconds * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_emerging() -> bool:
	return _state == State.EMERGE


## Push this enemy `dist` metres along `dir` (flat), played out over a few frames. Bosses and
## mini-bosses never move, nor anything travelling, emerging or latched (it would desync the move).
## A push never cancels a wind-up: the tell stays fair. Returns whether it was pushed.
func knock(dir: Vector3, dist: float) -> bool:
	if dist <= 0.0 or is_dead() or boss_rank != "" \
			or _state in [State.TRAVEL, State.EMERGE, State.LATCHED]:
		return false
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return false
	_knock += flat.normalized() * dist
	return true


## True while the enemy holds a basic blow's tell (its wind-up): the Rifle's opening (step 163).
func is_telling() -> bool:
	return not is_dead() and _state == State.WINDUP


## Winding up, striking or travelling (step 618): whatever a blow does to its look must leave the tell readable.
func is_busy() -> bool:
	return not is_dead() and _state in [State.WINDUP, State.SPECIAL, State.TRAVEL]


## Step 219: this kind's rule family (&"robot", &"experiment" or &""), from its profile.
func family() -> StringName:
	return StringName(profile.get("family", ""))


## Step 241 (Faultline): reeling from a stun right now.
func is_stunned() -> bool:
	return _state == State.DAZED and not is_dead()


func can_be_stunned() -> bool:
	return boss_rank == "" and _stun_guard <= 0.0


## The player parried this enemy's blow (Sluiceguard opens its guard; everyone else ignores it).
func on_parried() -> void:
	pass


## Parried: it reels, open to punishment, and whatever it was about to do is dropped.
func stun(seconds: float, say: String = "Stunned!") -> void:
	if conducted:
		say = ""   # an Ordeal's crowd reels without words
	if is_dead():
		return
	end_job()
	touch_down()
	_stun_guard = seconds + Tuning.STUN_GUARD
	if _latch_host != null:   # a stunned leech drops off its host
		_unlatch()
		global_position.y = target.global_position.y if is_instance_valid(target) else global_position.y
		snap_visual()
	_pull = {}        # a tongue cut short lets go
	if not _comet.is_empty():
		_comet_end()
	RoyalGuards.cancel(self)   # a ring or a constellation cut short ends
	_settle_model()   # a sink cut short: it stays up
	_claw_up = false  # a slam cut short: the claw comes down, its front open while it reels
	if is_instance_valid(_track_line):   # a Sentry's sight line: cut
		_track_line.queue_free()
	_track_line = null
	_clam_t = 0.0     # a mimic knocked out of its urn
	_string.clear()
	_blow_gen += 1
	_queued = Callable()
	_travel = {}
	_field_on_arrival = false
	_state = State.DAZED
	_timer = seconds
	_stop()
	EnemyProfiles.drop_token(self)
	GroupTactics.release(self)   # what it had booked won't land (a circle that lands without it still will)
	animate("stunned", seconds)
	popup_text(say, Color(1.0, 0.95, 0.6))
	_stars(seconds)


## A little ring of stars over its head while it's stunned.
func _stars(seconds: float) -> void:
	if not is_inside_tree():
		return
	var ring := Node3D.new()
	ring.name = "StunStars"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.45)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var m := MeshInstance3D.new()
		var p := PrismMesh.new()
		p.size = Vector3(0.16, 0.16, 0.05)
		m.mesh = p
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / 3.0
		m.position = Vector3(cos(a), 0, sin(a)) * 0.45
		ring.add_child(m)
	drawn().add_child(ring)
	var top := 1.3 + body_mesh.position.y
	ring.position = Vector3(0, top, 0)
	var tw := ring.create_tween()
	tw.tween_property(ring, "rotation:y", TAU * seconds * 1.2, seconds)
	tw.tween_callback(ring.queue_free)


func _on_slam_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	get_tree().call_group("camera_rig", "add_trauma", 0.35)
	Sfx.play("slam_heavy", center)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.8, pc.stats.spirit,
			pc.stats.get_res(_elem(Enums.Element.GROUND))), false)
	_affinity_field(center)


func _on_bulb_burst(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.spell(30.0, stats.wisdom * dmg_mult, 0.0, pc.stats.spirit,
			pc.stats.get_res(_elem(Enums.Element.WATER))), false)


## Hexlantern ward: a barrier worth 25% of max HP on every ally in range (itself included).
func _on_ward_landed(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		var ally := e as Combatant
		if ally and not ally.is_dead() and AttackTelegraph.point_in_circle(ally.global_position, center, radius):
			ally.barrier = maxf(ally.barrier, ally.max_hp * 0.25)
			ally.popup_text("Warded", Color(0.6, 0.6, 1.0))


# --- Burrowers and rooted plants (step 38, GDD 17 F) --------------------------------------

## Under the ground nothing reaches it: no blow, shot or blast (they all measure from here).
func hit_radius() -> float:
	return -1000.0 if (buried or _in_air) else super()


## Siltmaw. Under the ground: a ripple that runs at you, then circles at `ring` while its special
## (surfacing under you) waits. Up top: it stays where it came up, turns to you and bites whoever
## is in reach (its string), then sinks; with nobody to bite it sinks after surface_time.
func _pattern_burrow(to: Vector3, dist: float, delta: float) -> void:
	if buried:
		_ripple_step(delta)
		face(to, delta, _turn())
		var mult := float(profile.under_speed) / maxf(move_speed, 0.1)
		if _special_cd > 0.0 or dist < _special_range():
			_circle(to, dist, float(profile.ring), mult)
		else:
			_move_dir(to.normalized(), mult)
		return
	_stop()
	face(to, delta, _turn())
	_surface_t += delta
	if _sink_after or _surface_t > float(profile.surface_time):
		_sink()
		return
	if dist < _reach() and _facing_angle(to) < 45.0 and _token("melee"):
		_surface_t = 0.0
		_begin_windup()


## Surfacing: a red circle where you stand fills for the tell while the ripple runs in under it;
## then it bursts up: whoever is still on the circle is hit and shoved aside, and it climbs out
## (burst_punish s it can be hit and can't act).
func _surface(tell: float) -> void:
	if profile.get("breach", false):
		Ascended1.breach(self, tell)
		return
	var spot := _circle_spot(tell)
	spot.y = global_position.y
	tell = _book_tell(tell, spot)
	if tell < 0.0:
		return
	var r := float(profile.surface_radius) * scale.x
	AttackTelegraph.circle(get_parent(), spot, r, tell)
	Sfx.play("burrow_rumble", spot, -2.0, 1.1)
	_queued = func(): _burst_up(spot, r)
	var to := spot - global_position
	to.y = 0.0
	var run := tell * 0.75
	if to.length() > 0.2:
		_begin_travel(to.normalized(), to.length(), to.length() / run, "", 0.0, Callable(), State.SPECIAL, tell - run)
	else:
		_timer = tell


func _burst_up(spot: Vector3, r: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	surfacings += 1
	Sfx.play("burrow_burst", global_position)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Vector3.UP, SpawnStyle.EARTH.lightened(0.2), 10)
	get_tree().call_group("camera_rig", "add_trauma", 0.25)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, spot, r, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.5, pc.stats.spirit,
			pc.stats.get_res(_elem(Enums.Element.GROUND))), false)
		var away: Vector3 = pc.global_position - global_position
		away.y = 0.0
		if pc.has_method("shove"):
			pc.shove((away.normalized() if away.length() > 0.05 else forward()) * SpawnStyle.BUMP_SPEED)
	_affinity_field(spot)
	emerge("burrow", float(profile.burst_punish) * _recover_mult())


## Siltmaw's tunnelling heave (step 74): a red lane runs from it through you and fills for the tell
## while the ripple tunnels along it; at the end the ground along the whole lane heaves up, hurting
## and flinging aside whoever is still in it (step out of the lane sideways), and it surfaces at the
## far end, opening a longer punish window than the surfacing.
func _heave(tell: float) -> void:
	tell = _book_tell(tell)
	if tell < 0.0:
		return
	var start := global_position
	var dir := target.global_position - start
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else forward()
	var length := clampf(Vector2(target.global_position.x - start.x, target.global_position.z - start.z).length() + 3.0,
		float(profile.heave_length) * 0.6, float(profile.heave_length)) * scale.x
	var wall := _wall_ahead(start, dir, length)
	if not wall.is_empty():
		var w: Vector3 = wall.position
		length = maxf(Vector2(w.x - start.x, w.z - start.z).length() - 0.5, 1.5)
	var width := float(profile.heave_width) * scale.x
	AttackTelegraph.line(get_parent(), start, dir, length, width, tell)
	Sfx.play("burrow_rumble", start, -2.0, 0.9)
	_queued = func(): _heave_burst(start, dir, length, width)
	var run := tell * 0.8
	_begin_travel(dir, length, length / run, "", 0.0, Callable(), State.SPECIAL, tell - run)


func _heave_burst(start: Vector3, dir: Vector3, length: float, width: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	heaves += 1
	Sfx.play("burrow_burst", global_position, 2.0, 0.85)
	var parent := get_parent()
	var parent_ref: WeakRef = weakref(parent)
	for i in 6:
		var at: Vector3 = start + dir * (length * (i + 0.5) / 6.0)
		get_tree().create_timer(0.05 * i).timeout.connect(func():
			var pr = parent_ref.get_ref()
			if pr != null:
				ImpactFx.burst(pr, at + Vector3(0, 0.2, 0), Vector3.UP, SpawnStyle.EARTH.lightened(0.2), 6))
	get_tree().call_group("camera_rig", "add_trauma", 0.35)
	var side := Vector3(-dir.z, 0, dir.x)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, width, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.heave_mult), pc.stats.spirit,
			pc.stats.get_res(_elem(Enums.Element.GROUND))), false)
		var rel: Vector3 = pc.global_position - start
		var sgn := 1.0 if rel.dot(side) >= 0.0 else -1.0
		if pc.has_method("shove"):
			pc.shove(side * sgn * SpawnStyle.BUMP_SPEED)
	_affinity_field(start + dir * length * 0.5)
	emerge("burrow", float(profile.heave_punish) * _recover_mult())


## Back under the ground: a gulp and it sinks (sink_time s, and it can be hit all the while).
func _sink() -> void:
	_state = State.SPECIAL
	EnemyProfiles.drop_token(self, "melee")
	var t := float(profile.sink_time)
	_timer = t
	animate(EnemyMoves.basic(kind, "sink", "sm_sink"), t)
	Sfx.play(_snd("burrow_rumble"), global_position, -8.0, 1.3)
	var n: Node3D = body_mesh
	if model:
		n = model
	if n and is_inside_tree():
		_settle_model()
		_model_rest = n.position
		_sink_tw = create_tween()
		_sink_tw.tween_property(n, "position:y", n.position.y - body_top, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_queued = func():
		_set_buried(true)
		_special_cd = rng.randf_range(profile.special_cd[0], profile.special_cd[1])
		_state = State.MOVE


## Puts the model back where it rests (a sink tween stopped, or before it comes up again).
func _settle_model() -> void:
	if _sink_tw and _sink_tw.is_valid():
		_sink_tw.kill()
	_sink_tw = null
	var n: Node3D = body_mesh
	if model:
		n = model
	if _emerge_tw and _emerge_tw.is_valid():
		# B2: a climb cut short (stunned or sunk mid-emerge) used to leave the model under the
		# ground or small, and the next sink took that spot as its resting place.
		_emerge_tw.kill()
		if n:
			n.scale = _model_rest_scale
	_emerge_tw = null
	if n and _model_rest != Vector3.INF:
		n.position = _model_rest


## Under the ground (true): hidden but for the ripple, out of reach (hit_radius) and passing
## under everyone (no collision layer, players excepted). Up again (false): all undone.
func _set_buried(on: bool) -> void:
	if on == buried:
		return
	buried = on
	if on:
		_layer = collision_layer
		collision_layer = 0
		_hidden.clear()
		for c in get_children():
			if c is Node3D and c != _ripple and not c is CollisionShape3D and (c as Node3D).visible:
				(c as Node3D).visible = false
				_hidden.append(c)
		_settle_model()
		if is_inside_tree():
			for p in get_tree().get_nodes_in_group("players"):
				if p is PhysicsBody3D:
					add_collision_exception_with(p)
		_show_ripple(true)
		EnemyProfiles.drop_token(self, "melee")
	else:
		collision_layer = _layer
		for c in _hidden:
			if is_instance_valid(c):
				c.visible = true
		_hidden.clear()
		if is_inside_tree():
			for p in get_tree().get_nodes_in_group("players"):
				if p is PhysicsBody3D:
					remove_collision_exception_with(p)
		_show_ripple(false)


## The ripple: three mounds of earth over it, the first the biggest, trailing behind as it runs.
func _show_ripple(on: bool) -> void:
	if _ripple == null:
		if not on:
			return
		_ripple = Node3D.new()
		_ripple.name = "Ripple"
		add_child(_ripple)
		if profile.get("pattern", "") == "stalk":
			if String(profile.get("under_style", "")) in ["conduit", "moonlight"]:
				_build_conduit()
			else:
				_build_ridge()
			_ripple.visible = on
			return
		var mat := StandardMaterial3D.new()
		mat.albedo_color = SpawnStyle.EARTH
		mat.roughness = 0.95
		for i in 3:
			var m := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.34 - i * 0.07
			sm.height = 0.26 - i * 0.05
			sm.radial_segments = 12
			sm.rings = 6
			m.mesh = sm
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_ripple.add_child(m)
	_ripple.visible = on


## A Rootstalker's ridge: three humps of dark root breaking the soil in a row, each a pair of arched
## roots, the first the biggest (step 128). Not earth mounds: you can tell it from a Siltmaw.
func _build_ridge() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.14, 0.08)
	mat.roughness = 0.9
	var soil := StandardMaterial3D.new()
	soil.albedo_color = SpawnStyle.EARTH.darkened(0.25)
	soil.roughness = 1.0
	for i in 3:
		var hump := Node3D.new()
		var k := 1.0 - i * 0.22
		for j in 2:
			var arch := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.2 * k
			tm.outer_radius = 0.29 * k
			tm.rings = 10
			tm.ring_segments = 6
			arch.mesh = tm
			arch.material_override = mat
			arch.rotation = Vector3(0.0, 0.0, PI * 0.5)   # stood on edge, half under the ground
			arch.rotation.y = 0.5 if j == 0 else -0.4
			arch.position = Vector3(0.09 * (1 if j == 0 else -1), -0.04, 0.06 * j)
			arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hump.add_child(arch)
		var crumb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.3 * k
		sm.height = 0.12 * k
		sm.radial_segments = 10
		sm.rings = 4
		crumb.mesh = sm
		crumb.material_override = soil
		crumb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hump.add_child(crumb)
		_ripple.add_child(hump)


## A Cablestalker's conduit run (step 222): not a ridge of roots but a sparking line along the floor: a
## flat dark cable lying on the plates with three bright arcs jumping along it, the first the brightest.
func _build_conduit() -> void:
	var moon: bool = String(profile.get("under_style", "")) == "moonlight"   # step 312: the Voidstalker's pale seam
	var cable := StandardMaterial3D.new()
	cable.albedo_color = Color(0.2, 0.18, 0.3) if moon else Color(0.12, 0.14, 0.18)
	cable.roughness = 0.5
	cable.metallic = 0.6
	var spark := StandardMaterial3D.new()
	spark.albedo_color = Color(0.85, 0.85, 1.0) if moon else Color(0.5, 0.95, 1.0)
	spark.emission_enabled = true
	spark.emission = Color(0.75, 0.75, 1.0) if moon else Color(0.4, 0.9, 1.0)
	spark.emission_energy_multiplier = 3.0
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var k := 1.0 - i * 0.22
		var hump := Node3D.new()
		var wire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07 * k
		cm.bottom_radius = 0.07 * k
		cm.height = 0.55 * k
		wire.mesh = cm
		wire.material_override = cable
		wire.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hump.add_child(wire)
		var arc := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09 * k
		sm.height = 0.18 * k
		sm.radial_segments = 8
		sm.rings = 4
		arc.mesh = sm
		arc.material_override = spark
		arc.position.y = 0.06
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hump.add_child(arc)
		_ripple.add_child(hump)


func _ripple_step(_delta: float) -> void:
	if _ripple == null:
		return
	var t := Sim.ms() * 0.001
	var v := Vector3(velocity.x, 0, velocity.z)
	var back := global_transform.basis.inverse() * (-v.normalized() if v.length() > 0.2 else Vector3(0, 0, 1))
	back.y = 0.0
	for i in _ripple.get_child_count():
		var m := _ripple.get_child(i) as Node3D
		m.position = back * (i * 0.5) + Vector3(0, 0.02 + 0.06 * absf(sin(t * 12.0 + i * 1.3)), 0)


## Reedlash. Rooted: it never moves, only turns (slowly) to face you; it lashes whoever is close
## in front (its special) and throws thorn fans at whoever is in its front arc.
func _pattern_rooted(to: Vector3, dist: float, delta: float) -> void:
	_stop()
	face(to, delta, _turn())
	_try_bolt(dist)


## A fan of thorns (shaped volley): `thorns` shots thorn_spread degrees apart, aimed where you
## are, so the gaps between them are places to stand. Only at whoever is in its front arc.
func _thorns(_dist: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	if _facing_angle(to) > float(profile.thorn_arc) * 0.5 or not _token("ranged"):
		return
	var length := float(profile.thorn_time) * _tell_mult()
	var draws := CreatureModel.contact_time("rl_throw", length)
	var hold := _fit([GroupTactics.part(self, draws + _flight(15.0, 0.14, 0.4), -1.0, Vector3.INF, true)])
	if hold < 0.0:
		_refuse("ranged")
		return
	if draws > 0.0:
		length *= (draws + hold) / draws
	_bolt_cd = float(profile.bolt_cd) * _recover_mult()
	animate("rl_throw", length)
	var aim := to.normalized()
	var gen := _blow_gen
	var fire := func():
		EnemyProfiles.drop_token(self, "ranged")
		if gen != _blow_gen or not is_inside_tree() or is_dead():
			return
		GroupTactics.make_sure(self, Vector3.INF, true)
		var speed := 15.0 * _beat_pace(_flight(15.0, 0.14, 0.4), SHOT_PACE)
		for dir in thorn_dirs(aim):
			var p := Projectile.fire(get_parent(), global_position + Vector3(0, 1.5, 0) + dir * 0.4, dir, speed, 14.0,
				func(t: Combatant): _deal(t, DamageCalc.physical(0.0, stats.strength * dmg_mult * 0.7, 0.0, 1.0,
					t.stats.defense, t.stats.get_res(_elem(Enums.Element.WATER))), true),
				Color(0.75, 0.82, 0.45), false, 0.14)
			p.target_group = &"players"
		Sfx.play("whoosh", global_position + Vector3(0, 1.5, 0), -10.0, 1.4)
	var delay := CreatureModel.contact_time("rl_throw", length)
	if is_inside_tree() and delay > 0.0:
		get_tree().create_timer(delay, false).timeout.connect(fire)
	else:
		fire.call()


## The fan's directions round `aim` (flat), thorn_spread degrees apart.
func thorn_dirs(aim: Vector3) -> Array:
	var out := []
	var n := int(profile.get("thorns", 1))
	var step := deg_to_rad(float(profile.get("thorn_spread", 0.0)))
	for i in n:
		out.append(aim.rotated(Vector3.UP, (i - (n - 1) * 0.5) * step).normalized())
	return out


## The lash: both whips drawn back (the tell, a red cone in front filling), then swept across it.
## Whoever is still in the cone is hit and thrown back out of it. Then a long recovery.
func _lash(tell: float) -> void:
	tell = _book_tell(tell)
	if tell < 0.0:
		return
	var dir := forward()
	dir.y = 0.0
	dir = dir.normalized()
	var r := float(profile.lash_radius) * scale.x
	var ang := float(profile.lash_angle)
	animate("rl_lash", tell / EnemyMoves.CONTACT["rl_lash"])
	_timer = tell
	var t := AttackTelegraph.cone(get_parent(), global_position, dir, r, ang, tell)
	t.landed.connect(func(apex: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		Sfx.play("whoosh", apex + Vector3(0, 1.0, 0), -4.0, 0.7)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_cone(p.global_position, apex, dir, radius, ang, p.telegraph_margin())):
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.5, pc.stats.spirit,
				pc.stats.get_res(_elem(Enums.Element.WATER))), false)
			var away: Vector3 = pc.global_position - apex
			away.y = 0.0
			if pc.has_method("shove"):
				pc.shove(away.normalized() * 7.0)
		_affinity_field(apex + dir * radius * 0.5))
	_queued = func():
		_state = State.RECOVER
		_timer = float(profile.recover) * _recover_mult()


# --- Guard brutes and swarms (step 39, GDD 17 F) ------------------------------------------

## Brinecrab Sentinel. Planted in reach, it snips with its small claw; out of reach it walks
## where it faces, slowly turning to keep its big claw toward you (so you go round it).
func _pattern_guard(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var facing := _facing_angle(to)
	if dist < _reach() and facing < 40.0 and _token("melee"):
		_begin_windup()
		return
	if blocking() and not _token("melee") and _wait_turn(to):
		return
	if dist < _reach() * 0.9:
		_stop()   # it holds its ground and turns, claw up
		return
	var fwd := forward()
	fwd.y = 0.0
	_move_dir(fwd.normalized(), clampf(1.0 - facing / 90.0, 0.0, 1.0))


## Whether its claw blocks a blow from `from`: from its front guard_arc, unless the claw is
## raised for a slam or stuck after one, or it's reeling or coming out of the ground.
func claw_guards(from: Vector3, shot: bool = false) -> bool:
	if is_dead() or _state == State.DAZED or _state == State.EMERGE:
		return false
	if Ascended1.shell_guards(self, shot):
		return true   # step 311: the Starshell Sentinel's shell catches shots from every side
	if _clam_t > 0.0:
		return true   # a Tidepot clammed up in its urn: blocked from every side
	if not profile.has("guard_arc") or _claw_up or _open_t > 0.0:
		return false
	var to := from - global_position
	to.y = 0.0
	return to.length() < 0.05 or _facing_angle(to) <= float(profile.guard_arc) * 0.5


## A blow the claw caught: it does guard_mult of its damage, never crits, and counts as
## blocked (so it applies no status and doesn't stun), as your own guard does.
func claw_block(result: Dictionary) -> Dictionary:
	claw_blocks += 1
	var r := result.duplicate()
	if not r.get("blocked", false):
		r.damage = maxi(1, roundi(float(r.damage) * float(profile.get("guard_mult", Tuning.ENEMY_GUARD_MULT))))
	r.blocked = true
	r.crit = false
	r["guarded"] = true
	return r


## Step 219: family rules change how long Poison, Bleed (robots) and Burn (experiments) last.
func apply_status(p_kind: Enums.Status, hit_damage: float = 0.0, add_stack: bool = true, seconds: float = -1.0) -> String:
	if is_inside_tree() and add_stack and p_kind == Enums.Status.SHOCK and JobGround.at(get_tree(), global_position, "water") != null:
		super.apply_status(p_kind, hit_damage, true, seconds)   # water carries it: one stack more (step 580)
	var ev := super.apply_status(p_kind, hit_damage, add_stack, RobotRules.status_seconds(self, p_kind, seconds))
	if Reactions.tally_area != "" and not StatusEffects.is_buff(p_kind) and statuses.stacks(p_kind) > 0:
		Reactions.count("status:" + Enums.Status.keys()[p_kind])   # balance readout only
	return ev


func receive(result: Dictionary, from: Node = null) -> void:
	_hit_from = WorldPos.of(from) if from is Node3D else Vector3.INF
	if lane != null and from is PlayerController and not (result.get("dot", false) or result.get("heal", false)):
		_lane_struck = true
	if gated():
		_gate_block(result)
		return
	if shielded() and not result.get("heal", false):
		_shield_block(result)
		return
	if EnemyProfiles.underling_duty(kind) == &"mend" and not result.get("dot", false) and not result.get("heal", false) \
			and not result.get("hazard", false):
		_skip_pulse = true   # hit: it loses its next pulse
	var real_blow: bool = not (result.get("dot", false) or result.get("heal", false) or result.get("hazard", false) or result.get("shared", false))
	if petals and real_blow and not is_dead():
		_shed_petals()
		return
	super.receive(result, from)
	if real_blow and not is_dead():   # a job is spoiled by a blow (step 580); so is the work of whoever nurses it
		if job != null:
			job.struck(result, from)
		for n in KindJob.nurses(self):
			if n.job != null:
				n.job.shaken()
	# A blow that lands on a latched leech knocks it off (and kills it if it can): the way a
	# ward, which cannot attack, gets rid of one (the siege).
	if _latch_host != null and not is_dead() and not result.get("dot", false) and not result.get("heal", false):
		_latch_shake = 0
		_throw_off()
	if result.get("guarded", false) and not is_dead() and _state == State.MOVE:
		animate(EnemyMoves.basic(kind, "block", "bc_block"), 0.3)   # the claw (or bark) jolts back and settles
	if profile.get("pattern", "") == "mimic":
		_count_clam_hit(result)


## The slam: the big claw goes up (its front is open, a red circle in front fills), comes down
## on the circle (blockable, and a parry stuns it), and sticks in the ground for open_time s.
func _slam(tell: float) -> void:
	var dir := forward()
	dir.y = 0.0
	dir = dir.normalized()
	var center := global_position + dir * float(profile.slam_ahead) * scale.x
	tell = _book_tell(tell, center)
	if tell < 0.0:
		return
	_claw_up = true
	var r := float(profile.slam_radius) * scale.x
	animate("bc_slam", tell / EnemyMoves.CONTACT["bc_slam"])
	_timer = tell
	var t := AttackTelegraph.circle(get_parent(), center, r, tell)
	t.landed.connect(func(c: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
		Sfx.play("slam_heavy", c)
		ImpactFx.burst(get_parent(), c + Vector3(0, 0.15, 0), Vector3.UP, Color(0.7, 0.85, 0.9), 10)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.slam_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(_elem(Enums.Element.WATER))), true)
			if _state == State.DAZED:   # parried: it reels instead
				return
		_affinity_field(c))
	_queued = func():
		_claw_up = false
		_open_t = float(profile.open_time) * _recover_mult()
		_state = State.RECOVER
		_timer = _open_t
		animate("bc_stuck", _open_t)


## The Brinecrab's scuttle (step 74): it crouches (the held tell) over a red lane that runs round
## you, side-steps fast down it (blockable; it hits whoever is in the lane), and ends with a wide
## claw sweep (a red cone, its front open all through it). The sweep's short second tell is the
## cue; the long recovery with the claw trailing is the punish.
func _scuttle(tell: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	var fwd := to.normalized() if to.length() > 0.01 else forward()
	var side := Vector3(-fwd.z, 0, fwd.x) * (1.0 if rng.randf() < 0.5 else -1.0)
	var start := global_position
	var length := float(profile.scuttle_length) * scale.x
	var wall := _wall_ahead(start, side, length)
	if not wall.is_empty():
		side = -side   # a wall that side: the other way
		wall = _wall_ahead(start, side, length)
		if not wall.is_empty():
			var w: Vector3 = wall.position
			length = maxf(Vector2(w.x - start.x, w.z - start.z).length() - 0.5, 1.5)
	var width := float(profile.scuttle_width) * scale.x
	var runs := float(profile.scuttle_time)
	var reach := _run_reach(start, side, length, length / runs, width * 0.5)
	var sweeps := tell + runs + float(profile.sweep_tell)
	tell = _book(tell, [[tell + reach, tell + reach], [sweeps, sweeps + 0.03]],
		[[0.0, tell, Vector3.INF, 1], [tell + runs, sweeps, Vector3.INF, 1]])
	if tell < 0.0:
		return
	face(fwd, 1.0, 1000.0)
	animate("bc_crouch", tell)
	Sfx.play("whoosh", start, -4.0, 1.3)
	_timer = tell
	AttackTelegraph.line(get_parent(), start, side, length, width, tell)
	_queued = func():
		var speed := length / float(profile.scuttle_time)
		var on_hit := func(pc: Node):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.scuttle_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(_elem(Enums.Element.WATER))), true)
		Sfx.play("whoosh", global_position, 0.0, 0.8)
		_begin_travel(side, length, speed, "bc_scuttle", width * 0.5, on_hit, State.SPECIAL, 0.0, "",
			func(): _scuttle_sweep())


func _scuttle_sweep() -> void:
	if not is_inside_tree() or is_dead() or target == null:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.01 else forward()
	face(dir, 1.0, 1000.0)
	_claw_up = true
	var t := float(profile.sweep_tell)
	var r := float(profile.sweep_radius) * scale.x
	var ang := float(profile.sweep_angle)
	_state = State.SPECIAL
	_timer = t
	animate("bc_sweep", t / EnemyMoves.CONTACT["bc_sweep"])
	var tg := AttackTelegraph.cone(get_parent(), global_position, dir, r, ang, t)
	tg.landed.connect(func(apex: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		scuttles += 1
		get_tree().call_group("camera_rig", "add_trauma", 0.25)
		Sfx.play("whoosh_heavy", apex + Vector3(0, 0.8, 0), 0.0, 0.8)
		Sfx.play("slam_light", apex + dir * radius * 0.5, -3.0)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_cone(p.global_position, apex, dir, radius, ang, p.telegraph_margin())):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.sweep_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(_elem(Enums.Element.WATER))), true)
			if _state == State.DAZED:
				return
			var away: Vector3 = pc.global_position - apex
			away.y = 0.0
			if pc.has_method("shove"):
				pc.shove(away.normalized() * 6.0)
		_affinity_field(apex + dir * radius * 0.5))
	_queued = func():
		_claw_up = false
		_open_t = float(profile.sweep_open) * _recover_mult()
		_state = State.RECOVER
		_timer = _open_t
		animate("bc_swept", _open_t)


## Gullrake. Weaves round you with its flock at orbit ± weave (each on its own beat, so some
## are always in a sweep's reach), turning back now and then and keeping `space` from its mates.
func _pattern_flock(to: Vector3, dist: float, delta: float) -> void:
	raking = false   # back with the flock
	face(to, delta, _turn())
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = rng.randf_range(3.0, 5.0)
		_orbit_sign = -_orbit_sign
	var dir := to.normalized() if dist > 0.01 else forward()
	var ring := float(profile.orbit) + float(profile.weave) * sin(Sim.ms() * 0.0017 + _sway)
	var tangent := dir.cross(Vector3.UP) * _orbit_sign
	var radial := dir * clampf((dist - ring) / 1.5, -1.0, 1.0)
	_move_dir((tangent + radial + _flock_spacing() * 1.5).normalized(), 1.0)


## A push away from mates closer than `space` (so the flock doesn't fly as one blob).
func _flock_spacing() -> Vector3:
	var push := Vector3.ZERO
	var space := float(profile.get("space", 1.2))
	for m in flock_mates():
		var off: Vector3 = global_position - m.global_position
		off.y = 0.0
		var d := off.length()
		if d < space and d > 0.001:
			push += off / d * (1.0 - d / space)
	return push


## Its flock: the same kind within flock_range, alive (refreshed every half second).
func flock_mates() -> Array:
	_mates_t -= _dt()
	if _mates_t <= 0.0 or not is_inside_tree():
		_mates_t = 0.5
		_mates.clear()
		if is_inside_tree():
			var r := float(profile.get("flock_range", 14.0))
			for n in get_tree().get_nodes_in_group("enemies"):
				var e := n as Enemy
				if e and e != self and e.kind == kind and not e.is_dead() \
						and e.global_position.distance_to(global_position) <= r:
					_mates.append(e)
	return _mates.filter(func(e): return is_instance_valid(e) and not e.is_dead())


## Whether a mate is already raking (they peel off one at a time).
func flock_busy() -> bool:
	for m in flock_mates():
		if m.raking:
			return true
	return false


## Books a rake; on Hard and up a second Skyrake crosses it (Ascended1), both timed to reach you at the same moment.
func _book_rake(tell: float) -> float:
	var reach := _rake_reach()
	var mate: Enemy = Ascended1.cross_mate(self) if _slot_free() else null
	if mate != null:
		var its := mate._rake_reach()
		var lands := tell + maxf(reach, its)
		var hold := _fit([GroupTactics.part(self, lands, lands - reach), GroupTactics.part(mate, lands, lands - its)])
		if hold >= 0.0 and mate._joins():
			Ascended1.start_cross(self, mate, lands + hold - its)
			return lands + hold - reach
	return _book(tell, [[tell + reach, tell + reach]], [[0.0, tell, Vector3.INF, 1]])


func _rake_reach() -> float:
	return _run_reach(global_position, target.global_position - global_position, float(profile.get("rake_length", 11.0)),
		float(profile.rake_speed), float(profile.get("rake_width", 1.2)) * scale.x * 0.5 + 0.3)


## The rake: it rears up (a red line through you fills), swoops down it (blockable; a parry
## stuns it), then lands for land_time s, the punish, before it flies back to the flock.
func _rake(tell: float, lead: bool = false) -> void:
	if lead:
		tell = _book_rake(tell)
		if tell < 0.0:
			return
	raking = true
	var dir := target.global_position - global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else forward()
	var length := minf(global_position.distance_to(target.global_position) + 2.5, float(profile.get("rake_length", 11.0)))
	var width := float(profile.get("rake_width", 1.2)) * scale.x
	face(dir, 1.0, 1000.0)
	AttackTelegraph.line(get_parent(), global_position, dir, length, width, tell)
	animate("gr_rear", tell)
	Sfx.play("whoosh", global_position + Vector3(0, 1.4, 0), -14.0, 1.6)
	_timer = tell
	_queued = func():
		rakes += 1
		Sfx.play("whoosh", global_position + Vector3(0, 1.0, 0), -6.0, 1.3)
		var speed := float(profile.rake_speed) * _beat_pace(_run_reach(global_position, dir, length, float(profile.rake_speed), width * 0.5 + 0.3))
		_begin_travel(dir, length, speed, "gr_rake", width * 0.5 + 0.3,
			func(pc: Combatant): _deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.rake_mult),
				0.0, 1.0, pc.stats.defense, pc.stats.get_res(_elem(Enums.Element.NEUTRAL))), true),
			State.RECOVER, float(profile.land_time) * _recover_mult(), "gr_land")


# --- The mimic (step 40, GDD 17 F) ----------------------------------------------------------

## Tidepot. Keeps `keep` m from you (it walks in from further, backs off sideways from closer)
## and sidles round in between, lining its spout up; up close it snaps with its pincers.
func _pattern_mimic(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	if dist < _reach() and _token("melee"):
		_begin_windup()
		return
	var keep: Array = profile.keep
	var dir := to.normalized() if dist > 0.01 else forward()
	if dist > float(keep[1]):
		_move_dir(dir, 1.0)
	elif dist < float(keep[0]):
		var side := dir.cross(Vector3.UP) * _strafe_sign
		_move_dir((-dir + side * 0.6).normalized(), 0.9)
	else:
		_circle(to, dist, (float(keep[0]) + float(keep[1])) * 0.5, 0.8)


## The jet: it rears with its spout on you while a red line fills (stopped by the first wall),
## then sprays down it (unblockable: step out of the line) and sags, the punish window.
func _jet(tell: float) -> void:
	tell = _book_tell(tell)
	if tell < 0.0:
		return
	var start := global_position
	var dir := target.global_position - start
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else forward()
	face(dir, 1.0, 1000.0)
	var length := float(profile.jet_length) * scale.x
	var wall := _wall_ahead(start, dir, length)
	if not wall.is_empty():
		var w: Vector3 = wall.position
		length = maxf(Vector2(w.x - start.x, w.z - start.z).length(), 1.0)
	var width := float(profile.jet_width) * scale.x
	animate("tp_aim", tell)
	Sfx.play(_snd("pot_gurgle"), start + Vector3(0, 1.0, 0), -6.0, 1.3)
	_timer = tell
	var t := AttackTelegraph.line(get_parent(), start, dir, length, width, tell)
	t.landed.connect(func(_c: Vector3, _r: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		jets += 1
		Sfx.play(_snd("water_jet"), start + Vector3(0, 1.0, 0))
		_spray(start, dir, length, width)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, width, p.telegraph_margin())):
			var before: float = pc.hp
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.jet_mult), pc.stats.spirit,
				pc.stats.get_res(_special_elem(Enums.Element.WATER))), false)
			if profile.has("jet_status") and pc.hp < before:
				# Sized from what landed (after Spirit and resistance), like an affinity's DoT.
				pc.apply_status(int(profile.jet_status), before - pc.hp)
			if pc.has_method("shove"):
				pc.shove(dir * float(profile.jet_push))
		_affinity_field(start + dir * length * 0.5))
	_queued = func():
		_state = State.RECOVER
		_timer = float(profile.jet_recover) * _recover_mult()
		animate("tp_jet", _timer)


## The jet itself: a pale rope of water along the line that thins and falls away, and a splash
## where it ends.
func _spray(start: Vector3, dir: Vector3, length: float, width: float) -> void:
	var p := get_parent()
	if p == null:
		return
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = width * 0.22
	cm.bottom_radius = width * 0.32
	cm.height = length
	cm.radial_segments = 8
	cm.rings = 1
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.93, 1.0, 0.75) if not profile.has("jet_status") else Color(0.55, 0.8, 0.25, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(m)
	m.global_position = start + dir * length * 0.5 + Vector3(0, 0.75 * scale.x, 0)
	m.look_at(m.global_position + dir, Vector3.UP)
	m.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(0.2, 1.0, 0.2), 0.4).set_ease(Tween.EASE_IN)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(m.queue_free)
	ImpactFx.burst(p, start + dir * length + Vector3(0, 0.4, 0), Vector3.UP,
		Color(0.75, 0.9, 1.0) if not profile.has("jet_status") else Color(0.5, 0.75, 0.2), 10)


## A run of clam_hits blows within clam_window s (blows its urn didn't block) and it clams up,
## if it isn't already busy with a blow, a jet, a stagger or coming out.
func _count_clam_hit(result: Dictionary) -> void:
	if is_dead() or result.get("guarded", false) or result.get("hazard", false) or int(result.get("damage", 0)) <= 0:
		return
	if _clam_window <= 0.0:
		_clam_hits = 0
	_clam_hits += 1
	_clam_window = float(profile.clam_window)
	if _clam_hits >= int(profile.clam_hits) and _clam_cd <= 0.0 and _state in [State.MOVE, State.WINDUP]:
		_clam_hits = 0
		_clam()


## Clam-up: it pulls into its urn (every blow blocked) while a red ring fills round it, then
## bursts out in a splash that shoves you away (unblockable: step out of the ring).
func _clam() -> void:
	if profile.get("clam_style", "") == "roots":
		_root_burst()
		return
	var time := float(profile.clam_time) * _tell_mult()
	var hold := _fit([GroupTactics.part(self, time, time, global_position)])
	if hold < 0.0:
		_clam_hits = int(profile.clam_hits)   # no room for it just now: the next blow it takes sets it off
		return
	time += hold
	clams += 1
	_blow_gen += 1
	_string.clear()
	_queued = Callable()
	_travel = {}
	EnemyProfiles.drop_token(self)
	_state = State.SPECIAL
	_clam_t = time
	_clam_cd = float(profile.clam_cd)
	_timer = time
	_stop()
	animate("tp_clam", time)
	Sfx.play("pot_gurgle", global_position + Vector3(0, 0.8, 0), -4.0, 0.8)
	var c := global_position
	var t := AttackTelegraph.circle(get_parent(), c, float(profile.clam_radius) * scale.x, time)
	t.landed.connect(func(center: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		Sfx.play("water_jet", center + Vector3(0, 0.6, 0), -3.0, 0.75)
		ImpactFx.burst(get_parent(), center + Vector3(0, 0.5, 0), Vector3.UP, Color(0.75, 0.9, 1.0), 12)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.clam_mult), pc.stats.spirit,
				pc.stats.get_res(_elem(Enums.Element.WATER))), false)
			var away: Vector3 = pc.global_position - center
			away.y = 0.0
			if pc.has_method("shove"):
				pc.shove((away.normalized() if away.length() > 0.05 else forward()) * 7.0))
	_queued = func():
		_clam_t = 0.0
		_state = State.RECOVER
		_timer = 0.5 * _recover_mult()
		animate("tp_burst", 0.5)


func is_clammed() -> bool:
	return _clam_t > 0.0


# --- Evolved kinds (step 125, PLAN-region2) ---------------------------------------------------

var _bombs_on_you := 99      # how many of this dive's bombs may come down on the player (their red circles share the special budget)

## Sporewing: `count` spore bombs shaken loose along the dive (it is `run` s long), evenly spaced;
## each drops where it is at that moment. A stagger mid-dive ends the travel and the drops.
func _drop_along(run: float, count: int) -> void:
	if _travel.is_empty() or count <= 0:
		return
	var drops: Array = []
	for i in count:
		drops.append(run * (1.0 - (i + 0.5) / float(count)))
	_travel["drops"] = drops
	_travel["on_drop"] = func(at: Vector3):
		GroupTactics.make_sure(self)   # the bombs come down whatever it does next
		if is_instance_valid(target) and AttackTelegraph.point_in_circle(target.global_position, at, float(profile.spore_radius) * scale.x,
				target.telegraph_margin() + 0.3):
			_bombs_on_you -= 1
			if _bombs_on_you < 0:
				return
		_spore_bomb(at, float(profile.spore_bloom) * _tell_mult())


## One spore bomb: it lands as a red circle that fills over `bloom` s, then bursts into a poison
## cloud (FloorHazard.spore_cloud: players only). The warning always comes first.
func _spore_bomb(at: Vector3, bloom: float) -> void:
	var p := get_parent()
	if p == null or not is_inside_tree():
		return
	var ground := Vector3(at.x, target.global_position.y if is_instance_valid(target) else at.y, at.z)
	Sfx.play("spore_drop", at + Vector3(0, 1.0, 0), -6.0, rng.randf_range(0.9, 1.15))
	var radius := float(profile.spore_radius) * scale.x
	var t := AttackTelegraph.circle(p, ground, radius, bloom)
	t.landed.connect(func(center: Vector3, r: float):
		if not is_instance_valid(p) or not p.is_inside_tree():
			return
		spore_bombs += 1
		Sfx.play("spore_pop", center + Vector3(0, 0.4, 0), -4.0, 1.2)
		p.add_child(FloorHazard.spore_cloud(center, r, mode)))


## Sporewing's second special (every rain_every-th): it climbs and shakes itself (the tell) while
## rain_count red circles fill round you, one on you; bombs fall and bloom into clouds.
func _spore_rain(tell: float) -> void:
	var c := _circle_spot(tell)
	tell = _book(tell, [], [[0.0, tell, c, 1]], true)   # it leaves clouds: no blow lands
	if tell < 0.0:
		return
	animate("sp_shake", tell)
	_timer = tell
	_stop()
	var spots: Array = [c]
	var n := int(profile.rain_count)
	var a0 := rng.randf() * TAU
	for i in n - 1:
		var a := a0 + TAU * i / float(maxi(n - 1, 1))
		spots.append(c + Vector3(cos(a), 0, sin(a)) * float(profile.rain_spread))
	for at in spots:
		_spore_bomb(at, tell)
	_queued = func():
		_state = State.RECOVER
		_timer = 0.6 * _recover_mult()


## Hollowstump pressed: roots burst round it instead of a clam-up. A red ring fills over
## clam_time (it is not guarded meanwhile: hit it or step out), then the roots snap up: damage
## and Bind (bind_time s) inside the ring.
func _root_burst() -> void:
	var time := float(profile.clam_time) * _tell_mult()
	var hold := _fit([GroupTactics.part(self, time, time, global_position)])
	if hold < 0.0:
		_clam_hits = int(profile.clam_hits)   # no room for it just now: the next blow it takes sets it off
		return
	time += hold
	root_bursts += 1
	_blow_gen += 1
	_string.clear()
	_queued = Callable()
	_travel = {}
	EnemyProfiles.drop_token(self)
	_state = State.SPECIAL
	_clam_cd = float(profile.clam_cd)
	_timer = time
	_stop()
	animate("tp_clam", time)
	Sfx.play(_snd("pot_gurgle"), global_position + Vector3(0, 0.8, 0), -4.0, 0.8)
	var t := AttackTelegraph.circle(get_parent(), global_position, float(profile.clam_radius) * scale.x, time)
	t.landed.connect(func(center: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		Sfx.play("root_burst", center + Vector3(0, 0.4, 0))
		for i in 6:
			var a := TAU * i / 6.0
			ImpactFx.burst(get_parent(), center + Vector3(cos(a), 0.2, sin(a)) * radius * 0.7, Vector3.UP, SpawnStyle.EARTH.lightened(0.15), 5)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
			_root_hit(pc, float(profile.clam_mult)))
	_queued = func():
		_state = State.RECOVER
		_timer = 0.6 * _recover_mult()
		animate("tp_burst", 0.6)


## Hollowstump's second special (every roots_every-th): it digs its roots in (the tell) while a
## red lane fills toward you (stopped by the first wall), then roots tear up along it.
func _root_lane(tell: float) -> void:
	tell = _book_tell(tell)
	if tell < 0.0:
		return
	var start := global_position
	var dir := target.global_position - start
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else forward()
	face(dir, 1.0, 1000.0)
	var length := float(profile.roots_length) * scale.x
	var wall := _wall_ahead(start, dir, length)
	if not wall.is_empty():
		var w: Vector3 = wall.position
		length = maxf(Vector2(w.x - start.x, w.z - start.z).length() - 0.3, 1.5)
	var width := float(profile.roots_width) * scale.x
	animate("hs_dig", tell)
	Sfx.play(_snd("pot_gurgle"), start + Vector3(0, 0.6, 0), -4.0, 0.7)
	_timer = tell
	_stop()
	var t := AttackTelegraph.line(get_parent(), start, dir, length, width, tell)
	t.landed.connect(func(_c: Vector3, _r: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		root_bursts += 1
		Sfx.play("root_burst", start + dir * length * 0.5 + Vector3(0, 0.4, 0))
		for i in 6:
			ImpactFx.burst(get_parent(), start + dir * (length * (i + 0.5) / 6.0) + Vector3(0, 0.2, 0), Vector3.UP,
				SpawnStyle.EARTH.lightened(0.15), 5)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, width, p.telegraph_margin())):
			_root_hit(pc, float(profile.roots_mult)))
	_queued = func():
		_state = State.RECOVER
		_timer = 0.8 * _recover_mult()
		animate("hs_pull", _timer)


## Roots catching a player: an unblockable blow and Bind for bind_time s (a refresh, never a
## stack, so it never runs past Tuning's 1.5 s).
func _root_hit(pc: Combatant, mult: float) -> void:
	_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(_elem(Enums.Element.GROUND))), false)
	if not pc.is_dead():
		pc.apply_status(Enums.Status.BIND, 0.0, false, float(profile.get("bind_time", -1.0)))


# --- Underlings (step 67): a commander's Warden or Mender --------------------------------------

const WARD_ICON := "ord_ward"


## True while this commander's Warden lives: nothing hurts it (heals still land).
func shielded() -> bool:
	if not takes_underling() or underling == null:
		return false
	var w: Variant = underling.get_ref()
	return w is Enemy and EnemyProfiles.underling_duty((w as Enemy).kind) == &"ward" and not (w as Enemy).is_dead() \
		and not (w as Enemy).is_queued_for_deletion()


# --- Elite gate (playtest 3 E4; reused by E5): a boss is immune while the elites it called live ---------------
## `begin_elite_gate(kinds, count)`: calls `count` Elites round it (BossAdds), turns it invulnerable in a blue shell
## (hits show "Immune", never 0; no heal) until they are all dead, then `gate_open` fires once. The boss bar reads
## `gate_text()` ("Destroy the elites: n/N"; the HUD shows it for any boss that returns one). The boss decides what
## to do when it opens (the Custodian vents).
signal gate_open

var gate_adds: BossAdds
var _gate_total := 0
## E5: a gate can also heal the boss (`heal_rate` of max HP per second up to `heal_cap` of it; green motes and the bar
## rising) until the elites are gone. `tick_gate(delta)` is the boss's to call each physics frame.
var gate_heal := 0.0
var gate_heal_cap := 0.9
var _gate_heal_fx := 0.0


func begin_elite_gate(kinds: Array, count: int, heal_rate := 0.0, heal_cap := 0.9, ring := BossAdds.RING,
		style := "burrow", hp_mult := 1.0, p_variant: int = Enums.Variant.ELITE, spots: Array = []) -> BossAdds:
	if gate_adds != null or count <= 0 or not is_inside_tree():
		return gate_adds
	_gate_total = count
	gate_heal = heal_rate
	gate_heal_cap = heal_cap
	gate_adds = BossAdds.call_in(self, kinds, count, p_variant, style, ring, hp_mult, spots)
	gate_adds.all_dead.connect(_end_elite_gate)
	if shield <= 0.0:
		_build_shield_mesh()
	if _shield_mesh:   # Step 294: sized to the body (a boss is bigger than the unit sphere), so the blue shell reads
		var r := maxf(hit_radius() * 1.3, 1.0)
		_shield_mesh.scale = Vector3.ONE * r
		_shield_mesh.position.y = maxf(r * 0.8, _shield_mesh.position.y)
	popup_text("Shielded!", Color(0.55, 0.8, 1.0))
	return gate_adds


func gated() -> bool:
	return gate_adds != null and is_instance_valid(gate_adds) and not gate_adds.is_queued_for_deletion()


func gate_text() -> String:
	return "Destroy the elites: %d/%d" % [gate_adds.alive(), _gate_total] if gated() else ""


# --- Boss bar (plan row U1): what the HUD draws under a boss's HP. A boss with a break gauge overrides these -----

func has_break_gauge() -> bool:
	return false


## The break gauge, 0..1; full while toppled.
func break_fill() -> float:
	return 0.0


## The phase's name, or "" for a boss without one.
func bar_phase_text() -> String:
	return ""


## The opening (and anything else worth saying), in words: colour is never the only signal (GDD 16).
func bar_state_text() -> String:
	return ""


## The gate's heal: climbs towards the cap while the elites live (never above it, never past a standing higher HP).
func tick_gate(delta: float) -> void:
	if gate_heal <= 0.0 or not gated() or is_dead():
		return
	if hp < max_hp * gate_heal_cap:
		hp = minf(hp + max_hp * gate_heal * delta, max_hp * gate_heal_cap)
		_gate_heal_fx -= delta
		if _gate_heal_fx <= 0.0 and is_inside_tree():
			_gate_heal_fx = 0.45
			var top := global_position + Vector3(0, 1.5, 0)
			for i in 3:
				var a := Sim.share() * TAU
				ImpactFx.burst(get_parent(), top + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5), Vector3.UP,
					Color(0.45, 1.0, 0.5), 5)


func _end_elite_gate() -> void:
	gate_adds = null
	gate_heal = 0.0
	if shield <= 0.0 and _shield_mesh:
		_shield_mesh.queue_free()
		_shield_mesh = null
	if not is_dead():
		popup_text("Shield down!", Color(1.0, 0.95, 0.6))
		gate_open.emit()


func _gate_block(result: Dictionary) -> void:
	if result.get("dot", false) or result.get("hazard", false) or result.get("heal", false):
		return
	if _shield_ping_t <= 0.0:
		_shield_ping_t = 0.3
		popup_text("Immune", Color(0.55, 0.8, 1.0))
		_flicker_shell()
		if is_inside_tree():
			Sfx.play("ward_block", global_position + Vector3(0, 1.2, 0), -4.0, size_pitch())


## A commander, or a leader that brings a Warden or Mender without commanding a squad (step 240).
func takes_underling() -> bool:
	return role == "commander" or bool(profile.get("leads_underling", false))


func leader_enemy() -> Enemy:
	var c: Variant = leader.get_ref() if leader else null
	return c if c is Enemy and not (c as Enemy).is_dead() else null


## Ties an underling to its commander (a commander has one). A Warden also gets the gold link beam
## and the shield icon over the commander.
static func bind_underling(commander: Enemy, u: Enemy) -> void:
	if commander == null or u == null or commander.underling != null and commander.underling.get_ref() != null:
		return
	commander.underling = weakref(u)
	u.leader = weakref(commander)
	if EnemyProfiles.underling_duty(u.kind) == &"ward" and u.is_inside_tree() and commander.is_inside_tree():
		u.ward_link = Tether.link_ward(u.get_parent(), u, commander)
		commander.ward_link = u.ward_link
		commander.set_shield_mark(true)


## An unbound underling looks for a commander of its own room (or, in the field, nearby) that has
## no underling yet; whatever placed it, it ends up bound.
func _bind_tick(delta: float) -> void:
	if leader != null or not is_inside_tree():
		return
	_bind_t -= delta
	if _bind_t > 0.0:
		return
	_bind_t = 0.5
	var room := room_group()
	var best: Enemy = null
	var best_d := 9.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var c := n as Enemy
		if c == null or not c.takes_underling() or c.is_dead() or c.room_group() != room \
				or (c.underling != null and c.underling.get_ref() != null):
			continue
		var d := c.global_position.distance_to(global_position)
		if room != &"" or d < best_d:
			if best == null or d < best_d:
				best = c
				best_d = d
	if best:
		Enemy.bind_underling(best, self)


## The shield stops a blow: a "Shielded" ping and a gold dome flash (not on every tick of a DoT).
func _shield_block(result: Dictionary) -> void:
	if result.get("dot", false) or result.get("hazard", false):
		return
	if _shield_ping_t <= 0.0:
		_shield_ping_t = 0.3
		popup_text("Shielded", Color(1.0, 0.82, 0.35))
		_flicker_shell()
		if is_inside_tree():
			Sfx.play("ward_block", global_position + Vector3(0, 1.2, 0), -4.0, size_pitch())


## The shield icon over a commander while its Warden lives (colour is not the only signal: it is a
## shield shape; gold is an enemy buff).
func set_shield_mark(on: bool) -> void:
	if _shield_mark and is_instance_valid(_shield_mark):
		_shield_mark.queue_free()
		_shield_mark = null
	if not on or not is_inside_tree() or body_mesh == null:
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(UiIcon.make(WARD_ICON, BUFF_GOLD, 64.0, 0, false))
	var sp := Sprite3D.new()
	sp.name = "ShieldMark"
	sp.add_child(vp)
	sp.texture = vp.get_texture()
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.pixel_size = 0.5 / 64.0
	sp.no_depth_test = true
	sp.render_priority = 2
	sp.shaded = false
	sp.transparent = true
	sp.position.y = maxf(2.65, body_top + 0.85) + body_mesh.position.y + 0.55   # above the order icon
	sp.scale = Vector3.ONE / maxf(scale.x, 0.1)
	drawn().add_child(sp)
	_shield_mark = sp


## The Warden fell: a shatter burst and sound, the commander staggers.
func _warden_fell() -> void:
	var c := leader_enemy()
	if is_inside_tree():
		var at := global_position + Vector3(0, 1.0, 0)
		ImpactFx.burst(get_parent(), at, Vector3.UP, BUFF_GOLD, 18)
		Sfx.play("ward_shatter", at, 2.0, size_pitch())
	if c and not c.is_dead():
		c.set_shield_mark(false)
		c.popup_text("Unshielded!", BUFF_GOLD)
		c.stun(Tuning.WARDEN_STAGGER, "Staggered!")
		c._stun_guard = Tuning.WARDEN_STAGGER


func _clear_underling_fx() -> void:
	if ward_link and is_instance_valid(ward_link):
		ward_link.snap()
	if _shield_mark and is_instance_valid(_shield_mark):
		_shield_mark.queue_free()
		_shield_mark = null


## The commander is gone: the Warden flees, the Mender heals at half rate until killed.
func orphan() -> void:
	orphaned = true
	if EnemyProfiles.underling_duty(kind) == &"ward":
		popup_text("Flees!", BUFF_GOLD)


## The Mender's clock: a ring every MENDER_PULSE s (the model lifts its staff just before).
func _mender_tick(delta: float) -> void:
	if _state == State.DAZED:
		return
	_pulse_t -= delta
	if _pulse_t <= 0.3 and not _pulse_cued and _pulse_t > 0.0:
		_pulse_cued = true
		animate("mn_pulse", 0.6)
	if _pulse_t > 0.0:
		return
	_pulse_t = Tuning.MENDER_PULSE
	_pulse_cued = false
	if _skip_pulse:
		_skip_pulse = false
		popup_text("Interrupted", Color(1.0, 0.82, 0.35))
		return
	mender_pulse()


## One pulse: a gold ring, and every enemy in range (not a boss, not itself) heals a share of max HP.
## Returns how many it healed.
func mender_pulse() -> int:
	var healed := 0
	var share := Tuning.MENDER_HEAL * (Tuning.MENDER_BROKEN_MULT if orphaned else 1.0)
	if is_inside_tree():
		_pulse_ring(Tuning.MENDER_RADIUS)
		Sfx.play("mend_pulse", global_position + Vector3(0, 1.0, 0), -3.0, size_pitch())
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Enemy
			# Bosses are never healed, except the mini-boss this Mender serves (step 240).
			if e == null or e == self or e.is_dead() or e.hp >= e.max_hp \
					or e.boss_rank != "" and e != leader_enemy():
				continue
			var flat := e.global_position - global_position
			flat.y = 0.0
			if flat.length() > Tuning.MENDER_RADIUS:
				continue
			var amount := minf(e.max_hp * share * (Tuning.MENDER_BOSS_MULT if e.boss_rank != "" else 1.0),
				e.max_hp - e.hp)
			e.hp += amount
			e.popup_text("+" + str(maxi(1, roundi(amount))), Color(0.45, 1.0, 0.5))
			healed += 1
	return healed


## A flat gold ring that sweeps out to `radius` and fades.
func _pulse_ring(radius: float) -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.93
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 6
	ring.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(BUFF_GOLD, 0.85)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.12, 0)
	ring.scale = Vector3(0.3, 1.0, 0.3)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.55)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(ring.queue_free)


# --- Pack plays and the guard-break (step 69) ----------------------------------------------

var _break_cd := 0.0


func _now() -> float:
	return GroupTactics.now()   # the game's clock (step 562): pack plays wait out a pause and a hitstop too


## The pack director's say in where it stands while a play's tell runs (blows are gated in _token).
## True if it used the frame to walk to its spot.
func _pack_play(to: Vector3, delta: float) -> bool:
	if conducted:
		return false
	var now := _now()
	GroupTactics.tick(self, now)
	GroupTactics.tick_jobs(self, now)
	var it := GroupTactics.intent(self, now)
	if it.is_empty() or not it.holding or it.spot == Vector3.INF:
		return false
	var d: Vector3 = it.spot - global_position
	d.y = 0.0
	if d.length() < 1.2:
		face(to, delta, _turn())
		_stop()
		return true
	face(to, delta, _turn())
	_move_dir(d.normalized(), 1.0)
	return true


# --- Jobs while it waits (step 566; GroupTactics "Jobs" hands them out) ---------------------

## Whether it has a side to block now.
func blocking() -> bool:
	return not GroupTactics.job_of(self).is_empty()


## How far from you it waits its turn.
func wait_ring() -> float:
	return float(profile.get("ring", _reach() + 1.5))


## Its slot is taken: it walks round you (never through you) to the side it blocks. False if it has none.
func _wait_turn(to: Vector3) -> bool:
	var job := GroupTactics.job_of(self)
	if job.is_empty():
		return false
	var out := -to
	var turn := wrapf(float(job.angle) - GroupTactics.bearing(out), -PI, PI)
	var far := to.length() - wait_ring()
	if absf(turn) * wait_ring() < 0.7 and absf(far) < 0.7:
		_stop()
		return true
	var radial := out.normalized() if out.length() > 0.01 else GroupTactics.toward(job.angle)
	var round_ := Vector3(-radial.z, 0, radial.x) * signf(turn) * clampf(absf(turn) * 2.0, 0.0, 1.0)
	_move_dir((round_ - radial * clampf(far, -1.0, 1.0)).normalized(), 1.0)
	return true


## A herding shot: it lobs one at the ground beside you, booked like any other attack. False if the schedule has no room.
func herd_shot(spot: Vector3) -> bool:
	var hold := GroupTactics.book(target, [GroupTactics.part(self, Tuning.HERD_WARN, Tuning.HERD_WARN, spot, true)], mode)   # not _fit: it never claims a turn
	if hold < 0.0:
		return false
	var warn := Tuning.HERD_WARN + hold
	GroupTactics.job_count.herd += 1
	_bolt_cd = maxf(_bolt_cd, warn + 0.2)
	var shot := EnemyMoves.basic(kind, "shot", "shoot")
	animate(shot, 0.5)
	var leaves := maxf(CreatureModel.contact_time(shot, 0.5), 0.1)
	var c_: Color = {"caster": Color(0.3, 0.7, 1.0), "ranged": Color(1.0, 1.0, 0.5)}.get(role, Color(0.6, 0.3, 0.9))   # its bolt's colour
	var look := [c_.darkened(0.5), c_.lightened(0.5), c_.lightened(0.2)]
	var parent := get_parent()
	get_tree().create_timer(leaves, false).timeout.connect(func():
		if is_instance_valid(self) and is_inside_tree() and is_instance_valid(parent):
			WaterSplash.blob(parent, global_position + Vector3(0, 1.0 + body_mesh.position.y * 0.5, 0), spot, warn - leaves, look, 0.45))
	var t := AttackTelegraph.circle(parent, spot, Tuning.HERD_RADIUS, warn)
	t.landed.connect(func(c: Vector3, r: float):
		if not is_inside_tree() or is_dead():
			return
		Sfx.play("impact_earth", c + Vector3(0, 0.2, 0), -6.0)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, r, p.telegraph_margin())):
			_bolt_hit(pc, role != "ranged"))
	return true


# --- Its own job while it waits (step 580, KindJob) ----------------------------------------------

## Starts one. False if it can't after all.
func take_job(j: KindJob) -> bool:
	job = j
	if j.stage == 0 and not j.start():
		job = null
		return false
	_bolt_cd = maxf(_bolt_cd, j.lead)   # its next plain shot waits for the pose
	var named: String = "bluff" if j.data.is_empty() else j.id
	GroupTactics.job_count.kind[named] = int(GroupTactics.job_count.kind.get(named, 0)) + 1
	return true


## Since when it has asked for a slot to strike (0: it isn't asking).
func asked_since() -> float:
	return float(_want["melee"][0]) if want_rank("melee") >= 0 else 0.0


## It is over: done, cut short by its turn, or spoiled.
func end_job() -> void:
	if job == null:
		return
	var j := job
	job = null
	_job_cd = GroupTactics.now() + rng.randf_range(Tuning.KIND_JOB_CD[0], Tuning.KIND_JOB_CD[1])
	j.end()
	if j.booked and _state == State.MOVE:   # a push or a nip that won't come now (in any other state it has booked anew)
		GroupTactics.release(self)


## One look of its job. False when it has none any more, so it decides as usual.
func _job_step(to: Vector3, dist: float) -> bool:
	_start_deciding(_since)
	GroupTactics.tick_jobs(self, _now())   # the others may be busy too
	if job != null and (job.beat or job.locked):
		for w in _want.values():   # it keeps its place, and lets the next one by
			w[1] = GroupTactics.now()
	elif job != null and (squad != null and squad.order != "" or _my_turn(to, dist)):
		GroupTactics.job_count.cut += 1
		end_job()
	if job != null and not job.step(to, dist, _dt()):
		end_job()
		if _state == State.MOVE:
			_stop()
	if job != null or _state != State.MOVE:
		_end_deciding()
		_hold = false
		return true
	return false


## Whether its slot has come: it asks as it would without a job.
func _my_turn(to: Vector3, dist: float) -> bool:
	if profile.pattern in GroupTactics.BLOCK_PATTERNS and dist < float(profile.get("ring", _reach() + 1.0)) + 1.0 and _token("melee"):
		return true
	if _special_cd <= 0.0 and dist < _special_range() and dist >= profile.special_range[0] and _special_ready(to) and _token("special"):
		return true
	return _bolt_cd <= 0.0 and profile.has("bolt_cd") and dist <= 13.0 and _clear_line(target)


## Its job was spoiled: it sprawls, Exposed, and asks for a slot anew. No stun guard follows, so a real stun can still land.
func caught_out(seconds: float = Tuning.JOB_OPEN, say: String = "Caught out!") -> void:
	if is_dead() or boss_rank != "":
		return
	var guard_was := _stun_guard
	stun(seconds, say)
	_stun_guard = guard_was
	_want.clear()
	apply_status(Enums.Status.EXPOSED, 0.0, true, seconds)
	GroupTactics.job_count.spoiled += 1
	Sfx.play("status_exposed", global_position + Vector3(0, 1.0, 0), -3.0, 1.2 * size_pitch())


## Pulled up out of the ground, caught out.
func dig_up(say: String) -> void:
	_set_buried(false)
	_surface_t = 0.0
	_sink_after = false
	caught_out(1.6, say)


## Its pace for a while (a spotlight, a slipstream, sap).
func hurry(mult: float, seconds: float) -> void:
	_hurry_t = maxf(_hurry_t, seconds) if is_equal_approx(_hurry, mult) else seconds
	_hurry = mult


## Spat over `pc`'s head: out of reach, and through them, until it touches down.
func fly_over(pc: PlayerController) -> void:
	_in_air = true
	_flown_over = weakref(pc)
	add_collision_exception_with(pc)


func touch_down() -> void:
	if _flown_over == null:
		return
	var pc = _flown_over.get_ref()
	_flown_over = null
	_in_air = false
	if pc != null:
		remove_collision_exception_with(pc)


## A ripe bud's petals: they soak up one blow.
func wrap_in_petals() -> void:
	petals = true
	GroupTactics.job_count.helped += 1
	popup_text("Petals", KindJob.BUFF)
	Sfx.play("spell_ward", global_position + Vector3(0, 1, 0), -8.0, 1.4)
	_petal_fx = Node3D.new()
	for i in 6:
		var p := KindJob.orb(Color(0.95, 0.6, 0.75), 0.26, 0.4)
		p.scale = Vector3(0.35, 1.4, 1.0)
		p.position = Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * (body_hit_radius() + 0.15) + Vector3(0, body_mesh.position.y, 0)
		p.rotation = Vector3(0, -TAU * i / 6.0, -0.25)
		_petal_fx.add_child(p)
	drawn().add_child(_petal_fx)


func _shed_petals() -> void:
	petals = false
	if is_instance_valid(_petal_fx):
		_petal_fx.queue_free()
	popup_text("Petals gone", KindJob.BUFF)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 1, 0), Vector3.UP, Color(0.95, 0.6, 0.75), 10)
	Sfx.play("sac_pop", global_position + Vector3(0, 1, 0), -6.0, 1.3)


## Raises a ZoneFence along `line` ({a, b, heights}); a stun before it stands stops it.
func raise_fence(line: Dictionary) -> void:
	_state = State.SPECIAL
	_timer = Tuning.FENCE_WARN
	_queued = Callable()
	_stop()
	animate(EnemyMoves.basic(kind, "shot", "shoot"), Tuning.FENCE_WARN)
	popup_text("Cut off!", Color(1.0, 0.45, 0.2))
	ZoneFence.place(get_parent(), self, target, line)


## A pin: its special is ready the moment the play is called.
func ready_special() -> void:
	_special_cd = 0.0


## Anti-turtle: you have held guard too long. A telegraphed blow in front of it that guard doesn't
## stop (unblockable) but a well-timed parry does.
func _start_guard_break() -> void:
	var dir := forward()
	dir.y = 0.0
	dir = dir.normalized()
	var center := global_position + dir * 1.2 * scale.x
	var tell := _book_tell(Tuning.GUARD_BREAK_TELL * _tell_mult(), center)
	if tell < 0.0:
		return
	_state = State.SPECIAL
	_break_cd = Tuning.GUARD_BREAK_CD
	var r := Tuning.GUARD_BREAK_RADIUS * scale.x
	popup_text("Guard break!", Color(1.0, 0.45, 0.2))
	animate(EnemyMoves.basic(kind, "windup", "windup"), tell + 0.1)
	_timer = tell
	var t := AttackTelegraph.circle(get_parent(), center, r, tell)
	t.landed.connect(func(c: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		Sfx.play("slam_heavy", c)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * Tuning.GUARD_BREAK_DMG, 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(_elem(Enums.Element.NEUTRAL))), false, false, "guard_break")
			if _state == State.DAZED:
				return)
	_queued = func():
		_state = State.RECOVER
		_timer = float(profile.get("recover", 0.7)) * _recover_mult()


# --- Step 127: the Gloomtoad and the Leechling (GDD 08, New kinds) --------------------------

## Gloomtoad: its specials alternate, a leap onto a marked shadow and a tongue-pull from range.
## The tongue waits (stays owed) while you are too close or it has no line to you.
func _toad_special(tell: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	if int(profile.get("comet_every", 0)) > 0:
		_croak_turn += 1
		if _croak_turn % int(profile.comet_every) == 0:
			_comet_start(float(profile.tell) * _tell_mult())
			return
	if int(profile.get("croak_every", 0)) > 0:
		_croak_turn += 1
		if _croak_turn % int(profile.croak_every) == 0 and not _live_puddles().is_empty():
			_croak(float(profile.croak_tell) * _tell_mult())
			return
	if _tongue_owed and to.length() >= float(profile.tongue_min) * scale.x and _clear_line(target):
		_tongue_owed = false
		_tongue(float(profile.tongue_tell) * _tell_mult())
		return
	_tongue_owed = true
	_toad_leap(tell)


## It crouches (the held tell) while a red shadow fills where you stand (stopped short of a wall,
## at most leap_range m away), then leaps (`_begin_travel`) and lands on it as the circle fills: a
## belly-flop (unblockable, step out) that leaves a toxic pool, and a long recovery, the punish.
func _toad_leap(tell: float) -> void:
	var from := global_position
	var to := _circle_spot(tell) - from
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.01 else forward()
	var reach := minf(to.length(), float(profile.leap_range) * scale.x)
	var wall := _wall_ahead(from, dir, reach)
	if not wall.is_empty():
		var w: Vector3 = wall.position
		reach = maxf(Vector2(w.x - from.x, w.z - from.z).length() - 0.8, 0.0)
	var land := from + dir * reach
	land.y = target.global_position.y
	tell = _book_tell(tell, land)
	if tell < 0.0:
		return
	var flight := minf(float(profile.leap_flight), tell * 0.5)
	face(dir, 1.0, 1000.0)
	var t := AttackTelegraph.circle(get_parent(), land, float(profile.flop_radius) * scale.x, tell)
	t.landed.connect(_on_flop)
	animate("gt_crouch", tell - flight)
	Sfx.play("toad_croak", global_position + Vector3(0, 0.8, 0), -2.0, size_pitch())
	_timer = maxf(tell - flight, 0.05)
	_queued = func():
		toad_leaps += 1
		_begin_travel(dir, reach, maxf(reach, 0.1) / flight, "gt_leap", 0.0, Callable(), State.RECOVER,
			float(profile.flop_recover) * _recover_mult(), "gt_flop")


## The belly-flop lands (the circle filled): damage in the ring, a shudder, and a toxic pool.
func _on_flop(center: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead() or _state == State.DAZED:
		return
	toad_flops += 1
	get_tree().call_group("camera_rig", "add_trauma", 0.4)
	Sfx.play("toad_flop", center + Vector3(0, 0.3, 0))
	ImpactFx.burst(get_parent(), center + Vector3(0, 0.2, 0), Vector3.UP, Color(0.35, 0.5, 0.15), 10)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.flop_mult),
			pc.stats.spirit, pc.stats.get_res(_special_elem(Enums.Element.DARK))), false)
	_make_pool(center)
	_affinity_field(center)


## The flop's pool: the swamp dungeon's toxic pool (FloorHazard.toxic_pool) that dries up. At most
## pool_max of one toad's lie at once; its oldest dries first, so a long fight is not a flood.
func _make_pool(at: Vector3) -> void:
	var p := get_parent()
	if p == null or not is_inside_tree():
		return
	if int(profile.pool_max) <= 0:   # the Comet Toad leaves a crater instead (step 312)
		return
	_pools = _pools.filter(func(old): return is_instance_valid(old))
	while _pools.size() >= int(profile.pool_max):
		var old: FloorHazard = _pools.pop_front()
		old.queue_free()
	var h: FloorHazard
	if String(profile.get("pool_style", "")) == "shock":
		h = FloorHazard.shock_puddle(at, float(profile.pool_radius) * scale.x, float(profile.pool_time), mode)
	else:
		h = FloorHazard.toxic_pool(at, float(profile.pool_radius) * scale.x, float(profile.pool_time), mode)
	p.add_child(h)
	_pools.append(h)


## How far its tongue reaches toward `dir`: tongue_length, cut short by the first wall.
func tongue_length(from: Vector3, dir: Vector3) -> float:
	var length := float(profile.tongue_length) * scale.x
	var wall := _wall_ahead(from, dir, length)
	if wall.is_empty():
		return length
	var w: Vector3 = wall.position
	return maxf(Vector2(w.x - from.x, w.z - from.z).length() - 0.3, 0.5)


## The tongue: it rears and aims (the held tell) while a red lane fills toward you, stopped by the
## first wall. When it fills the tongue lashes the whole lane at once: whoever is still in it
## (and has a clear line) takes a light hit and is dragged in (`shove` each frame, so walls stop
## you as they stop everything); then it follows with a slam on a red circle at its feet (blockable,
## a parry stuns it). Step out of the lane and it only whiffs, and a whiff is the punish.
func _tongue(tell: float) -> void:
	var pulled := tell + float(profile.pull_time)
	var slams := pulled + float(profile.slam_tell) * _tell_mult()
	tell = _book(tell, [[tell, tell], [slams, slams + 0.03]], [[0.0, tell, Vector3.INF, 1], [pulled, slams, Vector3.INF, 1]])
	if tell < 0.0:
		return
	var start := global_position
	var dir := target.global_position - start
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else forward()
	face(dir, 1.0, 1000.0)
	var length := tongue_length(start, dir)
	var width := float(profile.tongue_width)
	animate("gt_aim", tell)
	Sfx.play("toad_croak", start + Vector3(0, 0.8, 0), -2.0, size_pitch() * 0.85)
	_timer = tell
	_stop()
	AttackTelegraph.line(get_parent(), start, dir, length, width, tell)
	_queued = func():
		if is_dead() or not is_inside_tree():
			return
		Sfx.play("toad_tongue", start + Vector3(0, 0.8, 0))
		var caught := _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length, width,
			p.telegraph_margin()) and _clear_line(p))
		if caught.is_empty():
			GroupTactics.release(self)   # no slam follows
			_state = State.RECOVER
			_timer = float(profile.tongue_recover) * _recover_mult()
			animate("gt_flop", _timer)
			return
		tongue_pulls += 1
		for pc in caught:
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.tongue_mult),
				pc.stats.spirit, pc.stats.get_res(_special_elem(Enums.Element.DARK))), false)
			if int(profile.get("tongue_shock", 0)) > 0 and not pc.is_dead() and in_puddle(pc):
				shock_player(pc, int(profile.tongue_shock))   # the tongue conducts: you are standing in the charge
		if _state == State.DAZED:
			return
		animate("gt_tongue", float(profile.pull_time))
		_state = State.SPECIAL
		_timer = float(profile.pull_time)
		_pull = {"who": caught, "left": float(profile.pull_time)}
		_queued = func(): _toad_slam(float(profile.slam_tell) * _tell_mult())


## The shock puddles lying now (any Voltoad's), as hazards.
func _live_puddles() -> Array:
	if not is_inside_tree():
		return []
	return get_tree().get_nodes_in_group(&"shock_puddles").filter(
		func(h): return is_instance_valid(h) and h.active and not h.is_queued_for_deletion())


## Whether `who` stands in a shock puddle right now.
static func in_puddle(who: Node3D) -> bool:
	if who == null or not who.is_inside_tree():
		return false
	for h in who.get_tree().get_nodes_in_group(&"shock_puddles"):
		if is_instance_valid(h) and h.active and h is FloorHazard:
			var d := Vector2(who.global_position.x - h.global_position.x, who.global_position.z - h.global_position.z)
			if d.length() <= minf(h.size.x, h.size.y) * 0.5:
				return true
	return false


## Shock stacks on a player, from an enemy source: `stacks` of them, one more while a Splicerling's
## drain has you conductive (`conductive_until` meta). Stacks past the cap jolt (Tuning.STATUSES).
static func shock_player(pc: Combatant, stacks: int = 1) -> void:
	if pc == null or not is_instance_valid(pc) or pc.is_dead():
		return
	var n := stacks
	if pc.has_meta(&"conductive_until") and float(pc.get_meta(&"conductive_until")) > GroupTactics.now():
		n += 1
	for _i in n:
		pc.apply_status(Enums.Status.SHOCK, 0.0, true)


## The charged croak (its second special): it rears (the held tell) while a red line fills between every
## live puddle, chained nearest to nearest from the toad (so the arc visits them all), then the arc snaps
## down every line: whoever stands on one takes a blow (unblockable, Thunder) and Shock. Stand clear of
## the lines and it only whiffs: the long recovery is the punish.
func _croak(tell: float) -> void:
	tell = _book_tell(tell)
	if tell < 0.0:
		return
	var puddles := _live_puddles()
	var pts: Array = [global_position]
	var left: Array = puddles.duplicate()
	while not left.is_empty():
		var last: Vector3 = pts[pts.size() - 1]
		left.sort_custom(func(a, b): return a.global_position.distance_to(last) < b.global_position.distance_to(last))
		pts.append(left.pop_front().global_position)
	var lines: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		d.y = 0.0
		if d.length() < 0.5:
			continue
		var dir := d.normalized()
		lines.append({"a": a, "dir": dir, "len": d.length()})
		AttackTelegraph.line(get_parent(), a, dir, d.length(), float(profile.croak_width), tell)
	face(to_dir_or_forward(target), 1.0, 1000.0)
	animate("gt_croak", tell)
	Sfx.play(_snd("toad_croak"), global_position + Vector3(0, 0.8, 0), -1.0, size_pitch() * 1.1)
	_state = State.SPECIAL
	_timer = tell
	_stop()
	_queued = func():
		if is_dead() or not is_inside_tree():
			return
		volt_croaks += 1
		Sfx.play("shock_zap", global_position + Vector3(0, 0.8, 0), -2.0)
		var w := float(profile.croak_width)
		var hit_any := false
		for pc in _players_where(func(p):
				for l in lines:
					if AttackTelegraph.point_in_line(p.global_position, l.a, l.dir, l.len, w, p.telegraph_margin()):
						return true
				return false):
			hit_any = true
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.croak_mult),
				pc.stats.spirit, pc.stats.get_res(_special_elem(Enums.Element.THUNDER))), false)
			if not pc.is_dead():
				shock_player(pc, int(profile.croak_shock))
		for l in lines:
			ImpactFx.burst(get_parent(), l.a + l.dir * l.len * 0.5 + Vector3(0, 0.2, 0), Vector3.UP, Color(0.4, 0.9, 1.0), 6)
		_state = State.RECOVER
		_timer = (1.3 if hit_any else 1.6) * _recover_mult()
		animate("gt_flop", _timer)


func to_dir_or_forward(who: Node3D) -> Vector3:
	if who == null or not is_instance_valid(who):
		return forward()
	var d := who.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else forward()


## One frame of the pull: everyone caught is drawn toward it until they are at its feet.
func _pull_step(delta: float) -> void:
	_pull.left -= delta
	var stop := float(profile.pull_stop) * scale.x
	for pc in _pull.who:
		if not is_instance_valid(pc) or pc.is_dead() or not pc.has_method("shove"):
			continue
		var d: Vector3 = global_position - pc.global_position
		d.y = 0.0
		if d.length() > stop:
			pc.shove(d.normalized() * float(profile.pull_speed))
	if _pull.left <= 0.0:
		_pull = {}


## The slam after a pull: a red circle in front of it (where the pull leaves you), then the blow
## (blockable: a parry stuns it) and a long recovery.
func _toad_slam(tell: float) -> void:
	var dir := forward()
	dir.y = 0.0
	dir = dir.normalized()
	var center := global_position + dir * float(profile.slam_ahead) * scale.x
	var r := float(profile.slam_radius) * scale.x
	_state = State.SPECIAL
	_timer = tell
	_stop()
	animate("gt_slam", tell / EnemyMoves.CONTACT["gt_slam"])
	var t := AttackTelegraph.circle(get_parent(), center, r, tell)
	t.landed.connect(func(c: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
		Sfx.play("slam_heavy", c)
		ImpactFx.burst(get_parent(), c + Vector3(0, 0.15, 0), Vector3.UP, Color(0.4, 0.5, 0.2), 8)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.slam_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(_special_elem(Enums.Element.DARK))), true)
			if _state == State.DAZED:
				return
		_affinity_field(c))
	_queued = func():
		_state = State.RECOVER
		_timer = float(profile.slam_open) * _recover_mult()
		animate("gt_flop", _timer)


## Leechling: darts at you keeping its distance, and hops to latch when its turn comes. Pointed at
## a host with `latch_onto` (a ward in the siege) it goes for that instead and latches on contact.
func _pattern_leech(to: Vector3, dist: float, delta: float) -> void:
	if latch_goal != null and Latch.valid_host(latch_goal):
		var g := latch_goal.global_position - global_position
		g.y = 0.0
		face(g, delta, _turn())
		if g.length() < 1.3:
			_attach(latch_goal)
		else:
			_move_dir(g.normalized(), 1.0)
		return
	face(to, delta, _turn())
	var ring := float(profile.ring)
	if dist > ring + 0.6:
		var zig := to.normalized().rotated(Vector3.UP, 0.5 * sin(Sim.ms() * 0.007 + _sway))
		_move_dir(zig, 1.0)
	else:
		_circle(to, dist, ring, 0.9)


## Where the host is its target: it goes for `host` (a ward, in the siege) and latches on contact.
func latch_onto(host: Node3D) -> void:
	latch_goal = host


func is_latched() -> bool:
	return _latch_host != null


## The hop: a small red circle where you stand, a coil (the tell), then it hops onto the circle
## (`_begin_travel`). If you are still in it, it bites (blockable; a parry stuns it) and, unless
## your guard is up or the host is full, clamps on.
func _latch_hop(tell: float) -> void:
	var from := global_position
	var to := _circle_spot(tell) - from
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.01 else forward()
	var length := minf(to.length(), float(profile.latch_range) * scale.x)
	var land := from + dir * length
	land.y = target.global_position.y
	tell = _book_tell(tell, land)
	if tell < 0.0:
		return
	var r := float(profile.latch_radius) * scale.x
	var flight := minf(float(profile.latch_flight), tell * 0.6)
	face(dir, 1.0, 1000.0)
	AttackTelegraph.circle(get_parent(), land, r, tell)
	animate("lt_coil", tell - flight)
	Sfx.play("leech_chitter", from + Vector3(0, 0.3, 0), -4.0, size_pitch())
	_timer = maxf(tell - flight, 0.05)
	_queued = func():
		_begin_travel(dir, length, maxf(length, 0.1) / flight, "lt_hop", 0.0, Callable(), State.RECOVER, 0.0, "",
			func(): _latch_land(land, r))


func _latch_land(land: Vector3, r: float) -> void:
	_state = State.RECOVER
	_timer = float(profile.latch_recover) * _recover_mult()
	if not is_instance_valid(target) or target.is_dead() \
			or not AttackTelegraph.point_in_circle(target.global_position, land, r, target.telegraph_margin()):
		return   # missed: it lies there for latch_recover s
	var pc := target
	var before := pc.hp
	_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.latch_mult), 0.0, 1.0,
		pc.stats.defense, pc.stats.get_res(_special_elem(Enums.Element.DARK))), true)
	if _state == State.DAZED or pc.is_dead():
		return   # parried
	if pc.get("guarding") == true or pc.hp >= before:
		popup_text("Bounced!", Color(0.7, 0.85, 1.0))   # your guard (or a barrier) keeps it off
		return
	_attach(pc)


## Clamps onto `host`: the seat, the quiet (it gives up its attack slots), the first drain a
## beat later. False if the host is full or cannot be latched.
func _attach(host: Node3D) -> bool:
	var slot := Latch.attach(self, host)
	if slot < 0:
		return false
	latches += 1
	_latch_host = host
	latch_goal = null
	_latch_shake = int(profile.shake_hits)
	_drain_t = float(profile.drain_tick)
	_state = State.LATCHED
	_timer = 0.0
	_queued = Callable()
	_travel = {}
	_string.clear()
	_stop()
	EnemyProfiles.drop_token(self)
	_latch_layer = collision_layer
	_latch_mask = collision_mask
	collision_layer = 0
	collision_mask = 0
	global_position = Latch.anchor(host, slot)
	face(host.global_position - global_position, 1.0, 1000.0)
	snap_visual()
	animate("lt_cling", 3600.0)
	Sfx.play("leech_latch", global_position, -2.0, size_pitch())
	popup_text("Latched!", Color(0.8, 0.45, 0.9))
	return true


## The host it clings to, or null once that host was freed (a typed variable must never be handed a freed one).
func _live_latch_host() -> Node3D:
	return _latch_host if is_instance_valid(_latch_host) else null


## Lets go (shaken off, the host fell, it was stunned or killed) and gives the seat back.
func _unlatch() -> void:
	if _latch_host == null:
		return
	var host := _live_latch_host()
	if host != null:
		Latch.detach(self, host)
	_latch_host = null
	collision_layer = _latch_layer
	collision_mask = _latch_mask
	_relatch_cd = float(profile.relatch)


## One frame latched: it rides its seat, pays the drain a tick at a time and drags a little.
func _latch_step(delta: float) -> void:
	var host := _live_latch_host()
	if host == null or not Latch.valid_host(host):
		_unlatch()
		_state = State.MOVE
		snap_visual()
		return
	var slot := Latch.slot_of(self, host)
	if slot < 0:   # lost its seat (the registry was cleared): drop off
		_unlatch()
		_state = State.MOVE
		return
	global_position = Latch.anchor(host, slot)
	face(host.global_position - global_position, 1.0, 1000.0)
	if host.has_method("apply_terrain"):
		host.apply_terrain(Latch.slow(Latch.count(host)))
	_drain_t -= delta
	if _drain_t > 0.0:
		return
	_drain_t = float(profile.drain_tick)
	var res := 0.0
	var spirit := 0.0
	if host is Combatant:
		res = (host as Combatant).stats.get_res(_special_elem(Enums.Element.DARK))
		spirit = (host as Combatant).stats.spirit
	var amount := DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.drain_mult), spirit, res) \
		* Latch.drain_share(slot)
	var cost: float = host.latch_drain(amount, self)
	if float(profile.get("drain_mp", 0.0)) > 0.0 and host is PlayerController:
		_drain_mp(host)
	drained += cost
	hp = minf(hp + cost * float(profile.drain_heal), max_hp)
	Sfx.play(_snd("leech_drain"), global_position, -8.0, size_pitch())
	animate("lt_drain", 0.4)


## A Splicerling's tick on the MP: drain_mp of the host's max MP (by its seat's share, like the HP drain),
## and the host is Shock-conductive for conduct_time s (shock_player counts one extra stack).
func _drain_mp(host: Node3D) -> void:
	var caster = host.get("caster")
	if caster != null and float(caster.max_mp) > 0.0:
		var take := minf(float(caster.max_mp) * float(profile.drain_mp) * Latch.drain_share(Latch.slot_of(self, host)),
			float(caster.mp))
		caster.mp -= take
		mp_drained += take
	host.set_meta(&"conductive_until", _now() + float(profile.get("conduct_time", 2.0)))


## The host attacked (Latch.shake): `points` off the shake count; at zero it is thrown off,
## stunned for shaken_stun s and unable to latch again for relatch s. True if it came off.
func shake(points: int = 1) -> bool:
	if _latch_host == null or is_dead():
		return false
	_latch_shake -= points
	if _latch_shake > 0:
		animate("lt_jolt", 0.25)
		Sfx.play("leech_shake", global_position, -10.0, size_pitch() * 1.1)
		return false
	_throw_off()
	return true


func _throw_off() -> void:
	var host := _live_latch_host()
	if host == null:   # the host was freed under it (a ward sold, the siege ended): just drop off
		_unlatch()
		return
	var away := global_position - host.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	away = away.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
	_unlatch()
	shake_offs += 1
	popup_text("Shaken off!", Color(0.7, 0.9, 1.0))
	Sfx.play("leech_shake", global_position, -3.0, size_pitch())
	_stun_guard = 0.0
	_begin_travel(away, 2.2, 8.0, "lt_fling", 0.0, Callable(), State.DAZED, float(profile.shaken_stun), "stunned")
	snap_visual()
# --- Step 126: the Bogmarshal (evolved Warcaller) ----------------------------------------------

## Its spore field: spore_count red circles round `at` (the first on it), each blooming into a
## poison cloud after spore_bloom s. The warning (the circle filling) always comes first.
func _spore_field(at: Vector3) -> void:
	var parent := get_parent()
	var n := int(profile.spore_count)
	var a0 := rng.randf() * TAU
	for i in n:
		var spot := at
		if i > 0:
			var a := a0 + TAU * (i - 1) / float(maxi(n - 1, 1))
			spot = at + Vector3(cos(a), 0, sin(a)) * float(profile.spore_spread)
		if parent.has_method("open_at") and not parent.open_at(spot):
			continue
		_spore_bomb(spot, float(profile.spore_bloom) * maxf(_tell_mult(), 1.0))


## Its second special (every burrow_every-th): the Burrow order. It slams its staff down (the held
## tell) while up to burrow_max free squad members sink into the mud and run under it to a ring
## round where you stand (burrow_ring m; the arc facing where you look stays open). A mud ripple
## and a red circle show every spot from the first moment; each member surfaces as its circle
## fills, burrow_gap s after the one before, with a punish window. Spots are fixed at the start,
## the trip is `_begin_travel` (never a teleport), and each member surfaces by its own callback,
## so the order outlives its commander. False (nothing started) when it can't be done fairly.
func _burrow_order() -> bool:
	if squad == null or squad.broken or squad.order != "" or not is_instance_valid(target):
		return false
	var parent := get_parent()
	var centre := target.global_position
	var free: Array = []
	for m in squad.members():
		var e := m as Enemy
		if e == self or e.profile.get("underling", false) or e.profile.get("commander", false) or e._flyer() \
				or e.buried or e._state != State.MOVE or e.boss_rank != "" \
				or e.global_position.distance_to(global_position) > float(profile.burrow_range):
			continue
		free.append(e)
	if free.size() < 2:
		return false
	free.sort_custom(func(a, b): return a.global_position.distance_to(centre) < b.global_position.distance_to(centre))
	var n := mini(free.size(), int(profile.burrow_max))
	var fwd := -target.global_transform.basis.z
	fwd.y = 0.0
	var back := atan2(-fwd.z, -fwd.x) if fwd.length() > 0.01 else 0.0
	var span := deg_to_rad(float(profile.burrow_arc)) * float(n - 1) / 3.0
	var hold := maxf(float(profile.burrow_tell) * _tell_mult(), float(profile.burrow_tell))
	var sink := float(profile.burrow_sink)
	var gap := maxf(float(profile.burrow_gap), GroupTactics.gap(mode) + Tuning.CONTACT_SLACK)   # in the crowd's rhythm (step 562)
	var plan: Array = []   # [member, spot, fill time]
	var pool := free.slice(0, n)
	for i in n:
		var a := back + span * (float(i) / float(n - 1) - 0.5)
		var dir := Vector3(cos(a), 0, sin(a))
		var spot := centre + dir * float(profile.burrow_ring)
		if parent.has_method("open_at") and not parent.open_at(spot):
			spot = centre + dir * float(profile.burrow_ring) * 0.7
			if not parent.open_at(spot):
				continue
		pool.sort_custom(func(x, y): return x.global_position.distance_to(spot) < y.global_position.distance_to(spot))
		var found: Enemy = null
		var fill := hold + 0.9 + plan.size() * gap
		for cand in pool:
			var off: Vector3 = spot - cand.global_position
			off.y = 0.0
			var flat := off.length()
			if flat / maxf(fill - sink, 0.1) > float(profile.burrow_speed):
				continue   # too far to arrive before the circle fills
			if flat > 0.5 and not cand._wall_ahead(cand.global_position, off, flat).is_empty():
				continue   # the way is blocked: it would stop short, away from its circle
			found = cand
			break
		if found == null:
			continue
		pool.erase(found)
		plan.append([found, spot, fill])
	if plan.size() < 2:
		return false
	# Their circles lie round you, not on you: they don't count toward the budget, but nobody lays another over them.
	var held := _fit(plan.map(func(p): return {"who": p[0], "hits": [[p[2], p[2]]], "shapes": [[0.0, p[2], p[1], 0]]}))
	if held < 0.0:
		_refuse("special")
		return true   # it tries the order again shortly
	for entry in plan:
		entry[2] += held
	burrow_orders += 1
	_state = State.SPECIAL
	_timer = hold
	_stop()
	animate("wc_burrow", hold + 0.2)
	popup_text("Burrow!", Color(1.0, 0.6, 0.4))
	Sfx.play("mud_surge", global_position + Vector3(0, 0.5, 0), 0.0)
	var total := 0.0
	for entry in plan:
		total = maxf(total, float(entry[2]))
		var m: Enemy = entry[0]
		var spot: Vector3 = entry[1]
		var fill: float = entry[2]
		var ground := Vector3(spot.x, centre.y, spot.z)
		var t := AttackTelegraph.circle(parent, ground, float(profile.burrow_radius), fill)
		t.set_meta(&"no_parry", true)
		var m_ref: WeakRef = weakref(m)
		var parent_ref: WeakRef = weakref(parent)
		t.landed.connect(func(at: Vector3, r: float):
			var mm = m_ref.get_ref()
			if mm != null:
				_burrow_bump(mm, at, r))
		for k in 3:   # mud ripples at the spot, from the first moment until it comes up
			get_tree().create_timer(0.45 * k, false).timeout.connect(func():
				var pr = parent_ref.get_ref()
				if pr != null:
					ImpactFx.burst(pr, ground + Vector3(0, 0.1, 0), Vector3.UP, SpawnStyle.EARTH.lightened(0.1), 4)
					Sfx.play("burrow_rumble", ground, -10.0, 1.2))
		m._burrow_go(spot, fill, sink, float(profile.burrow_punish))
	squad.gap = maxf(squad.gap, total + 1.5)
	_queued = func():
		animate("wc_slam", 0.6)
		Sfx.play("mud_surge", global_position + Vector3(0, 0.2, 0), 2.0, 0.8)
		_state = State.RECOVER
		_timer = 0.8 * _recover_mult()
	return true


## A squad member's trip: it sinks (sink s, can be hit meanwhile), runs under the ground to `spot`
## and comes up as its circle fills (`fill` s from now). A watchdog brings it up if anything cut the
## trip short.
func _burrow_go(spot: Vector3, fill: float, sink: float, punish: float) -> void:
	_burrow_gen += 1
	var gen := _burrow_gen
	_burrow_punish = punish
	var travel := maxf(fill - sink, 0.1)
	EnemyProfiles.drop_token(self, "melee")
	_blow_gen += 1
	_string.clear()
	_state = State.SPECIAL
	_timer = sink
	_stop()
	Sfx.play("burrow_rumble", global_position, -8.0, 1.3)
	var n: Node3D = body_mesh
	if model:
		n = model
	if n and is_inside_tree():
		_settle_model()
		_model_rest = n.position
		_sink_tw = create_tween()
		_sink_tw.tween_property(n, "position:y", n.position.y - body_top, sink).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_queued = func():
		if gen != _burrow_gen or is_dead():
			return
		_set_buried(true)
		var off := spot - global_position
		off.y = 0.0
		var flat := off.length()
		if flat < 0.3:
			_burrow_up(gen)
			return
		_begin_travel(off, flat, flat / travel, "", 0.0, Callable(), State.SPECIAL, 0.0, "", func(): _burrow_up(gen))
	get_tree().create_timer(fill + 1.5, false).timeout.connect(func():
		if gen == _burrow_gen and buried and is_instance_valid(self) and not is_dead():
			_burrow_up(gen))


## Comes up (its circle has filled): a punish window, never an instant blow.
func _burrow_up(gen: int) -> void:
	if gen != _burrow_gen or is_dead() or not is_inside_tree():
		return
	_burrow_gen += 1   # this trip is over (the watchdog ignores it)
	_travel = {}
	_stop()
	burrow_surfaces += 1
	Sfx.play("mud_surface", global_position + Vector3(0, 0.3, 0), 0.0)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Vector3.UP, SpawnStyle.EARTH.lightened(0.15), 8)
	emerge("burrow", _burrow_punish * _recover_mult())


## The circle landed: whoever stands in it is bumped aside for a small blow, if the member behind
## it holds a melee attack slot (surfacing blows take tokens like any other).
func _burrow_bump(m: Enemy, at: Vector3, radius: float) -> void:
	if not is_instance_valid(m) or m.is_dead() or m.target == null or not EnemyProfiles.take_token(m.target, m, "melee"):
		return
	for pc in m._players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, at, radius, p.telegraph_margin())):
		var d: Vector3 = pc.global_position - at
		d.y = 0.0
		d = d.normalized() if d.length() > 0.05 else Vector3.RIGHT
		if pc.has_method("shove"):
			pc.shove(d * SpawnStyle.BUMP_SPEED)
		pc.receive({"damage": maxi(1, roundi(pc.max_hp * SpawnStyle.BUMP_SHARE)), "crit": false, "blocked": false, "hazard": true})
	EnemyProfiles.drop_token(m, "melee")


# --- The Rootstalker (step 128) -------------------------------------------------------------

## Like a burrower's: under the ground it runs as a root ridge and circles at `ring` until its grab
## is ready, then closes in; up top it stays put, rakes whoever is in reach and sinks again after
## its string or surface_time s.
func _pattern_stalk(to: Vector3, dist: float, delta: float) -> void:
	if buried:
		_ripple_step(delta)
		face(to, delta, _turn())
		var mult := float(profile.under_speed) / maxf(move_speed, 0.1)
		if _special_cd > 0.0 or not grab_free(target, _now()) or dist < float(profile.special_range[0]) + 1.0:
			_circle(to, dist, float(profile.ring), mult)
		else:
			_move_dir(to.normalized(), mult)
		return
	_stop()
	face(to, delta, _turn())
	_surface_t += delta
	if _sink_after or _surface_t > float(profile.surface_time):
		_sink()
		return
	if dist < _reach() and _facing_angle(to) < 45.0 and _token("melee"):
		_surface_t = 0.0
		_begin_windup()


## Whether a Rootstalker may grab `who` now: not while it is Bound, nor for grab_grace s after a
## snare let it go, so two of them can't keep it Bound by turns.
static func grab_free(who: Node, now: float) -> bool:
	if who == null or not is_instance_valid(who):
		return false
	if who is Combatant and (who as Combatant).statuses.has(Enums.Status.BIND):
		return false
	return now >= float(_grab_free_at.get(who.get_instance_id(), -1.0))


## The grab: a root snare springs where you stand (its red ring closes for FloorHazard.ROOTS_WARN,
## then it snaps and Binds whoever is still in it) while the ridge runs in beside it; it tears up
## out of the ground as the snare snaps and stands there grab_punish s, open.
func _root_grab(tell: float) -> void:
	var spot := target.global_position
	spot.y = global_position.y
	var warn := FloorHazard.ROOTS_WARN
	var snaps := GroupTactics.part(self, warn, warn, spot, true)
	if _fit([snaps], 0.0) < 0.0:   # the snare's own ring can't be held longer
		_refuse("special")
		return
	tell = maxf(tell, warn)
	_grab_free_at[target.get_instance_id()] = _now() + warn + FloorHazard.ROOTS_BIND + float(profile.grab_grace)
	root_grabs += 1
	var snare := FloorHazard.root_snare(spot, mode)
	var cable: bool = String(profile.get("snare_style", "")) in ["cable", "moon"]
	snare.hurt.connect(func(p, _a):
		root_binds += 1
		if cable and is_instance_valid(self) and not is_dead():
			_cable_start(p))
	get_parent().add_child(snare)
	snare.global_position = Vector3(spot.x, snare.global_position.y, spot.z)
	Sfx.play(_snd("burrow_rumble"), global_position, -3.0, 1.0)
	# It comes up beside the snare on its own side, so the snare's ring stays the only red under you.
	var from := global_position - spot
	from.y = 0.0
	var side := from.normalized() if from.length() > 0.1 else -forward()
	var beside := spot + side * float(profile.grab_beside) * scale.x
	var wall := _wall_ahead(spot, side, float(profile.grab_beside) * scale.x + 0.4)
	if not wall.is_empty():
		beside = spot + side * maxf(Vector2(wall.position.x - spot.x, wall.position.z - spot.z).length() - 0.6, 0.9)
	_queued = func(): _grab_up()
	var to := beside - global_position
	to.y = 0.0
	var run := tell * 0.7
	if to.length() > 0.2:
		_begin_travel(to.normalized(), to.length(), to.length() / run, "", 0.0, Callable(), State.SPECIAL, tell - run)
	else:
		_timer = tell


## The cable drag (Cablestalker): once the snare has Bound you, the cable hauls you drag_dist m toward the
## nearer of a laser's line (within 10 m) or its pack (the nearest other enemy), at drag_speed m/s. It stops
## short: at the warn line of any live or about-to-be-live beam (drag_stop_pad m from it), and when it
## arrives. Never ends inside a live laser. The last shove is the only thing that moves you.
func _cable_start(p: Node3D) -> void:
	if p == null or not is_instance_valid(p) or not p.has_method("shove"):
		return
	var here := Vector2(p.global_position.x, p.global_position.z)
	var goal := Vector2.INF
	var best := 10.0
	if profile.has("edge_scan"):   # the Voidstalker: toward the nearest edge, stopping edge_pad m short of it
		var e := _edge_goal(p, here)
		if not e.is_empty():
			var secs_e: float = float(e.run) / maxf(float(profile.drag_speed), 0.1)
			_cable = {"who": p, "dir": Vector3(e.dir.x, 0.0, e.dir.y), "left": secs_e, "speed": float(profile.drag_speed),
				"goal": here + e.dir * float(e.run), "edge": true}
			cable_drags += 1
			Sfx.play("cable_snap", global_position, -3.0)
			return
	for h in get_tree().get_nodes_in_group("hazards"):
		if h is LaserHazard:
			var q: Vector2 = (h as LaserHazard).nearest_beam_point(here)
			if q != Vector2.INF and here.distance_to(q) < best:
				best = here.distance_to(q)
				goal = q
	if goal == Vector2.INF:
		var near := INF
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != self and is_instance_valid(e) and e is Node3D and not e.is_dead():
				var d := here.distance_to(Vector2(e.global_position.x, e.global_position.z))
				if d < near:
					near = d
					goal = Vector2(e.global_position.x, e.global_position.z)
		if goal == Vector2.INF:
			goal = Vector2(global_position.x, global_position.z)
	var dir2 := goal - here
	if dir2.length() < 0.8:
		return
	dir2 = dir2.normalized()
	var secs := float(profile.drag_dist) / maxf(float(profile.drag_speed), 0.1)
	_cable = {"who": p, "dir": Vector3(dir2.x, 0.0, dir2.y), "left": secs, "speed": float(profile.drag_speed), "goal": goal}
	cable_drags += 1
	Sfx.play("cable_snap", global_position, -3.0)


func _cable_step(delta: float) -> void:
	var p: Node3D = _cable.who
	if not is_instance_valid(p) or (p is Combatant and (p as Combatant).is_dead()):
		_cable = {}
		return
	_cable.left -= delta
	var here := Vector2(p.global_position.x, p.global_position.z)
	var ahead: Vector2 = here + Vector2(_cable.dir.x, _cable.dir.z) * float(_cable.speed) * 0.2
	var pad := float(profile.get("drag_stop_pad", 0.8))
	var stop: bool = _cable.left <= 0.0 or here.distance_to(_cable.goal) < 1.0
	for h in get_tree().get_nodes_in_group("hazards"):
		if h is LaserHazard and (h as LaserHazard).danger_near(ahead, pad + 0.5):
			stop = true
			break
	if not stop and profile.has("edge_scan") and not _floor_at(ahead.x + _cable.dir.x * pad, ahead.y + _cable.dir.z * pad, p.global_position.y):
		stop = true   # the Edge rule: never a step toward a drop
		edge_stops += 1
	if stop:
		_cable = {}
		return
	p.shove(_cable.dir * float(_cable.speed))


## Tears up out of the ground beside its snare: a spray of earth and splinters, then grab_punish s open.
func _grab_up() -> void:
	if not is_inside_tree() or is_dead():
		return
	Sfx.play(_snd("stalk_burst"), global_position)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Vector3.UP,
		Color(0.45, 0.9, 1.0) if String(profile.get("under_style", "")) == "conduit" else Color(0.75, 0.75, 1.0) if String(profile.get("under_style", "")) == "moonlight" else SpawnStyle.EARTH.darkened(0.2), 9)
	emerge("burrow", float(profile.grab_punish) * _recover_mult())


# --- Robots 1: the Sentry and the Bulwark (step 221, plan row R3-05) ------------------------

## The Sentry bolted to its post: it never moves and turns slowly; its specials do the shooting.
func _pattern_post(to: Vector3, _dist: float, delta: float) -> void:
	_stop()
	face(to, delta, _turn())


## Idle, a Sentry's sight cone sweeps `sweep` degrees either side of its resting facing, so there is a
## moment to cross it and a pattern to read. A hit or a notice stops the sweep.
func _post_sweep(delta: float) -> void:
	if _post_fwd == Vector3.INF:
		_post_fwd = forward()
		_post_fwd.y = 0.0
		_post_fwd = _post_fwd.normalized()
	var swing := sin(Sim.ms() * 0.001 * float(profile.get("sweep_speed", 0.4)) * TAU + _sway)
	face(_post_fwd.rotated(Vector3.UP, deg_to_rad(float(profile.sweep)) * swing), delta, 3.0)


## A Sentry that sees a player first raises the alarm (R3-09 listens: pips, lockdown).
func _raise_alarm() -> void:
	alarms_raised += 1
	Sfx.play("sentry_ping", global_position + Vector3(0, 1.5, 0), -2.0)
	alarm_seen.emit(self)
	if is_inside_tree():
		get_tree().call_group("alarm_listeners", "sentry_spotted", self)


## What a boss's summon takes over of its damage (a Distorted run's empowering). Not the mode's or Overload's share: the summon's own `setup` has
## that already, and until step 390 it counted twice (a Spout Pup hit x2.6 on Hard and x7.8 on Nightmare instead of x1.6 and x2.8).
func summon_dmg() -> float:
	return dmg_mult / (Difficulty.mode_dmg_mult(mode) * Difficulty.overload_dmg_mult(overload))


## Step 388: a boss asks this as it picks its next move. 0 = not now (always on Normal): do one of its own. Else its extra
## attack has begun and takes that many seconds, which the boss waits out before its next move.
func hard_move_time() -> float:
	if mode == Enums.Mode.NORMAL:
		return 0.0
	if hard == null:
		hard = HardMove.new(self)
		add_child(hard)
	return hard.pick()


func hard_move_due() -> bool:
	return hard != null and hard.due()


## Whether its front is open (a Bulwark's pound or a charge into a wall): shield and plates are down.
func is_open() -> bool:
	return _open_t > 0.0


## Plates and shield only cover the front: a blow from outside `plate_arc` finds the soft back.
func plates_cover(from: Vector3) -> bool:
	if not profile.has("plate_arc") or from == Vector3.INF:
		return true
	var to := from - global_position
	to.y = 0.0
	return to.length() < 0.05 or _facing_angle(to) <= float(profile.plate_arc) * 0.5


## The Sentry's lock. A thin red sight line tracks you for the tell (it turns at `track_turn` a second,
## so moving round it breaks the line), then it stops: the Sentry holds still, a red lane fills for
## `lock_time` (never shortened) with a rising tone, and a heavy shot goes down the lane (blockable;
## walls stop it). A parry or stun cuts it short. The long recovery is the punish.
func _lock(tell: float) -> void:
	var fires := tell + float(profile.lock_time)
	tell = _book(tell, [[fires, fires]], [[tell, fires, Vector3.INF, 1]])
	if tell < 0.0:
		return
	var line := SentryLine.make(self, float(profile.lock_range), float(profile.track_turn))
	_track_line = line
	var lock_t := float(profile.lock_time)
	animate("sn_aim", tell)
	Sfx.play("sentry_ping", global_position + Vector3(0, 1.5, 0), -4.0, 1.3)
	_timer = tell
	var line_ref: WeakRef = weakref(line)   # the sight line frees with a stun or death: never capture it itself
	_queued = func():
		var ln = line_ref.get_ref()
		if ln == null or is_dead() or _state == State.DAZED:
			return
		var dir: Vector3 = ln.freeze()
		var from := global_position
		var length: float = ln.length
		var width := float(profile.lock_width)
		_timer = lock_t
		_state = State.SPECIAL
		animate("sn_lock", lock_t / EnemyMoves.CONTACT["sn_lock"])
		Sfx.play(_snd("sentry_lock"), from + Vector3(0, 1.4, 0))
		var t := AttackTelegraph.line(get_parent(), from, dir, length, width, lock_t)
		t.landed.connect(func(_s: Vector3, _l: float):
			if not is_inside_tree() or is_dead() or _state == State.DAZED:
				return
			locks_fired += 1
			var sight = line_ref.get_ref()
			if sight != null:
				sight.flash()
			_track_line = null
			get_tree().call_group("camera_rig", "add_trauma", 0.25)
			Sfx.play(_snd("sentry_shot"), from + Vector3(0, 1.4, 0))
			for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, from, dir, length, width, p.telegraph_margin())):
				_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.lock_mult), 0.0, 1.0,
					pc.stats.defense, pc.stats.get_res(_special_elem(Enums.Element.THUNDER))), true)
				if _state == State.DAZED:
					return
			_affinity_field(from + dir * length * 0.5))
		_queued = func():
			_state = State.RECOVER
			_timer = float(profile.lock_recover) * _recover_mult()
			animate("sn_recoil", _timer)


## The Bulwark's ground-pound: it rears up (the held tell, a red ring round it filling), slams the
## floor (blockable, a parry stuns it) and is left open for `pound_open` s: shield and plates down.
func _pound(tell: float) -> void:
	tell = _book_tell(tell, global_position)
	if tell < 0.0:
		return
	var center := global_position
	var r := float(profile.pound_radius) * scale.x
	_claw_up = true
	animate("bw_pound", tell / EnemyMoves.CONTACT["bw_pound"])
	_timer = tell
	var t := AttackTelegraph.circle(get_parent(), center, r, tell)
	t.landed.connect(func(c: Vector3, radius: float):
		if not is_inside_tree() or is_dead() or _state == State.DAZED:
			return
		pounds += 1
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		Sfx.play(_snd("bulwark_clank"), c, 0.0, 0.6)
		ImpactFx.burst(get_parent(), c + Vector3(0, 0.15, 0), Vector3.UP, Color(0.75, 0.8, 0.75), 12)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, radius, p.telegraph_margin())):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.pound_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(element)), true)
			if _state == State.DAZED:
				return
		_affinity_field(c))
	_queued = func():
		_claw_up = false
		_open_t = float(profile.pound_open) * _recover_mult()
		_state = State.RECOVER
		_timer = _open_t
		animate("bw_pounded", _open_t)


## The Bulwark's charge: a red lane (charge_length x charge_width, shortened by a wall) fills while it
## braces (the held tell); it runs down it (blockable). A wall at the end of the lane and it ends stuck
## against it for `stuck_time` s, the opening (shield and plates down); open ground only stumbles it.
func _charge(tell: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.01 else forward()
	var start := global_position
	var length := float(profile.charge_length) * scale.x
	var wall := _wall_ahead(start, dir, length + 1.0)
	var hits_wall := false
	if not wall.is_empty():
		var w: Vector3 = wall.position
		var d := Vector2(w.x - start.x, w.z - start.z).length()
		if d <= length + 1.0:
			length = maxf(d - 1.1, 1.5)
			hits_wall = true
	var width := float(profile.charge_width) * scale.x
	var reach := _run_reach(start, dir, length, length / float(profile.charge_time), width * 0.5)
	tell = _book(tell, [[tell + reach, tell + reach]], [[0.0, tell, Vector3.INF, 1]])
	if tell < 0.0:
		return
	face(dir, 1.0, 1000.0)
	animate("bw_brace", tell)
	Sfx.play(_snd("bulwark_clank"), start, -4.0, 1.4)
	_timer = tell
	AttackTelegraph.line(get_parent(), start, dir, length, width, tell)
	_queued = func():
		charges += 1
		var on_hit := func(pc: Node):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.charge_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(element)), true)
			if pc.has_method("shove"):
				pc.shove(dir * 6.0)
		Sfx.play("whoosh_heavy", global_position, 0.0, 0.6)
		var speed := length / float(profile.charge_time)
		_begin_travel(dir, length, speed * _beat_pace(_run_reach(start, dir, length, speed, width * 0.5)), "bw_charge", width * 0.5, on_hit,
			State.SPECIAL, 0.0, "", func(): _charge_end(hits_wall))


func _charge_end(stuck: bool) -> void:
	if not is_inside_tree() or is_dead():
		return
	_stop()
	_state = State.RECOVER
	if stuck:
		charges_stuck += 1
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		Sfx.play(_snd("bulwark_clank"), global_position, 2.0, 0.5)
		ImpactFx.burst(get_parent(), global_position + forward() * 1.0 + Vector3(0, 0.8, 0), Vector3.UP, Color(0.8, 0.8, 0.75), 12)
		_open_t = float(profile.stuck_time) * _recover_mult()
		_timer = _open_t
		animate("bw_stuck", _open_t)
		popup_text("Stuck!", Color(1.0, 0.95, 0.6))
	else:
		_open_t = float(profile.miss_open) * _recover_mult()
		_timer = _open_t
		animate("bw_stumble", _open_t)


# --- Step 225: the Overseer (region 3's commander drone) ------------------------------------------

## Its special turns: Lockdown when no ring stands, else Focus (and Focus when you are out of the ring's
## range). Reboot is not a turn: it is the wreck's own countdown while this drone lives (RobotWreck).
func _overseer_special() -> void:
	_overseer_turn += 1
	var ring_up: bool = _lock_ring != null and _lock_ring.get_ref() != null and not (_lock_ring.get_ref() as LockdownRing).over
	var dist := global_position.distance_to(target.global_position)
	if not ring_up and _overseer_turn % 2 == 1 and dist <= float(profile.lock_range):
		_lockdown(float(profile.lock_tell) * _tell_mult())
	else:
		_focus(float(profile.focus_tell) * _tell_mult())


## Where Lockdown goes: round its squad's middle (or itself when it has none), no further than lock_range.
func lockdown_spot() -> Vector3:
	var mid := squad.middle() if squad else Vector3.INF
	var at := mid if mid != Vector3.INF else global_position
	var reach := float(profile.lock_range)
	if at.distance_to(global_position) > reach:
		at = global_position + (at - global_position).normalized() * reach
	at.y = global_position.y
	return at


## Lockdown: it holds its cast pose while a red ring on the floor shows where the posts will rise; then
## `lock_count` posts rise there and beams join them for `lock_time` s (LockdownRing).
func _lockdown(tell: float) -> void:
	var at := lockdown_spot()
	tell = _book(tell, [], [[0.0, tell, at, 1]])
	if tell < 0.0:
		return
	_state = State.SPECIAL
	_timer = tell
	animate("wc_throw", tell)
	popup_text("Lockdown", Color(1.0, 0.45, 0.3))
	Sfx.play(_snd("war_drum"), global_position + Vector3(0, 1.0, 0), 0.0, 1.2)
	AttackTelegraph.circle(get_parent(), at, float(profile.lock_radius) * scale.x + 0.5, tell).set_meta(&"no_parry", true)
	_queued = func():
		if is_dead() or not is_inside_tree():
			return
		var ring := LockdownRing.raise(get_parent(), self, at, float(profile.lock_radius) * scale.x,
			int(profile.lock_count), float(profile.lock_time), rng.randf() * TAU)
		_lock_ring = weakref(ring)
		Enemy.lockdowns += 1
		_state = State.RECOVER
		_timer = 0.6 * _recover_mult()


## Focus: a thin red line runs from it to you for the tell, then you are marked: Exposed for focus_time
## s (plates ignored, more damage) and its shooters fire a volley at you.
func _focus(tell: float) -> void:
	tell = _book(tell, [], [[0.0, tell, Vector3.INF, 1]])
	if tell < 0.0:
		return
	_state = State.SPECIAL
	_timer = tell
	animate("wc_throw", tell)
	popup_text("Focus", Color(1.0, 0.45, 0.3))
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > 0.1:
		AttackTelegraph.line(get_parent(), global_position, to.normalized(), to.length(), 0.35, tell)
	_queued = func():
		if is_dead() or not is_inside_tree() or not is_instance_valid(target):
			return
		target.apply_status(Enums.Status.EXPOSED, 0.0, false, float(profile.focus_time))
		target.popup_text("Marked", Color(1.0, 0.45, 0.3))
		Sfx.play("overseer_focus", target.global_position + Vector3(0, 1.0, 0), -2.0)
		Enemy.focus_calls += 1
		if squad and not squad.broken:
			if squad.order == "":
				squad.start_order("volley", target)
			else:
				squad.fire_volley()
		_state = State.RECOVER
		_timer = 0.5 * _recover_mult()


# --- Step 304 (PLAN-region4 R4-07): Ascended batch 2 ---------------------------------------------

## The Aurorawing's second special: it rears and draws light (the held tell) while curtain_count red lines
## fill along your lane: one each side of where you stand, curtain_lane m out (Hard and up add an outer one on
## a random side), each curtain_length m long. When a line has filled, a wall of light stands there for
## curtain_time s (AuroraCurtain): it Chills and costs a share of HP on touch, and cuts the arena into lanes.
## The lane you stand in is the safe one; the walls only close in if you run into them.
func _aurora(tell: float) -> void:
	tell = _book(tell, [], [[0.0, tell, Vector3.INF, 1]], true)
	if tell < 0.0:
		return
	var c := target.global_position
	var along := c - global_position
	along.y = 0.0
	along = along.normalized() if along.length() > 0.01 else forward()
	var side := along.rotated(Vector3.UP, PI * 0.5)
	var length := float(profile.curtain_length) * scale.x
	var gap := float(profile.curtain_lane)
	var offs: Array = [gap, -gap]
	if mode >= Enums.Mode.HARD:
		offs.append(gap * 2.1 * (1.0 if rng.randf() < 0.5 else -1.0))
	animate("au_draw", tell)
	_timer = tell
	_stop()
	Sfx.play("aurora_chime", global_position + Vector3(0, 1.0, 0), -6.0, 0.7)
	popup_text("Aurora!", Color(0.75, 1.0, 0.95))
	var elem := _special_elem(Enums.Element.WATER)
	for off in offs:
		var from: Vector3 = c + side * float(off) - along * (length * 0.5)
		var t := AttackTelegraph.line(get_parent(), from, along, length, float(profile.curtain_width), tell)
		var parent := get_parent()
		t.landed.connect(func(_center: Vector3, _r: float):
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			curtains_drawn += 1
			AuroraCurtain.place(parent, from, along, length, float(profile.curtain_width), float(profile.curtain_time),
				float(profile.curtain_share), float(profile.curtain_gap), float(profile.chill_time), elem, mode))
	_queued = func():
		_state = State.RECOVER
		_timer = 0.7 * _recover_mult()


## The Zenith Marshal's banner takes the next Royal aspect (Sun, Moon, Star, then round again).
const ASPECTS := ["sun", "moon", "star"]
const ASPECT_COLORS := {"sun": Color(1.0, 0.8, 0.3), "moon": Color(0.7, 0.62, 0.95), "star": Color(0.95, 0.97, 1.0)}

func _give_aspect(b: WarBanner) -> void:
	var a: String = ASPECTS[_aspect_turn % ASPECTS.size()]
	_aspect_turn += 1
	b.set_meta(&"aspect", a)
	b.set_meta(&"aspect_radius", float(profile.get("banner_radius", 6.0)))
	b.tint_cloth(ASPECT_COLORS[a])
	popup_text("%s aspect!" % a.capitalize(), ASPECT_COLORS[a])
	Sfx.play(_snd("flask_smash"), b.global_position + Vector3(0, 1.4, 0), -2.0, 1.1)


## The aspect this enemy strikes with: its squad's banner, standing, with it inside the banner's reach.
func aspect() -> String:
	if squad == null:
		return ""
	var b: Variant = squad.banner.get_ref()
	if b == null or not is_instance_valid(b) or (b as WarBanner).is_broken or not (b as WarBanner).has_meta(&"aspect"):
		return ""
	var wb := b as WarBanner
	if wb.global_position.distance_to(global_position) > float(wb.get_meta(&"aspect_radius")):
		return ""
	return String(wb.get_meta(&"aspect"))


## A landed blow by an aspected squad member: Sun burns, Moon pulls the victim toward the striker (stopping
## short of it, never a push off an edge), Star shocks, and two Star strikers within link_time s chain a second stack.
func _aspect_hit(victim: Combatant, dealt: float) -> void:
	if not victim is PlayerController or not is_inside_tree():
		return
	var a := aspect()
	if a == "":
		return
	aspect_hits += 1
	match a:
		"sun":
			victim.apply_status(Enums.Status.BURN, dealt * float(profile.get("aspect_burn", 0.35)))
		"moon":
			var to := global_position - victim.global_position
			to.y = 0.0
			var pull := minf(float(profile.get("aspect_pull", 2.4)), maxf(to.length() - 1.4, 0.0))
			if pull > 0.1 and victim.has_method("shove"):
				victim.shove(to.normalized() * pull * 3.0)
		"star":
			var now := _now()
			var stacks := 1
			if now - float(victim.get_meta(&"star_link_at", -10.0)) <= float(profile.get("link_time", 1.2)) \
					and int(victim.get_meta(&"star_link_by", 0)) != get_instance_id():
				stacks += int(profile.get("aspect_link", 1))
				aspect_links += 1
			victim.set_meta(&"star_link_at", now)
			victim.set_meta(&"star_link_by", get_instance_id())
			Enemy.shock_player(victim, stacks)


## Starmote (step 304): when one dies, the other Starmotes within flare_range m flare (see `start_flare`).
func _starmote_chain() -> void:
	var rng_m := float(profile.get("flare_range", 0.0))
	if rng_m <= 0.0 or not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e == self or e.kind != kind or e.is_dead() or e._flaring:
			continue
		if e.global_position.distance_to(global_position) <= rng_m:
			e.start_flare()


## A flare: a red ring round the mote fills over flare_tell s (the warning, never shortened), then a small
## blast on whoever is in it (flare_share of max HP, cut by resistance, unblockable). A mote that has died
## by then does not blast. It can only flare once at a time, so a chain doesn't stack on one mote.
func start_flare() -> void:
	if _flaring or is_dead() or not is_inside_tree():
		return
	_flaring = true
	flares += 1
	var tell := float(profile.flare_tell)
	var r := float(profile.flare_radius) * scale.x
	popup_text("Flare!", Color(1.0, 0.85, 0.5))
	animate("tm_flare", tell)
	Sfx.play("star_flare", global_position + Vector3(0, 0.5, 0), -4.0, size_pitch())
	if _books():
		GroupTactics.mark(target, GroupTactics.part(self, tell, tell, global_position))   # nobody chose the moment: the others mind it
	var t := AttackTelegraph.circle(get_parent(), global_position, r, tell)
	t.set_meta(&"no_parry", true)
	t.landed.connect(func(center: Vector3, radius: float):
		_flaring = false
		if is_dead() or not is_inside_tree():
			return
		flare_blasts += 1
		Sfx.play("star_flare", center + Vector3(0, 0.5, 0), 0.0, 1.4 * size_pitch())
		ImpactFx.burst(get_parent(), center + Vector3(0, 0.4, 0), Vector3.UP, Color(1.0, 0.93, 0.7), 8)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
			if _now() < float(pc.get_meta(&"flare_until", -1.0)):
				continue
			pc.set_meta(&"flare_until", _now() + 0.4)
			var dmg := FloorHazard.damage_for(pc, float(profile.flare_share) * FloorHazard.share_mult(mode, overload), _special_elem(Enums.Element.NEUTRAL))
			pc.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true}))


# --- Ascended batch 3 (step 312, PLAN-region4 R4-08) ---------------------------------------

## How far a drag of `drag` m may run when an edge lies `edge` m ahead (-1: none): it stops `pad` m short of
## the edge, never past it (the Edge rule). Pure, so a test can pin it.
static func drag_run(edge: float, drag: float, pad: float) -> float:
	if edge < 0.0:
		return drag
	return clampf(edge - pad, 0.0, drag)


## Whether there is floor under (x, z): a ray down from just above `y` meets a StaticBody within 3.5 m.
func _floor_at(x: float, z: float, y: float) -> bool:
	if floor_probe.is_valid():   # tests and tools: a stand-in floor
		return floor_probe.call(x, z, y)
	var world := get_world_3d()
	if world == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 1.0, z), Vector3(x, y - 3.5, z))
	q.collide_with_areas = false
	var skip: Array[RID] = []
	for i in 5:
		q.exclude = skip
		var hit := world.direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return false
		if hit.collider is StaticBody3D:
			return true
		skip.append(hit.rid)
	return false


## The nearest edge (a spot with no floor) within edge_scan m of `p` over 16 directions: {dir: Vector2, run: m the
## drag may cover} or {} when none is near. The drag covers at most drag_dist m and stops edge_pad m short.
func _edge_goal(p: Node3D, here: Vector2) -> Dictionary:
	var scan := float(profile.edge_scan)
	var best := INF
	var best_dir := Vector2.ZERO
	for i in 16:
		var d := Vector2.RIGHT.rotated(TAU * i / 16.0)
		var dist := -1.0
		var step := 0.5
		var t := step
		while t <= scan:
			if not _floor_at(here.x + d.x * t, here.y + d.y * t, p.global_position.y):
				dist = t
				break
			t += step
		if dist >= 0.0 and dist < best:
			best = dist
			best_dir = d
	if best == INF:
		return {}
	var run := drag_run(best, float(profile.drag_dist), float(profile.get("edge_pad", 1.6)))
	if run < 0.4:
		return {"dir": best_dir, "run": 0.0}
	return {"dir": best_dir, "run": run}


## Comet Toad: the comet drop. It crouches (the held tell), springs out of sight, a faint ring follows you for
## comet_follow s, then locks and a red circle fills for comet_lock s (never shortened) and it lands there.
func _comet_start(tell: float) -> void:
	var locks := tell + float(profile.comet_up) + float(profile.comet_follow)
	var lands := locks + float(profile.comet_lock)
	tell = _book(tell, [[lands, lands + 0.03]], [[locks, lands, Vector3.INF, 1]])
	if tell < 0.0:
		return
	comet_drops += 1
	_blow_gen += 1
	_string.clear()
	_stop()
	_state = State.SPECIAL
	_timer = tell
	animate("gt_crouch", tell)
	Sfx.play(_snd("toad_croak"), global_position + Vector3(0, 0.8, 0), -2.0, size_pitch())
	_queued = func(): _comet_up()


func _comet_up() -> void:
	if is_dead() or not is_inside_tree() or not is_instance_valid(target):
		return
	_in_air = true
	_comet_hidden(true)
	var r := float(profile.comet_radius) * scale.x
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	ring.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.45, 0.15, 0.18)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(ring)
	var y := target.global_position.y
	ring.global_position = Vector3(global_position.x, y + 0.05, global_position.z)
	_comet = {"phase": 0, "t": 0.0, "pos": Vector3(global_position.x, y, global_position.z),
		"home": global_position, "ring": ring, "y": y}
	_state = State.SPECIAL
	_timer = float(profile.comet_up) + float(profile.comet_follow) + float(profile.comet_lock) + 2.0   # a watchdog
	Sfx.play(_snd("toad_croak"), global_position + Vector3(0, 1.0, 0), -1.0, 1.4)


func _comet_step(delta: float) -> void:
	if is_dead() or not is_instance_valid(target):
		_comet_end()
		return
	_comet.t += delta
	var ring: MeshInstance3D = _comet.ring
	if _comet.phase == 0:
		if _comet.t >= float(profile.comet_up):
			var want: Vector3 = target.global_position
			var pos: Vector3 = _comet.pos
			var to := Vector3(want.x - pos.x, 0.0, want.z - pos.z)
			var step := minf(to.length(), float(profile.comet_speed) * delta)
			if to.length() > 0.01:
				pos += to.normalized() * step
			var off := Vector3(pos.x - _comet.home.x, 0.0, pos.z - _comet.home.z)
			if off.length() > float(profile.comet_range):
				pos = Vector3(_comet.home.x, pos.y, _comet.home.z) + off.normalized() * float(profile.comet_range)
			pos.y = want.y
			_comet.pos = pos
			_comet.y = want.y
		if _comet.t >= float(profile.comet_up) + float(profile.comet_follow):
			_comet.phase = 1
			var spot: Vector3 = _comet.pos
			ring.visible = false
			Sfx.play(_snd("toad_croak"), spot + Vector3(0, 0.5, 0), -3.0, 1.7)
			var tele := AttackTelegraph.circle(get_parent(), spot, float(profile.comet_radius) * scale.x, float(profile.comet_lock))
			tele.landed.connect(func(c: Vector3, radius: float): _comet_land(c, radius))
	ring.global_position = Vector3(_comet.pos.x, _comet.pos.y + 0.05, _comet.pos.z)


func _comet_hidden(on: bool) -> void:
	if on:
		_layer = collision_layer
		collision_layer = 0
		_hidden.clear()
		for c in get_children():
			if c is Node3D and not c is CollisionShape3D and (c as Node3D).visible:
				(c as Node3D).visible = false
				_hidden.append(c)
		EnemyProfiles.drop_token(self, "melee")
	else:
		collision_layer = _layer
		for c in _hidden:
			if is_instance_valid(c):
				c.visible = true
		_hidden.clear()


## It never came down (stunned, or the target went): back in sight where it was.
func _comet_end() -> void:
	if not _comet.is_empty():
		var ring = _comet.get("ring")
		if is_instance_valid(ring):
			ring.queue_free()
		_comet = {}
	if _in_air:
		_in_air = false
		_comet_hidden(false)


func _comet_land(center: Vector3, radius: float) -> void:
	if _comet.is_empty() or is_dead() or not is_inside_tree():
		return
	comet_landings += 1
	var y: float = _comet.y
	_comet_end()
	global_position = Vector3(center.x, y, center.z)
	velocity = Vector3.ZERO
	snap_visual()
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	Sfx.play(_snd("toad_flop"), center + Vector3(0, 0.3, 0))
	ImpactFx.burst(get_parent(), center + Vector3(0, 0.2, 0), Vector3.UP, Color(1.0, 0.6, 0.25), 14)
	for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * float(profile.comet_mult),
			pc.stats.spirit, pc.stats.get_res(_special_elem(Enums.Element.FIRE))), false)
	_make_crater(center)
	_state = State.RECOVER
	_timer = float(profile.comet_open) * _recover_mult()
	animate("gt_flop", _timer)


## The crater: a Starhook anchor above the landing for crater_time s (the first place to hang from in a fight),
## and a scorched disc that dims with it.
func _make_crater(at: Vector3) -> void:
	var p := get_parent()
	if p == null:
		return
	var life := float(profile.crater_time)
	var anchor := StarAnchor.new()
	p.add_child(anchor)
	anchor.global_position = at + Vector3(0, Tuning.HOOK_HANG_DROP + 1.4, 0)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.1
	dm.bottom_radius = 1.1
	dm.height = 0.03
	disc.mesh = dm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.16)
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(disc)
	disc.global_position = at + Vector3(0, 0.03, 0)
	for n in [anchor, disc]:
		get_tree().create_timer(life, false).timeout.connect(n.queue_free)   # drops itself if n is gone already


## Prism Sentry: the Sentry's lock as a beam of light. The sight line tracks you for the tell; then the red
## lane fills for lock_time along the beam's whole path (it bounces off SunMirrors, SunLens.trace, up to
## Tuning.LENS_BOUNCES times). As it fires the path is traced again: you are hit on the lane that was drawn;
## if a mirror (turned meanwhile) now sends the beam through the Sentry itself it backfires on it. A Sunlens
## Blind while the lane fills fizzles the shot.
func _prism(tell: float) -> void:
	var fires := tell + float(profile.lock_time)
	tell = _book(tell, [[fires, fires]], [[tell, fires, Vector3.INF, 1]])
	if tell < 0.0:
		return
	var line := SentryLine.make(self, float(profile.lock_range), float(profile.track_turn))
	_track_line = line
	var lock_t := float(profile.lock_time)
	animate("sn_aim", tell)
	Sfx.play("sentry_ping", global_position + Vector3(0, 1.5, 0), -4.0, 1.3)
	_timer = tell
	var line_ref: WeakRef = weakref(line)
	_queued = func():
		var ln = line_ref.get_ref()
		if ln == null or is_dead() or _state == State.DAZED:
			return
		var dir: Vector3 = ln.freeze()
		var origin := global_position + Vector3(0, ln.muzzle_height(), 0)
		var path := _prism_path(origin, dir)
		var width := float(profile.lock_width)
		_timer = lock_t
		_state = State.SPECIAL
		animate("sn_lock", lock_t / EnemyMoves.CONTACT["sn_lock"])
		Sfx.play(_snd("sentry_lock"), origin)
		var segs := _prism_segments(path)
		var first := true
		for sg in segs:
			var t := AttackTelegraph.line(get_parent(), sg.a, sg.d, sg.len, width, lock_t)
			if first:
				first = false
				t.landed.connect(func(_s: Vector3, _l: float): _prism_fire(line_ref, origin, dir, segs, width))
		_queued = func():
			_state = State.RECOVER
			_timer = float(profile.lock_recover) * _recover_mult()
			animate("sn_recoil", _timer)


func _prism_path(origin: Vector3, dir: Vector3) -> PackedVector3Array:
	var mirrors := get_tree().get_nodes_in_group(SunLens.MIRRORS)
	var res := SunLens.trace(get_world_3d(), origin, dir, mirrors, [], [], float(profile.get("prism_range", 22.0)))
	return res.points


## The beam's legs on the ground: [{a: start, d: unit dir, len: m}].
func _prism_segments(path: PackedVector3Array) -> Array:
	var out: Array = []
	for i in path.size() - 1:
		var a := Vector3(path[i].x, global_position.y, path[i].z)
		var b := Vector3(path[i + 1].x, global_position.y, path[i + 1].z)
		var v := b - a
		if v.length() > 0.2:
			out.append({"a": a, "d": v.normalized(), "len": v.length()})
	return out


func _prism_fire(line_ref: WeakRef, origin: Vector3, dir: Vector3, segs: Array, width: float) -> void:
	if not is_inside_tree() or is_dead() or _state == State.DAZED:
		return
	var sight = line_ref.get_ref()
	if sight != null:
		sight.flash()
	_track_line = null
	if statuses.has(Enums.Status.BLIND):   # the Sunlens: the lens is dazzled and the shot fizzles
		popup_text("Blinded", Color(1.0, 0.95, 0.6))
		return
	prism_beams += 1
	get_tree().call_group("camera_rig", "add_trauma", 0.25)
	Sfx.play(_snd("sentry_shot"), origin)
	for sg in segs:
		for pc in _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, sg.a, sg.d, sg.len, width, p.telegraph_margin())):
			_deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(profile.lock_mult), 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(_special_elem(Enums.Element.NEUTRAL))), true)
			if _state == State.DAZED:
				return
	for sg in segs:
		ImpactFx.burst(get_parent(), sg.a + sg.d * sg.len + Vector3(0, 1.0, 0), Vector3.UP, Color(1.0, 0.95, 0.7), 5)
	# The beam as it is now: through the Sentry itself after a bounce, it backfires.
	var now := _prism_segments(_prism_path(origin, dir))
	for i in range(1, now.size()):
		var sg: Dictionary = now[i]
		var t := SunLens.hit_circle(sg.a, sg.d, global_position, maxf(hit_radius(), 0.4))
		if t >= 0.0 and t <= sg.len:
			prism_backfires += 1
			popup_text("Backfire!", Color(1.0, 0.95, 0.6))
			receive({"damage": maxi(1, roundi(max_hp * float(profile.prism_backfire))), "crit": false, "blocked": false, "hazard": true})
			if not is_dead():
				stun(float(profile.prism_stun), "Backfire!")
			return


# --- Commanders and squads (GDD 17 C) -----------------------------------------------------

## A staff string's next blow: it plays, lands on its contact frame (unless a parry cut the
## string), and the last one leaves the recovery to punish.
func _next_blow() -> void:
	var i: int = (profile.string as Array).size() - _string.size()
	var action: String = _string.pop_front()
	var length: float = float(profile.string_time[i]) * _recover_mult() if i > 0 else float(profile.string_time[i])
	_state = State.RECOVER
	_timer = length + (float(profile.recover) * _recover_mult() if _string.is_empty() else 0.0)
	animate(action, length)
	Sfx.play("whoosh", global_position + Vector3(0, 1.2, 0), -11.0, 0.7 * size_pitch())
	var gen := _blow_gen
	var hit := func():
		if gen != _blow_gen or is_dead() or not is_instance_valid(target) or _state == State.DAZED:
			return
		var to := target.global_position - global_position
		to.y = 0.0
		var reach := _reach() + float(_string_val("string_reach", i, 0.0))
		var arc := float(_string_val("string_arc", i, 80.0))
		if to.length() <= reach + target.hit_radius() and _facing_angle(to) < arc:
			_deal(target, DamageCalc.physical(0.0, stats.strength * dmg_mult * float(_string_val("string_mult", i, 1.0)),
				0.0, 1.0, target.stats.defense, target.stats.get_res(element)), true)
	var delay := CreatureModel.contact_time(action, length)
	if is_inside_tree() and delay > 0.0:
		get_tree().create_timer(delay, false).timeout.connect(hit)
	else:
		hit.call()
	if _string.is_empty() and profile.pattern in ["burrow", "stalk"]:
		_sink_after = true   # bitten: it goes back under once it has recovered
	# A skirmisher's string ends with its hop back out.
	if _string.is_empty() and profile.pattern == "skirmish" and profile.has("hop_back"):
		var hop := func():
			if gen != _blow_gen or is_dead() or _state != State.RECOVER or not is_instance_valid(target):
				return
			var away := global_position - target.global_position
			away.y = 0.0
			var back := away.normalized() if away.length() > 0.01 else -forward()
			_begin_travel(back, float(profile.hop_back), float(profile.hop_back) / 0.4, "gh_hop_back",
				0.0, Callable(), State.RECOVER, float(profile.recover) * _recover_mult())
		if is_inside_tree():
			get_tree().create_timer(length, false).timeout.connect(hop)


## A string's per-blow value (string_mult, string_reach, string_arc), or `default`.
func _string_val(key: String, i: int, default: float) -> float:
	var arr: Array = profile.get(key, [])
	return float(arr[i]) if i < arr.size() else default


## The commander's own turn, before its special and pattern: the rally horn when it's hurt, an
## order when one is due. True if it started one.
func _command(dist: float) -> bool:
	if squad == null:
		return false
	if not squad.horned and hp < max_hp * float(profile.horn_hp):
		_horn()
		return true
	if squad.wants_order() and dist < 18.0:
		_give_order()
		return true
	return false


## Keeps 5–8 m behind its squad's middle, seen from you; steps in to fight once you reach it
## (or when it's on its own).
func _pattern_command(to: Vector3, dist: float, delta: float) -> void:
	face(to, delta, _turn())
	var mid := squad.middle() if squad else Vector3.INF
	if mid == Vector3.INF or dist < float(profile.engage):
		if dist < _reach() and _facing_angle(to) < 45.0 and _token("melee"):
			_begin_windup()
		elif dist > _reach() * 0.8:
			_move_dir(to.normalized(), 1.0)
		else:
			_stop()
		return
	var go := Squad.rear_spot(mid, target.global_position, float(profile.behind)) - global_position
	go.y = 0.0
	if go.length() > 0.8:
		_move_dir(go.normalized(), 1.0)
	else:
		_stop()


## The order gesture: staff raised high (held tell), then the drum and the call; the order's icon
## goes up over every squad member.
func _give_order() -> void:
	var order := Squad.choose_order(squad.situation(target))
	var tell := float(profile.order_tell) * _tell_mult()
	_state = State.SPECIAL
	_timer = tell
	animate("wc_order", tell + 0.2)
	_queued = func():
		if squad == null or squad.broken:
			_state = State.MOVE
			return
		Sfx.play(_snd("war_drum"), global_position + Vector3(0, 1.0, 0), 0.0)
		popup_text(Squad.SAY[order], Color(1.0, 0.6, 0.4))
		squad.start_order(order, target)
		set_order_mark(order)
		_state = State.RECOVER
		_timer = 0.3


## Below horn_hp, once: a long, plain horn blast (the tell), then the squad and the commander
## heal 15%, the squad is Rallied, and the horn's reinforcement wave starts to emerge round the
## squad (profile horn_call; SpawnStyle). Kill the commander before they're out and they never come.
func _horn() -> void:
	squad.horned = true
	var tell := float(profile.horn_time) * _tell_mult()
	_state = State.SPECIAL
	_timer = tell
	animate("wc_horn", tell + 0.25)
	Sfx.play("war_horn", global_position + Vector3(0, 1.6, 0), 2.0)
	popup_text("Rally horn!", Color(1.0, 0.6, 0.4))
	_queued = func():
		for e in [self] + (squad.members() if squad else []):
			e.hp = minf(e.hp + e.max_hp * Tuning.HORN_HEAL, e.max_hp)
			if e != self:
				e.apply_status(Enums.Status.RALLIED)
		call_reinforcements()
		_state = State.RECOVER
		_timer = 0.4 * _recover_mult()


## The horn's reinforcements: each comes out of the ground round the squad (inside its room, if
## it has one), joins the room's wave, and is mustered into the squad. Returns the emergences.
func call_reinforcements() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var group := room_group()
	var room := AmbushRoom.find(get_tree(), group)
	var mid: Vector3 = squad.middle() if squad else global_position
	if mid == Vector3.INF:
		mid = global_position
	var parent := get_parent()
	for entry in profile.get("horn_call", []):
		for i in entry.get("count", 1):
			var at: Vector3 = mid
			for attempt in 8:   # somewhere it can stand (not rock or water in the field)
				var a := rng.randf() * TAU
				at = mid + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.0, 3.5)
				if not parent.has_method("open_at") or parent.open_at(at):
					break
			if room:
				at = room.clamp_inside(at, 1.5)
			var maker := _reinforcement_maker(entry.kind, parent, group, room)
			var sp := SpawnStyle.start(parent, entry.get("style", "burrow"), at, maker, 1, group)
			sp.by = weakref(self)
			sp.extra_tell = i * 0.25
			out.append(sp)
	return out


## Builds one horn reinforcement (it doesn't need the commander to still be there).
func _reinforcement_maker(what: String, parent: Node, group: StringName, room: AmbushRoom) -> Callable:
	var lv := level
	var m := mode
	var over := overload
	var leash := can_leash
	var seed_value := rng.randi() | 1
	var me: WeakRef = weakref(self)
	var room_ref: WeakRef = weakref(room)
	return func(at: Vector3) -> Enemy:
		var e := SliceContent.make_enemy(what)
		e.overload = over
		e.setup(what, lv, Enums.Variant.NORMAL, seed_value, m)
		if group != &"":
			e.add_to_group(group)
		e.can_leash = leash
		parent.add_child(e)
		e.global_position = at
		var c := me.get_ref() as Enemy
		if c and is_instance_valid(c):
			c.summoned.emit(e)
		else:
			var r := room_ref.get_ref() as AmbushRoom
			if r != null:
				r.enemy_spawned.emit(e)
		return e


## The commander's special: a war banner among its squad when it has none standing, otherwise a
## Torpor sigil and a blight flask by turns, thrown at you.
func _command_special(_tell: float) -> void:
	var standing: Variant = squad.banner.get_ref() if squad else null
	var mid := squad.middle() if squad else Vector3.INF
	if profile.get("field_style", "") == "spores" and _banner_cd <= 0.0 and mid != Vector3.INF:
		# Step 126: the Bogmarshal sows a spore field between its squad and you, not a banner.
		var lead := (target.global_position - mid)
		lead.y = 0.0
		var at := mid + (lead.normalized() * float(profile.spore_lead) if lead.length() > 0.1 else Vector3.ZERO)
		if at.distance_to(global_position) > 8.0:
			at = global_position + (at - global_position).normalized() * 8.0
		_throw(at, "field")
		if _state == State.SPECIAL:   # (it may have had to wait)
			_banner_cd = float(profile.banner_cd)
		return
	if _banner_cd <= 0.0 and mid != Vector3.INF and (standing == null or not is_instance_valid(standing) or standing.is_broken):
		_banner_cd = float(profile.banner_cd)
		var at := mid
		if at.distance_to(global_position) > 8.0:
			at = global_position + (at - global_position).normalized() * 8.0
		_throw(at, "banner")
		return
	_throw_turn += 1
	_throw(_circle_spot(float(profile.throw_time) + float(profile.flight) + 1.0), "sigil" if _throw_turn % 2 == 1 else "flask")


## Throws something off-hand (the throw is the first tell; the field's red circle filling is the
## second): it arcs to `at`, and lands as its field.
func _throw(at: Vector3, what: String) -> void:
	var length := float(profile.throw_time) * _tell_mult()
	var flight := float(profile.flight)
	if what != "banner":   # its red circle fills where it lands: no blow, but a circle on you
		var lands := CreatureModel.contact_time("wc_throw", length) + flight
		var fills := float(profile.get("spore_bloom", 1.0)) if what == "field" else 1.0
		if _fit([{"who": self, "hits": [], "shapes": [[lands, lands + fills, at, 1]]}]) < 0.0:
			_refuse("special")
			return
	_state = State.SPECIAL
	_timer = length + flight
	animate("wc_throw", length)
	var at_flat := Vector3(at.x, global_position.y, at.z)
	var gen := _blow_gen
	var go := func():
		if gen != _blow_gen or is_dead() or not is_inside_tree():
			return
		Sfx.play("whoosh", global_position + Vector3(0, 1.4, 0), -10.0, 1.3)
		var ball := _thrown_look(what)
		get_parent().add_child(ball)
		var from := global_position + Vector3(0, 1.8 * scale.y, 0)
		ball.global_position = from
		var tw := ball.create_tween()
		tw.tween_method(func(k: float):
			if is_instance_valid(ball):
				ball.global_position = from.lerp(at_flat + Vector3(0, 0.2, 0), k) + Vector3(0, sin(k * PI) * 2.2, 0),
			0.0, 1.0, flight)
		tw.tween_callback(landing(ball, self, &"_thrown_landed", [at_flat, what]))
	var delay := CreatureModel.contact_time("wc_throw", length)
	get_tree().create_timer(maxf(delay, 0.01), false).timeout.connect(go)


## For the end of a flying thing's own tween: clears it away, then calls `method` on `who` if they are still alive. Static, and
## `who` held weakly: a lambda using `self` here breaks (and leaves `ball` lying there) once the thrower has been freed.
static func landing(ball: Node3D, who: Enemy, method: StringName, args: Array = []) -> Callable:
	var ref: WeakRef = weakref(who)
	return func():
		ball.queue_free()
		var e = ref.get_ref()
		if e != null and not e.is_dead():
			e.callv(method, args)


func _thrown_look(what: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.16 if what != "banner" else 0.22
	sp.height = sp.radius * 2.0
	m.mesh = sp
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.3) if what == "banner" else Color(0.85, 0.18, 0.12)
	if what == "field":
		mat.albedo_color = Color(0.55, 0.7, 0.25)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 1.2
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _thrown_landed(at: Vector3, what: String) -> void:
	if not is_inside_tree() or is_dead():
		return
	var parent := get_parent()
	GroupTactics.make_sure(self)
	match what:
		"banner":
			var f := FieldEffect.place(parent, self, at, Enums.Status.RALLIED, float(profile.banner_radius),
				1.0, float(profile.banner_time))
			if f:
				f.also = [Enums.Status.FORTIFIED]
				var b := WarBanner.plant(f, variant >= Enums.Variant.ELITE)
				if squad:
					squad.banner = weakref(b)
				if profile.get("banner_aspect", false):
					_give_aspect(b)
		"field":
			Sfx.play(_snd("flask_smash"), at + Vector3(0, 0.3, 0), -4.0, 0.8)
			_spore_field(at)
		"sigil":
			Sfx.play(_snd("flask_smash"), at + Vector3(0, 0.3, 0), -4.0, 0.8)
			var f := FieldEffect.place(parent, self, at, Enums.Status.NUMB, float(profile.sigil_radius) * scale.x,
				1.0, float(profile.sigil_time))
			if f:
				f.also = [Enums.Status.CHILL]
		"flask":
			Sfx.play(_snd("flask_smash"), at + Vector3(0, 0.3, 0), -4.0)
			var which := Enums.Status.WEAKEN
			if affinity != Affinity.Kind.NONE:
				which = Affinity.data(affinity).field
			FieldEffect.place(parent, self, at, which, float(profile.flask_radius) * scale.x, 1.0,
				float(profile.flask_time), stats.strength * dmg_mult * Affinity.ON_HIT_DOT)


## The order's icon over its head (red-orange: it is aimed at you), above any buff marks.
func set_order_mark(order_name: String) -> void:
	if _order_mark and is_instance_valid(_order_mark):
		_order_mark.queue_free()
		_order_mark = null
	if order_name == "" or not is_inside_tree() or body_mesh == null:
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(UiIcon.make("ord_" + order_name, ORDER_COLOR, 64.0, 0, false))
	var sp := Sprite3D.new()
	sp.name = "OrderMark"
	sp.add_child(vp)
	sp.texture = vp.get_texture()
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.pixel_size = 0.5 / 64.0
	sp.no_depth_test = true
	sp.render_priority = 2
	sp.shaded = false
	sp.transparent = true
	sp.position.y = maxf(2.65, body_top + 0.85) + body_mesh.position.y
	sp.scale = Vector3.ONE / maxf(scale.x, 0.1)
	drawn().add_child(sp)
	_order_mark = sp


const ORDER_COLOR := Color(1.0, 0.5, 0.32)


## What a squad member does under its commander's order. False: it fights as it always does.
func _follow_order(to: Vector3, dist: float, delta: float) -> bool:
	var p := target.global_position
	match squad.order:
		"surround":
			if is_shooter():
				return false
			var ms: Array = squad.members().filter(func(e): return not e.is_shooter())
			# Skirmishers take the first slots, which start at your back.
			ms.sort_custom(func(a, b): return int(a.profile.pattern == "skirmish") > int(b.profile.pattern == "skirmish"))
			var back := -target.forward()
			back.y = 0.0
			var spot := Squad.ring_slot(p, back.normalized() if back.length() > 0.1 else Vector3(0, 0, 1),
				ms.find(self), ms.size(), squad.elapsed())
			if squad.elapsed() >= Squad.RING_CLOSE:
				return false   # the ring has closed: attack
			return _go_to(spot, to, delta, 1.1)
		"shield_wall":
			var c := squad.commander()
			if c == null:
				return false
			var toward := p - c.global_position
			toward.y = 0.0
			toward = toward.normalized() if toward.length() > 0.1 else Vector3(0, 0, -1)
			var side := toward.cross(Vector3.UP)
			if profile.pattern == "brute":
				if dist < _reach() + 0.3:
					return false
				var brutes: Array = squad.members().filter(func(e): return e.profile.pattern == "brute")
				var i := brutes.find(self)
				var spot := c.global_position + toward * 2.5 + side * (i - (brutes.size() - 1) * 0.5) * 1.8
				return _go_to(spot, to, delta, 1.0)
			if is_shooter():
				var shooters: Array = squad.members().filter(func(e): return e.is_shooter())
				var i := shooters.find(self)
				var spot := c.global_position - toward * 1.5 + side * (i - (shooters.size() - 1) * 0.5) * 2.0
				_go_to(spot, to, delta, 1.0)
				_try_bolt(dist)
				return true
			return false
		"pincer":
			if pincer_side == 0.0 or _pincer_done:
				return false
			var line := (global_position - p)
			line.y = 0.0
			var side := (squad.commander().global_position - p if squad.commander() else line)
			side.y = 0.0
			var perp := side.normalized().cross(Vector3.UP) if side.length() > 0.1 else Vector3.RIGHT
			var spot := p + perp * pincer_side * Squad.PINCER_RING
			if squad.pincer_go:
				_pincer_strike()
				return true
			if _go_to(spot, to, delta, 1.2) == false or global_position.distance_to(spot) < 1.0:
				squad.arrived(self)
			return true
		"volley":
			return false
		"hold":
			var a := squad.anchor()
			if a == Vector3.INF or dist < 3.5:
				return false
			var ms := squad.members()
			var ang := TAU * ms.find(self) / maxf(ms.size(), 1)
			return _go_to(a + Vector3(cos(ang), 0, sin(ang)) * 1.8, to, delta, 1.0)
	return false


## Walks to `spot` facing you. False once it's there (it holds still and waits).
func _go_to(spot: Vector3, to: Vector3, delta: float, speed: float) -> bool:
	face(to, delta, _turn())
	var go := spot - global_position
	go.y = 0.0
	if go.length() > 0.7:
		_move_dir(go.normalized(), speed)
		return true
	_stop()
	return false


## The pincer's shared beat: both tells at once (held), then both lunge in and reach you at the same moment (one parry on that
## beat answers both). Each takes a special slot; without them, or without room in the schedule, they wait at your sides.
func _pincer_strike() -> void:
	if _retry_t > 0.0:
		_stop()
		return
	var pair: Array = [self]
	for w in squad.pincer:
		var m = w.get_ref()
		if m != null and m != self and not m.is_dead() and not m._pincer_done and m._state == State.MOVE and m.target == target:
			pair.append(m)
	for e in pair:
		if e._books() and not EnemyProfiles.take_token(target, e, "special"):
			for back in pair:
				EnemyProfiles.drop_token(back, "special")
			_stop()
			return
	var lands := 0.0
	for e in pair:
		lands = maxf(lands, 0.6 * e._tell_mult() + e._lunge_reach())
	var hold := _fit(pair.map(func(e): return GroupTactics.part(e, lands, lands - e._lunge_reach())))
	if hold < 0.0:
		for e in pair:
			e._refuse("special")
		return
	for e in pair:
		e._pincer_lunge(lands + hold - e._lunge_reach())


func _lunge_reach() -> float:
	var to := target.global_position - global_position
	var length := Vector2(to.x, to.z).length() + 0.8
	return _run_reach(global_position, to, length, length / 0.3, 0.9)


func _pincer_lunge(tell: float) -> void:
	_pincer_done = true
	_state = State.SPECIAL
	_timer = tell
	animate(EnemyMoves.basic(kind, "windup", "windup"), tell + 0.1)
	var at := target.global_position
	AttackTelegraph.line(get_parent(), global_position, (at - global_position).normalized(),
		global_position.distance_to(at) + 0.8, 1.2, tell)
	_queued = func():
		var to := at - global_position
		to.y = 0.0
		var length := to.length() + 0.8
		_begin_travel(to.normalized() if to.length() > 0.01 else forward(), length, length / 0.3 * _beat_pace(_lunge_reach()),
			EnemyMoves.basic(kind, "strike", "strike"), 0.9,
			func(pc: Combatant): _deal(pc, DamageCalc.physical(0.0, stats.strength * dmg_mult, 0.0, 1.0,
				pc.stats.defense, pc.stats.get_res(element)), true),
			State.RECOVER, float(profile.get("recover", 0.6)) * _recover_mult())


## Volley: the drum beats the count over the commander.
func volley_beat(n: int) -> void:
	popup_text(str(n), ORDER_COLOR)
	Sfx.play("war_beat", global_position + Vector3(0, 1.0, 0), -4.0)


## Whether it can join a volley now.
func can_volley() -> bool:
	return _state == State.MOVE and is_instance_valid(target) and _clear_line(target)


## Volley: a shooter fires on the beat (an order, so no ranged slot needed), its shot reaching you `lands` s from now
## (Squad.fire_volley).
func volley_shot(lands: float = 0.0) -> void:
	if can_volley():
		_shoot(lands)


## Broken (its commander fell): it staggers, then fights on its own. A skirmisher may flee home.
func broken(seconds: float) -> void:
	set_order_mark("")
	pincer_side = 0.0
	stun(seconds, "Broken!")
	_stun_guard = seconds   # a fresh stun can land as soon as it comes round
	if profile.pattern == "skirmish" and can_leash and rng.randf() < 0.5:
		_returning = false
		get_tree().create_timer(seconds, false).timeout.connect(func(): if not is_dead(): _give_up())
