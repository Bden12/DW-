# ShardFall roadmap (from the review of `main` at step 46, Dec 2026; progress updated at step 64)

**Progress, 12 Dec 2026:** Phase 1 is built (steps 47-61), plus sound reworks (50-52), the NPC and
keeper people (62-63) and modelled weapons (64). Phase 2 has started: the siege core (step 8) is on
`main`. Next: step 9 (wards). Step numbers above 8 in the plan are roadmap items; the numbered
steps in `git log` (47-64) are the sessions that built them, so check `tools/sh/branches.sh` for the
next free number.

## Where the game stands
**Built and solid.**
- Region 1 is complete as a slice: the Frontier Camp, Saltmere Flats and the Drowned Spire with its
  hazards, secrets, mini-boss and the rebuilt Spire Leviathan.
- An 11-kind cast with their own behaviour, attack patterns, emergence, commanders, group
  instincts, statuses and affinities.
- 21 weapon families with per-family move sets and Blender hard-surface models (step 64).
- Guard and parry; a title screen; a full HUD and menu pass; Blender-built creature models, people
  (scout, traveler, eight camp keepers) and props; synthesised and baked sound; ambience beds and
  adaptive scores; a balance bot; unit tests and a playthrough bot.
- Phase 1's polish (below): the camp, Saltmere's cliffs, the Spire wall kit, ambient life, level-up,
  chest and spell effects, and the goal ledger.
- The Gate Siege core (step 8): lanes, lane walkers, the Wardheart, sap, waves, HUD; a won siege
  attunes the waystone.

**What the review found at step 46 (most of it is now fixed; see Phase 1) (Vulkan renders of camp, field, a field fight, an ambush and the boss):**

| Area | State | What it needs |
|---|---|---|
| Frontier Camp | Still grey-box: a flat tile grid, black boxes for stalls, floating text labels | The aether-tech outpost the art direction promises: built stalls, NPCs, props, holo signs, life |
| Field | Valley, river and track read well. Cliffs are stepped and blocky up close; rocks are boxes | Sculpted rock and cliff pieces, ruins and props from the Blender pipeline; more ground detail along the track |
| Field fights | Readable, but cluttered: big damage numbers and solid overlapping red circles fill the screen | Smaller, shorter numbers (crits big, the rest small); telegraph fills that build up instead of solid discs; a camera-distance option (the trailer review's "closer camera") |
| Spire | Moody and readable; walls and props are simple | Wall and prop kit pieces; set dressing per room theme |
| Boss | The Leviathan model and arena work. Balanced in step 47: measured at a person's pace, a skilled player takes about 155% of max HP there (target 140%) | Done (step 47) |
| Audio | Good sound effects. **No music and no ambience** outside the title theme | The biggest "unfinished" tell after the camp |
| Story | Almost none: a scout and some signs | A premise, a short quest chain per region, an ending beat |
| Onboarding | Prompts only | A first ten minutes that teaches guard, parry, tech and evolution by doing |
| Engagement | Strong moment-to-moment, thin between runs: one dungeon, one starter line | The siege and the Deep (below), goals between runs, a second region |

**Engagement research, in short** (sources at the end):
- The loop itself has to be fun to repeat; it is here.
- Variety has to be *noticed* by the player.
- Rewards should vary, while the path to them stays consistent.
- Progress should be permanent, with choices that change how you play, not just bigger numbers.
- Visual progress (looks, cosmetics) motivates about as much as stats.

What this game lacks is *between-run* structure:
- reasons to go back into the field and dungeon;
- small goals along the way;
- permanent unlocks you can see.

The Gate Siege and the Lantern Deep both add that, and they also give each region a beginning (the
siege at the dungeon's door) and an end (the Deep to the next region).

## The plan
Steps are sized for one fresh session each. Numbers are tentative: claim the real next number with
the `session-sync` skill when starting. Each step names its skills; "bigger model" means design-heavy
work, "lighter model" means mechanical work.

### Phase 0: working together (done in this review)
- `session-sync` skill and `tools/sh/branches.sh`: see what's in flight, claim the task and step
  number, check overlap before merging.
- **To do, with your OK:** delete the stale branches on GitHub. `branches.sh` still lists about 20
  old `claude/*` branches (steps 41-48 era, "no merge base" with `main`, so they are superseded, not
  mergeable). Sessions can't delete branches (403); use GitHub's branches page. Then `branches.sh`
  shows only live work.

### Phase 1: make region 1 look and sound finished ✓ (7 steps, [GDD 21](gdd/21-polish.md))
GDD 21 has the research, the renders and the ranked changes (ids R, C, E, M, V, O, G); the steps
take them in its order: what the player meets first and most often, divided by cost.

1. **Leviathan balance** ✓ (step 47, [GDD 09](gdd/09-world-dungeons.md#boss-balance-step-47-the-leviathan-measured-at-a-persons-pace)). Bring the boss to its damage target with the GDD 18 rules intact.
   Skills: `test-scope`, `enemy-kind`. Lighter model.
2. **Combat readability** ✓ (step 48, GDD 21 §1):
   - R1: a number hierarchy: small, short normal hits; big crits with a burst; small grey-blue
     blocks with a shield glyph; one swing's numbers merged into one total.
   - R2: overlapping telegraphs cap at one fill, keep their own rims, flash the rim before they
     land; charge lanes as one line, not a row of circles.
   - R3: camera distance Near / Normal / Far in Options (`GameSettings`).
   - R4: a damage-number setting (all / crits and big hits / off). R5: check body tells (done: four ground circles have no wind-up pose, listed in GDD 21).

   Skills: `lean-session`, GDD 16. Lighter model.
3. **The Frontier Camp, built** ✓ (step 49, GDD 21 §2):
   - C1: a prop kit built in Blender from a script (`build_props.py`): alloy deck, stall frames
     with their own silhouettes, crates, conduits;
   - C2: holo signs instead of floating labels; C3: the Realm Portal as the centrepiece;
   - C4: a keeper at each stall; hooks for C5 (the camp changing with progress).
   - C5 has hooks only (`FrontierCamp.HOOKS`, `apply_progress`); still to build: the Spire banner, the Leviathan trophy, the stall line after the siege, the lights that come on as the camp grows.

   Skills: `creature-model` (prop kit), GDD 16. Bigger model.
4. **Music and ambience** ✓ (steps 53 and 54: M1 beds, M3 stingers, M2 scores for the field and Spire; M4 is the owner's own camp track, so the camp has no synth score; §4; synthesised, no sample files; extend `docs/audio` first):
   - M1: ambience beds per area (camp machinery, moor wind and gulls, Spire drips and hum) with
     random one-shots so they never repeat;
   - M2: an adaptive score per area, explore / combat / boss layers cross-faded with a minimum hold;
   - M3: stingers (ambush, clear, boss phase, level-up, evolution, chest); M4: a camp theme.

   Skills: `sfx`. Bigger model.
5. **Environment kit** ✓ (steps 55 E1/E2, 56 E3, 57 E4; §3):
   - E1: the Spire gate as a landmark (a drowned tower front);
   - E2: sculpted cliff faces and boulders for Saltmere along the back lips;
   - E3: Spire wall, pillar, arch and prop pieces, signature props per room theme;
   - E4: ambient life (gulls, dragonflies, fish shadows, drips, motes).

   Instanced within `docs/perf` budgets. Skills: `creature-model`, `field-area`, `dungeon`,
   `benchmark`. Bigger model.
6. **VFX moments** ✓ (steps 58 V1/V2, 59 V3/V4; §5): V1 level-up and evolution; V2 chests, loot beams, shards to the player;
   V3 spell casts and impacts sized to their weight; V4 status effects on bodies. Glow on aether
   only. Skills: `creature-animation`, `sfx`.
7. **Goals between runs, first pass** ✓ (step 61: G1, G4; §7): G1 a goal list in camp (20–30 small goals for region
   1, some hidden, rewards claimed in camp); G4 records on show (a plaque, the gate's waystone).
   The bestiary (G2) and cosmetics (G3) follow in Phases 3 and 6. Lighter model.

Onboarding (GDD 21 §6, O1–O3) is step 12, with the story frame.

**Left over from Phase 1:** C5 (the camp changing with progress; hooks exist), and in GDD 21 the
bestiary (G2) and cosmetics (G3), which wait for Phase 6.

**Also done outside the plan:** sound reworks by ear (steps 50-52: weapon contacts, hazards, the
Leviathan), the 87 s cinematic trailer (step 60), NPCs and keepers as modelled people (62, 63),
lean-session and usage-saving skills (63), modelled weapons for all 21 families (64).

### Phase 2: the Gate Siege, [GDD 19](gdd/19-gate-siege.md) (3 steps)
8. **Siege core ✓ (built, on `main`; win attunes the waystone)** at the Spire's gate: lanes in Saltmere's map, lane walkers, the Wardheart, sap,
   waves, HUD, save flag. The Spire's door stays shut until it's won (existing saves count as won).
9. **Wards (logic built, branch `claude/step-9-wards`, not yet merged):** six wards, three tiers, the tier-3 forks, plinth
   menu, Beacon boosts, unit tests. Still to do: real models and sounds, ward HP and caster walkers, a bot
   that builds a layout and wins, the balance pass.
10. **Heart wave, rewards, replays (built, branch `claude/step-10-heart-wave`, not yet merged):** the
   Rotbloom heart (GDD 18 rules), rot caches, sapstones and chip grafting at the Forge, harder replays
   from the waystone. Sounds and ward-vs-heart done (branch `claude/siege-polish`). Still to do: models
   for the heart, sacs and caches, map icons, a bot that wins the siege, the balance pass on Normal and Hard.

Skills: `field-area`, `enemy-kind`, `creature-model`, `sfx`. Bigger model for 8 and 10.

### Phase 3: a story frame and the first ten minutes (2 steps)
11. **Premise and quest chain for region 1.**
    - Why aether shards fall and what the Rotbloom is.
    - The scout's and the Shardkeeper's short chain: reach the gate, win the siege, clear the
      Spire, find the shaft.
    - Plus a closing beat after the Leviathan.
    - A small quest log in the menus.
    - Plain text and portraits, no cutscenes yet.
12. **Onboarding** (GDD 21 §6). O1 a practice ring in camp (a dummy with a slow tell; prompts that
    finish when you hit, charge, guard, parry and swap); O2 first-time prompts in the field; O3 the
    first evolution explained when it's close.

### Phase 4: the Lantern Deep, [GDD 20](gdd/20-the-deep.md) (4 steps)
13. **The beetle and the Hush:** one segment, the light mask and **DEEP_LOOK** (needs your sign-off
    on a render before the rest is built), a stop ambush.
14. **The chart and segments:** the seeded node grid, biome chunks, seams, caches, waypoints.
15. **Marrow and the economy:** upgrades, glowseeds, blast caps, glowmoss drops in region 1, depth
    scaling and loot.
16. **The Drowned Gate and the Lode Warden:** the boss; the tunnel opens on region 2 (a sealed
    door until region 2's field exists).

### Phase 5: region 2, the swamp ([GDD 17 F](gdd/17-phase-2.md#region-2-a-swamp-dark-venom-the-next-dungeon-in-the-backlog))
17. **The second field area** (`field-area`), reached on foot from the Deep, and its camp entry.
18. **The swamp cast:** 10–12 kinds (`enemy-kind`, `creature-model`), a step or two.
19. **The swamp dungeon** with the spore trap set (`dungeon`), its **own siege** (rot-themed lanes
    fit a swamp), mini-boss and boss (GDD 18).
20. **A second starter** and its Advanced forms (GDD 02), so region 2 has a reason to replay region 1.

### Phase 6: depth and long-term play (from the backlog)
- Very Hard, Beta and Gamma chips, ROMs.
- Overload, corruption, and a second relic slot. The Deep's endless depth and siege replays plug in
  here.
- Goals between runs beyond Phase 1's list (GDD 21 §7): a bestiary (kills per kind, with a model
  viewer and lore), dungeon and siege challenges with cosmetic rewards (creature colour variants),
  and a bounty board in camp.
- Local co-op (GDD 12).
- Steam release prep (a separate session already listed the steps: Steamworks, store page,
  SteamPipe, a name check).

## Why this order
- Phase 1 first: the game is *mechanically* rich but doesn't *look or sound* finished. Readability
  touches every fight, and the camp and the missing music are the first things a new player meets,
  so they lead (GDD 21's ranking). It's also cheap, contained work that won't collide with the big systems.
- The siege comes before the Deep because it is smaller, it reuses more of what exists (Saltmere,
  the Spire gate), and its lane walkers and wards teach the systems the Deep's stops build on.
- The story frame comes between them, so both events have a reason in the world.
- Region 2 comes last in this plan because the Deep leads there. Building the Deep with a sealed
  far door keeps the two independent.

## Sources (engagement research)
- [Roblox Creator Docs, core loops](https://create.roblox.com/docs/production/game-design/core-loops):
  explore, fight, upgrade; progression keeps repetition from going stale.
- [Game Developer, repetition vs repetitiveness](https://www.gamedeveloper.com/business/repetition-vs-repetitiveness-).
- [Super Jump, the 7 elements of a satisfying grind](https://medium.com/super-jump/the-7-elements-of-a-satisfying-grind-cfa6f2221f2a):
  variable rewards on a consistent path.
- [TechRaptor, what makes a good endgame](https://techraptor.net/gaming/features/what-makes-good-endgame-destiny-wow):
  chores vs meaningful rewards; visual progression.
- [ComicBook, Path of Exile 2 endgame replayability](https://comicbook.com/gaming/news/path-of-exile-2-endgame-replayability):
  build choices layered into each step.
- [GamingBolt, combating stagnant endgame progression](https://gamingbolt.com/looters-and-skinner-boxes-combating-stagnant-end-game-progression).
- Siege and Deep sources are listed in GDD 19 and 20.
