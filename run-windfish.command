#!/bin/zsh
cd "${0:A:h}"
exec python3 tools/play.py --no-pull -- --no-title --world=doors --alt=170 --heading=160 --hour=15 --windfish "$@"
