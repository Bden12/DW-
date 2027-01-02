class_name SfxSynth
extends RefCounted
## Sound effects synthesised in code (step 19, docs/audio/README.md): no recorded assets, every
## sound is original. Each is built like a designed sound effect, in layers:
##   transient - a few ms of bright noise: the "snap" that says when the contact happened
##   body      - the weight: a pitched thump falling in pitch, band-passed noise, or ringing
##               partials (modal synthesis: a struck object rings at a few inharmonic frequencies)
##   tail      - a short low-passed decay so it doesn't stop dead
## Every sound has VARIANTS seeded variations (different noise, small shifts in pitch, decay and
## filtering); Sfx picks one at random and adds a few % of pitch and volume, so repeated hits
## and footsteps don't machine-gun.

const RATE := 22050
const VARIANTS := 5
## Footsteps play every second or so: they get more variants (round 3, baked only; a recipe
## renders any variant from its seed), so no two steps in a row start the same.
const STEP_VARIANTS := 12

## name → length in seconds (the recipe in _render decides the layers).
const SOUNDS := {
	# Step 50 (round 2): a swing per melee family, a shot and a blast per gun (baked; the
	# GDScript fallback is the RECIPE_OF sound they stand in for).
	"swing_longblade": 0.3, "swing_twinblades": 0.3, "swing_greatblade": 0.5, "swing_spear": 0.2,
	"swing_rapier": 0.2, "swing_lance": 0.3, "swing_warhammer": 0.5, "swing_mace": 0.4,
	"swing_flail": 0.5, "swing_gauntlets": 0.2, "swing_talons": 0.25, "swing_breakers": 0.35, "swing_staff": 0.45, "swing_wand": 0.28,
	"fire_handcannon": 0.5, "fire_rifle": 0.8, "fire_scattergun": 0.8, "fire_launcher": 0.7,
	"fire_lobber": 0.5, "fire_burner": 0.8, "blast_launcher": 1.2, "blast_lobber": 1.0,
	# Step 45: a contact sound per weapon family, a layer for what it struck (SfxHits).
	"hit_longblade": 0.32, "hit_twinblades": 0.24, "hit_greatblade": 0.5, "hit_spear": 0.26,
	"hit_rapier": 0.24, "hit_lance": 0.4, "hit_warhammer": 0.55, "hit_mace": 0.42, "hit_flail": 0.45,
	"hit_gauntlets": 0.28, "hit_talons": 0.26, "hit_breakers": 0.5, "hit_handcannon": 0.22,
	"hit_rifle": 0.26, "hit_scattergun": 0.3, "hit_launcher": 0.5, "hit_lobber": 0.45, "hit_burner": 0.5,
	"impact_flesh": 0.22, "impact_shell": 0.26, "impact_spirit": 0.34, "impact_earth": 0.3, "impact_heavy": 0.4,
	"hit_slash": 0.28, "hit_blunt": 0.38, "hit_shot": 0.18, "crit_ring": 0.45, "block": 0.42,
	"hit_pierce": 0.22, "hit_crush": 0.5, "hit_force": 0.26, "blast": 0.9,
	"hurt": 0.3, "kill": 0.6, "whoosh": 0.2, "whoosh_heavy": 0.32, "guard_up": 0.3, "parry": 0.75,
	"step_grass": 0.14, "step_dirt": 0.13, "step_stone": 0.16, "step_wood": 0.2,
	"step_sand": 0.15, "step_water": 0.26, "step_metal": 0.22,
	"ui_move": 0.14, "ui_confirm": 0.5, "ui_back": 0.3, "ui_start": 2.2,
	"void_pass": 1.6,
	# Step 674: a point spent in an ascendancy, and its capstone, each form's own (baked: the forge's `ascend`).
	"ascend_pyrefang": 1.6, "ascend_magmaul": 1.6, "ascend_flarelock": 1.6, "ascend_ashveil": 1.6,
	"ascend_cap_pyrefang": 2.6, "ascend_cap_magmaul": 2.6, "ascend_cap_flarelock": 2.6, "ascend_cap_ashveil": 2.6,
	# Step 404, the Lantern Deep: the dark's heartbeat, a lamp catching, the beetle's call and its shutters, glass broken out.
	"hush_heart": 0.6, "lamp_catch": 0.8, "glim_chirr": 0.9, "glim_flare": 1.3, "deep_throw": 0.35, "seed_wake": 1.1, "cap_fuse": 1.15, "cap_blast": 1.5, "marrow_hum": 0.9, "lamp_work": 1.4, "seam_break": 0.9,
	# Step 412: slams, struck objects and spells landing (hit_blunt and hit_shot used to play for them all).
	"slam_heavy": 1.01, "slam_light": 0.60, "slam_water": 0.82, "beast_roar": 1.20, "strike_metal": 0.59, "strike_wood": 0.50,
	"hit_spell_fire": 0.54, "hit_spell_water": 0.55, "hit_spell_thunder": 0.52, "hit_spell_dark": 0.82, "hit_spell_ground": 0.73,
	"war_beat": 0.65, "flash_blast": 1.34, "jaw_snap": 0.58,
	"status_burn": 0.45, "status_bleed": 0.45, "status_spark": 0.3, "buff_self": 0.6,   # step 412
	"status_on": 0.45, "jolt": 0.42, "field_place": 0.35, "field_arm": 0.6,
	# A sound of its own for each debuff as a stack takes hold, a cleanse, an enemy buffed.
	"status_poison": 0.4, "status_chill": 0.45, "status_shock": 0.3, "status_numb": 0.5,
	"status_weaken": 0.45, "status_exposed": 0.35, "cleanse": 0.6, "buff_on": 0.55,
	# Step 67: a Warden's shield turns a blow, shatters when it dies; a Mender's healing pulse.
	"ward_block": 0.3, "ward_shatter": 0.85, "mend_pulse": 0.6,
	# Step 155 (Builds B8): the utility spells' casts.
	"spell_bolt": 0.35, "spell_flare": 1.2, "spell_pillar": 1.3, "spell_mend": 0.6,   # step 491: these three casts were silent
	"spell_whirl": 1.0, "spell_rot": 1.1, "spell_chain": 0.7, "spell_star": 1.05, "star_land": 1.2, "spell_ward": 0.9, "spell_chant": 0.9,   # step 548: the learned spells
	"spell_ring": 1.0, "spell_howl": 1.1,
	"spell_guard": 0.6, "spell_quick": 0.45, "spell_snare": 0.7, "spell_purge": 0.6, "spell_frost": 0.7,
	# The commander (GDD 17 C): an order's drum sting, the rally horn, a banner planted and
	# broken, a thrown sigil or flask smashing.
	"war_drum": 0.7, "war_horn": 1.5, "banner_plant": 0.5, "banner_break": 0.75, "flask_smash": 0.45,
	# Emergence (GDD 17 D): each spawn style's tell or arrival has its own sound.
	"burrow_rumble": 1.3, "burrow_burst": 0.6, "rise_crack": 1.25, "hatch_crack": 0.6,
	# Step 412: a machine, a beast's sac and a stone slab each break as what they are (all three used the urn).
	"break_metal": 0.9, "break_flesh": 0.7, "break_stone": 0.9,
	"mimic_breath": 1.2, "vent_rattle": 1.1,
	# Step 40: the Tidepot (an urn mimic) and the real urns it hides among.
	"water_jet": 0.9, "urn_smash": 0.6, "pot_gurgle": 0.9,
	# Step 42 (GDD 17 H): field reactions: poison catching fire, frost boiled off as steam.
	"flash_ignite": 0.8, "steam_hiss": 1.1,
	# Step 250 (plan row T1b): the Ember Trail laying a patch, and the patch burning an enemy.
	"ember_lay": 0.35, "ember_burn": 0.3,
	# Step 150 (GDD 22): the five status reactions.
	"react_shatter": 0.7, "react_conduct": 0.6, "react_blight": 0.8, "react_sunder": 0.55, "react_arc_bleed": 0.5, "react_overload": 0.75,
	# Step 285 (R1): the burst layer that rides each reaction (heavier, lower, a longer tail).
	"react_burst_shatter": 0.8, "react_burst_conduct": 0.7, "react_burst_blight": 0.9, "react_burst_sunder": 0.7,
	"react_burst_arc_bleed": 0.6, "react_burst_overload": 0.85,
	# Step 599: the first of the new pairs with sounds of their own.
	"react_cauterize": 0.5, "react_septic": 0.5, "react_rupture": 0.4, "react_burst_cauterize": 1.4, "react_burst_septic": 1.3, "react_burst_rupture": 1.2,
	# Step 600.
	"react_immolate": 0.4, "react_frostbite": 0.5, "react_exsanguinate": 0.4, "react_burst_immolate": 1.4, "react_burst_frostbite": 1.2,
	"react_burst_exsanguinate": 1.2,
	# Step 605.
	"react_slag": 0.4, "react_black_ice": 0.4, "react_deep_freeze": 0.4, "react_burst_slag": 1.4, "react_burst_black_ice": 1.0,
	"react_burst_deep_freeze": 1.6,
	# Step 606.
	"react_brittle": 0.4, "react_neurotoxin": 0.4, "react_short_out": 0.4, "react_burst_brittle": 1.0, "react_burst_neurotoxin": 1.0,
	"react_burst_short_out": 1.3,
	# Step 608.
	"react_lightning_rod": 0.4, "react_wither": 0.4, "react_blister": 0.4, "react_burst_lightning_rod": 1.2, "react_burst_wither": 1.3,
	"react_burst_blister": 1.1,
	# Step 569: a zap for each enemy Conduct reaches, a note for each Arc Bleed leap, a robot's plate, the steam reaction.
	"conduct_zap": 0.3, "arc_bleed_leap": 0.3, "plate_off": 0.55, "steam_burst": 1.6,
	# Step 221 (R3-05): the Sentry's ping (it sees you), lock (a rising tone, 0.8 s) and shot; the Bulwark's clank.
	"sentry_ping": 0.3, "sentry_lock": 0.85, "sentry_shot": 0.6, "bulwark_clank": 0.7,
	# Step 225 (R3-06): the Overseer's order (a rising two-tone call), its Focus ping (a hard lock-on beep).
	"overseer_order": 0.7, "overseer_focus": 0.6,
	# Step 167 (GDD 22 Element trees): the five keystone bursts.
	"elem_pyre": 1.2, "elem_tide": 1.3, "elem_storm": 1.1, "elem_maw": 1.3, "elem_quake": 1.2,
	# Step 132 (puzzle kit): a valve turning, a bloom plate stepped, a group solved or reset, a rot bulb
	# swelling and bursting, a vine wall rotting away.
	"valve_turn": 0.8, "plate_step": 0.35, "plate_solved": 0.9, "plate_reset": 0.6,
	"bulb_swell": 1.0, "bulb_burst": 0.9, "vine_rot": 1.2,
	# Step 44 (GDD 18): the Spire Leviathan's roar, breach and crash, and its crown breaking.
	"lev_roar": 1.9, "lev_breach": 1.1, "lev_crash": 0.9, "crystal_shatter": 1.0,
	# Step 51: the wall pipes charge and blast; a Spout Pup spits and its gob splashes down.
	"pipe_charge": 1.65, "pipe_beam": 1.6, "pup_spit": 0.8, "pup_splash": 1.0,
	# Step 46 (GDD 08 On-death effects): a Rustcarapace's shell bursting, a Mirebulb popping.
	"rust_burst": 0.95, "spore_pop": 0.85,
	# Step 125: the evolved kinds. A Sporewing's bomb shaken loose; a Hollowstump's creak, poison
	# spit and its roots tearing up.
	"spore_drop": 0.6, "stump_creak": 0.9, "poison_spit": 0.8, "root_burst": 0.9,
	# Step 127: the Gloomtoad's croak, belly-flop and tongue; the Leechling's chitter, latch, drain
	# and shake-off; an egg cluster's throb, smash and hatch.
	"toad_croak": 0.9, "toad_flop": 0.9, "toad_tongue": 0.55, "leech_chitter": 0.3, "leech_latch": 0.4,
	"leech_drain": 0.3, "leech_shake": 0.35, "egg_pulse": 0.7, "egg_smash": 0.6, "egg_hatch": 0.85,
	# Step 126: the Bogmarshal. Its muddy order drum, the spore pod it throws, the squad sinking
	# into the mud (a surge) and coming up out of it.
	"bog_drum": 0.8, "spore_pod": 0.55, "mud_surge": 1.4, "mud_surface": 0.7,
	# Step 128: the Rootstalker. Its ridge creeping under the soil (woody creaks over a low
	# rumble) and its tearing up out of the ground (splintering wood, a thud from below).
	"stalk_creep": 1.2, "stalk_burst": 0.75,
	# Step 222 (R3-07): the evolved experiments. A Voltoad's charged croak and flop, a Splicerling's
	# drain, a Cablestalker's conduit hum, its burst up out of the floor and the cable snapping tight.
	"volt_croak": 1.0, "volt_flop": 0.9, "splice_drain": 0.3, "conduit_hum": 1.0, "conduit_burst": 0.7,
	"cable_snap": 0.45,
	# Step 304 (R4-07): Ascended batch 2. The Aurorawing's curtain chime, the Zenith Marshal's drum and banner chime,
	# a Starmote's glassy drain and its flare.
	"aurora_chime": 1.1, "zenith_drum": 0.8, "zenith_chime": 0.7, "star_drain": 0.3, "star_flare": 0.7,
	# Step 312 (R4-08): Ascended batch 3. The Comet Toad's whoosh and its crater impact, the Voidstalker's moonlight hum and
	# burst, the Prism Sentry's charging whine and its beam.
	"comet_whoosh": 0.7, "comet_impact": 0.9, "moon_hum": 1.0, "moon_burst": 0.7, "prism_charge": 1.1, "prism_beam": 0.6,
	# Step 311 (R4-06): Ascended batch 1. A Cloudmaw's shadow rising and its breach, a Starshell's shell catching a shot,
	# tearing off and growing back.
	"cloud_shadow": 1.0, "cloud_breach": 0.8, "shell_reflect": 0.5, "shell_tear": 0.6, "shell_regrow": 0.5,
	# Step E (GDD 14 How hazards look and sound): each hazard state has its own sound.
	"shock_hum": 1.8, "shock_crackle": 0.95, "shock_zap": 1.6, "shock_tick": 0.18,
	# Step 279 (B5): a laser charging, a hum that climbs to a whine before the beam fires.
	"laser_charge": 1.0,
	# Step 295 (R3-22, laser runs): the start klaxon, the purge wall's hum (one per band beat, pitched up as it
	# nears you) and the kill switch powering every beam down.
	"run_klaxon": 1.5, "purge_hum": 0.7, "power_down": 2.2,
	# Step 266 (GDD 09 Cave-in vault): grit trickling before a rock falls, the rock landing, the
	# entrance's rumble (played lower each stage), the room sealing.
	"vault_rock_warn": 0.9, "vault_rock_fall": 0.9, "vault_rumble": 1.6, "vault_seal": 2.0,
	# Step 271 (GDD 09 Rift pocket): the rift's hum, a tick for each of its last seconds, its closing.
	"rift_hum": 1.6, "rift_tick": 0.2, "rift_close": 1.8,
	# Step 270 (GDD 09 Sinking sands): sand pouring, a muffled heartbeat while you sink, the drag under, a slab cracking, a mound rising.
	"sand_pour": 1.6, "sand_heartbeat": 0.5, "sand_drag": 1.6, "slab_crack": 0.5, "sand_ripple": 1.0,
	# Step 306 (R4-11, GDD 14 Moon set): the well's rising pull, the bridge's chime (and its fading), the tide's roll.
	# Step 427: the Knellborn's bells: a toll, a blow on the bronze, the shell closing, the bell cracking, a rolling bell, a Belfry hand-bell.
	"bell_toll": 3.2, "bell_hit": 0.9, "bell_raise": 2.2, "bell_crack": 1.8, "bell_roll": 1.5, "peal_bell": 1.8, "peal_wrong": 0.9,
	"moon_well": 2.0, "moon_chime": 1.0, "moon_gone": 0.8, "moon_tide": 1.4,
	# Step 314 (R4-12, GDD 14 Star set): a star falling, its crash, the updraft's rush.
	# Step 422 (the Lantern Deep's roof): quartz about to let go and landing, stone the same.
	"crystal_groan": 1.5, "crystal_crash": 1.4, "roof_groan": 1.5, "rock_crash": 0.9,
	# Step 435 (the Lode Warden): a lamp's glass going, an iron post coming down, iron off a wall, iron on the lode, a lamp rolling, the Pull's
	# hum, its roar, its run and its skid, claws on stone, its hands coming down, digging, the iron thrown off.
	"lamp_burst": 1.0, "post_fall": 1.5, "iron_fly": 0.6, "lode_clang": 1.3, "lamp_roll": 1.3, "lode_hum": 5.1, "pipe_groan": 1.3, "pipe_slam": 1.3, "organ_draw": 1.5, "organ_blow": 2.4, "gate_lock": 2.1, "gate_open": 4.4, "flame_take": 0.8, "flame_gutter": 0.5, "flame_out": 0.8, "lode_roar": 2.0, "lode_run": 1.1,
	"wick_inhale": 1.6, "wick_crawl": 0.9, "wick_gulp": 1.0, "wick_snap": 0.5, "wick_roar": 1.9,      # step 474: the Wickgulper
	"lode_skid": 0.9, "lode_rake": 0.55, "lode_slam": 1.3, "lode_dig": 1.1, "iron_burst": 1.4,
	"star_fall": 1.3, "star_crash": 1.2, "star_updraft": 0.8,
	# Step 313 (R4-10, GDD 14 Sun set): the beam firing, a flare charging and erupting.
	"sun_beam": 0.7, "sun_flare_warn": 1.0, "sun_flare": 1.0,
	# Step 386 (region 4's pass): the Starhook's line going out and biting, a mirror turning to its next notch, the Sunlens' hum
	# (one breath of it, repeated while the beam is out), glass and shadow giving way to sunlight.
	"hook_throw": 0.35, "hook_latch": 0.5, "mirror_notch": 0.45, "lens_hum": 0.9, "glass_burn": 1.0, "veil_part": 1.7,
	"geyser_rumble": 1.2, "geyser_burst": 1.3, "spore_hiss": 0.95, "spore_burst": 0.9,
	"step_mire": 0.3,
	# Step 305 (R4-09): the Royal guards. A lion's roar and pounce, its glare hum and burn; a moth's hum and
	# gravity pulse; a stag's call, a star node charging, a constellation line going live, a node breaking.
	"lion_roar": 0.9, "lion_pounce": 0.8, "glare_hum": 0.8, "glare_burn": 0.45, "moth_hum": 1.0, "moth_pulse": 0.7,
	"stag_call": 0.9, "star_node_charge": 0.6, "constellation_zap": 0.45, "star_node_break": 0.55,
	# Step 123 (GDD 14 swamp set): a toxic pool's bubbling, grasping roots creaking and snapping shut.
	"toxic_bubble": 0.8, "roots_creak": 0.9, "roots_snap": 0.5,
	# Step 49 (GDD 21 §2 C4): a camp keeper's greeting as you walk up to its stall.
	"keeper_chirp": 0.5,
	# Combo finishers and special rounds (melee finisher effects, every 3rd shot of a gun).
	"finish_quake": 1.0, "finish_wave": 0.5, "finish_spike": 0.3, "finish_palm": 0.45,
	"finish_ricochet": 0.35, "finish_pierce": 0.5, "finish_scatter": 0.7, "finish_cluster": 0.5,
	"finish_afterburst": 0.9, "finish_fire": 0.6, "finish_burst": 0.9, "hit_staff": 0.4,   # the last two: step 528
	"finish_star": 0.6, "hit_wand": 0.3,   # step 535
	# Step 730: a Prime weapon's every-4th-attack effect, the same chime over a body of each type's own (PrimeFx.sound).
	"prime_slash": 0.6, "prime_blunt": 0.7, "prime_shot": 0.5, "prime_pierce": 0.5, "prime_crush": 0.8, "prime_blast": 0.7, "prime_force": 0.6, "prime_cast": 0.7,
	# Step 10 polish (GDD 19): the Rotbloom heart's tell, burst and lash, its opening and rising, a
	# spore sac popping, a rot cache growing, and building, upgrading and selling a ward at a plinth.
	"rot_tell": 1.0, "rot_burst": 0.8, "rot_lash": 0.6, "heart_open": 1.1, "heart_rise": 2.2,
	"sac_pop": 0.5, "cache_grow": 1.0, "siege_offer": 1.1, "siege_breach": 0.75, "plinth_build": 0.55, "plinth_upgrade": 0.6, "plinth_sell": 0.4,
	# Step 449: the sieges' own: wards firing and choked, the lab's fence and drop pods, the Door Core.
	"siege_frost": 0.55, "siege_spark": 0.4, "siege_ember": 0.75, "siege_thorn": 0.6, "siege_sentinel": 0.45, "choke_rot": 0.9,
	"choke_cables": 0.85, "fence_up": 0.95, "drop_fall": 1.5, "drop_land": 1.4, "core_rise": 2.2, "core_tell": 0.95,
	"core_open": 1.2, "core_blast": 0.9, "core_lash": 0.7, "core_beam": 0.9, "core_reboot": 2.2, "core_surge": 1.3,
	"core_cap": 0.9,
}
## Surfaces footsteps know (step_<surface>).
const SURFACES := ["grass", "dirt", "stone", "wood", "sand", "water", "metal", "mire"]

static var _cache := {}

## Step 50: the core sounds (footsteps, swings, weapon hits, block, parry, crit, hurt, kill) are
## baked offline at 48 kHz by tools/audio/sfx_forge.py (still synthesised, from a script) into
## BAKED_DIR as <name>_<variant>.ogg. A baked file wins; the recipe below is the fallback.
const BAKED_DIR := "res://assets/audio/sfx/"
## Off to hear the GDScript recipes instead (A/B listening, tests of the recipes).
static var use_baked := true


static func variants_of(name: String) -> int:
	return STEP_VARIANTS if name.begins_with("step_") else VARIANTS


static func baked_path(name: String, variant: int) -> String:
	return "%s%s_%d.ogg" % [BAKED_DIR, name, variant]


static func is_baked(name: String) -> bool:
	return ResourceLoader.exists(baked_path(name, 0))


## The stream for a sound and variant (built or loaded once, then cached).
static func stream(name: String, variant: int = 0) -> AudioStream:
	var key := "%s#%d#%s" % [name, variant, use_baked]
	if _cache.has(key):
		return _cache[key]
	var s: AudioStream = null
	if use_baked and ResourceLoader.exists(baked_path(name, variant)):
		s = load(baked_path(name, variant))
	if s == null:
		s = to_wav(render(name, variant))
	_cache[key] = s
	return s


## Loads every variant of every sound up front, so the first hit doesn't hitch. A baked file takes about 1 ms, a recipe about
## 40 ms: bake anything new (step 496 took this from about 41 s to 3.5 s on the owner's PC).
static func prewarm() -> void:
	prewarm_some(prewarm_list(), 0, INF)


## Every [name, variant] there is.
static func prewarm_list() -> Array:
	var out: Array = []
	for n in SOUNDS:
		for v in variants_of(n):
			out.append([n, v])
	return out


## Step 497: loads `list` from entry `from` for about `budget_ms` (at least one), so the loading screen can draw between
## slices. Returns the next entry to load: list.size() when done.
static func prewarm_some(list: Array, from: int, budget_ms: float) -> int:
	var start := Time.get_ticks_usec()
	var i := from
	while i < list.size():
		stream(list[i][0], list[i][1])
		i += 1
		if (Time.get_ticks_usec() - start) / 1000.0 >= budget_ms:
			break
	return i


static func to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w


## Baked-only sounds (step 50) fall back to the recipe of the sound they stand in for.
static func _recipe_of(name: String) -> String:
	if name.begins_with("swing_"):
		return "whoosh_heavy" if name in ["swing_greatblade", "swing_warhammer", "swing_mace", "swing_flail",
				"swing_lance", "swing_breakers", "swing_staff"] else "whoosh"
	if name.begins_with("fire_"):
		return "blast" if name in ["fire_launcher", "fire_scattergun"] else "hit_shot"
	if name.begins_with("blast_"):
		return "blast"
	if name.begins_with("ascend_"):
		return "ui_start"
	match name:
		"pipe_charge": return "burrow_rumble"
		"pipe_beam": return "water_jet"
		"pup_spit": return "water_jet"
		"pup_splash": return "flask_smash"
		"status_burn", "status_bleed", "buff_self": return "status_on"
		"status_spark": return "status_shock"
		"war_beat": return "war_drum"
		"flash_blast": return "blast"
		"conduct_zap": return "status_shock"
		"arc_bleed_leap": return "react_arc_bleed"
		"plate_off": return "react_sunder"
		"react_cauterize": return "ember_lay"
		"react_burst_cauterize": return "steam_hiss"
		"react_septic": return "react_blight"
		"react_burst_septic": return "react_burst_blight"
		"react_rupture": return "react_arc_bleed"
		"react_burst_rupture": return "react_burst_sunder"
		"react_immolate": return "ember_lay"
		"react_brittle": return "react_shatter"
		"react_burst_brittle": return "react_burst_shatter"
		"react_neurotoxin": return "react_conduct"
		"react_burst_neurotoxin": return "react_burst_conduct"
		"react_short_out": return "react_conduct"
		"react_lightning_rod": return "react_conduct"
		"react_burst_lightning_rod": return "react_burst_conduct"
		"react_wither": return "react_blight"
		"react_burst_wither": return "react_burst_blight"
		"react_blister": return "react_blight"
		"react_burst_blister": return "react_burst_overload"
		"react_burst_short_out": return "react_burst_overload"
		"react_slag": return "ember_lay"
		"react_burst_slag": return "react_burst_blight"
		"react_black_ice": return "react_shatter"
		"react_burst_black_ice": return "react_burst_shatter"
		"react_deep_freeze": return "react_shatter"
		"react_burst_deep_freeze": return "react_burst_shatter"
		"react_burst_immolate": return "react_burst_blight"
		"react_frostbite": return "react_shatter"
		"react_burst_frostbite": return "react_burst_shatter"
		"react_exsanguinate": return "react_arc_bleed"
		"react_burst_exsanguinate": return "react_burst_arc_bleed"
		"steam_burst": return "steam_hiss"
		"hit_staff": return "hit_blunt"
		"finish_burst": return "finish_quake"
		"hit_wand": return "hit_shot"
		"finish_star": return "finish_spike"
		"spell_bolt": return "ember_lay"
		"spell_flare", "spell_pillar": return "elem_pyre"
		"spell_whirl": return "spell_frost"
		"spell_rot": return "spell_snare"
		"spell_chain": return "status_shock"
		"spell_star": return "spell_purge"
		"star_land": return "finish_quake"
		"spell_ward": return "spell_guard"
		"spell_chant": return "war_drum"
		"spell_ring": return "mend_pulse"
		"spell_howl": return "status_weaken"
		"spell_mend": return "buff_on"
		"jaw_snap": return "hit_crush"
		"siege_frost": return "status_chill"
		"siege_spark": return "status_shock"
		"siege_ember": return "status_on"
		"siege_thorn": return "status_numb"
		"siege_sentinel": return "hit_blunt"
		"choke_rot", "choke_cables", "core_cap": return "sac_pop"
		"fence_up": return "plinth_upgrade"
		"drop_fall", "core_tell": return "rot_tell"
		"drop_land", "core_blast", "core_surge": return "rot_burst"
		"core_rise", "core_reboot": return "heart_rise"
		"core_open": return "heart_open"
		"core_lash", "core_beam": return "rot_lash"
		"break_metal", "break_flesh", "break_stone": return "urn_smash"
		"slam_heavy", "slam_light", "slam_water", "beast_roar", "strike_metal", "strike_wood": return "hit_blunt"
		"hit_spell_fire", "hit_spell_water", "hit_spell_thunder", "hit_spell_dark", "hit_spell_ground": return "hit_shot"
	return name


## The raw samples (-1..1) of a sound's variant.
static func render(name: String, variant: int = 0) -> PackedFloat32Array:
	var n := int(SOUNDS.get(name, 0.2) * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) ^ (variant * 7919 + 17)
	var j := func(x: float, amount: float = 0.08) -> float: return x * (1.0 + rng.randf_range(-amount, amount))
	match _recipe_of(name):
		"hit_slash":
			_transient(buf, rng, j.call(0.004), 3200.0, 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.07), 900.0, 3200.0, 0.55)
			_thump(buf, j.call(170.0), 75.0, j.call(0.07), 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.16), 0.0, 500.0, 0.25)
		"hit_blunt":
			_transient(buf, rng, j.call(0.005), 1800.0, 0.8)
			_thump(buf, j.call(120.0), 42.0, j.call(0.14), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.09), 0.0, 900.0, 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.22), 0.0, 300.0, 0.3)
		"hit_shot":
			_transient(buf, rng, j.call(0.003), 2500.0, 0.8)
			_thump(buf, j.call(320.0), 120.0, j.call(0.05), 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.05), 600.0, 2400.0, 0.4)
		"hit_pierce":
			# A stab: a thin, bright snap and a short high tear, little weight.
			_transient(buf, rng, j.call(0.003), 4000.0, 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.05), 1800.0, 5000.0, 0.5)
			_thump(buf, j.call(220.0), 110.0, j.call(0.05), 0.45)
		"hit_crush":
			# A hammer landing: a dull crack, a deep thump that falls a long way, a gravelly tail.
			_transient(buf, rng, j.call(0.006), 1400.0, 0.8)
			_thump(buf, j.call(95.0), 30.0, j.call(0.2), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.14), 0.0, 700.0, 0.65)
			_grains(buf, rng, 0.04, j.call(0.3), 18, 1600.0, 0.25)
		"hit_force":
			# A punch: a tight, dry smack with a short, chesty thump.
			_transient(buf, rng, j.call(0.003), 2200.0, 0.9)
			_thump(buf, j.call(150.0), 70.0, j.call(0.07), 0.85)
			_noise_band(buf, rng, 0.0, j.call(0.04), 400.0, 1800.0, 0.45)
		"blast":
			# A burst: a hard crack, a low boom that drops away, and a long rumbling tail.
			_transient(buf, rng, j.call(0.01), 900.0, 1.0)
			_thump(buf, j.call(70.0), 24.0, j.call(0.35), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.25), 0.0, 1200.0, 0.8)
			_noise_band(buf, rng, 0.05, j.call(0.8), 0.0, 260.0, 0.5)
		"crit_ring":
			_modal(buf, j.call(1450.0, 0.04), [1.0, 2.32, 4.25], [0.28, 0.16, 0.08], [0.5, 0.3, 0.15])
		"block":
			_transient(buf, rng, 0.003, 3500.0, 0.9)
			_modal(buf, j.call(880.0, 0.05), [1.0, 2.76, 5.4, 8.93], [0.32, 0.2, 0.1, 0.06], [0.5, 0.32, 0.2, 0.1])
		"guard_up":
			# The shield shimmering up: a rising airy sweep over a soft low swell.
			_sweep_noise(buf, rng, j.call(500.0), j.call(2200.0), 0.3)
			_chirp(buf, 0.0, j.call(320.0, 0.05), j.call(760.0, 0.05), 0.22, 0.35)
			_thump(buf, j.call(110.0), 140.0, 0.08, 0.2)
		"parry":
			# A hard, bright clang that rings on: a crack, a struck bell, a high sparkle on top.
			_transient(buf, rng, 0.004, 4200.0, 1.0)
			_modal(buf, j.call(1250.0, 0.03), [1.0, 2.41, 3.93, 5.83, 7.2], [0.55, 0.35, 0.2, 0.12, 0.08], [0.6, 0.4, 0.28, 0.16, 0.1])
			_chirp(buf, 0.0, j.call(2400.0, 0.05), j.call(3600.0, 0.05), 0.12, 0.2)
			_thump(buf, j.call(150.0), 60.0, 0.07, 0.45)
		"hurt":
			_transient(buf, rng, 0.004, 1200.0, 0.5)
			_thump(buf, j.call(95.0), 48.0, j.call(0.12), 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.1), 200.0, 1400.0, 0.5)
		"kill":
			_transient(buf, rng, 0.006, 1500.0, 0.7)
			_thump(buf, j.call(75.0), 32.0, j.call(0.3), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.4), 0.0, 450.0, 0.45)
		"whoosh", "whoosh_heavy":
			var heavy: bool = name == "whoosh_heavy"
			_sweep_noise(buf, rng, j.call(350.0 if heavy else 600.0), j.call(1400.0 if heavy else 2600.0), 0.45)
		"step_grass":
			_transient(buf, rng, 0.003, 900.0, 0.25)
			_thump(buf, j.call(90.0), 60.0, 0.03, 0.25)
			_noise_band(buf, rng, j.call(0.005), j.call(0.07), 2500.0, 7000.0, 0.35)   # the rustle
		"step_dirt":
			_thump(buf, j.call(85.0), 55.0, j.call(0.035), 0.5)
			_noise_band(buf, rng, 0.0, j.call(0.045), 500.0, 2200.0, 0.45)
		"step_stone":
			_transient(buf, rng, 0.002, 2200.0, 0.7)
			_noise_band(buf, rng, 0.0, j.call(0.03), 1000.0, 3500.0, 0.45)
			_modal(buf, j.call(1900.0, 0.1), [1.0, 2.6], [0.02, 0.012], [0.12, 0.06])
		"step_wood":
			_transient(buf, rng, 0.003, 1500.0, 0.5)
			_modal(buf, j.call(185.0, 0.06), [1.0, 2.1, 3.6, 5.2], [0.11, 0.07, 0.04, 0.03], [0.55, 0.35, 0.2, 0.12])
		"step_sand":
			_grains(buf, rng, 0.0, j.call(0.09), 26, 3000.0, 0.5)
			_thump(buf, j.call(80.0), 60.0, 0.03, 0.2)
		"step_metal":
			# The camp's alloy deck: a bright tap, the hollow thud of the deck and a short,
			# damped ring of the plate (inharmonic partials, like a struck sheet).
			_transient(buf, rng, 0.002, 2600.0, 0.6)
			_thump(buf, j.call(130.0), 85.0, j.call(0.035), 0.45)
			_modal(buf, j.call(640.0, 0.1), [1.0, 2.76, 5.4, 8.9], [0.08, 0.05, 0.03, 0.018], [0.28, 0.18, 0.1, 0.05])
		"status_on":
			# A status takes hold (GDD 17 A): a soft tick, a short sour two-note drop, a hiss of air.
			var f: float = j.call(620.0, 0.05)
			_transient(buf, rng, 0.003, 2600.0, 0.25)
			_ring(buf, 0.0, f, 0.09, 0.45)
			_ring(buf, j.call(0.06, 0.1), f * 0.84, 0.16, 0.5)
			_noise_band(buf, rng, 0.02, j.call(0.18), 1200.0, 4200.0, 0.12)
		"jolt":
			# Shock at full stacks: a crackling snap, a buzzing body and a fizzing tail.
			_transient(buf, rng, 0.006, 4200.0, 0.9)
			_grains(buf, rng, 0.0, j.call(0.12), 22, 6000.0, 0.55)
			_chirp(buf, 0.0, j.call(180.0), j.call(90.0), 0.22, 0.45)
			_noise_band(buf, rng, 0.05, j.call(0.25), 2500.0, 7000.0, 0.2)
		"rot_tell":
			# The heart gathering itself: a low hum swelling upward, with wet breath through it.
			_swell(buf, 0.0, 0.9, 0.3, j.call(70.0), j.call(165.0), 0.6, 0.5)
			_sweep_air(buf, rng, 0.0, 0.8, 250.0, 1400.0, 0.3)
		"rot_burst":
			# A spore burst: a wet crack, a low thud, a spray of bubbling blips.
			_transient(buf, rng, j.call(0.004), 2200.0, 0.8)
			_thump(buf, j.call(110.0), 45.0, j.call(0.16), 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.2), 300.0, 2600.0, 0.5)
			for k in 7:
				_chirp(buf, rng.randf_range(0.03, 0.35), j.call(220.0, 0.25), j.call(560.0, 0.2), 0.05, 0.18)
		"rot_lash":
			# A root lash: air cut by a whip of roots, a crack where it lands.
			_sweep_noise(buf, rng, j.call(500.0), j.call(3500.0), 0.5)
			_transient_at(buf, rng, 0.28, 0.006, 3000.0, 0.9)
			_thump_at(buf, 0.28, j.call(100.0), 48.0, 0.12, 0.6)
		"heart_open":
			# Laid bare: a falling groan, a long breath out, then a bright ring (strike now).
			_chirp(buf, 0.0, j.call(300.0), j.call(90.0), 0.7, 0.45)
			_sweep_air(buf, rng, 0.0, 0.8, 1500.0, 300.0, 0.25)
			_ring(buf, 0.35, j.call(660.0, 0.04), 0.3, 0.3)
			_ring(buf, 0.35, j.call(990.0, 0.04), 0.22, 0.18)
		"heart_rise":
			# Something huge coming up through the ground: a deep swell, grit, one heavy beat.
			_swell(buf, 0.0, 2.1, 0.6, j.call(40.0), j.call(70.0), 1.0, 0.7)
			_noise_band(buf, rng, 0.0, 0.5, 0.0, 400.0, 0.4)
			_grains(buf, rng, 0.0, 1.8, 30, 2500.0, 0.35)
			_thump_at(buf, 1.1, j.call(70.0), 38.0, 0.25, 0.8)
		"sac_pop":
			# A spore sac bursting: a wet pop and a little splash.
			_transient(buf, rng, j.call(0.003), 3000.0, 0.8)
			_thump(buf, j.call(130.0), 70.0, 0.05, 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.12), 600.0, 3000.0, 0.4)
			for k in 3:
				_chirp(buf, rng.randf_range(0.03, 0.2), j.call(300.0, 0.2), j.call(700.0, 0.2), 0.04, 0.18)
		"cache_grow":
			# A cache growing at a maw: a creaking swell, then a sweet chime (the reward).
			_swell(buf, 0.0, 0.35, 0.5, j.call(120.0), j.call(260.0), 1.0, 0.35)
			_grains(buf, rng, 0.0, 0.25, 14, 3000.0, 0.3)
			_ring(buf, 0.18, j.call(784.0, 0.03), 0.18, 0.3)
			_ring(buf, 0.26, j.call(1175.0, 0.03), 0.14, 0.2)
		"siege_breach":
			# Something got through (step 649): the stone takes a blow, then two hard falling horn notes.
			_thump(buf, j.call(110.0), 48.0, 0.14, 0.9)
			_transient(buf, rng, j.call(0.005), 1500.0, 0.6)
			_chirp(buf, 0.08, j.call(622.0, 0.01), j.call(590.0, 0.01), 0.2, 0.42)
			_chirp(buf, 0.34, j.call(466.0, 0.01), j.call(415.0, 0.01), 0.34, 0.42)
		"siege_offer":
			# The Wardheart has something to say: a low swell, then two glass notes that ask (the second higher).
			_swell(buf, 0.0, 0.3, 0.35, j.call(150.0), j.call(220.0), 0.8, 0.25)
			_ring(buf, 0.12, j.call(587.0, 0.02), 0.3, 0.3)
			_ring(buf, 0.36, j.call(880.0, 0.02), 0.32, 0.28)
		"plinth_build":
			# A ward set on its plinth: a stone thunk and a blue ring.
			_transient(buf, rng, j.call(0.004), 1800.0, 0.7)
			_thump(buf, j.call(150.0), 70.0, 0.08, 0.8)
			_modal(buf, j.call(1100.0, 0.04), [1.0, 2.3, 3.1], [0.25, 0.18, 0.1], [0.3, 0.2, 0.1])
		"plinth_upgrade":
			# A ward growing: three rising chimes.
			_ring(buf, 0.0, j.call(660.0, 0.03), 0.3, 0.3)
			_ring(buf, 0.1, j.call(880.0, 0.03), 0.3, 0.3)
			_ring(buf, 0.2, j.call(1320.0, 0.03), 0.25, 0.25)
			_thump(buf, j.call(100.0), 60.0, 0.06, 0.4)
		"plinth_sell":
			# A ward let go: a small falling tone and a soft ring.
			_chirp(buf, 0.0, j.call(700.0), j.call(320.0), 0.25, 0.35)
			_modal(buf, j.call(900.0, 0.04), [1.0, 2.1], [0.18, 0.1], [0.2, 0.12])
		"status_poison":
			# A wet, sickly bubbling: a soft splat, then little rising blips that pop.
			_noise_band(buf, rng, 0.0, j.call(0.06), 300.0, 1400.0, 0.4)
			for k in 6:
				var at := rng.randf_range(0.02, 0.3)
				_chirp(buf, at, j.call(260.0, 0.25), j.call(620.0, 0.2), 0.04, 0.22)
			_thump(buf, j.call(140.0), 90.0, 0.06, 0.3)
		"status_chill":
			# Frost creeping over you: a brittle crackle and a thin, cold ring.
			_transient(buf, rng, 0.003, 4500.0, 0.5)
			_grains(buf, rng, 0.0, j.call(0.3), 22, 6000.0, 0.45)
			_modal(buf, j.call(2600.0, 0.05), [1.0, 1.51, 2.37], [0.3, 0.2, 0.12], [0.3, 0.2, 0.12])
		"status_shock":
			# A sharp electric snap: a crack and a buzzing zap that falls away.
			_transient(buf, rng, 0.004, 3800.0, 0.9)
			_buzz(buf, rng, 0.0, j.call(0.16), j.call(95.0), 0.5)
			_noise_band(buf, rng, 0.0, j.call(0.08), 2000.0, 6000.0, 0.35)
		"status_numb":
			# Everything going heavy: a muffled low swell that sags in pitch.
			_chirp(buf, 0.0, j.call(240.0, 0.05), j.call(130.0, 0.05), 0.45, 0.45)
			_noise_band(buf, rng, 0.0, j.call(0.3), 0.0, 400.0, 0.3)
			_thump(buf, j.call(80.0), 50.0, 0.15, 0.3)
		"status_weaken":
			# Strength draining away: a hollow falling tone with a breathy sigh.
			_chirp(buf, 0.0, j.call(520.0, 0.05), j.call(210.0, 0.05), 0.4, 0.4)
			_chirp(buf, 0.0, j.call(780.0, 0.05), j.call(330.0, 0.05), 0.35, 0.18)
			_sweep_noise(buf, rng, j.call(1400.0), j.call(500.0), 0.18)
		"status_exposed":
			# Your guard cracking: a dry crack and a short brittle rattle.
			_transient(buf, rng, 0.004, 2600.0, 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.05), 1200.0, 3600.0, 0.5)
			_grains(buf, rng, 0.02, j.call(0.18), 9, 2500.0, 0.35)
			_thump(buf, j.call(200.0), 120.0, 0.05, 0.3)
		"cleanse":
			# Washed clean: a bright rising chime over a soft airy swell.
			_sweep_noise(buf, rng, j.call(800.0), j.call(4000.0), 0.18)
			_chirp(buf, 0.0, j.call(660.0, 0.03), j.call(990.0, 0.03), 0.2, 0.3)
			_modal(buf, j.call(1320.0, 0.03), [1.0, 2.0, 3.01], [0.45, 0.3, 0.2], [0.4, 0.2, 0.1])
		"react_shatter":
			# Ice and steam: a glassy crack, a bright shower of shards, a hiss under it.
			_transient(buf, rng, 0.004, 5000.0, 1.0)
			_grains(buf, rng, 0.0, j.call(0.35), 34, 7000.0, 0.5)
			_modal(buf, j.call(3100.0, 0.05), [1.0, 1.62, 2.7], [0.25, 0.18, 0.12], [0.3, 0.2, 0.12])
			_sweep_noise(buf, rng, j.call(3000.0), j.call(900.0), 0.25)
			_thump(buf, j.call(120.0), 60.0, 0.12, 0.4)
		"react_conduct":
			# The arc running through the pack: a rising zap that cracks and jumps three times.
			_chirp(buf, 0.0, j.call(300.0, 0.05), j.call(1400.0, 0.05), 0.12, 0.4)
			for k in 3:
				_transient_at(buf, rng, 0.07 + k * 0.08, j.call(0.004), 4200.0, 0.8)
				_buzz(buf, rng, 0.07 + k * 0.08, j.call(0.07), j.call(110.0 + 40.0 * k), 0.35)
			_noise_band(buf, rng, 0.0, j.call(0.3), 1500.0, 6000.0, 0.25)
		"react_blight":
			# Poison igniting: a heavy whump, a ragged roar of flame and a wet bubbling.
			_thump(buf, j.call(70.0), 38.0, j.call(0.22), 0.8)
			_sweep_air(buf, rng, 0.0, j.call(0.6), j.call(150.0), j.call(1400.0), 0.55)
			_grains(buf, rng, 0.05, j.call(0.6), 30, 1800.0, 0.35)
			_chirp(buf, 0.0, j.call(260.0, 0.05), j.call(90.0, 0.05), 0.4, 0.25)
		"react_sunder":
			# Armour splitting: a dry crack, a falling heavy tone and rattling plates.
			_transient(buf, rng, 0.005, 2200.0, 1.0)
			_chirp(buf, 0.0, j.call(420.0, 0.05), j.call(110.0, 0.05), 0.3, 0.5)
			_grains(buf, rng, 0.02, j.call(0.28), 14, 2800.0, 0.4)
			_thump(buf, j.call(150.0), 70.0, 0.14, 0.6)
		"react_arc_bleed":
			# A jumping slash: a whip-fast sweep, a wet cut and a short buzz as it leaps on.
			_sweep_noise(buf, rng, j.call(900.0), j.call(5000.0), 0.4)
			_transient(buf, rng, 0.004, 3000.0, 0.7)
			_buzz(buf, rng, 0.06, j.call(0.1), j.call(130.0), 0.3)
			_chirp(buf, 0.08, j.call(700.0, 0.05), j.call(1500.0, 0.05), 0.12, 0.25)
		"react_burst_shatter":
			_thump(buf, j.call(70.0), 40.0, j.call(0.3), 0.9)
			_grains(buf, rng, 0.03, j.call(0.5), 40, 6000.0, 0.45)
			_modal(buf, j.call(2400.0, 0.05), [1.0, 1.7, 2.9], [0.25, 0.18, 0.1], [0.4, 0.3, 0.2])
		"react_burst_conduct":
			_thump(buf, j.call(80.0), 40.0, j.call(0.25), 0.8)
			for k in 4:
				_transient_at(buf, rng, 0.04 + k * 0.06, j.call(0.004), 4000.0, 0.7)
				_buzz(buf, rng, 0.04 + k * 0.06, j.call(0.06), j.call(120.0 + 30.0 * k), 0.3)
		"react_burst_blight":
			_thump(buf, j.call(55.0), 36.0, j.call(0.35), 0.95)
			_sweep_air(buf, rng, 0.0, j.call(0.8), j.call(120.0), j.call(1000.0), 0.55)
			_grains(buf, rng, 0.1, j.call(0.6), 24, 1500.0, 0.3)
		"react_burst_sunder":
			_thump(buf, j.call(60.0), 45.0, j.call(0.3), 0.95)
			_transient(buf, rng, 0.005, 1800.0, 0.9)
			_chirp(buf, 0.0, j.call(300.0, 0.05), j.call(70.0, 0.05), 0.4, 0.5)
			_grains(buf, rng, 0.05, j.call(0.35), 16, 2400.0, 0.35)
		"react_burst_arc_bleed":
			_thump(buf, j.call(90.0), 40.0, j.call(0.2), 0.7)
			for k in 3:
				_sweep_noise(buf, rng, j.call(1200.0), j.call(5200.0), 0.3)
				_chirp(buf, 0.05 * k, j.call(600.0, 0.05), j.call(1400.0, 0.05), 0.1, 0.25)
		"react_burst_overload":
			_thump(buf, j.call(50.0), 38.0, j.call(0.4), 1.0)
			_chirp(buf, 0.0, j.call(200.0, 0.05), j.call(1200.0, 0.05), 0.2, 0.4)
			_transient_at(buf, rng, 0.2, 0.006, 3000.0, 0.9)
			_grains(buf, rng, 0.2, j.call(0.5), 26, 3400.0, 0.35)
		"sentry_ping":
			# Two short, high beeps: it has seen you.
			_chirp(buf, 0.0, j.call(1500.0, 0.03), j.call(1800.0, 0.03), 0.07, 0.32)
			_chirp(buf, 0.13, j.call(1800.0, 0.03), j.call(2100.0, 0.03), 0.07, 0.32)
		"sentry_lock":
			# The lock: a whine climbing for the whole 0.8 s, a servo buzz under it, a last click.
			_chirp(buf, 0.0, j.call(380.0, 0.03), j.call(1900.0, 0.03), 0.78, 0.34)
			_buzz(buf, rng, 0.0, j.call(0.7), j.call(95.0), 0.18)
			_transient_at(buf, rng, 0.78, 0.004, 3000.0, 0.5)
		"sentry_shot":
			# A heavy laser crack: a sharp snap, a falling zap and a low body thump.
			_transient(buf, rng, 0.006, 3500.0, 1.0)
			_chirp(buf, 0.0, j.call(2400.0, 0.04), j.call(260.0, 0.04), 0.2, 0.5)
			_thump(buf, j.call(120.0), 45.0, j.call(0.2), 0.7)
			_grains(buf, rng, 0.02, j.call(0.25), 14, 3200.0, 0.3)
		"overseer_order":
			# A command call: two rising tones over a servo hum, a relay click at the end.
			_chirp(buf, 0.0, j.call(520.0, 0.03), j.call(760.0, 0.03), 0.22, 0.34)
			_chirp(buf, 0.26, j.call(700.0, 0.03), j.call(1100.0, 0.03), 0.3, 0.34)
			_buzz(buf, rng, 0.0, j.call(0.55), j.call(110.0), 0.14)
			_transient_at(buf, rng, 0.6, 0.004, 2800.0, 0.5)
		"overseer_focus":
			# A target mark: three fast beeps climbing, then a short harsh buzz.
			for i in 3:
				_chirp(buf, 0.09 * i, j.call(1300.0 + 300.0 * i, 0.03), j.call(1500.0 + 300.0 * i, 0.03), 0.06, 0.3)
			_buzz(buf, rng, 0.3, j.call(0.18), j.call(180.0), 0.25)
		"bulwark_clank":
			# Heavy metal: a hollow boom, a ringing clank and a rattle of loose plates.
			_thump(buf, j.call(80.0), 36.0, j.call(0.3), 0.9)
			_transient(buf, rng, 0.004, 2600.0, 0.8)
			_modal(buf, j.call(310.0, 0.05), [1.0, 2.3, 4.1, 6.7], [0.4, 0.28, 0.18, 0.1], [0.45, 0.32, 0.2, 0.12])
			_grains(buf, rng, 0.05, j.call(0.3), 10, 2200.0, 0.25)
		"react_overload":
			# Overload: a rising electrical whine, a snapping burst of arc and a low thump as the blast goes.
			_chirp(buf, 0.0, j.call(300.0, 0.05), j.call(1400.0, 0.05), 0.18, 0.4)
			_buzz(buf, rng, 0.14, j.call(0.18), j.call(110.0), 0.4)
			_transient_at(buf, rng, 0.14, 0.005, 3200.0, 0.9)
			_thump(buf, j.call(90.0), 40.0, j.call(0.2), 0.7)
			_grains(buf, rng, 0.16, j.call(0.3), 18, 3600.0, 0.35)
		"elem_pyre":
			# Pyre Heart: a sucked-in breath, a heavy whump, a roar of flame climbing, embers popping after.
			_sweep_air(buf, rng, 0.0, j.call(0.12), j.call(900.0), j.call(200.0), 0.3)
			_thump_at(buf, 0.1, j.call(85.0), 38.0, j.call(0.3), 0.95)
			_transient_at(buf, rng, 0.1, 0.006, 2800.0, 0.8)
			_sweep_air(buf, rng, 0.1, j.call(0.9), j.call(180.0), j.call(1600.0), 0.6)
			_grains(buf, rng, 0.25, j.call(0.85), 36, 3200.0, 0.4)
			_chirp(buf, 0.1, j.call(150.0, 0.05), j.call(480.0, 0.05), 0.5, 0.2)
		"elem_tide":
			# Tidal Surge: a building rush, the crash, then water running off and dripping.
			_sweep_noise(buf, rng, j.call(300.0), j.call(2600.0), 0.5)
			_thump_at(buf, 0.22, j.call(110.0), 45.0, j.call(0.28), 0.8)
			_noise_band(buf, rng, 0.2, j.call(0.55), 600.0, 3200.0, 0.55)
			_grains(buf, rng, 0.35, j.call(0.85), 28, 4200.0, 0.3)
			_chirp(buf, 0.3, j.call(520.0, 0.05), j.call(260.0, 0.05), 0.25, 0.18)
			_modal(buf, j.call(1320.0, 0.04), [1.0, 1.5, 2.3], [0.35, 0.25, 0.15], [0.25, 0.15, 0.1])
		"elem_storm":
			# Stormcall: a rising charge hiss, a cracking whip of lightning, rolling thunder under it.
			_sweep_noise(buf, rng, j.call(1500.0), j.call(7000.0), 0.35)
			_transient_at(buf, rng, 0.14, 0.008, 5200.0, 1.0)
			_chirp(buf, 0.14, j.call(2400.0), j.call(220.0), 0.12, 0.5)
			_buzz(buf, rng, 0.14, j.call(0.3), j.call(120.0), 0.45)
			for k in 3:
				_transient_at(buf, rng, 0.24 + k * 0.07, j.call(0.004), 4200.0, 0.6)
			_thump_at(buf, 0.18, j.call(70.0), 32.0, j.call(0.5), 0.85)
			_noise_band(buf, rng, 0.2, j.call(0.7), 120.0, 700.0, 0.4)
		"elem_maw":
			# Void Maw: a low groan that falls, a suction hiss pulling in, a hollow thud and a purple shimmer.
			_chirp(buf, 0.0, j.call(380.0, 0.05), j.call(55.0, 0.05), 0.7, 0.55)
			_sweep_air(buf, rng, 0.0, j.call(0.5), j.call(3000.0), j.call(300.0), 0.45)
			_thump_at(buf, 0.45, j.call(60.0), 28.0, j.call(0.4), 1.0)
			_modal(buf, j.call(520.0, 0.04), [1.0, 1.41, 2.2], [0.8, 0.6, 0.45], [0.3, 0.22, 0.15])
			_grains(buf, rng, 0.5, j.call(0.6), 14, 1200.0, 0.2)
		"elem_quake":
			# Quake: a deep blow, a crack through stone, rubble thrown up and falling back.
			_thump(buf, j.call(70.0), 28.0, j.call(0.45), 1.0)
			_transient(buf, rng, 0.008, 1800.0, 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.5), 80.0, 600.0, 0.6)
			_chirp(buf, 0.02, j.call(300.0, 0.05), j.call(70.0, 0.05), 0.3, 0.4)
			_grains(buf, rng, 0.12, j.call(0.9), 34, 1800.0, 0.5)
			_modal(buf, j.call(210.0, 0.04), [1.0, 1.9, 3.1], [0.5, 0.35, 0.25], [0.25, 0.15, 0.1])
		"flash_ignite":
			# Poison catching: a soft "whumpf" of air sucked in, then a rising crackle that builds.
			_thump(buf, j.call(90.0), 50.0, j.call(0.12), 0.6)
			_sweep_air(buf, rng, 0.0, j.call(0.7), j.call(200.0), j.call(1800.0), 0.5)
			_grains(buf, rng, 0.1, j.call(0.65), 26, 3000.0, 0.35)
		"ember_lay":
			# A patch of fire catching: a soft whumpf and a short rising crackle.
			_thump(buf, j.call(110.0), 60.0, j.call(0.08), 0.5)
			_sweep_air(buf, rng, 0.0, j.call(0.3), j.call(300.0), j.call(2200.0), 0.4)
			_grains(buf, rng, 0.05, j.call(0.28), 12, 3200.0, 0.3)
		"ember_burn":
			# The patch scorching someone: dry crackle, no weight.
			_grains(buf, rng, 0.0, j.call(0.28), 14, 3600.0, 0.35)
			_noise_band(buf, rng, 0.0, j.call(0.12), 1200.0, 4000.0, 0.2)
		"shock_hum":
			# A dead panel: a quiet mains hum (a low tone and its octave) that swells and fades.
			_swell(buf, 0.0, j.call(1.7, 0.05), 0.5, j.call(60.0, 0.03), j.call(60.0, 0.03), 1.0, 0.5)
			_swell(buf, 0.0, j.call(1.7, 0.05), 0.45, j.call(120.0, 0.03), j.call(121.0, 0.03), 1.0, 0.3)
			_swell(buf, 0.0, j.call(1.6, 0.05), 0.55, j.call(180.0, 0.03), j.call(182.0, 0.03), 1.0, 0.12)
		"shock_crackle":
			# The warning: crackles coming thicker and higher, over a buzz that rises.
			for k in 26:
				var u := pow(rng.randf(), 0.55)   # bunched toward the end
				_transient_at(buf, rng, u * 0.74, j.call(0.003), lerpf(2500.0, 6000.0, u), lerpf(0.15, 0.6, u))
			_swell(buf, 0.05, j.call(0.72, 0.05), 0.95, j.call(90.0), j.call(150.0), 1.0, 0.3)
		"shock_zap":
			# Going live: a hard snap, then a loud buzzing discharge with crackle, tailing off.
			_transient(buf, rng, 0.006, 4500.0, 1.0)
			_chirp(buf, 0.0, j.call(1400.0), j.call(300.0), 0.08, 0.5)
			_buzz(buf, rng, 0.02, j.call(0.7), j.call(110.0, 0.05), 0.55)
			_buzz(buf, rng, 0.02, j.call(0.5), j.call(220.0, 0.05), 0.25)
			_grains(buf, rng, 0.0, j.call(1.3), 40, 7000.0, 0.45)
		"laser_charge":
			# The tell: a mains hum that climbs an octave and a half, a thin whine rising over it, a flutter that quickens.
			_swell(buf, 0.0, j.call(0.95, 0.04), 0.75, j.call(70.0, 0.03), j.call(210.0, 0.03), 1.0, 0.45)
			_swell(buf, 0.0, j.call(0.95, 0.04), 0.7, j.call(140.0, 0.03), j.call(420.0, 0.03), 1.0, 0.3)
			_chirp(buf, 0.1, j.call(500.0, 0.05), j.call(2400.0, 0.05), 0.6, 0.22)
			for k in 14:
				var u2 := pow(rng.randf(), 0.6)
				_transient_at(buf, rng, u2 * 0.72, j.call(0.003), lerpf(2000.0, 5000.0, u2), lerpf(0.1, 0.4, u2))
		"run_klaxon":
			# Two-tone alarm: a square-ish blare stepping low-high-low, a hard edge on each step, a ring tail.
			for k in 3:
				var f: float = j.call(440.0, 0.03) * (1.0 if k % 2 == 0 else 1.335)
				_transient_at(buf, rng, k * 0.42, 0.004, 2500.0, 0.5)
				_buzz(buf, rng, k * 0.42, j.call(0.32, 0.08), f, 0.32)
				_swell(buf, k * 0.42, 0.42, 0.15, f, f * 1.01, 1.0, 0.35)
			_ring(buf, 1.26, j.call(880.0, 0.04), 0.2, 0.1)
		"purge_hum":
			# One beat of the wall: a heavy mains throb with a hot sizzle riding on it.
			_swell(buf, 0.0, j.call(0.65, 0.05), 0.3, j.call(55.0, 0.04), j.call(62.0, 0.04), 1.0, 0.6)
			_swell(buf, 0.0, j.call(0.6, 0.05), 0.3, j.call(110.0, 0.04), j.call(124.0, 0.04), 1.0, 0.35)
			_buzz(buf, rng, 0.0, j.call(0.22, 0.1), j.call(165.0, 0.05), 0.18)
			_noise_band(buf, rng, 0.0, j.call(0.3, 0.1), 3000.0, 7000.0, 0.12)
		"power_down":
			# The kill switch: a heavy relay clunk, every beam's hum sliding down to nothing, a last crackle.
			_transient(buf, rng, 0.008, 900.0, 1.0)
			_thump(buf, j.call(110.0), 40.0, j.call(0.25), 0.6)
			_swell(buf, 0.02, j.call(2.0, 0.04), 0.05, j.call(240.0, 0.04), 30.0, 0.6, 0.5)
			_swell(buf, 0.02, j.call(1.8, 0.04), 0.05, j.call(480.0, 0.04), 50.0, 0.6, 0.25)
			for k in 8:
				var u3 := rng.randf()
				_transient_at(buf, rng, 0.1 + u3 * 0.6, j.call(0.003), lerpf(5000.0, 2000.0, u3), lerpf(0.3, 0.08, u3))
		"shock_tick":
			# An idle spark: a tiny dry tick.
			_transient(buf, rng, j.call(0.003), 5000.0, 0.7)
			_chirp(buf, 0.0, j.call(2400.0, 0.2), j.call(1600.0, 0.2), 0.03, 0.2)
		"finish_quake":
			# The ground heaving: a crack, a deep thump that falls far, a rolling rumble, debris pattering.
			_transient(buf, rng, j.call(0.006), 1200.0, 0.9)
			_thump(buf, j.call(80.0), 28.0, j.call(0.3), 0.35)
			_thump_at(buf, 0.09, j.call(55.0), 26.0, j.call(0.25), 0.2)
			_noise_band(buf, rng, 0.0, j.call(0.4), 150.0, 1200.0, 0.9)
			_grains(buf, rng, 0.1, j.call(0.7), 60, 3500.0, 0.6)
			_transient_at(buf, rng, 0.0, 0.03, 2500.0, 0.8)
		"finish_wave":
			# A crescent of force leaving the blade: a bright rising rush that thins into a shimmer.
			_sweep_air(buf, rng, 0.0, j.call(0.4), j.call(1200.0), j.call(5200.0), 0.5)
			_chirp(buf, 0.02, j.call(900.0), j.call(2600.0), 0.3, 0.12)
			_ring(buf, 0.03, j.call(1760.0), 0.18, 0.12)
		"finish_spike":
			# A needle of aether: a sharp tear and a fast high whistle.
			_transient(buf, rng, j.call(0.003), 4500.0, 0.8)
			_chirp(buf, 0.0, j.call(3800.0), j.call(1500.0), 0.2, 0.25)
			_noise_band(buf, rng, 0.0, j.call(0.08), 2500.0, 7000.0, 0.3)
		"finish_palm":
			# A pressure cone: a soft deep whump and a short gust.
			_thump(buf, j.call(110.0), 45.0, j.call(0.14), 0.4)
			_sweep_air(buf, rng, 0.0, j.call(0.3), j.call(600.0), j.call(2400.0), 0.7)
			_noise_band(buf, rng, 0.0, j.call(0.18), 0.0, 700.0, 0.3)
		"prime_slash":   # two blades of air, the second on the heels of the first
			_prime_chime(buf, j)
			_sweep_air(buf, rng, 0.0, j.call(0.26), j.call(1500.0), j.call(4800.0), 0.5)
			_sweep_air(buf, rng, 0.09, j.call(0.26), j.call(1900.0), j.call(5600.0), 0.35)
		"prime_blunt":   # a struck gong's low edge, rolling out
			_prime_chime(buf, j)
			_thump(buf, j.call(130.0), 55.0, j.call(0.16), 0.5)
			_modal(buf, j.call(310.0), [1.0, 1.52, 2.31], [0.3, 0.2, 0.12], [0.3, 0.18, 0.1])
			_noise_band(buf, rng, 0.0, j.call(0.25), 200.0, 1600.0, 0.3)
		"prime_shot":   # a hard bright crack
			_prime_chime(buf, j)
			_transient(buf, rng, j.call(0.004), 3600.0, 0.8)
			_noise_band(buf, rng, 0.0, j.call(0.12), 1800.0, 6000.0, 0.3)
		"prime_pierce":   # a thin tear, falling as it flies off
			_prime_chime(buf, j)
			_transient(buf, rng, j.call(0.003), 4500.0, 0.6)
			_chirp(buf, 0.0, j.call(3400.0), j.call(1300.0), 0.22, 0.2)
		"prime_crush":   # stone splitting: a crack, a deep drop, rubble
			_prime_chime(buf, j)
			_transient(buf, rng, j.call(0.006), 1400.0, 0.8)
			_thump(buf, j.call(85.0), 32.0, j.call(0.22), 0.4)
			_grains(buf, rng, 0.05, j.call(0.5), 34, 3200.0, 0.5)
		"prime_blast":   # a shell with more in it: a deep cough and a rising hiss
			_prime_chime(buf, j)
			_thump(buf, j.call(105.0), 42.0, j.call(0.18), 0.5)
			_sweep_air(buf, rng, 0.02, j.call(0.4), j.call(700.0), j.call(3200.0), 0.4)
		"prime_force":   # a soft deep push of air
			_prime_chime(buf, j)
			_thump(buf, j.call(115.0), 48.0, j.call(0.13), 0.35)
			_sweep_air(buf, rng, 0.0, j.call(0.28), j.call(500.0), j.call(2000.0), 0.6)
		"prime_cast":   # glass struck high, its notes falling
			_prime_chime(buf, j)
			_modal(buf, j.call(1480.0), [1.0, 2.0, 2.98], [0.3, 0.2, 0.12], [0.2, 0.12, 0.07])
			_chirp(buf, 0.03, j.call(2900.0), j.call(1450.0), 0.3, 0.08)
		"finish_ricochet":
			# A bullet glancing off: a bright ping falling in pitch as it flies away.
			_transient(buf, rng, j.call(0.003), 3500.0, 0.6)
			_modal(buf, j.call(2100.0), [1.0, 2.76, 5.4], [0.1, 0.06, 0.03], [0.25, 0.14, 0.08])
			_chirp(buf, 0.01, j.call(3400.0), j.call(1100.0), 0.22, 0.2)
		"finish_pierce":
			# An armour-piercing round: a hard supersonic crack, a thin tearing tail.
			_transient(buf, rng, j.call(0.004), 3000.0, 1.0)
			_thump(buf, j.call(240.0), 70.0, j.call(0.08), 0.8)
			_noise_band(buf, rng, 0.0, j.call(0.22), 1500.0, 6500.0, 0.4)
			_chirp(buf, 0.02, j.call(3000.0), j.call(700.0), 0.3, 0.12)
		"finish_scatter":
			# A double load: two heavy reports a hair apart and a spray of shot.
			_transient(buf, rng, j.call(0.004), 1800.0, 0.9)
			_thump(buf, j.call(150.0), 50.0, j.call(0.11), 0.45)
			_thump_at(buf, 0.05, j.call(130.0), 45.0, j.call(0.12), 0.35)
			_noise_band(buf, rng, 0.0, j.call(0.3), 200.0, 3500.0, 0.45)
			_grains(buf, rng, 0.1, j.call(0.4), 18, 4000.0, 0.2)
		"finish_cluster":
			# Bomblets going off round the shell: a rapid roll of small pops.
			for k in 6:
				var at: float = 0.02 + k * j.call(0.055, 0.3)
				_transient_at(buf, rng, at, 0.012, 1600.0, 0.7)
				_thump_at(buf, at, j.call(190.0, 0.2), 70.0, 0.07, 0.35)
			_noise_band(buf, rng, 0.0, j.call(0.3), 100.0, 1500.0, 0.25)
		"finish_afterburst":
			# The second burst: a hollow, deep boom with a long low tail.
			_transient(buf, rng, j.call(0.005), 1000.0, 0.7)
			_thump(buf, j.call(70.0), 26.0, j.call(0.35), 0.4)
			_noise_band(buf, rng, 0.0, j.call(0.5), 120.0, 1400.0, 0.8)
			_sweep_air(buf, rng, 0.0, j.call(0.6), j.call(2500.0), j.call(500.0), 0.25)
		"finish_fire":
			# Ground fire flaring: a soft whoomph and crackle.
			_thump(buf, j.call(95.0), 45.0, j.call(0.12), 0.3)
			_sweep_air(buf, rng, 0.0, j.call(0.45), j.call(500.0), j.call(2800.0), 0.7)
			_grains(buf, rng, 0.05, j.call(0.45), 22, 5000.0, 0.28)
		"geyser_rumble":
			# The vent about to blow: a low rumble swelling up, the pool gurgling faster.
			_swell(buf, 0.0, j.call(1.0, 0.02), 0.8, j.call(38.0), j.call(62.0), 1.0, 0.85)
			_noise_band(buf, rng, 0.0, j.call(0.5), 80.0, 400.0, 0.3)
			for k in 12:
				var at := rng.randf() * 0.85
				_chirp(buf, at, j.call(180.0, 0.3), j.call(420.0, 0.25), 0.05, 0.25)
		"moon_well":
			# The well drawing you in: a deep tone sliding up, a violet shimmer, air sucked inwards.
			_swell(buf, 0.0, j.call(1.9, 0.04), 0.55, j.call(70.0), j.call(150.0), 1.0, 0.7)
			_swell(buf, 0.1, j.call(1.8, 0.04), 0.5, j.call(420.0), j.call(900.0), 1.0, 0.18)
			_sweep_air(buf, rng, 0.0, j.call(1.9, 0.03), j.call(700.0), j.call(3200.0), 0.3)
		"bell_toll":
			# A bronze bell as tall as a house: the clapper's knock, a low hum note, the strike note a tenth over it, and a slow beat between two
			# near partials that makes it throb as it dies.
			var f: float = j.call(98.0, 0.015)
			_transient(buf, rng, j.call(0.006), 900.0, 0.5)
			_thump(buf, f * 0.9, f * 0.5, j.call(0.12), 0.5)
			_modal(buf, f * 0.5, [1.0, 1.008], [1.9, 1.8], [0.5, 0.35])
			_modal(buf, f, [1.0, 1.006, 1.19, 1.5, 2.0, 2.52, 2.66, 3.01, 4.1], [1.5, 1.4, 1.1, 0.8, 0.9, 0.45, 0.4, 0.3, 0.18],
				[0.5, 0.35, 0.4, 0.22, 0.4, 0.2, 0.16, 0.14, 0.1])
			_noise_band(buf, rng, 0.0, j.call(0.05), 1500.0, 5200.0, 0.18)
		"bell_hit":
			# A blow on thick bronze from outside: a dull knock first, then a short, half-choked ring.
			var f: float = j.call(210.0, 0.06)
			_transient(buf, rng, j.call(0.004), 1800.0, 0.8)
			_thump(buf, j.call(150.0), j.call(70.0), j.call(0.08), 0.7)
			_modal(buf, f, [1.0, 1.19, 1.5, 2.01, 2.7, 3.9], [0.32, 0.26, 0.2, 0.16, 0.1, 0.06], [0.4, 0.3, 0.22, 0.25, 0.16, 0.1])
			_noise_band(buf, rng, 0.0, j.call(0.03), 2200.0, 6500.0, 0.3)
		"bell_raise":
			# The bell of sound closing: a rising hum gathered out of the air, water drawn up with it, and a glassy edge as it locks.
			var f: float = j.call(98.0, 0.02)
			var length: float = j.call(1.35, 0.04)
			for h in [[1.0, 0.45], [1.5, 0.25], [2.0, 0.3], [3.0, 0.14]]:
				_swell(buf, 0.0, length, 0.85, f * h[0] * 0.7, f * h[0], 1.0, h[1])
			_sweep_air(buf, rng, 0.0, length, j.call(300.0), j.call(2600.0), 0.25)
			_ring(buf, length * 0.95, f * 8.0, 0.3, 0.2)
			_ring(buf, length * 0.95, f * 10.7, 0.22, 0.14)
		"bell_crack":
			# Bronze giving way: a splitting report, the bell's note bent flat and buzzing on the crack, and shards ringing off the floor.
			var f: float = j.call(116.0, 0.03)
			_transient(buf, rng, j.call(0.008), 2600.0, 1.0)
			_thump(buf, j.call(130.0), j.call(36.0), j.call(0.22), 0.9)
			_modal(buf, f, [1.0, 1.13, 1.41, 2.21, 2.9], [0.5, 0.45, 0.32, 0.25, 0.15], [0.45, 0.4, 0.3, 0.25, 0.15])
			_buzz(buf, rng, 0.0, j.call(0.35), f * 1.5, 0.25)
			for k in 8:
				_ring(buf, rng.randf_range(0.12, 1.1), rng.randf_range(700.0, 2400.0), rng.randf_range(0.06, 0.2), 0.13)
			_grains(buf, rng, 0.08, j.call(0.7), 30, j.call(2400.0), 0.25)
		"bell_roll":
			# A bell the size of a cart rolling on stone: a grinding rumble that comes and goes with each turn, the lip clanking as it comes round.
			for k in 4:
				var at: float = 0.02 + k * j.call(0.33, 0.04)
				_thump_at(buf, at, j.call(88.0), j.call(46.0), 0.1, 0.6)
				_noise_band(buf, rng, at, j.call(0.22), 90.0, 900.0, 0.45)
				_ring(buf, at, j.call(236.0, 0.08), 0.18, 0.2)
				_ring(buf, at, j.call(281.0, 0.08), 0.14, 0.14)
			_grains(buf, rng, 0.0, j.call(1.25), 60, j.call(1600.0), 0.22)
		"peal_bell":
			# A hung bronze bell a creature can strike: a wooden knock, then a clean, warm note (the bell's size is its pitch).
			var f: float = j.call(392.0, 0.004)
			_transient(buf, rng, j.call(0.004), 1600.0, 0.4)
			_modal(buf, f, [0.5, 1.0, 1.004, 1.2, 1.5, 2.0, 2.67, 3.0], [1.1, 0.95, 0.9, 0.6, 0.4, 0.5, 0.22, 0.18],
				[0.25, 0.5, 0.25, 0.22, 0.12, 0.28, 0.1, 0.08])
		"peal_wrong":
			# Two bells against each other: a sour, choked clang and a low growl of bronze.
			var f: float = j.call(330.0, 0.02)
			_transient(buf, rng, j.call(0.005), 1400.0, 0.7)
			_modal(buf, f, [1.0, 1.06, 1.42, 1.51, 2.1], [0.3, 0.3, 0.22, 0.22, 0.12], [0.4, 0.4, 0.3, 0.3, 0.2])
			_buzz(buf, rng, 0.0, j.call(0.25), f * 0.25, 0.3)
		"moon_chime":
			# The bridge's warning: a clear two-note chime, the second a fifth up (a flicker you can hear).
			_modal(buf, j.call(880.0, 0.03), [1.0, 2.76, 5.4], [0.5, 0.25, 0.1], [0.5, 0.2, 0.08])
			_ring(buf, 0.18, j.call(1320.0, 0.03), 0.3, 0.35)
			_transient(buf, rng, j.call(0.003), 5000.0, 0.2)
		"moon_gone":
			# Moonlight going out: a soft downward sweep and a faint airy sigh.
			_chirp(buf, 0.0, j.call(1100.0), j.call(300.0), 0.4, 0.3)
			_sweep_air(buf, rng, 0.0, j.call(0.7), j.call(2400.0), j.call(500.0), 0.25)
		"moon_tide":
			# A low wave rolling out: a swelling wash and a dull thud at its start.
			_thump(buf, j.call(110.0), 50.0, j.call(0.18), 0.6)
			_sweep_air(buf, rng, 0.0, j.call(1.3, 0.03), j.call(900.0), j.call(2800.0), 0.4)
			_noise_band(buf, rng, 0.1, j.call(0.9), 200.0, 1400.0, 0.3)
		"lamp_burst":
			# A great lamp's globe goes: a thick glass pop, a gulp of flame, shards over stone.
			_transient(buf, rng, j.call(0.004), 4200.0, 0.8)
			_thump(buf, j.call(170.0), 70.0, j.call(0.1), 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.16), 300.0, 1600.0, 0.5)
			_modal(buf, j.call(1750.0, 0.04), [1.0, 1.47, 2.09, 2.9], [0.2, 0.16, 0.12, 0.09], [0.2, 0.16, 0.12, 0.08])
			_grains(buf, rng, 0.05, j.call(0.6), 26, j.call(5000.0), 0.3)
		"post_fall":
			# Four metres of iron go over: a groan as it leans, the long ringing crash, one bounce.
			_swell(buf, 0.0, j.call(0.35), 0.7, j.call(110.0), j.call(82.0), 0.5, 0.25)
			_thump_at(buf, 0.24, j.call(88.0), 34.0, j.call(0.22), 1.0)
			_modal(buf, j.call(210.0, 0.03), [1.0, 1.58, 2.32, 3.4, 4.7], [0.3, 0.26, 0.2, 0.14, 0.1], [0.3, 0.26, 0.2, 0.14, 0.08])
			_noise_band(buf, rng, 0.24, j.call(0.2), 200.0, 2200.0, 0.5)
			_thump_at(buf, 0.62, j.call(120.0), 55.0, j.call(0.1), 0.45)
			_grains(buf, rng, 0.3, j.call(0.7), 24, j.call(2200.0), 0.2)
		"pipe_groan":
			# The Basalt Organ (step 446): columns shuddering in their sockets, stone ticking on stone, climbing.
			_swell(buf, 0.0, 1.15, 0.8, j.call(52.0), j.call(84.0), 1.4, 0.4)
			_grains(buf, rng, 0.05, 1.0, 34, j.call(1300.0), 0.3)
			for k in 5:
				_ring(buf, 0.1 + 0.95 * sqrt(k / 5.0), j.call(410.0 + 30.0 * k, 0.04), 0.05, 0.16)
		"pipe_slam":
			# They come up: a hard stone punch, the pipes ringing hollow a fifth apart, chips falling back.
			_thump_at(buf, 0.0, j.call(125.0), 40.0, j.call(0.16), 1.0)
			_transient(buf, rng, j.call(0.004), 2600.0, 0.5)
			_noise_band(buf, rng, 0.0, j.call(0.16), 200.0, 1900.0, 0.5)
			_ring(buf, 0.02, j.call(147.0, 0.02), 0.26, 0.26)
			_ring(buf, 0.03, j.call(220.0, 0.02), 0.2, 0.16)
			_grains(buf, rng, 0.15, 0.6, 20, j.call(2100.0), 0.2)
		"organ_draw":
			# The sea drawing breath through the mouths: air pulled in, one low pipe starting to speak, rising.
			_sweep_air(buf, rng, 0.0, 1.35, j.call(180.0), j.call(1300.0), 0.42)
			_swell(buf, 0.1, 1.25, 0.88, j.call(98.0, 0.015), j.call(147.0, 0.015), 1.3, 0.3)
			_swell(buf, 0.3, 1.05, 0.88, j.call(196.0, 0.015), j.call(294.0, 0.015), 1.3, 0.14)
		"organ_blow":
			# And letting it go: a great open chord with the wind roaring over it, dying as the breath runs out.
			_sweep_air(buf, rng, 0.0, 2.0, j.call(1500.0), j.call(420.0), 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.5), 120.0, 900.0, 0.35)
			for k in 4:
				var f: float = [73.5, 147.0, 220.0, 294.0][k]
				_swell(buf, 0.0, 2.1, 0.12, j.call(f, 0.008), j.call(f * 0.985, 0.008), 1.0, [0.34, 0.26, 0.18, 0.1][k])
		"gate_lock":
			# The Drowned Gate's lock (step 441): eight bolts drawn one after another, quickening, then a deep brass boom.
			for k in 8:
				var at := 0.02 + 1.3 * pow(k / 8.0, 0.8)
				_ring(buf, at, j.call(320.0 + 14.0 * k, 0.02), 0.09, 0.28)
				_thump_at(buf, at, j.call(120.0), 60.0, j.call(0.05), 0.4)
			_thump_at(buf, 1.4, j.call(82.0), 38.0, j.call(0.2), 0.9)
			_ring(buf, 1.42, j.call(196.0, 0.02), 0.45, 0.22)
			_ring(buf, 1.42, j.call(294.0, 0.02), 0.34, 0.12)
		"gate_open":
			# Its wings lifting: timber groaning up from the floor, water let go, iron grinding, a slow warm chord as it gives.
			_swell(buf, 0.0, 3.6, 0.5, j.call(46.0, 0.03), j.call(62.0, 0.03), 0.7, 0.5)
			_swell(buf, 0.2, 2.6, 0.4, j.call(98.0, 0.03), j.call(131.0, 0.03), 1.2, 0.22)
			_sweep_air(buf, rng, 0.0, 3.4, j.call(250.0), j.call(900.0), 0.34)
			_grains(buf, rng, 0.1, 3.2, 46, j.call(1500.0), 0.2)
			for k in 3:
				_swell(buf, 0.9 + 0.25 * k, 2.3, 0.5, j.call([196.0, 247.0, 294.0][k], 0.01), j.call([196.0, 247.0, 294.0][k], 0.01), 0.9, 0.09)
		"flame_take":
			# A flame lifted off a wick: a soft gulp of air and a small warm note going up.
			_sweep_air(buf, rng, 0.0, j.call(0.35), j.call(280.0), j.call(1300.0), 0.42)
			_swell(buf, 0.03, j.call(0.5), 0.3, j.call(196.0, 0.02), j.call(294.0, 0.02), 0.8, 0.2)
			_ring(buf, 0.14, j.call(880.0, 0.02), 0.2, 0.1)
		"flame_gutter":
			# Nearly knocked out: two quick flaps of air.
			for k in 2:
				_sweep_air(buf, rng, 0.02 + 0.13 * k, j.call(0.14), j.call(900.0), j.call(260.0), 0.42 - 0.12 * k)
		"flame_out":
			# Out: the air falls away, a wet hiss, one low note.
			_sweep_air(buf, rng, 0.0, j.call(0.4), j.call(1500.0), j.call(220.0), 0.4)
			_noise_band(buf, rng, 0.08, j.call(0.25), 2500.0, 6000.0, 0.14)
			_swell(buf, 0.04, j.call(0.5), 0.2, j.call(165.0, 0.02), j.call(110.0, 0.02), 0.8, 0.24)
		"iron_fly":
			# Scrap torn off a wall: a screech of a rivet, then its weight cutting the air.
			_transient(buf, rng, j.call(0.004), 3200.0, 0.5)
			_modal(buf, j.call(640.0, 0.06), [1.0, 1.71, 2.6], [0.09, 0.07, 0.05], [0.24, 0.18, 0.12])
			_sweep_noise(buf, rng, j.call(260.0), j.call(1500.0), 0.7)
		"lode_clang":
			# Iron slams onto the lode and holds: a dead, heavy knock, a short bitter ring that is choked off.
			_transient(buf, rng, j.call(0.004), 2600.0, 0.8)
			_thump(buf, j.call(120.0), 44.0, j.call(0.18), 1.0)
			_modal(buf, j.call(330.0, 0.03), [1.0, 1.52, 2.27, 3.13, 4.4], [0.26, 0.22, 0.17, 0.12, 0.08], [0.36, 0.3, 0.22, 0.14, 0.1])
			_noise_band(buf, rng, 0.0, j.call(0.07), 700.0, 3200.0, 0.35)
		"lamp_roll":
			# A great lamp drops, bounces twice on its brass cage and rolls to rest, glass humming inside it.
			for i in 3:
				var at: float = [0.0, 0.24, 0.42][i]
				_thump_at(buf, at, j.call(240.0), 120.0, 0.06, [0.7, 0.45, 0.28][i])
				_ring(buf, at, j.call(980.0, 0.04), 0.14, [0.2, 0.14, 0.1][i])
			_noise_band(buf, rng, 0.4, j.call(0.2), 160.0, 900.0, 0.35)
			_grains(buf, rng, 0.42, j.call(0.5), 16, j.call(1800.0), 0.18)
		"lode_hum":
			# The Pull: a beating magnet hum that climbs all the while it drags, iron ticking as it creeps.
			_swell(buf, 0.0, 4.5, 0.86, j.call(48.0, 0.02), j.call(74.0, 0.02), 1.6, 0.6)
			_swell(buf, 0.0, 4.5, 0.86, j.call(50.5, 0.02), j.call(78.5, 0.02), 1.6, 0.5)
			_swell(buf, 0.4, 4.1, 0.88, j.call(145.0, 0.02), j.call(228.0, 0.02), 1.8, 0.16)
			_sweep_air(buf, rng, 0.0, 4.4, j.call(120.0), j.call(900.0), 0.28)
			_grains(buf, rng, 0.6, 3.5, 40, j.call(3000.0), 0.12)
		"lode_roar":
			# A blind thing as big as a tunnel: a wet growl from the chest that opens to a bellow, stone shaking under it.
			_swell(buf, 0.0, j.call(1.8, 0.04), 0.3, j.call(66.0, 0.03), j.call(46.0, 0.03), 0.8, 0.7)
			_swell(buf, 0.05, j.call(1.6, 0.04), 0.28, j.call(99.0, 0.03), j.call(71.0, 0.03), 0.8, 0.4)
			_swell(buf, 0.12, j.call(1.3), 0.3, j.call(213.0, 0.03), j.call(150.0, 0.03), 0.9, 0.2)
			for i in 14:      # the growl's flutter
				_thump_at(buf, 0.06 + i * 0.075, j.call(130.0), 70.0, 0.03, 0.3 * (1.0 - i / 16.0))
			_sweep_air(buf, rng, 0.05, j.call(1.6), j.call(240.0), j.call(1100.0), 0.5)
		"wick_inhale":
			# A cave's worth of air going in through teeth: a long rising draught, wet flutter under it.
			_sweep_air(buf, rng, 0.0, j.call(1.2), j.call(180.0), j.call(1500.0), 0.8)
			for i in 9:
				_thump_at(buf, 0.1 + i * 0.12, j.call(95.0 + i * 5.0), 60.0, 0.035, 0.12 + 0.03 * i)
		"wick_crawl":
			# Fins on wet stone, one after the other, and what it drags behind them.
			for i in 5:
				_noise_band(buf, rng, i * 0.16, 0.06, 220.0, 1500.0, 0.42)
				_thump_at(buf, i * 0.16, j.call(105.0), 52.0, 0.06, 0.55)
			_noise_band(buf, rng, 0.0, j.call(0.7), 120.0, 700.0, 0.18)
		"wick_gulp":
			# Jaws over the light, a swallow going down in three, and something in there that rings.
			_noise_band(buf, rng, 0.0, 0.05, 300.0, 2600.0, 0.6)
			_thump(buf, j.call(120.0), 45.0, j.call(0.16), 0.9)
			for i in 3:
				_thump_at(buf, 0.18 + i * 0.13, j.call(150.0 - 25.0 * i), 58.0, 0.08, 0.6 - 0.1 * i)
				_noise_band(buf, rng, 0.18 + i * 0.13, 0.04, 200.0, 900.0, 0.25)
			_swell(buf, 0.45, j.call(0.5), 0.3, j.call(420.0, 0.03), j.call(310.0, 0.03), 0.6, 0.16)
		"wick_snap":
			# A gate of needles shutting: the clack, its two dozen teeth a hair apart, the weight behind it.
			_transient(buf, rng, j.call(0.005), 2100.0, 0.9)
			for i in 6:
				_noise_band(buf, rng, 0.004 + i * 0.011, 0.014, 1700.0, 5600.0, 0.32)
			_thump(buf, j.call(130.0), 52.0, j.call(0.13), 0.85)
		"wick_roar":
			# No voice to speak of: a drowned moan through a throat too wide, sinking, with water moving in it.
			_swell(buf, 0.0, j.call(1.7, 0.04), 0.35, j.call(88.0, 0.03), j.call(52.0, 0.03), 0.9, 0.6)
			_swell(buf, 0.08, j.call(1.5, 0.04), 0.3, j.call(133.0, 0.03), j.call(80.0, 0.03), 0.9, 0.35)
			for i in 11:
				_thump_at(buf, 0.15 + i * 0.12, j.call(170.0), 85.0, 0.04, 0.22 * (1.0 - i / 14.0))
			_sweep_air(buf, rng, 0.0, j.call(1.6), j.call(900.0), j.call(200.0), 0.45)
		"lode_run":
			# Tons of it at a gallop: the falls of its feet, plates rattling, gravel thrown.
			for i in 5:
				_thump_at(buf, i * 0.15, j.call(84.0), 40.0, 0.09, 0.6 + 0.08 * i)
				_noise_band(buf, rng, i * 0.15, 0.05, 250.0, 1400.0, 0.25)
			_grains(buf, rng, 0.0, j.call(0.8), 34, j.call(2000.0), 0.22)
		"lode_skid":
			# Claws dragging it to a halt: a long grinding scrape, a shoulder into the wall.
			_noise_band(buf, rng, 0.0, j.call(0.16), 350.0, 2400.0, 0.6)
			_thump_at(buf, 0.1, j.call(90.0), 42.0, j.call(0.14), 0.8)
			_grains(buf, rng, 0.0, j.call(0.6), 38, j.call(2600.0), 0.3)
		"lode_rake":
			# Five long claws across stone: a heavy swing of air, five ticks of edge.
			_sweep_noise(buf, rng, j.call(220.0), j.call(1700.0), 0.9)
			for i in 5:
				_noise_band(buf, rng, 0.12 + i * 0.022, 0.035, 1500.0, 5200.0, 0.3)
			_thump_at(buf, 0.1, j.call(140.0), 62.0, 0.08, 0.6)
		"lode_slam":
			# Both hands through the floor: the deepest blow it has, slabs breaking, the hall answering.
			_thump(buf, j.call(74.0), 27.0, j.call(0.26), 1.0)
			_transient(buf, rng, j.call(0.007), 1500.0, 0.8)
			_noise_band(buf, rng, 0.0, j.call(0.2), 70.0, 900.0, 0.6)
			_thump_at(buf, 0.13, j.call(58.0), 30.0, j.call(0.18), 0.4)
			_grains(buf, rng, 0.05, j.call(0.8), 40, j.call(1800.0), 0.28)
		"lode_dig":
			# Down it goes: earth shovelled in three great strokes, closing over it.
			for i in 3:
				_noise_band(buf, rng, i * 0.2, 0.1, 90.0, 900.0, 0.7 - 0.12 * i)
				_thump_at(buf, i * 0.2, j.call(90.0), 44.0, 0.09, 0.6 - 0.1 * i)
			_grains(buf, rng, 0.0, j.call(0.85), 44, j.call(1500.0), 0.3)
		"iron_burst":
			# Every piece it wore flung off at once: a crack, a spray of ringing iron going away from you.
			_transient(buf, rng, j.call(0.005), 2400.0, 0.9)
			_thump(buf, j.call(105.0), 40.0, j.call(0.2), 0.9)
			for i in 5:
				_ring(buf, 0.03 * i, j.call(420.0 + 170.0 * i, 0.05), 0.18, 0.16)
			_noise_band(buf, rng, 0.02, j.call(0.22), 400.0, 3000.0, 0.45)
		"crystal_groan":
			# A fang about to let go: a thin glass whine bending up, ticks of it cracking, grit coming down.
			_swell(buf, 0.0, j.call(1.0), 0.7, j.call(880.0, 0.03), j.call(1180.0, 0.03), 0.3, 0.2)
			_grains(buf, rng, 0.0, j.call(0.95), 22, j.call(4200.0), 0.22)
			for i in 4:
				_transient_at(buf, rng, 0.12 + 0.26 * i + rng.randf() * 0.05, 0.002, 5200.0, 0.2 + 0.09 * i)
		"crystal_crash":
			# It lands point first: a deep blow through the floor, a hard bright break, splinters ringing away.
			_thump(buf, j.call(95.0), 38.0, j.call(0.24), 0.95)
			_transient(buf, rng, j.call(0.004), 5200.0, 0.85)
			_modal(buf, j.call(1350.0, 0.04), [1.0, 1.62, 2.41, 3.37], [0.5, 0.36, 0.26, 0.16], [0.3, 0.22, 0.16, 0.1])
			_grains(buf, rng, 0.04, j.call(0.8), 36, j.call(5200.0), 0.3)
		"roof_groan":
			# Stone shifting overhead: a low grind that swells, and gravel starting to run.
			_noise_band(buf, rng, 0.0, j.call(1.0), 50.0, 240.0, 0.6)
			_swell(buf, 0.0, j.call(1.0), 0.8, j.call(74.0, 0.04), j.call(58.0, 0.04), 0.4, 0.35)
			_grains(buf, rng, 0.15, j.call(0.8), 28, j.call(1500.0), 0.22)
		"rock_crash":
			# A boulder down: a dead heavy thud, a crack of stone, rubble settling.
			_thump(buf, j.call(82.0), 32.0, j.call(0.26), 1.0)
			_transient(buf, rng, j.call(0.007), 1300.0, 0.7)
			_noise_band(buf, rng, 0.0, j.call(0.2), 80.0, 700.0, 0.5)
			_grains(buf, rng, 0.08, j.call(0.6), 22, j.call(1200.0), 0.3)
		"star_fall":
			# A star coming down: a thin whistle sliding down and a rising hiss (the red ring is closing).
			_chirp(buf, 0.0, j.call(2600.0, 0.03), j.call(500.0), 1.2, 0.3)
			_sweep_air(buf, rng, 0.0, j.call(1.2, 0.03), j.call(1500.0), j.call(5000.0), 0.3)
		"star_crash":
			# The landing: a deep thud, a bright crack and a ringing shimmer of glass-star bits.
			_thump(buf, j.call(70.0), 35.0, j.call(0.3), 0.9)
			_transient(buf, rng, j.call(0.003), 4500.0, 0.8)
			_grains(buf, rng, 0.02, j.call(0.5), 24, j.call(3200.0), 0.3)
			_ring(buf, 0.03, j.call(1800.0, 0.03), 0.8, 0.3)
		"star_updraft":
			# A column of air: a soft rising rush.
			_sweep_air(buf, rng, 0.0, j.call(0.7, 0.03), j.call(500.0), j.call(2600.0), 0.35)
			_chirp(buf, 0.0, j.call(300.0), j.call(800.0), 0.5, 0.15)
		"hook_throw":
			# The line running out: a quick bright swish that climbs, and a thin silver thread behind it.
			_sweep_air(buf, rng, 0.0, j.call(0.22, 0.05), j.call(1400.0), j.call(5200.0), 0.5)
			_chirp(buf, 0.0, j.call(900.0, 0.05), j.call(2100.0, 0.05), 0.16, 0.22)
			_transient(buf, rng, j.call(0.003), 3500.0, 0.3)
		"hook_latch":
			# The bite: a small hard clink, the line's twang settling, a star's ring over it.
			_transient(buf, rng, j.call(0.003), 4200.0, 0.7)
			_thump(buf, j.call(210.0), 120.0, j.call(0.06), 0.45)
			_modal(buf, j.call(1480.0, 0.02), [1.0, 1.5, 2.67], [0.32, 0.2, 0.1], [0.4, 0.22, 0.1])
			_chirp(buf, 0.01, j.call(420.0), j.call(300.0), 0.14, 0.2)
		"mirror_notch":
			# Stone on a bronze pivot: a short grind, a click into its notch, the glass ringing faintly.
			_noise_band(buf, rng, 0.0, j.call(0.16), 350.0, 2200.0, 0.45)
			_swell(buf, 0.0, j.call(0.18, 0.04), 0.5, j.call(120.0), j.call(165.0), 0.8, 0.3)
			_transient_at(buf, rng, 0.17, 0.008, 2600.0, 0.7)
			_thump_at(buf, 0.17, j.call(170.0), 90.0, 0.07, 0.4)
			_ring(buf, 0.18, j.call(2350.0, 0.03), 0.22, 0.14)
		"lens_hum":
			# Sunlight held in glass: a warm steady tone with a soft shimmer that swells and falls (one breath, laid end over end).
			_swell(buf, 0.0, j.call(0.88, 0.01), 0.5, j.call(392.0, 0.01), j.call(396.0, 0.01), 1.0, 0.4)
			_swell(buf, 0.0, j.call(0.88, 0.01), 0.5, j.call(588.0, 0.01), j.call(590.0, 0.01), 1.0, 0.2)
			_sweep_air(buf, rng, 0.0, j.call(0.86, 0.02), j.call(4200.0), j.call(5200.0), 0.1)
		"glass_burn":
			# Thornglass giving way: a sizzle, then it cracks and falls in bright splinters.
			_sweep_air(buf, rng, 0.0, j.call(0.3), j.call(5500.0), j.call(2600.0), 0.35)
			_transient_at(buf, rng, 0.12, 0.006, 4000.0, 0.8)
			_grains(buf, rng, 0.13, j.call(0.7), 34, j.call(4200.0), 0.35)
			_modal(buf, j.call(1900.0, 0.04), [1.0, 2.3, 3.9], [0.35, 0.2, 0.1], [0.2, 0.12, 0.06])
		"veil_part":
			# Shadow parting: a long breath drawn upward and a soft high chime as the light comes through.
			_sweep_air(buf, rng, 0.0, j.call(1.1, 0.03), j.call(500.0), j.call(3000.0), 0.4)
			_swell(buf, 0.0, j.call(0.9, 0.03), 0.6, j.call(130.0), j.call(260.0), 1.0, 0.3)
			_ring(buf, 0.45, j.call(1175.0, 0.02), 0.6, 0.25)
			_ring(buf, 0.6, j.call(1568.0, 0.02), 0.55, 0.18)
		"sun_beam":
			# Light firing: a bright zap-hiss and a high ringing tone.
			_transient(buf, rng, j.call(0.004), 6000.0, 0.6)
			_chirp(buf, 0.0, j.call(2400.0), j.call(900.0), 0.3, 0.35)
			_sweep_air(buf, rng, 0.0, j.call(0.5), j.call(6000.0), j.call(2500.0), 0.3)
		"sun_flare_warn":
			# A flare building: a tone sliding up and a rising crackle.
			_swell(buf, 0.0, j.call(0.95, 0.04), 0.5, j.call(180.0), j.call(520.0), 1.0, 0.5)
			_sweep_air(buf, rng, 0.0, j.call(0.95, 0.03), j.call(1200.0), j.call(5000.0), 0.3)
		"sun_flare":
			# The eruption: a hard whump and a roaring hiss that falls away.
			_transient(buf, rng, 0.005, 2500.0, 0.8)
			_thump(buf, j.call(80.0), 35.0, j.call(0.22), 0.9)
			_sweep_air(buf, rng, 0.0, j.call(0.9), j.call(6500.0), j.call(1200.0), 0.5)
		"geyser_burst":
			# The eruption: a deep whump, a roaring hiss that falls away, water pattering down.
			_transient(buf, rng, 0.006, 1800.0, 0.8)
			_thump(buf, j.call(90.0), 40.0, j.call(0.25), 0.9)
			_sweep_air(buf, rng, 0.0, j.call(1.1), j.call(5500.0), j.call(1500.0), 0.55)
			_noise_band(buf, rng, 0.0, j.call(0.5), 300.0, 3000.0, 0.4)
			_grains(buf, rng, 0.45, j.call(0.7), 40, 3000.0, 0.3)
		"spore_hiss":
			# The spore trap swelling: a rising, spitting hiss.
			_sweep_air(buf, rng, 0.0, j.call(0.8, 0.03), j.call(1500.0), j.call(6500.0), 0.5)
			_grains(buf, rng, 0.1, j.call(0.7), 18, 4000.0, 0.2)
		"spore_burst":
			# The caps bursting: a soft whump and a dusty puff that spreads.
			_thump(buf, j.call(120.0), 55.0, j.call(0.12), 0.7)
			_noise_band(buf, rng, 0.0, j.call(0.35), 200.0, 1600.0, 0.5)
			_sweep_air(buf, rng, 0.03, j.call(0.8), j.call(2500.0), j.call(800.0), 0.3)
		"valve_turn":
			# A wheel grinding round: a rasping iron groan with a few clanks, ending in a heavy clunk.
			_swell(buf, 0.0, j.call(0.6, 0.03), 0.5, j.call(90.0), j.call(140.0), 0.8, 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.6), 300.0, 1800.0, 0.3)
			for k in 4:
				_transient_at(buf, rng, 0.08 + k * 0.13 + rng.randf() * 0.04, 0.01, 1800.0, 0.35)
			_thump(buf, j.call(80.0), 40.0, j.call(0.15), 0.7)
		"plate_step":
			# A stone plate sinking: a soft thud and a short wet squelch.
			_thump(buf, j.call(130.0), 70.0, j.call(0.08), 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.12), 200.0, 1200.0, 0.3)
		"plate_solved":
			# Every plate down: a rising chime of three blips and a low unlatching thump.
			for k in 3:
				_chirp(buf, k * 0.1, j.call(520.0 * (1.0 + 0.25 * k), 0.03), j.call(700.0 * (1.0 + 0.25 * k)), j.call(0.2), 0.35)
			_thump(buf, j.call(70.0), 45.0, j.call(0.2), 0.6)
		"plate_reset":
			# Time ran out: the plates pop back up, a falling blip and a dry rattle.
			_chirp(buf, 0.0, j.call(480.0, 0.03), j.call(200.0), j.call(0.3), 0.4)
			_noise_band(buf, rng, 0.0, j.call(0.25), 400.0, 2400.0, 0.25)
		"bulb_swell":
			# The bulb swelling before it bursts: a rising wet creak and bubbling.
			_swell(buf, 0.0, j.call(0.9, 0.03), 0.8, j.call(60.0), j.call(160.0), 0.8, 0.5)
			for k in 8:
				var at := rng.randf() * 0.8
				_chirp(buf, at, j.call(200.0, 0.3) * (1.0 + at), j.call(420.0, 0.3), j.call(0.05, 0.3), 0.25)
		"bulb_burst":
			# The burst: a wet crack, a dull whump and a spray of spores.
			_transient(buf, rng, 0.006, 2000.0, 0.8)
			_thump(buf, j.call(100.0), 45.0, j.call(0.18), 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.5), 300.0, 2500.0, 0.5)
			_grains(buf, rng, 0.05, j.call(0.5), 22, 3200.0, 0.2)
		"vine_rot":
			# A vine wall decaying: a long soft crumbling hiss with slow creaks.
			_noise_band(buf, rng, 0.0, j.call(1.1), 120.0, 900.0, 0.45)
			_sweep_air(buf, rng, 0.1, j.call(0.9), j.call(2200.0), j.call(500.0), 0.3)
			for k in 5:
				_transient_at(buf, rng, 0.1 + rng.randf() * 0.9, 0.015, 1500.0, 0.3)
		"toxic_bubble":
			# A toxic pool churning as you wade in: a thick gurgle and a run of wet pops, rising.
			_noise_band(buf, rng, 0.0, j.call(0.5), 90.0, 500.0, 0.35)
			for k in 9:
				var at := rng.randf() * 0.6
				var f: float = j.call(220.0, 0.35) * (1.0 + at)
				_chirp(buf, at, f, f * 1.9, j.call(0.05, 0.3), 0.3)
			_grains(buf, rng, 0.1, j.call(0.5), 12, 1800.0, 0.14)
		"roots_creak":
			# Roots straining under the floor: a low wooden groan that wavers, with dry crackles.
			_swell(buf, 0.0, j.call(0.8, 0.03), 0.55, j.call(70.0), j.call(110.0), 0.9, 0.7)
			_noise_band(buf, rng, 0.0, j.call(0.7), 150.0, 700.0, 0.2)
			for k in 7:
				_transient_at(buf, rng, 0.1 + rng.randf() * 0.65, 0.012, 2600.0, 0.35)
		"roots_snap":
			# The roots clamping shut: a sharp crack, a dull wooden thud and a rustle.
			_transient(buf, rng, 0.008, 2200.0, 0.9)
			_thump(buf, j.call(95.0), 45.0, j.call(0.12), 0.8)
			_noise_band(buf, rng, 0.02, j.call(0.3), 600.0, 3500.0, 0.3)
			_grains(buf, rng, 0.05, j.call(0.3), 14, 3000.0, 0.2)
		"step_mire":
			# Wading through peat: a heavy wet squelch, then the suck of the foot pulling out.
			_noise_band(buf, rng, 0.0, j.call(0.12), 150.0, 900.0, 0.6)
			_thump(buf, j.call(110.0), 70.0, j.call(0.06), 0.35)
			_chirp(buf, j.call(0.14), j.call(700.0, 0.15), j.call(280.0, 0.15), j.call(0.08), 0.22)
			_noise_band(buf, rng, j.call(0.13), j.call(0.08), 400.0, 1500.0, 0.2)
		"steam_hiss":
			# Frost boiled away: a sharp spit, a long airy hiss that falls, a few bubbling pops.
			_transient(buf, rng, 0.004, 4200.0, 0.4)
			_sweep_air(buf, rng, 0.02, j.call(1.0), j.call(6000.0), j.call(2000.0), 0.4)
			_noise_band(buf, rng, 0.05, j.call(0.9), 2500.0, 7000.0, 0.3)
			_grains(buf, rng, 0.1, j.call(0.6), 12, 900.0, 0.2)
		"keeper_chirp":
			# A stall keeper says hello: a soft click, two bright rising chirps (a little
			# question), a breathy sparkle as tail. Friendly: high, short, no grit.
			_transient(buf, rng, 0.003, 3200.0, 0.18)
			_chirp(buf, 0.0, j.call(820.0, 0.06), j.call(1240.0, 0.06), 0.09, 0.32)
			_chirp(buf, 0.11, j.call(980.0, 0.06), j.call(1560.0, 0.08), 0.12, 0.28)
			_grains(buf, rng, 0.12, j.call(0.28), 8, 6500.0, 0.08)
		"buff_on":
			# An enemy steeled: a warm brassy shimmer that rises.
			_chirp(buf, 0.0, j.call(300.0, 0.05), j.call(450.0, 0.05), 0.4, 0.35)
			_chirp(buf, 0.0, j.call(600.0, 0.05), j.call(900.0, 0.05), 0.35, 0.2)
			_grains(buf, rng, 0.05, j.call(0.4), 14, 5000.0, 0.2)
		"ward_block":
			# A blow turned by the Warden's shield: a hard glassy tick, a short bright ring.
			_transient(buf, rng, j.call(0.003), 3800.0, 0.8)
			_ring(buf, 0.0, j.call(1180.0, 0.05), 0.12, 0.35)
			_ring(buf, 0.0, j.call(1770.0, 0.05), 0.09, 0.22)
			_noise_band(buf, rng, 0.0, j.call(0.05), 2400.0, 6500.0, 0.25)
		"ward_shatter":
			# The Warden's shield breaking: a crack, a spray of glass, a falling golden chime.
			_transient(buf, rng, j.call(0.005), 3000.0, 1.0)
			_thump(buf, j.call(180.0), 70.0, j.call(0.08), 0.6)
			for k in 9:
				_ring(buf, rng.randf_range(0.0, 0.2), rng.randf_range(1600.0, 4800.0), rng.randf_range(0.04, 0.1), 0.22)
			_chirp(buf, 0.04, j.call(1300.0, 0.05), j.call(520.0, 0.05), 0.5, 0.3)
			_noise_band(buf, rng, 0.0, j.call(0.18), 1800.0, 7000.0, 0.35)
		"mend_pulse":
			# A healing pulse: a soft low swell and a rising, warm chime, a breath of sparkle.
			_swell(buf, 0.0, j.call(0.45), 0.5, j.call(160.0), j.call(210.0), 0.5, 0.35)
			_chirp(buf, 0.05, j.call(520.0, 0.05), j.call(780.0, 0.05), 0.35, 0.28)
			_chirp(buf, 0.12, j.call(780.0, 0.05), j.call(1170.0, 0.05), 0.3, 0.2)
			_grains(buf, rng, 0.1, j.call(0.35), 10, 6500.0, 0.1)
		"spell_guard":
			# Guard Up: a low shield swell and two stacked bright rings, like armour settling on.
			_swell(buf, 0.0, j.call(0.3), 0.4, j.call(120.0), j.call(190.0), 0.5, 0.4)
			_ring(buf, 0.05, j.call(660.0, 0.05), 0.35, 0.3)
			_ring(buf, 0.09, j.call(990.0, 0.05), 0.3, 0.22)
			_transient(buf, rng, 0.04, 2200.0, 0.3)
		"spell_quick":
			# Quickstep: a fast rising whoosh and a light double tick.
			_sweep_air(buf, rng, 0.0, j.call(0.3), j.call(500.0), j.call(3200.0), 0.45)
			_chirp(buf, 0.02, j.call(600.0, 0.05), j.call(1400.0, 0.05), 0.12, 0.3)
			_chirp(buf, 0.1, j.call(900.0, 0.05), j.call(1900.0, 0.05), 0.1, 0.22)
		"spell_snare":
			# Root Snare: a dull thump, then wooden creaks and a rustle as roots lace up.
			_thump(buf, j.call(110.0), 55.0, j.call(0.1), 0.7)
			_noise_band(buf, rng, 0.03, j.call(0.4), 200.0, 1500.0, 0.3)
			for k in 4:
				_chirp(buf, rng.randf_range(0.05, 0.4), rng.randf_range(180.0, 320.0), rng.randf_range(90.0, 160.0), rng.randf_range(0.06, 0.12), 0.3)
		"spell_purge":
			# Purge: a clean falling chime with a breath of sparkle, a stain wiped away.
			_chirp(buf, 0.0, j.call(1500.0, 0.05), j.call(900.0, 0.05), 0.4, 0.3)
			_ring(buf, 0.04, j.call(1180.0, 0.05), 0.4, 0.25)
			_grains(buf, rng, 0.05, j.call(0.4), 14, 7000.0, 0.12)
		"spell_frost":
			# Frost Breath: an icy hiss with crackling glass motes riding it.
			_sweep_air(buf, rng, 0.0, j.call(0.5), j.call(3200.0), j.call(1400.0), 0.5)
			_grains(buf, rng, 0.05, j.call(0.45), 16, 6000.0, 0.14)
			_ring(buf, 0.02, j.call(2100.0, 0.05), 0.2, 0.15)
		"field_place":
			# A field set down: a dull thud into the ground and a low whisper as it spreads.
			_thump(buf, j.call(120.0), 60.0, j.call(0.06), 0.7)
			_transient(buf, rng, 0.004, 900.0, 0.35)
			_sweep_air(buf, rng, 0.02, j.call(0.3), j.call(300.0), j.call(1200.0), 0.25)
		"field_arm":
			# The circle filled: a low swell lands in a dark, wobbling hum.
			_swell(buf, 0.0, j.call(0.18), 0.8, j.call(70.0), j.call(110.0), 0.6, 0.55)
			_transient(buf, rng, 0.003, 1800.0, 0.3)
			_ring(buf, 0.12, j.call(220.0), 0.35, 0.35)
			_ring(buf, 0.12, j.call(233.0), 0.35, 0.3)
			_noise_band(buf, rng, 0.1, j.call(0.4), 100.0, 700.0, 0.2)
		"void_pass":
			# Going through a dungeon door: pulled into the void and out the other side. An airy
			# inhale rising as the void draws you in, a low swell building under it, glassy aether
			# sparkles on top, then a soft deep whump as you arrive and a breath of air after it.
			var land: float = j.call(0.98, 0.05)
			_swell(buf, 0.0, land + 0.1, j.call(0.84, 0.04), j.call(48.0), j.call(96.0), 0.75, 0.55)
			_swell(buf, 0.0, land + 0.1, j.call(0.86, 0.04), j.call(72.0), j.call(145.0), 0.75, 0.25)
			_sweep_air(buf, rng, 0.0, land, j.call(300.0), j.call(2600.0), 0.5)
			for k in 7:
				var at: float = rng.randf_range(0.15, land - 0.08)
				var f: float = rng.randf_range(1800.0, 3400.0)
				_chirp(buf, at, f, f * rng.randf_range(1.2, 1.5), rng.randf_range(0.05, 0.11), 0.07 * (0.4 + at / land))
			_swell(buf, land, j.call(0.55), 0.04, j.call(90.0), j.call(38.0), 0.06, 1.0)
			_noise_band(buf, rng, land, j.call(0.18), 0.0, 380.0, 0.35)
			_sweep_air(buf, rng, land + 0.02, 0.5, j.call(1400.0), j.call(500.0), 0.18)
		"hush_heart":
			# Your own heart, heard from inside: two soft low beats, the second duller, and no edge at all.
			_thump(buf, j.call(62.0, 0.04), j.call(40.0, 0.04), j.call(0.09), 1.0)
			_thump_at(buf, j.call(0.2, 0.05), j.call(54.0, 0.04), 36.0, j.call(0.11), 0.7)
			_noise_band(buf, rng, 0.0, 0.05, 0.0, 160.0, 0.15)
		"lamp_catch":
			# A wick taking: a dry tick, a soft gulp of air as it flares, then a small warm ring from the glass.
			_transient(buf, rng, j.call(0.003), 3200.0, 0.35)
			_sweep_air(buf, rng, 0.03, j.call(0.3), j.call(300.0), j.call(1100.0), 0.45)
			_swell(buf, 0.04, j.call(0.42), 0.25, j.call(120.0), j.call(150.0), 0.7, 0.3)
			_ring(buf, 0.12, j.call(784.0, 0.02), 0.28, 0.16)
			_ring(buf, 0.14, j.call(1176.0, 0.02), 0.2, 0.09)
		"glim_chirr":
			# The Glimmerwick's call: a low, friendly purr of clicks through a hollow shell, rising a little at the end.
			var clicks := 13
			for k in clicks:
				var at: float = 0.05 + k * j.call(0.047, 0.05)
				var lift: float = 1.0 + 0.35 * float(k) / clicks
				_thump_at(buf, at, j.call(210.0) * lift, 150.0 * lift, 0.022, 0.5 * sin(PI * (k + 1.0) / (clicks + 1.0)))
				_transient_at(buf, rng, at, 0.003, 1700.0, 0.16)
			_ring(buf, 0.62, j.call(420.0, 0.04), 0.12, 0.18)
		"glim_flare":
			# Shutters thrown wide: two shell-plates knock open, the lamp breathes up, a warm chord hangs in the glass.
			_thump(buf, j.call(170.0), j.call(90.0), 0.05, 0.6)
			_thump_at(buf, j.call(0.09), j.call(150.0), 80.0, 0.06, 0.6)
			_grains(buf, rng, 0.0, 0.2, 9, 1500.0, 0.14)
			_sweep_air(buf, rng, 0.08, j.call(0.6), j.call(260.0), j.call(1300.0), 0.35)
			for f in [294.0, 440.0, 587.0]:
				_ring(buf, 0.18, j.call(f, 0.01), 0.45, 0.14)
			_swell(buf, 0.1, 1.0, 0.3, j.call(98.0, 0.02), j.call(98.0, 0.02), 1.0, 0.3)
		"deep_throw":
			# Something small let go of: a cloth snap and a soft rising whup of air.
			_noise_band(buf, rng, 0.0, j.call(0.03), 500.0, 2600.0, 0.3)
			_sweep_air(buf, rng, 0.01, j.call(0.26), j.call(420.0), j.call(1500.0), 0.5)
		"seed_wake":
			# A glowseed lands and wakes: a damp pat, then three soft glassy notes opening upward over a breath.
			_thump(buf, j.call(170.0), j.call(80.0), 0.05, 0.55)
			_noise_band(buf, rng, 0.0, j.call(0.06), 200.0, 1100.0, 0.25)
			_sweep_air(buf, rng, 0.06, j.call(0.5), j.call(350.0), j.call(1400.0), 0.22)
			for k in 3:
				_ring(buf, 0.08 + 0.09 * k, j.call([523.0, 659.0, 988.0][k], 0.015), 0.34, 0.16 - 0.03 * k)
			_swell(buf, 0.08, 0.9, 0.3, j.call(131.0, 0.02), j.call(131.0, 0.02), 0.8, 0.22)
		"cap_fuse":
			# A blast cap down and burning: an iron clunk, then a spitting hiss that tightens until it goes.
			_thump(buf, j.call(210.0), j.call(110.0), 0.04, 0.6)
			_modal(buf, j.call(640.0, 0.05), [1.0, 2.4, 3.9], [0.07, 0.04, 0.03], [0.3, 0.15, 0.08])
			_sweep_air(buf, rng, 0.05, 1.05, j.call(1500.0), j.call(3600.0), 0.26)
			_grains(buf, rng, 0.08, 0.95, 46, j.call(3000.0), 0.22)
		"cap_blast":
			# In a cave: a hard crack, a deep push of air, rock letting go, and the roll coming back off the walls.
			_transient(buf, rng, j.call(0.006), 1400.0, 0.9)
			_thump(buf, j.call(120.0), j.call(34.0), j.call(0.32), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.22), 60.0, 900.0, 0.7)
			_grains(buf, rng, 0.08, j.call(0.6), 34, j.call(1500.0), 0.26)
			_thump_at(buf, j.call(0.26), j.call(70.0), 32.0, 0.3, 0.35)
			_noise_band(buf, rng, 0.3, j.call(0.9), 0.0, 260.0, 0.3)
		"marrow_hum":
			# Marrow noticing you: two low, closed-mouth notes and the creak of his lamp's ring.
			_swell(buf, 0.0, j.call(0.3), 0.35, j.call(131.0, 0.03), j.call(124.0, 0.03), 0.5, 0.5)
			_swell(buf, 0.0, 0.3, 0.35, j.call(262.0, 0.03), j.call(248.0, 0.03), 0.5, 0.16)
			_swell(buf, 0.3, j.call(0.42), 0.3, j.call(110.0, 0.03), j.call(147.0, 0.03), 0.6, 0.5)
			_swell(buf, 0.3, 0.42, 0.3, j.call(220.0, 0.03), j.call(294.0, 0.03), 0.6, 0.14)
			_modal(buf, j.call(1250.0, 0.05), [1.0, 1.7], [0.06, 0.04], [0.06, 0.04])
		"lamp_work":
			# An upgrade fitted: a ratchet of brass, a lid pressed home, and the flame coming up warmer.
			for k in 4:
				_transient_at(buf, rng, 0.055 * k * j.call(1.0, 0.06), 0.004, 2300.0, 0.3)
				_modal(buf, j.call(900.0 + 60.0 * k, 0.04), [1.0, 2.3], [0.03, 0.02], [0.1, 0.05])
			_thump_at(buf, 0.27, j.call(240.0), 130.0, 0.05, 0.6)
			for f in [392.0, 587.0, 784.0]:
				_ring(buf, 0.3, j.call(f, 0.01), 0.4, 0.13)
			_sweep_air(buf, rng, 0.28, j.call(0.4), j.call(300.0), j.call(1200.0), 0.25)
		"seam_break":
			# Deepglass coming away: a crack of rock, a bright inharmonic ring, splinters pattering down.
			_transient(buf, rng, j.call(0.004), 2400.0, 0.7)
			_thump(buf, j.call(140.0), j.call(70.0), 0.06, 0.5)
			_modal(buf, j.call(1240.0, 0.08), [1.0, 1.52, 2.31, 3.4], [0.22, 0.17, 0.11, 0.07], [0.3, 0.22, 0.15, 0.08])
			for k in 7:
				_ring(buf, rng.randf_range(0.1, 0.55), rng.randf_range(1900.0, 4200.0), 0.05, rng.randf_range(0.04, 0.12))
			_grains(buf, rng, 0.08, j.call(0.5), 16, j.call(3000.0), 0.16)
		"step_water":
			_noise_band(buf, rng, 0.0, j.call(0.16), 400.0, 2600.0, 0.55)
			for k in 3:
				_chirp(buf, rng.randf_range(0.01, 0.09), rng.randf_range(500.0, 900.0), rng.randf_range(1100.0, 1700.0), 0.035, 0.18)
		"war_drum":
			# An order: two beats on the drum-gourd (a hard one, then a lighter answer), skin
			# slap over a deep hollow boom, and the gourd's seeds rattling after.
			var second: float = j.call(0.2, 0.1)
			_transient(buf, rng, j.call(0.004), 1500.0, 0.7)
			_thump_at(buf, 0.0, j.call(95.0), j.call(52.0), j.call(0.2), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.06), 200.0, 1400.0, 0.35)
			_thump_at(buf, second, j.call(110.0), j.call(60.0), j.call(0.16), 0.7)
			_noise_band(buf, rng, second, j.call(0.05), 200.0, 1400.0, 0.25)
			_grains(buf, rng, second + 0.05, j.call(0.3), 22, j.call(3500.0), 0.18)
		"war_horn":
			# The rally horn: a long, rough brass call that swells, bends up a little and holds,
			# with breath under it. Low and plain so it carries over a fight.
			var f: float = j.call(98.0, 0.05)
			var length: float = j.call(1.3, 0.04)
			for h in [[1.0, 0.7], [2.0, 0.45], [3.0, 0.3], [4.0, 0.16], [5.0, 0.08]]:
				_swell(buf, 0.0, length, j.call(0.3, 0.15), f * h[0] * 0.94, f * h[0] * 1.03, 0.4, h[1])
			_sweep_air(buf, rng, 0.0, length, j.call(500.0), j.call(1200.0), 0.12)
			_noise_band(buf, rng, length * 0.85, 0.2, 0.0, 400.0, 0.08)
		"banner_plant":
			# A banner pole driven into the ground: a woody knock into earth, grit, a cloth flap.
			_transient(buf, rng, j.call(0.004), 1600.0, 0.6)
			_thump(buf, j.call(150.0), j.call(60.0), j.call(0.1), 0.9)
			_modal(buf, j.call(420.0, 0.06), [1.0, 2.7, 4.1], [0.05, 0.03, 0.02], [0.3, 0.15, 0.08])
			_grains(buf, rng, 0.01, j.call(0.18), 16, 1400.0, 0.3)
			_sweep_air(buf, rng, 0.12, j.call(0.3), j.call(700.0), j.call(1800.0), 0.12)
		"banner_break":
			# The banner snapping: a sharp splintering crack, the pole's dry ring, splinters
			# falling and a dull thud as it goes over.
			_transient(buf, rng, j.call(0.006), 2600.0, 1.0)
			_modal(buf, j.call(310.0, 0.07), [1.0, 2.4, 3.9, 5.6], [0.08, 0.05, 0.03, 0.02], [0.4, 0.25, 0.15, 0.1])
			_noise_band(buf, rng, 0.0, j.call(0.08), 900.0, 4200.0, 0.5)
			_grains(buf, rng, 0.02, j.call(0.35), 30, j.call(2500.0), 0.35)
			_thump_at(buf, j.call(0.38, 0.1), j.call(110.0), 45.0, j.call(0.12), 0.55)
		"flask_smash":
			# A thrown flask or sigil bursting: a glassy crack, shards tinkling, a puff of dust.
			_transient(buf, rng, j.call(0.003), 4500.0, 0.9)
			_thump(buf, j.call(260.0), 120.0, j.call(0.04), 0.35)
			for k in 7:
				_ring(buf, rng.randf_range(0.0, 0.12), rng.randf_range(2400.0, 5200.0), rng.randf_range(0.02, 0.06), 0.2)
			_noise_band(buf, rng, 0.0, j.call(0.1), 2500.0, 7000.0, 0.4)
			_noise_band(buf, rng, 0.03, j.call(0.2), 0.0, 900.0, 0.25)
		"burrow_rumble":
			# Something digging toward you: a low rumble that grows, gravel ticking above it.
			_swell(buf, 0.0, j.call(0.95, 0.05), 0.55, j.call(42.0), j.call(58.0), 1.0, 0.9)
			_swell(buf, 0.0, j.call(0.95, 0.05), 0.5, j.call(84.0), j.call(110.0), 1.0, 0.35)
			_noise_band(buf, rng, 0.0, j.call(0.6), 0.0, 260.0, 0.3)
			_grains(buf, rng, 0.1, j.call(0.7), 26, j.call(1100.0), 0.25)
		"burrow_burst":
			# It breaks the surface: a heavy thud from below, earth and stones flung up, a spray of
			# grit settling.
			_transient(buf, rng, j.call(0.006), 900.0, 0.7)
			_thump(buf, j.call(120.0), j.call(40.0), j.call(0.16), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.14), 0.0, 700.0, 0.6)
			_grains(buf, rng, 0.03, j.call(0.45), 34, j.call(2200.0), 0.4)
		"vault_rock_warn":
			# Grit trickling from a cracking ceiling: dry pebbles ticking down, a faint stone creak.
			_grains(buf, rng, 0.0, j.call(0.8), 30, j.call(2600.0), 0.35)
			_noise_band(buf, rng, 0.0, j.call(0.5), 1500.0, 5000.0, 0.12)
			_ring(buf, j.call(0.05, 0.5), j.call(210.0, 0.15), 0.12, 0.12)
		"vault_rock_fall":
			# A boulder hitting stone: a crack on contact, a heavy low thud, chips skittering away.
			_transient(buf, rng, j.call(0.005), 1200.0, 0.8)
			_thump(buf, j.call(95.0), j.call(38.0), j.call(0.22), 1.0)
			_modal(buf, j.call(340.0, 0.12), [1.0, 1.7, 2.9], [0.05, 0.04, 0.02], [0.25, 0.15, 0.08])
			_noise_band(buf, rng, 0.0, j.call(0.25), 0.0, 900.0, 0.5)
			_grains(buf, rng, 0.05, j.call(0.6), 22, j.call(2400.0), 0.3)
		"vault_rumble":
			# The roof settling: a long low rumble that swells and fades, stone grinding, grit falling.
			_swell(buf, 0.0, j.call(1.45, 0.05), 0.5, j.call(36.0), j.call(48.0), 1.0, 0.9)
			_swell(buf, 0.1, j.call(1.3, 0.05), 0.55, j.call(72.0), j.call(95.0), 1.0, 0.35)
			_noise_band(buf, rng, 0.0, j.call(1.0), 0.0, 220.0, 0.3)
			_noise_band(buf, rng, j.call(0.3), j.call(0.4), 500.0, 1600.0, 0.12)
			_grains(buf, rng, 0.2, j.call(1.1), 24, j.call(1400.0), 0.22)
		"vault_seal":
			# The vault caving in: a huge collapse, rocks piling for a second, then a settling hiss.
			_transient(buf, rng, j.call(0.008), 700.0, 0.8)
			_thump(buf, j.call(70.0), j.call(28.0), j.call(0.45), 1.0)
			for k in 6:
				_thump_at(buf, k * j.call(0.14, 0.3) + 0.08, j.call(110.0, 0.2), 40.0, j.call(0.1), 0.5 - 0.06 * k)
			_noise_band(buf, rng, 0.0, j.call(0.9), 0.0, 600.0, 0.55)
			_grains(buf, rng, 0.1, j.call(1.6), 40, j.call(1800.0), 0.35)
		"rift_hum":
			# A tear in the wall: a low pulsing tone with a thin shimmer over it and a faint crackle.
			_swell(buf, 0.0, j.call(1.5, 0.05), 0.4, j.call(110.0), j.call(118.0), 1.0, 0.6)
			_swell(buf, 0.05, j.call(1.4, 0.05), 0.3, j.call(660.0), j.call(700.0), 1.0, 0.25)
			_grains(buf, rng, 0.0, j.call(1.4), 20, j.call(3200.0), 0.12)
		"rift_tick":
			# One second of the red countdown: a short bright ping.
			_ring(buf, 0.0, j.call(1250.0, 0.06), 0.1, 0.5)
			_transient(buf, rng, j.call(0.003), 4000.0, 0.3)
		"rift_close":
			# The rift slamming shut: a sucking sweep, a deep thud, a crackle fading.
			_sweep_noise(buf, rng, j.call(1800.0), j.call(120.0), 0.5)
			_thump_at(buf, j.call(0.5, 0.05), j.call(80.0), 30.0, j.call(0.3), 1.0)
			_grains(buf, rng, 0.45, j.call(1.2), 26, j.call(2800.0), 0.3)
		"sand_pour":
			# A long hiss of falling sand with a low settling hum under it.
			_noise_band(buf, rng, 0.0, j.call(1.5, 0.05), 2500.0, 7000.0, 0.35)
			_noise_band(buf, rng, 0.1, j.call(1.3, 0.05), 800.0, 2400.0, 0.25)
			_swell(buf, 0.0, j.call(1.4, 0.05), 0.5, j.call(45.0), j.call(60.0), 1.0, 0.4)
			_grains(buf, rng, 0.0, j.call(1.4), 30, j.call(3000.0), 0.18)
		"sand_heartbeat":
			# Muffled, as if heard through sand: two low thumps.
			_thump(buf, j.call(62.0), j.call(34.0), j.call(0.12), 0.9)
			_thump_at(buf, j.call(0.2, 0.1), j.call(56.0), 32.0, j.call(0.12), 0.65)
			_noise_band(buf, rng, 0.0, j.call(0.3), 0.0, 180.0, 0.2)
		"sand_drag":
			# Pulled under: a heavy slide, a gulp of grit, a muffled thud.
			_noise_band(buf, rng, 0.0, j.call(0.9), 200.0, 1500.0, 0.5)
			_swell(buf, 0.0, j.call(0.9, 0.05), 0.4, j.call(120.0), j.call(40.0), 1.0, 0.7)
			_grains(buf, rng, 0.0, j.call(0.9), 26, j.call(1800.0), 0.3)
			_thump_at(buf, 0.7, j.call(70.0), 30.0, j.call(0.15), 0.8)
		"slab_crack":
			# Stone splitting: a sharp crack, then grit.
			_transient(buf, rng, j.call(0.004), 2200.0, 0.8)
			_modal(buf, j.call(420.0, 0.12), [1.0, 1.9, 3.1], [0.05, 0.04, 0.02], [0.2, 0.12, 0.08])
			_grains(buf, rng, 0.03, j.call(0.4), 14, j.call(2600.0), 0.25)
		"sand_ripple":
			# Something stirs under the sand: a slow hiss with a grinding rise.
			_noise_band(buf, rng, 0.0, j.call(0.9), 400.0, 2200.0, 0.3)
			_swell(buf, 0.0, j.call(0.9, 0.05), 0.7, j.call(55.0), j.call(90.0), 1.0, 0.5)
			_grains(buf, rng, 0.1, j.call(0.7), 16, j.call(1600.0), 0.2)
		"rise_crack":
			# Something climbing out of the floor: slow cracking, stone grinding, a wet heave.
			for k in 5:
				var at: float = 0.12 + k * j.call(0.16, 0.25)
				_noise_band(buf, rng, at, j.call(0.05), 600.0, 2600.0, 0.3 + 0.08 * k)
				_ring(buf, at, j.call(180.0 + 40.0 * k, 0.1), 0.04, 0.2)
			_sweep_noise(buf, rng, j.call(120.0), j.call(500.0), 0.25)
			_thump_at(buf, j.call(0.8, 0.06), j.call(90.0), 45.0, j.call(0.12), 0.6)
		"hatch_crack":
			# A pod splitting: a wet shell crack, a gush, little scrabbling feet.
			_transient(buf, rng, j.call(0.004), 3000.0, 0.8)
			_modal(buf, j.call(620.0, 0.08), [1.0, 2.1, 3.3], [0.03, 0.02, 0.015], [0.35, 0.2, 0.1])
			_noise_band(buf, rng, 0.01, j.call(0.18), 300.0, 1800.0, 0.5)
			for k in 4:
				_chirp(buf, rng.randf_range(0.02, 0.2), rng.randf_range(300.0, 500.0), rng.randf_range(700.0, 1100.0), 0.04, 0.15)
			_grains(buf, rng, 0.15, j.call(0.4), 18, j.call(3000.0), 0.2)
		"mimic_breath":
			# A prop that should be still, breathing: a slow, hollow inhale and a creak. Played
			# quietly: you hear it only when you listen.
			_sweep_air(buf, rng, 0.0, j.call(0.9, 0.06), j.call(250.0), j.call(700.0), 0.5)
			_swell(buf, 0.1, j.call(0.8), 0.5, j.call(70.0), j.call(64.0), 1.0, 0.25)
			_ring(buf, j.call(0.5, 0.1), j.call(240.0, 0.1), 0.12, 0.12)
			_chirp(buf, j.call(0.6, 0.05), j.call(320.0), j.call(260.0), 0.25, 0.25)
		"lev_roar":
			# A huge throat: a low, rough bellow that rises and bends down, a gargle of water in
			# it, a hiss of breath over the top and a growl that rattles out at the end.
			var f: float = j.call(62.0, 0.06)
			var length: float = j.call(1.6, 0.05)
			for h in [[1.0, 0.8], [1.5, 0.35], [2.0, 0.5], [3.0, 0.3], [4.1, 0.15], [5.3, 0.08]]:
				_swell(buf, 0.0, length, j.call(0.28, 0.15), f * h[0] * 0.9, f * h[0] * 0.78, 0.7, h[1])
			_sweep_air(buf, rng, 0.0, length, j.call(380.0), j.call(1400.0), 0.25)
			_noise_band(buf, rng, 0.05, j.call(0.9), 60.0, 420.0, 0.3)
			for k in 10:
				_chirp(buf, rng.randf_range(0.1, 0.9), rng.randf_range(120.0, 200.0), rng.randf_range(260.0, 400.0), 0.05, 0.12)
			for k in 6:
				_thump_at(buf, length * 0.75 + k * j.call(0.035), j.call(70.0), 50.0, 0.04, 0.25)
		"lev_breach":
			# Something huge bursting out of deep water: a hollow boom, a roaring sheet of spray,
			# then the rain of it falling back.
			_transient(buf, rng, j.call(0.008), 700.0, 0.6)
			_thump(buf, j.call(80.0), j.call(32.0), j.call(0.3), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.5), j.call(300.0), j.call(4200.0), 0.6)
			_sweep_air(buf, rng, 0.05, j.call(0.7), j.call(2400.0), j.call(700.0), 0.35)
			for k in 24:
				_chirp(buf, rng.randf_range(0.35, 1.0), rng.randf_range(600.0, 1200.0), rng.randf_range(1400.0, 2600.0), 0.025, 0.1)
		"lev_crash":
			# A head the size of a cart slamming onto stone: a deep body thud, a crack of stone,
			# a slap of water and grit skittering out.
			_transient(buf, rng, j.call(0.005), 1200.0, 0.9)
			_thump(buf, j.call(95.0), j.call(28.0), j.call(0.28), 1.0)
			_modal(buf, j.call(260.0, 0.1), [1.0, 2.3, 3.6], [0.08, 0.05, 0.03], [0.3, 0.18, 0.1])
			_noise_band(buf, rng, 0.01, j.call(0.25), 400.0, 3000.0, 0.45)
			_grains(buf, rng, 0.05, j.call(0.6), 40, j.call(2600.0), 0.35)
		"crystal_shatter":
			# Aether crystal breaking: a glassy crack, bright ringing shards that tumble and chime
			# away, and a fizz of released charge.
			_transient(buf, rng, j.call(0.004), 4200.0, 1.0)
			_modal(buf, j.call(1350.0, 0.08), [1.0, 1.52, 2.41, 3.33, 4.7], [0.5, 0.35, 0.25, 0.18, 0.12],
				[0.35, 0.25, 0.18, 0.12, 0.08])
			for k in 9:
				_ring(buf, rng.randf_range(0.04, 0.6), rng.randf_range(1800.0, 4200.0), rng.randf_range(0.05, 0.15), 0.12)
			_noise_band(buf, rng, 0.0, j.call(0.6), 2500.0, 7000.0, 0.15)
		"water_jet":
			# A jet of brine forced out of a spout: a hard spit, a hissing gush that narrows, a
			# low surge under it, and a few drips as it dies.
			_transient(buf, rng, j.call(0.006), 1800.0, 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.45, 0.1), j.call(700.0), j.call(5200.0), 0.55)
			_sweep_air(buf, rng, 0.02, j.call(0.55, 0.08), j.call(1800.0), j.call(600.0), 0.35)
			_swell(buf, 0.0, j.call(0.5), 0.15, j.call(90.0), j.call(60.0), 1.0, 0.3)
			for k in 3:
				_chirp(buf, rng.randf_range(0.5, 0.8), rng.randf_range(500.0, 800.0), rng.randf_range(1200.0, 1700.0), 0.03, 0.12)
		"rust_burst":
			# A dead beetle's shell blowing apart: a hard crack, a deep boom, rusty plates ringing
			# as they fly, grit raining down after.
			_transient(buf, rng, j.call(0.006), 1800.0, 1.0)
			_thump(buf, j.call(110.0), j.call(36.0), j.call(0.22), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.25), 0.0, 600.0, 0.6)
			_modal(buf, j.call(520.0, 0.12), [1.0, 1.53, 2.37, 3.41], [0.09, 0.06, 0.04, 0.025], [0.3, 0.22, 0.15, 0.1])
			for k in 5:
				_ring(buf, rng.randf_range(0.02, 0.2), rng.randf_range(900.0, 2600.0), rng.randf_range(0.03, 0.08), 0.15)
			_grains(buf, rng, 0.12, j.call(0.6), 30, j.call(1800.0), 0.35)
		"spore_pop":
			# A swollen bulb bursting: a wet pop, a soft gassy whoomp, the spores hissing outward.
			_transient(buf, rng, j.call(0.003), 1400.0, 0.5)
			_chirp(buf, 0.0, j.call(140.0), j.call(520.0), j.call(0.06), 0.45)
			_thump(buf, j.call(90.0), j.call(50.0), j.call(0.14), 0.6)
			_sweep_air(buf, rng, 0.03, j.call(0.7), j.call(3200.0), j.call(900.0), 0.4)
			_noise_band(buf, rng, 0.05, j.call(0.45), 300.0, 1600.0, 0.22)
			_grains(buf, rng, 0.08, j.call(0.5), 10, 700.0, 0.18)
		"spore_drop":
			# A spore bomb shaken off a wing: a soft papery flap, a puff, a falling wobble.
			_noise_band(buf, rng, 0.0, j.call(0.05), 600.0, 2600.0, 0.35)
			_chirp(buf, 0.01, j.call(260.0), j.call(120.0), j.call(0.08), 0.4)
			_sweep_air(buf, rng, 0.04, j.call(0.4), j.call(1400.0), j.call(500.0), 0.3)
			_swell(buf, 0.06, j.call(0.35), 0.3, j.call(420.0), j.call(260.0), 1.0, 0.12)
		"stump_creak":
			# Old wood straining as something shifts inside it: a slow creak (a scraped resonance),
			# a hollow knock, a wet squelch of rot.
			var f: float = j.call(180.0, 0.12)
			for k in 14:
				var at: float = 0.05 + 0.5 * float(k) / 14.0
				_ring(buf, at, f * (1.0 + 0.25 * float(k) / 14.0), 0.03, 0.16)
			_thump_at(buf, j.call(0.55, 0.1), j.call(150.0), 80.0, 0.12, 0.35)
			_noise_band(buf, rng, 0.6, j.call(0.15), 200.0, 900.0, 0.15)
		"poison_spit":
			# A thick gob forced out: a wet hawk, a sputtering stream, a sizzle as it lands.
			_transient(buf, rng, j.call(0.005), 1200.0, 0.5)
			_chirp(buf, 0.0, j.call(320.0), j.call(140.0), j.call(0.1), 0.5)
			_noise_band(buf, rng, 0.02, j.call(0.35, 0.1), j.call(400.0), j.call(2400.0), 0.45)
			for k in 6:
				_chirp(buf, rng.randf_range(0.05, 0.4), rng.randf_range(200.0, 400.0), rng.randf_range(600.0, 900.0), 0.03, 0.15)
			_noise_band(buf, rng, 0.35, j.call(0.35), 2500.0, 7000.0, 0.18)
		"root_burst":
			# Roots tearing up out of the ground: a cracking snap of wood, earth heaving, clods
			# and splinters falling back.
			_transient(buf, rng, j.call(0.006), 1600.0, 0.9)
			_modal(buf, j.call(240.0, 0.12), [1.0, 1.9, 3.1], [0.06, 0.04, 0.025], [0.35, 0.2, 0.12])
			_thump(buf, j.call(95.0), j.call(40.0), j.call(0.2), 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.3), 0.0, 500.0, 0.45)
			_grains(buf, rng, 0.1, j.call(0.55), 24, j.call(1500.0), 0.3)
		"stalk_creep":
			# Roots worming under the soil toward you: a low rumble that grows, woody creaks and
			# root fibres snapping one by one above it, soil hissing as the ridge pushes through.
			_swell(buf, 0.0, j.call(0.9, 0.05), 0.5, j.call(50.0), j.call(66.0), 1.0, 0.7)
			_noise_band(buf, rng, 0.0, j.call(0.7), 0.0, 320.0, 0.25)
			for k in 6:
				var at: float = 0.08 + 0.16 * k + rng.randf_range(-0.03, 0.03)
				_chirp(buf, at, rng.randf_range(300.0, 420.0), rng.randf_range(160.0, 230.0), rng.randf_range(0.06, 0.1), 0.18)
				_ring(buf, at, rng.randf_range(700.0, 1100.0), 0.02, 0.08)
			_grains(buf, rng, 0.05, j.call(1.0), 30, j.call(1800.0), 0.16)
			_noise_band(buf, rng, 0.2, j.call(0.6), 1500.0, 4200.0, 0.08)
		"stalk_burst":
			# It tears up out of the ground: a deep thud from below, wood splintering in a fast
			# run of cracks, clods and grit falling back.
			_transient(buf, rng, j.call(0.005), 1400.0, 0.8)
			_thump(buf, j.call(105.0), j.call(38.0), j.call(0.2), 0.9)
			for k in 5:
				var at: float = 0.01 + 0.035 * k
				_transient_at(buf, rng, at, 0.004, 2200.0, 0.35)
				_ring(buf, at, rng.randf_range(520.0, 900.0), 0.03, 0.12)
			_modal(buf, j.call(210.0, 0.12), [1.0, 2.3, 3.7], [0.07, 0.04, 0.02], [0.3, 0.16, 0.08])
			_noise_band(buf, rng, 0.0, j.call(0.25), 0.0, 600.0, 0.4)
			_grains(buf, rng, 0.12, j.call(0.5), 22, j.call(1400.0), 0.26)
		"lion_roar":
			# A throaty roar: a low swelling growl with a rasp riding it, a short chest thump.
			var f: float = j.call(95.0, 0.1)
			_swell(buf, 0.0, 0.8, 0.5, f * 0.9, f * 1.25, 1.0, 0.6)
			_noise_band(buf, rng, 0.05, j.call(0.7), 200.0, 1400.0, 0.35)
			_ring(buf, 0.1, f * 2.0, 0.5, 0.15)
			_thump_at(buf, j.call(0.04), j.call(120.0), 55.0, 0.12, 0.4)
		"lion_pounce":
			# A heavy landing: a thud, dust and a bright flare of heat.
			_transient(buf, rng, j.call(0.004), 1100.0, 0.8)
			_thump(buf, j.call(70.0), 28.0, j.call(0.25), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.3), 100.0, 900.0, 0.5)
			_sweep_noise(buf, rng, 1200.0, 5200.0, 0.3)
		"glare_hum":
			# A warm rising shimmer: two close tones beating, climbing slowly.
			var f: float = j.call(420.0, 0.08)
			_chirp(buf, 0.0, f, f * 1.6, 0.7, 0.3)
			_chirp(buf, 0.0, f * 1.01, f * 1.62, 0.7, 0.3)
			_noise_band(buf, rng, 0.0, 0.7, 2500.0, 7000.0, 0.08)
		"glare_burn":
			# A hot sizzle with a quick bright tick.
			_transient(buf, rng, j.call(0.002), 4200.0, 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.4), 1800.0, 8000.0, 0.4)
			_chirp(buf, 0.02, j.call(1500.0), j.call(500.0), 0.3, 0.2)
		"moth_hum":
			# A soft violet drone with a slow wobble that deepens (the ring filling).
			var f: float = j.call(150.0, 0.08)
			for k in 5:
				_swell(buf, 0.18 * k, 0.3, 0.3, f * (1.0 - 0.04 * k), f * (0.96 - 0.04 * k), 0.8, 0.3)
			_noise_band(buf, rng, 0.0, 0.9, 300.0, 1500.0, 0.12)
		"moth_pulse":
			# The gravity pulse: a deep inward thump, then a bright outward ring.
			_thump(buf, j.call(60.0), 22.0, j.call(0.3), 1.0)
			_chirp(buf, 0.04, j.call(180.0), j.call(900.0), 0.5, 0.35)
			_sweep_noise(buf, rng, 300.0, 3500.0, 0.3)
		"stag_call":
			# A clear, hollow bell-like call: two ringing partials over a breath.
			var f: float = j.call(520.0, 0.06)
			_ring(buf, 0.0, f, 0.8, 0.35)
			_ring(buf, 0.0, f * 1.5, 0.7, 0.2)
			_ring(buf, 0.12, f * 2.01, 0.5, 0.15)
			_noise_band(buf, rng, 0.0, 0.3, 600.0, 2400.0, 0.12)
		"star_node_charge":
			# A thin rising whine, a star charging.
			_chirp(buf, 0.0, j.call(900.0), j.call(2800.0), 0.5, 0.3)
			_ring(buf, 0.3, j.call(3200.0), 0.2, 0.15)
		"constellation_zap":
			# A crisp electric crack along a line: a snap, a fast downward zing.
			_transient(buf, rng, j.call(0.002), 5200.0, 0.9)
			_chirp(buf, 0.0, j.call(4200.0), j.call(700.0), 0.25, 0.4)
			_noise_band(buf, rng, 0.0, j.call(0.2), 2000.0, 9000.0, 0.4)
		"star_node_break":
			# Glass-star shatter: bright shards and a chiming ring.
			_transient(buf, rng, j.call(0.002), 4800.0, 0.8)
			_grains(buf, rng, 0.0, j.call(0.4), 26, j.call(3600.0), 0.3)
			_ring(buf, 0.02, j.call(2400.0), 0.4, 0.25)
		"toad_croak":
			# A deep throat-sac croak: a low pulsed buzz that swells, a hollow gulp under it.
			var f: float = j.call(78.0, 0.1)
			for k in 7:
				var at: float = 0.04 + 0.075 * k
				_swell(buf, at, 0.07, 0.4, f * 1.05, f * 0.9, 1.0, 0.35 + 0.05 * k)
				_ring(buf, at, f * 2.1, 0.03, 0.12)
			_noise_band(buf, rng, 0.0, j.call(0.5), 80.0, 500.0, 0.2)
			_thump_at(buf, j.call(0.5), j.call(110.0), 55.0, 0.12, 0.4)
		"toad_flop":
			# A heavy wet belly-flop: a slap, a deep thump, mud and slime splashing outward.
			_transient(buf, rng, j.call(0.006), 1200.0, 0.9)
			_thump(buf, j.call(80.0), 30.0, j.call(0.22), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.18), 0.0, 700.0, 0.6)
			_noise_band(buf, rng, 0.02, j.call(0.35), 300.0, 2200.0, 0.4)
			_grains(buf, rng, 0.1, j.call(0.5), 22, j.call(1200.0), 0.22)
			_chirp(buf, 0.12, j.call(420.0), j.call(150.0), 0.1, 0.18)
		"toad_tongue":
			# A wet whip-crack: a fast rising lash, a sticky snap, a slurp as it reels in.
			_sweep_noise(buf, rng, 600.0, 4500.0, 0.4)
			_transient(buf, rng, j.call(0.09), 2600.0, 0.8)
			_chirp(buf, 0.1, j.call(900.0), j.call(220.0), j.call(0.12), 0.3)
			_noise_band(buf, rng, 0.16, j.call(0.3), 500.0, 3200.0, 0.3)
			_chirp(buf, 0.3, j.call(260.0), j.call(700.0), 0.14, 0.18)
		"leech_chitter":
			# A tiny wet chitter: three quick bright ticks and a squeak.
			for k in 3:
				_transient(buf, rng, 0.0, 3200.0, 0.45)
				_chirp(buf, 0.03 * k, j.call(1800.0) + 150.0 * k, j.call(2600.0), 0.03, 0.3)
			_chirp(buf, 0.1, j.call(900.0), j.call(1500.0), 0.12, 0.2)
		"leech_latch":
			# A wet suck-on: a squelch that sucks inward, a small thump, a slimy hold.
			_noise_band(buf, rng, 0.0, j.call(0.1), 400.0, 2200.0, 0.5)
			_chirp(buf, 0.0, j.call(700.0), j.call(180.0), 0.12, 0.4)
			_thump(buf, j.call(130.0), 70.0, j.call(0.08), 0.5)
			_swell(buf, 0.1, 0.25, 0.4, j.call(220.0), j.call(160.0), 1.0, 0.18)
		"leech_drain":
			# A slurp: a short rising gurgle with wet clicks.
			_chirp(buf, 0.0, j.call(240.0), j.call(520.0), 0.18, 0.35)
			_noise_band(buf, rng, 0.02, j.call(0.12), 500.0, 1800.0, 0.3)
			_grains(buf, rng, 0.0, 0.2, 6, 900.0, 0.2)
		"volt_croak":
			# The toad's croak with the charge in it: the same pulsed buzz, a higher whine rising over it,
			# and arcs crackling between the pulses.
			var vf: float = j.call(84.0, 0.1)
			for k in 7:
				var at: float = 0.04 + 0.08 * k
				_swell(buf, at, 0.07, 0.4, vf * 1.05, vf * 0.9, 1.0, 0.3 + 0.04 * k)
				_ring(buf, at, vf * 2.3, 0.03, 0.12)
				_transient(buf, rng, at + 0.05, 3800.0, 0.3)
			_chirp(buf, 0.1, j.call(500.0), j.call(1900.0), 0.8, 0.14)
			_noise_band(buf, rng, 0.0, j.call(0.6), 1800.0, 6000.0, 0.1)
		"volt_flop":
			# The belly-flop, then a wet electric fizz as the puddle spreads.
			_transient(buf, rng, j.call(0.006), 1200.0, 0.9)
			_thump(buf, j.call(80.0), 30.0, j.call(0.22), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.18), 0.0, 700.0, 0.55)
			_noise_band(buf, rng, 0.05, j.call(0.5), 2500.0, 7000.0, 0.22)
			_chirp(buf, 0.12, j.call(1500.0), j.call(300.0), 0.2, 0.2)
		"splice_drain":
			# A slurp with a static pop in it: the drain taking the mana.
			_chirp(buf, 0.0, j.call(320.0), j.call(700.0), 0.16, 0.3)
			_noise_band(buf, rng, 0.02, j.call(0.1), 1200.0, 4200.0, 0.3)
			_transient(buf, rng, 0.1, 3200.0, 0.35)
		"conduit_hum":
			# Current running under the floor: a low mains hum that swells, with crackles along it.
			_swell(buf, 0.0, j.call(0.9, 0.05), 0.5, j.call(100.0), j.call(122.0), 1.0, 0.6)
			_noise_band(buf, rng, 0.0, j.call(0.7), 0.0, 400.0, 0.15)
			for k in 7:
				var at: float = 0.06 + 0.13 * k + rng.randf_range(-0.03, 0.03)
				_transient(buf, rng, at, rng.randf_range(2600.0, 4200.0), 0.35)
				_chirp(buf, at, rng.randf_range(1500.0, 2400.0), rng.randf_range(500.0, 900.0), 0.04, 0.12)
		"conduit_burst":
			# It bursts out of a floor plate: a metal clang, a shower of sparks, a thud from below.
			_transient(buf, rng, j.call(0.005), 2200.0, 0.8)
			_thump(buf, j.call(105.0), j.call(40.0), j.call(0.2), 0.8)
			_modal(buf, j.call(420.0, 0.12), [1.0, 2.1, 3.4], [0.07, 0.04, 0.02], [0.3, 0.2, 0.1])
			_noise_band(buf, rng, 0.02, j.call(0.3), 2500.0, 7500.0, 0.3)
		"cable_snap":
			# A steel cable pulled taut: a sharp snap, a twang, a short zap.
			_transient(buf, rng, j.call(0.004), 3000.0, 0.9)
			_ring(buf, 0.0, j.call(900.0, 0.1), 0.06, 0.3)
			_chirp(buf, 0.03, j.call(1800.0), j.call(500.0), 0.12, 0.25)
			_noise_band(buf, rng, 0.05, j.call(0.12), 3000.0, 7000.0, 0.2)
		"leech_shake":
			# Shaken loose: a squeaky pop, a rubbery bounce, a tiny splat.
			_chirp(buf, 0.0, j.call(1500.0), j.call(500.0), j.call(0.1), 0.45)
			_transient(buf, rng, j.call(0.004), 2400.0, 0.7)
			_thump_at(buf, 0.12, j.call(200.0), 90.0, 0.06, 0.4)
			_noise_band(buf, rng, 0.14, j.call(0.1), 600.0, 2600.0, 0.3)
		"egg_pulse":
			# A slow wet throb from inside: two soft thumps, a faint fluttering hum.
			_thump_at(buf, 0.02, j.call(70.0), 45.0, 0.14, 0.8)
			_thump_at(buf, j.call(0.3), j.call(85.0), 50.0, 0.12, 0.65)
			_swell(buf, 0.05, 0.6, 0.5, j.call(140.0), j.call(190.0), 1.0, 0.14)
			_noise_band(buf, rng, 0.0, j.call(0.5), 100.0, 700.0, 0.12)
		"egg_smash":
			# A soft shell crushed: a crack, a wet burst, slime dripping.
			_transient(buf, rng, j.call(0.005), 2000.0, 0.8)
			_modal(buf, j.call(520.0, 0.12), [1.0, 1.7], [0.04, 0.025], [0.3, 0.15])
			_noise_band(buf, rng, 0.0, j.call(0.12), 300.0, 2400.0, 0.5)
			_thump(buf, j.call(90.0), 45.0, j.call(0.1), 0.5)
			_grains(buf, rng, 0.1, j.call(0.3), 10, 800.0, 0.2)
		"egg_hatch":
			# Eggs cracking and the brood tumbling out: cracks, squelching, high squeaks.
			for k in 5:
				_transient(buf, rng, rng.randf_range(0.0, 0.35), 2200.0, 0.4)
			_noise_band(buf, rng, 0.05, j.call(0.5), 300.0, 2000.0, 0.35)
			_thump(buf, j.call(80.0), 40.0, j.call(0.18), 0.6)
			for k in 4:
				var at: float = 0.25 + 0.1 * k
				_chirp(buf, at, rng.randf_range(1100.0, 1700.0), rng.randf_range(1800.0, 2600.0), 0.07, 0.22)
		"aurora_chime":
			# A curtain of light drawn across the sky: a shimmer rising over a glassy ring that beats slowly.
			var af: float = j.call(660.0, 0.06)
			_modal(buf, af, [1.0, 1.5, 2.01, 3.0], [0.9, 0.8, 0.6, 0.4], [0.35, 0.25, 0.18, 0.1])
			_swell(buf, 0.0, j.call(0.8, 0.05), 0.5, af * 0.5, af * 0.75, 0.5, 0.3)
			_sweep_air(buf, rng, 0.0, j.call(0.9, 0.05), j.call(2200.0), j.call(5200.0), 0.12)
			_chirp(buf, 0.05, af * 1.5, af * 3.0, 0.5, 0.1)
		"zenith_drum":
			# The war drum, but bright: a hard skin slap and a low boom, a ring of brass over it, a star-bell tail.
			_transient(buf, rng, j.call(0.004), 1800.0, 0.7)
			_thump_at(buf, 0.0, j.call(95.0), j.call(52.0), j.call(0.2), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.06), 200.0, 1400.0, 0.3)
			_modal(buf, j.call(880.0, 0.05), [1.0, 1.51, 2.4], [0.5, 0.4, 0.3], [0.15, 0.1, 0.07])
			_thump_at(buf, j.call(0.2, 0.1), j.call(110.0), j.call(60.0), 0.14, 0.55)
		"zenith_chime":
			# The banner takes its aspect: one struck bell and a quick shimmer of overtones.
			var zf: float = j.call(740.0, 0.05)
			_modal(buf, zf, [1.0, 2.0, 2.76, 5.4], [0.55, 0.4, 0.3, 0.15], [0.4, 0.25, 0.15, 0.08])
			_transient(buf, rng, j.call(0.003), 4200.0, 0.4)
			_chirp(buf, 0.0, zf * 1.2, zf * 2.4, 0.12, 0.12)
		"star_drain":
			# A glassy slurp: a short rising whistle over a bright static pop, thinner than the Splicerling's.
			_chirp(buf, 0.0, j.call(520.0), j.call(1100.0), 0.14, 0.25)
			_noise_band(buf, rng, 0.02, j.call(0.1), 2400.0, 6500.0, 0.22)
			_ring(buf, 0.08, j.call(1760.0), 0.06, 0.18)
		"star_flare":
			# A mote flaring: a crack, a bright burst that falls away, a soft ring after.
			_transient(buf, rng, j.call(0.004), 3600.0, 0.8)
			_thump(buf, j.call(210.0), 80.0, j.call(0.1), 0.6)
			_chirp(buf, 0.0, j.call(2400.0), j.call(500.0), 0.18, 0.3)
			_noise_band(buf, rng, 0.0, j.call(0.3), 1500.0, 7000.0, 0.25)
			_ring(buf, 0.04, j.call(1320.0), 0.25, 0.2)
		"comet_whoosh":
			# A toad springing skyward: a low croak, then a rising rush of air that thins into a whistle.
			_thump(buf, j.call(120.0), 60.0, j.call(0.12), 0.7)
			_sweep_air(buf, rng, 0.04, j.call(0.6), j.call(500.0), j.call(2600.0), 0.3)
			_chirp(buf, 0.1, j.call(300.0), j.call(1500.0), 0.4, 0.18)
		"comet_impact":
			# A comet landing: a crack, a deep boom, a hiss of embers and a ring of cooling stone.
			_transient(buf, rng, j.call(0.004), 2600.0, 0.9)
			_thump(buf, j.call(80.0), 36.0, j.call(0.3), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.5), 600.0, 4200.0, 0.3)
			_ring(buf, 0.06, j.call(420.0), 0.5, 0.2)
		"moon_hum":
			# Moonlight running under the floor: a cold, pure hum that wavers, with a thin glassy shimmer on top.
			var mf: float = j.call(196.0, 0.04)
			_modal(buf, mf, [1.0, 2.0, 3.01], [0.7, 0.5, 0.3], [0.9, 0.6, 0.4])
			_sweep_air(buf, rng, 0.0, j.call(0.9), j.call(3000.0), j.call(5200.0), 0.1)
		"moon_burst":
			# Coming up out of the light: a soft thud and a bright upward shimmer.
			_thump(buf, j.call(110.0), 50.0, j.call(0.14), 0.7)
			_chirp(buf, 0.02, j.call(600.0), j.call(2200.0), 0.3, 0.2)
			_noise_band(buf, rng, 0.0, j.call(0.2), 1800.0, 6000.0, 0.2)
		"prism_charge":
			# A lens charging: a hum that climbs steadily and brightens, ending on a held pure tone.
			_chirp(buf, 0.0, j.call(300.0), j.call(1800.0), 1.0, 0.3)
			_modal(buf, j.call(1800.0, 0.03), [1.0, 2.0], [0.4, 0.3], [0.2, 0.15])
		"prism_beam":
			# A bolt of focused light: a sharp zap, a sustained bright crackle and a bell on the bounce.
			_transient(buf, rng, j.call(0.003), 5000.0, 0.8)
			_chirp(buf, 0.0, j.call(2800.0), j.call(900.0), 0.3, 0.3)
			_noise_band(buf, rng, 0.0, j.call(0.3), 2500.0, 8000.0, 0.22)
			_ring(buf, 0.12, j.call(1976.0), 0.3, 0.18)
		"cloud_shadow":
			# A shape rising under the clouds: a low swell that climbs, soft air over it, a slow wobble.
			_swell(buf, 0.0, j.call(0.95, 0.05), 0.6, j.call(70.0), j.call(120.0), 0.7, 0.35)
			_sweep_air(buf, rng, 0.0, j.call(0.9, 0.05), j.call(300.0), j.call(1400.0), 0.18)
			_grains(buf, rng, 0.1, j.call(0.7), 10, j.call(500.0), 0.1)
		"cloud_breach":
			# The breach: an airy burst, a heavy thump, a spray of mist falling back.
			_thump(buf, j.call(95.0), 42.0, j.call(0.22), 0.9)
			_noise_band(buf, rng, 0.0, j.call(0.25), 400.0, 5200.0, 0.4)
			_sweep_air(buf, rng, 0.05, j.call(0.5), j.call(3200.0), j.call(900.0), 0.2)
			_grains(buf, rng, 0.1, j.call(0.4), 12, j.call(1800.0), 0.14)
		"shell_reflect":
			# A shot glancing off star-glass: a sharp tick, a bright ping and a short ring that bends upward.
			_transient(buf, rng, j.call(0.003), 4800.0, 0.7)
			_ring(buf, 0.0, j.call(1980.0, 0.05), 0.18, 0.4)
			_chirp(buf, 0.02, j.call(1400.0), j.call(3000.0), 0.1, 0.22)
		"shell_tear":
			# The shell wrenched off: a glassy crack, a screech of strained plates, a clatter and a low thud.
			_transient(buf, rng, j.call(0.004), 3000.0, 0.8)
			_chirp(buf, 0.0, j.call(1900.0), j.call(700.0), 0.25, 0.28)
			_noise_band(buf, rng, 0.02, j.call(0.3), 800.0, 6000.0, 0.3)
			_modal(buf, j.call(520.0, 0.05), [1.0, 2.3, 3.9], [0.5, 0.35, 0.2], [0.3, 0.2, 0.1])
			_thump_at(buf, 0.25, j.call(80.0), j.call(46.0), 0.16, 0.6)
		"shell_regrow":
			# The shell sealing: a soft rising chime and a click of plates closing.
			_chirp(buf, 0.0, j.call(600.0), j.call(1500.0), 0.3, 0.2)
			_ring(buf, 0.25, j.call(1320.0, 0.05), 0.2, 0.2)
			_transient(buf, rng, 0.3, 2200.0, 0.3)
		"bog_drum":
			# The order drum, waterlogged: a soft low boom through wet skin, a slap, a second
			# duller beat, and a squelch of mud under it.
			var second: float = j.call(0.24, 0.1)
			_transient(buf, rng, j.call(0.005), 900.0, 0.55)
			_thump_at(buf, 0.0, j.call(70.0), j.call(40.0), j.call(0.26), 1.0)
			_noise_band(buf, rng, 0.0, j.call(0.08), 150.0, 800.0, 0.3)
			_thump_at(buf, second, j.call(82.0), j.call(46.0), j.call(0.2), 0.65)
			_noise_band(buf, rng, second + 0.02, j.call(0.18), 120.0, 600.0, 0.22)
			_grains(buf, rng, second + 0.06, j.call(0.3), 14, j.call(900.0), 0.14)
		"spore_pod":
			# A spore pod bursting on the ground: a dull wet crack, a puff, a soft hiss of spores.
			_transient(buf, rng, j.call(0.004), 1100.0, 0.7)
			_thump(buf, j.call(150.0), 70.0, j.call(0.08), 0.5)
			_chirp(buf, 0.0, j.call(380.0), j.call(160.0), j.call(0.05), 0.35)
			_sweep_air(buf, rng, 0.02, j.call(0.38), j.call(2600.0), j.call(800.0), 0.35)
			_grains(buf, rng, 0.05, j.call(0.3), 12, j.call(1200.0), 0.15)
		"mud_surge":
			# The ground softening under a squad: a low gurgling swell, a sucking slurp, bubbles
			# rising, then a heavy slump as the mud closes.
			_swell(buf, 0.0, j.call(0.7), 0.5, j.call(70.0), j.call(110.0), 1.0, 0.25)
			_noise_band(buf, rng, 0.05, j.call(0.6), 100.0, 700.0, 0.35)
			for k in 8:
				_chirp(buf, rng.randf_range(0.1, 0.8), rng.randf_range(160.0, 300.0), rng.randf_range(420.0, 700.0), 0.04, 0.16)
			_thump_at(buf, j.call(0.8, 0.08), j.call(80.0), 40.0, 0.18, 0.7)
			_grains(buf, rng, 0.85, j.call(0.25), 12, 600.0, 0.13)
		"mud_surface":
			# A body heaving up out of mud: a wet burst, a slurp, clods and splatter landing.
			_transient(buf, rng, j.call(0.005), 1000.0, 0.7)
			_thump(buf, j.call(100.0), j.call(46.0), j.call(0.16), 0.8)
			_chirp(buf, 0.02, j.call(180.0), j.call(520.0), j.call(0.09), 0.3)
			_noise_band(buf, rng, 0.0, j.call(0.25), 80.0, 800.0, 0.4)
			_grains(buf, rng, 0.08, j.call(0.45), 20, j.call(1400.0), 0.22)
		"urn_smash":
			# A clay urn breaking: a bright crack, ringing shards, a slosh of water, grit settling.
			_transient(buf, rng, j.call(0.005), 2500.0, 0.9)
			_modal(buf, j.call(900.0, 0.1), [1.0, 1.7, 2.9, 4.1], [0.05, 0.035, 0.02, 0.012], [0.3, 0.22, 0.14, 0.08])
			_noise_band(buf, rng, 0.02, j.call(0.15), 250.0, 1400.0, 0.35)
			_grains(buf, rng, 0.05, j.call(0.35), 22, j.call(3500.0), 0.3)
		"pot_gurgle":
			# Something alive in an urn: slow wet bubbles rising and a hollow, pot-shaped hum.
			# Played quietly, like the mimic's breath: you hear it when you listen.
			_swell(buf, 0.05, j.call(0.7), 0.4, j.call(140.0), j.call(120.0), 1.0, 0.2)
			for k in 5:
				var at := rng.randf_range(0.05, 0.6)
				_chirp(buf, at, rng.randf_range(180.0, 260.0), rng.randf_range(420.0, 620.0), 0.05, 0.22)
			_ring(buf, j.call(0.3, 0.1), j.call(310.0, 0.1), 0.2, 0.08)
		"vent_rattle":
			# A vent about to spew: a fast metallic-stone rattle building, air hissing through.
			var length: float = j.call(0.8, 0.05)
			for k in 18:
				var at: float = length * pow(float(k) / 18.0, 0.8)
				_noise_band(buf, rng, at, 0.02, 1200.0, 4200.0, 0.2 + 0.25 * k / 18.0)
			_sweep_air(buf, rng, 0.0, length, j.call(600.0), j.call(2400.0), 0.25)
			_swell(buf, 0.0, length, 0.9, j.call(70.0), j.call(95.0), 1.0, 0.3)
		"ui_move":
			# The cursor ticking over a glass shard: a faint snap and a short high ring.
			var f: float = j.call(2100.0, 0.06)
			_transient(buf, rng, 0.002, 5000.0, 0.25)
			_ring(buf, 0.0, f, 0.035, 0.7)
			_ring(buf, 0.0, f * 1.5, 0.02, 0.25)
		"ui_confirm":
			# Two crystal notes a fifth apart, the second answering the first, over a soft knock.
			var root: float = j.call(784.0, 0.03)
			_transient(buf, rng, 0.003, 3000.0, 0.3)
			_thump(buf, j.call(220.0), 150.0, 0.05, 0.35)
			_ring(buf, 0.0, root, 0.16, 0.55)
			_ring(buf, j.call(0.055, 0.15), root * 1.5, 0.2, 0.6)
			_ring(buf, j.call(0.055, 0.15), root * 3.0, 0.08, 0.15)
		"ui_back":
			# The same glass, stepping down: back out of a page.
			var root: float = j.call(990.0, 0.03)
			_ring(buf, 0.0, root, 0.06, 0.5)
			_ring(buf, j.call(0.05, 0.15), root * 0.75, 0.1, 0.55)
			_noise_band(buf, rng, 0.0, 0.04, 1500.0, 5000.0, 0.12)
		"ui_start":
			# Press start: a low swell struck under an open chord, then shards of light falling
			# in a quick arpeggio and a long airy shimmer.
			var k: float = j.call(1.0, 0.03)
			_thump(buf, 110.0 * k, 55.0 * k, 0.5, 0.55)
			_transient(buf, rng, 0.004, 2500.0, 0.35)
			for f in [220.0, 330.0, 440.0, 554.4, 659.3]:
				_ring(buf, 0.0, f * k, j.call(0.7), 0.22)
			var notes := [1760.0, 1318.5, 1108.7, 880.0, 1318.5, 1760.0]
			for i in notes.size():
				_ring(buf, 0.09 + i * j.call(0.075, 0.12), notes[i] * k, j.call(0.28), 0.2)
			_noise_band(buf, rng, 0.02, j.call(0.5), 3000.0, 8000.0, 0.1)
		_:
			SfxHits.recipe(_recipe_of(name), buf, rng)
	_normalize(buf, 0.9 if not name.begins_with("step_") else 0.75)
	_fade_out(buf, 0.01)
	return buf


# --- Layers ----------------------------------------------------------------------------

## A few ms of high-passed noise with an instant attack: the snap of contact.
static func _transient(buf: PackedFloat32Array, rng: RandomNumberGenerator, length: float, hp: float, gain: float) -> void:
	var n := mini(int(length * RATE), buf.size())
	var lp := 0.0
	var a := _coef(hp)
	for i in n:
		var x := rng.randf_range(-1.0, 1.0)
		lp += a * (x - lp)
		var env := exp(-float(i) / maxf(n * 0.35, 1.0))
		buf[i] += (x - lp) * env * gain


## A sine that drops in pitch from f0 to f1 with an exponential decay: the weight of a blow.
## An electric buzz: a square-ish wave at `f` Hz roughened with noise, decaying over `decay`.
## A short bright click at `start` s (a crackle in a series).
static func _transient_at(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, length: float,
		hp: float, gain: float) -> void:
	var s := int(start * RATE)
	var n := maxi(int(length * RATE), 1)
	var prev := 0.0
	for i in range(s, mini(s + n, buf.size())):
		var x := rng.randf_range(-1.0, 1.0)
		var y := x - prev * (1.0 - _coef(hp))
		prev = x
		buf[i] += y * gain * (1.0 - float(i - s) / n)


static func _buzz(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, decay: float, f: float,
		gain: float) -> void:
	var off := int(start * RATE)
	var phase := 0.0
	for i in range(off, buf.size()):
		var t := float(i - off) / RATE
		var env := exp(-t / maxf(decay, 0.001))
		if env < 0.002:
			break
		phase += f * (1.0 + 0.3 * rng.randf_range(-1.0, 1.0)) / RATE
		var sq := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		buf[i] += (sq * 0.7 + rng.randf_range(-1.0, 1.0) * 0.3) * env * gain


static func _thump(buf: PackedFloat32Array, f0: float, f1: float, decay: float, gain: float) -> void:
	var phase := 0.0
	for i in buf.size():
		var t := float(i) / RATE
		var f := f1 + (f0 - f1) * exp(-t / maxf(decay * 0.5, 0.001))
		phase += TAU * f / RATE
		var env := exp(-t / maxf(decay, 0.001)) * minf(1.0, t * RATE / 24.0)   # 1 ms click-free attack
		buf[i] += sin(phase) * env * gain


## A thump that starts at `start` seconds (a second drum beat, a late thud).
static func _thump_at(buf: PackedFloat32Array, start: float, f0: float, f1: float, decay: float, gain: float) -> void:
	var s := int(start * RATE)
	var phase := 0.0
	for i in range(s, buf.size()):
		var t := float(i - s) / RATE
		var env := exp(-t / maxf(decay, 0.001)) * minf(1.0, t * RATE / 24.0)
		if env < 0.0005 and t > 0.01:
			break
		var f := f1 + (f0 - f1) * exp(-t / maxf(decay * 0.5, 0.001))
		phase += TAU * f / RATE
		buf[i] += sin(phase) * env * gain


## Noise band-passed between lo and hi (0 = no low cut), starting at `start` s, decaying.
static func _noise_band(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, decay: float,
		lo: float, hi: float, gain: float) -> void:
	var s := int(start * RATE)
	var lp_hi := 0.0
	var lp_lo := 0.0
	var a_hi := _coef(hi)
	var a_lo := _coef(lo) if lo > 0.0 else 0.0
	for i in range(s, buf.size()):
		var t := float(i - s) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		lp_hi += a_hi * (x - lp_hi)
		lp_lo += a_lo * (lp_hi - lp_lo)
		var env := exp(-t / maxf(decay, 0.001)) * minf(1.0, t * RATE / 30.0)
		buf[i] += (lp_hi - lp_lo) * env * gain * 1.6


## Modal synthesis: a struck object rings at a few inharmonic partials, each with its own decay.
static func _modal(buf: PackedFloat32Array, f0: float, ratios: Array, decays: Array, gains: Array) -> void:
	for k in ratios.size():
		var f: float = f0 * ratios[k]
		if f >= RATE * 0.45:
			continue
		var w := TAU * f / RATE
		for i in buf.size():
			var t := float(i) / RATE
			buf[i] += sin(w * i) * exp(-t / float(decays[k])) * float(gains[k]) * minf(1.0, t * RATE / 12.0)


## Noise through a resonant band that sweeps up then down, in a hump envelope: air being cut.
static func _sweep_noise(buf: PackedFloat32Array, rng: RandomNumberGenerator, f_lo: float, f_hi: float, gain: float) -> void:
	var n := buf.size()
	var lp1 := 0.0
	var lp2 := 0.0
	for i in n:
		var u := float(i) / n
		var f := lerpf(f_lo, f_hi, sin(u * PI))
		var a := _coef(f)
		var x := rng.randf_range(-1.0, 1.0)
		lp1 += a * (x - lp1)
		lp2 += a * 0.5 * (lp1 - lp2)
		var env := pow(sin(u * PI), 1.5) * (1.0 - 0.3 * u)
		buf[i] += (lp1 - lp2) * env * gain * 3.0


## A sine gliding from f0 to f1 under a swell: it rises to its peak at `peak` (share of
## `length`) and dies away by the end. Weight that builds instead of striking (`_thump`'s
## opposite); a tiny `peak` makes a soft, rounded blow.
static func _swell(buf: PackedFloat32Array, start: float, length: float, peak: float, f0: float, f1: float,
		curve: float, gain: float) -> void:
	var s := int(start * RATE)
	var n := maxi(int(length * RATE), 1)
	var phase := 0.0
	for i in range(s, mini(s + n, buf.size())):
		var u := float(i - s) / n
		phase += TAU * lerpf(f0, f1, pow(u, curve)) / RATE
		var env := pow(u / peak, 2.0) if u < peak else pow(1.0 - (u - peak) / (1.0 - peak), 1.6)
		buf[i] += sin(phase) * env * minf(1.0, float(i - s) / 48.0) * gain


## Air rushing through a band that glides from f_lo to f_hi over `length` s from `start`,
## swelling in and out (a long inhale, not a quick swing like `_sweep_noise`).
static func _sweep_air(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, length: float,
		f_lo: float, f_hi: float, gain: float) -> void:
	var s := int(start * RATE)
	var n := maxi(int(length * RATE), 1)
	var lp1 := 0.0
	var lp2 := 0.0
	for i in range(s, mini(s + n, buf.size())):
		var u := float(i - s) / n
		var a := _coef(lerpf(f_lo, f_hi, u * u))
		lp1 += a * (rng.randf_range(-1.0, 1.0) - lp1)
		lp2 += a * 0.4 * (lp1 - lp2)
		buf[i] += (lp1 - lp2) * pow(sin(u * PI), 1.2) * pow(u, 0.6) * gain * 3.0


## Sparse random clicks (grains) over a stretch: crunching sand or gravel.
static func _grains(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, length: float,
		count: int, lp: float, gain: float) -> void:
	var a := _coef(lp)
	for g in count:
		var at := int((start + rng.randf() * length) * RATE)
		var amp := rng.randf_range(0.3, 1.0) * gain * (1.0 - float(at) / buf.size())
		var y := 0.0
		for i in range(at, mini(at + 60, buf.size())):
			y += a * (rng.randf_range(-1.0, 1.0) - y)
			buf[i] += y * amp * exp(-float(i - at) / 12.0) * 2.0


## A short rising sine blip: a bubble.
static func _chirp(buf: PackedFloat32Array, start: float, f0: float, f1: float, length: float, gain: float) -> void:
	var s := int(start * RATE)
	var n := int(length * RATE)
	var phase := 0.0
	for i in range(s, mini(s + n, buf.size())):
		var u := float(i - s) / n
		phase += TAU * lerpf(f0, f1, u) / RATE
		buf[i] += sin(phase) * sin(u * PI) * gain


## The two notes every Prime effect shares (step 730): a fifth, the second a breath later. Quiet, under the type's own body.
static func _prime_chime(buf: PackedFloat32Array, j: Callable) -> void:
	var f: float = j.call(1046.0, 0.02)
	_ring(buf, 0.0, f, 0.16, 0.16)
	_ring(buf, 0.045, f * 1.5, 0.24, 0.2)


## A soft bell tone from `start`: a sine and a quiet octave with a click-free attack and a decay.
static func _ring(buf: PackedFloat32Array, start: float, f: float, decay: float, gain: float) -> void:
	var s := int(start * RATE)
	var w := TAU * f / RATE
	for i in range(s, buf.size()):
		var t := float(i - s) / RATE
		var env := exp(-t / maxf(decay, 0.001)) * minf(1.0, t * RATE / 40.0)
		if env < 0.0005 and t > 0.01:
			break
		buf[i] += (sin(w * (i - s)) + 0.18 * sin(2.0 * w * (i - s))) * env * gain


static func _coef(fc: float) -> float:
	return 1.0 - exp(-TAU * fc / RATE)


static func _normalize(buf: PackedFloat32Array, peak: float) -> void:
	var m := 0.0
	for x in buf:
		m = maxf(m, absf(x))
	if m < 0.0001:
		return
	var k := peak / m
	for i in buf.size():
		buf[i] *= k


static func _fade_out(buf: PackedFloat32Array, seconds: float) -> void:
	var n := mini(int(seconds * RATE), buf.size())
	for i in n:
		buf[buf.size() - 1 - i] *= float(i) / n
