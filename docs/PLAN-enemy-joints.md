# Plan: joints for the enemies

Owner, 30 Dec 2026: "go over the enemy models and their movement as they need joints now like we gave the player characters".
**Status: all fifteen rows are built (steps 610-612, 615-617, 619, 620). The hoppers' front feet followed in step 624 (section 13).**

Written against `main` at step 607. Pictures: [enemy-joints-review.jpg](art/enemy-joints-review.jpg).

## 1. What the review found
The `art-director` reviewed 58 of the 59 enemy models in three runs (two legs; four and more; no walking legs), on strips rendered that day: walk, run, run from the
game camera, and the first two attacks. Not seen: the Spout Pup (read in code only). Not judged by anyone: later attacks, boss phases, turning, real fights, feel.

**Verdict: the models are good and stay as they are. The joints are worth doing, but the worst fault is not a missing knee: the bodies come off their legs.**

| # | Finding | Checked how |
|---|---|---|
| 1 | **Legs come apart from the body** when it lunges or tips: a visible gap on the contact frame, and on the four-legged animals even while running. Every enemy with legs has it | Seen on the strips, and measured (section 7): the leg's place on the body moves up to 148% of a leg length away (Gristlehop bite), 173% (Solarch pounce). Cause: legs hang from the model's root, the body moves on its own (`CreatureModel._animate`) |
| 2 | **Feet that don't hold the ground.** The Gristlehop's hind feet are never still. Forelegs of the four-legged animals are built as arms, so they swing like a person's and sink into the floor | Measured: Gristlehop 0% of the cycle still; Dawn Lion front feet 11-15% against 30-39% behind, sinking 0.24 m |
| 3 | **Limbs that move as poles**, worst on the fastest walkers (Rootstalker family, 5.5-5.8 m/s), then crab and pot legs. The models are already drawn with bent knees; they just never move | Seen |
| 4 | **Bird wings are one stiff board each, and they keep flapping through the held warning, the dive and the landing** | Seen; no attack pose of the Stormwing, Gullrake or Tidemoth families keys the wings. Vesper already has the outer-wing joint and the poses |
| 5 | **Rooted and burrowing bodies tip like a post**, lifting their own ring of rocks; leeches bend only at the tail | Seen |

**Corrected while checking:**
- The report's "Tolmarrow's claw goes 1.16 under the floor, Klaxon's 0.88" is not what you see in play. Both walk in a held pose; there it is 0.4-0.7 m and 0.3-0.6 m at game size.
  The Lode Warden's claws are the worst in play: 1.2-1.3 m under.
- The Solarch and Astrarch stand and turn between moves, so their feet don't skate on a walk. Their gaps in pounces and dashes are real.
- **Found by us, not in the reports:** the five bosses that walk to you (Tolmarrow, Klaxon, Bellwether, Lode Warden, Wickgulper) do it in a `*_ready` pose, and any action cuts the stride to
  40% (`ang *= 1 - 0.6 * acting`). Their hind feet are still 0% of the time, against 31-38% without the pose.

## 2. How the joints are built (read before any row)
- **"Has knees" must stop meaning "runs like a player".** `not knees.is_empty()` in `creature_model.gd` also switches on the player's bounce, shoulder twist, head, tail, pumping arms and weapon
  carry. On an enemy that would pump shields, claws and forelegs. J1 splits it into two flags; the player forms must not change at all.
- **Sockets first.** A leg's joint follows its place on the hips (lunge, lean, twist, roll), then the leg solves back to the foot. `_bend` doesn't do this today either.
  **Don't shorten lunges to hide the gap:** the lunge puts the jaw or claw where the blow lands. Past the leg's reach, the foot steps.
- **One solution per body type**, not per enemy:

| Solution | For | On top of `LegIk` |
|---|---|---|
| Walker | two legs; hind legs of the four-legged | as it is, plus sockets |
| Hopper | Gristlehop, toads | both feet together: fold, hold still, push out straight, tuck in the air |
| Foreleg | four-legged animals | takes the walking stride with the joint bending the other way; attacks still take it over through `arm` / `off` |
| Splayed leg | crabs, pots, beetle, Knellborn | bends in each leg's own plane, not the side view |
| Arm | `ElbowIk` as it is | already reads `EnemyMoves.CONTACT` and the held poses: cocked on the tell, straight on contact |
| Outer wing | birds, moths | `wing_tips` as on Vesper |
| Spine | worms, burrowers, robes | one middle joint, or the existing `tail` spring |

- **Bend the mesh or cut it?** Recommended: **bend it.** One mesh per limb, with bend weights at the knee baked into the glb and the rest of the body left rigid.
  - Cutting a limb in three adds two meshes, each drawn once per paint slot (3-6) and again in every shadow step. `crowd` is already over its budget: 3,664 draw calls of 3,500 (perf README, step 570).
  - Bending adds no draw calls and leaves no seam. Its price: `ModelLibrary._dress` takes a body as all rigid or all skinned today, and **Shatter breaks a body by parent joint**
    (`ComboFx._plan`), so a bent limb must still give it pieces, posed as drawn.
  - **Settled by J1 (step 610): bend it.** Measured in section 9; the cut leg cost 8 more surfaces a body and tore open at the knee.
- The joint goes where the sculpt already has the bend (the limb's points in `tools/blender/monsters_*.py`), so no enemy needs a new sculpt.

## 3. The rows
One session each. The owner has said go to all of them (30 Dec 2026). Skills: `creature-model`, `creature-animation`, `verify-and-ship`.
Size: M = one step, L = a long one.

| Row | What | Enemies | Size |
|---|---|---|---|
| **J1 pilot, built (step 610)** | The two flags, sockets, a hind shin and foot, a hop that plants its feet, bend against cut measured, the measurements of section 7 as a unit test. Front legs left alone | Gristlehop | L |
| **J2, built (step 615)** | Sockets for every other enemy with legs, no new joints; full stride for bosses that walk in a held pose | the other 34 with walking legs | M |
| **J3, built (step 611)** | Knees and elbows | Rootstalker, Cablestalker, Voidstalker | L |
| **J4, built (steps 612, 616)** | The hopper on heavy bodies | Gloomtoad, Voltoad, Comet Toad (612); Patient Nine, Gloam Matriarch (616) | M |
| **J5, built (step 616)** | The splayed leg, made on region 1's beetle; legs tucked into the shell for its roll | Rustcarapace, then Brinecrab Sentinel, Starshell Sentinel | L |
| **J6, built (step 616)** | The splayed leg reused | Tidepot, Hollowstump | M |
| **J7, built (step 617)** | Outer wings, and wings keyed in the tell, the dive and the landing | Stormwing, Sporewing, Aurorawing, Gullrake, Skyrake | L |
| **J8, built (step 617)** | Worm and burrower spines: a middle joint, and a base that stays on the ground; a joint in the whips | Leechling, Splicerling, Starmote, Siltmaw, Cloudmaw, Reedlash | L |
| **J9, built (step 619)** | Knees and ankles, soles flat; the shield arm stops swinging | Bulwark, Custodian, Sluiceguard | M |
| **J10, built (step 619)** | Knees and elbows, and a wrist so the staff's head leads the thrust | Warcaller, Bogmarshal, Zenith Marshal | L |
| **J11, built (step 620)** | The foreleg, with hind knee and hock; a neck for the stags | Dawn Lion, Starstag, Solarch, Astrarch | L |
| **J12, built (step 619)** | Knees (and the Thornwarden's elbows) | Thornwarden, Specimen Zero | M |
| **J13, built (step 620)** | The foreleg on low bodies | Bellwether, Lode Warden, Wickgulper | M |
| **J14, built (step 616)** | The splayed leg on big bodies | Klaxon, Tolmarrow, Glimmerwick | M |
| **J15, built (step 617)** | A trailing hem and outer wings | Hexlantern, Warden, Mender, Tidemoth, Lunarch | M |

J1 came first; J3 and the toads were built before J2, which nothing waits for. The rows are separate, except J6 and J14 (need J5) and J13 (needs J11). They all touch `creature_model.gd` and `model_library.gd`, so run **one at a time**.

## 4. What every row must check
1. **Planted feet:** the section 7 measurement, as the unit test J1 writes (shape of `test_step553`). Walkers' feet still for at least 30% of the cycle, front and hind; nothing more than 0.05 m under the floor (times the
   boss's size); a socket never more than 5% of a leg length from its leg.
2. **Telegraph and contact timing unchanged:** no edit to tells, `string_time` or travel in `EnemyProfiles`, or to `EnemyMoves.CONTACT`. The jaw, claw or weapon is within 0.05 m of where it was on the contact frame,
   before against after.
3. **Hitboxes:** `tools/hitbox_audit.gd` prints 0 flagged. It reads mesh bounds, so check it still sees a bent limb.
4. **Triangles:** within the budget in the `creature-model` skill (25k regular, 35k boss; `test_step10`). Bend weights add none.
5. **Crowds:** `benchmark` skill, `crowd` before and after (perf README): no more draw calls than before, and the posing time (about 4 ms for 52 enemies, step 522) up by at most 0.5 ms.
6. **Effects on the body:** Shatter, freeze, char, variant and affinity tints, hit flash, a breakable part, the bestiary viewer.
7. **Look:** walk, run and attack strips beside the old ones, one view from the game camera, and full rate rather than strips for the gait.
8. The bot run `scope.py` names; the row's boss alone with `--at <boss>`.

## 5. Every enemy
**Met** counts how often the kind's name appears in the spawn and encounter code: a rough guide, not a spawn rate; bosses are marked as such. **Looks** is how bad it is today.
**Priority** is the two together: 1 = first. "Gap" is the worst distance between leg and body in an attack, as a share of leg length.

### Two legs
| Enemy | Joints now | Needs | Why | Met | Looks | Priority | Row | Size |
|---|---|---|---|---|---|---|---|---|
| Gristlehop | hips, head, 2 arms, 2 legs, tail | hind knee, ankle | gap 148% in the bite; feet never still | 145 | bad | 1 | J1 | L |
| Patient Nine | as Gristlehop | hind knee, ankle | same rig; gap 119%, 140% toppled | mini-boss | bad | 3 | J4 | with row |
| Rootstalker | hips, head, 2 arms, 2 legs | knee, elbow | 5.5 m/s on poles; gap 72% | 30 | bad | 1 | J3 | L |
| Cablestalker | same | knee, elbow | gap 79% | 19 | bad | 1 | J3 | with row |
| Voidstalker | same | knee, elbow | gap 91%, 5.8 m/s | 20 | bad | 1 | J3 | with row |
| Warcaller | same | knee, elbow, staff wrist | thrusts with the plain end of the staff; gap 31% | 7 | some | 3 | J10 | L |
| Bogmarshal | same | knee, elbow, staff wrist | same | 19 | some | 3 | J10 | with row |
| Zenith Marshal | same | knee, elbow, staff wrist | same | 16 | some | 3 | J10 | with row |
| Bulwark | same | knee, ankle | soles tilt like planks, shield lies flat in the run | 35 | some | 2 | J9 | M |
| Custodian | same | knee, ankle | same rig | mini-boss | some | 3 | J9 | with row |
| Sluiceguard | same | knee, ankle | gap 56% as the mace follows through | mini-boss | some | 3 | J9 | with row |
| Thornwarden | same | knee, elbow | gap 38%; the maul lift must stay | mini-boss | some | 3 | J12 | M |
| Specimen Zero | same | knee, ankle | gap 68% in the lunge; soles tilt into a V | boss | some | 3 | J12 | with row |
| Zenith Sovereign | same | none (sockets only) | the robe hides the legs; a shoe pokes through it | boss | little | 4 | J2 | with row |
| Gloomtoad | same | hind knee, ankle | gap 104% in the swipe | 33 | bad | 2 | J4 | L |
| Voltoad | same | hind knee, ankle | gap 113% | 37 | bad | 2 | J4 | with row |
| Comet Toad | same | hind knee, ankle | gap 114% | 28 | bad | 2 | J4 | with row |
| Gloam Matriarch | same | hind knee, ankle | gap 145% in the bite, at three times the size | boss | bad | 2 | J4 | with row |
| Brood Frog | same | none (sockets only) | tiny, and only in the Matriarch's fight | boss's young | little | 4 | J2 | with row |

### Four legs and more
| Enemy | Joints now | Needs | Why | Met | Looks | Priority | Row | Size |
|---|---|---|---|---|---|---|---|---|
| Rustcarapace | hips, head, 2 pincers, 4 legs | knee | a leg hangs free in the jab (74%) and the roll (108%) | 36 | bad | 1 | J5 | L |
| Brinecrab Sentinel | hips, head, 2 claws, 6 legs | knee | peg legs that cross; gap 58% | 21 | some | 2 | J5 | with row |
| Starshell Sentinel | same | knee | same rig; gap 62% | 20 | some | 2 | J5 | with row |
| Tidepot | hips, head, 2 arms, 4 legs | knee | legs pinch into a V; gap 61% | 5 | some | 3 | J6 | M |
| Hollowstump | same | knee | same rig; gap 64% | 10 | some | 3 | J6 | with row |
| Mirebulb | hips, head, 2 leaf arms, 4 root legs | none (sockets only) | stubby roots suit it; gap 95% only when it roots itself | 37 | little | 3 | J2 | with row |
| Dawn Lion | hips, head, 2 forelegs built as arms, 2 legs, tail | hind knee, hock, foreleg elbow, wrist | loose thigh from the game camera; front feet skate; gap 88% | 12 | bad | 2 | J11 | L |
| Starstag | same | the same, and a neck | loose thigh from the game camera | 10 | bad | 2 | J11 | with row |
| Solarch | same, 2 wings | hind knee, hock, foreleg elbow, wrist, outer wing | hindquarters float behind in the pounce, 173% | boss | bad | 2 | J11 | with row |
| Astrarch | as Starstag | as Starstag | gap 119% in the dash | boss | bad | 2 | J11 | with row |
| Bellwether | same | hind knee, foreleg elbow | gap 60-70%; skates on its walk | boss, Hard up | some | 4 | J13 | M |
| Lode Warden | same, tail in two | hind knee, foreleg elbow | gap 141% in the rush; claws 1.2 m under the floor | boss, the Deep | some | 3 | J13 | with row |
| Wickgulper | same, jaw, lure stalk | hind knee, foreleg elbow | skates on its walk; low body hides the rest | the Deep | some | 4 | J13 | with row |
| Klaxon | hips, head, 2 claws, 6 legs, tail in four | knee | gap 96% in the snap; skates | boss, Hard up | some | 4 | J14 | M |
| Tolmarrow | hips, head, 2 claws, 6 legs | knee | gap 71-116%; skates | boss, Hard up | some | 4 | J14 | with row |
| Glimmerwick | hips, head, 2 spades, 6 legs, 2 shutters | knee | a slow walker at 1.7 m/s | the Deep | little | 4 | J14 | with row |

### Wings
| Enemy | Joints now | Needs | Why | Met | Looks | Priority | Row | Size |
|---|---|---|---|---|---|---|---|---|
| Stormwing | hips, head, 2 wings, tail | outer wing | stiff boards; flaps through its warning | 26 | bad | 2 | J7 | L |
| Sporewing | same | outer wing | same | 37 | bad | 2 | J7 | with row |
| Aurorawing | same | outer wing | same | 29 | bad | 2 | J7 | with row |
| Gullrake | same, 2 talons | outer wing | flaps while hunched on the ground; tail folds sharply | 14 | bad | 2 | J7 | with row |
| Skyrake | same | outer wing | same | 48 | bad | 2 | J7 | with row |
| Tidemoth | hips, head, 2 wings, tail | outer wing | broad wings hide it better | 10 | some | 4 | J15 | M |
| Lunarch | same | outer wing | same, bigger | boss | some | 3 | J15 | with row |
| Vesper | the same, 2 legs, outer wings | none | already right: the one to copy | boss, Hard up | good | - | - | - |

### Floating with arms, rooted, machines
| Enemy | Joints now | Needs | Why | Met | Looks | Priority | Row | Size |
|---|---|---|---|---|---|---|---|---|
| Hexlantern | hips, head, 2 arms | hem (a tail joint) | the same picture all the way through a drift | 27 | little | 4 | J15 | with row |
| Warden | same | hem | same | 6 | little | 4 | J15 | with row |
| Mender | same | hem | same; its staff is a pose fix (section 6) | 5 | some | 4 | J15 | with row |
| Overseer | same | none | sleeves and cables hide the arms | 12 | good | - | - | - |
| Guard Drone | same | none | a machine | 6 | good | - | - | - |
| Repair Drone | same | none | a machine; its rotor should turn (section 6) | 7 | little | - | - | - |
| Reedlash | same | whip joint, fixed base | whips swing as rods, roots tilt with it | 16 | some | 3 | J8 | with row |
| Sentry | same | none | a turret | 32 | good | - | - | - |
| Prism Sentry | same | none | a turret | 18 | good | - | - | - |

### Worms and burrowers
| Enemy | Joints now | Needs | Why | Met | Looks | Priority | Row | Size |
|---|---|---|---|---|---|---|---|---|
| Siltmaw | hips, head, 2 hooks | spine, fixed base | bites like a falling post and lifts its rocks | 34 | some | 2 | J8 | L |
| Cloudmaw | same | spine, fixed base | worse: its cloud tilts like a plate | 21 | some | 2 | J8 | with row |
| Leechling | hips, head, tail in two | spine | the front two thirds never bend; comes in swarms | 51 | some | 2 | J8 | with row |
| Splicerling | same | spine | same | 79 | some | 2 | J8 | with row |
| Starmote | same | spine | same | 50 | some | 2 | J8 | with row |
| Spire Leviathan | hips, head; its neck is one curve redrawn each frame (`serpent_body.gd`), its loops `spire_leviathan_coil` | none | already bends everywhere | boss | good | - | - | - |
| Spout Pup | head, jaw, neck, placed by `spout_pup.gd` | none (**not seen in the review**) | a head on a neck, no limbs | the Leviathan's brood | not judged | - | - | - |

## 6. Found on the way: fixes that need no joints
**All built** with the rows (steps 616-620).

| Fix | Why |
|---|---|
| Wings held high in the Stormwing, Gullrake and Tidemoth families' warnings, shut on landing (the channels exist; part of J7 otherwise) | the bird's own shape should warn of the dive |
| The Mender's staff head up as it heals | the brightest shape on it hangs low behind its back at that moment |
| Claws and shields held still in the run: Brinecrab, Starshell, Bulwark, Custodian, Rustcarapace (part of J5 and J9 otherwise) | a shield that drops with each stride says "open" when it isn't |
| The Starstag's antler swing: low on the tell, high and to one side on the hit | today the two look nearly the same |
| The Repair Drone's rotor turns | it is fixed to the body |

## 7. The numbers to beat
Measured on 30 Dec 2026 by posing each model at 60 steps a second with no renderer. The scripts were scratch; J1 rebuilds them as a unit test from these definitions.
- **Gap:** the leg joint's rest place carried along with the hips, against where the leg joint is; the worst moment, divided by leg length.
- **Still:** the share of steps in which the limb's lowest point moves over the ground at under 0.3 of the body's speed. Sample **every** surface of the limb: one paint slot alone misses the foot.

| | Gap in the run | Worst gap in an attack | Hind feet still | Front feet still |
|---|---|---|---|---|
| Gristlehop | 22% | 148% (`gh_bite2`) | 0% | 0% |
| Rootstalker / Cablestalker / Voidstalker | 10% | 72 / 79 / 91% (`*_drag`) | 34-39% | - |
| Gloomtoad / Voltoad / Comet Toad | 24% | 104 / 113 / 114% (swipe) | 10-20% | 15-32% |
| Rustcarapace | 35% | 108% (`rc_roll`) | 33-37% | - |
| Brinecrab / Starshell | 31% | 58 / 62% (slam) | 29-48% | - |
| Dawn Lion | 31% | 88% (`dl_swipe`) | 30-39% | 11-15% |
| Bulwark | 12% | 30% (`bw_stuck`) | 39-44% | - |

The Gristlehop's hop is longer than its legs can hold: it is on the ground for 40% of a 1.9 m hop, so the body travels 0.75 m over a 0.42 m leg. Joints alone can't plant those feet. J1 must also shorten the
time on the ground or change the hop, without changing how fast it moves.

## 8. The owner's choices
| Choice | Default |
|---|---|
| Build the pilot (J1)? | the owner said yes; built in step 610 |
| The no-joint fixes of section 6: in one session now, or inside their rows? | inside their rows |
| After the pilot: all fifteen rows, or stop after J8 (everything met most often in the four regions)? | **all of them, every boss included** (owner, 30 Dec 2026) |

## 9. What the pilot found (J1, step 610)
![Before and with knees](art/enemy-joints-j1.jpg)

| Gristlehop | Before | With knees |
|---|---|---|
| Leg off the body, worst moment | 148% of a leg (`gh_bite2`) | 0% in every move |
| Hind feet still | 0% of the hop | over 33% (test), sliding 2 mm at most |
| Jaw and claws on the contact frame | - | unchanged to 0.1 mm |
| Triangles | 23,717 | 23,825 |
| 16 of them on screen | 400 draw calls + 1,463 for shadows | the same |
| Posing 16 of them | 0.50 ms a frame | 0.88 ms |

- **Bend against cut:** posing the leg cut in three takes 0.77 ms, a little less than bent (0.88), but it draws 14 surfaces a body instead of 6, and the bite tears it to a bare shin. Bend.
- **The hop didn't need changing.** Unfolded, the leg reaches 1.1 m, so the feet can stay put for the whole 0.75 m of a stance. Folded-up sculpts have more reach than their hip height suggests: check that before
  retiming a gait.
- **`crowd` can't judge a row by itself.** The fight is live and gave 3,528 draw calls before and 3,618 after on the same art. Compare a still scene of 16 bodies as well.
- **What a later row reuses:** `ModelLibrary.hock` (joints), `Sculpt.bone` + `Creature.bend` (weights), `_dress` with both rigid and bent parts, `ComboFx._bones_of` (a bent limb breaks at its joints), and the socket line in
  `CreatureModel._own_leg` (called `_spring_leg` until step 611, when walkers joined it). `tests/unit/test_step610.gd` is the test to copy.
- **Left alone:** the front legs still never stand still, and Patient Nine keeps its straight legs until J4.

## 10. What the stalkers and the toads found (J3 and part of J4, steps 611 and 612)
![Before and with joints](art/enemy-joints-j3.jpg)

| | Stalkers before | Stalkers now | Toads before | Toads now |
|---|---|---|---|---|
| Leg off the body, worst moment | 72-91% of a leg (the drag) | 0% | 104-114% (the swipe) | 0% |
| Feet down in the run | 34-39%, sliding | about 33%, still | hind feet still 10-20% | hind feet about 40%, sliding 1 cm at most |
| Claws and jaw on the contact frame | - | within 2 mm | - | unchanged |
| Triangles | 24,529 / 24,856 / 26,042 | 24,508 / 24,796 / 25,870 | 24,698 / 25,058 / 26,192 | 24,644 / 24,970 / 26,376 |
| 16 Rootstalkers, 16 Gloomtoads: draw calls (+ shadows) | 432 + 1,600 | 432 + 1,593 | 496 + 1,852 | the same |
| Posing 16 of them | 0.82 ms | 1.82 ms | 0.72 ms | 1.42 ms |

- **Posing is the cost to watch:** about 0.06 ms more a stalker and 0.04 ms a toad. Section 4's 0.5 ms is spent by 8 stalkers or 12 toads awake at once. Measure a crowd before giving joints to something that comes in dozens.
- **One leg for both gaits:** `_own_leg` walks or hops by `gait`. The foot also stays in its lane when the hips sway sideways; without that it dipped 5 cm under the floor in a crouch.
- **A braided limb is built by one call,** so its shapes can't be given bones by hand: `c.bend(joint, sculpt, line={bone: (from, to)})` gives each shape to the bone it lies nearest.
- **Elbows** (`_claw`): drawn in while the arm is held up, straight on the contact frame, so the reach is the old one. A bent arm rides on the hips, so its skeleton needs the hips as a bone too (kit does it).
- **A high leap needs its feet down early:** `model.land_from`. With the Gristlehop's value the toad's knee went through its whole range in one frame as it landed.
- **Set `walk_swing` and `run_swing` to what the leg reaches with its foot flat,** or the foot is dragged at the end of the step (0.38 and 0.47 for the stalkers).
- **Left alone:** the toads' front legs still never stand still. Cablestalker and Voltoad were over 25k triangles before and still are. The Brood Frog and the Matriarch keep the straight legs (`_toad()`).

## 11. What the sockets found (J2, step 615)
- **A shear, not a turn** (`CreatureModel._stick_leg`): the top of a straight leg goes with the hips, the leg slants to a foot that stays put, and the sole stays flat. It needs no foot point, so it fits a crab's leg as
  well as a robot's. The leg comes off the body 0% of its length where it was up to 171% (all 28 kinds measured, every move).
- **Past 0.7 of a leg length** (`SLANT`) the foot is dragged along instead of the leg stretching further.
- **A body that falls** (a boss's topple, the Lode Warden half out of the ground) lies on legs folded to a quarter of their height (`FOLDED`): there the top of a leg may sit above its place, inside the body.
- **A held pose keeps its full stride**, for every kind: in the ready pose feet are still 25-45% of the time where they were still 0%.
- Later rows give knees to these bodies: `hock` takes a leg over to `_own_leg`, and the straight-leg code stops touching it.

## 12. What the rest found (J4-J15, steps 616, 617, 619, 620)
![Before and now](art/enemy-joints-j5.jpg)

| | Helper (`ModelLibrary`) | What moves |
|---|---|---|
| Splayed legs (616) | `splay(knee, tip)` -> `SplayLeg` | a knee on top, bending in the leg's own upright plane; `tuck` folds the legs into the shell for a roll |
| Birds and moths (617) | `wing_tip(x)`; keys `wing`, `sweep`, `shut` | the outer wing trails the beat; held high in the warning, laid along the back on the ground |
| Worms (617) | `model.base`, `rump`, `lashes` | the ground ring never moves and the body bends up out of it; whips and tails lag |
| Robes (617) | `hem(y)` | the hem swings behind |
| Two-legged walkers (619) | `walker(knee, ankle, ball)`, `elbow`, `model.staff` | knees, a sole that stays flat, a shield held still, a staff that points at you in the thrust |
| Four-legged (620) | `forelegs(elbow, tip, paw)`, `hoofed`, `model.neck` | the front feet plant like the hind ones; a paw an attack lifts keeps the attack's pose, but stops at the floor |

- **Measured** (`test_step616`, `test_step617`): every foot is down at least 28% of the cycle and slides less than 6 cm (6.5 cm for Patient Nine); no leg comes off in any move but a fall; no foot goes more than 6 cm into the floor
  (12 cm in a fall). Heads, jaws, claws and weapons are where they were on every contact frame, but for the Starstag's swing (meant to change) and the lions' and stags' front paws, which used to go up to 20 cm into the ground and now stand on it.
- **Straight legs don't reach a stride.** `model.sits` lowers the body, as it walks, until every leg reaches its whole step (`_too_high`). A planted foot covers `stride * duty` each side of the hip, not half that. Still
  sliding? Shorten `walk_swing` / `run_swing`.
- **On four legs the body runs level** (a quarter of the lean): the lean made for two legs put noses in the ground and lifted the hind feet off it.
- **Blend the target, not the joints.** Mixing an attack's pose with the walking pose joint by joint swung paws through the floor. `SplayLeg.pose(hip, foot, from)` solves once, starting from the attack's own turn.
- **Bend along a line** (`c.bend_along(joint, [(bone, point), ..])`) for a wing, worm or neck; `c.held = {"Arm0__staff": "Staff"}` for a part that rides whole on one bone.
- **A flaky check:** the bot's "it lunged" / "swept low" at Specimen Zero fails about one fight in four, with or without the joints (3 of 15 before, 4 of 16 after): its fight is short and it varies.
- **Posing cost:** 52 mixed enemies, all at full rate, take 2.85 ms a frame where step 615 took 2.05 (measured in the container, no renderer): 0.3 ms over section 4's limit of 0.5. Those off screen are posed at 10 Hz and cost
  little. If crowds ever stutter, pose the far ones less often first.

## 13. The hoppers' front feet (step 624)
![Before and now](art/enemy-joints-hoppers.jpg)

- **Who:** Gristlehop, Patient Nine, Gloomtoad, Voltoad, Comet Toad, Gloam Matriarch: an elbow and a wrist (`ModelLibrary.hands`, on top of `forelegs`). The Brood Frog, 42% of a toad, keeps its straight legs.
- **They land on them.** The front feet come down as the hind ones do, stand still while the body comes over them (`fore_down`: a quarter of the hop for a toad, a seventh for the hare) and tuck up for the next hop.
- **The Gristlehop's paws hang 13 cm off the ground** (`fore_low`), so it dips onto them as it lands (`fore_dip`). Standing, they hang as before.
- **Measured** (`test_step624`): still for at least 20% of the time (toads), 10-12% (hare, Patient Nine), sliding under 5 cm. The jaw is where it was in every blow; hands that went 10-30 cm into the floor in a swipe, slam or flop rest on it.
- **Cost:** 52 mixed enemies, 0.1-0.2 ms a frame more.
