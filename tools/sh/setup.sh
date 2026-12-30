#!/usr/bin/env bash
# One-time setup of a fresh Linux container (idempotent): Godot 4.4.1, the software Vulkan driver
# and xvfb for real-renderer screenshots, and a Python venv with bpy (Blender as a module),
# scikit-image and Pillow for the creature models. Usage: tools/sh/setup.sh [--no-blender]
set -euo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
mkdir -p "$EVOSHARD_TOOLS"

# Reinstall when the binary is missing or is another version (containers may ship an older Godot
# at this path, e.g. 4.3), so the pin holds without deleting anything by hand first.
GODOT_PIN=4.4.1
have=$("$EVOSHARD_TOOLS/godot" --version 2>/dev/null || true)
if [ "${have#"$GODOT_PIN".}" = "$have" ]; then
  echo "== Godot $GODOT_PIN (found: ${have:-none})"
  rm -f "$EVOSHARD_TOOLS/godot" "$EVOSHARD_TOOLS/godot.zip"
  curl -fsSL --retry 3 -o "$EVOSHARD_TOOLS/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/$GODOT_PIN-stable/Godot_v$GODOT_PIN-stable_linux.x86_64.zip"
  (cd "$EVOSHARD_TOOLS" && unzip -oq godot.zip && mv -f "Godot_v$GODOT_PIN-stable_linux.x86_64" godot \
    && chmod +x godot && rm godot.zip)
fi
"$EVOSHARD_TOOLS/godot" --version

if [ ! -f /usr/share/vulkan/icd.d/lvp_icd.json ] || ! command -v xvfb-run >/dev/null; then
  echo "== mesa-vulkan-drivers, xvfb"
  SUDO=""; [ "$(id -u)" = 0 ] || SUDO="sudo"
  $SUDO apt-get install -y -q mesa-vulkan-drivers libvulkan1 xvfb >/dev/null 2>&1 || \
    { $SUDO apt-get update -q >/dev/null && $SUDO apt-get install -y -q mesa-vulkan-drivers libvulkan1 xvfb >/dev/null; }
fi

if [ "${1:-}" != "--no-blender" ] && [ ! -x "$BPY" ]; then
  echo "== bpy venv (needs Python 3.13 for bpy 5.x)"
  PY=$(command -v python3.13 || command -v python3)
  "$PY" -m venv "$EVOSHARD_TOOLS/bvenv"
  "$EVOSHARD_TOOLS/bvenv/bin/pip" install -q bpy scikit-image pillow
fi
[ -x "$BPY" ] && "$BPY" -c "import bpy, skimage; print('bpy', bpy.app.version_string)"

echo "== first import (builds .godot/)"
"$PYTHON" tools/sh/check_state.py shapes   # a container image can hold .import files from before step 622 (no shadow shapes)
timeout 300 "$GODOT" --headless --editor --quit-after 1500 --path . >/dev/null 2>&1 || true
"$PYTHON" tools/sh/check_state.py imported 2>/dev/null || true
echo "ready: . tools/sh/env.sh"
