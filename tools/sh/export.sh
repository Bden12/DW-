#!/usr/bin/env bash
# Builds the Windows game people can install: tools/sh/export.sh [out dir, default export/]
#   -> <out>/EvoShard-<version>-windows.zip (exe, pck, read-me, Godot's licences) and the same files unzipped beside it.
# The version is config/version in project.godot. The first run fetches Godot's export templates (about 1 GB) and keeps the one it needs.
# Tests, tools, docs and the site stay out (export_presets.cfg); tools/export_check.gd then loads every game file from the pack.
set -euo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
out="${1:-export}"; mkdir -p "$out"; out="$(cd "$out" && pwd)"
[ -f "$out/.gdignore" ] || : > "$out/.gdignore"
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[ -n "$version" ] || { echo "no config/version in project.godot"; exit 1; }
commit=$(git rev-parse --short HEAD); [ -z "$(git status --porcelain --untracked-files=no)" ] || commit="$commit+changes"

pin=4.4.1
case "$("$GODOT" --version)" in "$pin".stable*) ;; *) echo "needs Godot $pin (skill setup)"; exit 1 ;; esac
if [ "$EVOSHARD_WINDOWS" = 1 ]; then templates="$APPDATA/Godot/export_templates/$pin.stable"
else templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$pin.stable"; fi
if [ ! -f "$templates/windows_release_x86_64.exe" ]; then
  echo "== export templates $pin (about 1 GB, once)"
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  file="Godot_v$pin-stable_export_templates.tpz"; url="https://github.com/godotengine/godot/releases/download/$pin-stable"
  curl -fsSL --retry 3 -o "$tmp/$file" "$url/$file"
  curl -fsSL --retry 3 "$url/SHA512-SUMS.txt" | grep " $file\$" > "$tmp/sum"
  (cd "$tmp" && sha512sum -c sum)
  mkdir -p "$templates"
  unzip -ojq "$tmp/$file" templates/windows_release_x86_64.exe templates/version.txt -d "$templates"
fi

echo "== import"; tools/sh/import.sh
name="EvoShard-$version-windows"; dir="$out/$name"
rm -rf "$dir" "$out/$name.zip"; mkdir -p "$dir"
echo "== export $name ($commit)"
timeout 600 "$GODOT" --headless --path . --export-release Windows "$dir/EvoShard.exe" > "$SF_LOGS/export.log" 2>&1 \
  || { grep -a ERROR "$SF_LOGS/export.log" | head; exit 1; }
[ -s "$dir/EvoShard.exe" ] && [ -s "$dir/EvoShard.pck" ] || { echo "no build: see $SF_LOGS/export.log"; exit 1; }

echo "== check"
git ls-files scripts scenes art assets | grep -E '\.(gd|tscn|tres|glb|ogg|wav|png|jpg|gdshader)$' | grep -vE '/src/|cindrel_fox_albedo' > "$SF_LOGS/export_files.txt"   # the old fox's coat stays out (step 483)
root="$PWD"
(cd "$out" && timeout 300 "$GODOT" --headless --main-pack "$dir/EvoShard.pck" --script "$root/tools/export_check.gd" -- "$SF_LOGS/export_files.txt" \
  "$dir/GODOT-LICENSES.txt") > "$SF_LOGS/export_check.log" 2>&1 || { grep -aE 'MISSING|BROKEN|export check|ERROR' "$SF_LOGS/export_check.log" | head -30; exit 1; }
grep -a 'export check' "$SF_LOGS/export_check.log"

cat > "$dir/READ-ME.txt" <<T
EvoShard $version (test build $commit)

To play: unzip the whole folder first, then run EvoShard.exe. Keep EvoShard.pck beside it.
Windows may say "Windows protected your PC", because the build isn't signed: More info, then Run anyway.
Needs 64-bit Windows and a graphics card with Vulkan. Slow? Options has graphics quality, render scale and a frame limit.

Your save and the logs are in  %APPDATA%\\Godot\\app_userdata\\EvoShard
A save from before the new name (ShardFall) is copied there the first time you play; the old folder stays as it was.
If something breaks, send the newest file in its "logs" folder and say what you were doing.
T
sed -i 's/$/\r/' "$dir/READ-ME.txt"
"$PYTHON" -c 'import shutil,sys; shutil.make_archive(sys.argv[1], "zip", sys.argv[2], sys.argv[3])' "$out/$name" "$out" "$name"
echo "ready: $out/$name.zip ($(du -m "$out/$name.zip" | cut -f1) MB)"
