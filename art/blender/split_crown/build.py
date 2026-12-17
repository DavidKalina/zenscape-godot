"""Run with python3 tools/blender.py run art/blender/split_crown/build.py."""
from pathlib import Path
import bpy
import numpy as np
from numpy import sin, cos, minimum as low, maximum as high, exp

OUT = Path(__file__).resolve().parents[3] / 'assets/models/split_crown'
STEP = .15


def join(a, b, width):
    return low(a, b) - high(width - abs(a - b), 0)**2 / (4 * width)


def sculpture(x, y, z, side):
    # Front is -Y. Each half is a closed solid with the same jagged fault.
    u = abs(x)
    radius = (u / 16)**2.5 + (abs(y) / 9)**2.5
    dome = (radius + (high(z - 2, 0) / 14)**2.3)**.4
    stone = high(10 * (dome - 1), -z - 12)
    band = high(10 * (dome - 1.085), abs(z - 6.8) - 1.3)
    stone = low(stone, band + .32*exp(-((z-6.8)/.64)**6))
    # Swept upper and lower eyelids following the curved front.
    q = (u - 8) / 5.65
    h = z - .3*q
    orbit = ((abs(q)**1.62 + abs(h / 2.9)**2)**.5 - 1) * 3
    relief = 1.05*exp(-((orbit-.46)/.48)**2) + 1.18*exp(-((h-4+1.55*q*q)/1.05)**2)
    relief += .85*exp(-((h+4.7)/2.3)**2 - q*q)
    stone = stone - relief * (y < -3) * np.clip((16-u)/2, 0, 1)
    stone = high(stone, -orbit)
    def oval(cx, cy, cz, a, b, c):
        return (((u-cx)/a)**2 + ((y-cy)/b)**2 + ((z-cz)/c)**2 - 1)*min(a,b,c)*.5
    stone = join(stone, oval(0,-9,-1.6,2.05,4.3,5.1), 1.15)
    stone = join(stone, oval(2.1,-10.6,-3.65,2.2,2.5,1.68), .7)
    stone = high(stone, -oval(2.1,-12.65,-4.1,1.1,1.25,.72))
    # Ear disc with recessed concentric carving.
    r = ((y+2)**2+(z+2)**2)**.5
    ear = high(r-3.7, abs(u-15.8)-1.6-.56*cos(2.2*r))
    stone = join(stone, ear, .35)
    fault = np.interp(z, [-14,-6,-3,-1,1,3,5,7,9,12,18],
                      [1,1.7,.15,.45,.1,-1.1,-.6,-2.6,-1.9,-4,-6])
    fault = fault + .22*sin(y*1.35+z*3)+.15*cos(5*z-y*.5)
    edge = side*(x-fault)
    cleft = .69 + .28*cos(.7*y+z) + high(z-6.5,0)*1.02
    broken = high(cleft-edge, low(z-11.7+side*x*.12, 4.6-edge))
    broken = high(broken, low(z-6.7, u+z*.6-19.6))
    rough = sin(1.9*x+1.4*y)*cos(2.3*z-y)+.55*sin(4*x-2*y+3*z)+.3*cos(8*z+6*y+x)
    return high(stone+.055*rough, broken+.53*rough)


def surface(field, origin):
    # Surface nets: one vertex per crossed cell, one quad per sign-changing edge.
    for axis in range(3):
        field = (np.roll(field,1,axis)+2*field+np.roll(field,-1,axis))*.25
    inside = field < 0
    size = np.array(field.shape)-1
    cells = np.zeros(tuple(size)+(4,), np.float32)
    quads = []
    for axis in range(3):
        a, b, c = np.roll(np.eye(3, dtype=int), -axis, axis=0)
        p = np.array(np.nonzero(np.diff(inside,axis=axis))).T
        v = field[tuple(p.T)]
        t = v / (v-field[tuple((p+a).T)])
        ring = [p,p-b,p-b-c,p-c]
        for neighbor in ring:
            cells[tuple(neighbor.T)] += np.column_stack((p+t[:,None]*a,np.ones(len(p))))
        quad = np.stack(ring,axis=1)
        quad[v>=0] = quad[v>=0,::-1]
        quads.append(quad)
    active = cells[...,3]>0
    pts = cells[active]
    ids = np.cumsum(active).reshape(active.shape)-1
    return origin+STEP*pts[:,:3]/pts[:,3:], ids[tuple(np.concatenate(quads).transpose(2,0,1))]


def finish(obj, ratio):
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new('Chisel', 'DECIMATE')
    mod.ratio = ratio
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh = obj.data
    mesh.shade_smooth()
    mesh.set_sharp_from_angle(angle=.68)
    colors = mesh.color_attributes.new(name='Stone', type='FLOAT_COLOR', domain='POINT')
    for vert in mesh.vertices:
        x,y,z = vert.co
        tint = .89 + .12*sin(x*1.7+z)*cos(y*2-z)
        if abs(x) < 4 and abs(vert.normal.x) > .6:
            tint *= .55
        if abs(y)<6 and abs(z)<4 and 2 < abs(x) < 14:
            tint *= .67
        colors.data[vert.index].color = (.225*tint,.205*tint,.18*tint,1)
    mesh.color_attributes.active_color = colors


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    origin = np.array([-20,-16,-15])
    grids = [np.arange(start,end,STEP,dtype=np.float32) for start,end in zip(origin,[20,12,19])]
    xyz = np.meshgrid(*grids,indexing='ij',sparse=True)
    for side,name in [(-1,'BuriedBrow'),(1,'OpenEye')]:
        points,faces = surface(sculpture(*xyz,side),origin)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(points.tolist(),[],faces.tolist())
        obj = bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        # Resolve ambiguous saddle cells and remove disconnected rock dust.
        bpy.context.view_layer.objects.active = obj
        mesh.remesh_voxel_size = STEP
        mesh.use_remesh_preserve_volume = False
        bpy.ops.object.voxel_remesh()
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='DESELECT')
        bpy.ops.object.mode_set(mode='OBJECT')
        obj.data.vertices[len(obj.data.vertices)//2].select = True
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_linked()
        bpy.ops.mesh.select_all(action='INVERT')
        bpy.ops.mesh.delete(type='VERT')
        bpy.ops.object.mode_set(mode='OBJECT')
        finish(obj,.14)
        assert not obj.data.validate(verbose=True)
    for i in range(3):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3)
        obj = bpy.context.object
        obj.name = 'CrownShard%d' % i
        for vert in obj.data.vertices:
            x,y,z = vert.co
            vert.co = (x*3.6, y*2.6, min(z,.45+x*.35)*2.9+.27*sin(x*9+i*4+y*6))
        obj.location = (-22-i*4,-4+i*3,-1)
        finish(obj,.55)
    OUT.mkdir(exist_ok=True,parents=True)
    (OUT.parents[2]/"scratch").mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT.parents[2]/"scratch/split_crown.blend"))
    bpy.ops.export_scene.gltf(filepath=str(OUT/'split_crown.glb'),export_vertex_color='ACTIVE',export_materials='NONE')


build()
