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
    # The upper layers pass behind the helix. The teal underlayer falls
    # closer to the ear, so that the two layers separate below the lobe.
    if part in ("Indigo", "Short"):
        sweep = smooth(884, 956, y)*smooth(-94, -4, z)
        p[..., 2] -= (17 if mat == "Lagoon" else 45)*sweep
        p[..., 1] -= 8*bell((z+17)/31)*bell((y-938)/24)
    # Bring the front roots down from the part towards the brow.
    p[..., 1] += 12*smooth(22, 107, z)*smooth(865, 786, y)
    p[..., 1] += 4*smooth(818, 780, y)
    p[..., 0] *= 1-(.047+s*.026)*bell((y-842)/58)
    p[..., 2] *= 1-.052*bell((y-842)/49)
    if s > 0:
        # Keep the temple flat beneath the pin.
        tuck = smooth(51, 106, p[..., 0])*smooth(-49, 58, p[..., 2])
        p[..., 0] -= 19*tuck*bell((y-903)/51)
    if part in ("Wave", "Split"):
        # Keep the outer lashes clear of the loose temple hair.
        p[..., 0] += 3.5*smooth(50, 72, p[..., 0])*bell((y-939)/18)
    p[..., 0] *= s
    surface(part, mat, p, head=True, flip=s < 0, ring=True)


def crown():
    u, v = grid(48, 28)
    y, w, d, z = curve([(793, 4, 6, -9), (811, 52, 63, -12), (838, 79, 99, -12),
                        (890, 97, 115, -13), (940, 100, 114, -17),
                        (988, 88, 98, -24), (1013, 57, 55, -35), (1025, 32, 40, -29)], v)
    t = TAU*(u-.5)
    # Push the inner cap behind the ears as the section reaches the nape.
    k = smooth(907, 938, y)
    z = z+d*np.cos(t)
    z = z-(np.maximum(0, z+40))*k
    y = np.minimum(y, 870+5*np.exp(-((w*np.sin(t)-13)/10)**2)+np.maximum(0, .85-np.cos(t))*86)
    surface("Crown", "Roots", vec(w*np.sin(t)*(.99-.26*k), y, z), head=True, ring=True)
    for i in range(-3, 4):
        lock("Crown", 1, [(14+9*i, 843, 93, 7, 4, 0), (14+7*i, 860, 102, 5, 4, 0),
                          (14+4*i, 876-abs(i)*1.4, 101, .1, .1, 0)], "Roots", 8, 3)


def fringe():
    # The long wave has a convex leading edge and separates into fine tips.
    lock("Wave", 1, [(13, 812, 77, 3, 3, 0), (3, 811, 106, 16, 8, 0),
                     (-17, 850, 126, 21, 12, 0), (-20, 894, 131, 19, 10, 0),
                     (-12, 931, 125, 11, 6, 0), (2, 955, 116, 5, 3, 0),
                     (20, 968, 109, .1, .1, 0)])
    for dx, dy in [(-16, -3), (10, -2), (-5, 1)]:
        lock("Wave", 1, [(6, 823, 113, 1, 1, 0), (-13+dx, 864, 136, 3, 2, 0),
                         (-13+dx, 910, 135, 2.5, 2, 0), (-5+dx, 942, 124, 1.5, 1, 0),
                         (16+dx, 967+dy, 111, .1, .1, 0)], n=10)
    lock("Wave", 1, [(2, 819, 102, 4, 3, 0), (-22, 845, 124, 11, 6, 0),
                     (-32, 893, 125, 11, 8, 0), (-25, 938, 120, 6, 4, 0),
                     (-4, 965, 110, .1, .1, 0)], n=12)
    lock("Wave", 1, [(12, 817, 94, 2, 2, 0), (-1, 842, 129, 2, 1, 0),
                     (-2, 901, 129, 1.6, 1, 0), (5, 935, 122, 1, .7, 0),
                     (19, 955, 102, .1, .1, 0)], n=8)
    lock("Wave", 1, [(-15, 821, 106, 2, 1, 0), (-31, 849, 128, 5, 4, 17),
                     (-34, 899, 135, 3, 2, 21), (-23, 939, 127, 1.5, 1, 24),
                     (-2, 962, 110, .1, .1, 28)], n=10)
    for part in ["Wave", "Split"]:
        for s in [-1, 1]:
            wide = s < 0 and part == "Wave"
            root = 12*s if part == "Wave" else 0
            lift = 8 if wide else 0
            # The left sweep crosses the forehead. The opposite one tucks
            # behind the comb, leaving its lower edge clear of the ear.
            lock(part, s, [(root, 856, 69, 4, 3, 0), (root+8, 814, 94, 14, 8, 12),
                           (35, 845, 110, 17, 13, 24), (53, 891, 100, 17, 10, 30),
                           (71, 916, 69, 15, 11, 43), (98, 946, 41, 9, 8, 58),
                           (123+lift, 968+lift, 1, .1, .1, 78)])
            lock(part, s, [(35, 851, 110, 2, 2, 23), (43, 891, 115, 4, 3, 29),
                           (46, 922, 103, 2, 1, 33), (40, 939, 93, .1, .1, 36)], n=10)
            lock(part, s, [(root, 829, 53, 7, 4, 8), (root+14, 803-lift, 78, 16, 10, 14),
                           (49, 825-lift, 99, 22, 14, 32), (72, 872, 86, 21, 13, 46),
                           (86, 906, 49, 17, 11, 60), (97, 926, 18, 12, 6, 72),
                           (106, 932, -11, .1, .1, 87)])
            if wide:
                lock(part, s, [(-12, 818, 67, 4, 4, 0), (2, 798, 91, 15, 10, 6),
                               (25, 819, 117, 18, 12, 13), (43, 864, 122, 18, 11, 25),
                               (68, 898, 85, 15, 10, 38), (98, 940, 48, 14, 8, 52),
                               (133, 978, -5, .1, .1, 73)])
                lock(part, s, [(28, 849, 117, 3, 2, 20), (38, 885, 122, 5, 4, 22),
                               (44, 915, 115, 2, 1, 31), (42, 938, 93, .1, .1, 39)], n=10)
                lock(part, s, [(-12, 810, 64, 4, 3, 0), (23, 791, 90, 8, 6, 12),
                               (68, 843, 102, 10, 6, 38), (100, 905, 75, 7, 4, 57),
                               (123, 928, 46, 4, 2, 66), (141, 937, 6, .1, .1, 82)], n=10)
                lock(part, s, [(33, 841, 107, 3, 2, 16), (55, 869, 117, 5, 3, 37),
                               (84, 894, 99, 4, 3, 56), (118, 926, 54, 2, 1, 69),
                               (143, 932, 17, .1, .1, 74)], n=10)
            lock(part, s, [(55, 878, 79, 8, 5, 39), (73, 905, 78, 14, 9, 49),
                           (79, 920, 55, 11, 6, 59), (86, 931, 35, 6, 4, 69),
                           (90, 940, 25, .1, .1, 81)], n=12)
            # Forelocks pass in front of the ear and turn in below the jaw.
            for k in (0, 1):
                reach = 1099-28*k+s*(6*k-4)
                z = 44-16*k-7*s
                lock(part, s, [(73+8*k, 903, 53-18*k, 6, 5, 53),
                               (81+k*10, 947, z+4, 12-k*3, 8, 65),
                               (88+k*10, 993, z, 9-k*4, 7-k*3, 73),
                               (83+k*9, 1038-k*6, z+3, 7-k*3, 5-k*3, 69),
                               (72+k*10, reach-17, z+15, 3-k, 2, 56),
                               (56+k*12, reach, z+27, .1, .1, 49)], "Side", 12)
            lock(part, s, [(73, 915, 70, 5, 3, 48), (75, 944, 60, 5.5, 4, 54),
                           (66+s*3, 977, 57, 2, 1.5, 59),
                           (50+s*7, 995-s*3, 72, .1, .1, 55)], n=10)


def bob(part, short):
    for s in (-1, 1):
        # The part sits off centre. Loft clumps over an elliptical section
        # and fan out around the occiput. Keep a window for the ear.
        lock(part, s, [(s*12, 838, 43, 3, 2, 0), (s*12+12, 797+s*5, 57, 14, 9, 26),
                       (55, 813, 60, 26, 16, 51), (78, 857, 55, 24, 15, 58),
                       (89, 900, 34, 24, 15, 71), (92, 931, -9, 17, 8, 93),
                       (94, 939, -54, .1, .1, 120)])
        for i in range(7):
            a = 79+16*i
            end = [932, 952, 973, 966, 983, 992, 966][i]+s*[1, 4, -5, 9, -5, 3, -9][i]
            path = []
            for h, rx, rz, angle, w, d in [
                    (805, 2, 4, a, 5, 3), (795+3*s-1.6*i, 33, 39, a-10, 13, 8),
                    (820, 71, 84, a-9, 22, 12), (858, 94, 115, a-6, 23, 11),
                    (902, 106, 130, a, 25, 13),
                    (end-23, 111, 134, a+6, 12, 7),
                    (end, 118, 141, a+15+s*4, .12, .1)]:
                t = np.radians(angle)
                root = max(0, 1-rx/80)
                path.append((np.sin(t)*rx+s*12*root, h, np.cos(t)*rz-6+root*60,
                             w, d, angle))
            lock(part, s, path)
        # Swept temple layers tucked behind the comb.
        off = 4*s
        lock(part, s, [(s*12, 816, 48, 3, 3, 14), (s*12+17, 794+off, 69, 12, 8, 23),
                       (60, 822+off, 85, 17, 11, 44), (86, 865, 70, 17, 10, 56),
                       (102, 909, 33, 13, 8, 71), (109, 931, -6, 9, 6, 92),
                       (113, 924, -56, .1, .1, 112)])
        lock(part, s, [(s*12, 802, 58, 2, 2, 26), (s*12+20, 794+off, 67, 4, 3, 28),
                       (60, 816+off, 82, 5, 3, 44), (92, 859, 73, 4, 2, 54),
                       (105, 903, 39, 2, 1, 69), (115, 929, 0, .1, .1, 92)], n=8)
        # A long overlying sweep carries the highlight past the ear.
        lock(part, s, [(s*11, 813, 54, 4, 3, 25), (s*11+23, 791+off, 60, 13, 9, 39),
                       (70, 825, 52, 23, 12, 59), (98, 867, 25, 27, 14, 77),
                       (115, 913, -10, 24, 13, 91), (124, 942, -47, 17, 10, 111),
                       (115, 946, -113, .1, .1, 134)])
        lock(part, s, [(s*11, 807, 50, 3, 2, 27), (42, 797+off, 42, 9, 5, 57),
                       (83, 831, 17, 15, 10, 71), (107, 871, -16, 23, 11, 86),
                       (118, 915, -48, 20, 13, 102), (118, 950, -87, 13, 10, 125),
                       (88, 957, -131, .1, .1, 151)])
        # Separate the perimeter from the solid bob with a loop of flyaway hair.
        if s < 0:
            lock(part, s, [(-8, 797, 56, 1, 1, 4), (38, 794, 81, 3, 2, 27),
                           (95, 835, 81, 3, 2, 44), (136, 891, 47, 2.6, 1.5, 64),
                           (146, 933, 8, 2, 1, 79), (126, 965, -13, .1, .1, 84)], n=10)
            lock(part, s, [(44, 812, 65, 4, 4, 23), (85, 844, 73, 10, 7, 46),
                           (106, 888, 70, 10, 7, 56), (125, 917, 29, 7, 5, 62),
                           (139, 963, -23, 1.5, .95, 84), (134, 1002, -48, .1, .1, 96)], n=10)
        lock(part, s, [(91, 871, 48, 5, 3, 62), (110, 914, 23, 9, 5, 78),
                       (124-off, 947, -36, 4, 3, 94), (130-off, 980, -52, 2, 1, 101),
                       (113-off, 1011-off, -29, .15, .12, 110)], n=10)
        lock(part, s, [(93, 900, 12, 4, 3, 82), (117, 934, -19, 8, 6, 96),
                       (125, 974, -45, 7, 4, 109), (120, 1014, -43, 3, 2, 103),
                       (112, 1035+off, -24, .1, .1, 107)], n=10)
        # Teal underlayer. Tips alternate between curling in towards the
        # nape and sweeping outward. The centre blades overlap in a V.
        for i in range(8):
            a = 105+10.5*i
            end = (1023 if short else 1053) + [-8, -16, -5, 4, -10, -8, -15, 3][i]+7*np.sin(i*4+s)
            turn = [-11, -7, 15, -12, 22, 19, 23, -5][i]
            path = []
            for h, r, angle, w, d in [(890, 86, a, 13, 8), (940, 101, a, 18, 10),
                                      (end-58, 102, a-4, 15, 9), (end-24, 86, a+2, 8, 5),
                                      (end, 71+9*np.sin(i+s), a+turn, .15, .1)]:
                t = np.radians(angle)
                path.append((np.sin(t)*r, h, np.cos(t)*r-11, w, d, angle))
            lock(part, s, path, "Lagoon", 12, 4)
        # Stagger the outer hem to reveal the coloured underlayer.
        for i in range(7):
            a = 111+i*11.5
            end = (991 if short else 1020)+[0, 9, -13, 5, -3, 8, -9][i]+s*[6, -8, 6, -7, 1, 8, -4][i]
            path = []
            for h, r, angle, w, d in [(848, 81, a-13, 8, 6), (898, 109, a-8, 19, 11),
                                      (940, 118, a-5, 19, 11), (end-33, 111, a, 13, 7),
                                      (end, 99+6*np.sin(i+s), a+17-3*s, .1, .1)]:
                t = np.radians(angle)
                path.append((np.sin(t)*r, h, np.cos(t)*r-9, w, d, angle))
            lock(part, s, path, "Side" if i%3 else "Navy", 12)
        # Pointed layers visible against the dark bob from the back.
        delta = 24 if short else 0
        lock(part, s, [(64, 907, -81, 11, 6, 142), (57, 953, -119, 17, 9, 154),
                       (39, 994-delta, -126, 12, 6, 164), (18, 1016-delta, -121, 6, 4, 170),
                       (-7, 1031-delta+s*5, -120, .1, .1, 181)], "Lagoon", 12)
        lock(part, s, [(83, 917, -49, 6, 4, 125), (95, 947, -46, 11, 7, 117),
                       (87, 984-delta, -40, 9, 5, 110), (74, 1016-delta, -38, 6, 4, 105),
                       (62, 1041-delta, -22, .1, .1, 98)], "Lagoon", 12)
        lock(part, s, [(40, 797, 20, 5, 4, 77), (79, 842, -30, 18, 9, 92),
                       (96, 893, -64, 23, 12, 116), (90, 934, -97, 16, 8, 135),
                       (73, 955, -123, 8, 5, 150), (48, 955+s*6, -146, .1, .1, 165)])
        lock(part, s, [(s*12, 794, 41, 5, 4, 146), (s*7+19, 786+off, -14, 14, 8, 151),
                       (43, 819, -81, 19, 11, 151), (47, 885, -128, 24, 13, 161),
                       (36, 933, -141, 20, 10, 171), (14, 967+off, -144, 9, 6, 178),
                       (-14, 981+off, -136, .1, .1, 192)])
        lock(part, s, [(103, 922, -21, 7, 4, 102), (109, 953, -39, 11, 7, 111),
                       (110, 982-delta*.5, -48, 10, 5, 115), (101, 1009-delta, -41, 6, 3, 117),
                       (83, 1026-delta, -20, .1, .1, 111)], "Lagoon", 10)
        for k in range(3):
            x = 114-9*k+3*s
            end = 1013+9*k+5*s-(20 if short else 0)
            z = -57-18*k
            lock(part, s, [(95, 887, -8, 7, 5, 93), (x-4, 927, z, 12, 7, 108),
                           (x+4, end-40, z-10, 8, 5, 112), (x-3, end-17, z-2, 4, 2, 104),
                           (x-19, end, z+22, .11, .11, 96)], "Side", 12)


def clip():
    # Concave lower rim and three raised facets on the wearer's left.
    u, v = grid(28, 12)
    upper = vec(*curve([(85, 912, 59), (96, 885, 43), (105, 870, 25), (116, 867, -8)], u))
    lower = vec(*curve([(85, 912, 59), (99, 903, 42), (110, 912, 16),
                        (108, 893, 20), (116, 867, -8)], u))
    p = upper+(lower-upper)*v[..., None]
    p += vec(1, 0, .48)*(4*np.sin(np.pi*v)*np.sin(np.pi*u))[..., None]
    surface("Clip", "Filigree", p, head=True)
    for rail in [p[0], p[-1]]:
        tube("Clip", "Gilt", rail[::2], head=True, radius=.85, steps=1)


def hair():
    crown()
    fringe()
    bob("Indigo", False)
    bob("Short", True)
    clip()
