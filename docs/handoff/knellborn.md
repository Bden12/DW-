# Handoff: the Knellborn's second floors, row K4 next
Branch: a new `claude/<topic>` from main (steps 427, 434 and 438, rows K1 to K3, are merged)
Model/effort suggested: big, because the last floor is a new boss, three new puzzles, a look of its own and The Whole Bell
## Done (verified)
- K1: the shared kit, the Sunken Belfry, Tolmarrow. K2: the Wether Barrow, Bellwether. K3: the Strike Floor, Klaxon - unit 2096 tests, 0 failures; `--split` all PASS; `--at below` 11 PASS on all three floors; hitbox audit 0 flagged
## Not done / rough
- K4 Nadir + Vesper + The Whole Bell, K5 the Knellborn in other modes (`docs/PLAN-knellborn.md`)
- Nobody has played the Barrow or the Strike Floor as a person. Best guesses: how hard the flock is to herd, the lanterns' glow (`GraveLanterns.GLOW`), how long the Test Circuit takes to read, the Hammer Line's
  three tempos (`HammerLine.STRETCHES`), and how busy Klaxon's phase 3 is with the beat under everything (`Tuning.KB_METRONOME`)
- Klaxon is about a seventh longer to kill than Bellwether at the same damage (195 s against 172 s at 1500 a second): it is met later, so left as it is
- Rank times are provisional (`Records.TIMES`); both floors' sounds are existing ones at other pitches (no sound pass, owner)
- A boss that dies by the portal's spot (south of the middle) drops loot in its way: walking over it takes you home at once, loot swept up. Same as every dungeon; the bot accepts it
## Decisions already made (don't reopen)
- Tolmarrow's difficulty is fine (owner): aim at its numbers (GDD 18: big blows about half of max HP on Hard, a fight of about two minutes)
- The bell sounds need no listening pass for now (owner)
- One floor per shipped step, never half a floor - the owner asked for the most care
- Plain runs only (no Distorted, no Overload) until K5; gate on `dungeon.mode`; mode unlocks and story stay on the upper boss
- `RegionDef.lower`, never in `dungeons` - doors, seals and Overload list those
- No Starhook or Sunlens needed on floors 1-3 - an old save may be on Hard without them
- K5 is one row each in `FaultWardens.DATA`, its `hp` share measured with `tools/fault_ceiling.gd`
- K4: the Citadel's phase 3 breaks its floor; check that it mends before placing the stair (`UnderTrip.STAIR_AT`)
## Next
1. K4: the Nadir's map tool and three puzzles with unit tests (model `strike_floor.gd`)  2. `vesper.gd` (model `klaxon.gd`), its signature in `Knellborn.signature` and a clip for it in Tolmarrow, Bellwether and Klaxon
   (`test_klaxon.gd` `test_all_six_echoes_are_real` grows to twelve)
3. the model in `monsters_knell.py` (build one part list first: print each part's triangles before trimming)  4. The Whole Bell  5. dressing, renders, audits, bot
## Start with
Skills: lean-session, session-sync, dungeon ("Second floors"), creature-model. Check needed: `--region skyreach --at below`, plus what `scope.py` names.
Prompt: "Build the next Knellborn second floor (plan row K4: the Nadir, Vesper and The Whole Bell). Read docs/handoff/knellborn.md first, then use the dungeon skill. Take the next free step number from tools/sh/branches.sh; name the plan row."
