# 02 · Creatures & evolution

You **are** the creature. There is no trainer and no partner. The creature you pick is the character you play.

## Starters (placeholder names and concepts, all original)
Any creature can use any weapon. The **specialty** type gains tech at 2× speed.

| Starter | Concept | Element | Specialty | Starting spell | Stat lean |
|---|---|---|---|---|---|
| **Cindrel** | A small salamander whose back is plates of cooling magma | Fire | Slash | Ember Bolt | STR / SPD |
| **Voltail** | A lanky ferret with a copper-coil tail that crackles | Thunder | Shot | Spark Lance | SPD / WIS |
| **Brinehorn** | A squat, shell-backed crab-tortoise that sweats frost | Water | Blunt | Frost Shard | DEF / HP |
| **Duskmote** | A moth-winged shadow pup with a glowing mote for an eye | Dark | Pierce | Shade Needle | WIS / SPI |

Starting stats (level 1), before equipment:

| | HP | MP | STR | DEF | SPI | WIS | SPD |
|---|---|---|---|---|---|---|---|
| Cindrel | 150 | 60 | 70 | 95 | 55 | 55 | 75 |
| Voltail | 135 | 80 | 60 | 85 | 60 | 70 | 85 |
| Brinehorn | 180 | 55 | 65 | 120 | 65 | 50 | 50 |
| Duskmote | 140 | 85 | 55 | 85 | 80 | 80 | 60 |

Each form has a **growth row** (stat gained per level). Example for Cindrel's base form: HP +14, MP +4, STR +3, DEF +3, SPI +2, WIS +2, SPD +2.

## Evolution: permanent and branching
- You start in your **base form**. Each evolution is a **one-time, permanent** change. That form is you from then on.
- Stages: **Base → Advanced → Apex → Mythic** (the Mythic stage is endgame).
- **On evolving:** your model, base stats, growth row, specialty, spell line and resistance profile change. **Your level, tech levels, gear and shards all carry over.** Stats are recalculated as the new form's base plus growth × level, so the evolution is felt immediately.
- At the **Evolution Shrine** in town (or at a shrine checkpoint in a dungeon), you see every form your creature could become, each requirement with a check or a cross, and a progress bar. Some requirements are hidden until you discover them (shown as `???`).

**Traits and ascendancy (step 170, Builds B7; GDD 22).** Every form has a **signature trait** (Cindrel: every 4th hit Burns; Pyrefang: crits add 2 s to a Burn on the enemy; Magmaul: each stun you land builds Fortified). On evolving you **pick 1 of 3 minor traits** for the new form at the Evolution Shrine (a "Choose a minor trait" row; an older evolved save gets the row at its next visit). The pick is permanent, like the branch. Earlier forms' traits stay active. Each evolved form also has an **ascendancy** sub-tree (Shardkeeper > Passive trees) with points from boss and dungeon feats.

### Requirement types
| Type | Example |
|---|---|
| Level | Level ≥ 18 |
| Tech | Slash tech ≥ 300 |
| Tech dominance | Blunt is your highest tech |
| Stat | STR ≥ 140 |
| Casting tech | Cast tech ≥ 200 |
| Quest | Finished "The Lost Ferry" |
| Dungeon feat (time) | Cleared Drowned Spire in under 20:00 |
| Dungeon feat (mode) | Cleared Drowned Spire on Hard |
| Kill feat | Defeated 3 Super Elites |
| Item | Holding an "Ember Core" (boss material; boss cores count from the bag's materials, e.g. the Gloam Core) |

A form unlocks when **all** of its requirements are met. If several branches are unlocked, you choose one. The others stay closed for this creature from then on, so the choice is part of your build.

### Example tree: Cindrel
```
Cindrel (Base)
├── Pyrefang (Advanced) ─ Lv 15, Slash tech ≥ 300, clear Drowned Spire (any mode)
│   ├── Infernal Duelist (Apex) ─ Lv 35, Slash ≥ 1100, SPD ≥ 180, clear Ashen Spire < 15:00
│   └── Cinder Warden (Apex) ─ Lv 35, Slash ≥ 900, Cast ≥ 600, quest "Keeper of Embers"
└── Magmaul (Advanced) ─ Lv 15, Blunt tech ≥ 300, STR ≥ 120, clear Drowned Spire < 20:00
    └── Caldera Titan (Apex) ─ Lv 35, Blunt ≥ 1100, DEF ≥ 220, clear Ashen Spire on Hard
```
Taking an off-specialty branch (Magmaul) changes your specialty to Blunt. This is how a player "pivots".

### Slice forms (as built)
| Form | Stage | Specialty | Spells | Base HP / MP / STR / DEF / SPI / WIS / SPD | Growth per level | Feel |
|---|---|---|---|---|---|---|
| Cindrel | Base | Slash | Ember Bolt, Minor Mend | 150 / 60 / 70 / 95 / 55 / 55 / 75 | 14 / 4 / 3 / 3 / 2 / 2 / 2 | small all-rounder |
| Pyrefang | Advanced | Slash | Ember Bolt, Flare Burst | 200 / 80 / 95 / 105 / 65 / 70 / 105 | 17 / 5 / 4 / 3 / 2 / 3 / 3 | fast, sharp; +200 Fire res |
| Magmaul | Advanced | **Blunt** | Flare Burst, Minor Mend | 250 / 65 / 110 / 135 / 70 / 50 / 60 | 21 / 4 / 4 / 4 / 3 / 2 / 1 | big, slow, tough; +100 Ground res |

- **Where:** the **Evolution Shrine** in camp, or a dungeon shrine once you've rested at it (use it a second time).
- **The page** (step 350) lists both branches; every row opens, ready or not. A row's card gives the form's **archetype** (Cindrel All-rounder, Pyrefang Skirmisher, Magmaul Bruiser), its blurb and a short playstyle, the requirement checklist, and lights your stat column with the change if you evolved now. Selecting it opens the form's own page: who it is and what changes (specialty), its **skill tree** (summary of hubs and keystones, then a read-only map of every node: nothing can be bought there), its spells (new / kept / given up), its signature and minor traits, the requirements, and **Evolve into X** (only when ready). Evolving asks once more and names the branch that will close.
- **When a branch opens** a message says so (once per form). On evolving the body, spells and stats change on the spot and HP/MP refill. Level, tech, gear, shards and records stay.
- **Pacing in the slice:** one full run takes a Slash player to about Lv 9 and Slash tech 300+, so Pyrefang usually opens on the second run. Magmaul asks you to have trained Blunt (off-specialty, so twice the hits), to reach STR 120 (gear, chips or the Shardkeeper) and to have cleared the Spire in under 12 minutes.

Each starter has about 2 Advanced, 4 Apex and 2–3 Mythic forms in the full game, around 36 forms in total.
