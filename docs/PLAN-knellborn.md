# The Knellborn: second floors under the four dungeons (Hard and up)

**Status: done (steps 427-452).** All four floors and bosses are built, and they join the Faults, Distorted runs and Overload.

Owner's ask (23 Dec 2026): from Hard, the dungeon in each of the four areas gets a second level you go down to after its boss. It is
a lot harder, has more puzzles in the dungeon's theme, and ends in a boss that shares some attacks with the one above. The four new
bosses tie together, and ask for movement, a working build and healing. They must also be usable by other modes, and give more to fight for weapon tech.

## 1. The story that ties them
Before the Zenith Sovereign there was one great bell in the sky. When it fell it broke in four, and each piece sank under a place where
aether had gone sour. Something grew round each: the **Knellborn**. While the Sovereign ruled, the pieces were silent. **Its fall on
Normal lets them ring**, which is also what opens Hard. So on Hard a stair stands open under each dungeon.

| Area | Under | Floor | Knellborn | Creature | Element |
|---|---|---|---|---|---|
| 1 | Drowned Spire | **The Sunken Belfry** | **Tolmarrow**, the Drowned Bell | a colossal hermit crab that wears its piece of the bell as a shell | Water |
| 2 | Blightroot Hollow | **The Wether Barrow** | **Bellwether**, the Rot Shepherd | a giant blighted ram, the bell hung at its throat | Dark |
| 3 | The Crucible | **The Strike Floor** | **Klaxon**, the Hammer-Tail | a scorpion machine the lab built round its piece; the tail is the clapper | Thunder |
| 4 | The Orrery Citadel | **The Nadir** | **Vesper**, the Folded Bell | a great night bat; hanging with its wings shut, it is the bell | Neutral (starlight) |

Region 4's three sanctums get no second floor (one per area). They can get one later: a floor is one `DungeonDef`.

## 2. What all four bosses share (and why it asks for skill, a build and healing)
- **The Knell** (at the end of every rotation, and at each phase change). It plants itself, raises a **bell-shell**, and tolls three times.
  - *Movement:* every toll sends a low ring across the floor. Jump it.
  - *Build:* the shell is a damage race. Each **different status** on the boss makes the shell take 12% more (up to four), so a build that
    works together breaks it. Broken before the third toll: "The bell cracks!", the boss is toppled and nothing rings.
  - *Healing:* not broken: the third toll takes a **fixed share of max HP** (35 / 45 / 55% by phase, on every mode) that no guard stops. It is shown from the
    first toll on ("heal above 45%"). Above that share you always live; below it you fall.
- **Bell-wounds.** A Knellborn's heavy blows leave a wound: 40% of what the blow took will be taken again after 6 s, unless you **heal that much
  first** (any source: disk, spell, leech, perk, a heal at full HP too). A wound never kills. So a quick heal is worth more than a late one.
- **The others ring back.** For every *other* Knellborn you have ever beaten, this one borrows that sibling's signature move from phase 2 on. The
  order is yours; the fourth is always the hardest, and pays most (one more roll and Bell Shard for each sibling heard).
- **The bell piece is the breakable part** (GDD 18): cracked open during its openings. Broken, its shell in a Knell is 30% thinner, and the kill pays one more roll.
- **The hold and the topple rule** are the Royals' (`RoyalPressure`, no guards, no circles). No adds at all.
- **Hard's extra attack** (`HardMove`) and the mode's shorter gaps apply as for every boss.
- **They carry their own arena:** a centre and a half-size in, everything else built by the boss, so Faults, the Wager and later modes can take them.

## 3. What all four floors share
- **Way in:** the dungeon's boss falls on Hard or up (any run; a Distorted or Overload one goes on as one below, step 452): a stair opens beside the return portal. "Yes"
  sweeps up the loot, writes the dungeon's clear, and builds the floor. Its own records id, timer and best time.
- **Three chimes.** The boss door is a gate with three locks. Each puzzle ends at a hand-bell; ringing all three opens it. Any order.
- **Shrine on arrival** (a fall never costs the climb down), a second before the boss. No Gate Disk; the way out leads to camp.
- **Harder:** enemies stand 3 levels over the floor above, and each room's last wave is led by an Elite. The hazards of the floor above, combined.
- **2 secrets**, one Hard-and-up treasure each. No tool (Starhook, Sunlens) is needed on floors 1-3: an old save may be on Hard without them.
- **Own look:** its own stone, light and props. A recoloured copy of the floor above is not enough (owner, region 3).

## 4. The floors

### The Sunken Belfry (region 1) - water, bells, storm
A bell tower built downwards. Green bronze, drowned stone, ropes going up into the dark.
1. **The Peal:** four bronze bells of four sizes. They play a phrase (light, swing and pitch); strike it back. Three phrases, 3, 4 and 5 long. A wrong bell sends a
   low ring across the room.
2. **The Tide Locks:** a flooded hall crossed on two sets of floats. Bronze floats stand when the tide is high, stone ones when it is low; wheels on four of the isles turn
   the tide. Read which way round you need it before you turn it.
3. **The Bell Rope:** pull the rope and the grille opens for 20 s: a corridor of shock panels and geysers, on a clock.
### The Wether Barrow (region 2) - rot, roots, a lost flock
1. **The Lost Flock:** six wisp-lambs that run *from* you. Herd them into the fold. 2. **Grave Lanterns:** a spore maze; lit lanterns show the safe path, for a while. 3. **Rootways:** turn root junctions so the sap reaches the bell.
### The Strike Floor (region 3) - circuits and current
1. **The Circuit:** a board of floor tiles you turn to carry current to the bell. 2. **Prism hall:** lasers and prisms, with the belts running. 3. **The Hammer line:** presses that fall to a beat; cross on the off-beat.
### The Nadir (region 4) - dark sky, echo, orbits
1. **The Unseen Bridge:** the floor is invisible; ring a bell and the echo shows it for a moment. 2. **Three rings:** turn the orrery's rings until the stars line up. 3. **The Eclipse walk:** cross in a moving shadow.

## 5. The bosses' own moves (S = shared with the boss above)
| | Tolmarrow | Bellwether | Klaxon | Vesper |
|---|---|---|---|---|
| Signature (what siblings borrow) | **Bell roll:** tucks into the bell and rolls three lanes, wall to wall; the last leaves it **overturned** (opening) | **The Drive:** three charges in a row; the last sticks its horns | **Hammerfall:** tail blows chase you, each with a ring | **Echo:** every blast lands twice, the second a beat later |
| S | geyser chase, tide cross, storm tiles (Leviathan) | poison rain, root lines, rot tide (Matriarch) | sweep, core vents, rails (Zero) | starfall, gravity well, orbit (Sovereign) |
| Close | claw slam: a cone, the claw sticks in the stone (opening) | horn hook | pincer snap | wing cut |
| Phase 2 | the hall floods: rings come in pairs | the ground rots behind it | the floor carries current by tiles | the lights go out; its eyes and your footing glow |
| Phase 3 | rolls leave water; storm tiles while it tolls | the flock's ghosts charge with it | the hammer never stops | the echo becomes a triple |

## 6. Rewards
- **Bell Shard** (one a kill, one more for each sibling heard and for a broken bell). It rings in the weapon you hold as you pick it up: that weapon type gains the tech of 200
  blows on the boss that dropped it. **Two uniques** per Knellborn, in the trigger language. Blightseeds as a boss.
- All four beaten: **The Whole Bell**, a relic you can get no other way.
- First clear: Epic or better, as every boss. Records, goals and Compendium as the others.
- Weapon tech: long fights and packs at your level +11 and up, so each hit is worth the most a hit can be (the ×1.5 enemy-level cap).

## 7. Build rows (one step each, shipped on its own)
| Row | What | State |
|---|---|---|
| K1 | Framework (stair, `UnderFloor`, `Knellborn`, pattern moves, Knell, wounds, echoes) + **the Sunken Belfry and Tolmarrow** | built (step 427) |
| K2 | **The Wether Barrow and Bellwether** | built (step 434) |
| K3 | **The Strike Floor and Klaxon** | built (step 438) |
| K4 | **The Nadir and Vesper**, The Whole Bell | built (step 445) |
| K5 | Knellborn in other modes: Fault Wardens (after PLAN-faults-2 C2), Distorted and Overload runs of the floors | built (step 452) |

## 8. For a playtest (best guesses nobody has played as a person)
- The Barrow: how hard the flock is to herd, the lanterns' glow (`GraveLanterns.GLOW`). The Strike Floor: how long the Test Circuit takes to read, the Hammer Line's three tempos
  (`HammerLine.STRETCHES`), how busy Klaxon's phase 3 is (`Tuning.KB_METRONOME`). The Nadir: how long the bridge's glass stays lit (`UnseenBridge.GLOW`), whether "folded" is understood,
  the Eclipse Walk's grace (`EclipseWalk.GRACE`), how dark Lights Out is (`Tuning.DISTORT_DARK_LIGHT`, shared with the Distorted "dark" rule).
- Distorted floors (step 452): the puzzles with the curses on (only plain runs were played through by the bot), and a hub with borrowed hazards in it.
- Fight lengths on their own floors at 1500 damage a second: Bellwether 172 s, Klaxon 195 s, Vesper 211 s. Rank times are provisional (`Records.TIMES`).
