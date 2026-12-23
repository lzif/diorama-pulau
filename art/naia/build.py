"""Naia, adult portrait. All drafting dimensions in dm relative to the eye line.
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
    bone(side + "UpperArm", "chest", (s * 1.6, -1.85, 0), (s * 4.4, -1.85, 0))
    bone(side + "LowerArm", side + "UpperArm", (s * 4.4, -1.85, 0), (s * 7, -1.85, 0))
    bone(side + "Hand", side + "LowerArm", (s * 7, -1.85, 0), (s * 7.8, -1.85, 0))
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
        obj.vertex_groups.new(name=self.parent).add(list(range(len(self.points))), 1, "REPLACE")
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
    (-1.09, 0.012, 0.635, 0.61, 0),
    (-1.045, 0.147, 0.702, 0.375, 0),
    (-0.95, 0.29, 0.721, 0.145, 0),
    (-0.83, 0.45, 0.75, -0.13, 0),
    (-0.70, 0.578, 0.782, -0.425, 0),
    (-0.57, 0.666, 0.79, -0.63, 0),
    (-0.44, 0.732, 0.787, -0.776, 0.03),
    (-0.37, 0.759, 0.798, -0.84, 0.103),
    (-0.32, 0.775, 0.80, -0.88, 0.139),
    (-0.24, 0.793, 0.806, -0.91, 0.112),
    (-0.11, 0.81, 0.801, -0.951, 0.061),
    (0.02, 0.814, 0.814, -0.97, 0.021),
    (0.18, 0.821, 0.865, -0.99, 0),
    (0.4, 0.822, 0.888, -1, 0),
    (0.65, 0.793, 0.83, -0.977, 0),
    (0.87, 0.713, 0.719, -0.87, 0),
    (1.06, 0.616, 0.552, -0.713, 0),
    (1.22, 0.432, 0.373, -0.51, 0),
    (1.31, 0.242, 0.175, -0.319, 0),
    (1.35, 0.012, -0.062, -0.084, 0),
]


def depth(x, y, w, front, back, nose):
    r = min(abs(x) / w, 1)
    z = (front + back) / 2 + (front - back) / 2 * sqrt(1 - r**2.65)
    z += nose * bell(x / (0.071 + 0.035 * bell((y + 0.29) / 0.12)))
    z += 0.021 * bell((abs(x) - 0.41) / 0.23) * bell((y + 0.267) / 0.13)
    z -= 0.021 * bell((abs(x) - 0.34) / 0.21) * bell(y / 0.104)
    z += 0.031 * bell(x / 0.175) * bell((y + 0.704) / 0.039) + 0.019 * bell(x / 0.175) * bell(
        (y + 0.635) / 0.028
    )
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
    return (x * (1 + jaw * 0.135 * bell((y + 0.76) / 0.242)), y, z)


face = Part("Face", "JawWidth")
face.grid(skin, 120, 76, skull, lambda u, v: skull(u, v, 1), lambda u, v: (skull(u, v)[0], skull(u, v)[1]))
face.finish()

sclera = material("Glass", "fff3f1")
wine = material("Wine", "883e4b")
brow = material("Umber", "945851")
petal = material("Petal", "f89a9e")
glint = material("Light", "fffafb")
eyes = Part("Eyes", "Blink")
detail = Part("Features")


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
        bulge = 0.037 * sin(pi * u) * sin(pi * v) if not closed else 0
        return s * x, y, cheek(x, y) + 0.009 + bulge

    eyes.grid(
        sclera,
        40,
        12,
        opening,
        lambda u, v: opening(u, v, True),
        lambda u, v: (s * (lid(u)[0] - 0.37) / 0.107, opening(u, v)[1] / 0.118),
        flip=s < 0,
    )

    def liner(u, v, closed=False, lower=False):
        x, top, low, shut = lid(u)
        width = 0.004 + 0.012 * u if lower else 0.003 + 0.044 * u**0.7 + 0.01 * sin(pi * u)
        if closed:
            y = shut + (v - 0.46) * width
        else:
            y = (low if lower else top) + (v - 0.4) * width
        return s * x, y, cheek(x, y) + 0.024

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
            return s * x, y, cheek(x, y) + 0.023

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
    stroke(detail, wine, s, [(0.022, -0.395, 0), (0.049, -0.389, 0.008), (0.068, -0.382, 0)], 0.006)
    stroke(
        detail,
        petal,
        s,
        [(0, -0.657, 0.045), (0.098, -0.655, 0.037), (0.19, -0.631, 0.017), (0.249, -0.592, 0)],
        0.004,
    )
    stroke(
        detail,
        ink,
        s,
        [
            (0, -0.653, 0.014),
            (0.094, -0.651, 0.013),
            (0.19, -0.622 + s * 0.004, 0.017),
            (0.227, -0.599 + s * 0.006, 0.007),
        ],
        0.009,
    )
    stroke(detail, petal, s, [(0, -0.729, 0.011), (0.067, -0.726, 0.015), (0.12, -0.711, 0)], 0.005)
stroke(detail, glint, 1, [(-0.043, -0.692, 0), (0.004, -0.693, 0.011), (0.071, -0.69, 0)], 0.008)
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
        (-3.92, 1.14, 0.68, 0, 0),
        (-2.6, 1.42, 0.68, 0, 0),
        (-2, 1.38, 0.537, 0, 0),
        (-1.82, 1.225, 0.496, 0, 0),
        (-1.704, 0.829, 0.367, 0, 0),
        (-1.541, 0.417, 0.342, 0, 0),
        (-1.32, 0.368, 0.344, 0, 0),
        (-0.84, 0.341, 0.368, 0.004, 0),
        (-0.52, 0.398, 0.378, 0.012, 0),
    ],
)
for s in (-1, 1):
    loft(
        body,
        skin,
        [
            (-4, 0.29, 0.31, 0, s * 1.825),
            (-3, 0.322, 0.362, 0.01, s * 1.768),
            (-2.4, 0.368, 0.41, 0, s * 1.685),
            (-2.031, 0.389, 0.392, 0, s * 1.57),
            (-1.878, 0.269, 0.236, 0, s * 1.518),
            (-1.802, 0.08, 0.07, 0, s * 1.446),
        ],
    )
body.finish()
shirt = Part("Blouse", parent="chest")
tie = material("Velvet", "312839")
fold = material("Seam", "ac96a7")
collar_mat = material("Collar", "fffdfa")
gold = material("Brass", "deac66")
loft(
    shirt,
    white,
    [
        (-4, 1.14, 0.76, 0.05, 0),
        (-3.3, 1.37, 0.897, 0.172, 0),
        (-2.92, 1.451, 0.86, 0.138, 0),
        (-2.32, 1.431, 0.68, 0.023, 0),
        (-1.88, 1.462, 0.66, 0, 0),
        (-1.731, 1.45, 0.566, 0, 0),
        (-1.62, 0.81, 0.422, 0, 0),
        (-1.527, 0.448, 0.381, 0, 0),
    ],
)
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

    shirt.grid(collar_mat, 30, 8, collar, flip=s < 0)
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
loft(
    shirt,
    tie,
    [
        (-4, 0.184, 0.044, 0.87, 0),
        (-3.31, 0.168, 0.068, 1.12, 0),
        (-2.8, 0.142, 0.061, 1.01, 0),
        (-2.31, 0.094, 0.048, 0.792, 0),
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

hair = Part("Waves")
honey = material("Honey", "f1bc94")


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

    hair.grid(mat, n, (len(rows) - 1) * steps, sweep, flip=s < 0)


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
    for i in range(5):
        a = 0.13 + 0.324 * i
        cx, cz = sin(a), -cos(a)
        lock(
            s,
            [
                (0.23 * cx, 1.43, 0.25 * cz, 0.154),
                (0.763 * cx, 1.07, 0.832 * cz, 0.224),
                (0.913 * cx, 0.44, 1.008 * cz, 0.235),
                (cx * 0.915, -0.32, cz - 0.074, 0.252),
                (cx * 1.07, -1.05, cz - 0.184, 0.27),
                (cx * 1.33, -1.77, cz - 0.51, 0.295),
                (cx * 1.79, -2.48, cz - 0.704, 0.316),
                (cx * 1.7, -3.26, cz - 0.743, 0.304),
                (cx * 2.16, -4.15, cz - 0.637, 0.298),
                (cx * 2.25, -4.57, cz - 0.872, 0.21),
                (cx * 1.87, -4.91, cz - 0.986, 0),
            ],
            honey if i < 4 else ivory,
            pi - a,
            0.76,
            14,
            4,
        )
    # Outward waves visible beyond the shoulders.
    lock(
        s,
        [
            (0.13, 1.38, 0.014, 0.146),
            (0.74, 1.065, 0.192, 0.232),
            (0.992, 0.33, 0.208, 0.214),
            (0.981, -0.51, 0.122, 0.188),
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
    lock(
        s,
        [
            (0.358, 1.298, -0.438, 0.054),
            (0.76, 0.918, -0.732, 0.196),
            (0.865, 0.141, -0.758, 0.182),
            (0.928, -0.604, -0.83, 0.15),
            (1.462, -1.477, -0.769, 0.128),
            (1.789, -1.957, -0.956, 0.103),
            (1.675, -2.526, -1.169, 0.075),
            (1.504, -2.826, -1.284, 0),
        ],
        twist=2.358,
        n=14,
    )
    lock(
        s,
        [
            (0.154, 1.347, -0.224, 0.069),
            (0.476, 0.869, -0.92, 0.148),
            (0.589, 0.096, -1.046, 0.144),
            (0.738, -0.681, -1.083, 0.12),
            (0.926, -1.349, -1.33, 0.099),
            (1.12, -1.931, -1.384, 0.084),
            (0.953, -2.498, -1.563, 0),
        ],
        twist=2.65,
        n=12,
    )
    # Two finer waves on the back are easiest to see on the turn.
    lock(
        s,
        [
            (0.17, 1.268, -0.622, 0.033),
            (0.29, 0.815, -1.011, 0.102),
            (0.357, 0.17, -1.165, 0.114),
            (0.47, -0.861, -1.23, 0.099),
            (0.724, -1.48, -1.431, 0.064),
            (0.902, -1.832, -1.523, 0.041),
            (0.833, -2.339, -1.75, 0),
        ],
        twist=2.8,
        n=12,
    )
    lock(
        s,
        [
            (0.262, 1.251, -0.681, 0.02),
            (0.552, 0.694, -1.028, 0.018),
            (0.69, 0.232, -1.042, 0.02),
            (0.752, -0.429, -1.132, 0.022),
            (0.931, -0.999, -1.207, 0),
        ],
        twist=2.56,
        n=8,
    )
hair.finish()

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
save()
