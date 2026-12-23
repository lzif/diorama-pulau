"""Bind the same displacement fields to adjacent parts, in drafting space."""

from math import exp, sqrt


def g(x):
    return exp(-x * x)


def targets(obj, cheek, lips):
    part = obj.name
    if part in ("Face", "Eyes", "Features"):
        names = {
            "Face": ["Chin", "Cheeks", "Nose", "Mouth"],
            "Eyes": ["EyeSize", "EyeGap", "EyeTilt"],
            "Features": ["EyeSize", "EyeGap", "EyeTilt", "Brow", "Nose", "Mouth", "Cheeks"],
        }[part]
    elif part in ("Blouse", "Knit", "Flare", "Wrap", "Ribbon", "Shoulders"):
        names = ["ShoulderWidth"] if part == "Shoulders" else ["Waist"]
        if part in ("Blouse", "Knit"):
            names.append("ShoulderWidth")
        if part in ("Wrap", "Flare"):
            names.append("HipWidth")
    else:
        return
    if part in ("Features", "Eyes"):
        names.append("Surprise")
    if part in ("Wrap", "Flare"):
        names.append("Stride")
    if not obj.data.shape_keys:
        obj.shape_key_add(name="Basis")
    keys = {n: obj.shape_key_add(name=n) for n in names}
    for i, vert in enumerate(obj.data.vertices):
        x, z, y = vert.co
        x, y, z = x * 10, y * 10 - 15.6, -z * 10
        side = 1 if x > 0 else -1
        a = abs(x)

        def move(name, dx=0, dy=0, dz=0):
            if name in keys:
                keys[name].data[i].co += Vector((0.1 * dx, -0.1 * dz, 0.1 * dy))

        if "Waist" in keys or "ShoulderWidth" in keys:
            # Leave the belt fixed, flare the hem to clear the swinging knees.
            move("Stride", 0, 0, z * 0.42 * min(1, max(0, (-y - 6.77) / 2.63)))
            waist = g((y + 5.36) / 1.17)
            move("Waist", 0.095 * x * waist, 0, 0.065 * z * waist)
            move(
                "HipWidth",
                0.09 * x * min(1, max(0, (-y - 5.89) / 1.32)),
                0,
                0.055 * z * g((y + 7.36) / 1.25),
            )
            move("ShoulderWidth", 0.091 * x * min(1, max(0, (a - 0.62) / 0.62)) * g((y + 1.96) / 1.34))
            continue

        if part == "Eyes" or (part == "Features" and -0.16 < y < 0.203):
            move("Surprise", 0, y * 0.41, cheek(a, y * 1.41) - cheek(a, y) + 0.007)
            # Project each endpoint onto the curved socket.
            for name, dx, dy in [
                ("EyeSize", side * (a - 0.385) * 0.094, y * 0.19),
                ("EyeGap", side * 0.035, 0),
                ("EyeTilt", 0, (a - 0.37) * 0.154),
            ]:
                dz = cheek(abs(x + dx), y + dy) - cheek(a, y)
                move(name, dx, dy, dz)
        elif part == "Features" and y >= 0.203:
            move("Surprise", 0, 0.071, cheek(a, y + 0.071) - cheek(a, y))
            dy = 0.064 + 0.092 * (0.39 - a)
            move("Brow", 0, dy, cheek(a, y + dy) - cheek(a, y))
        else:
            if i in lips:
                layer, v = lips[i]
                # Stretch the ink strip between the upper and lower lip.
                k = 1 if layer == 0 else (-1 if layer == 1 else 2 * v - 1)
                taper = sqrt(max(0, 1 - (a / 0.233) ** 2))
                move("Surprise", -0.313 * x, k * 0.063 * taper, 0.019 + 0.025 * (a / 0.233) ** 2)
            # Lengthen progressively from below the lip to avoid a pinched chin.
            length = min(1, max(0, (-y - 0.72) / 0.367))
            move("Chin", x * 0.085 * g((y + 1.04) / 0.204), -0.081 * length**1.5)
            move("Cheeks", x * 0.059 * g((y + 0.385) / 0.278) * min(1, max(0, (a - 0.26) / 0.25)))
            nose = g(x / 0.125) * g((y + 0.376) / 0.113) * min(1, max(0, z * 2))
            move("Nose", x * 0.20 * nose, -0.021 * nose, 0.038 * nose)
            lip = g((y + 0.64) / 0.141) * g((x / 0.355) ** 3) * min(1, max(0, z * 2))
            move("Mouth", x * 0.191 * lip, (y + 0.65) * 0.28 * lip)


from mathutils import Vector
