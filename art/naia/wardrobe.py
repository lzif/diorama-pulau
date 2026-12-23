"""Naia's limbs, wrap skirt, bracelet and leather loafers. Dimensions in dm."""

from math import pi, cos, sin, exp


def dress(Part, curve, loft, between, material, skin, gold, jewel, garment, torso):
    ocean = material("Ocean", "246075")
    edge = material("Hem", "143047")
    gleam = material("Braid", "71ccbc")
    leather = material("Leather", "522e40")
    sole = material("Sole", "25192a")
    welt = material("Welt", "a36052")
    nail = material("Polish", "bc6973")

    def limbs(x, y, z):
        side = "left" if x > 0 else "right"
        if y < -6.8:
            return between(side + "Hand", side + "LowerArm", (y + 7.50) / 0.55)
        return between(side + "LowerArm", side + "UpperArm", (y + 5.12) / 0.8)

    def legs(x, y, z):
        side = "left" if x > 0 else "right"
        return between(side + "LowerLeg", side + "UpperLeg", (y + 11.48) / 0.96)

    arms = Part("Arms", parent=limbs)
    calf = Part("Legs", parent=legs)
    cuff = Part("Cuff", parent=limbs)
    shoes = Part("Loafers", parent=lambda x, y, z: ("left" if x > 0 else "right") + "Foot")

    top = Part("Knit", parent=torso)
    skirt2 = Part("Flare", parent="hips")
    boots = Part("Boots", parent=shoes.parent)
    watch = Part("Watch", parent=limbs)
    knit = material("Jersey", "ae4556")
    trim = material("Rib", "57273c")
    linen = material("Linen", "f4c589")
    pearl_face = material("Dial", "fff1de")
    band = material("Band", "2b3a4b")
    top.grid(knit, 64, 48, garment)
    # Mock neck, ribbing and two gold chevrons.
    loft(
        top,
        trim,
        [
            (-1.665, 0.594, 0.474, 0, 0),
            (-1.548, 0.462, 0.422, 0, 0),
            (-1.344, 0.426, 0.397, 0, 0),
            (-1.259, 0.381, 0.371, 0, 0),
        ],
        32,
        8,
    )
    loft(top, gold, [(-1.322, 0.427, 0.396, 0, 0), (-1.293, 0.411, 0.388, 0, 0)], 32, 1)
    for s in (-1, 1):

        def rings(part, mat, rows, n=20, steps=3):
            loft(part, mat, [(y, w, d, z, s * x) for y, w, d, z, x in rows], n, (len(rows) - 1) * steps)

        rings(
            arms,
            skin,
            [
                (-8.27, 0.05, 0.19, 0.34, 2.35),
                (-8.13, 0.117, 0.354, 0.34, 2.34),
                (-7.82, 0.145, 0.38, 0.33, 2.35),
                (-7.53, 0.139, 0.32, 0.30, 2.32),
                (-7.24, 0.15, 0.227, 0.25, 2.29),
                (-7.01, 0.166, 0.233, 0.21, 2.25),
                (-6.33, 0.209, 0.277, 0.115, 2.16),
                (-5.52, 0.289, 0.331, -0.02, 2.05),
                (-5.16, 0.28, 0.309, -0.073, 2.0),
                (-4.72, 0.24, 0.269, -0.092, 1.95),
                (-4.33, 0.27, 0.297, -0.055, 1.9),
                (-3.35, 0.307, 0.369, 0.012, 1.792),
                (-2.54, 0.369, 0.425, 0.013, 1.682),
                (-2.12, 0.409, 0.431, 0, 1.595),
                (-1.914, 0.365, 0.381, 0, 1.57),
                (-1.779, 0.23, 0.253, 0, 1.497),
                (-1.71, 0.055, 0.063, 0, 1.394),
            ],
        )
        # Palm faces inward. Stagger the knuckles and flex the distal joints.
        for i, (y, z, length, w) in enumerate(
            [
                (-8.06, 0.604, 0.795, 0.094),
                (-8.10, 0.424, 0.866, 0.095),
                (-8.07, 0.241, 0.794, 0.089),
                (-8.01, 0.066, 0.662, 0.078),
            ]
        ):

            def finger(t, r):
                return (
                    y - length * t,
                    w * r,
                    w * r * 0.96,
                    z + (0.28 - i * 0.13) * t * 0.51,
                    2.344 + 0.05 * t - (0.132 + 0.018 * i) * t**2,
                )

            rings(
                arms,
                skin,
                [
                    finger(t, r)
                    for t, r in [
                        (1, 0.04),
                        (0.97, 0.57),
                        (0.91, 0.75),
                        (0.72, 0.82),
                        (0.51, 0.93),
                        (0.27, 0.9),
                        (0, 1),
                    ]
                ],
                10,
                2,
            )
            yy, _, _, zz, xx = finger(0.847, 1)
            rings(
                arms,
                nail,
                [
                    (yy - 0.066, 0.006, 0.005, zz, xx + 0.039),
                    (yy, 0.013, 0.049, zz, xx + 0.07),
                    (yy + 0.066, 0.01, 0.005, zz, xx + 0.09),
                ],
                8,
                2,
            )
        rings(
            arms,
            skin,
            [
                (-8.265, 0.01, 0.016, 0.985, 2.092),
                (-8.209, 0.085, 0.078, 0.953, 2.117),
                (-8.01, 0.102, 0.102, 0.879, 2.183),
                (-7.872, 0.13, 0.126, 0.777, 2.20),
                (-7.63, 0.162, 0.177, 0.56, 2.234),
                (-7.48, 0.07, 0.085, 0.41, 2.291),
            ],
            12,
            3,
        )
        if s == -1:
            for dy, mat, w in [(0, gold, 0.053), (0.119, jewel, 0.085), (0.238, gold, 0.035)]:
                rings(
                    cuff,
                    mat,
                    [
                        (-7.12 + dy + h, 0.19 + r, 0.258 + r, 0.223 - dy * 0.14, 2.275 - dy * 0.14)
                        for h, r in [(-w, -0.017), (-w * 0.83, 0.013), (w * 0.83, 0.013), (w, -0.017)]
                    ],
                    20,
                    1,
                )
        rings(
            calf,
            skin,
            [
                (-15.23, 0.19, 0.21, 0.02, 0.90),
                (-14.93, 0.234, 0.28, -0.035, 0.902),
                (-14.61, 0.213, 0.258, -0.051, 0.9),
                (-14.08, 0.241, 0.29, -0.086, 0.883),
                (-13.22, 0.338, 0.412, -0.115, 0.854),
                (-12.51, 0.414, 0.487, -0.116, 0.815),
                (-12.07, 0.431, 0.49, -0.053, 0.804),
                (-11.53, 0.379, 0.399, 0.015, 0.791),
                (-11.1, 0.351, 0.391, 0.072, 0.782),
                (-10.872, 0.381, 0.438, 0.091, 0.775),
                (-10.51, 0.411, 0.446, 0.043, 0.761),
                (-9.83, 0.507, 0.516, 0.018, 0.762),
                (-8.96, 0.608, 0.68, -0.01, 0.759),
                (-8.39, 0.633, 0.704, -0.02, 0.749),
            ],
            24,
        )
        # Heel, stacked sole, vamp and rolled top line.
        for mat, rows in [
            (sole, [(-15.6, 0.361, 0.46, -0.111), (-15.42, 0.381, 0.516, -0.124)]),
            (
                sole,
                [
                    (-15.599, 0.32, 0.758, 1.026),
                    (-15.55, 0.448, 0.893, 0.931),
                    (-15.471, 0.479, 1.202, 0.641),
                    (-15.39, 0.457, 1.237, 0.624),
                ],
            ),
            (welt, [(-15.415, 0.476, 1.232, 0.634), (-15.38, 0.474, 1.239, 0.627)]),
            (
                leather,
                [
                    (-15.39, 0.466, 1.238, 0.626),
                    (-15.284, 0.475, 1.232, 0.618),
                    (-15.19, 0.446, 1.19, 0.61),
                    (-15.109, 0.395, 1.08, 0.574),
                    (-15.055, 0.358, 0.792, 0.358),
                    (-14.927, 0.325, 0.514, 0.07),
                    (-14.797, 0.31, 0.427, -0.038),
                    (-14.771, 0.186, 0.217, -0.021),
                ],
            ),
            (welt, [(-14.85, 0.325, 0.463, -0.011), (-14.804, 0.319, 0.441, -0.031)]),
        ]:
            rings(shoes, mat, [(y, w, d, z, 0.9 + 0.083 * z) for y, w, d, z in rows], 24, 2)
            if mat != welt:
                rings(boots, mat, [(y, w, d, z, 0.9 + 0.083 * z) for y, w, d, z in rows], 20, 2)
        rings(
            boots,
            leather,
            [
                (-15.09, 0.373, 0.661, 0.28, 0.92),
                (-14.79, 0.343, 0.454, -0.026, 0.899),
                (-14.45, 0.319, 0.393, -0.055, 0.893),
                (-13.95, 0.347, 0.427, -0.079, 0.879),
                (-13.72, 0.382, 0.481, -0.092, 0.873),
                (-13.693, 0.212, 0.256, -0.091, 0.873),
            ],
            24,
            3,
        )
        for dy in (0, 0.138):
            rings(
                boots,
                gold,
                [
                    (-13.951 + dy, 0.36 + dy * 0.13, 0.453 + dy * 0.201, -0.08, 0.88),
                    (-13.912 + dy, 0.367 + dy * 0.13, 0.46 + dy * 0.201, -0.08, 0.88),
                ],
                24,
                1,
            )
        if s == 1:
            rings(
                watch,
                band,
                [(-7.193, 0.186, 0.25, 0.244, 2.281), (-6.904, 0.202, 0.265, 0.193, 2.241)],
                18,
                3,
            )
            for mat, r, z in [(gold, 0.169, 0.482), (pearl_face, 0.136, 0.519)]:
                rings(
                    watch,
                    mat,
                    [
                        (-7.05 + r * dy, r * w, r * w * 0.32, z, 2.268)
                        for dy, w in [(-1, 0.01), (-0.68, 0.75), (0, 1), (0.68, 0.75), (1, 0.01)]
                    ],
                    16,
                    2,
                )
            rings(
                watch,
                trim,
                [(-7.079, 0.016, 0.016, 0.566, 2.261), (-6.945, 0.008, 0.011, 0.559, 2.288)],
                6,
                2,
            )
        for k in range(3):
            rings(
                shoes,
                gold,
                [
                    (-15.147, 0.113, 0.071, 1.047, 0.766 + 0.196 * k),
                    (-15.012, 0.122, 0.073, 1.047, 0.766 + 0.196 * k),
                    (-14.996, 0.071, 0.028, 1.047, 0.766 + 0.196 * k),
                ],
                10,
                2,
            )

    # Turn the wrists out, with the thumb towards the body.
    for i, (x, z, y) in enumerate(arms.points):
        s = 1 if x > 0 else -1
        t = min(1, max(0, (0.95 - y) / 0.169))
        a = t * t * (3 - 2 * t) * (0.57 + 0.11 * s)
        dx, dz = abs(x) - 0.234, -z - 0.034
        arms.points[i] = (s * (0.234 + dx * cos(a) - dz * sin(a)), -(0.034 + dz * cos(a) + dx * sin(a)), y)

    skirt = Part("Wrap", parent="hips")
    sections = [
        (-9.57, 1.854, 1.25, 0.02),
        (-8.84, 1.81, 1.19, 0.015),
        (-7.48, 1.69, 1.11, -0.02),
        (-6.84, 1.565, 0.969, -0.038),
        (-6.22, 1.296, 0.844, -0.015),
        (-5.73, 1.156, 0.764, 0),
        (-5.41, 1.106, 0.747, 0),
    ]

    def cloth(u, v, offset=0):
        y, w, d, z = curve(sections, v)
        a = 2 * pi * (u - 0.5)
        fan = (1 - v) ** 2
        fold = fan * (0.058 * sin(11 * a - 0.8 * v) + 0.026 * cos(17 * a))
        hem = fan * (0.134 * sin(3 * a) + 0.058 * cos(11 * a) - 0.107 + 0.136 * cos(a))
        return (w + offset + fold) * sin(a), y + hem, z + (d + offset + fold) * cos(a)

    skirt.grid(ocean, 64, 24, cloth)
    for mat, start, end in [(edge, 0, 0.035), (gleam, 0.04, 0.049), (edge, 0.83, 1), (gold, 0.855, 0.868)]:
        skirt.grid(
            mat, 64, 4, lambda u, v: cloth(u, start + v * (end - start), 0.018 if mat == gold else 0.01)
        )
    for mat, start, width in [(edge, 0, 0.008), (gleam, 0.009, 0.002)]:
        skirt.grid(mat, 2, 36, lambda u, v: cloth(0.407 + 0.182 * v + start + width * u, v * 0.835, 0.021))
    for k in range(3):
        y, w, d, z = curve(sections, 0.804 - 0.062 * k)
        a = 0.54 - 0.071 * k
        loft(
            skirt,
            gold,
            [
                (y + h, r, r * 0.66, z + d * cos(a) + 0.034, w * sin(a))
                for h, r in [(-0.064, 0.001), (0, 0.064), (0.064, 0.001)]
            ],
            10,
            4,
        )

    def pleats(u, v, offset=0):
        x, y, z = cloth(u, v)
        a = 2 * pi * u
        f = (1 - v) ** 2
        ridge = (0.07 * sin(18 * a) + 0.029 * cos(36 * a)) * f
        return x * (1 + 0.329 * f + ridge + offset), y - 1.036 * f, z * (1 + 0.27 * f + ridge + offset)

    skirt2.grid(linen, 108, 22, pleats)
    for start, end, mat in [(0, 0.034, trim), (0.054, 0.063, gold), (0.837, 1, trim), (0.941, 0.951, gold)]:
        skirt2.grid(
            mat, 108, 3, lambda u, v: pleats(u, start + v * (end - start), 0.024 if mat == gold else 0.012)
        )
    for part in (arms, calf, cuff, shoes, skirt, top, skirt2, boots, watch):
        part.finish()
