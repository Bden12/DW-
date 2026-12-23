# Handoff: the Knellborn, row K5 next
Branch: a new `claude/<topic>` from main (steps 427, 434, 438 and 445, rows K1 to K4, are merged)
Model/effort suggested: medium: no new boss or floor, but it touches Faults, Distorted runs and Overload
## Done (verified)
- K1: the shared kit, the Sunken Belfry, Tolmarrow. K2: the Wether Barrow, Bellwether. K3: the Strike Floor, Klaxon. K4: the Nadir, Vesper, The Whole Bell. Checks and numbers: the plan's rows, GDD 09 "Second floors", GDD 18
## Not done / rough
- K5 the Knellborn in other modes (`docs/PLAN-knellborn.md`)
- Nobody has played the Barrow, the Strike Floor or the Nadir as a person. Best guesses: how hard the flock is to herd, the lanterns' glow (`GraveLanterns.GLOW`), how long the Test Circuit takes to read, the Hammer Line's
  three tempos (`HammerLine.STRETCHES`), how busy Klaxon's phase 3 is (`Tuning.KB_METRONOME`), how long the bridge's glass stays lit (`UnseenBridge.GLOW`), whether "folded" is understood, the Eclipse Walk's grace
  (`EclipseWalk.GRACE`), and how dark Lights Out is (`Tuning.DISTORT_DARK_LIGHT`, shared with the Distorted "dark" rule)
- Fight lengths at 1500 damage a second: Bellwether 172 s, Klaxon 195 s, Vesper 211 s: each is met later and at a higher level, so left as they are
- Rank times are provisional (`Records.TIMES`); the floors' sounds are existing ones at other pitches (no sound pass, owner)
- A boss that dies by the portal's spot (south of the middle) drops loot in its way: walking over it takes you home at once, loot swept up. Same as every dungeon; the bot accepts it
## Decisions already made (don't reopen)
- Tolmarrow's difficulty is fine (owner): aim at its numbers (GDD 18: big blows about half of max HP on Hard, a fight of about two minutes)
- The bell sounds need no listening pass for now (owner)
- Plain runs only (no Distorted, no Overload) until K5; gate on `dungeon.mode`; mode unlocks and story stay on the upper boss
- `RegionDef.lower`, never in `dungeons` - doors, seals and Overload list those
- K5 is one row each in `FaultWardens.DATA`, its `hp` share measured with `tools/fault_ceiling.gd`
- The Whole Bell is a goal's relic (`whole_bell`), given by `UnderTrip._pay` with the fourth kill: a Knellborn killed as a Fault Warden must decide whether it counts
## Next
1. K5: the four as Fault Wardens  2. Distorted and Overload runs of the floors (`UnderTrip.below` refuses them today)
## Start with
Skills: lean-session, session-sync, dungeon ("Second floors"), balance-pass. Check needed: what `scope.py` names.
Prompt: "Build plan row K5: the Knellborn in other modes. Read docs/handoff/knellborn.md first. Take the next free step number from tools/sh/branches.sh; name the plan row."
