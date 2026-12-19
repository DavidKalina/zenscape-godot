"""Build the Nahanni limestone library. Run with tools/blender.py run art/blender/coast/spur_kit.py."""
import json
import math
from pathlib import Path
import random
import sys

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).parent))
from rock_kit import ROOT, bake
from fault_kit import validate
from transfer_crag import transfer

# Viewed from +X. Each bed gives height, radius, and how far its face
# projects. The same fault can offset neighbouring beds differently.
# High pieces carry narrow joints past the lip. The talus has broader
# fracture planes and much shorter, steeply dipping beds.
BEDS = {
    "Prow": (4.2, .21, [
        (0,1.08,0),(.28,1,.05),(.34,.94,.02),(.38,.85,-.04),
        (.42,.99,.08),(.67,.98,.14),(.74,.90,.1),(.86,.95,.16),
        (.95,.89,.2),(1,.68,.14)]),
    "Flute": (5.8, -.18, [
        (0,1.06,0),(.33,.94,.02),(.48,.84,-.02),(.51,.88,.08),
        (.77,.82,.19),(.85,.74,.09),(.94,.7,.08),(1,.35,.16)]),
    "Bastion": (3.7, .12, [
        (0,1.12,0),(.21,1.04,.03),(.30,.98,.10),(.45,1,.04),
        (.52,.84,-.09),(.56,.93,0),(.74,.96,.04),(.83,.88,.04),
        (.88,.81,-.05),(.96,.8,-.02),(1,.66,-.10)]),
    "Shelf": (1.65, -.13, [
        (0,.88,0),(.35,.79,.03),(.51,.85,.19),(.61,1,.31),
        (.78,.99,.34),(.91,.93,.3),(1,.72,.15)]),
    "Rake": (3.4, -.39, [
        (0,1.12,0),(.29,1,.06),(.38,.85,-.04),(.56,.81,-.04),
        (.69,.72,-.16),(.83,.60,-.24),(.92,.44,-.24),(1,.29,-.27)]),
    "Scree": (1.52, .23, [
        (0,1,0),(.27,1.05,.06),(.57,.95,.02),(.83,.75,.09),(1,.42,-.03)]),
    "Splinter": (2.6, -.32, [
        (0,1,0),(.46,.9,.11),(.77,.75,.24),(.92,.61,.23),(1,.31,.08)]),
    # Lateral offsets at bedding contacts give the low walls a long
    # diagonal break. A wedged foot carries the detached upper plates.
    "Dip": (2.38, -.62, [
        (0,1.03,0),(.18,1.03,.12),(.34,.94,.15),(.40,.82,.09),
        (.47,.90,.23),(.66,.91,.20),(.79,.78,.12),(.94,.63,.08),(1,.41,-.04)]),
    "Apron": (2.95, .50, [
        (0,1.10,.10),(.15,1,.21),(.37,.85,.04),(.49,.76,-.05),
        (.57,.7,-.26),(.61,.72,-.21),(.81,.5,-.37),(1,.22,-.49)]),
    "Bench": (1.92, .24, [
        (0,1.05,0),(.27,.94,.15),(.39,.88,.01),(.47,.78,-.08),
        (.54,.91,.11),(.64,1,.17),(.79,.93,.14),(.86,.87,.09),(1,.77,-.08)]),
    "Keel": (3.65, -.68, [
        (0,1.06,0),(.23,.95,.01),(.36,.74,.05),(.54,.67,.22),
        (.62,.59,.24),(.73,.65,.38),(.92,.47,.39),(1,.18,.28)]),
}


def sculpt(name, seed, near):
    rng = random.Random(seed)
    height, dip, beds = BEDS[name]
    massive = name not in ("Scree", "Splinter")
    sides = 11 if massive else 8
    # Fracture a rounded rectangle with a dominant long wall and a
    # second, smaller broken corner. Keep the loops radial for flight hulls.
    rim = []
    for j in range(sides):
        angle = math.tau * (j + rng.uniform(-.23,.23)) / sides
        x, y = math.cos(angle), math.sin(angle)
        r = rng.uniform(.90,1.09) / (abs(x)**4 + abs(y)**4)**.25
        rim.append((r*x,r*y))
    joints = {}
    faults = {"Dip":[1,5,9], "Bench":[0,3,6], "Keel":[1,4,9,10], "Apron":[2,7]}
    for j in faults.get(name, [0,2,5,8,10] if massive else [0,5]):
        joints[j] = (rng.uniform(.22,.78), rng.uniform(.18,.33),
                     rng.uniform(.32,.72), rng.uniform(-.36,.36))
    bm = bmesh.new()
    last = []
    for i,(z,scale,shift) in enumerate(beds):
        ring = []
        for j,(x,y) in enumerate(rim):
            points = []
            if j in joints:
                centre,depth,extent,slant = joints[j]
                u,v = rim[j-1]
                gap = .48 + slant*(z-.5) + rng.uniform(-.024,.024)
                opening = max(.0,1-abs(z-centre)/extent)
                # Offset one wall of the joint, leaving an irregular
                # groove and a chipped return that catches the skylight.
                for t,fac in ((-.17,.03),(-.03,.88),(.026,1),(.13,.24)):
                    f = gap+t*(.47+.61*opening)
                    k = 1 - (.026+opening*depth)*fac
                    points.append(((u+(x-u)*f)*k,(v+(y-v)*f)*k))
            points.append((x,y))
            for a,b in points:
                erosion = rng.uniform(-.013,.013) + .055*math.sin(4.2*b+3.1*z+seed)
                px = a*(scale+erosion)+shift
                py = b*(scale+erosion)+.09*math.sin(z*4+seed)
                if name == "Dip":
                    py -= .48*z*z
                    px += .17*b
                elif name == "Apron":
                    py += .41*z
                    px -= .18*abs(b)
                elif name == "Keel":
                    py += .54*z
                    px -= .27*abs(b)
                elif name == "Bench":
                    py += .14*math.sin(8*z)
                # Tilt the whole succession, preserving a flat buried base.
                cut = dip*py-.091*px + .039*math.sin(3*py+seed)
                pz = z*height + min(1,z*4)*cut + (rng.uniform(-.015,.015) if i else 0)
                ring.append(bm.verts.new((px,py,pz)))
        if last:
            for j,v in enumerate(ring):
                bm.faces.new([last[j-1],last[j],v,ring[j-1]])
        else:
            bm.faces.new(ring[::-1])
        last = ring
    bm.faces.new(last)
    bm.normal_update()
    if near:
        edges = [e for e in bm.edges if e.calc_face_angle() > .63]
        bmesh.ops.bevel(bm,geom=edges,offset=.012,segments=1,affect="EDGES",clamp_overlap=True)
        bm.normal_update()
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = e.calc_face_angle() < .42
    return validate(name,near,bm)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    kit = {}
    for index, name in enumerate(BEDS):
        seed = (381,388,395,403,411,416,424,446,441,463,490)[index]
        hi, lo = (sculpt(name,seed,near) for near in (True,False))
        obj = bpy.data.objects.new(name,hi)
        bpy.context.collection.objects.link(obj)
        obj.location.y = index*3.3
        data, low = bake(hi), bake(lo)
        bpy.data.meshes.remove(lo)
        transfer(data,low)
        transfer(data,data)
        offset = len(data["vertices"])//3
        data["far"] = [offset+i for i in low["indices"]]
        for key in ("vertices","normals","ao"):
            data[key].extend(low[key])
        kit[name] = data
        print(name, len(data["indices"])//3, len(data["far"])//3, min(data["ao"]))
    (ROOT/"assets/models/spur_limestone.json").write_text(json.dumps(kit,separators=(",",":"))+"\n")
    folder = ROOT/"scratch/spur"
    folder.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/"west_spur.blend"))


if __name__ == "__main__":
    main()
