"""Soft marl terraces, basin, open forest silhouettes, water plants."""
import numpy as np
from scipy.spatial import Delaunay
from scipy.ndimage import gaussian_filter
import chart as c
from solid import Batch,X,Y,Z,TAU,SOIL,SLATE,WOOD,MOSS,HONEY,WATER,GLEN,CLAY,BLOOM,rng,unit,floor,rgb,tint,norm,tri_grid

def fields():
    x,y,z=c.X,c.H,c.Z
    # Geology continues under the gravel. Carry signed trails and changes
    # of bank material in UV; apply the final irregular edge in the shader.
    trails=np.full_like(x,8.)
    for name,p in c.ROUTES.items():
        if name in ['span','wet_banks']:continue
        d=c.distance(x,z,p)/({'entry_ritual':1.39,'west_south':1.16,'central_crossing':1.05,'underpass_floor':.79,'underpass_w':.84,'underpass_e':.84}.get(name,.82))
        trails=np.minimum(trails,d)
    trails+=.104*np.sin(.59*x+z*2.39)+.089*np.cos(2.94*x-z*.85)
    trails=np.clip(trails*.5,0,1.0)
    # Distinct marsh & drip marks rather than one flat colour per district.
    wet=c.fl(c.rect(9.3,9.3,-7.2,5.55),1.71,.63)
    wet=np.maximum(wet,c.fl(np.hypot((x-9.6)/1.60,(z-6.55)/1.25),1.82,.59))
    wet=np.maximum(wet,c.fl(np.hypot((x+13.65)/2.1,(z+20.35)/1.16),1.78,.65))
    wet=np.maximum(wet,c.fl(y,-1.4,-3.1)*.86)
    wet=np.maximum(wet,c.fl(abs(x-1.6),2.6,.6)*c.fl(abs(z+19.4),4.3,1.8)*.46)
    color=np.array([.418,.535,.264])[None,None,:]+np.zeros(x.shape+(3,))
    forest=(np.sin(x*.71+z*.51)+np.cos(x*.94-z*1.14)+np.sin(z*1.23+x*.32))*.133+.51
    color=c.mix(color,tint('36634a'),forest[:,:,None]*.88)
    az=np.gradient(y,c.ZAX,axis=0); ax=np.gradient(y,c.XAX,axis=1)
    n=unit(np.stack([-ax,np.ones_like(ax),-az],axis=2))
    lith=c.fl(n[:,:,1],.96,.68)
    color=c.mix(color,tint('708075'),lith[:,:,None])
    color*= (.86+.25*forest+.09*np.cos(x*2.1+z*.83)+.077*np.sin(z*2.3-x*2.47))[:,:,None]
    # Baked pockets under aerial roots, shelter under trunk, wet submersion.
    ao=(1-.3*c.fl(np.hypot(np.abs(x)-3.36,z-4.35),1.38,.22))*(1-.23*c.fl(y,-.7,-2.99))
    ao*=1-.15*c.fl(abs(x-1.6),2.75,.65)*c.fl(abs(z+19.4),4.35,1.8)
    color*=ao[:,:,None]
    return np.stack((x,y,z),axis=-1),n,color,np.stack((trails,wet),axis=-1)
def terraces():
    p,n,color,uv=fields()
    outline=np.r_[c.RING,c.RING[:1]]
    rim=c.distance(c.X,c.Z,outline)
    inside=np.zeros(c.X.shape,bool)
    for (ax,az),(bx,bz) in zip(outline,outline[1:]):
        if abs(bz-az)<.00001:continue
        inside^=((az>c.Z)!=(bz>c.Z))&(c.X<ax+(bx-ax)*(c.Z-az)/(bz-az))
    # 3 sectors front to back: zero simulation, exact static walking mesh.
    for band,(j0,j1) in enumerate([(0,41),(41,78),(78,len(c.ZAX)-1)]):
        row=np.s_[j0:j1+1,:]
        pp=p[row].reshape(-1,3)
        mask=inside[row]|(rim[row]<1.55)
        mesh=np.arange(mask.size).reshape(mask.shape)
        faces=tri_grid(mesh)
        idx=faces[np.any(mask.ravel()[faces],axis=1)]
        keep,trans=np.unique(idx.reshape(-1),return_inverse=True)
        lod=[]
        # Preserve sector seams and steep slopes. Decimate only distant
        # rendering, not the source of colliders or the placement survey.
        r,k=np.divmod(keep,len(c.XAX))
        for d in [2,3]:
            retain=(r==0)|(r==j1-j0)|(k==0)|(k==len(c.XAX)-1)|(n[row].reshape(-1,3)[keep,1]<.90)|((r%d==0)&(k%d==0))|(rim[row].ravel()[keep]<.9)
            ids=np.nonzero(retain)[0]
            coarse=ids[Delaunay(pp[keep[ids]][:,[0,2]]).simplices]
            verts=pp[keep][coarse][:,:,[0,2]]
            edges=np.linalg.norm(verts-np.roll(verts,1,1),axis=2)
            coarse=coarse[edges.max(axis=1)<d*.88]
            # Delaunay is CCW in (x,z), i.e. Godot +Y front faces.
            lod.append(coarse)
        b=Batch('AmberTerrace'+['North','Middle','South'][band],threshold=(.012,.025))
        b.mesh(pp[keep],trans.reshape(-1,3),color[row].reshape(-1,3)[keep],SOIL,uv[row].reshape(-1,2)[keep],n[row].reshape(-1,3)[keep],lod,'AmberSoftMarl')
def far():
    # A distant folded country behind the natural border. Composed ridges,
    # low passes, cloud cups and mesas leave open sky between the crowns.
    center=np.array([0.,0.,-9.])
    peaks=Batch('AmberSleepingHills',threshold=(.03,.084))
    for scale,k,shade in [(48,168,'68867a'),(37,148,'527666')]:
        u=np.arange(k)*TAU/k
        slope=np.sin(7*u+1.23)+.55*np.cos(18*u)+.32*np.sin(29*u+.81)
        h=scale*.215+2.7*slope+1.65*np.cos(11*u+scale)+rng.uniform(-1.36,1.35,k)
        if scale==48:h+=6
        else:h-=2.2
        layers=[];colors=[]
        for j,(mul,extra,distance) in enumerate([(0,-3,-5),(.34,0,-3),(.61,0,-2),(.85,0,0),(1,0,1.8)]):
            a=u+.048*np.cos(u*6.+3.6)*mul
            r=scale+distance+np.cos(8*a+1.6)*2.1+.73*np.sin(13*u+1.45)+rng.uniform(-.51,.51,k)
            top=h*mul+extra+rng.uniform(-.43,.43,k)
            layers.append(np.stack((np.cos(a)*r,top,np.sin(a)*r),axis=-1)+center)
            col=tint(shade) if j<3 else tint('6d9477' if scale>40 else '7b985d')
            colors.append(col*(.73+.25*mul+.096*np.sin(u*11+1.3)+rng.uniform(-.045,.06,k))[:,None])
        peaks.ring(layers,np.array(colors),GLEN,closed=False)
    # Continuous local bench beyond the playable line. This closes the view
    # beneath roots in the valleys without inventing a second walking floor.
    ring=np.r_[c.RING,c.RING[:1]]
    rim=[];orn=[]
    for i,(a,e) in enumerate(zip(ring[:-1],ring[1:])):
        L=np.linalg.norm(e-a);t=(e-a)/L;out=np.array([-t[1],t[0]])
        for f in np.linspace(0,1,max(1,round(L/.77)),endpoint=False):
            p=c.mix(a,e,f)
            rim.append([*p,*out])
        for f in np.linspace(0,1,max(1,round(L/2.5)),endpoint=False):
            orn.append([*c.mix(a,e,f+.12),*out,*t])
    rim=np.array(rim);orn=np.asarray(orn)
    tr,gr=rim[:,:2],rim[:,2:]
    n=len(rim)
    gr=unit(gaussian_filter(gr,(1.6,0),mode='wrap'))
    tr=gaussian_filter(tr,(.51,0),mode='wrap')
    lift=c.height(tr[:,0],tr[:,1]);u=np.arange(n)*TAU/n
    wave=(.4+.84*np.sin(u*7.2+.49)+.39*np.cos(u*19+.65))
    ridge=2.3+1.24*wave+.71*np.sin(u*12.7)
    ridge=np.maximum(ridge,1.1)
    cline=1-.39*c.fl(tr[:,1],-18,-26)*c.fl(tr[:,0],-7,-11)
    strata=[];ink=[]
    for j,(extra,m,g,tone) in enumerate([(-.38,0.,-.81,'335841'),(.24,.09,-.24,'506b44'),(1.09,.21,.03,'758c47'),(1.85,.75,-.38,'466353'),(2.03,.82,.16,'749748'),(4.5,1.46,.01,'678340'),(8.7,1.75,.71,'688c54'),(15,1.21,.04,'597258')]):
        r=extra+(.15 if j<5 else .6)*np.sin(.81*j+u*19.1)+rng.uniform(-.13,.13,n)
        p=tr+gr*r[:,None]
        h=lift+g+ridge*m*cline+rng.uniform(-.21,.21,n)
        strata.append(np.stack([p[:,0],h,p[:,1]],axis=1))
        ink.append(tint(tone)*(.96+.12*np.cos(j*.8+u*12)+rng.uniform(-.12,.08,n))[:,None])
    peaks.ring(strata,np.array(ink),GLEN,closed=False,axis_reduce=False)
    # Lens-shaped sprays of foliage on bent stems. Their undersides are
    # tapered, not flat platforms. Tilt, hollows and ridges are local to
    # the crown; silhouette still reads when the smooth detail disappears.
    def bough(mesh,p,r,h,phase,tone,lean):
        k=7;v=np.arange(k)*TAU/k
        lo=np.cos(v*3+phase)*.13+.92+rng.uniform(-.089,.08,k)
        shape=[];cols=[]
        for i,(height,rad,bright) in enumerate([(-.28,.13,.71),(.19,.89,.82),(.51,1.0,1.),(.85,.54,1.08),(1.,.096,1.25)]):
            a=v+phase+i*.11
            width=rad*lo
            lift=height+.12*np.sin(v+phase)*rad+.043*np.sin(v*2-phase)*rad
            shape.append(p+np.stack([r*width*np.cos(a),h*lift,.91*r*width*np.sin(a)],axis=1)+lean*height)
            cols.append(tint(tone)*(bright+.083*np.sin(phase+v*2-i*.31))[:,None])
        mesh.ring(shape,np.array(cols),GLEN,lod=False)
    for half in [0,1]:
        b=Batch('AmberHorizon'+str(half),threshold=(.04,.08))
        for i,rec in enumerate(orn):
            if (i>=len(orn)//2)!=bool(half):continue
            edge=rec[:2];out=rec[2:4];t=rec[4:]
            y=float(c.height(*edge))
            front=edge+out*rng.uniform(1.58,2.1)
            width=rng.uniform(1.11,1.56)
            h=2.77+.91*np.sin(edge[0]*.44+edge[1]*.62)+rng.uniform(.13,1.56)
            if edge[1]>11.5:h*=1.43
            if edge[1]<-24 and edge[0]<-9:h*=.66
            foot=np.array([front[0],y-.91,front[1]])
            b.rock(foot,[width,h,width*.97],rng.choice(['586d61','616f62','597269','5d6e65']),n=7,crown=rng.choice(['789445','537941','818f53']),slant=out*.14)
            d=np.array([t[0],0,t[1]]);v=np.array([out[0],0,out[1]])
            bench=foot+v*2.7
            H=h*rng.uniform(1.15,2.49)
            if i%4!=3:
                b.rock(bench-Y*.89,[2.73,H+1.12,2.61],'516657',n=6,crown='6f8e46',slant=out*.20,low=True)
            if (i*3)%11<6:
                tr=bench+Y*(H-.57 if i%4!=3 else h-1.6)
                height=rng.uniform(2.0,6.52)
                lean=d*rng.uniform(-.83,1.24)+v*rng.uniform(-.61,.71)
                stem=[tr-Y*.87,tr+Y*(height*.49)+lean*.24,tr+Y*height+lean]
                b.stem(stem,[.48,.29,.145],'695743',k=5,sub=2,lod=False)
                shade=rng.choice(['68904e','6a8245','698e58','83934c','5f8c56','497855'])
                bough(b,stem[-1],rng.uniform(1.86,3.54),rng.uniform(1.67,3.32),i*.98,shade,lean*.41)
                if i%3!=1:
                    side=d*(1 if i%2 else -1)
                    tip=tr+Y*(height*.67)+side*1.41+lean*.7
                    b.stem([stem[1],tip],[.213,.093],'685541',k=5,lod=False)
                    bough(b,tip,1.82,1.91,i*.61,'709a58',side*.51)
            if i%4==0:
                p=foot+Y*.89-v*1.11
                heel=foot+Y*(h-.32)-v*.61
                crown=bench+Y*(H-.59 if i%4!=3 else h-.73)
                if i==4:
                    # Friendly edge of the giant flower valley. A fluted
                    # buttress splits near the mossy bank, instead of ending
                    # in a dark visible cap. Both tips buried in the talus.
                    joint=p+d*.14+Y*.985
                    b.stem([p+d*1.82-v*.38-Y*.51,p+d*1.31-v*.25-Y*.12,p+d*.68-v*.09+Y*.29,joint,p+Y*(h*.51),heel,crown],
                           [.021,.046,.094,.185,.26,.29,.16],'65462b',k=6,sub=2,key=i)
                    b.stem([p-d*.53-v*.57-Y*.47,p-d*.49-v*.36-Y*.02,p-d*.27-v*.23+Y*.41,joint+Y*.12],
                           [.017,.032,.069,.10],'68533a',k=5,sub=2,key=i+.61)
                else:
                    b.stem([p+d*1.22,p+d*.54+Y*.28,p+Y*(h*.51),heel,crown],[.09,.21,.26,.29,.16],'65462b',k=6,sub=2,key=i)
            if i%3==2:
                p=foot+Y*(h-.16)
                for k in range(7):
                    b.leaf(p,k*TAU/7+i*.43,rng.uniform(.51,1.25),.22,.25+1.4*abs(np.cos(k*11.7+i)),'517841','799c50')
    # Ambient amber at two remote ledges. It emerges at a lip, hits an
    # intermediate shelf, fans out and leaves a little cooled mass below.
    falls=Batch('AmberOutlyingFalls',threshold=(.05,.11))
    for x,z,h in [(28.7,-30.4,11.9),(32,1.8,10.7),(-34.5,12.2,8.5)]:
        v=unit(np.array([-x,0.,-z-9.]));d=np.cross(v,Y)
        base=np.array([x,-1.,z])
        falls.rock(base,[4,h,4.01],'55695c',n=9,crown='7d9d4c',slant=[0,0])
        falls.rock(base+v*4.05,[2.75,h*.44,2.53],'576b64',n=7,crown='789441')
        for s in [-1,1]:
            falls.rock(base+v*3.65+d*s*1.85,[1.22,h*(.78+.12*s),1.85],'465e51',n=7,crown='86a34e')
        for a,w in [(.2,.25),(-.21,.091),(.51,.095)]:
            p=base+d*a
            path=[p+Y*(h-.28),p+v*2.82+Y*(h-.09),p+v*3.62+Y*(h-.56),p+v*4.3+Y*(h*.71)+d*.14,p+v*4.58+Y*(h*.44)-d*.2,p+v*5.26+Y*(h*.455)-d*.6,p+v*6.02+Y*(h*.30)-d*.82,p+v*6.53+Y*.11-d*.46]
            falls.stem(path,[w*.68,w,w*.91,w*.67,w*.64,w*1.01,w*.61,w*.53],'d79947',HONEY,k=5,sub=3)
    # Keep authored specimens and geological contacts independent of any
    # future refinements to the far field by restoring their original seed.
    rng.bit_generator.state={'bit_generator':'PCG64','state':{'state':111728797516062619310957127939192695911,'inc':38177152247741460897246478931672030943},'has_uint32':0,'uinteger':1094143195}
def pools():
    pool=Batch('AmberLilyPool',end=39.)
    xs=np.linspace(7.4,11.8,15);zs=np.linspace(4.4,8.22,17)
    xx,zz=np.meshgrid(xs,zs)
    # Opaque submerged edges, clipped by the actual terrain. No sorted alpha.
    xx[0]=np.array([8.75,8.85,8.94,9.,9.06,9.13,9.21,9.3,9.39,9.46,9.54,9.6,9.66,9.75,9.85])
    v=np.stack([xx,np.full_like(xx,-.055),zz],axis=2)
    uv=np.stack([np.clip((-.055-c.height(xx,zz))/.205,0,1),zz*.6],axis=2)
    pool.mesh(v,tri_grid(np.arange(xx.size).reshape(xx.shape)),'449b89',WATER,uv,n=np.broadcast_to(Y,v.shape))
    rim=Batch('AmberSpringMargins',end=29.,threshold=(.018,.04))
    for j in range(31):
        a=j*TAU/31
        if abs(np.sin(a)+1)<.19:continue
        x=9.6+1.32*np.cos(a);z=6.55+1.04*np.sin(a)
        p=floor(x,z);s=rng.uniform(.09,.27)
        rim.rock(p-Y*.087,[s*1.41,s*.81,s],rng.choice(['947e60','859472','756b57']),n=6,crown='98a574',low=True)
        if j%3!=0:
            rim.fern(p+Y*.06,.51,5,a)
        if j%4==0:
            for k in range(3):
                root=p+np.array([.12*np.cos(a+k),.02,.08*np.sin(a+k)])
                top=root+Y*rng.uniform(.25,.68)+X*rng.uniform(-.17,.06)
                rim.stem([root-Y*.1,top],[.015,.009],'9d974b',MOSS,k=4,lod=False)
                rim.berry(top,.031,.13,'daa755',BLOOM)
    for i,(x,z) in enumerate([(9.98,6.78),(9.42,6.1),(8.97,6.56),(10.17,6.47),(9.22,6.94)]):
        p=np.array([x,-.042,z])
        rim.stem([floor(x,z,-.05),p],[.023,.014],'657a37',MOSS,k=4)
        for j in range(5):rim.leaf(p,j*TAU/5,.22,.11,.015,'487557','789049')
        if i%2==0:
            for j in range(7):rim.leaf(p+Y*.02,j*TAU/7,.13,.048,.075,'ef8e59','fff4c4',BLOOM)
            rim.berry(p+Y*.082,.042,.065)
def gravel():
    # Stepping shards, detached veins and moss shelves, hand-grouped on path
    # shoulders. No separate objects per chip, no debris inside other lots.
    groups=[Batch('AmberGrit'+str(i),end=18,grade=1) for i in range(3)]
    for name in ['entry_ritual','west_south','west_east','orchard','cascade_access','underpass_floor','grove_access','western_view','resin_foothill','grove_high']:
        p=c.ROUTES[name]
        for (x1,z1),(x2,z2) in zip(p,p[1:]):
            length=np.hypot(x2-x1,z2-z1)
            for _ in range(round(1.55*length)):
                j=rng.uniform(.05,.95); amount=rng.choice([-1,1])*rng.uniform(.39,1.28)
                x=x1+j*(x2-x1)+amount*(z2-z1)/length;z=z1+j*(z2-z1)-amount*(x2-x1)/length
                if any(np.hypot(x-xp,z-zp)<.74 for xp,zp in c.ANCHORS.values()):continue
                q=floor(x,z);b=groups[0 if z>2 else 1 if z>-15 else 2]
                size=rng.uniform(.045,.15)
                b.rock(q-Y*size*.27,[size*1.60,size*.51,size*.9],rng.choice(['8c8167','887965','9c8660']),n=5,crown='ab9b78',low=True)
