"""Tailored panels, trim, compass badges, sash, tassel and lace-up boots."""
import numpy as np
from mesh import TAU, curve, section, smooth, bell, vec, grid, surface, tube, norm
from body import torso, shoulders, waist, hips, leg, loft


def badge(part, center, radius, facing, bind, morph, jewel=False):
    """Raised bezel with a faceted eight-point wind rose."""
    n = norm(np.array(facing, float))
    e = norm(np.cross([0, 1, 0], n))
    f = np.cross(n, e)

    def point(x, y, z):
        return np.array(center)+radius*(vec(x, y, z) @ np.stack([e, f, n]))

    for mat, rims in [("Enamel" if jewel else "Bronze", [(1, -.32), (1, .05), (.8, .1), (.01, .1)]),
                      ("Binding" if jewel else "Gold", [(.95, -.13), (1.05, 0), (.99, .22), (.84, .25), (.79, .13)])]:
        u, v = grid(32, 7)
        r, z = curve(rims, v)
        p = point(r*np.sin(TAU*u), r*np.cos(TAU*u), z)
        surface(part, mat, p, bind, morph(p), ring=True)
    for i in range(8):
        a = i*TAU/8
        r = 1.29 if i%2 == 0 else .78
        if jewel and i%2 == 0:
            end = point(np.sin(a)*1.25, np.cos(a)*1.25, .24)
            tube(part, "Binding", [point(0, 0, .35), end], bind, .42, steps=1, shapes=morph)
        for s in [-1, 1]:
            u, v = grid(1, 1)
            length = r*v
            w = s*u*(1-v)*.16+.001
            p = point(length*np.sin(a)+w*np.cos(a), length*np.cos(a)-w*np.sin(a),
                      .39-.19*v-.20*u*(1-v))
            surface(part, "Gilt" if s > 0 else "Gold", p, bind, morph(p), flip=s < 0)


TOP = [(107, 17.5, 7, -32), (111, 17, 7, -31), (119, 18, 8, -32),
       (123, 24, 14, -33), (127, 31, 20, -36), (134, 32, 26, -37),
       (143, 33, 32, -36), (151, 39, 43, -35), (160, 43, 52, -33),
       (169, 45, 56, -34), (177, 45, 55, -35), (184, 43, 55, -35),
       (191, 40, 48, -34), (198, 38, 39, -33), (211, 36, 33, -32),
       (225, 35.6, 32, -33), (229, 35.6, 32, -33)]


def tailored(p):
    return shoulders(p) | waist(p)


def blouse(part):
    compass = part == "Compass"
    hem = 225 if compass else 248

    def shell(t, y, bias=0):
        w, front, back = section(TOP, y)
        drape = bell((y-175)/17)
        x = (w+bias)*np.sin(t)
        f = np.cos(t)
        z = (front+back)/2 + ((front-back)/2+bias)*f
        z += smooth(.01, .64, f)*drape*(3.4*bell((abs(x)-22)/15)-2.2*bell(x/6))
        z += smooth(.2, .76, f)*.91*np.sin(y*.68+abs(x)*.27)*bell((y-196)/10)
        z -= smooth(.2, .78, -f)*.91*np.sin(y*.38-abs(x)*.21)*bell((y-207)/15)
        # Higher at the nape, lower at the collar opening.
        if compass:
            x *= 1-.08*smooth(123, 108, y)
            y = y+(.98+2.46*f+1.36*f*f)*smooth(127, 107, y)
        # Raise the binding over the shoulder bridge. This gives the armhole
        # a curved edge in profile, with skin below and fabric above it.
        y = y-4.3*bell((y-130)/10)*bell(f/.49)
        return vec(x, y, z)

    def seam(y):
        return 1.20-.58*smooth(168, 205, y)+.39*bell((y-146)/14)

    def panel(mat, t, y, lift=0, flip=False, uv=None):
        p = shell(t, y, lift)
        surface(part, mat, p, torso, tailored(p), flip=flip, uv=uv)

    def opening(y):
        return (3.3-2.2*smooth(107, 116, y)-1.1*smooth(116, 119, y))/section(TOP, y)[0]

    if compass:
        u, v = grid(32, 70)
        y = 107+(hem-107)*v
        for s in (-1, 1):
            panel("Porcelain", s*(opening(y)*(1-u)+np.pi*u), y, flip=s < 0)
    else:
        u, v = grid(64, 70)
        panel("Porcelain", TAU*(u-.5), 123+(hem-123)*v)
    # Bind the sleeveless opening along the crest of the deltoid.
    u, v = grid(4, 44)
    for s in [-1, 1]:
        t = s*(.92+1.31*v)
        y = 129+24*(2*v-1)**2
        panel("Glove", t, y+4*u, 1.15, s > 0)
        panel("Gold", t, y+1.17*u, 1.67, s > 0)
    for s in [-1, 1]:
        u, v = grid(20, 30)
        y = 150+(hem-150)*v
        edge = seam(y)
        far = np.pi-.48-.53*bell((y-144)/24)
        panel("Glove", s*(edge+(far-edge)*u), y, .59, s < 0)
        u, v = grid(3, 36)
        y = 150+(hem-150)*v
        for t in [seam(y), np.pi-.48-.53*bell((y-144)/24)]:
            panel("Gold", s*(t+.044*(u-.5)), y, 1., s < 0)
        panel("Stitch", s*(.69-.15*smooth(172, 202, y)+.021*u), y, .46, s < 0)
        # Shoulder binding and trapezoid from neck to the outer armhole.
        u, v = grid(3, 18)
        y = 120+30*v
        for a in [.37+.72*v, np.pi-.46-.48*v, 1.24+.23*v, np.pi-1.24-.23*v]:
            panel("Gold", s*(a+.056*u), y, 1.29, s < 0)
        panel("Gold", s*(np.pi-.017*u), 111+v*(hem-111), 1.29, s > 0)
        panel("Stitch", s*(np.pi-.34-.16*v+.022*u), 125+v*(hem-125), 1.21, s < 0)
        # Central zipper rails and contrasting teeth.
        u, v = grid(4, 55)
        y = 118+(hem-118)*v if compass else 123+(hem-123)*v
        w = section(TOP, y)[0]
        gap = opening(y)*w if compass else 0
        panel("Bronze", s*(gap+2.43*u)/w, y, .83, s < 0)
        panel("Gold", s*(gap+1.72+.72*u)/w, y, 1.15, s < 0)
        panel("Zip", s*(gap+1.3*u)/w, y, 1.22, s < 0, vec(u, y))
    u, v = grid(64, 3)
    for mat, start, length in [("Gold", hem-1.6, 1.6), ("Gilt", hem-2.1, .55)]:
        panel(mat, TAU*(u-.5), start+v*length, 1.36)
    if not compass:
        panel("Glove", TAU*(u-.5), 123+v*2.6, 1.36)
        panel("Gold", TAU*(u-.5), 125.7+v*1.1, 1.36)
        return

    # Two bands continue down the edges of the V towards the zipper.
    # Join the mitres on the same curve as the opening of the blouse.
    for s in (-1, 1):
        for mat, start, width, bias in [("Glove", 0, 2.57, 1.2), ("Binding", 2.57, 1.62, 1.22)]:
            u, v = grid(32, 3)
            trim = start+v*width
            y = 107+trim
            corner = opening(y)+trim/section(TOP, y)[0]
            panel(mat, s*(corner*(1-u)+np.pi*u), y, bias, s < 0)
            u, v = grid(4, 18)
            trim = start+u*width
            y = 107+trim+(15-trim)*v
            taper = 1-.35*smooth(116, 122, y)
            panel(mat, s*(opening(y)+taper*trim/section(TOP, y)[0]), y, bias, s < 0)
    badge(part, (0, 138, 30.3), 7.45, [0, -.51, 1], torso, tailored, True)
    # Closed slider and pull tab anchored to the front seam.
    tube(part, "Gold", [(0, 117, 6.9), (0, 117, 9.5), (0, 119.5, 10.1)],
         torso, 1.18, shapes=tailored, axis=(1, 0, 0))
    tube(part, "Binding", [(-.9, 117, 9.4), (-1.6, 123, 14.8), (0, 124.3, 16.4),
                            (1.6, 123, 14.8), (.9, 117, 9.4), (-.9, 117, 9.4)],
         torso, .74, shapes=tailored)
    tube(part, "Gold", [(0, 124, 15.9), (0, 128, 22.4), (0, 132, 28.1)],
         torso, .41, shapes=tailored)


SKIRT = [(257, 47, 31, -2), (264, 51, 33, -2), (278, 56, 37, -3),
         (292, 62, 42, -3), (311, 69, 47, -4), (333, 74, 52, -5),
         (351, 77, 54, -5), (371, 79, 54, -4), (389, 81, 55, -4)]


def skirt_shapes(p):
    x, y, z = np.moveaxis(p, -1, 0)
    return waist(p) | hips(p) | {"Stride": vec(.044*x*smooth(318, 386, y), 0, .32*z*smooth(312, 387, y))}


def skirt(part):
    wrap = part == "Tide"

    def shell(t, y, bias):
        w, r, center = section(SKIRT, y)
        f = np.cos(t)
        x = np.sin(t)*w
        folds = 1.3*bell((y-301)/27)*np.sin(.37*y+.185*x)
        folds += 1.08*bell((y-323)/40)*np.sin(.18*y+.12*x)
        bias = bias+folds*smooth(.15, .62, f)+1.7*bell((y-296)/16)*np.sin(7*t)
        return vec((w+bias)*np.sin(t), y, center+(r+bias)*f)

    def cloth(mat, t, y, bias=.0, flip=False):
        p = shell(t, y, bias)
        surface(part, mat, p, "Hips", skirt_shapes(p), flip=flip)

    def bottom(t):
        if wrap:
            return 376-12*np.sin(t)-6*np.cos(t)+14*bell((t-1.04)/.34)-6*smooth(5.82, 6.96, t)+5*bell((t-5.6)/.75)
        return 358+1.9*np.cos(3*t)

    def left(v):
        return .84+.072*v if wrap else 0*v

    def right(v):
        return TAU+.86-.46*v**1.2 if wrap else 0*v+TAU

    u, v = grid(84, 32)
    t = left(v)+(right(v)-left(v))*u
    y = 273+(bottom(t)-273)*v
    cloth("WrapCloth", t, y)
    u, v = grid(3, 44)
    for edge in [left(v), right(v)]:
        t = edge+(u-.5)*.035
        cloth("Gold", t, 273+(bottom(t)-273)*v, .83)
    for i in range(5 if wrap else 2):
        u, v = grid(144, 2)
        near = (1.9+5.3*i)/(bottom(right(np.array(1.)))-273)
        t = left(1-near)+(right(1-near)-left(1-near))*u
        wave = (np.sin(6*t+.72*i)*4.7+np.sin(13*t-.67*i)*2.2)*(1-np.exp(-i))
        h = bottom(t)-2.4-5.6*i+wave
        cloth("Braid", t, h+v*1.34, .95)
        cloth("Gilt", t, h-.61+v*.59, .9)
    if wrap:
        # Draped seam from the left keeper and inlaid star above the hem.
        u, v = grid(3, 24)
        cloth("Gold", -.59-.95*v+(u-.5)*.041, 277+41*v, 1.42)
        for i in range(8):
            a = i*TAU/8
            length = [26, 13, 18, 12, 18, 12, 19, 12][i]
            for s in [-1, 1]:
                u, v = grid(1, 8)
                r = 1+v*length
                w = s*u*(1-v)*3.62
                t = -.514+(r*np.sin(a)+w*np.cos(a))/74
                y = 361-r*np.cos(a)+w*np.sin(a)
                cloth("Bronze" if s < 0 else "Braid", t, y, 2.21, s > 0)
                cloth("Gilt", t-w*np.cos(a)/118, y-w*np.sin(a)*.63, 2.48, s > 0)


def belt():
    def belt_shapes(p):
        return waist(p) | hips(p)

    def band(mat, t, y, lift):
        w, r, center = section(SKIRT, y)
        lift -= 1.68
        p = vec((w+lift)*np.sin(t), y, center+(r+lift)*np.cos(t))
        surface("Belt", mat, p, "Hips", belt_shapes(p))

    u, v = grid(64, 6)
    t = (u-.5)*TAU
    y = 263+5*np.cos(t)+3*np.sin(t)
    band("Glove", t, y+v*12.4, 2.5)
    for d in [0, 11.8]:
        band("Gold", t, y+d+v*.96, 2.96)
    u, v = grid(5, 8)
    for pos in [-.64, .37, 2.68, -2.68]:
        t = pos+(u-.5)*.12
        y = 262+5*np.cos(t)+3*np.sin(t)+v*14.8
        band("Gilt", t, y, 3.5)
        band("Stitch", t+.036, y, 3.72)
    for pos in [-.29, -.12, .05, .22]:
        t = pos+.032*u
        band("Gold", t, 273+1.65*v+3*np.sin(t), 3.)
    # Top rim bridges the belt and waist at oblique camera angles.
    u, v = grid(64, 2)
    t = (u-.5)*TAU
    band("Glove", t, 263+5*np.cos(t)+3*np.sin(t), 2.64-7*v)
    badge("Belt", (42, 279, 27), 12.3, [.69, -.21, 1], "Hips", belt_shapes)
    tube("Belt", "Gold", [(44, 287, 32), (48, 292, 33), (50, 298, 35), (53, 304, 34)],
         "Hips", 1.87, shapes=belt_shapes)
    u, v = grid(28, 15)
    y, r = curve([(298, 1.2), (302, 3), (307, 3.2), (331, 6.9), (341, 7.4), (342, .7)], v)
    t = TAU*u
    r *= 1+.11*np.cos(t*14)
    p = vec(51+.14*(y-298)+r*np.sin(t), y, 34+.16*(y-298)+r*np.cos(t))
    surface("Trim", "Tassel", p, "Hips", skirt_shapes(p), ring=True)
    loft("Belt", "Gold", [(296, 1, 1, 34, 50), (298, 3.7, 3.7, 34, 51), (303, 2, 2, 35, 52),
                          (305, 3.9, 3.9, 35, 52)], "Hips", n=16, morph=belt_shapes)


def boots(part, side, s):
    weights = leg(side)
    high = part == "Laced"
    start = 598 if high else 631
    boot = [(595, 20, 24, -11, 47), (606, 19, 24, -11, 47),
            (623, 17, 22, -10, 47), (643, 15, 20, -8, 47), (663, 14, 18, -7, 47),
            (676, 15, 21, -6, 47), (685, 16, 27, -2, 47), (694, 16, 36, 5, 47),
            (704, 18, 44, 12, 47), (711, 19.8, 49, 17, 47), (717, 20, 50, 18, 47),
            (725, 19.8, 49, 18, 47)]

    def arch(z):
        return 13*smooth(27, -7, z)

    def panel(mat, a, y, lift=0, flip=False):
        w, r, z, x = section(boot, y)
        depth = z+(r+lift)*np.cos(a)
        p = vec(s*(x+(w+lift)*np.sin(a)), y-arch(depth)*smooth(680, 725, y), depth)
        surface(part, mat, p, weights, flip=(s < 0) != flip)

    u, v = grid(36, 32)
    t = (u-.5)*TAU
    y = start+v*(725-start)
    panel("Hide", t, y)
    u, v = grid(14, 16)
    panel("Glove", np.pi+(u-.5)*2, 709-23*np.sin(np.pi*u)+v*(15+23*np.sin(np.pi*u)), .84)
    panel("Glove", np.pi+(u-.5)*2.46, start+v*(30-17*np.sin(np.pi*u)), .78)
    u, v = grid(12, 30)
    panel("Glove", (u-.5)*.94, start-3+v*(703-start), 1.)
    panel("Hide", (u-.5)*.55, start+28+v*(669-start), 1.38)
    u, v = grid(2, 31)
    for direction in [-1, 1]:
        panel("Gold", .46*direction+.042*u, start+v*(696-start), 1.37)
        panel("Stitch", 1.45*direction+.046*u, start+v*(718-start), .74)
        panel("Gold", direction*(.45+.39*smooth(689, 717, start+v*(717-start)))+.044*u,
              start+v*(717-start), 1.31)
    u, v = grid(36, 3)
    t = TAU*u
    for mat, y, width, offset in [("Gilt", start, 1.4, 1.22), ("Glove", start+19, 11.6, 1.9),
                                  ("Gilt", start+19, 1, 2.34), ("Gold", start+30, .9, 2.36),
                                  ("Gold", 720, 1.72, .68)]:
        panel(mat, t, y+v*width, offset)
    u, v = grid(36, 6)
    z = 18+51*np.cos(TAU*u)
    p = vec(s*(47+20.4*np.sin(TAU*u)), 723+v*8.5-arch(z), z)
    surface(part, "Sole", p, weights, flip=s < 0, ring=True)
    loft(part, "Sole", [(707, 13, 14, -16, 47), (710, 15, 17, -16, 47),
                        (730, 14.5, 16.5, -16, 47), (732, 14, 16, -16, 47),
                        (732, 1, 1, -16, 47)], weights, s, n=24, steps=2)
    # Continuous arch from the toe to the raised heel.
    u, v = grid(36, 8)
    z = 18+51*np.cos(TAU*u)*v
    p = vec(s*(47+20.4*np.sin(TAU*u)*v), 731.5-arch(z), z)
    surface(part, "Rubber", p, weights, flip=s < 0, ring=True)
    y = start+19
    tube(part, "Gold", [(s*64, y, 5), (s*66, y, -7), (s*66, y+11, -7),
                        (s*63, y+11, 5), (s*64, y, 5)], weights, 1.29, axis=(1, 0, 0))
    # Stepped heel, toe welt, keeper and tongue buckle.
    loft(part, "Rubber", [(727, 14.9, 16.9, -16, 47), (731, 14.8, 16.8, -16, 47)],
         weights, s, n=24, steps=1)
    u, v = grid(36, 2)
    t = TAU*u
    panel("Sole", t, 722+1.95*v, 1.25)
    panel("Gilt", t, 721.1+v, 1.19)
    front = section(boot, y+5)
    depth = front[1]+front[2]+2.7
    tube(part, "Gold", [(47*s+x+6*s, y+h, depth) for x, h in
                        [(-6, 1), (6, 1), (6, 11), (-6, 11), (-6, 1)]], weights, 1.12)
    tube(part, "Gilt", [(53*s, y+6, depth+1), (60*s, y+6, depth+1)], weights, .91)
    for y in range(start+32, 691, 10):
        def tongue(h):
            _, r, z, _ = section(boot, h)
            return z+r
        for i in [-1, 1]:
            ring = [(47*s+7*i+2.17*np.sin(a), y+2.17*np.cos(a), tongue(y)+1.65)
                    for a in np.linspace(0, TAU, 9)]
            tube(part, "Gold", ring, weights, .81, n=6, steps=1)
            tube(part, "Rubber", [(47*s+7*i, y, tongue(y)+1.7),
                                  (47*s, y+5, tongue(y+5)+3.85+.95*i),
                                  (47*s-7*i, y+10, tongue(y+10)+2.2)], weights, 1.74, n=8, steps=2)


def outfit():
    for part in ["Compass", "Sail"]:
        blouse(part)
    for part in ["Tide", "Mini"]:
        skirt(part)
    belt()
    for part in ["Laced", "Ankle"]:
        for side, s in [("Left", 1), ("Right", -1)]:
            boots(part, side, s)
