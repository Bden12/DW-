# 09 · World, dungeons & camera

## World structure
```
Hub Town (safe) ── Overworld region ── Dungeon entrances
     │                  │                  ├─ Dungeon 1 (open from the start)
     │                  │                  ├─ Dungeon 2 (unlocked by clearing Dungeon 1)
     │                  │                  └─ Hidden dungeon (unlocked on Hard via key item)
     └─ Shops, Shardkeeper, Forge, Evolution Shrine, Quest Board
```
- **Hub town**: shops, the Shardkeeper, the Forge, the Evolution Shrine, quest givers, mode select (once unlocked) and a training yard (no tech gain).
- **Overworld**: open regions with light enemy patrols, gathering spots, side-quest NPCs and dungeon entrances. Each region has a level band.
- **Dungeons** are where the game lives (below).
- **Unlocks**: dungeons open through story clears, keys from bosses, side quests and mode progression. New regions open when a region's last dungeon is cleared.

## Dungeon design (the homage core)
A dungeon is a **chain of paths and rooms**:
1. **Paths**: narrower corridors with patrols, chests and branches. Some paths hide **ambush triggers**: enemies drop in from above or spawn from vents.
2. **Ambush rooms**: when you step in, **the gates seal**. Enemies come in **2–3 waves**. The gates open once the room is cleared. These are the high points of the run.
3. **Key doors**: need a key from a mini-boss or a hidden switch.
4. **Mini-boss** at roughly the midpoint, then a **boss arena**.
5. **Checkpoint shrines**: heal, save, and use the Evolution Shrine. One mid-dungeon.
6. **Exit**: clearing the boss opens a return portal. A Gate Disk works anywhere except boss arenas.

**Hard and Very Hard** add hidden rooms (breakable walls, switch puzzles) with Elite packs and extra chests.

### Records
Each dungeon stores the **best clear time** and the **highest mode cleared** for each creature. These feed evolution feats ("clear under 12:00", "clear on Hard"). The run timer starts at the entrance and pauses in menus.

### Slice dungeon: Drowned Spire (target ~15 min on a first run)
```
[Entrance]─path(patrol)─[Ambush A: 2 waves]─fork─┬─side path→[chest room]
                                                 └─path─[Ambush B: 2 waves]─[Shrine]
─[Mini-boss: Sluiceguard → drops Key]─[Key door]─long path (2 ambush triggers)
─[Ambush C: 3 waves]─[Boss: Spire Leviathan]
Hard: breakable wall in the chest room → [Hidden Elite room]
```
**Boss, the Spire Leviathan** (Water/Thunder serpent coiled around an aether obelisk), with 3 phases:
- **P1:** tail sweep (cone), water jet (line), surfacing slam (circles that follow you).
- **P2 (60%):** the obelisk charges and makes **safe zones**: rings of lightning leave only marked tiles safe.
- **P3 (25%):** adds Stormwings, and the jets fire in alternating lanes.

### Slice numbers (as built)
| | |
|---|---|
| Zone level | 1–15, scaled to the player; the Sluiceguard room is +2 levels, the boss +3 |
| Rooms | A and B 18×18 m (2 waves each), Sluiceguard 22×22 m, C 22×22 m (3 waves, forced Elite Rustcarapace), boss arena 32×32 m |
| Path triggers | 2 open-floor ambushes on the long path (they don't seal) |
| Patrols | 2 Gristlehops on the entrance path, dormant until you're within 8 m or hit them |
| Chests | 2, each 2 rolls from the chest table (floor Common) |
| Sluiceguard | base HP 1300 (+110/level), Water, melee; charge / floodgate / jets in turn; drops the key |
| Spire Leviathan | base HP 3400 (+240/level), Water; attacks every 2.6 / 2.2 / 1.9 s by phase |
| Lightning (P2+) | 5×5 grid of 6 m tiles, 4 safe tiles, 3.4 s warning, STR×4 damage; every 14–16 s |
| Lanes (P3) | 5 lanes, alternating odd/even; 2 Stormwings every 18 s (at most 2 alive) |
| First clear | one boss drop is raised to at least Epic, plus a Spire Core (boss material) |
| KO | lose carried shards (as in camp), respawn after 2.5 s at the shrine (unfinished rooms reset) or at camp (dungeon resets, run abandoned) |
| Portal | opens 9 m south of the obelisk; it arms once nobody is standing in it |

Bot reference (smoke test, Lv ~9 with an Alpha axe, one Ember Bolt every 4 s): the Sluiceguard falls in about 15 s and the Leviathan in about 35 s. A person moving and dodging telegraphs should take two to three times as long.

## Camera
- **High three-quarter view**: a pitch of about 55° down, a distance of about 14 m, following the player with slight lag. This matches the original's high, overhead feel.
- **Yaw**: fixed per area by default, with snap rotation in 45° steps on the shoulder buttons. No free-orbit.
- **Fixes to the original's complaints**: walls and props between the camera and the player **fade out**; a **minimap** (corner; in the slice it rotates with the camera and reveals rooms within 7 m) plus a full map on pause that fills in as you explore; ambush rooms auto-frame so the whole room fits on screen.
- **Zoom**: two levels (default and pulled back). Boss arenas use a wider fixed framing.
