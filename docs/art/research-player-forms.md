# Player forms research (step 65)

Question: how do creature-collector and creature-action games design the monsters you play as and how they
change across evolutions, and how should we model ours in Blender at our scale?
Medium: 3D, scripted Blender (signed-distance sculpt, rigid parts per joint), 12–15k triangles per player form.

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

## Round 3: finishing polished stylized bodies (Wickfox drafts)
Question: the Wickfox drafts read as stacks of ellipsoids; how do good stylized creature models get their finish, and what can the signed-distance kit do about it?

### Read (opened)
- BlenderNation, *Behind the Scenes: Kitsune* (blockout, then basemesh with the main folds placed, long sculpt phase, fur by region) and its images: the head is a **wedge with flat cheek planes**, ears are cupped with a thick rim, the tail is one bold teardrop, hands have distinct fingers.
- BlenderNation, *Behind the Scenes: Fennec Fox* and its reference board: start from a close basemesh and move proportions; the ears, the small low-set eyes and the pointed muzzle carry the species; tail is one curved mass; lighter chest and cheeks against a warmer back.
- 80.lv Ken C (toon character): sphere, then landmarks only ("less is more"), then eye-socket rims; exaggerate the **peaks** (shoulders, elbows, knuckles, hips) with near-flat planes leading to them; secondary forms take most of the time; gradients warm and light on top, cooler and darker below.
- 80.lv Glorp (Borisov): stronger primary and secondary forms before any detail; soft rings around the eyes to integrate them with the body; value gradient from the light with a rim.
- 80.lv Teguh (Riot) and Nielsen (Blizzard), Poche (BioWare): detail only where attention should go, leave limbs as resting areas, avoid straight lines that do not help the shape, palette of 3 to 4 colours, focal point lighter with more contrast, "silhouette is the most important thing", inner silhouette from overlapping layers.
- 80.lv Pokédex and Cherylynn Lima (Blender shaders): offset small parts slightly so nothing is perfectly aligned; fresnel into a colour ramp for banded shine; paint AO into creases first.

### Could not be read, and why
Blender Studio blog (Sprite Fright): HTTP 403. CG Cookie Robin Hood fox: 301 to blog.cgcookie.com, then 403. Sketchfab Curious Fox: HTTP 202 with an empty body (bot gate). Creative Bloq stylised ZBrush tutorial: the page loads but the fetcher only returns site menus. Fix: paste the text, open in a real browser, or retry later.

### Looked at (images)
Kitsune blockout wireframe and sculpt, fennec fox render and reference board, Ken C's head build-up and creature sculpt, Glorp's final lit render.

### What did not fit
Retopo, UVs, baking, particle or geometry-node fur, cloth sims and inverted-hull outlines (they double triangles, our budget is 12 to 15k per form). Vertex-colour gradients need a pipeline change in `ModelLibrary`.
