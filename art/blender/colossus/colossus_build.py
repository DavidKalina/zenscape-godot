"""The broken colossus (docs/design/isle-kit/spec-isle-sets.md, trunk task 2):
a calm robed figure built of giant stone courses, its legs standing and its
torso, head and a forearm fallen, each piece its own isle kit id.

The figure is one signed distance field in its standing frame (metres, Z up,
facing -Y; its feet on their plinths at z 3.5, its crown at about z 86):
massed forms (ellipsoids, tapered capsules, a flared kilt, a hooded mantle)
smoothly joined, then pleats and folds, then the masonry: bed joints every
CH m, a few vertical joints, chipped arrises, knocked-off pieces, pitted wear.
Each piece cuts its part out along a ragged break (stepped along the
courses), turns it to where it fell (`FALL`) and is meshed by surface nets
on a grid, then baked by the isle kit's own bake (art/blender/isle_kit/
isle_kit_bake.py: its low stone, unwrap, maps), so it draws in the kit's
baked stone. Units: the kit's (metres / GROW 1.6), as every isle kit piece;
isle_ruin grows it back.

    python tools/blender.py run art/blender/colossus/colossus_build.py -- --piece legs
    python tools/blender.py run art/blender/colossus/colossus_build.py -- --piece head --preview

Writes assets/models/isle_kit/colossus_<piece>_a{.glb,_colour.png,
_normal.png,.hulls.json,.bake.json}; --preview renders workbench stills of
the high mesh to scratch/colossus/ instead of baking.
"""

import argparse
import json
import math
import sys
import time
from pathlib import Path

import bmesh
import bpy
import numpy as np

HERE = Path(__file__).resolve()
ROOT = HERE.parents[3]
KIT_BAKE = ROOT / "art" / "blender" / "isle_kit" / "isle_kit_bake.py"
SCRATCH = ROOT / "scratch" / "colossus"
GROW = 1.6
CH = 3.2      # a course's height (m)
BL = 4.6      # a block's length (m)
GROUND = -3.0  # the buried faces' cut

# The kit's bake, without its main().
_src = KIT_BAKE.read_text().rsplit("\nmain()", 1)[0]
kit = {"__file__": str(KIT_BAKE), "__name__": "isle_kit_bake"}
exec(compile(_src, str(KIT_BAKE), "exec"), kit)


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--piece", required=True, choices=["legs", "torso", "head", "hand"])
    p.add_argument("--preview", action="store_true")
    p.add_argument("--upright", action="store_true", help="preview standing, not fallen")
    p.add_argument("--h", type=float, default=0.0, help="grid step (m); 0 the piece's own")
    return p.parse_args(argv)


# ---------------------------------------------------------------- noise

def _hash(a, b, c, s=0.0):
    v = np.sin(a * 127.1 + b * 311.7 + c * 74.7 + s * 19.19) * 43758.5453
    return v - np.floor(v)


def vnoise(x, y, z, s=0.0):
    """Value noise in [-1, 1]."""
    x = x.astype(np.float64); y = y.astype(np.float64); z = z.astype(np.float64)
    xi, yi, zi = np.floor(x), np.floor(y), np.floor(z)
    fx, fy, fz = x - xi, y - yi, z - zi
    ux, uy, uz = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy), fz * fz * (3 - 2 * fz)
    out = 0.0
    for dx in (0, 1):
        wx = ux if dx else 1 - ux
        for dy in (0, 1):
            wy = uy if dy else 1 - uy
            for dz in (0, 1):
                wz = uz if dz else 1 - uz
                out = out + wx * wy * wz * _hash(xi + dx, yi + dy, zi + dz, s)
    return (out * 2.0 - 1.0).astype(np.float32)


def fbm(x, y, z, f, octaves=3, s=0.0):
    out = 0.0; a = 1.0; tot = 0.0
    for o in range(octaves):
        out = out + a * vnoise(x * f, y * f, z * f, s + o * 7.0)
        tot += a; a *= 0.5; f *= 2.03
    return out / tot


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- shapes

def smin(a, b, k):
    if np.isscalar(k) and k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def ell(P, c, r):
    X, Y, Z = P
    ax, ay, az = (X - c[0]) / r[0], (Y - c[1]) / r[1], (Z - c[2]) / r[2]
    k0 = np.sqrt(ax * ax + ay * ay + az * az)
    k1 = np.sqrt((ax / r[0]) ** 2 + (ay / r[1]) ** 2 + (az / r[2]) ** 2)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)


def cone(P, a, b, ra, rb):
    X, Y, Z = P
    a = np.asarray(a, np.float32); b = np.asarray(b, np.float32)
    ba = b - a
    px, py, pz = X - a[0], Y - a[1], Z - a[2]
    t = np.clip((px * ba[0] + py * ba[1] + pz * ba[2]) / float(ba @ ba), 0.0, 1.0)
    dx, dy, dz = px - ba[0] * t, py - ba[1] * t, pz - ba[2] * t
    return np.sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * t)


def rbox(P, c, half, r):
    X, Y, Z = P
    qx = np.abs(X - c[0]) - half[0] + r
    qy = np.abs(Y - c[1]) - half[1] + r
    qz = np.abs(Z - c[2]) - half[2] + r
    out = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2 + np.maximum(qz, 0) ** 2)
    return out + np.minimum(np.maximum(np.maximum(qx, qy), qz), 0) - r


def lerp(a, b, t):
    return a + (b - a) * t


def plane_cut(P, at, normal, rough):
    """Distance to the half space past `at` along `normal` (keep the side
    against it), roughened."""
    X, Y, Z = P
    n = np.asarray(normal, np.float32); n = n / np.linalg.norm(n)
    d = (X - at[0]) * n[0] + (Y - at[1]) * n[1] + (Z - at[2]) * n[2]
    return -(d) + rough


def rough_break(P, s):
    X, Y, Z = P
    return 0.55 * fbm(X, Y, Z, 0.35, 3, s) + 0.22 * vnoise(X * 1.4, Y * 1.4, Z * 1.4, s + 3)


def stepped(P, base, steps, s):
    """A break along the courses: each block column (BL m) stops at its own
    course, base + 0..steps courses, roughened. Returns that height."""
    X, Y, Z = P
    cx = X / BL - 0.5; cy = Y / BL - 0.5
    bx = np.floor(cx); by = np.floor(cy)
    wx = smoothstep(0.38, 0.62, cx - bx); wy = smoothstep(0.38, 0.62, cy - by)
    k = 0.0
    for ix, fx in ((0, 1 - wx), (1, wx)):
        for iy, fy in ((0, 1 - wy), (1, wy)):
            k = k + fx * fy * np.floor(_hash(bx + ix, by + iy, 3.0, s) * (steps + 1))
    return base + k * CH + 0.7 * vnoise(X * 0.4, Y * 0.4, 0 * X, s + 9)


# ---------------------------------------------------------------- the figure

def legs(P):
    X, Y, Z = P
    d = None
    for s in (-1.0, 1.0):
        pl = np.minimum(
            rbox(P, (s * 17.5, -3.5, 0.25), (6.5, 8.6, 3.25), 0.35),
            rbox(P, (s * 17.5, -3.5, -1.6), (7.5, 9.6, 2.1), 0.3))
        heel = ell(P, (s * 17.2, 0.8, 5.0), (2.6, 2.6, 2.4))
        foot = smin(heel, ell(P, (s * 17.4, -2.6, 5.1), (2.8, 4.8, 2.4)), 1.0)
        foot = smin(foot, ell(P, (s * 17.6, -6.4, 4.4), (3.0, 2.4, 1.25)), 0.8)
        toes = None
        for off, dy, r in ((-2.05, 0.0, 0.95), (-0.85, 0.1, 0.72), (0.15, 0.45, 0.66), (1.05, 0.85, 0.6), (1.85, 1.35, 0.55)):
            t = ell(P, (s * (17.6 + off), -8.45 + dy, 3.5 + r * 0.75), (r, r * 1.35, r * 0.9))
            toes = t if toes is None else np.minimum(toes, t)
        foot = smin(foot, toes, 0.3)
        # a slim ankle, the calf swelling high at the back, a knee cap
        shin = cone(P, (s * 16.9, 0.6, 6.6), (s * 11.5, 0.2, 26.0), 2.5, 3.9)
        shin = smin(shin, ell(P, (s * 13.7, 2.3, 17.8), (3.5, 3.3, 5.9)), 1.6)
        shin = smin(shin, ell(P, (s * 11.6, -2.6, 25.2), (2.5, 1.7, 2.5)), 0.9)
        shin = smax(shin, -ell(P, (s * 12.1, -4.0, 22.4), (2.6, 0.9, 0.5)), 0.5)
        leg = smin(foot, shin, 1.3)
        leg = smin(leg, cone(P, (s * 11.5, 0.2, 26.0), (s * 6.2, 0.6, 43.5), 4.4, 6.2), 1.6)
        leg = np.maximum(leg, 3.5 - Z)
        leg = smin(leg, pl, 0.35)
        d = leg if d is None else np.minimum(d, leg)
    # The kilt: flared from the waist to a hem just above the knees, pleated,
    # belted; its soffit between the legs is the fly-through's roof.
    # rounded over the hips, falling near straight, the hem flaring out
    t = np.clip((Z - 31.0) / 20.0, 0.0, 1.0)
    u = 1.0 - t
    swell = 0.4 * smoothstep(0.0, 0.35, u) + 0.6 * u ** 1.8
    th = np.arctan2(Y, X)
    hem = 31.6 - 1.6 * np.abs(np.sin(th)) + 0.4 * np.sin(th * 5.0 + 1.0)
    flare = 1.0 - smoothstep(0.0, 3.5, Z - hem)
    a = 10.0 + 5.6 * swell + 0.9 * flare; b = 7.3 + 2.3 * swell + 0.6 * flare
    e = np.sqrt((X / a) ** 2 + ((Y - 0.4) / b) ** 2)
    kb = (e - 1.0) * np.minimum(a, b) * 0.9
    # broad pleats, not on the apron
    apron_w = 2.9 + 0.07 * (50.0 - Z)
    off_apron = smoothstep(apron_w - 0.5, apron_w + 1.0, np.abs(X)) + (Y > 0)
    off_apron = np.clip(off_apron, 0.0, 1.0)
    k = kb + 1.0 * u ** 0.6 * off_apron * (np.abs(np.sin(th * 7.0 + 0.5 * np.sin(th * 3.0))) - 0.5)
    k = smax(k, hem - Z, 0.4)
    # a heavy hem band
    k = smin(k, smax(kb - 0.55, np.abs(Z - hem - 0.85) - 0.85, 0.25), 0.2)
    # the apron: a flat panel down the front, hanging below the hem
    ap = smax(kb - 1.0, np.abs(X) - apron_w, 0.15)
    ap = smax(ap, Y + 2.0, 0.2)
    ap = smax(ap, 29.2 - Z, 0.3)
    ap = smax(ap, Z - 48.6, 0.3)
    k = np.minimum(k, ap)
    # the belt
    k = k - 0.6 * (1 - smoothstep(0.6, 1.1, np.abs(Z - 49.8)))
    k = np.maximum(k, Z - 62.0)
    return smin(d, k, 0.9)


def torso(P):
    """A broad archaic chest: shoulders, collarbones and two flat pectoral
    planes, a mantle over the shoulders and back with a collar edge across
    the chest, the upper arms hanging clear of the sides."""
    X, Y, Z = P
    AX = np.abs(X)
    Pm = (AX, Y, Z)
    body = rbox(P, (0.0, 0.6, 59.0), (8.2, 5.4, 11.0), 4.2)
    # in at the waist
    body = smax(body, (AX - (6.6 + 0.16 * np.clip(Z - 47.0, 0.0, None))) * 0.9, 1.5)
    body = smin(body, ell(P, (0.0, -0.6, 53.0), (7.2, 5.6, 6.0)), 1.5)
    # shoulders (deltoids) and the slope up to the neck
    body = smin(body, ell(Pm, (10.6, 0.8, 66.4), (4.4, 4.4, 4.0)), 2.0)
    body = smin(body, cone(Pm, (8.4, 1.0, 68.4), (0.0, 1.0, 71.2), 3.0, 4.0), 2.0)
    # the neck, up to its break
    body = smin(body, cone(P, (0.0, 0.8, 67.0), (0.0, 0.6, 76.0), 4.1, 3.9), 1.5)
    # collarbones and the pectoral planes, a clean shelf under them
    body = smin(body, cone(Pm, (1.6, -3.9, 68.3), (8.4, -2.9, 69.0), 0.75, 0.65), 0.9)
    pec = rbox(Pm, (4.0, -5.0, 63.6), (3.6, 1.4, 2.7), 1.0)
    body = smin(body, pec, 0.6)
    body = smax(body, -ell(Pm, (4.0, -6.4, 60.55), (3.6, 1.0, 0.45)), 0.3)  # their lower edge
    body = smax(body, -ell(P, (0.0, -6.6, 63.4), (0.55, 1.1, 3.0)), 0.4)  # sternum groove
    # the mantle: a thick cloth over the back and shoulders, its front edge
    # a collar across the top of the chest, dropping over the upper arms
    zedge = 66.4 - 1.15 * np.clip(AX - 6.0, 0.0, None)
    region = np.minimum(1.2 - Y, (zedge - Z) * 0.8)
    m = smax(body - 0.85, region, 0.3)
    # a rolled hem along the mantle's edge
    m = np.minimum(m, smax(np.abs(region) - 0.55, body - 1.4, 0.2))
    m = smax(m, 52.5 + 0.8 * np.sin(X * 0.5) - Z, 0.4)
    m = m + 0.3 * (np.abs(np.sin(X * 0.75)) - 0.5) * smoothstep(1.0, 4.0, Y) * smoothstep(66.0, 58.0, Z)
    d = smin(body, m, 0.25)
    # the arms: the left (+X) to a break above the elbow, the right a stump
    for s, keep in ((1.0, 0.88), (-1.0, 0.4)):
        sh = np.array((s * 11.6, 0.9, 66.0), np.float32)
        el = np.array((s * 14.9, 1.6, 52.5), np.float32)
        arm = cone(P, sh, el, 3.7, 2.8)
        arm = smin(arm, ell(P, tuple(lerp(sh, el, 0.4) + np.array((0, -0.9, 0), np.float32)), (2.9, 2.9, 4.4)), 1.0)
        # the mantle's edge hangs over the upper arm
        arm = smin(arm, smax(arm - 0.7, Z - (zedge - 0.5), 0.3), 0.2)
        at = lerp(sh, el, keep)
        arm = np.maximum(arm, plane_cut(P, at, -(el - sh), 0.6 * rough_break(P, 11 + s)))
        d = smin(d, arm, lerp(0.5, 2.0, smoothstep(58.0, 64.0, Z)))
    return d


def arc_groove(P, xc, zc, half, curve, width, y0):
    """A cut line on a face looking down -Y: z = zc + curve * u^2 over
    |x - xc| < half, from the front back to y0. Its solid's distance."""
    X, Y, Z = P
    u = (X - xc) / half
    g = np.abs(Z - (zc + curve * u * u)) - width
    g = np.maximum(g, np.abs(X - xc) - half)
    return np.maximum(g, Y - y0)


def head(P):
    """An archaic face, symmetric, of big planes: a domed cap over a band,
    a brow shelf, a long straight nose, closed lids, full closed lips,
    a strong chin, long ears. Then two deliberate breaks."""
    X, Y, Z = P
    AX = np.abs(X)
    Pm = (AX, Y, Z)  # mirrored: one side's features serve both
    cran = ell(P, (0.0, 0.9, 80.4), (5.3, 5.9, 6.1))
    face = rbox(P, (0.0, -1.6, 77.0), (4.1, 3.4, 5.2), 1.9)
    # the jaw narrows under the cheekbones
    jaw = AX - (4.3 - 0.42 * np.clip(76.8 - Z, 0.0, None))
    face = smax(face, jaw * 0.85, 1.0)
    f = smin(cran, face, 1.6)
    # cheek planes
    f = smin(f, ell(Pm, (2.75, -3.9, 77.0), (1.7, 1.25, 2.0)), 1.1)
    # the brow: one clean shelf across
    f = smin(f, rbox(P, (0.0, -4.95, 80.55), (3.7, 0.65, 0.5), 0.45), 0.7)
    # sockets, and closed lids filling them
    f = smax(f, -ell(Pm, (1.85, -5.45, 79.15), (1.55, 1.05, 0.95)), 0.35)
    f = smin(f, ell(Pm, (1.85, -4.75, 79.05), (1.38, 0.8, 0.78)), 0.2)
    lid = arc_groove(Pm, 1.85, 78.72, 1.2, 0.28, 0.09, -5.25)
    f = smax(f, -lid, 0.05)
    # the nose: long and straight, from the brow to a broad base
    nose = cone(P, (0.0, -5.25, 80.1), (0.0, -6.75, 76.4), 0.55, 0.9)
    nose = smin(nose, ell(Pm, (0.75, -5.95, 76.5), (0.75, 0.5, 0.5)), 0.6)
    f = smin(f, nose, 0.7)
    f = smax(f, -ell(P, (0.0, -7.2, 75.55), (1.4, 0.9, 0.35)), 0.25)
    # full closed lips, the line lifting a little at its ends
    f = smin(f, ell(P, (0.0, -5.55, 75.0), (1.85, 0.7, 0.52)), 0.35)
    f = smin(f, ell(P, (0.0, -5.35, 74.3), (1.6, 0.7, 0.5)), 0.35)
    f = smax(f, -arc_groove(P, 0.0, 74.66, 1.8, 0.2, 0.08, -5.35), 0.05)
    f = smax(f, -ell(P, (0.0, -5.75, 73.72), (1.3, 0.4, 0.3)), 0.25)
    # a strong chin
    f = smin(f, ell(P, (0.0, -4.85, 72.85), (2.0, 1.25, 1.25)), 0.8)
    # the band round the brow, a boss at its front
    band = smax(cran - 0.6, np.abs(Z - 82.0) - 0.85, 0.25)
    band = smin(band, rbox(P, (0.0, -5.6, 82.0), (1.1, 0.45, 1.05), 0.3), 0.2)
    f = smin(f, band, 0.2)
    # long ears, the lobes hanging
    ear = ell(Pm, (5.2, 0.7, 77.3), (1.05, 1.75, 3.5))
    ear = smax(ear, -ell(Pm, (6.05, 0.5, 77.9), (0.6, 1.05, 2.2)), 0.2)
    f = smin(f, ear, 0.5)
    # the neck
    f = smin(f, cone(P, (0.0, 0.8, 69.5), (0.0, 0.6, 75.5), 3.8, 3.8), 1.2)
    # breaks: the band and cap's back corner gone (right, +X) ...
    s = (X * 0.55 + Z * 0.62 + Y * 0.4) / 0.9 - 59.5
    f = smax(f, s + 0.5 * rough_break(P, 31), 0.15)
    # ... and a crack across the left cheek, toward the ear
    c = (4.0 * X - 2.4 * Z + 196.0) / 4.66 + 0.12 * vnoise(X * 1.7, Y * 1.7, Z * 1.7, 33.0)
    crack = np.maximum(np.abs(c) - 0.1, np.abs(Z - 75.9) - 2.7)
    crack = np.maximum(crack, Y - (-2.9))
    return smax(f, -crack, 0.06)


def hand(P):
    # modelled at x 16; the arm's elbow is at x 13.8
    X, Y, Z = P[0] + 2.4, P[1], P[2]
    P = (X, Y, Z)
    el = np.array((16.2, 1.2, 54.2), np.float32)
    wr = np.array((16.6, -9.8, 55.0), np.float32)
    d = cone(P, el, wr, 3.0, 2.2)
    d = smin(d, ell(P, (16.4, -2.5, 54.4), (3.0, 4.5, 2.7)), 1.2)
    d = smin(d, rbox(P, (16.6, -12.6, 55.2), (2.6, 2.7, 0.85), 0.75), 1.0)
    for dx, ln in ((-1.9, 3.7), (-0.65, 4.4), (0.6, 4.2), (1.8, 3.4)):
        k = (16.6 + dx, -15.0, 55.35)
        m = (16.6 + dx * 1.05, -15.0 - ln * 0.55, 55.5)
        tip = (16.6 + dx * 1.1, -15.0 - ln, 56.3)
        r = 0.66 if abs(dx) < 1.5 else 0.58
        d = smin(d, cone(P, k, m, r, r * 0.92), 0.35)
        d = smin(d, cone(P, m, tip, r * 0.92, r * 0.8), 0.2)
    d = smin(d, cone(P, (18.9, -11.4, 55.1), (20.6, -13.6, 55.9), 0.9, 0.7), 0.6)
    d = smin(d, cone(P, (20.6, -13.6, 55.9), (21.3, -15.6, 56.6), 0.7, 0.6), 0.25)
    d = np.maximum(d, plane_cut(P, lerp(el, wr, 0.12), (wr - el), rough_break(P, 21)))
    return d


# ---------------------------------------------------------------- pieces

def rot(axis, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    if axis == "x":
        return np.array(((1, 0, 0), (0, c, -s), (0, s, c)), np.float32)
    if axis == "y":
        return np.array(((c, 0, s), (0, 1, 0), (-s, 0, c)), np.float32)
    return np.array(((c, -s, 0), (s, c, 0), (0, 0, 1)), np.float32)


def piece_def(name):
    """Its shape (statue frame), its fall (p_piece = R q + T), the statue
    box it lies in, grid step, budgets."""
    if name == "legs":
        def shape(P):
            d = legs(P)
            top = stepped(P, 47.4, 2, 1.0)
            return d, 0.4 * (P[2] - top) + rough_break(P, 2)
        return dict(shape=shape, R=np.eye(3, dtype=np.float32), T=np.zeros(3, np.float32),
                    box=((-26, -14.5, -4), (26, 12, 58)), h=0.2, near=12000, far=2500, tex=2048)
    if name == "torso":
        def shape(P):
            d = torso(P)
            bottom = stepped(P, 46.0, 2, 4.0)
            top = stepped(P, 70.6, 1, 6.0)
            cut = np.maximum(0.4 * (bottom - P[2]) + rough_break(P, 5), 0.4 * (P[2] - top) + 0.6 * rough_break(P, 6))
            return d, cut
        R = rot("z", -28) @ rot("y", 18) @ rot("x", -84)
        q0 = np.array((0.0, 0.0, 60.5), np.float32)
        T = -(R @ q0) + np.array((0.0, 0.0, 3.2), np.float32)
        return dict(shape=shape, R=R, T=T, box=((-20, -11, 44), (21, 11, 76)), h=0.18,
                    near=12000, far=2500, tex=2048)
    if name == "head":
        def shape(P):
            d = head(P)
            return d, 0.5 * (stepped(P, 70.2, 1, 7.0) - P[2]) + 0.45 * rough_break(P, 7)
        R = rot("z", 35) @ rot("y", -32) @ rot("x", -62)
        q0 = np.array((0.0, -0.5, 78.5), np.float32)
        T = -(R @ q0) + np.array((0.0, 0.0, 4.0), np.float32)
        return dict(shape=shape, R=R, T=T, box=((-7.5, -8.5, 66), (7.5, 8.5, 87.5)), h=0.1,
                    near=6000, far=1500, tex=1024)
    if name == "hand":
        def shape(P):
            return hand(P), np.full_like(P[0], -1e3)
        R = rot("z", 20) @ rot("x", 9)
        q0 = np.array((14.0, -6.0, 54.8), np.float32)
        T = -(R @ q0) + np.array((0.0, 0.0, 0.7), np.float32)
        return dict(shape=shape, R=R, T=T, box=((9.6, -21, 50.5), (20.6, 5, 59)), h=0.09,
                    near=6000, far=1500, tex=1024)


MASON = {
    # wear, pit, chip, chunk amplitudes; bed joints at these heights (else
    # every course); no vertical joints inside the face box
    "legs": dict(wear=0.4, pit=0.3, chip=0.5, chunk=0.2, beds=None, face=None, joint=0.8,
                 novert=(30.0, 48.8)),
    "torso": dict(wear=0.4, pit=0.3, chip=0.5, chunk=0.2, beds=None, face=(7.8, -3.0), joint=0.6),
    "head": dict(wear=0.3, pit=0.15, chip=0.35, chunk=0.0,
                 beds=(70.4, 75.85, 81.05), face=(4.6, -2.6)),
    "hand": dict(wear=0.6, pit=0.5, chip=0.7, chunk=0.3, beds=None, face=None),
}


def masonry(q, n, seed, m=None):
    """The stone's work on the figure's surface (statue frame `q`, unit
    normal `n`): pushed in (+) by wear, joints, chips. Returns the push and
    the joint and chip weights (for the colour)."""
    m = m or dict(wear=1.0, pit=1.0, chip=1.0, chunk=1.0, beds=None, face=None)
    X, Y, Z = q
    nx, ny, nz = n
    wear = 0.11 * fbm(X, Y, Z, 0.55, 3, seed) + 0.05 * vnoise(X * 2.6, Y * 2.6, Z * 2.6, seed + 1)
    pit = 0.18 * smoothstep(0.35, 0.8, vnoise(X * 1.1, Y * 1.1, Z * 1.1, seed + 2))
    ci = np.floor(Z / CH)
    if m["beds"]:
        dz = np.min(np.stack([np.abs(Z - b) for b in m["beds"]]), axis=0)
    else:
        dz = np.abs(Z - np.round(Z / CH) * CH)
    side = 1.0 - nz * nz
    bed = (1.0 - smoothstep(0.07, 0.2, dz)) * side
    off = (ci % 2) * 0.5
    xl = X / BL + off; yl = Y / BL + off + 0.25
    dx = np.abs(xl - np.round(xl)) * BL; dy = np.abs(yl - np.round(yl)) * BL
    vx = (1.0 - smoothstep(0.07, 0.2, dx)) * (1.0 - nx * nx) * side
    vy = (1.0 - smoothstep(0.07, 0.2, dy)) * (1.0 - ny * ny) * side
    # only some vertical joints cut (the others the tile's)
    keep = _hash(np.floor(xl), ci, 5.0, seed) > 0.45
    keepy = _hash(np.floor(yl), ci, 6.0, seed) > 0.45
    if m["face"]:
        fx, fy = m["face"]
        onface = (np.abs(X) < fx) & (Y < fy)
        keep = keep & ~onface; keepy = keepy & ~onface
    if m.get("novert"):
        z0, z1 = m["novert"]
        kilt = (Z > z0) & (Z < z1)
        keep = keep & ~kilt; keepy = keepy & ~kilt
    vert = np.maximum(vx * keep, vy * keepy)
    joint = np.maximum(bed, vert)
    near = 1.0 - smoothstep(0.2, 1.1, np.minimum(dz, np.minimum(np.where(keep, dx, 9.0), np.where(keepy, dy, 9.0))))
    chip = smoothstep(0.25, 0.6, vnoise(X * 0.75, Y * 0.75, Z * 0.75, seed + 3)) * near
    chunk = smoothstep(0.62, 0.85, vnoise(X * 0.22, Y * 0.22, Z * 0.22, seed + 4))
    push = (0.8 * m["wear"] * wear + 0.6 * m["pit"] * pit + 0.24 * m.get("joint", 1.0) * joint
            + 0.5 * m["chip"] * chip + 0.6 * m["chunk"] * chunk)
    return push, joint, chip + 0.5 * chunk


# ---------------------------------------------------------------- surface nets

def surface_nets(F, origin, h):
    nx, ny, nz = F.shape
    s = F < 0
    offs = [(0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
    cnt = np.zeros((nx - 1, ny - 1, nz - 1), np.uint8)
    for o in offs:
        cnt += s[o[0]:nx - 1 + o[0], o[1]:ny - 1 + o[1], o[2]:nz - 1 + o[2]]
    active = (cnt > 0) & (cnt < 8)
    idx = np.argwhere(active)
    vid = np.full(active.shape, -1, np.int64)
    vid[active] = np.arange(len(idx))
    Fc = np.stack([F[idx[:, 0] + o[0], idx[:, 1] + o[1], idx[:, 2] + o[2]] for o in offs], axis=1)
    edges = [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)]
    O = np.array(offs, np.float32)
    acc = np.zeros((len(idx), 3), np.float32); n = np.zeros(len(idx), np.float32)
    for a, b in edges:
        fa, fb = Fc[:, a], Fc[:, b]
        m = (fa < 0) != (fb < 0)
        t = np.where(m, fa / np.where(m, fa - fb, 1.0), 0.0)
        p = O[a][None, :] + t[:, None] * (O[b] - O[a])[None, :]
        acc[m] += p[m]; n[m] += 1
    pos = np.asarray(origin, np.float32) + (idx + acc / np.maximum(n, 1)[:, None]) * h
    quads = []
    # x edges: cells (i, j-1..j, k-1..k); CCW seen from +x when inside is below
    e = s[:-1, 1:-1, 1:-1] != s[1:, 1:-1, 1:-1]
    i, j, k = np.nonzero(e); j = j + 1; k = k + 1
    q = np.stack([vid[i, j - 1, k - 1], vid[i, j, k - 1], vid[i, j, k], vid[i, j - 1, k]], 1)
    quads.append(np.where(s[i, j, k][:, None], q, q[:, ::-1]))
    e = s[1:-1, :-1, 1:-1] != s[1:-1, 1:, 1:-1]
    i, j, k = np.nonzero(e); i = i + 1; k = k + 1
    q = np.stack([vid[i - 1, j, k - 1], vid[i - 1, j, k], vid[i, j, k], vid[i, j, k - 1]], 1)
    quads.append(np.where(s[i, j, k][:, None], q, q[:, ::-1]))
    e = s[1:-1, 1:-1, :-1] != s[1:-1, 1:-1, 1:]
    i, j, k = np.nonzero(e); i = i + 1; j = j + 1
    q = np.stack([vid[i - 1, j - 1, k], vid[i, j - 1, k], vid[i, j, k], vid[i - 1, j, k]], 1)
    quads.append(np.where(s[i, j, k][:, None], q, q[:, ::-1]))
    quads = np.concatenate(quads)
    tris = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    return pos, tris


# ---------------------------------------------------------------- build

def build_field(pd, seed):
    R, T = pd["R"], pd["T"]
    lo, hi = np.array(pd["box"][0], np.float32), np.array(pd["box"][1], np.float32)
    corners = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])], np.float32)
    pc = corners @ R.T + T
    plo = pc.min(0) - 1.0; phi = pc.max(0) + 1.0
    plo[2] = max(plo[2], GROUND - 0.6)
    h = pd["h"]
    shape = np.ceil((phi - plo) / h).astype(int) + 1
    print(f"COLOSSUS grid {shape.tolist()} = {np.prod(shape) / 1e6:.1f} M at {h} m")
    gx = plo[0] + np.arange(shape[0], dtype=np.float32) * h
    gy = plo[1] + np.arange(shape[1], dtype=np.float32) * h
    gz = plo[2] + np.arange(shape[2], dtype=np.float32) * h
    PX, PY, PZ = np.meshgrid(gx, gy, gz, indexing="ij")
    PX, PY, PZ = PX.ravel(), PY.ravel(), PZ.ravel()
    Rt = R.T
    # q = R^T (p - T)
    ax, ay, az = PX - T[0], PY - T[1], PZ - T[2]
    Q = (Rt[0, 0] * ax + Rt[0, 1] * ay + Rt[0, 2] * az,
         Rt[1, 0] * ax + Rt[1, 1] * ay + Rt[1, 2] * az,
         Rt[2, 0] * ax + Rt[2, 1] * ay + Rt[2, 2] * az)
    del ax, ay, az
    t0 = time.time()
    base, cut = pd["shape"](Q)
    base = base.astype(np.float32)
    print(f"COLOSSUS shape {time.time() - t0:.1f} s")
    G = np.gradient(base.reshape(shape), h)
    band = np.nonzero(np.abs(base) < 2.5)[0]
    gn = np.stack([G[0].ravel()[band], G[1].ravel()[band], G[2].ravel()[band]], 1)
    del G
    gn /= np.maximum(np.linalg.norm(gn, axis=1, keepdims=True), 1e-6)
    ns = gn @ R  # piece normal -> statue: R^T n, as rows
    qb = (Q[0][band], Q[1][band], Q[2][band])
    push, _, _ = masonry(qb, (ns[:, 0], ns[:, 1], ns[:, 2]), seed, pd.get("mason"))
    F = base.copy()
    F[band] += push
    F = np.maximum(F, cut.astype(np.float32))
    F = np.maximum(F, GROUND - PZ)
    print(f"COLOSSUS field {time.time() - t0:.1f} s, band {len(band) / 1e6:.2f} M")
    return F.reshape(shape), plo, h


def colours(pd, pos, nrm, seed):
    """Linear rgb + shelter per vertex (the kit's Col)."""
    R, T = pd["R"], pd["T"]
    q = (pos - T) @ R  # R^T (p - T)
    n = nrm @ R
    Q = (q[:, 0], q[:, 1], q[:, 2])
    _, joint, chip = masonry(Q, (n[:, 0], n[:, 1], n[:, 2]), seed, pd.get("mason"))
    _, cut = pd["shape"](Q)
    broken = smoothstep(-0.6, -0.1, cut)
    X, Y, Z = Q
    ci = np.floor(Z / CH)
    blk = _hash(np.floor(X / BL + (ci % 2) * 0.5), np.floor(Y / BL + (ci % 2) * 0.5 + 0.25), ci, seed)
    tone = 0.84 + 0.32 * blk
    tone *= 1.0 + 0.12 * fbm(X, Y, Z, 0.9, 2, seed + 8)
    streak = smoothstep(0.1, 0.7, vnoise(X * 1.3, Y * 1.3, Z * 0.07, seed + 9))
    tone *= 1.0 - 0.28 * streak * (1 - broken)
    tone *= 1.0 - 0.5 * joint * (1 - broken)
    tone *= 1.0 - 0.18 * chip
    tone *= 1.0 + 0.18 * broken
    base = np.array((0.069, 0.073, 0.086), np.float32)
    rgb = base[None, :] * tone[:, None]
    # dark green-grey growth on the up-facing stone and the break
    up = np.clip(nrm[:, 2], 0, 1)
    moss = smoothstep(0.45, 0.85, up) * smoothstep(-0.1, 0.5, vnoise(X * 0.5, Y * 0.5, Z * 0.5, seed + 10))
    rgb = rgb * (1 - 0.55 * moss[:, None]) + np.array((0.045, 0.058, 0.03), np.float32)[None, :] * (0.55 * moss[:, None])
    # buried: darker, earthy
    pz = pos[:, 2]
    dirt = smoothstep(1.2, -0.5, pz)[:, None]
    rgb = rgb * (1 - 0.45 * dirt) + np.array((0.04, 0.035, 0.025), np.float32)[None, :] * 0.45 * dirt
    return np.concatenate([rgb, np.ones((len(rgb), 1), np.float32)], 1)


def make_mesh(name, pos, tris):
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(pos))
    me.vertices.foreach_set("co", pos.ravel())
    me.loops.add(tris.size)
    me.loops.foreach_set("vertex_index", tris.ravel().astype(np.int32))
    me.polygons.add(len(tris))
    me.polygons.foreach_set("loop_start", np.arange(0, tris.size, 3, dtype=np.int32))
    me.update()
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def vertex_normals(me):
    n = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("normal", n)
    return n.reshape(-1, 3)


# ---------------------------------------------------------------- hulls

def hull_groups(name, q, p):
    """Labels for the low stone's vertices (statue frame q, piece frame p):
    one convex hull each, none spanning a fly-through."""
    X, Y, Z = q[:, 0], q[:, 1], q[:, 2]
    lab = np.full(len(q), "", object)
    if name == "legs":
        side = np.where(X < 0, "l", "r")
        lab = np.where(Z < 3.6, np.char.add("plinth_", side.astype(str)), lab)
        for lo, hi, tag in ((3.3, 9.0, "foot"), (8.5, 17.0, "shin"), (16.5, 24.0, "knee"), (23.5, 31.3, "thigh")):
            m = (Z >= lo) & (Z < hi) & (lab == "")
            lab = np.where(m, np.char.add(tag + "_", side.astype(str)), lab)
        lab = np.where((lab == "") & (Z < 42.0), "kilt", lab)
        lab = np.where(lab == "", "hips", lab)
        return lab
    if name == "torso":
        arm = (np.abs(X) > 11.5) & (Z < 63.0)
        lab = np.where(arm & (X > 0), "arm", lab)
        lab = np.where(arm & (X < 0), "stump", lab)
        lab = np.where((lab == "") & (Z < 58.0), "belly", lab)
        lab = np.where((lab == "") & (Z < 66.0), "chest", lab)
        lab = np.where(lab == "", "shoulders", lab)
        return lab
    if name == "head":
        return np.where(Y < -1.5, "face", "skull")
    if name == "hand":
        lab = np.where(Y > -6.0, "forearm", "")
        lab = np.where((lab == "") & (Y > -14.5), "palm", lab)
        return np.where(lab == "", "fingers", lab)


def convex(points):
    bm = bmesh.new()
    for v in points:
        bm.verts.new(v)
    res = bmesh.ops.convex_hull(bm, input=bm.verts)
    for g in res["geom_interior"] + res["geom_unused"]:
        if isinstance(g, bmesh.types.BMVert) and g.is_valid:
            pass
    used = {v for f in bm.faces for v in f.verts}
    pts = np.array([v.co[:] for v in used], np.float32)
    planes = []
    c = pts.mean(0)
    for f in bm.faces:
        n = np.array(f.normal[:], np.float32)
        o = np.array(f.verts[0].co[:], np.float32)
        if n @ (c - o) > 0:
            n = -n
        planes.append((n, float(n @ o)))
    bm.free()
    return pts, planes


def inside_any(pt, hulls):
    for _, planes in hulls:
        if all(float(n @ pt) - o <= 0.0 for n, o in planes):
            return True
    return False


CLEAR = {
    # piece-frame metres: x range, y range, z range (the plane's slot)
    "legs": ((-7.0, 7.0), (-14.0, 12.0), (0.3, 22.0)),
}


# ---------------------------------------------------------------- preview

def preview(ob, name, pos):
    SCRATCH.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 900
    scene.render.resolution_y = 900
    scene.view_settings.view_transform = "Standard"
    bb = pos[::50]
    c = bb.mean(0); size = float(np.ptp(bb, axis=0).max())
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 35
    import mathutils
    views = {"front": (0, -1.0, 0.25), "three": (0.8, -0.8, 0.5), "side": (1.0, 0.0, 0.15), "top": (0.2, -0.5, 1.0)}
    for k, d in views.items():
        d = np.array(d); d /= np.linalg.norm(d)
        eye = c + d * size * 1.3
        cam.location = eye
        look = mathutils.Vector(c - eye)
        cam.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(SCRATCH / f"{name}_{k}.png")
        bpy.ops.render.render(write_still=True)
        print("COLOSSUS preview", scene.render.filepath)


# ---------------------------------------------------------------- main

def main():
    a = args()
    pd = piece_def(a.piece)
    if a.h > 0:
        pd["h"] = a.h
    if a.upright:
        pd["R"] = np.eye(3, dtype=np.float32); pd["T"] = np.zeros(3, np.float32)
    pd["mason"] = MASON[a.piece]
    pid = f"colossus_{a.piece}_a"
    seed = {"legs": 1.0, "torso": 2.0, "head": 3.0, "hand": 4.0}[a.piece]
    kit["clear"]()
    scene = bpy.context.scene
    t0 = time.time()
    F, origin, h = build_field(pd, seed)
    pos, tris = surface_nets(F, origin, h)
    del F
    print(f"COLOSSUS nets {len(pos)} verts {len(tris)} tris, {time.time() - t0:.1f} s")
    hi_ob = make_mesh(pid + "_high", pos, tris)
    nrm = vertex_normals(hi_ob.data)
    col = colours(pd, pos, nrm, seed)
    if a.preview:
        attr = hi_ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        c2 = col.copy(); c2[:, :3] = np.power(c2[:, :3] / 0.073 * 0.35, 1.0)
        attr.data.foreach_set("color", np.clip(c2, 0, 1).ravel())
        kit["select_only"](hi_ob)
        bpy.ops.object.shade_smooth()
        preview(hi_ob, a.piece + ("_up" if a.upright else ""), pos)
        return
    bpy.data.objects.remove(hi_ob, do_unlink=True)
    # Kit units; the corners as the kit's bake reads them.
    v = (pos / GROW)[tris.ravel()]
    nr = nrm[tris.ravel()]
    c = col[tris.ravel()]
    high = kit["high_mesh"](pid + "_high", v, nr, c)
    low = kit["low_mesh"](v, pid, pd["near"], 0.28)
    kit["unwrap"](low)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 1
    scene.cycles.use_denoising = False
    scene.cycles.device = "CPU"
    scene.view_settings.view_transform = "Standard"
    size = pd["tex"]
    images = {}
    for what in ("normal", "rgb", "alpha"):
        high.data.materials.clear()
        high.data.materials.append(kit["emission_material"]("high_" + what, what))
        images[what] = kit["float_image"](what, size)
        kit["bake"](high, low, images[what], 0.3)
    high.data.materials.clear()
    own = kit["float_image"]("own", size)
    kit["self_bake"](low, own)
    pixels, dilate, save_png, srgb = kit["pixels"], kit["dilate"], kit["save_png"], kit["srgb"]
    MODELS = kit["MODELS"]
    pn = pixels(images["normal"]); po = pixels(own)
    inside = po[:, 3] > 0.5
    answered = inside & (pn[:, :3].max(axis=1) > 0.004)
    print(f"COLOSSUS {pid}: {inside.mean() * 100:.1f}% of the map on the stone, "
          f"{(answered.sum() / max(inside.sum(), 1)) * 100:.1f}% answered by the high")
    n = np.where(answered[:, None], pn[:, :3], po[:, :3]) * 2.0 - 1.0
    n = np.stack([n[:, 0], n[:, 2], -n[:, 1]], axis=1)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    n, _ = dilate(n * 0.5 + 0.5, inside, size, 12)
    save_png("normal_out", np.concatenate([n, np.ones((len(n), 1), np.float32)], axis=1), size, MODELS / f"{pid}_normal.png")
    pc = pixels(images["rgb"]); pa = pixels(images["alpha"])
    colr = np.concatenate([pc[:, :3], pa[:, :1]], axis=1)
    colr, _ = dilate(colr, answered, size, 24)
    save_png("colour_out", np.concatenate([srgb(colr[:, :3]), colr[:, 3:4]], axis=1), size, MODELS / f"{pid}_colour.png")
    far = low.copy(); far.data = low.data.copy()
    far.name = pid + "_far"; far.data.name = pid + "_far"
    scene.collection.objects.link(far)
    far_tris = kit["decimate"](far, pd["far"])
    for ob in (low, far):
        ob.data.materials.clear()
    bpy.data.objects.remove(high, do_unlink=True)
    near_tris = len(low.data.polygons)
    # Hulls from the near stone (piece frame m, statue frame for the labels).
    lv = np.empty(len(low.data.vertices) * 3, np.float32)
    low.data.vertices.foreach_get("co", lv)
    p = lv.reshape(-1, 3) * GROW
    q = (p - pd["T"]) @ pd["R"]
    lab = hull_groups(a.piece, q, p)
    hulls = []
    for g in sorted(set(lab.tolist())):
        pts = p[lab == g]
        if len(pts) < 8:
            continue
        hulls.append((g,) + convex(pts))
    out_hulls = []
    for g, pts, planes in hulls:
        gd = np.stack([pts[:, 0], pts[:, 2], -pts[:, 1]], 1) / GROW
        out_hulls.append(np.round(gd, 3).tolist())
    report = {"hulls": [(g, len(pts)) for g, pts, _ in hulls]}
    if a.piece in CLEAR:
        (x0, x1), (y0, y1), (z0, z1) = CLEAR[a.piece]
        bad = 0; tot = 0
        for x in np.linspace(x0, x1, 15):
            for y in np.linspace(y0, y1, 27):
                for z in np.linspace(z0, z1, 23):
                    tot += 1
                    if inside_any(np.array((x, y, z), np.float32), [(pts, planes) for _, pts, planes in hulls]):
                        bad += 1
        report["clear"] = {"rect_m": CLEAR[a.piece], "points": tot, "inside_hulls": bad}
        print(f"COLOSSUS clear slot {CLEAR[a.piece]}: {bad} of {tot} points inside a hull")
    (MODELS / f"{pid}.hulls.json").write_text(json.dumps({"hulls": out_hulls}) + "\n")
    glb = MODELS / f"{pid}.glb"
    for o in scene.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb), export_format="GLB", use_selection=True, export_apply=False,
        export_yup=True, export_materials="NONE", export_vertex_color="NONE",
        export_normals=True, export_tangents=False, export_texcoords=True, export_animations=False,
        export_cameras=False, export_lights=False, export_morph=False, export_skins=False)
    lo = p.min(0); hi = p.max(0)
    info = {"id": pid, "near_tris": near_tris, "far_tris": far_tris, "tex": size,
            "piece": "colossus_" + a.piece, "units": "kit (m / 1.6)",
            "size_m": np.round(hi - lo, 2).tolist(), "min_m": np.round(lo, 2).tolist(), "max_m": np.round(hi, 2).tolist(),
            "high_tris": int(len(tris)), **report}
    (MODELS / f"{pid}.bake.json").write_text(json.dumps(info, indent=1) + "\n")
    print(f"COLOSSUS {pid}: {near_tris} near, {far_tris} far, {len(hulls)} hulls -> {glb} "
          f"({time.time() - t0:.0f} s) size m {info['size_m']}")


main()
