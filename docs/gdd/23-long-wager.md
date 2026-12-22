# 23 · The Long Wager (design, step 393; first playable built, step 397)

An endless arena where every wave you clear raises a pot, and every wave you start risks all of it. After each
wave you see three modifiers: take one and push on, or cash out. Standalone: it shares nothing with the Aether
Faults (GDD 11), has no timer to beat and no ranked board.

**Status of each part:** *settled* = the owner's call. *Proposed* = a default nobody has objected to yet; every
number here is proposed until the balance pass.

## Built so far (step 397: build order 1)
**In the game:** a gold table at the north end of the camp's Services street, one arena (30 x 30 m, four geyser vents),
endless waves drawn from every region's `Encounter` recipes, the pot, cash out or lose it, and six modifiers: Rolling
tide, The crown, Weakening kills, Pickpocket, Storm chaser, Your shadow. Everything marked *proposed* in
[The loop](#the-loop) is built that way. The marks add up but buy nothing yet.

**How it behaves where the design was silent:**
- At a break a table rises in the middle; you walk to it and choose, so a stray key can't pick for you. There is no time limit.
- Falling during a break pays the pot, as cashing out would.
- A pot left at a break (quit, or a crash) is paid the next time the save loads.
- Weakening stacks reset with each wave. Your shadow starts over after it touches you.
- A modifier's hit never kills you from above 15% HP; below that it can, and enemies always can.
- With only six modifiers, every wave after the seventh ranks one up.

**Not in yet:** new hazard layouts and themes, milestone fights, hazards that rest less after 90 s, one-shots, the
other modifiers, all rewards and the shop, deep starts, balance against real builds.

**Code:** `scripts/wager/` (`WagerRun` the rules, `WagerWaves` the bodies, `WagerArena` the place, `WagerMods` the list,
one `WagerEffect` per modifier); numbers in `Tuning` under "The Long Wager"; hooks in `test_arena.gd` (`enter_wager`,
`cash_out_wager`, `_fall_in_wager`). Checks: `tests/unit/test_step397.gd`, and `tools/wager_check.gd` plays a whole run.

## Settled (owner, 22 Dec 2026)
- **Standalone.** Not tied to Aether Faults, their keys or their ladder.
- **Unlock:** the first Zenith Sovereign kill (any mode). Harder modes pay more.
- **All or nothing:** die and the whole pot is lost. XP is kept, and so is your best-wave record.
- **Its own currency:** Wagermarks.
- **Deep starts:** veterans may start at up to half their best wave, with an empty pot.
- **The arena switches** and has all kinds of floor hazards and traps.
- **After each wave, one pick from three random modifiers.** Every modifier is a **burden**: no boons, no deals.
- **The pot also holds gear you can see:** one item every 5 waves, lost with the rest.
- **Rewards:** wager relics, a pledge that decides what gear you win, and upgrade materials found nowhere else
  ([Rewards](#rewards)). No plain stat rewards, so the mode is never mandatory.

## The loop
1. **Enter** from a device in the camp, on any mode you have open. The pot is 0. Gear is locked for the run
   (proposed; favourites still swap with the swap key).
2. **Wave.** The arena seals. Clearing it adds the wave's pay to the pot.
3. **Break.** The three offers are shown *before* you decide, so the choice is informed:
   - **push on:** take one offer; the next wave starts with the whole pot at risk;
   - **cash out:** the pot is paid and the run ends.
4. **Death** ends the run. The pot is gone; the usual 10% loss of carried shards does not apply here (proposed).

**Everything goes in the pot.** Currency and any loot are listed in it, and nothing drops on the floor. Enemies pay
XP as they fall.

**Quitting** (proposed): during a break it counts as cashing out; mid-wave it forfeits. The pot is written to the save
at each break and cleared when the next wave starts, so closing the game can't rescue it. A crash mid-wave loses
it too. The Gate Disk does not work inside.

## The arena
- **Every wave:** a new hazard layout. **Every 5 waves:** a new arena theme, with that theme's hazard set (GDD 14):
  flooded ruin, swamp, lab, sun, moon, star.
- **Waves 5, 10, 15 ...:** a milestone fight: a mini-boss or a Super Elite. Full bosses are left for later, because
  their fights change and depend on their own arenas (GDD 18).
- The GDD 14 rules hold at every depth: a hazard always warns, a warning never gets shorter, and hazards hurt players only.

## Difficulty
- **Base:** your level plus the mode's lead (`Tuning.MODE_LEVEL_LEAD`) and the mode's HP and damage multipliers.
- **Per wave:** two waves are worth one Overload level (GDD 10): HP x1.18^(n/2), damage x1.10^(n/2).

| Wave | HP | Damage |
|---|---|---|
| 10 | x2.3 | x1.6 |
| 20 | x5.2 | x2.6 |
| 30 | x12 | x4.2 |

- **Bodies:** early waves grow by enemy count, using the `Encounter` budgets (threat points, GDD 08; a fight costs its points squared, so
  +40% points is about twice the pressure). At most about 16 are alive at once (the
  `crowd` scenario is already over its draw-call budget, docs/perf); the rest arrive as reinforcements. Attack
  slots stay as they are, so a crowd means more to manage, not more hits at once.
- **Sustain:** a small heal at each break and about 5 disk uses per run, so disks can't carry an endless run.
- **Stalling:** after about 90 s in a wave the hazards rest less (never a shorter warning).

## Modifier rules
- **Three offers: one mild, one medium, one nasty**, each from a different family (as `Distortion.FAMILIES` does).
- Each has a **stake**: +10% / +20% / +30% pay on every later wave.
- They last the whole run. **Up to 6 different ones;** after that every offer ranks up one you already have. The list
  stays readable and still never ends.
- **Every curse brings its own cleanse into the arena.** No curse may switch off a build type (GDD 22).
- Every modifier has a cue that is not only a colour (GDD 16).
- **One-shots** (marked *once*) take no slot, last only the waves they name, and pay their stake only for those.
- **Ranks:** each rank moves one number (sooner, faster, one more). Warnings never shorten (GDD 14).
- **Fair together:** at most two *Hunters* at once; after a Hunter hits you, no Hunter can for 1 s; never both Shrinking
  ground and Fading floor. Hunters and floor modifiers hurt players only.

## The modifier pool (33: 8 mild, 14 medium, 11 nasty)
The first ten are owner-approved; the rest are proposed. *Has* names code that already does something close.

**Hunters: something is after you**
| Modifier | Size | Burden | The way out | Has |
|---|---|---|---|---|
| **Storm chaser** (owner's idea) | nasty | every 3 s a tornado forms at the rim and hunts you for 9 s, so three are always loose | slower than you; steer two into each other and both collapse | `WaterTornado` |
| **Your shadow** | nasty | a copy of you walks your exact path 3 s behind; its touch hurts | never double back | |
| **The Collector** | nasty | an unkillable figure walks at you all wave; one touch takes 40% of max HP | slow, and a charged blow freezes it 3 s | |
| **Marked** | medium | one enemy is tethered to you and drains HP while it lives | hunt it down first | |
| **Sniper's eye** | medium | a red line follows you from the rim and fires every 8 s | put an enemy between you and it | `SentryLine` |
| **Starfall** | medium | every 6 s a star falls where you stand and leaves a burning crater | choose where the craters go | `StarHazard` |

**The floor**
| Modifier | Size | Burden | The way out | Has |
|---|---|---|---|---|
| **Fading floor** | nasty | tiles crack under you, drop 2 s later and take 10 s to return | plan a path; don't box yourself in | `FallReturn` |
| **Shrinking ground** | medium | the edge burns inward all wave | killing an Elite pushes it back | |
| **Turning floor** | medium | every 15 s the arena turns a quarter, hazards and all | read where the hazards will land | `CrownPull` |
| **Clock hands** | medium | two beams sweep round the centre, one low, one tall | jump one, walk round the other | `LaserHazard` |
| **Lights out** | medium | you see only by your lantern; warnings still glow | light the braziers | `Distortion` darkness |
| **Rolling tide** | mild | every 12 s a wave rolls out from the centre | jump it | `TideRing` |
| **Wandering well** | mild | a gravity well drifts about, dragging you toward the pack | walk out of the pull | `GravityWell` |
| **Restless floor** | mild | hazards rest less between bursts | learn the layout | `Distortion` |

**The pack**
| Modifier | Size | Burden | The way out | Has |
|---|---|---|---|---|
| **Hydra** | nasty | Elites split into two smaller ones when they fall | save your burst for the split | |
| **Uninvited guest** | nasty | a Rampager charges in halfway through each wave | lead it through the pack: it hurts them too, but learns an attack from each kind it hits | `Rampage` |
| **Royal grudge** | nasty | once a wave a Royal's echo appears and channels its signature move | kill the echo first and the move never comes | `RoyalEcho` |
| **Second wind** | nasty | the first enemy to die each wave returns as an Elite | choose who dies first | |
| **Blood pact** | medium | enemies are linked in pairs; kill one and its partner enrages after 5 s | kill both together | `Tether` |
| **Stray souls** | medium | each kill frees a soul that drifts to an ally, heals it and strengthens it | walk through the soul first | |
| **The crown** | mild | one enemy wears a crown; those near it take half damage; it passes on at death | pull the others away from it | |
| **Volatile dead** | mild | enemies explode a second after dying | step away | `EliteTraits` |

**Your body**
| Modifier | Size | Burden | The way out | Has |
|---|---|---|---|---|
| **Borrowed time** | nasty | a bomb on you counts down | every kill adds seconds | |
| **Weakening kills** (owner's) | medium | each kill cuts your damage by 10%, to -50% at most; disks don't clear it | stand in the blue well, which moves after each use | `StatusEffects.lasting` |
| **Echoed pain** | medium | every hit you take lands again 3 s later at half strength | a kill in between cancels it | |
| **Fever** | medium | heat rises all wave; at the top you Burn | run through the cold vents | |
| **Stale blows** | mild | repeating the same attack weakens it, to -30% at most | mix in a charge, a spell or another weapon | |
| **Blood price** | mild | each disk costs 5% of max HP | save your disks | `Distortion` |

**The wager itself**
| Modifier | Size | Burden | The way out |
|---|---|---|---|
| **No way out** *(once)* | nasty | you can't cash out at the next two breaks | survive them |
| **Double or nothing** *(once)* | nasty | the next wave is two waves at once; it pays double | survive it |
| **Pickpocket** | medium | a thief grabs 10% of the pot and runs for the rim | kill it within 15 s and you get it back |
| **Heavy pot** | medium | you carry the pot and move 15% slower | set it down to run free, but enemies can break pieces off it |
| **Blind bid** *(once)* | mild | one of the three offers is hidden at the next two breaks | take one you can read, or gamble |

**For the first playable** (two of each size, different families): Rolling tide, The crown, Weakening kills, Pickpocket,
Storm chaser, Your shadow.

## The pot
Pay for wave n = 10 x n x (1 + the stakes you carry) x the mode's multiplier (proposed 1 / 1.5 / 2 / 2.5).
On Normal, taking one +20% stake per wave:

| Waves cleared | Pot | The next wave pays | Push if your odds of surviving beat |
|---|---|---|---|
| 5 | 230 | 120 | 66% |
| 10 | 1,210 | 330 | 79% |
| 15 | 3,440 | 640 | 84% |
| 20 | 7,420 | 1,050 | 88% |
| 30 | 22,630 | 2,170 | 91% |

The last column is pot / (pot + next pay): the point where pushing and stopping are worth the same. It climbs, so
early waves feel easy to push and late ones don't. At about 90 s a wave with its break, wave 10 is 15 minutes in and
wave 20 is 30.

**Deep starts need one rule (proposed).** Paid by depth, starting at wave 16 and cashing out after one wave would earn
about 430 marks a minute with almost nothing at risk, against 170 for a full run from wave 1 to 16. So **n counts waves cleared in this run**, not depth;
the stakes you start with count in full. The pledge's guarantees and the material odds below count the same way. The modifiers a deep start carries are rolled for you and shown before you enter.

## Rewards
Settled by the owner (22 Dec 2026): the relics, the pledge with a marks shop behind it, the first four materials and
Blightsalt being drop-only. Numbers and prices are proposed.

**The pledge: you decide what you win.** Before entering you name a weapon type, a weapon family, an armor core or a
board. Every gear item in the pot is that kind (`BuildTargets` themes already cover these). One item joins the pot every 5
waves, shown on the HUD and at each break, and the depth guarantees its quality; its grade follows the mode (GDD 10):

| Waves cleared | The item is at least |
|---|---|
| 5 | Rare |
| 10 | Epic |
| 15 | Epic, and you choose its perk |
| 20 and every 5 after | Legendary, and you choose its perk |

**Wager relics: a burden turned on your enemies.** Slot-2 relics (GDD 06), each a `BuildEvents` rule. Clear 5 waves
carrying a modifier and cash out, and its relic can be bought with Wagermarks. No luck involved.

| Relic | Unlocked by | Effect |
|---|---|---|
| **Bottled Storm** | Storm chaser | every 10th hit releases a small tornado that hunts enemies |
| **Second Shadow** | Your shadow | a shadow repeats your charged attack 3 s later |
| **Stolen Crown** | The crown | killing an Elite crowns you: half damage taken for 8 s |
| **Soul Leash** | Stray souls | a kill frees a soul that strikes the next enemy |
| **Echo Debt** | Echoed pain | your crits land again 3 s later at half strength |
| **Countdown Heart** | Borrowed time | kill 5 enemies within 10 s and the last one explodes |

**Materials found only here.**

| Material | Does | Rarity |
|---|---|---|
| **Blightsalt** (owner's idea) | clears an item's corruption mark (`GearItem.warped`) so it can be corrupted again; it keeps what the last roll did | very rare, **never sold** |
| **Mastery Etching** | gives a weapon its second mastery slot (otherwise a 12% roll on Epic or better drops) | very rare |
| **Perk Imprint** | moves a perk to another item of the same family and destroys the first | rare |
| **Cold Slag** | resets an item's reroll price (it climbs to 5x) | uncommon |

- The odds of a very rare or rare material, per wave cleared: 2% on waves 10-19, 4% on 20-29, 6% from 30. That is about 1 run in 5 that
  reaches wave 20 and 1 in 2 that reaches wave 30. It sits in the pot in plain sight and is lost with it.
- **Kept for later:** Ascent Core (an item up one grade, to the mode's best), Binding Thread (protects one perk or affix
  during a corruption), Socket Drill (+1 chip slot, up to 5). No extra Masterwork levels: raw stats would make this mode mandatory.
- **Watch when full corruption is built** (GDD 11: ascend 20%, shatter 10%). With unlimited Blightsalt an item would ascend before
  it shatters two times in three, so its odds are part of that balance pass.

**The marks shop** (the fallback after bad luck): the relics you unlocked, a chest of a family you pick, Cold Slag, the
**Loaded Die** (one reroll of the three offers per run), and looks (tornado, shadow and crown effects for your creature). A
camp trophy shows your best wave. Price anchor: a relic costs about 6,000 marks, one wave 20 run or five wave 10 runs on Normal.

**Maybe:** a pledge streak (three cash-outs in a row at wave 10 or deeper make the next item better; dying resets it).

## What exists and what is new
| Reuse | New |
|---|---|
| Sealed waves, spawn styles, reinforcements (`AmbushRoom`) | A run controller: today a room takes its whole wave list up front |
| Recipes and budgets for all four regions (`Encounter`) | Waves built one at a time, scaled by n (budgets have three entries, so Nightmare uses Very Hard's) |
| The hazard sets (`FloorHazard`, `LaserHazard`, `SunHazard`, `MoonHazard`, `StarHazard`) | Swapping layouts and themes mid-run |
| Several curses and pack traits (`Distortion`) | Modifiers added mid-run, with ranks (a distortion is fixed before you enter) |
| Effects no disk clears (`StatusEffects.lasting`) | Stacks, and a cleanse inside the arena |
| | The offer screen, the pot and its save fields, Wagermarks, the vendor |

## Build order
1. **The gamble** (built, step 397; waiting for the owner's playtest). One arena, endless waves, the pot, cash out or lose it, about 6 modifiers. **The owner playtests this
   before anything else is added:** if the push-or-stop choice isn't tense here, more content won't fix it.
2. Hazard layouts per wave and arena themes every 5.
3. Milestone fights and the full modifier pool.
4. The vendor, rewards and deep starts.
5. Balance, sound, polish.

## Open
- Shop prices, and which best wave each relic asks for.
- Who keeps the table in the camp.
