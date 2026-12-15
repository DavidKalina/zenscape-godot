#!/bin/zsh
cd "${0:A:h}" || exit 1
exec python3 tools/play.py studies/spectator_study.tscn -- --no-title "$@"
