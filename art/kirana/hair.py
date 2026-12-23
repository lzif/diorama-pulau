"""Asymmetric bob. Cross sections turn with the scalp and flatten at the tips."""
import numpy as np
from mesh import bell, smooth, TAU, curve, vec, grid, surface, tube, norm


def lock(part, s, path, mat="Navy", n=14, steps=5):
    # X, Y, Z, half-width, thickness, outward angle in the horizontal plane.
    u, v = grid(n, (len(path)-1)*steps)
    x, y, z, w, d, angle = curve(path, v)
    a = np.radians(angle)
    t = TAU*(u-.5)
    c = vec(x, y, z)
    tangent = norm(np.gradient(c, axis=0))
    across = norm(np.cross(tangent, vec(np.sin(a), 0, np.cos(a))))
    outward = np.cross(across, tangent)
    p = c+across*(np.maximum(w, .12)*np.sin(t))[..., None]
    p += outward*(np.maximum(d, .1)*np.cos(t))[..., None]
    if part in ("Indigo", "Short"):
        # Sweep into the nape, leaving a notch for the upper ear.
        p[..., 2] -= 44*smooth(876, 953, y)*smooth(-78, -1, z)
        p[..., 0] *= .94
        p[..., 1] -= 12*bell((z+6)/30)*bell((y-951)/29)
        p[..., 2] -= 8*bell((z+23)/28)*bell((y-955)/28)
        p[..., 1] += (8-10*smooth(15, -60, z))*smooth(863, 779, y)
    else:
        p[..., 1] += 8*smooth(843, 775, y)
    p[..., 0] *= s
    surface(part, mat, p, head=True, flip=s < 0, ring=True)


def crown():
    u, v = grid(48, 28)
    y, w, d, z = curve([(789, 4, 6, -9), (801, 60, 63, -12), (838, 94, 99, -12),
                        (890, 103, 115, -13), (940, 106, 114, -17),
                        (994, 93, 94, -24), (1033, 64, 60, -35), (1045, 32, 40, -29)], v)
    t = TAU*(u-.5)
    # Push the inner cap behind the ears as the section reaches the nape.
    k = np.clip((y-891)/49, 0, 1)
    z = z+d*np.cos(t)
    z = z-(np.maximum(0, z+40))*k
    y = np.minimum(y, 866+5*np.exp(-((w*np.sin(t)-13)/10)**2)+np.maximum(0, .85-np.cos(t))*86)
    surface("Crown", "Roots", vec(w*np.sin(t)*(.99-.26*k), y, z), head=True, ring=True)
    for i in range(-3, 4):
        lock("Crown", 1, [(14+9*i, 843, 93, 7, 4, 0), (14+7*i, 860, 102, 5, 4, 0),
                          (14+4*i, 875-abs(i)*2, 101, .1, .1, 0)], "Roots", 8, 3)


def fringe():
    # The part and one long lock cross the centreline.
    lock("Wave", 1, [(11, 821, 66, 6, 4, 0), (0, 811, 101, 18, 9, 0),
                     (-19, 848, 121, 22, 15, 0), (-12, 898, 126, 20, 12, 0),
                     (2, 937, 120, 12, 7, 0), (25, 965, 108, .2, .1, 0)])
    lock("Wave", -1, [(-13, 815, 63, 3, 3, 5), (4, 781, 87, 9, 8, 14),
                      (38, 803, 113, 13, 8, 21), (69, 868, 109, 12, 7, 42),
                      (98, 911, 68, 7, 4, 52), (139, 973, 13, .1, .1, 71)])
    for dx, z in [(-10, 3), (9, 5), (2, 6)]:
        lock("Wave", 1, [(-14+dx, 827, 108, 1, 1, 0), (-22+dx, 869, 132+z, 5, 3, 0),
                         (-12+dx, 919, 129+z, 4, 2, 0), (4+dx, 948, 118, 2, 1, 0),
                         (14+dx, 967, 108, .1, .1, 0)], n=8)
    for part in ["Wave", "Split"]:
        for s in [-1, 1]:
            a = 12*s if part == "Wave" else -1
            if s > 0 or part == "Split":
                lock(part, s, [(a, 827, 45, 5, 3, 15), (a+15, 811, 83, 14, 12, 21),
                               (47, 838, 104, 19, 14, 28), (65, 879, 99, 14, 11, 37),
                               (78, 909, 74, 12, 7, 47), (99, 935, 42, 6, 4, 57),
                               (119, 959, -5, .15, .12, 75)])
                lock(part, s, [(40, 835, 95, 5, 4, 25), (48, 880, 106, 6, 5, 32),
                               (52, 917, 97, 2.7, 1.5, 36), (46, 937, 92, .1, .1, 37)], n=10)
            lock(part, s, [(a, 814, 34, 7, 4, 25), (a+12, 797, 71, 16, 10, 26),
                           (51, 817, 92, 24, 15, 27), (74, 860, 91, 24, 14, 40),
                           (93, 905, 64, 15, 11, 58), (111, 929, 33, 9, 7, 69),
                           (127, 936, -8, .2, .1, 63)])
            if s == -1 and part == "Wave":
                lock(part, s, [(-13, 812, 53, 4, 4, 0), (-1, 789, 83, 16, 10, 6),
                               (25, 808, 113, 20, 12, 13), (45, 855, 117, 20, 13, 25),
                               (63, 906, 96, 13, 10, 32), (84, 934, 55, 8, 5, 44),
                               (102, 972, 22, .1, .1, 50)])
                lock(part, s, [(28, 849, 116, 3, 2, 20), (40, 889, 116, 5, 4, 22),
                               (55, 931, 103, 2.5, 1, 35), (64, 949, 99, .1, .1, 44)], n=10)
            if part=="Wave":
                lock(part, s, [(8*s, 823, 61, 3, 2, 14), (10*s+14, 790, 81, 6, 4, 22),
                               (47, 809, 97, 11, 6, 33), (78, 869, 98, 8, 5, 38),
                               (98, 926, 69, 5, 3, 52), (118, 959, 39, 3, 2, 60),
                               (134, 973, 8, .1, .1, 66)], n=10)
            # Flyaways and the two long pieces in front of the ears.
            for k in [0, 1]:
                lock(part, s, [(79+k*6, 899, 51, 6, 5, 53), (86+k*10, 942, 37, 10, 8, 59),
                               (90+k*8, 994, 31, 7, 6, 64), (83+k*8, 1051-k*8, 35, 6, 4, 61),
                               (76+k*12, 1083-k*14, 49, 1.9, 2, 54),
                               (57+k*21, 1103-k*21, 69, .1, .1, 57)], "Side", 12)
            lock(part, s, [(74, 902, 76, 5, 3, 54), (77, 938, 65, 6, 4, 52),
                           (66, 977, 67, 3.5, 2, 57), (53, 996, 76, .1, .1, 61)], n=10)


def bob(part, short):
    for s in [-1, 1]:
        # Fine perimeter clumps curl back past the ear.
        for k in range(3):
            end = (1019 if short else 1055)-k*6
            lock(part, s, [(91, 916, -12-k*9, 7, 4, 93), (92+8*k, 949, -25-13*k, 13, 10, 102),
                           (89+12*k, 983, -20-k*16, 16, 10, 109),
                           (83+10*k, end-31, -27-17*k, 13, 8, 114),
                           (64+k*17, end-6, -19-20*k, 6, 4, 111),
                           (55+k*18, end, -9-22*k, .16, .1, 111)], "Lagoon", 12)
        lock(part, s, [(85, 853, 69, 10, 7, 47), (106, 893, 50, 21, 14, 64),
                       (128, 931, -4, 19, 11, 89), (128, 948, -60, 13, 8, 118),
                       (111, 942, -109, .1, .1, 130)])
        lock(part, s, [(44, 805, 82, 4, 3, 29), (85, 844, 93, 11, 9, 45),
                       (112, 910, 66, 11, 7, 67), (134, 963, 5, 8, 5, 77),
                       (126, 1003, -16, .13, .11, 100)])
        lock(part, s, [(104, 923, -28, 8, 5, 88), (132, 968, -54, 14, 9, 105),
                       (120, 1016, -73, 9, 6, 118), (110, 1033, -60, .11, .11, 105)], "Side")
        lock(part, s, [(96, 901, 33, 6, 4, 74), (113, 950, -41, 8, 6, 79),
                       (115, 985, -52, 8, 5, 89), (110, 1007, -42, 4, 3, 85),
                       (104, 1034, -45, .1, .1, 84)], "Side", 10, 4)
        # Loose, swept contour strands, with different directions on each side.
        for j in range(3 if s < 0 else 2):
            k = 14*j+5*s
            lock(part, s, [(29, 797, 73-k, 3, 2, 35), (71, 823, 92-k, 9, 6, 48),
                           (106, 886-k*.37, 79-k, 12, 8, 57),
                           (132-j*4, 942-k, 29-k, 7, 4, 76),
                           (144-j*3, 956-k, -8-k, .1, .1, 86)], n=10)
            lock(part, s, [(99, 915, -47-k, 6, 5, 112), (122, 956-k, -64-k, 10, 7, 115),
                           (131-j*7, 994-k, -54-k, 7, 5, 123),
                           (121-j*11, 1026-k*.7, -27-k, 3, 2, 113),
                           (108-j*13, 1039-k, -7-k, .1, .1, 96)], "Side", 10)
        # Nape, underlayer curving into the neck and teal blades.
        for i in range(8):
            t = i/7
            a = np.radians(106+72*t)
            b = a+.41*np.sin(i*2+s*1.44)
            y = (1021 if short else 1047) - 14*np.sin(i*4+s)-10*np.cos(i*2+s)
            path = []
            for h, r, rad, w, depth in [(882, 97, a, 14, 11), (946, 110, a, 24, 14),
                                        (y-57, 102, a-.08, 18, 12), (y-21, 82+7*np.sin(i+s), a+.09*s, 10, 7),
                                        (y, 69+9*np.cos(i+s), b, .15, .1)]:
                path.append((np.sin(rad)*r, h, np.cos(rad)*r-18, w, depth, np.degrees(rad)))
            lock(part, s, path, "Lagoon", 12, 4)
        # Overlapping petals from crown to nape. The outer row curves outwards.
        for i in range(7):
            angle = 71+i*18.8
            a = np.radians(angle)
            tip = (987 if short else 1021)-i*6+19*np.sin(i*5+1.2*s)
            if i == 0:
                tip = 950
            path = []
            for h, r, rad, w, d in [(803, 5, a, 6, 5), (787+4*np.cos(i+s), 49, a-.16, 18, 9),
                                    (833, 101, a-.14, 24, 16), (885, 121, a-.03, 25, 16),
                                    (tip-58, 121, a+.14, 22, 14), (tip-16, 112+6*np.sin(i+s), a+.28+.09*s, 11, 8),
                                    (tip, 98+11*np.sin(2*i+s), a+.41+.14*s, .12, .1)]:
                path.append((np.sin(rad)*r, h, np.cos(rad)*r-9, w, d, np.degrees(rad)))
            lock(part, s, path, "Navy")
            if i in (2, 3, 4, 5, 6):
                path = []
                for h, r, rad, w, d in [(781, 15, a, 4, 4), (802, 74, a-.21, 15, 9),
                                        (858, 124, a-.12, 22, 14), (900+8*np.cos(i+s), 133+3*np.sin(i+s), a+.02*s, 24, 14),
                                        (945+12*np.cos(i+s), 134, a+.19+.09*s, 13, 9),
                                        (962+17*np.cos(i+s), 127, a+.34+.12*s, .15, .1)]:
                    path.append((np.sin(rad)*r, h, np.cos(rad)*r-9, w, d, np.degrees(rad)))
                lock(part, s, path, "Navy", 12)
        for i in range(3):
            k = i/3
            lock(part, s, [(s*11, 814, 24-8*i, 4, 3, 40), (s*11+9, 781+3*s-5*k, 52-23*i, 12, 10, 46),
                           (55, 797-5*k, 76-34*i, 23, 15, 55+15*i), (88, 836-7*k, 75-41*i, 26, 16, 56+18*i),
                           (108-10*k, 894, 42-44*i, 21, 14, 75+15*i),
                           (113-24*k, 925+9*i, -9-33*i, 11, 8, 95+15*i),
                           (124-46*k, 942+9*i, -37-31*i, .2, .12, 104+15*i)])
        lock(part, s, [(s*8, 812, 33, 3, 3, 45), (s*11+8, 776+4*s, 59, 6, 5, 45),
                       (58, 794, 68, 3, 3, 50), (107, 856, 49, 2, 2, 71),
                       (144, 922, 15, 1.5, 1, 85), (132, 944, 11, .1, .1, 84)], n=8)
        lock(part, s, [(108, 889, 31, 4, 4, 83), (135, 954, -4, 3, 2, 87),
                       (130, 996, -16, 2, 1, 90), (108, 1028, -10, .1, .1, 90)], n=8)


def clip():
    # Curved, bifurcated gold comb on the wearer's left temple.
    u, v = grid(28, 12)
    upper = vec(*curve([(78, 912, 95), (88, 892, 89), (101, 879, 68), (117, 871, 42)], u))
    lower = vec(*curve([(78, 912, 95), (92, 905, 78), (107, 914, 69), (105, 899, 68), (117, 871, 42)], u))
    p = upper+(lower-upper)*v[..., None]
    p += vec(8, -4, 10) + vec(1, 0, 1)*(4*np.sin(np.pi*v)*np.sin(np.pi*u))[..., None]
    surface("Clip", "Gold", p, head=True)
    for rail in [p[0], p[5], p[-1]]:
        tube("Clip", "Gilt", rail[::2], head=True, radius=1.6, steps=1)


def hair():
    crown()
    fringe()
    bob("Indigo", False)
    bob("Short", True)
    clip()
