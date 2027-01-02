# EvoShard

An original action RPG that pays homage to the classic creature action RPGs of the mid-2000s. You play as a creature, master weapons by using them, evolve permanently, and push through ambush-filled dungeons, with endless difficulty in the endgame.

- **Design doc:** [docs/gdd/](docs/gdd/README.md)
- **Roadmap:** [docs/ROADMAP.md](docs/ROADMAP.md): what is built and what comes next
- **Engine:** Godot 4.4.1 (GDScript). Four regions, four difficulty modes and the endgame are playable from start to finish.
- **Art direction and creature design sheets:** [docs/art/](docs/art/README.md)
- **Working on it with an agent:** [AGENTS.md](AGENTS.md) (Claude Code reads it through [CLAUDE.md](CLAUDE.md); Codex reads it directly; ChatGPT gets it as a skill); agents run by someone other than the owner start at [CONTRIBUTING-AGENTS.md](CONTRIBUTING-AGENTS.md)

All names, creatures, places and assets in this project are original.

![Saltmere Flats, with the Drowned Spire on the horizon](site/media/hero.jpg)

## Where it stands
- **Region 1 is built and polished:** a built camp (Blender prop kit, holo signs, the Realm Portal, eight stall keepers), Saltmere Flats with sculpted cliffs and ambient life, the Gate Siege, and the Drowned Spire with its own wall kit.
- **Sound:** effects layered from CC0 recordings or synthesised, ambience beds per area, stingers, and an adaptive score of its own for every region's field and dungeons.
- **Combat:** a damage-number hierarchy, stacked telegraphs that stay readable, a camera-distance option, combo finishers on every melee family, special rounds on ranged weapons, pack plays and commanders that bring a Warden or Mender.
- **Fights you can parry:** enemy attacks are spaced so each one can be answered, parries chain into a burst, and enemies waiting their turn block, herd, fence you in or try a trick of their own. The status combos each have their own impact, and siege hearts make you move round them.
- **Weapons:** 23 families with their own move sets and models; weight sets speed (light +10%, medium +5%), light weapons and the Rapier carry a passive dodge chance, gun aim mode (hold Aim to strafe with a reticle), four favourite weapons with a swap key.
- **Ordeals:** one optional challenge a region (parry chains, status combos, a timed run, all three together), each with a harder version. Winning one opens the skill trees' keystones, and each pays ascendancy points.
- **Things to find in the fields:** launch lines, gust lanes, hop trails, stampedes, leaning ruins, and an optional jump course over Saltmere's river.
- **Between runs:** a goal ledger at the Shardkeeper with challenge relics for every weapon type, records on a plaque and the waystone, Sapstone rerolls at the Forge, siege replays, and the Gate Disk's return portal.
- **Items and menus:** sell and dismantle rules (equipped gear can't be sold, shop gear is destroyed rather than dismantled), item lock, sorting by Rarity, Type or Newest under group headers, a pause menu with an Equipment page, a loot filter with rules of your own (dismantle, recolour or keep), fast scrolling, shop compare and buy-multiple, chip tooltips and mass removal, and a bag that grows 15 slots per unlocked mode.
- **Builds:** a shared trigger and status language with reactions; % stat chips and trigger chips (fusions, glass chips on Hard and up); weapon mastery perks and rolled perks; a passive tree per form with ascendancy and signature traits; two relic slots (the second opens after the first Leviathan clear); utility spells granted by gear; Prime choices; Forge reroll; early corruption at the Blightwell; the Curio Trader; element trees; Distorted dungeons. Design and prices: [GDD 22](docs/gdd/22-builds.md).
- **Top-tier gear:** Blightseeds from the seven dungeon bosses can ascend an item (a power and a new name) or shatter it; timed Aether Faults pay Faultglass (Aetherforge: +25% on a Mythic), Pure Cuts (every roll at its top) and always-Omega themed caches; Prime Imprint moves Prime to another weapon of its type; every Mythic has a unique power. See [the patch notes](PATCH-NOTES-top-tier.md).
- **Region 2:** after the Spire Leviathan the Realm Portal opens **Gloamfen**, a swamp field (Stilthome, three jump-course spokes to Bloom Idols, a causeway), then the harder **Blight Siege** opens **Blightroot Hollow**: a ring round a vat you drain with valves, bloom plates and rot bulbs, a Rot Shaft jump course, events, the Thornwarden and the Gloam Matriarch. Poison and Bind are its pressure; six new or evolved kinds join the cast.
- **Region 3:** after Blightroot Hollow the portal opens the **Aetherworks Grounds**, a decayed research lab outside (robots, relays and an alarm, launch pads and lifts, laser hazards), then the **Lockdown Siege** opens **the Crucible**: three wings, the Reactor Climb, the Patient Nine and Custodian mini-bosses and **Specimen Zero**.
- **Region 4:** after the Crucible the portal opens the **Skyreach Isles**, a cloud-sea field of sky isles. Its Starhook trial gives the **Starhook** (zip, chain and pull along star anchors); the Dawn Sanctum gives the **Sunlens** (a beam that bounces off mirrors and shows hidden anchors). Three Royal sanctums (Sun, Moon, Star) each end with a Royal Celestial (the Solarch, Lunarch and Astrarch, built from a shared boss move kit); their seals open the **Orrery Citadel** and its master, the **Zenith Sovereign**: three phases, the Royals' moves on rotation, a shattering orrery. Twelve new kinds, sun, moon and star hazard sets, tuned for a player near level 50 (GDD 09, 14, 18).
- **Modes:** Normal, Hard, Very Hard and Nightmare. The **Zenith Sovereign** opens each one at the Mode Stone, by falling on the one before; old saves keep every mode they had.
- **Readability and accessibility:** enemy nameplates, an overhead HP/MP bar, damage numbers for every source, a minimap compass, colorblind mode (Protanopia, Deuteranopia, Tritanopia, with striped telegraphs), camera recenter and Auto-behind follow, button prompts for keyboard, Xbox and PlayStation.
- **Challenge Runs:** from the title screen, race a loadless clock with splits, play with one life, cap your weapon tier, or mix twelve rules of your own. Runs have their own save and a record book ([GDD 24](docs/gdd/24-challenge-runs.md))
- **The Compendium:** an in-game reference (stats with worked examples, the damage formula, elements, statuses, modifiers and modes, weapons, gear, the endgame, enemies and hazards you have met, with "At a glance" tables; each enemy has a kill count, a model you can turn and lore that opens with kills), from the pause menu or the title screen.
- **The endgame, explained:** the Compendium's Endgame section walks you to a finished weapon step by step, and says for each activity how it opens, what it pays and why that is worth having.
- **Check-up and field guide:** a Compendium section that lists what your save has earned and not used, helps with common problems, says what each region hits with, and explains boss fights and the map's marks.
- **Search:** press F (Y on a pad) anywhere in the Compendium and type a word to find every page that has it; before you type it is a glossary whose words open their page.
- **Playtest 1** is done: every note is fixed (steps 79–116); see [the patch notes](PATCH-NOTES-playtest-1.md).
- **Playtest 3** is done: Elites and summons for the region 2-3 bosses, much longer Crucible fights, reaction bursts, every relic effect checked, crash and collision fixes (steps 277-294); see [the patch notes](PATCH-NOTES-playtest-3.md).
- **Playtest 4** is done: the pause menu split into Menu and Equipment, bag sorting under group headers, marking that keeps your place, a loot filter that reads as one rule, Compendium tables that fit, a star trail after the Starhook trial, real sundials, a much harder Solarch, no footsteps mid-jump (steps 353-372); see [the patch notes](PATCH-NOTES-playtest-4.md).
- **Playtest 5** is done: a loading screen, siege walkers that march and an order to attack the heart, tech that follows swing speed (steps 497-501); see [the patch notes](PATCH-NOTES-playtest-5.md).
- **Playtest 6** is done: Normal hits harder and healing disks take longer, fourteen boss rooms with hazards that never go quiet, readable lasers, new Crucible trials, bigger climbing towers, full-screen Ascendancy trees and Lantern Deep gear (steps 645-683); nobody has played the new boss rooms by hand yet. See [the patch notes](PATCH-NOTES-playtest-6.md).
- **Revision 1** is built: fights, fields, combos, Ordeals, sieges, the Gloam Matriarch and skill tree prices (steps 562-577); see [the patch notes](PATCH-NOTES-revision-1.md).
- **The Lantern Deep:** a mine under the Drowned Spire, walked in the light of a beetle's lamp: a chart of caves you pick your road through, four biomes with their own hazards, Marrow the lampwright's upgrades, the Drowned Gate and its Lode Warden, then an endless descent ([GDD 20](docs/gdd/20-the-deep.md)).
- **Endgame:** Overload levels past Nightmare, timed Aether Faults with rotating Wardens, a weekly Fault and run codes, and the Long Wager, an endless arena gamble for a piece of gear that grows, three relics and marks. From Hard, a second floor opens under each region's main dungeon, each with a Knellborn boss. See [the patch notes](PATCH-NOTES-endgame-update.md).
- **New players:** the Compendium opens with a New players section, the camp keeps devices asleep until you can use them, and the goal line starts with First steps.
- **Story:** each of the four regions has a short chapter, told by the Shardkeeper, the scouts Tamsin, Wren and Imre, and Aurelle the Celestial, up to an ending, with a quest log in the pause menu.
- **Job board:** three small repeatable jobs in camp, drawn from what you have already met and beaten.
- **Coats:** nine colours for your creature, earned from goals and jobs.
- **Trophies:** choose which beaten boss stands in camp; each region you clear hangs its banner there.
- **Armor for more builds:** six new armor families after the first Spire clear, for crits, Poison, reactions, guns, charged blows and low HP; see [the patch notes](PATCH-NOTES-armor-builds.md).
- **The opening:** a new game starts with a falling star in Firstlight Dell, then a guide, two taught fights and your first armor.
- **Special chip sockets:** Zeta and Omega gear can drop with a Surge, Spark or Tempered socket that strengthens the chip in it.
- **Spells:** damage follows your weapon, speed and crits, and each spell slot has its own button.
- **New evolutions:** Flarelock (guns) and Ashveil (spells), with a staff and a wand ([plan](docs/PLAN-new-forms.md)). Both are ready to play.

## Running it
1. Install **Godot 4.4** (4.4.1 or later 4.4.x, standard build, not .NET): https://godotengine.org/download/archive/4.4.1-stable/
2. Open Godot → **Import** → choose this folder's `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). A new game opens in Firstlight Dell; the title screen's saves start in the **Frontier Camp** (Disk Shop, Chip Shop, Armory, Arms Dealer, the Shardkeeper, the **Forge**, the **Evolution Shrine** and the **Mode Stone**), built from a Blender prop kit with holo signs, the Realm Portal on the north terrace with the endgame devices (asleep until they open) and a keeper at each stall. Head north across **Saltmere Flats** (step 15), the open country between camp and the dungeon: a valley of sculpted hills (225 × 200 m) that winds back and forth, so you walk it in order along a dirt track: two chasms crossed on old trestle bridges, a reedy marsh, a river with one bridge at the far east, a lake, and a pass where Stormwings drop off the cliffs. Six packs of enemies roam the meadows (they wake together when you get close), with four chests, five **aether blooms** to harvest for shards and **Scout Tamsin** by the camp gate. **Field events** change every trip (step 17): three of four spots roll a shard meteor, a lost traveller with gifts, an Elite-led pack or a rockslide ambush. Step 68 added more: a surge, a scout, cairns, a trader, a satchel and a well, four nook spots, exploration milestones and map marks. At the far end stands the Spire's gate, a drowned tower front, and a **waystone**: touch it to wake the Rotbloom that smothers the gate (the **Gate Siege**, below). Win it and the waystone attunes: from then on the waystone in camp takes you straight there (and back). Then go through the gate into the **Drowned Spire**, a flooded labyrinth of about 155 × 195 m:
   - a winding entrance path with patrols leads to **Ambush A**, where it branches: west to a **chest room**, east past a path ambush to **Ambush B**, a side ambush room and the **lever room**, and north to the **floodgate**, which stays barred until you pull that lever;
   - past the floodgate is the **shrine hub** (heals you and becomes your checkpoint). West of it the **Sluiceguard** mini-boss drops the **Spire Key**, with a treasure room behind it;
   - the **key door** north of the hub opens a long winding path with two more ambush triggers, then **Ambush C** (3 waves, one forced Elite). A **shortcut lever** there opens a gate straight back down to the hub, and a **second shrine** waits before the **Spire Leviathan**.

   **The Gate Siege.** Touching the waystone starts a 20 s breather, then 5 waves (6 on Hard) of rot-touched creatures marching down root-lanes from the Rotbloom's maws to the **Wardheart**. Build **wards** on the plinths beside the lanes with sap (dropped by kills and sap pods): Frost Spire, Spark Coil, Ember Brazier, Thorn Snare, Beacon and Sentinel Post, each with three tiers and a fork at tier 3. After the last wave the **Rotbloom heart** rises at the largest maw: a stationary mini-boss with a break gauge and three spore sacs. Winning opens the gate, grows a **rot cache** at each maw and turns leftover sap into **sapstones**, which combine three-to-one and graft a small passive onto a chip at the Forge. The waystone then offers harder replays. (Details: [GDD 19](docs/gdd/19-gate-siege.md).)

   **Watch the floor.** Shock panels flicker amber, then go live and zap you; cross while they're dark. Geyser vents show a red circle, then erupt and throw you clear. Mire slows you to half speed.

   Ambush rooms seal until every wave is down. Beating the Leviathan opens a return portal that ends the run and records your time. The run clock starts at the entrance; the HUD shows it with your best time. The map uncovers cell by cell as you explore, and **M** opens the full map.

   **Secrets.** Some walls are hollow: look for faint blue cracks, and strike them three times. Behind them are a treasure nook, the **Trial of Sparks** (a shock-panel floor with a prize at the end) and the **Trial of the Tide** (clear the waves within 50 s for a rich chest).

   **If you go down** you lose part of your carried shards, then wake 2.5 s later at the last shrine you rested at (unfinished rooms reset), or back at camp if you haven't rested yet (the dungeon resets). A Gate Disk also takes you to camp and ends the run, but not while a room is sealed.

![The Frontier Camp and its Realm Portal](site/media/camp-960.jpg)

![Saltmere Flats, the open country between camp and the dungeon](site/media/vista-960.jpg)

![Old trestle bridges over the chasms](site/media/chasm-960.jpg)

![An Elite-led pack on the meadow](site/media/fight-960.jpg)

![The gate of the Drowned Spire](site/media/gate-960.jpg)

![An ambush room in the Drowned Spire](site/media/ambush-960.jpg)

![Shock panels flicker before they go live](site/media/shock-960.jpg)

![The Spire Leviathan calls down the storm](site/media/storm-960.jpg)

![Phase three: the crown breaks and the arena floods](site/media/crown-960.jpg)

**Region 2.** After the Spire Leviathan the Realm Portal opens Gloamfen (see "Where it stands").

![Stilthome, the stilt village in Gloamfen](docs/screenshots/s141-after-stilthome.png)

![Lily pools on a Gloamfen jump course](docs/screenshots/s141-after-lily-pools.png)

**Evolution.** Cindrel (the white and black fox) evolves permanently into **Pyrefang** (Lv 15, 300 tech in any weapon type, clear the Spire; quick weapons), **Magmaul** (Lv 15, 300 tech in any weapon type, STR 120, clear the Spire in under 20:00; heavy weapons), **Flarelock** (Lv 15, 150 Shot or Blast tech, clear the Spire; guns) or **Ashveil** (Lv 15, 150 Cast tech, clear the Spire; spells, with a staff or a wand). Choosing one closes the others for good, and plays a short film of the change (press twice to skip). Level, tech, gear and shards carry over. Evolve at the Evolution Shrine in camp, or at the dungeon shrine once you've rested there.

**Prime weapons and the Forge.** Prime weapons are rare drops (0.5%). Your first Leviathan clear always gives a Prime of the weapon you are holding. Dismantle spare weapons for Weapon Parts and raise it at the Forge, +1 to +10 (+6% ATK a level; a Prime Heart from a main boss at +3, +6, +8, +10). At +3, +6 and +10 it unlocks effects, e.g. every 4th swing of a Prime Longblade releases a slash wave. The Forge also rerolls gear for Sapstones (see the Gate Siege).

![Evolution at the camp shrine](site/media/evolve-960.jpg)

**Hard mode.** Beating the Zenith Sovereign on Normal unlocks Hard at the Mode Stone. Enemies move up to Lv 16–30, every wave gets an extra enemy, Elites and Rares are more common, and drops are better. The shops start selling Beta chips and Gamma gear. On Hard, one wall of the chest room is cracked: hit it three times with a melee weapon to open a hidden room of Elites with two rich chests.

**Very Hard and Nightmare.** Beating the Zenith Sovereign on Hard opens Very Hard, and on Very Hard opens Nightmare (saves from before step 341 keep the modes they had). Each mode moves enemies up one level band and raises their HP and damage (×1.6 on Hard, ×2.2 on Very Hard, ×2.8 on Nightmare), with more Rares and Elites, better drops (Nightmare: grade +3, all chips Gamma), faster siege walkers, and a Leviathan that attacks more often and keeps more mire up. Every unlocked mode adds 15 bag slots. Details: [GDD 10](docs/gdd/10-difficulty.md).

**Saving.** The game saves by itself whenever you're back in camp, close a menu in camp, rest at a shrine or change mode, and it loads your save on start. You can also save from the bag (I), or start a new game there. A run in progress isn't saved: loading puts you in camp.

![Loot beams from a burst chest](site/media/reward-960.jpg)

**Models.** Creatures, the scout and traveler, the camp keepers, the camp props and all 23 weapon families are built in Blender from scripts under `tools/blender/` and loaded as glTF, with procedural animation in code: idle and walk, swing, wind-up, cast, flinch and special poses, and a glowing aether core in its element's colour. Your equipped weapon shows in your creature's hand. Primitive stand-in recipes remain as the fallback; a real model dropped in at `art/models/<id>.glb` replaces a stand-in with no code changes (see the import contract in [docs/art](docs/art/README.md#5-import-contract-replacing-a-stand-in-with-a-real-model)).

![Every creature at true scale](docs/art/sheets/lineup.png)

**Enemies in the slice** (the full cast is 11 kinds; see GDD 08)
| Enemy | Role | Special (telegraphed, unblockable) |
|---|---|---|
| Gristlehop | melee rusher | ground slam (red circle) |
| Rustcarapace | melee tank | ground slam (red circle) |
| Mirebulb | caster, water bolts | three bursting bulbs (red circles at your feet) |
| Stormwing | ranged flyer, thunder bolts | dash strike (red line) |
| Hexlantern | support, shade bolts | ward (blue ring): gives nearby enemies a barrier |
| **Sluiceguard** (mini-boss) | melee | rotates a charge (line), floodgate (big circle) and 4 water jets (cross / X) |
| **Rotbloom heart** (siege mini-boss) | stationary, at the largest maw | spore burst (circle on you), root lash (line), and on Hard a ring round itself; a break gauge and three spore sacs |
| **Spire Leviathan** (boss) | coiled round the obelisk | P1 tail sweep (cone), water jet (line), 3 slams that follow you · P2 (60%) lightning grid: only the blue tiles are safe · P3 (25%) alternating lane jets and Stormwing adds. Since the Dec 12-13 overhaul it also has bigger zones, a geyser chase, a tide cross, wall-pipe beams, a water tornado and Spout Pup broods every 20% health (see GDD 09 and 18). |

Elites roll 1 trait and Super Elites roll 2: Shielded, Volatile, Hasted, Vampiric, Frenzied, Warded. Super Elites also call in adds at half HP. Commanders bring a Warden or a Mender.

**Controls**
| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick |
| Attack (hold 0.6 s, release = charge attack) | J, left click | Square / X |
| Jump | Space | Cross / A |
| Block (hold: shield; press as a hit lands: parry) | Shift, right click | Circle / B or L2 / LT |
| Cast spell 1 | K | Triangle / Y |
| Cast spell 2 | U | L1 / LB |
| Next relic | G | D-pad up |
| Use a disk | 1 / 2 / 3 / 4 (quick slots) | R2 / RT (D-pad down picks the slot) |
| Bag & equipment (equip, chips, quick slots, stats) | I | Start |
| Talk / open chest / use shrine or key door | F | R1 / RB |
| Turn camera | Q / E (45° steps) | Right stick (smooth) |
| Full map | M | Select / Create |
| Reload the last save | R | n/a |

Every binding can be changed: **Options > Controls** on the title screen (keyboard, mouse and gamepad; a button already in use swaps). Choices are kept in `user://controls.cfg`. PlayStation pads show Cross / Circle / Square / Triangle in menus and prompts. **Options > Controls > Gamepad layout** switches between the PlayStation and Xbox profiles (same positions, plus the touchpad for the map on PlayStation); weapons change in the equipment screen. Every button can still be rebound. **Options** also has Camera distance (Near / Normal / Far), Camera follow (Free / Auto-behind), Damage numbers (All / Crits and big hits / Off), the overhead bar (Auto / Always / Off), Aim speed, Colorblind mode and an Ambience volume. Prompts follow the last device you touched.
| Dev: spawn a random enemy as Normal / Rare / Elite / Super Elite | F1 / F2 / F3 / F4 | n/a |

## Tests
The quick way (Linux, macOS, or Git Bash on Windows): `tools/sh/setup.sh` once on Linux, then `tools/sh/check.sh` for the unit tests and `tools/sh/check.sh --smoke|--spire|--full` for the bot runs (the `test-scope` skill says which one a change needs). The raw commands:
```bash
GODOT=/path/to/godot tools/run_tests.sh       # unit tests for every formula and system
GODOT=/path/to/godot tools/simulate.sh        # spawn/drop distributions per mode
godot --headless --path . --script res://tests/smoke_arena.gd   # bot crosses Saltmere Flats, paths through the whole labyrinth, then checks disks, lightning, floor hazards, KO, traits, the Forge, evolution, saving and Hard
# Screenshots: opengl3 works anywhere; for the real look (SSAO, ACES) use --rendering-driver vulkan
# (headless Linux: install mesa-vulkan-drivers and set VK_ICD_FILENAMES to lvp_icd.json).
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png ambush|sluice|boss|wall|hidden|map|maze|shock|poison|secret|sparks|trial|fog
xvfb-run godot --path . --rendering-driver opengl3 --resolution 1000x1200 --script res://tools/dungeon_overview.gd -- out.png [normal|hard]   # the whole Spire from above
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_field.gd -- meadow|bridge|pass|gate|bloom|scout|vista|chasm|meteor|elite|traveler|combat|aerial|map|fullmap out.png
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_camp.gd -- camp|menu|shop|loot|evolve|forge|forms|modes out.png
xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/model_sheet.gd -- res://docs/art/sheets [id ...]   # creature design-sheet renders
xvfb-run godot --path . --rendering-driver vulkan --script res://tools/anim_sheet.gd -- res://docs/art/anim [id ...]   # animation filmstrips (or: <dir> reel <id> for GIF frames)
xvfb-run godot --path . --rendering-driver vulkan --script res://tools/anim_sheet.gd -- res://docs/art/anim moves   # weapon move-set filmstrips
godot --headless --path . --script res://tools/export_sfx.gd                # sound previews → docs/audio/*.wav
```
The unit suite passes in full (about 2,860 tests; `check.sh` prints the count).

## Layout
- `docs/gdd/`: game design document
- `docs/ROADMAP.md`: what is built and what is next
- `docs/art/`: art direction, creature design sheets and their renders
- `scripts/visuals/`: creature models (stand-in recipes, procedural animation, glTF override)
- `scripts/audio/`: synthesised sound effects, ambience and scores, and the voice pool ([docs/audio](docs/audio/README.md))
- `scripts/core/tuning.gd`: every balance number in one place
- `scripts/`: stats, combat, progression, loot, creature, items, economy, player, enemies, world, ui
- `tools/blender/`: Blender build scripts for creatures, props, weapons, field and Spire kits
- `tools/sh/`: render, benchmark, setup and branch helpers
- `.claude/skills/`: the project's working skills (session-sync, lean-session, ui-feature, item-economy, creature-model, and more; listed in `AGENTS.md`; mirrored to `.agents/skills/` for Codex by `tools/sh/sync_skills.py`)
- `tests/`: unit tests and the gameplay smoke test
