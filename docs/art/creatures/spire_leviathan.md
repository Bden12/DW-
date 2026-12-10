# Spire Leviathan: drowned storm-serpent (Water and Thunder, boss)

![Spire Leviathan](../sheets/spire_leviathan.png)

**Concept (step 44, GDD 18):** An eel-dragon that lives in the flooded wells under the Spire's
crown chamber and drinks its lightning through a crown of aether crystals. It rises out of one
well, hangs its head over the rim to strike, and throws itself across the floor at you; stranded
on the stones, it writhes until it can drag itself back under.

**Silhouette keys:**
- A long, flat, crocodilian skull: heavy brows over deep-set scowling eyes, a sagittal ridge.
- A crown of five faceted aether crystals raked back over the skull (it breaks).
- Swept-back pale cheek spines and two pairs of ribbed, scalloped gill fans.
- An underbite of long needle fangs; thin chin barbels that curl back.
- A single sinuous body rising out of the water to the head, sail fins along its spine.

**Parts (head, `build_creatures.py` `spire_leviathan`):**
- `Hips__skull`: cranium, long snout, neck root (meets the body tube), dark dorsal stripe and lip line, pale throat.
- `Head__jaw` (hinged at the back): the lower jaw, mouth, lower fangs. It opens on tells.
- `Hips__crown`: the crystals (glow). Hidden when the crown breaks.
- `Hips__fins` (gill fans), `Hips__barbels`, `Hips__photophores` (aether dots along the jaw), eyes.

**Body (`SerpentBody`):** a tube rebuilt every frame along a curve from deep in the well to the
back of the head (radius 1.15 → 0.74 m). Its shader draws offset scale rows, the dark dorsal
stripe, a pale banded belly and a dotted line of aether photophores along each flank (dimmed
once the crown is broken). Six sail fins (`spire_leviathan_coil.glb`) ride the spine. A foam ring
marks where it enters the water; the well it will rise from boils first; droplets spray when it
breaches, dives or crashes.

**Palette:**
- Main: deep sea-teal `#245457` (dark and belly follow the shared slots).
- Accent: water slate (cheek spines, fin ribs).
- Glow: aether cyan (crown, photophores, sail-fin tips). Glow only on aether (art README §6).

**Arena (`CrownChamber`):** a storm pylon of aether crystals on a stepped stone plinth, which
flickers brighter as the storm charges; four wells with stone rims and dark water, a faint
aether light under each.
