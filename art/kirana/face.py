"""Kirana's head in the enlarged elevation. Sculpt and decals share one surface."""
import numpy as np
from mesh import TAU, curve, section, smooth, bell, vec, grid, surface, tube

# Y, half-width, front, back, bridge. Close-spaced rings around the vermilion
# and subnasale retain the two lip rolls in the profile silhouette.
CRANIUM = [
    (799, 1, -5, -8, 0), (805, 39, 38, -53, 0), (827, 66, 74, -84, 0),
    (859, 80, 94, -102, 0), (896, 83, 102, -109, 0), (919, 83, 101, -110, 0),
    (934, 83, 99, -108, 0), (946, 83, 96, -105, 1), (956, 81, 95, -103, 3),
    (964, 79, 95, -100, 6), (971, 77, 95, -95, 11), (977, 75, 95, -90, 18),
    (981, 73, 95, -87, 21), (985, 72, 95, -83, 18), (990, 70, 95, -77, 11),
    (994, 68, 95, -71, 10), (998, 66, 96, -62, 8), (1003, 63, 97, -55, 6),
    (1006, 61, 99, -50, 2), (1009, 59, 99, -45, 1), (1012, 57, 97, -40, 1),
    (1015, 55, 96, -34, 2), (1019, 52, 94, -27, 1), (1023, 48, 92, -19, 0),
    (1027, 43, 91, -11, 0), (1031, 38, 90, 0, 0), (1036, 31, 89, 11, 0),
    (1041, 24, 88, 25, 0), (1046, 15, 85, 43, 0), (1049, 7, 81, 64, 0),
    (1050, .5, 74, 73, 0)]


def jaw(y, w):
    # The cheek flows into the mandibular angle before tapering to the chin.
    return w*(1-.085*bell((y-988)/27)-.035*smooth(1027, 1050, y))


def depth(x, y, w, front, back, nose):
    w = jaw(y, w)
    a = abs(x)
    power = 2.58 + .47*bell((y-947)/21) - .61*bell((y-1013)/31)
    front += 1.1*smooth(1018, 1043, y)
    z = (front+back+(front-back)*np.sqrt(np.maximum(0, 1-(a/w)**power)))*.5
    z += nose*bell(x/(7+4*bell((y-987)/7)))
    z -= 7.3*bell((a-44)/25)*bell((y-945)/16)
    z -= 4*bell((a-67)/14)*bell((y-912)/19)
    z += 1.8*bell((a-46)/20)*bell((y-970)/11)
    z -= 3.8*bell((a-26)/20)*bell((y-1010)/26)
    d = y-1013+.9*bell((a-6)/5)
    z += bell(x/13)*(3.9*bell((d+3)/3.6)+3.1*bell((d-4)/3.3)-1.2*bell(d/1.5))
    return z


def front_z(x, y):
    return depth(x, y, *section(CRANIUM, y))


def features(pos):
    x, y, z = np.moveaxis(pos, -1, 0)
    a = abs(x)
    nose = bell(x/12)*bell((y-979)/11)*smooth(49, 80, z)
    lip = bell((x/30)**3)*bell((y-1013)/11)*smooth(49, 76, z)
    grin = smooth(2, 18, a)*bell((a-18)/14)*lip
    return dict(Cheeks=vec(.042*x*bell((y-983)/28)*smooth(26, 56, a), 0, 0),
                Nose=vec(.18*x*nose, 2*nose, 4.2*nose),
                Mouth=vec(.21*x*lip, .28*(y-1013)*lip, 0),
                Relax=vec(-2.8*np.sign(x)*grin, 4.9*grin, 1.2*grin))


def face():
    u, v = grid(144, 104)
    y, w, front, back, nose = curve(CRANIUM, v)
    theta = TAU*(u-.5)
    x = jaw(y, w)*np.sin(theta)
    z = np.where(np.cos(theta) >= 0, depth(x, y, w, front, back, nose),
                 .5*(front+back+(front-back)*np.cos(theta)))
    run = np.maximum(0, 78-z)
    y -= .135*run*bell((y-1047)/31)/(1+(run/148)**2)
    p = vec(x, y, z)
    shapes = features(p)
    shapes.update(JawWidth=vec(.079*x*bell((y-1015)/31)*smooth(80, 26, z), 0, 0),
                  Chin=vec(.084*x*bell((y-1044)/22), 7.1*smooth(1019, 1052, y), 0))
    # Model the relaxed mouth first. A zero Relax weight gives a smile.
    surface("Face", "Skin", p-shapes["Relax"], shapes=shapes, uv=vec(x, y), head=True, ring=True)
    for s in [-1, 1]:
        eyes(s)
        mouth(s)
        ear(s)
    mark(1, "Ink", [(56.8, 960, .1), (58, 960, 2.1), (59.2, 960, .1)])


def eye_shapes(x, y):
    a, s = abs(x), np.sign(x)
    shifts = {"EyeSize": (s*(a-43)*.114, (y-946)*.19),
              "EyeGap": (s*3.4, y*0), "EyeTilt": (x*0, -.158*(a-42)),
              "Surprise": (x*0, .42*(y-946))}
    return {k: vec(dx, dy, front_z(x+dx, y+dy)-front_z(x, y)) for k, (dx, dy) in shifts.items()}


def mark(s, mat, path, mode="", lift=1.15):
    u, v = grid(28, 2)
    a, y, width = curve(path, u)
    y += (v-.5)*np.maximum(width, .06)
    x = a*s
    p = vec(x, y, front_z(x, y)+lift)
    shifts = features(p)
    if mode == "brow":
        dy = -6.6-.082*(40-a)
        shifts = dict(Brow=vec(0, dy, front_z(x, y+dy)-front_z(x, y)),
                      Surprise=vec(0, -7, front_z(x, y-7)-front_z(x, y)))
    elif mode == "lid":
        shifts = eye_shapes(x, y)
    surface("Features", mat, p, shapes=shifts, flip=s < 0, head=True)


def eyes(s):
    def lid(u):
        arch = np.maximum(np.sin(np.pi*u), 0)**.74
        mid = 951.6-10.5*u
        return s*(21+46*u), mid-7.7*arch, mid+8.75*arch, mid+5.7*arch

    def eye(mat, u, v, x, y, shut, lift, puff=0., iris=False):
        p = vec(x, y, front_z(x, y)+lift+puff)
        shapes = eye_shapes(x, y)
        shapes["Blink"] = vec(0, shut-y, front_z(x, shut)-front_z(x, y)-puff)
        uv = vec((x-s*41)/10.05, (945.4-y)/10.4) if iris else None
        surface("Eyes", mat, p, shapes=shapes, uv=uv, flip=s < 0, head=True)

    u, v = grid(40, 12)
    x, hi, lo, shut = lid(u)
    bulge = (2.87*np.sin(np.pi*u)+2.25*bell((u-.33)/.22))*np.sin(np.pi*v)
    eye("Iris", u, v, x, hi+(lo-hi)*v, shut, .91+1.15*np.sin(np.pi*u), bulge, True)
    u, v = grid(40, 3)
    x, hi, lo, shut = lid(u)
    for lower in (True, False):
        w = .47+1.1*u if lower else .66+7.4*u**.86+1.26*np.sin(np.pi*u)
        d = (v-.63)*w
        eye("Umber" if lower else "Ink", u, v, x, (lo if lower else hi)+d, shut+d,
            2.62+1.34*np.sin(np.pi*u))
    u, v = grid(9, 1)
    for t, reach, rise, width in [(1, 7, -6, 8), (.94, 8, -10, 3.7), (.86, 6, -8, 2.8),
                                  (.77, 4, -8, 2.1), (.96, 5, 4, 1.9), (.89, 4, 4, 1.6),
                                  (.83, 3, 4, 1.25), (.76, 2, 4, 1.1), (.68, 1, 3, .92)]:
        x, hi, lo, shut = lid(t)
        d = rise*u**1.46 + (v-.38)*width*(1-u)
        eye("Ink", u, v, x+s*reach*u, (lo if rise > 0 else hi)+d, shut+d, 3.2)
    mark(s, "Brow", [(15, 934, 0), (22, 930, 4.3), (39, 923, 4.4),
                     (55, 922, 3.3), (68, 925, 0)], "brow")
    mark(s, "Umber", [(21, 944, 0), (33, 936, 1.1), (49, 932, 1.02), (64, 932, 0)], "lid")
    mark(s, "Blush", [(31, 959, 0), (40, 960, .55), (54, 957, 0)], "lid")
    mark(s, "Blush", [(2, 994, 0), (4, 993.4, 1.08), (6, 992.4, 0)], lift=.55)


def mouth(s):
    u, v = grid(27, 8)
    x = s*18*u
    taper = 1-u**1.85
    for i, mat in enumerate(["Rouge", "Coral", "Mouth"]):
        width = [-(2.1+.85*bell((u-.3)/.17))*v*taper, 4.3*v*taper, (v-.5)*1.45*(1-u**4)][i]
        y = 1012-.6*bell((abs(x)-6)/5)+width
        z = front_z(x, y)+(.88 if i==2 else .42)+.46*bell((abs(x)-8)/8)
        p = vec(x, y, z)
        shifts = features(p)
        shifts["Surprise"] = vec(-.25*x, [-1, 1, 2*v-1][i]*6.4*np.sqrt(taper), 2.9+1.6*u*u)
        surface("Features", mat, p-shifts["Relax"], shapes=shifts, uv=vec(u*s, v),
                flip=(s < 0) != (i == 0), head=True)


def ear(s):
    u, v = grid(40, 15)
    t = TAU*u
    # Continue the helix into the lobe in one skin surface.
    lobe = smooth(.36, 1., v*np.sin(t))
    offset = 7*bell((v-.79)/.20) - 4*bell(v/.42)
    x = 86+offset+5*v*np.cos(t)-6*v*np.sin(t)-11*lobe
    p = vec(s*x, 960+26*v*np.sin(t)+5*lobe, -13-18*v*np.cos(t)+6*v*np.sin(t))
    surface("Ears", "Ear", p, uv=vec(u, v), head=True, flip=s < 0, ring=True)
    for mat, path in [
        ("Umber", [(98, 939, -10, .2), (97, 943, -20, .7), (95, 954, -26, .6),
                   (90, 969, -19, .45), (87, 975, -9, .2)]),
        ("Skin", [(92, 951, -3, .3), (94, 950, -12, 2.5), (94, 955, -18, 2.7),
                  (90, 965, -12, 2.1), (88, 971, -5, .4)]),
        ("Blush", [(90, 955, -7, .3), (91, 956, -13, .9), (90, 962, -11, .8),
                   (88, 968, -7, .15)])]:
        tube("Ears", mat, [(s*x, y, z, r) for x, y, z, r in path], head=True)
    # The post sits on the lobe. A small link brings the pendant inwards
    # so it remains visible between the cheek and the long forelocks.
    tube("Drop", "Gold", [(s*80, 980, -6, 1.2), (s*79, 986, -6, 1.6),
                          (s*71, 989, -6, 1.1), (s*69, 994, -6, 1.1)], head=True)
    for style in ["Drop", "Stud"]:
        if style == "Drop":
            rows = [(988, .6), (991, 1.65), (995, 1.1), (997, 1.8), (1000, 1.35),
                    (1013, 5), (1019, 5.1), (1023, 3.6), (1025, .2)]
        else:
            rows = [(979, .6), (981, 3.2), (985, 3.5), (988, 1.3), (990, .25)]
        u, v = grid(16, len(rows)*2)
        y, r = curve(rows, v)
        x = 69 if style == "Drop" else 78-5*smooth(980, 996, y)
        z = -6 if style == "Drop" else -8
        p = vec(s*x+r*np.sin(TAU*u), y, z+r*np.cos(TAU*u))
        surface(style, "Pendant" if style == "Drop" else "Gold", p, ring=True, head=True)
