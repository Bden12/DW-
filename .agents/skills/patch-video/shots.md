# Shots that record well

`rec.sh <project> name:secs:tool:args` (args split by `,,`). Checked December 2026 unless marked; read a tool's head for more modes.

| Shows | tool:args | Notes |
|---|---|---|
| Parrying a crowd | `patch_video/shots:crowd,,saltmere` (or `gloamfen`) | HUD off; the bot parries every booked blow; 20 s |
| Siege heart, moving to the open side | `patch_video/shots:heart,,saltmere` | dies at 20 s; 26 s |
| Compendium | `patch_video/shots:comp` | front page, then a section at 2.5 s; use zoom 1.3, cx .35, cy 0 |
| An Ordeal | `ordeal_play:style=parry,,err=0.02,,level=8` | 46 s; six bells rung |
| A jump course | `jump_gallery:-,,cross,,saltmere` | 17 s |
| Waysides | `wayside_shot:saltmere,,herd,,-` (`gust`, `launch`, `ruin`, `chain`) | random layout: a 0.2 s clip means the wayside wasn't there, so set `SEED=` 1, 2, 3 ... until it is longer |
| Status combos up close | `fx_gallery:x.png,,shatter` (`conduct`, `overload`, `blight`, `sunder`, `arc_bleed`) | 0.15x game time: in the cut use speed 2.4, aspeed 1, at 1.7, zoom 1.35. Leaves `x.png` in the repo: delete it |
| Tool films | `tool_film:starhook`, `tool_film:sunlens` | their own captions; letterboxed |
| Region tease | `glimpse_film:x_,,999` | 8 s; the name comes up at 3.5 s |
| Menu pages | `screenshot_camp:evoform,,x.png` (`evotree`, `weapons`, `bag`, `shop`, ...) | 1 s: take the last frame as a still |
| The Matriarch's moves | `matriarch_lab:frames` | long: copy it to an untracked tool and shorten `SCRIPT_MOVES` (`BLAZE` = burning gloom) |
| Fights, bosses, evolving, camp, vistas, title | skill `trailer`: `tools/sh/trailer.sh` clips | start at `<shot>.rec` / 60 s. Reuse them only if the look hasn't changed since |

Before/after of a look: the two pictures side by side as one 1920x1080 still.

## Traps
- A new worktree has no `*.import` files (git ignores them): without `tools/sh/import.sh` the art is missing and clips look like toys.
- Two recordings at a time is safe on the owner's PC; with the voice model running as well both slow down, but finish.
- A 1080p window records at about 1061 rows; `cut.py` scales and crops it.
- Only stop Godot processes you started: other sessions record too.
