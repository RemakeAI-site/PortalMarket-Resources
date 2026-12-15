"""Original rail and cargo models for Portal Market 2.10.0 world 6.
Coordinates in metres, Y up, travel toward -Z. Python >=3.10, NumPy and SciPy.
From this authoring directory: bash tools/bake.sh
The mesh payload stores indexed Godot-compatible arrays, positions/normals,
coating & local rig tags, a small procedural wear map and no executable data.
"""
from pathlib import Path
import struct, zlib
import numpy as np
from scipy import ndimage as ndi
from math import sin,cos,pi
from collections import defaultdict
pr = np.random.default_rng(620617)
X,Y,Z=np.eye(3); O=np.zeros(3)
mat=defaultdict(list)
# Batches 0–4 are the non-moving silhouettes. 5–7 are local hardware LOD.
BR, WA, RD, SO, NO, VI, CL, TR, LO, HO, ST, OD, WAKE, CH, LOAD, ELEV, FEED = range(17)
# Plate colors are sRGB; second field is coating (steel=1, enamel=2,
# polished=3, cork=4, tied wood=5, ballast=6, punched plate=7, glass=8,
# light=9, top stripe=10, bottom stripe=11, signal=12/13, conveyor=14).
ink=('1c252d',1); iron=('3d444c',1); plate=('53606b',1)
edge=('858b88',3); nickel=('b3b4aa',3); bronze=('935339',1)
cu=('d28045',3); seal=('30282a',4); burnt=('9b4129',2)
teal=('256460',2); old=('344a50',2); paint=('3f8f83',2)
gold=('f1b749',2); cream=('f2dfaf',2); glass=('123444',8)
light=('ffb04d',9); white=('fff0bf',9); amber=('ef6b26',9)
black=('11191e',4); tie=('5c4132',5); bed=('615048',6)
def vec(p): return np.asarray(p,dtype=float)
def unit(p):
    n=np.linalg.norm(p)
    assert n>1.e-7,p
    return p/n
def pigment(c, shade=1.):
    a,k=c
    if isinstance(a,str): a=np.frombuffer(bytes.fromhex(a),np.uint8).astype(float)/255
    return (np.minimum(vec(a)*shade,1.),k)
def face(idx, p, c, against=None, tag=0., fs=1.):
    """Outside-oriented convex facet. Normal and winding resolved at bake time."""
    p=vec(p)
    n=unit(np.cross(p[1]-p[0],p[2]-p[0]))
    if against is not None and n@against<0.:
        n=-n;p=p[::-1]
    shade=(.80+.14*(n@Y)+.068*(abs(n@X))+.06*max(0,n@Z))*fs
    rgb,kind=pigment(c,1. if c[1] in (9,12,13) else shade)
    mat[idx].append((p,n,rgb,kind,tag))
def ring_sides(idx,rings,c,cap=True,tag=0.,caps=None):
    rings=vec(rings)
    for i,(a,b) in enumerate(zip(rings,rings[1:])):
        cent=np.mean([a.mean(axis=0),b.mean(axis=0)],axis=0)
        for j in range(len(a)):
            k=(j+1)%len(a)
            tint=c[j] if isinstance(c,list) else c
            face(idx,[a[j],a[k],b[k],b[j]],tint,(a[j]+a[k]+b[k]+b[j])*.25-cent,tag)
    if cap:
        face(idx,rings[0],caps or (c[0] if isinstance(c,list) else c),rings[0].mean(0)-rings[1].mean(0),tag)
        face(idx,rings[-1],caps or (c[0] if isinstance(c,list) else c),rings[-1].mean(0)-rings[-2].mean(0),tag)
def corners(w,h,r=0.):
    x,y=w*.5,h*.5
    if r<=0.:return vec([[-x,-y],[x,-y],[x,y],[-x,y]])
    r=min(x*.96,y*.96,r)
    return vec([[-x+r,-y],[x-r,-y],[x,-y+r],[x,y-r],[x-r,y],[-x+r,y],[-x,y-r],[-x,-y+r]])
def rect(p,u,v,w,h,r=0.):
    return vec(p)+corners(w,h,r)@vec([u,v])
def prism(idx,a,b,profile,u,v,c,cap=True,tag=0.,caps=None):
    shape=vec(profile)@vec([u,v])
    ring_sides(idx,[vec(a)+shape,vec(b)+shape],c,cap,tag,caps)
def box(idx,p,d,c,r=0.,axes=None,tag=0.,caps=None):
    u,v,w=(X,Y,Z) if axes is None else axes
    a=vec(p)-w*d[2]*.5
    prism(idx,a,a+w*d[2],corners(d[0],d[1],r),u,v,c,True,tag,caps)
def orient(v,hint):
    k=unit(v)
    if abs(hint@k)>.994: hint=Z if abs(k@Z)<.994 else X
    j=unit(hint-k*(k@hint))
    return np.cross(j,k),j,k
def bar(idx,a,b,w,d,c,up=Y,r=0.,tag=0.):
    a,b=vec(a),vec(b)
    axes=orient(b-a,up)
    box(idx,(a+b)*.5,(w,d,np.linalg.norm(b-a)),c,r,axes,tag)
def rod(idx,a,b,r,c,n=8,end=None,tag=0.,cap=True,caps=None):
    a,b=vec(a),vec(b)
    u,v,d=orient(b-a,Y)
    p=np.arange(n)*2*pi/n+pi/n
    sec=np.cos(p[:,None])*u+np.sin(p[:,None])*v
    ring_sides(idx,[a+r*sec,b+(end if end is not None else r)*sec],c,cap,tag,caps)
def girder(idx,a,b,w,d,c=old,f=cu,hint=Y,flange=.038):
    a,b=vec(a),vec(b)
    x,y,z=orient(b-a,hint)
    # Web + outer flanges: the gaps between members remain visible.
    bar(idx,a,b,w*.42,d*.97,c,hint)
    for sign in (-1,1):
        dy=y*((d-flange)*.5)*sign
        bar(idx,a+dy,b+dy,w,flange,f,hint)
def cable(idx, a,b,r,c,drop=0.13,n=6):
    p=np.linspace(a,b,n+1)
    p[:,1]-=drop*np.sin(np.linspace(0,pi,n+1))
    for l,u in zip(p,p[1:]):rod(idx,l,u,r,c,5,cap=False)
def chip(idx,p,sc,c,tag=0.):
    a=np.arange(5)*pi*.4+pr.uniform(0,2*pi)
    d=pr.uniform(.7,1.15,5)
    ring=np.stack([np.cos(a)*d,pr.uniform(-.35,.15,5),np.sin(a)*d],1)*vec(sc)+vec(p)
    hi=vec(p)+vec(sc)*[.12,.97,-.04]; lo=vec(p)-vec(sc)*[.17,.54,.04]
    for i in range(5):
        a,b=ring[i-1],ring[i]
        face(idx,[a,b,hi],c,Y,tag,pr.uniform(.82,1.24))
        face(idx,[a,b,lo],c,-Y,tag,.80)
def mark(idx,p,x,y,w,h,c,flip=False):
    # Chevrons cut in the surface, not camera-facing decals.
    x,y=x*w*.5,y*h*.5
    for d in [-1,1]:
        f=-1 if flip else 1
        face(idx,[p-y*f+x*d,p-.26*y*f+x*d,p+y*f,p+.26*y*f],c,np.cross(x,y))
def barricade(idx,a,b,tall=1.02,sp=1.42):
    a,b=vec(a),vec(b)
    for p in np.linspace(a,b,1+int(np.ceil(np.linalg.norm(b-a)/sp))):
        bar(idx,p-.03*Y,p+tall*Y,.075,.075,old)
        box(idx,p+.105*Y,(.122,.21,.12),bronze)
        box(idx,p+(tall-.13)*Y,(.093,.065,.094),cream)
    for h,w,c in [(.10,.16,ink),(.55,.037,edge),(tall,.069,gold)]:
        bar(idx,a+Y*h,b+Y*h,.062,w,c)
def lamp(idx,p,side=1):
    p=vec(p)
    rod(idx,p,p+.48*Y,.073,ink,6)
    rod(idx,p+.47*Y,p+.53*Y,.132,cu,8)
    rod(idx,p+.53*Y,p+.82*Y,.09,light,8)
    rod(idx,p+.81*Y,p+.88*Y,.14,iron,8,.108)
    for j in [-1,1]:
        bar(idx,p+.52*Y+j*.092*Z,p+.82*Y+j*.092*Z,.018,.023,bronze)
def sign(idx,p,x,y,w,h,col=teal):
    p=vec(p);z=np.cross(x,y)
    box(idx,p,(w,h,.078),col,.09,(x,y,z))
    for j in [-1,1]:bar(idx,p-x*(w*.5-.055)+y*j*(h*.5-.037)+z*.041,p+x*(w*.5-.055)+y*j*(h*.5-.037)+z*.041,.021,.021,cu)
# Open stencil numerals and short route names, readable from both ends of the route.
glyph={
 '0':['abeda'],'6':['badehf'],'1':['bc'],'2':['abihde'],'3':['abce','ih'],'4':['afibc','ih'],
 'a':['bd','fh'],'М':['daibc'],'О':['abcedfa'],'С':['bafde'],'Т':['ab','gl'],
 'К':['ad','fb','fe'],'У':['ai','bd'],'З':['abed','ih'],'Н':['ad','be','fh'],'Я':['ebafh','hd'],
 'П':['dabe'],'Р':['dabhf'],'И':['dbe','ad'],'Ё':['bade','fh'],'Е':['bade','fh'],'Ш':['adeb','gl'],
 'Л':['dafbe'],'Ц':['adeb','ej'],'Х':['ae','bd'],'А':['dabec','fh'],'В':['dabih','ice'],'Г':['dab'],
 'Ф':['afhba','gl'],'Ь':['adehf'],'Д':['mabed','dn','ej'],'Ю':['ad','fh','gbehg'],'Й':['adbe']
}
# Separate, straight strokes use a fixed-width rail enamel font.
def stencil(idx,p,x,y,s,word,c=cream):
    table=dict(a=(-.32,.5),b=(.32,.5),c=(.32,-.49),d=(-.32,-.49),e=(.32,-.49),
               f=(-.32,0.),g=(0.,.5),h=(.32,0.),i=(0.,0.),j=(.41,-.62),l=(0.,-.49),m=(-.28,-.49),n=(-.41,-.62))
    for i,k in enumerate(word):
        if k not in glyph:continue
        base=p+(i-(len(word)-1)*.5)*s*.85*x
        for path in glyph[k]:
            for a,b in zip(path,path[1:]):
                u=base+vec(table[a])@vec([x*s,y*s]);v=base+vec(table[b])@vec([x*s,y*s])
                if np.linalg.norm(v-u)<1.e-6:continue
                h=unit(np.cross(np.cross(x,y),v-u))*s*.069
                face(idx,[u+h,u-h,v-h,v+h],c,np.cross(x,y))
# Main track and siding; shared with the runtime chainage map.
def smooth(a,b,t):
    x=np.clip((t-a)/(b-a),0.,1.)
    return x*x*(3.-2.*x)
def route(z,branch=False):
    return 22.49-3.64*smooth(-4.9,-12.45,z)+(2.12*smooth(-16.,-22.15,z) if branch else 0.)
def bend(z,side=0.,h=0.,branch=False):
    tangent=unit(vec([route(z+.003,branch)-route(z-.003,branch),0.,.006]))
    right=np.cross(Y,tangent)
    return vec([route(z,branch),h,z])+right*side,right,tangent
def profiles(idx, zs, strips, branch=False):
    for j, (k, h, k2,h2,c) in enumerate(strips):
        for a,b in zip(zs,zs[1:]):
            p,x,t=bend(a,0,0,branch);q,u,v=bend(b,0,0,branch)
            face(idx,[p+x*k+Y*h,p+x*k2+Y*h2,q+u*k2+Y*h2,q+u*k+Y*h],c,
                 unit((x+u)*.5*(h-h2)+Y*(k2-k)))
def track():
    # Grounded sleeper ballast skirts; narrow inner sill and deep side webs, broad polished cap.
    zmain=np.r_[5.78,0.,-4.9,np.linspace(-5.3,-12.45,19),-15.8,-19.,-22.,-25.95]
    zside=np.r_[np.linspace(-16.65,-22.15,14),-25.52]
    for branch,zs in enumerate((zmain,zside)):
        zfill=zs if not branch else zs[8:]
        profiles(RD,zfill,[(-1.17,-.035,-.84,.084,bed),(-.84,.084,.84,.084,bed),
                           (.84,.084,1.17,-.035,bed)],branch)
        for side in (-.54,.54):
            shape=[(-.088,.156),(-.088,.18),(-.027,.19),(-.027,.25),(-.053,.259),(-.053,.282),
                   (-.038,.294),(.038,.294),(.053,.282),(.053,.259),(.027,.25),(.027,.19),(.088,.18),(.088,.156)]
            prof=[]
            for i,((x,h),(u,l)) in enumerate(zip(shape,shape[1:])):
                prof.append((side+x,h+(branch*.002),side+u,l+(branch*.002),
                             nickel if 5<=i<8 else edge if 3<=i<10 else bronze))
            profiles(RD,zs,prof,branch)
        for z in np.arange(5.57 if not branch else -20.02,-25.86,-.495):
            a,x,t=bend(z,0,.114,branch)
            # Extra-long turnout sleepers hold both stock rails until the branch clears.
            wide=(route(z,True)-route(z)) if not branch and -19.8<z<-16.58 else 0.
            box(RD,a+x*wide*.5,(1.69+wide,.085,.205),pigment(tie,pr.uniform(.82,1.23)),axes=(x,Y,t))
            for j in (-1,1):
                b=a+j*.54*x+Y*.047
                box(TR,b,(.30,.021,.157),plate,axes=(x,Y,t))
                for k in [-1,1]:
                    box(TR,b+x*k*.101+Y*.032,(.045,.05,.078),cu if (z%2.<.6) else edge,axes=(x,Y,t))
            if not branch or z<-21.5:
                for j in range(5 if not branch else 3):
                    w=pr.uniform(-1.,1.)
                    k=pr.uniform(.045,.114)
                    where=a+x*w+t*pr.uniform(.115,.34)-Y*(.036+max(abs(w)-.83,0.)*.39)
                    chip(CL,where,(k,k*.5,k*.93),pigment(bed,pr.uniform(.54,1.53)))
    for s,z in ((1,5.61),(-1,-25.72),(-1,-25.31)):
        x=route(z,z==-25.31)
        p=vec((x,.23,z))
        for k in (-1,1):
            a=p+X*.54*k
            bar(RD,a,a+.58*Y,.10,.11,bronze)
            bar(RD,a-Z*s*.5,a+.56*Y,.072,.073,old)
            rod(RD,a+.54*Y,a+.54*Y-Z*s*.21,.142,ink,8)
        box(RD,p+.53*Y,(1.67,.17,.15),burnt,.035)
        for k in (-1,0,1):box(RD,p+.53*Y+X*.46*k,(.165,.177,.162),cream)
    # Point blades, check rails, cast diamond, tie rod and lock box.
    for j in (-1,1):
        bar(RD,[18.85+.54*j,.258,-16.22],[18.85+.54*j+.36,.24,-17.24],.049,.065,edge)
        bar(RD,[18.85+.44*j,.249,-18.35],[18.85+.44*j,.249,-19.7],.053,.055,plate)
    box(RD,(20.18,.27,-16.6),(.5,.31,.69),old,.061)
    box(RD,(20.18,.43,-16.6),(.55,.067,.72),cu)
    box(RD,(19.16,.178,-16.6),(1.99,.043,.083),ink)
    bar(RD,[20.18,.48,-16.6],[20.18,.88,-16.4],.055,.063,iron)
    box(RD,(20.18,.88,-16.4),(.33,.14,.044),gold)
def outer(z):
    # An asymmetric through bridge: the east truss splays around the turnout
    # and the curved approach, the west truss remains above a straight sill.
    return max(route(z),route(z,True))+1.59
def truss():
    # Muted steel on the largest spans, brighter oxidised enamel on work equipment.
    teal=("365756",2); paint=("51766e",2)
    zs=np.linspace(-7.,-19.,7)
    tops=np.array([3.24,4.21,4.91,5.15,4.91,4.21,3.24])
    sides=[]
    for east in (False,True):
        xs=np.array([outer(z) for z in zs]) if east else np.full_like(zs,17.13)
        arm=np.stack([xs,tops,zs],1)
        feet=np.stack([xs,np.full_like(tops,-.07),zs],1)
        sides.append((arm,feet))
        for j,(p,b) in enumerate(zip(arm,feet)):
            out=1 if east else -1
            girder(BR,b-.28*Y,p,.255,.283,old,teal,Z,.045)
            # Bearing saddles, upper and lower gusset plates with distinct butt joints.
            for anchor,w,h in [(p-.054*Y,.74,.58),(b+.17*Y,.58,.54)]:
                a=anchor+out*.144*X
                box(BR,a,(w,h,.073),cu if j%2==0 else bronze,.109,(Z,Y,-X))
                for x in (-1,1):
                    for y in (-1,1):
                        k=a+.039*out*X+Z*x*(w*.5-.142)+Y*y*(h*.5-.105)
                        rod(VI,k,k+out*X*.031,.049,edge,6,cap=True,caps=nickel)
            if j%2==0:
                bar(BR,p-.405*Y,p+.10*Y,.339,.199,ink,Z)
                if j in (0,6):
                    rod(BR,b+.25*Y,b+.53*Y,.286,bronze,8)
                    rod(BR,b+.526*Y,b+.606*Y,.307,gold,8)
            if not j:continue
            a=arm[j-1];l=feet[j-1]
            girder(BR,a,p,.35,.395,teal,cu)
            girder(BR,l-.18*Y,b-.18*Y,.374,.49,iron,bronze)
            # Varying-height Warren webs, counterbraces on terminal bays.
            low,hi=(l,b) if j%2 else (b,l)
            start=low+.19*Y
            target=hi+Y*((p[1] if j%2 else a[1])-.07)
            bar(BR,start,target,.18,.208,paint,X,.025)
            if j in (1,6):
                cross=low+Y*(a[1] if j%2 else p[1])
                rod(BR,hi+.23*Y,cross,.049,edge,6)
                rod(BR,hi+.23*Y,(hi+.23*Y)*.67+cross*.33,.086,bronze,8)
            # Suspended supply loops alternate heights by bay.
            cable(VI,l+2.94*Y,b+2.94*Y,.023,black,.39 if j%2 else .25,5)
            cable(VI,l+3.02*Y,b+3.02*Y,.017,bronze,.32 if j%2 else .22,5)
        # Masonry pedestals rooted into sloping shoulders, no mid-channel obstruction.
        for z in (-9.,-17.):
            p=vec([outer(z) if east else 17.13,0.,z])
            base=('714733',4)
            ring_sides(BR,[rect(p-Y*2.35,X,Z,1.12,1.23,.105),rect(p-Y*.67,X,Z,.784,.85,.091)],base)
            box(BR,p-Y*.587,(.97,.24,1.02),iron,.063)
            for j in [-1,1]:
                bar(BR,p-.87*Y,p-.29*Y+j*1.14*Z,.165,.19,teal)
            # Banded saddle flange with a floating roller captured between shoes.
            rod(BR,p-Y*.398-X*.336,p-Y*.398+X*.336,.134,cu,8)
    for j, (a,b) in enumerate(zip(sides[0][0],sides[1][0])):
        girder(BR,a,b,.243,.314,old,teal)
        if j in (0,3,6):
            for side in (-1,1):
                p=a if side==1 else b
                bar(BR,p-.78*Y,p+.88*X*side,.104,.128,bronze)
                if j!=3:
                    box(BR,p+.89*X*side-.18*Y,(.55,.21,.24),ink,.063)
                    box(BR,p+.89*X*side-.284*Y,(.405,.05,.19),light)
        if not j:continue
        c,d=sides[0][0][j-1],sides[1][0][j-1]
        bar(BR,a-.09*Y,d-.09*Y,.081,.1,iron)
        bar(BR,b-.043*Y,c-.043*Y,.081,.1,edge)
        # Bottom steel coffers slope with the east chord, not a floating slab.
        qa,qb=sides[0][1][j-1],sides[1][1][j-1]
        qd,qc=sides[0][1][j],sides[1][1][j]
        low=vec([qa,qb,qc,qd])-.189*Y
        high=vec([qa,qb,qc,qd])+.076*Y
        ring_sides(BR,[low,high],old,caps=iron)
        girder(BR,qd-.31*Y,qc-.31*Y,.19,.284,iron,old,flange=.027)
        bar(BR,qa-.244*Y,qc-.244*Y,.117,.101,bronze)
        bar(BR,qb-.25*Y,qd-.25*Y,.112,.117,teal)
    for x in [17.55,18.35,19.34]:
        girder(BR,[x,-.334,-7.],[x,-.334,-19.],.17,.203,ink,plate,flange=.031)
    for x,w in [(17.77,.087),(18.03,.043)]:
        rod(BR,[x,-.559,-7.],[x,-.559,-19.],w,cu if w>.06 else paint)
        for z in np.arange(-7.55,-18.85,-1.8):
            rod(VI,[x,-.559,z+.035],[x,-.559,z-.035],w+.022,iron)
            box(VI,(x,-.41,z),(.044,.29,.062),bronze)
    for z in [-11.,-15.]:
        box(BR,[17.191,-.527,z],(.31,.127,.44),ink,.031)
        box(BR,[17.191,-.597,z],(.246,.03,.346),light)
    # Through-portal number boards, both sides.
    for j in [0,6]:
        s=1 if j==0 else -1
        p=(sides[0][0][j]+sides[1][0][j])*.5+Z*.157*s
        sign(BR,p,X*s,Y,1.26,.526,ink)
        stencil(BR,p+Z*s*.048,X*s,Y,.342,'06',gold)

def gallery():
    # Separate inspection path on the outer cantilever, usable without a jump.
    box(WA,(15.865,-.096,-13.),(2.03,.18,12.18),ink)
    for x in (14.92,16.817):
        box(WA,(x,-.097,-13.),(.16,.216,12.13),teal)
        box(WA,(x,.135,-13.),(.136,.081,12.13),bronze)
        barricade(WA,[x,.007,-6.995],[x,.007,-19.005],1.053,1.5)
        for j,z in enumerate(np.linspace(-7,-19,9)):
            if j in (0,3,6,8) and x<15.0: lamp(WA,(x,1.051,z))
            if j in (0,4,8):
                box(WA,(x,.691,z),(.142,.164,.154),ink)
                box(WA,(x,.684,z),(.16,.067,.158),white)
    for j,z in enumerate(np.linspace(-7.55,-18.45,13)):
        box(WA,(15.86,-.026,z),(1.743,.064,.89),('526169' if j%2 else '465159',7))
        for side in (-1,1):
            box(WA,(15.86+side*.742,.013,z),(.057,.01,.799),gold if j%3!=1 else cream)
            box(VI,(15.86+side*.656,.013,z+.262),(.083,.018,.13),edge)
        if j in (1,6,11):
            p=vec([15.86,.014,z])
            mark(WA,p,X,-Z,.46,.34,cream)
            mark(WA,p+.254*Z,X,-Z,.46,.34,gold)
    # Power socket beside the removable vault barrier (z=-9.6).
    box(WA,(16.813,.668,-9.6),(.15,1.364,.142),old,.035)
    box(WA,(16.813,1.246,-9.6),(.192,.154,.198),cu,.031)
    box(WA,(16.813,1.348,-9.6),(.148,.057,.144),gold)
    # Kick plates, tubular service conduits, anti-slip plated inspection covers.
    for z in np.linspace(-7.0,-19.,7):
        bar(WA,[14.85,-.14,z],[17.26,-.14,z],.147,.141,teal)
        bar(WA,[15.29,-.206,z],[17.03,-.53,z],.081,.098,bronze)
    for x in [14.82,14.91]:
        rod(WA,[x,.37,-6.98],[x,.37,-19.02],.043,cu if x>14.85 else ink,7)
    # South and north service entrances have directional signs and work lights.
    for s,z in [(1,-7.),(-1,-19.)]:
        for x in (14.92,16.817):
            bar(WA,[x,.0,z],[x,2.82,z],.109,.14,teal)
            box(WA,(x,.338,z),(.17,.68,.199),old)
            box(WA,(x,.655,z),(.186,.083,.215),gold)
        box(WA,(15.865,2.76,z),(2.19,.137,.194),cu,.034)
        sign(WA,vec([15.865,2.602,z+.12*s]),X*s,Y,1.84,.476,teal)
        p=vec([15.81,2.60,z+.167*s])
        stencil(WA,p,X*s,Y,.248,'КУЗНЯ' if s==1 else 'МОСТ')
        mark(WA,p+.648*X*s,X*s,Y,.199,.175,gold)
        box(WA,(15.87,2.365,z+.08*s),(.76,.039,.068),white)
        for j in range(6):box(WA,(15.18+.266*j,.012,z+.054*s),(.126,.018,.13),gold)
    # Protect the outside of the curved approach before the gallery.
    barricade(WA,[16.85,0,-7.02],[21.01,0,-6.73],.995)
    barricade(WA,[21.01,0,-6.73],[21.245,0,-5.056],.995)

def signal(idx,p,s):
    p=vec(p)
    box(idx,p+.22*Y,(.34,.47,.34),old,.047)
    rod(idx,p+.39*Y,p+2.45*Y,.094,plate,8)
    for y in [.7,1.15,1.6]:
        rod(idx,p+y*Y,p+(y+.17)*Y,.099,cream,8)
    for a in (-1,1):
        v=p+Y*2.195+Z*a*.11
        box(idx,v,(.424,.987,.176),ink,.15)
        for j in (-1,1):
            b=v+j*.202*Y+.082*Z*a
            rod(idx,b,b+.092*Z*a,.159,iron,10)
            c=('fcbd61',12) if a>0 else ('89be95',13)
            rod(idx,b+.092*Z*a,b+.113*Z*a,.124,c,10,tag=j)
            box(idx,b+.17*Y+Z*.119*a,(.289,.032,.236),ink)
    box(idx,p+2.709*Y,(.418,.037,.515),bronze)
def wheels(idx,p=O):
    # Profiled bogies and axles. The signed local Z coordinate is the rotation
    # tag for shader-driven axle spokes, at wheel centre y=.522.
    p=vec(p)
    for z in (-.694,.694):
        a=p+Z*z+Y*.522
        rod(idx,a-.667*X,a+.667*X,.092,iron,8)
        for j in (-1,1):
            q=a+j*.493*X
            dynamic=z if idx!=ST else 0.
            rod(idx,q,q+.096*j*X,.233,ink,12,tag=dynamic,caps=edge)
            rod(idx,q+X*.095*j,q+X*.119*j,.161,old,10,tag=dynamic)
            rod(idx,q+X*.12*j,q+X*.151*j,.077,cu,8,tag=dynamic)
            if idx!=ST:
                for k in range(4):
                    d=Y*cos(k*pi*.5)+Z*sin(k*pi*.5)
                    b=q+X*.121*j
                    bar(idx,b+d*.08,b+d*.187,.019,.025,gold,tag=dynamic)
            box(idx,p+Z*z+Y*.731+j*.614*X,(.315,.184,.322),plate,.03)
    box(idx,p+Y*.786,(1.38,.185,2.24),ink,.048)
    for j in (-1,1):
        box(idx,p+Y*.805+j*.688*X,(.085,.113,2.12),bronze)
        box(idx,p+Y*.692+j*.675*X,(.111,.148,.69),old,.027)
        for n in (-1,1):
            box(idx,p+Y*.7+j*.73*X+n*Z*.222,(.064,.099,.103),edge)
        box(idx,p+Y*.74+j*Z*1.12,(1.47,.189,.14),burnt,.052)
        for k in [-1,1]:
            box(idx,p+Y*.746+j*Z*1.193+k*X*.471,(.171,.148,.013),cream)
def engine():
    wheels(LO)
    # Chamfered belly, inset radiator, tapered nose and double-glazed windshield.
    box(LO,(0.,.929,0.),(1.55,.169,2.292),old,.043)
    ring_sides(LO,[rect([0.,.956,-.701],X,Z,1.52,.866,.107),
                   rect([0.,1.283,-.67],X,Z,1.534,.882,.114),
                   rect([0.,1.423,-.57],X,Z,1.402,.754,.105)],teal,caps=paint)
    box(LO,(0.,1.165,-1.107),(.805,.294,.078),ink,.062)
    for k in range(6):box(LO,(-.322+k*.128,1.164,-1.154),(.036,.234,.047),edge)
    for j in [-1,1]:
        v=vec([j*.588,1.204,-1.118])
        rod(LO,v,v-.076*Z,.131,bronze,10)
        rod(LO,v-.075*Z,v-.092*Z,.09,white,10)
        box(LO,(.725*j,1.196,-.591),(.085,.113,.786),gold)
    # Cab lower armor, colored waist stripe, fly roof and canted front glass.
    ring_sides(LO,[rect([0.,.983,.197],X,Z,1.511,1.218,.11),
                   rect([0.,1.36,.197],X,Z,1.527,1.345,.118)],teal)
    ring_sides(LO,[rect([0.,1.358,.197],X,Z,1.566,1.384,.123),
                   rect([0.,1.471,.197],X,Z,1.569,1.4,.12)],gold)
    ring_sides(LO,[rect([0.,1.473,.197],X,Z,1.512,1.356,.14),
                   rect([0.,2.095,.229],X,Z,1.302,1.161,.108)],glass)
    for j in [-1,1]:
        for s in [-1,1]:
            bar(LO,[j*.731,1.473,.197+s*.594],[j*.638,2.13,.229+s*.506],.114,.101,cu)
        bar(LO,[j*.759,1.47,.229],[j*.656,2.1,.27],.056,.047,old)
        for h in [1.051,1.219]:
            box(LO,(j*.768,h,.169),(.044,.046,.49),ink)
        for k in range(3):
            box(LO,(j*.777,1.029+.087*k,.576),(.041,.036,.196),old)
        box(LO,(j*.813,.855,.047),(.095,.076,.984),edge)
        for k in [-1,1]:
            bar(LO,[j*.788,.823,k*.451],[j*.812,1.379,k*.451],.034,.034,cream)
        rod(LO,[j*.814,1.376,-.447],[j*.814,1.376,.448],.024,gold,6)
    bar(LO,[0.,1.476,-.488],[0.,2.11,-.353],.071,.067,old)
    box(LO,(0.,2.094,.233),(1.613,.12,1.471),ink,.056)
    box(LO,(0.,2.163,.23),(1.514,.103,1.404),cu,.045)
    box(LO,(0.,2.237,.241),(.891,.089,.901),old,.042)
    for i in range(4):
        box(LO,(0.,2.289,.008+i*.153),(.76,.067,.045),plate)
    box(LO,(0.,2.038,-.499),(.556,.085,.092),white)
    box(LO,(0.,1.141,.962),(1.354,.344,.325),teal,.06)
    rod(LO,[.461,1.301,.994],[.461,2.05,.994],.078,ink,8)
    rod(LO,[.461,1.993,.994],[.461,2.084,.994],.093,edge,8)
    for j in [-1,1]:
        box(LO,(j*.514,1.138,1.125),(.19,.082,.016),amber)
        box(LO,(j*.477,.589,-1.159),(.415,.103,.162),iron,.032)
    # Narrow gold wiper arms, orange visors and marked equipment boxes.
    for side in [-1,1]:
        bar(LO,[.147*side,1.502,-.508],[.417*side,1.856,-.424],.027,.024,ink)
        bar(LO,[.201*side,1.756,-.442],[.521*side,1.93,-.414],.027,.027,black)
        box(LO,(side*.53,1.051,-1.092),(.287,.062,.109),gold)
        box(LO,(side*.761,1.195,.199),(.046,.239,.678),ink)
        stencil(LO,vec([side*.793,1.195,.199]),-Z*side,Y,.156,'М06',cream)
    box(LO,(0.,.73,1.228),(.211,.156,.226),black)
    box(LO,(0.,.738,1.348),(.242,.166,.094),edge)
def hopper():
    wheels(HO)
    box(HO,(0.,.729,-1.238),(.185,.136,.337),black)
    box(HO,(0.,.738,-1.399),(.219,.159,.056),edge)
    box(HO,(0.,.904,.0),(1.472,.129,2.09),old,.033)
    for j in (-1,1):
        rod(HO,[-.72,1.056,j*.776],[-.72,1.056,j*1.027],.113,cu,8)
        box(HO,(-.694,.953,j*.848),(.163,.188,.175),plate)
        box(HO,(.55,.991,j*.754),(.218,.164,.196),iron)
    # Tipping bin: double shell, interior floor and folded over riveted rim.
    base=rect([0.,1.016,0.],X,Z,1.176,1.756,.155)
    lip=rect([0.,1.778,0.],X,Z,1.696,2.192,.18)
    bed_inner=rect([0.,1.085,0.],X,Z,1.059,1.646,.155)
    lip_inner=rect([0.,1.799,0.],X,Z,1.563,2.077,.18)
    ring_sides(OD,[base,lip],burnt,False)
    for j in range(8):
        k=(j+1)%8
        face(OD,[lip[j],lip_inner[j],lip_inner[k],lip[k]],gold,Y)
        face(OD,[lip_inner[j],lip_inner[k],bed_inner[k],bed_inner[j]],iron,-lip_inner[j]+Y*1.8)
    face(OD,bed_inner,ink,Y)
    face(OD,base,bronze,-Y)
    for j in (-1,1):
        for z in [-.793,-.26,.26,.793]:
            bar(OD,[j*.606,1.037,z*.89],[j*.858,1.768,z+.081*np.sign(z)],.063,.075,cu)
        bar(OD,[j*.85,1.761,-.944],[j*.85,1.761,.944],.076,.095,iron)
        box(OD,(j*.61,1.063,0),(.069,.111,1.534),bronze)
        box(OD,(j*.793,1.481,0.),(.093,.38,.479),old,.031)
        stencil(OD,vec([j*.846,1.477,0.]),-Z*j,Y,.209,'06',cream)
        for x in (-1,1):
            bar(OD,[x*.454,1.039,j*.866],[x*.641,1.763,j*1.11],.058,.07,cu)
        bar(OD,[-.698,1.764,j*1.09],[.698,1.764,j*1.09],.055,.084,iron)
    # The load grows from the visible inner bed, never through the side shell.
    ring_sides(WAKE,[rect([0.,1.084,0.],X,Z,1.034,1.566,.12),
                     rect([0.,1.66,0.],X,Z,1.362,1.865,.18)],('75402a',6))
    for _ in range(32):
        x,z=pr.uniform([-.538,-.733],[.538,.733])
        h=1.645+.152*max(0.,1.-(x/.56)**2-(z/.81)**2)
        chip(WAKE,(x,h,z),(.19,pr.uniform(.114,.272),.255),pigment([cu,bronze,teal,('864c32',6),('864c32',6)][pr.integers(5)],pr.uniform(.83,1.25)))
def parked():
    # A non-powered provisions flatcar parked on the sorting spur.
    p=vec([20.97,0.,-23.739])
    wheels(ST,p)
    box(ST,p+.913*Y,(1.511,.149,2.29),tie)
    for j in [-1,1]:
        a=p+Z*.527*j+Y*1.403
        box(ST,a,(1.305,.829,.949),paint if j==1 else bronze,.073)
        for k in [-1,1]:
            box(ST,a+Z*.263*k,(1.352,.873,.088),ink)
            for s in (-1,1):
                box(ST,a+Z*.256*k+X*.685*s,(.028,.193,.172),cu)
        box(ST,a+Y*.398,(1.357,.056,.934),old)
        box(ST,a+Y*.032+X*.653,(.076,.378,.321),cream)
        for x in (-1,1):
            bar(ST,p+.94*Y+j*.958*Z+.72*x*X,p+1.665*Y+j*.958*Z+.72*x*X,.067,.071,teal)
def south():
    p=vec([22.49,0.,2.72])
    # A four-legged self-feeding ballast gantry supplied from the station side.
    for side in (-1,1):
        for j in (-1,1):
            a=p+1.135*X*side+1.045*Z*j
            box(SO,a+.166*Y,(.406,.421,.416),iron,.063)
            girder(SO,a+.347*Y,a+4.58*Y,.202,.215,teal,cu,Z,.031)
            box(SO,a+.687*Y,(.229,.204,.255),gold)
            bar(SO,a+2.41*Y,a+3.298*Y-.64*Z*j,.108,.127,plate)
        a=p+1.135*X*side
        for j in (2.88,4.421):bar(SO,a+j*Y-1.22*Z,a+j*Y+1.22*Z,.213,.204,old)
        bar(SO,a+.4*Y-.97*Z,a+2.58*Y+.97*Z,.117,.124,paint)
    for y in [3.026,4.52]:
        for j in [-1,1]:girder(SO,p-1.24*X+y*Y+j*1.06*Z,p+1.24*X+y*Y+j*1.06*Z,.178,.21,ink,bronze)
    ring_sides(SO,[rect(p+2.419*Y,X,Z,.519,.586,.116),
                   rect(p+3.47*Y,X,Z,2.117,1.96,.291),
                   rect(p+4.69*Y,X,Z,2.128,1.97,.285)],teal)
    for h in [3.47,4.22,4.66]:
        ring_sides(SO,[rect(p+h*Y,X,Z,2.183,2.033,.291),rect(p+(h+.076)*Y,X,Z,2.182,2.033,.291)],cu,False)
    for k in [-1,1]:
        a=p+Z*k*1.02+Y*3.897
        sign(SO,a,k*X,Y,1.411,.476,ink)
        stencil(SO,a+.047*k*Z,k*X,Y,.25,'РУДА',cream)
        for x in [-1,1]:box(SO,p+X*x*.956+2.873*Y+Z*k*1.06,(.258,.116,.206),light)
    for i in range(18):
        x,z=pr.uniform([-.775,-.69],[.775,.69])
        chip(SO,p+x*X+z*Z+Y*4.63,(.306,.336,.356),pigment(bronze,pr.uniform(.61,1.37)))
    box(SO,p+2.433*Y,(.641,.179,.671),ink,.035)
    for j in [-1,1]:
        box(SO,p+2.302*Y+X*j*.163,(.315,.099,.598),gold,tag=5.*j)
        bar(SO,p+2.439*Y+X*j*.29,p+2.773*Y+X*j*.517,.09,.08,plate)
    box(SO,(23.914,.649,2.716),(.662,1.379,5.837),old,.119)
    box(SO,(23.914,1.318,2.716),(.679,.171,5.857),plate)
    barricade(SO,[24.135,1.389,.94],[24.135,1.389,5.43],.892)
    barricade(SO,[21.302,0.,1.62],[21.302,0.,5.74])
    barricade(SO,[21.302,0.,5.74],[24.117,0.,5.74])
    # Industrial drop ladder, workman's gate and loop of supply cable.
    for z in [4.315,4.757]:
        bar(SO,[23.46,.058,z],[23.46,1.92,z],.055,.064,ink)
    for y in np.arange(.17,1.91,.262):bar(SO,[23.46,y,4.314],[23.46,y,4.759],.061,.055,cu)
    cable(SO,[23.62,4.478,3.745],[24.135,2.21,5.43],.036,black,.49)
    signal(SO,[23.778,0.,-.832],1)
    lamp(SO,[21.338,1.02,5.697])
    for i in range(13):
        # Local coordinates in the animated loading plume; mass never enters bag/economy.
        x,z=pr.uniform([-.139,-.176],[.139,.176])
        chip(LOAD,(x,i/13.,z),(.095,.126,.117),pigment(bronze if i%4 else cu,pr.uniform(.74,1.51)),i/13.)
def north():
    # Sorting yard sidewalk; raised level zero apron, then gravity-fed charge trough.
    barricade(NO,[16.85,0.,-19.],[16.85,0.,-21.047])
    barricade(NO,[16.85,0.,-22.575],[16.85,0.,-25.911])
    barricade(NO,[16.85,0.,-25.911],[21.619,0.,-25.911])
    box(NO,[17.124,.225,-22.423],[.656,.516,6.945],old,.065)
    box(NO,[17.124,.493,-22.423],[.753,.092,6.96],edge)
    signal(NO,[17.282,.525,-19.395],-1)
    lamp(NO,[16.858,1.071,-25.851])
    p=vec([16.97,0.,-21.8])
    # Tip receiver with open dark bowl independent of the rail car.
    lo=rect([17.334,.548,-21.8],X,Z,.476,1.208,.095)
    hi=rect([17.494,.961,-21.8],X,Z,1.057,2.065,.11)
    ring_sides(NO,[lo,hi],bronze,False)
    face(NO,hi,ink,Y)
    for k in [-1,1]:bar(NO,[17.071,.981,-21.8+k*.984],[17.92,.981,-21.8+k*.984],.074,.064,gold)
    box(NO,[17.945,.983,-21.8],[.091,.057,1.842],cu)
    # Cage elevator: two paired guide rails, external carrier, sprockets and free return.
    box(NO,p+.189*Y,(.984,.447,1.478),iron,.053)
    for j in [-1,1]:
        a=p+Z*j*.578
        for i in [-1,1]:
            girder(NO,a+X*i*.333+.312*Y,a+X*i*.333+4.9*Y,.127,.152,teal,old,Z,.028)
        for k in [1.157,2.853,4.572]:
            box(NO,a+Y*k,(.898,.14,.173),cu)
        for k in [1.2,2.86]:
            bar(NO,a+X*.289+k*Y,a-X*.289+(k+1.468)*Y,.071,.061,bronze)
        for h in [.924,4.525]:
            rod(NO,p+Y*h+Z*.361*j,p+Y*h+Z*.473*j,.343,old,12)
            rod(NO,p+Y*h+Z*.474*j,p+Y*h+Z*.511*j,.198,cu,10)
    box(NO,p+2.732*Y,(.54,3.66,.49),ink)
    box(NO,p+4.964*Y,(1.018,.254,1.477),teal,.112)
    box(NO,p+5.144*Y,(.82,.181,1.272),bronze,.05)
    for j in [-1,1]:box(NO,p+Y*4.874+Z*j*.772,(.627,.104,.081),light)
    # Raised transverse conveyor, graphite open sides and triangulated carrying frames.
    ez=p[2];x0=12.05;x1=16.754
    box(NO,[14.41,3.962,ez],[4.781,.156,.765],('282f34',14))
    for j in [-1,1]:
        a=vec([x0,3.676,ez+j*.44])
        b=vec([x1,3.676,ez+j*.44])
        girder(NO,a,b,.149,.128,ink,cu,flange=.031)
        bar(NO,a+Y*.51,b+Y*.51,.106,.107,teal)
        # Triangular cleats with channel rollers.
        for k in range(10):
            l=a+(b-a)*k/10
            r=l+(b-a)*.10
            bar(NO,l+.516*Y*(k%2),r+.516*Y*(1-k%2),.05,.074,old)
            rod(NO,l+.201*Y-.096*Z*j,l+.201*Y+.051*Z*j,.095,plate,7,caps=cu)
        cable(NO,a-.07*Y,b-.058*Y,.021,ink,.266,10)
        bar(NO,p+2.86*Y+j*Z*.578,b-1.154*X,.119,.157,teal)
    ring_sides(NO,[rect([12.05,3.505,ez],X,Z,.496,.543,.074),
                   rect([12.05,3.961,ez],X,Z,.891,.947,.092)],burnt,False)
    box(NO,[12.05,3.941,ez],[.841,.091,.871],ink)
    for i in [-1,1]:box(NO,[12.05,3.914,ez+.473*i],[.82,.116,.076],gold)
    # Waiting freight labels, side status strip.
    sign(NO,p-X*.48+4.932*Y,Z,Y,.981,.394,old)
    stencil(NO,p-X*.528+4.940*Y,Z,Y,.192,'ЦЕХ',cream)
    # West-facing bucket guide stays outside the transfer enclosure and clears the sign.
    for j in [-1,1]:
        v=p-X*.536+j*Z*.418
        bar(NO,v+.174*Y,v+4.08*Y,.061,.062,old)
        bar(NO,v+.367*Y,v+.367*Y+.361*X,.072,.077,bronze)
        bar(NO,v+3.569*Y,v+3.569*Y+.361*X,.072,.077,bronze)
    # The guided carrier rises to conveyor level, empties and returns.
    q=vec([-.0,0.,0.])
    box(ELEV,q+.009*Y,(.453,.071,.664),old)
    for k in [-1,1]:
        box(ELEV,q+.123*Y+.287*Z*k,(.438,.223,.067),bronze)
        box(ELEV,q+.117*Y+X*.196*k,(.063,.218,.643),teal)
    for i in range(10):
        x,z=pr.uniform([-.11,-.194],[.114,.189])
        chip(ELEV,(x,.229,z),(.117,.154,.129),pigment(cu if i%4==0 else bronze,pr.uniform(.84,1.2)),9.)
    for i in range(15):
        x,z=pr.uniform([-.171,-.26],[.171,.26])
        chip(FEED,(x,0.,z),(.10,.144,.171),pigment(cu if i%3==0 else bronze,pr.uniform(.86,1.3)),2.+i/15.)
    for i in range(12):
        x,z=pr.uniform([-.071,-.694],[.047,.694])
        chip(CH,(x,0.,z),(.119,.143,.129),pigment(cu if i%4==0 else bronze,pr.uniform(.81,1.24)),4.+i/12.)
def packed(a,code):
    a=np.asarray(a)
    if code==30:a=a.ravel().astype('<i4')
    elif code==29:a=a.ravel().astype('u1')
    else:a=a.astype('<f4')
    return struct.pack('<III',8+a.nbytes,code,len(a))+a.tobytes()
def map_data():
    # A packed multiscale oxidation/scratches/pitting surface; seamless UV wrap.
    y,x=np.mgrid[:128,:128]
    def octave(i,j):
        return ndi.map_coordinates(pr.normal(0.,1.,(i,j)),[y*i/128.,x*j/128.],mode='grid-wrap')
    dust=octave(6,6)*.57+octave(16,16)*.34+octave(43,43)*.25+octave(105,105)*.19
    scuff=.34*octave(98,6)+.33*octave(88,21)+.21*octave(58,51)
    scars=octave(18,18)*.49+octave(53,53)*.22+octave(116,111)*.28
    fine=pr.uniform(0.,1.,x.shape)
    arr=np.clip(np.stack([.51+dust*.308,.51+scuff*.383,.5+scars*.4,fine],2),0.,1.)
    return packed((255.*arr).astype(np.uint8),29)
def export():
    # Baked arc-length table. Runtime uses the same centre line as the rails;
    # the two bodies are sampled by wheelbase, not independently tweened.
    z=np.linspace(2.72,-26.28,581)
    x=route(z)
    chainage=np.r_[0.,np.cumsum(np.hypot(np.diff(x),np.diff(z)))]
    paths=np.stack([x,chainage,z],axis=1)
    assert np.isclose(paths[490,2],-21.78)
    payload=map_data()+packed(paths,36)+struct.pack('<I',len(mat))
    n_tri=0
    for idx,objects in sorted(mat.items()):
        pos=[];norms=[];cols=[];tags=[];indices=[]
        count=0
        for face_pts,n,rgb,kind,tag in objects:
            nvert=len(face_pts)
            pos.extend(face_pts);norms.extend([n]*nvert)
            cols.extend([[*rgb,1.]]*nvert);tags.extend([[kind,tag]]*nvert)
            for k in range(1,nvert-1):
                indices.extend([count,count+k+1,count+k])
            count+=nvert
        print('batch',idx,'verts',len(pos),'triangles',len(indices)//3)
        points=np.round(np.asarray(pos)*4096.)/4096.
        assert np.all(np.isfinite(points)) and np.all(np.isfinite(norms))
        tri=points[np.asarray(indices).reshape(-1,3)]
        a,b,c=tri.transpose(1,0,2)
        area2=np.linalg.norm(np.cross(b-a,c-a),axis=1)
        assert area2.min()>.000001,(idx,area2.min())
        n_tri+=len(indices)//3
        payload+=struct.pack('<I',idx)
        for arr,code,q in [(points,36,4096),(norms,36,256),(cols,37,255),(tags,35,2048)]:
            payload+=packed(np.round(np.asarray(arr)*q)/q,code)
        payload+=packed(indices,30)
    out=struct.pack('<4sI',b'CR06',len(payload))+zlib.compress(payload,9)
    Path('qa').mkdir(exist_ok=True)
    Path('qa/cpr_rail.bin').write_bytes(out)
    print('triangles',n_tri,'bytes',len(out),'raw',len(payload))
if __name__=='__main__':
    track();truss();gallery();engine();hopper();parked();south();north()
    export()
