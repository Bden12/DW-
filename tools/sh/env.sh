# Source this: `. tools/sh/env.sh`. Sets GODOT, BPY (Blender's Python) and the Vulkan driver path.
# tools/sh/setup.sh installs them under $SHARDFALL_TOOLS (default ~/.local/shardfall).
# On Windows (Git Bash) nothing is installed by setup.sh: GODOT is the Godot 4.4.1 exe (set GODOT to
# override; it is looked for on the PATH, then in Desktop/Downloads) and the real GPU's Vulkan
# driver is used, so VK_ICD_FILENAMES is left alone.
case "${OSTYPE:-}" in msys*|cygwin*|win32*) SHARDFALL_WINDOWS=1 ;; *) SHARDFALL_WINDOWS=0 ;; esac
export SHARDFALL_WINDOWS
export SHARDFALL_TOOLS="${SHARDFALL_TOOLS:-$HOME/.local/shardfall}"
if [ "$SHARDFALL_WINDOWS" = 1 ]; then
  if [ -z "${GODOT:-}" ]; then
    for c in "$(command -v godot 2>/dev/null)" "$HOME"/Desktop/Godot_v4.4*win64.exe "$HOME"/Downloads/Godot_v4.4*win64.exe; do
      [ -n "$c" ] && [ -f "$c" ] && GODOT="$c" && break
    done
  fi
  export GODOT="${GODOT:-godot}"
else
  export GODOT="${GODOT:-$(command -v godot 2>/dev/null || echo "$SHARDFALL_TOOLS/godot")}"
  export VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json}"
fi
export BPY="${BPY:-$SHARDFALL_TOOLS/bvenv/bin/python}"
# Logs go to this worktree's own .logs/ (git-ignored; .gdignore keeps Godot out), never a fixed /tmp path:
# on Windows every worktree shares one /tmp, so parallel sessions' runs would read each other's logs.
SF_LOGS="${SF_LOGS:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)/.logs}"
mkdir -p "$SF_LOGS" && { [ -f "$SF_LOGS/.gdignore" ] || : > "$SF_LOGS/.gdignore"; }
export SF_LOGS
# A Python 3 that really runs: on Windows `python3` is often the Microsoft Store stub, which only prints an error.
# Scripts call "$PYTHON", never python3 (same search as .claude/hooks/py.sh). Set PYTHON to override.
if [ -z "${PYTHON:-}" ]; then
  for c in python3 python py; do
    if "$c" -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)" >/dev/null 2>&1; then PYTHON="$c"; break; fi
  done
fi
export PYTHON="${PYTHON:-python3}"
