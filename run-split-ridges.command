#!/bin/zsh
set -u
cd "${0:A:h}"
if [[ -n "${GODOT_BIN:-}" ]]; then export GODOT="$GODOT_BIN"; fi
exec python3 tools/play.py --no-pull studies/split_ridges.tscn -- --no-title "$@"
