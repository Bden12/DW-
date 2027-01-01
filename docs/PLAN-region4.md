# Region 4 plan: the Skyreach Isles, three Royal sanctums and the Orrery Citadel

**Status (21 Dec 2026): built (steps 299-344).** Left over: region 4's shot is defined but not cut into the trailer (docs/trailer/README.md). The owner's choices from the planning session are recorded
as given. Each row in the status board is one fresh session: `lean-session` + `session-sync` first, claim the next free
step number (write "plan row R4-xx" in the claim), then the skill named. **Claude Code sessions run on Sonnet with Opus
as the `advisor`** (CLAUDE.md); the Model column says how much design a row holds. Merge each verified row to `main`
before a row that depends on it starts. Open choices for the owner are in **Decisions** at the end. Each has a default,
and the rows build the default unless the owner picks otherwise. All names are placeholders (D1).

## The brief (from the owner, 20 Dec 2026)
- **The final area before endgame**: the hardest and most interesting area yet.
- It should **require great movement skills and great build tuning**.
- **Zelda-like dungeons and field**: puzzles, and everything ties together.
- **Extremely varied enemies with real mechanics**, which are **final forms of monsters from the earlier regions**.
- **Setting: a celestial wilderness.**
- **The boss is a clear step above**, and the player must first kill **three Royal Celestial mini-bosses**, each at
  least as hard and unique as the earlier dungeon bosses.
- **The final boss is their master**: way harder and more interesting. It **uses each Royal's moves on rotation as well
  as its own**, and demands great positioning and movement while still finding ways to deal damage.

### The owner's picks (planning session, 20 Dec 2026)
| Question | Pick |
|---|---|
| How movement is raised (no dodge / dash / stamina stays) | **Zelda-style tools**: not a dodge, so the rule holds |
| How many tools | **Two**: the **Starhook** (won in the field) and the **Sunlens** (won from the Sun sanctum) |
| Where the Royals live | **Three sanctums + a citadel**: the field is an overworld hub with three sanctum-dungeons; all three Royals dead opens the master's citadel |
| Sanctum order | **Fixed start**: the Sun sanctum is always first and gives the Sunlens; Moon and Star then require it (D4: those two in either order) |
| Setting | **Sky isles**: floating islands over a cloud sea, star-bridges, aurora; the approved warm-sun lighting stays (**changed by the owner at step 349: region 4 is lit by night**, see "Night look") |
| The Royals | **Sun, Moon, Star** |
| The master's fight | **Orrery rotation**: three rings turn round it; the aligned ring decides which Royal's move it borrows |
| Regular cast | **Final forms + 3 new**: Ascended forms of earlier kinds, plus one Royal guard kind per Royal |
| How builds are tested | **Hard stat checks**: bigger HP and damage, resistances matter; under-geared shows |
| Hazards | **One set per Royal**, combined in the citadel |
| Difficulty | **Royals harder than Specimen Zero (~1.3×); the master is a deliberate wall on Normal (~3×)** |
| Size | **~2-2.5 h first run** on Normal |
| What the master's clear opens | **The mode chain, full campaign first**: Hard opens only after the master falls on Normal; each later mode needs the master on the mode before |

## The story reason
EvoShard's shards fall from somewhere. **The Skyreach Isles** are where they come from: islands of the old sky that
broke loose and drift above the cloud sea. **The Zenith Sovereign** keeps the great orrery at the isles' heart. The
orrery grinds starlight into aether, and the aether falls to the world below as shards. Its three Royal Celestials, the
**Solarch** (Sun), the **Lunarch** (Moon) and the **Astrarch** (Star), each guard one sanctum. The orrery has soured, as
every dungeon does. The soured aether that turned the Spire, the Hollow and the lab came down from here, so the region's
regulars are the **final forms** of creatures the player has met: what they become at the source. (Proposed; D1.)
- **Look rule:** fields and dungeons stay mythic-natural, so this is natural celestial wild, never tech. White stone,
  gold-veined crystal, cloud, aurora, star-glass trees. The camp keeps sole claim to alloy and holo.
- **Night look (changed by the owner, step 349).** Planned as a golden hour; the region is now lit by night (`RegionDef.look` `"night": true` → `WorldLook.NIGHT_OUTDOOR_LOOK` / `NIGHT_DUNGEON_LOOK` / `NIGHT_SKY`: a cool silver moon at the sun's angle, indigo sky light, dark navy fog), over the starry deep under the isles (`sky_void.gdshader`). Was: `OUTDOOR_LOOK` and `DUNGEON_LOOK` are unchanged. Aurora and
  starlight count as aether, the only things that glow. Foliage tints go through `srgb_to_linear`.

### Palette (fixed before any model or look row)
| Thing | Colour and shape | Why |
|---|---|---|
| Star anchors (Starhook targets), safe bridges, a sun-dial or mirror the player has lit | **blue-white** star glyph, steady | blue = safe/friendly |
| Sun hazards (sunbeams, glare, flares) | **gold-white** light; the part that hurts gets a **red** edge, and a red dashed line during the warning | red = danger; gold alone is scenery |
| Moon hazards (gravity wells, tide rings) | **silver-violet** swirl with a **red** inner ring where it hurts | never blue: blue means safe |
| Moonlight bridges | pale silver, solid; **red flicker + a chime** 1.0 s before they fade | shape, colour and sound together |
| Star hazards (falling stars, constellation lines) | white star points; impact ring and live lines **red** | danger |
| Ascended enemies | their old palette under **gold-white star seams** and a faint halo | reads as "the same creature, finished" |
| Royal and master tells | the Royal's colour flares, then the **red** area/line | GDD 18 tell |

## What is different on purpose
| | Region 3 | **Region 4** |
|---|---|---|
| Field shape | a campus ring round the dome | **an overworld hub**: a central isle (waystone, the orrery always visible above) with three sanctum isles reached by Starhook chains, star-bridges and updrafts; side isles hold secrets that need the Sunlens (revisits pay) |
| What opens the dungeon | three relays + the Lockdown Siege | **the Starhook trial** in the field opens the sanctums; **three Royal seals** open the citadel |
| Dungeons | one (the Crucible) | **four**: three sanctums (~15-20 min each) + the Orrery Citadel (~30 min + the master) |
| Movement | jump courses, lasers, launch pads | **Starhook chains in the air, Sunlens puzzles, fading bridges, low gravity, falls into the cloud sea** |
| Signature hazard | lasers | **three sets**: Sun (light and heat), Moon (gravity and tide), Star (starfall and constellation lines) |
| Enemies | robots + experiments | **Ascended**: the final form of an earlier line, each with a new mechanic; three Royal guard kinds |
| Bosses | 2 mini-bosses + Specimen Zero | **3 Royals (each a full GDD 18 boss) + the Zenith Sovereign** |
| Size and time | ~560 cells, 30-40 min | **~2-2.5 h**: field ~30 min, sanctums ~15-20 min each, citadel ~30 min + the master |

## Level band (default; Decision D5)
- The Crucible is 38-52 on Normal (`AETHERWORKS_LEVEL_BONUS = [8, 8, 8, 8]`).
- **Default:** a new `Tuning.SKYREACH_LEVEL_BONUS`, one entry per `Enums.Mode`. The field is **54-58**, the Sun sanctum
  **55-60**, the Moon and Star sanctums **58-63**, the citadel **62-68**. Royals are +3 and the master +5.
- Every region-4 boss is level 50 or more, so Hard and above drop Blightseeds (GDD 11). That is the endgame hand-off.
- **R4-27 (balance) sets the band from the measured arrival level** after a Crucible clear (the R3-19 baseline).
  Step 343 measured at least Lv 50-51 (the entry fixture says 54) and at least 56 at the master, so on Normal the Royals stand
  up to 5-7 levels over the player and the master up to 8-9. The band is kept for now: lowering it is the owner's call (GDD 09 "Region 4 balance pass").

## The two tools (GDD 03: no dodge, no dash, no stamina, still holds)
Both tools sit on one new **Tool** action. A pad button or key uses the selected tool, and the d-pad or number keys
switch between them, Zelda-style (D3). Prompts come from `PlayerInput.short_name`. Each tool is a `ToolItem` saved in
`PlayerProgress` (read with a default) and listed in the Compendium.

### Starhook (won in the field, from the Starhook trial)
- **Targets fixed things only:** star anchors (blue-white glyphs), crater stars left by falling stars, and hook points
  on some enemies (the Starshell Sentinel's shell). Never a free point in space, never an arbitrary enemy.
- **Zip:** aim at an anchor within **14 m** in line of sight (a soft lock, like the gun's light assist). Press to fly
  along a short arc to it in **0.35-0.6 s**. It is a smoothed flight with its own stage, never a teleport (`MoveFeel`,
  `DrawnFrame`; `snap_visual` is not needed because nothing jumps). At the anchor you hang **0.6 s** to chain
  another hook or drop. **Usable in the air:** chains of anchors over the cloud sea are the region's movement test.
- **Pull:** on light objects (crystal blocks, mirror carts, shell plates) it pulls the thing to you instead.
- **Combat rule:** it is not an escape. Normal fight rooms have no anchors. Arenas place them on purpose (the Lunarch's
  isles, the master's phase 3), so using them well is the skill. It cannot be used while jolted, Bound or guarding, the
  same rule as jumping.
- **Sizing (unit test, like the jump reach and low-beam tests):** anchor gaps ≤ 14 m, a hang plus re-aim window
  ≥ 0.6 s, and no chain longer than 5 without a platform. Bot waypoints get a `hook` kind.

### Sunlens (won from the Solarch; the Sun sanctum always comes first)
- **Aim** uses the gun's aim mode (`AIM_STRAFE_SPEED`, the reticle) and **holds a beam of sunlight** (18 m, stops at walls).
- **Lights** sun-dials (switches), burns thornglass (breakable walls), powers mirrors (the beam reflects on), **reveals
  hidden star anchors** (secrets), and fades shadow-veils.
- **On enemies:** no damage. It gives **Blind for 1.5 s**, with a 6 s cooldown per enemy, and it opens weak points that
  say so (the Solarch's mane, the Prism Sentry's lens, the master's sun gem). D8.
- Costs no MP. It cannot be held while swinging, the same as aiming.

## Builds: hard stat checks (owner's pick), measured
Stats stay % shares, never flat (GDD 22). "Hard" is a number the balance row checks, not a feeling:
- **Regulars:** about **+30% hits to kill** over the Crucible at the same weapon tier, and **+20% damage**. Packs as
  large as the Crucible's (warbands 8-10); attack slots do not grow.
- **Elements bite:** Sun moves are Fire, Moon moves Water, and Star moves Thunder (D2: no new Light element). Royal and
  master blows deal about a **35% bigger share to an unresisted player** than Specimen Zero's. Each sanctum's shop
  stock and chests carry that element's resistance chip, so arriving with the right resistance is the tuning.
- **Gear check by band:** the balance pass states the item level and the % shares a Normal player needs to clear each
  Royal and the master. Under that, it's a wall. That is intended (the owner's pick). No number of tries is a target (step 712).
- **A soft enrage on the master only:** in phase 3 the orrery speeds up by 10% every 30 s (D9). It checks damage
  without a hard timer.

## The cast (12: 9 Ascended final forms + 3 Royal guards)
Each **Ascended** kind is its own kind with a `base` (step 125's rule). It inherits the brain and overrides stats,
element, moves, model and one new mechanic. It changes the question, never just the colour. Region 4 gets its own
recipe set (`Encounter.SETS.skyreach`); every `Encounter.RECIPES` entry is buildable (ranged flyer, swarm, mimic,
commander).

| Kind | Role | Final form of | What it asks of you |
|---|---|---|---|
| **Cloudmaw** | ambusher | Siltmaw (R1) | swims in the cloud sea under the isles. A shadow on the ground grows for 1.0 s, then it breaches through the platform edge. Stand back from the edges |
| **Starshell Sentinel** | guard | Brinecrab Sentinel (R1) | its shell **reflects shots**; the **Starhook tears the shell off** (Exposed 4 s). Teaches the hook in fights |
| **Skyrake** | diving flyer | Gullrake (R1) | marks a red line on the ground, then dives down it. Two dive in a cross on Hard |
| **Aurorawing** | ranged flyer | Stormwing → Sporewing (R2) | draws **aurora curtains** (walls of light that Chill on contact) to cut the arena into lanes |
| **Zenith Marshal** | commander | Warcaller → Bogmarshal (R2) | plants a banner that gives its pack **one Royal aspect** (Sun: Burn on hit; Moon: pull on hit; Star: a shock link). Break the banner or kill it first |
| **Starmote** | swarm | Leechling → Splicerling (R2/R3) | hatch from fallen-star husks, latch and drain MP. When one dies, the others in 4 m **flare** (a small blast), so kill them apart or all at once |
| **Comet Toad** | brute | Gloomtoad → Voltoad (R2/R3) | leaps off-screen. A red ring follows you, locks for 0.8 s, and it lands as a crater (a temporary star anchor) |
| **Voidstalker** | emerger / grappler | Rootstalker → Cablestalker (R2/R3) | travels along **moonlight paths**, surfaces, snares (Bind 1.5 s, the 0.8 s red ring) and drags you **toward an edge**, stopping at its warn line, never off it |
| **Prism Sentry** | ranged (rooted) | Sentry (R3) | a light turret. Its beam **reflects off arena mirrors**; Blind it with the Sunlens, or turn a mirror, to send the beam back at it |
| **Dawn Lion** | Sun guard (new) | – | a sunlit pouncer. Standing in its glare heats you (Burn after 1.5 s), so fight it in shade |
| **Tidemoth** | Moon guard (new) | – | drifts and pulses **gravity rings** (pull, then a push): positioning with the edges |
| **Starstag** | Star guard (new) | – | links its antlers to star nodes; the **constellation lines** between them go live in sequence. Break nodes with the hook |

- **Mimic:** star-glass chests that are Starshell Sentinels on the field (D6).
- **Bind rule** (region 2): no Voidstalker in a room with a Bind hazard on Normal; Bind never stacks past 1.5 s.
- **Edge rule:** no enemy move pushes or drags the player off an isle; drags and knockbacks stop at the warn line. Falls
  come only from the player's own movement (cloud-sea fall return: back to the last safe ground, 8% max HP; D10).

## Hazard sets (GDD 14; three themed sets, one per Royal)
Every hazard warns before it hurts, deals a share of max HP that its element's resistance cuts, hurts players only,
has its own map shape and is taught alone first, then combined.

| Set | Hazard | Pattern | Effect |
|---|---|---|---|
| **Sun (Fire)** | **Sunbeam** *(signature)* | a light line from a sun-eye that **reflects off mirrors**. Mirrors turn on a cycle or by Sunlens puzzle; the warning is a red dashed line on the floor 0.7 s ahead | 12% max HP + Burn |
| | **Glare zone** | sunlit patch: 1.5 s inside heats you (a rising shimmer + sound), then Burn stacks; shade is safe | Burn |
| | **Solar flare** | erupting point (1.0 s warn) | 10% + Burn |
| **Moon (Water)** | **Gravity well** *(signature)* | a violet swirl pulls toward its centre (red inner ring) for 2 s, then pushes out | 8% at the centre, the pull is movement |
| | **Moonlight bridge** | solid → red flicker + a chime 1.0 s → gone 2 s, on a phase cycle | a fall into the cloud sea |
| | **Tide ring** | a low wave expands from a point: jump it (the low-beam sizing rule: 0.5 m, ≥ 4 m/s) | 10% + Chill |
| | **Low gravity** (zone) | jumps float: about 1.6× hang, the same height cap | movement only (courses sized for it) |
| **Star (Thunder)** | **Falling star** *(signature)* | red impact ring 1.2 s, then it lands; the **crater is a star anchor for 6 s** | 14% + Shock |
| | **Constellation line** | lines between star nodes go live in sequence (laser-gate timing); low lines are jumpable; the hook breaks a node | 12% + Shock |
| **Field** | **Cloud gap / updraft** | fall return (D10); updraft columns lift you 6 m | movement |

## Puzzles: the Zelda part
- **Kit** (beside the region 2 and 3 kits in `scripts/world/puzzles/`): star anchors, mirrors (turnable; the Sunlens
  and sunbeams reflect), sun-dials (lit = on), thornglass (burns), moon-phase plates (switch which bridges are solid),
  constellation boards (hook the nodes in the order a wall mural shows), hook-pull blocks (Zelda push blocks, pulled).
- **Each sanctum teaches its tool or set, then twists it**, like a Zelda dungeon: first a room with the mechanic alone,
  then with a fight, then combined with the earlier tool. One dungeon item use is required to reach the Royal.
- **Ties together:** field side isles have sun-dials and hidden anchors that only open after the Sunlens (revisit pays:
  chests, schematics, a Waystone). The citadel's three wings each echo a sanctum, and its door holds **three Royal seals**.
- **Lab terminals → star murals:** reading a mural studies a kind (+10% damage to it for good, as region 3's
  terminals), or hints a puzzle's order.

## The field: the Skyreach Isles (~30 min)
- **Arrival isle** (portal, waystone) → **the central isle** (the hub; the orrery hangs in the sky, always in view).
- **The Starhook trial** (a short field shrine: three rooms teaching zip, chain and pull, with a guard pack) wins the
  Starhook. The three sanctum isles are reached only by hook chains, so the trial gates everything.
- **The Sun isle** opens first. **The Moon and Star isles'** bridges are veiled in shadow that only the Sunlens fades
  (that is how the fixed start is enforced on the map, not by a locked door).
- Packs in recipe order across the spokes; the hunt, the Rampager (an Ascended Rampager) and field events from `FieldArea`;
  4 side isles with secrets (2 need the Sunlens); a Celestial NPC (lore, the sanctum order).
- **No siege** this region (the sanctums are the gate; D7).

## The sanctums (~15-20 min each; small `dungeon`s with their own records)
Each has: a TileLayout map, 2 secret walls, 2 shrines, one ambush, its hazard set taught then combined, one dungeon
event spot, its tool used, and **the Royal at the end**. A clear stores the Royal's seal and opens the return portal.

| Sanctum | Teaches | Twist | Royal |
|---|---|---|---|
| **Dawn Sanctum** (Sun, always first) | sunbeams and mirrors, glare and shade, hook chains | win the **Sunlens** from the Solarch, then leave through a lens puzzle (use it at once, as Zelda does) | the Solarch |
| **Moonwell Sanctum** (Moon) | gravity wells, fading bridges, low gravity | a moon-phase plate flips the whole floor's bridges; the hook is how you cross when a phase catches you | the Lunarch |
| **Starfall Sanctum** (Star) | falling stars, constellation lines, crater anchors | a corridor where the only anchors are the craters, so you jump between where stars just fell | the Astrarch |

## The Royals (each a full GDD 18 boss; at least Specimen Zero's equal, ~1.3×)
Every Royal has: a tell → an attack → an opening its own move creates, a break gauge, a breakable part with a payoff, three
phases (1 / 0.65 / 0.3) that change the arena, its sanctum's hazards combined, and no padding adds. **Each Royal's moves
are built as reusable units** (row R4-04), because the master calls them.

### The Solarch (Sun; Fire) — a great winged lion with a corona mane
- **Arena:** a round sun-court with 4 shade pillars and 4 turnable mirrors.
- **Signature moves (borrowed by the master):** **Corona Beam** (the mane flares for 0.9 s; a beam sweeps and reflects
  off the mirrors, so where the mirrors point decides where it is safe), **Sunfall Pounce** (it leaps; a red circle for
  0.8 s; a molten ring is left behind for 4 s).
- **Own moves:** **Glare** (the court heats, and only the pillars' shade is safe; 2.5 s warning).
- **Opening:** after Corona Beam the mane dims and it pants for 2.5 s (×1.5 damage, break ×2).
- **Breakable part: the corona mane**, hit from behind or while it pants (the player has no Sunlens yet in this fight).
  Broken: no beam reflections, Glare halves.
- **Phases:** 2: the mirrors start turning on their own. 3: the pillars crack and fall one by one, so shade shrinks.
- **Drop:** the **Sunlens**, the Sun seal, and its unique.

### The Lunarch (Moon; Water) — a vast moon moth with crescent wings
- **Arena:** five isles over the cloud sea, joined by moonlight bridges that fade on its phase; star anchors on the rims.
- **Signature moves:** **Gravity Well** (it drops a well under you: pull 2 s, then a push), **Tide Ring** (a low wave you
  jump, two at once in phase 3).
- **Own moves:** **Mirror Phase** (it splits into two moon copies; the real one casts a shadow on the ground; copies hit,
  but take no damage; the Sunlens shows the real one at once).
- **Opening:** after Tide Ring it folds its wings and sinks to the isle for 2.5 s.
- **Breakable part: the moon-disk on its back** (reachable only from a hook anchor above it). Broken: no more copies.
- **Phases:** 2: bridges fade faster and it moves between isles (by flight, never a cut). 3: low gravity over the whole
  arena; jumps float, so tide rings and wells read differently.

### The Astrarch (Star; Thunder) — a stag whose body is a constellation
- **Arena:** a star-map floor with 6 star nodes, and the open sky above.
- **Signature moves:** **Starfall** (a volley of falling stars with red rings; the craters are hook anchors),
  **Constellation Lines** (it links the nodes and lines go live in sequence; low ones you jump).
- **Own moves:** **Comet Charge** (a red lane for 0.8 s, then it charges; a miss into a wall pins its antlers for 1.6 s).
- **Opening:** the pinned antlers, and after Starfall it kneels to draw the next volley (2 s).
- **Breakable part: the antler crown** (hook-pull a burning star from a crater into it, or hit it while pinned).
  Broken: lines go live two at a time instead of all.
- **Phases:** 2: the nodes start moving round the rim. 3: Starfall never fully stops, so you fight between craters
  and use them to cross the lines.

## The Zenith Sovereign (the master; a deliberate wall on Normal, ~3× Specimen Zero)
- **Arena: the orrery** at the citadel's top: a central dais with **three concentric rings** (gold Sun, silver Moon,
  white Star) turning at different speeds round it. Each ring carries its Royal's emblem.
- **The rotation:** each cycle, whichever ring's emblem **aligns with the Sovereign** (a long glow, a chime per ring:
  shape, sound and colour) decides **which Royal's signature move it borrows next**, between its own moves. The
  rings' speeds are readable, so a good player sees the next borrowed move coming.
- **Own moves:** **Zenith Lance** (a pillar of light at your spot, then two more where you will be: it forces movement),
  **Orbit** (spheres circle it at a radius that sweeps outward; you stand between them or jump the low ones),
  **Crown Pull** (it turns the whole floor a quarter turn, carrying you and the hazards with it).
- **Opening its own move creates:** after a borrowed move, **the aligned ring locks to it for 3 s**, tethering it. Its
  core is open (×1.5 damage, break ×2). The player's job is to survive the move in a spot that lets them reach the
  core in time: positioning **is** the damage.
- **Break gauge**, and the **breakable part: a crown of three gems**, one per Royal. Breaking a gem **removes that
  Royal's moves from the rotation** (that ring goes dark), so **the player chooses which Royal to silence first**.
  Each gem is reachable only during a matching opening (the Sun gem with the Sunlens, the Moon gem from a ring anchor,
  the Star gem with a hook-pulled star).
- **Phases:**
  1. **Alignment (1 → 0.65):** one borrowed move a cycle, its own moves between.
  2. **Conjunction (0.65 → 0.3):** **two rings align at once**, so it combines moves: a Gravity Well that drags you
     into a Corona Beam's path; Starfall over Tide Rings; Comet Charge through Constellation Lines.
  3. **The orrery breaks (0.3 → 0):** the arena shatters into **floating isles** over the cloud sea, joined only by star
     anchors and moonlight bridges. All three Royals' moves come in quick rotation (minus broken gems). You cross with
     the Starhook and open its last shield with reflected sunlight. The soft enrage starts here (D9).
- **No padding adds.** The **Royal echoes** come at 50% and 20%: an afterimage of one Royal does that Royal's signature
  move once and vanishes; killing it first (it has little HP) stops the move. That is a job (GDD 18 allows adds that
  gate something).
- **Retries:** a shrine and waystone at the orrery's door (D11). A wall needs quick, cheap retries.
- **Drop:** the Zenith Core (an Epic or better on a first clear), its unique, Blightseeds on Hard+ (its own pool), and
  **the next mode** (below).

## The mode chain (owner's pick: full campaign first)
- **New rule:** Hard opens only after the Zenith Sovereign falls on Normal. Very Hard opens after it falls on Hard,
  Nightmare after Very Hard, and Overload after Nightmare (D7 for Overload).
- **Today's code:** `PlayerProgress.mode_unlocked` works the unlock out from the **Drowned Spire's** record
  (`best_mode >= m - 1`) every time it is asked. There is no saved flag, so changing the dungeon id would **re-lock
  Hard on every existing save**.
- **So R4-26 adds a saved `modes_unlocked` set.** On load it is seeded from the old rule (a save that had Hard keeps
  Hard), read with a default, and covered by a unit test with an old-format dict. From then on only the citadel's
  record grows it.
- **As built (step 341):** grandfathered, as above: a save without the list is seeded once from the Spire rule; the
  list is always written after that, so a later Spire clear never reseeds it. A Nightmare kill opened nothing until step 400 (Overload
  is not a mode). Merged after step 339 put the Sovereign in the citadel's arena, so Hard is reachable.
- **Sequencing:** the switch flips **only after R4-23 and R4-24 (the master and its rewards) are merged and verified**. Until then the Leviathan
  still opens Hard, or Hard would be unreachable.
- **What moves with Hard:** the `--late` bot run (it plays Hard, so its fixture needs the new flag), Hard-only content
  (Prototype Elites, Blightseeds, the hidden dungeon) becomes post-campaign, the unlock banners in
  `TestArena._on_portal_used`, the Compendium's unlock lines (`compendium_pages.gd`), `build_targets.gd`, the Mode
  Stone's text, GDD 10 and the unit tests that assert the Leviathan opens Hard.

## Status board (stages and batches)
| Row | Stage / batch | Step | Skill(s) | Depends on | Check | Model | Status |
|---|---|---|---|---|---|---|---|
| R4-00 | **Plan** | this plan | `region` | – | unit | big | ✅ step 298 |
| R4-01 | **A Foundations** (parallel) | **Region framework for four dungeons:** `RegionDef.skyreach()` with a `sanctums` list + the citadel (`RegionDef` has one `dungeon_script` today), records ids, seals, `SKYREACH_LEVEL_BONUS`, `unlock_after` = the Crucible, placeholder field, bot `--region skyreach` | `region` | region 3 rows merged | unit + `--smoke` | big (advisor once) | ✅ step 302 |
| R4-02 | A | **Starhook:** Tool action + tool select, `ToolItem` save field, star anchors, the zip/hang/pull, the combat rule, the sizing unit test, bot `hook` waypoints | `jump-course`, `settings-option` (bindings) | – | unit + filmstrip | big (advisor once) | ✅ step 299 (the pull on light objects: built in step 311, R4-06) |
| R4-03 | A | **Sunlens:** the aim beam, mirrors, sun-dials, thornglass, hidden anchors, Blind on enemies | `ui-feature` (reticle) | R4-02 (Tool action) | unit | medium | ✅ 303 |
| R4-04 | A | **Royal move kit:** boss moves as reusable units (tell, attack, opening, hit test) that a boss runs and another boss can borrow. Specimen Zero is one 1,300-line class with its moves inline; don't refactor it, build the kit new | `enemy-kind` | – | unit | big (advisor once) | ✅ step 299 |
| R4-05 | A | **Look sheet:** sky-isle terrain, cloud sea, aurora, star-glass trees, art README entries, palette above | `creature-model`, art README | – | `render.sh` Vulkan | medium | ✅ step 299 |
| R4-06 | **B Cast** | Ascended batch 1: Cloudmaw, Starshell Sentinel, Skyrake | `enemy-kind`, `creature-model`, `creature-animation`, `sfx` | R4-02 (shell pull) | unit + `anim_sheet` + `hitbox_audit` 0 | medium | ✅ step 311 (Cloudmaw breach never shoves; Starshell shell reflects shots, the Starhook pull tears it off: Exposed 4 s; Skyrake crosses on Hard; `Ascended1`, `ShellPlate`, `Starhook.pick_pull`) |
| R4-07 | B | Ascended batch 2: Aurorawing, Zenith Marshal, Starmote | same | – | same | medium | ✅ step 304 (aurora curtains, aspect banner, star flare; placed by R4-13 recipes: `Encounter.REGION4_KINDS`) |
| R4-08 | B | Ascended batch 3: Comet Toad, Voidstalker, Prism Sentry | same | R4-03 (mirrors) | same | medium | ✅ step 312 (comet drop + crater anchor, edge-stopped drag, mirror beam with Blind and backfire; `Encounter.REGION4_KINDS`) |
| R4-09 | B | Royal guards: Dawn Lion, Tidemoth, Starstag | same | – | same | medium | ✅ step 305 (moves in `royal_guards.gd`; placement waits for the sanctums; placed in step 346: the Tidemoth in the Moonwell hall's waves, the Starstag in the Starfall hall's second wave (it has no Shock lines there), the Dawn Lion already in the Dawn and the citadel; the three kinds now have `Encounter.ROLES`) |
| R4-10 | **C Hazards** | Sun set: sunbeam + mirrors, glare zone, solar flare; gallery; minimap shapes | `dungeon` (step 3), GDD 14 | R4-03 | unit + `hazard_gallery` | medium | ✅ step 313 (`SunHazard`, `DungeonBase._sun`; placed by the Dawn Sanctum, R4-15) |
| R4-11 | C | Moon set: gravity well, moonlight bridge, tide ring, low gravity (course sizing test) | same | – | same | medium | ✅ step 306 |
| R4-12 | C | Star set: falling star (crater anchors), constellation lines; cloud gap and updraft | same | R4-02 | same | medium | ✅ step 314 |
| R4-13 | **D Field** | Skyreach Isles: map, hub, the Starhook trial, spokes, packs, events, chests, NPC, waystones, side isles | `field-area` | R4-01, R4-02 | `--region skyreach` | big | ✅ step 321 (80x60 map from `tools/skyreach_map.py`; trial: altar, zip, chain, pull latch + guard pack; Dawn open, Moon/Star bridges under `ShadowVeil`s the Sunlens fades; hook links in `SkyreachField.HOOKS`; `sanctum_doors`, `door_used(key)`, `return_point_for(key)` for R4-15/17/19; one `SkyGap` hazard over the cloud sea; recipes `sky_*`, `Encounter.SETS.skyreach`) |
| R4-14 | D | Portal entry (listed after the Crucible's clear; goals) | `region` (`portal-entry.md`) | R4-13 | `--smoke` | small | ✅ step 332 |
| R4-15 | **E Sanctums** | Dawn Sanctum (map, puzzles, hazards, secrets, ambush) | `dungeon` | R4-10, R4-13 | `--region skyreach --at sun` | big | ✅ step 322 (`DawnSanctum`; the court is empty, `debug_grant_sunlens` stands in for the Solarch; `TestArena.dungeon_key` picks the sanctum) |
| R4-16 | E | **The Solarch** (+ Sunlens drop) | `enemy-kind`, `dungeon` | R4-04, R4-15 | boss runs | big (advisor once) | ✅ step 329 (`Solarch`; `CoronaBeam`, `SunfallPounce`, `MoltenRing` kit moves + its own `Glare`; `solarch` model; `Tuning.SOL_*`; `DawnSanctum.grant_sunlens`, `fall_pillar`, `wake_court_flares`; `boss_hits boss=solarch`; GDD 18 "The Solarch") |
| R4-17 | E | Moonwell Sanctum | `dungeon` | R4-11, R4-16 | `--at moon` | big | ✅ step 323 (`MoonwellSanctum`, map `tools/moonwell_map.py`; empty five-isle arena for R4-18; entered by key through `TestArena.dungeon_key`) |
| R4-18 | E | **The Lunarch** | `enemy-kind` | R4-17 | boss runs | big | ✅ step 330 (`Lunarch`, kit moves `GravityWell` / `TideRing`, `MoonCopy`; GDD 18 "The Lunarch") |
| R4-19 | E | Starfall Sanctum | `dungeon` | R4-12, R4-16 | `--at star` | big | ✅ step 324 (`StarfallSanctum`, map in `tools/starfall_map.py`; crater corridor, `ConstellationBoard`, thornglass for the Sunlens, empty arena with 6 nodes `arena_node_points`; `TestArena.dungeon_key` picks a sanctum; bot `--region skyreach --at star` grants both tools itself) |
| R4-20 | E | **The Astrarch** | `enemy-kind` | R4-19 | boss runs | big | ✅ step 331 (`Astrarch` over the kit: `StarfallMove`, `ConstellationLines`, `CometCharge` `to_wall`; `StarCrater` pullable stars; crown, openings, rim phase, trickle; HP x1.32 / blows x1.33 of Zero; bot `--at star` fights it; GDD 18) |
| R4-21 | **F Citadel** | The Orrery Citadel: three wings echoing the sanctums, the seal door, both tools combined, the orrery-door shrine | `dungeon` | R4-18, R4-20 | `--at citadel` | big | ✅ step 333 (`OrreryCitadel`; arena contract in GDD 09) |
| R4-22 | F | **Zenith Sovereign A:** orrery arena and rings, own moves, the borrowed rotation (phase 1), the opening, break gauge, crown gems | `enemy-kind` | R4-21 | boss runs | big (advisor once) | ✅ steps 334 + 339 (hookup: arena room, `--at orrery` bot) |
| R4-23 | F | Zenith Sovereign B: Conjunction combos, the shattered-isle phase 3, Royal echoes, soft enrage | `enemy-kind` | R4-22 | boss runs | big | ✅ step 342 (GDD 18 part B: lead ring locks, combined blows x0.6, echoes wait-on, shield by reflected light, enrage cap per mode) |
| R4-24 | F | Rewards, records, goals, uniques, Blightseed pools, Compendium pages | `item-economy` | R4-23 | unit | medium | ✅ step 340 (`Tuning.ZENITH_CORE` ×2 for a crownless kill, Epic+ on the citadel's first clear, uniques Orrery Gear and Zenith Crown, `BlightSeeds` (GDD 11 chances; Sovereign pool force/blast/relic; rolled for any boss with uniques, no seed item is spent yet), goals zenith_sovereign / sovereign_crownless / citadel_hard / citadel_fast, provisional citadel record times; the mode chain stays R4-26) |
| R4-25 | **G Finish** | Loot and economy band: shop stock, resistance chips per sanctum, materials, star-mural studies | `item-economy` | R4-24 | unit | medium | ✅ step 336 (`SkyLoot`: sanctum chests hold their element's resistance chip at `SKY_RESIST_CHEST_CHANCE`; Chip Shop stocks Fire once Skyreach kinds are met, Water and Thunder after the Dawn seal; seals and cores `SUN/MOON/STAR_SEAL`, `SUN/MOON/STAR_CORE` drop from the Royals (+1 core for the broken part); murals study the 12 region 4 kinds via `LabTerminal` entry kind `mural`, lines in `LabStudy.SKY_LINES`; murals placed in step 346: `SkyMurals`, 12 in all: field 4, Dawn 3 (the Prism Sentry mural in the mirror room hints the mirror order), Moonwell 3 (the Sentinel mural hints the plate), Starfall 2; signal `mural_read`) |
| R4-26 | G | **Mode chain:** the saved `modes_unlocked` set seeded from old saves, the master gates each mode, texts, tests, the `--late` fixture | `difficulty-mode` | R4-24 merged | unit + `--late` | big (advisor once: saves) | ✅ step 341 (`modes_unlocked` saved list, seeded once from the Spire rule when absent: old saves grandfathered; `unlock_after_master` in the Sovereign's death branch, `announce_mode_unlock`; Distortion needs mode + dungeon clear, `dungeon_mode_cleared`; `test_mode_chain.gd`) |
| R4-27 | G | **Balance pass:** arrival level, the band, hits to kill, element shares, Royal and master fight times, the gear-check table | `balance-pass` | R4-25 | table + 3 runs | big | ✅ step 343 (GDD 09 "Region 4 balance pass": arrival at least Lv 50-51, the band kept and its gap reported (master up to +9); hits +24/+38%, STR +16/+30%; two changes, `LUNARCH_DMG_MULT` 1.2 and `ZS_CONJ_MULT` 0.55; master 11.8 min at Zero's pace, bot 487-501 s; gear table at 0-2 Beta chips; `boss_hits` staged at the raised bands with `lv=`, `chips=`, `res0`) |
| R4-28 | G | Docs (GDD 09/14/18/10), bench scenarios (field, citadel, the master's phase 3), trailer shot | `docs-sync`, `benchmark`, `trailer` | R4-27 | unit; bench counts | small | ✅ step 344 (docs brought up to date; bench scenarios `skyreach`, `citadel`, `sovereign3` in docs/perf; trailer shot `sovereign` defined and recorded here, not cut in) |
| R4-29 | G | **Mechanics and execution pass** (owner: "sloppy and a bit janky") | `verify-and-ship` | R4-28 | all six skyreach legs | big | step 386: GDD 03 Tools "Feel", GDD 14 "Execution rules", GDD 18 "Boss move kit"; `tools/skyreach_fx_gallery.gd` |

Rows R4-02 to R4-05 touch no region-3 files and can start now, in parallel. R4-01 waits for region 3's open rows (the
Specimen Zero handoff, R3-19 balance) so that the level band and `RegionDef` don't move under it.

## Decisions (defaults the rows build unless the owner picks otherwise)
| # | Question | Default |
|---|---|---|
| D1 | Names | Skyreach Isles; Dawn / Moonwell / Starfall Sanctums; the Orrery Citadel; the Solarch, Lunarch, Astrarch; the Zenith Sovereign. The story above is proposed |
| D2 | A new Light element? | **No.** Sun = Fire, Moon = Water, Star = Thunder (a new element touches every per-element array) |
| D3 | Tool input | One Tool action on a free pad button and key (R4-02 checks `PlayerInput` for one); d-pad / number keys switch tools |
| D4 | Moon and Star order | either order once the Sunlens is won |
| D5 | Level band | field 54-58, Sun 55-60, Moon/Star 58-63, citadel 62-68; Royals +3, master +5; reset by R4-27 |
| D6 | The field's mimic | star-glass chests that are Starshell Sentinels |
| D7 | Siege / Overload | no siege this region; Overload opens after the master on Nightmare |
| D8 | Sunlens on enemies | Blind 1.5 s and weak points only, no damage |
| D9 | Damage check | a soft enrage in the master's phase 3 only (orrery +10% speed every 30 s); none on the Royals |
| D10 | Falling into the cloud sea | back to the last safe ground, 8% max HP, no other cost |
| D11 | Master retries | a shrine and waystone at the orrery's door |

## Risks
- **Scope:** four dungeons and four bosses is about twice region 3. Keep the sanctums small (~15-20 min) and merge each
  row before the next.
- **The Starhook can break old content** if it works where it shouldn't: it targets anchors only, and anchors exist only
  in region 4.
- **The mode chain change** is the riskiest row for saves; it lands last, behind the master, with an old-save test.
- **Hard stat checks on Normal** could read as a grind wall. The balance row states the gear a player needs, and the
  Compendium's play guide says so.
- **Perf:** phase 3 (shattered isles, starfall, three move sets) and the cloud sea need their own bench scenarios.
