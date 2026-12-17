"""Bake the original Double Flight stone as a close-range, vertex-lit GLB.

Pass -- --aged for the eroded courses only. Run after exporting flyer_pair_a. Reuse its source faces, colours and shelter.
The far model, collision and vegetation stay with the ordinary kit.
"""
from pathlib import Path
import sys
import math
import numpy as np

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from isle_kit_bake import SOURCE, MODELS, clear, read_stone, high_mesh


def finish_edges(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.0001)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.002, verts=list(bm.verts), edges=list(bm.edges))
    bm.normal_update()
    # Leave the narrow chips and the interior joints alone.
    edges = [e for e in bm.edges if e.is_manifold and e.is_convex and e.calc_face_angle() < 2.25
             and e.calc_face_angle() > 0.65 and e.calc_length() > 0.32
             and all(v.is_manifold and min(t.calc_length() for t in v.link_edges) > 0.095
                     for v in e.verts)]
    bmesh.ops.bevel(bm, geom=edges, offset=0.032, segments=2, profile=0.5,
                    affect="EDGES", clamp_overlap=False)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.normal_update()
    print("FINE bevels", len(edges), "triangles", len(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.validate()
    if mesh.validate():
        raise ValueError("Invalid bevel topology")
    mesh.update()


def bake_contact(mesh):
    # Cosine-weighted, short-range visibility at each face corner. Inset
    # origins a little to keep the adjoining face from shadowing its own edge.
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices],
                              [tuple(p.vertices) for p in mesh.polygons], all_triangles=True)
    samples = 24
    hemi = []
    for i in range(samples):
        r = math.sqrt((i + 0.5) / samples)
        a = i * 2.39996323
        hemi.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(1 - r*r))))
    col = mesh.color_attributes["Col"]
    mesh.color_attributes.active_color = col
    for face in mesh.polygons:
        n = face.normal
        turn = Vector((0, 0, 1)).rotation_difference(n)
        rays = [turn @ h for h in hemi]
        for idx in face.loop_indices:
            v = mesh.vertices[mesh.loops[idx].vertex_index].co
            start = v.lerp(face.center, 0.08) + n * 0.003
            occlusion = 0.0
            for ray in rays:
                distance = tree.ray_cast(start, ray, 0.32)[3]
                if distance is not None:
                    occlusion += 1.0 - distance / 0.32
            shade = 1.0 - 0.38 * occlusion / samples
            r, g, b, shelter = col.data[idx].color
            col.data[idx].color = (r*shade, g*shade, b*shade, shelter)


def split_arch(points):
    # Build emits the stepped foot, both ribs, then the lancet wall.
    # Locate the spring and the return to the wide wall, independent of
    # triangle count. Coordinates here are Blender's (x, -z, y).
    tris = points.reshape(-1, 3, 3)
    spring = np.linalg.norm(tris - (-16, 1.04, 3.2), axis=2).min(axis=1)
    start = int(np.flatnonzero(spring < 0.001)[0])
    while start and abs(tris[start-1, :, 1]).max() < 1.25:
        start -= 1
    end = start + int(np.flatnonzero(abs(tris[start:, :, 1]).max(axis=1) > 1.25)[0])
    if not (tris[:start, :, 0].max() < -13 and tris[end:, :, 0].min() > 13):
        raise ValueError("Expected the original paired flyer export")
    return np.repeat((np.arange(len(tris)) < start) | (np.arange(len(tris)) >= end), 3)


def make_arch(tint, aged=False):
    # The original spring, rise, radii and moulding profile from _rib.
    # Set each row by arc length so the stones run with the curve.
    rng = np.random.default_rng(87)
    bm = bmesh.new()
    erosion = np.random.default_rng(312)
    tone = bm.faces.layers.float.new("tone")
    splits = np.random.default_rng(861)
    breaks = np.random.default_rng(491)
    cracks = np.random.default_rng(290)
    fracture = bm.loops.layers.uv.new("Fracture") if aged else None
    def section(t, d):
        c, s = math.cos(t), math.sin(t)
        norm = math.hypot(rise*c, 33*s)
        return 17-33*c-d*rise*c/norm, spring+rise*s+d*33*s/norm

    def wedge(t0, t1, inner, outer, width, value):
        verts = []
        # Settle individual blocks without moving the bed behind the joints.
        worn = aged and value > .5
        if worn:
            width += erosion.uniform(-.047, .028)
            dip = erosion.uniform(-.033, .023)
            lean = erosion.uniform(-.037, .037)
            value *= erosion.uniform(.84, 1.11)
        for end, t in enumerate((t0,t1)):
            for d in (inner, outer):
                level = d + dip + (2*end-1)*lean if worn else d
                x, z = section(t, level)
                for y in (-width, width):
                    verts.append(bm.verts.new((x, y+erosion.uniform(-.018,.018) if worn else y, z)))
        # Exposed ledge ends lose more stone than the sheltered courses.
        # Recess just one end of one face to reveal the mortar bed.
        if worn:
            ledge = outer > 1.5 or inner < .1
            if breaks.random() < (.58 if ledge else .26):
                corner = int(breaks.choice([0, 1, 4, 5]))
                loss = breaks.uniform(.19, .365) if ledge else breaks.uniform(.105, .235)
                for i in (corner, corner+2):
                    v = verts[i]
                    v.co.y -= math.copysign(loss * breaks.uniform(.65, 1), v.co.y)
                    v.co = v.co.lerp(verts[i ^ 4].co, breaks.uniform(.075, .27))
        for indices in ((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):
            face = bm.faces.new([verts[i] for i in indices])
            face[tone] = value
            # On selected outward faces encode a fault line in block-local UVs.
            # Each end can move independently. The shader tapers it into the face.
            if worn and indices in ((0,4,6,2),(1,3,7,5)) and cracks.random() < .38:
                start = cracks.uniform(.15, .85)
                stop = start + cracks.choice([-1,1]) * cracks.uniform(.18,.53)
                reverse = cracks.random() < .5
                for loop, index in zip(face.loops, indices):
                    depth = ((index >> 1) & 1) ^ int(reverse)
                    offset = (index >> 2) - (stop if depth else start)
                    loop[fracture].uv = (.5 + offset, 1.0 - depth)

    for spring, rise in [(3.2,8.3),(9.5,12.5)]:
        theta = np.linspace(0, math.pi/2, 501)
        for lo, hi, width, length in [(0,.35,1.04,1.22),(.35,.86,.88,1.05),
                                      (.86,1.36,.88,1.05),(1.36,1.64,1.12,1.28)]:
            path = np.array([section(t, (lo+hi)*.5) for t in theta])
            arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
            cuts = np.linspace(0, arc[-1], round(arc[-1]/length)+1)
            if lo == .86:
                cuts[1:-1] += .38
            cuts[1:-1] += rng.uniform(-.13, .13, len(cuts)-2)
            for a,b in zip(cuts, cuts[1:]):
                gap = erosion.uniform(.009,.024) if aged else .007
                t0,t1 = np.interp([a+gap,b-gap],arc,theta)
                face_width = width + rng.uniform(-.018,.018)
                shade = rng.uniform(.86,1.27)
                # Some long stones split through and settle as two pieces.
                # Leave a ragged cleft with one side sunk into the mortar.
                if aged and b-a > 1.0 and splits.random() < .23:
                    split = a + (b-a)*splits.uniform(.43,.57)
                    left, right = np.interp([split-.022,split+.022],arc,theta)
                    wedge(t0,left,lo+.006,hi-.006,face_width,shade)
                    wedge(right,t1,lo+.014,hi-.016,face_width-splits.uniform(.045,.13),shade*.93)
                else:
                    wedge(t0,t1,lo+.006,hi-.006,face_width,shade)
            # Continuous recessed bed visible in the joints.
            for a,b in zip(theta[::10],theta[10::10]):
                wedge(a,b,lo+(.092 if aged else .035) if lo==0 else lo-.01,hi-.035 if hi==1.64 else hi+.01,width-(.166 if aged else .045),.46)
    bm.normal_update()
    if aged:
        # Separate sizes of corner loss. Keep large breaks on deep courses.
        chips = [[], [], []]
        for v in bm.verts:
            if v.link_faces[0][tone] <= .5:
                continue
            chance = erosion.random()
            depth = min(e.calc_length() for e in v.link_edges)
            if chance < .22 and depth > .45:
                chips[2].append(v)
            elif chance < .405:
                chips[1].append(v)
            elif chance < .68:
                chips[0].append(v)
        for group, size in zip(chips, [.082, .125, .223]):
            bmesh.ops.bevel(bm, geom=group, offset=size, segments=1, affect="VERTICES")
        # Each disconnected stone carries its own tone through the bevel.
        for low, high, radius in [(.5,.96,.052),(.96,1.09,.025),(1.09,2,.038)]:
            edges = [e for e in bm.edges if low < e.link_faces[0][tone] <= high]
            bmesh.ops.bevel(bm, geom=edges, offset=radius, segments=2, profile=.55,
                            affect="EDGES", clamp_overlap=True)
    else:
        # Clip occasional exposed corners first, then soften the remaining arrises.
        chips = [v for v in bm.verts if v.link_faces[0][tone] > .5 and rng.random() < .23]
        bmesh.ops.bevel(bm, geom=chips, offset=.085, segments=1, affect="VERTICES")
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.link_faces[0][tone] > .5],
                        offset=.035, segments=2, profile=.5, affect="EDGES")
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    colors = bm.loops.layers.float_color.new("Col")
    for f in bm.faces:
        for loop in f.loops:
            loop[colors] = (*[c*f[tone] for c in tint],1.0)
    mesh = bpy.data.meshes.new("Courses")
    bm.to_mesh(mesh)
    bm.free()
    mesh.validate()
    mesh.update()
    obj = bpy.data.objects.new("Courses", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.select_set(True)
    return mesh


clear()
_, points, normals, colours = read_stone(SOURCE / "flyer_pair_a")
keep = split_arch(points)
aged = "--aged" in sys.argv
if not aged:
    stone = high_mesh("Supports", points[keep], normals[keep], colours[keep])
    mesh = stone.data
    # Recalculate the normals of newly cut faces instead of interpolating the
    # source's custom split normals across a bevel.
    bpy.context.view_layer.objects.active = stone
    stone.select_set(True)
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
    finish_edges(mesh)
    bake_contact(mesh)
ribs = make_arch(np.median(colours[~keep,:3], axis=0), aged)
print("FINE course triangles",len(ribs.polygons))
bake_contact(ribs)
output = "flyer_pair_aged.glb" if aged else "flyer_pair_fine.glb"
# The kit loader expects a colour and normal atlas for every GLB in MODELS.
study = MODELS.parent / "double_flight"
study.mkdir(exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(study / output),
                          export_format="GLB", use_selection=True, export_materials="NONE",
                          export_vertex_color="ACTIVE", export_normals=True, export_animations=False)
