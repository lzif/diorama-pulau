"""Shared fitting functions, fingerless gloves and fitted shorts. All measurements in elevation units."""
import numpy as np
from mesh import TAU, curve, smooth, bell, vec, grid, surface, dual, tube


def torso(x, y, z):
    return dual("Hips", "Chest", smooth(283, 192, y))


def shoulders(p):
    x, y, z = np.moveaxis(p, -1, 0)
    return {"ShoulderWidth": vec(np.sign(x)*4*smooth(15, 46, abs(x))*bell((y-150)/46), 0, 0)}


def waist(p):
    x, y, z = np.moveaxis(p, -1, 0)
    factor = bell((y-233)/43)
    return {"Waist": vec(x*.096*factor, 0, z*.079*factor)}


def hips(p):
    x, y, z = np.moveaxis(p, -1, 0)
    factor = smooth(250, 319, y)*smooth(441, 352, y)
    return {"HipWidth": vec(x*.076*factor, 0, z*.062*factor)}


def arm(side):
    def weights(x, y, z):
        lower = smooth(213, 245, y)
        hand = smooth(323, 341, y)
        shoulder = .58+.42*smooth(131, 159, y)
        return {"Chest": 1-shoulder, side+"UpperArm": shoulder-lower,
                side+"LowerArm": lower-hand, side+"Hand": hand}
    return weights


def leg(side):
    def weights(x, y, z):
        knee = smooth(451, 524, y)
        foot = smooth(644, 697, y)
        lower = smooth(316, 382, y)
        return {"Hips": 1-lower, side+"UpperLeg": lower-knee,
                side+"LowerLeg": knee-foot, side+"Foot": foot}
    return weights


def loft(part, mat, rows, bind, s=1, n=28, steps=3, morph=None, form=None):
    # Sections are [Y, lateral radius, depth, Z, X]. Follow each limb's axis.
    u, v = grid(n, (len(rows)-1)*steps)
    y, rx, rz, z, x = curve(rows, v)
    a = TAU*(u-.5)
    p = vec(s*(x+rx*np.sin(a)), y, z+rz*np.cos(a))
    if form:
        p = form(p, a)
    # Skin shading follows the pattern through changes to torso and leg length.
    uv = p[..., :2] if mat in ("Body", "Abdomen") else None
    surface(part, mat, p, bind, morph(p) if morph else None, uv=uv, flip=s < 0, ring=True)


def gloves(side, s):
    weights = arm(side)
    loft("Gloves", "Glove", [
        (281, 10.2, 11.8, -10, 98), (286, 10.8, 12.6, -9, 100),
        (304, 8.7, 11.4, -7, 107), (319, 7.6, 9.1, -5, 112),
        (329, 7.2, 9, -3, 114), (339, 8.2, 10.8, -2, 115),
        (352, 8.7, 14.4, -1, 118), (365, 7.1, 15.5, -1, 121),
        (371, 4.8, 11, -2, 122), (374, 1, 6, -2, 122)],
        weights, s, n=24)
    for y, x, z, rx, rz in [(282, 98, -10, 10.9, 12.6), (287, 100, -9, 11.2, 13.1),
                            (328, 114, -3, 7.6, 9.5)]:
        loft("Gloves", "Gilt", [(y-1, rx, rz, z, x), (y, rx+.32, rz+.32, z, x),
                                 (y+1, rx, rz, z, x+.4)], weights, s, n=20, steps=1)
    # Gold chevron over the wrist, visible from the outer side.
    tube("Gloves", "Gold", [(s*118, 331, 6), (s*122, 330, 1), (s*123, 330, -10),
                            (s*124, 334, -11), (s*125, 344, -2), (s*118, 331, 6)], weights, .91)
    tube("Gloves", "Gilt", [(s*98, 288, 3), (s*105, 304, 4), (s*114, 327, 6)], weights, .48)
    # Four tapered fingers with separate knuckles, pads and cuffs.
    for i, (z, end) in enumerate([(10, 399), (2.3, 403), (-5.4, 400), (-12.3, 393)]):
        x = 119.8+1.86*i
        y = 369-abs(i-1)*1.8
        r = 3.16-.19*max(i-1, 0)
        loft("Gloves", "Glove", [(y-9, 4.05, 4.17, z, x-1),
                                 (y-2, 4.05, 4.04, z, x), (y+6, r+.64, r+.48, z, x+.7)],
             weights, s, n=12, steps=2)
    loft("Gloves", "Glove", [(342, 4, 6, 5, 113), (351, 6.2, 6.6, 9, 112),
                             (364, 4.2, 4.8, 14, 111)], weights, s, n=14)


def layers():
    loft("Shorts", "Glove", [(273, 52, 32, -3, 0), (298, 61, 40, -4, 0),
                             (324, 67, 46, -6, 0), (339, 66, 45, -5, 0),
                             (353, 58, 39, -4, 0), (361, 37, 22, -4, 0),
                             (364, 8, 8, -3, 0)], "Hips", n=44,
         morph=lambda p: waist(p) | hips(p))
    for side, s in [("Left", 1), ("Right", -1)]:
        gloves(side, s)
        weights = leg(side)
        loft("Shorts", "Glove", [(320, 28, 32, -4, 31), (345, 34, 43, -4, 35),
                                 (361, 33, 43, -3, 36), (374, 32, 42, -3, 36),
                                 (375, 31, 41, -3, 36)], weights, s, morph=hips)
