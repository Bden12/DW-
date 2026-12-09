# 15 · Phase 2: enemies that fight like a team

Phase 1 (steps 1–26) built the slice: a field, a dungeon, five enemy kinds with their own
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
| **Shock** | at 3 stacks: a **jolt**, a 0.5 s stagger (your swing is interrupted, you can still block) | 3, then resets | 5 s | Storm affinity, shock fields |
| **Weaken** | −20% damage dealt | no | 6 s | commander sigils, Shade affinity (if built) |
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

Code home: `scripts/combat/status_effects.gd` (grows stat modifiers and stacks), a new
`scripts/combat/field_effect.gd` (`FieldEffect`), HUD icons in `scripts/ui/`.

### Built (step 27)
![Fields and statuses](../screenshots/s27-fields.png)

*A Torpor field on the player (Numb, Chill), a poison pool, a shock ring still filling, and a war
banner rallying and fortifying the pack (gold marks over their heads); the HUD row shows Chill
(3 pips), Poison (2 of 3), Numb and Exposed, rimmed red.*

- **Data:** every status is a row in `Tuning.STATUS` (duration, matching resistance, DoT share,
  stacks, move/attack/damage changes, what full stacks do). `StatusEffects` reads it; enemies and
  players share it. `Combatant.apply_status(kind, stacks, hit_damage, duration)` is the one way in:
  it cuts the duration by the matching resistance (`DamageCalc.elem_mult`, clamped to 25–150%),
  says the status's name the first time and plays its sound on each new stack.
- **Decisions taken here:** Chill at 3 stacks *adds* Numb (the slow stays too). Shock at 3 jolts
  and resets. The **Cure Disk** now takes the DoTs (Burn, Bleed, Poison); the new **Purge Disk
  Alpha** (70 gold, Disk Shop) takes every debuff and wards you against new ones for 2 s. **Minor
  Mend** takes one stack of each debuff as it heals. A **shrine** clears everything.
- **On the player:** Chill slows your walk; Numb lengthens swings, shots, the charged blow and the
  hold needed to charge it; a jolt cuts off the swing waiting for its contact frame and roots you
  for 0.5 s (the shield still comes up); Bind roots you; Weaken cuts weapon, spell and parry-counter
  damage; Exposed and Fortified scale damage taken.
- **On enemies:** Rallied shortens recoveries (the basic blow's, after a hop or dive, between
  shots), never a tell or a parry stun; Rallied and Hastened speed it up; Fortified takes a quarter
  off and flickers a gold shell on each hit. Buffs show as gold icons over the head (constant
  on-screen size), gold motes (Rallied) and streaks at the feet (Hastened).
- **Fields** (`FieldEffect.spawn(parent, kind, at, caster, target, power)`): kinds so far are
  `torpor`, `poison_pool`, `fire_pool`, `fire_trail` (a line), `frost_patch`, `shock_ring`,
  `weaken_dust` and `banner` (gold, breakable in 4 hits). The limits are enforced in `spawn`, which
  returns null when one says no; a second field of the same kind goes to the nearest clear spot
  beside the first. `FieldEffect.end_all_from(caster)` ends a fallen commander's fields. A banner's
  buff is a 1 s aura refreshed every 0.5 s, so it fades soon after you pull an enemy out.
- **Telegraph budget:** `EnemyProfiles.SPECIAL_TOKENS = 2` "special" slots per player. An enemy
  takes one with `Enemy.claim_tell(tell)` before its special (and the Mirebulb before its puff) and
  gives it back when the tell has played out; without one it waits. Bosses always get theirs (the
  Sluiceguard and the Leviathan), so their adds wait instead. Wards (aimed at allies) and the
  Volatile death blast don't take one.
- **HUD:** `StatusRow` under the vitals: an icon per status (`StatusIcons`, drawn in code), a dark
  sweep for the time gone, a pip per stack.
- **Sounds:** `status_poison`, `status_chill`, `status_shock`, `status_numb`, `status_weaken`,
  `status_exposed`, `jolt`, `cleanse`, `buff_on`, `field_plant`, `field_arm` ([audio README](../audio/README.md#2-the-sounds)).
- Nothing in the slice places fields yet (affinities, step 28, and the Warcaller, step 29, will);
  the spore trap is the one player-facing source of stacks today. The `fields` field screenshot
  and the bot run's `statuses` phase exercise the rest. A banner can only be broken in melee for
  now (shots and spells pass it).

## B. Elemental affinities (colour variants)
A second roll, separate from rank. Any kind can spawn with an **affinity**: a colour, an element
and a status its attacks carry. Ranks still stack on top: an *Ember Elite Rustcarapace* is gold-
plated **and** on fire.

| Affinity | Colour | Element | On hit | Specials gain | Resists / weak to | Look |
|---|---|---|---|---|---|---|
| **Venom** | sickly green | Dark | Poison (1 stack) | leaves a 3 s poison puddle where it lands (telegraphed) | Dark / Fire | green-tinted hide, dripping fangs or claws, green breath puffs |
| **Ember** | red-orange | Fire | Burn | trails fire along rolls, dives and charges (short line field) | Fire / Water | **flaming weapon or claws** (fire VFX on the striking joint), ember sparks, scorched tint |
| **Frost** | pale ice-white | Water | Chill (1 stack) | landing spots freeze into a slick 2 m patch for 4 s | Water / Fire | frost crust on the back, icicle spines, cold breath, white-cyan rim light |
| **Storm** | yellow-violet | Thunder | Shock (1 stack) | blows arc a weaker jolt to a second player within 4 m (co-op) and specials leave a crackling ring | Thunder / Ground | sparking fur or shell, arcs between horns or wings |
| *Shade* (stretch) | deep violet | Dark | Weaken | specials leave a gloom patch (dims your view) | Dark / Thunder | smoky edges, hollow glowing eyes |

**Colour rule check.** Blue means safe or friendly, and the Rare rank already uses blue. So the Frost
affinity is **ice-white with a cyan rim light and a frost-crust material**, never the friendly blue,
and it reads by material (crust, icicles, breath) as much as by hue. Ember is red-orange, which fits
"red is danger".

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

### Orders
The commander shouts an order: a clear gesture (staff raised, drum beat), a 0.8 s tell, a sound
sting, and the order's **icon over every squad member's head** while it lasts (about 8 s). Only one
order runs at a time, with 4–6 s between orders.

| Order | What the squad does | Your answer |
|---|---|---|
| **Surround** | Spreads out evenly round you and closes the ring; skirmishers aim for your back | Back against a wall, or cut out of the ring before it closes |
| **Press** | One **extra melee slot** for the squad (3 instead of 2) while it lasts; Rallied | Block and parry, or kite back toward the banner and break it |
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
| **Siltmaw** | emerger | Ground | travels under the sand as a moving ripple, bursts up under you, bites, sinks again | burrow |
| **Brinecrab Sentinel** | brute / guard | Water | big front claw guards from the front (blocks your blows like you do), slams and opens up; hit it from the side or parry its slam | patrols, guards doors |
| **Gullrake** | swarm flyer | Neutral | flocks of 5–7 weak divers that peel off one at a time | drop-in, swarm-out from cliff nests |
| **Tidepot** | mimic | Water | a barnacled urn in branches and nooks; unfolds, sprays a water jet line | unfold |
| **Reedlash** | ranged plant | Water | rooted reed clump in the marsh that lashes in a cone and throws thorns; can't move, so you go round | burrow (sprouts from the reeds) |

### Region 2: a swamp (Dark, Venom), the next dungeon in the backlog
Sketch only; it's designed in full with the dungeon. Returning: **Mirebulb** and **Hexlantern**,
mostly as Venom.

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

Later regions (volcanic, frozen, crypt, ruins, sky, GDD 14) follow the same template, each with its
own commander and its own spin on emergence (lava breaks the crust, ice shatters, the dead rise).

## G. Encounters: putting it together
Fights are authored as **encounter recipes** (data, not code): a list of kinds with roles, a spawn
style, optional commander and forced affinity, and a budget. Starting values: Normal ≈ 8 points,
Hard ≈ 11 (swarm 0.5, skirmisher 1, ranged or caster 1.5, brute or support 2, commander 3, Elite ×3).

| Recipe | Example (region 1) | Where |
|---|---|---|
| **Warband** | Warcaller + 2 Gristlehops + Rustcarapace + Stormwing | field pack near the gate, Ambush C |
| **Burrow ambush** | 3 Siltmaws, then a Gristlehop drop-in | field event on the track, Spire corridor |
| **Swarm** | Gullrake flock + Hexlantern | the chasm bridge |
| **Kill zone** | 2 Reedlash + Mirebulb in the marsh, mire around them | marsh crossing |
| **Treasure trap** | Tidepot among real urns + a Siltmaw | dead-end branch |
| **Colour pack** | a whole pack in one affinity (all Ember) | random field event |

Every region keeps a mix so no two fights in a row ask the same question.

## Build order
Each step is sized to one session and ends with the `verify-and-ship` skill. Steps continue the
phase 1 numbering.

| Step | What | Why here | Skills |
|---|---|---|---|
| **27** ✔ | **Status and field foundation** (A), built ([above](#built-step-27)): stat debuffs, stacks, enemy buffs, resistance cuts duration, HUD icons, `FieldEffect`, the telegraph budget, Purge disk | Everything else applies statuses or places fields | enemy-kind (for the budget), sfx (status sounds) |
| **28** | **Elemental affinities** (B) on the five existing kinds: roll, data, tint and rim, particles, flaming weapons and claws, nameplates, rewards, resistance-leaning drops | Fast, visible payoff: the cast feels bigger at once, using only step 27 | enemy-kind, creature-animation (weapon trails), sfx |
| **29** | **The commander** (C): Warcaller model, moves, banner and sigils, orders, squad logic, Broken state; one warband in the field and one in the Spire | The biggest change to how fights feel; needs fields and statuses | creature-model, creature-animation, enemy-kind, sfx |
| **30** | **Emergence** (D): `SpawnStyle` (burrow, rise, hatch, unfold, swarm-out), trip-zone marker, burrow ambush field event, mid-fight reinforcements, the Warcaller's horn | New enemies in step 32 depend on it; the commander's horn uses it | enemy-kind, field-area, dungeon |
| **31** | **Attack-pattern pass** (E) on the existing five: strings, one new move each, pack combos | Makes the existing cast interesting before adding more; the new kinds are built to the same standard | enemy-kind, creature-animation |
| **32** | **Siltmaw** and **Reedlash** (burrow and rooted plant) | Show off emergence | creature-model, enemy-kind |
| **33** | **Brinecrab Sentinel** and **Gullrake** (guard brute and swarm) | Fill the brute and swarm roles; swarms stress performance, so check the frame rate | creature-model, enemy-kind |
| **34** | **Tidepot** (mimic) | Small; rewards attention in secrets and branches | creature-model, enemy-kind, dungeon |
| **35** | **Encounter recipes** (G) and a rebalance of Saltmere and the Spire with the full 11-kind cast; bot route and smoke run updated | Turns the parts into fights; ends region 1 | field-area, dungeon, verify-and-ship |
| **36+** | **Region 2**: swamp field area, swamp dungeon (spore traps, toxic pools, roots), its 9 new kinds and commander, mini-boss and boss | Uses every Phase 2 system; one kind or system per session | all |

**Why this order:** foundations first (27), then the cheapest big win (28), then the feature that
most changes play (29), then the systems the new kinds need (30–31), then the new kinds, then tune
it all as real encounters (35) before starting a new region with the same tools.

## Open questions
1. **Frost colour:** ice-white with a cyan rim (proposed above), or change the Rare rank's tint so
   Frost can be blue? The current rule keeps blue for friendly and safe.
2. **Fourth affinity:** Storm (Thunder, Shock) is proposed; Shade (Dark, Weaken and gloom) could be
   a fifth later, or replace Storm.
3. **Commander frequency:** one warband per field and one or two per dungeon on Normal, or rarer?
4. **Affinity rates:** 8% on Normal feels right for "now and then"; higher if you'd like colour
   variants to be common.
5. **Names:** every name here is a working title.
