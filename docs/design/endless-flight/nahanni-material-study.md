# Nahanni limestone and river study

Use `python3 tools/play.py -- --no-title --world=nahanni --seed=1 --at=2025,-1120 --alt=100 --hour=8.7` for A. Add `--limestone=paint` for B or `--limestone=natural` for C. The tiles pack relief slopes, mineral tone and cavity visibility. Both sample the world on three axes at two scales. C also changes roughness and adds moss.

Add `--river-study` independently for the moving channels. The shader varies the visible banks, bed visibility, silt colour and foam. Channel geometry, flow paths and collision are unchanged.

Local comparison images and viewer live in `scratch/nahanni_compare/`. The driver is `scratch/nahanni_compare.gd`, with aerial, low, ground, river and bank views held for 92 frames. Use seed 1, hour 8.7 and day 0. Performance and motion remain unmeasured.
