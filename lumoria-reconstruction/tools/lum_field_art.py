"""Offline geometry source for Lumoria: 12 botanical still lifes & Moon Gate.
Only lum_field_models.bin goes into the game's optional Lumoria pack.
Geometry is indexed. The far index buffer is a strict subset of the near
buffer: remove buds & veins before the silhouette, never swap the support.
"""
import numpy as np
from math import sin,cos,pi,sqrt,tau
import struct,random,io,zlib
from pathlib import Path
V=lambda *p:np.array(p,dtype=float)
X,Y,Z=np.eye(3)
norm=lambda x:x/max(1e-10,np.linalg.norm(x))
dir2=lambda t:cos(t)*X+sin(t)*Z
cross=np.cross
def rgb(c):
    if type(c)==str:return np.array(list(bytes.fromhex(c)),dtype=float)
    return np.array(c,dtype=float)
def shade(c,f):return np.clip(rgb(c)*f,0,255)
STONE,WOOD,MOSS,LEAF,BRASS,AMBER,DEW,SPORE=range(8)
def p32(i):return struct.pack('<I',i)
def arr(type,a):return p32(type)+p32(len(a))+a.tobytes()
class Mesh:
    def __init__(self):
        self.p=[];self.c=[];self.hi=[];self.lo=[]
        self.full=True
    def vertex(self,p,c,kind):
        self.c.append((*rgb(c),round(kind*255/7)))
        self.p.append(np.array(p))
        return len(self.p)-1
    def tri(self,i,j,k):
        self.hi.append([i,j,k])
        if self.full:self.lo.append([i,j,k])
    def quad(self,i,j,k,l):
        self.tri(i,j,k);self.tri(k,l,i)
    def face(self,ps,c,kind,normal=None):
        ids=[self.vertex(p,c,kind) for p in ps]
        if normal is not None and np.dot(cross(ps[1]-ps[0],ps[2]-ps[1]),normal)<0:ids=ids[::-1]
        for j in range(1,len(ids)-1):self.tri(ids[0],ids[j],ids[j+1])
    def save(self):
        p=np.round(np.array(self.p)*2048)/2048
        c=np.rint(np.clip(self.c,0,255))/255.
        hi=np.array(self.hi);lo=np.array(self.lo)
        N=np.zeros_like(p)
        f=cross(p[hi[:,1]]-p[hi[:,0]],p[hi[:,2]]-p[hi[:,0]])
        f=f/np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-12)
        for j in range(3):np.add.at(N,hi[:,j],f)
        N[np.linalg.norm(N,axis=1)<1e-8,:]=Y
        N/=np.linalg.norm(N,axis=1,keepdims=True)
        N=np.rint(N*128.)/128.
        # Godot front faces are clockwise.
        hi=hi[:,::-1].ravel();lo=lo[:,::-1].ravel()
        raw=p32(28)+p32(5)+arr(36,p.astype('<f4'))+arr(36,N.astype('<f4'))+arr(37,c.astype('<f4'))+arr(30,hi.astype('<i4'))+arr(30,lo.astype('<i4'))
        print('vertices',len(p),'triangles',len(hi)//3,len(lo)//3,'z',len(zlib.compress(raw,9)))
        return p32(len(raw))+raw
def loft(c,levels,n,kind,rot=0,jitter=0,tilt=0,aspect=1.,axis=Y,up=X):
    # Generalized elliptical turned profile; radii modulated once per column.
    rows=[];axis=norm(axis);a=norm(up-axis*np.dot(axis,up));b=cross(axis,a)
    r0=[1+R.uniform(-jitter,jitter) for j in range(n)]
    y0=[R.uniform(-tilt,tilt) for j in range(n)]
    for h,r,col in levels:
        row=[]
        if np.isscalar(r):rx=r;rz=r*aspect
        else:rx,rz=r
        for j in range(n):
            t=tau*j/n+rot
            p=c+(h+y0[j])*axis+r0[j]*(rx*a*cos(t)+rz*b*sin(t))
            row.append(m.vertex(p,shade(col,1.+.055*cos(3*t+.47)),kind))
        if rows:
            for j in range(n):m.quad(rows[-1][j-1],rows[-1][j],row[j],row[j-1])
        rows.append(row)
    for k in [0,-1]:
        hs=rows[k]
        if k==0:hs=hs[::-1]
        for j in range(1,n-1):m.tri(hs[0],hs[j],hs[j+1])
def blob(c,r,col,kind=MOSS,n=7,rough=.14):
    rx,h,rz=r
    loft(c,[(-h,.43*rx,shade(col,.55)),(-h*.17,rx,shade(col,.87)),(.57*h,rx*.83,col),(h,.39*rx,shade(col,1.18))],n,kind,jitter=rough,tilt=h*.13,aspect=rz/rx)
def bead(c,r,col,kind=AMBER,n=5,axis=Y):
    if np.isscalar(r):r=[r,r,r]
    rx,h,rz=r
    loft(c,[(-h,.09*rx,shade(col,.7)),(-.18*h,rx,col),(.29*h,rx*.88,shade(col,1.1)),(h,.13*rx,shade(col,1.38))],n,kind,aspect=rz/rx,axis=axis,up=X if abs(axis[0])<.9 else Z)
def tube(ps,width,c,kind=WOOD,n=6,sweep=False):
    ps=np.array(ps,float);ts=[];vec=None
    if np.isscalar(width):width=[width]*len(ps)
    if sweep:
        # Catmull-Rom bends maintain the characteristic twist of living roots.
        old=ps;oldw=width;ps=[];width=[]
        for i in range(len(old)-1):
            a,b,d,e=old[max(i-1,0)],old[i],old[i+1],old[min(i+2,len(old)-1)]
            for u in [0.,.5]:
                ps.append(.5*(2*b+(-a+d)*u+(2*a-5*b+4*d-e)*u*u+(-a+3*b-3*d+e)*u**3))
                width.append((1-u)*oldw[i]+u*oldw[i+1])
        ps.append(old[-1]);width.append(oldw[-1])
    for i,p in enumerate(ps):
        ax=norm(ps[min(i+1,len(ps)-1)]-ps[max(i-1,0)])
        if vec is None:vec=Z if abs(ax[2])<.87 else X
        vec=norm(vec-ax*np.dot(ax,vec));b=cross(ax,vec)
        row=[]
        for j in range(n):
            t=tau*j/n
            off=vec*cos(t)+b*sin(t)
            q=p+width[i]*off
            row.append(m.vertex(q,shade(c,.93+.13*off[1]+.085*cos(j*2.7+.3*i)),kind))
        if ts:
            for j in range(n):m.quad(ts[-1][j-1],ts[-1][j],row[j],row[j-1])
        ts.append(row)
    for k in [0,-1]:
        hs=ts[k]
        if k==0:hs=hs[::-1]
        for j in range(1,n-1):m.tri(hs[0],hs[j],hs[j+1])
def leaf(p,d,w,c,kind=LEAF,up=Y,curl=.02,lean=.0,simple=False):
    # A v-fold along the midrib, with an offset tip and colour gradient.
    ax=norm(d)
    if abs(up@ax)>.992:up=Z
    side=norm(cross(up,ax));front=cross(ax,side)
    start=m.vertex(p,shade(c,.53),kind)
    prev=None
    for u,f in ([(.52,1)] if simple else [(.24,.66),(.50,1.),(.78,.66)]):
        centre=p+d*u+front*curl*sin(pi*u)+side*(lean*u*u)
        ids=[m.vertex(centre+w*f*(side*k+front*(.32 if k==0 else .09)),shade(c,(.76+.4*u)*([.91,1.09,.98][k+1])),kind) for k in (-1,0,1)]
        for j in [0,1]:
            if prev is None:m.tri(start,ids[j],ids[j+1])
            else:m.quad(prev[j],ids[j],ids[j+1],prev[j+1])
        prev=ids
    tip=m.vertex(p+d+side*lean,shade(c,1.23),kind)
    for j in [0,1]:m.tri(ids[j],tip,ids[j+1])
def star(p,s,c,n=5,up=Y):
    t0=R.uniform(0,tau)
    right=norm(cross(up,Z if abs(up[2])<.85 else X));forward=cross(right,up)
    for j in range(n):
        t=t0+j*tau/n
        leaf(p,(right*cos(t)+forward*sin(t)+up*.28)*s,s*.40,c,LEAF,up,.12*s,simple=True)
    bead(p+up*s*.27,s*.26,'ffe090',AMBER,5)
def spray(p,r,colors,number=7,h=1.):
    for j in range(number):
        t=j*2.4+R.uniform(-.3,.3);L=R.uniform(.60,1.)
        leaf(p,(dir2(t)*.77+h*Y*R.uniform(.12,.95))*r*L,r*.143*L,R.choice(colors),curl=r*.13,lean=r*R.uniform(-.11,.15))
def caps(p,h,c):
    tube([p,p+h*V(.056,.4,.03),p+h*V(.13,.77,0)],[h*.133,h*.088,h*.072],'debe86',LEAF,5)
    loft(p+h*V(.13,.77,0),[(-h*.079,.11*h,'e99342'),(-h*.019,.38*h,'ffe984'),(0,.39*h,'ffaf53'),(.15*h,.27*h,c),(.214*h,.07*h,shade(c,1.3))],8,LEAF)
def crystal(p,v,r,c):
    loft(p,[(0,.73*r,shade(c,.58)),(.68*np.linalg.norm(v),r,c),(np.linalg.norm(v),r*.025,shade(c,1.5))],5,DEW,axis=norm(v),up=Z)
def leaf_wreath(sku,colors,large=False):
    for j in range(11 if large else 8):
        t=j*2.41+sku*.7
        mat=R.choice(colors)
        leaf(dir2(t)*.09+Y*.07,dir2(t)*R.uniform(.29,.435)+Y*(R.uniform(.08,.27) if large else R.uniform(-.02,.16)),R.uniform(.066,.118),mat,curl=R.uniform(.02,.074),lean=.07)
def moss(c,x=.39,z=.32,n=7):
    for j in range(n):
        t=tau*(j+.16*R.random())/n
        p=c+V(cos(t)*x,0,sin(t)*z)*R.uniform(.88,1.12)
        r=R.uniform(.065,.139)
        blob(p,(r,.49*r,r*.83),R.choice(['5e8434','477538','638336','759344','568449']),n=6)
def spore(p,w,c):
    bead(p,(w*.66,w*1.59,w*.66),c,SPORE,4)
def log(c,L,r,a):
    ax=dir2(a)
    for j in [1,-1]:
        end=c+j*L*.5*ax
        loft(end,[(-.012,r*.85,'6b3f26'),(.012,r*.87,'a3794d'),(.013,r*.79,'d7a364'),(.014,r*.59,'9b643d'),(.017,r*.52,'c6985f'),(.020,r*.29,'a66c3a'),(.022,r*.19,'d39e65')],10,WOOD,jitter=.056,axis=ax*j,up=Y)
    tube([c+ax*L*.5,c+V(.03,.012,.02),c-ax*L*.5],[r*.99,r,r*.95],'71402b',WOOD,12)
    m.full=False
    for t in np.linspace(-1.5,1.5,6):
        d=norm(cross(Y,ax))*sin(t)+Y*cos(t)
        tube([c+ax*L*.48+d*r*.98,c+d*r+.011*Y,c-ax*L*.47+d*r*.92],[.012,.022,.013],R.choice(['522d1e','91623e']),WOOD,4)
    m.full=True
# Product contact plane. All supports extend to or below the floor.
LEVELS=[.191,.193,.240,.235,.237,.196,.222,.266,.227,.232,.228,.300]
def bed(i):
    y=LEVELS[i]
    laurel=['518138','537647','619459','397763','749545']
    dark=['3b676a','2e5e5e','33776c','538958']
    leafs=dark if i in (1,4,6,9,10,11) else laurel
    # Split branch, glacial slate, flower corolla, turned bough or broken root.
    if i in (0,1,5,6,9,10):
        blob(Y*.026,(.38,.128,.31),'394c35',MOSS,10)
        leaf_wreath(i,leafs,i in (0,5,6,9))
        palette={0:['f8eab9','e9b86f','e5d6a5'],1:['4c598b','506b92','7c8fbb'],5:['36816e','4f9284','3f7d68'],6:['51a796','449785','86caad'],9:['d68a74','eab590','eaba93'],10:['784d8b','694980','525781']}[i]
        n=8 if i!=1 else 6
        for j in range(n):
            t=(j+i*.15)*tau/n
            leaf(dir2(t)*.042+Y*(y-.094),dir2(t)*(.34+.054*sin(t*4.77)) + Y*(.104+.06*cos(t*2.7)),.113,R.choice(palette),curl=.031,lean=.045)
        blob(Y*(y-.044),(.237,.046,.2),'656038' if i in (0,5,9) else '425747',MOSS,8,.08)
    elif i==2:
        log(Y*.074,.875,.172,.51)
        moss(Y*.105,.25,.19,6)
    elif i in (3,4):
        col='50435c' if i==4 else '586c60'
        loft(Y*0,[(-.085,.432,'343e38'),(.012,.491,shade(col,.65)),(.128,.416,col),(.179,.409,shade(col,1.3)),(.191,.289,shade(col,.8)),(y,.30,col)],8,STONE,rot=i*.74,jitter=.107,aspect=.72)
        if i==3:moss(Y*.135,.343,.245,6)
    elif i==7:
        loft(Y*0,[(-.04,.399,'48261f'),(.081,.336,'775135'),(.253,.287,'87623e'),(.268,.262,'bc8758'),(.27,.198,'977149')],11,WOOD,jitter=.116,aspect=.88)
        for j in range(5):
            d=dir2(j*2.4)
            tube([.26*d+Y*.221,.31*d+Y*.092,.454*d-Y*.003,.503*d-Y*.027],[.038,.073,.049,.004],'734628',WOOD,6)
    elif i in (8,11):
        col='55694f' if i==8 else '3b5753'
        loft(Y*0,[(-.08,.411,'34372e'),(.047,.396,col),(.101,.362,'8c7449'),(.132,.341,col),(y-.018,.269,'493d30'),(y,.251,'775932')],10,STONE,jitter=.055,aspect=.94)
        for j in range(6):
            t=j*tau/6
            tube([.58*dir2(t)-Y*.04,.405*dir2(t+.27)+Y*.065,.32*dir2(t+.57)+Y*.194,.208*dir2(t+1)+Y*y,.081*dir2(t+1.5)+Y*(y-.037)], [.018,.062,.047,.052,.009],R.choice(['8c5a35','63452e','704527']),WOOD,6,True)
        if i==11:
            # Faceted gilt heartwood clasp; no circular neon target.
            for s in [-1,1]:
                tube([V(.22*s,.134,.18),V(.361*s,.229,.011),V(.431*s,.492,-.088),V(.379*s,.676,-.148),V(.324*s,.714,-.163)],[.072,.062,.044,.023,.005],'90673a',WOOD,7,True)
                for j in range(3):leaf(V(.388*s,.338+j*.098,-.08),V(.151*s,.109+.048*j,-.076),.064,'56995d',LEAF,Z,curl=.026)
                bead(V(.359*s,.66,-.114),(.029,.073,.024),'88edbb',DEW)
            bead(V(0,.16,.34),(.069,.081,.027),'84f5bb',DEW)
    # Biome-specific side stories: the field version still uses the SKU mesh.
    if i==0:
        for x,z,h in [(-.30,-.10,.28),(-.39,.008,.18),(.33,-.16,.22)]:
            p=V(x,.077,z);tip=p+Y*h
            tube([p,p*.98+Y*h*.72,tip],[.009,.008,.005],'9f8847',LEAF,4)
            bead(tip,(.024,.062,.022),'ffcb6b',AMBER,5)
    if i==1:
        for s in [-1,1]:
            t=-.61 if s<0 else .78
            tube([V(.245*s,.068,-.16),V(.41*s,.165,-.026),V(.427*s,.296,.073),V(.392*s,.401,.12)],[.017,.014,.009,.005],'967343',WOOD,5)
            leaf(V(s*.414,.302,.073),V(s*.148,.071,-.011),.062,'98b990',up=Z)
            bead(V(s*.392,.352,.125),(.048,.062,.048),'64619c',LEAF,7)
            if s==1:caps(V(.29,.036,-.205),.254,'7d598a')
    if i==2:
        caps(V(.273,.051,-.073),.22,'cc6129');caps(V(-.25,.04,.05),.28,'c16836')
    if i==3:
        for k in range(3):
            p=V(-.294+.032*k,.128,.118-.042*k)
            tip=p+V(-.061,.13+.07*k,.008)
            tube([p,tip],[.008,.005],'978738',LEAF,4)
            bead(tip,(.018,.032,.018),'e6a14e',AMBER)
    if i==4:
        for k in range(6):
            d=dir2((k+.22)*tau/6)
            crystal(d*.302+Y*.107,d*.094+Y*R.uniform(.097,.255),R.uniform(.033,.073),['ed8f67','cc5971','ffc27d'][k%3])
    if i==5:
        for j in range(5):
            d=dir2(j*2.4+.12)
            tip=d*.31+Y*(.268+.077*cos(j*5.7))
            tube([d*.2+Y*.056,d*.283+Y*.18,tip],[.012,.008,.006],'5f9a5f',LEAF,4)
            star(tip,.062,'9bcaf5')
    if i==6:
        for j in range(6):
            d=dir2(j*2.4+.16)
            p=d*.371+Y*.255
            leaf(.136*d+Y*.107,.237*d+Y*.143,.047,'77b69a',curl=.024)
            bead(p,(.021,.031,.021),'b6ffe1',DEW)
    if i==7:
        for j in range(8):
            d=dir2(j*.73+.05);p=d*.29+Y*.23
            tip=d*.342+Y*R.uniform(.06,.186)
            tube([p,d*.33+Y*.207,tip],[.016,.011,.008],'e79432',AMBER,4)
            bead(tip,(.022,.031,.02),'fab131',AMBER)
    if i==8:
        for j in range(4):
            t=j*1.6
            leaf(dir2(t)*.22+Y*.15,dir2(t+.23)*.237+Y*(.131+.096*cos(t)),.085,'7ba743',curl=.04)
    if i==9:
        for j in range(7):
            d=dir2(j*2.4+.66)
            leaf(d*.238+Y*.13,d*.194+Y*(.202+.04*cos(j)),.053,'edc7b5',curl=.045)
    if i==10:
        for j in range(4):
            d=dir2(j*1.66+.6)
            tube([d*.25+Y*.047,d*.39+Y*.227,d*.411+Y*.381],[.02,.011,.008],'456c63',LEAF,5)
            for k in range(4):
                bead(d*(.402+.023*cos(k*pi))+Y*(.254+k*.046),(.029,.042,.029),['c29bd6','694691','a375ce','ccadeb'][k],LEAF)
    # Small details disappear as an indexed LOD; hue and silhouette survive.
    m.full=False
    for j in range(3):
        t=j*2.41+1.1*i
        p=.365*dir2(t)-Y*.013
        spray(p,R.uniform(.142,.217),leafs,4)
        blob(p+.014*Y,(.078,.044,.069),R.choice(['4a6246','607343','3b5530']),n=5)
    if i in (0,3,7,8,11):
        for j in range(3):
            p=.386*dir2(.79+j*.32)+Y*.059
            star(p,.047,'f0deb4',5)
    for j in range(3+i//4):
        t=R.uniform(0,tau);r=R.uniform(.268,.344)
        spore(dir2(t)*r+Y*R.uniform(.34,.72),R.uniform(.005,.011),['f3e996','b8e4ed','ffdd84','fee99a','fdb67c','d4e5ff','bcffda','feca7c','f5dd80','fff4c9','dfa9ff','b4ffc8'][i])
def board(cx,y,z,w,h,d,c,kind=WOOD,cut=.06):
    # Clipped corners and double chamfer around carved panels.
    ring=[];old=[]
    for dz,inset,factor in [(-d*.5,.014,.96),(-d*.5+.013,0,1.05),(d*.5-.013,0,.81),(d*.5,.014,.92)]:
        a=w*.5-inset;b=h*.5-inset
        k=min(cut,a*.68,b*.72)
        pts=[V(cx+x,y+v,z+dz) for x,v in [(-a+k,-b),(a-k,-b),(a,-b+k),(a,b-k),(a-k,b),(-a+k,b),(-a,b-k),(-a,-b+k)]]
        if old:
            for j in range(8):
                m.face([old[j-1],old[j],pts[j],pts[j-1]],shade(c,factor),kind)
        else:m.face(pts[::-1],c,kind)
        old=pts
    m.face(old,c,kind)
def gate():
    green=['377755','4b8144','568c51','698a43','75a854','649648']
    # Moss slate threshold, stepped open jambs and offset voussoirs.
    board(0,.019,-.153,3.54,.182,1.04,'546357',STONE,.07)
    board(0,-.074,-.751,2.64,.225,.45,'657665',STONE,.04)
    for s in (-1,1):
        for j,(y,w,h) in enumerate([(.147,.936,.40),(.397,.866,.119),(.71,.767,.534),(1.21,.697,.483),(1.536,.807,.168)]):
            board(1.634*s,y,.049,w,h,.841 if j in [1,4] else .76,['50635e','92a581','656a5a','658071','84947b'][j],STONE)
        board(s*1.63,.949,-.368,.406,.875,.111,'3e5345',STONE,.095)
        board(s*1.63,.95,-.43,.32,.771,.044,'a78554',BRASS,.088)
        board(s*1.63,.95,-.466,.265,.72,.041,'2f4842',STONE,.071)
        tube([V(s*1.635,.679,-.497),V(s*1.635,1.18,-.497)],.009,'deb06b',BRASS,5)
        for j in range(3):
            leaf(V(s*1.636,.722+j*.11,-.50),V(s*(-1)**j*.095,.155,-.008),.038,'a8ce80',LEAF,-Z,.01)
        bead(V(s*1.636,1.158,-.518),(.052,.085,.033),'9af4bf',DEW,6)
    def point(t,r,d):
        return V((1.343+r)*cos(t),1.515+(1.228+r)*sin(t),d)
    for j in range(15):
        A=pi*j/15+.006;B=pi*(j+1)/15-.006
        w=.568+R.uniform(-.043,.056)+(.10 if j==7 else 0)
        col=R.choice(['607a6b','708774','77907a','708271','778979','62776d'])
        prev=None
        for z,r0,r1,delta,light in [(-.384,.049,w-.045,.016,1.13),(-.346,.0,w,.0,1.),(.35,.0,w,.0,.91),(.381,.03,w-.03,.01,1.06)]:
            cur=[point(A+delta,r0,z),point(A+delta,r1,z),point(B-delta,r1,z),point(B-delta,r0,z)]
            if prev:
                for k in range(4):m.face([prev[k-1],prev[k],cur[k],cur[k-1]],shade(col,light),STONE)
            else:m.face(cur[::-1],col,STONE)
            prev=cur
        m.face(prev,col,STONE)
        if j in [0,1,2,3,4,10,11,12,13,14]:
            k=(A+B)*.5
            m.face([point(k,.1,-.389),point(k+.052,.29,-.389),point(k,.442,-.389),point(k-.052,.29,-.389)],'b29357',BRASS,-Z)
            m.face([point(k,.158,-.394),point(k+.029,.29,-.394),point(k,.387,-.394),point(k-.029,.29,-.394)],'354f47',STONE,-Z)
            bead(point(k,.29,-.402),(.031,.029,.022),'ebc680',BRASS,5)
    for r,col in [(.06,'b79458'),(.468,'a77f48')]:
        tube([point(j*pi/37,r,-.415) for j in range(38)],.019,col,BRASS,5)
    # Patinated plaque behind the same original, localized Label3D.
    board(0,2.907,-.425,1.972,.44,.151,'795033',WOOD,.162)
    board(0,2.908,-.518,1.906,.383,.059,'ba8c4f',BRASS,.14)
    board(0,2.909,-.563,1.84,.319,.051,'263f38',STONE,.145)
    for s in (-1,1):
        bead(V(s*.77,2.908,-.598),(.031,.042,.022),'e9be77',BRASS)
        leaf(V(.632*s,2.904,-.601),V(.099*s,.073,0),.026,'cf9f55',BRASS,-Z,.005)
        leaf(V(.632*s,2.904,-.601),V(.099*s,-.073,0),.026,'cf9f55',BRASS,-Z,.005)
    # Woodcut sun in a spreading crown, nestled above the shop sign.
    center=V(0,3.405,-.292)
    for j in range(13):
        t=tau*j/13
        d=V(cos(t),sin(t),0)
        leaf(center+Y*.006,d*(.441+.077*cos(t*5)),.092,'508255' if j%2==0 else '367359',LEAF,-Z,.09)
    loft(center,[(.003,.25,'6c462e'),(.128,.233,'b28447'),(.159,.216,'cca957'),(.173,.186,'3c5249'),(.194,.133,'28423d')],16,BRASS,axis=-Z)
    for j in range(8):
        t=tau*j/8
        bead(center-Z*.206+V(cos(t),sin(t),0)*.154,(.014,.016,.018),'e6b461',BRASS,5)
    bead(center-Z*.221,(.083,.116,.063),'a9ffc3',DEW,7)
    for s in (-1,1):
        # Branches sweep behind the portal, then clasp the arch and run down its face.
        def v(x,y,z):return V(x*s,y,z)
        tube([v(2.53,-.213,.216),v(2.197,.427,.213),v(2.181,1.23,.165),v(1.963,2.123,.133),v(1.752,2.595,-.029),v(1.124,3.167,-.201),v(.736,3.254,-.201),v(.148,3.389,-.156)],[.427,.358,.227,.232,.185,.126,.094,.037],'65442e',WOOD,9,True)
        tube([v(2.571,.012,.123),v(2.179,.483,-.047),v(2.066,1.194,-.231),v(1.832,1.697,-.287),v(1.765,2.147,-.337),v(1.548,2.469,-.397),v(1.461,2.665,-.469),v(.8,3.148,-.386),v(.248,3.31,-.282)],[.187,.169,.145,.143,.126,.083,.061,.043,.012],'805335',WOOD,8,True)
        tube([v(1.887,.427,-.307),v(1.925,.992,-.393),v(2.068,1.781,-.205),v(2.47,2.093,-.055),v(2.78,2.146,-.091),v(3.094,2.378,-.069)],[.079,.062,.141,.09,.056,.009],'805335',WOOD,7,True)
        tube([v(2.39,2.026,.00),v(2.51,2.326,.051),v(2.495,2.504,.086),v(2.632,2.705,.055)],[.05,.043,.02,.004],'66452e',WOOD,5,True)
        for j in range(5):
            tube([v(2.173,.69,0),v(2.154+.194*cos(j),.338,-.249+.09*j),v(2.25+.29*cos(j*2.7),.12,-.64+.221*j),v(2.542+.556*cos(j*3),.038,-.817+.443*j),v(2.99+.47*cos(j*4),-.167,-.974+.472*j)],[.156,.136,.092,.057,.003],'80502f' if j%2 else '644330',WOOD,7,True)
        # Hanging seed lantern. Bone ribs sit just outside the amber glass.
        lp=v(2.666,1.472,-.086)
        tube([lp+Y*.283,lp+Y*.671],.014,'59402b',WOOD,5)
        loft(lp,[(-.286,.046,'b18e5a'),(-.228,.114,'c5934d'),(-.203,.153,'553e27'),(-.184,.176,'c19860'),(.177,.159,'ba7b38'),(.193,.191,'865936'),(.24,.189,'695138'),(.289,.068,'af8451')],8,BRASS,rot=.18)
        loft(lp,[(-.182,.16,'e4993c'),(-.101,.193,'ffce72'),(.041,.177,'ffe5a2'),(.17,.145,'ffc467')],8,AMBER,rot=.18)
        for j in range(8):
            d=dir2(.18+j*tau/8)
            tube([lp-Y*.194+.17*d,lp-Y*.106+.198*d,lp+Y*.045+.182*d,lp+Y*.182+.155*d],.011,'67502c',BRASS,4)
        bead(lp-Y*.313,(.032,.073,.032),'ffbf61',AMBER,5)
        # Growing pockets in the stone, lower roots and hanging ivy.
        for j in range(4):
            q=v(2.02+.27*j,.052,-.347+.201*cos(j*4))
            blob(q,(.382,.235,.374),R.choice(['57714a','54703e','495e3b']),MOSS)
            spray(q+Y*.114,.26+.121*R.random(),green,7)
        for j in range(3):
            q=v(1.25+.227*j,.027,-.529)
            spray(q,.236,green,5)
        for p in [v(2.888,2.231,-.074),v(2.524,2.524,.093),v(2.063,1.848,-.181),v(1.627,2.662,-.197),v(.994,3.128,-.210),v(.43,3.28,-.171)]:
            spray(p,.476,green,7,.98)
        m.full=False
        for j in range(6):
            t=.31+j*.18 if s>0 else pi-.29-j*.18
            p=point(t,.524,-.21)
            blob(p,(.17,.102,.127),R.choice(['678844','456433','7a884c']),MOSS)
            for k in range(3):
                leaf(p,V(R.uniform(-.13,.13),.125+R.random()*.13,-.166),.055,R.choice(green),LEAF,-Z,.019)
        for j in range(4):
            p=v(2.082+.197*j,1.926+.051*j,-.136)
            if j==3:p=v(1.232,2.833,-.426)
            l=.518+.436*R.random() if j!=3 else .316
            end=p+v(-.098,-l,-.032)
            tube([p,p+v(.029,-l*.28,-.023),p+v(-.081,-l*.58,-.019),end],[.018,.012,.009,.003],'486339',LEAF,5)
            for k in range(6):
                a=(k+.55)/6.
                q=p+v(.042*sin(5*a)-.059*a,-l*a,-.023)
                leaf(q,v((-1)**k*(.092+.015*R.random()),-.119,-.039),.052,R.choice(green),LEAF,-Z,.025,simple=True)
        for j in range(14):
            p=v(1.616+R.uniform(-.27,1.45),R.uniform(.061,.144),R.uniform(-.79,-.56))
            star(p,.086*R.uniform(.7,1.1),'ffc997' if j%3 else 'ffe7be')
        for j in range(4):
            p=v(2.066+R.random()*.881,.042,-.508-.181*R.random())
            caps(p,.184+.131*R.random(),'e28245')
        m.full=True
if __name__=='__main__':
    data=[]
    for i in range(13):
        R=random.Random(30144+i*931);m=Mesh()
        if i<12:bed(i)
        else:gate()
        data.append(m.save())
    offsets=np.cumsum([56]+[len(d) for d in data[:-1]])
    raw=b'LFM1'+offsets.astype('<u4').tobytes()+b''.join(data)
    Path(__file__).with_name('lum_field_models.bin').write_bytes(raw)
    print(len(raw),'bytes, compressed',len(zlib.compress(raw,9)))
