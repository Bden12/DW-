# Player forms research (step 65)

Question: how do creature-collector and creature-action games design the monsters you play as and how they
change across evolutions, and how should we model ours in Blender at our scale?
Medium: 3D, scripted Blender (signed-distance sculpt, rigid parts per joint), up to 30k triangles per player form (raised from 12–15k in step 176).

## What was read (opened and read)
- Game Developer, *Why Game Freak tries to avoid giving Pokémon too many heads* (Masuda via Game Informer): each evolutionary change needs a reason; adding parts is the shortcut to avoid.
- Game Developer, *Evolution of Pokémon Designs, Gen 1*: one main colour with a lighter or darker accent; about 40 early designs have a light belly that contrasts with the body.
- Smogon, *Pokémon art through the ages*: silhouette = the shape with features removed; similar silhouettes are hard to tell apart; large heads read as cute.
- 80.lv, *Designing a stylized creature in ZBrush, Blender, Marmoset* and *Old man stylized character*: blockout from simple shapes at very low poly, keep parts separate, fix proportions and volume first, aim for strong shapes from all angles, check values in black and white, about 12k triangles for a stylized game creature.
- Learning-wiki *Topology* and a Blender Artists knee thread: at least three loops across a bend, no poles on a bend line, test with a temporary two or three bone rig.
- NOVEDGE ZBrush tip (joint loops, ring spacing) and OtakuKart (Palworld: concepts that fail in 3D are dropped; speculative otherwise).

## Search snippets only (not opened; treat as unverified)
Sugimori "keep the balance" (add something uncool to a design that is too cool), Kirby's 3D redesign (rounder, smaller face), Digimon forms grow at Champion and sometimes shrink at Ultimate, Spyro Reignited kept its proportions with cleaner shapes.

## Could not be read, and why
HTTP 403 (site refuses automated fetchers): Blender Studio training, docs.blender.org, ArtStation, Siliconera, Destructoid, O'Reilly. Everand served a bot challenge page. Polycount wiki returned 503 (site down). The Autodesk mirror host did not resolve (dead or spam mirror). GamesRadar returned a truncated page. The environment's network is unrestricted, so none of this is a settings problem.
Fix: paste the page text or a PDF, or open the page in a real browser session (Claude in Chrome or the built-in browser), or retry Polycount later.

## What did not fit our medium
Edge-loop and pole rules assume one skinned mesh. Our parts are rigid meshes on joints, built from signed-distance shapes, so only the process rules transfer: block out in primitives, settle proportion and silhouette before detail, check from the game camera and in black and white, and make sure rigid parts overlap at joints.

## Result
Rules and the feature table are in `docs/art/README.md` §3 (Player evolution lines). The old line changed species at each stage (salamander, fox, ogre); the new one keeps one skull, belly and core, flame tail, and reshapes the spine plates and head fins per branch.
