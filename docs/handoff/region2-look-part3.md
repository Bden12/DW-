# Handoff: Region 2 look, part 3 (after steps 180, 188, 191)
Branch: claude/wonderful-maxwell-bf9mxb (pushed: yes; all merged)   Base: main @ the Step 191 merge
Model/effort suggested: big, because the Stilthome huts are Blender model work and the mist needs judging by eye.
## Done (verified)
- Step 180: toxic ponds, rot vat, fungus-cap pads, wet ground, root floors and walls (unit tests 1065 + region gloamfen 22 PASS, smoke 20 PASS)
- Step 188: Hollow dressing (glowcaps, roots, stumps, hanging roots, shelf fungi, low on camera-side walls), Matriarch lily islands (unit 1072, `--region gloamfen --at dungeon` 20 PASS; one earlier run stalled on a loot pickup, a bot flake). Bench hollow 1,083 draws / 716k tris
- Step 191: Hollow fog tint, colour only (unit 1073)
- Sources and the full list: docs/PLAN-region2.md "Region 2 look overhaul (step 180)" and the Built notes under it
## Not done (the "Next" list in that section)
- Stilthome: thatch roofs (reed-thatch hipped roof), rope walkway between two huts, nets, broken boardwalk ends - `tools/blender/build_field_props.py` `stilt_hut()` (budget 900/1000 tris in `test_region_look.gd`), placement `GloamfenField._stilts()`
- Mist cards over the Gloam Mere and the Lilyreach: static, depth-faded, no motion ghosting (no volumetric fog); keep the boardwalk height and the paths clear (PLAN-region2 "Gloamfen look" research row "Fog use")
- Tanglewood root walls ("o" cells, `FenWall`, `GloamfenField` ~line 373): mangrove root shapes instead of plain walls; collision unchanged
## Decisions already made (don't reopen)
- Lighting is approved: change fog colour, albedo, dressing, emission (< 1.4) only. Hollow fog = olive-grey, never green
- Every change to a shared shader or the dressing sits behind a theme key / uniform that defaults to the old look; the Spire's seeded dressing must stay identical (check: counts, lights, sum of prop points)
- Visible toxic liquid always covers the hurt rect; the red warn line sits on the hurt rect's edge
- Props on the camera-facing (south) side stay low
## Next
1. Stilthome hut model pass (render `screenshot_field gf_stilthome`)  2. mist cards (`gf_mere`, `gf_lily`)  3. Tanglewood roots (`gf_tangle`)
## Start with
Skills: lean-session, session-sync, creature-model (Blender), field-area. Renders: `tools/sh/render.sh screenshot_field <gf_view>`, `screenshot_hollow` for the dungeon. Check: unit tests, `--region gloamfen` once at the end, bench `gloamfen`.
