"""Bind the same displacement fields to adjacent parts, in drafting space."""

from math import exp


def g(x):
    return exp(-x * x)


def targets(obj, cheek):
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
            # Project each endpoint onto the curved socket.
            for name, dx, dy in [
                ("EyeSize", side * (a - 0.385) * 0.094, y * 0.19),
                ("EyeGap", side * 0.035, 0),
                ("EyeTilt", 0, (a - 0.37) * 0.154),
            ]:
                dz = cheek(abs(x + dx), y + dy) - cheek(a, y)
                move(name, dx, dy, dz + 0.004)
        elif part == "Features" and y >= 0.203:
            dy = 0.064 + 0.092 * (0.39 - a)
            move("Brow", 0, dy, cheek(a, y + dy) - cheek(a, y))
        else:
            move("Chin", x * 0.136 * g((y + 1.02) / 0.153), -0.084 * g((y + 1.068) / 0.198))
            move("Cheeks", x * 0.089 * g((y + 0.404) / 0.209) * min(1, max(0, (a - 0.26) / 0.25)))
            nose = g(x / 0.16) * g((y + 0.322) / 0.148) * min(1, max(0, z * 2))
            move("Nose", x * 0.22 * nose, -0.034 * nose, 0.068 * nose)
            lip = g((y + 0.64) / 0.141) * g((x / 0.292) ** 6) * min(1, max(0, z * 2))
            move("Mouth", x * 0.186 * lip, (y + 0.65) * 0.28 * lip)


from mathutils import Vector
