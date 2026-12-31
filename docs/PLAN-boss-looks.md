# Plan: boss looks

**Status: done, 31 Dec 2026 (steps 636-662).** Nothing here is open. Not yet played by the owner.

Owner, 30 Dec 2026: "which bosses need a visual overhaul done for a triple-A quality design", then "all of it in that order in its own sessions".
Written against `main` at step 628; the `art-director` judged all 17 bosses on model sheets and game-camera shots made that day.
Pictures: [in game](art/boss-looks-review.jpg), [all 17 models](art/boss-looks-models.jpg) (not to scale).

**The aim: in its own room, at its own camera, the boss is the first thing you look at, and you can name it from its silhouette.**
Boss rooms pull the camera back 30 to 70 m (`CameraRig.frame_room`). There, quality is size, silhouette and light against dark; finer texture and more triangles
don't show. Tolmarrow and the Wickgulper are the yardstick.

## 1. The rows, in the owner's order
One session a row, **one after another** (rows share the build scripts and `rig.json`). The next starts when the one before is on `main`.

| Row | Boss | What is wrong | The change | Size | Status |
|---|---|---|---|---|---|
| BL1 | Sluiceguard | The first boss anyone meets, about as tall on screen as its adds | About 1.4x bigger; the model stays | S | done, step 636 ([before / after](art/boss-looks-sluiceguard.jpg)) |
| BL2 | Zenith Sovereign | The final boss is a tenth of the screen's height; the floor rings are louder | `MODEL_SCALE` 2.4 to about 3.6; wider gold rings behind the head | M | done, step 638 ([before / after](art/boss-looks-sovereign.jpg)) |
| BL3 | Custodian | Grey-green on a grey-green floor (brightness about 61 on 50) | Rust-orange plates on shoulders and back | S | done, step 639: stands out by colour; in greyscale the plates sit at floor brightness |
| BL3b | Custodian | In greyscale the orange plates sit at floor brightness | Wide near-black edges and seams round the plates (owner's yes, 30 Dec 2026) | S | done, step 644 ([before / after](art/boss-looks-custodian.jpg)): outline 11–19 on a floor of 91–102; the plates themselves stay about floor brightness, and from straight in front the grey-green door hides most of the change |
| BL4 | **Astrarch** | Its guard's body (Starstag) plus a crown, and the crown breaks off | **Overhaul:** a stag-shaped hole in the night sky | L | done, step 642 ([before / after](art/boss-looks-astrarch.jpg)): the owner's pick, the Wheel |
| BL5 | **Solarch** | Its guard's body (Dawn Lion) plus wings; the sun boss is a dark shape | **Overhaul:** the sunrise | L | done, step 654 ([before / after](art/boss-looks-solarch.jpg)): the owner's pick, the Sunburst; on a floor of 177 the face is about 142 and the body about 75; the wings reach about 0.5 m farther each side (decoration: the hit area is the body, as before) |
| BL6 | Lunarch | Its guard's body (Tidemoth); the moon disk does read | Silver crescents stretched past the wingtips: two moons frame the disk | S | done, step 658 ([before / after](art/boss-looks-lunarch.jpg)): silver about 190–200 with a dark edge, on a floor of 145–156; they reach about 1.5 m past the hit area (decoration, up to 2 m in the folded opening) |
| BL6b | Lunarch | BL6's moons were flat cutouts on two sticks, outweighed the moth and reached 1.5 m past the hit area | Slimmer, closer, carved round silver gripped by the wings (owner's yes, 31 Dec 2026) | S | done, step 662 ([step 658 / now](art/boss-looks-lunarch-2.jpg)): reach past the hit area 1.47 to 0.47 m in flight, 2.07 to 0.97 m at the folded opening's widest (0.4 m held); given up: they are a third narrower and a fifth shorter, so quieter from far off |
| BL7 | Vesper | Starry blue wings on a starry blue floor (about 68 on 51) | Pale moon-silver wing panels | S | done, step 652 ([before / after](art/boss-looks-vesper.jpg)): wing area 49 to 160 on a floor of 46; folded, only the lower skirt stays pale; wings raised high show their dark undersides |
| BL8 | Bellwether | From behind, a beige lump; its bell is hidden | Soot-dark wool, pale horns; the bell high on the shoulders | M | done, step 653 ([before / after](art/boss-looks-bellwether.jpg)): wool 97 to about 37 on a floor of 81, pale horns about 180, the bell in a yoke on its shoulders |
| BL9 | Patient Nine | 46–69 px tall against the player's 102, about as bright as its floor (80 on 98), and the outline of a Gristlehop | The owner's pick of [two takes](art/boss-looks-patient-nine-takes.jpg): it still wears the rim of its tank; drawn 1.8x, bleached fur | M | done, step 655 ([before / after](art/boss-looks-patient-nine.jpg)): 109–164 px tall, 5 to 6 times the area; average brightness about 105 on 90, its lit fur up to 190, the rim near black |

**Leave alone:** Spire Leviathan, Gloam Matriarch, Specimen Zero, Tolmarrow, Klaxon, Lode Warden, Wickgulper, and the Thornwarden (its arena was not seen: brown on a
brown floor is a worry, so take one shot of it if a session is in the Hollow anyway).

## 2. The overhauls
Resculpt on the **existing skeletons**: the joints are new and good (`PLAN-enemy-joints.md`). Each starts with a design sheet that **waits for the owner's yes**.
- **BL4 Astrarch.** Near-black body with a few large stars, heavy shoulders, a pale starlit throat mane. Its own antlers sweep sideways into a wheel wider than the
  body is long, so it still looks royal with the crown broken. *Keep:* the stag, the gold tines, the separate `crown` mesh (it hides when it breaks).
- **BL5 Solarch.** The mane becomes a standing disc of long gold rays about as wide as the wings; cream-gold at the head down to dark bronze at the hindquarters; the
  dark red tufts turn gold (red means danger). *Keep:* the lion, the wings, the breakable `mane` parts.
- **Test for both:** black silhouettes of Royal beside guard, with the breakable part removed, can't be mixed up. The guards themselves don't change.

## 3. Rules for every row
- The look only: no change to HP, damage, timings or moves. If size moves a hit area, reach or weak spot, match it to the model (GDD 03: hits land where the model is) and say so.
- Don't move the camera: the arenas' mechanics need the whole floor in view.
- Before and after from the **same arena shot**, side by side, plus a greyscale squint for the colour rows. Sheets alone don't count.
- `tools/hitbox_audit.gd` prints 0 flagged; one bot run of that boss alone (`--at <boss>`, skill `test-scope`).

## 4. Shots: what works in a cloud container
- A `Parse Error` naming a class that exists: run `tools/sh/import.sh` once.
- `RES=960x540 TIMEOUT=540 tools/sh/render.sh ...`; an arena shot takes about 4 minutes, two at a time at most.
- Patient Nine out in the open, in four held moments: `screenshot_nine <dir>` (`MOMENTS=stand,stuck` and `slam,gulp` side by side, about 100 s; it also draws rough takes) · Sluiceguard `screenshot <out> sluice` · Sovereign `screenshot_orrery <out>` · Custodian, Patient Nine `screenshot_crucible <out> custodian|patient` (Patient Nine was in its
  pipes: catch it out) · Solarch's flares and eyes `screenshot_solarch <out> 1 live` (its own wide camera) · Knellborn `screenshot_under <dir> gloamfen|skyreach boss`.
- Astrarch, Lunarch, Solarch: `screenshot_royal <dir> astrarch|lunarch|solarch [guard]`, whole and with the part broken, about a minute. The Star arena's floor is pale, so dark reads and cream or
  silver fades; the Lunarch's open isles have no pulled-back camera: it is fought at the usual 14 m.
