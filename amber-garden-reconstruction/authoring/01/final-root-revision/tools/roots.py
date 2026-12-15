"""Hand-drawn paths for the gateway, crystal stoa, overlook and arch."""
import numpy as np
from solid import Batch,X,Y,Z,TAU,SOIL,SLATE,WOOD,MOSS,HONEY,WATER,GLEN,CLAY,BLOOM,rng,unit,floor,rgb,tint,norm,tri_grid
import chart as c

def guard(path,tag='AmberBurlGuard',low=.34,high=1.34):
    p=np.asarray(path,float).reshape(-1,3)
    v=np.stack((p-Y*low,p+Y*high),axis=0).reshape(-1,3)
    Batch.collider(tag,v[tri_grid(np.arange(len(v)).reshape(2,-1))])
def lichen(mesh,at,phase,r=.55,k=8):
    for i in range(k):
        a=phase+i*2.39996
        mesh.leaf(at+np.array([np.cos(a)*r*.11,0.,np.sin(a)*r*.11]),a,r*rng.uniform(.36,.88),r*rng.uniform(.066,.147),r*rng.uniform(-.13,.53),rng.choice(['3c7751','477447','62853c']),rng.choice(['b3c05b','b3d165','aacd72']))
def pendant(b,at,d,phase,luminous=True):
    p=np.asarray(at);q=p+d*Y*(-1.)
    b.stem([p,q+Y*.72*d+X*.089,q+Y*.35*d-X*.05+Z*.064,q],[.029,.026,.016,.009],'748953',MOSS,k=4,sub=1)
    for i in range(7):
        a=phase+i*2.39996
        b.leaf(p-Y*d*(i+.33)/7,a,rng.uniform(.084,.19),.044,-.1,'427442','a6bc5b')
    if luminous:
        b.berry(q,.064,.175,'f3aa40',HONEY,n=6)
        for i in range(3):b.leaf(q+Y*.07,phase+i*TAU/3,.068,.025,-.11,'9b6642','ffadb4',BLOOM)
def petalstar(b,at,scale,phase):
    # Lantern epiphytes cling to the inner cambium. A pink involucre and
    # pale curved petals protect a faceted amber heart.
    for i in range(7):
        b.leaf(at,phase+i*TAU/7,scale*.27,scale*.094,scale*(.05+.055*np.cos(i*1.72)),'bf4540','efa178',BLOOM)
    for i in range(5):b.leaf(at+Y*.018,phase+i*TAU/5,scale*.14,scale*.058,scale*.089,'f09c5f','fff6c1',BLOOM)
    b.berry(at+Y*.07*scale,.057*scale,.105*scale)
def arch():
    gate=Batch('AmberWovenGate',threshold=(.012,.025),shadow=True)
    leaves=Batch('AmberWovenGateOrchids',end=28.)
    detail=Batch('AmberWovenGatePhloem',grade=1,end=21.)
    for s in [-1,1]:
        side=s*X
        raw=np.array([[3.36,-.43,4.35],[3.42,.59,4.34],[3.20,1.56,4.25],[3.33,2.77,4.28],[2.65,3.54,4.53],[1.76,4.11,4.82],[.19,4.51,4.85],[-1.40,4.09,4.68],[-2.59,3.51,4.51]],float)
        raw[:,0]*=s
        raw[:,2]+=s*np.array([0,.13,.28,.25,.19,.15,-.08,-.13,-.11])
        raw[:,1]+=.22*s*np.sin(np.arange(len(raw))*.79)
        shell=gate.stem(raw,[.82,.66,.45,.52,.46,.39,.33,.23,.09],'814d2e',k=16,sub=4,key=s*.46,ribs=.152)
        # Grown winding ridges and high-contrast fluted folds, on both sides.
        for j in [1,4,7,10,13,15]:
            run=shell[:-1:2,j]
            radii=.041+.022*np.cos(np.arange(len(run))*.5+j*.33)
            detail.stem(run,radii,['ad7542','664126','a46939'][j%3],k=5,sub=1,ribs=.033)
        rose=np.array([side*3.35+Y*.25+Z*4.4,side*3.89+Y*1.14+Z*4.72,side*3.5+Y*2.86+Z*4.85,side*2.69+Y*3.31+Z*4.82,side*1.92+Y*4.36+Z*4.29,side*1.01+Y*4.99+Z*4.43,-side*.27+Y*4.91+Z*4.85])
        gate.stem(rose,[.43,.34,.23,.21,.17,.13,.013],'955c31',k=11,sub=3,key=1.6*s)
        bow=[side*3.28+Y*1.71+Z*4.39,side*3.54+Y*2.96+Z*3.91,side*3.39+Y*4.04+Z*4.23,side*2.44+Y*4.84+Z*4.75,side*1.39+Y*4.33+Z*5.04,side*.26+Y*4.56+Z*4.83]
        gate.stem(bow,[.38,.33,.28,.17,.14,.08],'623c29',k=10,sub=3,key=-s)
        # Outward-straining buttresses. No swept feet across either trail.
        for j,(xx,zz) in enumerate([(4.62,5.02),(4.85,3.04),(3.25,2.97),(2.21,4.72),(3.94,5.73)]):
            p=raw[1]+Y*(.115*j);q=floor(xx*s,zz,-.072)
            leg=[p, c.mix(p,q,.32)+side*.213+Y*.16,c.mix(p,q,.58)+Y*.03,c.mix(p,q,.77)-Y*.04,q]
            gate.stem(leg,[.32,.245,.173,.11,.027],'734628',k=9,sub=3,key=.5*j)
            lichen(leaves,leg[2]+Y*.12,j*.79,.39,6)
        # Low ambiguous non-walkable rises have precise foot colliders.
        theta=np.linspace(0,TAU,13)
        guard([side*3.35+Z*4.35+.691*(X*np.cos(t)+Z*np.sin(t)) for t in theta],'AmberGateBoles',high=2.31)
        for j in [3,5,7,9,10,12,14,16,19,21,24,27]:
            k=np.argmax(shell[j,:,2])
            p=shell[j,k]
            lichen(leaves,p,j,.46+(.18 if j>=9 else .04),7)
            if j in [3,9,12,14,21,24]:
                direct=unit(np.array([-.31*s,.2,.91]))
                leaves.stem([p-Y*.12,p+direct*.24],[.039,.016],'527a3c',MOSS,k=4)
                petalstar(leaves,p+direct*.24,rng.uniform(.91,1.43),j)
        for j in [2,3,4,5]:
            p=bow[j]
            lichen(leaves,p+Y*.15,s+j,.94,9)
            if j in [2,3]:pendant(leaves,p+Z*.11,.67*j-.27,s*.39+j)
        for j in [15,17,19,23]:
            a=shell[j,np.argmin(shell[j,:,1])]
            dl=.47+.12*np.sin(j*s)
            if a[1]-dl>3.32:pendant(leaves,a,dl,j)
        # Small resin eyes with asymmetric burls, not a neon frame.
        for j in [4,7,10]:
            p=shell[j,np.argmax(shell[j,:,2])]
            for i in range(3):
                q=p+side*.053*i+Y*.12*i
                detail.berry(q,.046,.16,'e49a43',HONEY,5)
    # A spiral honeypod is the apex fastening, clear of the northward view.
    path=[]
    for j in range(25):
        t=j/24; r=.44*(1-.83*t)
        path.append(X*(r*np.sin(t*TAU*1.51))+Y*(4.35+r*np.cos(t*TAU*1.51))+Z*5.22)
    gate.stem(path,np.linspace(.11,.047,len(path)),'ad753c',k=7,sub=1)
    leaves.berry(np.array([0.,4.32,5.21]),.137,.24)
    # The elder crown breaks the skyline left of the path. A lifted
    # buttress frames that far silhouette from the arrival marker.
    for batch in [gate,leaves,detail]:
        for pts,nn,colors,uv in batch.parts:
            x,y,z=pts.T
            w=c.fl(-x,.10,1.8)*c.fl(-x,4.66,2.67)*c.fl(y,1.12,3.64)
            pts[:,0]-=.285*w
            pts[:,1]+=1.04*w
            pts[:,2]+=.176*w
def span():
    b=Batch('AmberRibbedSpan',threshold=(.013,.028),shadow=True)
    d=Batch('AmberSpanJewels',end=26.,grade=1)
    # A continuous living cambium surface follows the four-decimetre survey
    # grid, rising towards the northern shelf. Its exact triangles are saved.
    x,z=np.meshgrid(np.linspace(.4,2.8,7),np.linspace(-15.6,-23.2,20))
    t=(-z-15.6)/7.6
    y=c.mix(.58,c.lead(x,-23.2),t)+.28*np.sin(t*np.pi)
    mesh=np.stack([x,y,z],axis=2);v=mesh.reshape(-1,3)
    idx=tri_grid(np.arange(len(v)).reshape(x.shape))[:,::-1]
    uv=np.stack([x*1.6,z*.40],axis=2)
    bark=tint('a27243')*(.9+.08*np.sin(x*11.51+.96*np.cos(z*1.77))+.1*np.sin(x*9.4))[:,:,None]
    b.mesh(v,idx,bark.reshape(-1,3),WOOD,uv,hit='AmberLivingSpan')
    # Hollow underside built from a sequence of fluted elliptical rings,
    # stopping just at the clay lip. Roots blend into rock on either end.
    for j in range(5):
        a=j/4;path=[]
        for i in range(15):
            f=i/14;edge=abs(f-.5)*2.
            p=np.array([.64+a*1.92+.135*np.sin(f*TAU+j),float(c.deck(-15.6-f*7.6))-.36-edge**5*.33,-15.58-7.66*f])
            path.append(p)
        b.stem(path,.345+.043*np.sin(np.arange(15)*.71+j),'774329',k=10,sub=1,key=j,ribs=.10,squash=.91)
    for s in [-1,1]:
        branch=[];crown=[]
        for i in range(20):
            p=mesh[i,0 if s==-1 else -1]
            branch.append(p+X*s*.055-Y*.113)
            crown.append(p+Y*(.61+.139*np.sin(i*1.01+s*.75))+X*s*(.071+.073*np.sin(i*1.34)))
        b.stem(branch,np.full(20,.176),'79512f',k=10,sub=1,key=s)
        b.stem(crown,np.full(20,.089),'8e5c34',k=8,sub=1,key=s)
        guard([q+Y*.092 for q in branch],high=1.11)
        for i in range(0,20,3):
            p,q=branch[i],crown[i]
            b.stem([p,(p+q)*.5+X*.11*s,q],[.113,.088,.071],'83542e',k=6,sub=2,key=i)
            if i<17:
                d.stem([p+Y*.16,crown[i+1]-Y*.19,crown[i+3]],[.036,.040,.021],'aa7845',k=4,sub=2)
            lichen(d,q,i*s,.28,5)
            if i in (0,9,18):b.berry(q+Y*.064,.077,.155,'ffb748')
        for i in [3,5,7,10,12,15]:
            pendant(d,branch[i]+X*s*.14,rng.uniform(.25,.57),i,False)
        # Secondary twining undersides emerge from the two cliff lips.
        for side in (-1,1):
            p=mesh[0 if side>0 else -1,0 if s<0 else -1]
            d0=Z*(-side)
            path=[p+Y*.08-X*.15*s,p+d0*.57+X*.32*s-Y*.24,p+d0*1.13+X*.54*s-Y*.82,p+d0*1.22+X*.75*s-Y*1.71,p+d0*1.68+X*.86*s-Y*2.17,p+d0*1.71+X*1.15*s-Y*3.86]
            b.stem(path,[.31,.29,.26,.23,.15,.07],'75462a',k=10,sub=2,key=s*side)
    # A shallow milled crown, no raised steps across the walking line.
    for j in range(1,6):
        p=mesh[:,j]+Y*.002
        d.stem(p,.016,'81512c',k=4,sub=1)
def lip():
    b=Batch('AmberRootParapets',threshold=(.013,.032))
    d=Batch('AmberRockFerns',end=26.,grade=1)
    # Perimeter of U-shaped bed. Deliberate openings at both ramp toes
    # and both bridge landings. Colliders follow the roots, no invisible
    # closure against either the vault or the elevated grove.
    lines=[
        [(-9.01,-11.33),(-9.08,-14.53),(-9.14,-17.35),(-9.08,-20.56),(-8.99,-22.29),(-8.31,-22.89),(-6.64,-23.13),(-4.33,-22.98),(-2.01,-23.04),(.38,-23.15)],
        [(2.82,-23.15),(4.42,-23.09),(6.68,-22.97),(9.08,-23.12),(10.69,-22.91),(11.,-22.01),(11.09,-20.31),(11.03,-17.47),(11.18,-15.34),(11.26,-13.),(11.04,-11.26)],
        [(-3.57,-11.21),(-3.52,-13.21),(-3.48,-15.16),(-3.19,-15.8),(-1.25,-15.84),(.38,-15.63)],
        [(2.82,-15.63),(4.3,-15.89),(5.09,-15.66),(5.56,-14.46),(5.63,-12.49),(5.53,-11.21)]]
    for i,coords in enumerate(lines):
        ps=[floor(x,z) for x,z in coords]
        guard(ps,high=1.15)
        low=[];high=[]
        for j,(p,q) in enumerate(zip(ps,ps[1:])):
            u=unit(np.cross(q-p,Y))
            low.extend([p+Y*.098,(p+q)*.5+Y*.155+u*.068])
            high.extend([p+Y*.53,(p+q)*.5+Y*(.48+.12*np.cos(1.21*j+i))+u*.041])
            b.stem([p-Y*.18,p+Y*.25+u*.06,p+Y*.57],[.188,.113,.067],'765034',k=6,sub=2)
            b.rock(p-Y*.22,[.31,.52,.34],'586c66',n=6,crown='839549',low=True)
            if j%2==0:
                lichen(d,p+Y*.31,i+j,.65,6)
                d.berry(p+Y*.58,.061,.16)
            if j%3!=0:d.stem([p+Y*.11,(p+q)*.5+Y*.26,q+Y*.53],[.051,.045,.036],'a67542',k=5,sub=2)
        low.append(ps[-1]+Y*.08);high.append(ps[-1]+Y*.53)
        b.stem(low,.146,'634732',k=8,sub=2,key=1.44*i)
        b.stem(high,.068,'86653c',k=6,sub=2,key=.76*i)
        b.stem([ps[-1]-Y*.18,ps[-1]+Y*.58],[.16,.085],'795233',k=6)
def undercroft():
    cave=Batch('AmberCrystalStoa',threshold=(.014,.045),shadow=True)
    vines=Batch('AmberStoaClimbers',end=25.,grade=1)
    # Hidden side vault. Leave 2.25 m vertically clear above the valley
    # crossing. A narrow skylight between the counter-leaning layers.
    for i,(x,s) in enumerate([(-4.67,1),(-3.79,-1),(-3.11,1)]):
        p=np.array([x,-.55+.11*i,-19.58])
        cave.rock(p,[.72,1.14-.1*i,2.87],'52655a',n=10,crown='739942',hull=True,slant=[.07,.04*s])
        for z in (-17.64,-21.54):
            foot=floor(x,z,-.52)
            cave.rock(foot,[.75,p[1]-foot[1]+.51,.65],'56635d',n=8,crown='6a864b',hull=True)
        for j in range(3):
            p=np.array([x+.12*j,-.37,-18.80-.75*j])
            vines.berry(p,.071,.29,'eeb863')
    for s in [-1,1]:
        path=[[-4.62,-2.62,-17.75],[-4.08,-1.26,-17.76],[-4.2,-.54,-18.68],[-4.91,-.56,-19.85],[-4.8,-.81,-21.15],[-4.18,-1.84,-21.48],[-4.65,-3.18,-21.71]]
        path=np.array(path)+(X*1.12 if s==1 else 0)
        cave.stem(path,[.28,.197,.26,.23,.275,.21,.11],'69482e',k=10,sub=2,key=.7*s)
    for j in range(16):
        x=rng.uniform(-5.4,8.48);side=rng.choice([-1,1])
        z=-21.44 if side<0 else -18.24
        if abs(x+1.2)<.56 or abs(x-3.8)<.58 or abs(x+2.8)<.61:continue
        if z>-19. and (x< -3.1 or x>5.42):continue
        p=floor(x,z,-.37)
        cave.rock(p,[.45,.54,.35],'445c56',n=7,crown='62884a')
        lichen(vines,p+Y*.31,j,.61)
    for x,z,sign in [(-7.,-21.51,1),(-5.43,-21.78,1),(.1,-21.77,1),(5.58,-21.82,1),(7.22,-21.76,1),(-.78,-17.2,-1),(4.73,-17.31,-1)]:
        y=float(c.height(x,z-.98*sign))
        p=np.array([x,y,z-.98*sign]);q=floor(x+.46,z+.54*sign,-.22)
        pts=[p-Y*.13,p+Z*sign*.47+Y*.13,p+Z*sign*.86+X*.42-Y*.69,p+Z*sign*1.16+X*.23-Y*1.56,q+Y*.68,q]
        cave.stem(pts,[.23,.26,.214,.18,.12,.085],'68492e',k=9,sub=3,key=x)
        pendant(vines,pts[2]+Z*sign*.13,.68,x)
        lichen(vines,pts[1],x,.61)
    # Outcrops half-submerged in the side slopes of the two lower ways.
    for j,(x,s) in enumerate([(-8.45,1),(-4.52,-1),(6.54,1),(10.17,-1)]):
        for i in range(6):
            z=-12.84-i*1.4 + (1.22 if i==5 and j in [1,2] else 0)
            if (i+j)%3==0:continue
            base=floor(x+s*.43,z,-.45)
            h=float(c.height(x-.64*s,z)-base[1]+.18)
            cave.rock(base,[.51,h,.79],'5c7367',n=7,crown='95a145',slant=[-.25*s,0],hull=True)
            if i%2==0:lichen(vines,base+Y*(h-.05),i,.49)
