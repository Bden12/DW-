# Source this: `. tools/sh/env.sh`. Sets GODOT, BPY (Blender's Python) and the Vulkan driver path.
# tools/sh/setup.sh installs them under $SHARDFALL_TOOLS (default ~/.local/shardfall).
export SHARDFALL_TOOLS="${SHARDFALL_TOOLS:-$HOME/.local/shardfall}"
export GODOT="${GODOT:-$(command -v godot 2>/dev/null || echo "$SHARDFALL_TOOLS/godot")}"
export BPY="${BPY:-$SHARDFALL_TOOLS/bvenv/bin/python}"
export VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json}"
