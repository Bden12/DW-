# 23 · The Long Wager (design, step 393; first playable, step 397; rewards, step 736)

An endless arena where every wave you clear raises a pot, and every wave you start risks all of it. After each
wave you see three modifiers: take one and push on, or cash out. Standalone: it shares nothing with the Aether
Faults (GDD 11), has no timer to beat and no ranked board.

**Status of each part:** *settled* = the owner's call. *Proposed* = a default nobody has objected to yet; every
number here is proposed until the balance pass.

## Built so far (step 397: build order 1; step 736: the rewards)
**In the game:** a gold table on the camp's north terrace (step 417), one arena (30 x 30 m, four geyser vents),
endless waves drawn from every region's `Encounter` recipes, the pot, cash out or lose it, and six modifiers: Rolling
tide, The crown, Weakening kills, Pickpocket, Storm chaser, Your shadow. Everything marked *proposed* in
[The loop](#the-loop) is built that way. What it pays is in [Rewards](#rewards).

**How it behaves where the design was silent:**
- At a break a table rises in the middle; you walk to it and choose, so a stray key can't pick for you. There is no time limit.
- Falling during a break pays the pot, as cashing out would.
- A pot left at a break (quit, or a crash) is paid the next time the save loads.
- Weakening stacks reset with each wave. Your shadow starts over after it touches you.
- A modifier's hit never kills you from above 15% HP; below that it can, and enemies always can.
- With only six modifiers, every wave after the seventh ranks one up.

**Not in yet:** new hazard layouts and themes, milestone fights, hazards that rest less after 90 s, one-shots, the
other modifiers, deep starts, balance against real builds.

**Code:** `scripts/wager/` (`WagerRun` the rules, `WagerWaves` the bodies, `WagerArena` the place, `WagerMods` the list,
one `WagerEffect` per modifier; `WagerSpoils`, `WagerPrize` and `WagerRelics` the rewards); numbers in `Tuning` under "The Long Wager"; hooks in `test_arena.gd` (`enter_wager`,
`cash_out_wager`, `_fall_in_wager`). Checks: `tests/unit/test_step397.gd`, `test_step736.gd`, and `tools/wager_check.gd` plays a whole run.

## Settled (owner, 22 Dec 2026)
- **Standalone.** Not tied to Aether Faults, their keys or their ladder.
- **Unlock:** the first Zenith Sovereign kill (any mode). Harder modes pay more.
- **All or nothing:** die and the whole pot is lost. XP is kept, and so is your best-wave record.
- **Its own currency:** Wagermarks.
- **Deep starts:** veterans may start at up to half their best wave, with an empty pot.
- **The arena switches** and has all kinds of floor hazards and traps.
- **After each wave, one pick from three random modifiers.** Every modifier is a **burden**: no boons, no deals.
- **The pot also holds gear you can see** (1 Jan 2027, replacing one item every 5 waves): one piece of a family you name, growing with the waves, lost with the rest.
- **Rewards:** that prize, one relic a run won from the pot, and a cup in camp; materials wait ([Rewards](#rewards)). No plain stat rewards, so the mode is never mandatory.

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
the stakes you start with count in full. The prize's ladder and the relic's waves count the same way. The modifiers a deep start carries are rolled for you and shown before you enter.

## Rewards
Chosen by the owner on 1 Jan 2027, after a studio review, and built in step 736. They replace the first plan (an item every 5 waves, eight
kinds of reward). Numbers are `Tuning.WAGER_PRIZE_WAVES`, `WAGER_RELIC_*` and `RELIC_*`; no marks income has been measured in real play yet.

**The prize: one piece that grows.** Before entering you name a gear family (any weapon family, or armor of your element;
`WagerPrize`). One piece of it joins the pot, and **the same piece** gets better as you go deeper:

| Mode | Joins as Rare | Epic | You choose its perk | Legendary |
|---|---|---|---|---|
| Normal, Hard | wave 10 | 15 | 20 | 25 |
| Very Hard, Nightmare | wave 5 | 10 | 15 | 20 |

It never becomes Mythic. Its grade is the best you can use, **capped by the run's own mode** (`MODE_TOP_GRADE`), so a safe Normal run never
pays Nightmare's gear. It turns over the table at each break, and the HUD and the break page say what comes next. Falling during a wave loses it with the pot.

**One relic a run, won from the pot.** You name one before entering (or none). Each is a burden turned on your enemies, and that burden is
always among the offers until you take it. Carry it for 5 waves and the relic joins the pot, from wave 10 on. Cash out and it is yours. Fall, and
from then on the camp's table sells it for 6,000 marks (`PlayerProgress.wager_seen`). One a run because six slots end up holding nearly every burden.

| Relic (slot 2) | Won under | Effect |
|---|---|---|
| **Second Shadow** | Your shadow | a charged blow (or a staff's charged spell) leaves your shadow where you stood; 3 s later it strikes all round it with 75% of a charged blow. Once every 5 s |
| **Bottled Storm** | Storm chaser | a finisher or a charged blow throws out a small storm that comes back to you through your enemies and keeps to your side: 9 s, one every 4 s, two at most. Where two meet they burst |
| **Stolen Crown** | The crown | the death of an Elite or a boss, a boss toppling or a counterburst (three parries in a row) crowns you: 30% less damage for 12 s. A blow you don't guard knocks it off. A counterburst never renews a crown you wear |

Their blows use your weapon, element and crits, and set nothing else off (`WagerRelics.strike`). Yours are blue (the storms banded in gold) and have no red
ring, so they can't be taken for the burdens that hunt you.

**The cup** beside the camp's table shows your best wave and its mode: bronze at wave 5, silver 10, gold 20, aether 30.

**Cut:** Echo Debt (the Echoing perk already does it) and the pledge streak (losing three runs of progress to one fall).
**Held for later:** the four materials (Mastery Etching, Perk Imprint, Cold Slag, and Blightsalt, which needs a new job: a corruption mark now blocks
only the Stir), a family chest, the Loaded Die, looks, Soul Leash and Countdown Heart (their burdens aren't built).
**Ideas for later:** the Ante (risk your own weapon for a second mastery slot); the grudge piece (a lost prize waits one run for you).
**Waiting for real wave times:** harder modes should pay clearly more a minute; `WAGER_MODE_PAY` is unchanged.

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
4. ~~Rewards~~ (built, step 736, ahead of 2 and 3 at the owner's word); deep starts.
5. Balance, sound, polish.

## Open
- Whether the prize pulls a player from wave 9 to 10 and 14 to 15, and whether losing a Legendary thrills or only annoys (the owner's playtest).
- Who keeps the table in the camp.
