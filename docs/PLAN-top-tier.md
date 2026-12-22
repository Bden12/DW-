# Top-tier gear: full corruption, Aetherforged, Pure-cut (rows T1-T6, T8 and T9 done, steps 405-407 and 410)

The last layers of the gear chase from [GDD 11](gdd/11-endgame.md). **The owner took every default in section 2**
(22 Dec 2026), so "proposed" below reads as decided. T1-T6 and T9 are built and T8 is measured; T7 and T10-T12 are open. Numbers are worked out from
`Tuning`, not played.

## 1. Where it stood before step 405

**Built:** seven grades, five rarities, Prime +10, masterwork Mk 10, Forge reroll, the Blightwell's early corruption
(step 398), Overload (400), Faults (401), Blightseed drops (340).

**Missing:**
| Piece | State in the code |
|---|---|
| Full corruption (Ascend, Reforge, Twist, Shatter) | nothing; Blightseeds pile up in `Inventory.materials` with no use |
| Slash, Blunt, Crush and Armor seeds | **no source**: only the Leviathan (Shot, Pierce) and the Sovereign (Force, Blast, Relic) have a pool |
| Mythic names, epithets, implicits | names listed in GDD 11, no rules or numbers |
| Mythic's "+1 unique" affix (GDD 07) | not built: `AFFIX_COUNT` gives a Mythic 3 affixes, the same as a Legendary |
| Aetherforged, Pure-cut | nothing |

**What the numbers say about the paper design:**
1. **Corruption is a bad bet on a finished item.** 20% ascend; the other 80% lock or destroy it. Mk 10 on an Omega
   weapon costs about 1.36 million gold.
2. **The dream item can't drop.** Mythic + Omega + Prime on one drop is about 1 in 58,000 weapon drops at Overload 25
   (base weights; a boss's rolls are about 3x better), times 21 for a chosen family. A clear drops about 19 weapons (Hard median, GDD 07).
3. **Pure-cut at tier 70 is probably out of reach.** Enemy HP there is x108,000 and damage x790. GDD 11 guesses a full build's
   ceiling near tier 40 (x750 HP), and nobody has measured it. Tier 25 is x63 HP and x11 damage.
4. **The layers won't break the ladder.** +25% ATK is worth about 1.3 tiers, a perfect roll over an average Mythic one
   about 0.7. They are trophies more than power.

## 2. Decisions for the owner (recommended default first)

**D1. How does corruption end?**
| Option | Ascends in the end | Shatters in the end | Seeds used |
|---|---|---|---|
| **C (proposed): only Ascend or Shatter ends it.** Reforge, Twist and Unchanged leave the item open; each try costs a seed | 67% (Prime +10: 80%) | 33% (Prime +10: 20%) | 3.3 (Prime +10: 4) |
| B: Unchanged leaves it open, the rest lock | 25% | 12.5% | 1.25 |
| A: as in GDD 11, every result locks | 20% | 10% | 1 |

C moves the cost from ruined items to the seed hunt, and keeps a real risk on every try. Per-try odds stay GDD 11's
(Prime +10: Shatter 5%, the other 5% goes to Unchanged). Ascending still closes the item: no more Forge work, chips stay free to swap.

**D2. What does Shatter give back?** Proposed: every chip, plus the Spire Cores, family components, masterwork Sapstones and Faultglass (D3) spent on it. The item, the gold and the fodder are gone. GDD 11 gives one boss material.

**D3. Is Aetherforged rolled on a drop or applied to an item you own?** GDD 11 says both. Proposed: **applied**. A timed
Fault at the Aetherforge tier pays one **Faultglass**; the Forge spends 5 to Aetherforge any Mythic (+25% to its own ATK or armor stats, never affixes or chips). Certain, once per item. Layers rolled on one drop multiply the odds; applied layers add up.

**D4. Is Pure-cut applied too?** Proposed: yes. The first timed clear at the Pure-cut tier pays one **Pure Cut**, later ones 5% each. It sets a Mythic's stat roll and affixes to the top of their range. A Pure-cut stays pure: later rerolls and Reforges change *which* affix, always at top size.
**Tiers, set by step 407:** the ceiling is about tier 10 (GDD 09 "The Aether Fault ceiling"), so Aetherforged is **tier 6** (60%) and Pure-cut **tier 9** (90%). **The owner keeps the ladder as it is for now** (22 Dec 2026): 18% HP a tier, about ten tiers. If that changes later, both move with it.

**D5. Relic corruption.** Proposed: **cut**. Relics are owned by id, with no item to roll on, and some are goal rewards that must not shatter. Relic seeds already in saves keep their id and become the **Prism Blightseed**, which works on any weapon or armor.

**D6. Seed trade.** GDD 11 wants no pity. Proposed: keep that, but the Blightwell swaps **3 seeds for 1 of your choice**. On Nightmare (10% a kill, two-type pool) the right seed goes from 20 kills to 15.

**D7. How do you get a Mythic Omega Prime of your family?** GDD 11 has no answer. Proposed, two parts:
- **Prime Imprint** (Forge): use up a Prime weapon to make another weapon of the same type Prime, levels and picks kept, for one Spire Core. A Prime of a given type is about 140 weapon drops on Nightmare, 7 clears.
- **Themed Fault cache:** every 10th timed Fault at the Aetherforge tier pays a Mythic in a theme you pick (`BuildTargets`, as goal chests do). **Changed (22 Dec 2026, step 410): the cache is always Omega**, so one costs 10 timed runs, under 2 hours at 11 minutes each. (At tier 6 the drop odds would have made it Omega 8% of the time, about 125 runs.)

**D8. Mythic's unique.** Proposed: a Mythic drop rolls one implicit from section 3's table at half strength. Ascending adds a different one at full strength. One table serves both.

## 3. Implicits (first numbers, all proposed)

Each is a `BuildEvents` rule, so it reacts with statuses, chips and trees. No raw damage (GDD 11 "Rules"), and no life steal on hit (step 195 cut it).

| Epithet | Rule | Built from |
|---|---|---|
| the Stormcaller | every 5th hit arcs to 2 more enemies for 60% | **new effect** `arc` (share the code behind `RelicDef.CHAIN_ARC`; `chain_status` only moves a status) |
| the Bloodletter | crits Bleed; your Bleed deals +30% | `apply_status`, `status_dmg` |
| the Unbroken | hit below 35% HP: a ward of 12% max HP, 35% chance | `barrier`, `hp_below` |
| the Quaking | finishers send a shockwave for 50%, with a 50% chance to Numb | `nova` |
| the Hungering | kills heal 3% of max HP | `heal` |
| the Swift | finishers Hasten you for 3 s | `buff_self` |
| the Echoing | crits strike again for 35% | `extra_strike` (never from an echo) |
| the Piercing | +15% damage to Exposed enemies | `hit_dmg`, `enemy_has` |
| the Searing | hits Burn 10%; finishers set off the Burn left | `apply_status`, `detonate` |
| *Armor:* the Unmoved | guard takes 20% more off a blow | `guard_block` |
| *Armor:* the Thorned | blows taken return 25% to the attacker | `reflect` |
| *Armor:* the Wakeful | parries give 5% MP | `mp` |
| *Armor:* the Sheltered | disks ward you for 10% max HP | `barrier` |
| *Prime +10 only:* the Overfull | one chip slot past the cap | **new**: `set_chip_slots` clamps at 5, and gear cards must fit a 6th |
| *Prime +10 only:* the Awakened | "every 4th attack" Prime effects fire every 3rd | **new** hook on `PRIME_EVERY_N` |

- A weapon rolls from the nine; a Prime +10 from the nine plus its two. The type decides nothing for now.
- The Echoing sits close to the Tidecaller Pearl relic and the Searing to Corona Shard: check they stack sensibly.
- Weapons take GDD 11's mythic family name on ascending. Armor keeps its name and gains the epithet.

## 4. Seed pools (proposed)

Every type gets two sources. Keys match `BossUniques`, which the kill already uses, so each is one line in `BlightSeeds.POOLS`.

| Boss | Seeds |
|---|---|
| Spire Leviathan (also the Fault Warden) | Shot, Pierce (unchanged) |
| Gloam Matriarch | Slash, Crush |
| Specimen Zero | Shot, Blunt |
| Solarch | Slash, Force |
| Lunarch | Pierce, Blast, Armor |
| Astrarch | Blunt, Crush, Armor |
| Zenith Sovereign | Force, Blast, Prism (the old Relic) |

## 5. How the layers meet

| | Before ascending | After ascending |
|---|---|---|
| Masterwork, Prime levels, Imprint | yes | no |
| Forge reroll | yes; a Pure-cut stays pure | no |
| Aetherforge, Pure Cut | Mythic only, once each, any order | no |
| Early corruption (gold + Sapstone, `warped`) | yes, once; never blocks full corruption | no |
| Chips in and out | yes | yes |
| Prime +3 / +6 / +10 choice | yes | yes |
| Sell, dismantle | asks twice | asks twice; no bonus value, so no gold loop |

- **Who can be corrupted:** Epic or better, so Reforge and Twist always have two affixes to work on. Twist: one affix x1.3 (at most its top roll), another x0.7.
- **Safety:** locked pieces are refused; a worn piece must come off first, as for dismantling, so a shatter never empties your hand; a loadout piece is named in the question. The page shows the odds and what a Shatter returns, and asks twice. The save is written the moment the roll lands, so quitting can't undo it.
- **Example name:** "Pure-cut Aetherforged Prime Oathblade Omega +10 Mk10, *the Stormcaller*". Too long for a bag row: rows show "Oathblade Omega +10, *the Stormcaller*" with badges, the card shows it all.
- **Ceiling:** about 1,200 ATK becomes about 1,500 (420 base x 1.3 roll x 1.84 Prime +10 x 1.2 masterwork x 1.25), before family modifiers.

## 6. Build rows (T1-T6 built in steps 405-406; claim the next free step number for the rest)

| Row | What | Main files | Skill | Check |
|---|---|---|---|---|
| T1 ✅ | Seed pools for all seven bosses, Prism seed, Compendium | `blight_seeds.gd`, `compendium_pages.gd` | `item-economy` | unit |
| T2 ✅ | Implicits: table, rules, `arc`, fields `implicit`, `unique`, `ascended` on `GearItem`, saves | new `implicits.gd`, `build_events.gd`, `save_service.gd`, `tuning.gd` | `item-economy` | unit; the bot run `scope.py` names |
| T3 ✅ | Mythic drops roll a unique (D8) | `loot_factory.gd`, `loot_roller.gd` | `item-economy` | unit |
| T4 ✅ | Full corruption: odds, outcomes, Shatter refunds, locks, seed trade | new `ascension.gd` beside `corruption.gd` | `item-economy` | unit, with the odds simulated |
| T5 ✅ | Blightwell page: the two gambles apart, odds, two questions, the result | `game_menus.gd`, `forge_flourish.gd` | `ui-feature`, `menu-fit` | unit, one render |
| T6 ✅ | Mythic names, epithets, card and row layout | `gear_item.gd`, `slice_content.gd` | `ui-feature` | unit, one render |
| T7 | Look: Ascended = cracked-crystal veins in the implicit's colour (never red); Aetherforged = a cue unlike Omega's aether trim | `model_library.gd` | `weapon-family` | sheet render; count against `docs/perf` |
| T8 ✅ | **Measure the ceiling:** full builds through Faults at rising tiers; set both tiers | `tools/fault_ceiling.py`, GDD 09 | `balance-pass` | balance runs |
| T9 ✅ | Faultglass, Aetherforge at the Forge, themed Fault cache | `fault_run.gd`, `test_arena.gd`, Forge pages | `item-economy` | unit, `fault_check` |
| T10 | Pure Cut | as T9 | `item-economy` | unit |
| T11 | Prime Imprint | `prime_upgrade.gd`, Forge pages | `item-economy` | unit |
| T12 | Docs: GDD 06, 07, 11, 22, Compendium, patch notes | docs | `docs-sync` | none |

- **Order:** T1 to T6 are the first playable: seeds finally do something. T7, T8 and T11 can run beside each other after that. T10 waited for T8 and can start (the ladder stays ten tiers long).
- **Saves:** new fields default to empty and unknown ids load as none, as `perk` does. Aetherforged, Pure-cut and Faultglass fields come with their rows. A Mythic from before step 405 rolls its unique once on load. What a Shatter refunds is worked out from the item's levels, not saved.
- **Loadouts** hold the piece itself (a bag index in the save) and use the name only for messages, so a renamed weapon still fits. A shattered one must show as gone, also after a save and load (test in T4).

## 7. Left out
- **Delta chips and chip empowerment** (GDD 11): chips stop at Gamma today (`ChipDef.make`), so this needs its own plan.
- The Fault leaderboard, weekly seed and other Wardens; prismatic forms; camp trophies.
- **Nightmare tech gap:** GDD 04 estimates about 1,370 tech at the end of Very Hard, while Zeta needs 1,900 and Omega 2,600. Checked in T8: about 6 Faults to Zeta and 10 more to Omega, so no gap to fix.
