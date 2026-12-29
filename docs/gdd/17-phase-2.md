# 17 · Phase 2: enemies that fight like a team

Phase 1 (steps 1–32) built the slice: a field, a dungeon, five enemy kinds with their own
behaviour, weapons with their own move sets, guard and parry, hazards, secrets and Blender-built
models. It plays, but fights feel samey: enemies walk up, take their slot, swing, and wait. Phase 2
makes **fights into situations you read and answer**: enemies that coordinate, ground that
changes under you, foes that burst out of the earth, and elemental variants that change how a
familiar enemy has to be fought. It also sets the size of the cast: **10–12 enemy kinds per
region, mostly unique to it.**

This page is the plan and the build order. Each system section ends with the rules it must keep;
the order is in [Build order](#build-order).

## Goals
1. **Every fight asks a question.** Which one do I kill first? Where do I stand? When do I step
   in? A pack should never be answered by "hold attack".
2. **Read, then react.** Everything new is telegraphed (GDD 03, 08, 14). Harder fights come from
   *combinations* of readable things, never from unreadable ones.
3. **Variety by composition.** A region's cast mixes roles (brute, skirmisher, ranged, caster,
   support, commander, emerger, swarm) and colours (affinities), so the same five kinds make many
   different fights.
4. **Build once, reuse everywhere.** Statuses, ground fields, spawn styles, orders and affinities
   are generic systems; each new enemy is mostly data plus its own moves.

## What already exists (and what Phase 2 builds on)
| System | Today | Phase 2 needs |
|---|---|---|
| Statuses (`StatusEffects`) | Damage over time only: Burn, Bleed, Poison (refresh, keep the stronger) | Debuffs that change stats (slow, attack-speed slow, weaken, expose), stacking statuses (Poison, Shock, Chill), enemy buffs, HUD icons, resistance cuts duration |
| Variants (`VariantRoller`, `EliteTraits`) | Rank only: Normal, Rare, Elite, Super Elite, with traits | A second, separate roll: **elemental affinity** (colour variants) |
| Behaviour (`EnemyProfiles`, `EnemyMoves`) | Per-kind pattern, one special, attack tokens (2 melee, 2 ranged) | Move strings, squad roles, **orders** from a commander, a cap on telegraphs aimed at one player |
| Spawning | Already awake in ambush rooms; drop-in from cliffs in the field | **Spawn styles**: burrow, rise, hatch, unfold (mimic), swarm-out, with tells |
| Ground effects | Floor hazards placed by the map (`FloorHazard`), players only | **Fields** placed by enemies at run time: debuff circles, buff banners, poison pools |

## A. Status and field foundation
Everything else in Phase 2 leans on this, so it comes first.

### Player statuses (debuffs)
| Status | Effect | Stacks | Duration | Main sources |
|---|---|---|---|---|
| **Burn** (built) | DoT, 25% of the hit per second | no (refresh) | 3 s | Ember affinity, fire fields |
| **Poison** | DoT, 10% of the hit per second **per stack** | up to 3 | 6 s, each stack its own timer | Venom affinity, spore trap, poison pools |
| **Chill** | −30% move speed; at 3 stacks becomes **Numb** | up to 3 | 4 s | Frost affinity, frost fields |
| **Numb** | −30% attack speed (combo swings and wind-ups play slower) | no | 4 s | Chill ×3, the commander's Torpor sigil |
| **Shock** | at 3 stacks: a **jolt**, a 0.5 s stagger (your swing is interrupted, you can still block) | 3, then resets | 5 s | shock fields (Storm affinity, if it returns) |
| **Weaken** | −20% damage dealt | no | 6 s | commander sigils, Shade affinity |
| **Exposed** | +20% damage taken | no | 5 s | commander orders, some specials |
| **Bind** (planned in 14) | rooted (can attack and block, can't move) | no | 1.5 s | grasping roots, some specials; never in ambush rooms on Normal |

- **The matching resistance cuts the duration** (and DoT damage, as now). Fire res shortens Burn,
  Water res Chill/Numb, Thunder res Shock, Dark res Poison. That gives resistance chips a job
  outside themed dungeons.
- **HUD:** an icon row under the HP bar with a timer sweep and stack pips. Debuff icons are rimmed
  red (danger); buffs on you are rimmed blue.
- **Cleanse:** standing at a shrine, a new **Purge disk** (Alpha), and Minor Mend removes one
  stack of each. Debuffs never outlast the fight by much (all durations ≤ 6 s unless refreshed).

### Enemy statuses (buffs)
| Buff | Effect | Shown by |
|---|---|---|
| **Rallied** | +25% attack speed (shorter recoveries, *not* shorter tells), +15% move | gold banner icon over the head, gold motes |
| **Fortified** | −25% damage taken | gold shell flicker on hit |
| **Hastened** | +30% move | streaks at the feet |
| **Warded** (built as Hexlantern's barrier) | barrier of a share of max HP | existing barrier bubble |

Rule: **buffs never shorten a tell.** A rallied enemy recovers faster and so punishes greed, but
its blows are as readable as ever.

### Fields (enemy-placed ground effects)
A **field** is a circle (or line) on the ground placed by an enemy during a fight. It reuses the
`FloorHazard` patterns (zone, erupting point) but is spawned at run time, owned by its caster and
times out.

- **Lifecycle:** thrown or planted → **red circle fills for its warning time** (0.8–1.2 s) → active
  for its duration (4–10 s) → fades. Nothing hurts or debuffs before the circle has filled.
- **Look:** anything an enemy places has a **red rim**. Hostile debuff fields have a dark fill with
  the status icon in the middle; enemy buff fields (banners) have a gold fill, so you read "bad for
  me" and "good for them" at a glance, and both read as enemy-made.
- **Who it affects:** debuff fields affect players only; buff fields affect enemies only. (Floor
  hazards stay players-only too, GDD 14 rule 3.)
- **Limits:** at most **3 enemy fields** alive per player at once; two fields of the same kind
  never overlap (the second is placed beside the first). One caster has at most 2.
- **Counterplay:** some fields have an object you can break (a banner, a totem); all of them can
  be walked out of.

### As built (step 33)
- `Tuning.STATUSES` holds every status's numbers; `StatusEffects` keeps a timer per stack, turns
  3 Chill into Numb and 3 Shock into a jolt (`Combatant._on_jolt`: the player is staggered and
  their swing cancelled; an enemy that can be stunned is stunned). Its `move_mult`,
  `attack_speed_mult`, `dealt_mult`, `taken_mult` and `rooted` feed the player and enemy code.
- Enemies: Rallied shortens recoveries only (`Enemy._recover_mult`); tells use `_tell_mult`,
  which a buff can never make shorter.
- `FieldEffect.place(parent, caster, at, kind, radius, warn, duration)` returns null when a limit
  stops it and moves a same-kind field beside the one already there. Nothing uses it in the
  world yet; the commander (step 35) and affinities (step 34) are its first callers.
- Telegraph budget: a special takes a `special` token (`EnemyProfiles.SPECIAL_TOKENS` = 2 per
  player), dropped when the special ends.
- Cleanse: Purge Disk Alpha (20 gold) and Minor Mend take one stack off each debuff; the Cure
  disk and shrines clear them all.
- Sounds: `status_on`, `jolt`, `field_place`, `field_arm`; each debuff has its own
  (`Combatant.STATUS_SFX`: `status_poison`, `_chill`, `_shock`, `_numb`, `_weaken`, `_exposed`),
  an enemy buff plays `buff_on` and anything that takes a debuff off you plays `cleanse`.
- Enemy buffs show as the table says (`Enemy._update_buff_look`): gold glyphs over the head (the
  HUD's icons, one per buff), gold motes for Rallied, streaks at the feet for Hastened, and a gold
  shell that flickers on each hit while Fortified.
- The full bot run has a `statuses` phase: a Chill field on the bot, a Rallied field on a foe, a
  Shock jolt and a Purge Disk.

## B. Elemental affinities (colour variants)
A second roll, separate from rank. Any kind can spawn with an **affinity**: a colour, an element
and a status its attacks carry. Ranks still stack on top: an *Ember Elite Rustcarapace* is gold-
plated **and** on fire.

| Affinity | Colour | Element | On hit | Specials gain | Resists / weak to | Look |
|---|---|---|---|---|---|---|
| **Venom** | sickly green | Dark | Poison (1 stack) | leaves a poison puddle where it lands (telegraphed) | Dark / Fire | green-tinted hide, dripping fangs or claws, green glow |
| **Ember** | red-orange | Fire | Burn | leaves a fire patch where its rolls, dives and leaps end | Fire / Water | **flaming jaws, horns or hands** (fire on the striking joint), ember sparks, scorched tint |
| **Frost** | ice-white, cyan rim | Water | Chill (1 stack) | landing spots freeze into a 2 m patch that chills for 4 s | Water / Fire | white body and frost-crusted shell or spines, cold breath, motes drifting down, white-cyan rim light |
| **Shade** | deep violet | Dark | Weaken | specials leave a gloom patch that weakens | Dark / Thunder | smoke curling off it, smoking hands or jaws, violet eyes |

*Storm* (Thunder, Shock) is not built: Shade was chosen as the fourth. It can come back as a fifth
later (a storm region).

**Colour rule check (decided: ice-white).** Blue means safe or friendly, and the Rare rank already
uses blue. So the Frost affinity is **ice-white with a cyan rim light and a frost-crust material**,
never the friendly blue, and it reads by material (crust, breath) as much as by hue. Ember is
red-orange, which fits "red is danger".

**How it shows (cheap to build):** a body tint and rim-light colour on the existing materials, one
particle emitter per affinity, an element-coloured trail on the weapon or striking joint, and the
affinity's name and icon on the nameplate ("Ember Gristlehop"). No new models.

**Odds and rewards (starting values):**
- Base chance per spawn: 8% on Normal, 12% on Hard, 16% on Very Hard. Elites roll an affinity at
  25%, Super Elites always have one.
- Each region weights affinities toward its theme (the swamp region rolls Venom 60% of the time),
  and a few encounters force one (a whole Ember pack as a field event).
- An affinity enemy gives ×1.5 XP, shards and gold, and its drops lean toward gear with the
  matching resistance (so the game hands you the answer to what's hurting you).

Code home: `scripts/enemies/affinity.gd` (`Affinity`: data table, roll, apply), rolled next to rank
in `VariantRoller`, applied in `Enemy.setup`.

### As built (step 34)
![The four affinities](../screenshots/s34-affinities.png)

*Left to right: a plain Gristlehop, then a Venom Gristlehop, an Ember Rustcarapace, a Frost Mirebulb
and a Shade Hexlantern, each with its name and glyph over it (`screenshot_field affinities`).*

- **Data:** `Affinity.DATA` (element, status, field, weakness, tint, rim, glow, aura) and
  `Tuning.AFFINITY_ODDS` (8 / 12 / 16%), `AFFINITY_ELITE` (25%), `AFFINITY_SUPER` (100%),
  `AFFINITY_WEIGHTS` by region (`saltmere` even; `swamp` leans 60% Venom) and `AFFINITY_REWARD` (×1.5).
- **The roll:** whoever spawns an enemy rolls rank, then `Affinity.roll(rng, variant, mode, weights)`,
  and passes it to `Enemy.setup(…, affinity)`: field packs, the Elite event, Spire patrols and every
  ambush wave (`AmbushRoom.affinity_weights`; a wave entry can force one with `"affinity"`). Bosses,
  mini-bosses and summoned adds never have one.
- **What it changes:** the enemy's element becomes the affinity's (basic blows, bolts and every
  special); +100 resistance to it and −100 to its weakness (×0.8 / ×1.33 damage); rewards ×1.5.
- **On hit:** every blow that *lands* gives one stack of its status (`Affinity.landed`: HP lost, not
  auto-blocked, not parried, not on a raised shield, so blocking is the answer). Burn and Poison tick
  on half the blow (`ON_HIT_DOT`), so an affinity adds about a third to a blow, not double.
- **Specials gain a field** (`Enemy._affinity_field`, a `FieldEffect` 2 m × size, 0.8 s warning, 4 s;
  Shade 5 s): where a pounce lands, where a roll or dive ends, under the bulb aimed at you, and where
  a Hexlantern blinks from. The field limits (3 per player, 2 per caster) still hold.
- **Look, no new models:** the body colour moves halfway to the affinity's tint and the shell, rock or
  spines (the accent material) further, a fresnel rim light in its colour on every material
  (`Affinity.rim_material`, a next pass), eyes and core in its glow, an aura (`drip`, `spark`,
  `mist`, `smoke`) round the body and the **striking joint alight**: the head (jaws, horn, spout) for
  most kinds, both hands for the Hexlantern. Particles are world-space, so a moving joint trails.
- **Name:** a nameplate even on a Normal rank ("Ember Gristlehop", "Frost Elite Rustcarapace") in the
  affinity's colour (the rank's colour when Elite or better), with its status glyph above it; the HUD
  announces it as it appears.
- **Drops lean to the answer:** `LootFactory.make(…, lean)`. Every gear drop from an affinity enemy
  resists its element (its first resistance affix turns to it, or it gains one), and resistance and
  element chips pick its element 60% of the time.
- **Sounds:** no new ones; each status already sounds as it takes hold (`status_poison`, `_chill`,
  `_weaken`, and `status_on` for Burn).

## C. The commander
A new role. A **commander** spawns with a squad (3–6 others), stays a few metres behind its front
line, fights when you reach it, and **gives orders** that change how the squad fights. It throws
fields that help its side and hurt yours. Killing it first is usually right, but it is guarded, so
getting to it is the puzzle.

### First commander: the Warcaller (region 1)
A tall, horned biped with a banner-staff and a drum-gourd on its hip (original design; model in
Blender from the script, its own sheet). Ground element by default; it can roll an affinity, and
its sigils follow it (an Ember Warcaller throws fire pools).

| | |
|---|---|
| Pattern | **command**: stays 5–8 m behind the middle of its squad, seen from you; steps in to fight if you reach it (no blink, unlike Hexlantern) |
| Basic | Staff string: sweep → sweep → thrust (3 blows, 0.5 s tell on the first, short gaps; blockable) |
| Banner (special) | Plants a **war banner** (throw arc, then 1.0 s planting tell): gold buff field, 5 m, 10 s. Allies inside are **Rallied** and **Fortified**. The banner has HP: break it (three or four hits) to end it at once |
| Torpor sigil | Throws a sigil at you: red circle fills 1.0 s, then a 4 m field for 6 s. Inside: **Numb** and 1 Chill stack per second |
| Blight flask | Throws a pool that matches its affinity (poison, fire, frost, shock; plain Ground → **Weaken** dust) |
| Rally horn | Below 40% HP, once: blows a long horn (1.2 s, very visible): calls one reinforcement wave that **emerges** (see D) and heals the squad 15% |

**How often (decided):** a commander leads **18%** of enemy groups (field packs, ambush waves and
events) on every mode; at most one per encounter on Normal.

### Orders
The commander shouts an order: a clear gesture (staff raised, drum beat), a 0.8 s tell, a sound
sting, and the order's **icon over every squad member's head** while it lasts (about 8 s). Only one
order runs at a time, with 4–6 s between orders.

| Order | What the squad does | Your answer |
|---|---|---|
| **Surround** | Spreads out evenly round you and closes the ring; skirmishers aim for your back | Back against a wall, or cut out of the ring before it closes |
| **Press** | One **extra melee slot** for the squad (4 instead of 3) while it lasts; Rallied | Block and parry, or kite back toward the banner and break it |
| **Shield wall** | Brutes form a line between you and the commander and ranged ones behind it | Go round the side (brutes turn slowly), or bring the wall down |
| **Pincer** | Two skirmishers circle to opposite sides, then strike **on a shared beat** (both tells visible at once) | Step out of the line between them; a parry on one stuns it |
| **Volley** | Every ranged squad member fires on a count, three volleys with gaps between | Move in the gaps, or close in on the shooters |
| **Hold** | When you're winning: the squad backs up to the commander's banner | Don't fight in the gold circle; pull them out of it |

The commander chooses by situation: you near its shooters → Shield wall; you low on HP → Press;
squad scattered → Surround; you far off → Volley.

### Breaking the squad
When the commander dies, its squad is **Broken**: every order and enemy field ends, each squad
member staggers for 1.5 s (a free punish), and for the rest of the fight they get no orders and
drop back to their own pattern. Skirmishers may flee and leash home. A commander that leashes takes
its squad with it.

### Fairness rules
- **Telegraph budget:** no more than **2 specials or sigils** may be winding up on one player at
  once (a third waits), like attack slots but for specials. This applies to every enemy, not only
  squads.
- Orders change *who attacks and from where*, never how fast a tell plays.
- One commander per encounter on Normal; Hard may pair a commander with an Elite.
- Each region gets **its own commander** with its own orders flavour (a swamp commander might sink
  its squad into the mud and surface them elsewhere).

Code home: a `command` pattern and order logic in `Enemy` (or a `Squad` helper,
`scripts/enemies/squad.gd`, that holds the commander, members and the active order), the
Warcaller's profile in `EnemyProfiles.DATA`, its moves in `EnemyMoves`.

### As built (step 35)
![A warband](../screenshots/s35-warband.png)

*A Warcaller (back) and its squad under a Surround order (red-orange icons), its war banner planted
among them (gold field: Rallied and Fortified, gold marks over their heads) (`screenshot_field
warband`).*

- **The Warcaller** (`SliceContent.ENEMIES`, role `commander`, Ground, 2.3 m tall; `"height"` sets its
  body taller than 1.2 + radius): a horned biped in a hide tabard with a banner-staff and pennant in
  its right hand and a drum-gourd on its left hip, built in Blender (`warcaller`, about 15k
  triangles). Profile `EnemyProfiles.DATA["Warcaller"]`, pattern `command`: it keeps `behind`
  (6.5 m) behind its squad's middle as seen from you (`Squad.rear_spot`) and steps in to fight once
  you're within `engage` (3.5 m) or its squad is gone.
- **Staff string:** one 0.5 s tell (`wc_ready`, held), then `wc_sweep` → `wc_sweep2` → `wc_thrust`,
  each landing on its contact frame (blockable; the thrust reaches further). A parry cuts the rest.
- **Its special** (one special token, so the telegraph budget holds) takes turns: a **war banner**
  among its squad when none stands (`banner_cd` 16 s): thrown in an arc, then the field's 1.0 s gold
  circle; 5 m, 10 s, Rallied + Fortified on its side (`FieldEffect.also` holds a second status). The
  banner itself (`WarBanner`, in the `breakables` group) breaks in 3 melee blows (4 for an Elite)
  and ends the field at once. Then a **Torpor sigil** (4 m, 6 s: Numb, and a Chill stack a second)
  and a **blight flask** (3 m, 6 s: its affinity's field, or Weaken dust) by turns.
- **Rally horn:** below 40% HP, once: a 1.2 s held tell (`wc_horn`, `war_horn`), then the squad and
  the commander heal 15% and the squad is Rallied, and it calls a reinforcement wave that emerges
  (step 36: two Gristlehops burrow up round the squad; see [As built (step 36)](#as-built-step-36)).
- **Squad** (`scripts/enemies/squad.gd`): the commander musters every enemy in its ambush room, or
  (a field pack) those within 7 m, once a second (so drop-in waves join as they land). Orders:
  `Squad.choose_order` reads the situation (`Squad.situation`); a 0.8 s held gesture (`wc_order`),
  the drum (`war_drum`), the call over its head and the order's icon (`UiIcon` `ord_*`, red-orange)
  over every member for 8 s, 4–6 s between orders.
  - *Surround*: melee members take evenly spaced slots round you, skirmishers first at your back, on
    a ring closing from 5.5 to 2.2 m over 3 s, then attack. *Press*: one extra melee slot on you
    (`EnemyProfiles.set_bonus`) and Rallied. *Shield wall*: brutes line up 2.5 m in front of the
    commander toward you, shooters 1.5 m behind it, shooting. *Pincer*: the first two skirmishers (or
    melee) circle to opposite sides at 3.2 m, then both show a 0.6 s tell and lunge on the same beat
    (blockable; a parry stuns one). *Volley*: three beats 1.1 s apart, every shooter fires on each,
    the commander counting. *Hold*: back to the banner (or the commander), fighting only if you come
    within 3.5 m.
- **Broken:** the commander's death ends its order, its fields and its banner; every member
  staggers 1.5 s ("Broken!"), loses its squad and fights on its own; each skirmisher has an even
  chance to flee home afterwards. A commander that leashes takes its squad with it.
- **Where:** a warband (Warcaller, 2 Gristlehops, a Rustcarapace and a Stormwing) is the last field
  pack before the pass (`SaltmereFlats.WARBAND`) and Ambush C's first wave; every other field pack
  rolls a commander at `Tuning.COMMANDER_CHANCE` (18%, 40% from step 67). Ambush waves and events get
  commanders from the encounter recipes (built in step 41).
- **Sounds:** `war_drum`, `war_horn`, `banner_plant`, `banner_break`, `flask_smash`; the drum and
  horn are tells and never crowded out (`Sfx.PRIORITY` `war` = 4).

#### As built: step 67, commanders and their underlings
- **More commanders:** `Tuning.COMMANDER_CHANCE` 0.18 → 0.40. The Elite pack and the colour pack now
  roll one too (`swarm`, `burrow_ambush`, `treasure_trap` never do; kill zone and rising stay as they
  were). At most one per group. A rolled commander is paid for by trimming the recipe's back-row
  filler to fit the budget (`Encounter.trim_to_budget`; the Elite pack loses its Gristlehops).
- **Every commander brings one underling** (`Encounter.add_underling`, role `underling`, cost 1.5),
  rolled by `Tuning.UNDERLING_ODDS` (50% Warden, 50% Mender): `Encounter.waves` puts it right behind the
  Warcaller in wave 0 (also the warband's), `FieldArea._pack` stands it beside the commander, Ambush C's
  warband gets one. The warband lost a Stormwing to stay at 11 points.
- **Binding:** underlings take no orders (`no_squad`, never mustered). `Enemy.bind_underling` links the
  pair (`Enemy.underling` / `leader`); an unplaced one binds itself to the nearest commander of its
  room (or within 9 m) that has none (`_bind_tick`).
- **Warden** (`support` pattern, keeps 3 m behind its commander as seen from you, blinks when reached;
  low HP and damage, a slow bolt `bolt_speed` 9; no melee blow, so no melee slot). While it lives
  `Enemy.shielded()` is true and `Enemy.receive` turns every non-heal blow away: a "Shielded" ping, a gold
  dome flash (`_flicker_shell`), `ward_block`; DoT and hazard ticks are blocked silently; a Hexlantern
  tether passes nothing into it. A gold beam (`Tether.link_ward`) joins the pair and never breaks on line
  of sight, range or time; a shield icon (`ord_ward`, `set_shield_mark`) floats over the commander
  (gold = an enemy buff, and a shape, not only a colour). The shield is read live from the Warden's
  state, so a Warden freed any way at all lifts it. When it dies: a gold shatter burst, `ward_shatter`,
  and the commander staggers `Tuning.WARDEN_STAGGER` (1 s).
- **Mender** (same behaviour, no attack): every `MENDER_PULSE` (3 s) a gold ring sweeps `MENDER_RADIUS`
  (6 m) and heals each enemy there, the commander too (not itself, not bosses), `MENDER_HEAL` (4%) of
  max HP as green `+N` numbers; the staff lifts 0.3 s before (`mn_pulse`). A hit (not a DoT tick) or a
  jolt skips its next pulse ("Interrupted").
- **When the commander falls** (`Squad.break_squad` → `Enemy.orphan`): the Warden flees, the Mender
  heals at `MENDER_BROKEN_MULT` (half rate) until killed. (A Warden's death precedes its commander's,
  so the flee branch only runs if a commander is removed some other way.)
- **Files:** `Tuning` Commanders block, `Encounter`, `Enemy` (Underlings section), `Tether.link_ward`,
  `EnemyProfiles.DATA` Warden/Mender, `EnemyMoves` `wd_bolt` / `mn_pulse`, `SfxSynth` `ward_block`,
  `ward_shatter`, `mend_pulse`, Blender `warden` / `mender` (about 6.8k triangles each), tests in
  `test_underlings.gd`.

## D. Emergence: ambushes that come out of the world
Today ambushes either start awake in a sealed room or drop off cliffs. Phase 2 adds **spawn
styles**, so enemies arrive in ways that fit them and the place.

| Style | What you see (the tell) | Then | Good for |
|---|---|---|---|
| **Drop-in** (built) | shadows and dust from above | lands | cliffs, ledges, flyers |
| **Burrow** | the ground ripples toward a spot, a cracked red circle fills 0.8 s | bursts up; if you're on it you're bumped aside (small damage, it warned you) | diggers, plants, crabs, worms |
| **Rise** | hands or spines break the surface, red circle 1.0 s | climbs out slowly | crypt and swamp undead-likes |
| **Hatch** | pods or eggs pulse faster as you near, then crack | a small swarm spills out | swarmers, nests in side rooms |
| **Unfold** (mimic) | a prop (rock, chest, stump) breathes or twitches; a faint sound | unfolds into the enemy | treasure rooms, secrets, field chests |
| **Swarm-out** | a vent or hole rattles and glows | a stream of small enemies, one every 0.3 s | swarm kinds, reinforcement waves |

**Rules**
- **Every emergence has a tell of at least 0.6 s** and its own sound. Nothing spawns on top of you
  without warning, and nothing spawns inside a player (it picks a free spot within 1 m).
- **Climbing out is a punish window**: an emerging enemy can be hit for 0.5–0.8 s before it can
  act, so a quick reaction pays off.
- **Triggers:** trip zones on the map (a new text-map marker), bait (approach a chest or a bloom),
  mid-fight reinforcements (a timer or HP threshold in an ambush room), and commander horns.
- **Mimic etiquette:** a mimic always has a tell you can learn (breathing, a wrong shadow, a
  sound), never sits in place of the only key or lever, and drops what the chest would have.
- Emerged enemies count toward ambush-room waves; the map still only uncovers by exploring.

Use in the slice: a **burrow ambush** field event on the Saltmere track, burrow and rise path
ambushes in the Spire's corridors, a mimic chest in one Spire branch.

Code home: `scripts/enemies/spawn_style.gd` (`SpawnStyle`: the tell, the emerge animation,
the punish window), called by `AmbushRoom`, `FieldArea` events and the commander.

### As built (step 36)
![Emergence tells](../screenshots/s36-emergence.png)

*Every spawn style's tell, frozen part-way round the player: a burrow's ripple and cracked red
circle (front left), spines rising in a red circle (front right), a vent glowing (back), pods (left),
a mimic chest (right) and a Mirebulb part-way out of the ground (`screenshot_field emerge`).*

- **`SpawnStyle`** (`scripts/enemies/spawn_style.gd`, a node per emergence): `start()` runs a tell
  now; `lurk()` leaves something waiting (pods, a mimic). Tells (all at least 0.6 s) and punish
  windows (`Enemy.emerge`: the new `EMERGE` state, hittable but unable to act, with the generic
  `emerge` keyed action and the body coming up out of the ground or growing out of a pod or vent):

  | Style | Tell | Sound | Punish |
  |---|---|---|---|
  | drop | purple circle 0.8 s (+ up to 0.3 s so a wave doesn't land on one beat) | — | none (lands ready, as before) |
  | burrow | three mounds of earth run in (0.4 s), then a cracked red circle fills 0.8 s; bursts up and bumps anyone on it aside (4% max HP, a shove) | `burrow_rumble`, `burrow_burst` | 0.55 s |
  | rise | red circle 1.0 s, bone spines push up through it | `rise_crack` | 0.8 s (climbs out slowly) |
  | hatch | pods pulse (faster from 9 m in), then shake 0.9 s and crack; the swarm spills round them | `hatch_crack` | 0.5 s |
  | unfold | a chest that breathes (a faint `mimic_breath` every 3.5 s within 10 m); within 2.4 m it twitches 1.0 s, then unfolds; the enemy drops what the chest held (`loot`) | `mimic_breath` | 0.7 s |
  | swarm | a vent in the floor (`vent_prop`) rattles and glows 0.9 s, then lets one out every 0.3 s | `vent_rattle` | 0.5 s each |

  Each comes out at a free spot within 1 m of its spot (never within 0.9 m of a player), on the
  field's ground (`height_at`). While a tell runs the node is in the `emerging` group and
  `AmbushRoom.alive()` counts what it still owes its room (`pending()`), so waves wait for it;
  a room reset frees them (and rebuilds its pods).
- **AmbushRoom:** wave entries take `"style"`: burrow (the first comes up where you stand, the rest
  3–4 m round you, inside the room), rise (3.4–4.4 m round you), swarm (out of the vent at `"at"`),
  hatch (pods at `"at"`, standing and pulsing from the start, released when their wave comes).
  `reinforcements`: `{"wave", "after": s | "down": share, "style", "at", "entries"}` join their wave
  once per attempt, only while it is still being fought.
- **The horn** (`Enemy.call_reinforcements`, profile `horn_call`): two Gristlehops burrow up 2–3.5 m
  round the squad's middle (inside its room; on open ground in the field, `FieldArea.open_at`), join
  the room's wave and the squad. If the commander dies during their tell they never come.
- **Saltmere:** a trip zone (`z`, a new text-map marker: `FieldArea._trip`) on the lake path: step
  on it and two Mirebulbs rise while a Gristlehop burrows up. A fifth event spot by the portal home
  and a fifth event kind, the **burrow ambush** (a Rustcarapace and a Gristlehop burrow up under the
  track; `event_burrow()`).
- **Drowned Spire:** the three path ambushes burrow and rise (Stormwings still drop in); Ambush B's
  second wave, half beaten, brings two Gristlehops out of a vent in its corner; the side room is a
  nest (its second wave hatches from pods in the corner).
- **Not yet:** the mimic chest in a Spire branch waits for the Tidepot (step 40): `unfold` is built
  and tested (a chest-shaped prop for now). Ambush waves and field events don't roll commanders
  yet (step 41).

## E. Attack patterns worth reading
Each kind keeps its identity but learns **rhythm**: strings, follow-ups and pack combos, so a fight
is a dance of tells and gaps rather than one swing at a time.

**Toolbox**
- **Strings:** 2–3 blows with a tell on the first and short, *readable* gaps between; the last
  blow has the long recovery (the punish).
- **Follow-ups:** a special that leads into a second move if you're in the wrong place (a roll that
  ends in a stomp ring if you're close).
- **Shaped volleys:** bolts and bulbs in patterns with a gap to stand in: lines, rings with an
  opening, chasing trails.
- **Pack combos:** two kinds timed together, a setup and a punish (a Mirebulb roots a bulb ring,
  the Gristlehops pounce into the gaps). Always both tells visible at once.
- **Delays:** a blow held a beat longer than you expect (the tell stays up the whole time, so it's
  still fair; it punishes mashing block, not reading).

**Pass on the existing five** (one new move each, plus rhythm):
| Kind | New |
|---|---|
| Gristlehop | Bite → bite string; packs of 3 **relay pounce** (one after another, 0.5 s apart, each with its own circle) |
| Rustcarapace | Roll **ricochets once** off a wall (the line telegraph shows the bounce); ends in a stomp ring if you're within 3 m |
| Mirebulb | Bulb patterns: line toward you, ring round you with one gap, or a chasing trail |
| Stormwing | Two Stormwings **cross-dive** in an X; a lone one feints its first rear-up only on Hard (tell stays up) |
| Hexlantern | **Tether**: links two allies with a visible beam; they share damage taken until you break the line of sight or kill one |

### As built (step 37)
- **Strings** are data now (`string`, `string_time`, and per blow `string_mult`, `string_reach`,
  `string_arc`; `Enemy._next_blow`): the first blow follows the one wind-up tell, the last carries
  the long recovery. A skirmisher's string ends with its hop back out.
- **Gristlehop:** bite → bite (`gh_bite`, then `gh_bite2` snapped from the other side; 0.8× and
  1.0× damage, the second reaching 0.3 m further), then the hop back. **Relay pounce:** a leader's
  pounce calls up to two awake pack mates within 9 m; each waits 0.5 s more than the last, then
  pounces with its own tell and its own circle where you are. A relay takes one special token (it
  is one pack move).
- **Rustcarapace:** the roll **ricochets** once off a wall: a ray along the line finds it, the roll
  stops 0.7 m short and goes off at the mirror angle for what's left (at most 7 m, short of any
  wall). Both legs are telegraphed from the start; the second's line stays up until the beetle
  reaches the bounce. A thud and a little shake at the bounce. If you're within 3 m at the end, it
  rears (`rc_stomp`, a 3 m ring filling 0.7 s) and stomps, then is dazed as before. Its jab is
  **delayed** 35% of the time: the held tell lasts 0.45 s longer.
- **Mirebulb:** bulb patterns by turns (`bulb_spots`): a **line** of five from in front of it
  through you and 2.5 m past; a **ring**: one under you and five of six round you at 3 m (the
  sixth is the gap; it sinks and sways, `mb_root`, held); a **trail**: five bulbs, one every 0.4 s
  where you are (a 1.0 s tell each; `mb_chase`). A pattern's bursts hit you once. **Pack combo:**
  with the ring, the nearest free Gristlehop within 10 m pounces into the gap, landing 0.6 s after
  the ring, its circle up together with the ring's.
- **Stormwing:** the **cross-dive**: a second free Stormwing within 14 m dives with it, from its own
  side, on the same tell, so the two lines cross at you. On Hard a lone one's first dive is a
  **feint** (`sw_feint`: it rears, sags, rears again) with the tell, and its line, 0.6 s longer.
- **Hexlantern:** the ward and the **tether** by turns (with two allies within 10 m). Arms flung
  out (`hx_tether`, held), then a gold beam (`Tether`) links the two nearest allies for 10 s; each
  passes half the damage it takes to the other. It breaks when one dies, when a wall comes between
  them, or past 14 m.
- Filmstrips: `docs/art/anim/enemy_<id>.png` for the five (`anim_sheet.gd -- <dir> enemies`).

## F. The cast: 10–12 per region
### Region template
Each region gets **10–12 regular kinds** (mini-bosses and bosses on top), about **8–9 unique to
it** and **2–3 returning** from earlier regions in the region's affinity colours. Fill the roles:

| Role | Count | Job in a fight |
|---|---|---|
| Commander | 1 | gives orders, places fields, the priority target |
| Brute | 1–2 | slow, tanky, controls space |
| Skirmisher | 2 | fast, flanks, punishes standing still |
| Ranged | 1–2 | pressure from afar, forces you to move |
| Caster | 1 | fields and ground patterns |
| Support | 1 | buffs, wards, heals |
| Emerger | 1 | ambushes out of the ground |
| Swarm | 1 | many weak bodies, tests your sweeping attacks |
| Mimic or trap-enemy | 0–1 | rewards attention in treasure spots |

### Region 1: Saltmere Flats and the Drowned Spire (now 5 → 11)
| Kind | Role | Element | Signature | Spawn style |
|---|---|---|---|---|
| Gristlehop (built) | skirmisher | Neutral | relay pounce | drop-in, field packs |
| Rustcarapace (built) | brute | Ground | ricochet roll | patrols |
| Mirebulb (built) | caster | Water | bulb patterns | hatch from bog pods |
| Stormwing (built) | ranged flyer | Thunder | cross-dive | drop-in |
| Hexlantern (built) | support | Dark | ward, tether | with packs |
| **Warcaller** | commander | Ground | banner, Torpor sigil, orders | leads warbands |
| **Siltmaw** (built) | emerger | Ground | travels under the sand as a moving ripple, bursts up under you, bites, sinks again | burrow |
| **Brinecrab Sentinel** (built) | brute / guard | Water | big front claw guards from the front (blocks your blows like you do), slams and opens up; hit it from the side or parry its slam | patrols, guards doors |
| **Gullrake** (built) | swarm flyer | Neutral | flocks of 5–7 weak divers that peel off one at a time | drop-in, swarm-out from cliff nests |
| **Tidepot** (built) | mimic | Water | a barnacled urn in branches and nooks; unfolds, sprays a water jet line | unfold |
| **Reedlash** (built) | ranged plant | Water | rooted reed clump in the marsh that lashes in a cone and throws thorns; can't move, so you go round | burrow (sprouts from the reeds) |

### As built (step 38)
![Siltmaw and Reedlash](../art/sheets/siltmaw.png)

*The Siltmaw's model sheet (front, 3/4, side, back, game camera, silhouette); the Reedlash's is
[`sheets/reedlash.png`](../art/sheets/reedlash.png).*

- **Siltmaw** (emerger, Ground; pattern `burrow`). **Under the ground** it is a ripple: three
  mounds of earth running over it, the body hidden, no collision layer (it passes under you) and
  out of reach (`hit_radius()` is far below zero, so no blow, shot or blast measures it in range).
  It runs at you at 5 m/s, then circles at 4.5 m while its special cools down (1.2–2.2 s). Within
  2.6 m, with a special token free, it **surfaces**: a red circle (1.3 m) where you stand fills for
  1.0 s while the ripple runs in under it (`_begin_travel`), then it bursts up: whoever is still on
  the circle takes 1.5× its strength (unblockable, Ground) and is shoved aside; its affinity's field
  is left there. It climbs out (`emerge("burrow")`, its own `sm_burst`) for 0.6 s: the punish.
  **Up top** it stays where it came up and turns to you; in reach (1.9 m) it rears back with its maw
  open (`sm_gape`, held 0.55 s) and bites → snaps (`sm_bite` 0.8×, then `sm_snap` 1.15× reaching
  0.5 m further), then a 1.0 s recovery. After the string, or 3 s up top with nobody to bite, it
  gulps and **sinks** (`sm_sink`, 0.75 s: it can still be hit; a stun or parry mid-sink keeps it
  up). It feels the ground (hearing 9 m all round). Comes out of the world by `burrow`.
- **Reedlash** (rooted ranged plant, Water; pattern `rooted`). It never moves (`_move_dir` does
  nothing, no leash) and turns slowly (turn 1.0: a tenth of the way round in 0.1 s), and
  everything it does is in front, so the answer is to go round it. A **thorn fan** every 2.6 s at
  whoever is in its front 70°: three thorns 16° apart (`thorn_dirs`; at 8 m that leaves more than a
  body's width between them), 0.7× strength each, blockable, flung from its seed head on
  `rl_throw`'s contact frame. Within 4.2 m in front, the **lash**: a red cone (4.2 m, 110°) fills
  for 0.85 s while it draws both whip-reeds back, then sweeps them across (`rl_lash`, contact at
  the cone's end): 1.5× strength, unblockable, and you're thrown back out of the cone; then a
  0.9 s recovery. A ranged kind that isn't a flyer no longer hovers (`Enemy._flyer`). It sprouts
  (`rl_sprout`) when it emerges.
- **Squads:** both carry `no_squad` (they can't follow orders), so a commander never musters them.
- **Models** (Blender, `build_creatures.py`): Siltmaw 12.6k triangles (a banded worm in a soil
  collar, back plates, a spade-shaped head plate over a round maw with a ring of teeth and a
  glowing throat, digging claws; collision 0.55, hit 0.65); Reedlash 11.8k (root mound, reed
  blades, a stalk with a cattail seed head: slit mouth with thorny lips, thorns all round, two
  arcing thorned whips). Neither has legs (`waddle`); the soil collar and root mound are part of the
  body, so their moves keep the body lean small and put the motion in the head and arms.
- **Saltmere:** the burrow ambush event is now two Siltmaws and a Gristlehop; the marsh pack is two
  Reedlashes and a Mirebulb (rooted kinds stand 2.6 m out from the pack's middle, facing away from
  it, so between them they cover every side). The full recipes (the kill zone with mire, the
  treasure trap) wait for step 41.
- Filmstrips: [`enemy_siltmaw.png`](../art/anim/enemy_siltmaw.png),
  [`enemy_reedlash.png`](../art/anim/enemy_reedlash.png). Tests: `tests/unit/test_step38.gd`.

### As built (step 39)
![Brinecrab Sentinel and Gullrake](../art/sheets/brinecrab_sentinel.png)

*The Brinecrab Sentinel's model sheet; the Gullrake's is
[`sheets/gullrake.png`](../art/sheets/gullrake.png).*

- **Brinecrab Sentinel** (guard brute, Water; pattern `guard`). Its huge right claw is held up in
  front like a shield: **every blow and shot from its front 120° is blocked** (`Enemy.claw_guards`,
  checked in `PlayerController.weapon_strike`): 0.2× damage, never a crit, no status, no stun, a
  clank and a blue spark, and the claw jolts (`bc_block`). Spells get through. It turns slowly
  (turn 1.6), so the answer is to go round it; it walks where it faces, plants itself in reach
  (2.0 m) and snips with its small claw (`bc_ready` held 0.6 s → `bc_snip`, blockable). Its
  **slam** (within 3.4 m, you in front, every 4.5–6.5 s): the big claw rears back (its front is
  open all through the tell) while a red circle (1.7 m, 1.9 m in front) fills for 0.95 s, then it
  comes down (`bc_slam`): 1.7× strength, **blockable, and a parry stuns it**. The claw sticks in the
  ground for 1.5 s (`bc_stuck`: it tugs twice and wrenches it free), its front open: the punish.
  Stunned or emerging, it can't guard either. Collision 0.9, hit 1.05, height 1.9; ×1.3 rewards.
- **Gullrake** (swarm flyer, Neutral; pattern `flock`; joins no squad). Weak (32 HP at level 1)
  and fast; it hovers like the Stormwing. A flock weaves round you at 3.4 ± 1.1 m, each on its own
  beat (so some are always in a sweep's reach), turning back now and then and keeping 1.3 m from
  its mates. **One at a time** peels off (`Enemy.flock_busy`: no mate within 14 m is raking) and
  **rakes**: it rears up with its talons forward (`gr_rear`) while a red line through you fills for
  0.7 s, swoops low down it at 13 m/s (`gr_rake`, 0.9× strength, blockable; a parry stuns it), and
  lands for 0.8 s (`gr_land`, the punish) before it flies back up to the flock. A woken flock
  sends its first in 0.3–0.8 s (`first_rake`). Collision 0.42, hit 0.55 (its wings).
- **Models** (Blender): Brinecrab Sentinel 14.8k triangles (a barnacled carapace with glowing
  gill slits and rim spikes, six stocky legs, eyes on stalks over a brow and mandibles; the crusher
  claw is the silhouette: a palm as wide as the body with growth ridges, barnacles and brine pores,
  two toothed fingers; a small pincer on the left); Gullrake 5.2k (kept small for flocks: a lean
  pale gull with a dark cap and wingtips, a hooked bill, three long raking talons per foot). The
  crab walks (six legs); the gull flies.
- **Where they are:** a flock of five Gullrakes by the chasm bridge (Saltmere's second pack), a
  Brinecrab and a Gristlehop in the south pocket, and a Brinecrab on the Spire's first patrol beat.
  The full recipes (the Swarm with a Hexlantern on the bridge, Brinecrabs on doors) wait for step 41.
- **Frame rate:** the benchmark has a `flock` scenario (the meadow plus seven Gullrakes and a
  Brinecrab, all awake): 3,205 draw calls and 1.58M triangles against the crowd budget of 3,500 and
  1.6M ([perf README](../perf/README.md)). It fits, but a hovering flyer costs about twice a
  walker's draw calls (its shadow falls across more cascades), so a flock is the most a fight should
  hold of them.
- **Open for step 41:** the bot clears the flock with its sweeps before the first rake lands (0
  rakes in the full and quick runs; with a player standing still they rake about every 2 s), and its
  claw caught 4–7 of the bot's blows. Tune the flock's HP and how soon it rakes when the encounters
  are rebalanced.
- Filmstrips: [`enemy_brinecrab_sentinel.png`](../art/anim/enemy_brinecrab_sentinel.png),
  [`enemy_gullrake.png`](../art/anim/enemy_gullrake.png). Tests: `tests/unit/test_step39.gd`.

### As built (step 40)
![Tidepot](../art/sheets/tidepot.png)

*The Tidepot's model sheet. In the Spire's chest room: [`screenshots/spire_urns.png`](../screenshots/spire_urns.png).*

- **Tidepot** (mimic, Water; pattern `mimic`; joins no squad). A hermit living in a barnacled clay
  urn. It **waits as one of the urns** in a cluster (`SpawnStyle` unfold with the `"urn"`
  disguise, built from `Urn.build_look`, so it is the same urn); a sharp eye tells it apart: it
  breathes (a slow swell), its lip twitches, **brine drips down its side** every 1.4 s and it
  gurgles faintly within 10 m (`pot_gurgle`). Come within 2.4 m and it unfolds (1.0 s tell, 0.7 s
  punish); **strike it first** (it's in the `breakables` group like the urns) and it comes out
  reeling for 1.5 s. It drops what a chest would (`chest` table) on top of its own rewards (×1.5).
- Awake, it **keeps you at 3–6 m**, sidling round you (walks in from further, backs off sideways
  from closer); up close it **snaps** its pincers (`tp_ready` held 0.5 s → `tp_snap`, blockable).
  Its **jet** (2–7 m, every 3.5–5 s, facing you with a clear line): it rears back with its spout on
  you (`tp_aim` held) while a red line (8 × 1 m, **stopped by the first wall**) fills for 0.85 s,
  then sprays it (`water_jet`, a pale rope of water and a splash): 1.4× strength, unblockable (step
  out of the line), and a shove down the line. Then it sags, spent, for 1.0 s (`tp_jet`), the punish.
- **Clam-up:** three blows within 1.6 s (blows it didn't block) while it moves or winds up and it
  pulls into its urn (`tp_clam`, 1.3 s): **every blow from every side is blocked** (`claw_guards`,
  0.25×, the same path as the Brinecrab's claw) while a red ring (2.2 m) fills round it; then it
  **bursts out** (`tp_burst`) in a splash: 1.0× strength, unblockable, a shove away. Once per 7 s.
  So mashing is answered, and the jet's sag is the safe time to pile in (it never clams there).
- **Urns** (`Urn`, `scripts/world/urn.gd`): clutter you can smash with any melee blow (`urn_smash`,
  shards, a slosh of brine). Each spills a few coins and, 15% of the time, an item (the `urn` drop
  table; `DrownedSpire.treasure_dropped` → `TestArena._on_treasure_dropped`). No collision.
- **Where:** `DrownedSpire.URNS` / `MIMICS`: a cluster of three urns and a Tidepot in the chest room
  (a branch off Ambush A, the north-east corner), four urns and a Tidepot in the treasure dead end
  behind the Sluiceguard (along its north wall), and three real urns in the secret nook (a reward for
  finding it). Each Tidepot stands more than 2.9 m from every chest, so opening a chest never wakes
  it: you have to go to the urns. Dressing keeps clear of them. The full Treasure trap recipe (with
  a Siltmaw) waits for step 41.
- **Model** (Blender): 9.7k triangles: a round terracotta amphora with painted bands and dots, a
  sea-green patina lip, barnacles and weed; four thin crab legs out of holes at its base; two small
  pincers over the lip; a soft head with stalked eyes, a siphon spout and a barnacled lid. Gait:
  walk (four legs trot). Collision 0.45, hit 0.48, height 1.4; hitbox audit 0 flagged.
- **Bot:** the route smashes each cluster (an `urns` action after the chests of the nook, the
  chest room and the dead end) and wakes the Tidepots, which the fight logic then beats. The report
  prints urns smashed, Tidepots out and beaten, jets and clam-ups; the dungeon phase checks 10 urns
  and both Tidepots beaten.
- **Open for step 41:** the bot strikes each Tidepot before it unfolds (the longer punish) and
  beats it before it sprays: 0 jets and 0 clam-ups in the full run. Its jet and clam-up are covered
  by the unit tests and the `urns` screenshot; check them against a real player when the
  encounters are rebalanced.
- Filmstrip: [`enemy_tidepot.png`](../art/anim/enemy_tidepot.png). Tests: `tests/unit/test_step40.gd`.

### Region 2: a swamp (Dark, Venom), built (steps 121-157, Dec 2026)
**As built:** the route is camp → Realm Portal (locked until the Spire Leviathan is beaten, `RegionDef.unlock_after`) → **Gloamfen** (Stilthome, three spokes to Bloom Idols behind jump courses, a causeway) → **the Blight Siege** at the Hollow's gate → **Blightroot Hollow** (a ring round the draining Vat; Thornwarden, then the Gloam Matriarch). Field Lv 22–27 and Hollow Lv 22–36 on Normal (step 209). The cast, hazards, puzzles, events and bosses are in GDD 08, 09, 14 and 18; the siege is GDD 19.

**Decided at step 121: see [PLAN-region2.md](../PLAN-region2.md)** (Gloamfen field, Blightroot Hollow, a cast
of 6 reused + 3 evolved + 3 new, band 16-30). That plan replaces the sketch below. From the sketch it keeps
Bogmarshal (evolved from the Warcaller), Sporewing (from the Stormwing), Hollowstump (from the Tidepot),
Gloomtoad, Leechling and Rootstalker; Fenhound, Vinelash and Fenwisp wait for later regions.

Original sketch: Returning **Mirebulb** and **Hexlantern**, mostly as Venom.

| Kind | Role | Idea |
|---|---|---|
| **Bogmarshal** | commander | sinks its squad into the mud and surfaces them round you (a Burrow-order); throws spore fields |
| Gloomtoad | brute | belly-flops into a poison puddle; swallows and spits you a short way |
| Fenhound | skirmisher | packs of 3 that circle and take turns, Venom by default |
| Vinelash | skirmisher | swings from hanging vines over you, drops behind |
| Rootstalker | emerger | travels under roots, grabs your feet (Bind, 1.5 s, warned) |
| Sporewing | ranged flyer | drops spore bombs in a line |
| Fenwisp | caster | gloom fields that hide your minimap (Blind) |
| Leechling | swarm | hatches from egg clusters, drains a little HP to its hive |
| Hollowstump | mimic | a stump that unfolds; drops what a chest would |
| (returning) Mirebulb, Hexlantern | caster, support | Venom and Shade variants |

### Region 3: a rogue research lab (Thunder, Fire), built (steps 213-258; balance measured R3-19, docs R3-20)
**Plan: [PLAN-region3.md](../PLAN-region3.md).** The Aetherworks Grounds (a campus ring round the lab dome, three power
relays, the alarm, the Lockdown Siege) → the Crucible (three wings round a containment atrium; powering a wing re-arms its
security; mini-bosses Patient Nine and the Custodian, then Specimen Zero). Cast of 6 reused + 3 evolved from region 2 (Voltoad from the Gloomtoad,
Splicerling from the Leechling, Cablestalker from the Rootstalker) + 3 new robots (Sentry, Bulwark, Overseer). Robots and
experiments follow different rules (plates, short-circuit, reboot); a sixth reaction, Overload (Shock + Burn). As built: GDD 08 (roster table), 09 (Grounds, Crucible, numbers), 14 (hazards), 18 (Specimen Zero), 19 (Lockdown Siege).

Later regions (volcanic, frozen, crypt, ruins, sky, GDD 14) follow the same template, each with its
own commander and its own spin on emergence (lava breaks the crust, ice shatters, the dead rise).

## G. Encounters: putting it together
Fights are authored as **encounter recipes** (data, not code): a list of kinds with roles, a spawn
style, optional commander and forced affinity, and a budget. Starting values: Normal ≈ 8 points,
Hard ≈ 11 (step 45 C: 11 and 15) (swarm 0.5, skirmisher 1, ranged or caster 1.5, brute or support 2, commander 3, Elite ×3).
**Since step 396 the points are per kind and measured**, and each recipe has a size it must press to: [GDD 08 Threat points](08-enemies-variants.md#threat-points-step-396).

| Recipe | Example (region 1) | Where |
|---|---|---|
| **Warband** | Warcaller + its underling + 3 Gristlehops + Rustcarapace + Stormwing (step 67: the underling replaces a Stormwing) | field pack near the gate, Ambush C |
| **Burrow ambush** | 3 Siltmaws, then a Gristlehop drop-in | field event on the track, Spire corridor |
| **Swarm** | Gullrake flock + Hexlantern | the chasm bridge |
| **Kill zone** | 2 Reedlash + Mirebulb in the marsh, mire around them | marsh crossing |
| **Treasure trap** | Tidepot among real urns + a Siltmaw | dead-end branch |
| **Colour pack** | a whole pack in one affinity (all Ember) | random field event |

Every region keeps a mix so no two fights in a row ask the same question.

### As built (step 41)
![The kill zone](../screenshots/saltmere_killzone.png)

*Saltmere's kill zone: two Reedlashes and a Mirebulb beside the marsh track, mire on the track
they cover.*

- **Recipes as data** (`Encounter`, `scripts/enemies/encounter.gd`): each recipe lists its waves
  (AmbushRoom's entries: kind, count, spawn style, pinned spot, variant, affinity), a commander
  (`never`, `always`, or `roll`: a Warcaller heads the first wave `Tuning.COMMANDER_CHANCE` of the
  time), an optional forced colour (`"affinity": "pack"`: one roll for everyone), alternative
  line-ups (`pools`) and the **extras** Hard adds. `Encounter.waves(id, rng, mode)` builds a fight;
  `Encounter.pack` flattens one for a field pack (`FieldArea._pack_recipe`).
- **Roles and budget:** every kind has a role (`Encounter.ROLES`) and the role a cost (swarm 0.5,
  skirmisher and emerger 1, ranged, caster and mimic 1.5, brute and support 2, commander 3; Elite
  ×3). Recipes are authored for Normal with every wave within 8 points (the warband is 8.5).
  **Hard grows each wave by the budgets' ratio** (8 → 11, Very Hard 13; `Encounter.fill`): the next
  extra in turn that still fits, until none does, so a small fight gets one more body and a big one
  two; boss waves are left alone. This replaces the old "one extra per wave" on Hard in the Spire.
- **The recipes:** warband, burrow ambush (three Siltmaws come up under you, then a Gristlehop
  drops), swarm (five Gullrakes and a Hexlantern), kill zone (two Reedlashes and a Mirebulb with
  mire on the track they cover), treasure trap (a Tidepot among urns; when it unfolds a Siltmaw
  burrows up under you), colour pack (one of three line-ups, all in one affinity), and the smaller
  field fights so the walk varies: skirmish, crossfire, guard, the Elite pack, the rockslide, the
  trip zone's rising and the pass.
- **Saltmere** (walked in order): skirmish in the first meadow → **kill zone** in the marsh (mire
  patches on the track, `SaltmereFlats.KILL_ZONE_MIRE`) → crossfire on the south bank → guard (a
  Brinecrab, a Gristlehop and a Stormwing) in the south pocket → **swarm** by the chasm bridge →
  **warband** before the pass. Events: the burrow ambush is the recipe (two waves), the rockslide
  and the pass roll commanders, and a sixth event kind, the **colour pack** ("A pack steeped in
  Ember prowls here…"). 22 pack enemies plus the warband's Warcaller (was 18).
- **Drowned Spire** (every wave within budget on Normal):

| Room | Wave 1 | Wave 2 | Wave 3 |
|---|---|---|---|
| A | 2 Gristlehops, Mirebulb, a Siltmaw burrows up (4.5) | Brinecrab, 2 Gristlehops, Stormwing (5.5) | |
| B | 4 Gullrakes, Hexlantern, Stormwing (5.5) | Rustcarapace, 2 Reedlashes rise, Mirebulb (6.5) + 2 Gristlehops from the vent | |
| Side (D) | Gristlehop, Siltmaw, Hexlantern, Mirebulb (5.5) | Rustcarapace, 3 Gristlehops hatch (5) | |
| C | Warband (8.5) | Brinecrab, Hexlantern, a Reedlash rises (5.5) | Elite Rustcarapace, 3 Gullrakes (7.5) |
| Path 1 | Burrow ambush: 3 Siltmaws (3) | a Gristlehop drops (1) | |

  Paths 2 and 3, the Sluiceguard, the boss and the trials are unchanged. A **Brinecrab Sentinel
  guards the key door** from the hub side, claw up (`DrownedSpire.door_guard`); the dead end behind
  the Sluiceguard is the **treasure trap** (`DrownedSpire.TRAPS`, `_spring_trap`). Hard's extras:
  Hexlantern, Stormwing, Gullrake, Rustcarapace, Siltmaw, Mirebulb, each room starting further round.
- **Bot:** the colour pack takes the traveller's event spot (the gift is a unit test); the field now
  has 6 waves and 23+ pack enemies, the Spire 17 waves, every one of the 11 kinds is met, and the
  dungeon phase checks the treasure trap sprang and the door guard fell.
- **The runs:** full bot run 99 PASS (title 17), quick 16 PASS; the field's 23 pack enemies all
  beaten; the Gullrakes now land rakes on the bot (2–4 a run, 0 before: the swarm's Hexlantern
  wards them through the bot's first sweeps), and the Brinecrabs caught 31–38 of its blows (4–7
  before: two more crabs, one on the door). Damage per room (share of max HP): A 35%, B 50%, side
  30%, Sluiceguard 89%, C 102%, boss 526% (one full run, with flasks).
- **Open:** the flock's HP and first rake were left as they were (the ward and the indoor flock in
  B were enough to make it land); a balance pass (`tools/balance_run.gd`, three at once) should
  confirm C, now the biggest room fight, against the GDD 09 targets. The mire patches are the
  Spire's square panels; a softer, field-shaped bog would read better.
- Tests: `tests/unit/test_step41.gd`.

### As built (step 45 C): a denser crowd
- **About 30% more of everything,** rounded, with at least one more body per fight: warband 5 → 7
  (3 Gristlehops, 2 Stormwings), burrow ambush 4 → 5, swarm 6 → 8 (7 Gullrakes), kill zone 3 → 4
  (3 Reedlashes), treasure trap 2 Siltmaws, colour pack pools 4 → 5, skirmish, crossfire, guard,
  rising and pass 3 → 4, the rockslide 6 → 8, the Elite-led pack 3 → 4. The Normal budget is 11
  points, up from 8 (Hard 15, Very Hard 17). Hard still grows waves by the ratio.
- **Saltmere's packs** go 22 → 30. Bigger packs stand in a wider ring (`FieldArea._ring_grow`).
- **Spire:** A 4+4 → 5+5, B 6+4 → 8+5 (vent 2 → 3), side 4+4 → 5+5, path ambushes 2 and 3 → 4 each,
  C 12 → 15 (its last wave kept at 3 Gullrakes: C is the run's spike), Trial of the Tide 8 → 10 (its
  timer 50 → 62 s), the Hard Elite room 7 → 9 (Elites 4 → 5). The boss and the Sluiceguard are
  unchanged.
- **Elites and variants:** per-spawn odds are unchanged, so Rares and Elites rise with the crowd.
- **Simultaneous hits stay capped** by the attack tokens (`EnemyProfiles`: 2 melee, 2 ranged,
  2 specials per player); a unit test fills ten attackers and still gets two of each.
- **Enemy toughness and damage:** see GDD 09, Balance pass (step 45 C): HP by role so fodder takes 2+
  hits and the rest 3+, Elites 8+, hitting harder and attacking sooner; regular enemies ×0.65
  damage.
- **Performance:** `crowd` and `flock` now run over their budgets ([perf README](../perf/README.md)); accepted, with merging each creature's material slots as the next performance step.
- Tests: `tests/unit/test_step45.gd`. Tools: `tools/hits_table.gd`, `balance_run.gd -- --spire`,
  `check.sh --spire` (the `test-scope` skill).

## H. Group instincts: a crowd without a commander
Research (step 42) on how action games make a mixed crowd feel like a team, and what EvoShard takes
from each:

| Source | What it does | What EvoShard takes |
|---|---|---|
| Doom (2016) and Eternal: attack tokens | Each attack type has a few tokens; a demon needs one to attack and gives it back after | Already built (melee, ranged, special tokens); now the slots also **open up** when you're pinned |
| Brawlers (freeflow, kung-fu circle) | Only one or two attack at once, and their blows come **one after another**, never stacked on one frame | **The beat**: attacks on one player land far enough apart to parry each (step 562; blows only, 0.3 s, before) |
| F.E.A.R. (Orkin, GDC 2006, "Three States and a Plan") | Squads cover and flank mostly by spreading between cover, and they *say* what they do, which is why they read as smart | **Crossfire** spacing for shooters, and every instinct pops a word over the head ("Opening!", "Enraged!", "Falters!") |
| Diablo elite affixes | Single affixes are easy; the danger is two that combine (a pull into a stun), and some packs grow stronger as members die | **Hammer and anvil** (a setup from one kind, punished by another) and **morale** (an avenger brute) |
| Elemental reactions (Divinity, Genshin) | Two effects on the ground meet and become a third | **Field reactions**: fire + poison flash over, fire + frost boil off |

### The instincts
| Instinct | What happens | Your answer |
|---|---|---|
| **Beat** (step 562) | Every attack books the moment it lands on you. Two enemies' contacts are **0.85 / 0.80 / 0.75 / 0.70 s** apart (Normal to Nightmare), or together when they are a designed pair (an X-dive, a pincer, a volley). A later one holds its tell up to 0.6 s longer; one that would need more doesn't start and tries again shortly. At most two red shapes on you at once, no circle within 3 m of another's | Press block afresh for each blow; one press answers a pair |
| **Opening** (hammer and anvil) | While you're pinned (Bound, Numb, a jolt's stagger, 2+ Chill stacks) the crowd gets **one more melee slot**; whoever takes it says "Opening!" | Don't stand in Chill fields and Torpor sigils with a crowd near; cleanse, or guard until it passes |
| **Crossfire** | Shooters on one player keep at least 60° apart (seen from you): a Mirebulb in its band shuffles round, a Stormwing turns its orbit | Stepping out of one line doesn't clear the other: close on one shooter |
| **Morale** | An ally falls within 10 m: the nearest brute or guard is **Enraged** (Rallied: faster recoveries, never shorter tells). A skirmisher or swarmer under 40% HP with two or fewer of its side left **falters** (a 1 s daze, "Falters!") | Kill the brute first, or kill near the hurt little ones for the free punish |
| **Field reactions** | Two enemy fields that touch react once. **Fire + poison → flashfire**: a red circle over both fills (0.8 s), then a burst and Burn on everyone inside, **enemies too**. **Fire + frost → steam**: both end with a hiss (good for you) | Step out of the red circle, and pull enemies into it |

Rules kept: nothing here shortens a tell; every instinct shows itself (a word, a red circle); bosses
and mini-bosses keep their own timing (no beat, no morale). A reaction belongs to nobody, which is
why it can hurt enemies (debuff fields themselves still affect players only).

**Clash packs:** a colour pack (G) is now a **clash** 35% of the time: two colours whose fields
react (Ember + Venom, or Ember + Frost), taking turns down the line-up.

### As built (step 42)
- `GroupTactics` (`scripts/enemies/group_tactics.gd`) holds every instinct's numbers and logic.
  the contact schedule (step 562, "Attack timing" below) replaced step 42's beat;
  `opening` reads the target's statuses and the player's `_jolt_t`, and
  `EnemyProfiles.opening_bonus` adds the slot in `take_token` (`Enemy._token` pops "Opening!");
  `crossfire_drift` is used by `_pattern_caster` (not rooted kinds) and `_pattern_orbit`;
  `on_ally_down` runs from `Enemy._on_died` and calls `Enemy.enrage` / `Enemy.falter`;
  `check_reactions` runs each frame from an active `FieldEffect` (`reacting` marks a pair).
- Sounds: `flash_ignite` (the catch, a tell) and `steam_hiss`.
- `Encounter.CLASHES` and the colour pack's `clash_chance`.
- Tests: `tests/unit/test_step42.gd` (297 unit tests green). Full bot run 99 PASS, title 17; the
  field's 23 pack enemies all beaten, 34 blows caught on Brinecrab claws, 5 Gullrake rakes.
- **Open:** the bot report doesn't yet count the instincts firing (beats held, openings, enrages,
  falters, reactions); a counter in `smoke_arena._report` would show how often each comes up. The player's own fire spells could ignite poison pools too (a reaction you start);
  Shade and Venom pools have no reaction yet; morale could make a skirmisher flee rather than
  falter once leashing no longer heals.

### Pack plays and the guard-break (step 69)
A pack **without a commander** (no `Squad`, no boss) now acts together every 6-9 s
(`Tuning.PLAY_CD`). The first member to tick after the timer asks `GroupTactics.choose_play` which
plays its living kinds can run, shows **"!" over every member** with a war-drum cue, and then nobody
starts a blow or special for `PLAY_TELL` (1.2 s): they only walk to their places. After that every blow
goes through the usual attack token, the contact schedule and its own full tell, so a play never shortens a tell or
adds a slot. Kinds join by `pack_roles` in `EnemyProfiles.DATA` (pinner, striker, brute, shooter,
flanker); a play row is `{needs: {role: count}, weight, max_hp}` in `GroupTactics.PLAYS`.

| Play | Needs | What the pack does |
|---|---|---|
| **Pin and punish** | pinner + striker | the pinner's special is ready at once; the striker waits for the opening it makes |
| **Flank** | 2 flankers | the two melee units take opposite sides (±80°): a lighter Pincer |
| **Herd** | shooter + brute | shooters stand on the side you would run to while the brute advances |
| **Collapse** | 3 members, you below 40% HP | the ring closes to 60% of its radius (slots unchanged) |

The Mirebulb ring + Gristlehop pounce, the Stormwing X-dive and the Gristlehop relay stay in their
own specials (folding them in would move their timing); they are in the table as `native` rows.

**Anti-turtle:** holding guard for more than `GUARD_HOLD` (1.5 s) lets a brute or guard (not a boss)
that is in reach and facing you start a **guard-break**: a red circle in front of it for
`GUARD_BREAK_TELL` (0.9 s), then an unblockable hit (`GUARD_BREAK_DMG`). Guard doesn't stop it;
a fresh press timed to the hit parries it, and stepping out dodges it. One per `GUARD_BREAK_CD`.

**Build pressure:** `AFFINITY_ODDS` [0.08, 0.12, 0.16] → [0.12, 0.16, 0.22]; a field trip whose
events lack a colour pack gets one swapped in with chance `COLOUR_PACK_BOOST` (0.5).
Tests: `tests/unit/test_step69.gd`.

### Attack timing (step 562)
**Before** (`tools/parry_audit.gd`, `secs=40 seeds=2`: every recipe, twice a mode, on a player who holds their ground, every second
fight with the guard up; measured on `main` at eaf313dc with the old beat on the game's clock). *In the bad gap*: neighbouring contacts
by two different enemies more than 0.12 s apart but less than the mode's gap (0.85, 0.80, 0.75, 0.70 s): no fresh parry can answer both.
*Most over you*: attacks whose red shapes covered the player at once (the special budget is 2). *Damage/s*: raw damage aimed, as a share
of max HP, before guard, parry or dodge.

| Region | Mode | Contacts/s | In the bad gap | Together | Most over you | Damage/s |
|---|---|---|---|---|---|---|
| Saltmere | Normal | 1.88 | 57.8% | 28.8% | 6 | 8.1% |
| Saltmere | Hard | 2.49 | 57.3% | 32.4% | 6 | 16.4% |
| Saltmere | Very Hard | 2.88 | 54.4% | 35.5% | 6 | 25.8% |
| Saltmere | Nightmare | 3.05 | 55.2% | 35.8% | 7 | 34.1% |
| Gloamfen | Normal | 1.49 | 59.4% | 24.5% | 7 | 6.2% |
| Gloamfen | Hard | 2.20 | 57.1% | 31.0% | 7 | 14.6% |
| Gloamfen | Very Hard | 2.41 | 56.0% | 31.5% | 8 | 22.2% |
| Gloamfen | Nightmare | 2.69 | 55.1% | 34.0% | 8 | 30.9% |
| Aetherworks | Normal | 1.39 | 57.5% | 22.4% | 5 | 4.5% |
| Aetherworks | Hard | 2.27 | 57.9% | 30.4% | 6 | 11.9% |
| Aetherworks | Very Hard | 2.62 | 56.3% | 33.1% | 8 | 19.2% |
| Aetherworks | Nightmare | 2.77 | 54.9% | 34.6% | 9 | 25.8% |
| Skyreach | Normal | 1.14 | 52.1% | 15.5% | 4 | 4.6% |
| Skyreach | Hard | 1.62 | 44.4% | 29.4% | 6 | 9.2% |
| Skyreach | Very Hard | 1.64 | 41.3% | 31.3% | 6 | 12.2% |
| Skyreach | Nightmare | 1.68 | 40.2% | 32.7% | 6 | 15.8% |
| **All** | Normal | 1.49 | 57.3% | 24.0% | 7 | 5.9% |
| **All** | Hard | 2.18 | 55.4% | 31.0% | 7 | 13.3% |
| **All** | Very Hard | 2.43 | 53.5% | 33.2% | 8 | 20.3% |
| **All** | Nightmare | 2.60 | 53.1% | 34.6% | 9 | 27.4% |

The same on a player running a slow ring (`move=1 seeds=1`):

| Region | Mode | Contacts/s | In the bad gap | Together | Most over you | Damage/s |
|---|---|---|---|---|---|---|
| **All** | Normal | 0.30 | 32.9% | 10.3% | 5 | 1.3% |
| **All** | Hard | 0.36 | 36.4% | 8.7% | 6 | 2.4% |
| **All** | Very Hard | 0.47 | 35.5% | 16.7% | 8 | 4.0% |
| **All** | Nightmare | 0.45 | 34.7% | 14.9% | 6 | 4.6% |

**After** (the same runs on the contact schedule). *Longest wait*: the longest any enemy asked for a slot, or for room in the schedule, before it attacked.

| Region | Mode | Contacts/s | In the bad gap | Together | Most over you | Damage/s | Longest wait (s) |
|---|---|---|---|---|---|---|---|
| Saltmere | Normal | 1.03 | 0.0% | 1.9% | 2 | 5.4% | 6.5 |
| Saltmere | Hard | 1.05 | 0.0% | 1.4% | 2 | 8.5% | 11.1 |
| Saltmere | Very Hard | 1.17 | 0.0% | 1.4% | 2 | 12.9% | 20.8 |
| Saltmere | Nightmare | 1.23 | 0.0% | 1.5% | 2 | 16.9% | 13.9 |
| Gloamfen | Normal | 0.96 | 0.0% | 1.8% | 2 | 4.7% | 7.6 |
| Gloamfen | Hard | 1.01 | 0.0% | 1.2% | 2 | 7.9% | 10.5 |
| Gloamfen | Very Hard | 1.07 | 0.0% | 1.3% | 2 | 11.4% | 11.4 |
| Gloamfen | Nightmare | 1.13 | 0.0% | 1.1% | 2 | 15.3% | 14.4 |
| Aetherworks | Normal | 0.95 | 0.0% | 0.3% | 2 | 3.7% | 7.2 |
| Aetherworks | Hard | 1.02 | 0.0% | 0.8% | 2 | 6.7% | 7.8 |
| Aetherworks | Very Hard | 1.11 | 0.0% | 0.8% | 2 | 9.8% | 8.6 |
| Aetherworks | Nightmare | 1.17 | 0.0% | 0.6% | 2 | 13.3% | 8.6 |
| Skyreach | Normal | 0.80 | 0.0% | 0.4% | 2 | 3.6% | 5.1 |
| Skyreach | Hard | 0.99 | 0.0% | 18.0% | 2 | 6.1% | 6.5 |
| Skyreach | Very Hard | 1.04 | 0.0% | 18.9% | 2 | 8.4% | 6.3 |
| Skyreach | Nightmare | 1.07 | 0.0% | 18.9% | 2 | 10.9% | 6.3 |
| **All** | Normal | 0.94 | 0.0% | 1.2% | 2 | 4.4% | 7.6 |
| **All** | Hard | 1.02 | 0.0% | 5.0% | 2 | 7.4% | 11.1 |
| **All** | Very Hard | 1.10 | 0.0% | 5.3% | 2 | 10.8% | 20.8 |
| **All** | Nightmare | 1.15 | 0.0% | 5.1% | 2 | 14.3% | 14.4 |

Running the ring:

| Region | Mode | Contacts/s | In the bad gap | Together | Most over you | Damage/s | Longest wait (s) |
|---|---|---|---|---|---|---|---|
| **All** | Normal | 0.16 | 3.9% | 0.0% | 2 | 0.9% | 7.6 |
| **All** | Hard | 0.14 | 1.4% | 0.0% | 2 | 1.1% | 10.6 |
| **All** | Very Hard | 0.14 | 5.7% | 0.0% | 2 | 1.7% | 8.2 |
| **All** | Nightmare | 0.16 | 3.8% | 0.0% | 2 | 2.2% | 8.1 |

What it means:
- Holding your ground, no two enemies' contacts fall in the gap a fresh parry can't answer, in any region or mode, and never more than two red
  shapes lie on you. Running, 24 of 642 pairs still do: you moved while a shot or a run was on its way, so it met you early or late.
- A crowd lands fewer blows: contacts a second fall by 37% on Normal to 56% on Nightmare, raw damage by 25% to 48%. Step 570 answered with one more enemy a wave and regular damage ×0.72 → ×0.82 (GDD 09 "One more enemy").
- **Rough:** in the biggest crowds one enemy can still wait long (20.8 s at worst, a Gristlehop on Very Hard). About one contact a second
  is shared by everyone there. The longest wait goes first (`EnemyProfiles._goes_before`), and one that has waited `TOKEN_STARVE` s and doesn't
  fit makes the others stop booking (`GroupTactics.wait_for`). Those who wait have jobs since step 566 (below).
- A plain shot whose shooter moved while drawing holds until its slowest flight is on time, or lets the shot go and draws again (`Enemy._fire_bolt`).

### Jobs for waiting enemies (step 566)
An enemy without an attack slot used to stand on you or circle. Now it takes a job by its `pack_roles`, so a crowd shapes the ground instead
of piling up. `GroupTactics.tick_jobs` hands them out, once per player every 0.4 s, to three or more awake enemies.

| Job | Who | What happens | Your answer |
|---|---|---|---|
| **Block** | flanker, brute, striker (patterns skirmish, brute, guard) | Up to three walk round you, never through you, to the widest empty side, and wait there at their ring. They keep their place in the queue for a slot and attack when it comes | Go through the open quarter, or hit the blocker while it waits |
| **Herd** | herder: Mirebulb, Hexlantern, Stormwing's family, Tidemoth, Starstag | Every 6-9 s one lobs a shot at the ground beside you, on the side away from whoever lands next: a red circle for 1 s, its edge at least 3 m from you and from any other circle. It books its moment like every attack | Don't run into it; a parry answers it if you do |
| **Fence** | zoner: Mirebulb, Hexlantern, Starstag, Aurorawing, Sentry's family | "Cut off!": a red line 5 m long fills 3.5 m from you (1 s), then a fence stands for 4 s. Crossing it costs 3% of your HP (the hazard share for the mode) and slows you to 65% for 1 s; never Bind or Chill. The next comes 9-13 s later | Jump it, break it with 3 blows or shots, walk round, or stun the zoner while the line fills |

- **One fence at a time, two on Very Hard and up** (`Tuning.FENCE_MAX`). It looks like its region: brambles, roots, a laser fence, a line of stars, over a red strip that marks what hurts.
- **There is always a way out:** 90° round you, in one piece, with no fence, blocker, red shape or debuff field in it. Checked before a job is given and
  ten times a second after: if an ordinary attack takes that room, blockers step away first, then the fence falls. A shape that already covers you
  doesn't count (you step out of it on the free side). Attacks themselves can still close the ring, as they could before; then nobody has a job.
- **Never** in a boss or mini-boss fight, in a siege, during a pack play or a squad's order, or for commanders. A fence needs open, level floor with 2 m past
  each end, so none stands in a doorway, on a bridge or on a jump course; none crosses another fence (4 m apart) or a live red shape.
- **Measured** (`parry_audit.gd secs=30 seeds=1`, every recipe and mode; `jobs=0` turns them off). Holding your ground: 0.0% of contacts in the bad gap in every
  region and mode, at most two attacks over you, the longest wait 11.9 s. In the modes run both ways (Normal, Very Hard) contacts and damage a second are within 5% of the same crowd without jobs.
  Running a ring, a player who minds no fence crosses about one in three. Jobs a minute of fight:

| Region | Sides blocked | Shots beside you | Fences |
|---|---|---|---|
| Saltmere | 18.3 | 1.5 | 2.1 |
| Gloamfen | 9.9 | 1.4 | 1.9 |
| Aetherworks | 9.0 | 0.6 | 1.8 |
| Skyreach | 1.0 | 0.3 | 1.1 |

- **Cost:** the `crowd` benchmark draws 2,977 calls against 2,830 before (budget 3,500); its triangles (2.3M, 2.1M before) were over the 1.6M budget already.
- **Rough:** Skyreach's crowds are mostly flyers and leeches, which keep moving and never wait on a ring, so few of them block.
- Code: `GroupTactics` "Jobs", `scripts/enemies/zone_fence.gd`, `Enemy._wait_turn` / `herd_shot` / `raise_fence`, `Tuning` "Jobs for waiting enemies". Tests:
  `tests/unit/test_step566.gd`. See one: `tools/sh/render.sh fence_shot <region> out.png`.

### Jobs of their own (step 580)
On top of those three, each of the 31 kinds that wait has one job of its own (`KindJob.JOBS`; what each one does and how to spoil it: the tables in
[PLAN-waiting-jobs.md](../PLAN-waiting-jobs.md), and "While it waits for its turn" on its Compendium page).

- **One rule: an enemy busy with its job is open.** Spoil the job and it is **caught out**: it sprawls 1.2 s, is Exposed, and asks for a slot anew. No stun
  guard follows, so your next real stun still lands. A card says so the first time it happens (`LaterCards` "caught").
- **How many:** two at once on one player (`Tuning.KIND_JOBS_MAX`), never two the same, 3-5 s between two starts, 10-14 s before the same enemy does its job again. Three or more awake enemies;
  never in a boss or mini-boss fight, a siege, a pack play or a squad's order.
- **Its turn comes first.** The job ends when its slot comes, except in a pose of about a second (it finishes that and keeps its place), once red is showing, or while it nurses a friend.
- **What hurts** (the owner: "I'm not against some of them hurting me"): the Gristlehop's nip and the Dawn Lion's swat, only if you keep your back to them (0.5 and 0.6 of a blow); the
  Voltoad's and the Comet Toad's friend coming down (0.5, 0.6). Each shows a red circle, is booked into a gap between the real attacks (`KindJob.book_blow`) and can be
  guarded or parried. Thorns prick for a fence's share once a second, and a Voltoad's sparks add Shock. Nothing else costs you health.
- **Pushes** (Stormwing, Sporewing, Brinecrab, Starshell Sentinel) are white, booked like a blow, stopped by a raised guard, and end short of an edge, a red shape or a hazard.
- **Laid ground** that slows or hurts counts in the quarter that stays free round you, and goes after the blockers and before the fences when that closes.
- **Nothing to work on** (no loose shard, no hurt or fallen friend) for 2 s: it bluffs, a Dare that never bites.
- **Measured** (`parry_audit.gd secs=30 seeds=2`, 400 fights each way, against the same crowds with `kindjobs=0`), standing: 0.0-0.1% of contacts in the bad gap by mode (0.0-0.1% without),
  at most two attacks over you, damage a second within 3% in every mode (4.2 / 7.0 / 10.3 / 13.7% of your HP against 4.3 / 7.2 / 10.5 / 13.6%). 7.6 jobs a minute of fight: 2.7 cut short by a turn, 0.6 helped a friend,
  0.2 pushed, 0.2 hurt. Running a ring: 7.9 a minute, nothing worse than without.
- **Rough:** the longest wait for a turn rose (17.7 s against 10.9 s, one fight on Nightmare). Dares and bluffs are over half of all jobs (4.5 of 7.6), because many jobs need something a full-health
  crowd doesn't give them. The nips and hard landings are rare: a crowd leaves few gaps for them. The audit's player never fights back, so real play will differ. Not yet played by hand, and no bot run was made.
- Code: `scripts/enemies/kind_job.gd` (the table, who gets one, what jobs share), `scripts/enemies/jobs/` (one class a job), `job_prop.gd`, `job_ground.gd`, `Enemy` "Its own job
  while it waits", `Tuning.KIND_JOB*`. Tests: `tests/unit/test_step580.gd`. See some: `JOBS="Stormwing,Mirebulb" tools/sh/render.sh screenshot_field jobs out.png`.

## Build order
Each step is sized to one session and ends with the `verify-and-ship` skill. Steps continue the
phase 1 numbering.

| Step | What | Why here | Skills |
|---|---|---|---|
| **33** ✓ | **Status and field foundation** (A): stat debuffs, stacks, enemy buffs, resistance cuts duration, HUD icons, `FieldEffect`, the telegraph budget, Purge disk | Everything else applies statuses or places fields | enemy-kind (for the budget), sfx (status sounds) |
| **34** ✓ | **Elemental affinities** (B) on the five existing kinds, built ([above](#as-built-step-34)): roll, data, tint and rim, particles, flaming weapons and claws, nameplates, rewards, resistance-leaning drops | Fast, visible payoff: the cast feels bigger at once, using only step 33 | enemy-kind, creature-animation (weapon trails), sfx |
| **35** ✓ | **The commander** (C), built ([above](#as-built-step-35)): Warcaller model, moves, banner and sigils, orders, squad logic, Broken state; one warband in the field and one in the Spire | The biggest change to how fights feel; needs fields and statuses | creature-model, creature-animation, enemy-kind, sfx |
| **36** ✓ | **Emergence** (D), built ([above](#as-built-step-36)): `SpawnStyle` (burrow, rise, hatch, unfold, swarm-out), trip-zone marker, burrow ambush field event, mid-fight reinforcements, the Warcaller's horn | New enemies in step 38 depend on it; the commander's horn uses it | enemy-kind, field-area, dungeon |
| **37** ✓ | **Attack-pattern pass** (E), built ([above](#as-built-step-37)) on the existing five: strings, one new move each, pack combos | Makes the existing cast interesting before adding more; the new kinds are built to the same standard | enemy-kind, creature-animation |
| **38** ✓ | **Siltmaw** and **Reedlash** (burrow and rooted plant), built ([above](#as-built-step-38)) | Show off emergence | creature-model, enemy-kind |
| **39** ✓ | **Brinecrab Sentinel** and **Gullrake** (guard brute and swarm), built ([above](#as-built-step-39)) | Fill the brute and swarm roles; swarms stress performance, so check the frame rate | creature-model, enemy-kind |
| **40** ✓ | **Tidepot** (mimic), built ([above](#as-built-step-40)) | Small; rewards attention in secrets and branches | creature-model, enemy-kind, dungeon |
| **41** ✓ | **Encounter recipes** (G), built ([above](#as-built-step-41)) and a rebalance of Saltmere and the Spire with the full 11-kind cast; bot route and smoke run updated | Turns the parts into fights; ends region 1 | field-area, dungeon, verify-and-ship |
| **42** ✓ | **Group instincts** (H), built ([above](#as-built-step-42)): the beat, openings, crossfire, morale, field reactions and clash packs | Researched from how action games run crowds; makes the 11 kinds fight as a crowd without a commander | enemy-kind, sfx |
| **43+** ✓ | **Region 2** (built as steps 121-157, with look, siege and level passes to 211; plan: [PLAN-region2](../PLAN-region2.md)): swamp field area, swamp dungeon (spore traps, toxic pools, roots), its 9 new kinds and commander, mini-boss and boss | Uses every Phase 2 system; one kind or system per session | all |

**Why this order:** foundations first (33), then the cheapest big win (34), then the feature that
most changes play (35), then the systems the new kinds need (36–37), then the new kinds, then tune
it all as real encounters (41) before starting a new region with the same tools.

## Decisions
1. **Frost colour:** ice-white with a cyan rim; blue stays friendly and safe.
2. **Fourth affinity:** Shade (Dark, Weaken). Storm is not built; it may return later as a fifth.
3. **Commander frequency:** 18% of enemy groups (step 35).
4. **Affinity rates:** 8 / 12 / 16% by mode, as proposed.

## Open questions
1. **Names:** every name here is a working title.
2. **Shade's gloom** only weakens for now; dimming your view (the Blind status) could come with the
   swamp's Fenwisp.
