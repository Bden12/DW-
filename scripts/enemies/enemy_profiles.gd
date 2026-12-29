class_name EnemyProfiles
extends RefCounted
## How each enemy kind notices you, moves and fights (GDD 08, Behaviour). The numbers live here
## so they can be tuned in one place; Enemy reads them.
##
## Perception (sentries only: field packs and patrols; ambush-room enemies are already awake):
##   sight     m it sees you within, inside its view cone (cone, degrees; 360 = all round) and
##             only with a clear line between you (walls and hills block it).
##   hearing   m it hears you within, from any side, through walls, while you run or fight
##             (standing still or creeping under HEAR_SPEED makes no noise).
##   notice    s it spends turning toward a sound or sight ("?") before it commits ("!"); a hit
##             wakes it at once. Waking one wakes its pack (PACK_LINK).
##   leash     m from home it will chase; past that it gives up, walks home and heals (a way to
##             escape a bad fight, never a way to cheese one: hit it on the way and it turns).
## Movement pattern: what it does between attacks (see Enemy._pattern_*).
##   skirmish  darts in, bites, hops back out, circles while it waits its turn
##   brute     plods straight at you and turns slowly (get round its side)
##   caster    roots itself at mid range, shuffles back if you close in, puffs you away up close
##   orbit     flies circles round you at range, reversing now and then, and dives through
##   support   hides behind its allies from you, blinks away when you reach it
##   burrow    under the ground as a ripple, surfaces under you, bites, sinks again (Siltmaw)
##   rooted    never moves, turns slowly; thorns and a lash, all in front (Reedlash)
##   guard     a slow-turning brute whose big claw guards its front (blows from there are
##             blocked); it plants itself in reach and snips (Brinecrab Sentinel)
##   flock     a swarm flyer weaving round you with its flock, in and out of reach; one at a
##             time peels off and rakes down a line (Gullrake)
##   mimic     a hermit in an urn (Tidepot): scuttles sideways to keep you at jet range, snaps its
##             lid when you're close, sprays a water jet down a line, and clams up in its urn when
##             a run of blows lands (blocked all round) before it bursts out in a splash ring
##   leech     a swarm biter (Leechling): darts about you, hops to latch on and drains until shaken off
##   command   a commander (GDD 17 C): keeps behind its squad's middle, gives orders (Squad),
##             plants banners and throws sigils; steps in to fight when you reach it
## Jobs while it waits (step 566, `pack_roles`; GroupTactics "Jobs"): flanker, brute and striker kinds that
## skirmish, plod or guard can block your way out; `herder` lands shots beside you; `zoner` raises a fence.
## Attacks: the basic attack and the special, each with its wind-up (the readable tell), its
## recovery (the punish window) and cooldowns, in seconds.
## On death (optional, `death`; DeathEffects): the corpse falls (settle s), holds its `fuse` pose
## while a red ring fills (tell s, never shortened), then plays `pop`, whose contact frame is the
## blast: `burst` hits players in radius for share of max HP (cut by element's resistance),
## `spores` leaves the spore trap's poison cloud. Players only; the warning always comes first.
##
## Evolved kinds (step 125, PLAN-region2): `base` names the parent kind. The profile is the
## parent's (resolved up the chain) with the kind's own keys on top, so it runs the parent's
## pattern and specials with its own numbers. `moves` maps the parent's move names to its own
## (Enemy.animate swaps them), `sounds` maps the parent's sound names to its own (Enemy._snd), and
## `element` is the element its specials hit with (default: its data's element). Read profiles
## through `of` / `lookup`, never DATA directly: DATA holds only the kind's own keys.

## Below this speed (m/s) a player makes no noise.
const HEAR_SPEED := 1.5
## How many enemies may be winding up a melee attack on one player at once, and how many a
## ranged one; the rest circle and wait (attack tokens).
const MELEE_TOKENS := 3
const RANGED_TOKENS := 2
## The telegraph budget (GDD 17 Fairness): at most this many specials winding up on one player at
## once; a third waits its turn. Every enemy, not only squads. Bosses don't count.
const SPECIAL_TOKENS := 2

const DATA := {
	"Gristlehop": {"pack_roles": ["striker", "flanker"], "pattern": "skirmish", "sight": 9.0, "cone": 140.0, "hearing": 5.0, "notice": 0.3,
		"leash": 18.0, "turn": 12.0, "ring": 3.4,
		"reach": 1.7, "windup": 0.35, "recover": 0.45, "hop_back": 3.5,
		# Step 37: a bite → bite string (then the hop back), and a relay pounce: pack mates
		# within relay_range follow the leader's pounce relay_gap apart, each with its own circle.
		"string": ["gh_bite", "gh_bite2"], "string_time": [0.35, 0.4], "string_mult": [0.8, 1.0],
		"string_reach": [0.0, 0.3], "string_arc": [70.0, 70.0],
		"relay_gap": 0.5, "relay_range": 9.0, "relay_max": 2,
		"special": "pounce", "special_range": [3.0, 8.0], "special_cd": [5.0, 7.0], "tell": 0.9},
	"Rustcarapace": {"pack_roles": ["brute", "flanker"], "pattern": "brute", "sight": 7.0, "cone": 100.0, "hearing": 7.0, "notice": 0.8,
		"leash": 14.0, "turn": 2.2, "ring": 4.0,
		"reach": 2.1, "windup": 0.75, "recover": 0.9,
		"special": "roll", "special_range": [4.0, 11.0], "special_cd": [6.0, 9.0], "tell": 1.0,
		"roll_speed": 11.0, "dazed": 1.3,
		# Step 37: the roll ricochets once off a wall (bounce_max m on), and ends in a stomp ring
		# if you're within stomp_range; its jab is sometimes held a beat longer (a delay: the
		# tell stays up, it punishes mashing block, not reading).
		"bounce_max": 7.0, "stomp_range": 3.0, "stomp_radius": 3.0, "stomp_tell": 0.7,
		"delay_chance": 0.35, "delay": 0.45,
		# Step 46 (GDD 08 On-death effects): it falls, then the shell swells red with the ring
		# filling (tell s after settle s), then bursts: share of max HP, cut by Ground resistance.
		"death": {"effect": "burst", "settle": 0.65, "tell": 1.3, "radius": 3.0, "share": 0.16,
			"element": Enums.Element.GROUND, "fuse": "rc_fuse", "pop": "rc_burst", "sound": "rust_burst"}},
	"Mirebulb": {"pack_roles": ["pinner", "shooter", "herder", "zoner"], "pattern": "caster", "sight": 10.0, "cone": 160.0, "hearing": 4.0, "notice": 0.5,
		"leash": 12.0, "turn": 6.0, "band": [5.5, 9.0],
		"bolt_cd": 2.4, "puff_range": 2.8, "puff_cd": 4.0, "puff_tell": 0.6, "puff_radius": 2.6,
		"special": "bulbs", "special_range": [0.0, 11.0], "special_cd": [7.0, 9.0], "tell": 1.4,
		# Step 37: bulb patterns by turns: a line toward you, a ring round you with one gap (a
		# Gristlehop close by pounces into the gap, combo_delay after), a trail chasing you.
		"patterns": ["line", "ring", "trail"], "ring_radius": 3.0, "ring_count": 6,
		"trail_count": 5, "trail_gap": 0.4, "trail_tell": 1.0, "combo_range": 10.0, "combo_delay": 0.6,
		# Step 46: it keels over, the bulb swells (the ring fills), then it pops into the spore
		# trap's poison cloud (FloorHazard.spore_cloud) for the cloud's time.
		"death": {"effect": "spores", "settle": 0.45, "tell": 0.8, "radius": 2.5,
			"fuse": "mb_wilt", "pop": "mb_pop", "sound": "spore_pop"}},
	"Stormwing": {"pack_roles": ["striker", "herder"], "pattern": "orbit", "sight": 14.0, "cone": 220.0, "hearing": 6.0, "notice": 0.25,
		"leash": 24.0, "turn": 10.0, "orbit": 8.0,
		"bolt_cd": 1.6,
		"special": "dive", "special_range": [4.0, 12.0], "special_cd": [6.0, 8.0], "tell": 1.0,
		"dive_speed": 18.0,
		# Step 37: a second Stormwing within cross_range dives with it, from its own side, so the
		# lines cross at you (an X); on Hard a lone one feints its first rear-up (feint s longer).
		"cross_range": 14.0, "feint": 0.6},
	"Hexlantern": {"pack_roles": ["shooter", "herder", "zoner"], "pattern": "support", "sight": 11.0, "cone": 360.0, "hearing": 8.0, "notice": 0.6,
		"leash": 16.0, "turn": 6.0, "band": [8.0, 11.5], "call": 14.0,
		"bolt_cd": 3.0, "blink_range": 3.5, "blink_cd": 6.0,
		"special": "ward", "special_range": [0.0, 20.0], "special_cd": [7.0, 9.0], "tell": 0.8,
		# Step 37: by turns with the ward, a tether: two allies within tether_range linked by a
		# beam share damage taken (tether_share passes to the other) for tether_time, until the
		# line of sight between them breaks or one dies.
		"tether_range": 10.0, "tether_time": 10.0, "tether_share": 0.5},
	# Step 67 (GDD 17 C): a commander's underlings (Encounter.underling). They take no orders
	# ("no_squad") and bind themselves to their commander. The Warden keeps behind it, blinks away
	# when reached, throws a slow low bolt; while it lives the commander takes no damage. The
	# Mender heals every enemy near it a little every MENDER_PULSE s (Enemy.mender_pulse).
	"Warden": {"duty": "ward", "pattern": "support", "sight": 11.0, "cone": 360.0, "hearing": 8.0, "notice": 0.4,
		"leash": 20.0, "turn": 6.0, "band": [8.0, 11.5], "call": 12.0, "underling": true, "no_squad": true,
		"bolt_cd": 3.6, "bolt_speed": 9.0, "blink_range": 3.5, "blink_cd": 5.0,
		"special": "none", "special_range": [0.0, -1.0], "special_cd": [99.0, 99.0], "tell": 0.8},
	"Mender": {"duty": "mend", "pattern": "support", "sight": 11.0, "cone": 360.0, "hearing": 8.0, "notice": 0.4,
		"leash": 20.0, "turn": 6.0, "band": [8.0, 11.5], "call": 12.0, "underling": true, "no_squad": true,
		"bolt_cd": 3.2, "no_bolt": true, "blink_range": 3.5, "blink_cd": 5.0,
		"special": "none", "special_range": [0.0, -1.0], "special_cd": [99.0, 99.0], "tell": 0.8},
	# The first commander (GDD 17 C). behind: metres behind its squad's middle; engage: it steps
	# in to fight when you're this close. Its basic is a staff string (three blows after one
	# tell). Its special throws, by turn: a war banner (gold buff field, breakable), a Torpor
	# sigil (Numb and Chill) or a blight flask (its affinity's field, or Weaken dust). Below
	# horn_hp it blows the rally horn once.
	"Warcaller": {"commander": true, "pattern": "command", "sight": 11.0, "cone": 180.0, "hearing": 8.0, "notice": 0.5,
		"leash": 20.0, "turn": 5.0, "behind": 6.5, "engage": 3.5, "call": 10.0,
		"reach": 2.2, "windup": 0.5, "recover": 0.9,
		"string": ["wc_sweep", "wc_sweep2", "wc_thrust"], "string_time": [0.42, 0.42, 0.55],
		"string_mult": [0.9, 0.9, 1.2], "string_reach": [0.0, 0.0, 0.5], "string_arc": [80.0, 80.0, 40.0],
		"special": "command", "special_range": [0.0, 14.0], "special_cd": [5.0, 7.0], "tell": 1.0,
		"throw_time": 0.6, "flight": 0.45,
		"banner_cd": 16.0, "banner_radius": 5.0, "banner_time": 10.0,
		"sigil_radius": 4.0, "sigil_time": 6.0, "flask_radius": 3.0, "flask_time": 6.0,
		"order_tell": 0.8, "horn_hp": 0.4, "horn_time": 1.2,
		# The horn calls one reinforcement wave that emerges (GDD 17 D): diggers burrow up
		# round the squad.
		"horn_call": [{"kind": "Gristlehop", "count": 2, "style": "burrow"}]},
	# Step 38 (GDD 17 F). The emerger: under the ground it is a ripple that can't be hit
	# (under_speed m/s), circling at `ring` until its special is ready, then it runs in under you
	# and surfaces (a red circle, surface_radius, filling for its tell: it bursts up, hits and
	# shoves whoever is still on it, then climbs out for burst_punish s). Up top it stays put
	# and bites (a bite and a lunging snap) at whoever is in reach; after the string, or
	# surface_time s with nobody to bite, it sinks again (sink_time s: it can still be hit).
	# It feels the ground shake (hearing, all round). Burrowers and rooted kinds join no squad.
	"Siltmaw": {"pattern": "burrow", "sight": 8.0, "cone": 360.0, "hearing": 9.0, "notice": 0.4,
		"leash": 18.0, "turn": 7.0, "ring": 4.5, "no_squad": true,
		"reach": 1.9, "windup": 0.55, "recover": 1.0,
		"string": ["sm_bite", "sm_snap"], "string_time": [0.4, 0.5], "string_mult": [0.8, 1.15],
		"string_reach": [0.0, 0.5], "string_arc": [60.0, 40.0],
		"special": "surface", "special_range": [0.0, 2.6], "special_cd": [1.2, 2.2], "tell": 1.0,
		"under_speed": 5.0, "surface_radius": 1.3, "surface_time": 3.0, "sink_time": 0.75,
		"burst_punish": 0.6,
		# Step 74: every 2nd special is the tunnelling heave (a red lane through you; the ground
		# along it heaves at the end, flinging you sideways; it surfaces at the far end).
		"heave_every": 2, "heave_length": 8.0, "heave_width": 1.7, "heave_mult": 1.3, "heave_punish": 0.95},
	# The rooted plant: it never moves and turns slowly (go round it: everything it does is in
	# front). A thorn fan (thorns shots, thorn_spread degrees apart, so there are gaps to stand
	# in) at whoever is in its front thorn_arc; up close, a lash sweeps a cone (lash_radius,
	# lash_angle) in front of it.
	"Reedlash": {"pattern": "rooted", "sight": 11.0, "cone": 200.0, "hearing": 6.0, "notice": 0.5,
		"leash": 0.0, "turn": 1.0, "rooted": true, "no_squad": true,
		"bolt_cd": 2.6, "thorns": 3, "thorn_spread": 16.0, "thorn_arc": 70.0, "thorn_time": 0.7,
		"special": "lash", "special_range": [0.0, 4.2], "special_cd": [3.5, 5.0], "tell": 0.85,
		"lash_radius": 4.2, "lash_angle": 110.0, "recover": 0.9},
	# Step 39 (GDD 17 F). The guard brute: its big claw blocks every blow and shot from its front
	# guard_arc degrees (they do guard_mult; spells get through), so you go round it: it turns
	# slowly. Its basic blow is a snip with the small claw. Its slam lifts the big claw (its front
	# is open all through the tell, a red circle slam_ahead m in front), brings it down (slam_mult,
	# blockable, and a parry stuns it), and leaves the claw stuck in the ground for open_time s.
	"Brinecrab Sentinel": {"pack_roles": ["brute", "flanker"], "pattern": "guard", "sight": 8.0, "cone": 120.0, "hearing": 6.0, "notice": 0.6,
		"leash": 12.0, "turn": 1.6, "reach": 2.0, "windup": 0.6, "recover": 0.8,
		"guard_arc": 120.0, "guard_mult": 0.2,
		"special": "slam", "special_range": [0.0, 3.4], "special_cd": [4.5, 6.5], "tell": 0.95,
		"slam_ahead": 1.9, "slam_radius": 1.7, "slam_mult": 1.7, "open_time": 1.5,
		# Step 74: every 2nd special is the scuttle: a red lane round you, a fast side-step down it
		# (scuttle_mult), then a claw sweep (red cone, sweep_tell s) and sweep_open s of open front.
		"scuttle_every": 2, "scuttle_length": 4.0, "scuttle_width": 1.6, "scuttle_time": 0.45,
		"scuttle_mult": 0.9, "sweep_tell": 0.5, "sweep_radius": 2.7, "sweep_angle": 120.0,
		"sweep_mult": 1.3, "sweep_open": 1.3},
	# The swarm flyer: a flock weaves round you at `orbit` (± weave m, so some are always in a
	# sweep's reach), keeping apart from its mates. One at a time (flock_range) peels off and
	# rakes: a red line through you for the tell, a swoop down it (rake_speed, blockable; a parry
	# stuns it), then it lands for land_time s, the punish, and rejoins the flock.
	"Gullrake": {"pack_roles": ["striker", "flanker"], "pattern": "flock", "sight": 12.0, "cone": 360.0, "hearing": 6.0, "notice": 0.3,
		"leash": 20.0, "turn": 9.0, "orbit": 3.4, "weave": 1.1, "space": 1.3, "no_squad": true,
		"special": "rake", "special_range": [2.0, 9.0], "special_cd": [2.5, 4.0], "tell": 0.7,
		"flock_range": 14.0, "rake_speed": 13.0, "rake_mult": 0.9, "land_time": 0.8,
		"first_rake": [0.3, 0.8]},
	# The mimic (step 40): it waits as an urn (SpawnStyle unfold, disguise "urn") and wakes when
	# you come close or strike it. Awake, it keeps `keep` m from you, sidling round; up close it
	# snaps its lid (blockable). The jet: it rears with its spout on you while a red line fills
	# (jet_length x jet_width, stopped by walls), then sprays it (unblockable, a shove along the
	# line) and sags for jet_recover s, the punish. Clam-up: clam_hits blows within clam_window s
	# and it pulls into its urn for clam_time s (every blow blocked, guard_mult) while a red ring
	# fills round it, then bursts out in a splash (clam_radius, a shove away); once per clam_cd s.
	"Tidepot": {"pack_roles": ["shooter"], "pattern": "mimic", "sight": 9.0, "cone": 360.0, "hearing": 6.0, "notice": 0.3,
		"leash": 10.0, "turn": 4.0, "reach": 1.5, "windup": 0.5, "recover": 0.7, "keep": [3.0, 6.0],
		"no_squad": true, "guard_mult": 0.25,
		"special": "jet", "special_range": [2.0, 7.0], "special_cd": [3.5, 5.0], "tell": 0.85,
		"jet_length": 8.0, "jet_width": 1.0, "jet_mult": 1.4, "jet_push": 8.0, "jet_recover": 1.0,
		"clam_hits": 3, "clam_window": 1.6, "clam_time": 1.3, "clam_cd": 7.0, "clam_radius": 2.2,
		"clam_mult": 1.0},
	# Step 127 (PLAN-region2): new kinds. The Gloomtoad, region 2's brute: a slow plodder (the
	# brute pattern, a heavy swipe) whose specials alternate. The leap: it crouches while a red
	# shadow (flop_radius) fills where you stand, at most leap_range m away and short of a wall,
	# leaps (leap_flight s of travel) and belly-flops on it (flop_mult, unblockable) leaving a toxic
	# pool (pool_radius, pool_time s, pool_max at once), then lies there flop_recover s. The tongue
	# (from tongue_min m out, owed after each leap): a red lane (tongue_length x tongue_width,
	# stopped by walls) fills for tongue_tell s, then everyone in it takes a light hit and is
	# dragged in for pull_time s at pull_speed (walls stop you), then a slam on a red circle at its
	# feet (slam_tell s, blockable: parry it) and slam_open s of recovery. A missed tongue only
	# costs it tongue_recover s.
	"Gloomtoad": {"pack_roles": ["brute"], "pattern": "brute", "sight": 9.0, "cone": 140.0, "hearing": 6.0, "notice": 0.6,
		"leash": 14.0, "turn": 2.2, "ring": 3.4, "reach": 2.2, "windup": 0.65, "recover": 0.95,
		"special": "leap", "special_range": [3.0, 11.0], "special_cd": [4.0, 6.0], "tell": 1.0,
		"leap_range": 8.5, "leap_flight": 0.4, "flop_radius": 2.2, "flop_mult": 1.7, "flop_recover": 1.2,
		"pool_radius": 1.9, "pool_time": 7.0, "pool_max": 2,
		"tongue_min": 4.5, "tongue_length": 11.0, "tongue_width": 1.0, "tongue_tell": 0.95,
		"tongue_mult": 0.45, "tongue_recover": 1.1, "pull_time": 0.55, "pull_speed": 12.0, "pull_stop": 2.0,
		"slam_tell": 0.75, "slam_ahead": 1.9, "slam_radius": 1.8, "slam_mult": 1.6, "slam_open": 1.3},
	# Step 305 (PLAN-region4 R4-09): the Royal guards (RoyalGuards holds their moves). No drag or push
	# ever carries you past `edge_pad` m of an isle edge (RoyalGuards.safe_step).
	# Dawn Lion: a sunlit pouncer. Its glare (glare_range m, glare_half degrees either side of its
	# facing, a clear line) heats you: glare_time s inside and you Burn; shade is safe.
	"Dawn Lion": {"pack_roles": ["striker", "brute"], "pattern": "brute", "sight": 10.0, "cone": 150.0, "hearing": 6.0, "notice": 0.5,
		"leash": 16.0, "turn": 4.0, "ring": 3.4, "reach": 2.0, "windup": 0.55, "recover": 0.8,
		"glare_range": 7.0, "glare_half": 32.0, "glare_time": 1.5, "glare_decay": 2.0,
		"special": "lion_pounce", "special_range": [3.0, 10.0], "special_cd": [4.0, 6.0], "tell": 1.0,
		"pounce_range": 8.0, "pounce_flight": 0.35, "pounce_radius": 2.2, "pounce_mult": 1.6, "pounce_recover": 1.3},
	# Tidemoth: drifts at range and pulses a gravity ring under itself: the red ring (tell) fills, you
	# are pulled toward its centre for pull_time s, then pushed out for push_time s, and the centre hurts.
	"Tidemoth": {"pack_roles": ["shooter", "herder"], "pattern": "orbit", "hover": true, "sight": 13.0, "cone": 360.0, "hearing": 6.0, "notice": 0.4,
		"leash": 20.0, "turn": 6.0, "orbit": 9.0, "bolt_cd": 3.2,
		"special": "gravity_ring", "special_range": [4.0, 13.0], "special_cd": [5.0, 7.0], "tell": 1.1,
		"ring_radius": 5.0, "pull_time": 1.4, "pull_speed": 6.0, "pull_stop": 1.4, "push_time": 0.5, "push_speed": 9.0,
		"core_radius": 1.6, "core_mult": 1.3, "ring_recover": 1.0, "edge_pad": 1.2},
	# Starstag: roots at mid range, plants node_count star nodes round you (node_radius m) and links them
	# with constellation lines that go live one after another (line_tell s warning each, line_live s live).
	# Break a node (a blow, a shot, the hook) and its lines go dark.
	"Starstag": {"pack_roles": ["pinner", "shooter", "herder", "zoner"], "pattern": "caster", "sight": 12.0, "cone": 160.0, "hearing": 6.0, "notice": 0.6,
		"leash": 18.0, "turn": 3.5, "band": [5.5, 9.0], "bolt_cd": 2.6, "puff_range": 2.6, "puff_cd": 4.0, "puff_tell": 0.6, "puff_radius": 2.4,
		"ring": 4.0, "reach": 2.4, "windup": 0.7, "recover": 1.0,
		"special": "constellation", "special_range": [4.0, 11.0], "special_cd": [6.0, 8.0], "tell": 1.2,
		"node_count": 3, "node_radius": 5.0, "line_tell": 0.9, "line_live": 0.3, "line_width": 1.0, "line_mult": 1.0,
		"line_recover": 1.4, "edge_pad": 1.2},
	# Step 221 (PLAN-region3 R3-05, GDD 14). The Sentry: a robot (family) that never moves. Idle, it sweeps a
	# sight cone (sweep degrees either side of home) and, if it sees you first, raises the alarm
	# (Enemy.alarm_seen, group "alarm_listeners"). Awake, it tracks you with a thin red sight line for the
	# `tell` (track_turn deg/s, so you can break it by moving round), then locks (lock_time s: the line freezes
	# and a red lane fills, a rising tone) and fires a heavy shot along it (lock_mult, blockable; walls stop the
	# line). Plates only work from its front plate_arc; its back is soft. A parry or stun cuts it short.
	"Sentry": {"pack_roles": ["zoner"], "family": "robot", "plates": 3, "plate_arc": 150.0, "pattern": "post",
		"sight": 15.0, "cone": 80.0, "hearing": 3.0, "notice": 0.5, "leash": 0.0, "turn": 1.6, "rooted": true,
		"no_squad": true, "alarm": true, "sweep": 55.0, "sweep_speed": 0.45,
		"special": "lock", "special_range": [3.0, 15.0], "special_cd": [3.4, 4.6], "tell": 0.9,
		"lock_time": 0.8, "lock_range": 18.0, "lock_width": 0.9, "lock_mult": 2.0, "track_turn": 150.0,
		"lock_recover": 0.9},
	# The Bulwark: a loader mech. Its front shield blocks like the Brinecrab's claw (guard_arc, guard_mult;
	# spells get through) and it has four plates. Basic: a shield bash (a shove). Specials alternate:
	# the pound (a red ring round it, pound_radius, pound_mult, open for pound_open s: its plates and shield
	# are down) and, every charge_every-th, the charge: a red lane (charge_length x charge_width) fills for
	# charge_tell s, it runs down it (charge_mult, blockable) and, if a wall is in the way, ends stuck
	# against it for stuck_time s (the opening: plates and shield down); a charge into open ground only
	# stumbles for miss_open s. In a dungeon it stands among dormant racks (spawn "rack").
	"Bulwark": {"family": "robot", "plates": 4, "pack_roles": ["brute", "flanker"], "pattern": "guard",
		"sight": 9.0, "cone": 120.0, "hearing": 6.0, "notice": 0.6, "leash": 12.0, "turn": 1.5,
		"reach": 2.2, "windup": 0.65, "recover": 0.9, "bash_shove": 6.0,
		"guard_arc": 130.0, "guard_mult": 0.2,
		"special": "pound", "special_range": [0.0, 9.5], "special_cd": [4.0, 5.8], "tell": 1.0,
		"pound_range": 3.4, "pound_radius": 3.0, "pound_mult": 1.6, "pound_open": 1.4,
		"charge_every": 2, "charge_min": 4.0, "charge_tell": 0.95, "charge_length": 9.0, "charge_width": 2.0,
		"charge_time": 0.7, "charge_mult": 1.5, "stuck_time": 2.4, "miss_open": 0.9},
	# Step 225 (PLAN-region3 R3-06, GDD 14). The Overseer: a hovering command drone, a robot commander. It
	# keeps behind its squad and gives the Warcaller's orders (the squad code is shared), never blows a horn
	# (horn_hp 0), and `reboots`: while it lives, any robot wreck within Tuning.ROBOT.reboot_range counts
	# down to standing up again (RobotWreck). Its special turns, in this order, are Lockdown (lock_tell s
	# held while a red ring marks where `lock_count` posts will rise `lock_radius` m round its squad; the
	# posts join with laser beams for lock_time s; each post breaks in two blows) and Focus (focus_tell s
	# held, then you are Exposed for focus_time s and its shooters fire three volleys at you). With no squad
	# left it is just a drone: it hovers off and zaps (basic: a short lash).
	"Overseer": {"commander": true, "family": "robot", "plates": 2, "plate_arc": 200.0, "reboots": true, "hover": true,
		"pattern": "command", "sight": 12.0, "cone": 200.0, "hearing": 8.0, "notice": 0.5,
		"leash": 20.0, "turn": 4.5, "behind": 7.0, "engage": 3.0, "call": 10.0,
		"reach": 2.0, "windup": 0.55, "recover": 1.0,
		"special": "overseer", "special_range": [0.0, 16.0], "special_cd": [5.0, 6.5], "tell": 1.0,
		"order_tell": 0.8, "horn_hp": 0.0,
		"lock_tell": 1.2, "lock_count": 4, "lock_radius": 3.6, "lock_time": 6.0, "lock_range": 14.0,
		"focus_tell": 1.0, "focus_time": 4.0,
		"underlings": {"Guard Drone": 0.5, "Repair Drone": 0.5},
		"moves": {"wc_ready": "ov_ready", "wc_sweep": "ov_lash", "wc_order": "ov_order", "wc_throw": "ov_cast"},
		"sounds": {"war_drum": "overseer_order"}},
	# The Overseer's drones: a Warden's and a Mender's brains in robot bodies (family robot: plates none, but
	# they leave wrecks, and the Overseer can reboot them like any robot).
	"Guard Drone": {"base": "Warden", "family": "robot"},
	"Repair Drone": {"base": "Mender", "family": "robot",
		"moves": {"mn_pulse": "rd_pulse"}},
	# The Leechling, region 2's swarm: small, cheap, weak. It darts about you at `ring` m, and when
	# its turn comes (a special token: two at a time at most) hops at the red circle where you
	# stand (latch_range, latch_flight s; a missed hop leaves it lying latch_recover s). A hop that
	# lands bites (latch_mult, blockable: a parry stuns it) and clamps on unless your guard is up.
	# Latched (Latch: three at most per host) it drains every drain_tick s for drain_mult of a blow
	# (halved, then quartered for the 2nd and 3rd) and heals itself drain_heal of that; it holds no
	# attack slot. Each of your attacks takes 1 off shake_hits (2 for a finisher or a charged
	# blow), so three swings (or two when one is a finisher) throw it off; it lies shaken_stun s
	# stunned and cannot latch again for `relatch` s.
	# The Brood Frog (step 289): the Gloom Matriarch's call. A skirmisher with one telegraphed hop-bite
	# (a short held crouch), then it hops back out. Weak (low damage), and each bite that lands
	# slows you (slow_time s of Chill). It holds an attack slot like any biter; it never leashes.
	"Brood Frog": {"pack_roles": ["striker", "flanker"], "pattern": "skirmish", "sight": 14.0, "cone": 360.0, "hearing": 10.0, "notice": 0.2,
		"leash": 40.0, "turn": 10.0, "ring": 3.0, "no_squad": true,
		"reach": 1.5, "windup": 0.6, "recover": 0.7, "hop_back": 2.8, "slow_time": 2.0,
		"special": "none", "special_range": [0.0, -1.0], "special_cd": [99.0, 99.0], "tell": 0.6},
	"Leechling": {"pack_roles": ["striker", "flanker"], "pattern": "leech", "sight": 10.0, "cone": 360.0, "hearing": 6.0, "notice": 0.3,
		"leash": 18.0, "turn": 10.0, "ring": 3.2, "no_squad": true,
		"special": "latch", "special_range": [0.0, 6.5], "special_cd": [1.8, 3.0], "tell": 0.55,
		"latch_range": 5.5, "latch_flight": 0.25, "latch_radius": 0.9, "latch_mult": 0.5, "latch_recover": 0.7,
		"drain_tick": 0.8, "drain_mult": 0.3, "drain_heal": 0.5, "shake_hits": 3, "shaken_stun": 0.9, "relatch": 3.0},
	# Step 128 (PLAN-region2): the Rootstalker, region 2's emerger and grappler (pattern stalk). It
	# runs under the ground as a root ridge (under_speed m/s; it can't be hit), circling at `ring`
	# until its grab is ready. The grab: a root snare (FloorHazard.root_snare) springs where you
	# stand, its red ring closing for 0.8 s, then it snaps and Binds whoever is still in it (1.5 s,
	# a refresh, never a stack); meanwhile the ridge runs in to grab_beside m from the snare and it
	# tears up out of the ground as it snaps (grab_punish s it can be hit and can't act). Up top it
	# rakes whoever is in reach (a two-blow string), then sinks after the string or surface_time s.
	# A pinner: a Bound player gives the pack one more melee slot (GroupTactics opening), so the
	# pack piles in. No grab while you're Bound or for grab_grace s after any Rootstalker's snare
	# lets go, so two of them can't chain Bind.
	"Rootstalker": {"pack_roles": ["pinner"], "pattern": "stalk", "sight": 9.0, "cone": 360.0, "hearing": 8.0, "notice": 0.45,
		"leash": 18.0, "turn": 8.0, "ring": 5.0, "no_squad": true,
		"reach": 2.0, "windup": 0.6, "recover": 0.9,
		"string": ["rs_rake", "rs_drag"], "string_time": [0.45, 0.6], "string_mult": [0.75, 1.1],
		"string_reach": [0.0, 0.4], "string_arc": [70.0, 50.0],
		"special": "grab", "special_range": [1.5, 8.0], "special_cd": [2.5, 4.0], "tell": 0.8,
		"under_speed": 5.5, "surface_time": 3.2, "sink_time": 0.8,
		"grab_beside": 1.7, "grab_punish": 0.8, "grab_grace": 1.5,
		"sounds": {"burrow_rumble": "stalk_creep"}},
	# Step 125 (PLAN-region2): evolved kinds. Each runs its parent's brain with its own numbers,
	# moves, sounds and model, and changes the question its parent asks.
	# Sporewing: Stormwing's orbit and dive, but the dive drops spore_count spore bombs along its
	# line; each lands as a red circle that blooms into a poison cloud (spore_radius) spore_bloom s
	# later, so two crossing make an X of clouds. Every rain_every-th special is a spore rain:
	# rain_count red circles round you (one on you), bombs fall and bloom the same way.
	"Sporewing": {"base": "Stormwing", "sight": 15.0, "orbit": 8.5, "bolt_cd": 1.8,
		"special_cd": [6.5, 8.5], "tell": 1.05, "dive_speed": 17.0,
		"dive_spores": true, "spore_count": 4, "spore_bloom": 0.8, "spore_radius": 1.5,
		"rain_every": 3, "rain_count": 3, "rain_spread": 2.6, "rain_tell": 1.1,
		"moves": {"sw_spit": "sp_spit", "sw_rear": "sp_rear", "sw_feint": "sp_feint", "sw_dive": "sp_dive"}},
	# Hollowstump: Tidepot's sidle and spout, but it spits poison (Poison on a hit, a green
	# spray) and pressed it doesn't clam up: roots burst round it (clam_style "roots": a red ring
	# fills over clam_time, then Bind bind_time s inside it; it is not guarded meanwhile). Every
	# roots_every-th special is a root lane: a red lane fills toward you, then roots tear up
	# along it (Bind bind_time s).
	"Hollowstump": {"base": "Tidepot", "sight": 9.5, "leash": 11.0, "keep": [3.0, 6.5],
		"special_cd": [3.5, 5.0], "tell": 0.85,
		"jet_length": 8.5, "jet_mult": 1.3, "jet_push": 5.0, "jet_status": Enums.Status.POISON,
		"clam_style": "roots", "clam_time": 1.1, "clam_radius": 2.6, "clam_mult": 0.6, "bind_time": 1.2,
		"roots_every": 3, "roots_length": 9.0, "roots_width": 1.4, "roots_tell": 1.1, "roots_mult": 0.8,
		"moves": {"tp_ready": "hs_ready", "tp_snap": "hs_snap", "tp_aim": "hs_aim", "tp_jet": "hs_spit",
			"tp_clam": "hs_root", "tp_burst": "hs_burst", "tp_unfold": "hs_unfold"},
		"sounds": {"pot_gurgle": "stump_creak", "water_jet": "poison_spit"}},
	# Bogmarshal: the Warcaller's brain (a commander: it keeps behind its squad, gives orders, leaves
	# the Torpor sigil and the rally horn) with a heavier staff string and two changes.
	# field_style "spores": the banner turn plants a spore field instead: spore_count red circles
	# (spore_bloom s) laid between its squad and you, each blooming into a poison cloud.
	# Every burrow_every-th special (with 2+ squad members free and no order standing) is the
	# Burrow order: burrow_tell s held tell while up to burrow_max of its squad sink into the mud
	# and run under it to a ring (burrow_ring m, open arc facing where you look) round where you
	# stood; a mud ripple and a red circle show every spot from the first moment, and each
	# surfaces burrow_gap s after the last, as the circle fills (punish window burrow_punish).
	"Bogmarshal": {"base": "Warcaller", "sight": 12.0, "turn": 4.5, "behind": 7.0, "engage": 3.8,
		"reach": 2.4, "windup": 0.55, "recover": 1.0,
		"string_time": [0.46, 0.46, 0.6], "string_mult": [1.0, 1.0, 1.35],
		"special_cd": [5.0, 6.5], "tell": 1.0,
		"banner_cd": 14.0, "field_style": "spores", "spore_count": 3, "spore_radius": 1.7, "spore_bloom": 1.0,
		"spore_spread": 2.3, "spore_lead": 4.0,
		"burrow_every": 3, "burrow_max": 4, "burrow_tell": 1.1, "burrow_sink": 0.5, "burrow_ring": 3.4,
		"burrow_gap": 0.25, "burrow_punish": 0.55, "burrow_range": 14.0, "burrow_speed": 12.0,
		"burrow_arc": 270.0, "burrow_radius": 1.0,
		"moves": {"wc_ready": "bm_ready", "wc_sweep": "bm_sweep", "wc_sweep2": "bm_sweep2", "wc_thrust": "bm_thrust",
			"wc_order": "bm_order", "wc_burrow": "bm_burrow", "wc_slam": "bm_slam", "wc_throw": "bm_throw", "wc_horn": "bm_horn"},
		"sounds": {"war_drum": "bog_drum", "flask_smash": "spore_pod"}},
	# Step 222 (PLAN-region3 R3-07): the evolved experiments (family "experiment": Burn x1.5, GDD 14).
	# Voltoad: the Gloomtoad's brain. Its flop leaves a SHOCK puddle (pool_style "shock": standing in it
	# adds a Shock stack every puddle_tick s) instead of a toxic pool, its tongue conducts (tongue_shock
	# Shock stacks on whoever it drags if they stand in a puddle when it lands), and every croak_every-th
	# special is the charged croak: croak_tell s held while a red line fills between every live puddle
	# (and the toad when there is only one), then the arc hits everyone on a line (croak_mult, unblockable,
	# croak_shock stacks).
	"Voltoad": {"base": "Gloomtoad", "family": "experiment", "sight": 10.0,
		"special_cd": [4.0, 5.5], "tell": 1.0, "flop_mult": 1.5,
		"pool_style": "shock", "pool_radius": 1.8, "pool_time": 9.0, "pool_max": 3, "puddle_tick": 1.0,
		"tongue_shock": 2,
		"croak_every": 3, "croak_tell": 1.3, "croak_width": 1.0, "croak_mult": 0.8, "croak_shock": 1,
		"moves": {"gt_ready": "vt_ready", "gt_swipe": "vt_swipe", "gt_crouch": "vt_crouch", "gt_leap": "vt_leap",
			"gt_flop": "vt_flop", "gt_aim": "vt_aim", "gt_tongue": "vt_tongue", "gt_slam": "vt_slam",
			"gt_croak": "vt_croak"},
		"sounds": {"toad_croak": "volt_croak", "toad_flop": "volt_flop"}},
	# Splicerling: the Leechling's latch, but the drain takes MP too (drain_mp: share of max MP per tick, scaled
	# like the HP drain by its seat) and latched it makes you Shock-conductive for conduct_time s (every Shock
	# stack from an enemy counts one extra). Packs of 8-12 (the recipes), hatched from specimen tanks.
	"Splicerling": {"base": "Leechling", "family": "experiment", "drain_mp": 0.035, "conduct_time": 2.0,
		"drain_mult": 0.32, "latch_mult": 0.55,
		"moves": {"lt_coil": "sl_coil", "lt_hop": "sl_hop", "lt_cling": "sl_cling", "lt_drain": "sl_drain",
			"lt_jolt": "sl_jolt", "lt_fling": "sl_fling"},
		"sounds": {"leech_drain": "splice_drain"}},
	# Cablestalker: the Rootstalker's stalk, but it runs the floor's conduits (under_style "conduit": a sparking
	# line, not a ridge), its grab is a cable snare (the same 0.8 s ring and Bind 1.5 s) and then the cable
	# drags you drag_dist m toward a laser's warn line or its pack (drag_speed m/s), never into a live laser.
	# Bind rule: not in a room with a Bind hazard on Normal (Encounter.roots_allowed; and no laser room on Normal: Encounter.lasers_allowed).
	"Cablestalker": {"base": "Rootstalker", "family": "experiment", "under_style": "conduit", "under_speed": 6.0,
		"snare_style": "cable", "drag_dist": 4.0, "drag_speed": 9.0, "drag_stop_pad": 0.8,
		"moves": {"rs_ready": "cs_ready", "rs_rake": "cs_rake", "rs_drag": "cs_drag", "rs_burst": "cs_burst",
			"rs_sink": "cs_sink"},
		"sounds": {"burrow_rumble": "conduit_hum", "stalk_burst": "conduit_burst"}},
	# Step 304 (PLAN-region4 R4-07): Ascended batch 2 (family "" : not an experiment, no Burn weakness).
	# Aurorawing: the Sporewing's orbit and dive without the spores. Every curtain_every-th special it draws
	# aurora curtains instead: curtain_count red lines (one more on Hard+) fill over curtain_tell s round your
	# lane (curtain_lane m either side), then each stands as a wall of light for curtain_time s; touching it
	# Chills you (chill_time) and costs curtain_share of max HP (at most every curtain_gap s).
	"Aurorawing": {"base": "Sporewing", "pack_roles": ["striker", "herder", "zoner"], "family": "", "sight": 15.0, "orbit": 8.5, "bolt_cd": 1.7,
		"special_cd": [6.0, 8.0], "tell": 1.05, "dive_speed": 17.5,
		"dive_spores": false, "rain_every": 0,
		"curtain_every": 2, "curtain_count": 2, "curtain_tell": 1.4, "curtain_lane": 3.2, "curtain_length": 11.0,
		"curtain_width": 0.9, "curtain_time": 6.0, "curtain_share": 0.04, "curtain_gap": 0.9, "chill_time": 2.5,
		"moves": {"sw_spit": "au_spit", "sw_rear": "au_rear", "sw_feint": "au_feint", "sw_dive": "au_dive"}},
	# Zenith Marshal: the Bogmarshal's brain and staff string, but no spore field or burrow: its banner
	# carries one Royal aspect that cycles Sun, Moon, Star each time it is planted (banner_cd). Its squad
	# standing in the banner's field (banner_radius) strikes with it: Sun burns, Moon pulls you in
	# (aspect_pull m toward the striker, never past it), Star shocks and links the strikers (a Shock stack
	# on you, and aspect_link: a second stack when two aspected strikers hit within link_time s). Break
	# the banner (it takes the Warcaller's hits) or kill the marshal and the aspect ends.
	"Zenith Marshal": {"base": "Bogmarshal", "family": "", "sight": 12.0, "turn": 4.5, "behind": 7.0, "engage": 3.8,
		"reach": 2.4, "windup": 0.55, "recover": 1.0,
		"string_time": [0.46, 0.46, 0.6], "string_mult": [1.0, 1.0, 1.4],
		"special_cd": [4.5, 6.0], "tell": 1.0,
		"banner_cd": 13.0, "field_style": "", "burrow_every": 0, "banner_aspect": true,
		"aspect_burn": 0.35, "aspect_pull": 2.4, "aspect_link": 1, "link_time": 1.2,
		"moves": {"wc_ready": "zm_ready", "wc_sweep": "zm_sweep", "wc_sweep2": "zm_sweep2", "wc_thrust": "zm_thrust",
			"wc_order": "zm_order", "wc_burrow": "zm_burrow", "wc_slam": "zm_slam", "wc_throw": "zm_throw",
			"wc_horn": "zm_horn"},
		"sounds": {"war_drum": "zenith_drum", "flask_smash": "zenith_chime"}},
	# Starmote: the Splicerling's latch and MP drain, hatched from fallen-star husks (EggCluster style "husk").
	# When one dies, every other Starmote within flare_range m flares: a red ring (flare_radius, filling over
	# flare_tell s, never shortened) and then a small blast (flare_share of max HP, unblockable). A mote that
	# dies during its own fuse never blasts, so kill them all at once, or apart, and stand clear.
	"Starmote": {"base": "Splicerling", "family": "", "drain_mp": 0.03, "conduct_time": 0.0,
		"drain_mult": 0.34, "latch_mult": 0.58,
		"flare_range": 4.0, "flare_radius": 1.9, "flare_tell": 0.9, "flare_share": 0.06,
		"moves": {"sl_coil": "tm_coil", "sl_hop": "tm_hop", "sl_cling": "tm_cling", "sl_drain": "tm_drain",
			"sl_jolt": "tm_jolt", "sl_fling": "tm_fling", "lt_coil": "tm_coil", "lt_hop": "tm_hop",
			"lt_cling": "tm_cling", "lt_drain": "tm_drain", "lt_jolt": "tm_jolt", "lt_fling": "tm_fling",
			"tm_flare": "tm_flare"},
		"sounds": {"leech_drain": "star_drain"}},
	# Step 312 (PLAN-region4 R4-08): Ascended batch 3 (family "": no experiment or robot rules).
	# Comet Toad: the Voltoad's swipe and tongue. Every comet_every-th special is the comet drop: it leaps out of
	# sight (comet_up s, untargetable), a faint ring follows you for comet_follow s (at most comet_speed m/s, within
	# comet_range m of its home), then locks and a red circle (comet_radius) fills for comet_lock s, never shortened.
	# It lands there (comet_mult, unblockable) and leaves a crater: a Starhook anchor for crater_time s. It is open
	# for comet_open s after landing.
	"Comet Toad": {"base": "Voltoad", "family": "", "sight": 11.0, "special_cd": [4.0, 5.5], "tell": 1.0,
		"pool_style": "", "pool_radius": 1.6, "pool_time": 6.0, "pool_max": 2, "tongue_shock": 0, "croak_every": 0,
		"comet_every": 2, "comet_up": 0.5, "comet_follow": 1.6, "comet_lock": 0.8, "comet_speed": 7.0,
		"comet_range": 14.0, "comet_radius": 2.3, "comet_mult": 1.7, "comet_open": 1.6, "crater_time": 12.0,
		"moves": {"gt_ready": "cx_ready", "gt_swipe": "cx_swipe", "gt_crouch": "cx_crouch", "gt_leap": "cx_leap",
			"gt_flop": "cx_flop", "gt_aim": "cx_aim", "gt_tongue": "cx_tongue", "gt_slam": "cx_slam",
			"gt_croak": "cx_crouch"},
		"sounds": {"toad_croak": "comet_whoosh", "toad_flop": "comet_impact"}},
	# Voidstalker: the Cablestalker's run along the floor, as moonlight (under_style "moonlight": a pale seam of
	# light), a snare (the same 0.8 s ring, Bind 1.5 s) and a drag toward the nearest EDGE within edge_scan m:
	# the drag stops edge_pad m short of it, whatever the drag distance (the Edge rule: no move takes you off an
	# isle). With no edge near it drags toward its pack, as the Cablestalker does.
	"Voidstalker": {"base": "Cablestalker", "family": "", "under_style": "moonlight", "under_speed": 6.4,
		"snare_style": "moon", "drag_dist": 4.2, "drag_speed": 9.0, "drag_stop_pad": 0.8,
		"edge_scan": 9.0, "edge_pad": 1.6,
		"moves": {"rs_ready": "vd_ready", "rs_rake": "vd_rake", "rs_drag": "vd_drag", "rs_burst": "vd_burst",
			"rs_sink": "vd_sink"},
		"sounds": {"burrow_rumble": "moon_hum", "stalk_burst": "moon_burst"}},
	# Prism Sentry: the Sentry's post, sweep, alarm and sight line, but the lock is a beam of light that bounces
	# off mirrors (SunMirror, up to prism_bounces times, prism_range m in all). The red lane is drawn along the
	# whole traced path as it fills. The beam is traced again as it fires: a mirror turned meanwhile can send it
	# back through the Sentry (prism_backfire share of its max HP, and it is stunned prism_stun s). A Sunlens
	# Blind while the lane fills fizzles the shot. Plates are off (it is a lens, not armour).
	"Prism Sentry": {"base": "Sentry", "family": "", "plates": 0, "special": "prism", "tell": 1.0,
		"sight": 16.0, "lock_range": 16.0, "lock_time": 1.1, "lock_width": 1.0, "lock_mult": 2.1,
		"prism_range": 22.0, "prism_backfire": 0.2, "prism_stun": 2.5, "lock_recover": 1.0,
		"moves": {"sn_aim": "pm_aim", "sn_lock": "pm_lock", "sn_recoil": "pm_recoil", "sn_deploy": "pm_deploy"},
		"sounds": {"sentry_lock": "prism_charge", "sentry_shot": "prism_beam"}},
	# Step 311 (PLAN-region4 R4-06): Ascended batch 1 (family "": no experiment rules).
	# Cloudmaw: the Siltmaw's burrow and bite. Its surfacing is a breach (Ascended1.breach): a red shadow of
	# breach_radius fills under you for the tell; if you stand within breach_probe m of an isle edge the breach
	# is pulled toward the rim and bigger (breach_edge_radius). It hurts (breach_mult) and never shoves, and the
	# heave (a sideways fling) is off: no move of its pushes you off an isle.
	"Cloudmaw": {"base": "Siltmaw", "family": "", "sight": 9.0, "under_speed": 5.8, "surface_time": 2.6,
		"special_cd": [1.6, 2.6], "tell": 1.0, "breach": true, "breach_radius": 1.5, "breach_edge_radius": 2.3,
		"breach_probe": 3.2, "breach_mult": 1.5, "burst_punish": 0.8, "heave_every": 0, "no_shove": true,
		"moves": {"sm_gape": "cm_gape", "sm_bite": "cm_bite", "sm_snap": "cm_snap", "sm_burst": "cm_burst",
			"sm_sink": "cm_sink"},
		"sounds": {"burrow_rumble": "cloud_shadow", "burrow_burst": "cloud_breach"}},
	# Starshell Sentinel: the Brinecrab's claw guard and slam, plus a star-glass shell. While the shell is on it
	# catches every shot (SHOT and BLAST weapons) from any side and throws it back (reflect_mult of a blow, at most
	# every reflect_gap s). The Starhook's pull tears it off: shell_off s Exposed with the claw guard down, then it
	# regrows. Spells are never caught.
	"Starshell Sentinel": {"base": "Brinecrab Sentinel", "family": "", "sight": 9.0, "guard_mult": 0.25,
		"shell_off": 4.0, "reflect_mult": 0.55, "reflect_gap": 0.8,
		"moves": {"bc_ready": "sh_ready", "bc_snip": "sh_snip", "bc_block": "sh_block", "bc_slam": "sh_slam",
			"bc_stuck": "sh_stuck", "bc_crouch": "sh_crouch", "bc_scuttle": "sh_scuttle", "bc_sweep": "sh_sweep",
			"bc_swept": "sh_swept", "bc_ready_off": "sh_torn"}},
	# Skyrake: the Gullrake's flock and rake with a longer, readier line (the tell marks it red on the ground, then
	# the dive follows it faster). On Hard and up a second Skyrake whose bearing from you differs by at least
	# cross_angle degrees dives down its own line at the same moment: a cross, the safe square is between the arms.
	"Skyrake": {"base": "Gullrake", "family": "", "sight": 14.0, "orbit": 4.2, "tell": 0.95, "rake_speed": 15.0,
		"rake_mult": 1.0, "rake_length": 13.0, "rake_width": 1.3, "land_time": 0.9, "cross": true, "cross_angle": 55.0,
		"special_cd": [2.8, 4.2],
		"moves": {"gr_rear": "sk_rear", "gr_rake": "sk_rake", "gr_land": "sk_land"},
		"sounds": {}},
	"Sluiceguard": {"pattern": "brute", "sight": 10.0, "cone": 140.0, "hearing": 8.0, "notice": 0.5,
		"leash": 0.0, "turn": 3.0, "ring": 4.0,
		"reach": 2.4, "windup": 0.6, "recover": 0.8,
		"special": "boss", "special_range": [0.0, 14.0], "special_cd": [4.0, 6.0], "tell": 1.0,
		"charge_speed": 14.0, "leads_underling": true},
	# Step 149: Blightroot Hollow's mini-boss. Rooted: it turns slowly (its back is a place to stand)
	# and its bark guards the front arc (the claw-guard hook); thorn lines, a root ring, the Uproot charge.
	# Step 249 (R3-15b): the Crucible's second mini-boss. The Bulwark's guard and shield bash, much slower to turn;
	# its Lockdown, sweep and vent are Custodian's. Plated all round but the back (plate_arc), so its back panel
	# (open while it vents) is the soft spot.
	"Custodian": {"pattern": "guard", "family": "robot", "plates": 6, "plate_arc": 200.0, "sight": 14.0, "cone": 160.0,
		"hearing": 10.0, "notice": 0.5, "leash": 0.0, "turn": 1.3, "ring": 5.0,
		"reach": 3.6, "windup": 0.75, "recover": 1.0, "bash_shove": 9.0, "guard_arc": 130.0, "guard_mult": 0.2,
		"special": "boss", "special_range": [0.0, 30.0], "special_cd": [3.0, 4.2], "tell": 1.0},
	"Thornwarden": {"pattern": "brute", "sight": 10.0, "cone": 140.0, "hearing": 8.0, "notice": 0.5,
		"leash": 0.0, "turn": 1.3, "ring": 4.0,
		"reach": 2.6, "windup": 0.75, "recover": 0.9,
		"guard_arc": 140.0, "guard_mult": Tuning.THORNWARDEN_BARK_MULT,
		"special": "boss", "special_range": [0.0, 14.0], "special_cd": [2.5, 3.5], "tell": 1.0,
		"charge_speed": 12.0},
	# Step 246 (R3-15): the Crucible's first mini-boss, an experiment out of a tank. Quick and twitchy (it
	# turns fast, its claw swipe is short); the pipe run, pounce chain and graft surge are PatientNine's.
	"Patient Nine": {"pattern": "skirmish", "family": "experiment", "sight": 12.0, "cone": 160.0, "hearing": 10.0,
		"notice": 0.4, "leash": 0.0, "turn": 9.0, "ring": 3.2,
		"reach": 2.2, "windup": 0.5, "recover": 0.7, "hop_back": 3.0,
		"special": "boss", "special_range": [0.0, 30.0], "special_cd": [2.4, 3.4], "tell": 0.8},
}


## Kinds that deliberately run on Gristlehop's profile (the boss and its adds drive themselves).
## Anything else without a DATA entry is a data bug and errors in `of`.
const DEFAULT_PROFILE_KINDS := ["Spire Leviathan", "Spout Pup", "Gloam Matriarch", "Specimen Zero", "Solarch", "Astrarch", "Lunarch", "Zenith Sovereign", "Tolmarrow", "Bellwether", "Lode Warden", "Wickgulper", "Klaxon", "Vesper"]


## The profile of `kind`, or {} if the kind has none.
static func lookup(kind: String) -> Dictionary:
	return _resolved(kind)


## Resolved evolved profiles (`base` merged in), built once.
static var _merged := {}


## The kind it evolved from (`base`), or "" for a kind of its own.
static func base_of(kind: String) -> String:
	return String(DATA.get(kind, {}).get("base", ""))


## Its line from the root down: ["Stormwing", "Sporewing"]. A loop in `base` is a data bug.
static func lineage(kind: String) -> Array:
	var out: Array = [kind]
	var k := base_of(kind)
	while k != "":
		if k in out or not DATA.has(k):
			push_error("EnemyProfiles: bad base chain for '%s'" % kind)
			break
		out.push_front(k)
		k = base_of(k)
	return out


static func _resolved(kind: String) -> Dictionary:
	if not DATA.has(kind):
		return {}
	if base_of(kind) == "":
		return DATA[kind]
	if not _merged.has(kind):
		var p := {}
		for k in lineage(kind):
			var own: Dictionary = DATA[k]
			for key in own:
				p[key] = own[key]
		_merged[kind] = p
	return _merged[kind]


## The profile of `kind`. An unknown kind is a data bug: it errors loudly (push_error) and then
## still returns Gristlehop's profile so the game keeps running.
static func of(kind: String) -> Dictionary:
	var p: Dictionary = _resolved(kind)
	if p.is_empty():
		if kind in DEFAULT_PROFILE_KINDS:
			return DATA["Gristlehop"]
		push_error("EnemyProfiles: no profile for kind '%s' (falling back to Gristlehop)" % kind)
		return DATA["Gristlehop"]
	return p


## A commander (GDD 17 C): leads a squad, calls orders. Profile flag `commander`.
static func is_commander(kind: String) -> bool:
	return bool(lookup(kind).get("commander", false))


## Region 3's rule families (docs/PLAN-region3.md; profile key `family`): &"robot" (plates, half Poison/Bleed,
## short-circuits at 3 Shock, wrecks that may reboot) and &"experiment" (Burn x1.5). R3-01 only defines the
## flag; R3-04 gives the rules and R3-05..07 tag the kinds. Every other kind is &"" (no family rules).
const FAMILIES := [&"robot", &"experiment"]


static func family(kind: String) -> StringName:
	return StringName(lookup(kind).get("family", ""))


static func is_robot(kind: String) -> bool:
	return family(kind) == &"robot"


static func is_experiment(kind: String) -> bool:
	return family(kind) == &"experiment"


## An underling's duty (profile key `duty`; every underling also carries `underling: true`): &"ward" (a bodyguard that shields its commander,
## flees when it falls) or &"mend" (a healer); &"" for any other kind.
## Whether this kind takes a Warden or Mender of its own: every commander, plus leaders that are not
## commanders (no squad, no orders) but still bring one (the Sluiceguard, step 240).
static func leads_underling(kind: String) -> bool:
	return is_commander(kind) or bool(lookup(kind).get("leads_underling", false))


static func underling_duty(kind: String) -> StringName:
	return StringName(lookup(kind).get("duty", ""))


## Whether a sentry at `at` facing `facing` perceives a player at `target` moving at `speed`:
## seen (in range, in the cone, `clear` line) or heard (in hearing range and making noise).
static func perceives(p: Dictionary, at: Vector3, facing: Vector3, target: Vector3, speed: float,
		clear: bool, range_mult: float = 1.0) -> bool:
	var to := target - at
	to.y = 0.0
	var dist := to.length()
	if dist <= p.hearing * range_mult and speed >= HEAR_SPEED:
		return true
	if dist > p.sight * range_mult or not clear:
		return false
	if p.cone >= 360.0 or dist < 0.01:
		return true
	var f := Vector3(facing.x, 0, facing.z).normalized()
	return rad_to_deg(f.angle_to(to.normalized())) <= p.cone * 0.5


## Whether a chase has gone too far from home: the target is past the leash and so are we
## (well past half of it), so it doesn't give up the moment you step over the line.
static func past_leash(p: Dictionary, home: Vector3, me: Vector3, target: Vector3) -> bool:
	if p.leash <= 0.0 or home == Vector3.INF:
		return false
	return _flat(target - home) > p.leash and _flat(me - home) > p.leash * 0.5


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


# --- Attack tokens ----------------------------------------------------------------------

## target instance id → {"melee": [WeakRef to each holder], "ranged": [...]} (weak, so a freed
## enemy never needs looking up by a stale id).
static var _tokens := {}


static func _held(target: Object, kind: String) -> Array:
	var t: Dictionary = _tokens.get(target.get_instance_id(), {})
	var held: Array = t.get(kind, []).filter(func(w): return _alive(w.get_ref()))
	t[kind] = held
	_tokens[target.get_instance_id()] = t
	return held


## Takes a slot to attack `target` ("melee" or "ranged"). True if it has one (or already had).
static func take_token(target: Object, me: Object, kind: String) -> bool:
	var held := _held(target, kind)
	for w in held:
		if w.get_ref() == me:
			return true
	if held.size() >= limit(kind) + bonus(target, kind) + opening_bonus(target, kind):
		return false
	held.append(weakref(me))
	return true


static func has_token(target: Object, me: Object, kind: String) -> bool:
	return _held(target, kind).any(func(w): return w.get_ref() == me)


## Who has asked for a slot and got none (step 562): target instance id → {kind: [WeakRef...]}. When slots are short the starving
## go first, then whoever is on your screen, so what you can't see doesn't swing first; Enemy.want_rank says which it is.
static var _wants := {}


## True while the free slots are spoken for by enemies that should go before `me`. Asking also puts `me` in the queue.
static func must_wait(target: Object, me: Enemy, kind: String) -> bool:
	var by_kind: Dictionary = _wants.get_or_add(target.get_instance_id(), {})
	var queue: Array = (by_kind.get(kind, []) as Array).filter(func(w):
		var o = w.get_ref()
		return _alive(o) and o.want_rank(kind) >= 0 and not has_token(target, o, kind))
	if not queue.any(func(w): return w.get_ref() == me):
		queue.append(weakref(me))
	by_kind[kind] = queue
	var free := limit(kind) + bonus(target, kind) + opening_bonus(target, kind) - holders(target, kind)
	return free > 0 and queue.filter(func(w): return _goes_before(w.get_ref(), me, kind)).size() >= free


## Among those who have waited too long, the longest wait goes first.
static func _goes_before(a: Enemy, b: Enemy, kind: String) -> bool:
	var ra := a.want_rank(kind)
	var rb := b.want_rank(kind)
	return ra > rb or ra == 2 and rb == 2 and float(a._want[kind][0]) < float(b._want[kind][0]) - 0.001


## A commander's Press order (GDD 17 C): extra slots on one target while it runs.
static var _bonus := {}


static func set_bonus(target: Object, kind: String, n: int) -> void:
	_bonus[target.get_instance_id()] = {kind: n}


static func bonus(target: Object, kind: String) -> int:
	return int(_bonus.get(target.get_instance_id(), {}).get(kind, 0))


static func clear_bonus() -> void:
	_bonus.clear()


## An opening (GDD 17 H): a pinned player gives the crowd one more melee slot.
static func opening_bonus(target: Object, kind: String) -> int:
	return 1 if kind == "melee" and GroupTactics.opening(target) else 0


static func limit(kind: String) -> int:
	match kind:
		"melee": return MELEE_TOKENS
		"special": return SPECIAL_TOKENS
	return RANGED_TOKENS


## Gives a slot back (after the blow's recovery, or on death); just one kind if `only` is set.
static func drop_token(me: Object, only: String = "") -> void:
	for k in _tokens:
		for kind in _tokens[k]:
			if only != "" and kind != only:
				continue
			_tokens[k][kind] = _tokens[k][kind].filter(func(w): return w.get_ref() != me and w.get_ref() != null)


static func holders(target: Object, kind: String) -> int:
	return _held(target, kind).size()


static func _alive(o: Object) -> bool:
	return o != null and not (o is Combatant and (o as Combatant).is_dead()) \
		and not (o is Node and (o as Node).is_queued_for_deletion())
