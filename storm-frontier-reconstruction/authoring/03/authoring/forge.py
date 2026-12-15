"""Generate moulds once; the game only loads packed resources in ID8."""
from works import *
def grain():
    gen=np.random.default_rng(34917)
    def layer(s):
        x=gaussian_filter(gen.normal(size=(128,128)),s,mode='wrap')
        return x/max(x.std(),.00001)
    a=.53+.099*layer(.65)+.076*layer(3.2)+.088*layer(11.)+.022*layer(.02)
    b=.47+.12*layer((.52,8.2))+.067*layer((3.2,.7))+.065*layer((.72,1.1))
    c=.5+.089*layer(4.)+.099*layer(1.4)+.097*layer(.19)
    d=.45+.12*layer(.72)+.126*layer(2.7)+.042*layer(7.8)
    return np.clip(np.round(np.stack((a,b,c,d),axis=2)*255),0,255).astype('u1').tobytes()
def bake():
    gardens();flora();bridge();collectors();sign_wings();interior()
    print("Batches+masters",len(parts), "triangles",sum(len(p.i)//3 for p in parts.values()), "vertices",sum(len(p.v) for p in parts.values()))
    print("Distribution",records)
    master=set(instances)
    faces=sum(len(p.i)//3*len(instances.get(k,[1])) for k,p in parts.items())
    far=sum(len(p.lo or p.i)//3*len(instances.get(k,[1])) for k,p in parts.items())
    target=ROOT/'qa'/'raw'
    target.mkdir(exist_ok=True,parents=True)
    (target/'moulds.bin').write_bytes(grain()+struct.pack('<H',len(parts))+b''.join(p.dump() for p in parts.values()))
    (target/'placements.json').write_text(json.dumps(instances))
    (target/'touches.json').write_text(json.dumps(records2))
    bounds={k:(len(p.v),len(p.i)//3,len(p.lo)//3) for k,p in parts.items()}
    (ROOT/'qa'/'authoring.json').write_text(json.dumps(dict(chart=sha256(CHART.read_bytes()).hexdigest(),groups=records,meshes=bounds,expanded_triangles=faces,distant=far),indent=2))
if __name__=='__main__':bake()
