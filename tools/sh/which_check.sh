#!/usr/bin/env bash
# Recommends the narrowest check for what you changed (see skill test-scope). It only suggests;
# when unsure it picks the wider level. Usage: tools/sh/which_check.sh [base-ref, default origin/main]
# Compares the branch and the working tree to the base. Prints one of: none, unit, smoke, spire, full.
set -uo pipefail
cd "$(dirname "$0")/../.."
base="${1:-origin/main}"
files=$( { git diff --name-only "$base"...HEAD 2>/dev/null; git diff --name-only HEAD; git ls-files -o --exclude-standard; } | sort -u)
[ -z "$files" ] && { echo "none (nothing changed)"; exit 0; }
rank=0; why=""
bump() { # level-number reason
  if [ "$1" -gt "$rank" ]; then rank=$1; why="$2"; fi
}
while IFS= read -r f; do
  case "$f" in
    docs/*|*.md|art/*|.claude/*|tools/blender/*|tools/audio/*|tests/unit/*|tools/sh/*) bump 1 "$f" ;;
    tools/*.gd|tools/*.py|tests/run_tests.gd|tests/test_case.gd) bump 1 "$f" ;;
    scripts/world/drowned_spire.gd|scripts/world/ambush_room*.gd|scripts/world/floor_hazard.gd|scripts/world/dungeon_*.gd|scripts/world/crown_chamber.gd|scripts/world/lever*.gd|scripts/world/key_door.gd|scripts/world/breakable_wall.gd|scripts/enemies/spire_leviathan.gd|scripts/enemies/sluiceguard.gd|scripts/enemies/spout_pup.gd|scripts/enemies/water_tornado.gd|tests/fixtures/spire_entry.json)
      bump 3 "$f (Spire rooms, hazards, bosses)" ;;
    scripts/progression/*|scripts/economy/*|scripts/loot/*|scripts/resources/*|scripts/core/*|scripts/stats/*|scripts/combat/*|scripts/enemies/enemy_profiles.gd|scripts/enemies/enemy.gd|scripts/enemies/*)
      bump 3 "$f (balance, saves, enemies: spire; full if it touches saves, forge or evolution)" ;;
    scripts/world/field_area.gd|scripts/world/frontier_camp.gd|scripts/world/*|scripts/player/*|scripts/ui/*|scripts/items/*|scripts/creature/*|scenes/*)
      bump 2 "$f (camp, field, menus, player)" ;;
    scripts/audio/*|scripts/visuals/*|assets/*) bump 2 "$f (visuals/audio: smoke catches load errors)" ;;
    tests/smoke_*.gd|project.godot) bump 4 "$f (the bot or project settings changed)" ;;
    *) bump 4 "$f (unrecognised path: choose wide)" ;;
  esac
done <<< "$files"
case $rank in
  1) echo "unit: tools/sh/check.sh   [$why]" ;;
  2) echo "smoke: tools/sh/check.sh --smoke   [$why]" ;;
  3) echo "spire: tools/sh/check.sh --spire while iterating; --full once before merging if saves, forge, evolution or Hard are touched   [$why]" ;;
  *) echo "full: tools/sh/check.sh --full   [$why]" ;;
esac
echo "changed: $(echo "$files" | wc -l) files"
