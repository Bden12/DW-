#!/usr/bin/env bash
# Run a hook's Python script with a Python that really works, on Linux, macOS and Windows (Git Bash).
# On Windows `python3` is often the Microsoft Store stub, which prints an error and exits 9009: the
# hook then silently did nothing. Also puts GitHub Desktop's git on PATH when no git is, so hooks
# that call git see the repo. Usage: bash py.sh <script.py> [args]; stdin passes through.
if ! command -v git >/dev/null 2>&1; then
  for g in /c/Users/*/AppData/Local/GitHubDesktop/app-*/resources/app/git/cmd "/c/Program Files/Git/cmd"; do
    [ -x "$g/git.exe" ] && PATH="$g:$PATH" && export PATH
  done
fi
for py in python3 python py; do
  if "$py" -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)" >/dev/null 2>&1; then
    exec "$py" "$@"
  fi
done
echo "hook: no working Python found, skipping $(basename "$1")" >&2
exit 0
