# Handoff: the Knellborn's second floors, row K2 next
Branch: a new `claude/<topic>` from main (step 427, row K1, is merged)
Model/effort suggested: big, because each floor is a new boss, three new puzzles and a look of its own
## Done (verified)
- Row K1: the shared kit, the Sunken Belfry, Tolmarrow - unit 2011 tests, 0 failures; `--split` all PASS; `--region saltmere --at below` 11 PASS; `--region gloamfen` 22 PASS
## Not done / rough
- K2 Wether Barrow + Bellwether, K3 Strike Floor + Klaxon, K4 Nadir + Vesper + The Whole Bell, K5 the Knellborn in other modes (`docs/PLAN-knellborn.md`)
- Echoes ("they ring back") are unit-tested with stand-ins only: no second Knellborn exists yet - `Knellborn.signature`
- The bot can't be knocked out, so nobody has yet died on the floor or timed it as a person; rank times are provisional - `Records.TIMES`
## Decisions already made (don't reopen)
- Tolmarrow's difficulty is fine (owner): aim the other three at its numbers (GDD 18: big blows about half of max HP on Hard, a fight of about two minutes)
- The bell sounds need no listening pass for now (owner)
- One floor per shipped step, never half a floor - the owner asked for the most care
- Plain runs only (no Distorted, no Overload) until K5; gate on `dungeon.mode`; mode unlocks and story stay on the upper boss
- `RegionDef.lower`, never in `dungeons` - doors, seals and Overload list those
- No Starhook or Sunlens needed on floors 1-3 - an old save may be on Hard without them
- K5 is one row each in `FaultWardens.DATA`, its `hp` share measured with `tools/fault_ceiling.gd`
- K4: the Citadel's phase 3 breaks its floor; check that it mends before placing the stair (`UnderTrip.STAIR_AT`)
## Next
1. K2: `monsters_knell.py` gets the ram, then `bellwether.gd` (model `tolmarrow.gd`)  2. the Barrow (model `sunken_belfry.gd`), its three puzzles, `gloamfen().lower`
## Start with
Skills: lean-session, session-sync, dungeon ("Second floors"), creature-model. Check needed: `--region gloamfen --at below`, plus what `scope.py` names.
