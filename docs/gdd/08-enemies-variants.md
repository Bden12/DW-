# 08 · Enemies & variants

## Enemy design rules
- Each enemy type has a clear silhouette, one or two readable attacks and **one telegraphed special**.
- Enemies come in packs, mixing roles: **brute** (tanky, slow), **skirmisher** (fast, low HP), **ranged**, **caster** (spells, ground telegraphs), **support** (heals or buffs others).
- Enemy level comes from the zone's level band and the mode ([10](10-difficulty.md)).

## Variants
Any enemy type can spawn as a stronger rank. The roll happens per spawn.

| Rank | Chance (Normal) | Hard | Very Hard | Nightmare | Marker |
|---|---|---|---|---|---|
| Normal | remainder | | | | none |
| **Rare** | 5% | 6% | 7% | 8% | Blue tint, small aura, **+15% size** |
| **Elite** | 1.25% | 1.9% | 2.5% | 3.1% | Gold tint, **+45% size**, name plate |
| **Super Elite** | 0.4% | 0.7% | 1.1% | 1.5% | Red-black aura, **+80% size**, unique name, sound sting on spawn |

Each rank up is **physically bigger**, so you can read the threat at a glance. Bigger bodies also reach further with melee and slam over a wider area.

Overload adds +0.125% to Elite and +0.08% to Super Elite odds per level, capped at Elite 7.5% and Super Elite 5% (step 139: Elites a little more common, Super Elites about four times as common).

| Rank | HP | Damage | DEF/SPI | XP | Shards | Gold | Extra |
|---|---|---|---|---|---|---|---|
| Normal | ×1 | ×1 | ×1 | ×1 | ×1 | ×1 | n/a |
| Rare | ×2.5 | ×1.3 | ×1.2 | ×3 | ×3 | ×3 | +1 status on hit |
| Elite | ×6 | ×1.7 | ×1.4 | ×8 | ×8 | ×8 | 1 random **elite trait** |
| Super Elite | ×15 | ×2.2 | ×1.6 | ×25 | ×25 | ×25 | 2 elite traits, summons a few adds |

On **Nightmare** an Elite's and Super Elite's damage counts x0.8 (step 390, `Tuning.ELITE_MODE_DMG`): their telegraphed specials could kill an entering player from full HP.
A *Volatile* corpse and a flashfire take at most half a player's max HP on every mode (`Tuning.BLAST_CAP`).

**Elemental affinities** are a second, separate roll (8% / 12% / 16% by mode, 25% for Elites, always
for Super Elites): Venom, Ember, Frost or Shade. An affinity enemy deals its element, carries its status
on every blow that lands, leaves a field where its specials land, and pays ×1.5 rewards. See
[17 B](17-phase-2.md#b-elemental-affinities-colour-variants).

**Elite traits** (examples): *Volatile* (explodes on death; telegraphed), *Hasted*, *Shielded* (takes 50% damage until its shield breaks), *Vampiric*, *Frenzied* (enrages at 30% HP), *Warded* (+300 to all resistances).

## Slice enemy roster (placeholder names)
| Enemy | Role | Element | Special (telegraphed) |
|---|---|---|---|
| **Gristlehop** | Skirmisher | Neutral | Pounce: a real leap onto a small circle |
| **Mirebulb** | Caster | Water | Plants 3 burst bulbs (circles) |
| **Rustcarapace** | Brute | Ground | Rolling charge (line) |
| **Stormwing** | Ranged flyer | Thunder | Dive along a line |
| **Hexlantern** | Support | Dark | Shields nearby allies (ring) |

**Mini-boss:** *Sluiceguard*, an armored gate-keeper. **Boss:** *The Spire Leviathan*, a storm-serpent in four flooded wells (see [18](18-bosses.md), which also sets the rules every boss follows: a loop with an opening, a break gauge, a breakable part, three phases that change the arena).

## Behaviour (step 22)
Each kind fights its own way. The numbers live in `EnemyProfiles.DATA`
(`scripts/enemies/enemy_profiles.gd`), the moves in `EnemyMoves` (`scripts/visuals/enemy_moves.gd`).
The approach follows common action-game practice: separate detection and leash radii, attacks
built as tell → blow → recovery (the recovery is the punish window), and a cap on how many
enemies attack at once.

**Perception.** A sentry (a field pack, a dungeon patrol) only wakes when it **sees** you (within
its sight, inside its view cone, with a clear line: walls and terrain block it) or **hears** you
(within its hearing radius while you're moving faster than a creep, 1.5 m/s). It first
**notices** you: a "?" pops up and it turns toward you for its notice time. Then it commits with
a "!" and wakes its pack. Hitting it wakes it at once. You can sneak up on most kinds from
behind by walking slowly.

**Leash.** Once you are past its leash distance from home, and it has followed you more than half
that far, it gives up ("..."). It walks home at a brisk pace, heals to full and goes back to
watching. Hit it on the way back while you're near its home and it turns and fights again.
Bosses never leash, and nor does anything shut in a sealed ambush room with you (it would
stand guard at home, healed, and the room would never open).

**Attack slots.** Only **3 enemies may be winding up a blow** on a player at once, and only 2
may be shooting. The rest hold a ring around you, sidestepping, until a slot frees up after a
blow's recovery. Bosses ignore slots. Since step 566 those who wait take **jobs** by their `pack_roles`: they block
your open side, land a shot beside you or raise a fence, and always leave a quarter round you free (GDD 17 H Jobs). Since step 580
each kind also has a job of its own (dare, brace, gust, snatch...); spoil it and the enemy is caught out (GDD 17 H "Jobs of their own").

**Movement.** Enemies never teleport. Leaps, rolls, dives, charges and blinks are real moves
along the ground: they collide with walls, and they hit each player in their path once.

| Kind | Sight / cone / hearing | Notice | Leash | Pattern | Basic attack | Special (tell → blow → recovery) |
|---|---|---|---|---|---|---|
| **Gristlehop** | 9 m / 140° / 5 m | 0.3 s | 18 m | **Skirmish**: zig-zags in, bites, hops straight back out. Without a slot it circles at 3.4 m | Coil 0.35 s → bite (blockable) → hop back | **Pounce** (3–8 m, every 5–7 s): crouches, then leaps 0.35 s through the air and lands on the circle (unblockable) |
| **Rustcarapace** | 7 m / 100° / 7 m | 0.8 s | 14 m | **Brute**: walks where it faces and turns slowly (2.2 rad/s), so you can get round its side. Blows need you in front of it | Head lowered 0.75 s → horn jab | **Roll** (4–11 m, only if already facing you, every 6–9 s): curls up (1 s, line telegraph), rolls down the line at 11 m/s, then is **dazed 1.3 s** |
| **Mirebulb** | 10 m / 160° / 4 m | 0.5 s | 12 m | **Caster**: roots itself 5.5–9 m away, backs off if you close in | Spit bolt (fires on the spit's contact frame, unblockable spell) | **Bulbs** (every 7–9 s): sinks and plants 3 bursting circles, one under you. **Puff** (within 2.8 m, every 4 s): squashes and bursts, small damage and a shove away |
| **Stormwing** | 14 m / 220° / 6 m | 0.25 s | 24 m | **Orbit**: circles you at 8 m in the air, turning back the other way every few seconds | Spit bolt (blockable) every 1.6 s | **Dive** (4–12 m, every 6–8 s): rears up wings flared (1 s, line telegraph), dives along the line at 18 m/s and out the far end |
| **Hexlantern** | 11 m / 360° / 8 m | 0.6 s | 16 m | **Support**: hides behind its allies (3 m past their middle, seen from you); alone, it keeps 8–11.5 m off. Its "!" wakes every sentry within 14 m | Hex bolt every 3 s | **Ward** (allies near or hurt, every 7–9 s): lifts its arms, barrier of 25% max HP on every ally in 7 m. **Blink** (within 3.5 m, every 6 s): shrinks to nothing and reappears 7 m away, toward its allies |
| **Custodian** (mini-boss, step 249) | 14 m / 160° / 10 m | 0.5 s | never | **Guard**, turns slowly (1.3), robot (6 plates, soft back) | Wind-up 0.75 s → shield bash with a 9 m shove (`cu_bash`, contact 0.3) | Rotates **Lockdown** (a ring of four posts that closes in; always ends in a **vent**: open 2.5 s, x1.5 damage, gauge x2) and a low **sweep** beam (jump it). Shock short-circuits fill its break gauge. Step 680: its gantry fights too (a coolant curtain, shock plates), and soaked on a live plate it short-circuits; [09](09-world-dungeons.md). Drops nothing itself: clearing the gantry frees generator 3 |
| **Thornwarden** (mini-boss, step 149) | 10 m / 140° / 8 m | 0.5 s | never | **Brute**, ring 4 m, turns slowly (1.3) | Wind-up 0.75 s → maul smash (`tw_smash`, contact 0.3) | **Bark** on its front 140°: blows and shots from there do 50% (`Tuning.THORNWARDEN_BARK_MULT`, the claw-guard hook; "Bark!" and a block pose say so); from behind they do full. Rotates **Thorns** (3 red lines fanned ±22°, 0.8 s → thorns rip up them), **Uproot** (heaves 1.1 s over a red lane, charges down it at 12 m/s; however it ends, wall or not, it is **stuck** in the mud 2.5 s (`THORNWARDEN_STUCK`): bark open all round and +50% damage (`THORNWARDEN_OPEN_MULT`)), **Roots** (7 red circles in a ring at 4.2 m, 1.1 s → roots that Bind). The order keeps a bind from ever feeding the charge. Step 680: his room fights too (briars, hedges from half health, rot bulbs that bring him to his knees; [09](09-world-dungeons.md) "The Thornwarden"). Drops nothing itself: clearing its room drops the Rot Key |
| **Patient Nine** (mini-boss, step 246, R3-15) | 12 m / 160° / 10 m | 0.4 s | never | **Skirmish** (an experiment: Burn ×1.5), ring 3.2 m, hops back | Wind-up 0.5 s → claw swipe (`pn_swipe`, contact 0.22) | Own loop (`PatientNine`), pipe run first. **Pipe run**: crouch 0.45 s, hops into the nearest tank's mouth, a bulge and sparks run along the overhead pipes (tank → hub → tank, a real path, out of reach) to the tank nearest you; a red circle (2.6 m, up to 3 m toward you) at that mouth for 0.8 s (`Tuning.PN_BURST_TELL`), then it bursts out (unblockable). A burst that catches nobody leaves it **stuck** 2.5 s (`PN_STUCK`): ×1.5 damage (`PN_OPEN_MULT`), break gauge ×2 (`PN_OPEN_GAUGE`). Broken tanks still serve as pipe mouths. **Pounce chain**: three red lines and pounces (4.5, 4.5, 9 m), two Shock puddles each. **Graft surge** (below 50%, every 9 s while an unbroken tank is left): hops to one, gulps 1.2 s (`PN_GULP`), heals 10% (`PN_HEAL`) and drains it; smash the tank first and it gets nothing ("Denied!"). **Break gauge** 20% of max HP (×1.25 each time) → toppled 3 s. Phase 2 (50%): it opens on the hub slam (step 374), and the pen's two coolant vents wake. **Room and gates** (step 664): wall lasers from the start, 2 Elites at 75%, a Super Elite at 25%, shielded meanwhile ([18](18-bosses.md) "Patient Nine's pen"). **Size** (step 655): drawn 1.8× (`PatientNine.MODEL_SCALE`), capsule 0.9 m, hit radius 1.2 m (the tank rim it wears), 3.3 m tall; the pounce lane is 2.4 m wide (`POUNCE_WIDTH`, hit to match; was 1.8) |
| **Gloam Matriarch** (boss, step 156) | — (the arena) | — | never | Own `Stage` machine (`GloamMatriarch`, GDD 18) | none: she only leaps | Croak 1.2 s over a red shadow → **leap** (an arc, out of reach) → belly-flop (unblockable, toxic pool) → **sunk** 3 s (the opening: ×1.5, gauge ×2, sac open). **Tongue lash** down a red lane cut by pillars; a miss **lodges** 2 s. Bloom (65%): the mere rises, spore blooms on the islands, **poison rain** from the sac. **Venom sac** 12% HP from behind or while open; burst: no rain, smaller pools. Step 391: mudwaves, a guardable **bite**, the **Hunt** from under the mud, leaps 1/2/3 in a row, a tongue round a **pillar** pulls it down on her (5 s, ×2), and she eats live frogs to heal. Step 711: slow shots all through it (fans, rings, a spiral, a rain that drives in from the far wall), hardly any waiting |
| **Sluiceguard** (mini-boss) | 10 m / 140° / 8 m | 0.5 s | never | **Brute**, ring 4 m | Wind-up 0.6 s → swing | **Armoured** (step 74): takes 50% damage (`Tuning.SLUICEGUARD_GUARD_MULT`) unless it was parried in the last 4 s (`SLUICEGUARD_OPEN`); a steel-blue bubble shows it, "Guarded" says so, a parry cracks it ("Guard broken!"). Its melee is keyed (`sg_swing`, contact 0.9) so the blow lands when the swing does. Parry hint (step 84): the first meeting shows a HUD tip with the real block button (save flag `tip_sluiceguard`); each strike flashes a "◆ PARRY ◆" icon and chime as the parry window opens. Rotates Shield Charge (shield up 1 s → charges down the line at 14 m/s), Floodgate (circle round itself), Sluice Jets (braces, four jets in a cross or an X). **Size** (step 636): drawn 1.4× (`Sluiceguard.MODEL_SCALE`), capsule 1.26 m, hit radius 1.33 m, 2.94 m tall; the charge lane is 3.2 m wide (`CHARGE_WIDTH`, hit to match). **Retinue** (step 240): each rises with a Warden or Mender bound to it like a Warcaller's (`leads_underling`: it takes one without commanding a squad; its Mender heals it at half rate, `MENDER_BOSS_MULT`), an Elite (none on Normal, two at most above: `SLUICE_ELITE_COUNT`, step 704) and a Rare (`DrownedSpire.sluice_wave`) |

**Second specials (step 74).** Two kinds gained a move that alternates with their first (every 2nd special, `*_every` in the profile):
- **Siltmaw, tunnelling heave** (`Enemy._heave`): it sinks, a red lane runs from it through you and fills for the tell while the ripple tunnels along it; at the end the whole lane heaves, hurting and flinging aside whoever is still in it (step out sideways), and it surfaces at the far end (`heave_length` 8 m, `heave_width` 1.7 m). Its punish window is longer than after a burst.
- **Brinecrab Sentinel, scuttle** (`Enemy._scuttle`): it crouches over a red lane beside you, side-steps fast down it (blockable; hits whoever is in the lane; a wall that side flips it), then sweeps its claw in a red cone (`sweep_tell` 0.5 s) with its front open throughout. The second tell is the cue; the long recovery is the punish.

Elite and difficulty multipliers still shorten every tell and recovery (`windup_mult`). Field packs
use their kind's senses as they are; an Elite-led event pack sees 15% further, and dungeon
patrols 10% less far (the corridors are tight).

## The Rampager (rampaging Elite)
A variant any ordinary kind can take, `Rampage` (`scripts/enemies/rampage.gd`; `can_rampage`
excludes bosses, commanders, underlings, plants, burrowers and mimics): an Elite of that kind named
"Rampaging". The field area rolls one from the kinds in its packs, standing by one of them (`FieldArea.RAMPAGER_CHANCE`, 20% a trip). A message announces it when you arrive (step 262), and a second small pack of `RAMPAGER_EXTRA_PREY` (3) of the field's kinds gathers on the far side of that pack, so it has prey to feed on. It idles until a
player is within 34 m, then tears into the nearest other enemy within 14 m (bosses, commanders,
underlings and other Rampagers are not prey). Its blows on enemies do ×0.6 and wake them and their
pack, so the brawl pulls the field onto you.
- **Learns:** the first hit on each *kind* gives one of that kind's telegraphed specials (pounce, roll,
  slam, jet, bulbs; others are ignored) and a random Elite trait it does not have. At most 3 gains;
  it shows "Gained: …" and the nameplate lists the traits. Learned specials rotate with its own one
  and keep their tells.
- **Grows:** each enemy it kills makes it 9% bigger than its starting size, up to 8 kills (+72%),
  with a "Bigger!" popup; its hit size and nameplate grow with it. Size only, no extra damage or HP.
- **Fair:** specials are only used on players (on enemies it uses its basic blow), so what it learns
  is a warning for you, not a reason it cannot be read; tells and recoveries are unchanged.
- It keeps its own kind's model, moves and special (shooters fire at enemies). Its look: a red-orange
  rage aura (wider and brighter than an Elite's gold, `Rampage.AURA_*`) and a rage-orange nameplate.

## Threat points (step 396)
What an enemy is worth when a fight is put together: **how much pressure it puts on a player of its own level**, a Gristlehop = 1.
`Encounter.THREAT` (measured) + `THREAT_BONUS` (by hand) × `VARIANT_THREAT`; `Encounter.cost_of(kind, variant)`. It replaced a guess per role (step 41).

- **Measured:** `tools/threat_table.gd` lets each kind's own brain fight the build its region expects, alone, and weighs the hits as the balance
  report's skilled player takes them. Points = √(damage a second × how long it lasts), against a Gristlehop's at the same level.
- **By hand**, because a fight alone can't show it: orders +1.5 (commanders), underlings +1.1, wards +0.8 (Hexlantern), Bind +0.5 (Hollowstump +0.2), a front guard +0.5.
- **Ranks:** Rare ×1.9, Elite ×3.5, Super Elite ×7.8 (nine kinds measured). Random ranks roll when an enemy spawns, on top of the budget.
- **Level and mode are not in it.** They scale the whole fight; a point means the same in every region.

| Points | Kinds (bonus included) |
|---|---|
| under 1 | Leechling 0.3, Gullrake / Skyrake / Splicerling 0.5, Tidepot / Tidemoth / Starmote 0.6, Rustcarapace / Reedlash 0.8, Starstag 0.9 |
| 1 to 1.5 | Gristlehop 1, Siltmaw / Mender / Repair Drone 1.1, Stormwing / Gloomtoad 1.2, Rootstalker / Sentry / Dawn Lion 1.3, Hollowstump / Warden / Guard Drone / Prism Sentry 1.5 |
| 1.6 to 2 | Brinecrab Sentinel / Sporewing / Aurorawing 1.6, Cablestalker / Voltoad 1.7, Cloudmaw / Comet Toad 1.8, Mirebulb / Starshell Sentinel / Voidstalker 1.9, Hexlantern / Bulwark 2 |
| commanders | Warcaller 2.8, Bogmarshal / Overseer 3.3, Zenith Marshal 3.5 |

**A fight costs its points squared.** `threat_table.gd -- packs` plays every recipe's first wave to the end: a skilled player loses about
0.9% of max HP × points² (exponent 1.99 over 50 recipes, correlation 0.82), so one more body matters most in a big pack. Each recipe says how hard it
means to press (`"size"`, `Encounter.SIZES`), judged on its heaviest wave on Normal without a rolled commander, and a unit test holds it there:

| Size | Points | Costs a skilled player about |
|---|---|---|
| light | 2 to 4.5 | up to 18% of max HP |
| standard | 4.5 to 8 | 18 to 57% |
| heavy | 8 to 11 (region 3: 13.75) | 57 to 110% |

Budgets a wave: 11 / 15 / 17 / 18 (Nightmare used Very Hard's 17 before). **Where the points miss:** swarms and pinners cost less than they say (`swarm` ×0.3,
`aw_tank_row` ×0.4, `fen_cocoon` ×0.4: attack slots cap how many strike), a few more (`fen_kill_zone` ×2.8, `sky_elite` ×2). Use them to size a fight, then
judge the room with a balance run. Rewards are not set from them.

## On-death effects (step 46)
A few kinds change the fight when they die, so you have to move off the body. Only a few: if every
kind burst on death, every kill would turn into a chore. With step 45's bigger packs, these few
are what keeps the effects readable. Data: `death` in `EnemyProfiles.DATA`; moves in `EnemyMoves`
(`DEATH` lists the moves a corpse may still play after `die`); code: `DeathEffect`.

| Kind | Effect | Sequence | Blast |
|---|---|---|---|
| **Rustcarapace** | Rust burst | Falls on its back (0.65 s), then holds `rc_fuse` (legs kicking, shell swelling, blinking red ever faster) while a red ring fills for 1.3 s, then `rc_burst` (its contact frame lands as the ring fills) | 3 m: 16% of max HP, cut by Ground resistance (×1.5 on Hard, like hazards), a shove away; sound `rust_burst` |
| **Mirebulb** | Spore puff | Keels over (0.45 s), then holds `mb_wilt` (bulb swelling, blinking red) while a red ring fills for 0.8 s, then `mb_pop` | The spore trap's poison cloud (`FloorHazard.spore_cloud`, 2.5 m, 3 s, no plate), Poisoned while you stand in it; sound `spore_pop` |

Rules (GDD 14, rules 1–3): the warning always comes first and is never shortened (not by Hard,
not by Elite traits); players only; a share of max HP cut by the matching resistance. Elites and
variants have the effect too, with the ring scaled to their size. The corpse has no collision, so
it never blocks you or the blast. The Elite **Volatile** trait is separate and still applies on top.
**When several die at once:** blasts are spread at least 0.25 s apart (a later fuse is held longer,
never shorter), one player is hurt by death blasts at most once per 0.4 s, and Sfx voice limits
cap the sounds. Other kinds have no death effect.

## Evolved kinds (step 125, [PLAN-region2](../PLAN-region2.md))
An evolved kind is its own kind with a `base` in `EnemyProfiles.DATA`: its profile is the parent's
(resolved up the chain, cached) with its own keys on top, so it runs the parent's pattern and
specials with its own numbers. Always read profiles through `EnemyProfiles.of` / `lookup` (DATA
holds only a kind's own keys); `base_of` and `lineage` name the line. Its own parts:
- `moves`: the parent's move names → its own (`Enemy.animate` swaps them, so the parent's brain
  plays the evolved kind's keys; every kind still has its own moves). Its `BASIC` row is its own.
- `sounds`: the parent's sound names → its own (`Enemy._snd`).
- its data element: the parent's specials hit with it (`Enemy._special_elem`), so a Sporewing's dive
  is Dark, not Thunder. An affinity still wins.
- its model: the Blender builder and the rig wrap the parent's (same joints), reshaped, never a recolour.
- higher stats and growth than its parent (about +20%), the parent's pack role, and a second special
  through `<move>_every` (or a changed reaction).

| Kind | Base | Element | What changes |
|---|---|---|---|
| **Sporewing** | Stormwing | Dark | Every dive drops 4 spore bombs along its line (each a red circle for 0.8 s, then the spore trap's poison cloud, 1.5 m); two Sporewings cross into an X of clouds (it pairs only with its own kind). Every 3rd special is a **spore rain**: it climbs and shivers while 3 red circles fill round you (one on you, 1.1 s), then they bloom. A stagger mid-dive stops the drops. |
| **Hollowstump** | Tidepot | Dark | Its jet is a **poison spit** (Poison on a hit, green, walls stop it). Every 3rd special is a **root lane**: it digs in while a red lane fills toward you (1.1 s, walls stop it), then roots tear up along it: a blow and Bind. Pressed (3 blows in 1.6 s) it doesn't clam up: a red ring fills round it for 1.1 s and roots **burst** (a blow and Bind inside); it is not guarded meanwhile. |
| **Bogmarshal** | Warcaller | Dark | A commander (the profile flag, not the name: orders, underling, rally horn and Torpor sigil are the Warcaller's). Its banner turn is a **spore field**: a spore pod arcs between its squad and you and lands as 3 red circles (1.0 s), each blooming into a poison cloud. Every 3rd special is the **Burrow order**: it slams its staff up and holds it (1.1 s) while up to 4 free squad members sink into the mud, run under it and surface in a ring (3.4 m) round where you stood when it began; a mud ripple and a red circle mark every spot from the first moment, they come up 0.25 s apart as their circles fill (0.55 s punish window), and the ring keeps a 90° gap open where you face. Surfacing blows take melee slots (a member without a slot only comes up). Only free walkers sink (never a flyer, the underling, a member mid-blow or while an order stands); with fewer than 2 it throws instead. |

Bind from roots is 1.2 s (`bind_time`; `Combatant.apply_status(..., seconds)` overrides Tuning's
1.5 s), a refresh, never a stack. All three are placed (below); the Hollowstump hides among stumps
(`SpawnStyle` `disguise "stump"`: the `fen_treasure_trap` recipe and the Hollow's stump-circle event).

## New kinds 1 (step 127, [PLAN-region2](../PLAN-region2.md))
Region 2's brute and swarm. Each has its own profile, moves, model and sounds. Neither is placed yet.

**Gloomtoad** (brute, Dark; pattern `brute`, heavy swipe). Specials alternate leap, tongue:
- **Leap**: it crouches while a red shadow fills where you stand (at most 8.5 m, short of walls, 1.0 s),
  leaps (`_begin_travel`) and belly-flops on it: an unblockable blow and a **toxic pool**
  (`FloorHazard.toxic_pool`: the swamp pool, half speed and poison, 7 s then it dries; at most 2 per toad).
  It lies flat 1.2 s afterwards.
- **Tongue** (from 4.5 m out, owed after each leap): a red lane (11 m, stopped by walls) fills for 0.95 s,
  then everyone in it takes a light hit and is **dragged in** (0.55 s of `shove`, so walls stop you), then a
  slam on a red circle at its feet (0.75 s, blockable: a parry stuns it) and 1.3 s of recovery. A sidestep
  or a wall makes it whiff (1.1 s punish).

**Leechling** (swarm, Dark; pattern `leech`; small, cheap, weak). Its special is the **latch**:
- A small red circle where you stand, a coil, a hop (`_begin_travel`). A hop that lands bites (blockable; a
  parry stuns it) and clamps on, unless your guard is up. It takes a special token for the hop only; latched, it holds none.
- **Latched** (`Latch`, `scripts/enemies/latch.gd`): at most 3 per host; it rides a seat on the back or shoulder,
  drains every 0.8 s (seat 1 pays 1.0, seat 2 half, seat 3 a quarter: three cost 1.75 x one) and heals itself
  half of that. A light drag on your walking (floor 0.75: never rooted).
- **Shake-off**: each of your attacks, hit or miss, takes 1 point off every latched leech (2 for a finisher or a
  charged blow); it has 3, so **three swings, or two when one is a finisher or charged**, throw it off however many are
  on you. It lies stunned 0.9 s (a free hit) and cannot latch again for 3 s. Hitting a latched leech directly also
  knocks it off. Why 3: about one combo opener; counting attacks, not hits on it, because it sits on your back.
- The host is anything with `latch_drain(amount, source)`; `Enemy.latch_onto(host)` sends a leech to latch onto it
  (the siege's wards, later).

**Egg clusters** (`EggCluster`, `scripts/world/egg_cluster.gd`): a smashable (`breakables`) clutch. `arm(pulse)`
makes the shells throb (2 s, never shortened), then `SpawnStyle` "hatch" brings out `count` hatchlings; one blow
at any point before smashes it and nothing hatches. API for later steps: `place`, `arm`, `hatch_now`, `smash`,
`phase`, `pulse_left`, `tag` with `in_tag` / `arm_all` / `all_smashed` / `smash_all` (the Hatching clutch event),
`latch_target` (the siege's columns), `make` (a boss's Brood), signals `pulsing`, `hatched`, `smashed`.
**Region 2's cast as placed** (steps 129-157; GDD 09 for the maps):

| Kind | Field (Gloamfen) | Blight Siege | Blightroot Hollow |
|---|---|---|---|
| Gristlehop, Mirebulb, Hexlantern, Reedlash, Brinecrab Sentinel, Siltmaw (reused) | the `fen_*` recipes along the loop and spokes | Gristlehops in every wave; a Sentinel in waves 5-6 | its ambush waves, which cast every regular kind of the region |
| Sporewing | the Sporefields crossfire, guards, passes | flies its own lane (waves 3, 5, 6) | ambush waves |
| Bogmarshal | the causeway warband | a burrowing column (waves 4, 6) | the combination room's warband |
| Hollowstump | stump traps among real stumps | – | valve chamber `W`'s urns, the stump-circle event |
| Gloomtoad | the crossfire; an Elite pack as a field event; Hard adds one to fight events | waves 4-6; the Blightheart's phase 2 elite | ambush waves |
| Leechling | the nest on the loop (three egg clusters), skirmishes | columns that latch onto wards (waves 3-6) | valve chamber `W`'s pods, the Trial of the Swarm, the hatching clutch, the Matriarch's brood |
| Rootstalker | the Tanglewood guard and the burrow ambush | – | the cocoon guards; never in a room with roots on Normal |
| Thornwarden (mini-boss) | – | – | room `B`, drops the Rot Key |
| Patient Nine (mini-boss, region 3) | – | – | the Crucible's pen `F`, drops the Override Key |
| Gloam Matriarch (boss) | – | – | arena `M` |

The Bogmarshal (step 126) is placed by region 2's siege and field steps (128-130), like the others.
Its Burrow order is run by each member's own callbacks (`Enemy._burrow_go`, `_burrow_up`), so it
finishes even if the commander falls, and a watchdog surfaces anyone a stun or leash cut short.

## New kind 2 (step 128, [PLAN-region2](../PLAN-region2.md))
Region 2's emerger and grappler. Own profile, moves (`rs_`), model and sounds. Not placed yet.

**Rootstalker** (emerger, Ground; pattern `stalk`; `pack_roles` pinner; cost 1):
- **Under the ground** it is a **root ridge** (three humps of arched roots, not a Siltmaw's earth mounds), out of
  reach of every blow and shot, circling at 5 m until its grab is ready.
- **Grab** (from 1.5-8 m): a **root snare** springs where you stand (`FloorHazard.root_snare`: the dungeon's
  grasping roots, one-shot, no mound). Its red ring closes for 0.8 s, then it snaps and **Binds** whoever is still
  in it for 1.5 s (a refresh, never a stack). Meanwhile the ridge runs in to 1.7 m beside the snare on its own side
  (short of a wall), and it tears up out of the ground as the roots snap: **0.8 s open** (`grab_punish`).
- **Then the pack piles in:** a Bound player is an opening (`GroupTactics.PINNING`), so the crowd gets one more
  melee slot, and as a pinner it starts the pack's `pin_punish` play. Up top it rakes (a held ready, a rake, a
  lower drag: blockable) and sinks again after its string or 3.2 s.
- **No chained Bind:** no Rootstalker grabs a Bound player, nor for 1.5 s after any Rootstalker's snare let go
  (`Enemy.grab_free`); two of them take turns, they never lock you down.
- **Bind rule** (placement): on Normal no Rootstalker shares a room with grasping roots (`Encounter.roots_allowed`).

**Region 2's recipe set** (`Encounter`, ids `fen_*`; `Encounter.SETS.gloamfen`, read by step 129's `RegionDef`):
the same questions region 1's recipes ask, asked by region 2's cast only, and a rolled or standing commander is a
**Bogmarshal** (`commander_kind`; `Encounter.pack` reports it and `FieldArea._pack` places it). Colours lean
Venom (`Tuning.AFFINITY_WEIGHTS.swamp`).

| Recipe | Line-up (Normal) | Where (plan) |
|---|---|---|
| `fen_skirmish` | 2 Gristlehops, 2 Leechlings, a Mirebulb | Stilthome |
| `fen_kill_zone` | 3 Reedlashes and a Mirebulb, toxic pools round them | the Lilyreach |
| `fen_crossfire` | a Gloomtoad, 2 Sporewings, a Mirebulb | the Sporefields |
| `fen_guard` | a Brinecrab Sentinel, 2 Rootstalkers, a Sporewing | the Tanglewood |
| `fen_burrow_ambush` | 2 Rootstalkers come up under you with 2 Gristlehops, then a Rootstalker and 2 Leechlings (a Rootstalker never comes without a pack) | the Tanglewood; field event |
| `fen_swarm` | 7 Leechlings hatch, a Hexlantern wards them | the nest on the loop |
| `fen_warband` | Bogmarshal + underling, 2 Gristlehops, a Rootstalker, a Gloomtoad, a Sporewing (11) | the causeway |
| `fen_elite`, `fen_rockslide`, `fen_colour_pack` | an Elite Gloomtoad pack; Gristlehops and a Sporewing, then Rootstalkers and Leechlings; three colour line-ups | field events |
| `fen_treasure_trap`, `fen_rise`, `fen_pass`, `fen_cocoon` | a Hollowstump among stumps with 2 Siltmaws; Mirebulbs rise and Rootstalkers come up; Sporewings and Leechlings; a Rootstalker pack (the Cocooned delver) | the Hollow and its events |

## Robots 1: Sentry and Bulwark (step 221, [PLAN-region3](../PLAN-region3.md) row R3-05)
Region 3's first two robots (`family: robot`, so the R3-04 rules apply: plates, half Poison/Bleed, short-circuit,
wrecks). Each has its own profile, moves, model and sounds. Neither is placed yet (R3-08 and R3-13 place them).

**Sentry** (ranged, Thunder; pattern `post`, rooted; 3 plates). A security turret that never moves.
- **Idle:** it sweeps its sight cone 55 degrees either side of its resting facing (`sweep`), so there is a pattern to read and
  a moment to cross it. If it **sees you first** it raises the alarm: `Enemy.alarm_seen(by)` and a call to the group
  `alarm_listeners` (`sentry_spotted(by)`); the pips, lockdown and drop pod are R3-09's. A hit wakes it as for any sentry.
- **Lock (its special, every 3.4-4.6 s, range 3-15 m, a clear line):** a thin red **sight line** with a white core tracks you
  for the 0.9 s tell (`SentryLine`: it turns at most 150 degrees a second, so moving round it breaks the line), then it
  **locks**: the line freezes, a red lane (0.9 m wide, shortened by walls) fills for **0.8 s** (never shortened) with a
  rising tone, and a heavy shot goes down it (2.0 x its blow, blockable; a parry stuns it). A stun cuts the line. 0.9 s of
  recovery is the punish.
- **Plated front, soft back:** its plates only count for blows from the front 150 degrees (`plate_arc`); from behind it
  takes full damage and its plates are not chipped.
- It deploys out of the floor (`rise` spawn style; `sn_deploy`).

**Bulwark** (melee guard, 4 plates; pattern `guard`, the Brinecrab's shield rule). A loader mech.
- **Shield:** blocks every blow and shot from its front 130 degrees (`guard_mult` 0.2; spells get through); it turns slowly (1.5).
- **Shield bash** (basic): a short thrust that shoves you back (`bash_shove`).
- **Ground-pound** (first special, close): rears up (red ring round it, 1.0 s), slams (1.6 x, blockable; a parry stuns it)
  and is left **open** 1.4 s: shield and plates are down (`Enemy.is_open`, read by `RobotRules`), the punish window.
- **Charge** (every 2nd special, from 4 m out, facing you): a red lane (9 m x 2 m, shortened by a wall) fills for 0.95 s
  while it braces, it runs down it (1.5 x, blockable, shoves), and **if a wall ends the lane it ends stuck** for 2.4 s: the
  opening, shield and plates down. Charged into open ground it only stumbles for 0.9 s. Lure it into a wall.
- **Dormant racks:** `SpawnStyle` disguise `"rack"` (`SpawnStyle.rack_look(parent, awake)`): one Bulwark waits among rows of
  switched-off ones; **its optic glows a faint amber and flickers**, the dormant ones are dark grey. Close by it boots (shaking,
  the optic brightening), then steps out (`emerge("rack")`, `bw_boot`). The dungeon (R3-13) places the racks and the cache.

Sounds: `sentry_ping` (it saw you), `sentry_lock` (the rising 0.8 s whine), `sentry_shot`, `bulwark_clank`.
Models: `sentry` (8.4k tris), `bulwark` (15.3k). Bot counters: `Enemy.locks_fired`, `pounds`, `charges`, `charges_stuck`, `alarms_raised`.

## Robots 2: the Overseer, its drones and Prototype Elites (step 225, [PLAN-region3](../PLAN-region3.md) row R3-06)
Region 3's commander and its warband pieces (Overseer, Guard Drone, Repair Drone are robots; the field and dungeon place them in R3-08/R3-13).

**Overseer** (commander, Thunder; 2 plates; hovers: `hover`, so it flies over roots and snares). A hovering command drone that
keeps behind its squad and gives the Warcaller's orders (the squad code is shared; no horn, `horn_hp` 0). Priority target:
when it falls the squad breaks. Its basic, with no squad, is a short baton lash. Its special turns alternate:
- **Reboot** is not a turn: the Overseer has `reboots: true`, so while it lives a wreck within `Tuning.ROBOT.reboot_range` (10 m)
  counts down (6 s) and stands up at half HP (`RobotWreck`; two reboots a body at most). A blow on the core scraps a wreck first;
  Scrapper's Hook means there is no wreck at all.
- **Lockdown** (first, then every other turn while no ring stands, you within `lock_range`): a 1.2 s held cast while a red ring on the floor
  marks the spot (round its squad's middle), then `lock_count` (4) laser posts rise `lock_radius` (3.6 m) out and join with red beams
  for `lock_time` (6 s) (`LockdownRing`, `LockdownPost`). A beam burns whoever crosses it: 10% of max HP cut by Fire resistance
  (and Insulated), plus Burn, at most once a 0.9 s; never lethal from above 15% HP. Enemies are not hurt. A post breaks in two
  blows (melee, rounds or blasts reach it: the `breakables` group) and darkens both its beams; with under two posts the ring ends,
  and it ends when the Overseer falls. One ring at a time.
- **Focus** (the other turns): a 1.0 s held cast with a thin red line from it to you, then you are **Exposed** for 4 s (plates
  ignored) and its shooters fire a volley at you (the squad's `volley` order, or an immediate shot if another order runs).
Underlings: instead of a Warden or Mender it brings a **Guard Drone** (Warden's brain: shields the Overseer and links to it) or a
**Repair Drone** (Mender's: a healing ring); `Encounter.underling(rng, lead_kind)` reads the commander's `underlings` odds.
Drones are robots, so they leave wrecks the Overseer can reboot.

**Prototype Elites** (`PrototypeModule`; GDD 14 rule 6). An Elite **robot** rolls one module on Hard and above, and any Elite that joins an
Overseer's squad does too, on any mode (never commanders, underlings or reboots). The module is a breakable part on its body with a red
rim (3 blows or a round break it): *Shield emitter* (takes 60% damage while it stands), *Overclock* (permanently Rallied until it breaks),
*Mine layer* (every 6 s a red circle at its feet, 1.4 s fuse, blasts like a slam), *Repair arm* (its wreck stands up once by itself in 6 s with
no Overseer needed; break the arm and it does not). A broken module pays one extra loot roll on the kill (`Enemy.module_broken`).

Sounds: `overseer_order`, `overseer_focus`. Models: `overseer` (9.5k tris), `guard_drone` (4.2k), `repair_drone` (5.4k). Bot counters: `Enemy.lockdowns`, `Enemy.focus_calls`.

## Region 3 roster (R3-20, after R3-19: no retune)
*Written at R3-20 from `main` after R3-19 (step 265) closed with no retune: the numbers are the shipped ones, Normal only measured; Hard is not.*

| Kind | Role, element | Family | HP (base +per level) | Where | Rule that matters |
|---|---|---|---|---|---|
| Sentry | ranged, Thunder | robot, 3 plates | 110 +14 | Test Range towers, Crucible posts | rooted; red sight line locks, then a heavy shot |
| Bulwark | melee guard, none | robot, 4 plates | 210 +24 | Reactor Yard, racks, siege | front shield; ground-pound and charge |
| Overseer | commander, Thunder | robot, 2 plates | 175 +21 | doors' warband, siege wave 7 | Reboots wrecks within 10 m; Lockdown posts |
| Guard Drone | support, Thunder | robot | 55 +7 | with the Overseer | shields it while alive |
| Repair Drone | support, Thunder | robot | 58 +7.5 | with the Overseer, Specimen Zero's fight | healing ring |
| Voltoad | melee, Thunder | experiment | 210 +24 | Reactor Yard overflow, tank hall | flop leaves a shock puddle |
| Splicerling | melee, Thunder | experiment | 34 +4.8 | tank hall, siege columns | drains MP; packs |
| Cablestalker | melee, Thunder | experiment | 114 +15.6 | conduits, tank hall | runs the floor conduits, snares |
| Patient Nine | mini-boss, Thunder | experiment | 1,150 +100 | Crucible pen `F` | pipe run, graft surge |
| Custodian | mini-boss, Thunder | robot, 6 plates | 1,350 +115 | Crucible gantry `U` | Lockdown, sweep, vent |
| Specimen Zero | boss, Thunder | experiment in a harness | 3,900 +250 | arena `M` | GDD 18 |

Robots have plates, take half Poison/Bleed and short-circuit under Shock (Robots 1); experiments take Burn x1.5 (Patient Nine's row above).
Reward multipliers: Sentry 1.5, Bulwark 2.0, Overseer 2.6, Voltoad 1.8, Cablestalker 1.3, Splicerling 0.42, drones 1.2.

## Royal guards: Dawn Lion, Tidemoth, Starstag (step 305, [PLAN-region4](../PLAN-region4.md) row R4-09)
Three new kinds, one per Royal element (Sun, Moon, Star). Their moves live in `scripts/enemies/royal_guards.gd`
(called from `Enemy._start_special` and `Enemy._physics_process`); profiles are in `EnemyProfiles.DATA`, moves in
`EnemyMoves` (`dl_`, `tm_`, `ss_`). Every move shows a red `AttackTelegraph` before it hurts. **Edge rule:** no drag
or push carries you within `edge_pad` (1.2 m) of an isle edge (`RoyalGuards.safe_step`, a ground ray); it just stops.

| Kind | Role, element | HP (base +per level) | Move | Answer |
|---|---|---|---|---|
| Dawn Lion | melee, Fire | 210 +24 | **Pounce**: a red circle on you (1.0 s), a leap onto it (`_begin_travel`, stopped by walls and edges), 1.6x Fire, Burn, 1.3 s recovery. **Glare**: a passive gold cone (7 m, 32 degrees either side, a clear line): 1.5 s inside and you Burn (a shimmer and a hum rise first; the heat fades twice as fast out of it) | fight from its flanks and back (shade); hit it in the pounce recovery |
| Tidemoth | ranged flyer, Water | 120 +14 | **Gravity ring**: a red ring (5 m, 1.1 s), then a 1.4 s pull toward the centre, a pulse that hurts the red core (1.6 m, 1.3x Water) and a 0.5 s push out | stand at the rim, walk out; keep off the core at the pulse |
| Starstag | ranged, Thunder | 190 +22 | **Constellation**: 3 star nodes rise round you (5 m out, pulled in from edges and walls); the 3 lines between them each show red 0.9 s, go live 0.3 s in sequence (Thunder 1.0x + Shock, low: jump it) | break a node (blow, shot, `StarNode.hook_break`) and its lines go dark |

Tests: `test_step305.gd`. Filmstrips: `anim_sheet enemies dawn_lion|tidemoth|starstag`. Not placed anywhere yet:
the Royal sanctums (R4-12..) and the Zenith Marshal's banner aspects use them.
