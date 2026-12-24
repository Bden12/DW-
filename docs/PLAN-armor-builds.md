# New armor cores and boards: more builds

**Status: all six rows are built (steps 507, 510, 511, 519). Still open: the owner has to play at least one of the new builds.** The owner approved the content and the order on 24 Dec 2026. The balance pass changed no number: results in GDD 22 "Armor builds". [Patch notes](../PATCH-NOTES-armor-builds.md).
Facts are from the code on `main` at step 505's claim.

Today's armor supports blocking, parries, burn, speed, spells and health. Nothing supports crits, damage over time, reactions, guns or low HP, charged blows
have about one perk, Thunder and Dark have no core, and every Scout Board drops with the same perk. This plan adds **three cores, three boards and five Scout perks**.

## 1. How to run this
Six sessions in four batches. Copy one prompt from section 6 into a fresh session. Sessions in the same batch can run at the same time.

| Row | Batch | Session | Owns (besides its slots, section 5) | Model | Size | Status |
|---|---|---|---|---|---|---|
| CB1 | 1, alone | The shared pieces and the Scout Board's perks | `build_events.gd`, `player_controller.gd`, `reactions.gd`, `reaction_fx.gd`, `armor_def.gd`, `equipment.gd`, `build_table.gd` | the bigger one | large | ✅ step 507 |
| CB2 | 2, together | Storm Harness, Gloam Shroud, and where new armor drops and sells | `loot_factory.gd`, `build_targets.gd`, `shop.gd`, `region_def.gd`, `test_arena.gd` | default | medium | ✅ step 510 |
| CB3 | 2, together | Catalyst Board, Siege Board | nothing else | default | small | ✅ step 510 |
| CB4 | 3, together | Longsight Board | the gun hooks in `build_events.gd` and `player_controller.gd` | default | medium | ✅ step 511 |
| CB5 | 3, together | Bloodrust Cage | the HP-cost effect in `build_events.gd` | default | small | ✅ step 511 |
| CB6 | 4, last | Balance, patch notes, docs | `tuning.gd` numbers, `build_presets.gd` | the bigger one | medium | ✅ step 519 |

**Why this is cheap:** CB1 does all the shared engine work once. After it, most perks are one line of data plus one test, and `build_table.gd` prices them
without a bot run. Only CB6 runs balance bots.

- **Stop points:** each batch is worth shipping alone. CB1 already makes Scout Boards worth chasing.
- **Commit subject:** `Step N: ... (plan row CB1)`. `plan_tick.py` ticks the Status cells from it; don't edit them by hand.
- **Step numbers:** claim the next free one. In a pair, the lower row takes the first free number and the higher row the one after.

## 2. Decisions (defaults; the owner can change any before its row starts)

| # | Topic | Default |
|---|---|---|
| 1 | When new families appear | **After the first Drowned Spire clear**, like Hard and relic slot 2. A new player's first region keeps the six families it has, and its balance numbers stay valid |
| 2 | Region favourites | Each region's armor drops lean to two families, weight 3 against 1: **Saltmere** Siege, Scout · **Gloamfen** Gloam Shroud, Catalyst · **Aetherworks** Storm Harness, Longsight · **Skyreach** Bloodrust, Sage. With all 12 open, a favourite is 19% of armor drops there (any family is 17% today) and the others 6% each. Before the first Spire clear nothing is weighted |
| 3 | Perks per family | Three each, so the one you want is a realistic chase. New cores can also roll Insulated, as every core can |
| 4 | Look | No model work: armor isn't drawn on the creature. Text, icons, status marks and sounds are ones the game has |

## 3. The pieces

**Stats at Alpha** (grades scale them like all armor). Built-in bonuses are a value per grade, Alpha to Omega.

| Family | Slot | Stats | Built-in | Lean | Gear spell |
|---|---|---|---|---|---|
| **Storm Harness** | Core | +4 STR, +6 DEF, +10 SPI, +4 SPD, +60 Thunder res | Crit +4 / 5 / 6 / 7 / 8 / 9 / 10% | STR, SPD | Quickstep |
| **Gloam Shroud** | Core | +25 HP, +6 DEF, +12 SPI, +60 Dark res | none | HP, SPI | Root Snare |
| **Bloodrust Cage** | Core | +16 STR, +4 DEF, no resistance | none | STR | none |
| **Catalyst Board** | Board | +6 SPI, +4 WIS | Statuses you apply last +10 / 11 / 12 / 13 / 14 / 15 / 16% longer | SPI, WIS | Frost Breath |
| **Siege Board** | Board | +6 STR, +3 DEF | Charging +8 / 9 / 10 / 12 / 14 / 16 / 18% faster | STR, DEF | Guard Up |
| **Longsight Board** | Board | +5 STR, +3 SPD | Moving while aiming +20% at every grade | STR, SPD | Quickstep |

**Perks.** "Data" means one BuildEvents rule with what exists today. "Hook" means the named row builds something first (section 4).

| Family | Perk | Effect | Needs |
|---|---|---|---|
| Scout Board | **Afterimage** | +5% dodge with any weapon; a dodge makes your next blow within 3 s a sure crit | hook: next blow |
| | **Tailwind** | +10% dodge while Hastened, with any weapon | data |
| | **Hit and Run** | A finisher makes you Hastened for 2 s | data |
| | **Momentum** | Running for 2 s gives your next blow +25% | hooks: run trigger, next blow |
| | **Skirmisher** | 15% less damage taken while moving | hook: moving condition |
| Storm Harness | **Live Wire** | Crits on Shocked enemies arc to 2 more for 40% | data (`arc`) |
| | **Overcharge** | Every 5th crit strikes again at full damage | data (`extra_strike`) |
| | **Static Skin** | An enemy that hurts you is Shocked | data |
| Gloam Shroud | **Festering** | Your Poison and Bleed last 40% longer | data (two rules) |
| | **Contagion** | An enemy that dies Poisoned passes it to the nearest one within 6 m, **also when the Poison killed it** | hook: `dot_kill` |
| | **Harvest** | Finishers on a Poisoned enemy deal the Poison that is left at once | data (`detonate`) |
| Bloodrust Cage | **Red Line** | Under 40% HP, weapon and spell damage +25% | data (two rules) |
| | **Blood Price** | Each charged blow costs 5% of max HP and hits 35% harder | hook: HP cost |
| | **Cornered** | A kill under 40% HP wards you for 10% of your HP | data |
| Catalyst Board | **Volatile** | Reaction bursts reach 6 m, not 4 m | hook: burst radius |
| | **Chain Lab** | An enemy you set a reaction off on can react again after 2 s, not 3 s | hook: reaction pause |
| | **Residue** | A reaction gives your next blow within 4 s +40% | hook: next blow |
| Siege Board | **Braced** | 25% less damage taken while charging | data |
| | **Breaker** | Charged blows hit bosses and mini-bosses 25% harder, so gauges fill faster | data |
| | **Aftershock** | A kill with a charged blow readies the next charge | data (`charge_ready`) |
| Longsight Board | **Steady Hand** | A shot at a full-health enemy hits 40% harder | hook: once per shot |
| | **Point Blank** | Shots within 5 m push regular enemies back 1 m, never bosses | hooks: distance, push |
| | **Spotter** | Hits from beyond 8 m have a 15% chance to Expose, once per shot | hooks: distance, once per shot |

**Changed from the first pitch, because the code showed a problem**
- **Contagion:** the game fires no kill event when damage over time kills, so it would have failed on its own Poison. It gets a new event of its own;
  making those deaths count as normal kills would strengthen every on-kill piece in the game.
- **Residue:** +20% for 4 s would never switch off (enemies react every 3 s). It is now one stronger blow.
- **Breaker:** each boss adds to its gauge in its own file. Damage fills the gauge, so more damage gives the same result without touching a dozen bosses.
- **Afterimage:** most weapons can't dodge, so it brings 5% of its own.
- **Red Line:** also counts for spells, or the "blood mage" build (Bloodrust + Sage) would not work.

## 4. What the engine lacks

| Piece | Row | Where, and the trap |
|---|---|---|
| Armor perks as rules | CB1 | `ArmorPerks.rules_for(pieces)` with its own `SOURCE`, registered in `PlayerController._sync_chip_rules` beside `Implicits`. The old perks keep their code. A rule's text and numbers come from `INFO` and `Tuning.PERK` |
| Built-in bonuses | CB1 | A generic field on `ArmorDef` beside `haste`, with per-grade tables in `Tuning`; shown by `GearItem.describe`. Crit goes through `Equipment.crit_bonus()`, which the character page and Compendium read; the rest are mods |
| `next_hit` effect (+share or sure crit, for N s) | CB1 | Used up by the next blow in `weapon_strike`, the way `_riptide_t` is. `timed_mod` is wrong here: it lasts for its whole time |
| `run` trigger, `moving` condition | CB1 | `run` fires after each 2 s of unbroken running; a swing starts it over |
| `dot_kill` trigger | CB1 | Ticks land in `Combatant` (`"dot": true`), often with no source; credit the player. Never fires `KILL`. The spread needs its status written in the rule: `chain_status` reads it from an event these don't have |
| Burst radius, reaction pause as mods | CB1 | The radius is read in `Reactions._burst` **and** `ReactionFx.burst`: pass one value to both or the drawing lies. The pause is set in two places in `reactions.gd` |
| Armor perks in `build_table.gd` | CB1 | A new group, so later rows can price a perk without a bot run |
| Distance, once per shot, push, speed while aiming | CB4 | The same pieces as [PLAN-new-forms.md](PLAN-new-forms.md) section 5 (Flarelock, row F1). **Whichever starts first builds them; the other uses them.** The Scattergun's pellets must count as one shot |
| HP cost | CB5 | Paid once when the blow goes off, on `attack` with `charged`; `CHARGED` fires once per enemy hit. Charged **shots** fire no `attack` event today (`shoot` returns first), so add the cost there too. Never the last HP, and not a hit taken: it must not set off `TAKEN` pieces, wards or Stoke's reset |

**As built in CB1 (step 507), for the later rows:**
- A perk is one `match` branch in `ArmorPerks.rules(id)` plus its `INFO` and `Tuning.PERK` lines. Its numbers come from `value(id, key)`.
- Built-in bonuses: set `a.bonus` in `SliceContent.armor()` to a `Tuning.ARMOR_BONUS` key. `crit`, `status_secs` and `charge` hold section 3's values already;
  CB4 adds `aim_speed` there and in `ArmorPerks.BONUS_MODS`.
- `next_hit` takes `name`, `v`, `crit`, `secs`. **Contagion** needs `spread_status` on both `kill` and `dot_kill`; it does nothing when the enemy has no Poison, so it
  needs no condition. `chain_status` would pass on a Poison that deals 0.
- **Volatile** is `{"mod": MOD_BURST_RADIUS, "v": 2.0}`, **Chain Lab** `{"mod": MOD_REACT_CD, "v": -1.0 / 3.0}`; the drawn burst follows by itself.
- **Where new families come from (CB2):** `ArmorPool`. The favourites of CB4 and CB5 are already on `RegionDef.armor`; they count once the family is in `ARMOR_FAMILIES`.
- **CB4 and CB5 (step 511):** the gun hooks are `PlayerController._shot` and the conditions, trigger and effect in GDD 22 "Added in step 511". The HP cost is a modifier (`charge_cost`), not an
  effect on `attack`: guns fire no `attack` event at all.
- **For CB6, charged blows:** `_charged_blow` was never cleared before step 511, so Magmaul's nodes and about 25 other "charged blows" pieces worked on every blow after the first charged one. They now do what they
  say, which makes them weaker in mixed play. No bot run has measured that; `power_table.gd` holds every swing (`play=charge`) or none, so it can't show it.
- **For CB6, guns:** no gun fired `attack`, so Quick Draw ("every 6th shot") and Overwatch ("every 5th shot") did nothing. Fixed in step 520 at the owner's word.
- **For CB6, prices:** Spotter is the dearest armor perk in the table (+20% damage, Exposed up over half the time; the median is 3%).
- **For CB6:** `build_table.gd` has Momentum at only +1.1% damage, and keeps Hit and Run's Hastened up all the time for someone who never stops swinging.

With no rule using a hook, everything must read as it does today (a unit test, as in step 241).

## 5. Slots: how two sessions add families without conflicts
CB1 puts one comment line per coming family, `# slot: Storm Harness` and so on, into each table below (one entry per line). A row writes its entry **under** its
own comment and leaves the comment there. CB6 removes the comments.

- `SliceContent`: `ARMOR_FAMILIES`, `ARMOR_LEAN`, `armor()`
- `ArmorPerks`: `INFO`, `POOLS`, `rules_for`
- `SpellGrants.POOLS`
- `Tuning`: `PERK`, `SPELL_GRANT_CHANCE`, the built-in tables

**No entry for a family until its row:** the Compendium, bag sort, saves and chests all read `ARMOR_FAMILIES`. Tests go in one new file per row
(`tests/unit/test_armor_cb2.gd`), never in a shared one.

Saves need no new field: family and perk are already saved by name.

## 6. Prompts

### CB1, alone and first
```
Use lean-session and session-sync. Skill: item-economy. Build row CB1 of docs/PLAN-armor-builds.md: read sections 3, 4 and 5 only. Claim the next free step.
Build: every hook section 4 gives to CB1, the slots of section 5, and the five new Scout Board perks (Slipstream stays). Write the new perks as rules in ArmorPerks.rules_for; don't migrate old perks.
Order: hooks with their "nothing changes when unused" test, then slots, then the perks, then the armor group in tools/build_table.gd.
Anchors: BuildEvents.conditions_hold / run_effect / mod, PlayerController._sync_chip_rules / weapon_strike / modify_incoming / dodge_chance / _dodged, Reactions.try / run / _burst, ReactionFx.burst, Combatant's "dot" receive calls, Implicits.rules_for (the pattern to copy).
Each perk's moment needs a cue that isn't only colour: popup_text and a sound the game already has, as Riptide does.
Done: one test per hook and per perk; build_table.gd lists every rule perk and flags none as useless; GDD 06's perk table and GDD 22's trigger list updated.
Check: check.sh --only armor and --only build_events while working, then the full unit tests and the run scope.py names, once. Subject: "Step N: ... (plan row CB1)". Finish with verify-and-ship.
```

### CB2, after CB1 (can run beside CB3)
```
Use lean-session and session-sync. Skills: item-economy, menu-fit. Build row CB2 of docs/PLAN-armor-builds.md: read sections 2, 3 and 5 only. CB1 must be on main. Claim the next free step; row CB3 may be running and takes the number after it.
1) Storm Harness and Gloam Shroud, in their slots: stats, built-in, lean, gear spell, perks (plus Insulated) as rules.
2) Where new families come from (decisions 1 and 2): one helper that returns the open armor families and their weights for a save and a region, with the favourites as data on RegionDef. Name all six new families' regions there; ones not built yet are ignored. Use the helper in LootFactory.make's armor pick (its calls are in test_arena.gd), the Armory (Shop.armory's hard_open), goal chests, Fault caches and the Curio Trader (BuildTargets).
Traps: with no save given, the pool is the original six, so old tests and seeded rolls stay the same. The Armory on Hard grows to 36 rows: group it by slot as the Arms Dealer groups by type, and check it scrolls. Don't let the longer armor list crowd statuses and weapon types out of vendor_themes().
Done: tests for each perk, for a save before and after the first Spire clear, and for the weights over many seeded drops; build_table.gd flags nothing; GDD 06 and 07 updated.
Check: check.sh --only cb2, --only loot and --only targeting while working, then the full unit tests and the run scope.py names, once. Subject: "Step N: ... (plan row CB2)". Finish with verify-and-ship.
```

### CB3, after CB1 (can run beside CB2)
```
Use lean-session and session-sync. Skill: item-economy. Build row CB3 of docs/PLAN-armor-builds.md: read sections 3 and 5 only. CB1 must be on main. If row CB2 is being started too, it takes the next free step and you take the one after.
Build Catalyst Board and Siege Board in their slots: stats, built-in, lean, gear spell, perks as rules. CB1 already made every hook they need; if one is missing, fix it there and say so.
Stay out of loot_factory.gd, build_targets.gd, shop.gd, region_def.gd and test_arena.gd: CB2 owns them. Before CB2 merges, new families may drop everywhere from the start, so merge CB2 first if both are ready.
Done: a test per perk (Volatile: the drawn radius equals the one that hurts; Chain Lab: 2 s for you, 3 s without it); build_table.gd flags nothing; GDD 06 updated.
Check: check.sh --only cb3 while working, then the full unit tests and the run scope.py names, once. Subject: "Step N: ... (plan row CB3)". Finish with verify-and-ship.
```

### CB4, after batch 2 (can run beside CB5)
```
Use lean-session and session-sync. Skill: item-economy. Build row CB4 of docs/PLAN-armor-builds.md: read sections 3, 4 and 5, and docs/PLAN-new-forms.md section 5. Claim the next free step; row CB5 may be running and takes the number after it.
First check whether Flarelock's row F1 is on main or claimed (tools/sh/branches.sh). On main: use its gun hooks. Claimed but unfinished: stop and tell me. Neither: build the four gun hooks here (distance conditions, once per shot, push, speed while aiming) and note in PLAN-new-forms section 5 that they exist.
Then the Longsight Board in its slot. Its bonuses count for guns only.
Traps: the first pellet takes an enemy off full health, so Steady Hand is decided once for the whole shot. The Burner and Scattergun are short: Point Blank must work for both. The push never goes through walls or off ledges and never moves a boss.
Done: tests with a Rifle and a Scattergun for each perk, and that a melee weapon gets nothing; build_table.gd flags nothing; GDD 06 updated.
Check: check.sh --only cb4 while working, then the full unit tests and the run scope.py names, once. Subject: "Step N: ... (plan row CB4)". Finish with verify-and-ship.
```

### CB5, after batch 2 (can run beside CB4)
```
Use lean-session and session-sync. Skill: item-economy. Build row CB5 of docs/PLAN-armor-builds.md: read sections 3, 4 and 5 only. If row CB4 is being started too, it takes the next free step and you take the one after.
Build the HP-cost effect, then the Bloodrust Cage in its slot. Its perks are rules.
Traps: Blood Price is paid once per charged blow, also on a miss and for charged shots, never per enemy. It can't take your last HP. It is not a hit: no TAKEN pieces, no ward used, no Stoke loss, no Second Wind. Below 5% HP the blow still works.
Done: a test per trap and per perk; that Red Line raises spells too; build_table.gd flags nothing; GDD 06 updated.
Check: check.sh --only cb5 while working, then the full unit tests and the run scope.py names, once. Subject: "Step N: ... (plan row CB5)". Finish with verify-and-ship.
```

### CB6, last
```
Use lean-session and session-sync. Skills: balance-pass, docs-sync, playtest-round (patch notes only). Build row CB6 of docs/PLAN-armor-builds.md: read sections 1, 3 and 7. CB1-CB5 must be on main. Claim the next free step.
1) Run build_table.gd once for all armor perks. Fix outliers by the rule in GDD 22: change a number only when two signals agree.
2) Add presets to BuildPresets: storm crit (Storm + Scout), plague (Gloam + Catalyst), executioner (Bloodrust + Siege). Two runs each against `none` and today's crit preset, at most 3 bots at once. The bot never guards or parries, so judge the gunner and Red Line from the table.
3) Look at the stacks no single row could see: Red Line + Blood Price + Breaker; Storm's crit with Keen chips and a crit tree; Tailwind and Afterimage against the dodge cap; Festering with the Catalyst's longer statuses.
4) Remove the slot comments, write the patch notes, update GDD 06, 07, 22, the ROADMAP row and this plan's status.
Check: the full unit tests, plus the balance runs above. Subject: "Step N: ... (plan row CB6)". Finish with verify-and-ship.
```

## 7. Done when
- All five elements have a core, and every family has at least three perks.
- An old save loads unchanged, and a new game sees only today's six families until the first Spire clear.
- Storm crit, plague and executioner each finish within 25% of today's builds, and none is best at everything.
- No perk is flagged useless or as an outlier in `build_table.gd`.
- The owner has played at least one of the new builds.

**Not in this plan:** ROMs, the board-only chips GDD 06 describes but the game doesn't have. They need their own design round.
