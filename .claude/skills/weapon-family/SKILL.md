---
name: weapon-family
description: Add or rework an EvoShard weapon family: combo swings, finisher, held wind-up and charged blow timed to its weight, weapon model, tiers and data, filmstrip/sheet checks. Use for any new weapon family or type, or to change how a family moves or looks.
---

# Weapon families

Rules: `docs/art/README.md` §7 Weapon move sets and Weapon models; weapon data in GDD 04.

## Checklist
0. **Component (step 78):** every family needs an entry in `SliceContent.FAMILY_COMPONENT` (its upgrade part, e.g. "Blade Fragments"); `test_dismantle` fails if one is missing or two families share a name.
1. **Data:** the family in `SliceContent.weapon` and `SliceContent.FAMILIES` (`scripts/content/slice_content.gd`), using `WeaponDef`, with its type and a mythic name (GDD 11). Grades Alpha→Omega come from `Tuning` (attack, tech gate); nothing per grade to add. Each type has its hit shape (GDD 04, How each type hits): Pierce sets `line_width`, Crush `impact_radius`, Blast `blast_radius` (and `lob`), guns `ranged`. A new **type** also needs its Prime effects (`PrimeUpgrade.effect_texts`, `PlayerController._prime_melee`), a relic, and a hit sound (`PlayerController.hit_sound`).
2. **Moves:** `MoveSets.FAMILIES[family] = {combo, finisher, windup, charge}`, or `shot` for guns and `dual` for a weapon in each hand (blades, fists) (`scripts/visuals/move_sets.gd`).
   - Held in both hands? Add a `ModelLibrary.TWO_HAND_GRIP` row (off-hand segment on the weapon, swing budget); the off hand finds the grip by itself, so don't key `off` for it (art README §7, Two-handed weapons).
   - Each action needs `KEYS` (with a family prefix), `CONTACT` and `TIME` [min, max].
   - Held wind-ups go in `HOLDS`, and the charged release's length in `CHARGE_TIME`.
3. **Timing is the feel:**
   - **Light** weapons snap: short anticipation, contact at about 30% of a 0.22–0.3 s swing.
   - **Heavy** weapons load up: long, deep anticipation, contact at 42–46% of a 0.55–0.85 s swing, a big squash and a long recovery.
   - The combo alternates sides (forehand, backhand) and ends in a finisher.
   - Hold → held wind-up (trembling) → release.
   - **Path (step 394):** contact is straight ahead at speed ("in" to it, "out" past it), blade level (`blade` = `arm` + `lean`), `edge` rolled so the edge leads; art README §7 Swing paths. Check with `$GODOT --headless --path . --script res://tools/swing_trace.gd -- t.json pyrefang "<Family>"` then `python3 tools/swing_plot.py t.json t.png`; add a thrust to `STRAIGHT` (a weapon planted foot first: `PLANTED`) in `test_swing_paths.gd`.
4. **Model** (step 64: Blender, like props): add `def <family_slug>(w)` to `tools/blender/build_weapons.py` and to `BUILDERS`
   (id = family lower-cased, `-` and spaces to `_`: `double_head_axe`), then
   `$BPY tools/blender/build_weapons.py <id>` (prints triangles, fails over `BUDGET`), `tools/sh/import.sh`.
   - Primitives: `blade(stations, section)` (sections `fuller` `spine` `lens` `ridge`; `S(z, hw, t, cx, cy, hl, fd, fw)`),
     `plate(outline, t, plane, k=per-vertex bevel)`, `lathe(profile, at, d, twist)`, `tube(path, radii)`, `ball`, `gem`, `spike`,
     `placed(matrix, fn)` for repeats (flanges, links), `grip_wrap`; plus `box`/`cyl`/`ring` from `build_props`.
   - Slots: `metal edge dark grip cloth glow bone`; `dark` takes the grade's trim, `glow` only for aether.
   - Give it **one silhouette hook** that shows in the plan view (the game camera is steep), three values (edge, steel, dark/leather), keep the family's reach (tests pin the size orderings).
   - Grip at the origin, −Z along the blade, +Y up at rest; fist weapons lie along −Y. Modelled for a 1.6 m creature (`WEAPON_SCALE` for bigger forms).
   - Ranged families whose round colour would tint the metal oddly get a `FAMILY_METAL`.
   - **Grades (step 138):** give the family a trim ladder in `ModelLibrary.FAMILY_GRADE_TRIM` (6 colours, Alpha → Zeta; no saturated red) and a `t_<id>(w)` in `TIERS` with one part per `with w.tier(n):` (1 Beta grip bands, 2 Gamma bright collar, 3 Delta studs, 4 Epsilon dark plate/inlay, 5 Zeta spurs, 6 Omega glow lines), all within the family's reach. Check with `GRADES=1 PANEL_SCALE=2 tools/sh/render.sh weapon_sheet out.png <family>`.
   - **A model at every grade (steps 625-635, all 23 done; a new family needs all seven; owner: every family, Alpha stays as it is; `twinblades` / `t_twinblades` are the template):**
     `with w.shape(g):` (0 Alpha ... 6 Omega alone; `w.shape(a, b)` a range) round what differs; the grip and what is common stay outside.
     Move today's builder into `shape(0)` untouched. In `t_<id>`, tiers 1-2 can stay shared on a shared grip; the parts of later grades are
     refitted per shape (a tier no grade of that shape shows is an error). `arc_blade` makes hooked, waved or bowed blades, `_mirror` its
     other side, `_barb` thorns and feathers, `_on_line` an inlay that follows one;
     `_slab` flat plates and fins, `_moon` crescents, `_pair` both sides at once, `_bar`/`_hoop`/`_fins` gun parts, `_coil` threads. Flat work is turned with
     `with w.side():` (upright: axes, hammers), `w.lift(y)` (onto a barrel line; forgotten, a fin floats at grip height) or `w.worn()` (down the arm). Alpha's reach to 5 mm at both ends; the budget is per
     grade shown. Add the family to `SHAPED` in `test_step20.gd`. Judge at play distance, all seven in one run (~20 s a picture, so in the background):
     `GRADES=1 DIST=play FORM=pyrefang WEAPON=<f>[,<f>] tools/sh/render.sh screenshot_field armory out.png` (saves `out_<f>_<grade>.png`) (`combat` often hides the blade behind the head). `ONLY=1,3` takes just those grades. Make outlines differ
     (hook, wave, hole, fork, wings), growing grander with the grade, not detail. Sketch all six as control points first, then one render.
     Check the README §7 list first: another family must not already have that idea at that grade (step 632: three forks at Zeta). A stepped outline (a bolt, an axe head) is a `plate`.
     From above a gun shows only what grows sideways (step 637); wide parts go forward of the off hand or on +x, away from the body.
   - Old primitive stand-ins in `ModelLibrary.weapon_shape` remain as the fallback for unknown families.
5. **Sound:** swings play `whoosh` / `whoosh_heavy` at the swing; hits pick `hit_slash` / `hit_blunt` / `hit_shot` by type (the `sfx` skill).
   - No recordings here? The forge can make them (`foley.owns` false): put the name in `HEARD` in `sfx_forge.py`, then check the share of energy under 150 Hz (step 528: a thump at full gain made a hit 90% bass; 0.4 was right).
6. **Check:**
   - A casting weapon (type Cast): `power_table.gd -- spells weapon=<Family>` against the same stage without it (target 60-80% for a form that isn't its own); `STAFF=plant tools/sh/render.sh screenshot_field staff out.png` for its moments in play. `WEAPON=Wand STAFF=volley` shows the wand's. A weapon that throws its blows without being a gun sets `ranged` and type Cast and keeps a `combo` (step 535: `PlayerController._throw_bolt`); check `ranged` uses in `tools/` too, they assume a gun. At the Skyreach the table's enemy blocks shots, so read another stage. A new family also needs a row in `Tuning.FAMILY_STATUS`.
   - `tools/sh/render.sh anim_sheet /tmp/a moves <family>`: top row the combo at real pace, bottom the held charge and release.
   - In the game: `WEAPON=<family> [FORM=magmaul] tools/sh/render.sh screenshot_field combat /tmp/c.png` (the frame of a hit at the game camera; ranged families fire from 6 m). The faint feathered sector is the swing arc (`_show_arc`, art README §7) and red stripes are enemy telegraphs, not the weapon.
   - `python3 tools/impact_clip.py <out> <family>`: the combo and charged blow hitting a body beside the same swings missing, at the real pace (what `BlowFeel.BITE` does; step 618). A new melee family needs a `BITE` row (light 20-35 ms, others 70-120; `test_step627` fails without it) and a row in GDD 03's table. About a minute a family.
   - `tools/sh/render.sh weapon_sheet /tmp/w.png [family ...]`: side, top and in hand (all families, or just the ones named; wraps 6 to a band; `PANEL_SCALE=2` for big panels to judge a model).
   - Look at both, then run the unit tests (move sets and weapon models are tested in `tests/unit/test_step20.gd`; add the family to its MELEE/GUNS lists; the type traits and grades are in `test_step27.gd`).
   - Tests run on the first frame (`tests/run_tests.gd`), so a test can add nodes under `TestCase.tree.root` to check hits in a scene.
7. Update the art README tables, regenerate `docs/art/anim/moves_<family>.png` and `docs/art/weapons.png`, and ship (`verify-and-ship`).
8. A gun family's round (SHOT and BLAST families) is its own look in `RoundFx.LOOKS` (`scripts/visuals/round_fx.gd`), attached in the player's shot loop (`player_controller.gd`); add the family there and view it with `GUN_ROUNDS=<family> tools/sh/render.sh screenshot_field combat out.png`.
