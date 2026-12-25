"""One adult base and two fitted undergarments for both humanoids.

Run python3 -B art/kirana/figure.py. The bind coordinates follow Kirana's
elevation. NaiaFit moves landmarks to the VRM rest pose on the same topology.
"""
import numpy as np

from mesh import PARTS, TAU, bell, smooth, vec, curve, grid, section, surface, export
from body import arm, leg, torso, shoulders, waist, hips


def fit(p):
    x, y, z = np.moveaxis(p, -1, 0)
    # Naia's collar sits farther forward, the armholes are wider and the
    # waist seam lower. Taper the fitting out before the leg openings.
    neck = smooth(149, 114, y)
    width = (.20*bell((y-143)/34) + .11*bell((y-241)/51))*smooth(350,310,y)
    # Give the VRM's long front strands clearance over the upper cup.
    depth = 12*neck+6*bell((y-146)/22)-6*bell((y-231)/45)*smooth(350,310,y)
    depth -= 11.8*smooth(0,29,z)*bell((y-160)/23)
    # Naia carries more volume at the hip, Kirana higher on the ribs.
    width += .069*smooth(239,315,y)*smooth(470,355,y)
    depth += .046*z*smooth(248,312,y)*smooth(465,355,y)
    return {"NaiaFit": vec(x*width,5*neck,depth)}


def tucked(p):
    # The VRM wrap narrows at its waistband. Fit the hidden hip and seat
    # inside it, tapering to zero before the visible portion of the thighs.
    x,y,z = np.moveaxis(p,-1,0)
    w = smooth(470,408,y)+.52*smooth(332,298,y)
    return {"Tucked":vec(-.343*x*w,0,-.49*z*w)}


def armhole(p):
    x,y,z = np.moveaxis(p,-1,0)
    w = smooth(119,150,y)
    return {"Armhole":vec(-.22*x*w,0,-.43*(z+8)*w)}


def trunk_shapes(p):
    # All waist deltas end at the fork, where the leg mesh takes over.
    shapes = fit(p) | shoulders(p) | waist(p) | hips(p)
    shapes["Waist"] *= smooth(350,320,p[...,1])[...,None]
    return shapes


# Elevation, half-width, front plane, back plane. The thorax is a continuous
# section. The breasts and their inframammary folds displace the front only.
RIBS = [
    (87,14,4,-24), (103,13,1,-27), (116,15,2,-30), (122,25,6,-29),
    (127,36,9,-28), (132,49,11,-28), (139,54,14,-29), (146,49,17,-30),
    (154,46,21,-31), (168,47,24,-32), (178,47,26,-31), (192,43,28,-28),
    (207,37,30,-24), (220,34,31,-22), (231,34,32,-21),
    (241,36.5,33,-22), (252,42,34,-25), (262,48,36,-29),
    (276,55,37,-34), (285,59,37,-38), (297,64,36,-43)
]


def chest(t, y, cloth=False):
    w, front, back = section(RIBS, y)
    f = np.cos(t)
    x = w*np.sin(t)
    a = abs(x)
    z = (front+back+(front-back)*f)*.5
    # Clavicles, sternal notch, shoulder blades and the lumbar groove.
    relief = 1.65*bell((y-137+.21*a)/2.5)*smooth(1,11,a)*smooth(43,26,a)
    relief -= 1.8*bell(x/5)*bell((y-135)/4)
    z += smooth(.0,.48,-f)*(2.2*bell(x/4)*smooth(123,158,y)
                            - 2*bell((a-24)/11)*bell((y-154)/20))
    dx = (np.sqrt(x*x+23)-22.)/24.5
    dy = (y-177)/np.where(y<177, 32., 22.5)
    dome = np.exp(-1.19*(dx**2+dy**2)**1.24)
    relief += (34+7*dx)*dome
    relief -= 2.25*bell((y-200+6*dx*dx)/4.4)*bell(dx/.92)
    relief -= 1.0*bell(x/2.5)*bell((y-234)/24)
    relief += 1.3*bell((a-21)/8)*bell((y-263)/7)
    relief -= 2.6*bell(x/1.65)*bell((y-250)/3.2)
    if cloth:
        relief += 10*bell(x/12)*bell(dy)+3*bell((y-198)/7)+4.4*dome
        z += 1.85*f
        x *= 1.037
    else:
        # Rounded areolar mound and a narrower raised papilla in the mesh.
        r2 = ((a-21.8)*1.05)**2 + (y-176.5)**2
        relief += 1.25*np.exp(-r2/21.) + 2.05*np.exp(-(r2/2.45)**1.5)
    z += smooth(.0,.48,f)*relief
    return vec(x,y,z)


def skin_uv(p, t):
    # Signed horizontal distance in pattern space. Front centre = 0, back
    # centre = ±160. Blending at the flanks keeps the marks off the sides.
    x, y = p[...,0], p[...,1]
    return vec(x+(np.sign(t)*160-2*x)*smooth(1.16,1.98,abs(t)), y)


def trunk():
    # Keep fully covered bands individually cullable under close fitting tops.
    for name, lo, hi, n, m in [("Yoke",87,150,160,29), ("Bust",150,214,160,72),
                               ("Belly",214,285,160,38)]:
        u, v = grid(n,m)
        t = TAU*(u-.5)
        y = lo+(hi-lo)*v
        # The ring at the hip must have the same spacing as the pelvis.
        end = smooth(262,285,y)
        t -= .52*np.sin(t)*(1-end)+.31*np.sin(2*t)*end
        if name=="Bust":
            # Concentrate samples around the two nipple profiles.
            v = np.interp(v,[0,.25,.54,1],[0,.32,.5,1])
        p = chest(t,lo+(hi-lo)*v)
        shapes = trunk_shapes(p)
        if name=="Yoke":
            shapes.update(armhole(p))
        surface(name,"Skin",p,torso,shapes,uv=skin_uv(p,t),ring=True)


# Control curves from the centre of the pelvis around one side to the
# gluteal cleft. The last ring closes on itself at the perineum. Both
# legs continue from that ring, with coincident vertices and weights.
def contours():
    rows = []
    for y in (276,285):
        t = np.linspace(0,np.pi,13)
        p = chest(t,np.full_like(t,y))
        rows.append([y,*p[:,[0,2]].ravel()])
    rows.extend([
        [301, 0,34, 14,33, 28,30, 41,25, 51,17, 57,7, 59,-4,
         57,-14, 51,-25, 42,-34, 29,-40, 15,-42, 0,-39],
        [318, 0,32, 12,31, 26,30, 41,27, 54,20, 62,10, 64,-3,
         62,-17, 55,-30, 44,-40, 29,-46, 14,-46, 0,-38],
        [332, 0,29, 10,28, 24,30, 41,30, 55,23, 64,11, 67,-3,
         64,-20, 56,-35, 44,-45, 28,-50, 12,-47, 0,-34],
        [344, 0,22, 7,23, 20,30, 39,33, 55,26, 65,13, 68,-3,
         65,-21, 55,-37, 41,-47, 23,-49, 9,-43, 0,-28],
        [351, 0,13, 5,18, 19,30, 37,35, 55,28, 65,15, 68,-3,
         65,-21, 54,-37, 37,-46, 20,-45, 7,-35, 0,-17],
        [355, 0,0, 4,16, 17,30, 36,35, 54,29, 65,16, 68,-3,
         65,-22, 54,-37, 36,-45, 18,-41, 5,-25, 0,0],
    ])
    # Carry the flare from the iliac crest through to the thigh seam.
    for row in rows[2:]:
        row[1:] = (np.array(row[1:]).reshape(-1,2)*[1.105,1.075]).ravel()
    return rows


PELVIS = contours()


def lower(t, y, cloth=False):
    # Interpolate along the height, then around each variable section.
    controls = np.stack(section(PELVIS,y),axis=-1).reshape(*y.shape,13,2)
    a = np.minimum(abs(t)/np.pi*12,12)
    i = np.minimum(a.astype(int),11)
    f = (a-i)[...,None]
    def at(j):
        return np.take_along_axis(controls,np.clip(j,0,12)[...,None,None],axis=-2)[...,0,:]
    b,c = at(i),at(i+1)
    left,right = c-at(i-1),at(i+2)-b
    # Mirror the tangent at each sagittal seam, then turn it into the inseam.
    k = smooth(350,355,y)
    left = np.where((i==0)[...,None],vec(2*c[...,0]*(1-k),2*k*c[...,1]),left)
    right = np.where((i==11)[...,None],vec(-2*b[...,0]*(1-k),-2*k*b[...,1]),right)
    x,z = np.moveaxis(b+(c-b)*f*f*(3-2*f)+.5*f*(1-f)*((1-f)*left-f*right),-1,0)
    x *= np.sign(t)
    front = smooth(1.5,.4,abs(t))
    rear = smooth(1.7,2.7,abs(t))
    z += rear*(3.3*bell(x/2.8)*bell((y-329)/22) + 2.3*bell((y-354+.006*x*x)/4)*bell((abs(x)-26)/19))
    if cloth:
        x *= 1.035
        z += 1.95*np.cos(t)+front*6.8*bell(x/12)*bell((y-343)/15)
        z -= rear*6*bell(x/8)*bell((y-333)/26)
        z *= 1-bell(x/3.5)*smooth(349,355,y)
        y = y+3.45*smooth(332,355,y)
    else:
        # Mons, bilateral labia majora, inner folds and clitoral hood.
        a = abs(x)
        lips = smooth(326,337,y)*smooth(355,350,y)*front
        width = .77+1.69*bell((y-342)/6)
        fold = 2.85*bell((a-width-1.7)/2.95) + 1.43*bell((a-width)/.85)
        fold -= 1.68*bell(a/1.26)
        fold += 2.1*bell(a/1.38)*bell((y-337)/2.3)
        z += front*1.8*bell(x/10)*bell((y-326)/12)+lips*fold
        y = y+lips*.62*fold*smooth(337,350,y)
    return vec(x,y,z)


def pelvis():
    u,v = grid(160,56)
    t = TAU*(u-.5)
    # More samples at both sagittal seams than at the hip crests.
    t -= .31*np.sin(2*t)
    y = np.interp(v,[0,.46,.88,1],[285,327,350,355])
    p = lower(t,y)
    surface("Pelvis","Skin",p,"Hips",trunk_shapes(p) | tucked(p),uv=skin_uv(p,t),ring=True)


def underwear():
    for upper in (True,False):
        u,v = grid(144,42)
        t = TAU*(u-.5)
        a = abs(t)
        if upper:
            top = 171 - 24*bell((a-.72)/.53) + 6*bell((a-2.8)/1.2)
            bottom = 208 + 2*np.cos(2*t)
            p = chest(t,top+(bottom-top)*v,True)
            name,bind = "Bra",torso
        else:
            top = 294+5*np.cos(t*2)+1.2*np.cos(t)
            bottom = 355-47*smooth(.135,1.41,a)*smooth(2.98,1.64,a)
            p = lower(t,top+(bottom-top)*v,True)
            name,bind = "Briefs","Hips"
        shapes = trunk_shapes(p)
        if not upper:
            shapes.update(tucked(p))
        surface(name,"Satin",p,bind,shapes,uv=vec(t,v),ring=True)
    for s in (-1,1):
        u,v = grid(5,45)
        # Strap follows the shoulder from front cup to rear band.
        t,y = curve([(.74,148),(.67,144),(.61,137),(.86,128),(1.58,124),
                     (2.20,128),(2.54,139),(2.58,161),(2.59,180)],v)
        t += (u-.5)*(.129+.31*bell((v-.5)/.14))
        p = chest(t*s,y,True)
        p[...,1] -= .9*bell((v-.5)/.11)
        p[...,2] += np.cos(t)*.86
        surface("Bra","Strap",p,torso,trunk_shapes(p),flip=s>0)


def arms(side,s):
    def hand(name,rows,n,mat="Limb"):
        u,v = grid(n,(len(rows)-1)*3)
        y,rx,rz,z,x = curve(rows,v)
        t = TAU*(u-.5)
        if name=="Forearms":
            # Round the deltoid, forearm and wrist without scaling joint centres.
            fill = 1.12+.13*bell((y-193)/42)+.19*bell((y-271)/46)+.08*bell((y-324)/22)
            rx *= fill
            rz *= 1+.72*(fill-1)
        p = vec(s*(x+rx*np.sin(t)),y,z+rz*np.cos(t))
        # Match the VRM elbow, palm and wrist jewellery without moving
        # Kirana's glove cuffs. The bind weights follow the original joints.
        dx,dy,dz = section([(129,11,6,10),(149,15,8,10),(230,6,38,10),
                            (286,-6,42,12),(331,-17,45,14),(403,-23,45,15)],y)
        if name=="Forearms":
            # Keep Naia's wrist inside the original bracelet and watch bands.
            band = bell((y-321)/17)
            dx -= band*((1.9 if s>0 else .9)+.21*rx*np.sin(t))
            dz -= band*(.7+.14*rz*np.cos(t))
        shapes = {"NaiaFit":vec(s*dx,dy,dz)}
        surface(name,mat,p,arm(side),shapes,uv=p[...,:2],flip=s<0,ring=True)

    hand("Forearms", [
        (129, .7, 1.2, -10, 50), (131, 8, 9, -10, 51), (137, 12, 15, -10, 52),
        (148, 14, 18, -10, 52), (161, 14.1, 17, -10, 55), (177, 13.5, 16, -11, 59),
        (192, 13, 15.6, -12, 62), (210, 11.5, 14, -12, 69), (225, 10, 12, -13, 75),
        (231, 10, 12, -14, 77), (244, 11.7, 13.6, -13, 82), (256, 12.2, 13.1, -12, 87),
        (271, 10.7, 12.6, -11, 94), (283, 9.6, 11, -10, 98), (303, 8, 10.1, -7, 107),
        (318, 7, 8.5, -5, 112), (329, 6.7, 8.3, -3, 114),
        (340, 7.5, 10.2, -2, 115), (352, 8.1, 13.5, -1, 118),
        (364, 7.1, 15.2, -1, 121), (369, 5.3, 13.8, -1, 122),
        (372, .3, 8, -2, 122)], 28)
    # Four tapered fingers with separate knuckles, pads and nails.
    for i, (z, end) in enumerate([(10, 399), (2.3, 403), (-5.4, 400), (-12.3, 393)]):
        x = 119.8+1.4*i
        y = 369-abs(i-1)*.85
        r = 3.74-.23*max(i-1, 0)
        hand("Digits", [
            (y-10, .45, .45, z*.68, x-4), (y-4, r*1.22, r*1.19, z*.91, x-1.6),
            (y, r*1.13, r*1.08, z, x), (y+7, r, r, z, x+.5), (y+12, r*.96, r*.96, z, x+.25),
            (end-9, r*.84, r*.9, z+.16*(1-i), x-1.6), (end-3, r*.81, r*.81, z, x-3.5),
            (end-1, r*.63, r*.65, z, x-4.1), (end, .28, .32, z, x-4.5)],
            14)
        hand("Digits",[(end-7,.1,.4,z,x+.95),(end-4,.26,1.8,z,x+.11),
                       (end-1.6,.12,1.1,z,x-1.4)],10,"Nail")
    hand("Digits",[(342,3.8,4,5,114),(352,5.3,5.3,9,112),
                   (358,4,4.2,13,111),(367,3.8,4.2,15,111),
                   (376,3.1,3.5,15.6,112),(380,2.8,2.9,15,113),
                   (381,.25,.32,14.6,113)],16)
    hand("Digits",[(372,.24,.25,19.1,111.7),(375,1.76,.55,19.1,112),
                   (379,1.25,.25,18.3,112.5)],10,"Nail")


LEG = [
    (355, 33, 40, -3, 36), (378, 35.5, 42.7, -3, 38), (396, 33.6, 39.9, -2, 38),
    (418, 28.7, 34.6, 0, 38), (444, 22.8, 28.8, 2, 36), (468, 18.7, 24, 4, 36),
    (482, 18.1, 22.6, 5, 36), (492, 17.7, 21.7, 5.8, 36), (504, 17.5, 20, 3.4, 37),
    (517, 18, 20.5, -2, 41), (538, 20.4, 23.5, -9, 45),
    (559, 21.2, 24.5, -11, 47), (579, 19.3, 23, -12, 48),
    (599, 16.1, 19.6, -12, 48), (615, 14.6, 18, -10, 47),
    (634, 12, 15, -9, 47), (652, 11.4, 14.4, -8, 47),
    (668, 10.7, 13.2, -7, 47), (682, 10.3, 12.9, -6, 47),
    (695, 10.2, 13.5, -5, 47), (704, 10.9, 15, -4, 47),
    (710, 12.1, 19, -1, 47), (716, 13.5, 30, 8, 47),
    (721, 15.4, 42, 18, 47), (726, 16, 44, 19, 47),
    (730, 13.9, 42, 19, 47), (732, 10, 34, 15, 47),
    (732, .1, .2, 14, 47)
]


def legs(side,s):
    def patch(name,p,mat="Limb"):
        x,y,z = np.moveaxis(p,-1,0)
        # Match Naia's lower knee and narrower stance. The toe plane stays
        # at the same floor height as the shoes on both rigs.
        k = smooth(355,478,y)
        d = smooth(493,575,y)
        dx = -s*9*d + .069*x*smooth(470,355,y)
        dy = 42*k*smooth(707,488,y)
        dz = 4*d + .046*z*smooth(465,355,y)
        shapes = {"NaiaFit":vec(dx,dy,dz)}
        if name=="Thighs":
            shapes.update(hips(p) | tucked(p))
        def bind(x,y,z):
            weights = leg(side)(x,y,z)
            # At the fork both halves must still follow Hips exactly, even
            # when the legs swing in opposite directions.
            w = smooth(355,385,y)
            weights["Hips"] = 1-w
            weights[side+"UpperLeg"] = w-weights[side+"LowerLeg"]-weights[side+"Foot"]
            return weights
        surface(name,mat,p,bind,shapes,uv=p[...,:2],flip=s<0,ring=True)

    for name,start,end,n,m in [("Thighs",355,652,80,54),("Ankles",652,704,80,10),
                                ("Feet",704,732,80,20)]:
        u,v = grid(n,m)
        rows = [r for r in LEG if start<=r[0]<=end]
        y,rx,rz,z,x = curve(rows,v)
        a = TAU*u-np.pi/2
        # Transition from the common pelvic seam to a round thigh.
        if name=="Thighs":
            t = np.pi*u-.31*np.sin(TAU*u)
            top = lower(t[:1],np.full_like(t[:1],355.))
            a -= .62*np.sin(TAU*u)*smooth(408,355,y)
        p = vec(x+rx*np.sin(a),y,z+rz*np.cos(a))
        if name=="Thighs":
            w = smooth(355,385,y)[...,None]
            p = (1-w)*top+w*p
            p[...,1] = y
            p[...,2] += 1.4*bell((y-489)/8)*bell((p[...,0]-36)/8)*smooth(5,15,p[...,2])
        if name=="Feet":
            z = p[...,2].copy()
            p[...,0] += .064*(z+4)*smooth(704,715,y)
            p[...,0] += .38*rx*np.sin(a)*bell((z-49)/16)*smooth(704,715,y)
            p[...,2] += 3*bell((z-55)/15)*np.sin(a)**2*smooth(704,715,y)
            p[...,1] -= 3.6*bell((z-12)/17)*smooth(722,732,y)*smooth(58,38,p[...,0])
        p[...,0] *= s
        patch(name,p)
    # Five independently modelled toes per foot, from medial to lateral.
    for i,(x,r,end) in enumerate([(39,4.7,78),(47.3,3.8,77),(54.4,3.35,74),
                                   (60.7,2.95,70),(66,2.55,65)]):
        u,v = grid(14,14)
        a = TAU*u
        z,w,h = curve([(end-30,.31,.31),(end-19,1.,1.),(end-9,.91,.94),
                       (end-4,.95,1.),(end-1,.64,.65),(end,.06,.05)],v)
        y = 731.3-r*1.21
        p = vec(s*(x+r*w*np.sin(a)-(i-1)*2.1*(1-v)), y-r*1.21*h*np.cos(a), z)
        patch("Feet",p)
        u,v = grid(10,6)
        a = TAU*u
        z = end-r*(1.15+.62*np.cos(a)*v)
        p = vec(s*(x+.59*r*np.sin(a)*v-(i-1)*.34),
                y-r*(1.26-.16*v*v), z)
        patch("Feet",p,"Nail")


def blend_seams():
    # The skin is split into removable occlusion bands. Smooth matching
    # boundary vertices together without averaging unrelated body surfaces.
    edges = {}
    for part in ("Yoke","Bust","Belly","Pelvis","Thighs","Ankles","Feet"):
        for attrs,_ in next(iter(PARTS[part].values())):
            for i,point in enumerate(attrs["POSITION"].round(6)):
                edges.setdefault(tuple(point),[]).append(attrs["NORMAL"][i])
    for normals in edges.values():
        if len(normals)>1:
            mean = np.sum(normals,axis=0)
            length = np.linalg.norm(mean)
            if length>.001:
                for n in normals:
                    n[:] = mean/length


if __name__=="__main__":
    trunk()
    pelvis()
    underwear()
    for side,s in (("Left",1),("Right",-1)):
        arms(side,s)
        legs(side,s)
    blend_seams()
    export("adult.glb")
