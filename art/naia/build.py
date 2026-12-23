"""Naia, adult avatar. All drafting dimensions in dm relative to the eye line.
Coordinates are (across, up, forward). Blender uses Z up and -Y forward.
"""

import bpy
from mathutils import Vector
from math import sin, cos, pi, sqrt, exp
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from export import export
from sculpt import targets

bpy.ops.wm.read_factory_settings(use_empty=True)


def xyz(x, y, z):
    return (x * 0.1, -z * 0.1, 1.56 + y * 0.1)


arm = bpy.data.armatures.new("Humanoid")
rig = bpy.data.objects.new("Rig", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")


def bone(name, parent, start, end):
    b = arm.edit_bones.new(name)
    b.head, b.tail = xyz(*start), xyz(*end)
    if parent:
        b.parent = arm.edit_bones[parent]


bone("hips", None, (0, -6.8, 0), (0, -5.8, 0))
bone("spine", "hips", (0, -5.8, 0), (0, -4, 0))
bone("chest", "spine", (0, -4, 0), (0, -1.8, 0))
bone("neck", "chest", (0, -1.8, 0), (0, -0.6, 0))
bone("head", "neck", (0, -0.6, 0), (0, 1, 0))
for side, s in (("left", 1), ("right", -1)):
    bone(side + "UpperArm", "chest", (s * 1.6, -1.85, 0), (s * 1.95, -4.72, -0.10))
    bone(side + "LowerArm", side + "UpperArm", (s * 1.95, -4.72, -0.10), (s * 2.29, -7.24, 0.25))
    bone(side + "Hand", side + "LowerArm", (s * 2.29, -7.24, 0.25), (s * 2.34, -8.14, 0.34))
    bone(side + "UpperLeg", "hips", (s * 0.85, -6.8, 0), (s * 0.85, -11, 0))
    bone(side + "LowerLeg", side + "UpperLeg", (s * 0.85, -11, 0), (s * 0.85, -15, 0))
    bone(side + "Foot", side + "LowerLeg", (s * 0.85, -15, 0), (s * 0.85, -15, 1))
bpy.ops.object.mode_set(mode="OBJECT")


def material(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = [((c / 255 + 0.055) / 1.055) ** 2.4 for c in bytes.fromhex(rgb)] + [1]
    return mat


skin = material("Rose", "ffe6e4")
ivory = material("Silk", "fff4e9")
white = material("Cotton", "fbf9ff")
ink = material("Ink", "421f34")


class Part:
    def __init__(self, name, key=None, parent="head"):
        self.name, self.key, self.parent = name, key, parent
        self.points, self.poses, self.uvs = [], [], []
        self.faces, self.colors, self.mats = [], [], []

    def grid(self, mat, n, m, surface, pose=None, uv=None, flip=False):
        start = len(self.points)
        if mat not in self.mats:
            self.mats.append(mat)
        for j in range(m + 1):
            for i in range(n + 1):
                u, v = i / n, j / m
                p = surface(u, v)
                self.points.append(xyz(*p))
                if self.key:
                    self.poses.append(xyz(*(pose(u, v) if pose else p)))
                self.uvs.append(uv(u, v) if uv else (u, 1 - v))
                if i and j:
                    k = start + j * (n + 1) + i
                    quad = (k - n - 2, k - n - 1, k, k - 1)
                    self.faces.append(quad[::-1] if flip else quad)
                    self.colors.append(self.mats.index(mat))

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points, [], self.faces)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        for mat in self.mats:
            mesh.materials.append(mat)
        for poly, index in zip(mesh.polygons, self.colors):
            poly.material_index = index
            poly.use_smooth = True
        tex = mesh.uv_layers.new()
        for loop in mesh.loops:
            tex.data[loop.index].uv = self.uvs[loop.vertex_index]
        if self.key:
            obj.shape_key_add(name="Basis")
            key = obj.shape_key_add(name=self.key)
            for point, p in zip(key.data, self.poses):
                point.co = p
        groups = {}
        for i, (x, z, y) in enumerate(self.points):
            weights = (
                self.parent
                if isinstance(self.parent, str)
                else self.parent(x * 10, (y - 1.56) * 10, -z * 10)
            )
            if isinstance(weights, str):
                weights = {weights: 1}
            for name, weight in weights.items():
                if weight > 0:
                    if name not in groups:
                        groups[name] = obj.vertex_groups.new(name=name)
                    groups[name].add([i], weight, "REPLACE")
        if self.name in ("Face", "Features"):
            if not self.key:
                obj.shape_key_add(name="Basis")
            key = obj.shape_key_add(name="Relax")
            for point in key.data:
                x, z, y = point.co
                lip = bell((10 * y - 14.97) / 0.103) * bell((x / 0.032) ** 4) * max(0, min(1, -z * 30))
                point.co.z -= 0.0055 * (x / 0.023) ** 2 * lip
        targets(obj, cheek, getattr(self, "lips", {}))
        obj.modifiers.new("Skin", "ARMATURE").object = rig
        obj.parent = rig


def save():
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "naia.blend"), compress=True)
    export()


def curve(path, t):
    """Catmull-Rom interpolation of section or lock control points."""
    k = min(1, max(0, t)) * (len(path) - 1)
    i = min(len(path) - 2, int(k))
    f = k - i
    points = (path[max(0, i - 1)], path[i], path[i + 1], path[min(i + 2, len(path) - 1)])
    return tuple(
        b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))
        for a, b, c, d in zip(*points)
    )


def bell(t):
    return exp(-t * t)


# Jaw to crown: height, half-width, front and back depth, nose relief.
sections = [
    (-1.087, 0.009, 0.761, 0.751, 0),
    (-1.063, 0.096, 0.794, 0.553, 0),
    (-1.013, 0.191, 0.806, 0.368, 0),
    (-0.947, 0.297, 0.811, 0.177, 0),
    (-0.875, 0.389, 0.812, -0.023, 0),
    (-0.807, 0.465, 0.810, -0.20, 0),
    (-0.753, 0.515, 0.806, -0.324, 0),
    (-0.708, 0.550, 0.804, -0.418, 0),
    (-0.680, 0.570, 0.805, -0.471, 0),
    (-0.654, 0.587, 0.810, -0.517, 0),
    (-0.628, 0.603, 0.814, -0.559, 0),
    (-0.597, 0.620, 0.816, -0.605, 0),
    (-0.553, 0.642, 0.818, -0.659, 0),
    (-0.503, 0.665, 0.815, -0.713, 0.003),
    (-0.460, 0.683, 0.810, -0.752, 0.024),
    (-0.420, 0.699, 0.804, -0.788, 0.067),
    (-0.381, 0.713, 0.800, -0.82, 0.100),
    (-0.351, 0.723, 0.798, -0.843, 0.103),
    (-0.308, 0.737, 0.797, -0.868, 0.083),
    (-0.232, 0.76, 0.798, -0.91, 0.044),
    (-0.116, 0.79, 0.802, -0.95, 0.021),
    (0.02, 0.812, 0.816, -0.97, 0.014),
    (0.18, 0.821, 0.865, -0.99, 0),
    (0.4, 0.822, 0.888, -1, 0),
    (0.65, 0.793, 0.83, -0.977, 0),
    (0.87, 0.713, 0.719, -0.87, 0),
    (1.06, 0.616, 0.552, -0.713, 0),
    (1.22, 0.432, 0.373, -0.51, 0),
    (1.31, 0.242, 0.175, -0.319, 0),
    (1.35, 0.012, -0.062, -0.084, 0),
]


def smile(x):
    return -0.654 + 0.056 * (abs(x) / 0.23) ** 2.15 + 0.005 * (x / 0.23) ** 3


def lip_relief(x, y):
    if abs(x) > 0.27 or y < -0.785 or y > -0.515:
        return 0
    # Project the lip rolls separately, with a recessed closure line.
    d = y - smile(x)
    width = bell(x / 0.163)
    cupid = 0.005 * bell((abs(x) - 0.057) / 0.043)
    return width * (
        0.037 * bell((d - 0.026 - cupid) / 0.037)
        + 0.039 * bell((d + 0.042) / 0.033)
        - 0.009 * bell(d / 0.015)
    )


def depth(x, y, w, front, back, nose):
    r = min(abs(x) / w, 1)
    # A flatter socket above a rounded lower face lets the mouth wrap into profile.
    power = 2.65 + 1.01 * bell(y / 0.229) - 0.83 * bell((y + 0.655) / 0.217)
    z = (front + back) / 2 + (front - back) / 2 * sqrt(1 - r**power)
    z += nose * bell(x / (0.070 + 0.032 * bell((y + 0.41) / 0.077)))
    z += 0.015 * bell((abs(x) - 0.405) / 0.208) * bell((y + 0.239) / 0.155)
    z -= 0.078 * bell((abs(x) - 0.407) / 0.256) * bell(y / 0.143)
    z += lip_relief(x, y)
    # The lip corners turn back into the face, leaving a visible smile in profile.
    z -= 0.047 * bell((abs(x) - 0.290) / 0.185) * bell((y + 0.645) / 0.171)
    z += 0.013 * bell(x / 0.151) * bell((y + 0.586) / 0.099)

    z -= 0.009 * bell((abs(x) - 0.49) / 0.108) * bell(y / 0.137)

    # Narrower temples transition to a less curved orbital plane.
    z += 0.014 * bell((abs(x) - 0.538) / 0.135) * bell(y / 0.16)
    return z


def cheek(x, y):
    for i, p in enumerate(sections[1:]):
        if p[0] >= y:
            f = (y - sections[i][0]) / (p[0] - sections[i][0])
            return depth(x, y, *curve(sections, (i + f) / (len(sections) - 1))[1:])


def skull(u, v, jaw=0):
    y, w, front, back, nose = curve(sections, v)
    a = (u - 0.5) * 2 * pi
    x = w * sin(a)
    z = depth(x, y, w, front, back, nose) if cos(a) >= 0 else (front + back + (front - back) * cos(a)) / 2
    # Lift the mandibular plane towards the ear without pulling open
    # the nearly coincident poles at the tip of the chin.
    run = max(0, 0.775 - z)
    y += 0.283 * bell((y + 1.064) / 0.342) * run / (1 + 0.34 * run * run)
    # Preserve the attachment area of the separate lip and smile surfaces.
    side = min(1.0, max(0.0, (0.70 - z) / 0.35))
    jaw_weight = side * side * (3 - 2 * side) * bell((y + 0.742) / 0.308)
    return (x * (1 + jaw * 0.088 * jaw_weight), y, z)


face = Part("Face", "JawWidth")
face.grid(skin, 144, 119, skull, lambda u, v: skull(u, v, 1), lambda u, v: (skull(u, v)[0], skull(u, v)[1]))
face.finish()

sclera = material("Glass", "fff3f1")
wine = material("Wine", "883e4b")
brow = material("Umber", "945851")
petal = material("Petal", "f89a9e")
eyes = Part("Eyes", "Blink")
detail = Part("Features")
material_upper = material("Rouge", "e99496")
material_lower = material("Coral", "ffb4ad")
mouth_line = material("LipLine", "913e46")


def stroke(part, mat, s, path, lift=0.014, count=28):
    def point(u, v):
        x, y, w = curve(path, u)
        y += (v - 0.5) * max(0.0005, w)
        return s * x, y, cheek(x, y) + lift

    part.grid(mat, count, 2, point, flip=s < 0)


for s in (-1, 1):
    # Almond opening, defined along the curved socket. Lids meet below centre.
    def lid(u):
        x = 0.143 + 0.509 * u
        arch = max(0, sin(pi * u)) ** 0.76
        mid = -0.051 + 0.103 * u
        return x, mid + arch * 0.095, mid - arch * 0.072, -0.058 + 0.107 * u - 0.055 * arch

    def opening(u, v, closed=False):
        x, top, low, shut = lid(u)
        y = shut if closed else low + (top - low) * v
        # Set the apex toward the inner iris so the blue stays visible in profile.
        bulge = (0.011 * sin(pi * u) + 0.018 * bell((u - 0.266) / 0.204)) * sin(pi * v) if not closed else 0
        return s * x, y, cheek(x, y) + 0.009 + bulge + 0.011 * sin(pi * u)

    eyes.grid(
        sclera,
        40,
        12,
        opening,
        lambda u, v: opening(u, v, True),
        lambda u, v: (s * (lid(u)[0] - 0.37) / 0.111, opening(u, v)[1] / 0.118),
        flip=s < 0,
    )

    def liner(u, v, closed=False, lower=False):
        x, top, low, shut = lid(u)
        width = 0.004 + 0.012 * u if lower else 0.003 + 0.044 * u**0.7 + 0.01 * sin(pi * u)
        if closed:
            y = shut + (v - 0.46) * width
        else:
            y = (low if lower else top) + (v - 0.4) * width
        return s * x, y, cheek(x, y) + 0.024 + 0.011 * sin(pi * u)

    for lower in (True, False):
        eyes.grid(
            wine if lower else ink,
            40,
            2,
            lambda u, v: liner(u, v, False, lower),
            lambda u, v: liner(u, v, True, lower),
            flip=s < 0,
        )
    for t, reach, rise, w in [
        (1, 0.088, 0.094, 0.052),
        (0.91, 0.078, 0.114, 0.028),
        (0.81, 0.059, 0.096, 0.021),
        (0.73, 0.035, 0.077, 0.014),
        (0.86, 0.054, -0.043, 0.013),
        (0.72, 0.03, -0.041, 0.009),
    ]:

        def lash(u, v, closed=False):
            x, top, low, shut = lid(t)
            x += reach * u
            y = shut if closed else (top if rise > 0 else low)
            y += rise * u**1.45 + (v - 0.27) * w * (1 - u)
            return s * x, y, cheek(x, y) + 0.023 + 0.011 * sin(pi * t)

        eyes.grid(ink, 9, 1, lash, lambda u, v: lash(u, v, True), flip=s < 0)
    stroke(
        detail,
        brow,
        s,
        [
            (0.11, 0.224, 0.004),
            (0.195, 0.28, 0.032),
            (0.405, 0.339 + s * 0.021, 0.04),
            (0.55, 0.34 + s * 0.017, 0.022),
            (0.704, 0.285, 0.001),
        ],
    )
    stroke(
        detail, brow, s, [(0.163, 0.026, 0), (0.277, 0.128, 0.009), (0.489, 0.183, 0.009), (0.62, 0.169, 0)]
    )
    stroke(detail, petal, s, [(0.225, -0.13, 0), (0.37, -0.135, 0.008), (0.531, -0.1, 0)])
    stroke(
        detail, material_upper, s, [(0.028, -0.446, 0), (0.049, -0.439, 0.008), (0.072, -0.433, 0)], 0.004
    )

    # Rose vermilion follows the actual lip relief to the corners.
    def mouth(u, v, layer):
        x = s * u * 0.233
        taper = 1 - u**1.8
        if layer == 0:
            height = (0.030 + 0.011 * bell((u - 0.28) / 0.20)) * taper * v
        elif layer == 1:
            height = -0.065 * taper * v
        else:
            height = (v - 0.5) * (0.015 + 0.002 * u) * (1 - u**4)
        y = smile(x) + height
        # Recess the seam between the two rolls and blend their outer edges
        # into the skin. Both sides share the same height on the midline.
        lift = 0.007 if layer == 2 else 0.003
        lift += 0.007 * bell((abs(x) - 0.10) / 0.07) * (1 if layer == 2 else 1 - v**2)
        return x, y, cheek(x, y) + lift

    for layer, mat in enumerate([material_upper, material_lower, mouth_line]):
        if not hasattr(detail, "lips"):
            detail.lips = {}
        start = len(detail.points)
        detail.grid(mat, 32, 8, lambda u, v: mouth(u, v, layer), flip=(s < 0) != (layer == 1))
        for i in range(start, len(detail.points)):
            detail.lips[i] = (layer, ((i - start) // 33) / 8)
stroke(detail, ink, -1, [(0.498, -0.215, 0), (0.51, -0.215, 0.024), (0.522, -0.215, 0)])
eyes.finish()
detail.finish()


def loft(part, mat, rows, n=48, m=25):
    def ring(u, v):
        y, rx, rz, z, cx = curve(rows, v)
        a = 2 * pi * (u - 0.5)
        return cx + rx * sin(a), y, z + rz * cos(a)

    part.grid(mat, n, m, ring)


body = Part("Shoulders", parent="chest")
loft(
    body,
    skin,
    [
        (-2, 1.38, 0.537, 0, 0),
        (-1.82, 1.225, 0.496, 0, 0),
        (-1.704, 0.829, 0.367, 0, 0),
        (-1.541, 0.417, 0.342, 0, 0),
        (-1.32, 0.368, 0.344, 0, 0),
        (-0.84, 0.341, 0.368, 0.004, 0),
        (-0.52, 0.398, 0.378, 0.012, 0),
    ],
    32,
    12,
)
body.finish()


def between(first, second, t):
    t = min(1, max(0, t))
    t = t * t * (3 - 2 * t)
    return {first: 1 - t, second: t}


def torso(x, y, z):
    return between("hips", "chest", (y + 5.5) / 2.6)


shirt = Part("Blouse", parent=torso)
tie = material("Velvet", "312839")
material_shadow = material("Satin", "554255")
fold = material("Seam", "ac96a7")
collar_mat = material("Collar", "fffdfa")
gold = material("Brass", "deac66")
# Fitted panels. Each fold is cut into the cloth, with a matching
# ridge on its lit side. Trims sample the same displaced surface.
fabric = [
    (-5.99, 1.117, 0.701, 0, 0),
    (-5.68, 1.129, 0.715, 0, 0),
    (-5.27, 1.041, 0.684, 0, 0),
    (-4.817, 1.034, 0.684, 0.018, 0),
    (-4.315, 1.122, 0.738, 0.044, 0),
    (-3.836, 1.246, 0.81, 0.103, 0),
    (-3.3, 1.37, 0.897, 0.172, 0),
    (-2.92, 1.451, 0.86, 0.138, 0),
    (-2.32, 1.431, 0.68, 0.023, 0),
    (-1.88, 1.462, 0.66, 0, 0),
    (-1.731, 1.45, 0.566, 0, 0),
    (-1.62, 0.81, 0.422, 0, 0),
    (-1.527, 0.448, 0.381, 0, 0),
]
pleat = material("Pleat", "b6afbf")
thread = material("Thread", "84718b")
pearl = material("Porcelain", "fff9ee")
folds = [
    # centre x, centre y, slope, horizontal reach, width, depth
    (0.321, -2.231, 0.58, 0.241, 0.074, 0.052),
    (0.441, -2.365, 0.58, 0.249, 0.049, 0.029),
    (0.906, -1.896, -0.401, 0.218, 0.052, 0.043),
    (1.103, -1.929, -0.722, 0.204, 0.047, 0.035),
    (0.994, -2.764, 0.95, 0.243, 0.082, 0.053),
    (0.587, -3.771, 0.431, 0.377, 0.087, 0.054),
    (0.33, -4.39, 0.48, 0.231, 0.04, 0.04),
    (0.831, -4.86, 0.57, 0.246, 0.067, 0.062),
    (0.706, -5.157, -0.363, 0.206, 0.078, 0.046),
    (0.384, -5.315, -0.336, 0.306, 0.069, 0.047),
]


def panel(x, y):
    delta = 0
    for cx, cy, slope, span, w, h in folds:
        u = (abs(x) - cx) / span
        if abs(u) > 2.3:
            continue
        t = (y - cy - slope * (abs(x) - cx) + 0.12 * u * u * span - 0.022 * x) / w
        delta += bell(u) * h * (0.56 * bell(t + 1.21) - bell(t))
    return delta


def garment(u, v):
    y, rx, rz, z, _ = curve(fabric, v)
    a = (u - 0.5) * 2 * pi
    x = rx * sin(a)
    return x, y, z + rz * cos(a) + (panel(x, y) if cos(a) > 0 else 0)


def cloth_depth(x, y):
    for i, p in enumerate(fabric[1:]):
        if p[0] >= y:
            # Bisect locally because Catmull-Rom is not uniform in y.
            lo, hi = i, i + 1
            for _ in range(8):
                row = curve(fabric, (lo + hi) * 0.5 / (len(fabric) - 1))
                if row[0] < y:
                    lo = (lo + hi) * 0.5
                else:
                    hi = (lo + hi) * 0.5
            _, rx, rz, z, _ = row
            return z + rz * sqrt(max(0, 1 - (x / rx) ** 2)) + panel(x, y)


shirt.grid(white, 88, 74, garment)


def piping(path, mat, width=0.009, offset=0.018):
    def seam(u, v):
        x, y = curve(path, u)
        x += (v - 0.5) * width
        return x, y, cloth_depth(x, y) + offset

    shirt.grid(mat, 40, 1, seam)


def button(x, y, r, z):
    # Bevel and two recessed thread holes on a flat-faced button.
    def disc(cx, cz, mat, size, depth):
        def point(u, v):
            a = 2 * pi * u
            return cx + size * v * sin(a), y + size * v * cos(a), cz + depth * (1 - v**5)

        shirt.grid(mat, 12, 3, point)

    disc(x, z, thread, r, 0.016)
    disc(x, z + 0.012, pearl, r * 0.81, 0.018)
    for side in (-1, 1):
        disc(x + side * r * 0.253, z + 0.031, thread, r * 0.137, 0.003)


for s in (-1, 1):
    piping([(s * 0.122, -5.97), (s * 0.122, -4.59), (s * 0.122, -3.15), (s * 0.11, -2.155)], fold, 0.015)
    piping([(s * 0.10, -5.97), (s * 0.10, -4.59), (s * 0.10, -3.15), (s * 0.088, -2.12)], pleat, 0.007)
    piping(
        [(s * 0.902, -5.946), (s * 0.871, -4.617), (s * 1.165, -3.401), (s * 1.298, -2.216)], pleat, 0.012
    )
    # Tapered contact shadows beside folds.
    for cx, cy, slope, span, w, h in folds:

        def crease(u, v):
            t = 1.84 * u - 0.92
            x = s * (cx + t * span)
            y = (
                cy
                + slope * (abs(x) - cx)
                - 0.12 * t * t * span
                + 0.022 * x
                + (v - 0.45) * w * 0.54 * sin(pi * u)
            )
            return x, y, cloth_depth(x, y) + 0.026

        shirt.grid(pleat, 24, 1, crease, flip=s < 0)
for y in (-2.43, -3.174, -3.926, -4.691, -5.475):
    button(0, y, 0.062, cloth_depth(0, y) + 0.011)

for s in (-1, 1):

    def collar(u, v):
        x, y, z = curve(
            [
                (0.094, -1.688, 0.61),
                (0.214, -1.452, 0.511),
                (0.378, -1.283, 0.227),
                (0.46, -1.333, -0.117),
                (0.24, -1.28, -0.361),
                (0, -1.27, -0.405),
            ],
            u,
        )
        a, b, c = curve(
            [
                (0.401, -2.216, 0.833),
                (0.571, -1.94, 0.713),
                (0.698, -1.631, 0.485),
                (0.65, -1.606, -0.173),
                (0.33, -1.511, -0.39),
                (0, -1.53, -0.458),
            ],
            u,
        )
        return s * (a + (x - a) * v), b + (y - b) * v, c + (z - c) * v + 0.062 * sin(pi * v)

    shirt.grid(collar_mat, 30, 12, collar, flip=s < 0)
    # Topstitching runs along both visible collar edges.
    for k in range(14):

        def stitch(u, v):
            a, b, c = collar(0.036 + 0.012 * v, (k + 0.61 + 0.61 * u) / 15)
            return a, b, c + 0.006

        shirt.grid(fold, 2, 1, stitch)
    x, y, z = collar(0.09, 0.186)
    button(x, y, 0.048, z + 0.009)

    shirt.grid(
        fold,
        30,
        1,
        lambda u, v: tuple(a - b for a, b in zip(collar(u, 0), (0, v * 0.018, 0.006))),
        flip=s > 0,
    )
    shirt.grid(
        fold,
        16,
        1,
        lambda u, v: tuple(a + b for a, b in zip(collar(0, u), (-0.009 * v * s, 0, 0.007))),
        flip=s > 0,
    )
    # Narrow piping stitched into the shoulder seam.
    shirt.grid(
        fold,
        14,
        1,
        lambda u, v: tuple(a + b for a, b in zip(collar(u, 1), (0.004 * s, 0.009 * v, 0.003))),
        flip=s > 0,
    )

    # Tapered fold running from the lower edge of the knot.
    def necktie_fold(u, v):
        x, y, z = curve(
            [(0.045, -2.045, 0.768), (0.067, -2.178, 0.80), (0.085, -2.321, 0.831), (0.116, -2.493, 0.901)],
            u,
        )
        return s * (x + (v - 0.5) * 0.021 * sin(pi * u)) + 0.034 * u * u, y, z

    shirt.grid(material_shadow, 16, 1, necktie_fold, flip=s > 0)
    # Inset tie band, from the knot under the collar.
    shirt.grid(
        tie,
        8,
        3,
        lambda u, v: (
            s * (0.022 + u * 0.205),
            -1.837 + 0.178 * u + 0.162 * v,
            0.674 - 0.119 * u - 0.016 * v,
        ),
        flip=s < 0,
    )
ribbon = Part("Ribbon", parent=torso)
loft(
    ribbon,
    tie,
    [
        (-5.88, 0.012, 0.012, 0.836, 0.371),
        (-5.59, 0.183, 0.053, 0.842, 0.381),
        (-5.111, 0.168, 0.052, 0.828, 0.383),
        (-4.622, 0.161, 0.056, 0.871, 0.361),
        (-4.154, 0.157, 0.059, 0.951, 0.313),
        (-3.792, 0.151, 0.062, 1.022, 0.274),
        (-3.31, 0.151, 0.068, 1.139, 0.254),
        (-2.8, 0.132, 0.061, 1.02, 0.123),
        (-2.31, 0.099, 0.046, 0.79, 0.016),
        (-1.938, 0.078, 0.044, 0.685, 0),
    ],
    16,
    24,
)
loft(
    shirt,
    tie,
    [
        (-2.028, 0.085, 0.072, 0.699, 0),
        (-1.824, 0.169, 0.117, 0.675, 0),
        (-1.716, 0.166, 0.088, 0.652, 0),
        (-1.683, 0.075, 0.046, 0.566, 0),
    ],
    8,
    10,
)
loft(shirt, gold, [(-2.065, 0.096, 0.058, 0.718, 0), (-2.025, 0.096, 0.059, 0.717, 0)], 12, 1)

waves = Part("Waves")
fringe = Part("Fringe")
sweep_bangs = Part("Sweep")
bob = Part("Bob")
hair = waves
honey = material("Honey", "df996b")


def lock(s, rows, mat=ivory, twist=0, thickness=0.43, n=16, steps=6):
    """Sweep a tapered lenticular section perpendicular to the strand."""

    def sweep(u, v):
        t = 1 - v
        x, y, z, width = curve(rows, t)
        tangent = Vector(curve(rows, t + 0.001)[:3]) - Vector(curve(rows, t - 0.001)[:3])
        tangent.normalize()
        side = Vector((sin(twist), 0, cos(twist))).cross(tangent).normalized()
        outer = tangent.cross(side)
        angle = 2 * pi * (u - 0.5)
        p = Vector((x, y, z)) + max(0.001, width) * (sin(angle) * side + thickness * cos(angle) * outer)
        return s * p.x, p.y, p.z

    fine = hair in (fringe, sweep_bangs)
    radial = min(n, 10 if fine else (6 if n <= 8 else 8))
    spans = (len(rows) - 1) * min(steps, 4 if fine else (2 if n <= 8 else 3))
    hair.grid(mat, radial, spans, sweep, flip=s < 0)


# Scalp under the part and the long mantle behind the shoulders.
loft(
    hair,
    ivory,
    [
        (0.535, 0.851, 0.889, -0.054, 0),
        (0.84, 0.826, 0.837, -0.062, 0),
        (1.155, 0.714, 0.703, -0.073, 0),
        (1.357, 0.448, 0.457, -0.079, 0),
        (1.449, 0.214, 0.265, -0.074, 0),
        (1.47, 0.014, 0.014, -0.073, 0),
    ],
)
for s in (-1, 1):
    hair = waves
    for i in range(5):
        a = 0.13 + 0.324 * i
        cx, cz = sin(a), -cos(a)
        lock(
            s,
            [
                (0.17 * cx, 1.363, 0.211 * cz, 0.098),
                (0.627 * cx, 0.945, 0.705 * cz, 0.157),
                (0.856 * cx, 0.47, 0.945 * cz, 0.189),
                (cx * 0.83, -0.32, cz - 0.019, 0.229),
                (cx * 0.948, -1.05, cz - 0.148, 0.251),
                (cx * 1.182, -1.77, cz - 0.455, 0.295),
                (cx * 1.531, -2.48, cz - 0.581, 0.316),
                (cx * 1.614, -3.26, cz - 0.71, 0.304),
                (cx * 2.16, -4.15, cz - 0.637, 0.298),
                (cx * 2.25, -4.57, cz - 0.872, 0.21),
                (cx * 1.87, -4.91, cz - 0.986, 0),
            ],
            honey,
            pi - a,
            0.76,
            14,
            4,
        )
    # An airy wave following the temple and breaking into two curls.
    for k in (-1, 1):
        lock(
            s,
            [
                (0.43, 1.242, -0.26, 0.063),
                (0.891, 0.894, -0.322, 0.146),
                (1.087, 0.419, -0.451 + 0.067 * k, 0.093),
                (1.145, -0.17, -0.472 + 0.139 * k, 0.101),
                (1.316, -0.599, -0.354 + 0.132 * k, 0.075),
                (1.511, -0.771, -0.539 + 0.185 * k, 0.038),
                (1.437, -0.884, -0.77 + 0.13 * k, 0.012),
                (1.334, -0.904, -0.86, 0),
            ],
            twist=1.958,
            thickness=0.62,
            n=12,
        )
    # Outward waves visible beyond the shoulders.
    lock(
        s,
        [
            (0.13, 1.38, 0.014, 0.146),
            (0.74, 1.065, 0.192, 0.232),
            (1.015, 0.33, 0.208, 0.176),
            (0.918, -0.51, 0.122, 0.132),
            (1.26, -1.152, 0.106, 0.16),
            (1.675, -1.464, -0.17, 0.18),
            (1.855, -1.912, -0.44, 0.175),
            (1.714, -2.45, -0.536, 0.144),
            (2.067, -2.794, -0.504, 0.094),
            (2.326, -2.59, -0.214, 0),
        ],
        twist=0.62,
    )
    lock(
        s,
        [
            (0.744, 0.711, 0.082, 0.106),
            (0.965, -0.41, 0.011, 0.132),
            (1.174, -0.88, -0.103, 0.095),
            (1.493, -1.02, -0.206, 0.044),
            (1.63, -0.83, -0.137, 0),
        ],
        twist=0.32,
    )
    hair = fringe
    # A pair of curls comes forward over the collar.
    d = 0.152 * s
    lock(
        s,
        [
            (0.78, 0.601, 0.266, 0.114),
            (0.883, 0.018, 0.21, 0.145),
            (0.858, -0.477, 0.166, 0.115),
            (1.04, -0.967 + d, 0.282, 0.138),
            (0.914, -1.389 + d, 0.823, 0.10),
            (0.68, -1.813 + d, 0.936, 0.072),
            (0.716, -2.135 + d, 0.99, 0.043),
            (0.958, -2.216 + d, 0.991, 0),
        ],
        twist=0.25,
    )
    lock(
        s,
        [
            (0.877, -0.017, 0.231, 0.006),
            (0.837, -0.351, 0.307, 0.02),
            (0.883, -0.639, 0.302, 0.015),
            (0.913, -1.031 + d, 0.461, 0.015),
            (0.769, -1.373 + d, 0.877, 0),
        ],
        twist=0.43,
        n=10,
    )
    # Parted fringe, side planes and flying tips.
    lock(
        s,
        [
            (0.002, 1.177, 0.645, 0.06),
            (0.322, 1.312, 0.469, 0.198),
            (0.649, 1.042, 0.577, 0.222),
            (0.824, 0.489, 0.605, 0.186),
            (0.898, 0.045, 0.426, 0.133),
            (1.088, -0.397, 0.346, 0.109),
            (1.27, -0.691, 0.354, 0.089),
            (1.222, -0.918, 0.436, 0.031),
            (1.09, -0.987, 0.346, 0),
        ],
        twist=0.56,
    )
    lock(
        s,
        [
            (0.03, 1.095, 0.765, 0.057),
            (0.291, 1.135, 0.81, 0.152),
            (0.543, 0.806, 0.841, 0.175),
            (0.72, 0.42, 0.746, 0.149),
            (0.947, 0.088, 0.598, 0.084),
            (1.128, -0.065, 0.557, 0.038),
            (1.247, 0.074, 0.476, 0),
        ],
        twist=0.43,
    )
    lock(
        s,
        [
            (0.66, 0.417, 0.746, 0.032),
            (0.74, 0.063, 0.67, 0.044),
            (0.892, -0.268, 0.601, 0.029),
            (1.066, -0.511, 0.514, 0),
        ],
        n=10,
    )
    lock(
        s,
        [
            (0.05, 1.03, 0.806, 0.064),
            (0.251, 0.941, 0.879, 0.123),
            (0.424, 0.646, 0.889, 0.113),
            (0.561, 0.406, 0.842, 0.073),
            (0.728, 0.181, 0.726, 0),
        ],
        twist=0.38,
    )
    lock(
        s,
        [
            (0.084, 1.008, 0.877, 0.036),
            (0.225, 0.812, 0.97, 0.072),
            (0.339, 0.552, 0.972, 0.059),
            (0.508, 0.288, 0.907, 0),
        ],
        twist=0.28,
        n=12,
    )
for path in [
    [
        (-0.046, 1.119, 0.796, 0.066),
        (-0.159, 0.892, 0.94, 0.115),
        (-0.229, 0.538, 0.989, 0.102),
        (-0.26, 0.331, 0.942, 0.058),
        (-0.36, 0.133, 0.91, 0),
    ],
    [
        (0.013, 1.121, 0.81, 0.039),
        (-0.061, 0.88, 0.979, 0.085),
        (-0.087, 0.585, 1.036, 0.092),
        (-0.024, 0.28, 1.007, 0.074),
        (0.078, 0.066, 0.967, 0),
    ],
    [
        (0.055, 1.068, 0.827, 0.042),
        (0.084, 0.854, 0.991, 0.064),
        (0.139, 0.544, 1.015, 0.071),
        (0.222, 0.305, 0.977, 0.037),
        (0.336, 0.173, 0.941, 0),
    ],
    [
        (-0.076, 0.985, 0.947, 0.021),
        (-0.16, 0.609, 1.043, 0.029),
        (-0.149, 0.321, 1.01, 0.021),
        (-0.077, 0.117, 0.934, 0),
    ],
    [
        (0.031, 0.961, 0.962, 0.017),
        (0.051, 0.635, 1.057, 0.018),
        (0.078, 0.364, 1.025, 0.019),
        (0.156, 0.161, 0.999, 0),
    ],
    [
        (0.01, 1.224, 0.649, 0.019),
        (-0.084, 1.575, 0.427, 0.021),
        (-0.43, 1.556, 0.34, 0.014),
        (-0.881, 1.178, 0.315, 0.019),
        (-1.101, 0.713, 0.276, 0.007),
        (-1.042, 0.565, 0.173, 0),
    ],
]:
    lock(1, path, n=12)

hair = waves

for s in (-1, 1):
    for i in (0, 1, 2):
        a = 0.81 + 0.31 * i
        x, z = sin(a), -cos(a)
        lock(
            s,
            [
                (x * 0.66, 1.22, z * 0.71, 0.038),
                (x * 0.967, 0.664, z * 1.091, 0.103),
                (x * 1.046, -0.245, z * 1.176, 0.122),
                (1.12 * x, -0.976, z * 1.238, 0.141),
                (1.61 * x, -1.62, z * 1.54, 0.132),
                (1.79 * x, -2.271, z * 1.96, 0.091),
                (1.414 * x, -2.83, z * 1.93, 0),
            ],
            twist=pi - a,
            n=12,
        )
    lock(
        s,
        [
            (0.441, 1.2, 0.62, 0.029),
            (0.743, 0.899, 0.712, 0.038),
            (0.91, 0.376, 0.61, 0.019),
            (1.009, 0.043, 0.335, 0.015),
            (1.181, 0.106, 0.215, 0),
        ],
        n=10,
    )
    # Loose strands cresting the top of the main curls.
    lock(
        s,
        [
            (0.204, 1.31, 0.59, 0.009),
            (0.517, 1.141, 0.768, 0.017),
            (0.737, 0.706, 0.838, 0.018),
            (0.824, 0.419, 0.757, 0.013),
            (1.046, 0.188, 0.608, 0.012),
            (1.198, 0.289, 0.513, 0),
        ],
        n=8,
    )
    lock(
        s,
        [
            (0.95, -0.364, 0.436, 0.019),
            (1.075, -0.633, 0.419, 0.018),
            (1.256, -0.862, 0.34, 0.017),
            (1.157, -1.037, 0.276, 0.013),
            (0.991, -1.006, 0.248, 0),
        ],
        n=8,
    )
    # The underlayer supports the crown. Stagger the upper and lower
    # crests on each side, distributing them around the rear hemisphere.
    for i in range(6):
        a = 0.136 + 0.266 * i
        phase = 0.96 * i + 0.73 * s
        radius = 0.178 + 0.026 * cos(phase)
        rows = []
        for j, (y, rx, rz, dz, sw, width) in enumerate(
            [
                (1.451, 0.11, 0.121, -0.071, 0.015, 0.19),
                (1.32, 0.51, 0.556, -0.08, 0.052, 0.67),
                (1.01, 0.801, 0.844, -0.084, 0.084, 0.94),
                (0.53, 0.993, 1.075, -0.06, 0.103, 1),
                (0.077, 1.052, 1.16, -0.058, 0.123, 0.97),
                (-0.373, 1.09, 1.179, -0.128, 0.149, 0.96),
                (-0.793, 1.166, 1.282, -0.157, 0.202, 0.95),
                (-1.183, 1.253, 1.455, -0.235, 0.267, 0.96),
                (-1.61, 1.515, 1.589, -0.459, 0.254, 0.995),
                (-2.095, 1.717, 1.699, -0.621, 0.285, 1.177),
                (-2.536, 1.95, 1.802, -0.683, 0.284, 1.28),
                (-3.04, 1.856, 1.704, -0.786, 0.327, 0.92),
                (-3.53, 1.937, 1.834, -0.77, 0.39, 0.89),
                (-3.962, 2.184, 1.899, -0.8, 0.368, 0.68),
                (-4.436, 2.315, 1.909, -0.845, 0.362, 0.49),
                (-4.921, 2.175, 1.827, -1.032, 0.386, 0),
            ]
        ):
            lateral = sw * sin(phase * 0.65 + j * 1.24)
            offset = sw * 0.53 * cos(phase * 1.5 + j * 1.06)
            x = (rx + offset) * sin(a) + lateral * cos(a)
            z = dz - (rz + offset) * cos(a) + lateral * sin(a)
            rows.append((x, y + 0.47 * sw * sin(phase), z, radius * width))
        lock(s, rows, ivory, pi - a, 0.61, 12, 4)
        # Companion locks separate from the larger curl at each crest.
        for k in (-1, 1):
            strand = []
            for j, (x, y, z, r) in enumerate(rows[: 12 + i % 3]):
                offset = k * r * (0.74 + 0.43 * sin(j * 1.54 + phase))
                lift = r * (0.32 + 0.27 * sin(phase + j * 1.17 + k))
                strand.append(
                    (
                        x + offset * cos(a) + lift * sin(a),
                        y + 0.055 * sin(phase + j),
                        z + offset * sin(a) - lift * cos(a),
                        r * (0.226 if k > 0 else 0.09),
                    )
                )
            strand[-1] = (*strand[-1][:3], 0)
            lock(s, strand, ivory, pi - a, 0.62, 8, 4)
    # Unbound S-shaped wisps, with tips lifted away from the nape.
    for k in range(3):
        a = 0.44 + k * 0.50
        rows = []
        for r, y, w, l in [
            (0.836, 0.944, 0.018, 0.014),
            (1.124, 0.476, 0.05, 0.072),
            (1.21, 0.026, 0.069, -0.041),
            (1.435, -0.382, 0.072, -0.136),
            (1.472, -0.574, 0.039, 0.004),
            (1.503, -0.598, 0.025, 0.122),
            (1.557, -0.477, 0, 0.206),
        ]:
            rows.append(
                (sin(a) * r + cos(a) * l, y - 0.27 * (2 - k) - 0.09 * s, -cos(a) * r + sin(a) * l - 0.16, w)
            )
        lock(s, rows, ivory, pi - a, 0.45, 10, 5)
# A shorter cut curls inward below the ears. Keep the crown in common.
hair = bob
loft(
    hair,
    ivory,
    [
        (0.535, 0.851, 0.889, -0.054, 0),
        (0.84, 0.826, 0.837, -0.062, 0),
        (1.155, 0.714, 0.703, -0.073, 0),
        (1.357, 0.448, 0.457, -0.079, 0),
        (1.449, 0.214, 0.265, -0.074, 0),
        (1.47, 0.014, 0.014, -0.073, 0),
    ],
    32,
    14,
)
for s in (-1, 1):
    for i in range(9):
        a = 0.09 + i * 0.201
        x, z = sin(a), -cos(a)
        tip = -1.356 + 0.13 * sin(2.4 * i) - 0.127 * x
        rows = [
            (0.09 * x, 1.446, 0.11 * z, 0.088),
            (0.604 * x, 1.144, 0.67 * z, 0.121),
            (0.92 * x, 0.552, 1.05 * z, 0.162),
            (1.031 * x, -0.061, 1.109 * z, 0.169),
            (1.063 * x, -0.702, 1.137 * z, 0.176),
            (1.054 * x, -1.109, 1.056 * z, 0.146),
            (0.809 * x, tip, 0.893 * z + 0.14, 0.018),
        ]
        lock(s, rows, ivory, pi - a, 0.76)
        lock(
            s, [(x * 0.91, y, z * 0.91, w * 1.17) for x, y, z, w in rows], honey, pi - a, 0.77, n=8, steps=3
        )
    lock(
        s,
        [
            (0.46, 1.26, 0.47, 0.145),
            (0.851, 0.725, 0.464, 0.177),
            (0.929, 0.093, 0.417, 0.15),
            (0.954, -0.632, 0.382, 0.149),
            (0.83, -1.077, 0.503, 0.096),
            (0.694, -1.443, 0.603, 0),
        ],
        twist=0.64,
    )

hair = sweep_bangs
# Side part and swept layers.
for s in (-1, 1):
    for k in range(4):
        lock(
            s,
            [
                (s * (-0.35 + 0.018 * k), 1.222, 0.532, 0.086),
                (0.158 + 0.059 * k, 1.035, 0.84, 0.147),
                (0.497 + 0.079 * k, 0.628 + 0.096 * k, 0.897 - 0.08 * k, 0.173),
                (0.804 + 0.061 * k, 0.217 + 0.089 * k, 0.71 - 0.092 * k, 0.127),
                (0.931 + 0.054 * k, -0.346 + 0.12 * k, 0.416 - 0.046 * k, 0.093),
                (0.79 + 0.157 * k, -0.988 + 0.22 * k, 0.608 - 0.11 * k, 0),
            ],
            twist=0.24 + 0.17 * k,
        )
for i in range(4):
    lock(
        1,
        [
            (-0.47, 1.138, 0.586, 0.069),
            (-0.438 + 0.06 * i, 0.867 + 0.047 * i, 0.944, 0.148),
            (-0.253 + 0.12 * i, 0.533 + 0.089 * i, 1.02, 0.126),
            (0.09 + 0.15 * i, 0.312 + 0.096 * i, 1.005 - 0.04 * i, 0.079),
            (0.493 + 0.119 * i, 0.236 + 0.065 * i, 0.908 - 0.089 * i, 0),
        ],
        twist=0.14,
    )
lock(
    -1,
    [
        (0.423, 1.11, 0.758, 0.056),
        (0.618, 0.556, 0.85, 0.135),
        (0.795, -0.187, 0.61, 0.106),
        (0.79, -0.825, 0.696, 0.066),
        (0.512, -1.243, 0.857, 0),
    ],
    twist=0.51,
)
# Directional flyaways above the side part.
for k in range(4):
    lock(
        1,
        [
            (-0.446, 1.174, 0.652, 0.041),
            (-0.201, 1.426, 0.311, 0.087),
            (0.273, 1.409, 0.159 + 0.068 * k, 0.101),
            (0.697, 1.118, 0.276 + 0.089 * k, 0.088),
            (0.948, 0.769 - 0.07 * k, 0.11 + 0.094 * k, 0.067),
            (1.119, 0.25 - 0.053 * k, 0.182, 0.016),
            (1.213, 0.415 - 0.067 * k, 0.098, 0),
        ],
        twist=0.6,
    )
hair = knot = Part("Knot")
loft(
    hair,
    honey,
    [
        (1.106, 0.181, 0.22, -0.604, 0.267),
        (1.465, 0.501, 0.464, -0.538, 0.291),
        (1.776, 0.432, 0.39, -0.491, 0.276),
        (1.937, 0.129, 0.102, -0.472, 0.31),
    ],
    20,
    10,
)
for k in range(11):
    a = k * 2 * pi / 11
    rows = []
    for i in range(8):
        t = i / 7
        r = 0.116 + 0.401 * sin(pi * t)
        rows.append(
            (
                0.319 + r * sin(a + 1.74 * t),
                1.097 + 0.871 * t + 0.046 * cos(a),
                -0.502 + r * cos(a + 1.74 * t),
                0.053 + 0.128 * sin(pi * t),
            )
        )
    lock(1, rows, ivory, a + 0.81, 0.83, n=10, steps=3)
for section in (waves, fringe, sweep_bangs, bob, knot):
    section.finish()

# Faceted enamel brooch with a gold bezel, mounted on the tie knot.
jewel = material("Lagoon", "2d828f")
for mat, y, r, depth in [(gold, -1.829, 0.079, 0.792), (jewel, -1.829, 0.057, 0.804)]:
    loft(
        shirt,
        mat,
        [
            (y - r * 1.23, 0.001, 0.003, depth, 0),
            (y, r, r * 0.29, depth, 0),
            (y + r * 1.23, 0.001, 0.003, depth, 0),
        ],
        8,
        4,
    )

shirt.finish()
ribbon.finish()
from wardrobe import dress

dress(Part, curve, loft, between, material, skin, gold, jewel, garment, torso)
save()
