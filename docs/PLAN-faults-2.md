# Faults, part 2: chips past Gamma, more Wardens, the weekly Fault (built, steps 425-447)

What the [top-tier patch notes](../PATCH-NOTES-top-tier.md) listed as "still to come". It builds on [GDD 11](gdd/11-endgame.md)
(owner's picks: chip empowerment, a Warden pool, the weekly seeded run first) and on step 407's measured ceiling of about tier 10.
**The owner took every default in section 5** (23 Dec 2026), so "proposed" reads as decided. Numbers are worked out from `Tuning`, not played.

## 1. Where it stands

| Piece | In the code today |
|---|---|
| Chips | stop at Gamma: `ChipDef.make` clamps the grade to 0-2, every value table has three entries, Nightmare drops only Gamma |
| Chip upgrades | the Shardkeeper turns 3 copies into the next grade: 500 shards, then 3,000 |
| Wardens | always the Spire Leviathan, in a hall of its own size, with one of two twists |
| Fault seed | `FaultMap.make` draws rooms, fights, look and twist from one seed |
| Fault records | your best tier and time; the camp plaque shows the Spire only |

**Catches found while planning**
1. **A boss's death pays story rewards.** `TestArena`'s kill code gives the Solarch's Sun seal and Sunlens, the Matriarch's first-clear loot and
   so on, and the seal asks for the current region, which a Fault doesn't have. A Warden must not run that part.
2. **Boss health is far apart.** Nonstop seconds to kill for a strong Nightmare build (`power_table.gd`): Leviathan 46, Matriarch 54,
   Specimen Zero 58, Solarch 104, Astrarch 119. The Warden takes about 83 s of a measured Fault, so an unscaled Royal
   would add 100 to 130 s: 1 to 1.5 tiers lost to the draw.
3. **The same seed is not yet the same Fault.** The room bag is drawn from the dungeons *you* have cleared, and each room rolls its Elites
   and its spawn points from one random stream, so where you stand can change which Elites come.
4. **Several trigger chips are already at 100% at Gamma** (Rend, Mark, Crush, Bloodrush, the crit chips), so a fourth grade can't just raise the chance.

## 2. Chips past Gamma

**Two layers, one track.** A Delta chip is the entry ticket; its levels are the long chase.

**Delta** (proposed): the Shardkeeper turns **3 Gamma copies and 9,000 shards** into one, once Faults are open. It never drops, so Gamma drops keep their use.

| Chip | Gamma | Delta | Delta +5 |
|---|---|---|---|
| Power | 12% | 16% | 20% |
| Ward, Focus | 16% | 21% | 26% |
| Haste (all chips together stay capped at 20%) | 6% | 8% | 10% |
| Keen | 10% | 13% | 16% |
| Leech | 4% | 5% | 6% |
| Element | 10% | 14% | 17.5% |
| Resist | 200 | 260 | 325 |
| Glass Power / Focus / Haste / Keen | 24 / 30 / 12 / 20% | 32 / 40 / 16 / 26% | 40 / 50 / 20 / 32% (the damage you take rises with it) |
| Trigger, chance under 100% | | next step of its row (Brace 25% to 30%) | +5% of that a level |
| Trigger, chance at 100% (and Static) | | its status or buff lasts 25% longer | 50% longer |

**Empowerment** (GDD 11, proposed numbers): each Fault closed inside the clock pays **one attempt** that remembers its tier. Spend it at the
Shardkeeper on any Delta chip, levels +1 to +5, each worth 5% of the chip's Delta value.
- **Chance:** 80% when the Fault's tier is at least twice the level you want, 20% less for each tier short. A tier 8 attempt: +1 to +4 at 80%, +5 at 40%.
- **A failure costs only the attempt.** The chip never drops a level or breaks: the Blightwell is the gamble, this is the steady road.
- **Length:** about 7 to 8 tier 8 attempts for one chip, 9 to 13 chips in a full kit, so roughly 70 to 100 timed Faults (13 to 18 hours).
- **Power:** worked out by hand, Delta everywhere is worth roughly half a tier and +5 everywhere about as much again. Measured in step 436: 0.5 and 1.1 tiers.
- **Why it fits:** chips can still be swapped on an ascended piece, so this is the one thing left to raise on a finished weapon.
- **Copies:** a levelled chip is its own stack (as a grafted one is) and keeps its graft. It can be pulled out and moved freely, and a shatter returns it.

## 3. More Fault Wardens

| Boss | Carries its own arena? | Size (Leviathan's 30 x 30 m) | Verdict |
|---|---|---|---|
| **Astrarch** | yes, it makes its own star nodes | 45 x 40 | in, first |
| **Specimen Zero** | yes, it builds channels, rails and prisms | 35 x 30 | in; its two Elite shields are left out (they stop the clock's fight) |
| **Gloam Matriarch** | partly: the flooded mere is built by the Hollow | 35 x 35 | in, once the mere is a shared builder; already takes both twists |
| **Solarch** | no: mirrors, pillars and shade come from the Dawn Sanctum | sun-court | in, last: the court must be lifted out first |
| Lunarch | no: five isles over a drop, fading bridges | | later: a fall would fight the Fault's own fall rule |
| Zenith Sovereign | no: the whole Orrery | | out: three times Zero's health, and it is the story's end |

- **Which one you meet** (proposed): drawn from the seed, only among bosses you have beaten, never the same twice running outside the weekly.
  The run panel names it from the first room, so you can plan.
- **Fair health:** a `FaultWardens` row gives each a health share so that it takes as long as the Leviathan: measured in step 426: x0.88 Zero, x0.28 Astrarch; in step 432: x0.78 Matriarch,
  x0.33 Solarch; in step 452 the four Knellborn, x0.26-0.29. Gauges and parts are shares of health, so they follow.
- **Twists:** *Roused* (starts in phase 2) works for all. *Borrowed fury* means the last phase's hazard early; each boss needs its own, or it only gets Roused at first.
- **Pay:** its own Blightseeds, unique relics and core. No seal, story flag, first-clear bonus or dungeon record. This makes Faults a source of 7 of the
  8 weapon and armor seeds; today they give only Shot and Pierce.
- **Hall:** `FaultMap.HALL` and `HALL_DOOR` become a size per Warden; the map has 23 columns, so nine wide fits.

## 4. The weekly Fault

- **One Fault a week, the same for everyone:** the seed is the week's number, turning over Monday 00:00 UTC. Rooms come from all five dungeons whatever you have
  cleared. The Warden can be any in the pool.
- **You pick the tier**, up to your key, and may try as often as you like. A better tier beats a better time. The key climbs as in any Fault.
- **Same fights:** waves, Elites, affinities and traits get their own random stream, apart from spawn points. Exactly the same at the same tier; a higher tier turns more of the same enemies into Rares and Elites. Enemy moves stay live.
- **Reward** (proposed): the first timed close each week pays **3 chip attempts at that tier, on top of the usual one, and one Blightseed of your choice** (not a Prism). Nothing is only
  available there, and a missed week costs nothing else.
- **Run code:** a short line to share, for example `SF1-2026W52-T8-0912-PYR-LONG-PM`: rules version, week, tier, time, form, weapon family, two check letters. The
  Fault page copies it to the clipboard. The check letters catch typos, not cheats: there is no server.
- **Hall of Records** (proposed: small): the camp plaque gains this week's best, your best Fault and your deepest Lantern Deep run; a page lists your last ten weeks.
- **Fairness limits:** enemies follow your level, so the code carries it if you are under 99; a change to rooms or Wardens raises the rules version, and codes compare only
  within one version.

## 5. Decisions (the owner took every default, 23 Dec 2026)

| | Question | Decided |
|---|---|---|
| **E1** | How do you get a Delta chip? | Upgrade only: 3 Gamma + 9,000 shards. The other way is a rare drop from tier 6 |
| **E2** | Can an empowerment fail? | Yes, and only the attempt is lost. The other way: it always works but costs several attempts |
| **E3** | How high do chips go? | +5. An endless climb would lift the ten-tier ceiling with it |
| **E4** | Which Wardens? | Astrarch, Specimen Zero, Matriarch, Solarch. Lunarch later, Sovereign never |
| **E5** | Do you know the Warden in advance? | Yes, named on the panel from the first room |
| **E6** | What does the weekly pay? | 3 chip attempts and a Blightseed of your choice, once a week, nothing exclusive |
| **E7** | How big is the Hall of Records? | A plaque and a page now; a real hall with trophies is its own plan |

## 6. Build rows (one step each; claim the next free step number)

| Row | What | Main files | Skill | Check |
|---|---|---|---|---|
| C1 ✅ 425 | Kill rewards split: what a Warden pays apart from what the story pays (catch 1). No change in play | `test_arena.gd` | `dungeon` | unit, `fault_check`, the runs `scope.py` names |
| C2 ✅ 426 | Warden pool: `FaultWardens` table, hall size per Warden, the draw, panel name, health shares; **Astrarch** and **Specimen Zero** | new `fault_wardens.gd`, `fault_map.gd`, `fault_dungeon.gd` | `dungeon` | unit, `fault_check` once per Warden, one render each |
| C3 ✅ 432 | **Matriarch** and **Solarch**: the mere and the sun-court become shared builders | `blightroot_hollow.gd`, `dawn_sanctum.gd` | `dungeon` | as C2, plus `--region gloamfen` and `skyreach --at sun` |
| C4 ✅ 433 | Delta chips: a fourth grade in every table, the upgrade, old saves, chip help, Compendium | `chip_def.gd`, `tuning.gd`, `shardkeeper.gd`, `chip_triggers.gd` | `item-economy` | unit |
| C5 ✅ 436 | Empowerment: attempts from Faults, levels, the Shardkeeper page; then measure the ceiling again with every Warden | `fault_run.gd`, `chip_def.gd`, `game_menus.gd`, `fault_ceiling.py` | `item-economy`, `balance-pass` | unit, `fault_ceiling.py` |
| C6 ✅ 439 | The weekly: week seed, all five dungeons, split random stream, the page, its reward | `fault_map.gd`, `ambush_room.gd`, `game_menus.gd` | `ui-feature` | unit (same seed, same fights from two different players), `fault_check` |
| C7 ✅ 447 | Run code, records, plaque, page | new `fault_code.gd`, `records.gd`, `frontier_camp.gd` | `ui-feature`, `menu-fit` | unit, one render |
| C8 ✅ 447 | Docs and patch notes | docs | `docs-sync` | none |

- **Order:** C1 and C2 first: every Fault since step 401 has ended with the same boss, so this is what a player notices most. C4 and C5 can run
  beside C3. C6 comes after C3, so the first week already has the full pool. C7 needs C6.
- **Saves:** a chip gains `level` (default 0), progress gains `chip_attempts` (tier to count) and `fault_weeks`; all read with defaults. An unknown grade loads as Gamma.
- **Risks:** C1 and C3 touch four story bosses, so their own dungeons are replayed. A Warden's phase hold (`RoyalPressure`) sets a shortest fight whatever your damage;
  it did (about 18 s for the Astrarch), so Faults ask for one move a phase (step 426).

## 7. Left out
- Rooms from the Moonwell Sanctum and the Orrery Citadel, keys from the Deep, online boards, replaying a friend's code, prismatic forms, camp trophies.
- A gentler ladder: the owner keeps ten tiers for now (22 Dec 2026).
