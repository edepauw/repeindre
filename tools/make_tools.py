import bpy
import bmesh
import math
import os
import random
import sys
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1]
random.seed(7)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, rough=0.5, metal=0.0):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def loft(name, rings_def, segs, materials, mat_of_band=None, jitter_last=0.0):
    bm = bmesh.new()
    rings = []
    for k, (rx, ry, z) in enumerate(rings_def):
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            zz = z
            if jitter_last > 0.0 and k == len(rings_def) - 1:
                zz += random.uniform(-jitter_last, jitter_last)
            ring.append(bm.verts.new((math.cos(a) * rx, math.sin(a) * ry, zz)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segs):
            f = bm.faces.new((rings[k][i], rings[k][(i + 1) % segs], rings[k + 1][(i + 1) % segs], rings[k + 1][i]))
            f.smooth = True
            if mat_of_band:
                f.material_index = mat_of_band(k)
    bottom = bm.faces.new(list(reversed(rings[0])))
    bottom.smooth = False
    top = bm.faces.new(rings[-1])
    top.smooth = False
    if mat_of_band:
        bottom.material_index = mat_of_band(0)
        top.material_index = mat_of_band(len(rings) - 2)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for m in materials:
        me.materials.append(m)
    return ob


def lathe(name, profile, segs, materials, mat_of_band=None, sx=1.0, sy=1.0):
    return loft(name, [(r * sx, r * sy, z) for (r, z) in profile], segs, materials, mat_of_band)


def rod(name, points, radius, material):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = 4
    cu.use_fill_caps = True
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(points) - 1)
    for bp, p in zip(sp.bezier_points, points):
        bp.co = p
        bp.handle_left_type = "AUTO"
        bp.handle_right_type = "AUTO"
    sp.resolution_u = 10
    ob = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(ob)
    cu.materials.append(material)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.view_layer.objects.active
    for p in ob.data.polygons:
        p.use_smooth = True
    ob.select_set(False)
    return ob


def export(path, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)


def make_brush():
    reset()
    wood = mat("Wood", (0.55, 0.32, 0.15), 0.35)
    lacquer = mat("Lacquer", (0.62, 0.08, 0.06), 0.25)
    steel = mat("Steel", (0.85, 0.85, 0.88), 0.22, 1.0)
    bristle = mat("Bristle", (0.86, 0.78, 0.62), 0.85)
    paint = mat("Paint", (1.0, 1.0, 1.0), 0.4)
    handle_profile = [
        (0.0015, -0.172), (0.0065, -0.170), (0.0095, -0.165), (0.0108, -0.157), (0.0106, -0.145),
        (0.0098, -0.130), (0.0088, -0.105), (0.0078, -0.075), (0.0074, -0.050), (0.0080, -0.030),
        (0.0094, -0.014), (0.0106, -0.004), (0.0110, 0.002),
    ]
    handle = lathe("Handle", handle_profile, 28, [wood, lacquer], lambda k: 1 if k < 5 else 0, 1.0, 0.92)
    ferrule_profile = [
        (0.0108, -0.004), (0.0124, 0.0), (0.0128, 0.006), (0.0121, 0.009), (0.0128, 0.012),
        (0.0130, 0.024), (0.0121, 0.027), (0.0130, 0.030), (0.0131, 0.036), (0.0126, 0.038),
    ]
    ferrule = lathe("Ferrule", ferrule_profile, 32, [steel], None, 1.0, 0.42)
    rings = [
        (0.0121, 0.0049, 0.036), (0.0127, 0.0051, 0.045), (0.0130, 0.0050, 0.056),
        (0.0130, 0.0047, 0.060), (0.0128, 0.0040, 0.072), (0.0123, 0.0029, 0.084),
        (0.0114, 0.0015, 0.093), (0.0104, 0.0006, 0.097),
    ]
    tip = loft("Bristles", rings, 32, [bristle, paint], lambda k: 0 if k < 2 else 1, 0.0018)
    export(os.path.join(OUT, "pinceau.glb"), [handle, ferrule, tip])


def make_roller(file_name, width, handle_len, pole):
    reset()
    steel = mat("Steel", (0.82, 0.82, 0.85), 0.2, 1.0)
    paint = mat("Paint", (1.0, 1.0, 1.0), 0.95)
    plastic = mat("Plastic", (0.95, 0.42, 0.1), 0.45)
    grip = mat("Grip", (0.12, 0.12, 0.13), 0.8)
    alu = mat("Alu", (0.7, 0.72, 0.75), 0.3, 0.9)
    r = 0.026
    h = width * 0.5
    cover_profile = [
        (0.012, -h), (0.020, -h + 0.0008), (0.0245, -h + 0.003), (r, -h + 0.008),
        (r, h - 0.008), (0.0245, h - 0.003), (0.020, h - 0.0008), (0.012, h),
    ]
    cover = lathe("Cover", cover_profile, 40, [paint])
    cover.rotation_euler = (0.0, math.radians(90.0), 0.0)
    caps = []
    for s in (-1, 1):
        cap = lathe("Cap", [(0.004, -0.004), (0.011, -0.003), (0.012, 0.0), (0.011, 0.003), (0.004, 0.004)], 24, [plastic])
        cap.rotation_euler = (0.0, math.radians(90.0), 0.0)
        cap.location = (s * (h + 0.002), 0.0, 0.0)
        caps.append(cap)
    a = Vector((h + 0.004, 0.0, 0.0))
    b = Vector((h + 0.024, 0.0, -0.004))
    c = Vector((h + 0.026, -0.004, -0.050))
    d = Vector((h * 0.35, -0.014, -0.080))
    e = Vector((0.0, -0.030, -0.110))
    frame = rod("Frame", [a, b, c, d, e], 0.0034, steel)
    direction = Vector((0.0, -0.5, -0.866)).normalized()
    parts = [cover, frame] + caps
    if pole:
        pole_profile = [(0.0085, 0.0), (0.0095, 0.008), (0.0095, handle_len - 0.12), (0.0105, handle_len - 0.115)]
        for k in range(6):
            z0 = handle_len - 0.11 + k * 0.018
            pole_profile += [(0.0135, z0 + 0.004), (0.0135, z0 + 0.012), (0.0122, z0 + 0.018)]
        pole_profile += [(0.012, handle_len), (0.006, handle_len + 0.004)]
        handle = lathe("Handle", pole_profile, 28, [alu, grip], lambda k: 0 if k < 3 else 1)
    else:
        prof = [(0.0055, 0.0), (0.009, 0.006), (0.0095, 0.018), (0.012, 0.024)]
        n = 7
        step = (handle_len - 0.04) / n
        for k in range(n):
            z0 = 0.026 + k * step
            prof += [(0.0145, z0 + step * 0.3), (0.0152, z0 + step * 0.5), (0.0145, z0 + step * 0.7), (0.0138, z0 + step)]
        prof += [(0.0135, handle_len - 0.008), (0.010, handle_len - 0.002), (0.004, handle_len)]
        handle = lathe("Handle", prof, 28, [plastic])
    rot = Vector((0.0, 0.0, 1.0)).rotation_difference(direction)
    handle.rotation_mode = "QUATERNION"
    handle.rotation_quaternion = rot
    handle.location = e
    parts.append(handle)
    export(os.path.join(OUT, file_name), parts)


os.makedirs(OUT, exist_ok=True)
make_brush()
make_roller("petit_rouleau.glb", 0.14, 0.22, False)
make_roller("grand_rouleau.glb", 0.25, 0.3, False)
make_roller("perche.glb", 0.24, 0.85, True)
print("MODELS DONE")
