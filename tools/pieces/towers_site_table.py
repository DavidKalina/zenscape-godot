"""Throwaway: towers_site.gd from the bare Nahanni dump (scratch/towers/land2.bin,
dump2.gd with --pieces=0): the ground and the river's distance in the row's frame."""
import sys, math
sys.argv=['x']
exec(open('scratch/towers/map2.py').read().split('if __name__')[0])
CX, CZ, HEAD = 630.0, 1010.0, 180.0
LX0, LZ0, STEP, NXT, NZT = -640.0, -880.0, 20.0, 65, 101
tw = row(CX, CZ, HEAD)
g0 = hat(*tw(0, 0))
# wet cells
wets = set()
for j in range(NZ):
    for i in range(NX):
        if not math.isnan(WT[j*NX+i]): wets.add((i, j))
gs = []; ws = []
for j in range(NZT):
    for i in range(NXT):
        X, Z = tw(LX0+i*STEP, LZ0+j*STEP)
        gs.append(hat(X, Z)-g0)
        ci = round((X-X0)/ST); cj = round((Z-Z0)/ST); best = 100.0
        for dj in range(-10, 11):
            for di in range(-10, 11):
                if (ci+di, cj+dj) in wets: best = min(best, math.hypot(di, dj)*ST)
        ws.append(best)
def lit(a): 
    out=[]; 
    for k in range(0, len(a), NXT): out.append("\t"+", ".join("%.1f" % v for v in a[k:k+NXT])+",")
    return "\n".join(out)
src = f'''extends RefCounted
## The ground the towers stand on in the Nahanni map (profiles/nahanni.gd
## `pieces`, the row at ({CX:.0f}, {CZ:.0f}) heading {HEAD:.0f}), in the piece's own frame: the
## map's bare ground (no pieces) and how far the river is, on a grid. towers.gd
## grades its lanes against it and the study draws it as its meadow. Generated
## from the map; made again when the row moves (the grade would then miss).
const AT := Vector2({CX:.1f}, {CZ:.1f})
const HEADING := {HEAD:.1f}
## The grid: its first node (local x, z), spacing (m) and size.
const X0 := {LX0:.1f}
const Z0 := {LZ0:.1f}
const STEP := {STEP:.1f}
const NX := {NXT}
const NZ := {NZT}
## The bare ground (m) over the ground at the piece's origin ({g0:.1f} m in the map).
const GROUND := [
{lit(gs)}
]
## Metres to the river (100 where it is farther).
const WATER := [
{lit(ws)}
]
'''
open('scripts/pieces/towers_site.gd', 'w').write(src)
print("g0", g0, "ground range", min(gs), max(gs), "wet nodes", sum(1 for w in ws if w < 1))
