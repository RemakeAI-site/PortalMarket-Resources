"""Янтарный Сад · The two ways of the root. North is −Z. All distances in metres."""
import numpy as np
from pathlib import Path
from scipy.ndimage import gaussian_filter
import json

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'scripts'
QA=ROOT/'qa'
BOUND=np.array([[-7,13],[6,13],[14,11],[23,7],[24,1],[21,-4],[20,-7],[18.5,-11],[20,-15],[23,-22],[20,-29],[14,-31],[6,-29],[1,-25],[-6,-26],[-14,-28],[-22,-24],[-24,-17],[-21,-11],[-21.5,-7],[-22.5,-4],[-23,-2],[-24,5],[-19,10]],float)
RING=np.stack([BOUND*(1-t)+np.roll(BOUND,-1,0)*t for t in [.21,.79]],axis=1).reshape(-1,2)
XAX=np.arange(-64,65)*.4
XAX[87:90]=[9.30,9.80,10.20]
ZAX=np.arange(-81,36)*.4
X,Z=np.meshgrid(XAX,ZAX)
def sat(x):return np.clip(x,0.,1.)
def sm(x):return x*x*(3.-2.*x)
def fl(x,a,b):return sm(sat((x-a)/(b-a)))
def mix(a,b,t):return a+(b-a)*t
def disk(x,z):return np.hypot(X-x,Z-z)
def rect(x1,x2,z1,z2):return np.hypot(np.maximum(np.maximum(x1-X,X-x2),0.),np.maximum(np.maximum(z1-Z,Z-z2),0.))
def hill(x,z,u,v,a=0.):
    sx,cx=np.sin(a),np.cos(a)
    return np.exp(-(((X-x)*cx+(Z-z)*sx)**2/u**2+((Z-z)*cx-(X-x)*sx)**2/v**2))
def distance(x,z,path):
    dst=np.full(np.broadcast(x,z).shape,np.inf)
    for (x1,z1),(x2,z2) in zip(path[:-1],path[1:]):
        u,v=x2-x1,z2-z1
        t=sat(((x-x1)*u+(z-z1)*v)/(u*u+v*v))
        dst=np.minimum(dst,np.hypot(x-x1-t*u,z-z1-t*v))
    return dst
def lead(x,z):return .14+1.14*fl(x,-9.6,10.35)*fl(-z,10,16.3)
def deck(z):
    t=sat((-z-15.6)/7.6)
    return mix(.58,lead(1.6,-23.2),t)+.28*np.sin(t*np.pi)
def rim_south(x):return -16.85+.24*np.sin(1.24*x+.15)+.15*np.cos(x*2.7+.3)
def rim_north(x):return -22.04+.14*np.sin(1.18*x-.72)+.12*np.cos(x*2.31)
def cut(x,z):
    # The slot narrows towards a vaulted passage. Two ramp strips join it
    # without steps. Both are lower than the elder's northern terrace.
    hall=fl(z,rim_north(x)-.85,rim_north(x)+.84)*fl(z,rim_south(x)+.96,rim_south(x)-.96)
    lane=np.minimum(abs(x+6.4),abs(x-8.4))
    return np.maximum(hall,fl(lane,2.88,1.04)*fl(z,-23.,-21.1))*fl(z,-9.95,-10.65)*fl(x,-9.05,-7.55)*fl(x,11.02,9.56)

ANCHORS={
'portal':(0,11.55),'entry':(0,9.34),'pollen':(-11.45,1.30),'bud':(12.52,1.17),'table':(-8.4,-5.7),'guide':(-1.2,6.35),
'node_a':(-6,4),'node_b':(6,0),'node_c':(0,-8),'relic':(0,-11),'lock':(0,-9.6),
'old_1':(-2.2,8.2),'old_2':(2.4,6.6),'old_3':(-2.45,1.3),'old_4':(2.5,-3.3),'old_5':(-2.33,-5.7),'old_6':(2.3,-12.1),'old_7':(-2.5,-12.4),
'west_atlas':(-15.27,4.27),'east_atlas':(15.96,3.54),'north_atlas':(13.55,-23.8),
'royal_south':(-15.6,3.8),'royal_east':(-10.2,1.3),'royal_north':(-17.45,-5.48),'royal_lab':(-18,-3.6),
'collector':(-18.2,-7.7),'nursery':(14.2,-1),'east_bank':(10.3,1.5),'west_bank':(8.3,-3.2),
'elder':(-13.6,-24.3),'cascade':(-13.5,-24.2),'bowl':(-13.65,-20.35),'view':(-10.34,-19.67),
'grove':(14.3,-22.8),'south_foot':(1.6,-15.6),'north_foot':(1.6,-23.2),
'lower_w':(-6.4,-20.4),'lower_e':(8.4,-20.4),'underpass':(1.6,-19.4),'arch':(0,4.4),'lily_pool':(9.6,6.55)}
ROUTES={
'entry_ritual':[[0,11.55],[0,9.34],[0,6.4],[.1,4.4],[.28,1.55],[-.26,-3.2],[0,-8],[0,-9.6],[0,-11],[0,-13.6],[1.6,-15.6]],
'west_south':[[0,6.4],[-2.2,6.1],[-4.8,5.6],[-8.75,5.22],[-13.65,5.15],[-15.6,4.9],[-15.6,3.8]],
'west_east':[[.1,1.3],[-2.45,1.3],[-4.7,1.12],[-7.6,1.2],[-10.2,1.30],[-11.45,1.3]],
'west_elbow':[[-6,4],[-6,2.8],[-6.3,1.2],[-6.5,-2.5],[-8.4,-5.7],[-9.2,-7.4],[-13.5,-7.46],[-18.2,-7.7]],
'west_join':[[-17.45,-5.48],[-17.45,-6.46],[-18.2,-7.7]],
'central_crossing':[[0,1.3],[2.5,1.18],[5.16,1.38],[7.5,1.5],[10.8,1.5],[12.52,1.17],[14.2,1.04],[14.2,-1]],
'upper_crossing':[[0,-3.28],[2.5,-3.3],[5.95,-3.18],[8.2,-3.2],[10.8,-3.2]],
'orchard':[[0,8.1],[2.52,8.23],[4.92,8.76],[8.69,8.7],[12.85,8.29],[14.74,7.88],[15.18,7.32]],
'east_link':[[5.95,-3.18],[6,0],[6.35,1.52],[6.14,4.67],[5.93,6.93],[5.7,8.65]],
'pollen_spur':[[-6,4],[-6,5.54],[-5.4,7],[-5.4,9.25],[-8.78,9.28],[-12.6,9.1],[-13.1,6.29],[-13.65,5.15]],
'terrace_approach':[[0,-8],[4.25,-8.55],[8.4,-8.78],[12.68,-8.77],[14.4,-8.72]],
'royal_ridge':[[0,-8],[-3.4,-8.2],[-6.4,-8.3],[-9.2,-7.4]],
'cascade_access':[[-9.2,-7.4],[-10.34,-10.2],[-11.45,-12.7],[-10.67,-15.18],[-10.1,-17.7],[-10.34,-19.67]],
'cascade_ring':[[-10.34,-19.67],[-11.1,-18.48],[-13.69,-18.31],[-16.1,-18.48],[-17.47,-20.12],[-17.41,-21.6]],
'resin_foothill':[[-10.34,-19.67],[-9.73,-21.72],[-9.55,-23.65],[-7.92,-24],[-5.25,-24.04],[-1.88,-23.78],[1.6,-23.7]],
'grove_high':[[1.6,-23.7],[4.24,-24.3],[7.8,-24.57],[10.28,-24.03],[12.63,-23.65],[13.55,-23.8],[14.3,-22.8]],
'grove_access':[[12.68,-8.77],[12.87,-10.55],[13.2,-12.16],[12.36,-14.5],[12.29,-17.27],[13.52,-19.5],[14.3,-22.8]],
'underpass_w':[[-6.4,-8.3],[-6.4,-10.4],[-6.5,-13.55],[-6.32,-16.73],[-6.52,-19.47],[-6.4,-20.4]],
'underpass_e':[[8.4,-8.78],[8.4,-10.4],[8.55,-13.36],[8.28,-16.63],[8.4,-19.43],[8.4,-20.4]],
'underpass_floor':[[-6.4,-20.4],[-5.2,-20.17],[-3.4,-19.72],[-1.1,-19.58],[1.6,-19.4],[4.8,-19.75],[6.54,-20.25],[8.4,-20.4]],
'span':[[1.6,-15.6],[1.6,-17.2],[1.6,-19.4],[1.6,-22],[1.6,-23.2],[1.6,-23.7]],
'wet_banks':[[7.9,1.5],[7.8,3.4],[7.6,5.5],[7.84,7.51],[8.95,8.13],[10.85,7.93],[11.3,6.9],[11.5,5.66]],
'western_view':[[-11.45,-12.7],[-13.43,-12.3],[-15.7,-12.8],[-18.05,-13.8],[-19.8,-15.3]],
}
def chart():
    rng=np.random.default_rng(59124)
    wave=.079*np.cos(X*.65+Z*.38)+.062*np.sin(Z*1.12-X*.34)+.18*gaussian_filter(rng.normal(size=X.shape),1.37)
    h=.14+wave
    # Southern flower valley: two mounded banks at different depths.
    h+=1.38*hill(-9.7,11.65,6.,3.13,.14)+.46*hill(-18.5,8.5,2.26,3.50)
    h+=1.00*hill(8.2,12.,5.46,2.9,-.08)+.54*hill(17.16,8.1,2.75,3.1)
    h+=.73*hill(-4.75,-1.7,1.82,2.7,.3)+.64*hill(4.,4.,1.95,1.62)
    h+=.81*hill(4.79,-5.48,1.8,1.51)-.23*hill(-4.6,-4.8,1.62,1.37)
    h+=.62*hill(-22.5,-2,1.4,3.5)+.6*hill(22.,4.7,2.7,2.1)
    # Radiating shoulders, cliff observation points and hidden NE basin.
    h+=1.94*hill(-20.9,-15.5,5.4,4.1,.12)+.46*hill(-14.35,-14.3,2.6,3.4)
    h+=1.14*fl(-Z,10.,16.3)*fl(X,5,11)+1.55*hill(19.,-15.92,4.,4.2,-.12)
    h+=2.6*hill(12.55,-30.7,4.8,3.00)+1.44*hill(22.4,-24.,2.8,5.9)
    h+=.96*hill(-19.1,-22.6,1.9,4.74,.22)
    def fix(d,y,padding,skirt):
        nonlocal h
        h=mix(h,y,fl(d,padding+skirt,padding))
    fix(rect(-21.2,-10.,-5.8,5.36),.14,.42,1.8)
    fix(rect(-19.,-8.3,-8.55,-5.6),.14,.41,.8)
    fix(rect(10.8,19.5,-7.65,5.5),.14,.42,1.4)
    fix(rect(-18.,-9.,-27.,-18.),.14,.44,1.7)
    fix(rect(11.,18.,-26.,-19.),1.28,.45,1.8)
    fix(rect(-1.6,1.6,-13.45,4.2),.14,.32,1.5)
    fix(rect(-1.9,1.9,8.7,12.6),.04,.5,1.2)
    fix(rect(-20.,18.5,-10.1,-9.),.14,.21,1.5)
    for label in ('node_a','node_b','node_c','relic','table','old_3','old_4','old_5','old_6','old_7'):
        fix(disk(*ANCHORS[label]),.14,1.21 if label.startswith('node') or label=='relic' else .74,.82)
    for label in ['old_1','old_2','guide']:
        fix(disk(*ANCHORS[label]),.14,.67,.95)
    # Hand-shaped trail shoulders. Smooth the walkable paths, leave their
    # neighbouring hills alone. Route priorities never mask a crest or a cut.
    trails=np.minimum.reduce([distance(X,Z,p) for name,p in ROUTES.items() if not name.startswith(('underpass','span','wet_'))])
    for _ in range(10):h=mix(h,gaussian_filter(h,1.21),fl(trails,1.44,.41)*.38)
    for label in ('node_a','node_b','node_c','relic','table','old_3','old_4','old_5','old_6','old_7','east_atlas','west_atlas'):
        fix(disk(*ANCHORS[label]),.14,1.21 if label.startswith('node') or label=='relic' else .74,.7)
    for label in ['old_1','old_2','guide']:fix(disk(*ANCHORS[label]),.14,.67,.5)
    fix(rect(-1.9,1.9,8.7,12.6),.04,.5,.75)
    fix(rect(-21.2,-10.,-5.8,5.36),.14,.42,.9)
    fix(rect(-19.,-8.3,-8.55,-5.6),.14,.41,.6)
    fix(rect(10.8,19.5,-7.65,5.5),.14,.42,1.2)
    fix(rect(-18.,-9.,-27.,-18.),.14,.44,1.65)
    fix(rect(11.,18.,-26.,-19.),1.28,.45,1.8)
    fix(rect(-20.,18.5,-10.1,-9.),.14,.21,.9)
    fix(rect(7.5,10.55,-7.7,5.),.14,.41,1.2)
    fix(disk(-2.2,8.2),.14,.55,.72)
    # Controlled riverbed: x=9.30. At the channel's water datum −.055 m,
    # both lips of its 1.10 m wide water sheet meet the submerged ground.
    ditch=np.hypot((X-9.3)/.90,np.maximum(-7.3-Z,0.)/.8)
    canal=np.interp(ditch,[0.,.556,1],[.40,.207,0])*fl(Z,6.3,5.6)
    pond=np.hypot((X-9.6)/1.60,(Z-6.55)/1.25)
    fix(pond,.14,1.21,.49)
    h-=np.maximum(.42*fl(pond,1.14,.16),canal)
    bowl=np.hypot((X+13.65)/2.1,(Z+20.35)/1.16)
    h-=.28*fl(bowl,1.,.04)
    # Sandstone lower gallery. The two northward descents start entirely on
    # the far side of the lock. A lower winding dry thalweg crosses below the
    # natural bridge; topography never fills the space between trunk & earth.
    deckedge=.14+.44*fl(-Z,13.4,15.6)
    middle=mix(deckedge,lead(X,Z),fl(-Z,16.5,22.))
    h=mix(h,middle,fl(-Z,13.4,15.6)*fl(X,-9.35,-5.75)*fl(X,11.,8.15))
    h=mix(h,.14+.44*fl(-Z,13.4,15.6),fl(-Z,12.9,13.4)*fl(-Z,17.22,16.5)*fl(abs(X-1.6),4.,1.6))
    # Collar the entire upper traverse without a cross-camber at either end.
    h=mix(h,lead(X,Z),fl(-Z,20.,22.)*fl(X,-9.7,-9.)*fl(X,11.,10.4))
    leadin=.14-.306*np.clip(-Z-10.08,0.,10.44)
    trench=-3.055+.043*np.cos(.92*X)+.020*np.sin(X*1.8-Z*.43)+.038*np.cos(Z*2.1-X*.3)
    bed=mix(leadin,trench,fl(-Z,18.55,20.55)*fl(np.minimum(abs(X+6.4),abs(X-8.4)),.78,2.2))
    down=cut(X,Z)
    h=mix(h,bed,down)
    ramp=np.minimum(abs(X+6.4),abs(X-8.4))
    h=mix(h,leadin,fl(ramp,1.07,.38)*fl(-Z,9.9,10.16)*fl(-Z,21.10,20.76))
    return np.round(h,4).astype('<f4')
H=chart()
def height(x,z):
    x,z=np.asarray(x),np.asarray(z)
    i=np.clip(np.searchsorted(XAX,x,side='right')-1,0,len(XAX)-2)
    j=np.clip(np.searchsorted(ZAX,z,side='right')-1,0,len(ZAX)-2)
    u=(x-XAX[i])/(XAX[i+1]-XAX[i]);v=(z-ZAX[j])/.4
    return np.where(u+v<=1,H[j,i]*(1-u-v)+H[j,i+1]*u+H[j+1,i]*v,H[j+1,i+1]*(u+v-1)+H[j+1,i]*(1-u)+H[j,i+1]*(1-v))
def centre_foot(x,z):
    # The playable deck uses 19 straight chords, not the smooth growth curve
    # used by the roots below it. The last waypoint is on natural soil.
    zs=np.linspace(-23.2,-15.6,20)
    return np.where((z>=-23.2)&(z<=-15.6),np.interp(z,zs,deck(zs)),height(x,z))
def markers(write_bin=True):
    elev=lambda name,x,z: [x,round(float(height(x,z)),4),z]
    pts={name:elev(name,x,z) for name,(x,z) in ANCHORS.items()}
    pts['span_walk']=[1.6,round(float(centre_foot(1.6,-19.4)),4),-19.4]
    tracks={name:[[x,round(float((centre_foot if name=='span' else height)(x,z)),5),z] for x,z in path] for name,path in ROUTES.items()}
    doc={'world':9,'units':'m','axes':'XYZ, north is -Z','meters':pts,
        'routes_xz':ROUTES,'routes_xyz':tracks,'bridge_xz':[.40,2.80,-23.20,-15.60],
        'survey_bounds':[-25.6,25.6,-32.4,14.],'grid_xyz':{'x':np.round(XAX,4).tolist(),'z':np.round(ZAX,4).tolist(),'y':H.astype(float).round(4).tolist()}}
    (QA/'routes.json').write_text(json.dumps({k:v for k,v in doc.items() if k!='grid_xyz'},indent=2,ensure_ascii=False)+'\n')
    (QA/'survey.json').write_text(json.dumps(doc['grid_xyz'],separators=(',',':'))+'\n')
    if write_bin:H.tofile(OUT/'amg_terrain_chart.bin')
    print(pts)
    for name,p in ROUTES.items():
        worst=(-1,None)
        for (x1,z1),(x2,z2) in zip(p,p[1:]):
            x=np.linspace(x1,x2,100);z=np.linspace(z1,z2,100)
            h=height(x,z) if name!='span' else centre_foot(x,z)
            d=np.abs(np.diff(h))/np.hypot(np.diff(x),np.diff(z))
            i=np.argmax(d)
            if d[i]>worst[0]:worst=(d[i],(round(float(x[i]),2),round(float(z[i]),2)))
        print(name,round(float(worst[0]),4),worst[1])
if __name__=='__main__':markers()
