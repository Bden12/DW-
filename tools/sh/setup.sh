#!/usr/bin/env bash
# One-time setup of a fresh Linux container (idempotent): Godot 4.4.1, the software Vulkan driver
# and xvfb for real-renderer screenshots, and a Python venv with bpy (Blender as a module),
# scikit-image and Pillow for the creature models. Usage: tools/sh/setup.sh [--no-blender]
set -euo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
mkdir -p "$SHARDFALL_TOOLS"

if [ ! -x "$SHARDFALL_TOOLS/godot" ]; then
  echo "== Godot 4.4.1"
  curl -sSL -o "$SHARDFALL_TOOLS/godot.zip" \
    https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip
  (cd "$SHARDFALL_TOOLS" && unzip -oq godot.zip && mv -f Godot_v4.4.1-stable_linux.x86_64 godot && rm godot.zip)
fi
"$SHARDFALL_TOOLS/godot" --version

if [ ! -f /usr/share/vulkan/icd.d/lvp_icd.json ] || ! command -v xvfb-run >/dev/null; then
  echo "== mesa-vulkan-drivers, xvfb"
  SUDO=""; [ "$(id -u)" = 0 ] || SUDO="sudo"
  $SUDO apt-get install -y -q mesa-vulkan-drivers libvulkan1 xvfb >/dev/null 2>&1 || \
    { $SUDO apt-get update -q >/dev/null && $SUDO apt-get install -y -q mesa-vulkan-drivers libvulkan1 xvfb >/dev/null; }
fi

if [ "${1:-}" != "--no-blender" ] && [ ! -x "$BPY" ]; then
  echo "== bpy venv (needs Python 3.13 for bpy 5.x)"
  PY=$(command -v python3.13 || command -v python3)
  "$PY" -m venv "$SHARDFALL_TOOLS/bvenv"
  "$SHARDFALL_TOOLS/bvenv/bin/pip" install -q bpy scikit-image pillow
fi
[ -x "$BPY" ] && "$BPY" -c "import bpy, skimage; print('bpy', bpy.app.version_string)"

echo "== first import (builds .godot/)"
timeout 300 "$GODOT" --headless --editor --quit-after 1500 --path . >/dev/null 2>&1 || true
echo "ready: . tools/sh/env.sh"
