class_name GloamMatriarch
extends Enemy
## Boss of Blightroot Hollow (step 156, plan row 137; GDD 18): a colossal toad queen in a flooded
## arena of lily islands, with a venom sac on her back. She never walks; she leaps. Her loop:
##   croak and swell (the held tell; a red shadow fills where you stand) → LEAP (airborne, out of
##   reach) → belly-flop (the circle: unblockable, a toxic pool left behind) → SUNK to the hips in
##   the mud (the opening her own move makes: x1.5 damage, break gauge x2, the sac in reach from
##   every side) → she heaves herself out.
## Second string: the tongue lash, a red lane toward you cut short by the first pillar or wall. It
## catches and drags you in; a miss lodges the tongue (LODGED, a short opening).
## Break gauge: damage fills it (x2 while sunk or lodged), full at BREAK_SHARE of max HP and
## BREAK_GROWTH more each time; full, she is TOPPLED for TOPPLE_TIME s (x1.5 damage, no attacks).
## Venom sac: Tuning.MATRIARCH_SAC_SHARE of max HP, damaged by hits from behind her or while she is
## open. Broken: her rain thins to two rows, her pools shrink, the brood stops (TestArena pays a second core).
## Brood (step 157): while the sac is whole, a clutch is owed for every 20% of HP lost; she drops it
## as she heaves out of a sink: an egg clutch that pulses (smash it) and hatches Leechlings.
## Phases (PHASE_HP): Lily (learn leap, flop, tongue); Bloom (a roar, the mere rises a ring along
## the walls, spore blooms across the islands in waves, poison rain from the sac); Rot Tide (step
## 157: a toxic tide rises on all four sides to the outer islands, a valve on each side's dry edge
## drains that side back to mire; she slams root lines out across the mud, and her leap comes
## twice, the first flop without a sink).
## Step 391 (owner: "more difficult and interesting"): she can no longer be burst past her own fight, and it has more in it:
##   MUDWAVE  every flop heaps the mud at the circle's edge, then a low wave runs out from it: jump it, then punish the sink.
##   PILLARS  a tongue that meets a root pillar wraps it: she hauls, and it comes down ON HER (CRUSHED: x2 damage, the
##            longest opening). Each pillar falls once a fight; the red lane from it to her is where not to stand.
##   BITE     a red cone when you hug her front (and after a caught tongue): walk round to the sac. A miss sticks her fangs.
##   HUNT     (Bloom on) she dives under the mud, out of reach, and a wake stalks you; it stops, a red circle, she erupts.
##   FRENZY   leaps in a row: 1 / 2 / 3 by phase, every croak with its full tell; only the last sinks her.
##   FEAST    frogs left alive are eaten: each one she swallows heals her. Kill them first.
## Step 577 (owner: "too much waiting; make her gloom matter"):
##   GLOOM    her pools (GloomPool, one node) creep, reach for each other and join. Fire runs through all that are joined: standing or
##            sunk in it she takes a real blow and break gauge (`_on_blaze`), more for a bigger web. EmberBlooms give every build fire.
##            Lily teaches it with two pools; the Bloom spreads it (spores and the hunt's wake seed it; the Bog Flood drowns it, so burn
##            it first); in the Rot Tide the tide feeds it, and fire that runs back along a strand burns that side of the tide off.
## Step 711 (owner: "light bullet hell attacks and very little downtime"): the venom weave. Slow shots (GloamShots, one node), each pattern
## asking for something else; they bud red where they will leave from, and pillars stop them:
##   FAN      aimed: one shot at you, then two either side of you. Sidestep the first, stand for the next; or put a pillar between.
##   RING     all round her with three gaps: get to a gap.
##   SPIRAL   (Bloom on) arms that turn: walk round her with them. She is winded after it, as after her rings: an opening.
##   RAIN     (Bloom on, while the sac is whole) rows that drive in from the far wall with lanes in them: keep to the lane, or behind a pillar.
##   SEEP     (Bloom on) her own gloom spits: every pool near you, openings too. Burn the pools and it stops.
##   LEAK     while she lies open, rings with wide gaps ooze out of her (half pace in a topple): strike from a gap, and change it.
##   and two rings over the lily pads in each beat of the flood.
## A light one (`_weave`) fills every gap she used to wait in: as she heaves up, between two moves, while she calls or eats her brood. It took the
## place of the glob and the small wave she threw as she rose.
## RoyalPressure's hold (no phase ends before RP_PHASE_MOVES moves) and its rule against chained topples apply; no guards.
## The leap is her own stage (as the Leviathan's lunge), an arc from her spot to the telegraphed
## shadow: never a teleport, she is in the air the whole way.

signal phase_changed(phase: int)
signal toppled_now
signal sac_burst
## A pillar came down on her (step 391).
signal crushed_now
## A telegraphed blow landed and missed the player it was aimed at (the balance run, GDD 09).
signal aimed_miss(player: Node, hit: Dictionary)
## Step 577: her gloom's first pool is down and its fire is in reach: say it once (the HUD line).
signal gloom_shown
## A blaze caught her in it.
signal burned_now(pools: int)

enum Stage { IDLE, CROAK, LEAP, SUNK, RISE, AIM, LASH, LODGED, RAIN, TOPPLED, ROAR, ROOTS, FLOOD, CALL,
	HAUL, CRUSHED, DIVE, HUNT, BREACH, ERUPT, BITE, FEAST, SPEW }

const ARENA_HALF := 17.5        # room M: 7 x 7 cells of 5 m
const WALL_MARGIN := 4.0        # she lands at least this far from a wall
const PILLAR_OFFSET := 8.0      # four root pillars at (±8, ±8) round the middle
const PILLAR_SIZE := Vector3(2.4, 5.0, 2.4)
const MODEL_SCALE := 3.0        # the Gloomtoad's rig, colossal (step 158: 2.3 -> 3.0)
const START := Vector3(0, 0, -6)   # where she waits, from the arena's centre (north, facing the way in)
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Lily", "Bloom", "Rot Tide"]
const MAX_PHASE := 3
const ATTACK_GAP := [0.5, 0.5, 0.5, 0.45]   # step 711: were 1.0 / 1.0 / 0.85 / 0.7
const CROAK_TELL := 1.2
const LEAP_TIME := 0.8
const LEAP_HEIGHT := 6.0
const LEAP_MAX := 18.0
const FLOP_RADIUS := 4.4
const RISE_TIME := 0.65        # step 577: was 0.8
const FLOP_ANIM := 0.6          # the flop's impact, then the held sink (gm_sunk)
const POOL_RADIUS := 3.2
const POOL_RADIUS_BROKEN := 2.0
## Embers (step 577): where the two ember blooms stand, from the middle: on the Rot Tide's dry floor, clear of pillars, valves and lily pads.
const EMBERS := [Vector3(8.6, 0, -4.0), Vector3(-8.6, 0, 4.0)]
const WAKE_SMEAR := 1.3         # the hunt's wake leaves a smear of gloom this often
const SMEAR_RADIUS := 1.1
const SEED_RADIUS := 1.2        # what a spore burst seeds
const VALVE_CLEAR := 1.8        # gloom keeps this far off a tide valve
const TONGUE_TELL := 1.0
const TONGUE_MIN := 5.0         # closer than this she leaps instead
const TONGUE_LENGTH := 16.0
const TONGUE_WIDTH := 1.6
const PULL_TIME := 0.45
const PULL_SPEED := 13.0
const PULL_STOP := 3.4
const RAIN_TELL := 1.0
const RAIN_BEAT := 0.4          # share of the gap after a rain (it is still driving across)
const TOPPLE_TIME := 5.0
const ROAR_TIME := 1.6
const ROAR_PUSH := 7.0
const OPEN_MULT := 1.5
const BREAK_SHARE := 0.15       # step 711: was 0.10: a fifth of the fight was spent toppled
const BREAK_GROWTH := 1.25
const SAC_ARC := 120.0          # the rear arc (degrees) the sac can be struck from
const MERE_EDGE := [0.0, 2.5, 5.5, 5.5]   # the wading band along the walls, by phase (the mere rises)
const SPORE_FIRST := 4.0
const SPORE_CD := 11.0
const SPORE_WARN := 1.6
const SPORE_RADIUS := 2.6
## Each blow's damage on STR (tools/boss_hits.gd style; row 139 balances them).
const BLOWS := {"flop": 2.7, "lash": 1.5, "shot": 1.2, "wave": 1.3, "bite": 2.3, "erupt": 2.6, "pillar": 2.0, "blaze": 1.2}
const CALL_TELL := 1.4          # the held croak before the Brood call
const CALL_FIRST := 7.0
const CALL_RING := 8.0          # the frogs come out this far round her, at the water's edge side
## The move rotation by phase; "rain" is thinner once the sac is broken. Each later phase starts with two short moves: its HP can't pass its end before
## they are done (RoyalPressure), and a strong build used to stand ten seconds before an "Unbroken" Matriarch waiting for the flood.
const ROTATION := [[], ["leap", "rings", "tongue", "leap", "bite", "fans"],
	["flood", "spiral", "hunt", "rain", "tongue", "leap", "rings", "bite", "rain", "hunt", "fans", "leap"],
	["spiral", "roots", "flood", "rain", "leap", "hunt", "tongue", "spiral", "roots", "bite", "leap", "rain"]]
## The venom weave (step 711; angles in radians, metres, seconds). Shots bud SHOT_FROM m from her middle, outside her body.
const SHOT_FROM := 3.3
const FAN_STEP := 0.28          # between two shots of a fan
const FAN_BUD := 0.65
const FAN_SPEED := 5.0
const FANS := [2, 2, 3, 4]      # volleys of the move, by phase
const FAN_BEAT := 0.75
const RING_SLOTS := 18
const RING_GAPS := 3
const RING_GAP := [3, 3, 2, 2]  # neighbours missing at each gap, by phase: 5.6 and 4.2 m wide where you stand to strike her
const RING_BUD := 0.9
const RING_SPEED := 4.2
const RINGS := [2, 2, 3, 3]
const RING_BEAT := 1.3
const SPIRAL_ARMS := [2, 2, 3, 3]
const SPIRAL_BUD := 0.8
const SPIRAL_SPEED := 4.0
const SPIRAL_BEAT := 0.28
const SPIRAL_TURN := 0.55       # radians a second: 2.2 m/s where you stand to strike her, a swing's own walk
const SPIRAL_TIME := [3.4, 3.4, 3.4, 4.8]   # the Rot Tide's turns back halfway
const RAIN_ROWS := [3, 3, 3, 4]
const RAIN_ROWS_BURST := 2       # with the sac burst: a thin one
const RAIN_ROW_BEAT := 1.7
const RAIN_SLOT := 1.75
const RAIN_LANES := 3
const RAIN_LANE := 3            # slots missing in a lane
const RAIN_SHIFT := 2           # slots the lanes move from row to row
const RAIN_SPEED := 4.6
const SEEP_CD := [0.0, 0.0, 6.0, 5.0]
const SEEP_BUD := 0.95
const SEEP_SPEED := 3.6
const SEEP_POOLS := 3
const SEEP_NEAR := 3.5          # a pool this near you holds its breath: nothing buds on top of you
const SEEP_FAR := 14.0
const PAD_RING := 12            # a flood beat's ring: 3.5 m apart where the pads are
const LEAK_CD := [2.3, 2.3, 1.9, 1.6]   # s between two rings out of her while she lies open
const LEAK_FIRST := 0.4
const PAD_RINGS := [0.2, 1.9]   # when in a beat they bud: past the pads before they shift, and just after
const WEAVE_CD := [1.5, 1.5, 1.6, 1.6]
const WINDED := [1.6, 1.6, 2.0, 2.0]
const WEAVE_ROOM := 40          # no light one while fewer than this many shots fit
## Step 391. Leaps in a row by phase (the frenzy): only the last flop sinks her.
const LEAPS := [1, 1, 2, 3]
## The mudwave: after a flop (or an eruption) the mud heaps at the circle's edge for WAVE_SWELL s (the tell), then a wave
## WAVE_HEIGHT m high runs out: feet above it are clear. The last flop of a frenzy sends WAVES[phase], WAVE_GAP s apart.
const WAVE_SWELL := 0.65         # step 711: was 0.45, quicker than most people answer
const WAVE_SPEED := 7.5
const WAVE_WIDTH := 1.3
const WAVE_HEIGHT := 0.6
const WAVE_GAP := 0.9
const WAVE_REACH := [11.0, 11.0, 13.0, 15.0]
const WAVES := [1, 1, 1, 2]
## The haul: her tongue round a pillar, she strains HAUL_TIME s (the red lane from it to her), the last FALL_TIME s of it falling.
const HAUL_TIME := 1.7
const FALL_TIME := 0.5
const HAUL_WIDTH := 2.8
const PILLAR_GRAB := 1.25       # how far off the lane's middle a pillar's middle may stand and still be wrapped
## The bite: a cone in front of her; a miss sticks her fangs in the mud (BITE_STUCK s, a short opening).
const BITE_TELL := 0.85
const BITE_REACH := 6.8
const BITE_ANGLE := 110.0
const BITE_STUCK := 1.6
const BITE_RECOVER := 0.6
## The hunt: under the mud she follows you at HUNT_SPEED (a walk is 6) for HUNT_MIN..HUNT_MAX s, stops, and the circle fills for
## BREACH_TELL s before she erupts. HUNTS[phase] eruptions in a row; the last one leaves her sunk.
const UNDER := 6.5
const DIVE_TIME := 0.9
const HUNT_MIN := 1.4
const HUNT_MAX := 3.4
const HUNT_SPEED := [5.0, 5.0, 5.0, 5.8]
const BREACH_TELL := 1.2
const ERUPT_RADIUS := 4.4
const ERUPT_TIME := 0.5
const ERUPT_HOP := 2.4
const HUNTS := [1, 1, 1, 2]
## The feast: FEAST_AFTER s after a brood call she turns on the frogs still alive: FEAST_TELL s (a ring under each), then
## one every FEAST_BITE s. Each heals Tuning.MATRIARCH_FROG_HEAL of max HP, never past the phase she is in.
const FEAST_AFTER := 9.0
const FEAST_TELL := 1.8
const FEAST_BITE := 0.4
## Her death (as the Leviathan's): she thrashes, crashes over, and the mud takes her. Loot and portal come at the killing blow.
const DEATH_THRASH := 1.9
const DEATH_SINK := 3.2
const DEATH_END := 5.2
## The Bog Flood (her own move, Bloom and Rot Tide): she croaks, leaps to the middle and belly-flops,
## and the whole floor floods with rot. Six lily pads ring the middle (FLOOD_RING m out) and rise
## while she is still in the air (the warning: the pads, her red shadow, then FLOOD_WARN s of a red
## circle filling the arena); the flood is live for FLOOD_BEATS beats of FLOOD_BEAT s, and each beat
## the set of pads that are up shifts (FLOOD_PATTERNS: three pads each, every old pad has a new one
## beside it). A pad about to go under shakes FLOOD_SHIFT_WARN s first. Standing on a pad, or in the air
## above one (the hazard's `safe_above`), is safe. Then the flood drains and she is stranded (beached)
## for Tuning.MATRIARCH_BEACHED s: the opening this move makes. The floor hurts as the Hollow's
## toxic pools (a share of max HP, cut by Dark resistance); Hard shortens gaps, never these times.
const FLOOD_RING := 6.6
const FLOOD_PAD := 3.1
const FLOOD_PAD_RISE := 0.7     # a pad's top above the floor (one jump up, JUMP_RISE_MAX is 1.1)
const FLOOD_SAFE_ABOVE := 0.4
const FLOOD_WARN := 1.5
const FLOOD_BEAT := 3.5
const FLOOD_BEATS := 2          # step 711: was 3, a quarter of the fight on a pad
const FLOOD_SHIFT_WARN := 1.2
const FLOOD_PATTERNS := [[0, 2, 4], [1, 3, 5], [0, 1, 3]]
const FLOOD_START_ANGLE := 0.262   # radians (15 deg): keeps the ring off the tide valves on the axes
## The Rot Tide (step 157): a toxic band TIDE_DEPTH m deep along each wall (it swallows the outer
## islands; the middle, the pillars and the inner islands stay dry). Each side has its own tag and
## a valve VALVE_INSET m inside the tide's edge; turning it drains that side to the Bloom's mire.
const TIDE_DEPTH := 8.0
const VALVE_INSET := 1.3
const TIDE_SIDES := ["north", "south", "west", "east"]
## Root lines: she slams (gm_stomp, ROOTS_TIME) and on the contact frame a line of ROOT_COUNT
## snares runs from her toward you, ROOT_STEP m apart, one every ROOT_STAGGER s (each with its own
## 0.8 s closing ring: FloorHazard.root_snare).
const ROOTS_TIME := 1.4
const ROOT_COUNT := 7
const ROOT_STEP := 2.2
const ROOT_STAGGER := 0.12
## The double leap: after the first flop she heaves up for CHAIN_PAUSE s and croaks again (the
## full tell), and only the second flop sinks her.
const CHAIN_PAUSE := 0.45

var center := Vector3.ZERO
var phase: int = 1
## A Distorted run's boss twist (GDD 22, B13b), set by `Distortion.empower` before her first frame:
## &"phase2" starts her in the Bloom (the mere risen, the islands in bloom, spore blooms running);
## &"borrow" adds the Rot Tide's root lines to the Lily's and the Bloom's rotation.
var twist: StringName = &""
var stage: Stage = Stage.IDLE
var break_gauge := 0.0
var break_max := 1.0
var topples := 0
var sac_hp := 1.0
var sac_max := 1.0
var sac_broken := false
## Tests and tools: the brain stands still while true.
var hold := false
## Counters (tests and the bot): leaps, flops that ended sunk, hits taken while sunk or lodged,
## tongue lashes that caught someone, lodged tongues, rains, spore waves.
var leaps := 0
var sinks := 0
var open_hits := 0
var lashes := 0
var lodges := 0
var rains := 0
var spore_waves := 0
var root_lines := 0
var double_leaps := 0
var clutches_dropped := 0
var floods := 0
var flood_live := false
var flood_pads: Array = []
var flood_pad_hits := 0   # tests: how many times a pad shifted
var tide_drained := 0
## The Rot Tide's pieces (step 157): its four toxic bands, the side valves, the brood's clutches
## and hatchlings. All freed by clear_arena (a retry starts with the tide down).
var tide: Array = []
var arena_valves: Array = []
## Players she came down on or up under: no collision with them until they are clear (step 456).
var _passing: Array = []
var clutches: Array = []
var brood: Array = []
## Where the current leap lands and the lane of the current tongue.
var land_point := Vector3.ZERO
var tongue_dir := Vector3.FORWARD
var tongue_len := TONGUE_LENGTH

var _anchored := false
var _stage_t := 0.0
var _attack_timer := 2.0
var _move_index := 0
var _leap_from := Vector3.ZERO
var _air := 0.0
var _body_y := 0.0
var _in_group := true
var _layer_saved := 1
var _venom: Array = []
var _mere: Array = []
var _spore_t := SPORE_FIRST
var _spore_set := 0
var _drag := {}
var _aim_at = null
var _sunk_len := 3.0
var _chain := false        # a frenzy's flop landed: croak again after the pause
var _chain_n := 0          # flops already landed in this frenzy
var _brood_counted := 0    # brood steps crossed (clutches owed or dropped)
var _brood_due := 0        # clutches owed, dropped at the next rise
var _roots_fired := false
var _call_t := CALL_FIRST
var frog_calls := 0       # tests
var frogs: Array = []
var frog_sets: Array = []
var _flood_next := false   # the leap in hand ends in a flood
var _flood_hazard: FloorHazard
var _flood_t := 0.0
var _flood_beat := -1
var _flood_shift := false
var _flood_ring := 0
## Step 391.
var pressure := RoyalPressure.new(self, [], Enums.Element.DARK)   # the hold and the topple rule; no guards, no circles
var waves_sent := 0       # counters (tests, the bot)
var wave_hits := 0
var crushes := 0
var bites := 0
var hunts := 0
var eruptions := 0
var feasts := 0
var frogs_eaten := 0
var _waves: Array = []    # [{c, t (below 0: heaping), r, r0, reach, hit, node}]
var _pillars: Array = []
var _tongue_pillar: RootPillar
var _haul_fell := false
var _lick := {}           # the tongue on show: {to, k, t, min, slack, who}
var _tongue_mesh: ToadTongue
var _bite_dir := Vector3.FORWARD
var _stuck_text := ""
var _hunts_left := 0
var _wake: Node3D
var _wake_t := 0.0
var _feast_t := INF
var _feast_n := 0
var _dying := false
var _death_t := 0.0
var _death_fx := 0.0
var _death_step := 0
## Step 577.
var gloom: GloomPool
var embers: Array = []
var gloom_burns := 0      # counters (tests, the bot): blazes that caught her, small waves as she rose, tide sides burned off
var gloom_dealt := 0.0
var tide_burns := 0
## Step 711.
var shots: GloamShots
var fans := 0             # counters (tests, the bot)
var rings := 0
var spirals := 0
var seeps := 0
var _weave_t := 2.5
var _weave_n := 0
var _seep_t := 3.0
var leaks := 0
var _leak_t := LEAK_FIRST
var _rain_t := 0.0               # s of rain still in the air: her light patterns hold meanwhile
var _cues: Array = []     # [s from now, Callable, cast]: volleys of the pattern in hand still to come
var _tide_out := {}       # side -> seconds until its burned-off tide is back
var _smear_t := 0.0


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.MATRIARCH_HP_MULT * Difficulty.early_boss_mult(p_kind, p_mode)
	set_stats(stats)
	dmg_mult *= Tuning.MATRIARCH_DMG_MULT[int(p_mode)]
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
		_tint_sac()
	break_max = max_hp * BREAK_SHARE
	sac_max = max_hp * Tuning.MATRIARCH_SAC_SHARE
	sac_hp = sac_max


## The sac glows venom green, whatever her element's glow (Dark's is violet): its glowing surfaces
## take their own emissive material.
var sac_tinted := 0   # tests: surfaces the venom tint took


func _tint_sac() -> void:
	var venom := StandardMaterial3D.new()
	# A wet, lit-from-within bladder: low enough emission that its lobes, blisters and veins still
	# shade (step 162: at 1.2 the glow washed it into one flat blob).
	venom.albedo_color = Color(0.3, 0.55, 0.1)
	venom.emission_enabled = true
	venom.emission = Color(0.4, 0.85, 0.15)
	venom.emission_energy_multiplier = 0.4
	venom.roughness = 0.22
	venom.rim_enabled = true
	venom.rim = 0.6
	for n in model.find_children("*sac*", "", true, false):
		for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if not (mi is MeshInstance3D) or (mi as MeshInstance3D).mesh == null:
				continue
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).get_active_material(i) as StandardMaterial3D
				if m and m.emission_enabled:
					(mi as MeshInstance3D).set_surface_override_material(i, venom)
					sac_tinted += 1


## The four root pillars round the arena's middle (they stop her tongue, and shots).
static func pillar_points(c: Vector3) -> Array:
	var out := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			out.append(c + Vector3(sx * PILLAR_OFFSET, 0, sz * PILLAR_OFFSET))
	return out


## Where spore blooms open in the Bloom (the lily islands): two sets of four that take turns.
static func spore_points(c: Vector3) -> Array:
	var out := []
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		var r := 6.0 if i % 2 == 0 else 11.5
		out.append(c + Vector3(sin(a) * r, 0, cos(a) * r))
	return out


func is_open() -> bool:
	return stage in [Stage.SUNK, Stage.LODGED, Stage.TOPPLED, Stage.CRUSHED]


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	var state := ""
	match stage:
		Stage.SUNK: state = "SUNK  ·  STRIKE NOW"
		Stage.LODGED: state = _stuck_text + "  ·  STRIKE NOW"
		Stage.SPEW: state = "VENOM  ·  FIND THE GAP"
		Stage.CRUSHED: state = "CRUSHED  ·  STRIKE NOW"
		Stage.HAUL: state = "TONGUE CAUGHT ON A PILLAR"
		Stage.HUNT, Stage.BREACH: state = "UNDER THE MUD"
		Stage.FEAST: state = "FEASTING  ·  KILL THE FROGS"
		Stage.TOPPLED: state = "TOPPLED  ·  STRIKE NOW"
		Stage.LEAP: state = "AIRBORNE"
	if sac_broken:
		state += ("   ·   " if state != "" else "") + "SAC BURST"
	if phase >= 3 and not arena_valves.is_empty():
		state += ("   ·   " if state != "" else "") + "TIDE DRAINED %d/4" % tide_drained
	return state


func is_airborne() -> bool:
	return stage == Stage.LEAP


## In the air or under the mud: nothing reaches her.
func out_of_reach() -> bool:
	return stage in [Stage.LEAP, Stage.HUNT, Stage.BREACH]


func hp_floor() -> float:
	return pressure.hp_floor()


func phase_name() -> String:
	return PHASE_NAMES[phase]


## Hard and above shorten the gaps, never the warnings (the Leviathan's scale).
func gap() -> float:
	return SpireLeviathan.mode_gap(ATTACK_GAP[phase] * pressure.gap_share(), mode)


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 2.0)


# --- Damage: the openings, the break gauge and the sac ----------------------------------------

func hit_radius() -> float:
	return -1000.0 if out_of_reach() else super()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	if not is_open() or result.get("dot", false):
		return d
	return d * (Tuning.MATRIARCH_CRUSH_MULT if stage == Stage.CRUSHED else OPEN_MULT)


## Whether a hit from `from` reaches the sac: from her back arc, or from anywhere while she is open.
func sac_exposed(from: Node) -> bool:
	if is_open():
		return true
	if not (from is Node3D):
		return false
	var to: Vector3 = (from as Node3D).global_position - global_position
	to.y = 0.0
	return to.length() > 0.05 and _facing_angle(to) >= 180.0 - SAC_ARC * 0.5


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or out_of_reach():
		return
	if pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	if stage in [Stage.SUNK, Stage.LODGED, Stage.CRUSHED] and not result.get("dot", false):
		open_hits += 1
	if not sac_broken and not result.get("dot", false) and sac_exposed(from):
		sac_hp -= taken
		if sac_hp <= 0.0:
			_burst_sac()
	_count_brood()
	if stage not in [Stage.TOPPLED, Stage.CRUSHED, Stage.ROAR] and pressure.gauge_open():   # a full gauge waits out the flood and the haul (its pillar is about to fall on her): she topples on the next hit after
		break_gauge += taken * (2.0 if stage == Stage.SUNK or stage == Stage.LODGED else 1.0)
		if break_gauge >= break_max and stage not in [Stage.FLOOD, Stage.HAUL]:
			_topple()


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or out_of_reach() or stage in [Stage.TOPPLED, Stage.CRUSHED, Stage.FLOOD, Stage.HAUL] or not pressure.gauge_open():
		return
	break_gauge += break_max * 0.15
	if break_gauge >= break_max:
		_topple()


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_drag = {}
	_chain = false
	_chain_n = 0
	_hunts_left = 0
	_stop_spewing()
	_enter(Stage.TOPPLED, TOPPLE_TIME)
	animate("gm_topple", TOPPLE_TIME)
	if is_inside_tree():
		popup_text("Toppled!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("toad_flop", global_position, 3.0, 0.55)
	toppled_now.emit()


func _burst_sac() -> void:
	sac_broken = true
	sac_hp = 0.0
	if model:
		for n in model.find_children("*sac*", "", true, false):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := global_position + Vector3(0, 2.6, 0) - forward() * 1.2
		for i in 4:
			_chips(top, Vector3(sin(i * 1.6), 0.6, cos(i * 1.6)), Color(0.55, 0.9, 0.25), 7, 0.035 * i)
		Sfx.play("toxic_bubble", top, 4.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		popup_text("The venom sac bursts!", Color(0.55, 0.9, 1.0))
	_wither_brood()
	sac_burst.emit()


# --- The brain ------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		center = Vector3(global_position.x, 0.0, global_position.z) - START
		_body_y = body_mesh.position.y
		_find_pillars()
		if twist == &"phase2":
			phase = 2
			_spore_t = SPORE_FIRST
			_set_mere(2)
			phase_changed.emit(phase)   # the room says it: the arena is already changed
		else:
			_set_mere(1)
		_make_gloom()
		if is_inside_tree() and get_groups().any(func(g): return String(g).begins_with("room_")):
			_roar()   # her entrance, in the real arena only
	if is_dead():
		if _dying:
			_tick_death(delta)
		return
	_tick_air(delta)
	_tick_passing()
	_tick_waves(delta)
	_tick_tongue(delta)
	_tick_tide(delta)
	pressure.tick(delta, stage in [Stage.TOPPLED, Stage.ROAR])
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	_check_phase()
	_tick_spores(delta)
	_tick_weave(delta)
	_stage_t -= delta
	_call_t -= delta
	_feast_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 1.6)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				if _feast_t <= 0.0 and not _live_frogs().is_empty():
					_begin_feast()
				elif _call_t <= 0.0 and frogs_alive() <= Tuning.MATRIARCH_FROG_MAX - Tuning.MATRIARCH_BROOD[mode]:
					_brood_call()
				else:
					_next_move()
		Stage.CROAK:
			if _stage_t <= 0.0:
				_take_off()
		Stage.LEAP:
			var k := clampf(1.0 - _stage_t / LEAP_TIME, 0.0, 1.0)
			var g := _leap_from.lerp(land_point, k)
			global_position = Vector3(g.x, 0.0, g.z)
			_air = LEAP_HEIGHT * 4.0 * k * (1.0 - k)
			if _stage_t <= 0.0:
				_flop()
		Stage.SUNK:
			if _stage_t <= _sunk_len - FLOP_ANIM and _stage_t + delta > _sunk_len - FLOP_ANIM:
				animate("gm_sunk", _stage_t)
			if _stage_t <= 0.0:
				_enter(Stage.RISE, RISE_TIME)
				animate("gm_rise", RISE_TIME)
				_drop_clutch()
				_weave()
		Stage.RISE:
			if _stage_t <= 0.0:
				if _chain:
					_chain = false
					_croak()   # the frenzy: every croak keeps its full tell
				else:
					_idle(1.0)
		Stage.TOPPLED, Stage.CRUSHED:
			if _stage_t <= 0.0:
				_drop_clutch()
				_weave()
				_idle(1.0)
		Stage.ROOTS:
			if not _roots_fired and _stage_t <= ROOTS_TIME * (1.0 - EnemyMoves.CONTACT["gm_stomp"]):
				_roots_fired = true
				_root_line()
			if _stage_t <= 0.0:
				_idle(1.0)
		Stage.LODGED, Stage.ROAR, Stage.RAIN:
			if _stage_t <= 0.0:
				_idle(RAIN_BEAT if stage == Stage.RAIN else 1.0)
		Stage.SPEW:
			if _stage_t <= 0.0:
				_winded()
		Stage.CALL:
			if _stage_t <= 0.0:
				_spawn_frogs()
				_idle(0.4)   # the frogs are yours to answer already
		Stage.FLOOD:
			_tick_flood(delta)
		Stage.HAUL:
			if not _haul_fell and _stage_t <= FALL_TIME:
				_haul_fell = true
				if is_instance_valid(_tongue_pillar):
					_tongue_pillar.fall_toward(global_position, FALL_TIME)
			if _stage_t <= 0.0:
				_crush()
		Stage.BITE:
			if _stage_t <= 0.0:
				_bite()
		Stage.DIVE:
			if _stage_t <= 0.0:
				_go_under()
		Stage.HUNT:
			_stalk(delta)
		Stage.BREACH:
			global_position = global_position.move_toward(land_point, delta * 6.0)
			_tick_wake(delta)
			if _stage_t <= 0.0:
				_erupt()
		Stage.ERUPT:
			if _stage_t <= 0.0:
				_erupt_lands()
		Stage.FEAST:
			_tick_feast()
		Stage.AIM:
			if _stage_t <= 0.0:
				_gm_lash()
		Stage.LASH:
			_drag_step(delta)
			if _stage_t <= 0.0:
				if global_position.distance_to(target.global_position) <= BITE_REACH and not target.is_dead():
					_aim_bite()   # she reeled you in to eat you: its full tell
				else:
					_idle(1.0)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


## Back to waiting: the next move comes after `share` of the phase's gap (Hard and up shorten it).
func _idle(share: float) -> void:
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("gm_ready", -1.0)


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


## The model rides the leap's arc (the body sits on the ground point; only the height changes).
func _tick_air(delta: float) -> void:
	match stage:
		Stage.LEAP:
			pass
		Stage.DIVE:
			var d := clampf(1.0 - _stage_t / DIVE_TIME, 0.0, 1.0)
			_air = -UNDER * d * d
		Stage.HUNT, Stage.BREACH:
			_air = -UNDER
		Stage.ERUPT:
			var e := clampf(1.0 - _stage_t / ERUPT_TIME, 0.0, 1.0)
			_air = lerpf(-UNDER, ERUPT_HOP, e / 0.45) if e < 0.45 else ERUPT_HOP * (1.0 - pow((e - 0.45) / 0.55, 2.0))
		_:
			_air = move_toward(_air, 0.0, delta * 20.0)
	body_mesh.position.y = _body_y + _air


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	return Vector3(clampf(p.x, center.x - ARENA_HALF + margin, center.x + ARENA_HALF - margin), 0.0,
		clampf(p.z, center.z - ARENA_HALF + margin, center.z + ARENA_HALF - margin))


## A landing point: where you stand, inside the arena, no further than LEAP_MAX, off the pillars.
func leap_target(p: Vector3) -> Vector3:
	var from := Vector3(global_position.x, 0, global_position.z)
	var to := Vector3(p.x, 0, p.z) - from
	if to.length() > LEAP_MAX:
		to = to.normalized() * LEAP_MAX
	return _clear_spot(from + to)


## `p` moved inside the arena and clear of the pillars that still stand.
func _clear_spot(p: Vector3) -> Vector3:
	var land := _clamp_in_arena(p, WALL_MARGIN)
	for pp in _standing_points():
		var off: Vector3 = land - pp
		off.y = 0.0
		var need := PILLAR_SIZE.x * 0.75 + float(SliceContent.enemy_data(kind).radius)
		if off.length() < need:
			land = pp + (off.normalized() if off.length() > 0.05 else (center - pp).normalized()) * need
	return _clamp_in_arena(land, WALL_MARGIN)


func _next_move() -> void:
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var list: Array = ROTATION[phase]
	if twist == &"borrow" and phase < 3:
		list = list + ["roots"]   # Borrowed fury: the Rot Tide's root lines, same tell
	var move: String = list[_move_index % list.size()]
	_move_index += 1
	if move == "spiral" and _rain_t > 0.0:   # never the spiral inside the rain
		move = "leap"
	var dist := global_position.distance_to(target.global_position)
	# Hug her and the tongue is a bite; stand off and the bite is a tongue.
	if move == "tongue" and dist < TONGUE_MIN:
		move = "bite"
	elif move == "bite" and dist > BITE_REACH:
		move = "tongue"
	match move:
		"leap": _croak()
		"tongue": _aim_tongue()
		"rain": _rain()
		"roots": _root_slam()
		"flood": _begin_flood()
		"bite": _aim_bite()
		"hunt": _begin_hunt()
		"fans": _spew_fans()
		"rings": _spew_rings()
		"spiral": _spew_spiral()


func _check_phase() -> void:
	if phase >= MAX_PHASE:
		return
	if hp / max_hp > PHASE_HP[phase]:
		return
	if stage in [Stage.LEAP, Stage.CROAK, Stage.AIM, Stage.LASH, Stage.FLOOD, Stage.HAUL,
			Stage.DIVE, Stage.HUNT, Stage.BREACH, Stage.ERUPT, Stage.SPEW]:
		return   # finish the move in hand, then roar
	phase += 1
	_move_index = 0
	_chain = false
	_chain_n = 0
	_hunts_left = 0
	pressure.phase_began()
	if phase <= 2:
		_set_mere(phase)
	else:
		_raise_tide()
	_spread_gloom()
	_spore_t = SPORE_FIRST
	_roar()
	phase_changed.emit(phase)


func _roar() -> void:
	_drag = {}
	_enter(Stage.ROAR, ROAR_TIME)
	animate("gm_roar", ROAR_TIME)
	if not is_inside_tree():
		return
	Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 6.0, 0.45)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	for i in 3:   # the roar seen: rings of it run out across the mud
		WaveRing.pulse(get_parent(), global_position, 2.0 + i, 9.0 + i * 4.0, 0.7 + i * 0.25, Color(0.7, 0.9, 0.45), 0.5)
	WaterSplash.splash(get_parent(), global_position, 4.5, WaterSplash.MUD)
	for p in _players_where(func(p): return p.global_position.distance_to(global_position) < ROAR_PUSH):
		var away: Vector3 = p.global_position - global_position
		away.y = 0.0
		if p.has_method("shove"):
			p.shove(away.normalized() * 9.0)


# --- The leap and the flop -----------------------------------------------------------------

## Croak and swell (the held tell) while a red shadow fills where you stand; the circle fills as
## she lands, so the whole warning is CROAK_TELL + LEAP_TIME.
func _croak(at = null) -> void:
	land_point = leap_target(target.global_position) if at == null else at
	_aim_at = _aim()
	var d := land_point - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), 1.0, 1000.0)
	_enter(Stage.CROAK, CROAK_TELL)
	animate("gm_swell", CROAK_TELL)
	if is_inside_tree():
		AttackTelegraph.circle(get_parent(), land_point, FLOP_RADIUS, CROAK_TELL + LEAP_TIME)
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 2.0, 0.6)


func _take_off() -> void:
	leaps += 1
	_leap_from = Vector3(global_position.x, 0, global_position.z)
	_enter(Stage.LEAP, LEAP_TIME)
	animate("gm_leap", LEAP_TIME)
	_leave_reach()
	if is_inside_tree():
		Sfx.play("toad_flop", global_position, 0.0, 0.8)
		WaterSplash.splash(get_parent(), global_position, 2.6, WaterSplash.MUD)


## Up in the air or down in the mud: no target, no body. `_come_back` undoes it.
func _leave_reach() -> void:
	if not _in_group:
		return
	remove_from_group("enemies")
	_in_group = false
	_layer_saved = collision_layer
	collision_layer = 0


func _come_back() -> void:
	if _in_group:
		return
	_pass_through()   # before she is solid again
	collision_layer = _layer_saved
	add_to_group("enemies")
	_in_group = true


## The belly-flop: everyone in the shadow is hit (unblockable), whoever is under her is pushed
## clear, a toxic pool spreads, and she sinks to the hips: the opening.
func _flop() -> void:
	global_position = Vector3(land_point.x, 0.0, land_point.z)
	_air = 0.0
	_come_back()
	# The frenzy: every flop but the last heaves straight back up and she croaks again.
	var flooding := _flood_next
	_flood_next = false
	var chained := not flooding and _chain_n + 1 < int(LEAPS[phase])
	_chain_n = _chain_n + 1 if chained else 0
	if flooding:
		_enter(Stage.FLOOD, FLOOD_WARN + FLOOD_BEAT * FLOOD_BEATS + 1.0)
		animate("gm_roar", FLOOD_WARN)
		_start_flood()
	elif chained:
		_chain = true
		double_leaps += 1
		_enter(Stage.RISE, CHAIN_PAUSE)
		animate("gm_flop", CHAIN_PAUSE)
	else:
		_settle(Tuning.MATRIARCH_SUNK[phase])
	if not is_inside_tree():
		return
	var c := land_point
	var caught := _hit_players(func(p, m): return AttackTelegraph.point_in_circle(p, c, FLOP_RADIUS, m),
		_physical(BLOWS.flop), _aim_at)
	_push_clear(c)
	if not flooding:
		_send_waves(c, FLOP_RADIUS, 1 if chained else int(WAVES[phase]), caught)
	get_tree().call_group("camera_rig", "add_trauma", 0.55)
	Sfx.play("toad_flop", c + Vector3(0, 0.3, 0), 4.0, 0.6)
	WaterSplash.splash(get_parent(), c, FLOP_RADIUS, WaterSplash.MUD)
	_gm_pool(c, POOL_RADIUS_BROKEN if sac_broken else POOL_RADIUS)
	if not chained and not flooding:
		popup_text("Sunk!", Color(0.55, 0.75, 1.0))


## To the hips in the mud for `seconds`: the opening. It ends a move.
func _settle(seconds: float) -> void:
	_sunk_len = seconds
	_enter(Stage.SUNK, seconds)
	sinks += 1
	animate("gm_flop", FLOP_ANIM)
	pressure.move_done()


## How far from her middle a player is clear of her body.
func _clear_radius() -> float:
	return float(SliceContent.enemy_data(kind).radius) + 0.6


## Whoever is under her body is pushed out from it.
func _push_clear(c: Vector3) -> void:
	for pc in _players_where(func(p): return p.global_position.distance_to(c) < _clear_radius()):
		_push_from(pc, c)


func _push_from(pc: Node3D, c: Vector3) -> void:
	var away: Vector3 = pc.global_position - c
	away.y = 0.0
	if pc.has_method("shove"):
		pc.shove((away.normalized() if away.length() > 0.05 else Vector3.BACK) * 10.0)


## Step 456: she turns solid in one tick, and a shove takes several. A body on top of a player was resolved straight down, through
## the arena's floor. So whoever is under her passes through her until the shove has them clear.
func _pass_through() -> void:
	if not is_inside_tree():
		return
	for p in get_tree().get_nodes_in_group("players"):
		if p is PhysicsBody3D and p not in _passing and _flat_gap(p) < _clear_radius():
			_passing.append(p)
			add_collision_exception_with(p)


func _tick_passing() -> void:
	for p in _passing.duplicate():
		if not is_instance_valid(p):
			_passing.erase(p)
		elif _flat_gap(p) >= _clear_radius():
			_passing.erase(p)
			remove_collision_exception_with(p)
		elif _in_group and not p.is_dead():
			_push_from(p, global_position)


func _flat_gap(p: Node3D) -> float:
	return Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()


# --- The mudwave (step 391) -------------------------------------------------------------------

## `spared`: whoever the blow that made it already hit (the first wave passes them by: one mistake, one hit).
func _send_waves(c: Vector3, r0: float, count: int, spared: Array = [], out_to: float = 0.0) -> void:
	for i in count:
		waves_sent += 1
		var w := {"c": Vector3(c.x, 0.0, c.z), "t": -WAVE_SWELL - WAVE_GAP * i, "r": r0, "r0": r0, "reach": out_to if out_to > 0.0 else float(WAVE_REACH[phase]),
			"hit": {}, "node": null}
		if i == 0:
			for p in spared:
				w.hit[p.get_instance_id()] = true
		_waves.append(w)


func _tick_waves(delta: float) -> void:
	if _waves.is_empty():
		return
	for w in _waves:
		w.t += delta
		if w.t < -WAVE_SWELL or not is_inside_tree():
			continue
		if w.node == null:
			w.node = WaveRing.make(Color(0.45, 0.4, 0.2), GroundFx.DANGER, WAVE_WIDTH * 0.5, WAVE_HEIGHT * 1.5)
			get_parent().add_child(w.node)
			w.node.global_position = w.c + Vector3(0, 0.04, 0)
			Sfx.play("toxic_bubble", w.c, 0.0, 0.5)
		if w.t < 0.0:
			w.node.pose(w.r0, 0.25 + 0.6 * (1.0 + w.t / WAVE_SWELL))   # heaping up: the tell
			continue
		w.r = float(w.r0) + WAVE_SPEED * float(w.t)
		w.node.pose(w.r, clampf((float(w.reach) - float(w.r)) / 1.5, 0.0, 1.0))
		for p in _players_where(func(q): return not w.hit.has(q.get_instance_id()) and wave_hits_at(w, q.global_position, q.telegraph_margin())):
			w.hit[p.get_instance_id()] = true
			wave_hits += 1
			_deal(p, _physical(BLOWS.wave).call(p), false)
	for w in _waves:
		if w.t >= 0.0 and w.r >= w.reach and w.node != null:
			w.node.queue_free()
	_waves = _waves.filter(func(w): return w.t < 0.0 or w.r < w.reach)


## Whether a running wave catches feet at `p`: inside the band drawn, below its crest.
func wave_hits_at(w: Dictionary, p: Vector3, margin: float = 0.0) -> bool:
	if w.t < 0.0 or w.r >= w.reach or p.y >= WAVE_HEIGHT:
		return false
	return absf(Vector2(p.x - w.c.x, p.z - w.c.z).length() - float(w.r)) <= WAVE_WIDTH * 0.5 + margin


func _free_waves() -> void:
	for w in _waves:
		if is_instance_valid(w.node):
			w.node.queue_free()
	_waves.clear()


# --- The gloom (step 577) -----------------------------------------------------------------------

## One node for all her pools, and the ember blooms that light them: made as she comes, freed by clear_arena.
func _make_gloom() -> void:
	if get_parent() == null or is_instance_valid(gloom):
		return
	gloom = GloomPool.lay(center, ARENA_HALF, mode)
	gloom.on_blaze = _on_blaze
	gloom.on_tide_lit = _on_tide_lit
	_spread_gloom()
	_add_piece(gloom, 0.25)
	shots = GloamShots.new()
	shots.half = ARENA_HALF
	shots.pillars = _standing_points
	shots.pillar_half = PILLAR_SIZE.x * 0.5
	shots.on_hit = _shot_lands
	shots.position = Vector3(center.x, 0.0, center.z)
	_add_piece(shots, 0.15)
	for i in EMBERS.size():
		var e := EmberBloom.plant(center + EMBERS[i], gloom)
		embers.append(e)
		_add_piece(e, 0.35 + 0.1 * i)


## How far it spreads, by phase.
func _spread_gloom() -> void:
	if is_instance_valid(gloom):
		gloom.cap = int(Tuning.MATRIARCH_GLOOM_CAP[phase])
		gloom.reach = float(Tuning.MATRIARCH_GLOOM_REACH[phase])
		gloom.creep = Tuning.MATRIARCH_GLOOM_CREEP


## Gloom falls at `at`. `push_out`: at the cap the oldest pool dries up for it (a flop's); otherwise nothing is left (a glob's, a drop's).
func _gm_pool(at: Vector3, radius: float, life: float = Tuning.MATRIARCH_GLOOM_LIFE, push_out: bool = true) -> int:
	if not is_instance_valid(gloom):
		return 0
	var first := gloom.fed == 0
	var id := gloom.feed(at, radius, life, push_out)
	if first and id > 0:
		gloom_shown.emit()
	return id


## A pool goes up. Everyone in it burns, once a blaze however many of its pools they stand in: a player no more than a flashfire takes, her
## brood half its HP, and her a share for every pool that was joined to it (`receive` adds the opening's own multiplier and the gauge).
func _on_blaze(at: Vector3, radius: float, blaze: Dictionary) -> void:
	if is_dead() or not is_inside_tree():
		return
	for p in _players_where(func(q): return AttackTelegraph.point_in_circle(q.global_position, at, radius, q.telegraph_margin())):
		if blaze.hit.has(p.get_instance_id()) or p.global_position.y > at.y + 1.6:
			continue
		blaze.hit[p.get_instance_id()] = true
		p.receive(GroupTactics.blast_hit(p, DamageCalc.roll(rng, DamageCalc.unblockable(stats.strength * dmg_mult * BLOWS.blaze, p.stats.spirit,
			p.stats.get_res(Enums.Element.FIRE)), false), "Flashfire"))
	for e in _live_frogs() + brood:
		if is_instance_valid(e) and not e.is_dead() and not blaze.hit.has(e.get_instance_id()) \
				and AttackTelegraph.point_in_circle(e.global_position, at, radius, e.telegraph_margin()):
			blaze.hit[e.get_instance_id()] = true
			e.receive({"damage": maxi(roundi(e.max_hp * Tuning.MATRIARCH_BLAZE_BROOD), 1), "crit": false, "by": "Flashfire"})
	if out_of_reach() or blaze.hit.has(get_instance_id()) or not AttackTelegraph.point_in_circle(global_position, at, radius, _clear_radius() * 0.6):
		return
	blaze.hit[get_instance_id()] = true
	gloom_burns += 1
	var share := minf(Tuning.MATRIARCH_BLAZE_SHARE * int(blaze.pools), Tuning.MATRIARCH_BLAZE_MOST)
	var hp0 := hp
	receive({"damage": maxi(roundi(max_hp * share), 1), "crit": false, "by": "Flashfire"})
	gloom_dealt += maxf(hp0 - hp, 0.0)
	burned_now.emit(int(blaze.pools))
	popup_text("SCORCHED!" if int(blaze.pools) < 3 else "THE GLOOM BURNS HER!", Color(1.0, 0.72, 0.3))


## Fire ran back along a strand to the tide: that side burns off for a while.
func _on_tide_lit(side: int) -> void:
	if side >= tide.size() or not is_instance_valid(tide[side]) or not tide[side].active:
		return
	tide_burns += 1
	_tide_out[side] = Tuning.MATRIARCH_TIDE_BURN
	tide[side].set_active(false)
	gloom.tide_up[side] = false
	if is_inside_tree():
		popup_text("The %s tide burns off!" % TIDE_SIDES[side], Color(0.6, 0.85, 1.0))
		Sfx.play("steam_hiss", tide[side].global_position + Vector3(0, 0.4, 0), 2.0)


## Burned-off sides of the tide come back, unless their valve was turned meanwhile.
func _tick_tide(delta: float) -> void:
	for side in _tide_out.keys():
		_tide_out[side] -= delta
		if _tide_out[side] > 0.0:
			continue
		_tide_out.erase(side)
		if side < tide.size() and is_instance_valid(tide[side]) and not arena_valves[side].is_turned:
			tide[side].set_active(true)
			if is_instance_valid(gloom):
				gloom.raise_tide(side)


# --- The venom weave (step 711) -----------------------------------------------------------------

func _shot_lands(p: Combatant, mult: float, _volley: int, _at: Vector3) -> void:
	if not is_dead():
		_deal(p, _physical(BLOWS.shot * mult).call(p), false, true, "shot")


func _can_shoot() -> bool:
	return is_instance_valid(shots) and shots.is_inside_tree() and not is_dead()


## A ring's or an arm's shot: out from her along `angle`.
func _out(angle: float) -> Array:
	var d := Vector2(sin(angle), cos(angle))
	return [Vector3(global_position.x + d.x * SHOT_FROM, 0.0, global_position.z + d.y * SHOT_FROM), d]


func _angle_to(p: Vector3) -> float:
	return atan2(p.x - global_position.x, p.z - global_position.z)


## The angles of a ring: every slot but the gaps', evenly round.
static func ring_angles(turn: float, gap: int) -> Array:
	var out := []
	var every := RING_SLOTS / RING_GAPS
	for i in RING_SLOTS:
		if i % every >= gap:
			out.append(turn + TAU * i / RING_SLOTS)
	return out


## The angles of a fan at `aim`: five with one at you, or four with you between two.
static func fan_angles(aim: float, between: bool) -> Array:
	return ([-1.5, -0.5, 0.5, 1.5] if between else [-2.0, -1.0, 0.0, 1.0, 2.0]).map(func(k): return aim + FAN_STEP * k)


## The slots (of `n`) a row of the rain fills: the lanes start at `first` and lie evenly.
static func rain_slots(n: int, first: int) -> Array:
	var every := n / RAIN_LANES
	return range(n).filter(func(i): return posmod(i - first, every) >= RAIN_LANE or posmod(i - first, n) >= every * RAIN_LANES)


func _fan(between: bool, cast: int) -> void:
	if not _can_shoot() or not is_instance_valid(target):
		return
	shots.volley(fan_angles(_angle_to(target.global_position), between).map(_out), FAN_SPEED, FAN_BUD, 0.0, cast)


## How a ring is turned so that one of its shots comes at you: a gap is never where you stand, and never more than two shots away.
func _at_you(gap: int) -> float:
	var you := _angle_to(target.global_position) if is_instance_valid(target) else 0.0
	return you - TAU * rng.randi_range(gap, RING_SLOTS / RING_GAPS - 1) / RING_SLOTS


func _ring(turn: float, wait: float, cast: int) -> void:
	shots.volley(ring_angles(turn, RING_GAP[phase]).map(_out), RING_SPEED, RING_BUD, wait, cast)


## A light one, between two of her moves: a fan at you, then a ring, by turns.
func _weave() -> void:
	_weave_t = SpireLeviathan.mode_gap(WEAVE_CD[phase], mode)
	if not _can_shoot() or not is_instance_valid(target) or shots.alive() > GloamShots.CAP - WEAVE_ROOM or _marked(target) > 1:
		return
	_weave_n += 1
	if _weave_n % 2 == 1:
		fans += 1
		_fan(false, shots.begin_cast())
	else:
		rings += 1
		_ring(_at_you(RING_GAP[phase]), 0.0, shots.begin_cast())


## Red marks this player stands in.
func _marked(p: Combatant) -> int:
	return get_tree().get_nodes_in_group(AttackTelegraph.GROUP).filter(func(t): return t is AttackTelegraph and t.is_danger() \
		and AttackTelegraph.inside(t.outline(), p.global_position, 0.0)).size()


func _tick_weave(delta: float) -> void:
	_rain_t = maxf(_rain_t - delta, 0.0)
	for c in _cues:
		c[0] -= delta
	while not _cues.is_empty() and _cues[0][0] <= 0.0:
		(_cues.pop_front()[1] as Callable).call()
	if not _can_shoot() or hard != null and hard.running():
		return
	if is_open():
		_leak_t -= delta * (Tuning.BOSS_TOPPLE_PACE if stage in [Stage.TOPPLED, Stage.CRUSHED] else 1.0)
		if _leak_t <= 0.0:
			_leak_t = SpireLeviathan.mode_gap(LEAK_CD[phase], mode)
			if shots.alive() <= GloamShots.CAP - WEAVE_ROOM and _rain_t <= 0.0:
				leaks += 1
				_ring(_at_you(RING_GAP[phase]), 0.0, shots.begin_cast())
	else:
		_leak_t = LEAK_FIRST
	_weave_t -= delta
	if _weave_t <= 0.0 and _rain_t <= 0.0 and stage in [Stage.IDLE, Stage.RISE, Stage.FEAST, Stage.CALL, Stage.CROAK, Stage.ROOTS] and not _flood_next:
		_weave()
	if phase < 2 or stage in [Stage.ROAR, Stage.FLOOD, Stage.SPEW] or _flood_next:
		return
	_seep_t -= delta * (Tuning.BOSS_TOPPLE_PACE if stage in [Stage.TOPPLED, Stage.CRUSHED] else 1.0)
	if _seep_t <= 0.0 and _rain_t <= 0.0:
		_seep_t = SpireLeviathan.mode_gap(SEEP_CD[phase], mode)
		_seep()


## Her gloom spits at you: three slow shots from each of the nearest pools. A floor burned clean is a quiet one.
func _seep() -> void:
	if not is_instance_valid(gloom) or not is_instance_valid(target) or shots.alive() > GloamShots.CAP - WEAVE_ROOM:
		return
	var you := target.global_position
	var near: Array = gloom.live().map(func(q): return gloom.world(q.p)).filter(func(w): return Vector2(w.x - you.x, w.z - you.z).length() > SEEP_NEAR \
		and Vector2(w.x - you.x, w.z - you.z).length() < SEEP_FAR)
	if near.is_empty():
		return
	near.sort_custom(func(a, b): return a.distance_squared_to(you) < b.distance_squared_to(you))
	seeps += 1
	var out := []
	for w in near.slice(0, SEEP_POOLS):
		var a := atan2(you.x - w.x, you.z - w.z)
		for k in [-1.0, 0.0, 1.0]:
			var d := Vector2(sin(a + k * 0.5), cos(a + k * 0.5))
			out.append([Vector3(w.x + d.x * 0.6, 0.0, w.z + d.y * 0.6), d])
	shots.volley(out, SEEP_SPEED, SEEP_BUD, 0.0, shots.begin_cast())


## She stands and pours it out for `seconds`, then she is winded.
func _spew(seconds: float, clip: String) -> void:
	_enter(Stage.SPEW, seconds)
	animate(clip, seconds)
	if is_inside_tree():
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 3.0, 0.8)


func _spew_fans() -> void:
	fans += 1
	var n := int(FANS[phase])
	_spew(FAN_BUD + FAN_BEAT * (n - 1) + 0.3, "gm_aim")
	if not _can_shoot():
		return
	var cast := shots.begin_cast()
	for i in n:
		_cues.append([FAN_BEAT * i, _fan.bind(i % 2 == 1, cast)])


func _spew_rings() -> void:
	rings += 1
	var n := int(RINGS[phase])
	_spew(RING_BUD + RING_BEAT * (n - 1) + 0.3, "gm_swell")
	if not _can_shoot():
		return
	var cast := shots.begin_cast()
	var turn := _at_you(RING_GAP[phase])
	for i in n:   # the next ring's gaps are half a gap's distance on: one way or the other, never where you stand
		_ring(turn + TAU / RING_GAPS * 0.5 * i, RING_BEAT * i, cast)


func _spew_spiral() -> void:
	spirals += 1
	var secs := float(SPIRAL_TIME[phase])
	_spew(SPIRAL_BUD + secs, "gm_rain")
	if not _can_shoot():
		return
	var cast := shots.begin_cast()
	var arms := int(SPIRAL_ARMS[phase])
	var spin := 1.0 if rng.randf() < 0.5 else -1.0
	var a := _angle_to(target.global_position) + PI / arms if is_instance_valid(target) else 0.0   # you start midway between two arms
	var t := 0.0
	while t <= secs:
		shots.volley(range(arms).map(func(k): return _out(a + TAU * k / arms)), SPIRAL_SPEED, SPIRAL_BUD, t, cast)
		if phase >= 3 and t >= secs * 0.5:
			a -= SPIRAL_TURN * SPIRAL_BEAT * spin
		else:
			a += SPIRAL_TURN * SPIRAL_BEAT * spin
		t += SPIRAL_BEAT


## It is all out of her: a short opening.
func _winded() -> void:
	pressure.move_done()
	lodges += 1
	_stuck_text = "WINDED"
	_enter(Stage.LODGED, WINDED[phase])
	animate("gm_lodged", WINDED[phase])
	if is_inside_tree():
		popup_text("Winded!", Color(0.55, 0.75, 1.0))


func _stop_spewing() -> void:
	_cues.clear()
	_rain_t = 0.0
	if is_instance_valid(shots):
		shots.hush()


# --- The tongue -----------------------------------------------------------------------------

## How far the tongue reaches toward `dir`: TONGUE_LENGTH, cut short by the first pillar or wall.
func tongue_reach(dir: Vector3) -> float:
	var from := global_position + Vector3(0, 1.0, 0)
	var wall := _wall_ahead(from, dir, TONGUE_LENGTH) if is_inside_tree() else {}
	if wall.is_empty():
		return TONGUE_LENGTH
	var w: Vector3 = wall.position
	return maxf(Vector2(w.x - from.x, w.z - from.z).length() - 0.2, 1.0)


## She rears and gapes (the held tell) while a red lane fills toward you.
func _aim_tongue() -> void:
	var d := target.global_position - global_position
	d.y = 0.0
	tongue_dir = d.normalized() if d.length() > 0.01 else forward()
	face(tongue_dir, 1.0, 1000.0)
	tongue_len = tongue_reach(tongue_dir)
	_tongue_pillar = pillar_in_lane(tongue_dir)
	_aim_at = _aim()
	_enter(Stage.AIM, TONGUE_TELL)
	animate("gm_aim", TONGUE_TELL)
	if is_inside_tree():
		AttackTelegraph.line(get_parent(), global_position, tongue_dir, tongue_len, TONGUE_WIDTH, TONGUE_TELL)
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 0.0, 0.75)


## The lash: whoever is in the lane is hit and dragged in; nobody, and the tongue lodges.
func _gm_lash() -> void:
	var start := global_position
	var dir := tongue_dir
	var length := tongue_len
	var caught := _players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, start, dir, length,
		TONGUE_WIDTH, p.telegraph_margin()))
	if is_inside_tree():
		Sfx.play("toad_tongue", start + Vector3(0, 1.5, 0), 2.0, 0.7)
	pressure.move_done()
	if caught.is_empty() and is_instance_valid(_tongue_pillar) and _tongue_pillar.standing:
		_haul()
		return
	if caught.is_empty():
		lodges += 1
		_stuck_text = "TONGUE STUCK"
		_stick_out(start + dir * length + Vector3(0, 0.25, 0), 0.25)
		_enter(Stage.LODGED, Tuning.MATRIARCH_LODGED)
		animate("gm_lodged", Tuning.MATRIARCH_LODGED)
		if _aim_at != null and AttackTelegraph.point_in_line(_aim_at, start, dir, length, TONGUE_WIDTH, 0.0):
			_report_miss(_physical(BLOWS.lash).call(target), true, false)
		if is_inside_tree():
			popup_text("Tongue stuck!", Color(0.55, 0.75, 1.0))
		return
	lashes += 1
	for pc in caught:
		_deal(pc, _physical(BLOWS.lash).call(pc), false)
	_enter(Stage.LASH, PULL_TIME)
	animate("gm_lash", PULL_TIME / EnemyMoves.CONTACT["gm_lash"] * 0.5)
	_drag = {"who": caught, "left": PULL_TIME}
	_stick_out(caught[0].global_position + Vector3(0, 0.8, 0), 0.0, caught[0])


func _drag_step(delta: float) -> void:
	if _drag.is_empty():
		return
	_drag.left -= delta
	for pc in _drag.who:
		if not is_instance_valid(pc) or pc.is_dead() or not pc.has_method("shove"):
			continue
		var d: Vector3 = global_position - pc.global_position
		d.y = 0.0
		if d.length() > PULL_STOP:
			pc.shove(d.normalized() * PULL_SPEED)
	if _drag.left <= 0.0:
		_drag = {}


# --- The Bloom: poison rain and the spore waves ------------------------------------------------

## The sac pumps (the held tell) and the venom drives in from the wall farthest from you, row after row: each has lanes, and the next row's lie a step
## to one side. A standing pillar keeps off what comes after it. With the sac burst only two rows come.
func _rain() -> void:
	rains += 1
	pressure.move_done()
	_enter(Stage.RAIN, RAIN_TELL + 0.4)
	animate("gm_rain", RAIN_TELL + 0.4)
	if not _can_shoot():
		return
	Sfx.play("toxic_bubble", global_position + Vector3(0, 2.6, 0), 3.0, 0.6)
	var off := target.global_position - center
	var way := Vector2(signf(off.x), 0) if absf(off.x) > absf(off.z) else Vector2(0, signf(off.z))
	if way == Vector2.ZERO:
		way = Vector2(0, 1)
	var side := Vector2(way.y, -way.x)
	var n := int(ARENA_HALF * 2.0 / RAIN_SLOT)
	var first := rng.randi_range(0, n - 1)
	var shift := RAIN_SHIFT if rng.randf() < 0.5 else -RAIN_SHIFT
	var cast := shots.begin_cast()
	var rows := RAIN_ROWS_BURST if sac_broken else int(RAIN_ROWS[phase])
	_rain_t = RAIN_TELL + RAIN_ROW_BEAT * (rows - 1) + ARENA_HALF * 2.0 / RAIN_SPEED
	for row in rows:
		var from := -way * (ARENA_HALF - 0.4)
		shots.volley(rain_slots(n, posmod(first + shift * row, n)).map(func(i):
			var o: Vector2 = from + side * ((i - (n - 1) * 0.5 + 0.5 * (row % 2)) * RAIN_SLOT)   # half a slot over: no line is safe from every row
			return [center + Vector3(o.x, 0.0, o.y), way]), RAIN_SPEED, RAIN_TELL, RAIN_ROW_BEAT * row, cast)


## The Bloom's spore blooms: every SPORE_CD s one set of four island points shows a red circle for
## SPORE_WARN s, then bursts into a spore cloud (poison). The sets take turns.
func _tick_spores(delta: float) -> void:
	if phase < 2 or not is_inside_tree() or stage == Stage.FLOOD or _flood_next:
		return
	_spore_t -= delta
	if _spore_t > 0.0:
		return
	_spore_t = SPORE_CD
	spore_waves += 1
	var pts := spore_points(center)
	for i in range(_spore_set, pts.size(), 2):
		var t := AttackTelegraph.circle(get_parent(), pts[i], SPORE_RADIUS, SPORE_WARN)
		t.landed.connect(func(c, r):
			if not is_inside_tree() or is_dead():
				return
			var h := FloorHazard.spore_cloud(c, r, mode)
			get_parent().add_child(h)
			_venom.append(h)
			_gm_pool(c, SEED_RADIUS, Tuning.MATRIARCH_GLOOM_LIFE_SMALL, false))
	_spore_set = 1 - _spore_set


## The mere: a band of wading water (mire) along the walls, wider in the Bloom (it rises a ring).
func _set_mere(p: int) -> void:
	for h in _mere:
		if is_instance_valid(h):
			h.queue_free()
	_mere.clear()
	var depth: float = MERE_EDGE[p]
	if depth <= 0.0 or get_parent() == null:
		return
	var span := ARENA_HALF * 2.0
	var edge := ARENA_HALF - depth * 0.5
	for spec in [[Vector3(0, 0, -edge), Vector2(span, depth)], [Vector3(0, 0, edge), Vector2(span, depth)],
			[Vector3(-edge, 0, 0), Vector2(depth, span - depth * 2.0)],
			[Vector3(edge, 0, 0), Vector2(depth, span - depth * 2.0)]]:
		var h := FloorHazard.make(FloorHazard.Kind.MIRE, center + spec[0], spec[1], 0.0, mode)
		_add_piece(h, 0.05 * _mere.size())
		_mere.append(h)
	if p > 1 and is_inside_tree():
		popup_text("The mere rises!", Color(0.6, 0.85, 1.0))


# --- The Rot Tide: the tide, its valves and the root lines (step 157) ----------------------------

## The rect (centre offset, size) of one side's tide band: north/south run the full width, west/east
## fit between them.
static func tide_rect(side: int) -> Array:
	var span := ARENA_HALF * 2.0
	var edge := ARENA_HALF - TIDE_DEPTH * 0.5
	match side:
		0: return [Vector3(0, 0, -edge), Vector2(span, TIDE_DEPTH)]
		1: return [Vector3(0, 0, edge), Vector2(span, TIDE_DEPTH)]
		2: return [Vector3(-edge, 0, 0), Vector2(TIDE_DEPTH, span - TIDE_DEPTH * 2.0)]
	return [Vector3(edge, 0, 0), Vector2(TIDE_DEPTH, span - TIDE_DEPTH * 2.0)]


## Where side `side`'s valve stands: mid-side, on the dry floor just inside the tide's edge (reached
## without wading; between two pillars).
static func valve_point(c: Vector3, side: int) -> Vector3:
	var d := ARENA_HALF - TIDE_DEPTH - VALVE_INSET
	return c + [Vector3(0, 0, -d), Vector3(0, 0, d), Vector3(-d, 0, 0), Vector3(d, 0, 0)][side]


static func tide_tag(side: int) -> StringName:
	return StringName("gm_tide_%s" % TIDE_SIDES[side])


## The tide rises: a toxic band on each side (it bubbles up as you wade in, the warning, then
## poisons while you stand in it) over the Bloom's mire, and a valve on each side's dry edge.
func _raise_tide() -> void:
	if get_parent() == null:
		return
	for side in 4:
		var r := tide_rect(side)
		var h := FloorHazard.make(FloorHazard.Kind.TOXIC, center + r[0], r[1], 0.0, mode)
		h.tag = tide_tag(side)
		_add_piece(h, 0.05 * side)
		tide.append(h)
		var v := Valve.new()
		v.valve_name = "%s tide valve" % TIDE_SIDES[side]
		v.group = &"gm_tide"
		var tags: Array[StringName] = [tide_tag(side)]
		v.hazard_tags = tags
		v.position = valve_point(center, side)
		_add_piece(v, 0.05 * side + 0.02)
		v.turned.connect(_on_valve_turned.bind(side))
		arena_valves.append(v)
	if is_instance_valid(gloom):   # it feeds the gloom from here on, and the valves keep clear ground
		gloom.keep_off = range(4).map(func(i): return [Vector2(valve_point(Vector3.ZERO, i).x, valve_point(Vector3.ZERO, i).z), VALVE_CLEAR])
		gloom.tide_edge = ARENA_HALF - TIDE_DEPTH
		for side in 4:
			gloom.raise_tide(side)
	if is_inside_tree():
		popup_text("The rot tide rises!", Color(0.6, 0.85, 1.0))


## Adds an arena piece: deferred inside a physics step (the tree is flushing queries), at once
## otherwise (tests, tools).
## `wait` (s, in the fight only): a phase's pieces come one after another, not all in one frame (step 577).
func _add_piece(n: Node, wait: float = 0.0) -> void:
	if Engine.is_in_physics_frame() and wait > 0.0:
		var ref: WeakRef = weakref(n)   # the fight may be over by then
		get_tree().create_timer(wait, false).timeout.connect(func():
			var piece: Node = ref.get_ref()
			if piece != null and not piece.is_queued_for_deletion() and is_inside_tree():
				get_parent().add_child(piece))
	elif Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(n)
	else:
		get_parent().add_child(n)


func _on_valve_turned(_v: Valve, side: int) -> void:
	tide_drained += 1
	_tide_out.erase(side)
	if is_instance_valid(gloom):
		gloom.drain_side(side, 3.0)
	if is_inside_tree() and not is_dead():
		popup_text("The %s tide drains!" % TIDE_SIDES[side], Color(0.6, 0.85, 1.0))


## True when `p` stands in a side's tide that no valve has drained yet.
func in_tide(p: Vector3) -> bool:
	for h in tide:
		if is_instance_valid(h) and h.active and h.covers(p):
			return true
	return false


# --- The Bog Flood (her own move; the lily pads) ------------------------------------------------

## Where pad `i` of the ring stands (world), round the arena's middle.
static func flood_pad_point(c: Vector3, i: int) -> Vector3:
	var a := FLOOD_START_ANGLE + TAU * i / float(FLOOD_PADS_N)
	return c + Vector3(sin(a) * FLOOD_RING, FLOOD_PAD_RISE, cos(a) * FLOOD_RING)


const FLOOD_PADS_N := 6


## Which pads of the ring are up on `beat` (0-based; the patterns turn round the ring each flood).
func flood_set(beat: int) -> Array:
	var out := []
	for i in FLOOD_PATTERNS[beat % FLOOD_PATTERNS.size()]:
		out.append((i + floods) % FLOOD_PADS_N)
	return out


## The croak that starts a flood: she leaps to the middle. The pads are made now and rise at once, so
## they stand ready (a blue-lit ring) long before the red circle fills.
func _begin_flood() -> void:
	_flood_next = true
	floods += 1
	_croak(Vector3(center.x, 0.0, center.z))
	_make_flood_pads()
	if is_inside_tree():
		popup_text("The bog rises!", Color(0.6, 0.85, 1.0))


func _make_flood_pads() -> void:
	_free_flood()
	if get_parent() == null:
		return
	for i in FLOOD_PADS_N:
		var pad := JumpPlatform.make(JumpPlatform.Kind.STATIC, flood_pad_point(center, i),
			Vector2(FLOOD_PAD, FLOOD_PAD), 1.0)
		pad.skin = "fen"
		pad.raised = false
		pad.add_to_group("gm_flood_pads")
		_add_piece(pad)
		flood_pads.append(pad)
	_flood_raise.call_deferred(flood_set(0))


## Pads in `up` rise, the rest of the ring stays (or goes) under.
func _flood_raise(up: Array) -> void:
	for i in flood_pads.size():
		var pad = flood_pads[i]
		if is_instance_valid(pad) and i in up and not pad.raised:
			pad.rise(not pad.is_inside_tree())


## The flop has landed: the red circle fills the arena (the warning), then the floor goes live.
func _start_flood() -> void:
	_flood_t = 0.0
	_flood_beat = -1
	_flood_shift = false
	_flood_ring = 0
	flood_live = false
	if not is_inside_tree():
		return
	AttackTelegraph.circle(get_parent(), center, ARENA_HALF * 1.45, FLOOD_WARN)
	var h := FloorHazard.make(FloorHazard.Kind.TOXIC, center, Vector2(ARENA_HALF * 2.0, ARENA_HALF * 2.0), 0.0, mode)
	h.safe_above = FLOOD_SAFE_ABOVE
	h.tag = &"gm_flood"
	_add_piece(h)
	h.set_active(false)
	_flood_hazard = h
	Sfx.play("toxic_bubble", center + Vector3(0, 0.3, 0), 6.0, 0.5)


func _tick_flood(delta: float) -> void:
	_flood_t += delta
	if not flood_live:
		if _flood_t >= FLOOD_WARN:
			flood_live = true
			_flood_t = 0.0
			_flood_beat = 0
			_flood_shift = false
			if is_instance_valid(_flood_hazard):
				_flood_hazard.set_active(true)
			if is_instance_valid(gloom):   # the flood drowns the gloom: what you did not burn is lost to you
				gloom.drown()
				gloom.frozen = true
			animate("gm_ready", -1.0)
			if is_inside_tree():
				popup_text("Hop to the lily pads!", Color(0.6, 0.85, 1.0))
		return
	if _flood_ring < PAD_RINGS.size() * (_flood_beat + 1) and _can_shoot() \
			and _flood_t >= FLOOD_BEAT * (_flood_ring / PAD_RINGS.size()) + float(PAD_RINGS[_flood_ring % PAD_RINGS.size()]):
		_flood_ring += 1
		var turn := rng.randf() * TAU
		shots.volley(range(PAD_RING).map(func(i): return _out(turn + TAU * i / PAD_RING)), RING_SPEED, RING_BUD, 0.0, shots.begin_cast(), FLOOD_PAD_RISE)
	# The next set rises FLOOD_SHIFT_WARN s before the old pads go: that gap is the warning.
	var beat_end := FLOOD_BEAT * float(_flood_beat + 1)
	if not _flood_shift and _flood_t >= beat_end - FLOOD_SHIFT_WARN and _flood_beat + 1 < FLOOD_BEATS:
		_flood_shift = true
		var nxt := flood_set(_flood_beat + 1)
		_flood_raise(nxt)
		for i in flood_pads.size():
			if is_instance_valid(flood_pads[i]) and i not in nxt:
				flood_pads[i].sink(FLOOD_SHIFT_WARN)
		flood_pad_hits += 1
	if _flood_t >= beat_end:
		_flood_beat += 1
		_flood_shift = false
		if _flood_beat >= FLOOD_BEATS:
			_end_flood()


## The flood drains and she is stranded in the mud: the opening her own move made.
func _end_flood() -> void:
	flood_live = false
	if is_instance_valid(gloom):
		gloom.frozen = false
	if is_instance_valid(_flood_hazard):
		_flood_hazard.set_active(false)
	for pad in flood_pads:
		if is_instance_valid(pad):
			pad.sink(0.6)
	_settle(Tuning.MATRIARCH_BEACHED)
	if is_inside_tree():
		popup_text("Stranded!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
		Sfx.play("toad_flop", global_position, 2.0, 0.7)
	_flood_free_later()


func _flood_free_later() -> void:
	if not is_inside_tree():
		_free_flood()
		return
	var pads := flood_pads.duplicate()
	var hz := _flood_hazard
	flood_pads.clear()
	_flood_hazard = null
	var refs: Array = []
	for n in pads + [hz]:
		if n != null:
			refs.append(weakref(n))
	get_tree().create_timer(2.0).timeout.connect(func():
		for r in refs:
			var n = r.get_ref()
			if n != null:
				n.queue_free())


func _free_flood() -> void:
	for n in flood_pads + [_flood_hazard]:
		if is_instance_valid(n):
			n.queue_free()
	flood_pads.clear()
	_flood_hazard = null
	flood_live = false
	if is_instance_valid(gloom):
		gloom.frozen = false


## She rears and slams both forefeet (gm_stomp): the line starts on the contact frame.
func _root_slam() -> void:
	var d := target.global_position - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), 1.0, 1000.0)
	_roots_fired = false
	_enter(Stage.ROOTS, ROOTS_TIME)
	animate("gm_stomp", ROOTS_TIME)
	if is_inside_tree():
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 1.0, 0.55)


## A line of root snares from her toward where you stand, one after another (each warns 0.8 s).
func _root_line() -> void:
	root_lines += 1
	pressure.move_done()
	if not is_inside_tree() or not is_instance_valid(target):
		return
	get_tree().call_group("camera_rig", "add_trauma", 0.3)
	Sfx.play("toad_flop", global_position, 1.0, 0.7)
	var d := target.global_position - global_position
	d.y = 0.0
	var dir := d.normalized() if d.length() > 0.1 else forward()
	var start := global_position + dir * 2.4
	for i in ROOT_COUNT:
		var at := _clamp_in_arena(start + dir * ROOT_STEP * i, 1.2)
		if i == 0:
			_root_at(at)
		else:
			get_tree().create_timer(ROOT_STAGGER * i, false).timeout.connect(_root_at.bind(at))


func _root_at(at: Vector3) -> void:
	if not is_inside_tree() or is_dead():
		return
	var h := FloorHazard.root_snare(at, mode)
	get_parent().add_child(h)
	_venom.append(h)


# --- The brood (step 157) ------------------------------------------------------------------

## Counts the brood steps crossed: a clutch is owed for each, while the sac is whole.
func _count_brood() -> void:
	while not sac_broken and _brood_counted < Tuning.MATRIARCH_BROOD_MAX \
			and hp <= max_hp * (1.0 - Tuning.MATRIARCH_BROOD_STEP * (_brood_counted + 1)):
		_brood_counted += 1
		_brood_due += 1


func brood_alive() -> int:
	brood = brood.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	return brood.size()


## As she heaves up (or out of a topple), an owed clutch drops behind her: it pulses (smash it
## before it hatches), then Leechlings climb out.
func _drop_clutch() -> void:
	if _brood_due <= 0 or sac_broken or not is_inside_tree():
		return
	if brood_alive() + Tuning.MATRIARCH_BROOD_COUNT > Tuning.MATRIARCH_BROOD_ALIVE:
		return   # enough of them about: it stays owed
	_brood_due -= 1
	clutches_dropped += 1
	var at := _clamp_in_arena(global_position - forward() * 4.0, 2.0)
	var c := EggCluster.place(get_parent(), at, "Leechling", Tuning.MATRIARCH_BROOD_COUNT, level, mode, &"gm_brood")
	c.make = _hatch_one
	c.arm()
	clutches.append(c)
	popup_text("A clutch drops!", Color(0.6, 0.85, 1.0))


func _hatch_one(at: Vector3) -> Enemy:
	var e := SliceContent.make_enemy("Leechling")
	e.overload = overload
	e.setup("Leechling", level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
	e.dmg_mult *= summon_dmg()
	e.reward_mult = 0.0
	get_parent().add_child(e)
	e.global_position = Vector3(at.x, maxf(at.y, 0.1), at.z)
	brood.append(e)
	summoned.emit(e)
	return e


## The sac bursts: no more clutches, the live ones are smashed and the brood withers.
func _wither_brood() -> void:
	_brood_due = 0
	for c in clutches:
		if is_instance_valid(c) and c.is_live():
			c.smash()
	_free_brood()


func _free_brood() -> void:
	for e in brood:
		if is_instance_valid(e) and not e.is_dead():
			e.remove_from_group("enemies")
			e.queue_free()
	brood.clear()


# --- The Brood call and the poison blob (step 289) -----------------------------------------

## Her own share of a mode's damage isn't her brood's (step 704, as the Leviathan's pups).
func summon_dmg() -> float:
	return super() / Tuning.MATRIARCH_DMG_MULT[int(mode)]


## Frogs out or still emerging (BossAdds counts both), over every call still in play.
func frogs_alive() -> int:
	frog_sets = frog_sets.filter(func(s): return is_instance_valid(s))
	var n := 0
	for s in frog_sets:
		n += (s as BossAdds).alive()
	return n


func _free_frogs() -> void:
	for e in frogs:
		if is_instance_valid(e) and not e.is_dead():
			e.remove_from_group("enemies")
			e.queue_free()
	frogs.clear()
	for s in frog_sets:
		if is_instance_valid(s):
			s.queue_free()
	frog_sets.clear()


## A held croak (the swell), then the frogs climb out. Only from IDLE, so never while she is sunk.
func _brood_call() -> void:
	_call_t = Tuning.MATRIARCH_CALL_CD
	frog_calls += 1
	_weave()   # the croak is no rest for you
	_enter(Stage.CALL, CALL_TELL)
	animate("gm_swell", CALL_TELL)
	if is_inside_tree():
		Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 4.0, 0.5)
		popup_text("Brood call!", Color(0.6, 0.85, 1.0))


func _spawn_frogs() -> void:
	if not is_inside_tree() or is_dead():
		return
	var n: int = Tuning.MATRIARCH_BROOD[mode]
	n = mini(n, Tuning.MATRIARCH_FROG_MAX - frogs_alive())
	if n <= 0:
		return
	_feast_t = FEAST_AFTER
	var called_in := BossAdds.call_in(self, ["Brood Frog"], n, Enums.Variant.NORMAL, "burrow", CALL_RING)
	frog_sets.append(called_in)
	called_in.emitted.connect(func(e: Enemy):
		e.dmg_mult *= summon_dmg()
		e.reward_mult = 0.0
		frogs.append(e)
		summoned.emit(e))


# --- Shared helpers -------------------------------------------------------------------------

## pred(position, margin) says whether a point is inside the blow. aim: where the target stood when
## the tell began (aimed_miss); null for none.
## Returns whom it hit. guardable: a raised guard or a parry holds it.
func _hit_players(pred: Callable, expected_for: Callable, aim = null, guardable: bool = false) -> Array:
	if not is_inside_tree() or is_dead():
		return []
	var hit := _players_where(func(p): return pred.call(p.global_position, p.telegraph_margin()))
	for pc in hit:
		_deal(pc, expected_for.call(pc), false, guardable)
	if aim != null and is_instance_valid(target) and not hit.has(target) and pred.call(aim, 0.0):
		_report_miss(expected_for.call(target), true, guardable)
	return hit


# --- The tongue on show, and the pillar it wraps (step 391) -------------------------------------

func _find_pillars() -> void:
	_pillars = []
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(RootPillar.GROUP):
		if n is RootPillar and Vector2(n.global_position.x - center.x, n.global_position.z - center.z).length() < ARENA_HALF * 1.5:
			_pillars.append(n)


## Where pillars still stand (all four where the arena has no RootPillars of its own).
func _standing_points() -> Array:
	var pts := Array(pillar_points(center))
	return pts.filter(func(p): return not _pillars.any(func(n): return is_instance_valid(n) and not n.standing \
		and Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() < 1.0))


## The nearest standing pillar the middle of a tongue toward `dir` would meet, or null.
func pillar_in_lane(dir: Vector3) -> RootPillar:
	var best: RootPillar = null
	var best_d := TONGUE_LENGTH
	for n in _pillars:
		if not is_instance_valid(n) or not n.standing:
			continue
		var rel: Vector3 = n.global_position - global_position
		rel.y = 0.0
		var along := rel.dot(dir)
		if along > 0.0 and along < best_d and (rel - dir * along).length() <= PILLAR_GRAB:
			best = n
			best_d = along
	return best


## It wrapped a root pillar: she hauls to get it back, and the pillar gives first. The red lane is where it will fall.
func _haul() -> void:
	_haul_fell = false
	_enter(Stage.HAUL, HAUL_TIME)
	animate("gm_lodged", HAUL_TIME)
	var from := _tongue_pillar.global_position
	_stick_out(from + Vector3(0, 2.2, 0), 0.0)
	if not is_inside_tree():
		return
	var d := global_position - from
	d.y = 0.0
	AttackTelegraph.line(get_parent(), from, d, d.length(), HAUL_WIDTH, HAUL_TIME)
	_tongue_pillar.strain(global_position, HAUL_TIME - FALL_TIME)
	get_tree().call_group("camera_rig", "add_trauma", 0.25)
	popup_text("Tongue caught!", Color(0.55, 0.75, 1.0))


## The pillar comes down on her: the longest opening of the fight.
func _crush() -> void:
	crushes += 1
	_lick = {}
	_hide_tongue()
	_enter(Stage.CRUSHED, Tuning.MATRIARCH_CRUSHED)
	if is_instance_valid(shots):
		shots.rewall()   # a pillar down is cover gone
	animate("gm_topple", Tuning.MATRIARCH_CRUSHED)
	crushed_now.emit()
	if not is_inside_tree():
		return
	if is_instance_valid(_tongue_pillar):
		var from := _tongue_pillar.global_position
		var d := global_position - from
		d.y = 0.0
		_hit_players(func(p, m): return AttackTelegraph.point_in_line(p, from, d, d.length(), HAUL_WIDTH, m), _physical(BLOWS.pillar))
		for i in 5:
			_chips(from + d * (0.3 + 0.17 * i) + Vector3(0, 0.6, 0), Vector3(sin(i * 2.4), 0.5, cos(i * 2.4)), Color(0.55, 0.47, 0.34), 7, 0.035 * i)
	WaterSplash.splash(get_parent(), global_position, 4.0, WaterSplash.MUD)
	Sfx.play("slab_crack", global_position + Vector3(0, 1.5, 0), 6.0, 0.5)
	Sfx.play("toad_flop", global_position, 4.0, 0.5)
	get_tree().call_group("camera_rig", "add_trauma", 0.8)
	popup_text("CRUSHED!", Color(0.55, 0.75, 1.0))


## A burst of chips `wait` s from now: a big blow's bursts come one after another, not all built in the frame it lands (step 577).
func _chips(at: Vector3, dir: Vector3, color: Color, count: int, wait: float) -> void:
	if wait <= 0.0:
		ImpactFx.burst(get_parent(), at, dir, color, count)
		return
	get_tree().create_timer(wait, false).timeout.connect(func():
		if is_inside_tree():
			ImpactFx.burst(get_parent(), at, dir, color, count))


func mouth_point() -> Vector3:
	var f := forward()
	if model and model.head and model.head.is_inside_tree():
		return model.head.global_position + f * 1.7 - Vector3(0, 0.35, 0)
	return global_position + f * 2.6 + Vector3(0, 1.6, 0)


## Shows the tongue out to `to` (or on `who`) while the stage holds it, at least `least` s.
func _stick_out(to: Vector3, slack: float, who: Node3D = null, least: float = 0.0) -> void:
	_lick = {"to": to, "k": 0.0, "t": 0.0, "min": least, "slack": slack, "who": who}


func _tick_tongue(delta: float) -> void:
	if _lick.is_empty() or not is_inside_tree():
		return
	_lick.t += delta
	var out: bool = stage in [Stage.LASH, Stage.LODGED, Stage.HAUL] or _lick.t < _lick.min
	_lick.k = move_toward(float(_lick.k), 1.0 if out else 0.0, delta / (0.07 if out else 0.2))
	if not out and _lick.k <= 0.0:
		_lick = {}
		_hide_tongue()
		return
	if is_instance_valid(_lick.who):
		_lick.to = _lick.who.global_position + Vector3(0, 0.8, 0)
	if not is_instance_valid(_tongue_mesh):
		_tongue_mesh = ToadTongue.new()
		get_parent().add_child(_tongue_mesh)
	var mouth := mouth_point()
	_tongue_mesh.pose(mouth, mouth.lerp(_lick.to, _lick.k), _lick.slack if out else 0.8)


func _hide_tongue() -> void:
	if is_instance_valid(_tongue_mesh):
		_tongue_mesh.visible = false


# --- The bite (step 391) ------------------------------------------------------------------------

func _aim_bite() -> void:
	bites += 1
	var d := target.global_position - global_position
	d.y = 0.0
	_bite_dir = d.normalized() if d.length() > 0.05 else forward()
	face(_bite_dir, 1.0, 1000.0)
	_aim_at = _aim()
	_enter(Stage.BITE, BITE_TELL)
	animate("gm_aim", BITE_TELL)
	if is_inside_tree():
		AttackTelegraph.cone(get_parent(), global_position, _bite_dir, BITE_REACH, BITE_ANGLE, BITE_TELL)
		Sfx.play("toad_croak", mouth_point(), 2.0, 0.85)


## The jaws shut on the cone (a raised guard holds them). On nobody, and her fangs stick in the mud.
func _bite() -> void:
	pressure.move_done()
	var c := global_position
	var dir := _bite_dir
	var caught := _hit_players(func(p, m): return AttackTelegraph.point_in_cone(p, c, dir, BITE_REACH, BITE_ANGLE, m),
		_physical(BLOWS.bite), _aim_at, true)
	if caught.is_empty():
		lodges += 1
		_stuck_text = "FANGS STUCK"
		_enter(Stage.LODGED, BITE_STUCK)
		animate("gm_lodged", BITE_STUCK)
	else:
		_idle(1.0)   # no opening for a bite that landed
		animate("gm_bite", BITE_RECOVER)
	if not is_inside_tree():
		return
	Sfx.play("toad_flop", c + dir * 3.0, 3.0, 1.1)
	get_tree().call_group("camera_rig", "add_trauma", 0.35)
	WaterSplash.splash(get_parent(), c + dir * 4.2, 1.8, WaterSplash.MUD)
	if caught.is_empty():
		popup_text("Fangs stuck!", Color(0.55, 0.75, 1.0))


# --- The hunt (step 391): under the mud after you ----------------------------------------------

func _begin_hunt() -> void:
	hunts += 1
	_hunts_left = int(HUNTS[phase])
	_go_down()


func _go_down() -> void:
	_enter(Stage.DIVE, DIVE_TIME)
	animate("gm_dive", DIVE_TIME)
	if is_inside_tree():
		popup_text("She goes under!", Color(1.0, 0.55, 0.4))
		Sfx.play("toxic_bubble", global_position, 5.0, 0.45)
		WaterSplash.splash(get_parent(), global_position, 3.6, WaterSplash.MUD)


func _go_under() -> void:
	_leave_reach()
	_enter(Stage.HUNT, HUNT_MAX)
	if model:
		model.visible = false
	if not is_inside_tree():
		return
	_drop_wake()
	_wake = Node3D.new()
	var hump := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.9
	ball.height = 1.0
	hump.mesh = ball
	hump.material_override = EnvMaterials.flat(Color(0.3, 0.23, 0.13), Color.BLACK, 0.0, 0.6)
	_wake.add_child(hump)
	var froth := GroundFx.bubbles(2.4, 40)
	froth.position.y = 0.4
	_wake.add_child(froth)
	get_parent().add_child(_wake)
	_wake.global_position = global_position
	_wake_t = 0.0
	_smear_t = WAKE_SMEAR * 0.5


func _stalk(delta: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	var step := float(HUNT_SPEED[phase]) * delta
	if to.length() > 0.05:
		global_position = _clamp_in_arena(global_position + to.normalized() * minf(step, to.length()), WALL_MARGIN)
	_smear_t -= delta
	if _smear_t <= 0.0 and to.length() > 3.0:   # never right under you
		_smear_t = WAKE_SMEAR
		_gm_pool(global_position, SMEAR_RADIUS, Tuning.MATRIARCH_GLOOM_LIFE_SMALL, false)
	_tick_wake(delta)
	if _stage_t <= 0.0 or (HUNT_MAX - _stage_t >= HUNT_MIN and to.length() < 1.2):
		land_point = _clear_spot(global_position)
		_aim_at = _aim()
		_enter(Stage.BREACH, BREACH_TELL)
		if is_inside_tree():
			AttackTelegraph.circle(get_parent(), land_point, ERUPT_RADIUS, BREACH_TELL)
			Sfx.play("toad_croak", land_point, 3.0, 0.4)
			get_tree().call_group("camera_rig", "add_trauma", 0.3)


## The hump rides over her, throwing rings. Under the red circle it sinks away (you may stand there: nothing hides you).
func _tick_wake(delta: float) -> void:
	if not is_instance_valid(_wake):
		return
	_wake.global_position = Vector3(global_position.x, 0.0, global_position.z)
	var flat := clampf(_stage_t / BREACH_TELL, 0.05, 1.0) if stage == Stage.BREACH else 1.0
	_wake.scale = Vector3(0.6 + 0.4 * flat, flat * (1.0 + 0.12 * sin(_stage_t * 22.0)), 0.6 + 0.4 * flat)
	_wake_t -= delta
	if _wake_t <= 0.0:
		_wake_t = 0.32
		WaveRing.pulse(get_parent(), _wake.global_position, 1.2, 4.2, 0.6, Color(0.5, 0.46, 0.26), 0.3)
		Sfx.play("toxic_bubble", _wake.global_position, -2.0, 0.55)
		get_tree().call_group("camera_rig", "add_trauma", 0.06)


func _drop_wake() -> void:
	if is_instance_valid(_wake):
		_wake.queue_free()
	_wake = null


func _erupt() -> void:
	eruptions += 1
	_hunts_left -= 1
	global_position = Vector3(land_point.x, 0.0, land_point.z)
	_come_back()
	_drop_wake()
	if model:
		model.visible = true
	_enter(Stage.ERUPT, ERUPT_TIME)
	animate("gm_erupt", ERUPT_TIME)
	if not is_inside_tree():
		return
	var c := land_point
	var caught := _hit_players(func(p, m): return AttackTelegraph.point_in_circle(p, c, ERUPT_RADIUS, m), _physical(BLOWS.erupt), _aim_at)
	_push_clear(c)
	_send_waves(c, ERUPT_RADIUS, 1, caught)
	WaterSplash.splash(get_parent(), c, ERUPT_RADIUS * 1.2, WaterSplash.MUD)
	Sfx.play("toad_flop", c, 6.0, 0.5)
	Sfx.play("root_burst", c, 4.0, 0.6)
	get_tree().call_group("camera_rig", "add_trauma", 0.7)


func _erupt_lands() -> void:
	if _hunts_left > 0:
		_go_down()
		return
	_settle(Tuning.MATRIARCH_SUNK[phase])
	if is_inside_tree():
		Sfx.play("toad_flop", global_position, 3.0, 0.65)
		popup_text("Sunk!", Color(0.55, 0.75, 1.0))


# --- The feast (step 391): frogs left alive feed her ---------------------------------------------

func _live_frogs() -> Array:
	return frogs.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion() and not e.is_dead())


func _begin_feast() -> void:
	_feast_t = INF
	_feast_n = 0
	feasts += 1
	_weave()   # she spits while she eats
	_enter(Stage.FEAST, FEAST_TELL + FEAST_BITE * _live_frogs().size())
	animate("gm_aim", _stage_t)
	if not is_inside_tree():
		return
	for f in _live_frogs():
		AttackTelegraph.circle(f, f.global_position, 1.0, FEAST_TELL, AttackTelegraph.BUFF)   # rides on the frog
	popup_text("She hungers! Kill the frogs!", Color(1.0, 0.7, 0.45))
	Sfx.play("toad_croak", mouth_point(), 5.0, 0.55)


## The first bite comes as the tell ends, the rest FEAST_BITE s apart. Killing them all ends it early.
func _tick_feast() -> void:
	var left := _live_frogs()
	if left.is_empty():
		_idle(1.0)
		return
	if _stage_t > FEAST_BITE * left.size():
		return
	left.sort_custom(func(a, b): return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	_feast_n += 1
	_eat(left[0])


func _eat(f: Enemy) -> void:
	frogs_eaten += 1
	var gain := minf(max_hp * Tuning.MATRIARCH_FROG_HEAL, maxf(max_hp * float(PHASE_HP[phase - 1]) - hp, 0.0))
	hp += gain
	var at := f.global_position + Vector3(0, 0.4, 0)
	_stick_out(at, 0.0, null, 0.14)
	f.remove_from_group("enemies")
	f.queue_free()
	frogs.erase(f)
	if is_inside_tree():
		Sfx.play("toad_tongue", mouth_point(), 2.0, 0.9)
		popup_text("+%d" % roundi(gain), Color(0.5, 1.0, 0.45))
		ImpactFx.burst(get_parent(), at, Vector3.UP, Color(0.6, 0.9, 0.3), 8)


# --- The death (step 391) -------------------------------------------------------------------------

## Seconds of it still to come: the arena keeps the camera on the room so long.
func death_scene_left() -> float:
	return DEATH_END - _death_t if _dying else 0.0


func _tick_death(delta: float) -> void:
	_death_t += delta
	var t := _death_t
	if t < DEATH_THRASH:
		rotation.z = sin(t * 29.0) * 0.05
		_death_fx -= delta
		if _death_fx <= 0.0:
			_death_fx = 0.2
			var off := Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(1.0, 4.0), rng.randf_range(-1.8, 1.8))
			ImpactFx.burst(get_parent(), global_position + off, off, Color(0.6, 0.95, 0.3), 9)
			Sfx.play("toxic_bubble", global_position + off, 1.0, rng.randf_range(0.6, 1.0))
			get_tree().call_group("camera_rig", "add_trauma", 0.15)
		if _death_step == 0 and t > 1.1:   # the sac goes, whether or not you burst it (its reward was settled at the blow)
			_death_step = 1
			WaterSplash.splash(get_parent(), global_position, 4.0, WaterSplash.VENOM)
			Sfx.play("toxic_bubble", global_position + Vector3(0, 3, 0), 6.0, 0.4)
	elif _death_step < 2:
		_death_step = 2
		rotation.z = 0.0
		animate("gm_topple", 60.0)
		WaterSplash.splash(get_parent(), global_position, 5.0, WaterSplash.MUD)
		WaveRing.pulse(get_parent(), global_position, 3.0, 13.0, 1.0, Color(0.5, 0.46, 0.26), 0.7)
		Sfx.play("toad_flop", global_position, 6.0, 0.45)
		get_tree().call_group("camera_rig", "add_trauma", 0.8)
	elif t >= DEATH_SINK:
		if _death_step == 2:
			_death_step = 3
			Sfx.play("toad_croak", global_position, 3.0, 0.33)   # the last breath
			WaterSplash.splash(get_parent(), global_position, 3.6, WaterSplash.MUD)
		var k := clampf((t - DEATH_SINK) / (DEATH_END - DEATH_SINK), 0.0, 1.0)
		body_mesh.position.y = _body_y - UNDER * k * k
		_wake_t -= delta
		if _wake_t <= 0.0:
			_wake_t = 0.4
			WaveRing.pulse(get_parent(), global_position, 1.5, 5.0, 0.8, Color(0.5, 0.46, 0.26), 0.3)
	if t >= DEATH_END:
		queue_free()


func _aim():
	if is_instance_valid(target) and target.is_in_group("players") and not target.is_dead():
		return target.global_position
	return null


func _report_miss(expected: float, telegraphed: bool, guardable: bool) -> void:
	if aimed_miss.get_connections().is_empty() or not is_instance_valid(target):
		return
	aimed_miss.emit(target, {"damage": expected, "telegraphed": telegraphed, "guardable": guardable, "blocked": false})


func _physical(mult: float) -> Callable:
	return func(pc): return DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(Enums.Element.DARK))


## Takes down everything this fight put in the arena so a retry starts clean.
func clear_arena() -> void:
	_free_flood()
	_free_waves()
	_drop_wake()
	_lick = {}
	if is_instance_valid(_tongue_mesh):
		_tongue_mesh.queue_free()
	_tongue_mesh = null
	pressure.clear()
	if not is_dead():   # a retry: all four pillars stand again
		for n in _pillars:
			if is_instance_valid(n) and not n.standing:
				n.stand()
	_flood_next = false
	for h in _venom + _mere + tide + arena_valves + clutches:
		if is_instance_valid(h):
			h.queue_free()
	_venom.clear()
	_mere.clear()
	tide.clear()
	arena_valves.clear()
	clutches.clear()
	_free_brood()
	_free_frogs()
	_call_t = CALL_FIRST
	if is_instance_valid(gloom):
		gloom.clear()
		gloom.queue_free()
	gloom = null
	for e in embers:
		if is_instance_valid(e):
			e.set_live(false)
			e.queue_free()
	embers.clear()
	_tide_out.clear()
	_cues.clear()
	_rain_t = 0.0
	if is_instance_valid(shots):
		shots.clear()
		shots.queue_free()
	shots = null


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	_drag = {}
	_air = 0.0
	if not is_inside_tree():
		_come_back()
		super._on_died()
		return
	EnemyProfiles.drop_token(self)
	if _in_group:
		remove_from_group("enemies")
		_in_group = false
	collision_layer = 0
	if model:
		model.visible = true
	_dying = true
	_death_t = 0.0
	animate("gm_roar", DEATH_THRASH)
	popup_text("The Matriarch falls!", Color(0.7, 0.9, 1.0))
	get_tree().call_group("camera_rig", "add_trauma", 0.6)
	Sfx.play("toad_croak", global_position + Vector3(0, 2.0, 0), 6.0, 0.4)
