class_name Tuning
## Every balance number from the design doc (docs/gdd) in one place.
## Change numbers here, not in the systems that use them.

# --- Stats & combat (GDD 03) -------------------------------------------------
const RES_FLOOR := -200.0
const RES_K := 400.0                 # elem_mult = RES_K / (RES_K + res)
const TECH_DIVISOR := 2000.0         # tech_mult = 1 + tech / TECH_DIVISOR
const DEF_K := 100.0                 # dmg × DEF_K / (DEF_K + def)
const VARIANCE_MIN := 0.95
const VARIANCE_MAX := 1.05
const CRIT_CHANCE_BASE := 0.05
const CRIT_MULT_BASE := 1.5
## Weapon stuns (GDD 04): Elites and Super Elites are stunned half as often; after a stun wears
## off, an enemy can't be stunned again for this long (no stun-locks).
const STUN_ELITE_MULT := 0.5
const STUN_GUARD := 3.0
const BLOCK_MIN := 0.05
const BLOCK_MAX := 0.50
const BLOCKED_DAMAGE_MULT := 0.2
## Guard and parry (GDD 03). Holding block raises a shield: guardable hits (blows and shots, not
## the telegraphed specials) are blocked for GUARD_DAMAGE_MULT. Raising it just before a hit lands
## parries any enemy hit: no damage, and the attacker is stunned if it's close, or takes a small
## counter (PARRY_COUNTER × STR, unblockable) if it's far off or a boss.
const GUARD_DAMAGE_MULT := 0.3   # your guard takes 70% off
## An enemy's guard (a claw block; `guard_mult` in its profile overrides it).
const ENEMY_GUARD_MULT := 0.2
const GUARD_MOVE_MULT := 0.4       # a slow guarded step while blocking (was planted: too stiff)
const GUARD_CUT := 0.12            # a swing's last 0.12 s can be cut short by raising the guard (a heavy one at any time once it has landed, step 709)
const WEAPON_DRAW_TIME := 0.3         # drawing a favourite weapon (C2): no swing for this long
const DODGE_CAP := 0.5             # step 241: passive dodge never passes this, whatever stacks (weapon + tree)
const PARRY_WINDOW := 0.28         # seconds after the press in which a hit is parried
const PARRY_COOLDOWN := 0.6        # after a window that caught nothing (mashing doesn't parry); a parry readies the next at once
const PARRY_STUN := 1.6
const PARRY_STUN_RANGE := 4.0
const PARRY_COUNTER := 0.6
## The parry chain (step 563): parries PARRY_CHAIN_SECS or less apart count up, a hit that gets through ends it, and the
## PARRY_CHAIN_BURST-th is a counterburst: regular enemies within PARRY_BURST_RADIUS stagger and are left Exposed (bosses and
## mini-bosses take the small counter and a shake of their break gauge), then the chain starts again. No burst damage to regulars.
const PARRY_CHAIN_SECS := 3.0
const PARRY_CHAIN_BURST := 3
const PARRY_BURST_RADIUS := 5.0
const PARRY_BURST_STAGGER := 1.0
const PARRY_CHAIN_PITCH := [1.0, 1.18, 1.4]   # the parry's clang, by its place in the chain
## The "parry now" cue (step 563): a red circle on a player closes a ring on their feet for AttackTelegraph.CUE_TIME.
const PARRY_CUE_PITCH := 1.8       # its tick ("guard_up", as the Sluiceguard's cue)
## Step 660 (owner: "slow heavy hitters only"): a regular brute whose plain blow winds up this long or longer shows a small sign before it.
const HEAVY_SIGN_WINDUP := 0.60
const PARRY_CUE_GAP := 0.15        # circles landing together tick once
## The Sluiceguard's armour: it takes this share of damage unless you parried it in the last
## SLUICEGUARD_OPEN seconds (GDD 08).
const SLUICEGUARD_GUARD_MULT := 0.5
const SLUICEGUARD_OPEN := 4.0
## Its room (step 679, SluiceSurge): an edge geyser's water marches in to you, this many bursts, this often (s).
const SLUICE_SURGE_FIRST := 5.0
const SLUICE_SURGE_REST := 10.0
const SLUICE_SURGE_HURT := 0.5       # x an ordinary geyser's
const SLUICE_SURGE_BURSTS := 3
## The Thornwarden (Blightroot Hollow's mini-boss, step 149): its bark takes THORNWARDEN_BARK_MULT of a
## blow or shot from its front arc; after an Uproot charge it is stuck THORNWARDEN_STUCK s, bark open,
## taking THORNWARDEN_OPEN_MULT (the opening its own move makes, GDD 18).
const THORNWARDEN_BARK_MULT := 0.5
const THORNWARDEN_STUCK := 2.5
const THORNWARDEN_OPEN_MULT := 1.5
## Playtest 3 E1: elites it calls with its opening roar, one per Enums.Mode (+1 each step up).
const THORNWARDEN_ELITES := [2, 3, 4, 5]
## Step 703 (owner's yes to the critic): up to region 3's boss the Elites a boss calls hit 2-5x harder than the boss. By boss and Enums.Mode:
## BOSS_ADD_DMG = its called Elites' damage (BossAdds), BOSS_OWN_DMG = its own (Enemy.setup; Specimen Zero's is in SZ_DMG_MULT). Others 1.
const BOSS_ADD_DMG := {
	"Thornwarden": [0.5, 0.5, 0.5, 0.5], "Patient Nine": [0.5, 0.5, 0.5, 0.5],
	"Custodian": [0.5, 0.5, 0.5, 0.5], "Specimen Zero": [0.65, 0.65, 0.65, 0.65],
}
## The Sluiceguard's 1.8 on Normal keeps him the danger of his room now his Elite is back in it (DrownedSpire.SLUICE_ELITE_COUNT, step 715).
const BOSS_OWN_DMG := {
	"Sluiceguard": [1.8, 1.0, 1.0, 1.0], "Thornwarden": [3.6, 3.2, 2.0, 2.0],   # steps 710 (Normal, Hard) and 715 (above them)
	"Patient Nine": [1.5, 1.5, 1.5, 1.5], "Custodian": [1.5, 1.5, 1.5, 1.5],
}
## Step 710 (owner: "the second dungeon as a whole ... much harder"): a boss's own HP by mode. The fuller rooms bring you to the Thornwarden a level up,
## and he fell sooner than before.
const BOSS_HP := {"Thornwarden": [1.7, 1.5, 1.0, 1.0]}
## Step 680 (playtest 6 row B6): his room (BriarBed). A briar warns TW_BRIAR_WARN s on every mode, then its front runs wall to wall; TW_BRIAR_REST s
## of quiet after it, before and after half health (x the mode's dead_mult). None starts while TW_BRIAR_RED red marks are on you.
const TW_BRIAR_FIRST := 3.0
const TW_BRIAR_WARN := 1.0
const TW_BRIAR_SPEED := 14.0
const TW_BRIAR_WIDTH := 2.0
const TW_BRIAR_REST := [2.6, 1.8]
const TW_BRIAR_SHARE := 0.08      # of max HP (x the mode, as every hazard)
const TW_BRIAR_RED := 2
## From half health a briar leaves root clumps for TW_HEDGE_LIFE s; a charge into one holds him TW_TANGLE s instead of THORNWARDEN_STUCK.
const TW_HEDGE_LIFE := 7.0
const TW_HEDGE_MOST := 12
const TW_TANGLE := 3.5
## A rot bulb that bursts within TW_ROT_REACH m of him brings him to his knees for TW_ROT_KNEEL s; the next one can't for TW_ROT_REST s after it.
const TW_ROT_REACH := 4.0
const TW_ROT_KNEEL := 5.0
const TW_ROT_REST := 14.0
## Patient Nine (the Crucible's first mini-boss, step 246, R3-15; PatientNine): the red circle at the exit tank
## before its burst (never shortened), the opening a missed burst leaves (stuck half out of the tank), the
## damage and break-gauge multipliers while stuck, the graft surge's gulp and its heal (share of max HP).
const PN_BURST_TELL := 0.8
const PN_STUCK := 2.5
const PN_OPEN_MULT := 1.5
const PN_OPEN_GAUGE := 2.0
const PN_GULP := 1.2
const PN_HEAL := 0.10
## Playtest 3 E3: HP x5 (a pushover at x1); the pipe burst (red circles at the three tank mouths nearest you, each
## leaves a Shock puddle) and the hub slam (it hops onto the hub's spot, a big circle, then a ring of puddles);
## tells never shortened. Phase 2 charges the pipes: puddles at alternating mouths (PN_LIVE_TIME s) and a new rotation.
## Step 374 (owner): x5 -> x10. The expected build (GDD 22) killed it in 18 s, before its burst and slam came round.
const PN_HP_MULT := 10.0
const PN_BLAST_TELL := 1.0
const PN_BLAST_RADIUS := 2.4
const PN_SLAM_TELL := 1.1
const PN_SLAM_RADIUS := 4.6
const PN_LIVE_TIME := 12.0
## Step 664 (playtest 6 row B1): the pen's wall lasers (PenLasers). A volley warns PN_LINE_WARN s (never shortened, and under PN_GULP: a line called as it
## starts to drink must land before it has drunk), is live PN_LINE_LIVE s, then rests PN_LINE_REST[stage] x PN_LINE_REST_MODE[mode]. Stages: the
## start, from the first gate, from half health, from the second gate. Lines of one volley keep PN_LINE_APART m from the one through you.
const PN_LINE_FIRST := 3.0
const PN_LINE_WARN := 1.0
const PN_LINE_LIVE := 0.8
const PN_LINE_REST := [3.2, 2.8, 2.6, 2.2]
const PN_LINE_REST_MODE := [1.0, 0.85, 0.75, 0.65]   # one per Enums.Mode
const PN_LINE_APART := 5.0
const PN_GULP_LANE := 2.5       # stand this near the row or column of the tank it drinks from and the room's line goes through that tank
const PN_BACKFIRE := 0.3        # a tank shot out while it drinks: this share of its break gauge
## Its two Elite gates (the owner's wish): PN_GATE1 Elites at PN_GATE_AT[0] of its health, PN_GATE2 Super Elites at PN_GATE_AT[1]; their HP x PN_GATE_HP.
const PN_GATE_AT := [0.75, 0.25]
const PN_GATE1 := [2, 3, 3, 4]      # one per Enums.Mode
const PN_GATE2 := [1, 1, 2, 2]      # one per Enums.Mode
const PN_GATE_HP := [0.8, 0.6]
## The Custodian (the Crucible's second mini-boss, step 249, R3-15b; Custodian): the opening its vent makes (stands
## CU_VENT s after every Lockdown; x CU_OPEN_MULT damage, break gauge x CU_OPEN_GAUGE).
const CU_VENT := 2.5
const CU_OPEN_MULT := 1.5
const CU_OPEN_GAUGE := 2.0
## Playtest 3 E4: at half health it shields (immune) while CUSTODIAN_GATE[mode] Elites live (Enemy.begin_elite_gate);
## new attacks: Piston stomp (phase 1) and Static rain (phase 2), tells never shortened.
const CUSTODIAN_GATE := [3, 4, 5, 6]   # one per Enums.Mode
const CU_STOMP_TELL := 1.0
const CU_STOMP_RADIUS := 2.6
const CU_RAIN_TELL := 1.3
const CU_RAIN_RADIUS := 2.2
const CU_RAIN_COUNT := 5
## Step 680 (playtest 6 row B6): its gantry (WashDown). The wash boom warns CU_BOOM_WARN s on every mode, crosses at CU_BOOM_SPEED m/s and rests
## CU_BOOM_REST[mode] s; its dry gap is CU_BOOM_GAP wide, CU_BOOM_SHIFT m from you. When it is open the boom rushes to CU_BOOM_OPEN_AT m off its
## side, the gap CU_BOOM_OPEN_SHIFT m from you. No pass starts while CU_BOOM_RED red marks are on you.
const CU_BOOM_FIRST := 2.5
const CU_BOOM_WARN := 1.0
const CU_BOOM_SPEED := 5.0
const CU_BOOM_RUSH := 32.0
const CU_BOOM_REST := [3.0, 2.4, 2.0, 1.6]     # one per Enums.Mode
const CU_BOOM_GAP := 5.0
const CU_BOOM_SHIFT := 4.5
const CU_BOOM_OPEN_SHIFT := 3.4
const CU_BOOM_OPEN_AT := 1.5
const CU_BOOM_SHARE := 0.08     # of max HP (x the mode, as every hazard), and Chill
const CU_BOOM_RED := 2
## The curtain soaks it for CU_SOAK s; soaked on a live plate it short-circuits, and that plate is dead for CU_PLATE_BLOWN s.
const CU_SOAK := 9.0
const CU_PLATE_BLOWN := 10.0
## The Gloam Matriarch (Blightroot Hollow's boss, step 156; GDD 18): after a belly-flop she sinks to
## the hips in the mud for MATRIARCH_SUNK[phase] s, the opening her own move makes (x OPEN_MULT,
## break gauge x2, the venom sac in reach from every side); a missed tongue lodges for
## MATRIARCH_LODGED s. Her venom sac is MATRIARCH_SAC_SHARE of max HP.
const MATRIARCH_SUNK := [3.0, 3.0, 3.0, 3.5]   # step 391: the last phase's sink pays for three leaps (was 2.5 for two)
const MATRIARCH_LODGED := 2.0
## Stranded after her Bog Flood drains (GDD 18): the opening that move makes, as long as a short topple.
const MATRIARCH_BEACHED := 4.0
const MATRIARCH_SAC_SHARE := 0.12
## Her brood (step 157, GDD 18): while the sac is whole, a clutch is owed for every BROOD_STEP of
## her max HP lost (BROOD_MAX at most). She drops it as she heaves out of a sink (or gets up from a
## topple): an egg clutch that pulses EggCluster.PULSE_TIME s (smash it first) and hatches
## BROOD_COUNT Leechlings, never more than BROOD_ALIVE alive. The brood pays nothing (no farming).
const MATRIARCH_BROOD_STEP := 0.2
const MATRIARCH_BROOD_MAX := 4
const MATRIARCH_BROOD_COUNT := 2
const MATRIARCH_BROOD_ALIVE := 4
## Step 391: a root pillar her own tongue pulled down on her: open MATRIARCH_CRUSHED s at x MATRIARCH_CRUSH_MULT damage (no break
## gauge meanwhile); four pillars, each once. A frog she eats heals MATRIARCH_FROG_HEAL of her max HP. HP x1.6 (was 1.0): an
## expected build killed her in half Specimen Zero's time (tools/power_table.gd).
const MATRIARCH_CRUSHED := 5.0
const MATRIARCH_CRUSH_MULT := 2.0
const MATRIARCH_FROG_HEAL := 0.025
const MATRIARCH_HP_MULT := 1.6
## Step 704 (owner's yes to the critic): her blows by Enums.Mode, not her brood's. On Normal she was the softest boss met so far, after the hardest.
const MATRIARCH_DMG_MULT := [1.6, 1.2, 1.2, 1.2]   # step 711: was 1.3, 1, 1, 1; many of them are slow shots now
## Her Brood call (step 289, playtest 3 E2): a held croak, then Brood Frogs (small, low damage, each bite
## slows you MATRIARCH_FROG_SLOW s) come out of the water's edge: MATRIARCH_BROOD[mode] of them, never more
## than MATRIARCH_FROG_MAX alive, every MATRIARCH_CALL_CD s, never while she is sunk. The frogs pay nothing.
const MATRIARCH_BROOD := [3, 4, 5, 6]
const MATRIARCH_FROG_MAX := 6
const MATRIARCH_FROG_SLOW := 2.0
const MATRIARCH_CALL_CD := 18.0
## Her gloom (step 577, GloomPool), by phase: at most _CAP pools, joining across _REACH m; they widen _CREEP m of radius a second and dry up
## after _LIFE s (a flop's) or _LIFE_SMALL s. A blaze deals her _BLAZE_SHARE of max HP for every pool joined to it, _BLAZE_MOST at most, and
## her brood _BLAZE_BROOD of theirs. Fire that reaches the Rot Tide takes that side of it off for _TIDE_BURN s. A heavy blow beats back a pool no wider than MATRIARCH_GLOOM_SMALL m, by MATRIARCH_GLOOM_PUSH m.
const MATRIARCH_GLOOM_CAP := [2, 2, 8, 7]
const MATRIARCH_GLOOM_REACH := [3.0, 3.5, 4.5, 5.0]
const MATRIARCH_GLOOM_CREEP := 0.1
const MATRIARCH_GLOOM_LIFE := 30.0
const MATRIARCH_GLOOM_LIFE_SMALL := 18.0
const MATRIARCH_BLAZE_SHARE := 0.0125
const MATRIARCH_BLAZE_MOST := 0.075
const MATRIARCH_BLAZE_BROOD := 0.5
const MATRIARCH_TIDE_BURN := 10.0
const MATRIARCH_GLOOM_SMALL := 2.2
const MATRIARCH_GLOOM_PUSH := 0.9
## Specimen Zero (the Crucible's boss, step 247, R3-16; GDD 18; SpecimenZero): its HP multiplier, the vent after a
## sweep by phase (the opening its own move makes: x OPEN_MULT, break gauge x SZ_OPEN_GAUGE, the array in reach from
## every side), the long vent a prism beam on the coolant receiver forces, a missed lunge's pin, the emitter array's
## share of max HP, and its tells (shorter than the Matriarch's 1.2 / 1.0 s, never under the 0.7 s laser warning).
const SZ_HP_MULT := 2.5   # playtest 3 E5 (was 1.0): tankier, ~3-4 min on Normal; break gauge and array stay at the old HP's shares
const SZ_VENT := [3.0, 3.0, 3.0, 2.5]
const SZ_LONG_VENT := 5.0
const SZ_PIN := 1.6
const SZ_OPEN_GAUGE := 2.0
const SZ_ARRAY_SHARE := 0.12
const SZ_FLARE_TELL := 0.9
const SZ_COIL_TELL := 0.8
## Step 299 (R4-04): the Royal move kit (`BossMove`). Comet Charge (the Astrarch's, borrowed by the Zenith Sovereign): the red
## lane's tell (never shortened), the dash, the pin after a miss, and the blow's share of the boss's hit. Plan: PLAN-region4 "The Royals".
const RK_COMET_TELL := 0.8
const RK_COMET_DASH := 0.45
const RK_COMET_PIN := 1.6
const RK_COMET_BLOW := 2.0
## Step 329 (R4-16): the Solarch's moves, built on the kit. Corona Beam (the mane flares for the tell, the beam sweeps RK_CORONA_ARC
## degrees in RK_CORONA_SWEEP s, reflecting off the court's mirrors; the mane dims and it pants RK_CORONA_PANT s after), Sunfall
## Pounce (a red circle for the tell, the leap, a molten ring left RK_POUNCE_RING_LIFE s) and Glare (the court heats; only shade is safe).
const RK_CORONA_TELL := 0.9
const RK_CORONA_SWEEP := 2.4
const RK_CORONA_ARC := 130.0
const RK_CORONA_PANT := 2.5
const RK_CORONA_BLOW := 2.4
const RK_POUNCE_TELL := 0.8
const RK_POUNCE_LEAP := 0.7
const RK_POUNCE_RADIUS := 3.4
const RK_POUNCE_BLOW := 2.7
const RK_POUNCE_RING_LIFE := 4.0
const RK_POUNCE_RING_BLOW := 0.5
const RK_GLARE_TELL := 2.5
const RK_GLARE_BLOW := 2.0
## The Solarch itself (GDD 18 "The Solarch"): at least 1.3x Specimen Zero (owner's pick) from damage, HP and the gaps, never
## from adds. A Fire blow hits SOL_FIRE_BONUS harder on a player with no Fire resistance. The mane takes SOL_MANE_SHARE of the
## base HP; the break gauge SOL_BREAK_SHARE; the mirrors turn every SOL_TURN_EVERY s in phase 2, a pillar falls every SOL_FALL_EVERY s in phase 3.
const SOL_HP_MULT := 4.5   # step 360: 3.0 x 1.5 (all three Royals)
const SOL_DEF_MULT := 1.25
## Step 365 (owner's playtest 4: "much much much harder"): every blow x1.8 (was 1.7, so 2.55x Specimen Zero's SZ_DMG_MULT) and the
## gaps x0.65 (were 1.2 / 1.2 / 1.1 / 0.9); no tell is shorter. The court runs the sanctum's own hazards: by phase (0 = quiet: a
## roar, a topple, no fight) SOL_FLARES flares and SOL_EYES sun-eye beams are awake.
const SOL_DMG_MULT := 3.06
const SOL_FIRE_BONUS := 0.25
const SOL_GAP := [0.78, 0.78, 0.715, 0.585]
const SOL_FLARES := [0, 2, 4, 6]
const SOL_EYES := [0, 0, 1, 2]
const SOL_MANE_SHARE := 0.12
const SOL_BREAK_SHARE := 0.10
const SOL_OPEN_GAUGE := 2.0
const SOL_TURN_EVERY := 7.0
const SOL_FALL_EVERY := 14.0
const SOL_FALL_TELL := 1.4
const SOL_FALL_BLOW := 2.4
## Step 331 (R4-20): the Royal kit's Starfall and Constellation Lines (the Astrarch's; the Zenith Sovereign borrows them).
## Starfall: RK_STARFALL_COUNT red rings of RK_STARFALL_RADIUS m close for RK_STARFALL_TELL s (never shortened), the stars land
## for RK_STARFALL_BLAST s, and each crater is a Starhook anchor for RK_CRATER_LIFE s, a burning (pullable) star for the first
## RK_CRATER_BURN s; the kneel after it is the opening. Lines: a group of lines warns RK_LINES_WARN s, lives RK_LINES_LIVE s,
## the next group's warning overlaps it, a low line (RK_LINES_LOW_H high) is jumped with the feet RK_LINES_CLEAR above the floor.
const RK_STARFALL_TELL := 1.2
const RK_STARFALL_BLAST := 0.3
const RK_STARFALL_COUNT := 5
const RK_STARFALL_RADIUS := 2.5
const RK_STARFALL_SPREAD := 7.0
const RK_STARFALL_KNEEL := 2.0
const RK_STARFALL_BLOW := 1.8
const RK_CRATER_LIFE := 6.0
const RK_CRATER_BURN := 3.0
const RK_LINES_WARN := 0.8
const RK_LINES_LIVE := 1.0
const RK_LINES_GAP := 0.3
const RK_LINES_WIDTH := 0.9
const RK_LINES_LOW_H := 0.5
const RK_LINES_CLEAR := 0.35
const RK_LINES_BLOW := 1.2
## The Astrarch (the Starfall Sanctum's boss, step 331, R4-20; GDD 18; Astrarch): at least 1.3x Specimen Zero (HP x2.5,
## blows x1.2): HP x AS_HP_MULT, blows x AS_DMG_MULT, more defense. The opening (a kneel or pinned antlers) takes
## x AS_OPEN_MULT damage and its break gauge x AS_OPEN_GAUGE; the gauge is AS_BREAK_SHARE of the base HP, the antler
## crown AS_CROWN_SHARE, and a hook-pulled star takes AS_STAR_CROWN of the crown (a pinned hit counts in full). Phase 2: the
## nodes round the rim at AS_RIM_SPEED rad/s. Phase 3: a trickle of AS_TRICKLE_COUNT stars every AS_TRICKLE_CD s, never a kneel.
## AS_GAP is the quiet between moves by phase; Lines go live AS_LINES_AT_ONCE at a time (broken: AS_LINES_BROKEN).
const AS_HP_MULT := 4.95   # step 360: 3.3 x 1.5
const AS_DEF_MULT := 1.3
const AS_DMG_MULT := 1.6
const AS_BREAK_SHARE := 0.10
const AS_CROWN_SHARE := 0.12
const AS_OPEN_MULT := 1.5
const AS_OPEN_GAUGE := 2.0
const AS_STAR_CROWN := 0.5
const AS_RIM_SPEED := 0.16
const AS_TRICKLE_CD := 4.0
const AS_TRICKLE_COUNT := 2
const AS_LINES_AT_ONCE := 3
const AS_LINES_BROKEN := 2
const AS_GAP := [1.4, 1.4, 1.1, 0.9]
const AS_TOPPLE := 5.0
const AS_BREAK_GROWTH := 1.25
## Its room (step 666, AstrarchSky; GDD 18 "The boss arena standard"): AS_RIM_STARS stars on the walls fire a line or two at a time across the floor. The
## first AS_RIM_FIRST s in; AS_RIM_WARN s of warning on every mode; AS_RIM_REST s of quiet between strokes by phase (x the mode's gap, half pace
## in a topple: BOSS_TOPPLE_PACE), AS_RIM_OPEN_REST in a kneel or pin. A pulled star takes AS_RIM_STAR_CROWN of the crown, fills
## AS_RIM_STAR_GAUGE of the break gauge, and is out for AS_RIM_DARK s. To make the room calmer, raise AS_RIM_REST.
const AS_RIM_STARS := 16
const AS_RIM_FIRST := 2.5
const AS_RIM_WARN := 1.0
const AS_RIM_REST := [1.6, 1.6, 1.3, 0.9]
const AS_RIM_OPEN_REST := 0.3
const AS_RIM_BLOW := 1.0
const AS_RIM_SHORTEST := 10.0
const AS_RIM_DARK := 10.0
const AS_RIM_STAR_CROWN := 0.25
const AS_RIM_STAR_GAUGE := 0.1

## Step 334 (R4-22): the Zenith Sovereign, part A (the orrery rings, the borrowed rotation, the lock, the gem crown; GDD 18
## "The Zenith Sovereign"). A deliberate wall: HP x ZS_HP_MULT over the Royals' shared row = 3x Specimen Zero's (SZ_HP_MULT 2.5 x 3),
## blows x ZS_DMG_MULT (Royals 1.6-1.7). Three rings (Sun, Moon, Star) turn at ZS_RING_SPEED rad/s (signed) and a ring
## aligns with the north meridian ZS_ALIGN s before the borrowed move's own tell; the move then locks the ring for ZS_LOCK s
## (core x ZS_OPEN_MULT, break gauge x ZS_OPEN_GAUGE). Each gem holds ZS_GEM_SHARE of its max HP and takes blows only in its own
## ring's lock (a Starhook-pulled star takes ZS_STAR_GEM of it). The gauge is ZS_BREAK_SHARE of its max HP, x ZS_BREAK_GROWTH.
const ZS_HP_MULT := 7.5
const ZS_DEF_MULT := 1.5
const ZS_DMG_MULT := 1.6
const ZS_BREAK_SHARE := 0.05
const ZS_BREAK_GROWTH := 1.25
const ZS_GEM_SHARE := 0.03
const ZS_STAR_GEM := 0.5
const ZS_OPEN_MULT := 1.7   # step 342: 1.5 -> 1.7, so the three phases stay near 12 min at Zero's pace
const ZS_OPEN_GAUGE := 2.0
const ZS_LOCK := 3.0
const ZS_ALIGN := 1.4
const ZS_TOPPLE := 5.0
const ZS_RING_SPEED := [0.22, -0.34, 0.5]
const ZS_GAP := [1.2, 1.2, 1.0, 0.8]
## Its own moves. Zenith Lance: a pillar at your spot (ZS_LANCE_TELL), then two more where you will be (each ZS_LANCE_STEP
## after the last, aimed ZS_LANCE_LEAD s ahead of your run). Orbit: ZS_ORBIT_COUNT low spheres circle it, the radius sweeping from
## ZS_ORBIT_R0 to ZS_ORBIT_R1 over ZS_ORBIT_TIME s (a jump clears a sphere). Crown Pull: the floor turns a quarter, carrying you.
const ZS_LANCE_TELL := 1.0
const ZS_LANCE_STEP := 0.8
const ZS_LANCE_STRIKE := 0.3
const ZS_LANCE_RADIUS := 2.2
const ZS_LANCE_LEAD := 0.9
const ZS_LANCE_BLOW := 1.8
const ZS_ORBIT_TELL := 1.1
const ZS_ORBIT_TIME := 4.0
const ZS_ORBIT_COUNT := 5
const ZS_ORBIT_R0 := 3.5
const ZS_ORBIT_R1 := 22.0   # step 339: the sweep ends at the Star ring (OrreryCitadel.RING_RADII[2]), so it crosses all three bands
const ZS_ORBIT_SPIN := 1.1
const ZS_ORBIT_RADIUS := 0.95
const ZS_ORBIT_HEIGHT := 0.9
const ZS_ORBIT_BLOW := 1.6
const ZS_PULL_TELL := 1.3
const ZS_PULL_TIME := 1.6
const ZS_PULL_RADIUS := 4.5
const ZS_PULL_BLOW := 1.5
## Step 342 (R4-23, part B). CONJUNCTION (phase 2): two rings align and their pair's combination runs (a fixed table, GDD 18);
## every blow of a combined cast is x ZS_CONJ_MULT so two landing together never one-shot (boss_hits prints the pair sums).
## The second move starts ZS_CONJ_STAGGER s after the first (the Well's pull is live, a Lines group is warned) or with it.
const ZS_CONJ_MULT := 0.55   # step 343: 0.6 -> 0.55, so the tide + starfall pair stays under a chipless Nightmare player's HP at the arrival level
const ZS_CONJ_LOCK := 5.0   # a combined cast leaves the lead ring locked longer than ZS_LOCK: the harder read pays more
## Step 366 (owner's call): THE WARBAND, once, ZS_WARBAND_AT s into phase 1: two Elites ZS_WARBAND_RING m either side of the
## player and a Zenith Marshal as far behind the Sovereign, HP x ZS_WARBAND_HP. No XP or loot.
const ZS_WARBAND_AT := 6.0
const ZS_WARBAND_RING := 7.0
const ZS_WARBAND_HP := 0.7
## ROYAL ECHOES at 50% and 20% of its HP: an afterimage with ZS_ECHO_HP of its max HP channels for ZS_ECHO_TELL s (never
## shortened), then does its Royal's signature move once and vanishes; killing it first stops the move.
const ZS_ECHO_AT := [0.5, 0.2]
const ZS_ECHO_HP := 0.003
const ZS_ECHO_TELL := 4.0
## THE SOFT ENRAGE (plan D9): from phase 3 the orrery speeds up by ZS_ENRAGE_STEP every ZS_ENRAGE_EVERY s (rings, the gap, a
## move's attack and recovery; never a tell or the lock), up to ZS_ENRAGE_CAP[mode]. The clock stands still in a topple.
const ZS_ENRAGE_EVERY := 30.0
const ZS_ENRAGE_STEP := 0.1
const ZS_ENRAGE_CAP := [1.4, 1.6, 1.8, 2.0]   # per Enums.Mode
## PHASE 3, THE ORRERY BREAKS: the floor cracks red for ZS_SHATTER_WARN s, then everything but the isles falls to the cloud sea;
## a player over a gap then is carried to the nearest isle (never dropped). A fall later costs ZS_FALL_SHARE of max HP (never
## the killing blow) and lands you on the last isle you stood on. The last shield: blows spark until reflected sunlight (a
## Sunlens beam that bounced off a mirror) rests on the crown for ZS_SHIELD_SUN s in all.
const ZS_SHATTER_WARN := 3.0
## Her room (step 679): the three rings by turns put a hand of light on the floor that sweeps round her. ZS_HAND_REST: s of rest between two, by phase;
## it starts ZS_HAND_LEAD rad short of you and turns ZS_HAND_SWEEP rad at ZS_HAND_RATE rad/s.
const ZS_HAND_FIRST := 3.0
const ZS_HAND_REST := [4.0, 4.0, 3.5, 3.0]
const ZS_HAND_OPEN_REST := 0.3
const ZS_HAND_TELL := 1.0
const ZS_HAND_LEAD := 0.8
const ZS_HAND_SWEEP := 1.5
## Step 687: 0.85 and 0.7 before; beside her (2.4 to 3.2 m) the bar took so long to pass that a real jump came down on its back edge.
const ZS_HAND_RATE := 0.935
const ZS_HAND_WIDTH := 0.63
const ZS_HAND_BLOW := 1.0
const ZS_FALL_SHARE := 0.08
const ZS_SHIELD_SUN := 1.2
## Step 330 (R4-18): the Lunarch's moves, built on the kit so the Zenith Sovereign can borrow them. Gravity Well (the
## ring at your feet, the tell; a pull you can out-walk, then the push that hurts in the core only) and Tide Ring (a
## wave out from the boss: jump it; its blow is a share of the boss's hit like every kit move). Both Water.
const RK_WELL_TELL := 1.0
const RK_WELL_PULL := 2.0
const RK_WELL_PUSH := 0.5
const RK_WELL_RADIUS := 5.0
const RK_WELL_CORE := 1.7
const RK_WELL_PULL_SPEED := 3.0
const RK_WELL_PUSH_SPEED := 7.0
const RK_WELL_BLOW := 1.6
const RK_TIDE_TELL := 0.9
const RK_TIDE_SPEED := 6.5
const RK_TIDE_REACH := 15.0
const RK_TIDE_WIDTH := 1.3
const RK_TIDE_HEIGHT := 0.6
const RK_TIDE_BLOW := 1.7
const RK_TIDE_OPEN := 2.5
## Step 258 (R3-17): its repair drones (while the emitter array is whole, SZ_DRONE_COUNT fly in at each SZ_DRONE_STEP
## of max HP lost, up to SZ_DRONE_MAX calls; each tethers SZ_DRONE_TETHER s, and a tether that holds drains the break
## gauge to SZ_DRONE_DRAIN of itself) and Meltdown's pace (the lunge's dash x SZ_FERAL_DASH; tells stay as they are).
const SZ_DRONE_STEP := 0.2
const SZ_DRONE_MAX := 4
const SZ_DRONE_COUNT := 2
const SZ_DRONE_TETHER := 5.0
const SZ_DRONE_FLY := 1.2
const SZ_DRONE_DRAIN := 0.5
const SZ_FERAL_DASH := 0.8
## Step 260 (owner, overrides D12's "never more damage"): every Specimen Zero blow hits this much harder than the
## same share of strength would, so it out-hits the Matriarch by at least 20%, not only its arena.
## Step 651 (owner's playtest 6, "25% harder"): by Enums.Mode; Normal's Zero hit softest of all against the build people bring.
## Step 703: 1.8 / 1.6 / 1.3 -> 2.35 / 2.1 / 1.7. 2.35 is the most that keeps the Solarch at 1.3x Zero, 1.2 the Astrarch on Nightmare (the owner's rule).
const SZ_DMG_MULT := [2.35, 2.1, 1.7, 1.2]
## Step 665 (playtest 6 row B2; GDD 18 "The boss arena standard"): its room and its follow-ups. By phase (index 0 unused) unless said.
const SZ_LINE_SPEED := [4.0, 4.0, 4.5, 5.0]   # the containment line, m/s: at least LaserHazard.MIN_CROSS_SPEED, or a jump on the spot no longer clears it
const SZ_LINE_SWING := 7.0                    # it swings this far to either side of him: with 4 m/s, over him every 3.5 s
const SZ_LINE_FROM := 4.5                     # lit anew, it starts this far from him
const SZ_LONG_OPEN := 2.4                     # an opening this long (s) has the line in it, also in Meltdown
const SZ_LUNGES := [1, 2, 2, 3]               # lunges in a row, each with its whole tell; only the last one can pin
const SZ_SPIT_TELL := 1.0                     # a slam's sparks: red circles, one where you stand
const SZ_SPITS := [3, 3, 3, 4]
## Playtest 3 E5 (GDD 18 "Specimen Zero" gates): higher defense, and two elite gates. At SZ_GATE1_AT of max HP it shields
## (Immune) and heals SZ_HEAL_RATE of max HP/s up to SZ_HEAL_CAP while SZ_GATE1[mode] Elites live; at SZ_GATE2_AT it
## shields again, STUNNED and not healing, while SZ_GATE2[mode] Elites live and the arena's laser patterns (cross, pair,
## closing box) run faster with shorter gaps (SZ_PAT_STUN: speed x, quiet gap x; the rails' warning never shortens); when
## they are dead it stays open SZ_STUN_OPEN s, then fights on with the patterns slower (SZ_PAT_AFTER).
const SZ_DEF_MULT := 1.25
## Step 330 (R4-18): the Lunarch's health, a Royal at 1.3x Specimen Zero's (SZ_HP_MULT x 1.3) on the same base row.
## The Lunarch's room (step 679): a low wave off the isle's edge, across the moth. LU_SEA_REST: s of calm between two, by phase.
const LU_SEA_FIRST := 4.0
const LU_SEA_REST := [4.0, 4.0, 3.2, 2.5]
const LU_SEA_FROM := 6.0               # m from the moth to where it rises
const LUNARCH_HP_MULT := 4.875   # step 360: 3.25 x 1.5
## Step 360 (owner's playtest: a Lv 66 build killed each Royal in 15 s; GDD 18 "The Royals' pressure"; RoyalPressure). The moves a
## Royal finishes in a phase before its HP can pass the phase's end (in the last phase it holds at RP_LAST_HOLD of max HP) and
## after a topple before its break gauge fills again. Guards: RP_ADD_COUNT[mode] regular enemies every RP_ADD_CD s (the first after
## RP_ADD_FIRST, RP_ADD_PHASE after a phase turns), RP_ADD_MAX[mode] alive at most, HP x RP_ADD_HP, RP_ADD_RING m round the player.
## Star-strikes: every RP_STRIKE_CD[phase] s, RP_STRIKE_COUNT[phase] circles in a row under the player, RP_STRIKE_STEP s apart.
const RP_PHASE_MOVES := 2
const RP_TOPPLE_MOVES := 2
const RP_LAST_HOLD := 0.05
const RP_HELD_GAP := 0.3                  # the gap between moves x this while its HP is held
const RP_ADD_FIRST := 5.0
const RP_ADD_PHASE := 3.0
const RP_ADD_CD := 20.0
const RP_ADD_COUNT := [3, 3, 4, 4]        # one per Enums.Mode
const RP_ADD_MAX := [4, 5, 6, 6]          # one per Enums.Mode
const RP_ADD_HP := 0.7
const RP_ADD_RING := 6.0
const RP_STRIKE_FIRST := 3.0
const RP_STRIKE_CD := [6.0, 6.0, 5.0, 4.0]
const RP_STRIKE_COUNT := [1, 1, 2, 3]
const RP_STRIKE_STEP := 0.7
const RP_STRIKE_TELL := 1.1
const RP_STRIKE_RADIUS := 2.6
const RP_STRIKE_BLOW := 1.4
## Step 427 (PLAN-knellborn): the Knellborn, the second floors' bosses, on Specimen Zero's base row. HP x KB_HP_MULT, blows
## x KB_DMG_MULT; an opening takes x KB_OPEN_MULT and its gauge x KB_OPEN_GAUGE; the gauge is KB_BREAK_SHARE of the base HP (x KB_BREAK_GROWTH
## a topple), the bell piece KB_BELL_SHARE. KB_GAP: the quiet between moves by phase.
const KB_HP_MULT := 7.0
const KB_PHASE_MOVES := 4               # moves it finishes in a phase before its HP can pass the end of it (RoyalPressure.hold_moves)
const KB_DEF_MULT := 1.3
const KB_DMG_MULT := 1.75
const KB_OPEN_MULT := 1.5
const KB_OPEN_GAUGE := 2.0
const KB_BREAK_SHARE := 0.10
const KB_BREAK_GROWTH := 1.25
const KB_BELL_SHARE := 0.14
const KB_TOPPLE := 5.0
const BOSS_TOPPLE_PACE := 0.5           # a rebuilt boss's room while it is toppled: half pace, never off (GDD 18 "The boss arena standard")
const KB_GAP := [1.3, 1.3, 1.05, 0.85]
## The Knell: three tolls, the first KB_KNELL_RAISE s after it begins, KB_KNELL_GAP s apart. The shell holds KB_KNELL_SHELL of its max
## HP (x KB_KNELL_THIN with the bell piece broken) and takes KB_KNELL_STATUS more a different status, KB_KNELL_STATUS_MAX of them. Not
## broken, the last toll takes KB_KNELL_SHARE[phase] of a player's max HP, on every mode.
const KB_WRONG_BELL := 0.08             # a wrong bell of the Peal: its low ring, a share of max HP (x the mode, as every hazard)
const KB_HOLLOW_SLAB := 0.09            # a hollow slab of the Grave Lanterns bursting: a share of max HP (x the mode), and Poison
const KB_LOOSE_END := 0.08             # a live end of the Test Circuit arcing: a share of max HP (x the mode), and Shock
const KB_PROVING_BEAM := 0.09          # the Proving Belts' beam: a share of max HP (x the mode), and Burn
const KB_DROP_HAMMER := 0.16           # a drop hammer of the Hammer Line: a share of max HP (x the mode), and thrown back a plate
const KB_NADIR_FALL := 0.08            # a fall from the Unseen Bridge: a share of max HP (x the mode), and back to the last ledge
const KB_RING_COMET := 0.08            # a comet on the Three Rings: a share of max HP (x the mode)
const KB_STARBURN := 0.07              # every EclipseWalk.TICK s in the Eclipse Walk's light: a share of max HP (x the mode), and Burn
const KB_ROPE_TIME := 20.0              # seconds the Bell Rope holds its grille open
const KB_SHARD_HITS := 200              # a Bell Shard: the held weapon type's tech, as this many hits on the Knellborn that dropped it
const KB_FLOOR_LEVELS := 3              # the under-floors' enemies stand this many levels over the floor above
const KB_KNELL_RAISE := 2.0
const KB_KNELL_GAP := 2.7
const KB_KNELL_TOLLS := 3
const KB_KNELL_SHELL := 0.05
const KB_KNELL_THIN := 0.7
const KB_KNELL_STATUS := 0.12
const KB_KNELL_STATUS_MAX := 4
const KB_KNELL_SHARE := [0.35, 0.35, 0.45, 0.55]
## Bell-wounds: a blow of at least KB_WOUND_MIN leaves KB_WOUND_SHARE of what it took, taken again after KB_WOUND_TIME s unless healed first.
const KB_WOUND_MIN := 2.0
const KB_WOUND_SHARE := 0.4
const KB_WOUND_TIME := 6.0
## Rings of sound (RingVolley; their band and height are the tide ring's) and rushes in lanes (LaneRush).
const KB_RING_TELL := 0.8
const KB_RING_GAP := 1.1
const KB_RING_REACH := 24.0
const KB_RING_SPEED := 8.0
const KB_RING_MARK := 2.6
const KB_RING_BLOW := 1.5
## Hammerfall (Klaxon): KB_HAMMER_GAP s from blow to blow (at least KB_RING_GAP: each runs a ring out), the tail's reach before it, the mark's radius.
const KB_HAMMER_GAP := 1.25
const KB_HAMMER_REACH := 4.9
const KB_HAMMER_RADIUS := 2.8
const KB_HAMMER_BLOW := 2.7
const KB_METRONOME := 2.6              # Klaxon's phase 3: s between two beats of its bell
## Resound (Vesper): each mark's warning, s between two of them the first time and when they sound again, the rest between; radius and blow by pass.
const KB_RESOUND_TELL := 1.0
const KB_RESOUND_STEP := 0.72
const KB_RESOUND_BACK := 0.58
const KB_RESOUND_REST := 0.3
const KB_RESOUND_R := [2.4, 3.1, 3.7]
const KB_RESOUND_BLOW := [1.6, 1.9, 1.9]
const KB_ROLL_LANES := 3
const KB_ROLL_TELL := 1.0
const KB_ROLL_NEXT_TELL := 0.7
const KB_ROLL_SPEED := 21.0
const KB_ROLL_WIDTH := 4.6
const KB_ROLL_BLOW := 2.7
const KB_ROLL_STUCK := 3.6
## Step 388 (owner: "another attack you have to deal with ... at a faster interval ... scale up as you increase the difficulty"), one
## value per Enums.Mode. BOSS_GAP: every boss's quiet between moves x this, never under BOSS_GAP_MIN s (was 0.85 / 0.72 / 0.6 and
## seven bosses only; a mini-boss's cooldowns run down that much faster). The warnings never shorten.
const BOSS_GAP := [1.0, 0.75, 0.6, 0.5]
const BOSS_GAP_MIN := 0.4
## The extra attack (HardMove, HardStrike): ordinary moves between two of it, and how many times it strikes in a row.
const HARD_MOVE_EVERY := [0, 3, 2, 1]
const HARD_MOVE_STRIKES := [0, 1, 2, 3]
const HARD_MOVE_BLOW := 1.5
const HARD_RINGS_TELL := 1.1
const HARD_RINGS_STEP := 1.4
const HARD_CHASE_TELL := 1.0
const HARD_CHASE_STEP := 0.75
const HARD_CHASE_RADIUS := 2.4
const HARD_CHASE_MORE := 2
const HARD_LANES_TELL := 1.2
const HARD_LANES_STEP := 1.0
const HARD_LANES_WIDTH := 2.0
const HARD_LANES_APART := 5.0
const HARD_LANES_LENGTH := 26.0
const HARD_LANES_TURN := 60.0
const HARD_WEDGE_TELL := 1.7
const HARD_WEDGE_ANGLE := 60.0
const HARD_WEDGE_WALK := 5.0
## Step 343 (R4-27): every Lunarch blow x this. Its strength is Zero's x1.3, but Zero's own blows carry SZ_DMG_MULT 1.2
## (step 260), so without this the Lunarch hit only ~1.09x Zero for the same player (Solarch and Astrarch ~1.36x; plan
## "Elements bite": about 1.35x). 1.2 offsets Zero's x1.2: the tide ring goes from 24% to 29% of the arriving player's HP.
const LUNARCH_DMG_MULT := 1.2
const SZ_GATE1 := [3, 4, 5, 6]            # one per Enums.Mode
const SZ_GATE2 := [6, 8, 10, 12]          # one per Enums.Mode
const SZ_GATE1_AT := 0.75
const SZ_GATE2_AT := 0.25
const SZ_HEAL_RATE := 0.01
const SZ_HEAL_CAP := 0.9
const SZ_STUN_OPEN := 5.0
const SZ_PAT_STUN := [1.3, 0.5]           # laser speed x, quiet gap x while it is stunned
const SZ_PAT_AFTER := [1.0, 0.8]          # and after the elites fall
const SZ_GATE_HP := 0.45                  # each gate Elite's hit points x this (nine to a dozen of them, never padding)
const SZ_GATE_RING := [5.0, 8.0]          # the elites' ring round it (gate 1, gate 2)

## Gate Siege lanes (step 75 D3): the seconds between members of one lane's group coming out of a
## maw, and the +/- jitter on each gap, so a wave arrives as a column and not a bunch.
const SIEGE_STAGGER_MIN := 0.42
const SIEGE_STAGGER_MAX := 0.84
const SIEGE_STAGGER_JITTER := 0.15
## Step 199 (playtest: "siege too slow"): a wave no longer waits for its last walker. This many
## seconds after a wave comes out, the next one is called (its lanes pulse PULSE s first), walkers
## or not. The heart still waits for the last wave to be cleared.
const SIEGE_WAVE_OVERLAP := 26.0
## Calling the next wave early at the Wardheart pays sap per second skipped, up to a cap a call.
const SIEGE_CALL_SAP_PER_S := 1.0
const SIEGE_CALL_SAP_MAX := 12
## The sap-swollen walker (one forced Elite halfway through): its sap when slain before it leaks.
## Slaying it also gives its lane's rot cache the better table.
const SIEGE_BOUNTY_SAP := 15
## Siege offers (GDD 19, `SiegeOffers`): each deal's boon and its drawback. Overcharge: ward damage x, walker speed x and
## the most a walker's speed x may reach with the mode's own (Nightmare is 1.5 already). Thrifty Roots: ward cost x (and no sap back).
## Rich Sap: walkers' sap x, walkers added to a wave's biggest group. Mended Stone: Wardheart % back, Elite chance added.
const OFFER_WARD_POWER := 1.3
const OFFER_WALKER_SPEED := 1.1
const OFFER_WALKER_SPEED_CAP := 1.65
const OFFER_WARD_COST := 0.6
const OFFER_SAP := 1.5
const OFFER_EXTRA_WALKERS := 2
const OFFER_MEND := 25.0
const OFFER_ELITE := 0.15
## Long Reach: ward range x, choke length x. Slow Tide: seconds each wave comes later, the final heart's health x. Second
## Prize: a sap-swollen walker's leak x. Lone Hunter: your damage to walkers x, ward damage x. (Golden Lanes has no number.)
const OFFER_WARD_RANGE := 1.25
const OFFER_CHOKE := 1.5
const OFFER_WAVE_DELAY := 8.0
const OFFER_HEART_HP := 1.35
const OFFER_PRIZE_LEAK := 2.0
const OFFER_HUNTER := 1.25
const OFFER_HUNTER_WARDS := 0.75

## Player feel: how fast you move while swinging / casting, and while winding up a charged blow
## (share of full speed), how fast those slowdowns ease in and out, and how much of a blow's
## hitstop is kept (the freeze on contact read as stutter).
const SWING_MOVE_MULT := 0.6
const WINDUP_MOVE_MULT := 0.75
## Gun aim mode (hold the Aim button, guns only): strafe at this share of run speed, facing the aim.
const AIM_STRAFE_SPEED := 0.55
## Aim mode: the right stick turns the aim this fast at full push (rad/s), moves a lobbed round's
## landing point this fast (m/s), and a shot snaps to a body within this cone (degrees; light assist).
const AIM_TURN_SPEED := 2.6
const AIM_DIST_SPEED := 9.0
const AIM_ASSIST_DEG := 6.0
const MOVE_EASE := 7.0               # change of the movement share per second (1.0 = full)
const HITSTOP_SCALE := 0.6
## Step 613: how big a melee hit's sparks are for a light, medium and heavy weapon (WeaponDef.weight), and a finisher or charged blow's share more.
const BLOW_SIZE: Array[float] = [0.85, 1.0, 1.3]
const BLOW_SIZE_BIG := 1.3
## Jump: launch speed (m/s) and the speed bonus while airborne (jumps in these games carry a bit
## more speed than a walk: Zelda's jump-forward, Kingdom Hearts and Dark Cloud style).
const JUMP_SPEED := 8.0
const JUMP_AIR_MULT := 1.3
const JUMP_COYOTE := 0.1             # seconds after leaving a ledge in which a jump still works
## Starhook (step 299, plan row R4-02; GDD 03 "Tools"): the Tool action zips you to a star anchor within
## HOOK_RANGE m in front of you. The flight lasts HOOK_FLIGHT_MIN..MAX s (longer for farther anchors) along a
## short arc of at most HOOK_ARC_RISE m, driven by velocity so walls still stop you; you then hang HOOK_HANG s
## (the window to chain or drop) HOOK_HANG_DROP m below the anchor. A chain of more than HOOK_CHAIN_MAX
## anchors needs a platform. No invulnerability at any point (GDD 03: no dodge). HOOK_STALL_DIST: how far
## behind the planned path a wall may hold you before the hook lets go.
const HOOK_RANGE := 14.0
const HOOK_FLIGHT_MIN := 0.35
const HOOK_FLIGHT_MAX := 0.6
const HOOK_HANG := 0.6
const HOOK_HANG_DROP := 1.6
const HOOK_ARC_RISE := 1.5
const HOOK_CONE_DEG := 65.0
const HOOK_CHAIN_MAX := 5
const HOOK_STALL_DIST := 0.8
## Step 386: a Tool press in the last HOOK_BUFFER s of a flight chains as the hang begins; letting go keeps HOOK_LET_GO of a run in
## the way you hold (a fall you steer from its first step, never a hop: no height is gained).
const HOOK_BUFFER := 0.3
const HOOK_LET_GO := 0.6
## The view leans toward what the hook would take: this share of the way to it, at most HOOK_LOOK_MAX m (an anchor a throw ahead is
## otherwise past the top of the screen), eased at HOOK_LOOK_EASE a second.
const HOOK_LOOK_SHARE := 0.5
const HOOK_LOOK_MAX := 2.5
const HOOK_LOOK_BACK := 4.0      # and this far back (m) at the full lean
const HOOK_LOOK_EASE := 3.0
## The Starhook's pull (step 311, R4-06): on a shell-bearing enemy or a light object (group `hook_light`) within
## HOOK_PULL_RANGE m and HOOK_PULL_CONE_DEG of where you face, in line of sight. It pulls the THING to you and
## never moves you, so it is no escape; the same rule as the zip (not while guarding, jolted or Bound), then
## HOOK_PULL_CD s before the next pull.
const HOOK_PULL_RANGE := 12.0
const HOOK_PULL_CONE_DEG := 40.0
const HOOK_PULL_CD := 1.5
## Sunlens (step 303, plan row R4-03; GDD 03 "Tools"): hold the Tool button to aim a beam of sunlight, LENS_RANGE m
## in all (the length counts through mirror bounces, at most LENS_BOUNCES), stopped by walls. It lights a sun-dial
## after LENS_DIAL_TIME s, burns thornglass in LENS_BURN_TIME s, reveals a hidden star anchor after LENS_REVEAL_TIME s.
## On an enemy it gives Blind for LENS_BLIND s (a 6 s per-enemy cooldown, LENS_BLIND_CD) and no damage (D8). No MP.
const LENS_RANGE := 18.0
const LENS_BOUNCES := 4
const LENS_HEIGHT := 0.9
const LENS_DIAL_TIME := 0.6
const LENS_BURN_TIME := 1.5
const LENS_REVEAL_TIME := 0.5
const LENS_BLIND := 1.5
const LENS_BLIND_CD := 6.0
## Jump courses (step 124; GDD 09 Jump courses): route gaps at most JUMP_GAP_MAX m edge to edge
## (optional sections up to JUMP_GAP_OPTIONAL), rises at most JUMP_RISE_MAX, landings at least
## JUMP_LAND_DEPTH deep; a spore vent throws you VENT_LIFT m up. A fall costs FALL_HP_SHARE of max
## HP (never below 1 HP) and a Poison stack, unless that would leave you under FALL_POISON_FLOOR.
const JUMP_GAP_MAX := 3.5
const JUMP_GAP_OPTIONAL := 4.5
const JUMP_RISE_MAX := 1.1
const JUMP_LAND_DEPTH := 2.0
const VENT_LIFT := 3.0
const FALL_HP_SHARE := 0.06
const FALL_POISON_FLOOR := 0.3
## Movement kit 2 (step 217; docs/PLAN-region3.md, GDD 09): a launch pad throws you along a fixed arc after
## LAUNCH_WARN s, at most LAUNCH_GAP_MAX m flat and LAUNCH_RISE_MAX m up (it lands where the ring says);
## a grav lift is a vent at GRAV_LIFT m; rails and gantries move at RAIL_SPEED / GANTRY_SPEED m/s.
const LAUNCH_WARN := 0.6
const LAUNCH_GAP_MAX := 9.0
const LAUNCH_RISE_MAX := 3.0
const LAUNCH_APEX := 1.6             # how far above the higher end the arc peaks
const GRAV_LIFT := 3.0
const RAIL_SPEED := 1.8
const RAIL_PAUSE := 2.0
const GANTRY_SPEED := 3.0
## Course shape (step 124b; GDD 09 "Course shape"): `JumpCourse.shape_issues()` flags a placed course
## that reads as a straight line. On the route (optional links aside): no more than
## JUMP_STRAIGHT_RUN links in a row within JUMP_TURN_DEG of one heading; at most JUMP_REST_EVERY
## landings in a row on moving or breaking platforms before a static rest pad. A course of
## JUMP_SHAPE_MIN_LINKS or more route links also needs two turns, one change of height of at least
## JUMP_HEIGHT_CHANGE (or a vent lift), and gaps that differ by at least JUMP_GAP_SPREAD.
const JUMP_STRAIGHT_RUN := 3
const JUMP_TURN_DEG := 25.0
const JUMP_REST_EVERY := 3
const JUMP_SHAPE_MIN_LINKS := 4
const JUMP_HEIGHT_CHANGE := 0.5
const JUMP_GAP_SPREAD := 1.0
## Rapier passive dodge (no button; GDD 03): a hit has this chance to miss you outright at grade 1
## (Alpha), plus the per-grade step for each grade above. Set on WeaponDef.dodge_base.
const RAPIER_DODGE_BASE := 0.20
const RAPIER_DODGE_PER_GRADE := 0.04
## Rapier reach: a little longer than the rest of the quick weapons (hit line and swing streak).
const RAPIER_REACH := 3.1

## The smallest radius a blow, shot or blast can find a body at: tiny enemies (pups, hoppers) are
## still hit by a blow aimed at them. It only widens what blows reach, never the body itself.
const MIN_HIT_RADIUS := 0.6

## Archetype SPD (step 91, W6): a built-in speed bonus by weapon weight. Light +10%, medium +5%,
## heavy +0%. It scales the SPD stat's own two effects: swing / shot / wind-up speed (full bonus)
## and run speed (ARCHETYPE_MOVE_SHARE of it). It never touches the stat, gear or chips.
const ARCHETYPE_SPD := {
	"Twinblades": 0.10, "Rapier": 0.10, "Thin Axe": 0.10, "Gauntlets": 0.10, "Talons": 0.10, "Handcannon": 0.10, "Wand": 0.10,
	"Longblade": 0.05, "Spear": 0.05, "Honed Axe": 0.05, "Mace": 0.05, "Flail": 0.05, "Rifle": 0.05,
	"Scattergun": 0.05, "Burner": 0.05, "Breakers": 0.05,
	"Greatblade": 0.0, "Lance": 0.0, "Double-Head Axe": 0.0, "Warhammer": 0.0, "Launcher": 0.0, "Lobber": 0.0, "Staff": 0.0,
}
const ARCHETYPE_MOVE_SHARE := 0.5
## Light weapons also carry a passive dodge chance (WeaponDef.dodge_chance); the Rapier keeps its own,
## higher one (RAPIER_DODGE_BASE + per grade) instead of this.
const LIGHT_DODGE := 0.15


static func is_light(family: String) -> bool:
	return archetype_spd(family) >= 0.10


## The Fault's whole clock.
static func fault_time() -> float:
	return FAULT_BASE_TIME + FAULT_EXTRA_TIME * extra_bodies(&"fault")


## A regular enemy's damage share at `level` (REGULAR_DMG, then the late climb).
static func regular_dmg(level: int) -> float:
	var m: float = REGULAR_DMG_CLIMB[0][1]
	for i in range(1, REGULAR_DMG_CLIMB.size()):
		var a: Array = REGULAR_DMG_CLIMB[i - 1]
		var b: Array = REGULAR_DMG_CLIMB[i]
		if level > a[0]:
			m = lerpf(a[1], b[1], clampf(inverse_lerp(a[0], b[0], level), 0.0, 1.0))
	return REGULAR_DMG * m


static func archetype_spd(family: String) -> float:
	return float(ARCHETYPE_SPD.get(family, 0.0))


static func archetype_label(family: String) -> String:
	var b := archetype_spd(family)
	return "Light" if b >= 0.10 else ("Medium" if b >= 0.05 else "Heavy")


## --- Player feel (step 66) ---------------------------------------------------------------------
## Walking: m/s^2 toward the wanted velocity. Accel when speeding up, decel when letting go, and
## TURN_ACCEL when the stick points more than TURN_ANGLE_DEG away from where you are moving.
const MOVE_ACCEL := 55.0
const MOVE_DECEL := 70.0
const TURN_ACCEL := 110.0
const TURN_ANGLE_DEG := 120.0
## Step 278: on landing, the jump's extra air pace (JUMP_AIR_MULT) eases back to a run at this
## share per second instead of braking the frame you touch down.
const LAND_CARRY_EASE := 2.0
## Ground snap (m): how far down the body is held to the floor over slopes and small drops.
const FLOOR_SNAP := 0.35
## Facing: turn rate while moving (per second, frame-rate independent), and the angle past which a
## reversal whips the body round at FACE_REVERSE_TURN_SPEED.
const FACE_TURN_SPEED := 20.0
const FACE_REVERSE_SNAP_DEG := 150.0
const FACE_REVERSE_TURN_SPEED := 45.0   # step 278: past the snap angle, turn this fast (≈5 frames)
## Input buffer: a press this long before it is legal still counts (seconds).
const ATTACK_BUFFER := 0.18
const JUMP_BUFFER := 0.12
## Jump arc: letting go early multiplies the upward speed by JUMP_CUT; gravity is scaled by
## APEX_GRAVITY_MULT while |vy| < APEX_SPEED (a short hang); falling uses FALL_GRAVITY_MULT.
const JUMP_CUT := 0.5
const APEX_SPEED := 1.5
const APEX_GRAVITY_MULT := 0.55
const FALL_GRAVITY_MULT := 1.6
## Landing: a fall faster than LAND_MIN_SPEED (m/s) puffs dust and sounds; faster than
## LAND_DIP_SPEED also dips the camera by up to LAND_DIP_MAX metres (scaled by Screen shake).
const LAND_MIN_SPEED := 3.5
const LAND_DIP_SPEED := 9.0
const LAND_DIP_MAX := 0.28
const LAND_DIP_RECOVER := 9.0
## Camera: follow rate (per second, frame-rate independent), look-ahead distance in the move
## direction (m) and how fast it eases in and out.
const CAMERA_FOLLOW := 9.0
const CAMERA_LOOKAHEAD := 1.2
const CAMERA_LOOKAHEAD_EASE := 4.0
const CAMERA_LOOKAHEAD_SPEED := 6.0   # walking speed (m/s) at which the look-ahead is full
## Ambush and boss rooms pull the camera back to room size (longest side, m) x this, never closer
## than the Camera distance option. A dungeon can use its own factor (`DungeonBase.room_frame`).
const CAMERA_ROOM_FRAME := 1.05
## Blightroot Hollow's big rooms: ~15% less pull-back (playtest: "a LITTLE too much", Step 202).
const CAMERA_ROOM_FRAME_HOLLOW := 0.9
const CAMERA_ROOM_FRAME_LODE := 0.8     # the Lode Warden's hall: wide, but dark at its edges, so nothing is lost by standing closer
## Gamepad stick: radial deadzone, then a response curve (exponent > 1 = finer near the centre).
const PAD_DEADZONE := 0.18
const PAD_CURVE := 1.5
## Hand-made smoothing of the models between 60 Hz physics steps (Godot 4.3 has no 3D physics
## interpolation; it switches itself off on 4.4+). A jump of more than SNAP_DIST in one step is a
## teleport and snaps instead of sliding.
const VISUAL_SNAP_DIST := 3.0

## Enemies' attack and special cooldowns run down at this share of real time (<1 = more breathing room).
const ENEMY_CD_RATE := 0.75

## Charge attack: hold attack this long, then release.
const CHARGE_TIME := 0.6
const CHARGE_MULT := 2.2
## Statuses (GDD 03, GDD 17 A). Every entry has a duration (s), cut by the matching resistance
## ("res", an Enums.Element; NEUTRAL = none). Optional keys:
##   share     damage over time: this share of the hit that caused it, per second (per stack)
##   stacks    how many stacks it holds (1 = refresh only); own_timers: each stack times out alone
##   becomes   at full stacks it turns into this status (Chill -> Numb); jolt: at full stacks, a
##             stagger of this many seconds and the stacks reset (Shock)
##   move, attack_speed, dealt, taken: multipliers while it lasts; root: can't move
##   buff      an enemy buff (shown blue-rimmed on you, gold on them); never cleansed by a Purge
const STATUSES := {
	Enums.Status.BURN: {"duration": 3.0, "share": 0.25, "res": Enums.Element.FIRE},
	Enums.Status.BLEED: {"duration": 4.0, "share": 0.15, "res": Enums.Element.NEUTRAL},
	Enums.Status.POISON: {"duration": 6.0, "share": 0.10, "stacks": 3, "own_timers": true, "res": Enums.Element.DARK},
	Enums.Status.CHILL: {"duration": 4.0, "stacks": 3, "move": 0.7, "becomes": Enums.Status.NUMB, "res": Enums.Element.WATER},
	Enums.Status.NUMB: {"duration": 4.0, "attack_speed": 0.7, "res": Enums.Element.WATER},
	Enums.Status.SHOCK: {"duration": 5.0, "stacks": 3, "jolt": 0.5, "res": Enums.Element.THUNDER},
	Enums.Status.WEAKEN: {"duration": 6.0, "dealt": 0.8, "res": Enums.Element.NEUTRAL},
	Enums.Status.EXPOSED: {"duration": 5.0, "taken": 1.2, "res": Enums.Element.NEUTRAL},
	# Step 303: the Sunlens' Blind. An enemy so afflicted starts no new attack, special, bolt or blink and moves at 0.6.
	Enums.Status.BLIND: {"duration": 1.5, "move": 0.6, "res": Enums.Element.NEUTRAL},
	Enums.Status.BIND: {"duration": 1.5, "root": true, "res": Enums.Element.GROUND},
	Enums.Status.RALLIED: {"duration": 8.0, "attack_speed": 1.25, "move": 1.15, "buff": true, "res": Enums.Element.NEUTRAL},
	Enums.Status.FORTIFIED: {"duration": 8.0, "taken": 0.75, "buff": true, "res": Enums.Element.NEUTRAL},
	Enums.Status.HASTENED: {"duration": 8.0, "move": 1.3, "buff": true, "res": Enums.Element.NEUTRAL},
	# Step 234: left by the Sunder reaction only (no piece applies it); the duration is REACTIONS.sunder.secs.
	Enums.Status.SUNDERED: {"duration": 4.0, "taken": 1.3, "res": Enums.Element.NEUTRAL},
	# Step 404 (GDD 20): the Lantern Deep's dark. DeepHush builds, drains and clears it (DEEP_HUSH); this is the HUD's share.
	Enums.Status.HUSH: {"duration": 0.5, "stacks": 10, "res": Enums.Element.DARK},
}
## Step 404 (GDD 20), the Lantern Deep. The Hush: seconds of grace out of the light, stacks a second after it, the most
## stacks, the share of max HP a second each one drains, and stacks a second any light takes off.
const DEEP_HUSH := {"grace": 2.0, "rate": 1.0, "max": 10, "share": 0.008, "fade": 4.0}
const DEEP_HUSH_HELD := 0.5           # step 650: the Hush's strength once the lampstead is held: its drain, and how hard the screen closes
const DEEP_LEVELS := Vector2i(14, 60)   # the first depth's enemy levels: they follow yours
## Step 484: how wide a band the modes above Normal count for the Deep (as the regions' dungeons, 7 to 15). Its own 14-60 is that wide only so that
## Normal can follow you; counted whole it put depth 1 at level 155 on Nightmare, falling to 115 further down.
const DEEP_BAND := 15
const DEEP_SEAM_GLASS := [3, 6]         # deepglass from a seam by the road, and out in a dark pocket
const DEEP_TRIP_GLASS := 10             # for holding the lampstead
## Step 409, Marrow's trade. What each of an upgrade's five ranks costs in deepglass: the first is about one good trip.
const DEEP_PRICES := [50, 75, 105, 140, 180]
const DEEP_LAMP := Vector2(9.0, 1.0)    # the beetle's circle, and metres a rank
const DEEP_WARD := 0.1                  # share a rank takes off how fast the Hush builds
## What you throw: deepglass each, how many you carry, how many he gives you when you meet.
const DEEP_STOCK := {&"glowseed": {"price": 4, "carry": 3, "gift": 2}, &"blast_cap": {"price": 6, "carry": 2, "gift": 1}}
const DEEP_SEED := {"radius": 6.0, "burn": 25.0, "burn_rank": 3.0}
const DEEP_CAP := {"fuse": 1.1, "radius": 3.0, "radius_rank": 0.3, "power": 2.0, "power_rank": 0.3}   # power: x a weapon blow
const DEEP_THROW := Vector3(2.0, 7.0, 11.0)     # metres: nearest, straight ahead, farthest
const DEEP_THROW_GAP := 0.6                     # seconds between throws
## Step 413, the Deep Chart. Glowmoss a trip costs: `base`, one more every other depth, and `walk` for each held cave the
## beetle passes on the way. What the pack holds (and more a rank), what you start with, Marrow's price in deepglass,
## and what region 1 gives: a bloom, a Spire chest, and a Rare, Elite or Super Elite.
const DEEP_MOSS := {"base": 2, "walk": 1, "cap": 12, "cap_rank": 4, "most": 8, "start": 6, "price": 5, "bloom": 1, "chest": 2, "kill": [0, 1, 2, 3]}
## What a depth adds: Overload levels a depth, the share more every find of deepglass pays, a rich vein's multiplier, and
## what beating something big adds to the lampstead's glass.
const DEEP_DEPTH := {"overload": 0.5, "glass": 0.1, "vein": 1.5, "den": 15, "bad": 15, "colossus": 30}
## Step 422: a cave's hazards: this many, one more a stop, and this many more each depth into its biome.
const DEEP_HAZARDS := {"base": 3, "deeper": 1}
## Step 435 (GDD 20), the Lode Warden, on Specimen Zero's base row. HP x LW_HP_MULT, blows (LW_BLOWS) x LW_DMG_MULT. An opening takes
## x LW_OPEN_MULT and fills the gauge x LW_OPEN_GAUGE; the gauge is LW_BREAK_SHARE of its HP, x LW_BREAK_GROWTH a topple. A back lamp
## takes LW_LAMP_SHARE of its HP, in openings. Wearing the iron it takes x LW_IRON_TAKEN. LW_GAP: the quiet between moves by phase.
const LW_HP_MULT := 1.3      # depth 12 adds its own Overload (5) on top of both; 1.6 until step 667 gave the hall its hazards and the dark its price
const LW_DMG_MULT := 1.0
const LW_PHASE_MOVES := 3
const LW_OPEN_MULT := 1.5
const LW_OPEN_GAUGE := 2.0
const LW_BREAK_SHARE := 0.05
const LW_BREAK_GROWTH := 1.25
const LW_LAMP_SHARE := 0.035
const LW_IRON_TAKEN := 0.55
const LW_TOPPLE := 5.0
const LW_GAP := [1.4, 1.4, 1.15, 0.95]
const LW_WALK := 3.0
const LW_NEAR := 6.0
const LW_BLOWS := {"rush": 2.8, "rake": 1.8, "slam": 2.6, "iron": 1.6, "clap": 3.0, "throw": 2.4, "erupt": 2.8}
## The Rush: its lanes; how long a post holds it (LW_STUCK) and a wall (LW_SKID); how far off a post's middle it stops, and backs off after.
const LW_RUSH_TELL := 1.1
const LW_RUSH_NEXT_TELL := 0.8
const LW_RUSH_SPEED := 22.0
const LW_RUSH_WIDTH := 4.4
const LW_STUCK := 4.0
const LW_SKID := 1.0
const LW_POST_STAND := 3.6
const LW_BACK_OFF := 5.0
const LW_HANDS := 1.6                   # the slam's opening
const LW_FALLS := [3, 3, 5, 6]          # what the slam shakes down, by phase
## The Pull: the drag in m/s is x + y a lamp left on its back; the iron comes a piece every LW_PULL_STEP s; the ring round it lands
## as the drag ends (LW_PULL_TIME). LW_SPENT: how long it is open once it has thrown the iron off.
const LW_PULL := Vector2(2.2, 0.3)
const LW_PULL_FIRST := 0.7
const LW_PULL_STEP := 0.5
const LW_PULL_TIME := 4.2
const LW_PULL_RING := 6.0
const LW_PULL_NEAR := 3.4
const LW_IRON_TELL := 0.95
const LW_IRON_WIDTH := 2.0
const LW_SPENT := 3.0
## The Burrow: LW_DIVES times down, after you at LW_CHASE_SPEED for LW_CHASE s, up through a ring; LW_HALF_OUT if the last one missed.
const LW_DIVES := 2
const LW_DIVE := 0.8
const LW_CHASE := 2.2
const LW_CHASE_SPEED := 6.5
const LW_ERUPT_TELL := 1.0
const LW_ERUPT_RING := 4.4
const LW_UP := 0.7
const LW_HALF_OUT := 3.2
## Light, in metres: a post's circle, a lamp broken free (and how far it rolls), its own back (then with every lamp in the hall drunk),
## and the share of that which shows through the floor.
const LW_POST_LIGHT := 9.5
const LW_FREE_LIGHT := 3.6
const LW_FREE_ROLL := 5.0
const LW_BACK_LIGHT := [4.0, 3.0]     # lamplight, lights out: then it no longer reaches you where you stand to hit it (step 667; was 7.5)
const LW_UNDER_LIGHT := 0.7
## Step 667 (playtest 6 row B4; GDD 18 "The boss arena standard"): the hall's own hazards (LodeRoom), on a clock of their own. Shares are of max HP, as
## the floor hazards'. They run through openings, and at BOSS_TOPPLE_PACE in a topple. LW_ROOM_GAP: seconds between two, by phase; LW_ROOM_OPEN_GAP
## while it is open for LW_ROOM_LONG or more, the first LW_ROOM_OPEN_AT in. One waits while LW_ROOM_RED red marks are on you already.
const LW_ROOM_FIRST := 4.0
const LW_ROOM_GAP := [5.0, 5.0, 4.2, 3.8]
const LW_ROOM_OPEN_AT := 0.2
const LW_ROOM_OPEN_GAP := 2.4
const LW_ROOM_LONG := 2.5
const LW_ROOM_RED := 2
## Iron the lode drags over the floor, through where you stand: from `out` metres off its middle; `side`: the turn between two at once (degrees).
const LW_DRAG := {"tell": 1.0, "speed": 14.0, "out": 9.0, "width": 1.9, "share": 0.12, "side": 125.0}
## Ore carts on the hall's two rails. `into`: the share of ITS max HP one costs the Warden while it is open; that fills the gauge and hurts a lamp too.
const LW_CART := {"tell": 1.4, "speed": 17.0, "width": 2.3, "share": 0.18, "throw": 8.0, "into": 0.015}
## Phase 2 on, it goes for the lit posts: a red lane to the lamp, which it eats; open for LW_SNUFF_OPEN after.
const LW_SNUFF_TELL := 1.5
const LW_SNUFF_OPEN := 1.6
## What crawls in for the dark with a light on its back when a post dies (by phase), LW_BEARERS_MAX alive at once, LW_BEARER_RING m from you, with
## x LW_BEARER_HP. While no post burns more come whenever none is about and no dropped light has LW_DROP_LOW s left (LW_BEARERS_MORE), LW_BEARER_CD s after the last at the soonest.
const LW_BEARERS := [0, 0, 2, 2]
const LW_BEARERS_MORE := 1
const LW_BEARERS_MAX := 3
const LW_BEARER_KIND := "Gristlehop"
const LW_BEARER_HP := 0.12               # two or three blows: they are a lamp to win, not a fight
const LW_BEARER_DMG := 0.5
const LW_BEARER_RING := 6.0
const LW_BEARER_LIGHT := 1.5
const LW_BEARER_CD := 5.0
## The light one leaves where it falls: how wide, how long, and the last seconds it shrinks in.
const LW_DROP_LIGHT := 3.6
const LW_DROP_BURN := 16.0
const LW_DROP_FADE := 2.5
const LW_DROP_LOW := 3.0
const LW_BAIT := Vector2(4.0, 20.0)     # metres off at which a Rush goes for a fresh dropped light instead of you
## Step 474 (GDD 20), the Wickgulper, a mini-boss of two phases every tenth depth below the Gate. HP x WG_HP_MULT, blows x WG_DMG_MULT, on top of
## its depth's Overload. An opening takes x WG_OPEN_MULT and fills the gauge x WG_OPEN_GAUGE; the lure has WG_LURE_SHARE of its HP.
const WG_HP_MULT := 1.5
const WG_DMG_MULT := 1.0
const WG_PHASE_MOVES := 3
const WG_OPEN_MULT := 1.5
const WG_OPEN_GAUGE := 2.0
const WG_BREAK_SHARE := 0.09
const WG_BREAK_GROWTH := 1.25
const WG_LURE_SHARE := 0.1
const WG_TOPPLE := 5.0
const WG_GAP := [1.4, 1.3, 1.0]
const WG_WALK := 2.8
const WG_NEAR := 5.5
const WG_BLOWS := {"gulp": 2.7, "lunge": 2.6, "snap": 2.0, "lamp": 1.7}
## The Gulp and the Lunge: red lanes. WG_CHOKE: how long a light sticks in its throat (a thrown glowseed WG_SEED_MORE longer);
## WG_STUCK: how long its jaws hang in the wall if the Lunge caught nobody; WG_SHAKE: after either went wrong for it less badly.
const WG_GULP_TELL := 1.25
const WG_LUNGE_TELL := 1.0
const WG_LUNGE_NEXT := 0.8
const WG_SPEED := 19.0
const WG_WIDTH := 4.4
const WG_MOUTH := 2.8                   # metres from its middle to its open mouth
const WG_CHOKE := 3.6
const WG_SEED_MORE := 1.2
const WG_STUCK := 2.6
const WG_SHAKE := 0.8
const WG_FAKES := [0, 3, 5]             # false lamps a fling, by phase; WG_FAKES_BROKEN once its lure is gone
const WG_FAKES_BROKEN := 1
const WG_FAKE_RING := 2.7
## Its lair's glowcaps: their circle (m), and how long one takes to grow back once eaten; the light of what it swallowed shines through it.
const WG_CAP_LIGHT := 6.5
const WG_REGROW := 16.0
const WG_GUT_LIGHT := 5.0
## Its cave (step 679): how many of the lair's four hazards are awake, by phase; and s between two that strike beside it while it is open.
const WG_CAVE := [0, 2, 4]
const WG_CAVE_OPEN_REST := 0.5
const WG_CAVE_LONG := 2.0              # an opening shorter than this is left alone
## Step 441, the Drowned Gate. A carried flame burns `flame` s away from any lamp; its circle draws in from `most` to `least` m; a blow costs
## it `blow` s, and it warns with `low` s left. `lamp`: the circle of a gate lamp once it is lit; `doors`: the one round the doors with all
## three of theirs burning.
const DEEP_GATE := {"flame": 9.0, "most": 4.2, "least": 1.9, "blow": 1.5, "low": 3.0, "lamp": 8.0, "doors": 11.0}
## The view of the doors from the court: metres back, degrees down, and how near you must be for it.
const DEEP_GATE_VIEW := {"back": 25.0, "pitch": 36.0, "near": 19.0}
## Step 451 (GDD 20): fire's circle of safe light is this much wider than the flames (m); how long a blow keeps an enemy in sight out in the
## dark, and how long it takes to sink back into it or come out (s).
const DEEP_FIRE_REACH := 0.9
const DEEP_VEIL := {"hurt": 2.0, "in": 0.6, "out": 0.12}
## Step 676 (GDD 20 "Deep gear", DeepGear): the seven pieces found only down there. "v" is what the perk does anywhere, kept under what a rolled
## perk gives; the rest is its use in the Deep. DEEP_GEAR_LIGHT caps the relief: light made by this gear holds the Hush off for `lent` s,
## then gutters until a real lamp has given it all back, `repay` s for every second you stand in one.
const DEEP_GEAR := {
	&"deep_afterglow": {"v": 0.08, "buff": 3.0, "radius": 4.0, "secs": 5.0},
	&"deep_embrace": {"v": 0.05, "stack": 0.025},
	&"deep_lamplighter": {"v": 0.04, "within": 4.0, "reach": 1.5},
	&"deep_tithe": {"v": 0.25, "hush": 0.6, "cap": 0.10, "after": 1.5},
	&"deep_lampwake": {"v": 0.08, "buff": 3.0, "radius": 2.5, "secs": 6.0},
	&"deep_brand": {"v": 0.06, "dark": 0.20, "secs": 6.0},
	&"deep_tracer": {"v": 0.06, "dark": 0.12, "beyond": 8.0, "radius": 3.0, "secs": 4.0},
}
const DEEP_GEAR_LIGHT := {"lent": 4.0, "repay": 1.0}      # owner, step 681: 4 s (was 8), still 4 s in a lamp to win it back
## Odds by source, +`depth` of themselves a depth (at most x `depth_max`). The lampstead's chest adds `dry` for each held trip without a piece and is
## certain on the `sure`-th. `fresh`: how much likelier a piece you own none of is. A Lode Warden fight rolls for one light bearer only.
const DEEP_GEAR_DROP := {"odds": {&"stead": 0.15, &"cache": 0.06, &"elite": 0.02, &"super": 0.05, &"colossus": 0.5, &"warden": 0.5, &"bearer": 0.1},
	"depth": 0.05, "depth_max": 2.0, "dry": 0.10, "sure": 5, "fresh": 3}
## Step 735 (BossMythics, docs/PLAN-boss-mythics.md): the boss Mythics' powers. Shares are of the blow that set it off unless the text says HP or
## STR. `most`: how many you can have out; the oldest makes room. First estimates: row BM3 measures them.
const BOSS_MYTHIC := {
	&"bm_ninth_wave": {"need": 9, "parry": 3, "v": 1.5, "radius": 8.0, "ward": 0.02, "cap": 0.10},
	&"bm_breakwater": {"v": 0.30, "radius": 4.0, "secs": 3.0},                             # v: share of STR for each 1% of your HP the ward was worth
	&"bm_three_wells": {"v": 0.45, "radius": 1.6, "secs": 10.0, "most": 3},
	&"bm_safe_tiles": {"v": 0.90, "radius": 1.1, "secs": 6.0, "most": 3, "out": 2.2},       # out: how far from you they light
	&"bm_high_dry": {"v": 0.15, "radius": 3.0, "secs": 6.0, "most": 2, "every": 5},
	&"bm_spout_brood": {"v": 0.25, "burst": 0.90, "radius": 3.0, "secs": 10.0, "most": 3, "reach": 14.0, "gap": 2.5, "first": 0.6},
	# Step 742: the Gloam Matriarch's and Specimen Zero's.
	&"bm_borrowed_sac": {"need": 8, "over": 0.10, "v": 0.40, "radius": 5.0},                 # over: the share of your HP a blow must be worth
	&"bm_lily_pads": {"v": 0.30, "radius": 2.2, "secs": 6.0, "most": 2},
	&"bm_egg_clutch": {"v": 0.35, "radius": 2.5, "secs": 12.0, "most": 4},
	&"bm_lash": {"v": 0.35, "reach": 9.0, "width": 1.4, "secs": 3.0, "hit": 0.5, "stand": 1.2},   # stand: how far from its body you end up
	&"bm_venom_weave": {"v": 0.80, "drops": 12},                                             # v: a drop's share of the whole shot; one an enemy a ring
	&"bm_spreading_gloom": {"rates": [0.10, 0.22, 0.35, 0.50], "radius": 2.0, "secs": 8.0, "most": 4},   # of the finisher, a second, by pools joined
	&"bm_red_heat": {"need": 5, "v": 0.20, "taken": 0.15, "secs": 6.0, "radius": 4.0, "vent": 1.0},
	&"bm_locked_on": {"v": 0.40, "lock": 0.6, "most": 3, "secs": 8.0},
	&"bm_left_in": {"v": 0.20, "secs": 6.0, "radius": 3.0},
	&"bm_prisms": {"v": 0.40, "lone": 0.35, "secs": 10.0, "most": 2, "radius": 1.2, "reach": 12.0},
	&"bm_sweep": {"v": 0.30, "hold": 1.5, "reach": 9.0, "width": 1.0, "turn": 100.0, "vent": 1.0, "radius": 4.0, "scald": 1.0},
	&"bm_off_leash": {"v": 0.03, "cap": 0.30, "gap": 2.0, "radius": 2.0, "secs": 5.0, "most": 2, "puddle": 0.15},
}
const BOSS_MYTHIC_SHOT := 5   # a gun has no finisher: every 5th shot is its big blow
## The odds a boss's kill drops one, by Enums.Mode: x `part` with its breakable part broken, +`miss` for each miss on that boss, the whole
## x `fault` for a Fault's Warden. `mark`: how many times likelier the piece you marked is than each other.
const BOSS_MYTHIC_DROP := {"chance": [0.0, 0.03, 0.05, 0.08], "part": 1.5, "miss": 0.01, "fault": 0.5, "mark": 5}
const BOSS_MYTHIC_OMEGA := 5   # step 741: the Overload level whose boss raises its own pieces to Omega (below it, each mode's MODE_TOP_GRADE)
const DEEP_LOST_KEEP := 0.5             # share of the trip's deepglass kept when you fall or leave early
## Resistance shortens a status like it cuts damage (DamageCalc.elem_mult), within these bounds.
## Step 150 (Builds B2, GDD 22): the default status every weapon family applies, as [status, chance per
## hit, on_crit_only]. Low on purpose: gear, chips and tree nodes raise it later. Read by
## SliceContent.weapon(); the weapon page and the Compendium show it.
const FAMILY_STATUS := {
	"Longblade": [Enums.Status.BLEED, 0.08, false], "Twinblades": [Enums.Status.POISON, 0.06, false],
	"Greatblade": [Enums.Status.WEAKEN, 0.08, false],
	"Double-Head Axe": [Enums.Status.WEAKEN, 0.08, false], "Honed Axe": [Enums.Status.BLEED, 0.25, false],
	"Thin Axe": [Enums.Status.EXPOSED, 0.08, false],
	"Spear": [Enums.Status.BLEED, 0.08, false], "Rapier": [Enums.Status.EXPOSED, 0.35, true],
	"Lance": [Enums.Status.SHOCK, 0.06, false],
	"Warhammer": [Enums.Status.WEAKEN, 0.10, false], "Mace": [Enums.Status.EXPOSED, 0.08, false],
	"Flail": [Enums.Status.BLEED, 0.08, false],
	"Handcannon": [Enums.Status.EXPOSED, 0.08, false], "Rifle": [Enums.Status.EXPOSED, 0.25, true],
	"Scattergun": [Enums.Status.BLEED, 0.05, false],
	"Launcher": [Enums.Status.WEAKEN, 0.08, false], "Lobber": [Enums.Status.POISON, 0.08, false],
	"Burner": [Enums.Status.BURN, 0.30, false],
	"Gauntlets": [Enums.Status.WEAKEN, 0.08, false], "Talons": [Enums.Status.BLEED, 0.15, false],
	"Breakers": [Enums.Status.EXPOSED, 0.08, false],
	"Staff": [Enums.Status.WEAKEN, 0.08, false], "Wand": [Enums.Status.SHOCK, 0.05, false],   # step 542
}
## Step 154 (Builds B4): weapon mastery perks unlock at these tech levels of the weapon's type (GDD 22). An Epic
## or better drop has this chance to carry a second mastery slot.
const MASTERY_TECH := [150, 400, 800, 1300]
const MASTERY_SECOND_CHANCE := 0.12
## Element infusion: a weapon's hit element applies this status, at this chance per hit.
const ELEMENT_STATUS := {
	Enums.Element.FIRE: Enums.Status.BURN, Enums.Element.WATER: Enums.Status.CHILL,
	Enums.Element.THUNDER: Enums.Status.SHOCK, Enums.Element.DARK: Enums.Status.POISON,
	Enums.Element.GROUND: Enums.Status.WEAKEN,
}
const ELEMENT_STATUS_CHANCE := 0.20
## Reactions (GDD 22): the damage is a multiple of the hit that set it off (or of STR when the
## trigger had no hit). `cd` is the per-enemy seconds before it can react again. Control parts
## (stagger, Numb) skip bosses and mini-bosses; their damage still lands and fills the break gauge.
const REACTION_CD := 3.0
const REACTION_STR_BASIS := 1.5      # damage basis = STR x this when no hit damage came with the status
## Step 285 (playtest 3, R1): every reaction also bursts on the enemies near its target: `REACTION_BURST_SHARE` of
## its damage to each enemy within `REACTION_BURST_RADIUS` that the reaction did not already hit, plus its control
## part where it has one (Sunder staggers, Conduct Numbs; bosses take the damage only). The burst never applies a
## status that could react (no chains).
const REACTION_BURST_RADIUS := 4.0
const REACTION_BURST_SHARE := 0.5
const REACTIONS := {
	# Step 234: `leaves` is the status a reaction puts on (never one of its own pair, so it can't re-fire alone):
	# Shatter cracks the target open (Exposed), Overload scorches everything in the blast (Weaken).
	&"shatter": {"mult": 2.5, "splash": 0.5, "radius": 2.5, "leaves": Enums.Status.EXPOSED},
	&"conduct": {"mult": 1.2, "radius": 6.0, "numb": 4.0},
	&"blight": {"mult": 0.8, "radius": 3.0},
	&"sunder": {"mult": 1.0, "stagger": 1.2, "secs": 4.0, "leaves": Enums.Status.SUNDERED},   # +30% taken: STATUSES
	&"arc_bleed": {"mult": 0.8, "jumps": 2, "radius": 5.0},
	# Step 219 (plan row R3-04): Shock + Burn. Robots in the blast also lose a plate and short-circuit for twice as long.
	&"overload": {"mult": 1.0, "splash": 0.7, "radius": 3.0, "plates": 1, "stun_mult": 2.0,
		"leaves": Enums.Status.WEAKEN},
	# Step 597: the other fifteen pairs. `payout`: the target also takes, at once, all the damage its two statuses still had
	# to deal, each for its normal length at most (Reactions.owed_dot). `secs`: how long the Numb, Bind or Blind it leaves lasts (never on a boss).
	&"cauterize": {"mult": 0.6, "payout": true, "leaves": Enums.Status.WEAKEN},
	&"slag": {"mult": 1.0, "splash": 0.7, "radius": 3.0, "leaves": Enums.Status.EXPOSED},
	&"immolate": {"mult": 2.2, "leaves": Enums.Status.WEAKEN},
	&"black_ice": {"mult": 0.8, "jumps": 3, "radius": 5.0, "secs": 4.0, "leaves": Enums.Status.NUMB},
	&"frostbite": {"mult": 0.8, "payout": true, "secs": 1.5, "leaves": Enums.Status.BIND},
	&"deep_freeze": {"mult": 1.0, "radius": 3.0, "secs": 4.0, "leaves": Enums.Status.NUMB},
	&"brittle": {"mult": 1.6, "staggered": 1.5, "leaves": Enums.Status.BLEED},   # staggered: x this on a reeling enemy
	&"neurotoxin": {"mult": 0.9, "secs": 1.5, "leaves": Enums.Status.BLIND},
	&"short_out": {"mult": 0.9, "stagger": 1.0, "leaves": Enums.Status.EXPOSED},
	&"lightning_rod": {"mult": 1.4, "splash": 0.7, "jumps": 2, "radius": 6.0, "leaves": Enums.Status.WEAKEN},
	&"septic": {"mult": 0.5, "payout": true, "jumps": 2, "radius": 5.0, "leaves": Enums.Status.WEAKEN},
	&"wither": {"mult": 0.6},
	&"blister": {"mult": 1.0, "splash": 0.7, "radius": 3.0, "plates": 1, "leaves": Enums.Status.WEAKEN},
	# heal: this share of what it took from the target, at most heal_cap of your max HP.
	&"exsanguinate": {"mult": 1.0, "heal": 0.2, "heal_cap": 0.05, "leaves": Enums.Status.EXPOSED},
	&"rupture": {"mult": 1.6, "radius": 3.0},
}

## Step 219 (plan row R3-04, docs/PLAN-region3.md "Danger and builds"): the robot and experiment family rules.
## Plates: a robot's plate HP is a share of its max HP, split into `plates` equal plates (a profile may set
## its own `plates`); while any stand it takes `plate_taken` of every direct hit and the hit chips the plates
## (Blunt and Crush x `plate_weak`). Exposed ignores them; Sunder strips them; Overload breaks one.
const ROBOT := {
	"plate_share": 0.30, "plates": 3, "plate_taken": 0.6, "plate_weak": 2.0,
	"dot_duration": 0.5,          # Poison and Bleed last this share as long on a robot
	"short_circuit": 1.5,         # seconds stunned when Shock reaches full stacks (bosses: break gauge instead)
	"wreck_secs": 6.0, "reboot_hp": 0.5, "reboot_range": 10.0, "max_reboots": 2,
}
const EXPERIMENT_BURN_MULT := 1.5   # Burn lasts this much longer on an experiment (grafted tissue)

const STATUS_RES_MIN := 0.35
const STATUS_RES_MAX := 1.5
## MP regen: % of max MP per second once you haven't been hit for this long.
const MP_REGEN_PER_SEC := 0.02
const MP_REGEN_DELAY := 4.0
## Step 155 (Builds B8): utility spells granted by gear.
const SPELL_GUARD_UP := 0.25          # +DEF share
const SPELL_QUICKSTEP := 0.20         # +SPD share (run and swing)
const SPELL_BUFF_SECS := 20.0
const SPELL_SNARE_SECS := 2.0
const SPELL_SNARE_RADIUS := 3.0
## Step 512 (docs/PLAN-new-forms.md section 9): a spell is a blow. Damage = (WIS + share x weapon ATK) x SPELL_MULT x Cast tech x Focus, against SPI.
## The share of the held weapon's ATK: any weapon / a casting weapon (Cast type: the staff and wand of rows SP5 and SP6).
const SPELL_ATK_SHARE := 1.0
const SPELL_ATK_SHARE_WAND := 1.2   # step 543: it casts nearly twice as often as a staff; at 2 it was far ahead from Very Hard on
const SPELL_ATK_SHARE_CAST := 2.0   # the staff. 4 until step 528 measured the staff: its spells crit like the weapon too, and that is worth as much
const SPELL_MULT := {&"ember_bolt": 2.4, &"flare_burst": 3.7, &"inferno_pillar": 4.0, &"frost_breath": 1.2,
	&"maelstrom": 1.6, &"rot_cloud": 1.0, &"chain_spark": 2.6, &"falling_star": 6.5}   # step 548
## MP cost as a share of the form's own MP at your level, before gear and trees, so a cast costs the same part of you all game and extra MP
## always buys more casts.
const SPELL_MP := {&"ember_bolt": 0.14, &"flare_burst": 0.22, &"inferno_pillar": 0.40, &"minor_mend": 0.35, &"guard_up": 0.25, &"quickstep": 0.22, &"root_snare": 0.28,
	&"purge": 0.20, &"frost_breath": 0.16,
	&"maelstrom": 0.22, &"rot_cloud": 0.26, &"chain_spark": 0.20, &"falling_star": 0.42, &"stoneward": 0.30, &"war_chant": 0.30, &"mending_ring": 0.40, &"dread_howl": 0.25}
const FROST_CHILL_SECS := 6.0          # step 549, Frost Breath: its Chill outlasts its 4 s cooldown, so casts in a row build to Numb
## Step 548, the learned spells (GDD 05). A spell that seeks an enemy looks this many degrees to either side of where you face or aim.
const SPELL_SEEK_DEG := 35.0
const CHAIN_TARGETS := 4               # Chain Spark: enemies in all (two more when charged) ...
const CHAIN_FALLOFF := 0.8             # ... each hit for this share of the one before
const ROT_TICK := 1.0                  # Rot Cloud: a Poison stack this often on what stays in it
const STAR_FALL_SECS := 1.0            # Falling Star: from the cast to the ground
const SPELL_WAR_CHANT := 0.15          # weapon and spell damage, added to your other bonuses
const WARD_OF_MEND := 1.25             # Stoneward: the barrier, in Minor Mends (before healing bonuses)
const RING_OF_MEND := 1.3              # Mending Ring: what standing in it to the end heals, in Minor Mends
const PACE_SWING := 0.5   # step 539: the swing (s) at which a "by_pace" reward pays in full; quicker weapons pay by their swing's share of it
const PILLAR_COUNT := 7                # step 539, Inferno Pillar: how many rise along the line ...
const PILLAR_GAP := 0.05               # ... and the seconds between them
## A weapon hit that lands gives MP back: this share of the form's MP for each second since the last one that paid, up to MP_HIT_MAX_SECS. By
## time, so fast weapons, pellets and wide swings through a pack all earn the same.
const MP_PER_HIT_SEC := 0.025
const MP_HIT_MAX_SECS := 1.5
const RIM_EVERY_N := 4                 # step 536, Kindled Rim: every 4th weapon hit (not the finisher: a staff's held spell restarts the combo) ...
const RIM_SPELL_BONUS := 0.25          # ... readies the next damaging spell
const ANSWER_HIT_BONUS := 0.6          # step 536, Answering Star: a damaging spell readies the next weapon hit
const CAST_RELIC_SECS := 6.0           # how long either waits
const BLOOD_CAST_HP := 0.5             # step 538, Blood Ink: a spell short of a tenth of your form's MP takes a tenth x this of your max HP
## Step 535: the wand. The star that ends its combo gives this share of the form's MP back when it lands. A full hold throws WAND_VOLLEY bolts,
## shared among the enemies within WAND_VOLLEY_ARC degrees in front (all at the one, if there is one), each this share of a charged blow.
const WAND_STAR_MP := 0.02
const WAND_VOLLEY := 5
const WAND_VOLLEY_ARC := 110.0
const WAND_VOLLEY_POWER := 0.34
## Step 528: a spell let go from a full hold of the staff: damage, a burst's or cone's reach, a bolt's size (hit radius, m).
const CHARGED_SPELL_MULT := 1.8
const CHARGED_SPELL_REACH := 1.35
const CHARGED_BOLT_SIZE := 0.55
## Effects that refill MP when you cast or when the spell hits (Spark Well, Ebb and flow) give back at most this share of what that cast cost.
const SPELL_REFUND_CAP := 0.5
## Step 259: Minor Mend heals (power + WIS × MEND_WIS) × cast tech × (1 + Focus). The flat part is kept small
## (about a third of max HP at Lv 1) so cast tech and Focus chips are what make it a big heal.
const SPELL_MEND_POWER := 5.0
const SPELL_MEND_HP := 0.06   # step 512: plus this share of max HP, so a heal keeps its worth late, as its cost does
const SPELL_MEND_WIS := 0.6
const SPELL_MEND_COOLDOWN := 5.0
## Chance a dropped armor piece rolls a spell, by family (a Sage Board is the home of spells).
const SPELL_GRANT_CHANCE := {"Sage Board": 0.5, "Bark Plate": 0.12, "Tide Mail": 0.12, "Scout Board": 0.12,
	"Cinder Coat": 0.08, "Bulwark Board": 0.12,
	"Storm Harness": 0.12,
	"Gloam Shroud": 0.12,
	"Catalyst Board": 0.12,
	"Siege Board": 0.12,
	"Longsight Board": 0.12,
}

# --- Levels (GDD 02) -----------------------------------------------------------
const LEVEL_CAP := 99
const XP_BASE := 50.0
const XP_EXP := 1.6

# --- Weapons & tech (GDD 04) -----------------------------------------------------
const TECH_CAP := 3000.0
## 0.22 (was 1.2, 3.0, 2.25). Step 195, playtest 2: "almost 1200 blast after the second region". On the curve below, the same
## hits give 1200 tech at 1.2 and about 400 at 0.22 (the gain integral is 5.6x smaller at 400 than at 1200).
## Step 373 (owner, after a Normal clear at about 530 tech): 0.22 -> 0.24, a little faster everywhere.
const TECH_PER_HIT := 0.24
## Step 501: a family's tech per hit is scaled so a second of swinging earns about what a Longblade's does
## (TechProgress.speed_factor). The top is under the slowest guns' due, as heavy blows often hit several enemies.
const TECH_SPEED_MIN := 0.5
const TECH_SPEED_MAX := 1.5
## Steps 373-374 (owner): hits on higher-level enemies raise a weapon's tech faster while it is under Delta's requirement
## (TECH_LATE_BELOW). Weapon types only, not Cast. [enemy level it must be over, factor], lowest first; the last band
## reached counts. Lv 41+ is the Aetherworks. Step 487 (owner): Lv 54+ is the Skyreach (its floor on Normal; the Aetherworks
## ends at 53), x4 so Delta (800) opens near the end of it, just before Hard starts dropping Delta (was early Hard).
const TECH_LATE_BANDS := [[40, 1.65], [53, 4.0]]
const TECH_LATE_BELOW := 800.0
const SPECIALTY_MULT := 2.0
const BLOCKED_TECH_MULT := 0.5
## Catch-up tech (B12, GDD 04): a weapon type whose tech is below CATCHUP_FRACTION of your best
## type's tech gains CATCHUP_TECH_MULT times as much per hit, until it reaches that fraction.
## The best type itself never gets it, and Cast is not a weapon type for this.
const CATCHUP_TECH_MULT := 1.5
const CATCHUP_FRACTION := 0.5
## Step 293 (owner's call): harder modes raise tech faster. Every tech gain is multiplied by this,
## one value per Enums.Mode (on top of the enemy-level factor the mode's level lead already gives).
const MODE_TECH_MULT := [1.0, 1.15, 1.3, 1.5]
const GRADE_TECH_REQ := [0, 150, 400, 800, 1300, 1900, 2600]
const GRADE_BASE_ATK := [20, 45, 85, 140, 210, 300, 420]
## Melee weapons hit this much harder than ranged ones: they trade blows at arm's length (GDD 04).
const MELEE_ATK_BONUS := 1.08
## Every player weapon hit's damage is scaled by this (applied once, in PlayerController.weapon_strike;
## 0.85 = -15%, user play-test, Dec 2026). Enemy HP/damage, spells, dismantle and Prime are untouched.
const WEAPON_DAMAGE_MULT := 0.85
## [max player level for this band, factor]
const TECH_LEVEL_BANDS := [[20, 1.0], [40, 0.66], [60, 0.40], [999, 0.25]]
const TECH_ENEMY_LV_STEP := 0.05
const TECH_ENEMY_LV_MIN := 0.25
const TECH_ENEMY_LV_MAX := 1.5
## Tech curve: the higher a weapon type's tech, the less each hit adds.
## curve_factor = (1 + tech / TECH_CURVE_K) ^ -TECH_CURVE_EXP
const TECH_CURVE_K := 400.0
const TECH_CURVE_EXP := 1.2

# --- Prime weapons (GDD 04) -------------------------------------------------------
const PRIME_CHANCE := [0.005, 0.015, 0.03, 0.05]          # by Mode
const PRIME_ATK_BONUS := 0.15
const PRIME_ATK_PER_LEVEL := 0.06
const PRIME_MAX_LEVEL := 10
## Step 706: a level costs Weapon Parts (10, 30, 58 .. 398: 1,735 to +10; a tenth of the old fodder points), nothing of its family.
const WEAPON_PARTS := &"weapon_parts"
const PRIME_PARTS_BASE := 10.0
const PRIME_PARTS_EXP := 1.6
const PRIME_MATERIAL_LEVELS := [3, 6, 8, 10]
const PRIME_EFFECT_LEVELS := [3, 6, 10]
const PRIME_MATERIAL := &"prime_heart"        # every main boss's (step 706; seven cores before)
const PRIME_IMPRINT_HEARTS := 1         # Prime Hearts to move a Prime onto another weapon of its type (step 420)
## The share of the Weapon Parts put into a Prime that comes back when it is dismantled or shatters; its Hearts all do.
const PRIME_REFUND := 0.25
const MOON_SEAL := &"moon_seal"               # the Lunarch's (step 330, R4-18): its seal, kept for the citadel door
const SUN_SEAL := &"sun_seal"                 # the Solarch's (step 336, R4-25): its seal, kept for the citadel door
const STAR_SEAL := &"star_seal"               # the Astrarch's (step 336): its seal, kept for the citadel door
const PRIME_SWITCH_FEE := [400, 1000, 2500]   # step 160 (B9): gold to switch the +3 / +6 / +10 effect (the first pick is free)

# --- Ways to work toward a build (step 165, Builds B10; GDD 06, GDD 22 Crafting and targeting) ---
## Forge reroll: ONE perk or ONE affix changes, the rest of the item is locked. Pay Sapstones by the
## item's grade (SAPSTONE_COST, one price for a reroll and a stir) plus gold.
## Every reroll on the same item costs REROLL_STEP more (a share of the base, so it climbs 1.0x, 1.5x, 2.0x ...).
const REROLL_GOLD := [150, 300, 600, 1000, 1600, 2400, 3500]     # by grade, the first reroll of an item
const SAPSTONE_COST := [1, 3, 9]                                  # Alpha, Beta, Gamma and up
const REROLL_STEP := 0.5
const REROLL_MAX_MULT := 5.0                                      # the price stops climbing here
## Targeted goal chest: rolls gear of at least this rarity inside the chosen theme.
const TARGET_CHEST_MIN_RARITY := Enums.Rarity.RARE
## Rotating themed vendor (the Curio Trader): stock size, premium over the normal price, Rare+ only.
const CURIO_STOCK := 4
# --- Masterwork and Forge stock (step 205, grind pass; GDD 06, GDD 22 Economy targets) -------------
## +1..+10 on any piece of gear: each level adds this share to the piece's own ATK or armor stats (a full +10 is +20%,
## well under one grade step). Level L -> L+1 costs PRICE_[grade] x SHARE x GROWTH^L gold (a Gamma piece to +10 about
## 82,000: 2-3 Hard clears; Alpha +1..+3 a few hundred). Gold alone since step 706.
## Never part of buy, sell or dismantle prices (no gold loop); lost with the piece, but a Prime Imprint can carry it over.
const MASTERWORK_MAX := 10
const MASTERWORK_PER_LEVEL := 0.02
const MASTERWORK_GOLD_SHARE := 0.6
const MASTERWORK_GOLD_GROWTH := 1.5
## The Forge sells Sapstones, dear enough not to replace the Gate Siege. Never Weapon Parts (step 706): gold would buy Prime levels.
const FORGE_SAPSTONE_PRICE := 1500
# --- Boss uniques (step 206, grind pass; GDD 06 Relics, GDD 07) -------------------------------------
## The chance a boss's kill drops one of its uniques you don't have yet, by Enums.Mode; mini-bosses x MINI_MULT.
## Each miss on that boss adds PITY (reset when one drops); none roll once a boss's uniques are all found.
## Hard Leviathan: 10%, about 6 clears for the first on average, ~15 for both.
const BOSS_UNIQUE_CHANCE := [0.06, 0.10, 0.14, 0.18]
## Blightseeds (GDD 11; step 340, R4-24; BlightSeeds): per-boss kill chance by Enums.Mode (Normal never), for bosses of
## SEED_MIN_LEVEL or more. Overload adds 0.25% per level, capped at SEED_CAP (it is not a mode; BlightSeeds.chance takes its level).
const SEED_CHANCE := [0.0, 0.06, 0.10, 0.10]
const SEED_MIN_LEVEL := 50
const SEED_OVERLOAD_STEP := 0.0025
const SEED_CAP := 0.25
## Step 405 (docs/PLAN-top-tier.md; Ascension): full corruption, one Blightseed a try. Only ascend and shatter end it, so
## the odds in the end are 67 / 33, and 80 / 20 for a Prime +10.
const ASCEND_ODDS := {"ascend": 0.20, "reforge": 0.25, "twist": 0.25, "none": 0.20, "shatter": 0.10}
const ASCEND_ODDS_PRIME := {"ascend": 0.20, "reforge": 0.25, "twist": 0.25, "none": 0.25, "shatter": 0.05}
const ASCEND_MIN_RARITY := Enums.Rarity.EPIC   # two affixes at least, so a reforge or twist has something to move
const TWIST_UP := 1.3
const TWIST_DOWN := 0.7
const SEED_TRADE := 3                          # seeds given for one of your choice
## Implicits (Implicits): epithet, slot, `v` = the numbers that scale with strength, `text` with {0} {1} for them.
## "prime": only an Ascend on a Prime +10 rolls it. A Mythic drop's unique is one of the others at UNIQUE_STRENGTH.
const UNIQUE_STRENGTH := 0.5
const AWAKENED_EVERY_N := 3
const IMPLICITS := {
	&"stormcaller": {"name": "the Stormcaller", "slot": "weapon", "v": [0.60], "text": "Every 5th hit arcs to 2 more enemies for {0} of its damage."},
	&"bloodletter": {"name": "the Bloodletter", "slot": "weapon", "v": [1.0, 0.30], "text": "Crits have a {0} chance to Bleed, and your Bleed deals +{1} damage."},
	&"unbroken": {"name": "the Unbroken", "slot": "weapon", "v": [0.12], "text": "Hit while below 35% HP: 35% chance of a ward worth {0} of your HP."},
	&"quaking": {"name": "the Quaking", "slot": "weapon", "v": [0.50, 0.50], "text": "Finishers send out a shockwave for {0} of their damage, with a {1} chance to Numb."},
	&"hungering": {"name": "the Hungering", "slot": "weapon", "v": [0.03], "text": "Kills heal {0} of your HP."},
	&"swift": {"name": "the Swift", "slot": "weapon", "v": [1.0], "text": "Finishers have a {0} chance to make you Hastened for 3 s."},
	&"echoing": {"name": "the Echoing", "slot": "weapon", "v": [0.35], "text": "Crits strike again for {0} of their damage."},
	&"piercing": {"name": "the Piercing", "slot": "weapon", "v": [0.15], "text": "+{0} damage to Exposed enemies."},
	&"searing": {"name": "the Searing", "slot": "weapon", "v": [0.10, 1.0], "text": "Hits have a {0} chance to Burn. Finishers have a {1} chance to set off the Burn that is left."},
	&"unmoved": {"name": "the Unmoved", "slot": "armor", "v": [0.20], "text": "Your guard takes {0} more off a blow."},
	&"thorned": {"name": "the Thorned", "slot": "armor", "v": [0.25], "text": "Attackers take back {0} of the damage they deal you."},
	&"wakeful": {"name": "the Wakeful", "slot": "armor", "v": [0.05], "text": "A parry gives {0} of your MP."},
	&"sheltered": {"name": "the Sheltered", "slot": "armor", "v": [0.10], "text": "Using a disk wards you for {0} of your HP."},
	&"overfull": {"name": "the Overfull", "slot": "weapon", "prime": true, "text": "One more chip slot, past the usual limit."},
	&"awakened": {"name": "the Awakened", "slot": "weapon", "prime": true, "text": "Prime effects that fire every 4th attack fire every 3rd."},
}
const BOSS_UNIQUE_MINI_MULT := 0.5
const BOSS_UNIQUE_PITY := 0.02
const CURIO_PREMIUM := 2.5
const CURIO_EPIC_CHANCE := 0.25
const PRIME_EVERY_N := 4                      # +3 / +10 effects fire on every 4th attack
const PRIME_WAVE_POWER := 0.8                 # Slash wave, × the hit's multiplier
const PRIME_WAVE_AGAIN := 0.25                # step 727: what the +10's other waves do to an enemy one of the three has hit
const PRIME_SPLIT := 3                        # +10 of a gun: that shot fires three rounds (PrimeUpgrade.rounds)
const PRIME_RIFLE_POWER := 1.6                # Rifle +3: its rounds all pierce, so its 4th shot hits harder instead (step 727)
## Prime slash wave size by family: [range m, hit half-width m, drawn size x]. Greatblade is the biggest.
const PRIME_WAVE_SIZE := {"Longblade": [12.0, 0.9, 1.6], "Greatblade": [15.0, 1.4, 2.4]}
const PRIME_WAVE_SIZE_DEFAULT := [11.0, 0.8, 1.4]
const PRIME_QUAKE_POWER := [0.6, 1.0]         # Blunt shockwave at +3 / +10
const PRIME_QUAKE_RADIUS := [3.5, 5.0]
const PRIME_CRIT_DMG := 0.4                   # +6: +40% crit damage (20% until step 727: 1-3% more damage, a tier nobody felt)
const PRIME_SPIKE_RANGE := [12.0, 18.0]       # Pierce spike at +3 / +10
const PRIME_SPIKE_POWER := [0.8, 1.2]
const PRIME_AFTERSHOCK_RADIUS := [3.0, 4.5]   # Crush aftershock where the head landed
const PRIME_AFTERSHOCK_DELAY := 0.25
const PRIME_BLAST_GROWTH := 1.6               # Blast: the 4th round bursts 60% wider
const PRIME_PALM_RANGE := [5.0, 7.5]          # Force palm: a cone thrown ahead
const PRIME_PALM_ARC := 70.0
const PRIME_STAR_RADIUS := [2.2, 3.2]        # Cast (step 536): the star called down on the blow's target; PRIME_QUAKE_POWER
const PRIME_STAR_DELAY := 0.3
# Combo finishers (every melee family's last hit): an extra effect by weapon type, × the hit's multiplier.
const FINISH_QUAKE_POWER := 0.7               # Blunt/Crush: ground quake around where the blow lands
const FINISH_QUAKE_RADIUS := 3.8
const FINISH_QUAKE_DELAY := 0.12
const FINISH_WAVE_POWER := 0.8                # Slash: a crescent wave flies on
## Slash finisher wave by family at scale 1.0 (the W5 finisher scale multiplies it): [range m, hit half-width m].
const FINISH_WAVE_SIZE := {"Longblade": [9.0, 0.7], "Greatblade": [12.0, 1.1]}
const FINISH_WAVE_SIZE_DEFAULT := [8.0, 0.6]
const FINISH_SPIKE_POWER := 0.8               # Pierce: a spike runs down the line
const FINISH_SPIKE_RANGE := 9.0
# Lance (step 91, playtest W2): heavy but no longer sluggish, and its line skewers - every enemy
# after the first on a thrust's line takes SKEWER_STEP more damage (up to SKEWER_MAX).
const LANCE_SWING_TIME := 0.44
const LANCE_STUN_CHANCE := 0.2
const LANCE_SKEWER_STEP := 0.15
const LANCE_SKEWER_MAX := 0.45
# Ranged: every 3rd shot is a special round by family.
const SPECIAL_SHOT_EVERY := 3
const RICOCHET_BOUNCES := 2                   # Handcannon: the round jumps on to the nearest other enemies
const RICOCHET_RANGE := 9.0
const RICOCHET_POWER := 0.75                  # each bounce, × the shot's multiplier
const RIFLE_SPECIAL_POWER := 1.45              # Rifle: a heavier round (every Rifle round already pierces)
# Step 163: the Handcannon pushes, the Rifle punishes tells.
const HANDCANNON_KNOCKBACK := 0.5              # metres a hit pushes a normal enemy (bosses never move)
const KNOCKBACK_HEAVY_MULT := 1.8              # a special or charged Handcannon round pushes this much further
const KNOCKBACK_ELITE_MULT := 0.5              # Elites and Super Elites are pushed half as far
const KNOCKBACK_RATE := 18.0                   # how fast the push plays out (MoveFeel.smooth rate)
const RIFLE_CRIT_CHANCE := 0.08                # was 0.12: a Rifle hit on an enemy mid wind-up always crits
const SCATTER_SPECIAL_PELLETS := 2            # Scattergun: a double load, spread wider
const SCATTER_SPECIAL_POWER := 0.95           # each pellet of the double load
const CLUSTER_POWER := 0.5                    # Launcher: the shell bursts, then three bomblets
const SHRAPNEL_CHANCE := 0.4                   # Launcher: an enemy its burst kills may blow apart
const SHRAPNEL_RADIUS := 5.0                  # ... hitting every other enemy this close to it
const SHRAPNEL_POWER := 0.6                   # ... at this × the shot's multiplier (shrapnel kills do not chain)
const AFTERBURST_POWER := 0.4                 # Lobber: a second, wider burst on the same spot
const AFTERBURST_DELAY := 0.4
const FIRE_PULSE_POWER := 0.15                # Burner: the ground burns, three pulses
const FIRE_PULSES := 3
const FINISH_BURST_POWER := 0.7               # Cast: the staff planted, a burst all round you (step 528)
const FINISH_BURST_RADIUS := 3.2
const FINISH_PALM_POWER := 0.65                # Force: a pressure cone
const FINISH_PALM_RANGE := 4.5
# W5: finisher size (effect, hit area, shake, hitstop) = base x (1 + per-grade x grades above Alpha), capped
# so it never hides an enemy telegraph.
const FINISH_SCALE_BASE := 1.4
const FINISH_SCALE_PER_GRADE := 0.10
const FINISH_SCALE_MAX := 2.2
## Weapon Parts a dismantled weapon gives: by grade, times the rarity value (also in buy prices and dismantle shards).
const PARTS_BY_GRADE := [1, 2, 4, 8, 16, 32, 64]
const RARITY_VALUE := [1.0, 2.0, 4.0, 8.0, 16.0]

# --- Loot (GDD 07) ---------------------------------------------------------------
const RARITY_WEIGHTS := [70.0, 22.0, 6.5, 1.4, 0.1]
const PITY_PER_MISS := 0.007
const GRADE_LEVEL_STEP := 12
const GRADE_MODE_BONUS := [0, 1, 2, 3]
## Step 276 (owner's call): the best weapon and armor grade a mode's drops reach, one per Enums.Mode. On
## Nightmare a drop whose level is worth Omega still becomes one OMEGA_CHANCE of the time.
const MODE_TOP_GRADE := [Enums.Grade.GAMMA, Enums.Grade.DELTA, Enums.Grade.EPSILON, Enums.Grade.ZETA]
const OMEGA_CHANCE := 0.05
const GRADE_DOWNSHIFT_CHANCE := 0.15
const CHIP_SLOTS := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]]   # by Rarity
const AFFIX_COUNT := [0, 1, 2, 3, 3]                            # by Rarity
## Step 515 (owner; GDD 06 "Special sockets"): above Epsilon, the chance a dropped piece has one special socket, by grade.
const SOCKET_MOD_CHANCE := {Enums.Grade.ZETA: 0.20, Enums.Grade.OMEGA: 0.35}
## What a special socket does (SocketMods). `on`: the chips it helps; `boost` multiplies the chip's numbers as a chip level
## does (caps still hold), `glass_cost` the extra damage taken; `weight`: how often this one is picked.
const SOCKET_MODS := {
	&"surge": {"name": "Surge", "on": "any", "boost": 1.5, "weight": 50.0,
		"text": "the chip in it is %d%% stronger"},
	&"spark": {"name": "Spark", "on": "trigger", "boost": 1.75, "weight": 30.0,
		"text": "a trigger chip in it is %d%% stronger"},
	&"tempered": {"name": "Tempered", "on": "glass", "glass_cost": 0.5, "weight": 20.0,
		"text": "a glass chip in it costs %d%% less extra damage taken"},
}
## Step 204 (grind pass): about 2.5x the spread, same middle (was 0.90-1.00 ... 1.10-1.20), so a great roll of a
## grade is worth farming and a great Common can beat a poor Rare. GearItem.roll_quality says where a roll sits.
const STAT_ROLL := [[0.85, 1.05], [0.88, 1.12], [0.92, 1.18], [0.96, 1.24], [1.00, 1.30]]
## Step 204: a bonus affix's size rolls in this range (was 0.8-1.2), the same draw for its stat and % parts.
const AFFIX_ROLL := [0.7, 1.3]
## A roll this far up its rarity's range is called a "top roll" on the item.
const TOP_ROLL := 0.9
## Per enemy rank: item chance, item rolls, rarity floor, {rarity: weight mult}
## Step 195 (playtest 2 E1, "too many drops, about 25% fewer"): per Enums.Mode, the share of the table's item chance
## and rolls that is kept. Chance is multiplied; a table's rolls are scaled and rounded at random (a guaranteed
## table never drops below one item). Rarity weights are untouched.
const DROP_VOLUME := [0.75, 0.75, 0.75, 0.75]
## Step 203 (grind pass, GDD 07): rarity is scarce again. A Hard clear dropped ~2 Common, 20 Rare, 12 Epic gear
## (Elites: 2 rolls, Rare floor, Epic x3). Now only Super Elites, bosses and hidden chests keep a floor; the rest
## weight Rare/Epic up instead. Target per Hard clear: ~3-4 Epic gear, a Legendary every ~2 (measured 6 Epic before
## hidden chests lost their floor: there are ~4 a Hard run, 12 rolls).
const DROP_TABLE := {
	"normal":      {"chance": 0.12, "rolls": 1, "floor": 0, "mults": {}},
	"rare":        {"chance": 0.60, "rolls": 1, "floor": 0, "mults": {1: 3.0}},
	"elite":       {"chance": 1.00, "rolls": 1, "floor": 0, "mults": {1: 3.0, 2: 2.0}},
	"super_elite": {"chance": 1.00, "rolls": 2, "floor": 1, "mults": {2: 2.0, 3: 2.0}},
	"mini_boss":   {"chance": 1.00, "rolls": 2, "floor": 0, "mults": {1: 3.0, 2: 2.0}},
	"boss":        {"chance": 1.00, "rolls": 3, "floor": 1, "mults": {}},
	"chest":       {"chance": 1.00, "rolls": 2, "floor": 0, "mults": {1: 2.0}},
	"hidden_chest": {"chance": 1.00, "rolls": 3, "floor": 0, "mults": {1: 3.0, 2: 3.0}},   # ~4 a Hard run: was half the Epics
	# Step 720 (owner: "rare items are a better reward than shards"): what a finished event throws up. One piece, never Common.
	"event":       {"chance": 1.00, "rolls": 1, "floor": 1, "mults": {2: 0.6, 3: 0.5}},   # ~1 in 6 Epic or better
	"event_rich":  {"chance": 1.00, "rolls": 1, "floor": 1, "mults": {2: 1.5}},            # ~1 in 3
	# ... and a chest that only has to be walked up to: one piece where it was 1.5, fewer Epics than an event's.
	"field_chest": {"chance": 1.00, "rolls": 1, "floor": 0, "mults": {1: 3.0}},
	# Step 722: the chest at the gate, by its lamps: 1-2, 3-4 (an Epic more often than not), all 5 (Epic or better, and you pick the kind).
	"gate_1":      {"chance": 1.00, "rolls": 1, "floor": 1, "mults": {2: 0.6, 3: 0.5}},
	"gate_3":      {"chance": 1.00, "rolls": 1, "floor": 1, "mults": {2: 4.0}},
	"gate_5":      {"chance": 1.00, "rolls": 1, "floor": 2, "mults": {3: 0.5}},
	# A smashed urn (step 40): a few coins (the scene adds them), now and then an item.
	"urn":         {"chance": 0.15, "rolls": 1, "floor": 0, "mults": {}},
	# The small chest at the end of a hop trail (step 568).
	"wayside":     {"chance": 1.00, "rolls": 1, "floor": 0, "mults": {1: 3.0}},
	# On the crown of the tall climbing tower (step 671): as good as a hard event's (step 720).
	"wayside_tall": {"chance": 1.00, "rolls": 1, "floor": 1, "mults": {2: 1.5}},
}

## Step 720: event, wayside and bloom shards grow with the enemies' level over this one, as a kill's pay does (EventPay). A bloom surge
## (70) is about 3 plain kills from here up, in every region and mode; it was 0.8 of one in Gloamfen and 0.3 in the Skyreach.
const EVENT_PAY_LEVEL := 6.0

# --- Enemy variants (GDD 08) -----------------------------------------------------
## Chance of [Rare, Elite, Super Elite] by Mode.
## Step 139: Elites a little more common (about x1.25), Super Elites much more (about x4).
const VARIANT_ODDS := [[0.05, 0.0125, 0.004], [0.06, 0.019, 0.007], [0.07, 0.025, 0.011], [0.08, 0.031, 0.015]]
const VARIANT_OVERLOAD_ELITE := 0.00125
const VARIANT_OVERLOAD_SUPER := 0.0008
const VARIANT_CAP_ELITE := 0.075
const VARIANT_CAP_SUPER := 0.05
## Body size by Variant. Bigger variants also reach further and slam wider.
const VARIANT_SIZE := [1.0, 1.15, 1.45, 1.8]
## By Variant: hp, dmg, defense (DEF/SPI), rewards (XP / shards / gold), elite traits, and "cd":
## how fast its attack and special cooldowns run down (step 45 C: Elites strike again sooner; their
## tells and recoveries stay as they are, so every blow is still read and still punished).
const VARIANT_MULTS := [
	{"hp": 1.0, "dmg": 1.0, "def": 1.0, "reward": 1.0, "traits": 0, "cd": 1.0},
	{"hp": 2.5, "dmg": 1.3, "def": 1.2, "reward": 3.0, "traits": 0, "cd": 1.0},
	{"hp": 5.0, "dmg": 2.0, "def": 1.4, "reward": 8.0, "traits": 1, "cd": 1.4},
	{"hp": 15.0, "dmg": 2.6, "def": 1.6, "reward": 25.0, "traits": 2, "cd": 1.6},
]

## Step 390: an Elite's and Super Elite's damage by mode, over VARIANT_MULTS. On Nightmare a Super Elite's telegraphed specials took 64%
## of an entering player's HP (96% Frenzied, more on a crit: dead from full); at 0.8 they take what Very Hard's do (`tools/special_hits.gd`).
const ELITE_MODE_DMG := [1.0, 1.0, 1.0, 0.8]
## Step 651 (owner's playtest 6: "a bit too tanky on hard"): a Super Elite's HP by mode, over VARIANT_MULTS.
const SUPER_ELITE_MODE_HP := [1.0, 0.7, 0.85, 1.0]
## Step 651: the chance that a field pack with a commander brings one Elite for certain (regions 2 to 4, FieldArea._pack_recipe).
const LED_PACK_ELITE := 0.20
## Step 390: a flashfire or a Volatile corpse takes at most this share of a player's HP. Both multiply the damage of whoever left
## them, so an Elite's could kill from full HP on the higher modes.
const BLAST_CAP := 0.5

# --- Elemental affinities (GDD 17 B) ---------------------------------------------
## Chance of an affinity per spawn by Mode; Elites roll at least AFFINITY_ELITE, Super Elites always.
## Step 69: raised from [0.08, 0.12, 0.16] so resistances and elements matter more.
const AFFINITY_ODDS := [0.12, 0.16, 0.22, 0.28]
const AFFINITY_ELITE := 0.25
const AFFINITY_SUPER := 1.0
## Which affinity, by weight [Venom, Ember, Frost, Shade]; a region leans toward its theme.
const AFFINITY_WEIGHTS := {
	"default": [1.0, 1.0, 1.0, 1.0],
	"saltmere": [1.0, 1.0, 1.0, 1.0],
	"swamp": [6.0, 1.0, 1.0, 2.0],
}
## Rewards (XP, shards, gold) from an affinity enemy.
const AFFINITY_REWARD := 1.5

# --- One more enemy (step 570; GDD 09 "One more enemy") --------------------------------
## How many more regular enemies every wave of a fight brings, by the place it happens in. A place that feels too crowded: turn its
## number down (0 = as it was before step 570). Bosses, mini-bosses and the siege's heart never get one (Encounter.add_extra).
## A `static var` only so the tools can measure with and without (`extra=0`): the game never changes it.
static var EXTRA_BODIES := {
	&"field_pack": 1,       # the packs that stand in a field, and the guards of its idols and pylons
	&"field_event": 1,      # field events, drop-in ambushes and trip zones, each of their waves
	&"dungeon": 1,          # every wave of a dungeon's ambush rooms, corridor ambushes and events; the second floors and the Lantern Deep too
	&"siege": 1,            # every wave of a gate siege, on its largest group
	&"fault": 1,            # every wave of an Aether Fault's rooms
	&"wager": 1,            # every wave of the Long Wager
}
## The clocks that have to be beaten get this much more for each extra enemy (the Trial of the Tide; step 45 paid 6 s a body too).
const EXTRA_BODY_SECS := 6.0


static func extra_bodies(place: StringName) -> int:
	return maxi(0, int(EXTRA_BODIES.get(place, 0)))


# --- Commanders (GDD 17 C) --------------------------------------------------------
## Share of enemy groups (field packs) a commander leads, on every mode; one per group at most.
## Step 67: 0.18 -> 0.40.
const COMMANDER_CHANCE := 0.40
## Every commander brings one underling (step 67): the odds it is a Warden (the commander takes no
## damage while it lives); otherwise a Mender (heals enemies nearby).
const UNDERLING_ODDS := {"Warden": 0.5, "Mender": 0.5}
## The Warden falls: the commander staggers this long.
const WARDEN_STAGGER := 1.0
## The Mender pulses a healing ring this often, over this radius, healing this share of max HP.
## Hit or jolted, it skips its next pulse. With its commander broken it heals at this fraction.
const MENDER_PULSE := 3.0
const MENDER_RADIUS := 6.0
const MENDER_HEAL := 0.04
const MENDER_BROKEN_MULT := 0.5
## A Mender serving a mini-boss (the Sluiceguard, step 240) heals it at this share of MENDER_HEAL.
const MENDER_BOSS_MULT := 0.5
## An order lasts this long; the commander waits ORDER_GAP between orders.
const ORDER_TIME := 8.0
const ORDER_GAP := [4.0, 6.0]
## Broken (the commander falls): every squad member staggers this long.
const BROKEN_STAGGER := 1.5
## The rally horn heals the squad (the commander too) by this share of max HP.
const HORN_HEAL := 0.15

# --- Difficulty (GDD 10) ---------------------------------------------------------
const OVERLOAD_HP_BASE := 1.18
const OVERLOAD_DMG_BASE := 1.10
const OVERLOAD_XP_PER := 0.12
const OVERLOAD_SHARDS_PER := 0.15
const OVERLOAD_TOP_RARITY_PER := 0.04
## Step 400: how far past your best cleared level (any dungeon) a run may be armed.
const OVERLOAD_REACH := 5
## Floor hazards take a share of max HP, which no HP gear offsets: Overload multiplies it by at most this.
const OVERLOAD_HAZARD_CAP := 2.0
## A drop worth Omega becomes one OMEGA_CHANCE of the time, + this per level, capped.
const OVERLOAD_OMEGA_PER := 0.005
const OVERLOAD_OMEGA_CAP := 0.20
## The first clear of a dungeon at each of these levels pays a guaranteed Mythic. Step 458 (owner): were 25, 50 and 100, past every
## build; a strong one stops at about 4, the best at 11-14 (step 431).
const OVERLOAD_CACHES := [5, 10, 15]
const COOP_HP_PER_EXTRA_PLAYER := 0.75
## Enemy HP and damage by Mode (Normal, Hard, Very Hard), bosses included; rewards unchanged.
## Balance pass (step 31): a Hard entrant (evolved, Prime +3, Beta armor) took about 0.75x the
## damage of a Normal run and killed the bosses in half the time; GDD 10 asks for about twice
## the disk budget. Very Hard is provisional (closed in the slice).
const MODE_ENEMY_HP := [1.0, 1.6, 2.2, 2.8]
## Step 45 (C): regular enemies' HP by role (Encounter.ROLES), so blows land before a kill: weak
## fodder (swarm, skirmisher) takes at least 2 hits, the rest at least 3, Elites at least 8 (the
## Elite's VARIANT_MULTS hp sits on top). Measured with the balance bot's hits to kill (GDD 09).
## Bosses and mini-bosses are left alone.
## Checked with tools/hits_table.gd (the damage formula against each kind's HP and defence).
const ROLE_HP := {"swarm": 2.5, "skirmisher": 2.5, "emerger": 3.0, "ranged": 3.0, "caster": 3.6,
	"mimic": 3.0, "support": 3.6, "commander": 2.0, "brute": 1.5, "underling": 1.0}
## Kinds whose own stats sit lower than their role's (a glass flyer): their HP multiplier instead.
const KIND_HP := {"Gullrake": 5.5, "Stormwing": 4.5, "Sporewing": 4.5, "Aurorawing": 4.5, "Skyrake": 5.5}
const MODE_ENEMY_DMG := [1.0, 1.6, 2.2, 2.8]
## Step 651 (owner's playtest 6: "never in a position to die against random groups of mobs"): what a regular enemy's or an Elite's hit is
## worth on top of all that, by Enums.Mode (Enemy.blow_mult; Super Elites and bosses never). Plain = a blow or a shot a guard answers;
## red = a special you can only step out of or parry. Nothing up to level BLOW_FROM[0], the whole of it from BLOW_FROM[1] (the first hour stays as it was).
const BLOW_PLAIN := [1.15, 1.10, 1.0, 1.0]
const BLOW_RED := [1.5, 1.2, 1.0, 1.0]
const BLOW_FROM := [8, 22]
## From region 3 on (levels BLOW_LATE_FROM) Normal climbs on to these: there a pack still took 17 s to fell someone standing still (goal 14).
const BLOW_PLAIN_LATE := [1.40, 1.10, 1.0, 1.0]
const BLOW_RED_LATE := [2.0, 1.2, 1.0, 1.0]
const BLOW_LATE_FROM := [36, 38]
## The raise never takes one blow past this share of a player's max HP on Normal (the hardest already stood above it; those just aren't raised).
const BLOW_CAP := 0.45
## Step 276 (owner's call): levels an enemy stands above the player, one per Enums.Mode (Difficulty.enemy_level).
## Normal doesn't scale: its zones keep their bands.
const MODE_LEVEL_LEAD := [0, 8, 12, 16]
## Levels added to Gloamfen's whole bands (field packs and events, the Hollow and its bosses; not the
## Blight Siege) by Mode. Step 201 raised Normal's floor by 4 (playtest: "Normal is barely a challenge in
## zone 2"); step 209 made it +6 on every mode and moves the whole band, so the band widths and the
## gaps between modes stay what they were. One value per Enums.Mode.
const GLOAMFEN_LEVEL_BONUS := [6, 6, 6, 6]
## Region 3 (docs/PLAN-region3.md D1): added to the Aetherworks Grounds' and the Crucible's bands on every
## mode, so Normal meets the Grounds at 38-43 and the Crucible at 38-52 (R3-19's balance pass may move it).
## One value per Enums.Mode.
const AETHERWORKS_LEVEL_BONUS := [8, 8, 8, 8]
## Region 4 (docs/PLAN-region4.md D5, R4-01): added to the Skyreach field's and all four dungeons' bands on every
## mode: Normal meets the field at 54-58, the Dawn Sanctum 55-60, Moonwell and Starfall 58-63, the Citadel 62-68.
## R4-27's balance pass sets the real numbers from the measured arrival level. One value per Enums.Mode.
const SKYREACH_LEVEL_BONUS := [20, 20, 20, 20]
## Region 4 loot (step 336, R4-25; SkyLoot). Resistance chips per sanctum (Fire Dawn, Water Moonwell, Thunder Starfall):
## the Chip Shop's grade, the grade chests give by Enums.Mode (one per mode), and the chance a sanctum chest holds its chip.
const SKY_SHOP_GRADE := 1
const SKY_RESIST_GRADE := [1, 1, 2, 2]   # Beta on Normal and Hard, Gamma on Very Hard and Nightmare (as random_chip)
const SKY_RESIST_CHEST_CHANCE := 0.35
## Step 45 (C): regular enemies (not bosses or mini-bosses) hit ×0.65 on every mode: 30% more of
## them, each taking 2-4+ blows, had doubled the damage taken. Raised to ×0.70 with the skilled-
## player targets (GDD 09 Balance model), cut to ×0.63 after the weapon -15% pass, and raised 15%
## to ×0.72 at the owner's call (step 239), and to ×0.82 in step 570: since attacks are spaced (step 562) a crowd lands about half as
## many blows, and one more enemy only won a tenth of that back (GDD 09 "One more enemy"). Elites still hit twice as hard (VARIANT_MULTS).
const REGULAR_DMG := 0.82
## Step 360 (owner's playtest: regular enemies "barely tickle you"): a regular's damage climbs with its level, on every mode,
## because player DEF outgrows enemy STR (a Lv 66 build took about 1% of its HP a blow). [level, times REGULAR_DMG], straight
## lines between, the last one holds above it. Step 370: the climb began at 44, over region 3's floor (38), so the
## Aetherworks hit half as hard as its neighbours; it now starts where region 2 ends (36). 54 and up unchanged.
const REGULAR_DMG_CLIMB := [[36, 1.0], [38, 1.9], [54, 2.8]]   # 2.8: 2.2, then "a little harder" (owner)
## Regular enemies' attack and special cooldowns run down this much faster (about 26% shorter),
## so the crowd keeps up the pressure a skilled player has to guard, parry and dodge (GDD 09
## Balance model). Tells and recoveries are unchanged; bosses and mini-bosses keep their own loop.
const REGULAR_CD := 1.35


## A boss's own number out of a table of {boss: [one per Enums.Mode]}; 1 for a boss it doesn't name.
static func by_mode(table: Dictionary, kind: String, mode: int) -> float:
	return float(table[kind][mode]) if table.has(kind) else 1.0


## Step 651: BLOW_PLAIN or BLOW_RED at `level`.
static func blow_mult(red: bool, level: int, mode: int) -> float:
	var full: float = (BLOW_RED if red else BLOW_PLAIN)[mode]
	var late: float = (BLOW_RED_LATE if red else BLOW_PLAIN_LATE)[mode]
	if level > BLOW_LATE_FROM[0]:
		return lerpf(full, late, clampf(inverse_lerp(float(BLOW_LATE_FROM[0]), float(BLOW_LATE_FROM[1]), float(level)), 0.0, 1.0))
	return lerpf(1.0, full, clampf(inverse_lerp(float(BLOW_FROM[0]), float(BLOW_FROM[1]), float(level)), 0.0, 1.0))


# --- Shardkeeper (GDD 06) --------------------------------------------------------
const STAT_BUY_BASE := 20.0
const STAT_BUY_EXP := 1.5
const KO_SHARD_LOSS := 0.10
## Shardkeeper stat purchase size by Enums.Stat (HP and MP move in bigger steps).
const STAT_BUY_AMOUNT := [10.0, 5.0, 1.0, 1.0, 1.0, 1.0, 1.0]
# --- Passive trees (step 158, GDD 22; every price provisional until B15's economy pass) ------
## Base shard price of a node by kind; it climbs by TREE_CLIMB per node already owned in that tree.
## Step 573 (owner: "you can just buy all the skill tree nodes"): x2.5 base and a 0.75 climb (was 240/600/1200, 0.30), set against
## measured income: about 5 nodes entering Gloamfen, two thirds of the form's tree after a Normal playthrough, all of it in Hard
## (GDD 22 "Shard pass"). The climb is shared with element trees.
const TREE_COST := {&"small": 600.0, &"notable": 1500.0, &"key": 3000.0}
const TREE_CLIMB := 0.75
## Shards that must be spent in a tree before one of its keystones can be bought (the outer ring).
const TREE_RING_SPEND := 10000   # step 573: was 2500; still about 6 nodes before a keystone
## The share of a node's price a refund gives back (a respec stone gives back all of it).
const TREE_REFUND := 0.70
## Step 241 (tree rework T2): gold to trade an owned hub notable for its either/or partner at camp.
const TREE_HUB_SWAP_FEE := 1500
## Step 241: the form trees' layout version. A save with an older one gets every shard it spent in form trees back
## in full (element trees untouched): T3 bumps it to 2 when the web trees replace the old arms.
const TREE_VERSION := 2
## Step 167 (B14, GDD 22 Element trees): five trees bought with shards AND Aether Cores of that element.
## The cores are the premium: the shard prices match a form tree's. Step 172 (B15): cores gate only notables and the keystone
## (a primary 5 cores, about 14 Distorted clears at a boss core chance of ~0.35; was 14 cores, ~40 clears).
## Step 573: was 480/1200/2400. A primary is about 0.65 of a Hard Spire clear's shards (step 172's target: 0.6).
const ETREE_COST := {&"small": 600.0, &"notable": 1500.0, &"key": 3000.0}
const ETREE_CORES := {&"small": 0, &"notable": 1, &"key": 2}
const ETREE_RING_SPEND := 10000   # step 573: was 5000; still about 5 nodes
## A secondary element tree stops at this tier (the primary goes to tier 3, the keystone).
const ETREE_SECONDARY_TIER := 1
## Burst effects (ElementBurst): damage as a share of the triggering hit (or Strength when there is none),
## the radius, and the pause before the same burst can fire again.
const ELEMENT_BURSTS := {
	&"pyre": {"mult": 3.0, "radius": 4.0, "heat": 4, "cd": 1.0},
	&"tide": {"mult": 1.6, "radius": 5.0, "cd": 3.0, "heal": 0.04},
	&"storm": {"mult": 2.2, "radius": 6.0, "jumps": 3, "cd": 1.5},
	&"maw": {"mult": 1.4, "radius": 4.5, "cd": 1.5, "heal": 0.05},
	&"quake": {"mult": 2.0, "radius": 5.5, "stagger": 1.0, "cd": 2.0},
}
## Chip upgrades: shards and duplicate chips needed to go from grade g to g + 1. Step 433: the last one makes a Delta
## chip, once Aether Faults are open (Shardkeeper.chip_upgrade_lock); Delta never drops and no shop sells it.
const CHIP_UPGRADE_SHARDS := [500, 3000, 9000]
const CHIP_GRADES := 4   ## Alpha to Delta: the length of every per-grade chip array
const CHIP_UPGRADE_DUPES := 3
## Step 436 (ChipLevels): a Delta chip's levels. Each is worth this share of its Delta value; an attempt works this
## often when its Fault's tier is at least twice the level wanted, and this much less for each tier short.
const CHIP_LEVEL_TOP := 5
const CHIP_LEVEL_SHARE := 0.05
const CHIP_LEVEL_CHANCE := 0.8
const CHIP_LEVEL_SHORT := 0.2

# --- Items & equipment (GDD 06) ----------------------------------------------------
const BAG_SIZE := 60   ## the bag on Normal; see PlayerProgress.bag_size
const BAG_PER_MODE := 15   ## extra slots per difficulty mode unlocked (highest one counts)
const QUICK_SLOTS := 4
## One shared cooldown after any disk (seconds by the disk used); the Gate Disk is the long one.
## Step 651 (owner's yes): an HP Disk waits 20 s on every mode (was 8): chained, they healed more than a pack could do.
const DISK_COOLDOWN := {&"gate_disk": 60.0, &"hp_disk_a": 20.0}
const DISK_COOLDOWN_DEFAULT := 8.0


static func disk_cooldown(id: StringName) -> float:
	return float(DISK_COOLDOWN.get(id, DISK_COOLDOWN_DEFAULT))


const SELL_RATIO := 0.25   ## only selling gives gold; dismantling gives Weapon Parts and shards (step 706)
## Step 198 (GDD 22 Economy targets): selling on Hard paid 3.1x the gold picked up (48,300 vs 15,400 a clear).
## Gamma and up sell for SELL_RATIO_HIGH, and selling has its own, flatter rarity curve (Common and Rare as
## before; buy prices, Weapon Parts and dismantle shards keep RARITY_VALUE). Target: about 2x on Hard.
## Step 261 (gold pass): a Normal clear paid ~11,200 gold against the ~7,000 target, Hard ~42,800 against ~35,000.
## Both ratios to 0.25 (were 0.375 / 0.3); the loot filter's armor gold follows, being a share of this.
const SELL_RATIO_HIGH := 0.25
const SELL_HIGH_GRADE := Enums.Grade.GAMMA
const SELL_RARITY_VALUE := [1.0, 2.0, 3.0, 4.0, 6.0]


## The share of a piece's base price it sells for, by grade.
static func sell_ratio(grade: int) -> float:
	return SELL_RATIO_HIGH if grade >= SELL_HIGH_GRADE else SELL_RATIO

# --- Dismantling (GDD 06 Dismantling) ---------------------------------------------------
## Dismantling a bag weapon gives Weapon Parts (PARTS_BY_GRADE) and shards, never gold (step 706).
const LOOT_FILTER_ARMOR_GOLD := 0.125   ## of the sell price: what armor the loot filter scraps pays
const LOOT_FILTER_ARMOR_SHARE := 0.25  ## step 208: and this share of a dismantle's shards (minimal: no interaction)
const DISMANTLE_SHARDS := [5, 10, 20, 40, 80, 160, 320]   ## by grade, times the rarity value
const DISMANTLE_DISK_CHANCE := 0.25     ## every dismantle may also give 1-2 random disks (never the Gate Disk)
const DISMANTLE_WARN_GRADE := 3        ## Delta and up, Epic and up, or any Prime asks twice
const DISMANTLE_WARN_RARITY := 2
## Armor stats scale with grade like weapon attack does.
const ARMOR_GRADE_MULT := [1.0, 2.0, 3.5, 5.5, 8.0, 11.0, 15.0]
## Step 128: an armor family's own resistance grows with grade too, more gently than its stats, so
## a high-grade Tide Mail stays "the water armor" instead of losing to a random resistance affix.
const ARMOR_RES_MULT := [1.0, 1.4, 1.9, 2.5, 3.2, 4.0, 5.0]
## Step 128: the Scout Board's haste, by grade: a direct share added to swing / shot / wind-up speed
## and run speed (flat SPD was divided by 1000-2000 and could not be felt). Stacks with the weapon's
## archetype bonus (ARCHETYPE_SPD).
const ARMOR_HASTE := [0.02, 0.03, 0.03, 0.04, 0.04, 0.05, 0.06]   # step 733: halved (5 to 12%) for its link
## Step 507: a family's built-in bonus (ArmorDef.bonus): a share by grade, and how the item page says it.
const ARMOR_BONUS := {
	&"crit": {"v": [0.02, 0.02, 0.03, 0.03, 0.04, 0.04, 0.05], "text": "Crit chance +%d%%"},
	&"charge": {"v": [0.08, 0.09, 0.10, 0.12, 0.14, 0.16, 0.18], "text": "Charging +%d%% faster"},
	&"aim_speed": {"v": [0.20, 0.20, 0.20, 0.20, 0.20, 0.20, 0.20], "text": "Moving while aiming +%d%%"},
}
## Step 510: how much likelier a region's two favourite armor families are (RegionDef.armor, ArmorPool).
const ARMOR_FAVOURITE_WEIGHT := 3
## Step 507: unbroken running that fires BuildEvents.RUN, and the pace (m/s) that counts as moving.
const RUN_TRIGGER_SECS := 2.0
const MOVING_SPEED := 1.0
## Step 128: chance that an armor piece's bonus affix leans to its family (a stat affix rolls one of
## the family's lean stats, a resistance affix its own element), so rolls sharpen the archetype.
const AFFIX_FAMILY_LEAN := 0.5
## Step 129: rolled armor perks (ArmorPerks, GDD 06 Armor perks). "v" is the main number; "cd" an
## internal cooldown in seconds.
const PERK := {
	&"rooted": {"v": 0.2, "shove": 0.5, "jolt": 0.5},       # guard lets 20% through (not 30%)
	&"thornbark": {"v": 0.35, "range": 3.5},                 # share of the blow's raw damage, back
	&"last_stand": {"v": 0.33, "secs": 6.0, "cd": 20.0},     # under 33% HP: Fortified for 6 s
	&"ebb": {"v": 0.06},                                     # a parry heals 6% of max HP
	&"tidewall": {"v": 0.12, "cd": 8.0},                     # ward of 12% of max HP
	&"still_water": {"v": 2.0},                              # MP regen multiplier
	&"riptide": {"v": 0.3, "secs": 4.0},                     # next blow +30%, unblockable, within 4 s
	&"cleansing_flow": {"v": 0.5},                           # debuff duration multiplier
	&"kindle": {"v": 0.5},                                   # the signature's searing +50% (step 732: was a sure Burn on finishers, now the Coat's own)
	&"flashpoint": {"v": 0.3},                               # +30% on heavy blows vs burning enemies
	&"overheat": {"v": 0.15},                                # +15% to bosses and mini-bosses
	&"firebrand": {"v": 1.0},                                # chance a crit Weakens
	&"slipstream": {"v": 3.0},                               # seconds of Hastened after a kill
	&"arcane_echo": {"v": 3.0},                              # every Nth spell is free
	&"leyline": {"v": 0.25, "above": 0.8},                   # +25% spell damage cast above 80% MP
	&"second_wind": {"v": 1.0, "cd": 120.0},                 # once every 120 s
	&"bloodwell": {"v": 0.3},                                # +30% healing from disks and spells
	# Step 130
	&"bulwark_stance": {"held": 1.0, "cd": 3.0},             # guard up 1 s: a blow (or a guard break) is held, attacker Exposed
	&"deep_roots": {"v": 0.08, "stacks": 3, "every": 1.5},   # still 1.5 s per stack: -8% damage each
	&"groundbreaker": {"radius": 3.5, "stun": 0.8},          # a charged blow's shockwave knocks down
	&"undertow": {"radius": 2.5, "pull": 2.5, "secs": 3.0},   # added to the signature's reach, drag and hold (step 732: was the drag and Chill, now the Mail's own)
	&"stoke": {"v": 0.05, "stacks": 5},                      # +5% damage per landed blow; a finisher or charged blow (a gun: every 5th shot) spends it, a hit on you puts it out (step 723)
	&"ember_trail": {"secs": 4.0, "every": 0.35, "life": 2.0, "radius": 1.1},   # after a kill, embers burn
	# Step 133: Sage (spells) and Bulwark (health) boards
	&"quickcast": {"v": 0.75},                               # spell cooldown multiplier
	&"mana_shield": {"v": 0.25, "above": 0.5, "hp_per_mp": 2.0},   # 25% of a hit goes to MP while over half
	&"spellweave": {"v": 0.3, "secs": 4.0},                  # a spell hit: next blow within 4 s +30%
	&"wellspring": {"v": 0.06},                              # a kill restores 6% of max MP
	&"lifebloom": {"v": 0.01, "after": 5.0},                 # 1% of max HP a second after 5 s unhit
	&"overflow": {"v": 0.15},                                # overhealing becomes a ward, up to 15% of max HP
	&"heartguard": {"v": 5.0},                               # an HP disk: Fortified for 5 s
	&"endurance": {"v": 0.15, "above": 0.75},                # -15% damage taken while over 75% HP
	&"insulated": {"v": 0.5, "cd": 8.0},                     # step 223: the first laser hit every 8 s is halved
	# Step 507: Scout Board (speed)
	&"afterimage": {"v": 0.05, "secs": 3.0},                 # +5% dodge; a dodge: the next blow within 3 s is a sure crit
	&"tailwind": {"v": 0.10},                                # +10% dodge while Hastened (DODGE_CAP still holds)
	&"hit_and_run": {"secs": 2.0},                           # a finisher that hits: Hastened for 2 s
	&"momentum": {"v": 0.25, "secs": 3.0},                   # after RUN_TRIGGER_SECS of running: the next blow within 3 s +25%
	&"skirmisher": {"v": 0.15},                              # -15% damage taken while moving
	&"live_wire": {"v": 0.4, "jumps": 2, "radius": 7.0},      # a crit on a Shocked enemy arcs to 2 more for 40%
	&"overcharge": {"v": 1.0, "every": 5},                   # every 5th crit strikes again at full damage
	&"static_skin": {"v": 1.0},                              # whoever hurts you is Shocked
	&"festering": {"v": 0.4},                                # Poison and Bleed last 40% longer
	&"contagion": {"v": 1.0, "radius": 6.0},                 # Poison passes on from a dying enemy within 6 m
	&"harvest": {"v": 1.0},                                  # a finisher deals the Poison left at once
	&"red_line": {"v": 0.25, "below": 0.4},                  # under 40% HP: weapons and spells +25%
	&"blood_price": {"v": 0.15, "cost": 0.03},               # a charged blow costs 3% of max HP more and hits 15% harder, on top of the Cage's own (step 724: was 35% for 5%)
	&"cornered": {"v": 0.1, "below": 0.4},                   # a kill under 40% HP: a ward of 10% of max HP
	&"volatile": {"v": 2.0},                                 # reaction bursts reach 2 m further (4 -> 6)
	&"chain_lab": {"v": 2.0},                                # an enemy you made react can again after 2 s (REACTION_CD 3)
	&"residue": {"v": 0.4, "secs": 4.0},                     # a reaction: the next blow within 4 s +40%
	&"braced": {"v": 0.15},                                  # -15% damage taken while charging (step 724: was 25%)
	&"breaker": {"v": 0.15},                                 # charged blows +15% on bosses and mini-bosses (step 724: was 25%)
	&"aftershock": {"v": 1.0, "secs": 4.0},                  # a charged kill: a charge within 4 s starts full
	&"steady_hand": {"v": 0.4},                              # a shot at a full-health enemy +40%, all its pellets
	&"point_blank": {"v": 1.0, "within": 5.0},               # a shot within 5 m pushes 1 m, once per enemy
	&"spotter": {"v": 0.15, "beyond": 8.0},                  # 15% per shot to Expose from beyond 8 m
}
## Step 724 (PLAN-armor-links AL3): what every piece of a family does by itself (ArmorLinks, LinkPlay). Shares of max HP unless said otherwise.
## "stat" is the key stat: each average roll of it on the piece makes the numbers ArmorLinks.value reads LINK_PER_ROLL stronger, up to LINK_ROLL_MAX.
const ARMOR_LINK := {
	"Bark Plate": {"stat": Enums.Stat.DEF, "v": 0.03, "cap": 0.09},                    # ward from a guarded blow, and the most it holds
	"Bloodrust Cage": {"stat": Enums.Stat.HP, "cost": 0.05, "v": 0.15, "bleed": 0.33},  # a charged blow's price, +damage, share of a full Bleed
	"Tide Mail": {"stat": Enums.Stat.SPI, "v": 0.15, "secs": 5.0, "radius": 5.0, "pull": 2.5},   # step 732: +damage from you to what a parry caught, how long, how far it reaches and drags
	"Cinder Coat": {"stat": Enums.Stat.STR, "v": 0.25, "secs": 3.0},                      # share of a finisher or charged blow it deals again, over secs
	"Storm Harness": {"stat": Enums.Stat.SPD, "every": 5, "v": 0.14, "leap": 0.5, "radius": 7.0},   # blows between two bolts, a bolt's share of what they dealt, the leap's share of the bolt, how far it goes
	"Gloam Shroud": {"stat": Enums.Stat.HP, "every": 5, "v": 0.16, "secs": 6.0},          # share of what the blows dealt that the venom deals again, over secs
	"Bulwark Board": {"stat": Enums.Stat.DEF, "v": 0.04, "cap": 0.12, "spend": 0.08, "per": 7.0, "roll": 0.75},   # ward a signature, its room, the most a blow spends, +damage for each 1.0 of max HP spent; its rolls count for more, as it only pays on finishers and charged blows
	"Scout Board": {"stat": Enums.Stat.SPD, "secs": 3.0, "v": 0.05, "crit_dmg": 0.10},   # step 733: s of Hastened a signature (a parry twice), +crit chance and +crit damage while Hastened
	"Sage Board": {"stat": Enums.Stat.WIS, "cd": 4.0, "v": 0.30, "secs": 8.0},          # s between two signatures a spell sets off, +damage of the next spell, how long it waits
	"Catalyst Board": {"stat": Enums.Stat.SPI, "v": 0.90, "secs": 5.0},                 # +damage of the blow after a reaction, how long it waits
	"Longsight Board": {"stat": Enums.Stat.SPD, "v": 0.18, "secs": 6.0},                # shots at a marked enemy, how long a mark lasts
	"Siege Board": {"stat": Enums.Stat.STR, "fill": 0.20, "v": 0.15},                  # share of a charge a signature fills, +damage of that blow
}
const LINK_STATUS := 0.33      # how much of a full Burn or Poison a signature leaves beside its own damage (a reaction it sets off is whole)
const LINK_PER_ROLL := 0.45    # what an average roll adds, unless the row has its own "roll"
const LINK_ROLL_MAX := 1.0
const LINK_PARRY := 2.0        # a parry is worth this many signatures (and is the most Siege holds)
const LINK_CD := 1.0           # s between two answers of a board, and two guarded blows that count; a parry always does
const LINK_START_MAX := 0.7    # the fullest a fresh press starts a charge: a tap must stay a tap
## Level needed to wear armor of each grade.
const ARMOR_LEVEL_REQ := [1, 8, 18, 30, 45, 60, 75]
## Chip values by grade (Alpha, Beta, Gamma, Delta). Step 152 (Builds B3, GDD 22): power, ward, focus and haste are
## FRACTIONS now (power: weapon damage, ward: DEF, focus: spell power and healing, haste: attack and run speed);
## resist stays flat, keen and leech were already shares. Sized so a chip is worth about what the old flat one was
## at the level its grade drops (old +8/+20/+45 STR was about 3/6/12% of a mid-game hit).
const CHIP_VALUES := {
	"power": [0.04, 0.08, 0.12, 0.16], "ward": [0.05, 0.10, 0.16, 0.21], "focus": [0.05, 0.10, 0.16, 0.21],
	"haste": [0.02, 0.04, 0.06, 0.08], "resist": [40.0, 100.0, 200.0, 260.0], "keen": [0.03, 0.06, 0.10, 0.13],
	"leech": [0.01, 0.02, 0.04, 0.05], "element": [0.0, 0.05, 0.10, 0.14], "trigger": [0.0, 0.0, 0.0, 0.0],
}
## Step 723 (PLAN-armor-links AL2): these chip families work at ARMOR_CHIP_AWAY of their strength in armor that isn't made for them, so
## the same six Power chips are no longer right for every build. ARMOR_CHIP_HOME lists where each is full; weapons always are, and Ward,
## Resist, Leech and trigger chips are full everywhere. Read by GearItem.chip_fit.
const ARMOR_CHIP_AWAY := 0.5
const ARMOR_CHIP_HOME := {
	"power": ["Cinder Coat", "Bloodrust Cage"],   # step 724: no longer the Siege Board: with its link, six full ones put Bloodrust + Siege 16% over the third best pair
	"keen": ["Storm Harness", "Scout Board", "Longsight Board"],
	"haste": ["Storm Harness", "Gloam Shroud", "Scout Board"],
	"focus": ["Tide Mail", "Sage Board", "Catalyst Board"],
}
## Step 169 (Builds B11, GDD 22 Trade-offs, GDD 06): GLASS chips and perks, from Hard. A big upside and a real
## downside: every point of upside costs GLASS_DOWN_RATIO of itself as extra damage TAKEN (owner: about half to
## two-thirds, e.g. +30% damage, +20% taken). Chip upsides by grade (about twice a normal chip of the family).
const GLASS_CHIP_VALUES := {
	"power": [0.08, 0.16, 0.24, 0.32], "focus": [0.10, 0.20, 0.30, 0.40], "haste": [0.04, 0.08, 0.12, 0.16], "keen": [0.06, 0.12, 0.20, 0.26],
}
const GLASS_DOWN_RATIO := {"power": 0.6, "focus": 0.5, "haste": 0.6, "keen": 0.5}
## Per Enums.Mode: the share of chip drops that are glass, and of gear drops that roll a glass perk instead of
## the family's. Normal never drops glass (use the Blightwell's twist).
const GLASS_CHIP_CHANCE := [0.0, 0.08, 0.12, 0.16]
const GLASS_PERK_CHANCE := [0.0, 0.08, 0.12, 0.16]
## Glass perks: id -> {name, slot (weapon|armor), stat (power|crit|focus|haste), up, text}. `down` is the extra
## damage taken, always up x GLASS_PERK_RATIO (so crit, a flat share, is still judged like the rest).
const GLASS_PERK_RATIO := 0.6
const GLASS_PERKS := {
	&"glass_edge": {"name": "Glass Edge", "slot": "weapon", "stat": "power", "up": 0.25, "what": "weapon damage"},
	&"glass_fury": {"name": "Glass Fury", "slot": "weapon", "stat": "crit", "up": 0.10, "what": "crit chance"},
	&"glass_mind": {"name": "Glass Mind", "slot": "armor", "stat": "focus", "up": 0.25, "what": "spell power and healing"},
	&"glass_stride": {"name": "Glass Stride", "slot": "armor", "stat": "haste", "up": 0.08, "what": "attack and run speed"},
}
## Early corruption at the Blightwell (GDD 22, step 169): once per item, never shatters. Odds sum to 1.
## "reroll" changes one random perk or affix, "twist" swaps the perk for a glass one, "none" spends the price
## and changes nothing (the item stays open to try again). Price by grade: gold plus Sapstones (SAPSTONE_COST).
const CORRUPT_ODDS := {"reroll": 0.45, "twist": 0.40, "none": 0.15}
const CORRUPT_GOLD := [200, 400, 800, 1300, 2000, 3000, 4500]
## Haste from chips and gear together never passes this (the Scout Board's own haste adds on top of it).
## Share of chip drops that are trigger chips.
const TRIGGER_DROP_SHARE := 0.25
## Step 195 (playtest 2 E1, "too much leech ... more rare in chips"): relative weight of a chip family among the
## plain (non-trigger) chip drops; a family not listed is 1.0. Leech is a third as common as the others.
const CHIP_FAMILY_WEIGHT := {"leech": 0.33}
const CHIP_HASTE_CAP := 0.20
## Affix stats are shares now: the share a stat affix gives at grade 0 (HP and MP, then the other stats),
## times AFFIX_PCT_GRADE_MULT[grade]. Old flat stat affixes convert to these on load (SaveService).
const AFFIX_PCT_BASE := {"hp": 0.03, "stat": 0.02}
const AFFIX_PCT_GRADE_MULT := [1.0, 1.4, 1.9, 2.5, 3.2, 4.0, 5.0]
## Chip fusion at the Shardkeeper (GDD 22): shards by the lower grade of the two chips.
const CHIP_FUSE_SHARDS := [400, 1500, 4000, 9000]
const LONG_AT_DELTA := [1.0, 1.0, 1.0, 1.25]   ## see `long` below
## Trigger chips (step 152). id -> {name, slot: weapon|armor, drop: bool (false = fusion only), rule, text}.
## `rule` is a BuildEvents rule ({trigger, conds, effect}); `chance` and effect numbers come from the
## per-grade arrays `a` (chance) and `v` (effect size), index = chip grade. `text` is filled by ChipTriggers.
## A chip that already fires every time at Gamma has nothing left to raise there, so `long` stretches its status or
## buff at each grade instead (step 433: x1.25 at Delta).
const TRIGGER_CHIPS := {
	&"rend": {"name": "Rend", "slot": "weapon", "drop": true, "trigger": "finisher",
		"effect": {"kind": "apply_status", "status": Enums.Status.BLEED}, "a": [0.5, 0.75, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "finishers apply Bleed (%a)"},
	&"mark": {"name": "Mark", "slot": "weapon", "drop": true, "trigger": "crit",
		"effect": {"kind": "apply_status", "status": Enums.Status.EXPOSED}, "a": [0.5, 0.75, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "crits apply Exposed (%a)"},
	&"crush": {"name": "Crush", "slot": "weapon", "drop": true, "trigger": "charged",
		"effect": {"kind": "apply_status", "status": Enums.Status.WEAKEN}, "a": [0.6, 0.8, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "charged blows apply Weaken (%a)"},
	&"bloodrush": {"name": "Bloodrush", "slot": "weapon", "drop": true, "trigger": "kill",
		"effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 4.0}, "a": [0.5, 0.75, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "kills make you Hastened for %s (%a)"},
	&"riposte": {"name": "Riposte", "slot": "weapon", "drop": true, "trigger": "parry",
		"effect": {"kind": "damage_buff", "secs": 4.0}, "v": [0.20, 0.30, 0.40, 0.50],
		"text": "on parry, +%v damage for 4 s"},
	&"static": {"name": "Static", "slot": "weapon", "drop": true, "trigger": "hit", "every": [5, 4, 3, 3], "long": LONG_AT_DELTA,
		"effect": {"kind": "apply_status", "status": Enums.Status.SHOCK}, "conds": [{"k": "unblocked"}],
		"text": "every %e hit applies Shock"},
	&"brace": {"name": "Brace", "slot": "armor", "drop": true, "trigger": "taken",
		"effect": {"kind": "buff_self", "status": Enums.Status.FORTIFIED, "secs": 4.0}, "a": [0.15, 0.2, 0.25, 0.30],
		"text": "taking a hit makes you Fortified for 4 s (%a)"},
	&"bulwark": {"name": "Bulwark", "slot": "armor", "drop": true, "trigger": "guard",
		"effect": {"kind": "heal"}, "v": [0.02, 0.03, 0.04, 0.05],
		"text": "a blocked blow heals %v of your HP"},
	&"salvage": {"name": "Salvage", "slot": "armor", "drop": true, "trigger": "kill",
		"effect": {"kind": "heal"}, "v": [0.02, 0.03, 0.05, 0.065],
		"text": "kills heal %v of your HP"},
	&"aegis": {"name": "Aegis", "slot": "armor", "drop": true, "trigger": "taken",
		"effect": {"kind": "barrier"}, "a": [0.10, 0.15, 0.20, 0.25], "v": [0.08, 0.08, 0.08, 0.08],
		"text": "taking a hit may raise a ward of %v of your HP (%a)"},
	&"last_stand": {"name": "Last Stand", "slot": "armor", "drop": true, "trigger": "taken",
		"conds": [{"k": "hp_below", "v": 0.35}], "effect": {"kind": "heal"}, "a": [0.3, 0.3, 0.3, 0.3], "v": [0.05, 0.08, 0.12, 0.16],
		"text": "below 35% HP, a hit may heal %v (%a)"},
	&"aether_tap": {"name": "Aether Tap", "slot": "armor", "drop": true, "trigger": "disk",
		"effect": {"kind": "mp"}, "v": [0.05, 0.08, 0.12, 0.16],
		"text": "using a disk restores %v of your MP"},
	# Fusion only (Shardkeeper recipes, GDD 22).
	&"crit_fire": {"name": "Cinder Crit", "slot": "weapon", "drop": false, "trigger": "crit",
		"effect": {"kind": "apply_status", "status": Enums.Status.BURN}, "a": [0.6, 0.8, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "crits apply Burn (%a)"},
	&"crit_water": {"name": "Rime Crit", "slot": "weapon", "drop": false, "trigger": "crit",
		"effect": {"kind": "apply_status", "status": Enums.Status.CHILL}, "a": [0.6, 0.8, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "crits apply Chill (%a)"},
	&"crit_thunder": {"name": "Storm Crit", "slot": "weapon", "drop": false, "trigger": "crit",
		"effect": {"kind": "apply_status", "status": Enums.Status.SHOCK}, "a": [0.6, 0.8, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "crits apply Shock (%a)"},
	&"crit_dark": {"name": "Blight Crit", "slot": "weapon", "drop": false, "trigger": "crit",
		"effect": {"kind": "apply_status", "status": Enums.Status.POISON}, "a": [0.6, 0.8, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "crits apply Poison (%a)"},
	&"crit_ground": {"name": "Quake Crit", "slot": "weapon", "drop": false, "trigger": "crit",
		"effect": {"kind": "apply_status", "status": Enums.Status.WEAKEN}, "a": [0.6, 0.8, 1.0, 1.0], "long": LONG_AT_DELTA,
		"text": "crits apply Weaken (%a)"},
	&"executioner": {"name": "Executioner", "slot": "weapon", "drop": false, "trigger": "crit",
		"effect": {"kind": "damage_buff", "secs": 1.8}, "v": [0.15, 0.22, 0.30, 0.38],
		"text": "on crit, +%v damage for 1.8 s"},
	&"lifeguard": {"name": "Lifeguard", "slot": "armor", "drop": false, "trigger": "taken",
		"effect": {"kind": "heal"}, "a": [0.2, 0.25, 0.3, 0.35], "v": [0.03, 0.04, 0.05, 0.06],
		"text": "taking a hit may heal %v of your HP (%a)"},
	# Step 223 (R3-18, region 3): the lab's two passive chips. "passive" never fires a BuildEvents trigger; the
	# game reads them with Equipment.lab_chip(key) where the moment happens. Lab band only (LAB_CHIP_SHARE).
	&"grounding": {"name": "Grounding", "slot": "armor", "drop": false, "lab": true, "trigger": "passive",
		"effect": {"kind": "passive"}, "v": [0.35, 0.5, 0.65, 0.8], "cap": 0.9,
		"text": "Shock on you lasts %v shorter"},
	&"plate_breaker": {"name": "Plate Breaker", "slot": "weapon", "drop": false, "lab": true, "trigger": "passive",
		"effect": {"kind": "passive"}, "v": [0.3, 0.6, 0.9, 1.2],
		"text": "+%v damage to robot plates"},
}
## Step 223: the share of chip drops from the lab band (robots and experiments) that are lab chips.
const LAB_CHIP_SHARE := 0.2
## Step 223: and the share of the rest that is Fire or Thunder resistance (lasers burn, relays shock).
const LAB_RESIST_SHARE := 0.25
## Step 223: the chance a plain robot kill drops Lab Scrap (the schematic material), and the amount.
const LAB_SCRAP := &"lab_scrap"
const LAB_SCRAP_CHANCE := 0.18
## Step 223: crafting a schematic piece at the Forge (Lab Scrap and shards, per piece) and the grade it comes in.
const SCHEMATIC_COST := {"scrap": 12, "shards": 1500}
const SCHEMATIC_GRADE := Enums.Grade.DELTA
## Fusion recipes: [family A, family B, trigger chip id, or "" for the element's crit chip]. Order does not matter.
## Keen + an Element chip makes that element's crit chip (crit_<element>); the grade is the lower of the two.
const CHIP_RECIPES := [
	[&"keen", &"element", &"crit_*"],
	[&"power", &"keen", &"executioner"],
	[&"leech", &"ward", &"lifeguard"],
]
## Bonus affix size at Alpha; scaled by ARMOR_GRADE_MULT for higher grades.
const AFFIX_STAT_BASE := {"hp": 30.0, "stat": 5.0, "res": 25.0, "crit": 0.02}
## Gold prices. Weapons and armor by grade; chips by grade; disks by id.
const PRICE_WEAPON := [100, 400, 1200, 3000, 6500, 12000, 20000]
const PRICE_ARMOR := [120, 450, 1300, 3200, 7000, 13000, 22000]
const PRICE_CHIP := [150, 900, 4000, 12000]
## The Arms Dealer and the Armory sell gear up to this grade and no higher, whatever modes are open: Delta since step 737 (owner;
## Gamma since step 197), from Hard. The Curio Trader still ends at Gamma (BuildTargets.grade_for). GDD 06, GDD 10.
const SHOP_TOP_GRADE := Enums.Grade.DELTA
## Step 731 (owner): the Arms Dealer and the Armory are a gamble. You pick the piece, the rarity rolls when you pay (`Shop.roll`),
## any of the five on any mode. Chance in % by Rarity, a shade under a plain drop's (RARITY_WEIGHTS); no bad-luck protection.
const GAMBLE_WEIGHTS := [72.0, 21.0, 5.6, 1.3, 0.1]
## The price of a try, x the grade's Common price, by grade. Alpha stays at 1 (a new player's first swap of weapon). At Gamma
## a try is 1,800-1,950 gold: a Hard clear (~35,000) is about 19 tries, 1 in 3.6 of them Rare or better; the average piece sells for under a
## quarter of its price, so buying to sell always loses (test_step731).
const GAMBLE_PRICE := [1.0, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5]
## Step 737 (owner: "the gamble would start at 8k each"): grades with a flat price a try instead, weapons and armor alike.
const GAMBLE_GOLD := {Enums.Grade.DELTA: 8000}
## What a drop turns into: weights for weapon / armor / chip / disk.
## Disks were 10 until the step 31 balance pass (6-7 a run on top of the 4 you carry).
## Playtest 1: chips drop 15% more often (the chip weight is scaled by this).
const CHIP_DROP_MULT := 1.15
const DROP_KIND_WEIGHTS := {"weapon": 47.0, "armor": 32.0, "chip": 15.0 * CHIP_DROP_MULT, "disk": 6.0}
## Playtest 1: the Spire Leviathan has 20% more base HP and 10% more Defense, on every mode.
## Step 385 (Hard pass): above Normal every region is met at your level, so the first two regions' end bosses, whose HP was set
## for early builds, fell in half the time of the later ones. Their HP is multiplied by this from Hard up. Gauges and
## breakable parts stay shares of the full HP: sized to the old HP, topples came so often that openings ate the extra HP.
const EARLY_BOSS_HP := {"Spire Leviathan": 2.0, "Gloam Matriarch": 1.75}
const LEVIATHAN_HP_MULT := 1.2
## Step 621: the Leviathan's damage by Enums.Mode, over MODE_ENEMY_DMG (its pups are left alone). Hard 2.5 is the owner's yes to the tuner's
## first proposal: it cost a Hard player half of what Normal's costs a Normal one (GDD 09 "The scorecard and the tuner").
## Step 702 (owner's yes to the critic): Very Hard 3.5 -> 2.5, Nightmare 4.5 -> 2.1. Measured for the first time, the old ones killed from full
## health: 9 and about 28 falls a fight for skilled hands. These give both modes Hard's share of a blow; the gaps and strikes make them harder.
const LEVIATHAN_MODE_DMG := [1.0, 2.5, 2.5, 2.1]
## By Enums.Mode: does every topple call its water tornado, or only the first (owner: "a bit more often", Very Hard and Nightmare)?
const LEVIATHAN_TORNADO_EVERY_TOPPLE := [false, false, true, true]
const LEVIATHAN_DEF_MULT := 1.1
## Pickups: shards and gold fly to you from this far; items need you to walk over them.
const PICKUP_MAGNET := 5.0
## Fly-in speed (m/s) at the edge of the magnet and how fast it grows per second inside it.
const PICKUP_PULL_START := 8.0
const PICKUP_PULL_ACCEL := 50.0
const PICKUP_TOUCH := 1.1
const START_GOLD := 200
## Step 198: what a killed enemy drops, per enemy level, times its reward multiplier (variants, affinity, distortion).
const ENEMY_XP_PER_LEVEL := 10
const ENEMY_SHARDS_PER_LEVEL := 4
const ENEMY_GOLD_PER_LEVEL := 2.5   ## step 261: was 3 (gold pass, GDD 22 Economy targets)

# --- Pack plays and the guard-break (step 69, GDD 17 H) ----------------------------------
## A commanderless pack picks a play every PLAY_CD s (random in the range).
const PLAY_CD := [6.0, 9.0]
## The shared tell: nobody starts a blow or special for this long after the "!" (positions only).
const PLAY_TELL := 1.2
## How long a play lasts after its tell, and how far apart pack mates may be to join one.
const PLAY_LEN := 5.0
const PLAY_RANGE := 14.0
## Collapse: below this share of the player's HP the pack closes in; rings shrink to this share.
const PLAY_COLLAPSE_HP := 0.4
const PLAY_COLLAPSE_RING := 0.6
## Flank: the two melee units stand this many degrees either side of the player's facing line.
const PLAY_FLANK_ANGLE := 80.0
## Colour packs: chance a field trip's events are re-rolled to include one when they lack it.
const COLOUR_PACK_BOOST := 0.5
## Anti-turtle: holding guard longer than this lets brutes and guards use a guard-break
## (unblockable, parryable, a clear tell), then wait GUARD_BREAK_CD before the next.
const GUARD_HOLD := 1.5
const GUARD_BREAK_TELL := 0.9
const GUARD_BREAK_CD := 5.0
const GUARD_BREAK_DMG := 1.3
const GUARD_BREAK_RADIUS := 1.8

## --- Puzzle kit (step 132; GDD 14 "Puzzles") ----------------------------------------------------
## A valve takes this long to turn (you stay in reach; walking away stops the turn).
const VALVE_TURN_SECONDS := 0.7
## Bloom plates: seconds to step on every plate, per Enums.Mode (Normal 10 s; harder modes are tighter).
const BLOOM_PLATE_SECONDS := [10.0, 9.0, 8.0, 7.0]
const BLOOM_PLATE_RADIUS := 1.1
## Rot bulbs: the fuse after a hit (the red ring), the burst's reach and share of max HP, how far
## its rot reaches to a vine wall, how long the wall takes to decay and the bulb to regrow.
const ROT_BULB_FUSE := 1.0
const ROT_BULB_BURST_RADIUS := 2.4
const ROT_BULB_SHARE := 0.08
const ROT_BULB_REACH := 3.6
const VINE_DECAY_SECONDS := 1.6
const ROT_BULB_REGROW := 20.0

## --- Dungeon events (step 134; GDD 09 "Dungeon events") ------------------------------------------
## Events a run rolls from the dungeon's event spots (6 spots, 4 events), how near a player starts one,
## and the reward multiplier per Enums.Mode (one entry per mode).
const DEVENT_PER_RUN := 4
const DEVENT_RANGE := 7.0
## Step 264 (GDD 09 Hidden-room events): sealed rooms opened a run (rolled between these, inclusive),
## and the opening tell (rumble, dust, a crack of light) before the wall falls.
const SEALED_PER_RUN := [1, 2]
const SEALED_TELL := 1.5
## Step 534: how many room kinds back the roll remembers (this session): those come up last.
const SEALED_MEMORY := 3
## Lasting injuries from hidden rooms: one entry per effect, a multiplier per stat it touches (move,
## attack_speed, dealt), shown as a HUD trait until you leave the dungeon. HR-1/HR-3 use them.
const LASTING_INJURIES := {
	&"injury": {"name": "Injury", "move": 0.85, "line": "A limp: -15% move speed until you leave the dungeon."},
	&"sand_choked": {"name": "Sand-choked", "attack_speed": 0.9, "line": "-10% attack speed until you leave the dungeon."},
}
const DEVENT_REWARD_MULT := [1.0, 1.25, 1.5, 2.0]
## Step 266 (HR-1) Cave-in vault: chests in the room (inclusive), shards/gold per chest opened (scaled by
## DEVENT_REWARD_MULT), seconds from the first lid to the seal, rocks (one every VAULT_ROCK_EVERY s, each
## warned VAULT_ROCK_WARN s on a red closing circle, the share VAULT_ROCK_AIMED of them at a player
## inside, a share of max HP), the final fall (warned VAULT_FINAL_WARN s, landing as the room seals),
## the mouth's share still open just before it seals, and seconds per rumble stage (each one deeper).
const VAULT_CHESTS := [3, 5]
const VAULT_CHEST_SHARDS := 35
const VAULT_CHEST_GOLD := 25
const VAULT_COLLAPSE := 25.0
const VAULT_ROCK_EVERY := 1.5
const VAULT_ROCK_WARN := 1.0
const VAULT_ROCK_RADIUS := 1.6
const VAULT_ROCK_SHARE := 0.1
const VAULT_ROCK_AIMED := 0.5
const VAULT_FINAL_WARN := 2.0
const VAULT_FINAL_RADIUS := 6.0
const VAULT_FINAL_SHARE := 0.2
const VAULT_GAP_LEFT := 0.12
const VAULT_RUMBLE_STAGE := 5.0
## Step 267 (HR-2) Mimic hoard: chests in the room and how many of them are mimics; what a real chest
## pays on top of its loot roll, what a slain mimic pays (HOARD_ASLEEP_MULT times over if killed before
## it woke: struck awake and slain while still emerging), all scaled by DEVENT_REWARD_MULT; the red
## circle under a waking mimic; how often a real lock glints and a mimic's drool drips (s).
const HOARD_CHESTS := [6, 8]
const HOARD_MIMICS := [2, 3]
const HOARD_CHEST_SHARDS := 15
const HOARD_CHEST_GOLD := 12
const HOARD_MIMIC_SHARDS := 25
const HOARD_MIMIC_GOLD := 20
const HOARD_ASLEEP_MULT := 2.0
const HOARD_WAKE_RADIUS := 1.6
const HOARD_GLINT_EVERY := 2.4
const HOARD_DROOL_EVERY := 2.2

## Step 271 (HR-4) Rift pocket: seconds from the first step in to the rift's close, the last RIFT_RED of
## them with the edges turning red (a tick a second), how long a pad shakes before it drops, seconds from
## the chest to being pulled home, the opening's half-width at the start and the end (m), shards/gold for
## the chest (scaled by DEVENT_REWARD_MULT; the chest itself rolls the `hidden_chest` table).
const RIFT_TIME := 40.0
const RIFT_RED := 10.0
const RIFT_PAD_WARN := 0.8
const RIFT_EXIT := 1.5
const RIFT_GAP_OPEN := 2.0
const RIFT_GAP_END := 0.3
const RIFT_SHARDS := 60
const RIFT_GOLD := 40
## Step 272 (HR-5, GDD 09 Hidden-room events): the Beast's den. Vents: DEN_VENTS of them over the room's
## cells, each a cycle of DEN_VENT_REST s then DEN_VENT_WARN s of red closing circle then a burst
## (DEN_VENT_SHARE of max HP, to players and to the Elite alike); the cycle runs DEN_FAST times faster at
## half health, and the Elite's special fires every vent at once. The pool: a rot pool rising from the back
## wall, a step every DEN_POOL_STEP s (each warned DEN_VENT_WARN s by a red ring), DEN_POOL_DPS of max HP
## a second inside. The part: DEN_PART_HITS blows. Broken: Numb on the Elite and no more special bursts.
const DEN_VENTS := 3
const DEN_VENT_REST := 4.0
const DEN_VENT_WARN := 1.2
const DEN_VENT_RADIUS := 1.7
const DEN_VENT_SHARE := 0.1
const DEN_ELITE_SHARE := 0.05
const DEN_FAST := 1.6
const DEN_POOL_STEP := 7.0
const DEN_POOL_START := 1.3
const DEN_POOL_GROW := 0.9
const DEN_POOL_MAX := 4.5
const DEN_POOL_DPS := 0.03
const DEN_PART_HITS := 3
## Step 534, the other dungeons' dens. Spire: a geyser also throws you, the tide slows you (DEN_TIDE_SLOW).
## Crucible: an arc beam in place of the pool, every DEN_BEAM_REST s, warned DEN_VENT_WARN s by a red line, then it
## turns DEN_BEAM_TURN degrees in DEN_BEAM_SWEEP s (DEN_BEAM_SHARE of max HP, once a sweep; jump it: it passes under
## feet higher than DEN_BEAM_HIGH m). Skyreach: the vents are stars that fall where you stand.
const DEN_TIDE_SLOW := 0.75
const DEN_BEAM_REST := 5.0
const DEN_BEAM_SWEEP := 3.0
const DEN_BEAM_TURN := 90.0
const DEN_BEAM_LENGTH := 12.0
const DEN_BEAM_WIDTH := 0.45
const DEN_BEAM_HIGH := 0.7
const DEN_BEAM_SHARE := 0.12
const DEN_TROPHY := &"den_trophy"
## Step 270 (GDD 09 Hidden-room events, HR-3; GDD 14 Quicksand): Sinking sands. Quicksand slows you a
## little (SAND_SLOW) and fills a sink meter in SAND_SINK_TIME s while you stand or crawl (under
## SAND_MOVE_SPEED m/s); moving faster, or leaving the sand (a jump, a slab), bleeds it at SAND_BLEED of
## the meter a second. Full: dragged under, spat out at the entrance, Sand-choked. Stepping slabs stand
## SAND_SLAB_H above the sand; SAND_SLAB_CRUMBLE of them shake SAND_SLAB_SHAKE s once stood on, drop, and
## rise again after SAND_SLAB_BACK s. Burrowers (SAND_BURROWERS, a Siltmaw each) surface every
## SAND_BURROW_EVERY s, warned by a ripple and a growing mound. SAND_VORTEX_AFTER s after the first
## step into the sand it swirls toward the plinth: a pull of SAND_PULL m/s, red ring at its lip.
const SAND_SLOW := 0.8
const SAND_SINK_TIME := 4.0
const SAND_MOVE_SPEED := 3.0
const SAND_BLEED := 0.6
const SAND_SLAB_H := 0.35
const SAND_SLAB_CRUMBLE := 0.4
const SAND_SLAB_SHAKE := 0.8
const SAND_SLAB_BACK := 8.0
const SAND_BURROWERS := 2
const SAND_BURROW_EVERY := 14.0
const SAND_BURROW_WARN := 1.6
const SAND_VORTEX_AFTER := 22.0
const SAND_PULL := 2.2
const SAND_PLINTH_SHARDS := 90
const SAND_PLINTH_GOLD := 60
## Hatching clutch: seconds to smash every cluster before the Leechlings hatch.
const DEVENT_CLUTCH_SECONDS := 20.0
## Rot bloom: seconds held inside the ring; the second marks (held) a wave comes, and a spore pulse every few seconds.
const DEVENT_BLOOM_SECONDS := 25.0
const DEVENT_BLOOM_RADIUS := 6.0
const DEVENT_BLOOM_WAVES := [6.0, 15.0]
const DEVENT_BLOOM_PULSE_EVERY := 5.0
const DEVENT_PULSE_WARN := 1.6
## Rot tide: the warning before the pool fills, then how long it stays; players above SAFE_ABOVE are out of it.
const DEVENT_TIDE_WARN := 2.5
const DEVENT_TIDE_SECONDS := 30.0
const DEVENT_TIDE_SAFE_ABOVE := 1.6
## Mycel hermit: his stock sells at this share of the usual price.
const DEVENT_HERMIT_DISCOUNT := 0.5

# --- Distorted dungeons (GDD 22, plan row B13) ------------------------------------------------
## Modifiers and curses per roll, by Enums.Mode (Normal is never distorted).
const DISTORT_MODS := [0, 3, 3, 4]
const DISTORT_CURSES := [0, 1, 2, 2]
## The mode's share of the distortion value, by Enums.Mode.
const DISTORT_MODE_VALUE := [0, 2, 4, 6]
## Every Distorted run has more Elites and Super Elites (×this; Elite surge doubles it); capped by
## VARIANT_CAP_ELITE / VARIANT_CAP_SUPER.
const DISTORT_ELITE_BOOST := 1.5
## Enemy shards, XP and gold: +this per point of distortion.
const DISTORT_REWARD_PER_POINT := 0.03
## The boss's Aether Core chance: base + per point, capped.
const DISTORT_CORE_BASE := 0.15
const DISTORT_CORE_PER_POINT := 0.025
const DISTORT_CORE_CAP := 0.6
## Restless floor: hazards' rest windows scale by this (warnings never shorten).
const DISTORT_HAZARD_REST := 0.67
## The one reroll's price in carried shards.
const DISTORT_REROLL_SHARDS := 40
## B13b. Creeping floor: every PERIOD seconds one corridor hazard grows a copy in a neighbouring
## corridor cell, at most MAX copies a run (the copies warn like any hazard).
const DISTORT_SPREAD_PERIOD := 14.0
const DISTORT_SPREAD_MAX := 6
## Borrowed floor: the second set's hazards dropped on plain corridor cells, by Enums.Mode.
const DISTORT_MIX_COUNT := [0, 3, 4, 5]
## Lanternlight: the dungeon's ambient and sun light scale by this; your lantern's reach and glow.
const DISTORT_DARK_LIGHT := 0.3
const DISTORT_LANTERN_RANGE := 15.0
const DISTORT_LANTERN_ENERGY := 2.4
## Lingering weakness: damage dealt while only the trace of Weaken is on you (a real Weaken is ×0.8).
const DISTORT_WEAKEN_RESIDUE := 0.92

# --- Laser runs (plan row R3-22, step 295; PLAN-region3 "Laser runs", GDD 14 "Laser runs") ----------
## The purge wall: its speed (m/s; run speed is PlayerController.BASE_MOVE_SPEED, 6), how far behind the start
## plate it wakes (m), the share of max HP one catch costs (Fire resistance cuts it, plus Burn), and how long it
## holds still and cannot hit again after a catch (s). A catch throws you LASER_RUN_THROW m ahead of the wall.
const LASER_RUN_WALL_SPEED := 4.0
const LASER_RUN_WALL_GAP := 8.0
const LASER_RUN_WALL_SHARE := 0.10
const LASER_RUN_HIT_AGAIN := 1.5
const LASER_RUN_THROW := 6.0
## Test Range tripwires inside a run: the wall runs this much faster for LASER_RUN_BOOST_TIME s (no alarm pip).
const LASER_RUN_BOOST := 1.2
const LASER_RUN_BOOST_TIME := 3.0
## Grade times by default, as multiples of the run's pace time (LaserRun.pace_time: a clean line at run speed that
## waits only for the gates' real timing; step 297), slowest first: Bronze, Silver, Gold. A run may set its own times.
const LASER_RUN_GRADE_MULT := [2.0, 1.55, 1.25]
## Pay by grade (none, Bronze, Silver, Gold), once per trip: shards and gold. The first Gold on a run also rolls a
## schematic (LASER_RUN_FIRST_GOLD_SCHEMATIC of the time) or else a relic.
const LASER_RUN_SHARDS := [0, 20, 40, 70]
const LASER_RUN_GOLD := [0, 15, 30, 60]
const LASER_RUN_FIRST_GOLD_SCHEMATIC := 0.5
## Adds by Enums.Mode: enemy kinds placed in the corridor when the run starts, and "sweep" for a low drone scan
## bar across it (FieldArea._pack kind names). None on Normal.
const LASER_RUN_ADDS := [
	[],
	["Splicerling", "Splicerling"],
	["Splicerling", "Splicerling", "sweep"],
	["Splicerling", "Splicerling", "sweep"],
]

# --- Aether Faults (step 401; GDD 11) -----------------------------------------------------------
## Every number here is a first guess: the owner's playtest and the balance pass set them.
const FAULT_ROOMS := 6                # ambush rooms in every Fault: the same amount of fighting at every tier
const FAULT_BASE_TIME := 660.0        # seconds on the clock, and for each extra enemy a wave brings (EXTRA_BODIES.fault): use fault_time()
const FAULT_EXTRA_TIME := 60.0
const FAULT_WARN := 60.0
## The n-th fall costs n x this many seconds.
const FAULT_FALL_COST := 15.0
## What an Elite and a Super Elite add to the meter when their room is cleared, and the most one room can add.
const FAULT_ELITE_METER := 0.02
const FAULT_SUPER_METER := 0.04
const FAULT_BONUS_CAP := 0.06
## Share of the clock left that makes the key climb 2 tiers, then 3 (1 for any time left).
const FAULT_TIER_SHARES := [0.2, 0.4]
## A Distorted clear on Nightmare is worth a key of its distortion value over this.
const FAULT_KEY_DISTORT := 3
## Step 426: moves a Royal Warden's phase must see before it can end (RP_PHASE_MOVES in its own hall): the hold must not eat the clock.
const FAULT_HOLD_MOVES := 1
## Step 410 (docs/PLAN-top-tier.md D3, D7): a Fault closed inside the clock at this tier or higher pays one Faultglass, and
## every FAULT_CACHE_EVERY-th of them a themed cache: one Mythic in a theme you pick, always of FAULT_CACHE_GRADE.
const AETHERFORGE_TIER := 6            # 60% of the measured ceiling, about tier 10 (GDD 09)
const AETHERFORGE_COST := 5            # Faultglass
const AETHERFORGE_BONUS := 0.25        # of the piece's own ATK or armor stats
const FAULT_CACHE_EVERY := 10
## Step 439: chip attempts the week's first timed close of the weekly Fault pays on top of the usual one (and a
## Blightseed of your choice).
const WEEKLY_TRIES := 3
const PURE_CUT_TIER := 9               # 90% of the ceiling (step 418): the first timed Fault here pays a Pure Cut,
const PURE_CUT_CHANCE := 0.05          # each later one this often
const FAULT_CACHE_GRADE := Enums.Grade.OMEGA

# --- The Long Wager (step 397; GDD 23) --------------------------------------------------------
## Every number here is a first guess: the owner's playtest and the balance pass set them.
## Pay of the n-th wave cleared in a run = WAGER_PAY x n x (1 + the stakes carried) x WAGER_MODE_PAY.
const WAGER_PAY := 10.0
const WAGER_MODE_PAY := [1.0, 1.5, 2.0, 2.5]
## What a modifier adds to every later wave's pay, by size (mild, medium, nasty); a rank adds it again.
const WAGER_STAKE := [0.10, 0.20, 0.30]
## Different modifiers a run can carry; from then on every offer ranks up one you have.
const WAGER_SLOTS := 6
const WAGER_MAX_HUNTERS := 2
## Two waves are worth one Overload level (OVERLOAD_HP_BASE, OVERLOAD_DMG_BASE).
const WAGER_WAVES_PER_LEVEL := 2.0
## Bodies: a wave's threat grows by this share per wave, up to the cap; at most WAGER_ALIVE stand at once.
const WAGER_GROWTH := 0.07
const WAGER_GROWTH_MAX := 2.2
const WAGER_ALIVE := 16
const WAGER_DRIP := 0.3               # seconds between two arrivals
## Healed at each break (share of max HP), and the disks a whole run allows.
const WAGER_BREAK_HEAL := 0.15
const WAGER_FRAME := 0.75             # how far the camera pulls back, as a share of the arena's side
const WAGER_DISKS := 5
## The arena's own vents and every modifier: a hit from above this share of max HP never kills.
const WAGER_SAFE_HP := 0.15
const WAGER_HUNTER_GAP := 1.0         # after a Hunter hits you, none can for this long
## Rolling tide: seconds between waves (less per rank, never below the floor), the wave itself.
const WAGER_TIDE_EVERY := 12.0
const WAGER_TIDE_RANK := 1.5
const WAGER_TIDE_MIN := 6.0
const WAGER_TIDE_TELL := 1.2
const WAGER_TIDE_SPEED := 6.5
const WAGER_TIDE_WIDTH := 1.3
const WAGER_TIDE_HEIGHT := 0.6
const WAGER_TIDE_SHARE := 0.10
## The crown: how far it wards, wider per rank, and what the warded take.
const WAGER_CROWN_REACH := 6.0
const WAGER_CROWN_RANK := 1.0
const WAGER_CROWN_MAX := 12.0
const WAGER_CROWN_WARD := 0.5
## Weakening kills: damage lost per kill, more per rank, never past the floor; the well's radius.
const WAGER_WEAKEN := 0.10
const WAGER_WEAKEN_RANK := 0.03
const WAGER_WEAKEN_FLOOR := 0.5
const WAGER_WELL_RADIUS := 2.0
## Pickpocket: when it comes, what it takes (more per rank), how long you have, its speeds and HP.
const WAGER_THIEF_AFTER := 5.0
const WAGER_THIEF_SHARE := 0.10
const WAGER_THIEF_RANK := 0.05
const WAGER_THIEF_SHARE_MAX := 0.35
const WAGER_THIEF_TIME := 15.0
const WAGER_THIEF_HUNT := 12.0        # it gives up if it can't reach you in this long
const WAGER_THIEF_RUN := 7.0
const WAGER_THIEF_FLEE := 5.2
const WAGER_THIEF_HP := 1.3
## Storm chaser: seconds between storms, their life, pace (faster per rank), size and tick.
const WAGER_STORM_EVERY := 3.0
const WAGER_STORM_LIFE := 9.0
const WAGER_STORM_MAX := 3
const WAGER_STORM_SPEED := 3.0
const WAGER_STORM_RANK := 0.3
const WAGER_STORM_SPEED_MAX := 4.5
const WAGER_STORM_SIZE := 0.62
const WAGER_STORM_SHARE := 0.07
## Your shadow: how far behind it walks (closer per rank), its reach and its touch.
const WAGER_SHADOW_DELAY := 3.0
const WAGER_SHADOW_RANK := 0.3
const WAGER_SHADOW_MIN := 1.5
const WAGER_SHADOW_REACH := 1.0
const WAGER_SHADOW_SHARE := 0.15

# --- Attack timing (step 562, GDD 17 H) -----------------------------------------------------------
## The least time between two enemies' contacts on one player, by mode (the owner's numbers; never under 0.70: a parry that caught
## nothing leaves PARRY_COOLDOWN before the next).
const CONTACT_GAP := [0.85, 0.80, 0.75, 0.70]
const CONTACT_SLACK := 0.08           # booked this much wider: contacts fall on physics ticks, and a run or a shot is a tick or two off
const CIRCLE_APART := 3.0             # m between the centres of two enemies' live circles on one player
const ATTACK_RETRY := [0.2, 0.35]     # s before an attack that didn't fit is tried again (its token given back)
const TOKEN_STARVE := 3.0             # s an enemy has wanted a slot after which it goes before everyone


# --- Ordeals (step 571, revision 1 O1; GDD 22 "Ordeals", GDD 09 "The Tide Bell") ---------------------
## Ascendancy points for an Ordeal and for its Hard version (the owner may change both after playing; MAX_POINTS caps them).
const ORDEAL_POINTS := 1
const ORDEAL_HARD_POINTS := 1
const ORDEAL_WIN_SHOW := 4.2          # s the win is shown before you stand at the door again
const ORDEAL_FAIL_SHOW := 0.9         # ... and a lost try: over at once, so the next one is
const ORDEAL_PITCH := 36.0             # and how low it looks from, so what stands round the ring is seen
const ORDEAL_FRAME := 1.08            # how far the camera pulls back, as a share of the ring's width
## The Tide Bell (OrdealTideBell; its rhythm is a table there).
const ORDEAL_BELL_TIME := 210.0
const ORDEAL_BELL_REST := 1.6         # s of quiet after a bell
const ORDEAL_BELL_HEAL := 0.1         # share of max HP a bell gives back
const ORDEAL_BELL_BLOW := [0.055, 0.08]   # an echo's blow as a share of your max HP: Normal, Hard and up
const ORDEAL_ECHO_BACK := 1.6         # s until a fallen echo is back
## The Ordeals of step 572. Every pair is [Normal, Hard and up]; blows are shares of your own max HP.
## The Lantern Rite (OrdealLanternRite; its waves are a table there).
const ORDEAL_RITE_TIME := 180.0
const ORDEAL_LIGHT_SECS := [9.0, 7.5]       # s a guardian holds a lantern's light: the time you have to reach the second
const ORDEAL_LANTERN_REFILL := [7.0, 8.0]   # s a spent lantern stays dark
const ORDEAL_HUSK_BLOW := [0.095, 0.1]
const ORDEAL_HUSK_HEAL := 0.12              # share of max HP a fallen husk gives back
# The Cold Core (step 572): s on the clock, a fence's touch in seconds and as a share of max HP, and what a breaker gives back.
const ORDEAL_CORE_TIME := [59.0, 61.0]   # Hard's laps take 5 s longer, so its clock forgives one slip where Normal's forgives nearly two (step 570)
const ORDEAL_FENCE_SECS := 5.0
const ORDEAL_FENCE_HIT := [0.25, 0.28]
const ORDEAL_BREAKER_HEAL := 0.06
# The Star Stair (step 572): s for all of it, s a guardian stays open, a lantern's refill, its blows and what an isle gives back.
const ORDEAL_STAIR_TIME := 180.0
const ORDEAL_STAIR_OPEN := [14.0, 11.5]
const ORDEAL_STAIR_REFILL := 5.0
const ORDEAL_STAIR_BLOW := [0.13, 0.15]
const ORDEAL_STAIR_HEAL := 0.2


# --- The leaf skimmer (step 623; GDD 09 "The leaf skimmer"): Gloamfen's signature ride -------------------
## The leaf's pace (m/s): left alone, pushed on, held back. A run is about 6.
const RIDE_PACE := 10.0
const RIDE_PACE_FAST := 12.0
const RIDE_PACE_SLOW := 6.5
const RIDE_ACCEL := 14.0
## How fast you steer across (m/s), how quickly that comes on, and how far either side of the lane's middle the leaf may go (m).
const RIDE_STEER := 8.0
const RIDE_STEER_ACCEL := 45.0
const RIDE_HALF := 3.4
## Standing on the leaf this long casts it off; step back ashore before that and it stays.
const RIDE_CAST_OFF := 0.7
## A root: the share of the pace it leaves you, s to win it back. Another inside that time tips you in (Tuning.FALL_HP_SHARE).
const RIDE_BUMP := 0.35
const RIDE_BUMP_SECS := 0.9
const RIDE_KNOT := 1.5           # m from a root knot's middle that touches it
const RIDE_BAR_CLEAR := 0.4      # m your feet must be over the leaf to clear a low root
## Leaping ashore: steering at the bank from the lane's edge, up to this far (m).
const RIDE_LEAP := 9.4
## Lights: how near is caught (m), what each pays (once a trip) and all of them in one ride (once a trip): 38 in all.
const RIDE_CATCH := 1.5
const RIDE_LIGHT_PAY := 3
const RIDE_ALL_BONUS := 8
## The view leans this far ahead along the ride (m) and draws back this much.
const RIDE_LOOK := 6.0
const RIDE_LOOK_BACK := 8.0


# --- Waysides (step 564, revision 1 F1; GDD 09 "Waysides") ---------------------------------------
const WAYSIDE_STEP := 1.0              # m between the route's samples (the quiet audit and placement)
## Something within WAYSIDE_SEEN m of the main route counts as something to do there; a run of route with
## nothing is "quiet". The goal is none over WAYSIDE_QUIET_MAX m, siege ground (within WAYSIDE_SIEGE_GROUND m
## of a lane, ward or the Wardheart) aside.
const WAYSIDE_SEEN := 14.0
const WAYSIDE_SIEGE_GROUND := 10.0
const WAYSIDE_QUIET_MAX := 40.0
## How many a trip has, and how far apart they stand.
const WAYSIDE_MIN := 3
const WAYSIDE_MAX := 5
const WAYSIDE_APART := 24.0
const WAYSIDE_APART_TIGHT := 14.0         # ..when only that fills what one left of a long quiet run
const WAYSIDE_TRY_EVERY := 9.0           # m of route between the places placement tries
const WAYSIDE_ENOUGH := 250              # fewer places than this and placement looks a second, finer time
const WAYSIDE_LOOKS := 3                 # sets of places looked at, at most, before a trip goes with fewer than WAYSIDE_MIN
const WAYSIDE_TRIES := 8                 # choices made from those places; the one leaving least quiet is kept
## Room they keep: from packs, events, ambushes and trip zones, from other markers and props, from siege
## ground, from the portal home, and from the main route (so the walk past never springs one).
const WAYSIDE_CLEAR_PACK := 12.0
const WAYSIDE_CLEAR_MARK := 7.0
const WAYSIDE_CLEAR_SIEGE := 10.0
const WAYSIDE_CLEAR_HOME := 12.0
const WAYSIDE_OFF_ROUTE := 3.8
## Pay is small on purpose: a whole wayside is about a third of a field event's shards, with no chest.
## Launch line: 2 to 4 pads, this far apart (centres), three shards in the air over each throw.
const WAYSIDE_LAUNCH_STEP := Vector2(8.0, 9.4)
const WAYSIDE_SHARD_PAY := 3
const WAYSIDE_SHARD_CATCH := 1.8
## Gust lane: how much faster the wind carries you, its half width, its lights and what each pays.
const WAYSIDE_GUST_MULT := 1.6
const WAYSIDE_GUST_HALF := 2.0
const WAYSIDE_LIGHT_EVERY := 5.5
const WAYSIDE_LIGHT_PAY := 4
## Every shard or every light of one: this many more, once.
const WAYSIDE_ALL_BONUS := 8
## Step 568 (F3). How much placement wants each kind: small ones cover less of a quiet stretch, so they pull harder.
const WAYSIDE_PULL := {&"launch": 1.3, &"gust": 1.7, &"hops": 2.6, &"herd": 1.2, &"ruin": 2.1}
const WAYSIDE_REPEAT := 0.35              # ..and a kind already placed this trip pulls this much as hard
## Hop trail: pads, the first top and the climb from one to the next (m), the gap between their edges, the chest ledge's climb,
## s you may stand on one before it goes, its warning shake, and what each first landing pays. The chest rolls DROP_TABLE.wayside.
const WAYSIDE_HOPS := Vector2i(5, 7)
const WAYSIDE_HOP_FIRST := 0.8
const WAYSIDE_HOP_RISE := 0.42
const WAYSIDE_HOP_GAP := Vector2(1.5, 2.2)
const WAYSIDE_HOP_STAND := 2.4
const WAYSIDE_HOP_WARN := 0.7
const WAYSIDE_HOP_PAY := 2
## Stampede: how many run (the golden one with them), how near you wake them, their pace, the golden one's dash and stumble
## (m/s; WAYSIDE_GOLD_BEAT s of each), how near counts as a touch, and what a touch of one and of the golden one pays.
const WAYSIDE_HERD := 18
const WAYSIDE_HERD_WAKE := 7.0
const WAYSIDE_HERD_PACE := 4.8
const WAYSIDE_GOLD_PACE := Vector2(7.2, 1.6)
const WAYSIDE_GOLD_BEAT := 0.9
const WAYSIDE_HERD_TOUCH := 0.9
const WAYSIDE_GOLD_TOUCH := 1.3
const WAYSIDE_HERD_PAY := 1
const WAYSIDE_GOLD_PAY := 22
## Leaning ruin: the steps' climb (m), the gap between their edges, how far from the tower's middle they stand, s a step holds you
## and s until it is back, and the prize on top.
const WAYSIDE_RUIN_RISE := 0.9
const WAYSIDE_RUIN_GAP := 1.6
const WAYSIDE_RUIN_ROUND := 3.7
const WAYSIDE_RUIN_HOLD := 1.1
const WAYSIDE_RUIN_BACK := 3.0
const WAYSIDE_RUIN_PAY := 36
## Step 671: the sizes. Steps bottom first: c cracks after WAYSIDE_RUIN_HOLD s, s after WAYSIDE_RUIN_HOLD_SHORT, m slides
## WAYSIDE_RUIN_SLIDE m round the tower and back, L is the resting ledge. gaps: the gap before each step (from a sliding step's far end; the
## small one uses WAYSIDE_RUIN_GAP). round: how far out they stand. core, crown: the tower's radius at the foot, half the crown's width.
const WAYSIDE_RUIN_SIZES: Array[Dictionary] = [
	{"steps": "cccc", "round": WAYSIDE_RUIN_ROUND, "core": 1.35, "crown": 1.4, "pay": WAYSIDE_RUIN_PAY},
	{"steps": "ccscmsc", "gaps": [0.0, 1.6, 1.8, 1.7, 1.6, 1.6, 2.0], "round": 4.2, "core": 1.45, "crown": 1.5, "pay": 52},
	{"steps": "ccsmcLscmsc", "gaps": [0.0, 1.6, 1.9, 1.6, 1.6, 1.8, 2.0, 2.2, 1.6, 1.6, 2.2], "round": 4.8, "core": 1.6, "crown": 1.8, "pay": 66,
		"chest": "wayside_tall"},
]
const WAYSIDE_RUIN_HOLD_SHORT := 0.8
const WAYSIDE_RUIN_SLIDE := 1.7
## Share of the ruins that are [middle, tall] by Enums.Mode, and what each region past the first adds.
const WAYSIDE_RUIN_BIG: Array[Vector2] = [Vector2(0.24, 0.05), Vector2(0.30, 0.09), Vector2(0.35, 0.13), Vector2(0.40, 0.17)]
const WAYSIDE_RUIN_BIG_REGION := Vector2(0.05, 0.03)
## How far round the place it was offered a big one looks for room (m).
const WAYSIDE_RUIN_PULL := 3.0             # on a trip that rolled a big one, how much harder it pulls than the small ones standing in
const WAYSIDE_RUIN_LOOK: Array[float] = [3.0, 6.0, 9.0]
## A fall on the tall one is caught this far under the ledge (m), unless you are this far outside the ring of steps: then you meant to leave.
const WAYSIDE_RUIN_CATCH := 1.6
const WAYSIDE_RUIN_CLEAR := 3.6
const WAYSIDE_RUIN_GRACE := 2.0            # s after a return in which walking off the ledge is caught too
## The view of a climb: metres back, degrees down on the near side of the tower, and the least and most on the far side (as much as it takes
## to look over the shaft still above you).
const WAYSIDE_RUIN_VIEW := 18.0
const WAYSIDE_RUIN_PITCH := 48.0
const WAYSIDE_RUIN_PITCH_FAR := Vector2(62.0, 82.0)
## Chains: how often a finished field event wakes one more wayside, how far off it may be (straight line; the walk there at most
## WAYSIDE_CHAIN_WALK m), how many places a trip keeps ready, the light's pace, how far ahead of you it waits, s before it goes on
## alone, and what finishing a chained one adds.
const WAYSIDE_CHAIN_CHANCE := 0.34
const WAYSIDE_CHAIN_REACH := Vector2(22.0, 80.0)
const WAYSIDE_CHAIN_WALK := 120.0
const WAYSIDE_CHAIN_SPOTS := 7
const WAYSIDE_CHAIN_PACE := 11.0
const WAYSIDE_CHAIN_AHEAD := 9.0
const WAYSIDE_CHAIN_PATIENCE := 20.0
const WAYSIDE_CHAIN_BONUS := 10


# --- Jobs for waiting enemies (step 566, revision 1 C3; GDD 17 H "Jobs") --------------------------
const JOB_EVERY := 0.4                # s between looks at who waits and what they do about it
const WAY_EVERY := 0.1                # s between checks that the jobs still leave a way out
const JOB_CROWD := 3                  # fewer awake enemies than this on a player: nobody takes a job
const JOB_KEEP := 3.0                 # s a blocker keeps its side before it looks again
const JOB_BLOCKERS := 3
const WAY_OUT := 90.0                 # degrees round the player the jobs always leave free, in one piece
const HERD_CD := [6.0, 9.0]           # s between two herding shots at one player
const HERD_WARN := 1.0
const HERD_RADIUS := 1.2
const HERD_CLEAR := 3.0               # m from the player and from any live circle to the edge of a herding shot's circle
const FENCE_MAX := [1, 1, 2, 2]       # fences up on one player at once, by mode (the owner's)
const FENCE_CD := [9.0, 13.0]         # s from one fence to the next
const FENCE_WARN := 1.0
const FENCE_TIME := 4.0
const FENCE_LENGTH := 5.0
const FENCE_DIST := 3.5               # m from the player when it is raised (3 to 4)
const FENCE_BLOWS := 3
const FENCE_SHARE := 0.03             # of max HP for crossing it (Hard and up: FloorHazard.share_mult)
const FENCE_SLOW := 0.65              # pace, for FENCE_SLOW_TIME s after crossing
const FENCE_SLOW_TIME := 1.0

# --- A waiting job of each kind's own (step 580, docs/PLAN-waiting-jobs.md; GDD 17 H) --------------
const KIND_JOBS_MAX := 2              # going on at once round one player, never two the same (the owner's "how busy" dial)
const KIND_JOB_GAP := [3.0, 5.0]      # s from the start of one to the next
const KIND_JOB_CD := [10.0, 14.0]     # s before the same enemy does its job again
const JOB_OPEN := 1.2                 # s an enemy sprawls, Exposed, when its job is spoiled
const JOB_NIP_TELL := 0.65            # the red circle of the light blow a few jobs end in
const PRESS_PACE := 1.4               # m/s a Brinecrab leans you back
const SPOTTED_PACE := 1.15            # the pack's pace for 3 s once a Sentry's beam has held you
const EMBER_WARD := 0.10              # of its max HP, on a Hexlantern's most hurt friend
const NURSE_HEAL := 0.01              # of its host's max HP a second
const NURSE_CAP := 0.08               # and at most, however many nurse it
