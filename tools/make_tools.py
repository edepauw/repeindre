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


def superellipse(a, power):
    c = math.cos(a)
    s = math.sin(a)
    e = 2.0 / power
    return math.copysign(abs(c) ** e, c), math.copysign(abs(s) ** e, s)


def loft(name, rings_def, segs, materials, mat_of_band=None, jitter_last=0.0, power=2.0):
    bm = bmesh.new()
    rings = []
    for k, (rx, ry, z) in enumerate(rings_def):
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            zz = z
            if jitter_last > 0.0 and k == len(rings_def) - 1:
                zz += random.uniform(-jitter_last, jitter_last)
            cx, cy = superellipse(a, power)
            ring.append(bm.verts.new((cx * rx, cy * ry, zz)))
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
        (0.0020, -0.135), (0.0080, -0.132), (0.0105, -0.125), (0.0110, -0.112), (0.0099, -0.092),
        (0.0093, -0.068), (0.0098, -0.044), (0.0114, -0.022), (0.0130, -0.008), (0.0136, 0.002),
    ]
    handle = lathe("Handle", handle_profile, 32, [wood, lacquer], lambda k: 1 if k < 3 else 0)
    ferrule_profile = [
        (0.0132, -0.004), (0.0146, 0.0), (0.0151, 0.006), (0.0143, 0.009), (0.0153, 0.012),
        (0.0160, 0.030), (0.0164, 0.040), (0.0158, 0.043),
    ]
    ferrule = lathe("Ferrule", ferrule_profile, 40, [steel], None, 1.0, 0.92)
    bristle_profile = [
        (0.0154, 0.041), (0.0165, 0.050), (0.0169, 0.060), (0.0164, 0.072), (0.0149, 0.082),
        (0.0123, 0.091), (0.0091, 0.098), (0.0056, 0.103), (0.0023, 0.1065), (0.0006, 0.108),
    ]
    rings = [(r, r * 0.92, z) for (r, z) in bristle_profile]
    tip = loft("Bristles", rings, 40, [bristle, paint], lambda k: 0 if k < 3 else 1, 0.0012)
    export(os.path.join(OUT, "pinceau.glb"), [handle, ferrule, tip])


def make_spalter():
    reset()
    wood = mat("Wood", (0.6, 0.38, 0.2), 0.4)
    lacquer = mat("Lacquer", (0.1, 0.28, 0.6), 0.3)
    steel = mat("Steel", (0.85, 0.85, 0.88), 0.22, 1.0)
    bristle = mat("Bristle", (0.9, 0.84, 0.7), 0.85)
    paint = mat("Paint", (1.0, 1.0, 1.0), 0.4)
    handle_rings = [
        (0.006, 0.003, -0.152), (0.012, 0.0055, -0.149), (0.0145, 0.0065, -0.142), (0.015, 0.0068, -0.128),
        (0.0132, 0.0062, -0.095), (0.0128, 0.006, -0.07), (0.0145, 0.0065, -0.045), (0.019, 0.0074, -0.022),
        (0.025, 0.0082, -0.008), (0.03, 0.0086, 0.0),
    ]
    handle = loft("Handle", handle_rings, 48, [wood, lacquer], lambda k: 1 if k < 3 else 0, 0.0, 3.0)
    ferrule_rings = [
        (0.029, 0.0092, -0.004), (0.040, 0.0096, 0.004), (0.0495, 0.0098, 0.012), (0.0505, 0.0098, 0.015),
        (0.0498, 0.0094, 0.017), (0.051, 0.0099, 0.020), (0.0512, 0.0099, 0.031), (0.0505, 0.0095, 0.034),
    ]
    ferrule = loft("Ferrule", ferrule_rings, 64, [steel], None, 0.0, 8.0)
    bristle_rings = [
        (0.0495, 0.0086, 0.032), (0.0505, 0.0089, 0.045), (0.0506, 0.0080, 0.058), (0.0502, 0.0063, 0.070),
        (0.0497, 0.0040, 0.080), (0.0492, 0.0018, 0.086), (0.0488, 0.0006, 0.088),
    ]
    tip = loft("Bristles", bristle_rings, 64, [bristle, paint], lambda k: 0 if k < 2 else 1, 0.0015, 8.0)
    export(os.path.join(OUT, "spalter.glb"), [handle, ferrule, tip])


def make_gun():
    reset()
    steel = mat("Steel", (0.8, 0.8, 0.83), 0.25, 1.0)
    dark = mat("Grip", (0.1, 0.1, 0.11), 0.7)
    blue = mat("Body", (0.12, 0.32, 0.62), 0.35, 0.3)
    paint = mat("Paint", (1.0, 1.0, 1.0), 0.3)
    lid = mat("Lid", (0.85, 0.85, 0.85), 0.5)
    body_prof = [
        (0.004, -0.062), (0.013, -0.060), (0.019, -0.054), (0.021, -0.042), (0.021, 0.022),
        (0.018, 0.040), (0.013, 0.056), (0.009, 0.066), (0.009, 0.072), (0.015, 0.076),
        (0.016, 0.088), (0.012, 0.094), (0.004, 0.097),
    ]
    body = lathe("Body", body_prof, 32, [blue, steel], lambda k: 0 if k < 6 else 1)
    body.rotation_euler = (math.radians(-90.0), 0.0, 0.0)
    grip_rings = [(0.011, 0.016, 0.0), (0.0125, 0.0175, -0.03), (0.0125, 0.0178, -0.075), (0.0115, 0.0165, -0.098), (0.008, 0.012, -0.106)]
    grip = loft("Grip", grip_rings, 32, [dark], None, 0.0, 3.0)
    grip.location = (0.0, -0.035, -0.012)
    grip.rotation_euler = (math.radians(-14.0), 0.0, 0.0)
    trigger = rod("Trigger", [Vector((0.0, 0.004, -0.016)), Vector((0.0, 0.016, -0.032)), Vector((0.0, 0.017, -0.06)), Vector((0.0, 0.008, -0.074))], 0.0045, steel)
    neck = lathe("Neck", [(0.006, 0.0), (0.0065, 0.02), (0.01, 0.024)], 20, [steel])
    neck.location = (0.0, 0.01, 0.018)
    cup_prof = [(0.012, 0.0), (0.022, 0.004), (0.032, 0.014), (0.034, 0.03), (0.034, 0.064), (0.036, 0.066), (0.036, 0.074), (0.03, 0.078), (0.012, 0.082), (0.008, 0.088)]
    cup = lathe("Cup", cup_prof, 36, [paint, lid], lambda k: 0 if k < 4 else 1)
    cup.location = (0.0, 0.01, 0.042)
    fitting = lathe("Fitting", [(0.005, 0.0), (0.007, 0.004), (0.007, 0.018), (0.005, 0.022)], 16, [steel])
    fitting.location = (0.0, -0.062, -0.116)
    fitting.rotation_euler = (math.radians(166.0), 0.0, 0.0)
    knob = lathe("Knob", [(0.004, 0.0), (0.008, 0.002), (0.008, 0.012), (0.004, 0.014)], 16, [steel])
    knob.location = (0.0, -0.062, 0.006)
    knob.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    export(os.path.join(OUT, "pistolet.glb"), [body, grip, trigger, neck, cup, fitting, knob])


def make_bomb():
    reset()
    tin = mat("Tin", (0.72, 0.72, 0.74), 0.3, 1.0)
    paint = mat("Paint", (1.0, 1.0, 1.0), 0.35)
    tape = mat("Tape", (0.85, 0.12, 0.08), 0.6)
    dark = mat("Grip", (0.08, 0.08, 0.09), 0.6)
    led = mat("Led", (1.0, 0.1, 0.05), 0.3)
    can_prof = [(0.06, 0.0), (0.085, 0.002), (0.09, 0.008), (0.09, 0.03), (0.0905, 0.034), (0.09, 0.038), (0.09, 0.15), (0.092, 0.155), (0.092, 0.164), (0.084, 0.166), (0.07, 0.164)]
    can = lathe("Can", can_prof, 48, [tin, paint], lambda k: 1 if 2 < k < 6 else 0)
    drips = []
    for k in range(5):
        a = k * 1.3 + 0.4
        d = lathe("Drip", [(0.002, -0.04 - 0.01 * k), (0.008, -0.03), (0.007, 0.0), (0.004, 0.002)], 12, [paint])
        d.location = (math.cos(a) * 0.088, math.sin(a) * 0.088, 0.166)
        d.scale = (1.0, 0.6, 1.0)
        d.rotation_euler = (0.0, 0.0, a)
        drips.append(d)
    band = lathe("Tape", [(0.0915, 0.07), (0.0925, 0.072), (0.0925, 0.098), (0.0915, 0.1)], 48, [tape])
    timer_rings = [(0.032, 0.022, 0.166), (0.033, 0.023, 0.17), (0.033, 0.023, 0.196), (0.03, 0.02, 0.2)]
    timer = loft("Timer", timer_rings, 32, [dark], None, 0.0, 6.0)
    light = lathe("Led", [(0.002, 0.0), (0.007, 0.001), (0.007, 0.006), (0.004, 0.01)], 16, [led])
    light.location = (0.0, 0.0, 0.2)
    bail = rod("Bail", [Vector((-0.093, 0.0, 0.12)), Vector((-0.07, 0.0, 0.24)), Vector((0.0, 0.0, 0.27)), Vector((0.07, 0.0, 0.24)), Vector((0.093, 0.0, 0.12))], 0.0022, tin)
    wire = rod("Wire", [Vector((0.03, 0.0, 0.19)), Vector((0.06, 0.02, 0.2)), Vector((0.085, 0.01, 0.13)), Vector((0.0925, 0.0, 0.09))], 0.0018, tape)
    export(os.path.join(OUT, "bombe.glb"), [can, band, timer, light, bail, wire] + drips)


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
def make_pot():
    reset()
    tin = mat("Tin", (0.78, 0.78, 0.8), 0.28, 1.0)
    label = mat("Label", (0.94, 0.92, 0.86), 0.6)
    ink = mat("Ink", (0.12, 0.2, 0.42), 0.5)
    paint = mat("Paint", (1.0, 1.0, 1.0), 0.25)
    grip = mat("Grip", (0.1, 0.1, 0.11), 0.6)
    body_prof = [(0.001, 0.0), (0.054, 0.0), (0.058, 0.003), (0.058, 0.008), (0.0588, 0.01), (0.058, 0.012),
                 (0.058, 0.108), (0.0588, 0.11), (0.0592, 0.116), (0.0592, 0.121), (0.0565, 0.1225), (0.0555, 0.12),
                 (0.0555, 0.01), (0.001, 0.008)]
    body = lathe("Pot", body_prof, 56, [tin])
    lab = lathe("Label", [(0.0584, 0.022), (0.0586, 0.024), (0.0586, 0.098), (0.0584, 0.1)], 56, [label])
    chip = lathe("Chip", [(0.0588, 0.05), (0.0589, 0.051), (0.0589, 0.078), (0.0588, 0.079)], 56, [paint])
    stripe = lathe("Stripe", [(0.0588, 0.084), (0.0589, 0.085), (0.0589, 0.092), (0.0588, 0.093)], 56, [ink])
    level = lathe("PaintLevel", [(0.0553, 0.0), (0.0553, 0.0015)], 48, [paint])
    level.location = (0.0, 0.0, 0.09)
    drips = []
    for k in range(4):
        a = k * 1.7 + 0.9
        d = lathe("Drip", [(0.0015, -0.016 - 0.008 * k), (0.0045, -0.011), (0.0042, 0.0), (0.0025, 0.0015)], 12, [paint])
        d.location = (math.cos(a) * 0.0607, math.sin(a) * 0.0607, 0.12)
        d.scale = (0.5, 1.0, 1.0)
        d.rotation_euler = (0.0, 0.0, a)
        drips.append(d)
    ears = []
    for sx in (-1.0, 1.0):
        e = lathe("Ear", [(0.001, 0.0), (0.009, 0.0), (0.009, 0.004), (0.004, 0.006)], 16, [tin])
        e.rotation_euler = (0.0, sx * math.pi * 0.5, 0.0)
        e.location = (sx * 0.0585, 0.0, 0.104)
        ears.append(e)
    bail = rod("Bail", [Vector((-0.064, 0.0, 0.104)), Vector((-0.06, 0.0, 0.17)), Vector((-0.02, 0.0, 0.205)), Vector((0.02, 0.0, 0.205)), Vector((0.06, 0.0, 0.17)), Vector((0.064, 0.0, 0.104))], 0.0018, tin)
    handle = lathe("Handle", [(0.001, -0.026), (0.006, -0.026), (0.0075, -0.022), (0.0075, 0.022), (0.006, 0.026), (0.001, 0.026)], 20, [grip])
    handle.rotation_euler = (0.0, math.pi * 0.5, 0.0)
    handle.location = (0.0, 0.0, 0.205)
    export(os.path.join(OUT, "pot.glb"), [body, lab, chip, stripe, level, bail, handle] + ears + drips)


ONLY = sys.argv[sys.argv.index("--") + 2:]
for name, fn in [
    ("pinceau", make_brush),
    ("spalter", make_spalter),
    ("pistolet", make_gun),
    ("bombe", make_bomb),
    ("petit_rouleau", lambda: make_roller("petit_rouleau.glb", 0.14, 0.22, False)),
    ("grand_rouleau", lambda: make_roller("grand_rouleau.glb", 0.25, 0.3, False)),
    ("perche", lambda: make_roller("perche.glb", 0.24, 0.85, True)),
    ("pot", make_pot),
]:
    if not ONLY or name in ONLY:
        fn()
print("MODELS DONE")
