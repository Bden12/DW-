# Weapon impact: hits you can feel (plan for the week from 30 Dec 2026)

**Status: A1 (step 613) and the A2 pilot (step 618, section 7) are built. The owner saw the clips and likes them (30 Dec 2026: "those weapon impacts look good") and chose to go on without playing a build first. A3 (step 627, section 8) is built too; A6 is next.** The owner approved this plan on 30 Dec 2026.
Facts are from the code at a4d298b (step 610), read by the `combat-director` and the `art-director` separately; nothing was rendered for the review.

Owner: "It needs to have like some kind of proper impact in whenever you swing the weapon. Right now, the weapon seems to just swing through the body rather than
create any kind of real impact or effect, and that's not that cool."

**The aim: with the sound off, you can tell a hit from a miss and a hammer from a claw, without the game stuttering.**

## 1. The owner's calls
| Question | Decided |
|---|---|
| How strong | **Scaled by weapon.** Light stays fast and crisp, axes and hammers bite, finishers are biggest |
| Pushing | **Finishers, charged blows and heavy weapons** shove regular enemies. Light hits only rock them. Bosses never move |
| This week | This plan, and the enemy joints ([PLAN-enemy-joints.md](PLAN-enemy-joints.md)). Added the same day: cheaper sun shadows, then richer environments ([ROADMAP](ROADMAP.md) "Open now"). Not a playtest-fix round, Steam or new content |

## 2. What was wrong (before step 613)
| Problem | Where |
|---|---|
| The swing is the same on a hit and a miss | `PlayerController.swing`, `MoveSets.KEYS` |
| Sparks started 0.35 m from the body's centre and flew inward | `weapon_strike`, `ImpactFx` (**fixed, A1**) |
| One flinch and one shake for every weapon, and no flinch at all while an enemy attacks, is stunned or was parried | `Combatant.receive`, `CreatureModel.trigger` |
| No melee weapon pushes; the Handcannon does (0.5 m) | `WeaponDef.knockback`, `Enemy.knock` |
| The trail is a flat fan shown at contact, not the blade's path; charged blows hit 60 degrees wider than drawn | `_show_arc` |
| Same sparks for every weapon and body; most kinds, robots included, count as flesh | `ImpactFx`, `SfxHits.MATERIAL` |
| The heavy thump followed damage bonuses, not the blow; a light hit could cut a longer pause short | `weapon_strike`, `ImpactFeel.pause` (**fixed, A1**) |

## 3. How it is built (read before any row)
- **Hold the player's swing, not the whole game.** The whole-game pause was cut to 60% because it "read as stutter" (`Tuning.HITSTOP_SCALE`). Leave it as it is.
- **Player:** on a hit the model holds at the contact pose, then catches up during the follow-through. Blades drag, blunt weapons kick back, thrusts stick. A fading offset, not new
  keys. It never adds to `_action_len` or `_swing_cd`, and `trigger()` clears it, so the next press is never late.
- **Enemy:** a quick recoil on top of whatever pose it is in, away from the blow. **Never hold an enemy's own animation:** its timers run on, so its blow would land before you saw it.
- **Move the whole drawn model, legs too.** Moving only the hips would widen the leg gaps the joints plan is closing.
- **Never change:** damage, attack speed, combo timing, warnings, the parry window, `CONTACT`.
- **Weight** is `WeaponDef.weight()` (0 light, 1 medium, 2 heavy), read off the hit pause.
- **Not through `ImpactFeel.strike`:** its half-second gap would mute a Shatter that lands just after. `ImpactFeel.pause` is the shared clock.
- **Out of scope:** guns, wand bolts, stun chances.

## 4. The rows
| Row | What | Size | Needs |
|---|---|---|---|
| **A1, built (step 613)** | Sparks on the near surface, open on the held frame, flying back off the body, sized by weight; each burst is two draws. One pause clock: the one that ends last wins, 160 ms at most. The thump follows finishers and charged blows | S | - |
| **A2 Pilot, built (step 618)** | Player hold and enemy recoil on Longblade, Warhammer, Spear | M | `creature_model.gd` free |
| **Owner gate** | A Windows build and hit-against-miss clips | - | A2 |
| **A3, built (step 627)** | The approved feel on every melee family; charged at least as hard as the finisher | M | the gate (passed on the clips) |
| **A4** | Knockback and sliding corpses | M | A6 |
| **A5** | A trail along the blade's real path | M | A3 |
| **A6** | Spark shapes by weapon, on every material | M | A1 |

### The order
The week's order is the owner's (30 Dec 2026, [ROADMAP](ROADMAP.md) "This week"): weapon impact, sun shadows, enemy joints, richer environments. Here that means **A2, the owner gate, A3, A6, A4, A5**.
A4 to A6 can run beside the shadows or the joints. `creature_model.gd` is shared with the joints: **one session holds it at a time.**
The joints are all built (steps 610-620).

## 5. The prompts
Each is for a fresh session. Take the next free step number (`tools/sh/branches.sh`) and name the row in the claim.

### A2 Pilot: a swing that bites
```
Use lean-session and session-sync. Skills: weapon-family, creature-animation. Plan: docs/PLAN-weapon-impact.md, row A2 (read section 3 first). First check that no other branch holds scripts/visuals/creature_model.gd.
Only Longblade, Warhammer and Spear. 1) Player: on a hit, hold the model at the contact pose, then let it catch up inside the follow-through. The blade drags, the hammer kicks back 15-25 degrees, the spear sticks and pulls out. A miss looks as it does today. Swing length, cooldown and the next press don't change; trigger() clears the hold.
2) Enemy: a recoil away from the blow on top of any pose, about 0.10 / 0.18 / 0.28 m for light / medium / heavy, tiny on bosses, smaller while it strikes. It needs its own direction (trigger("hit") returns early during an enemy's move). Move the whole drawn model, not the hips. Never touch its state, timers or tells.
Done: strips of hit against miss for the three; a hit on an idle, a warning, a striking and a stunned enemy, tells still readable; unit tests that length, cooldown and CONTACT are unchanged and a new press clears the hold; test_swing_paths; hitbox_audit prints 0 flagged. Then a Windows build for the owner: Warhammer on a pack (weight or stutter?), Longblade on a Rustcarapace, parry then punish. Stop there; A3 waits for their answer.
```

### A3 Every melee family
```
Use lean-session and session-sync. Skill: weapon-family. Plan: docs/PLAN-weapon-impact.md, row A3. Only after the owner has played A2; use what they said.
Take A2's hold and recoil to every melee family, by WeaponDef.weight(). Light weapons get almost no hold: Twinblades swing every 0.18 s. A charged blow lands at least as hard as the family's finisher (today a Warhammer's pauses 108 ms against 113-178). Raise heavy hitstop only if the owner found the pilot too light.
Done: strips for each family, the tests of A2 over all of them, a table of final milliseconds per family in GDD 03.
```

### A4 Knockback
```
Use lean-session and session-sync. Skills: weapon-family, test-scope. Plan: docs/PLAN-weapon-impact.md, row A4. Enemy.knock already pushes and skips bosses.
Heavy weapons' normal hits about 0.2 m. Finishers and charged blows 0.3 / 0.5 / 0.9 m for light / medium / heavy. Elites half, bosses none. Call it once per blow from swing() and the charged blow, never from weapon_strike or _melee_hits (echoes, quakes and waves would stack it). No push while an enemy is in its warning, its attack or an unfinished string. Killed enemies slide 0.5-1.5 m, except those that burst.
Done: unit tests (each weight, Elite, boss, mid-warning, once per blow, the next combo hit still reaches); tools/parry_audit.gd before and after; one bot run.
```

### A5 The blade's trail
```
Use lean-session and session-sync. Skill: weapon-family. Plan: docs/PLAN-weapon-impact.md, row A5.
A thin ribbon along the blade's real path from wind-up to contact (SwingPath, the weapon's "tip" meta), wider for heavy weapons, no glow, never red. The flat fan (_show_arc) becomes a faint rim at the true hit angle; a charged blow hits 60 degrees wider than it draws today.
Done: the ribbon against tools/swing_trace.gd; four enemies with red warnings on a phone-sized picture, every warning readable; draw calls in `crowd` no higher.
```

### A6 Sparks by weapon and material
```
Use lean-session and session-sync. Skills: weapon-family, sfx. Plan: docs/PLAN-weapon-impact.md, row A6.
Three shapes (slash line, blunt burst, pierce point) on flesh, shell, metal, stone and spirit, in ImpactFx.contact; keep it to two or three draws a burst. SfxHits.MATERIAL lists about ten kinds and the rest fall back to flesh: give every enemy kind one, which also corrects its hit sound (metal may need a sound of its own). No red, no glow.
Done: a shape-by-material sheet readable in grey; a unit test that every kind has a material.
```

## 6. What A1 built (step 613)
- `ImpactFx.contact`: on the side facing you, 5 cm off the hit radius, never nearer you than 0.35 m, at the height the weapon swings (1.3 m at most). It starts 40% through its flight, so the pause holds it open.
- `ImpactFx` draws a burst's streaks as one MultiMesh. **Every** burst in the game uses it (about 130 places); the others look as they did.
- `Tuning.BLOW_SIZE` 0.85 / 1.0 / 1.3, times 1.3 for a finisher or charged blow, scales the streaks and how many there are.
- `ImpactFeel.pause` is the one clock. The 160 ms cap only bites on top-grade heavy finishers and kills (a Warhammer's reached about 285).
- Light and Thin Axe finishers now thump; a strong build's plain jabs no longer do.
- **To look at:** `HIT_KIND=Rustcarapace WEAPON=Warhammer tools/sh/render.sh screenshot_field combat out.png` (new: any kind takes the blow).

## 7. What the pilot built (A2, step 618)
- **`BlowFeel`** holds every number: `BITE` (hold, speed meanwhile, kickback) by family, `RECOIL` by weight. A3 added the other families to `BITE`; a family not in it (guns, the Wand) is as before.
- **The bite** (`CreatureModel.bite`) bends time after contact instead of adding keys: `BlowFeel.moment` slows the pose, then meets the real clock at 85% of what is left. So no family needs new keys, and a swing can't get longer.
- **The kickback** goes back along the swing's own path (the pose just before contact), so it is right for a side swing and an overhead one.
- **The recoil** (`CreatureModel.recoil`) moves the whole model in its parent, like `lift`, and starts 40% out so the held contact frame already shows it.
- **The star** replaces the white ball for weapon hits only.
- **See it:** `python3 tools/impact_clip.py <out> Longblade Warhammer Spear`: a strip and a clip of a hit beside a miss.
- **For the owner to judge:** Warhammer on a pack (weight or stutter?), Longblade on a Rustcarapace, a parry and then the punish.

## 8. What A3 built (step 627)
- **`BlowFeel.BITE` has all 16 melee families**, by weight: light 20-35 ms, medium 70-120, heavy 80-105. Blades and axes drag, points stick, blunt heads bounce. The pilot's three keep their numbers.
- **Charged = finisher.** One formula for both (`BlowFeel.pause`): a Warhammer's charged blow pauses 113 ms on Alpha to 160 on Omega (it was 108 at every grade). The camera shakes as much as for a finisher, too.
  The Longblade's and Spear's charged swings are too short to hold as long as their finishers, so they pause 16 and 27 ms longer. Plain hits and finishers pause as before.
- **Milliseconds per family:** the table in [GDD 03](gdd/03-stats-combat.md) "Weapon impact".
- **`tools/impact_clip.py`** now shows a finisher's real pause; until step 627 its clips drew it 1.4 times too short. It also lands the blow when the game does: a frame early, a fast slam was filmed biting with the blade still overhead (the game never did that).
- **The spins stay** (owner, on the clips): the Double-Head Axe's and Flail's finishers hold with the creature's back turned while the weapon is on the enemy.
- **Not judged yet:** nobody has played this in a build. The three questions in section 7 still stand.
