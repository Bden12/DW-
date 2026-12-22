# 11 · Endgame systems (designed now, built after the slice)

## Corruption (the gamble)
At the camp's **Blightwell**, a **Blightseed** (soured aether, see below) can be used on one weapon, armor core or relic. **Corruption is irreversible.** The result is rolled:

| Outcome | Chance | Result |
|---|---|---|
| **Ascend** | 20% | Adds a **corrupted implicit**, a powerful effect unique to corruption (e.g. "Attacks chain lightning to 2 enemies", "+1 chip slot beyond the cap"). **A weapon that ascends earns its mythic name** (below) |
| **Reforge** | 25% | All bonus affixes re-rolled |
| **Twist** | 25% | One affix upgraded, one downgraded |
| **Unchanged** | 20% | Locked as corrupted, no effect |
| **Shatter** | 10% | The item is **destroyed**. You get back 1 boss material |

- A corrupted item can't be corrupted again, upgraded further at the Forge, or salvaged for full value.
- **Prime weapons at +10** can be corrupted for a special pool of implicits (lower Shatter, 5%).

### Blightseeds: where they come from
Blightseeds are **not guaranteed drops**. They only come from **high-level bosses on Hard or harder**:

| Condition | Seed drop chance per boss kill |
|---|---|
| Normal, or boss level < 50 | 0% (never drops) |
| Hard, boss level ≥ 50 | 6% |
| Very Hard, Nightmare | 10% |
| Overload N | 10% + 0.25% × N (cap 25%) |

- Seeds are **typed**, and you need the matching seed to corrupt an item: **Slash, Pierce, Blunt, Crush, Shot, Blast, Force** (weapons), **Armor**, and **Relic**.
- **Each boss has its own seed pool** of 2–3 types, so hunting a specific seed means farming the right boss. Example: the Spire Leviathan drops Shot or Pierce seeds; an ash-fields boss drops Blunt or Crush seeds.
- There is **no bad-luck protection** on seeds. They are meant to be a chase.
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

- The epithet comes from the implicit (chain lightning → *the Stormcaller*, life steal → *the Hungering*, and so on).
- A Prime weapon keeps its Prime status: "Prime Oathblade Omega +10, *the Stormcaller*".
- Ascended weapons get a visual change: cracked-crystal veins and a glow in their element's color.
- Armor and relics that ascend gain an epithet but keep their base name.

## Aether Faults: the ranked ladder (design, step 207; not built)
The owner's picks from the step 207 brainstorm (a timed, endlessly scaling run with a leaderboard,
in the spirit of a well-known ARPG's ranked rifts; only the general mechanic carries over).

**Where it sits** (owner: "Fault is the one ladder" + "the Deep is ranked too"):
- **Aether Faults** are the fast, competitive endless: the main ranked ladder.
- **The Lantern Deep** (GDD 20) is the slow, exploratory endless: past the Drowned Gate, its
  best depth is ranked too (a second board).
- **Overload N** stays as "farm a dungeon you like at difficulty N"; it is not ranked.
- Overload dungeons, Distorted runs and Deep colossus nodes all drop **Fault Keys**, so every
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
- **Aetherforged**: a Mythic that drops from Fault tier 25+ can be Aetherforged (+25% to its stats,
  a distinct glow). **Pure-cut**: every roll at its top; the first Pure-cut is guaranteed at tier 70, rare
  after that. The dream item stacks every layer, each from a different activity:
  "Pure-cut Prime Oathblade Omega +10, *the Stormcaller*" (boss drop → Fault tier → Forge → Blightseed).
- **Chip empowerment**: each timed Fault clear gives one attempt to raise a Delta chip's level; the
  chance falls as the chip's level passes the tier cleared. A reason to push when loot is dry. Relics
  stay untiered (step 153).
- **Prismatic forms**: evolving after a high-tier clear has a small chance of a rare alternate-colour
  form. Cosmetic only, no power.
- **Camp trophies**: boss trophies, tier banners and the Hall of Records grow in the camp.

**Not chosen (for now):** Attunement points past the level cap and seasons. Without some player
scaling past gear, the ×1.18^N curve gives a hard ceiling (about tier 40 at a guess); the balance pass that
builds Faults checks where it lands.

**Rules:** stats stay % shares (GDD 22), no set multipliers; Mythic uniques change how a weapon plays
(`BuildEvents` rules), not raw damage; hazards keep their warnings at every tier (GDD 14).

**Open questions** (defaults in brackets): the Fault Key drop rates [Tuning, balance pass]; the
first Fault tier [unlocked with Overload, after Very Hard]; the Warden pool per week [one boss, rotating];
co-op runs [their own records, never on the solo board].

## Other endgame loops
- **The Long Wager** ([GDD 23](23-long-wager.md), first playable): endless arena waves for an all-or-nothing pot. Standalone, not part of the Faults ladder.
- **Overload pushing** (built, step 400, GDD 10): your highest Overload clear per dungeon (unranked; the ranked ladder is the Aether Faults above).
- **Super Elite hunting**: a bestiary tracks Super Elite kills, with rewards per enemy type.
- **Rare evolutions**: Mythic-stage forms need Overload clears, corrupted relics or Super Elite feats.
- **Second relic slot**: universal, opens after the first Leviathan clear (step 153, GDD 06 Relics; no quest chain). Early corruption (reroll or twist, never destroys) is built (step 169; at the Blightwell since step 398, GDD 06); full corruption above stays endgame.
- **Delta-grade chips**: from the Shardkeeper with Very Hard materials.
