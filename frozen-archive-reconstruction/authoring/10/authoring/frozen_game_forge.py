"""Polar field hardware. Shape library adapted from the archive bank (#7)."""
from pathlib import Path
from math import *
import struct, zlib, random, sys
from contextlib import contextmanager
import numpy as np
rng = random.Random(2907)
# Lit PBR class, by UV2.y: rubber, blued steel, copper, anodised ice,
# frosted glaze, snow, enamel, lamps, indicators, luminous samples.
paints = {
"seal":("0b1828",.02),"ebon":("17273a",.09),"carbon":("23364b",.35),
"blue":("2d5168",.48),"marine":("11616e",.40),"petrol":("27858b",.27),
"tin":("527789",.69),"reed":("85a6b0",.64),"steel":("bacfd3",.61),
"white":("dce5dc",.28),"gold":("edb274",.67),"brass":("bd784a",.68),
"rust":("9c5437",.51),"umber":("56362f",.37),"chest":("876153",.36),
"ice":("527aa4",1.24),"azure":("3b92b9",1.40),"glacier":("87bfd3",1.61),
"snow":("e0f0f3",1.96),"frost":("b6dae4",1.81),"slush":("6595b6",1.75),
"glass":("77dbf2",2.05),"mint":("69e5d7",2.14),
"candle":("ffe2aa",2.78),"amber":("ffa45e",2.85),"cyan":("75eff1",2.81),
"cap":("8efbd6",3.03),"signal":("7effc6",3.24),"line":("48cce6",2.63),
"iris":("b393fa",2.79),"rose":("ff8a86",2.68),"pearl":("ffece4",2.80),
"mist":("91daf4",2.48),"holo":("58c2ca",2.53),"photon":("79b7ff",3.56)}
def colour(k):
    if isinstance(k,str): k=paints[k]
    if isinstance(k[0],str): return (*[c/255 for c in bytes.fromhex(k[0])],k[1])
    return k
def shade(k,d):
    r,g,b,t=colour(k)
    return (min(r*d,1),min(g*d,1),min(b*d,1),t)
X,Y,Z,O=(1.,0.,0.),(0.,1.,0.),(0.,0.,1.),(0.,0.,0.)
def add(p,q): return (p[0]+q[0],p[1]+q[1],p[2]+q[2])
def sub(p,q): return (p[0]-q[0],p[1]-q[1],p[2]-q[2])
def mul(v,k): return (k*v[0],k*v[1],k*v[2])
def mix(p,q,t): return add(p,mul(sub(q,p),t))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def norm(a): return mul(a,1/max(1e-10,sqrt(dot(a,a))))
def pivot(p,a):
    c,s=cos(a),sin(a)
    return (p[0]*c+p[2]*s,p[1],p[2]*c-p[0]*s)
def mean(v): return tuple(sum(axis)/len(v) for axis in zip(*v))
def tangent(n,guide=None):
    if not guide: guide=Z if abs(n[2])<.98 else X
    x=norm(cross(n,guide)); return x,cross(n,x)
def cp(p,x,y,a,b):return add(p,add(mul(x,a),mul(y,b)))
def ringpt(p,x,y,r,t): return cp(p,x,y,r*cos(t),r*sin(t))
class Part:
    def __init__(self,id):
        self.id=id
        self.v=[]; self.mapping={}; self.i=[]; self.lo=[]
    def face(self,points,key,away=None,smooth=None):
        pts=[add(offset,pivot(v,turn)) for v in points]
        n=norm(cross(sub(pts[1],pts[0]),sub(pts[2],pts[0])))
        if dot(n,n)<.9: return
        reverse=away is not None and dot(n,pivot(sub(mean(points),away),turn))<0
        if reverse: n=mul(n,-1)
        color=colour(key)
        vi=[]
        for j,p in enumerate(pts):
            normal=pivot(smooth[j],turn) if smooth else n
            row=(*p,*normal,*color)
            if self.id.startswith("Glass"): row=(*p,*normal, *( ((0,0),(1,0),(1,1),(0,1))[j%4] ),0.,0.)
            if row not in self.mapping:
                self.mapping[row]=len(self.v); self.v.append(row)
            vi.append(self.mapping[row])
        # Godot front faces use clockwise winding.
        if reverse: vi.reverse()
        for j in range(1,len(vi)-1):
            t=(vi[0],vi[j+1],vi[j])
            self.i.extend(t)
            if not fine: self.lo.extend(t)
parts={}
fine=False
offset=O;turn=0
def group(name):
    global active
    active=parts.setdefault(name,Part(name))
@contextmanager
def local(p=O,a=0,detail=False,part=None):
    global offset,turn,fine,active
    save=(offset,turn,fine,active)
    offset=add(offset,pivot(p,turn));turn+=a;fine=detail or fine
    if part is not None:group(part)
    yield
    offset,turn,fine,active=save
def face(pts,c,away=None,smooth=None):active.face(pts,c,away,smooth)
def extrude(a,b,c,cap=True,bottom=None):
    centre=mix(mean(a),mean(b),.5)
    if cap:
        face(a,c if bottom is None else bottom,centre)
        face(b,c,centre)
    for i in range(len(a)):
        face([a[i-1],a[i],b[i],b[i-1]],c,centre)
def polygon(p,points,h,c,plane='xy',r=1.,cap=True):
    # octagonal, tapered armour castings, front or top outline
    def vertex(x,y,d):return add(p,(x,y,d) if plane=='xy' else (x,d,y) if plane=='xz' else (d,x,y))
    a=[vertex(x,y,-h*.5) for x,y in points]
    b=[vertex(x*r,y*r,h*.5) for x,y in points]
    extrude(a,b,c,cap)
def box(p,d,c,k=0.,plane='xy',r=1.):
    x,y,z=d
    x,y,h=(x,y,z) if plane=='xy' else (x,z,y) if plane=='xz' else (y,z,x)
    x*=.5;y*=.5
    k=min(k,x*.97,y*.97)
    pts=[(-x,-y),(x,-y),(x,y),(-x,y)] if k<.0005 else [(-x+k,-y),(x-k,-y),(x,-y+k),(x,y-k),(x-k,y),(-x+k,y),(-x,y-k),(-x,-y+k)]
    polygon(p,pts,h,c,plane,r)
def beam(a,b,w,d,c,guide=None):
    u=norm(sub(b,a)); x,y=tangent(u,guide)
    def rectangle(p):return [cp(p,x,y,i*w*.5,j*d*.5) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    extrude(rectangle(a),rectangle(b),c)
def pipe(a,b,r,c,n=8,r2=None,cap=True):
    u=norm(sub(b,a)); x,y=tangent(u)
    if r2 is None:r2=r
    v=[add(mul(x,cos(i*tau/n)),mul(y,sin(i*tau/n))) for i in range(n)]
    p=[add(a,mul(t,r)) for t in v];q=[add(b,mul(t,r2)) for t in v]
    mid=mix(a,b,.5)
    if cap:face(p,c,mid);face(q,c,mid)
    for i in range(n):
        face([p[i-1],p[i],q[i],q[i-1]],c,mid,[v[i-1],v[i],v[i],v[i-1]] if n>=8 and r==r2 else None)
def hose(pts,r,c,n=7):
    curves=[]
    axis=Z if abs(dot(norm(sub(pts[1],pts[0])),Z))<.96 else X
    for i,p in enumerate(pts):
        u=norm(sub(pts[min(i+1,len(pts)-1)],pts[max(i-1,0)]))
        x,y=tangent(u,axis)
        axis=mul(y,-1)
        curves.append([ringpt(p,x,y,r,j*tau/n) for j in range(n)])
    for i in range(1,len(curves)):extrude(curves[i-1],curves[i],c,False)
def arc(p,inside,outside,h,c,axis=Y,n=32,start=0,end=tau,caps=True):
    # Radial sectors with a real inside wall; no duplicate coincident faces.
    x,y=(X,Y) if axis==Z else ((X,Z) if axis==Y else (Z,Y))
    def row(t):
        return [add(ringpt(p,x,y,r,t),mul(axis,e*h)) for r,e in [(inside,-.5),(outside,-.5),(outside,.5),(inside,.5)]]
    a=row(start)
    for i in range(n):
        b=row(start+(end-start)*(i+1)/n)
        extrude(a,b,c,False)
        if caps and end-start<tau-.00001:
            if i==0:face(a,c,mean(b))
            if i==n-1:face(b,c,mean(a))
        a=b
def nail(p,c="brass",r=.025,axis=Z):
    pipe(p,add(p,mul(axis,r*.6)),r,c,6)
def cornerbolts(p,w,h,r=.025,c="gold"):
    with local(detail=True):
        for i in [-1,1]:
            for j in [-1,1]:
                nail(add(p,(i*w/2,j*h/2,0)),c,r)
def trimline(points,width,deep,c,guide=Z):
    for a,b in zip(points,points[1:]):beam(a,b,width,deep,c,guide)
def glaze(p,c,r,h,n=6,sweep=0):
    # A skewed three-tier optical seed; close-up facets remain legible.
    rings=[]
    for f,y,phi,ox in ((.53,-.42,-.22,-.13),(1.,-.12,0,0),(.68,.27,.15,.09)):
        rings.append([add(p,(r*(f*cos(tau*i/n+phi)+ox)+sweep*y,h*y,r*f*sin(tau*i/n+phi))) for i in range(n)])
    top=[add(p,(-sweep*.5,-h*.56,0)),add(p,(sweep*.54+r*.1,h*.54,0))]
    for i in range(n):
        for j,a in enumerate((rings[0],rings[2])):
            face([a[i-1],a[i],top[j]],shade(c,.78+.33*rng.random()),p)
        for j in (0,1):
            a,b=rings[j],rings[j+1]
            face([a[i-1],a[i],b[i]],shade(c,.87+.27*rng.random()),p)
            face([a[i-1],b[i],b[i-1]],shade(c,.68+.35*rng.random()),p)
def make_grain():
    # Tileable glazed frost, rolled steel and gradients, compiled offline.
    g=np.random.default_rng(2929)
    freq=np.fft.fftfreq(128)*128
    f=np.hypot(freq[None,:],freq[:,None]);f[0,0]=1.
    def layer(alpha):
        t=np.fft.ifft2(np.fft.fft2(g.normal(size=(128,128)))/f**alpha).real
        return (t-t.mean())/t.std()
    sheet=.46*layer(1.37)+.33*layer(.12)+.21*layer(.97)
    rough=layer(.85)
    a=np.stack([sheet,rough,np.roll(sheet,-1,0)-sheet,np.roll(sheet,-1,1)-sheet],axis=-1)
    return np.uint8(np.clip(128+53*a,0,255)).tobytes()

# Role 10. UV2.y encodes finish, indexed servo/needle hinges, liquid,
# wandering ignition, optical signal, assembly ID and extraction cradles.
paints.update({
 'carbon':('223c50',.44),'frost':('cbe7ef',1.71),'signal':('87f9dd',3.11),
 'orange':('d77237',.29),'lime':('8fffd4',2.93),'surface':('071925',2.78),
 'teal':('138090',.36),'badge':('eee4cd',.21),
 'gauge':('fddcb2',2.70),'a':('15d2ff',4.0),'b':('ff9e4d',5.),
 'wheel':('e07836',6.),'shaft':('ffcb81',6.),'needle':('813826',7.),
 'blade':('95c6cf',8.),'scan':('a4ffdf',9.),'rail':('829fb0',9.),
 'icewire':('86faff',10.),'goldwire':('ffe989',10.),
 'violet':('efaeff',10.),'photon':('f9eed8',10.),'iceball':('669fd4',1.32),
 'active':('54cef0',11.),'dial':('182d40',.21),'shell':('c5d8d6',.25),
 'variant':('1b746e',12.), 'arcflow':('8edff4',13.)
})
def npoint(x,y,r,t,z):return (x+r*cos(t),y+r*sin(t),z)
def arc_ticks(x,y,z,r,n,major=3):
 for i in range(n):
  theta=-.24*pi+1.48*pi*i/(n-1)
  d=.20 if i%major==0 else .10
  beam(npoint(x,y,r*.94,theta,z),npoint(x,y,r*(.94-d),theta,z),.007,.005,'seal',Z)
def metal_foot(x,z):
 for y,rad,hue in [(.03,.165,'carbon'),(.097,.141,'tin'),(.135,.119,'brass')]:
  pipe((x,y-.046,z),(x,y+.02,z),rad,hue,8)
 for s in (-1,1):nail((x+s*.131,.054,z),'gold',.019,Y)
def marker(x,y,z,w,c='active'):
 box((x,y,z),(w,.025,.017),c,.009)
def grille(x,y,z,w,n,step=.042):
 box((x,y,z),(w+.04,n*step+.018,.032),'seal',.034)
 for i in range(n):box((x,y+step*(i-(n-1.)*.5),z+.019),(w,.013,.018),'tin')
def faceplate(p,w,h,d,edge,trim='steel',back='surface'):
 x,y,z=p
 box((x,y,z-.5*d),(w,h,d),trim,edge)
 box((x,y,z+.004),(w-.043,h-.036,.015),back,max(edge-.012,0))
def plate_bolt(x,y,z,r=.012):nail((x,y,z),'brass',r)
def conduit(x,y0,y1,z,r,key):
 pipe((x,y0,z),(x,y1,z),r,key,12)
 for i,y in enumerate([y0,y0+.067,y1-.067,y1]):
  pipe((x,y-.023,z),(x,y+.023,z),r*(1.43 if i in (0,3) else 1.16),'tin' if i in (0,3) else 'gold',10)
def manifold():
 group('Thermal')
 # The paired insulated supply lines emerge from the ground. All lateral
 # pipework returns to the bolted plate packs or the return headers.
 box((0,.062,-.006),(1.492,.184,.681),'ebon',.125,'xz',.95)
 box((0,.161,-.006),(1.414,.065,.628),'tin',.118,'xz')
 box((0,.202,0),(1.262,.036,.581),'frost',.127,'xz')
 box((0,.897,-.112),(1.044,1.485,.372),'carbon',.141)
 box((0,.849,-.161),(.783,1.158,.357),'variant',.073)
 grille(0,.433,.114,.441,6,.045)
 for s in [-1,1]:
  x=.622*s
  # Oxygen blue and ochre: coloured sight glasses with opposing circulation.
  hose([(.329*s,.333,-.151),(.545*s,.333,-.151),(.602*s,.333,-.087),(x,.345,.011),(x,.393,.048),(x,.48,.048)],.072,'brass',8)
  hose([(x,1.156,.048),(x,1.383,.048),(.573*s,1.45,.048),(.462*s,1.458,.048),(.344*s,1.458,.048)],.073,'tin',8)
  conduit(x,.474,1.198,.048,.067,'a' if s<0 else 'b')
  conduit(.472*s,-.022,.433,-.232,.052,'steel')
  pipe((.463*s,.39,-.27),(.463*s,.391,.109),.116,'brass',10)
  pipe((.463*s,.39,.102),(.463*s,.39,.143),.119,'tin',10)
  pipe((.463*s,.39,.143),(.463*s,.39,.148),.098,'seal',12)
  pipe((.463*s,.39,.148),(.463*s,.39,.170),.025,'brass',8)
  for i in range(6):
   a=i*pi/3
   beam(npoint(.463*s,.39,.025,a,.159),npoint(.463*s,.39,.081,a+.57,.159),.027,.018,'blade',Z)
  # Front pressure dial and capillary union.
  hose([(.622*s,.966,.05),(.576*s,.966,.126),(.47*s,.966,.126),(.403*s,.847,.126)],.027,'brass')
  cx=s*.393
  for d,r,c in [(0,.135,'ebon'),(.043,.129,'steel'),(.076,.107,'gauge')]:
   pipe((cx,.84,.080+d),(cx,.84,.125+d),r,c,20)
  arc_ticks(cx,.84,.206,.104,13)
  beam((cx,.819,.211),(cx,.909,.211),.009,.006,'needle',Z)
  nail((cx,.84,.216),'ebon',.014)
  # Heat exchanger fins on the reverse, with visible hydraulic unions.
  pipe((.248*s,.39,-.372),(.248*s,1.353,-.372),.063,'tin',8)
  for n in range(7):box((.236*s,.596+n*.081,-.366),(.312,.036,.141),'steel',.017)
  for y in [.396,1.292]:pipe((.248*s,y-.041,-.372),(.248*s,y+.041,-.372),.084,'gold',8)
  hose([(.248*s,1.35,-.371),(.248*s,1.466,-.371),(.248*s,1.517,-.306),(.248*s,1.517,-.14)],.045,'copper' if 'copper' in paints else 'brass')
  pipe((.466*s,1.405,-.13),(.466*s,1.825,-.13),.054,'ebon')
  pipe((.466*s,1.69,-.13),(.466*s,1.814,-.13),.079,'tin')
  pipe((.466*s,1.802,-.13),(.466*s,1.829,-.13),.052,'seal')
 # Dial bushing and articulated, five-spoked handwheel.
 pipe((0,.781,.051),(0,.781,.127),.245,'variant',20)
 pipe((0,.781,.126),(0,.781,.189),.231,'steel',24)
 pipe((0,.781,.188),(0,.781,.194),.209,'carbon',24)
 pipe((0,.781,.194),(0,.781,.31),.054,'brass',12)
 arc((0,.781,.284),.171,.213,.046,'wheel',Z,28)
 for i in range(5):
  a=tau*i/5
  beam(npoint(0,.781,.048,a,.284),npoint(0,.781,.191,a+.24,.284),.035,.033,'shaft',Z)
  nail(npoint(0,.781,.194,a+.24,.311),'shaft',.012)
 pipe((0,.781,.298),(0,.781,.317),.066,'wheel',8)
 nail((0,.781,.319),'steel',.028)
 pipe((0,.974,.304),(0,.974,.405),.022,'shaft',8)
 # Lens, pressure target and actual instrument panel with protected brow.
 box((0,1.376,-.017),(1.128,.645,.362),'variant',.112)
 box((0,1.396,.152),(1.096,.611,.059),'shell',.075)
 faceplate((0,1.399,.201),1.026,.532,.045,.058,'ebon')
 marker(0,1.292,.216,.841,'active')
 box((0,1.732,-.014),(1.152,.073,.494),'tin',.045,'xz')
 box((0,1.773,-.014),(1.141,.042,.482),'snow',.043,'xz',.91)
 cornerbolts((0,1.385,.194),1.026,.452,.013)
def guide():
 group('Journal')
 # A weatherproof flip-down log with magnetic paper clamps and its own mast.
 box((0,.056,0),(.793,.154,.618),'carbon',.123,'xz',.93)
 box((0,.131,0),(.719,.056,.528),'steel',.113,'xz')
 box((0,.522,-.042),(.508,.802,.399),'teal',.07,'xz',.74)
 box((0,.478,.175),(.302,.543,.068),'steel',.038)
 grille(0,.477,.215,.211,8,.048)
 for s in [-1,1]:
  pipe((s*.222,.169,-.107),(s*.222,.869,-.107),.033,'gold')
  pipe((s*.222,.219,-.107),(s*.222,.577,-.107),.044,'ebon')
  box((s*.227,.757,.05),(.057,.26,.069),'orange',.028)
 box((0,1.105,-.039),(.998,.636,.245),'carbon',.081)
 faceplate((0,1.131,.138),.927,.478,.060,.037,'steel')
 marker(0,1.136,.152,.765)
 box((0,1.436,-.012),(1.034,.084,.423),'teal',.058,'xz')
 box((0,1.498,-.061),(.968,.059,.319),'snow',.067,'xz',.92)
 box((0,.834,.116),(.951,.125,.284),'orange',.041,'xz')
 for x in [-.47,.47]:
  for y in [.937,1.318]:plate_bolt(x,y,.103)
 for i in range(12):box((-.355+.065*i,.907,.203),(.045,.018,.086),'badge' if i%4 else 'amber')
def beacon():
 group('Node')
 box((0,.061,0),(.863,.172,.727),'carbon',.133,'xz',.95)
 box((0,.139,0),(.732,.088,.614),'tin',.129,'xz')
 box((0,.209,0),(.721,.065,.602),'brass',.122,'xz',.91)
 box((0,.562,-.002),(.578,.722,.424),'teal',.109,'xz',.80)
 grille(0,.518,.232,.261,6,.048)
 for s in [-1,1]:
  x=.313*s
  box((x,.79,-.044),(.123,1.032,.216),'shell',.039)
  pipe((x,.277,.087),(x,1.134,.087),.038,'brass')
  pipe((x,.374,.087),(x,.832,.087),.046,'active')
  pipe((x,.928,.087),(x,1.033,.087),.061,'tin')
  hose([(0,.59,-.165),(.213*s,.59,-.241),(.287*s,.63,-.241),(.287*s,1.11,-.241),(.25*s,1.18,-.241),(.20*s,1.24,-.178),(.20*s,1.24,-.089)],.028,'brass',6)
 faceplate((0,.929,.247),.683,.249,.426,.051,'tin')
 arc((0,1.31,-.051),.221,.287,.149,'brass',Z,20)
 arc((0,1.31,.037),.223,.242,.023,'active',Z,20)
 for i in range(8):
  t=tau*i/8.
  nail(npoint(0,1.31,.262,t,.025),'tin',.015)
  if i%2==0:beam(npoint(0,1.31,.211,t,-.054),npoint(0,1.31,.132,t,-.054),.035,.043,'steel',Z)
 for i in [-1.,1.]:
  pipe((i*.313,1.06,-.047),(i*.313,1.468,-.047),.047,'carbon')
  pipe((i*.313,1.455,-.047),(i*.313,1.483,-.047),.051,'snow')
def sampler():
 group('Sampler')
 box((0,.107,0),(1.131,.251,.691),'carbon',.123,'xz')
 box((0,.244,0),(1.10,.072,.641),'steel',.132,'xz',.95)
 for s in [-1,1]:
  for z in [-.19,.195]:metal_foot(.453*s,z)
  x=.47*s
  box((x,.842,-.063),(.159,1.214,.284),'teal',.056)
  pipe((x,.312,.116),(x,1.30,.116),.041,'tin',8)
  conduit(.371*s,.375,1.294,.065,.023,'steel')
  for y in (.377,.681,1.222):
   box((x,y,.078),(.193,.091,.238),'brass',.023)
   nail((x,y,.198),'tin',.024)
  hose([(.466*s,1.109,-.102),(.538*s,1.082,-.144),(.61*s,.943,-.184),(.611*s,.571,-.203),(.547*s,.441,-.203),(.463*s,.381,-.102)],.022,'gold',6)
  # Three articulated jaws ride inside the protected rails.
  box((.379*s,.831,.082),(.121,.108,.172),'rail',.017)
  box((.303*s,.831,.05),(.088,.038,.297),'scan',.019)
  box((.361*s,.831,.209),(.094,.069,.144),'rail',.013)
  marker(x,.521,.137,.091)
  box((x,1.339,.059),(.167,.191,.121),'orange',.028)
 # Narrow calibrated optical sweep. A visible, hand-shaped formation holds
 # each wire knot, and the knot itself retreats into the receiving head.
 arc((0,.833,.011),.308,.327,.027,'scan',Y,30)
 box((0,.841,-.158),(.673,.947,.11),'ebon',.119)
 arc((0,.839,-.093),.268,.292,.031,'arcflow',Z,24)
 for i in range(10):
  beam(npoint(0,.839,.205,i*tau/10,-.078),npoint(0,.839,.252,i*tau/10,-.078),.021,.018,'tin',Z)
 pipe((0,.268,0),(0,.376,0),.318,'tin',16)
 pipe((0,.367,0),(0,.408,0),.284,'teal',16)
 for y,r,typ in [(.399,.251,'active'),(1.275,.194,'brass'),(1.317,.216,'tin')]:
  pipe((0,y-.034,.022),(0,y+.036,.022),r,typ,16)
 # Asymmetrically split, long ice wedges and thin natural ice ribs.
 for j in range(13):
  t=tau*j/13.
  r=.234
  h=.20+.52*abs(cos(t))**2+.19*rng.random()
  x=.19*cos(t);z=.112+.122*sin(t)
  glaze((x,.351+h*.46,z),'iceball' if j%2 else 'frost',rng.uniform(.028,.07),h,6,x*.52)
 for j in range(5):
  t=tau*j/5.
  glaze((.196*cos(t),.588,-.073*sin(t)),'glacier',.063,.437,6,.041)
 box((0,1.509,-.026),(1.064,.389,.413),'variant',.076)
 faceplate((0,1.516,.221),1.061,.349,.093,.056)
 box((0,1.728,-.04),(1.059,.062,.433),'steel',.071,'xz')
 marker(0,1.535,.239,.84,'arcflow')
 for i in range(8):box((-.367+i*.105,.145,.348),(.062,.029,.025),'active' if i%3 else 'gold')
 grille(0,.823,-.261,.381,10,.056)
 for s in [-1,1]:hose([(.412*s,.35,-.058),(.381*s,.52,-.228),(.385*s,1.135,-.228),(.418*s,1.411,-.129)],.039,'tin',7)
 group('Knot')
 for i in range(3):
  knots=[]
  for j in range(36):
   u=tau*j/35
   x=.150*sin(2*u+i*tau/3);y=.187*sin(3*u+i*tau/3)
   z=.133+.058*cos(5*u+i*tau/3)
   knots.append((x,y+.894,z))
  hose(knots,.009,['icewire','goldwire','photon'][i],5)
 glaze((0,.894,.136),'photon',.056,.376,6)
 group('Dream')
 for k in range(3):
  pts=[]
  for j in range(29):
   a=tau*j/28
   x=.127*(1+.282*cos(3*a))*sin(a)
   y=.168*(1+.22*cos(3*a))*cos(a)
   phi=tau*k/3.
   pts.append((cos(phi)*x+sin(phi)*y,.884+cos(phi)*y-sin(phi)*x,.121+.061*sin(2*a+phi)))
  hose(pts,.012,['violet','icewire','photon'][k],5)
 for i in range(-2,3):
  h=.053+.046*(2-abs(i))
  pipe((.042*i,.884-h,.124),(.042*i,.884+h,.124),.009,'violet',6)
def packed(k,a):
 a=np.asarray(a,dtype='<i4' if k==30 else '<f4')
 return struct.pack('<III',a.nbytes+8,k,len(a))+a.tobytes()
def write():
 grain=make_grain()
 out=struct.pack('<III',len(grain)+8,29,len(grain))+grain+struct.pack('<I',len(parts))
 for name,p in parts.items():
  v=np.array(p.v).round(6)
  key=name.encode()
  out+=struct.pack('<I',len(key))+key
  out+=packed(36,v[:,:3])+packed(36,v[:,3:6].round(4))+packed(35,v[:,6:8])+packed(35,v[:,8:10])+packed(30,p.i)
  print(f'{name:<12}  {len(v)} vertices / {len(p.i)//3} triangles')
 path=Path(__file__).resolve().parents[1]/'scripts/frozen_game_devices.bin'
 path.write_bytes(b'FGM1'+struct.pack('<I',len(out))+zlib.compress(out,7))
 print('Raw',len(out),'→',path.stat().st_size,'bytes')
if __name__=='__main__':
 manifold();guide();beacon();sampler();write()
