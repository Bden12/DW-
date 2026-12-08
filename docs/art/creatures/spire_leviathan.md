# Spire Leviathan: obelisk serpent (Water and Thunder, boss)

![Spire Leviathan](../sheets/spire_leviathan.png)

**Concept:** A sea-serpent coiled around the aether obelisk at the top of the Drowned Spire, drinking its power. Its head circles the obelisk to face you. Crystal spines along its back carry the obelisk's charge, so when they blaze, lightning is coming.

**Silhouette keys:**
- A broad, flat-topped head with two swept-back horns.
- A row of glowing crystal spines.
- Side fins.
- An underbite full of pale teeth.
- The coil is a rising spiral of armoured segments around the obelisk.

**Parts (head):**
- A wide skull with a long snout.
- A dark mouth line with a glowing throat.
- A lower jaw on a pivot (the `Head` node), which opens on attacks.
- Upper and lower teeth.
- Glowing eyes.
- 2 coral horns.
- 3 crystal spines (glow).
- 2 side fins.

**Parts (coil, `ModelLibrary.coil_segment`):**
- Each segment is a body ball with a coral dorsal plate and two fins.
- Every other segment carries a crystal spine.
- The neck segments follow the head around the ring.

**Palette:**
- Main: deep sea `#33738F`.
- Accent: coral.
- Glow: aqua.
- Lightning moments may push the spines toward storm yellow.

**Motion:**
- The head sways and its jaw works.
- Tail Sweep: an attack pose.
- Water Jet and Surfacing Slam: special poses (rears, then strikes).
- Lightning: a cast pose with every glow flaring.

**Gameplay tie-ins:**
- Phases at 60% and 25%.
- Lightning covers the arena except the **blue** safe tiles.
- Calls Stormwings in phase 3.
