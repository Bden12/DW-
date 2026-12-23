# Handoff: the Knellborn's second floors, row K3 next
Branch: a new `claude/<topic>` from main (steps 427 and 434, rows K1 and K2, are merged)
Model/effort suggested: big, because each floor is a new boss, three new puzzles and a look of its own
## Done (verified)
- K1: the shared kit, the Sunken Belfry, Tolmarrow. K2: the Wether Barrow, Bellwether - unit 2039 tests, 0 failures; `--split` and `--region gloamfen` all PASS; `--at below` 11 PASS on both floors; hitbox audit 0 flagged
## Not done / rough
- K3 Strike Floor + Klaxon, K4 Nadir + Vesper + The Whole Bell, K5 the Knellborn in other modes (`docs/PLAN-knellborn.md`)
- Nobody has played the Barrow as a person: how hard the flock is to herd, how long the lanterns' slabs should glow (`GraveLanterns.GLOW`), and Bellwether's flock lanes are best guesses
- The flock crossing marks its second wave while the first still runs over that ground: watch in a playtest whether that misleads (`Bellwether._flock`, `FLOCK_BETWEEN`)
- Rank times are provisional (`Records.TIMES`); the Barrow's sounds are existing ones at other pitches (no sound pass, owner)
- A boss that dies by the portal's spot (south of the middle) drops loot in its way: walking over it takes you home at once, loot swept up. Same as every dungeon; the bot now accepts it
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
1. K3: the Strike Floor's map tool and three puzzles with unit tests (model `wether_barrow.gd`)  2. `klaxon.gd` (model `bellwether.gd`), its signature in `Knellborn.signature` and a clip for it in Tolmarrow and Bellwether
3. the scorpion in `monsters_knell.py`  4. dressing, renders, audits, bot
## Start with
Skills: lean-session, session-sync, dungeon ("Second floors"), creature-model. Check needed: `--region aetherworks --at below`, plus what `scope.py` names.
Prompt: "Build the next Knellborn second floor (plan row K3: the Strike Floor and Klaxon). Read docs/handoff/knellborn.md first, then use the dungeon skill. Take the next free step number from tools/sh/branches.sh; name the plan row."
