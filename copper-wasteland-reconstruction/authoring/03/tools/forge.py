"""Oxide Basin • R03. Hand-built survey equipment, swarf and road wear.
Authoring-only, no run-time geometry generation. Godot uses clockwise faces.
Coordinates in metres: +X east, +Z south; foundation is the dry-bed triangle
sampled in the accepted W1 kit, NOT the gallery surface.
"""
from math import pi,sin,cos,floor,sqrt,hypot,atan2
from contextlib import contextmanager
from pathlib import Path
from collections import Counter
import struct,json,random
import numpy as np
from scipy.ndimage import gaussian_filter
W=Path(__file__).resolve().parents[1]
D=W/'proofs'
grid=np.fromfile(D/'grid.bin','<f4').reshape(97,105).astype(float)
shapes=json.load(open(D/'shapes.json'))
targets=[((s[0]+s[3])*.5,(s[2]+s[5])*.5) for _,l,s in shapes if l==2]+[(x,-18.74) for x in (2.27,4.02,5.39,6.74)]
def h(x,z):
    u=min(103.999,max(0,2*x+52));v=min(95.999,max(0,2*z+66))
    i,j=floor(u),floor(v);u-=i;v-=j
    if u+v<=1:return grid[j,i]*(1-u-v)+grid[j,i+1]*u+grid[j+1,i]*v
    return grid[j+1,i+1]*(u+v-1)+grid[j,i+1]*(1-v)+grid[j+1,i]*(1-u)
def rgb(s):return np.array(list(bytes.fromhex(s)),float)/255. if isinstance(s,str) else np.asarray(s)
def A(*p):return np.asarray(p,dtype=float)
def unit(v):return v/max(1e-15,np.linalg.norm(v))
rng=random.Random(0x3A764);r=rng.uniform;pick=rng.choice
X,Y,Z=np.eye(3)
O=A(0,0,0)
def turn(a):return np.array([[cos(a),0,sin(a)],[0,1,0],[-sin(a),0,cos(a)]])
def orient(s):return np.array(s).T
def axis(n):
    n=unit(n)
    x=unit(np.cross(Y,n) if abs(n[1])<.95 else np.cross(n,Z))
    return x,np.cross(n,x)
class Tile:
    def __init__(self,key):
        self.key=key; self.v=[]; self.i=[[],[],[]];self.seen={}
    def emit(self,p,n,c,k,mip):
        ids=[]
        for v,nor,col in zip(p,n,c):
            q=tuple(np.r_[v,nor,col,1.,k,0.].astype('<f4'))
            ix=self.seen.get(q)
            if ix is None:ix=len(self.v);self.v.append(q);self.seen[q]=ix
            ids.append(ix)
        for j in range(1,len(ids)-1):
            for i in range(mip,3):self.i[i].extend((ids[0],ids[j+1],ids[j]))
tiles={}
starts=[]
def tile(name):
    global T
    T=tiles.setdefault(name,Tile(name))
mip=0
basis=np.eye(3);origin=O
@contextmanager
def frame(p=O,yaw=0.,lod=None):
    global mip,basis,origin
    old=mip,basis,origin
    origin=origin+basis@np.array(p)
    basis=basis@(turn(yaw) if np.isscalar(yaw) else yaw)
    if lod is not None:mip=max(lod,mip)
    try:yield
    finally:mip,basis,origin=old
def place(x,z,yaw=0.,extra=0.,lod=None):
    return frame(A(x,h(x,z)+extra,z),yaw,lod)
def face(p,c,k=0.,n=None,a=None,lod=0):
    p=np.array(p);c=rgb(c)
    normal=np.cross(p[1]-p[0],p[2]-p[0])
    if np.linalg.norm(normal)<1e-10:return
    normal=unit(normal)
    if c.ndim==1:c=np.tile(c,(len(p),1))
    if n is None:n=normal
    n=np.array(n)
    if n.ndim==1:n=np.tile(n,(len(p),1))
    if a is not None and np.dot(a,normal)<0:
        p=p[::-1];c=c[::-1]
        n=n[::-1] if np.dot(n[0],normal)<0 else -n[::-1]
    target=tiles['WindReads'] if k < -.5 else T
    target.emit(origin+p@basis.T,n@basis.T,np.clip(c,0.,1.),k,max(lod,mip))
def panel(p,u,v,c,k=1.):
    face([p-u-v,p+u-v,p+u+v,p-u+v],c,k)
def box(p,d,c,k=1.,lid=False):
    p=np.array(p);ax=np.diag(np.array(d)/2.)
    for j,a in enumerate(ax):
        u,v=ax[(j+1)%3],ax[(j+2)%3]
        panel(p+a,u,v,c,k)
        if not lid or j!=1:panel(p-a,u,-v,rgb(c)*(.67 if j==1 else .93),k)
def octplate(p,d,b,c,k=1.,base=False):
    """Forged clipped corners, crushed rim catches the dusk backlight."""
    p=np.asarray(p);w,t,l=np.array(d)/2.
    points=[(-w+b,-l),(-w,-l+b),(-w,l-b),(-w+b,l),(w-b,l),(w,l-b),(w,-l+b),(w-b,-l)]
    lo=[p+A(x,-t,z) for x,z in points]
    hi=[p+A(x,t,z) for x,z in points]
    face(hi,c,k,a=Y)
    if base:face(lo,rgb(c)*.65,k,a=-Y)
    for j in range(8):face([lo[j-1],lo[j],hi[j],hi[j-1]],rgb(c)*(1.12 if j%2==0 else .88),k,a=lo[j-1]+lo[j]-2*p+Y*2*t)
def tube(a,b,ra,c,k=1.,m=7,rb=None,caps=2,smooth=False):
    a,b=np.array(a),np.array(b);n=unit(b-a);u,v=axis(n)
    rb=ra if rb is None else rb
    uv=[u*cos(2*pi*j/m)+v*sin(2*pi*j/m) for j in range(m)]
    lo=[a+d*ra for d in uv];hi=[b+d*rb for d in uv]
    for j in range(m):
        ns=[uv[j-1],uv[j],uv[j],uv[j-1]] if smooth else None
        face([lo[j-1],lo[j],hi[j],hi[j-1]],c,k,ns)
    if caps:face(hi,c,k,a=n)
    if caps==2:face(lo,rgb(c)*.84,k,a=-n)
def hose(points,radius,c,k=1.,m=6):
    """Mitered cable without floating ends. Transport the normal along the bend."""
    p=np.asarray(points);ds=[unit(d) for d in np.diff(p,axis=0)];U,V=axis(ds[0]);old=None
    for i,o in enumerate(p):
        n=unit(ds[max(i-1,0)]+ds[min(i,len(ds)-1)])
        U=unit(U-n*np.dot(U,n));V=np.cross(n,U)
        uv=[U*cos(2*pi*j/m)+V*sin(2*pi*j/m) for j in range(m)]
        loop=[o+radius*d for d in uv]
        if old is not None:
            for j in range(m):
                face([old[j-1],old[j],loop[j],loop[j-1]],c,k,[ns[j-1],ns[j],uv[j],uv[j-1]])
        old,ns=loop,uv
def link(a,b,w,d,c,k=1.):
    a,b=np.array(a),np.array(b)
    u=unit(b-a);v=unit(np.cross(u,Y) if abs(u[1])<.96 else np.cross(X,u))
    with frame((a+b)*.5,orient([u,np.cross(v,u),v])):box(O,(np.linalg.norm(b-a),w,d),c,k)
def ring(p,n,ro,ri,t,c,k=1.,m=12,open_bottom=True):
    n=unit(n);u,v=axis(n)
    a=np.asarray(p)-n*(t*.5);b=a+n*t
    D=[u*cos(2*pi*j/m)+v*sin(2*pi*j/m) for j in range(m)]
    for j in range(m):
        l,r=D[j-1],D[j]
        face([a+l*ro,a+r*ro,b+r*ro,b+l*ro],c,k,[l,r,r,l])
        face([a+r*ri,a+l*ri,b+l*ri,b+r*ri],rgb(c)*.61,k,[-r,-l,-l,-r])
        face([b+l*ro,b+r*ro,b+r*ri,b+l*ri],rgb(c)*1.1,k,a=n)
        if not open_bottom:face([a+l*ro,a+r*ro,a+r*ri,a+l*ri],rgb(c)*.75,k,a=-n)
def stud(p,n=Y,s=.024,col='ba916e'):
    tube(np.asarray(p)-n*.003,p+n*s*.71,s,col,1.,6,caps=1)
def bearing(x,z,angle):
    """Tangent shoe for inclined ground; objects sink where the bed bends."""
    u=turn(angle)@X
    a=(h(x+.05,z)-h(x-.05,z))/.1;b=(h(x,z+.05)-h(x,z-.05))/.1
    n=unit(A(-a,1.,-b));u=unit(u-n*np.dot(n,u))
    return orient([u,n,np.cross(u,n)])
def grounded(x,z,angle=0.,extra=0.,lod=None):
    return frame(A(x,h(x,z)+extra,z),bearing(x,z,angle),lod)
def land(x,z,offset):return A(x,h(x,z)+offset,z)
def clip(poly,idx,cut):
    """Clip stamps on every Basin triangle, no levitating sheets over the creek."""
    left=[];right=[]
    def dist(p):return (p[idx] if idx<2 else p[0]+p[1])-cut
    prev=poly[-1];d=dist(prev)
    for p in poly:
        f=dist(p)
        if (f>1e-8 and d< -1e-8) or (d>1e-8 and f< -1e-8):
            t=prev+(p-prev)*(d/(d-f));left.append(t);right.append(t)
        if f<1e-8:left.append(p)
        if f> -1e-8:right.append(p)
        prev,d=p,f
    return [a for a in [left,right] if len(a)>2]
def stamp(points,col,offset=.005,k=0.,lod=0):
    p=np.array(points)
    corners=[h(x,z) for x,z in p]
    curves=[p]
    if any(abs(a)>.0001 for a in corners):
        for axis_index in range(3):
            vals=p[:,axis_index] if axis_index<2 else p.sum(1)
            for cut in range(floor(min(vals)*2+1e-6)+1,floor(max(vals)*2-.000001)+1):
                curves=[sub for poly in curves for sub in clip(poly,axis_index,.5*cut)]
    for poly in curves:
        face([land(x,z,offset) for x,z in poly],col,k,a=Y,lod=lod)
def shadow(x,z,u,v,yaw=0.,offset=.0035,c='694638',lod=1):
    ca,sa=cos(yaw),sin(yaw)
    stamp([(x+ca*u*cos(t)+sa*v*sin(t),z-sa*u*cos(t)+ca*v*sin(t)) for t in np.arange(8)*pi/4],c,offset,0.,lod)
# 0: unglazed earth; 1: ferrous; 2: copper/bronze; 3: verdigris glaze; 4: rubber; 5: enamels.
black='262830';dark='38363a';iron='505056';steel='807b72';cu='b96538';brass='d2914b';verd='39736d';sand='d59769';chalk='e4c8a0';rust='904a36';grey='5b5e5e';lemon='e6a344'
def wing(x,z,span,width,ang,col='7d503b',size=.016):
    """A branching, tapered fracture with a displaced light-facing edge."""
    p=A(x,z)
    pts=[p];s=int(6+span*2.);a=ang
    for i in range(s):
        a=.55*(a+ang)+r(-.7,.7)
        p=p+A(cos(a),sin(a))*r(.82,1.12)*span/s
        pts.append(p)
    for i,(p,q) in enumerate(zip(pts,pts[1:])):
        u=unit(q-p);v=A(-u[1],u[0])
        w=size*sqrt(max(.015,sin((i+.23)*pi/s)))*width
        stamp([p-v*w,q-v*w*.4,q+v*w*.54,p+v*w*.7],col,.005,0.,1)
        if i%4!=3:stamp([p+v*w*.7,q+v*w*.54,q+v*w*.96,p+v*w*1.3],'c88b5c',.005,0.,2)
    if span>1.4:
        for j in [2,s-3]:
            wing(*pts[j],span*r(.18,.34),width*.48,ang+(1.04 if j==2 else -.64),col,size)
def chip(x,z,size,depth,col,ang,ore=False,buried=0.,lod=0):
    """Fracture with finite rim, canted top, and optional exposed ore seam."""
    if size<.081:lod=max(lod,2)
    elif size<.17:lod=max(lod,1)
    b=rgb(col)
    with grounded(x,z,ang,-buried,lod):
        d=r(.39,.83);ta=r(-.15,.14);tb=r(-.12,.11)
        if size<.091:
            p=[A(-size*.51,-depth*.18,-size*.21),A(-size*.25,-depth*.21,size*.32),A(size*.58,-depth*.23,size*.18),A(size*.18,-depth*.29,-size*.32)]
            top=A(ta*size,depth,tb*size)
            for i in range(4):face([p[i-1],p[i],top],b*r(.8,1.),2. if ore else 0.)
            return
        n=6 if size>.21 else 4
        rim=[];caps=[]
        for j in range(n):
            t=-2*pi*(j+r(-.105,.105))/n
            xx=size*r(.44,.63)*cos(t);zz=size*d*r(.42,.6)*sin(t)
            rim.append(A(xx,-max(.021,depth*.38),zz))
            caps.append(A(xx*.73+ta*size,depth+ta*xx+tb*zz,zz*.69))
        face(caps,b*r(1.,1.2),0.,a=Y)
        seam=rng.randrange(n)
        for j in range(n):
            lo,hi=rim[j-1],rim[j]
            p,q=caps[j-1],caps[j]
            if ore and (j-seam)%n in (0,1,2):
                e,f=lo*.49+p*.51,hi*.49+q*.51
                e2,f2=lo*.33+p*.67,hi*.33+q*.67
                for a,d,g,l,shade,metal in [(lo,hi,f,e,b*.68,0.),(e,f,f2,e2,pick([cu,brass,'6c9b80']),2.),(e2,f2,q,p,b*.91,0.)]:face([a,d,g,l],shade,metal,a=p+q-Y*p[1]*2)
            else:face([lo,hi,q,p],b*r(.7,.93),0.,a=hi+lo+Y*depth)
def drift(x,z,l,w,yaw,peak,col='bd7953'):
    """Wind-lips taper into the real terrain, with a steep lee face and a
    long windward tail. This is never an extra traversable high dune."""
    rows=[]; tone=rgb(col)
    for i in range(6):
        t=i/5;along=(t-.5)*l; across=sin(pi*t)**.77
        a=.114*w*sin(t*7.32)+.19*t*w
        points=[]
        for j,v in enumerate([-.5,-.2,.16,.5]):
            b=v*w*across*r(.92,1.04)+a
            p=x+cos(yaw)*along+sin(yaw)*b;q=z-sin(yaw)*along+cos(yaw)*b
            points.append(land(p,q,[-.019,peak*.44*across,peak*across,-.023][j] if i not in [0,5] else -.023))
        rows.append(points)
    for i in range(1,6):
        for j in range(3):
            a,b=rows[i-1][j:j+2];c,d=rows[i][j:j+2]
            for tri in [(a,b,d),(a,d,c)]:
                face(tri,tone*[.86,1.,.78][j],-2.,a=Y)
def wash(x,z,ang,span,wide,amount=13,ore=False,main=.37,loose=.095):
    """Stone shoulders thinning out along the former water line."""
    pal=['985841','ab6344','bf805a','734538','884938','b67952','d09766']
    if ore:pal+=['744739','684137','6f6755','4f554e']
    if main>.16:
        drift(x,z,span*.98,wide*.87,ang,.061)
    for i in range(amount):
        u=r(-.48,.48);v=r(-.48,.48)*(1-2.72*u*u)
        t=u*span;s=v*wide
        a=x+cos(ang)*t+sin(ang)*s;b=z-sin(ang)*t+cos(ang)*s
        if min(hypot(a-i,b-j) for i,j in targets)<.65:continue
        sz=(main*r(.62,1.24) if i<3 else loose*r(.36,1.92))*(1.-.52*abs(u)-.36*abs(v))
        d=sz*r(.19,.5)
        if i<3 and main>.29:
            shadow(a,b,sz*.55,sz*.34,ang,.004,'7c4c38',1)
        chip(a,b,sz,d,pick(pal),ang+r(-.89,.82),ore and r(0,1)>.48 and sz>.06)
    if ore:
        for j in range(amount//3):
            u=r(-.41,.44)*span;v=r(-.38,.41)*wide
            a=x+u*cos(ang)+v*sin(ang);b=z-u*sin(ang)+v*cos(ang)
            chip(a,b,r(.055,.087),r(.021,.055),pick([cu,brass,verd,'b29164']),r(-pi,pi),True)
def path(points,step):
    from scipy.interpolate import PchipInterpolator
    p=np.array(points)
    lengths=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    cr=PchipInterpolator(lengths,p)
    for t in np.arange(0.,lengths[-1],step):
        u=unit(cr(t+.027)-cr(t-.027));v=A(-u[1],u[0])
        yield cr(t),u,v,sin(pi*t/lengths[-1])
def rut(points,axle=1.24,width=.19,pitch=.226):
    """Interrupted pair of chipped tyre impressions with a shoulder lip,
    offset along the wheelbase. Not a decal or an extra terrain layer."""
    for i,(p,u,v,g) in enumerate(path(points,pitch)):
        for sign in [-1,1]:
            if g<r(.02,.28) or rng.random()<.104:continue
            centre=p+sign*v*(axle*.5+r(-.013,.013))
            w=width*r(.85,1.1)
            shade=rgb(pick(['975f43','b07853','9f6648']))*(1.1-.13*g)
            a=centre-v*w*.48-u*pitch*.12;b=centre+v*w*.48-u*pitch*.12
            c=centre+u*pitch*.28
            for side in [-1.,1.]:
                d=c+side*v*w*.48-u*pitch*.344
                stamp([c-u*pitch*.38,d-u*pitch*.39,d,c],shade,.006,-1.,0 if i%3 else 1)
            if not i%3:stamp([a+v*w*.04,a-u*pitch*.31,a-v*w*.15-u*pitch*.36,a-v*w*.14],'e2b078',.006,0.,2)
            if i%4:
                d=centre+v*w*.56
                stamp([d-u*pitch*.54,d+u*pitch*.4,d+u*pitch*.23+v*.023,d-u*pitch*.45+v*.022],'c59466',.006,0.,1)
def steps(points,pitch=.52):
    """Splayed right and left boots; heel, two worn chevron pads and toe."""
    for j,(p,u,v,g) in enumerate(path(points,pitch)):
        if rng.random()>.86:continue
        s=1-2*(j%2)
        a=p+v*s*r(.077,.142)+u*r(-.035,.035)
        yaw=s*r(.03,.24)
        u,v=u*cos(yaw)+v*sin(yaw),v*cos(yaw)-u*sin(yaw)
        c=rgb('976045')*r(.98,1.27)
        for mark in [[(-.144,-.025),(-.12,-.044),(-.065,-.043),(-.065,.045),(-.12,.043),(-.144,.025)],
                  [(-.038,-.035),(-.031,.044),(.01,.045),(.012,-.044)],
                  [(.025,-.045),(.028,.045),(.067,.046),(.071,-.051)],
                  [(.082,-.048),(.08,.046),(.113,.043),(.138,.023),(.143,-.021),(.114,-.047)]]:
            stamp([a+u*x+v*y for x,y in mark],c,.008,-1.,1)
def stripes(p,w,t,side=1,rot=0.,count=5):
    with frame(p,rot,lod=1):
        panel(O,X*w*.5,-Z*t*.5,black)
        q=w/count
        for j in range(count):
            a=-w*.49+j*q
            face([A(a,.0025,-t*.49),A(a+.36*q,.0025,t*.49),A(a+.78*q,.0025,t*.49),A(a+.43*q,.0025,-t*.49)],lemon,5.,a=Y)
def drain(x,z,ang=0.,w=1.14,l=.38,deck=0.,mark=True):
    with place(x,z,ang,deck):
        octplate(O,(w+.085,.046,l+.077),.044,grey)
        panel(Y*.026,X*(w*.5),-Z*(l*.5),black)
        n=int(w/.087)
        for j in range(n):
            a=(j+.5)*w/n-w*.5
            p=A(a,.036,0.)
            panel(p,X*.018,-Z*(l*.48),pick([steel,grey,'676461']),1.)
            panel(p+X*.018-Y*.005,Z*(l*.48),-Y*.005,'504537')
        if mark:stripes(A(0,.025,l*.5+.041),w,.066,count=n//2)
        with frame(lod=2):
            for i in [-1.,1.]:
                for j in [-1.,1.]:stud(A((w*.5+.009)*i,.022,j*(l*.5-.02)),Y,.017)
def plate(x,z,w,l,yaw,col='636064',y=.0,surplus=False):
    with grounded(x,z,yaw,y):
        octplate(O,[w,.068,l],.079,col)
        for s in [-1.,1.]:
            for t in [-1.,1.]:
                with frame(lod=1):stud(A((w*.5-.079)*s,.034,(l*.5-.084)*t),Y,.024,brass)
            panel(A(0,.037,(l*.5-.047)*s),X*(w*.5-.119),-Z*.008,'b28c61',2.)
        if surplus:
            stripes(A(0,.038,.0),w*.70,.113,count=5)
        else:
            for j in range(3):
                p=A(0,.036,(j-1)*.073)
                panel(p,X*.133,-Z*.016,dark)
                panel(p+Z*.015+Y*.001,X*.123,-Z*.004,steel)
def wheel(x,z,ro,yaw=.4,base='7a4430',stripped=False):
    """Discarded cast clutch. One missing tooth group and a single polished
    witness mark make the exposed adjustment arm legible at walking height."""
    with grounded(x,z,yaw,-ro*.018):
        ring(Y*ro*.16,Y,ro,ro*.79,ro*.27,base,1.,16)
        ring(Y*ro*.29,Y,ro*.30,ro*.16,ro*.46,verd,3.,10)
        ring(Y*ro*.28,Y,ro*.78,ro*.70,ro*.14,brass,2.,16)
        for j in range(6):
            with frame(yaw=j*pi/3):
                box(A(.513*ro,.145*ro,0),(.61*ro,.26*ro,.142*ro),base,lid=True)
                with frame(lod=1):
                    stud(A(.885*ro,.28*ro,0.),Y,.058*ro,brass if j else chalk)
        with frame(lod=1):
            for j in range(16):
                if j in [2,3,12] and stripped:continue
                with frame(yaw=j*pi/8):box(A(1.014*ro,.127*ro,0.),(.214*ro,.23*ro,.132*ro),base if j else steel,lid=True)
    shadow(x,z,ro*.98,ro*.96,offset=.0034,c='694937',lod=0)
def scrap(x,z,w,yaw,col=verd,outer=.123):
    """Broken pipe, retaining flange and torn-off gasket."""
    with grounded(x,z,yaw,-outer*.17):
        a=A(-w*.49,0,0);b=A(w*.47,0,0)
        tube(a,b,outer,col,3.,10,caps=0,smooth=True)
        ring(a,X,outer*1.27,outer*.78,.055,rust,2.,10,False)
        ring(b,X,outer*1.37,outer*.77,.068,grey,1.,10,False)
        tube(a+X*.021,b-X*.025,outer*.81,black,4.,10)
        with frame(lod=1):
            for j in range(3):
                t=(j-1)*1.15
                stud(b+X*.03+outer*1.08*(Y*cos(t)+Z*sin(t)),X,outer*.135)
            for i in [a+X*.102,b-X*.16]:
                tube(i-X*.012,i+X*.012,outer*1.052,brass,2.,10,caps=0)
    shadow(x,z,w*.54,outer*1.29,yaw)
def spanner(x,z,yaw,extra=.013):
    with grounded(x,z,yaw,extra,lod=1):
        ring(A(-.169,.012,0),Y,.063,.032,.027,steel,1.,8)
        box(A(0,.012,0),(.28,.025,.055),steel,lid=True)
        panel(A(.003,.025,0),X*.102,-Z*.013,grey)
        tube(A(.128,.001,0),A(.128,.032,0),.045,steel,1.,7,caps=1)
        for s in [-1.,1.]:
            link([.127,.017,0.],[.176,.017,s*.051],.035,.039,steel)
            link([.165,.017,s*.05],[.236,.017,s*.041],.034,.026,steel)
def fasteners(x,z,yaw,extra=.005):
    with grounded(x,z,yaw,extra,lod=2):
        ring(A(.072,.017,.02),Y,.057,.025,.033,steel,1.,6)
        ring(A(.132,.006,-.075),Y,.053,.029,.011,cu,2.,9)
        tube(A(-.1,.016,.036),A(-.151,.016,-.078),.016,grey,1.,6)
        tube(A(-.094,.019,.04),A(-.083,.019,.066),.033,brass,1.,6)
def wire(xz,base=.032,radius=.023,tone=black,end=True):
    g=[land(x,z,base) for x,z in xz]
    hose(g,radius,tone,4.,5)
    if end:
        a,b=g[-2:];d=unit(b-a);u,v=axis(d)
        tube(b-d*.091,b+d*.032,radius*1.32,verd,3.,7)
        tube(b-d*.082,b-d*.06,radius*1.41,brass,2.,7,caps=0)
        for n in (u,-u,v):
            pts=[b+d*.012+n*radius*.32,b+d*.067+n*radius*.62,b+d*.124+n*radius*1.35-Y*.016]
            hose(pts,radius*.28,cu,2.,4)
def toolbox(x,z,yaw=0.,tone='326960'):
    """A strapped equipment case with recessed latches, folded wire handle,
    sliding corners and a simple stripe ID, not another collectible."""
    with place(x,z,yaw,-.012):
        octplate(A(0,.052,0),(.858,.121,.508),.057,dark)
        octplate(A(0,.155,0),(.835,.202,.493),.05,tone,3.)
        octplate(A(0,.268,0),(.856,.072,.512),.053,iron)
        octplate(A(0,.308,0),(.846,.044,.498),.048,tone,3.)
        for s in [-1.,1.]:
            x0=.271*s
            box(A(x0,.181,.0),(.058,.319,.532),dark,lid=True)
            box(A(x0,.243,.273),(.092,.108,.032),brass,lid=True)
            box(A(x0,.236,.291),(.052,.053,.016),grey,lid=True)
            panel(A(s*.419,.169,.0),Y*.063,Z*.138*s,iron)
            with frame(lod=1):
                for t in [-1.,1.]:
                    box(A(s*.364,.189,t*.251),(.03,.222,.022),steel,lid=True)
                stud(A(x0,.244,.299),Z,.018,chalk)
        hose([A(-.106,.327,.0),A(-.103,.379,.0),A(.103,.379,.0),A(.106,.327,.0)],.018,steel)
        panel(A(0,.19,.248),X*.141,Y*.041,dark)
        for j in range(4):
            panel(A(-.089+j*.031,.19,.251),X*.008,Y*.026,lemon if j else chalk,5.)
        for j in range(3):
            panel(A(.059,.209-j*.019,.251),X*(.056-.008*j),Y*.004,steel,5.)
    shadow(x,z,.53,.325,yaw,.004,'714430',0)
def cable_tray(x,z,yaw=0.,w=1.847,col=verd,y=.408):
    """Wall-clamped earthing lead and offset junction box; rear returns are
    anchored in the building shell. Front is local +Z."""
    with place(x,z,yaw,y):
        for j in range(2):
            v=-.065+j*.13
            a=A(-w*.5,v+.22,.012);b=A(w*.5,v+.22,.012)
            hose([a-Z*.081,a+A(0,-.058,.124),a+A(.067,-.201,.159),A(-.246,v-.04,.159),A(.218,v-.04,.159),b+A(-.07,-.213,.159),b+A(.0,-.03,.123),b-Z*.081],.029,black if j else cu,4. if j else 2.,6)
        for s in [-1.,1.]:
            p=A(s*w*.267,-.006,.11)
            box(p-Z*.047,(.094,.38,.264),dark)
            box(p+Z*.107,(.052,.398,.057),steel)
            for f in [-1.,1.]:stud(p+Z*.14+Y*.15*f,Z,.025,brass)
        box(A(0,0,.057),(.522,.416,.252),iron)
        box(A(0,.0,.177),(.465,.368,.104),col,3.)
        panel(A(0,.024,.232),X*.197,Y*.107,dark)
        panel(A(0,.024,.233),X*.184,Y*.093,brass,2.)
        panel(A(0,.024,.234),X*.171,Y*.082,black)
        # Original maintenance-series plate. Seven-segment cast numerals.
        with frame(lod=1):
            for letter,cx in [('0',-.109),('6',-.024)]:
                for i,(dx,dy) in enumerate([(0,1),(1,1),(1,-1),(0,-1),(-1,-1),(-1,1),(0,0)]):
                    if (letter=='0' and i==6) or (letter=='6' and i==1):continue
                    panel(A(cx+dx*.029,.024+dy*(.029 if dx else .058),.237),X*(.006 if dx else .027),Y*(.024 if dx else .006),chalk,5.)
            for j in range(4):
                panel(A(.09,.069-j*.028,.237),X*(.052-.008*j),Y*.005,lemon if not j else steel)
            for s in [-1.,1.]:
                for d in [-1.,1.]:stud(A(.197*s,.142*d,.227),Z,.018,steel)
def patch_weld(x,z,w,yaw,y=.11):
    with place(x,z,yaw,y):
        box(A(0.,0.,-.014),(w,.17,.102),iron)
        panel(A(0,.0,.038),X*(w*.5-.019),Y*.053,verd,3.)
        for s in [-1.,1.]:
            stud(A(s*(w*.5-.056),.0,.04),Z,.036,brass)
        with frame(lod=1):
            # Corrugated silver fillet with a blue heat-affected line.
            for dy in [-.061,.061]:
                panel(A(0,dy,.04),X*(w*.5-.015),Y*.013,'775e52',2.)
                for j in range(11):
                    a=A((j-5)*(w-.06)*.087,dy,.042)
                    face([a-X*.028,a+X*.026-Y*.01,a+X*.025+Y*.009,a-X*.02+Y*.011],pick([steel,'927665','a48667']),2.,a=Z)
def clamp(x,z,heading=0.):
    with place(x,z,heading):
        box(A(0,.164,.319),(.279,.184,.031),dark)
        box(A(0,.161,.34),(.214,.112,.022),verd,3.)
        for s in [-1.,1.]:stud(A(.085*s,.151,.354),Z,.023)
        panel(A(0,.167,.352),X*.054,Y*.014,lemon)
        with frame(lod=2):
            for side in [-1.,1.]:
                a=A(.203*side,.28,-.145)
                stud(a+Y*.084,Y,.036)
            link(A(-.065,.16,.342),A(-.195,.018,.376),.019,.024,cu,2.)
def grate_edges(x,z,ang,spans,width=.14,deck=.0,foot=.036):
    # Galvanised return strips overlap paving edges rather than making a
    # second bridge or curb. Mark the expansion joint on each end.
    with place(x,z,ang,deck):
        box(A(0,.011-foot*.5,0),(spans,foot,width),dark,lid=True)
        for j in range(2):
            panel(A(0,.013,(.34 if j else -.34)*width),X*spans*.492,-Z*.014,steel)
        for d in [-1.,1.]:
            with frame(lod=1):stud(A((spans*.5-.065)*d,.011,.0),Y,.021)
        stripes(A(0,.014,0),spans*.81,width*.48,count=7)
def compass(x,z,rr=.72):
    # A cast measuring circle set into the ground at the freight gate.
    # The interrupted rim encodes three branch directions, never a pickup.
    with place(x,z):
        ring(A(0,.012,0),Y,rr,.81*rr,.025,iron,1.,24)
        ring(A(0,.024,0),Y,.84*rr,.805*rr,.01,brass,2.,24)
        for i in range(12):
            with frame(yaw=i*pi/6):
                if i%3==0:
                    panel(A(rr*.897,.027,0),X*.039,-Z*.021,brass,2.)
                else:
                    panel(A(rr*.892,.027,0),X*.018,-Z*.014,'ba976e')
        for j in range(4):
            with frame(yaw=pi/2*j):
                face([A(0,.012,0),A(-rr*.13,.012,-rr*.154),A(0,.012,-rr*.672)],steel,1.,a=Y)
                face([A(0,.012,0),A(rr*.13,.012,-rr*.154),A(0,.012,-rr*.672)],verd,3.,a=Y)
        tube(A(0,-.006,0),A(0,.017,0),rr*.153,iron,1.,10,caps=1)
        ring(A(0,.019,0),Y,rr*.14,rr*.089,.011,cu,2.,10)
        stud(A(0,.013,0),Y,.047,brass)
def author():
    tile('WindReads')
    # 01 • The transit gate. A worn landing with a split bearing at its
    # former line of levelling. Low cable tails run back into both jambs.
    tile('Gate')
    compass(.0,10.33,.72)
    for s in [-1.,1.]:
        grate_edges(1.48*s,10.734,0.,.84,.142)
        drain(1.75*s,11.56,pi/2,.94,.276,mark=False)
        wire([(1.65*s,11.43),(1.92*s,11.31),(2.18*s,11.07),(2.29*s,10.64),(2.24*s,10.29),(2.*s,10.11),(1.91*s,10.16)],.033,.033,black)
        wash(2.68*s,11.65,.42*s,1.53,.74,11,False,.245)
        drift(3.19*s,10.3,1.66,.53,.98*s,.066)
    plate(-.931,10.46,.375,.388,.1,iron)
    plate(.922,10.44,.375,.388,-.08,iron)
    steps([(-.04,9.808),(.297,8.43),(.32,7.1),(-.188,5.76),(-.01,4.5),(.33,3.1)])
    wing(-2.71,8.739,1.93,.98,-.34)
    wing(.81,7.49,2.436,.79,-.68)
    wash(-3.03,8.626,.49,1.104,.69,12,True,.151)
    wash(2.86,7.61,-.64,.937,.53,9,True,.157)
    wash(-5.28,10.34,1.,3.01,1.378,19,False,.604)
    wash(5.19,9.704,-.664,2.33,.791,16,True,.479)
    scrap(-6.03,10.85,.974,.12,rust)
    wheel(6.07,9.988,.356,.9,'975136',True)
    # 02 • Cart route. A single sweep between the two stations, not
    # parallel marks arbitrarily painted over the pickup pedestals.
    tile('Fork')
    rut([(-15.56,4.468),(-13.6,5.371),(-11.,5.973),(-8.23,5.799),(-5.93,5.28),(-2.74,4.69),(-.08,4.583),(2.23,4.96),(4.923,5.94),(7.44,6.316),(9.38,5.351)],1.076,.216,.242)
    steps([(-11.33,5.28),(-9.28,4.28),(-7.392,3.762),(-7.08,3.02)])
    wing(-10.032,5.08,1.65,.957,.39)
    wing(-5.79,7.005,2.41,1.12,.76)
    wing(-.92,1.37,2.36,.911,.188)
    wing(3.02,3.146,2.87,1.04,-.06)
    wash(-4.91,6.476,-.41,.948,.641,9,False,.173)
    wash(3.63,4.192,-.21,1.071,.42,10,True,.131)
    drift(-2.75,6.27,1.53,.423,-.5,.046)
    drift(2.89,3.48,1.52,.215,.17,.041)
    wash(-9.142,7.871,.472,3.254,1.231,17,False,.431)
    # 03 • Ore yard. Cast clutch and torn hydraulic ring on the shelf,
    # grounded filter case / hand tools in the lee of the stopped steps.
    tile('WestShelf')
    wash(-18.417,5.389,-.486,2.14,1.28,23,True,.449,.142)
    wash(-19.674,3.705,-.33,1.85,1.181,19,True,.368,.125)
    wash(-17.925,7.07,-.31,1.677,1.048,18,True,.331,.112)
    drift(-17.494,5.931,1.937,.854,-.861,.116)
    wheel(-17.71,4.83,.433,-.476,'67463c',True)
    scrap(-18.388,3.78,.842,.5,'3b756e',.112)
    wing(-18.244,4.463,1.814,1.3,-.244)
    wing(-17.337,4.99,1.68,.865,.701)
    steps([(-15.13,4.453),(-16.19,3.503),(-16.902,2.64),(-17.231,1.173)],.551)
    toolbox(-18.519,.426,.048,'7b463b')
    spanner(-18.101,.882,-.423)
    fasteners(-18.594,.86,.61)
    drain(-17.179,1.078,0.,1.043,.283,mark=False)
    patch_weld(-18.855,.055,.639,0.,.167)
    wash(-19.38,.435,-.594,1.473,.53,14,True,.236)
    drift(-16.388,.917,1.482,.503,-.944,.074)
    wire([(-19.61,.008),(-19.875,.26),(-20.084,.534),(-20.012,.945),(-19.824,1.199),(-19.462,1.264),(-19.12,1.082),(-18.943,.848)],.032,.029)
    # 04 • Hidden west faces, filter service pad. Protected span along
    # x -15.68 between the buildings, and from the wash to the red canyon.
    tile('WestConduit')
    cable_tray(-15.05,-1.095,-pi/2,1.808,'655141',.62)
    grate_edges(-15.359,-1.053,-pi/2,1.725,.177)
    wash(-16.14,-2.655,.915,1.334,.374,12,False,.148)
    drift(-15.324,-3.226,1.128,.51,1.52,.058)
    wash(-20.341,-3.277,.72,2.174,.951,15,True,.293)
    wash(-22.567,-2.347,.91,3.57,1.543,19,False,.497,.161)
    scrap(-20.512,-2.072,1.532,1.38,'9a5635',.126)
    wheel(-20.8,-.937,.344,.731,'715342',True)
    wing(-22.11,-1.071,3.044,.99,1.237)
    wash(-21.161,-6.122,.217,3.116,1.083,22,False,.548)
    # 05 • Ore bank. Broken laminated host rock under the malachite seam;
    # separated shims at the old trestles. Contact keeps geology readable.
    tile('OreBank')
    for v in [(-16.705,-7.781,.287,1.394,.719,20,.367),(-15.78,-8.806,1.231,1.368,.74,18,.26),(-15.08,-10.281,1.499,1.471,.64,17,.278),(-15.666,-12.411,1.43,2.39,.76,19,.371),(-16.12,-14.491,-1.21,1.948,.82,15,.392),(-18.88,-6.722,-.077,1.567,.744,14,.24)]:
        wash(*v[:-1],True,v[-1],.121)
    wing(-16.86,-7.474,1.81,.98,-.636)
    wing(-15.53,-10.579,2.128,1.31,-.446)
    steps([(-13.473,-7.387),(-14.635,-8.282),(-14.74,-9.349),(-13.843,-11.619),(-13.641,-12.909)],.63)
    scrap(-17.75,-7.198,.908,.112,cu,.102)
    # Small copper earthing links bolted to the real foundation, not a
    # duplicate stand or additional pipe system.
    for x,z,y,rot in [(-18.616,-5.725,.784,0.),(-16.487,-6.418,.492,pi/2)]:
        with frame(A(x,y,z),rot):
            hose([A(-.381,.031,.181),A(-.257,.015,.22),A(-.137,-.078,.22),A(.141,-.078,.22),A(.253,.012,.22),A(.381,.031,.181)],.026,cu,2.,6)
            for k in [-1.,1.]:
                box(A(k*.384,-.046,.206),(.156,.135,.04),dark)
                stud(A(k*.384,-.035,.228),Z,.036,brass)
    wash(-16.736,-6.348,.683,1.597,.831,15,True,.195)
    drift(-15.319,-6.03,1.368,.443,1.47,.071)
    wash(-15.087,-7.342,.384,1.213,.479,13,True,.181)
    # 06 • Service aprons. Surfaces never project into gauge interaction
    # cylinders. The workshop lintels are already owned by the building kit.
    tile('Workshop')
    drain(-12.448,3.506,0.,1.938,.344)
    grate_edges(-7.143,3.418,0.,1.776,.203)
    cable_tray(-10.619,2.846,0.,.813,verd,.578)
    wash(-10.536,3.142,.047,1.014,.331,13,True,.136)
    spanner(-10.441,3.423,.249)
    fasteners(-10.082,3.324,.47)
    patch_weld(-4.94,2.839,.687,0.,.148)
    cable_tray(-3.963,-.834,pi/2,1.83,'465551',.501)
    drain(-3.701,-.92,pi/2,1.33,.376,mark=False)
    wash(-3.825,2.091,1.414,1.281,.427,11,False,.131)
    wing(-3.69,2.494,1.371,.67,.703)
    drain(-11.548,-5.19,0.,1.09,.239,mark=False)
    drain(-9.449,-5.19,0.,1.09,.239,mark=False)
    cable_tray(-6.873,-4.044,pi,1.912,'64564e',.721)
    for a in [-7.758,-5.527,-3.465]:
        clamp(a,-5.28,pi)
        wash(a+.212,-5.731,.7,.735,.366,7,False,.116)
    wing(-5.083,-5.957,1.911,.814,-.787)
    grate_edges(-6.633,-4.334,0.,1.467,.204)
    patch_weld(-10.645,-4.028,.753,pi,.153)
    # 07 • Wind-scoured northern and southern reaches. A previous extraction
    # causeway survives as a few pairs of cut-down machinery shoes, never a
    # second working rail or a new interactive mechanism.
    tile('Scarp')
    for x,z,ang in [(-12.324,-17.944,.8),(-11.67,-19.009,1.08),(-10.73,-20.49,1.4),(-14.356,-15.385,.256),(-8.66,-22.513,.66),(-5.69,-25.26,.62),(-2.09,-26.121,.117)]:
        wash(x,z,ang,2.734,1.045,17,True,.437,.151)
    wheel(-11.57,-18.25,.369,.312,'9a503b',True)
    scrap(-11.21,-19.27,1.284,.89,grey,.127)
    for i,(x,z,ang) in enumerate([(-10.747,-17.776,.46),(-8.687,-18.737,.591),(-6.64,-19.782,.486),(-4.704,-20.736,.431)]):
        plate(x,z,.89,.68,ang,grey if i%2 else '7c5b4a',-.01,not i%3)
        wing(x+.32,z+.142,1.283,.843,ang+1.26)
        wash(x-.617,z+.029,.616,1.183,.496,10,False,.195)
    wing(-12.06,-16.883,2.58,1.34,.26)
    wing(-9.101,-16.412,3.219,1.28,-.46)
    wing(-7.11,-13.813,2.86,1.11,-.69)
    wing(-3.928,-24.314,2.953,1.06,.143)
    wash(-6.384,-12.716,-.548,2.636,.966,14,False,.307)
    wash(-7.184,-8.773,.412,1.798,.786,14,False,.298)
    wash(-3.706,-15.783,.2,1.781,.74,15,False,.243)
    rut([(-11.644,-8.112),(-11.37,-10.425),(-11.11,-12.265),(-10.58,-14.789),(-9.13,-16.116),(-6.613,-16.959),(-4.15,-17.684)],1.043,.157,.264)
    # 08 • Pressure spine, wheel wear ends at the receiving shoulder.
    tile('Causeway')
    for i in [5.982,8.773,11.831]:
        clamp(i,-5.28)
        wash(i-.242,-4.916,.3,.828,.465,8,True,.125)
    wing(3.72,-5.137,2.477,1.06,-.338)
    wing(6.35,-1.674,2.388,.844,.073)
    wing(1.193,-2.374,1.43,.7,1.07)
    wash(6.287,.814,-.336,1.153,.453,14,True,.171)
    wash(8.761,-2.816,-.543,2.14,.988,17,True,.351)
    wash(8.256,-8.973,.613,2.239,.931,14,False,.348)
    wash(5.876,-10.631,.387,1.157,.653,13,False,.251)
    wire([(11.737,-5.145),(11.51,-4.76),(11.593,-4.424),(11.82,-4.312),(12.112,-4.367),(12.401,-4.609)],.028,.024,black,False)
    steps([(1.201,-1.732),(.693,-3.182),(.671,-4.546),(.842,-5.833),(.888,-7.18),(.867,-8.702)])
    rut([(3.387,2.476),(4.146,.91),(4.36,-1.449),(4.109,-4.34),(3.54,-6.14),(3.851,-8.533),(4.287,-10.89),(4.584,-12.879)],1.116,.197,.221)
    wing(-3.409,-6.899,1.758,.957,1.057)
    wash(-2.829,-6.623,.432,.99,.392,10,False,.143)
    # 09 • Power room. Back wall earth bar and paired return strips.
    tile('Power')
    cable_tray(14.759,.481,-pi/2,.911,'944932',.611)
    cable_tray(18.716,-5.033,pi,2.321,verd,.61)
    drain(17.709,2.203,0.,2.053,.324)
    grate_edges(15.641,2.468,.0,.827,.149)
    grate_edges(19.934,2.47,.0,.849,.189)
    patch_weld(15.612,2.351,.649,0.,.216)
    patch_weld(19.915,2.351,.649,0.,.216)
    wing(12.41,1.076,2.184,1.108,.57)
    wing(14.621,3.194,1.384,.84,-.865)
    wash(14.747,1.851,.938,.938,.442,11,True,.199)
    wash(13.104,5.21,.391,1.913,.932,15,True,.297)
    wash(10.178,.982,.777,2.347,.878,17,False,.343)
    wash(10.691,7.97,-.27,2.564,.967,18,False,.463)
    wash(15.49,8.401,.324,2.682,.934,17,True,.485)
    scrap(14.32,8.024,1.192,-.242,cu,.145)
    steps([(9.692,5.191),(11.211,4.098),(12.246,2.46),(13.153,.468),(13.597,-1.517),(13.452,-3.083)],.616)
    rut([(9.49,5.484),(11.691,4.213),(13.423,3.803),(15.822,4.873),(18.421,5.251),(20.13,4.679)],1.076,.216,.242)
    # 10 • Inspection line, rail-side wear & the lower sandstone creek.
    tile('Switch')
    wash(21.057,3.653,1.414,1.721,.438,17,True,.214)
    wash(21.19,1.943,-1.488,1.031,.348,12,True,.167)
    scrap(20.831,3.153,.706,1.174,rust,.081)
    fasteners(20.737,3.86,.642)
    wash(19.888,6.834,.243,1.968,.75,14,False,.341)
    wing(19.08,6.073,1.747,1.062,.977)
    wash(18.062,-6.652,.087,2.138,.414,16,True,.135)
    wash(20.046,-6.468,-.017,1.583,.562,12,True,.138)
    grate_edges(15.84,-6.739,.0,1.528,.231)
    drain(18.379,-5.46,.0,1.833,.302,mark=False)
    fasteners(17.648,-6.356,.714)
    spanner(17.234,-6.46,-.221)
    for i in [-8.9125,-12.54583,-17.0875]:
        grate_edges(15.86,i,0.,1.62,.137,.011-h(15.86,i))
        for s in [-1.,1.]:
            with frame(A(15.86+s*.769,.029,i-.19),lod=1):
                box(O,(.091,.059,.21),iron,lid=True)
                stud(Y*.03,Y,.021,steel)
    tile('Arroyo')
    for x,z,ang in [(16.78,-10.039,-.44),(17.433,-16.07,.174),(19.578,-15.78,-.156),(20.89,-14.268,1.267),(21.017,-11.715,1.046),(14.267,-11.838,.734)]:
        wash(x,z,ang,1.921,.811,16,True,.319,.111)
    wing(16.702,-14.858,2.169,1.057,-.548)
    wing(18.373,-12.307,2.247,.884,-.611)
    scrap(17.634,-11.456,1.142,-.309,verd,.116)
    wheel(18.943,-11.662,.312,-.549,'755042',True)
    chip(18.393,-11.347,.39,.133,'8b5a46',.176)
    wire([(17.431,-11.439),(17.038,-11.528),(16.865,-11.66),(16.936,-11.903),(17.295,-11.981),(17.565,-12.133)],.028,.025)
    # 11 • Rail hoist, far edge of the map, and the furnace rear. Tailings
    # under the hopper never intrude on the inspectable old salvage cradle.
    tile('Freight')
    grate_edges(15.862,-19.322,.0,1.582,.201)
    wash(16.61,-20.137,-1.248,1.38,.649,14,True,.227)
    wash(16.49,-22.992,.361,1.76,.65,17,True,.206)
    wash(13.197,-21.841,.321,1.431,.623,13,True,.169)
    drain(12.86,-21.721,pi/2,1.171,.324,mark=False)
    wire([(16.978,-21.711),(16.552,-21.794),(16.38,-21.691),(16.162,-21.453),(16.17,-21.17),(16.277,-20.894)],.033,.028,black)
    wash(17.85,-26.433,-.187,2.917,.962,17,False,.363)
    wash(19.44,-27.784,.495,2.411,1.141,18,True,.411)
    wash(13.34,-29.146,-.43,2.363,1.182,18,False,.36)
    wash(4.179,-29.546,.18,2.332,.671,16,True,.273)
    scrap(15.053,-29.67,1.514,.344,verd,.153)
    wheel(15.922,-29.361,.37,.214,'674335',True)
    wing(12.196,-26.64,2.341,.977,-.418)
    wing(8.077,-29.401,2.051,.838,.419)
    plate(9.77,-24.76,.747,.486,.041,'5d4d45')
    fasteners(10.407,-24.748,.074)
    steps([(15.083,-23.186),(13.462,-23.76),(11.506,-23.724)])
    # 12 • Casting station. Machined service panels to both sides of the
    # controls & thin steel strips in the apron; preserve all approach rays.
    tile('Casting')
    for x in [3.698,5.487,7.269]:
        drain(x,-13.151,.0,1.536,.306,0.,False)
    grate_edges(5.495,-12.875,0.,4.814,.112,.042,.091)
    drain(10.432,-16.9,pi/2,2.356,.331,.021)
    drain(8.438,-21.591,0.,1.892,.275,.009)
    wash(9.649,-12.773,.455,1.389,.714,13,True,.212)
    wash(1.166,-12.999,-.07,1.075,.351,9,False,.164)
    wash(10.702,-18.767,.7,1.678,.556,15,True,.19)
    wash(11.317,-14.155,.27,1.357,.737,13,False,.183)
    patch_weld(9.102,-13.335,.601,0.,.085)
    patch_weld(1.773,-13.335,.667,0.,.085)
    for i in (2.244,4.012,5.395,6.774):
        grate_edges(i,-18.246,.0,.968,.118,.022)
    plate(1.662,-17.765,.492,.761,-.02,'594d42',.016,True)
    plate(7.789,-18.351,.497,.917,.014,grey,.016)
    spanner(7.716,-18.427,1.387,.048)
    fasteners(7.876,-18.089,.37,.051)
    grate_edges(-.009,-23.154,.0,1.446,.164)
    wash(-1.117,-22.947,-.876,1.463,.74,10,False,.208)
    wing(-1.876,-22.271,1.279,.68,1.632)
def bake():
    author()
    with open(D/'detail.bin','wb') as out:
        out.write(struct.pack('<I',len(tiles)))
        for name,t in tiles.items():
            points=np.array(t.v,'<f4')
            print(name,len(points),'verts /',tuple(len(i)//3 for i in t.i),'triangles')
            out.write(struct.pack('<I',len(name)));out.write(name.encode('ascii'))
            out.write(struct.pack('<I',len(points)));out.write(points[:,:3].tobytes());out.write(points[:,3:6].tobytes());out.write(points[:,6:10].tobytes());out.write(points[:,10:12].tobytes())
            for group in t.i[::-1]:
                out.write(struct.pack('<I',len(group)));out.write(np.asarray(group,'<i4').tobytes())
        rs=np.random.default_rng(12);sz=128
        def cloud(s):
            a=gaussian_filter(rs.normal(size=(sz,sz)),s,mode='wrap')
            return np.clip(.5+.175*(a-a.mean())/a.std(),0.,1.)
        tex=np.stack([cloud(3.2),cloud(.72),cloud(.21),cloud((.41,3.5))],axis=2)
        out.write(np.uint8(tex*255.).tobytes())
    print('Totals:',len(tiles),'sections,',sum(len(t.v) for t in tiles.values()),'vertices,',tuple(sum(len(t.i[j]) for t in tiles.values())//3 for j in range(3)),'triangles')
if __name__=='__main__':bake()
