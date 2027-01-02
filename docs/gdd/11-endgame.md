# 11 · Endgame systems (built; what is not is under "Not built")

> **Plan:** [PLAN-top-tier.md](../PLAN-top-tier.md) (owner's decisions, 22 Dec 2026). Full corruption (steps 405-406), Aetherforged (step 410), Pure-cut (step 418) and their look (step 419) are built.
>
> **For players** (step 531): the Compendium's Endgame section (`CompendiumEndgame`, GDD 16). A new activity, layer or material needs a row there.

## Corruption (the gamble)
**Built, steps 405-406** (`Ascension`, `Implicits`, `Tuning.ASCEND_*` / `IMPLICITS`; pages `GameMenus._well_root`, `_ascend_*`, `_seed_page`).
At the camp's **Blightwell**, a **Blightseed** (soured aether, see below) corrupts one unequipped weapon or armor piece, Epic or better. Each try costs one seed:

| Outcome | Chance | Prime +10 | Result |
|---|---|---|---|
| **Ascend** | 20% | 20% | An **implicit** (table below) and a name. **Ends it** |
| **Reforge** | 25% | 25% | All bonus affixes rerolled |
| **Twist** | 25% | 25% | One affix x1.3 (its top roll at most), another x0.7 |
| **Nothing** | 20% | 25% | Only the seed is spent |
| **Shatter** | 10% | 5% | The item is **destroyed**. **Ends it** |

- Only Ascend and Shatter end it, so a piece ascends in the end 67% of the time (Prime +10: 80%), for 3.3 (4) seeds on average.
- A **shatter** gives back every chip, plus the Prime Hearts, the Faultglass and a quarter of the Weapon Parts spent on it, the same as dismantling it; not the gold.
- An **ascended** piece is closed to the Forge and to early corruption (`Ascension.CLOSED`). Its chips and Prime choices stay free.
- Early corruption (`warped`) never blocks this one. **Relics are never corrupted.** The roll is saved at once.

**Implicits.** A **Mythic** drop also carries one (not a Prime one) at half strength, its **unique** (GDD 07); ascending adds a different one.

| Epithet | On | Rule |
|---|---|---|
| the Stormcaller | weapon | every 5th hit arcs to 2 more enemies for 60% |
| the Bloodletter | weapon | crits Bleed; your Bleed deals +30% |
| the Unbroken | weapon | hit below 35% HP: 35% chance of a ward worth 12% of your HP |
| the Quaking | weapon | finishers: a shockwave for 50%, 50% chance to Numb |
| the Hungering | weapon | kills heal 3% |
| the Swift | weapon | finishers Hasten you for 3 s |
| the Echoing | weapon | crits strike again for 35% |
| the Piercing | weapon | +15% damage to Exposed enemies |
| the Searing | weapon | hits Burn 10%; finishers set off the Burn left |
| the Unmoved | armor | guard takes 20% more off a blow |
| the Thorned | armor | attackers take back 25% |
| the Wakeful | armor | a parry gives 5% MP |
| the Sheltered | armor | a disk wards you for 10% of your HP |
| the Overfull | Prime +10 | one chip slot past the limit |
| the Awakened | Prime +10 | "every 4th attack" Prime effects fire every 3rd |

### Blightseeds: where they come from
Blightseeds are **not guaranteed drops**. They only come from **high-level bosses on Hard or harder**:

| Condition | Seed drop chance per boss kill |
|---|---|
| Normal, or boss level < 50 | 0% (never drops) |
| Hard, boss level ≥ 50 | 6% |
| Very Hard, Nightmare | 10% |
| Overload N | 10% + 0.25% × N (cap 25%) |

- Seeds are **typed**, and you need the matching seed to corrupt an item: **Slash, Pierce, Blunt, Crush, Shot, Blast, Force** (weapons; **Cast** too once Ashveil opens, from the Gloam Matriarch and the Solarch) and **Armor**. The **Prism** (the Relic seed before step 405, same save id) fits any weapon or armor.
- **Each boss has its own seed pool** of 2–3 types, so hunting a specific seed means farming the right boss (a Fault Warden drops its own). Spire Leviathan Shot, Pierce · Gloam Matriarch Slash, Crush · Specimen Zero Shot, Blunt · Solarch Slash, Force · Lunarch Pierce, Blast, Armor · Astrarch Blunt, Crush, Armor · Zenith Sovereign Force, Blast, Prism (`BlightSeeds.POOLS`).
- There is **no bad-luck protection** on seeds. They are meant to be a chase. The Blightwell trades **3 seeds for 1 of your choice** (never a Prism).
- In co-op, each player rolls for seeds separately.

### Mythic names (earned through Ascension)
Weapons use their plain family name ("Honed Axe Gamma") until they **ascend through corruption**. At that point the weapon is renamed with its family's mythic name and an **epithet** taken from the implicit it rolled:

| Family | Mythic name | Example after ascending |
|---|---|---|
| Longblade | **Oathblade** | Oathblade Gamma, *the Stormcaller* |
| Twinblades | **Sister Fangs** | Sister Fangs Delta, *the Bloodletter* |
| Greatblade | **Mountainsplitter** | Mountainsplitter Zeta, *the Unbroken* |
| Double-Head Axe | **Twinmaw Cleaver** | Twinmaw Cleaver Epsilon, *the Quaking* |
| Honed Axe | **Bloodmoon Edge** | Bloodmoon Edge Omega, *the Hungering* |
| Thin Axe | **Reedreaper** | Reedreaper Delta, *the Swift* |
| Handcannon | **Thunderfist** | Thunderfist Gamma, *the Echoing* |
| Rifle | **Farsight** | Farsight Zeta, *the Piercing* |
| Scattergun | **Hailstorm** | Hailstorm Epsilon, *the Searing* |
| Spear | **Heavenpin** | Heavenpin Delta, *the Stormcaller* |
| Rapier | **Whisperthorn** | Whisperthorn Zeta, *the Bloodletter* |
| Lance | **Sunderlance** | Sunderlance Omega, *the Unbroken* |
| Warhammer | **Worldanvil** | Worldanvil Epsilon, *the Quaking* |
| Mace | **Penitent Star** | Penitent Star Gamma, *the Echoing* |
| Flail | **Comet Chain** | Comet Chain Delta, *the Swift* |
| Launcher | **Dawnbreaker** | Dawnbreaker Zeta, *the Searing* |
| Lobber | **Hailmother** | Hailmother Epsilon, *the Quaking* |
| Burner | **Pyre Breath** | Pyre Breath Delta, *the Searing* |
| Gauntlets | **Titangrip** | Titangrip Omega, *the Unbroken* |
| Talons | **Nightrake** | Nightrake Gamma, *the Hungering* |
| Breakers | **Mountainfist** | Mountainfist Zeta, *the Quaking* |
| Staff | **Hollow Moon** | Hollow Moon Beta, *the Stormcaller* |
| Wand | **Wandering Star** | Wandering Star Gamma, *the Hungering* |

- The epithet comes from the implicit (chain lightning → *the Stormcaller*, life steal → *the Hungering*, and so on).
- A Prime weapon keeps its Prime status: "Prime Oathblade Omega +10, *the Stormcaller*".
- Ascended weapons get cracked-crystal veins in their power's colour, never red (step 419, `ModelLibrary.VEIN_COLORS`; art README §7).
- Armor that ascends gains an epithet but keeps its base name. List rows show the short form ("Oathblade Gamma +10, the Stormcaller"); the card has the full name.

**The weekly Fault** (step 439, `FaultWeekly`): one a week, Monday 00:00 UTC, drawn from the week's number and every dungeon, cleared or not. Its fights come from
`AmbushRoom.fight_seed`, so two players at one tier meet the same enemies, Elites, affinities and traits; spawn points and enemy moves stay live. You pick the tier, up to
your key, as often as you like. The first timed close pays 3 chip attempts on top of the usual one and a Blightseed of your choice (`seed_picks`, taken at the Blightwell).
`fault_weeks` keeps the best of the last ten weeks. Raise `FaultWeekly.RULES` when a change to rooms, waves or Wardens would alter a week.

**Run codes and records** (step 447, `FaultCode`): each week's best has a line to share, `SF1-2026W52-T8-0912-PYR-LONG-L87-MK`: rules version, week, tier, time, form,
weapon family, level (only under 99) and two check characters, which catch any one wrong or swapped character but not cheats (there is no server). The Records page (Fault gate, or the camp's
plaque) lists the last ten weeks, best Fault, deepest lampstead and dungeon ranks; Compare a code reads a friend's from the clipboard. Codes compare only within one rules version,
which each record keeps. Plan: [PLAN-faults-2.md](../PLAN-faults-2.md), all built.

## Aether Faults: the ranked ladder (design, step 207; built, steps 401-452)
The owner's picks from the step 207 brainstorm (a timed, endlessly scaling run with a leaderboard,
in the spirit of a well-known ARPG's ranked rifts; only the general mechanic carries over).

**Built (step 401): one timed run.** The Fault gate stands on the camp's north terrace (step 417) and opens with
Overload (the Zenith Sovereign on Nightmare).
- **The key** is one number, the highest tier you may open (`PlayerProgress.fault_key`, tier 1 to start). It is never
  spent: you may open any tier up to it, and leaving, quitting or being late costs only the run. An Overload N clear
  raises it to N if that is higher; a Distorted clear on Nightmare to a third of its distortion value.
- **The run**: six rooms and the Warden's hall, a clock of 12 minutes (11 before step 570's extra enemy) that starts at the first steps. Each room comes from
  one dungeon you have cleared (the Spire, the Hollow, the Crucible, the Dawn and Starfall Sanctums): its fights, its
  affinities, two of its hazards by the side walls and one in the passage before it. The whole place wears one of those
  dungeons' stone.
- **The meter**: a sixth per room, plus 2% per Elite and 4% per Super Elite, at most 6% a room; a very Elite-heavy run may
  skip the last room. Full, it opens the Warden's gate and the rooms left over sleep.
- **The Warden** is a boss you have beaten (see Wardens) with one twist (Roused boss or Borrowed fury).
- **A fall** costs 15 seconds, then 30, 45 and so on, no shards, and puts you back in the last room you cleared.
- **The result**: any time left is 1 tier, 20% left 2, 40% left 3, with a chest's worth of loot per tier. Past the clock
  the run and the Warden still pay, and the key stays. Your best tier and its best time are kept.
- **In code** (`scripts/fault/`): `FaultRun` (the rules, no nodes), `FaultMap` (the layout and every roll from one seed, so a
  weekly seed needs nothing new), `FaultRooms` (what each dungeon lends: a new dungeon joins with one row),
  `FaultDungeon` (a `DungeonBase` on Nightmare with the tier as its Overload level), `FaultGate`;
  `TestArena.enter_fault`, `GameMenus._fault_page`, `Tuning.FAULT_*`. Checks: `tests/unit/test_step401.gd`,
  `tools/fault_check.gd`; view: `screenshot_fault`.
- **Not built:** online boards, Prismatic forms, the Moonwell Sanctum's and the Orrery
  Citadel's rooms, co-op runs. Step 407 measured how high builds get on these numbers
  (GDD 09); whether 12 minutes, six rooms and the fall costs feel right is for a playtest.

**Wardens** (steps 425-426 and 432, `FaultWardens`): the Spire Leviathan, Gloam Matriarch, Specimen Zero, Solarch and Astrarch, each in a hall of its own size. The seed
draws one among the dungeons you have cleared, never the last one again; the panel names it from the start. Each brings its own core, unique relics
and Blightseeds, never a seal, a story flag or a first-clear bonus (`TestArena._pay_warden`). Against the clock, Zero comes without its elite gates
and a Royal's phases need one move instead of two (`Tuning.FAULT_HOLD_MOVES`). HP shares (Matriarch 0.78, Zero 0.88, Solarch 0.33, Astrarch 0.28 of
their own) make the fights about equally long: measured medians 56-78 s (`fault_ceiling.py set=wardens`). Every one can start in phase 2; the Leviathan and the
Matriarch also have the borrowed fury.
**The four Knellborn** (step 452) join once you have beaten them on their own floors (`FaultWardens.felled`), in 30 m halls, with both twists and Bell Shards as their core (a second for a
cracked bell). HP shares: Tolmarrow 0.26, Bellwether 0.27, Klaxon 0.28, Vesper 0.29; measured 58-68 s beside the Leviathan's 61-72 s. The weekly Fault may draw any of them for everyone, with all three
siblings' voices; one you haven't beaten on its floor pays its loot but doesn't count as beaten. The weekly's rules went to version 2, so older codes and bests aren't compared. The sun-court is `SunCourt`, the mere `BlightrootHollow.build_mere`, the star floor `StarMap`.

**Where it sits** (owner: "Fault is the one ladder" + "the Deep is ranked too"):
- **Aether Faults** are the fast, competitive endless: the main ranked ladder.
- **The Lantern Deep** (GDD 20) is the slow, exploratory endless: past the Drowned Gate, its
  best depth is ranked too (a second board).
- **Overload N** stays as "farm a dungeon you like at difficulty N"; it is not ranked.
- Overload dungeons, Distorted runs and Deep colossus caves (step 474, on Nightmare) all drop **Fault Keys**, so every
  endgame activity feeds the ladder instead of competing with it.

**A run** (owner: timer + room meter):
- A Fault Key opens a Fault at its **tier N**. Tier N uses the Overload table (GDD 10: HP ×1.18^N,
  damage ×1.10^N and the rest), so one number means one difficulty everywhere.
- The Fault is stitched from `TileLayout` rooms of dungeons you have cleared (Spire, Blightroot
  Hollow, later ones), each bringing its own hazards; generated like the Deep's segments. A **fixed room
  budget per tier** keeps the amount of fighting the same, so layout luck matters little.
- **The meter fills per ambush room cleared** (doors slam, waves, `Encounter`), plus a bonus for Elites
  and Super Elites. Not per kill: no "pull everything and run" meta.
- At 100% the **Fault Warden** appears: a boss from the pool (Spire Leviathan, the Matriarch, later
  bosses) with one Distortion boss twist (GDD 22). It keeps every GDD 18 rule (tells, openings,
  break gauge, part, phases).
- **Timer** about 10–12 min (`Tuning`). Each death costs more time than the last (no other death limit).
- Beat the clock and the key goes up **1 to 3 tiers** by time left; fail and the run still pays, and the key
  keeps its tier.

**Leaderboard** (owner: the weekly seeded run first):
- A **weekly seeded Fault**: the same layout, rooms, Warden and twist for everyone that week. That is
  the fair, comparable run; players share a run code (seed, tier, time, a build summary).
- Local records for your own best tier and time (Faults and Deep depth), shown on a holo
  **Hall of Records** in the Frontier Camp.
- Not chosen for now (open for later): boards per weapon family or form, full build snapshots,
  online (Steam) boards.

**Chase layers** (owner's picks; on top of Mythic, Prime and Ascended):
- **Aetherforged** (built, step 410; gold wash and gleam, step 419): a Fault of tier 6+ closed inside the clock pays one
  **Faultglass**. At the Forge, 5 of them Aetherforge a Mythic, worn or bagged: +25% to its own ATK or armor stats, never its
  affixes or chips. Certain, once per piece, closed after an ascend; a shatter gives the glass back (`Aetherforge`).
- **Themed Fault cache** (step 410): every 10th of those timed Faults (`PlayerProgress.fault_timed`) also pays a cache. Open it
  at the Forge and pick a theme, as for goal chests: one Mythic with a perk and a unique, **always Omega**
  (`BuildTargets.open_cache`, `Tuning.FAULT_CACHE_*`).
- **Pure-cut** (built, step 418): the first Fault of tier 9+ (was 70; step 407) closed inside the clock pays a **Pure Cut**
  for certain (`PlayerProgress.fault_pure`), later ones 5% of the time. At the Forge it sets a Mythic's stat roll and affixes
  to the top of their range, once; rerolls and reforges then keep every affix at its top, and it never twists. A shatter does
  not give the Pure Cut back (`PureCut`).
- The dream item stacks every layer, each from a different activity:
  "Pure-cut Prime Oathblade Omega +10, *the Stormcaller*" (boss drop → Fault tier → Forge → Blightseed).
- **Chip empowerment** (built, step 436, GDD 06): each timed Fault clear gives one attempt to raise a Delta chip's level; the
  chance falls as the chip's level passes the tier cleared. A reason to push when loot is dry. Relics
  stay untiered (step 153).
- **Prismatic forms**: evolving after a high-tier clear has a small chance of a rare alternate-colour
  form. Cosmetic only, no power.
- **Camp trophies**: boss trophies, tier banners and the Hall of Records grow in the camp.

**Not chosen (for now):** Attunement points past the level cap and seasons. Without some player
scaling past gear, the ×1.18^N curve gives a hard ceiling: **about tier 10** for a finished build, measured in step 407 (about one more with every chip at Delta +5, step 436)
([GDD 09](09-world-dungeons.md) "The Aether Fault ceiling"); the guess was 40.

**Rules:** stats stay % shares (GDD 22), no set multipliers; Mythic uniques change how a weapon plays
(`BuildEvents` rules), not raw damage; hazards keep their warnings at every tier (GDD 14).

**Open questions** (defaults in brackets): what raises the key besides a Fault [the first playable's rule above, balance
pass]; the Warden pool per week [one boss, rotating];
co-op runs [their own records, never on the solo board].

## Other endgame loops
- **The Long Wager** ([GDD 23](23-long-wager.md), first playable, with its rewards): endless arena waves for an all-or-nothing pot of marks, one growing piece of gear and a relic. Standalone, not part of the Faults ladder.
- **Overload pushing** (built, step 400, GDD 10): your highest Overload clear per dungeon (unranked; the ranked ladder is the Aether Faults above).
- **Super Elite hunting**: the bestiary counts Super Elite kills per kind (built, step 457; GDD 16). It pays lore only, no rewards (owner's choice).
- **Rare evolutions**: Mythic-stage forms need Overload clears, corrupted relics or Super Elite feats.
- **Second relic slot**: universal, opens after the first Leviathan clear (step 153, GDD 06 Relics; no quest chain). Early corruption (reroll or twist, never destroys) is built (step 169; at the Blightwell since step 398, GDD 06); full corruption (above) is built (steps 405-406).
- **Delta-grade chips**: built in step 433 (GDD 06).
