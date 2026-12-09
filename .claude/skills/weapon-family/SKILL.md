---
name: weapon-family
description: Add or rework a ShardFall weapon family - its combo swings, finisher, held wind-up and charged blow timed to its weight, its weapon model, tiers and data, and filmstrip/sheet checks. Use for any new weapon family or weapon type, or to change how a family moves or looks.
---

# Weapon families

Rules: `docs/art/README.md` §7 Weapon move sets and Weapon models; weapon data in GDD 04.

## Checklist
1. **Data:** the family and its tiers (Alpha→Gamma in the slice) in `scripts/content/slice_content.gd`, using `WeaponDef`, with its type (Slash, Blunt, Shot, …) and the tech-level gates. Super-rare variants and relics as needed.
2. **Moves:** `MoveSets.FAMILIES[family] = {combo, finisher, windup, charge}`, or `shot` for guns and `dual` for a blade in each hand (`scripts/visuals/move_sets.gd`).
   - Each action needs `KEYS` (with a family prefix), `CONTACT` and `TIME` [min, max].
   - Held wind-ups go in `HOLDS`, and the charged release's length in `CHARGE_TIME`.
3. **Timing is the feel:**
   - **Light** weapons snap: short anticipation, contact at about 30% of a 0.22–0.3 s swing.
   - **Heavy** weapons load up: long, deep anticipation, contact at 42–46% of a 0.55–0.85 s swing, a big squash and a long recovery.
   - The combo alternates sides (forehand, backhand) and ends in a finisher.
   - Hold → held wind-up (trembling) → release.
4. **Model:** `ModelLibrary.weapon_shape` gets the family's own silhouette, readable from the game camera.
   - Swords lie flat across; axe blades stand off the haft.
   - Give it its own metal tint and darker guards, sockets and barrels.
   - It is modelled for a 1.6 m creature (`WEAPON_SCALE` for bigger forms).
   - Grip along −Z from `hand_r` (`hand_l` for dual).
5. **Sound:** swings play `whoosh` / `whoosh_heavy` at the swing; hits pick `hit_slash` / `hit_blunt` / `hit_shot` by type (the `sfx` skill).
6. **Check:**
   - `tools/sh/render.sh anim_sheet /tmp/a moves <family>`: top row the combo at real pace, bottom the held charge and release.
   - `tools/sh/render.sh weapon_sheet /tmp/w.png`: every family side, top and in hand.
   - Look at both, then run the unit tests (move sets and weapon models are tested in `tests/unit/test_step20.gd`).
7. Update the art README tables, regenerate `docs/art/anim/moves_<family>.png` and `docs/art/weapons.png`, and ship (`verify-and-ship`).
