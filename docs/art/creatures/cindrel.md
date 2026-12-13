# Cindrel: rookie fire salamander (player)

![Cindrel](../sheets/cindrel.png)

> **Look changed (fox):** Cindrel's model is now the white-and-black fox character (painted coat, black bandit mask and chest patch, real eyes), converted to the rig's rigid parts by `tools/blender/fox_to_cindrel.py` (under 30k triangles, the unit-test cap for every creature). The tail keeps its live flame tip and the chest keeps the ember core. The concept and parts text below still describe the old salamander and is due a rewrite, together with the evolution lines.

**Concept:** A young salamander that walks upright like a kid wearing its first armour. It is curious and scrappy. Its body is warm orange skin over a cooled-magma spine, and its tail ends in a live flame, which is the one thing every evolution keeps.

**Silhouette keys (game camera):**
- A big round head with three flame-crest spikes.
- A pear-shaped body.
- A thick tail curving back to a bright flame tip.
- From above, the flame tip and the crest bracket the body, top and bottom.

**Parts:**

| Part | Shape | Notes |
|---|---|---|
| Head | wide, rounded, with a short flat snout | eyes set high and forward; three flame spikes (one big, two small) swept back |
| Torso | pear | cream belly plate; **aether core** in the middle of the chest |
| Back | 3 cooled-magma plates along the spine | dark rock (accent), separate pieces so they can glow at the seams later |
| Arms | short, with mitten hands | right hand = `hand_r`, holds weapons that are big for its size |
| Legs | stubby, with flat dark feet | |
| Tail | 3 segments, thick to thin | flame tip (glow) leans up and back |

**Palette:**
- Main `#F27333`, belly warm cream.
- Accent: cooled magma `#382924`.
- Glow: ember `#FF8C1F`.

**Motion:**
- A bouncy, slightly waddling walk.
- The tail sways opposite to the body.
- Idle: the crest flickers (glow pulse) and it breathes.
- Attack: a full-body lunge.
- Cast: rears back as the head lifts, and the core flares.

**Gameplay tie-ins:**
- Ember Bolt leaves from the mouth or chest, in the glow colour.
- Takes the Slash (Pyrefang) or Blunt (Magmaul) branch at level 15 (GDD 02).
