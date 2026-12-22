# 23 · The Long Wager (design, step 393; not built)

An endless arena where every wave you clear raises a pot, and every wave you start risks all of it. After each
wave you see three modifiers: take one and push on, or cash out. Standalone: it shares nothing with the Aether
Faults (GDD 11), has no timer to beat and no ranked board.

**Status of each part:** *settled* = the owner's call. *Proposed* = a default nobody has objected to yet; every
number here is proposed until the balance pass. The modifier list and the reward list are still to be designed.

## Settled (owner, 22 Dec 2026)
- **Standalone.** Not tied to Aether Faults, their keys or their ladder.
- **Unlock:** the first Zenith Sovereign kill (any mode). Harder modes pay more.
- **All or nothing:** die and the whole pot is lost. XP is kept, and so is your best-wave record.
- **Its own currency:** Wagermarks.
- **Deep starts:** veterans may start at up to half their best wave, with an empty pot.
- **The arena switches** and has all kinds of floor hazards and traps.
- **After each wave, one pick from three random modifiers.**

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

- **Bodies:** early waves grow by enemy count, using the `Encounter` budgets. At most about 16 are alive at once (the
  `crowd` scenario is already over its draw-call budget, docs/perf); the rest arrive as reinforcements. Attack
  slots stay as they are, so a crowd means more to manage, not more hits at once.
- **Sustain:** a small heal at each break and about 5 disk uses per run, so disks can't carry an endless run.
- **Stalling:** after about 90 s in a wave the hazards rest less (never a shorter warning).

## Modifier rules (the list itself is next)
- **Three offers: one mild, one medium, one nasty**, each from a different family (as `Distortion.FAMILIES` does).
- Each has a **stake**: +10% / +20% / +30% pay on every later wave.
- They last the whole run. **Up to 6 different ones;** after that every offer ranks up one you already have. The list
  stays readable and still never ends.
- **Every curse brings its own cleanse into the arena.** No curse may switch off a build type (GDD 22).
- Every modifier has a cue that is not only a colour (GDD 16).

**First one, the owner's: Weakening kills.** Each kill leaves you dealing 10% less damage. Standing in a blue well
clears it, and the well moves after each use. Proposed limits: it stops at -50% (a 15-enemy wave would otherwise take
your damage to zero), and disks don't clear it.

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
the stakes you start with count in full. The modifiers a deep start carries are rolled for you and shown before you enter.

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
1. **The gamble.** One arena, endless waves, the pot, cash out or lose it, about 6 modifiers. **The owner playtests this
   before anything else is added:** if the push-or-stop choice isn't tense here, more content won't fix it.
2. Hazard layouts per wave and arena themes every 5.
3. Milestone fights and the full modifier pool.
4. The vendor, rewards and deep starts.
5. Balance, sound, polish.

## Open
- The modifier pool, by family and size.
- What Wagermarks buy, and what else can be in the pot.
- Where the device stands in the camp, and who keeps it.
