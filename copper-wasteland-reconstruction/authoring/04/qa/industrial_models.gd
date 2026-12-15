extends SceneTree
# Offline foundry. All dimensions are in metres. Run from this isolated project:
# godot --headless -s qa/industrial_models.gd
# Original profile geometry, one render surface per culled zone/finish/LOD.
# Reuses the in-project frozen_station modeller's face builder, no outside assets.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const I:=Basis.IDENTITY
const BOTH:Array[float]=[-1.,1.]
const DEEP:=Color("121a24")
const COAL:=Color("222934")
const IRON:=Color("384654")
const STEEL:=Color("59686d")
const PATINA:=Color("316962")
const SEA:=Color("477a72")
const AZURE:=Color("6ba99a")
const TIN:=Color("9eada9")
const CREAM:=Color("d4c8aa")
const IVORY:=Color("f0dfb2")
const RUST:=Color("8c4931")
const RED:=Color("b94b2a")
const COPPER:=Color("bb7047")
const BRIGHT:=Color("eea465")
const GOLD:=Color("df952f")
const LEMON:=Color("ffce79")
const SKY:=Color("71f6e2")
const WHITE:=Color("ffeab4")
const PAINT:=0.0
const ROCK:=0.15
const ZINC:=0.31
const CU:=0.47
const DECK:=0.63
const CIRCUIT:=0.81
const LIGHT:=1.
const ALLOY:="""
shader_type spatial;
uniform sampler2D finish:filter_linear_mipmap,repeat_enable;
uniform float pressure = 0.;
void fragment() {
    vec2 p = UV;
    float mode=COLOR.a;
    float mortar=step(.09,mode)*(1.-step(.23,mode));
    float metal=step(.23,mode)*(1.-step(.55,mode));
    float copper=step(.39,mode)*(1.-step(.55,mode));
    float tread=step(.55,mode)*(1.-step(.72,mode));
    float circulation=step(.72,mode)*(1.-step(.9,mode));
    float lum=step(.9,mode);
    vec3 c=COLOR.rgb;
    vec3 grain=texture(finish,p*vec2(.51,.31)).rgb;
    vec3 edge=texture(finish,p*vec2(2.43,1.72)).rgb;
    float dust=grain.r-.5;
    float anti=1.-smoothstep(.008,.055,max(fwidth(p.x),fwidth(p.y)));
    float etch=(edge.g-.5)*anti;
    float fleck=step(.705,edge.r+.14*(grain.b-.5));
    float scratches=smoothstep(.59,.76,edge.g+.17*dust)*anti;
    c*=1.+(.31+.22*mortar)*dust+.23*etch+.08*(edge.r-.5);
    float oxide=smoothstep(.57,.78,grain.b+.26*(edge.r-.5));
    c=mix(c,vec3(.26,.44,.40),oxide*.38*copper);
    c=mix(c,vec3(.58,.39,.28),oxide*.16*metal*(1.-copper));
    c=mix(c,vec3(.78,.66,.49),(.049*fleck+.23*scratches)*(1.-lum));
    // Pressed non-slip plate only on walking surfaces, filtered at grazing angles.
    vec2 deck=vec2(p.x+p.y,p.x-p.y)*7.0;
    vec2 a=abs(fract(deck)-.5);
    float raised=1.-smoothstep(.81,1.,dot(a*vec2(3.,10.),a*vec2(3.,10.)));
    raised+=1.-smoothstep(.81,1.,dot((.5-a)*vec2(10.,3.),(.5-a)*vec2(10.,3.)));
    c+=vec3(.072,.068,.055)*raised*tread*anti;
    float flow=.5+.5*cos((p.x*8.0+p.y*.76)-TIME*4.1);
    c=mix(c,c*mix(.20,.60+.40*flow,pressure),circulation);
    c=clamp(c,vec3(.005),vec3(1.));
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    METALLIC=.038+.51*metal+.26*tread;
    ROUGHNESS=clamp(.63+.14*dust+.15*etch+.23*mortar-.28*metal+.13*oxide,.2,.95);
    SPECULAR=.31+.22*metal;
    EMISSION=ALBEDO*(.066+.90*lum+.78*circulation*pressure);
}
"""
const GLASS:="""
shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform sampler2D finish:filter_linear_mipmap,repeat_enable;
void fragment() {
    if(!FRONT_FACING) NORMAL=-NORMAL;
    vec2 nearest=min(UV2,1.-UV2);
    vec3 grain=texture(finish,UV*vec2(1.7,.52)).rgb;
    float rust=1.-smoothstep(.012,.064,min(nearest.x,nearest.y)+.045*(grain.r-.5));
    float edge=pow(1.-abs(dot(NORMAL,VIEW)),4.);
    vec3 c=mix(vec3(.27,.47,.45),vec3(.68,.46,.30),rust*.85);
    ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
    ALPHA=.104+.34*edge+.21*rust;
    ROUGHNESS=.20+.52*rust;
    SPECULAR=.39;
}
"""
class Ribbon:
    var pos:=PackedVector3Array()
    var normal:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var edge:=PackedVector2Array()
    var ink:=PackedColorArray()
    var idx:=PackedInt32Array()
    func add(points:PackedVector3Array,n:Vector3,c:Color,surface:float,custom_uv:bool)->void:
        var first:=pos.size()
        var tri:=points.size()==3
        var face:Vector3=(points[1]-points[0]).cross(points[2]-points[0]).normalized()
        if face.length_squared()<.3: return
        var reverse:=face.dot(n)<0.
        if reverse:face=-face
        var nn:=face.abs()
        c.a=surface
        var corner:=0
        for p in points:
            pos.append(p); normal.append(face); ink.append(c)
            uv.append(Vector2(p.x,p.z) if nn.y>maxf(nn.x,nn.z) else (Vector2(p.z,p.y) if nn.x>nn.z else Vector2(p.x,p.y)))
            if custom_uv: edge.append(Vector2(float(corner==1 or corner==2),float(corner>=2)))
            corner+=1
        idx.append(first); idx.append(first+1 if reverse else first+2); idx.append(first+2 if reverse else first+1)
        if not tri:
            idx.append(first); idx.append(first+2 if reverse else first+3); idx.append(first+3 if reverse else first+2)
    func save_obj(parent:Node3D,key:String,mat:Material,origin:Vector3=Vector3.ZERO)->MeshInstance3D:
        var a:=[]
        a.resize(Mesh.ARRAY_MAX)
        a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_NORMAL]=normal
        a[Mesh.ARRAY_COLOR]=ink;a[Mesh.ARRAY_TEX_UV]=uv
        if not edge.is_empty():a[Mesh.ARRAY_TEX_UV2]=edge
        a[Mesh.ARRAY_INDEX]=idx
        var mesh:=ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
        mesh.resource_name=key
        var obj:=MeshInstance3D.new()
        obj.name=key
        obj.mesh=mesh
        obj.position=origin
        obj.material_override=mat
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(obj)
        print(key," : ",idx.size()/3," triangles")
        return obj

var assembly:=Node3D.new()
var paint:=ShaderMaterial.new()
var glass:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var framing:=Ribbon.new()
var small:=Ribbon.new()
var panes:=Ribbon.new()
var m:=framing
var t:=Transform3D.IDENTITY
var parent:StaticBody3D
var zone:=""
func _initialize()->void:
    rng.seed=60429
    assembly.name="CopperIndustry"
    _materials()
    _west()
    _east()
    _pressure()
    _yard()
    _silhouette()
    _own(assembly)
    var model:=PackedScene.new()
    assert(model.pack(assembly)==OK)
    assert(ResourceSaver.save(model,"res://scripts/cpr_industry_forms.res",ResourceSaver.FLAG_COMPRESS)==OK)
    assembly.free()
    quit()

func _own(p:Node)->void:
    for child in p.get_children():
        child.owner=assembly
        _own(child)

func _materials()->void:
    var tile:=Image.create(128,128,false,Image.FORMAT_RGB8)
    for channel in 3:
        var noise:=FastNoiseLite.new()
        noise.seed=600+channel*79
        noise.frequency=[.066,.18,.032][channel]
        noise.fractal_octaves=4
        if channel==1: noise.fractal_octaves=2
        var layer:=noise.get_seamless_image(128,128,false,false,.15)
        for x in 128:
            for y in 128:
                var c:=tile.get_pixel(x,y)
                c[channel]=layer.get_pixel(x,y).r
                if channel==1:
                    c.g=.14*rng.randf()+.47*c.g+.39*layer.get_pixel(x/5,y).r
                tile.set_pixel(x,y,c)
    tile.generate_mipmaps()
    var tex:=ImageTexture.create_from_image(tile)
    tex.resource_name="Mill scale, scuff and verdigris"
    for surface in [paint,glass]:
        var shader:=Shader.new()
        shader.code=ALLOY if surface==paint else GLASS
        surface.shader=shader
        surface.resource_name="CPR04 · pressed copper and enamel" if surface==paint else "CPR04 · smelter glazing"
        surface.set_shader_parameter("finish",tex)
func start(key:String)->void:
    parent=body(assembly,key,O)
    zone=key
func finish()->void:
    print(zone)
    framing.save_obj(parent,zone+"Mass",paint)
    if not small.pos.is_empty(): small.save_obj(parent,zone+"Detail",paint)
    if not panes.pos.is_empty(): panes.save_obj(parent,zone+"Glass",glass)
    framing=Ribbon.new();small=Ribbon.new();panes=Ribbon.new();m=framing
    t=Transform3D.IDENTITY
func body(holder:Node3D,key:String,p:Vector3)->StaticBody3D:
    var b:=StaticBody3D.new()
    holder.add_child(b); b.name=key;b.position=p
    b.collision_layer=1;b.collision_mask=0
    return b
func block(p:Vector3,d:Vector3,r:Basis=I)->void:
    var hull:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=d;hull.shape=shape
    hull.transform=t*Transform3D(r,p)
    parent.add_child(hull)
func label(p:Vector3,s:String,px:float,col:Color,yaw:=0.,range_max:=23.)->void:
    var tag:=Label3D.new()
    tag.name="Plate%02d"%parent.get_child_count()
    tag.text=s; tag.pixel_size=px/64.;tag.font_size=64
    tag.modulate=col;tag.outline_size=0
    tag.double_sided=false
    tag.transform=t*Transform3D(Basis(Y,yaw),p)
    tag.visibility_range_end=range_max
    tag.visibility_range_end_margin=1.
    parent.add_child(tag)
func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,aim:Vector3,col:Color,kind:=PAINT)->void:
    m.add(PackedVector3Array([t*a,t*b,t*c,t*d]),t.basis*aim,col,kind,m==panes)
func tri(a:Vector3,b:Vector3,c:Vector3,aim:Vector3,col:Color,kind:=PAINT)->void:
    m.add(PackedVector3Array([t*a,t*b,t*c]),t.basis*aim,col,kind,false)
func panel(p:Vector3,x:Vector3,y:Vector3,aim:Vector3,col:Color,kind:=PAINT)->void:
    face(p-x-y,p+x-y,p+x+y,p-x+y,aim,col,kind)
func box(p:Vector3,size:Vector3,col:Color,kind:=PAINT,r:=I)->void:
    var a:=r.x*(size.x*.5)
    var b:=r.y*(size.y*.5)
    var c:=r.z*(size.z*.5)
    for h in BOTH:
        panel(p+a*h,b,c,a*h,col,kind)
        panel(p+b*h,c,a,b*h,col,kind)
        panel(p+c*h,a,b,c*h,col,kind)

# Warm-rolled frame extruded from a chamfered section. Facets are distinct;
# a recess, curb or door pad is a single closed profile, not overlaid planes.
func bevel(p:Vector3,size:Vector3,r:float,col:Color,kind:=PAINT,rot:=I)->void:
    var x:=size.x*.5;var y:=size.y*.5;var z:=rot.z*size.z*.5
    var pts:=PackedVector3Array()
    var w:=minf(r,minf(x,y)*.97)
    for v in [Vector2(x-w,y),Vector2(-x+w,y),Vector2(-x,y-w),Vector2(-x,-y+w),Vector2(-x+w,-y),Vector2(x-w,-y),Vector2(x,-y+w),Vector2(x,y-w)]:
        pts.append(p+rot.x*v.x+rot.y*v.y)
    for i in 8:
        var a:=pts[i];var b:=pts[(i+1)%8]
        face(a-z,b-z,b+z,a+z,a+b-2.*p,col.darkened(.09),kind)
        tri(a+z,b+z,p+z,z,col,kind)
        tri(a-z,b-z,p-z,-z,col,kind)
func axial(axis:Vector3)->Basis:
    var z:=axis.normalized()
    var x:Vector3=Y.cross(z).normalized() if absf(z.y)<.98 else Z.cross(z).normalized()
    return Basis(x,z.cross(x).normalized(),z)
func beam(a:Vector3,b:Vector3,w:float,d:float,col:Color,kind:=PAINT)->void:
    box((a+b)*.5,Vector3(w,d,a.distance_to(b)),col,kind,axial(b-a))
func pipe(a:Vector3,b:Vector3,r:float,col:Color,kind:=ZINC,n:=8,rb:=-1.,caps:=true)->void:
    if rb<0.:rb=r
    var basis:=axial(b-a)
    for i in n:
        var aa:=TAU*i/n
        var bb:=TAU*(i+1)/n
        var u:=basis.x*cos(aa)+basis.y*sin(aa)
        var v:=basis.x*cos(bb)+basis.y*sin(bb)
        if rb>.0001: face(a+u*r,a+v*r,b+v*rb,b+u*rb,u+v,col,kind)
        else: tri(a+u*r,a+v*r,b,u+v,col,kind)
        if caps:
            tri(a,a+u*r,a+v*r,a-b,col,kind)
            if rb>.0001:tri(b,b+u*rb,b+v*rb,b-a,col,kind)
# Continuous tube strips with mitered or radiused bends, no floating couplings.
func ducts(pts:Array,r:float,col:Color,kind:=CU,n:=8)->void:
    var rim:=[]
    var normal:Vector3
    for k in pts.size():
        var a:Vector3=pts[k]
        var axis:Vector3
        if k==0: axis=(pts[1]-a).normalized()
        elif k==pts.size()-1: axis=(a-pts[k-1]).normalized()
        else: axis=((pts[k+1]-a).normalized()+(a-pts[k-1]).normalized()).normalized()
        if k==0: normal=axial(axis).x
        elif absf(normal.dot(axis))>.996: normal=axial(axis).x
        else: normal=(normal-axis*normal.dot(axis)).normalized()
        var tangent:=axis.cross(normal)
        var next:=[]
        for i in n:
            var ang:=TAU*i/n
            next.append(a+(normal*cos(ang)+tangent*sin(ang))*r)
        if k>0:
            for i in n:
                var j:=(i+1)%n
                var norm:Vector3=next[i]+next[j]-a*2.
                face(rim[i],rim[j],next[j],next[i],norm,col,kind)
        rim=next
func elbow(pts:Array,r:float,col:Color,kind:=CU,n:=8)->void:
    var out:=[pts[0]]
    for i in range(1,pts.size()-1):
        var p:Vector3=pts[i]
        var bend:=minf(r*2.3,.48*minf(p.distance_to(pts[i-1]),p.distance_to(pts[i+1])))
        var a:=p.move_toward(pts[i-1],bend)
        var b:=p.move_toward(pts[i+1],bend)
        for j in 5:
            var v:=float(j)*.25
            out.append(a.lerp(p,v).lerp(p.lerp(b,v),v))
    out.append(pts.back())
    ducts(out,r,col,kind,n)
func faceplate(p:Vector3,w:float,h:float,clr:Color,skin:=PAINT)->void:
    panel(p,X*w*.5,Y*h*.5,Z,clr,skin)
func bolt(p:Vector3,r:=.027,col:=TIN,axis:=Z)->void:
    var old:=m;m=small
    pipe(p-axis*.004,p+axis*.013,r,col,ZINC,5)
    m=old
func join(p:Vector3,dir:Vector3,r:float,studs:=false)->void:
    var q:=dir.normalized()
    pipe(p-q*.075,p+q*.075,r*1.24,IRON,ZINC,10)
    pipe(p-q*.018,p+q*.018,r*1.28,BRIGHT,CU,10)
    if studs:
        var axes:=axial(q)
        for i in 6:
            var angle:=i*TAU/6.
            var off:=(axes.x*cos(angle)+axes.y*sin(angle))*r*1.10
            bolt(p+q*.075+off,.021,TIN,q)
func bars(p:Vector3,d:Vector3,n:int,col:Color,axis:=false)->void:
    var old:=m;m=small
    for i in n:
        var f:=float(i+.5)/float(n)-.5
        if axis: box(p+X*d.x*f,Vector3(minf(.025,d.x/n*.53),d.y,d.z),col,ZINC)
        else: box(p+Y*d.y*f,Vector3(d.x,minf(.025,d.y/n*.53),d.z),col,ZINC,Basis(X,-.22))
    m=old
func stripe(p:Vector3,w:float,col:=GOLD,n:=6)->void:
    faceplate(p,w,.131,DEEP)
    var old:=m;m=small
    for i in n:
        var at:=p+X*w*((i+.5)/n-.5)+Z*.003
        panel(at, X*w/n*.23, Y*.064+X*.033,Z,col)
    m=old
func pane(p:Vector3,w:float,h:float)->void:
    var old:=m;m=panes
    faceplate(p,w,h,AZURE)
    m=old

func station_deck(x0:float,x1:float,z0:float,z1:float,h:float,n:int,tech:bool)->void:
    var width:=x1-x0
    var depth:=z1-z0
    var mid:=Vector3((x0+x1)*.5,0,(z0+z1)*.5)
    var d:=width/n
    var l:=depth/5.
    # Slab meets the terrain at 0. Ground collision belongs to the terrain.
    box(mid-Y*.166,Vector3(width-.06,.345,depth-.04),COAL,ROCK)
    box(mid+Y*(h+.164),Vector3(width,.146,depth),COAL,ZINC)
    block(mid+Y*(h+.135),Vector3(width,.184,depth))
    for j in 5:
        var z:=z0+(j+.5)*l
        var strip:=Vector3(mid.x,h+.067,z)
        box(strip,Vector3(width-.32,.065,l-.045),STEEL if j%2==1 else TIN)
        box(strip+Z*l*.5-Y*.041,Vector3(width-.27,.056,.089),IRON,ZINC)
        var old:=m;m=small
        for i in n:
            var x:=x0+(i+.5)*d
            var c:Color=[IRON,Color("414c50"),Color("495558"),Color("454e53")][(3*j+i)%4]
            var at:=Vector3(x,.013,z)
            panel(at,X*(d-.014)*.5,Z*(l-.014)*.5,Y,c,DECK)
            var r:=at+Vector3(-d*.5+.066,.002,-l*.5+.06)
            panel(r,X*.026,Z*.019,Y,TIN,ZINC)
            if (i==n-1 or i==0) and j in [1,3]:
                var vent:=at+X*(.29 if i==n-1 else -.29)
                panel(vent+Y*.004,X*.118,Z*.402,Y,DEEP)
                for k in 9: panel(vent+Y*.006+Z*(k-4)*.087,X*.094,Z*.018,Y,STEEL,ZINC)
        m=old
    # Pressed service trunks conceal the edges of the removable ceiling plates.
    for s in BOTH:
        var rail:=mid+X*s*(width*.5-.35)+Y*h
        box(rail,Vector3(.29,.139,depth-.38),IRON)
        box(rail-Y*.076,Vector3(.08,.023,depth-.38),COPPER,CU)
    for i in n+1:
        if i%2==0 or i==n:
            var p:=Vector3(x0+i*d,h+.25,mid.z)
            box(p,Vector3(.072,.086,depth),STEEL,ZINC)
    if tech:
        # segmented high-voltage safety lane
        for x in [16.44,18.96]:
            box(Vector3(x,.017,-.62),Vector3(.047,.007,4.31),GOLD)

func wall(w:float,h:float,c:Color,style:int=0,depth:=.20)->void:
    # Origin at outside face; +z is away from occupied volume.
    var y:=h*.5
    box(Vector3(0,y,-depth*.5),Vector3(w,h+.05,depth),IRON)
    block(Vector3(0,y,-depth*.5),Vector3(w,h+.03,depth+.04))
    box(Vector3(0,.102,-depth*.5),Vector3(w-.01,.377,depth+.046),Color("625a50"),ROCK)
    box(Vector3(0,.328,-depth*.5),Vector3(w,.085,depth+.061),STEEL,ZINC)
    var h1:=h-.73
    var n:=maxi(1,ceili(w/1.72))
    for j in n:
        var d:=w/n
        var x:=(j+.5)*d-w*.5
        var p:=Vector3(x,h1*.5+.411,.012)
        var coat:=c if j%2==0 else c.darkened(.055)
        bevel(p,Vector3(d-.046,h1,.045),.095,coat)
        # Soft gray modular interiors, hard stops and channel mullions.
        var q:=p-Z*(depth+.013)
        panel(q-X*.006,X*(d-.038)*.5,Y*(h1-.04)*.5,-Z,TIN if style==1 else Color("7a817c"))
        panel(q-Y*(h1*.5-.284)-Z*.008,X*(d-.037)*.5,Y*.26,-Z,STEEL,ZINC)
        panel(q+Y*(h1*.5-.215)-Z*.009,X*(d-.032)*.5,Y*.045,-Z,CREAM)
        if style==1:
            # Deeper folded sheet on workshop side/rear walls.
            box(p+Z*.038,Vector3(d*.75,h1*.75,.049),IRON)
            bevel(p+Z*.075,Vector3(d*.633,h1*.686,.052),.091,coat.lightened(.055))
            var old:=m;m=small
            for k in 3:
                box(p+Z*.110+X*(k-1)*d*.158,Vector3(.053,h1*.512,.034),COPPER,CU)
            m=old
        elif style==2:
            faceplate(p+Z*.028,d*.72,h1*.74,DEEP)
            bars(p+Z*.059,Vector3(d*.683,h1*.70,.086),10,STEEL)
        elif style==3:
            # The rail-side wall is contained within x=21.04.
            faceplate(p+Z*.024,d*.82,h1*.18,PATINA)
            faceplate(p+Z*.025+Y*.42,d*.82,.06,BRIGHT,CU)
        for s in BOTH:
            bolt(p+X*s*(d*.5-.105)+Z*.025+Y*s*(h1*.5-.14),.036,CREAM)
    box(Vector3(0,h-.093,-depth*.5),Vector3(w,.231,depth+.067),COAL,ZINC)
    box(Vector3(0,h-.205,.026),Vector3(w,.034,.028),BRIGHT,CU)

func glass_wall(w:float,h:float,lo:float,hi:float,n:int,c:Color)->void:
    var pane_height:=hi-lo
    var mid:=.5*(lo+hi)
    block(Vector3(0,h*.5,-.10),Vector3(w,h+.065,.25))
    box(Vector3(0,lo*.5,-.10),Vector3(w,lo,.20),IRON)
    box(Vector3(0,(h+hi)*.5,-.10),Vector3(w,h-hi+.035,.20),IRON)
    box(Vector3(0,.107,-.104),Vector3(w,.28,.264),Color("625a50"),ROCK)
    for y in [lo,hi]:
        box(Vector3(0,y,-.096),Vector3(w,.098,.314),COAL,ZINC)
        box(Vector3(0,y-.041,.076),Vector3(w,.052,.084),BRIGHT,CU)
        box(Vector3(0,y-.043,-.234),Vector3(w,.045,.093),TIN,ZINC)
    box(Vector3(0,lo-.189,.043),Vector3(w,.068,.083),CREAM)
    var d:=w/n
    for i in n:
        var x:=(i+.5)*d-w*.5
        var p:=Vector3(x,mid,-.079)
        pane(p,d-.032,pane_height-.044)
        bevel(Vector3(x,.5*(lo+.088),.011),Vector3(d-.042,lo-.422,.042),.086,c)
        if lo>2.:
            box(Vector3(x,1.95,.045),Vector3(d-.07,.093,.025),GOLD)
        panel(Vector3(x,lo*.50,-.204),X*(d*.5-.02),Y*(lo*.5-.19),-Z,STEEL)
        panel(Vector3(x,(h+hi)*.5,-.203),X*(d*.5-.025),Y*((h-hi)*.5-.081),-Z,TIN)
        if pane_height>1.6:
            box(Vector3(x,hi-.393,-.064),Vector3(d-.033,.044,.075),STEEL,ZINC)
        for s in BOTH: bolt(Vector3(x+s*(d*.5-.133),.324,.035),.029)
    for i in n+1:
        var x:=i*d-w*.5
        box(Vector3(x,mid,-.10),Vector3(.082,pane_height,.253),IRON)
        box(Vector3(x,mid,.036),Vector3(.041,pane_height,.045),TIN,ZINC)
        box(Vector3(x,mid,-.224),Vector3(.038,pane_height,.055),COPPER,CU)
    # Shade bracket keeps high sun off the operator's glass.
    box(Vector3(0,hi+.123,.163),Vector3(w+.038,.113,.382),PATINA,PAINT,Basis(X,.136))
    for s in BOTH: beam(Vector3(s*(w*.5-.042),hi-.13,.003),Vector3(s*(w*.5-.042),hi+.102,.286),.059,.062,COPPER,CU)

func post(h:float,w:float=.284)->void:
    box(Vector3(0,h*.5,-.016),Vector3(w,h+.13,.315),COAL)
    # Splayed load shoe sits in a stone footing; no exposed floating beam ends.
    bevel(Vector3(0,.16,.01),Vector3(w+.14,.518,.447),.056,Color("655e52"),ROCK)
    box(Vector3(0,.414,.028),Vector3(w+.148,.09,.455),STEEL,ZINC)
    box(Vector3(0,.78,.093),Vector3(w*.807,.675,.188),IRON)
    box(Vector3(0,h*.51,.136),Vector3(w*.65,h-.475,.088),COPPER,CU)
    box(Vector3(0,h*.51,.184),Vector3(w*.31,h-.84,.027),RUST)
    for y in [.61,h-.406]:
        box(Vector3(0,y,.15),Vector3(w+.055,.14,.154),STEEL,ZINC)
        for s in BOTH: bolt(Vector3(s*w*.31,y,.226),.031,BRIGHT)
    box(Vector3(0,h-.033,.056),Vector3(w+.104,.194,.382),IRON)

func entrance(w:float,h:float,hole:float,title:String,c:Color,flat:=false)->void:
    var hh:=h-hole
    box(Vector3(0,hole+hh*.5,-.1),Vector3(w,hh,.2),IRON)
    block(Vector3(0,hole+hh*.5,-.1),Vector3(w,hh,.24))
    var apron:=Vector3(0,.018,.084)
    box(apron,Vector3(w,.018,.756),STEEL,DECK)
    box(apron+Z*.314+Y*.013,Vector3(w,.011,.069),GOLD)
    box(apron-Z*.196+Y*.013,Vector3(w,.011,.046),DEEP)
    # Raised roll-up door, interlocking leaves and side counterweights.
    for i in 3:
        box(Vector3(0,hole+.065+.105*i,-.233),Vector3(w+.045,.087,.075),TIN,ZINC)
    for s in BOTH:
        var x:=s*(w*.5+.123)
        var p:=Vector3(x,hole*.5,.102)
        box(p,Vector3(.214,hole,.267),COAL,ZINC)
        box(p+Z*.141,Vector3(.132,hole-.162,.076),c)
        box(Vector3(x,.32,.174),Vector3(.284,.60,.263),STEEL,ZINC)
        box(Vector3(x,.64,.196),Vector3(.264,.106,.24),GOLD)
        box(Vector3(x,1.59,.292),Vector3(.084,.48,.067),SKY if not flat else LEMON,LIGHT)
        for y in [1.303,1.869]: box(Vector3(x,y,.268),Vector3(.14,.096,.13),IRON)
        beam(Vector3(x,hole-.425,.14),Vector3(x,hole+.396,.67),.104,.091,COPPER,CU)
        bolt(Vector3(x,.366,.308),.047)
    var len:=w+.62
    var pos:=Vector3(0,hole+.373,.338)
    bevel(pos,Vector3(len,.604,.71),.082,COAL,ZINC)
    bevel(pos+Z*.368,Vector3(len-.17,.49,.043),.049,c)
    label(pos+Z*.403+Y*(0. if flat else .046),title,minf(.30,(len-.31)/(.71*title.length())),WHITE)
    box(pos-Y*.31+Z*.178,Vector3(w-.27,.053,.137),LEMON,LIGHT)
    box(pos+Y*.321,Vector3(len+.094,.067,.83),COPPER,CU)
    if not flat: stripe(pos-Y*.206+Z*.398,len-.31,GOLD,13)

func _west()->void:
    start("RepairAndDispatch")
    station_deck(-15.,-4.,-4.,2.8,3.5,8,false)
    # Distinct articulated portal bays, chamfered structural piers.
    for section in [[-14.35,1.3,1],[-10.6,1.2,2],[-9.125,1.75,1],[-5.025,2.05,0]]:
        t=Transform3D(I,Vector3(section[0],0,2.8))
        if section[2]==0: glass_wall(section[1],3.5,1.06,3.02,2,PATINA)
        else: wall(section[1],3.5,COPPER if section[2]==1 else PATINA,section[2])
    t=Transform3D(I,Vector3(-12.45,0,2.8))
    entrance(2.50,3.50,2.65,"МАСТЕРСКАЯ",Color("773825"),true)
    t=Transform3D(I,Vector3(-7.15,0,2.8))
    entrance(2.20,3.50,2.65,"ДИСПЕТЧЕРСКАЯ",Color("194943"),true)
    t=Transform3D(Basis(Y,PI)*I,Vector3(-12.55,0,-4.))
    wall(4.90,3.50,Color("874531"),1)
    t=Transform3D(Basis(Y,PI),Vector3(-7.05,0,-4.))
    glass_wall(5.10,3.50,1.06,3.02,3,PATINA)
    for x in [-4.25,-9.85]:
        t=Transform3D(Basis(Y,PI),Vector3(x,0,-4.))
        wall(.50,3.5,IRON)
    t=Transform3D(Basis(Y,-PI*.5),Vector3(-15.,0,-.6))
    wall(6.40,3.50,Color("8b5337"),1)
    t=Transform3D(Basis(Y,PI*.5),Vector3(-4.,0,-1.13))
    glass_wall(4.78,3.50,1.06,3.02,3,SEA)
    t=Transform3D(Basis(Y,PI*.5),Vector3(-4.,0,1.93))
    wall(1.34,3.5,SEA,2)
    t=Transform3D(Basis(Y,PI*.5),Vector3(-4.,0,-3.66))
    wall(.28,3.5,COAL)
    # Internal passage z=-1.6..0.8. Raised service shutter with welded frame.
    for pair in [[-2.70,2.2],[1.70,1.80]]:
        t=Transform3D(Basis(Y,PI*.5),Vector3(-9.903,0,pair[0]))
        wall(pair[1],3.50,STEEL)
    t=Transform3D(Basis(Y,PI*.5),Vector3(-9.90,0,-.4))
    box(Vector3(0,3.10,-.10),Vector3(2.40,.801,.20),IRON)
    box(Vector3(0,2.72,-.10),Vector3(2.42,.081,.288),LEMON,LIGHT)
    block(Vector3(0,3.10,-.1),Vector3(2.4,.80,.24))
    for s in BOTH:
        box(Vector3(s*1.245,1.33,-.1),Vector3(.093,2.74,.291),COPPER,CU)
        for h in [.41,2.36]: box(Vector3(s*1.25,h,-.1),Vector3(.132,.116,.30),GOLD)
    for x in [-14.85,-10.,-4.15]:
        t=Transform3D(I,Vector3(x,0,2.8));post(3.57)
        t=Transform3D(Basis(Y,PI),Vector3(x,0,-4.));post(3.54)
    t=Transform3D.IDENTITY
    _west_roof()
    finish()

func rail(a:Vector3,b:Vector3,n:int,c:=GOLD,height:=.813)->void:
    beam(a,b,.091,.126,IRON,ZINC)
    beam(a+Y*height,b+Y*height,.049,.059,c)
    beam(a+Y*height*.56,b+Y*height*.56,.027,.036,STEEL,ZINC)
    for i in n+1:
        var p:=a.lerp(b,float(i)/n)
        box(p+Y*height*.50,Vector3(.059,height,.063),IRON)
        box(p+Y*.069,Vector3(.125,.162,.119),COPPER,CU)

func stack(p:Vector3,h:float,r:float)->void:
    # Refractory outlet with an actual hollow lip rather than a solid end cap.
    var top:=p+Y*h
    pipe(p-Y*.08,p+Y*.41,r*1.45,COAL,ZINC,12,r*1.13)
    pipe(p+Y*.34,top,r*1.16,Color("82402a"),CU,12,r*.91,false)
    for f:float in [.31,.74,.89]:
        var q:=p+Y*h*f
        pipe(q-Y*.069,q+Y*.073,r*(1.27-f*.25),CREAM if f>.60 else IRON,ZINC,12)
    pipe(top-Y*.17,top-Y*.126,r*.85,DEEP,ROCK,12)
    for i in 12:
        var a:Vector3=X*cos(TAU*i/12.)+Z*sin(TAU*i/12.)
        var b:Vector3=X*cos(TAU*(i+1)/12.)+Z*sin(TAU*(i+1)/12.)
        var u:=top+Y*.085
        face(u+a*r*.72,u+b*r*.72,u+b*r*1.07,u+a*r*1.07,Y,BRIGHT,CU)
        face(u+a*r*.72,u+b*r*.72,u+b*r*.72-Y*.245,u+a*r*.72-Y*.245,-a-b,COAL,ROCK)
        face(u+a*r*1.07,u+b*r*1.07,u+b*r*1.07-Y*.19,u+a*r*1.07-Y*.19,a+b,STEEL,ZINC)

func _west_roof()->void:
    # Stepped Northlight roof. Three asymmetric folds with separate louvers
    # and a ventilated extraction stack identify the high-noise repair bay.
    box(Vector3(-12.55,3.676,-.60),Vector3(5.21,.165,7.082),IRON,ZINC)
    for i in 3:
        var z:=2.94-i*2.32
        var a:=Vector3(-12.55,3.761,z)
        var b:=a+Vector3(0,.905,-2.16)
        var c:=a-Z*2.16
        box((a+b)*.5,Vector3(5.24,.125,a.distance_to(b)+.11),Color("37766b"),PAINT,Basis(X,.397))
        box((b+c)*.5,Vector3(5.03,.909,.126),COAL)
        for s in BOTH:
            var off:=X*2.557*s
            tri(a+off,b+off,c+off,X*s,Color("a15735"),CU)
            beam(a+off,b+off,.115,.131,BRIGHT,CU)
            beam(b+off,c+off,.115,.146,STEEL,ZINC)
            beam((b+c)*.5+off,(a+b)*.5+off,.069,.085,IRON,ZINC)
        var older:=m;m=small
        for j in 7:
            var offset:=X*(j-3)*.672+Y*.068
            beam(a+offset,b+offset,.045,.062,AZURE,ZINC)
        m=older
        t=Transform3D(Basis(Y,PI),(b+c)*.5-Z*.086)
        bars(O,Vector3(4.81,.688,.086),7,TIN)
        t=Transform3D.IDENTITY
    var foot:=Vector3(-13.67,4.148,-2.785)
    box(foot,Vector3(1.528,1.044,1.408),IRON,ZINC)
    box(foot+Y*.567,Vector3(1.653,.144,1.587),COPPER,CU)
    stack(foot+Y*.6,2.874,.473)
    for s in BOTH:
        var attach:=foot+X*s*.445
        box(attach+Y*.581+Z*.547,Vector3(.114,.52,.158),STEEL)
        beam(attach+Y*.712+Z*.545,foot+X*s*.34+Y*1.54+Z*.286,.067,.069,LEMON,CU)
    # Wide overhanging dispatch roof with sunshade fins and a railed service deck.
    box(Vector3(-6.96,3.695,-.61),Vector3(6.31,.169,7.5),COAL,ZINC)
    box(Vector3(-6.96,3.792,-.61),Vector3(6.36,.087,7.563),PATINA)
    box(Vector3(-3.756,3.718,-.61),Vector3(.091,.114,7.601),BRIGHT,CU)
    box(Vector3(-6.95,3.689,3.15),Vector3(6.39,.095,.06),BRIGHT,CU)
    for i in 6:
        var p:=Vector3(-3.891,3.391,2.61-i*1.28)
        beam(p-X*.14-Y*.16,p+X*.117+Y*.31,.097,.105,STEEL,ZINC)
    rail(Vector3(-4.06,3.84,-4.01),Vector3(-4.06,3.84,2.77),5)
    rail(Vector3(-9.90,3.84,2.77),Vector3(-4.06,3.84,2.77),5)
    rail(Vector3(-9.90,3.84,-4.01),Vector3(-4.06,3.84,-4.01),4)
    # Partially shrouded climate blower, accessible service ladder.
    var box_at:=Vector3(-7.46,4.342,-.863)
    bevel(box_at,Vector3(3.09,1.02,2.77),.133,STEEL,ZINC)
    bevel(box_at+Z*1.407,Vector3(2.859,.801,.094),.065,DEEP)
    bars(box_at+Z*1.494,Vector3(2.65,.69,.091),6,TIN)
    for j in 2:
        var p:=box_at+X*(j-.5)*1.382+Y*.503
        pipe(p,p+Y*.191,.581,COAL,ZINC,12)
        pipe(p+Y*.18,p+Y*.215,.499,DEEP,ZINC,12)
        pipe(p+Y*.223,p+Y*.271,.137,COPPER,CU,8)
        for k in 6:
            var rot:=Basis(Y,TAU*k/6.)
            box(p+Y*.231+rot.x*.301,Vector3(.323,.029,.117),TIN,ZINC,rot*Basis(X,.28))
    elbow([box_at-Z*1.21+X*.59,Vector3(-6.87,4.342,-3.36),Vector3(-6.87,3.784,-3.36)],.192,COPPER)
    # Outward sides of the shop are also occupied; one ladder ends at
    # the deck parapet, away from both portals and the pressure alcove.
    var base:=Vector3(-9.08,.28,3.075)
    block(base+Y*1.54,Vector3(.663,3.21,.282))
    for s in BOTH:
        var p:=base+X*.264*s
        box(p+Y*1.957,Vector3(.063,3.92,.063),IRON)
        for y in [.21,1.93,3.4]: box(p+Y*y-Z*.139,Vector3(.079,.081,.331),COPPER,CU)
    for k in 12:
        var p:=base+Y*k*.317
        box(p,Vector3(.546,.045,.049),TIN if k%3 else GOLD,ZINC)
    # A directional marker faces the central lane at eye level.
    t=Transform3D(Basis(Y,PI*.5),Vector3(-4.,1.79,1.95))
    bevel(Z*.236,Vector3(1.06,.737,.091),.08,DEEP)
    label(Z*.289+Y*.169,"КЛАПАНЫ",.176,LEMON)
    label(Z*.289-Y*.124,"I   II    →",.215,WHITE)
    for s in BOTH:box(Vector3(.35*s,0,.132),Vector3(.135,.096,.212),STEEL)
    t=Transform3D.IDENTITY

func _east()->void:
    start("PowerHall")
    station_deck(14.8,21.,-5.,1.5,4.20,5,true)
    t=Transform3D(I,Vector3(15.60,0,1.50));wall(1.60,4.2,Color("79664e"),2)
    t=Transform3D(I,Vector3(20.,0,1.50));wall(2.,4.2,PATINA,2)
    t=Transform3D(I,Vector3(17.7,0,1.5))
    entrance(2.60,4.20,3.,"ЭНЕРГОСТАНЦИЯ",Color("34494a"),false)
    for x in [14.966,20.78]:
        t=Transform3D(I,Vector3(x,0,1.50));post(4.26,.302)
    # Rear insulators and rail side. No extrusion into the through track.
    t=Transform3D(Basis(Y,PI),Vector3(17.90,0,-5.))
    glass_wall(6.20,4.20,3.15,3.89,5,Color("41605b"))
    t=Transform3D(Basis(Y,PI*.5),Vector3(21.,0,-1.75))
    wall(6.10,4.20,Color("905038"),3)
    t=Transform3D(Basis(Y,-PI*.5),Vector3(14.8,0,-3.855))
    glass_wall(1.89,4.20,2.89,3.89,2,PATINA)
    t=Transform3D(Basis(Y,-PI*.5),Vector3(14.8,0,-1.47))
    wall(2.88,4.20,Color("326760"))
    t=Transform3D(Basis(Y,-PI*.5),Vector3(14.80,0,.635))
    glass_wall(1.33,4.20,2.14,3.89,1,PATINA)
    for z in [1.22,-2.927,-4.791]:
        t=Transform3D(Basis(Y,-PI*.5),Vector3(14.80,0,z));post(4.252,.248)
    t=Transform3D.IDENTITY
    for i in 2:
        var p:=Vector3(15.615 if i==0 else 19.918,0,1.895)
        block(p+Y*1.428,Vector3(.815,2.926,.694))
        # Pressure vessels flank the cargo entrance, linked to the generator
        # through roof elbows. The copper jackets taper into steel sockets.
        bevel(p+Y*.203,Vector3(.956,.55,.919),.088,Color("615347"),ROCK)
        pipe(p+Y*.416,p+Y*.644,.405,STEEL,ZINC,12,.323)
        pipe(p+Y*.612,p+Y*3.09,.344,AZURE if i else COPPER,CU,12)
        pipe(p+Y*3.083,p+Y*3.36,.346,STEEL,ZINC,12,.166)
        for k in 5:
            var q:=p+Y*(.78+k*.52)
            pipe(q,q+Y*.092,.369,IRON,ZINC,12)
        box(p+Vector3(0,1.82,.343),Vector3(.202,1.64,.111),COAL)
        box(p+Vector3(0,1.82,.41),Vector3(.079,1.506,.037),LEMON if i else SKY,LIGHT)
        for k in 5:
            box(p+Vector3(0,1.338+k*.228,.436),Vector3(.185,.034,.042),TIN,ZINC)
        elbow([p+Y*3.28,p+Y*4.858,p+Y*4.858-Z*2.066,p+Y*4.18-Z*2.066],.149,BRIGHT,CU,10)
        join(p+Y*3.733,Y,.149)
        for y in [.925,2.794]:
            box(p+Y*y-Z*.345,Vector3(.48,.144,.344),IRON)
    # Recessed folded roof apron; cable tower and radiator deck split the profile.
    box(Vector3(17.835,4.384,-1.74),Vector3(6.356,.156,6.577),COAL,ZINC)
    box(Vector3(17.835,4.491,-1.74),Vector3(6.366,.078,6.57),SEA)
    rail(Vector3(14.875,4.534,1.27),Vector3(20.772,4.534,1.27),4)
    rail(Vector3(20.772,4.534,1.27),Vector3(20.772,4.534,-4.79),4)
    _turbine()
    _generator()
    finish()
    _rotor()
    _transmission()

func _turbine()->void:
    # Fan diameter 2.17m, in a flared outlet to the courtyard.
    t=Transform3D(Basis(Y,-PI*.5),Vector3(14.817,3.874,-1.47))
    bevel(Vector3(0,0,.082),Vector3(3.031,3.037,.338),.566,IRON,ZINC)
    bevel(Vector3(0,-.074,.254),Vector3(2.842,2.885,.202),.661,COPPER,CU)
    pipe(Z*.357,Z*.536,1.296,COAL,ZINC,24,1.223)
    pipe(Z*.531,Z*.566,1.103,DEEP,ZINC,24)
    # Segmented casing, open throat and bright bronze retainers.
    for j in 20:
        var angle:=TAU*j/20.
        var rot:=Basis(Z,angle)
        var p:=rot.x*1.18+Z*.647
        box(p,Vector3(.137,.364,.273),BRIGHT if j%5==0 else STEEL,ZINC,rot)
        if j%2==0: bolt(p+Z*.136,.043,CREAM)
        if j%5==0:
            beam(Z*.85+rot.x*.198,Z*.811+rot.x*1.192,.054,.063,IRON,ZINC)
    pipe(Z*.791,Z*.946,.251,COPPER,CU,12,.18)
    pipe(Z*.945,Z*.977,.119,LEMON,LIGHT,12)
    for s in BOTH:
        var p:=X*1.207*s
        beam(p-Y*1.294+Z*.119,p-Y*1.945+Z*.036,.224,.16,STEEL)
        bolt(p-Y*1.336+Z*.286,.053)
    # Nameplate and service hatch under the fan.
    bevel(Vector3(0,-2.636,.13),Vector3(2.155,1.388,.222),.101,COAL)
    bevel(Vector3(0,-2.640,.246),Vector3(1.986,1.217,.091),.093,Color("8f5937"))
    faceplate(Vector3(0,-2.475,.294),1.613,.622,DEEP)
    bars(Vector3(0,-2.475,.334),Vector3(1.515,.566,.083),7,TIN)
    label(Vector3(0,-3.014,.314),"ТУРБИНА   03",.157,IVORY)
    t=Transform3D.IDENTITY
    block(Vector3(14.68,1.064,-1.47),Vector3(.442,2.126,2.038))
    # Twin bypasses meet the top of the casing, then sink into the machine deck.
    for s in BOTH:
        var p:=Vector3(14.61,4.902,-1.47+s*.77)
        elbow([p,p+Y*1.049,p+Y*1.049+X*1.548,p+X*1.548-Y*.563],.144,BRIGHT,CU,10)
        join(p+X*.673+Y*1.049,X,.144)
        join(p+X*1.548,Y,.144)

func _rotor()->void:
    var old:=m;m=Ribbon.new()
    var rot:=Basis(Y,-PI*.5)
    t=Transform3D(rot,O)
    for j in 9:
        var angle:=TAU*j/9.
        var u:=X*cos(angle)+Y*sin(angle)
        var v:=X*cos(angle+.319)+Y*sin(angle+.319)
        var w:=X*cos(angle+.54)+Y*sin(angle+.54)
        var a:=u*.119-Z*.019
        var b:=v*1.06-Z*.043
        var c:=w*1.04+Z*.037
        var d:=v*.134+Z*.019
        face(a,b,c,d,Z,Color("9bbaab"),ZINC)
        tri(d,c,w*.527+Z*.043,Z,STEEL,ZINC)
        beam(v*.95,v*.71,.046,.066,COPPER,CU)
    pipe(-Z*.074,Z*.132,.238,STEEL,ZINC,12)
    m.save_obj(assembly,"TurbineRotor",paint,Vector3(14.138,3.874,-1.47))
    m=old;t=Transform3D.IDENTITY

func _generator()->void:
    var hub:=Vector3(18.30,4.525,-3.8)
    # Anchor bases, triangulated pylons and an open gantry.
    for s in BOTH:
        var p:=hub+X*1.216*s
        bevel(p+Y*.219,Vector3(.695,.468,1.349),.083,STEEL,ZINC)
        for h in BOTH:
            var a:=p+Z*h*.446+Y*.323
            var b:=hub+X*.631*s+Z*h*.283+Y*4.039
            beam(a,b,.142,.164,IRON,ZINC)
            beam(a+Y*.44,b-Z*h*.574-Y*.359,.067,.085,COPPER,CU)
    for s in BOTH:
        var p:=hub+Z*s*.34
        for i in 3:
            var y:=.443+1.128*i
            var dx:=1.17-.178*i
            box(p+Y*y,Vector3(2.*dx+.198,.127,.179),COPPER,CU)
            beam(p+Y*y+X*dx*(-1. if i%2 else 1.),p+Y*(y+1.128)+X*(.176-dx)*(-1. if i%2 else 1.),.092,.082,STEEL,ZINC)
    box(hub+Y*3.95,Vector3(2.042,.22,.98),IRON,ZINC)
    box(hub+Y*4.071,Vector3(2.076,.059,.965),GOLD)
    # Porcelain discs terminate the three live conductors.
    for i in 3:
        var p:=hub+X*(i-1)*.32
        pipe(p+Y*4.08,p+Y*4.523,.061,IRON,ZINC,8)
        for k in 3:
            var at:=p+Y*(4.133+k*.106)
            pipe(at,at+Y*.082,.128,CREAM,PAINT,8,.073)
        pipe(p+Y*4.418,p+Y*4.532,.093,BRIGHT,CU,8)
    var anchor:=Vector3(18.20,4.547,-1.095)
    bevel(anchor+Y*.298,Vector3(3.067,.636,2.007),.118,IRON,ZINC)
    for i in 3:
        var p:=anchor+X*(i-1)*.865
        pipe(p+Y*.58,p+Y*2.149,.363,COAL,ZINC,10)
        for k in 6:
            var at:=p+Y*(.644+.219*k)
            pipe(at,at+Y*.142,.393,COPPER if i else PATINA,CU,10)
        pipe(p+Y*2.119,p+Y*2.281,.417,TIN,ZINC,10,.248)
        var dst:=hub+X*(i-1)*.468+Y*2.915
        elbow([p+Y*2.218,p+Y*2.563,p+Y*2.563-Z*1.4,dst],.068,BRIGHT,CU,6)
        pipe(dst-Z*.345,dst+Z*.061,.096,IRON,ZINC,8)

func _transmission()->void:
    start("ForgeFeed")
    # Matched to forge insulator centers. A smooth catenary clears the
    # railroad loading gauge (highest truss 5.45 m, lowest wire above 7.00 m).
    for i in 3:
        var offset:=X*(i-1)*.32
        var points:=[]
        for j in 19:
            var p:=float(j)/18.
            var v:=Vector3(18.30,9.,-3.8).lerp(Vector3(10.,8.,-19.),p)+offset-Y*(5.66*p*(1.-p))
            points.append(v)
        ducts(points,.029,DEEP,ZINC,5)
        for j in [4,9,14]:
            var a:Vector3=points[j]
            var dir:Vector3=(points[j+1]-a).normalized()
            pipe(a-dir*.084,a+dir*.084,.055,COPPER,CU,6)
            if i==1: pipe(a-X*.373,a+X*.373,.026,STEEL,ZINC,6)
    finish()

# Gauge centers and rotations are compatible with recon_activity 2.9.0.
# Its existing clickable valves remain the only actuators in this district.
const DIALS:=[Vector3(-11.55,2.51,-6.62),Vector3(-9.45,2.51,-6.62),Vector3(13.55,2.51,-4.77)]
func digit(p:Vector3,value:int)->void:
    var seg:String={0:"abcefg",1:"cf",2:"acdeg",6:"abdefg",8:"abcdefg"}[value]
    for i in 7:
        if not "abcdefg"[i] in seg: continue
        var x:float=[0,-1.,1.,0.,-1.,1.,0.][i]
        var y:float=[2.,1.,1.,0.,-1.,-1.,-2.][i]
        faceplate(p+X*x*.021+Y*y*.022,.041 if x==0. else .013,.012 if x==0. else .043,DEEP)

func _dial(id:int)->void:
    var c:Vector3=DIALS[id]
    var coat:Color=[SEA,RED,PATINA][id]
    # Body, rim, enamel and radial marks are four separate physical layers.
    pipe(c-Z*.309,c+Z*.025,.55,IRON,ZINC,18,.596)
    pipe(c+Z*.019,c+Z*.105,.573,COPPER,CU,20,.532)
    pipe(c+Z*.098,c+Z*.126,.507,COAL,ZINC,20)
    pipe(c+Z*.12,c+Z*.137,.465,IVORY,PAINT,24)
    for j in 13:
        var angle:=lerpf(-2.12,2.12,float(j)/12.)
        var r:=X*sin(angle)+Y*cos(angle)
        var side:=X*cos(angle)-Y*sin(angle)
        var tick:=c+Z*.143+r*(.391 if j%3==0 else .399)
        panel(tick,side*(.016 if j%3==0 else .010),r*(.053 if j%3==0 else .034),Z,RED if j>=10 else DEEP)
    var datum:=c+Z*.149
    digit(datum-X*.268-Y*.079,0)
    digit(datum+X*.049+Y*.252,6)
    digit(datum+X*.212-Y*.065,1)
    digit(datum+X*.278-Y*.065,2)
    for k in id+1:
        faceplate(datum+X*(k-id*.5)*.065-Y*.257,.036,.119,coat)
    for s in BOTH:
        var p:=c+X*.576*s-Z*.14
        box(p,Vector3(.17,.252,.335),coat)
        bolt(p+Z*.17,.054)
    # Offset stems and low feed pipe physically enter the game's pedestal.
    var base:=c-Y*2.51
    pipe(base+Y*.344+Z*.097,c-Y*.389+Z*.062,.13,coat,CU,10)
    for y in [.542,1.50,1.854]:
        join(base+Y*y+Z*.078,Y,.128)
    elbow([base+Y*.929+Z*.08,base+Y*.47+Z*.08,base+Y*.47+Z*.815],.092,COPPER,CU,8)
    join(base+Y*.47+Z*.492,Z,.092,true)
    bevel(base+Z*.809+Y*.017,Vector3(1.124,.939,.028),.13,COAL,DECK,Basis(X,PI*.5))
    for s in BOTH:
        box(base+X*.475*s+Z*.804+Y*.039,Vector3(.067,.015,.808),coat)
    # Fixed axle and four steel spokes pass through the legacy ring. The
    # original action body, status color and generic valve stroke stay active.
    var stem:=base+Z*.82
    pipe(stem+Y*.775,stem+Y*1.031,.048,COPPER,CU,8)
    pipe(stem+Y*.851,stem+Y*.923,.082,STEEL,ZINC,8)
    var pose:=Basis.from_euler(Vector3(.12,0,.20))
    for j in 2:
        var cross:=pose*Basis(Y,PI*.5*j)
        box(stem+Y*.997,Vector3(.359,.026,.026),TIN,ZINC,cross)
    pipe(stem+Y*.988,stem+Y*1.038,.064,BRIGHT,CU,6)
    # Inset foundation collars on the stock valve pedestal.
    pipe(stem+Y*.691,stem+Y*.712,.297,IRON,ZINC,12)
    pipe(stem+Y*.755,stem+Y*.781,.3,coat,ZINC,12)
    for i in 6:
        var a:=TAU*i/6.
        bolt(stem+Y*.805+(X*cos(a)+Z*sin(a))*.227,.024,STEEL,Y)
    # The needle is a single articulated mesh about its hub, not a texture.
    var old:=m;m=Ribbon.new()
    tri(-X*.029-Y*.082,X*.029-Y*.082,Y*.383,Z,Color("9c220f"),LIGHT)
    tri(-X*.029-Y*.082,Y*.383,Y*.127-X*.026,Z,Color("812615"),PAINT)
    pipe(-Z*.017,Z*.032,.054,COAL,ZINC,10)
    pipe(Z*.026,Z*.047,.034,GOLD,CU,10)
    var pivot:=m.save_obj(assembly,"PressureNeedle%d"%id,paint,c+Z*.178)
    pivot.rotation.z=2.12
    m=old

func _header(center:Vector3,w:float)->void:
    var middle:=center+Y*1.636
    bevel(middle,Vector3(w,3.147,.242),.19,IRON,ZINC)
    block(center+Y*1.566,Vector3(w+.10,3.21,.538))
    var n:=9 if w>2. else 5
    for i in n:
        var d:=w/n
        var p:=middle+X*((i+.5)*d-w*.5)
        box(p+Z*.126,Vector3(d-.03,2.93,.035),PATINA if i%2 else SEA)
        # Rear manifold faces the ore yard, not an unfinished blank.
        box(p-Z*.128,Vector3(d-.034,2.926,.043),Color("55534c") if i%3 else STEEL)
    for y in [.23,1.76,3.075]:
        box(center+Y*y+Z*.134,Vector3(w,.104,.086),STEEL if y<2. else GOLD,ZINC)
    for s in BOTH:
        var p:=center+X*(w*.5-.067)*s
        box(p+Y*.143,Vector3(.395,.482,.574),Color("665846"),ROCK)
        box(p+Y*1.61,Vector3(.171,3.18,.368),COAL)
        for y in [.52,1.71,2.978]:
            box(p+Y*y,Vector3(.241,.17,.451),COPPER,CU)
            bolt(p+Y*y+Z*.226,.046)
        beam(p+Y*2.839+Z*.119,p+Y*3.228+Z*.643,.076,.088,COPPER,CU)
    box(center+Y*3.261+Z*.237,Vector3(w+.237,.121,.915),IRON,ZINC,Basis(X,.053))
    box(center+Y*3.241+Z*.706,Vector3(w+.247,.119,.085),BRIGHT,CU)
    box(center+Y*3.153+Z*.465,Vector3(w-.461,.062,.084),LEMON,LIGHT)
    var rear:=center-Z*.326
    for i in 2:
        var y:=.824+1.23*i
        var a:=rear-X*(w*.5-.158)+Y*y
        var b:=rear+X*(w*.5-.158)+Y*y
        var leg:=.881 if i==0 else 1.243
        elbow([a-Y*leg,a,b,b-Y*leg],.118,COPPER if i==0 else PATINA,CU,8)
        if i>0:
            for p0:Vector3 in [a,b]:
                join(p0-Y*.938,Y,.118)
                pipe(p0-Y*1.246,p0-Y*1.135,.145,IRON,ZINC,8)
        for s in BOTH:
            var p:=rear+X*s*w*.263+Y*y
            join(p,X,.118)
            box(p+Z*.145,Vector3(.124,.144,.314),IRON)

func _cistern()->void:
    var p:=Vector3(-14.416,0,-6.418)
    block(p+Y*1.684,Vector3(1.682,3.57,1.651))
    pipe(p-Y*.117,p+Y*.284,1.024,Color("65564c"),ROCK,12,.961)
    pipe(p+Y*.25,p+Y*.439,.938,IRON,ZINC,16,.853)
    pipe(p+Y*.37,p+Y*3.157,.833,Color("397064"),CU,16)
    pipe(p+Y*3.155,p+Y*3.469,.833,COPPER,CU,16,.472)
    pipe(p+Y*3.464,p+Y*3.61,.476,STEEL,ZINC,12,.309)
    pipe(p+Y*3.607,p+Y*3.81,.293,COAL,ZINC,12)
    for i in 4:
        var y:=.556+.820*i
        pipe(p+Y*y,p+Y*(y+.14),.868,IRON,ZINC,16)
        pipe(p+Y*(y+.062),p+Y*(y+.104),.886,BRIGHT,CU,16)
    var frame:=p+Y*1.86+Z*.824
    bevel(frame,Vector3(.486,2.20,.239),.087,COAL,ZINC)
    faceplate(frame+Z*.126,.205,1.89,SEA)
    faceplate(frame+Z*.134-Y*.36,.184,1.126,SKY,LIGHT)
    for i in 9:
        box(frame-X*.103+Z*.151+Y*(i-4)*.203,Vector3(.098 if i%2 else .134,.023,.022),IVORY)
    # Pump cradle, reducer, and manifold turn into valve I.
    var motor:=Vector3(-13.028,.913,-6.54)
    box(motor-Y*.557,Vector3(.909,.84,.871),IRON)
    block(motor-Y*.279,Vector3(.89,1.43,.84))
    pipe(motor-Z*.394,motor+Z*.36,.398,STEEL,ZINC,12)
    pipe(motor+Z*.356,motor+Z*.412,.343,RED,CU,12,.295)
    pipe(motor+Z*.411,motor+Z*.463,.213,COAL,ZINC,10)
    bars(motor+Z*.477,Vector3(.259,.277,.029),4,TIN)
    pipe(motor-X*.617,motor+X*.055,.136,COPPER,CU,8)
    elbow([motor+Y*.113,motor+Y*.64,Vector3(-11.55,1.553,-6.54)],.128,BRIGHT,CU,8)
    join(Vector3(-12.542,1.553,-6.54),X,.128,true)
    join(motor-X*.502,X,.136)
    # The gauge-stand bridge below is penetrated by both vertical stems.
    pipe(Vector3(-11.55,1.13,-6.54),Vector3(-9.45,1.13,-6.54),.113,COPPER,CU,10)
    join(Vector3(-10.485,1.13,-6.54),X,.113,true)
    # Contained drain beside diverter II: scarred insulation and a catch tray.
    var u:=Vector3(-10.49,.118,-6.26)
    elbow([u+Vector3(0,1.012,-.28),u+Vector3(0,.729,-.28),u+Y*.729,u+Y*.392],.071,SEA,CU,8)
    pipe(u+Y*.467,u+Y*.361,.083,BRIGHT,CU,8,.105)
    pipe(u+Y*.363,u+Y*.357,.083,DEEP,ROCK,8)
    box(u,Vector3(.577,.218,.645),IRON,ZINC)
    box(u+Y*.114,Vector3(.474,.016,.489),DEEP,PAINT)
    for k in 5: box(u+Y*.133+X*(k-2)*.087,Vector3(.029,.023,.466),TIN,ZINC)

func _support(x:float,lean:float)->void:
    var p:=Vector3(x,0,-5.28)
    box(p+Y*.091,Vector3(.567,.411,.627),Color("62574f"),ROCK)
    box(p+Y*.313,Vector3(.472,.105,.506),STEEL,ZINC)
    block(p+Y*1.766,Vector3(.423,3.69,.479))
    # Web, twin flanges, angled haunch and a copper saddle.
    box(p+Y*1.945,Vector3(.119,3.397,.235),COPPER,CU)
    for s in BOTH:
        box(p+Y*1.954+Z*s*.119,Vector3(.246,3.376,.058),IRON,ZINC)
        box(p+Y*.604+Z*s*.154,Vector3(.128,.508,.035),GOLD)
        bolt(p+Y*.348+X*.17*s+Z*.172,.032,BRIGHT,Y)
        beam(p+Y*2.99+Z*.071*s,p+Y*3.702+X*lean*.607+Z*.071*s,.114,.111,STEEL,ZINC)
    box(p+Y*3.703,Vector3(1.401,.127,.468),IRON,ZINC)
    box(p+Y*3.781,Vector3(.312,.116,.376),BRIGHT,CU)
    join(p+Y*3.994,X,.158,true)
    for s in BOTH: box(p+Y*3.987+Z*s*.185,Vector3(.105,.359,.033),STEEL,ZINC)
    box(p+Y*4.167,Vector3(.112,.043,.408),STEEL,ZINC)
    for y in [1.12,2.241]:
        box(p+Y*y,Vector3(.284,.134,.341),SEA)
        bolt(p+Y*y+Z*.176,.034,BRIGHT)

func _arc()->void:
    start("PressureArc")
    # Continuous bypass starts at valve II, clears the road and descends into
    # receiver III. The centerline is open to the portal and furnace at all times.
    var start_at:=Vector3(-9.45,1.113,-6.54)
    var station:=Vector3(13.55,1.128,-4.69)
    elbow([start_at,Vector3(-8.566,1.113,-6.54),Vector3(-8.566,3.994,-6.54),Vector3(-8.566,3.994,-5.28),Vector3(12.483,3.994,-5.28),Vector3(12.483,3.994,-4.69),Vector3(12.483,1.128,-4.69),station],.158,COPPER,CU,10)
    join(Vector3(-8.566,2.18,-6.54),Y,.158)
    join(Vector3(12.483,2.22,-4.69),Y,.158)
    join(Vector3(13.052,1.128,-4.69),X,.158,true)
    join(Vector3(-9.048,1.113,-6.54),X,.158,true)
    for x in [-8.566,12.483]:
        var z:float=-6.54 if x<0. else -4.69
        var p:=Vector3(x,0,z)
        block(p+Y*1.349,Vector3(.367,2.722,.37))
        box(p+Y*.127,Vector3(.439,.39,.439),STEEL,ZINC)
        pipe(p+Y*.243,p+Y*1.216,.114,IRON,ZINC,8)
    # Six saddles and a braced central span, no long freely suspended run.
    var xs:Array[float]=[-7.758,-5.527,-3.465,5.982,8.773,11.831]
    for i in xs.size(): _support(xs[i],-1 if i%2 else 1)
    var left:=Vector3(xs[2],3.713,-5.28)
    var span:=xs[3]-xs[2]
    for s in BOTH:
        var a:=left+Z*s*.176
        box(a+X*span*.5,Vector3(span+.03,.099,.093),IRON,ZINC)
        box(a+X*span*.5+Y*.484,Vector3(span+.03,.064,.059),STEEL,ZINC)
        for k in 14:
            var l:=a+X*k*span/14.
            beam(l+Y*(.475 if k%2 else 0.),l+X*span/14.+Y*(.475 if k%2==0 else 0.),.038,.041,STEEL,ZINC)
    for j in 5:
        var a:=Vector3(xs[j],3.994,-5.28)
        var b:=Vector3(xs[j+1],3.994,-5.28)
        var q:=(a+b)*.5
        join(q,X,.158)
        var len:=b.x-a.x-.738
        # Two strips are visible looking down the line from either side.
        for s in BOTH:
            box(q+Z*s*.151,Vector3(len,.049,.032),SKY,CIRCUIT)
            box(q+X*.29+Z*s*.168,Vector3(.077,.095,.025),BRIGHT,CU)
        if len>2.:
            join(q-X*len*.29,X,.158)
            join(q+X*len*.29,X,.158)
    # Receiver returns into the wall of the energy station via a reducer.
    elbow([station,station+Y*.552,station+Y*.552+X*1.39],.115,SEA,CU,8)
    join(station+Y*.552+X*.719,X,.115)
    pipe(station+Y*.552+X*1.173,station+Y*.552+X*1.28,.197,STEEL,ZINC,10)
    finish()

func _pressure()->void:
    start("WestPump")
    _header(Vector3(-10.5,0,-6.908),3.816)
    _dial(0);_dial(1)
    _cistern()
    finish()
    start("Receiver")
    _header(Vector3(13.55,0,-5.041),1.92)
    _dial(2)
    finish()
    _arc()

# Out-of-service filter house. Truss, chain block and seized drum are visible
# through the missing south shutters; a locked service stair leads to the deck.
func _yard()->void:
    start("FilterHouse")
    var p:=Vector3(-18.14,0,-1.687)
    var edge:=p+Z*1.569
    box(p+Y*.083,Vector3(3.622,.372,3.48),Color("65584e"),ROCK)
    block(p+Y*1.094,Vector3(3.594,2.486,3.486))
    box(p+Y*.475,Vector3(3.44,.435,3.331),COAL)
    box(p+Y*.746,Vector3(3.628,.118,3.511),STEEL,DECK)
    for s in BOTH:
        var a:=p+X*s*1.586
        for h in BOTH:
            var b:=a+Z*h*1.492
            box(b+Y*2.036,Vector3(.161,3.551,.208),IRON,ZINC)
            box(b+Y*1.978+X*s*.103,Vector3(.074,3.452,.22),RUST,CU)
            box(b+Y*.81,Vector3(.316,.448,.387),COPPER,CU)
            box(b+Y*3.47,Vector3(.344,.241,.381),STEEL,ZINC)
            beam(b+Y*2.69,b+Y*3.614-X*.573*s,.129,.095,Color("80452e"),CU)
            beam(b+Y*2.894,b+Y*3.666-Z*.68*h,.104,.122,STEEL,ZINC)
        box(a+Y*3.674,Vector3(.223,.192,3.602),IRON)
        for k in 4:
            if s>0 and k in [1,2]:continue
            var q:=a+Z*(k-1.5)*.719+Y*2.174
            box(q,Vector3(.077,2.731,.707),Color("4f625a") if k%2 else RUST)
            for j in 3:box(q+X*s*.063+Z*(j-1)*.196,Vector3(.056,2.661,.058),Color("855637"),CU)
        beam(a+Y*.842+Z*1.51,a+Y*3.48-Z*1.51,.086,.114,COPPER,CU)
        box(p+Z*1.492*s+Y*3.724,Vector3(3.568,.168,.182),STEEL)
    for k in 6:
        var q:=p+X*(k-2.5)*.503-Z*1.482
        box(q+Y*2.273,Vector3(.494,2.905,.107),Color("494849") if k%2 else IRON)
    beam(p-X*1.52-Z*1.54+Y*.808,p+X*1.52-Z*1.54+Y*3.448,.089,.088,STEEL)
    box(p+Y*3.904,Vector3(.166,.245,3.471),IRON)
    # Slipped and missing roof modules, all resting on the rafters.
    for i in 7:
        if i in [1,4]: continue
        var q:=p+Y*4.014+Z*(i-3)*.473
        var len:=2.864 if i==5 else 3.595
        box(q,Vector3(len,.106,.461),Color("82503f") if i%2 else Color("a05b3d"),CU,Basis(Z,.063 if i==3 else .01))
        box(q+Y*.064,Vector3(len,.032,.071),STEEL,ZINC,Basis(Z,.063 if i==3 else .01))
    # Shutter closed over the steps, handrails on both sides.
    var step:=edge+Z*.172+X*.846
    block(step+Y*.647+Z*.446,Vector3(1.227,1.394,.932))
    for i in 4:
        var q:=step+Z*(.082+.227*i)
        var h:=.8-.201*i
        box(q+Y*h*.5,Vector3(1.082,h,.236),IRON,DECK)
        box(q+Y*h+Z*.089,Vector3(1.10,.036,.078),GOLD,ZINC)
    for s in BOTH:
        var q:=step+X*s*.567
        box(q+Y*1.101,Vector3(.081,1.116,.092),RUST,CU)
        box(q+Y*.482+Z*.831,Vector3(.084,.945,.082),STEEL,ZINC)
        beam(q+Y*1.649,q+Z*.831+Y*.945,.069,.076,Color("986033"),CU)
    rail(edge-X*1.555+Y*.797,edge+X*.203+Y*.797,2,Color("c88746"))
    var latch:=step+Y*1.359
    box(latch,Vector3(1.134,.185,.086),IRON)
    stripe(latch+Z*.049,1.081,GOLD,6)
    var front:=edge+Y*3.422
    bevel(front,Vector3(2.628,.545,.244),.065,COAL)
    label(front+Z*.134,"ФИЛЬТР    /    Б-2",.208,CREAM,0.,15.)
    # Grounded drum and folded access panels visible through the broken siding.
    var drum:=p-X*.534+Y*1.504
    for s in BOTH:
        var q:=drum+X*s*.673
        pipe(q-X*.057,q+X*.057,.647,STEEL,ZINC,14)
        beam(q-Y*.784+Z*.348,q,.153,.13,COPPER,CU)
        beam(q-Y*.784-Z*.348,q,.153,.13,COPPER,CU)
    pipe(drum-X*.688,drum+X*.821,.477,Color("5b3731"),CU,14)
    for i in 7:pipe(drum+X*(i-3)*.162,drum+X*((i-3)*.162+.054),.51,COPPER,CU,12)
    var shuttle:=drum+X*.839+Y*1.974+Z*.415
    box(shuttle,Vector3(.65,.411,.612),RED)
    box(shuttle+Y*.32,Vector3(.962,.291,.739),COAL,ZINC)
    pipe(shuttle-Z*.353,shuttle+Z*.384,.246,STEEL,ZINC,12)
    pipe(shuttle+Z*.378,shuttle+Z*.421,.129,BRIGHT,CU,8)
    for s in BOTH:
        var q:=shuttle+X*s*.17
        pipe(q,q-Y*1.63,.025,DEEP,ZINC,5)
    var clamp_at:=shuttle-Y*1.604
    bevel(clamp_at,Vector3(.532,.325,.255),.062,GOLD)
    stripe(clamp_at+Z*.13,.478,COAL,4)
    for s in BOTH:
        var q:=clamp_at+X*.21*s
        beam(q,q-Y*.322+X*.107*s,.073,.134,IRON,ZINC)
        beam(q-Y*.322+X*.107*s,q-Y*.42-X*.019*s,.063,.141,STEEL,ZINC)
    _yard_feed()
    finish()

func _yard_feed()->void:
    # Former west pipe: from drum to cistern via a flanged roof penetration,
    # two braced trestles, bolted feet and termination inside the tank cap.
    var first:=Vector3(-18.616,1.811,-1.714)
    var last:=Vector3(-14.416,3.684,-6.418)
    var y:=4.47
    elbow([first,Vector3(first.x,y,first.z),Vector3(first.x,y,last.z),Vector3(last.x,y,last.z),last],.173,SEA,CU,10)
    for z in [-2.915,-4.446]:
        join(Vector3(first.x,y,z),Z,.173,true)
    for x in [-17.637,-15.473]:
        join(Vector3(x,y,last.z),X,.173,true)
    join(Vector3(first.x,3.076,first.z),Y,.173)
    join(last+Y*.289,Y,.173,true)
    # Pipe shoe on the northern rim of the filter building.
    box(Vector3(first.x,4.064,-3.136),Vector3(.776,.508,.422),IRON)
    box(Vector3(first.x,4.294,-3.136),Vector3(.524,.171,.452),COPPER,CU)
    var trestles:=[Vector3(first.x,0.,-5.725),Vector3(-16.487,0.,last.z)]
    for j in 2:
        var p:Vector3=trestles[j]
        var pad:=.784 if j==0 else .492 # Basalt slope peaks at .69 and .40.
        var u:=X if j==0 else Z
        var axis:=Z if j==0 else X
        block(p+Y*1.944,Vector3(.921,4.148,.439) if j==0 else Vector3(.439,4.148,.921))
        for s in BOTH:
            var a:=p+u*.393*s
            var b:=p+u*.183*s+Y*(y-.321)
            box(a+Y*(pad-.135)*.5,Vector3(.427,pad+.135,.423),Color("67554a"),ROCK)
            box(a+Y*(pad+.039),Vector3(.412,.093,.424),COPPER,CU)
            beam(a+Y*(pad+.05),b,.142,.162,IRON,ZINC)
            beam(a+Y*(pad+.393),b-u*.394*s,.063,.073,STEEL,ZINC)
            bolt(a+Y*(pad+.086)+axis*.131,.046,BRIGHT,Y)
        box(p+Y*(y-.317),Vector3(.776,.192,.416) if j==0 else Vector3(.416,.192,.776),STEEL,ZINC)
        box(p+Y*(y-.213),Vector3(.366,.111,.379),COPPER,CU)
        join(p+Y*y,axis,.173,true)

# Scaled-down shadow caster. The hundreds of fasteners, shutters, glass panes
# and rotor blades never generate separate shadow passes.
func _silhouette()->void:
    m=Ribbon.new()
    box(Vector3(-9.5,3.603,-.60),Vector3(11.056,.231,6.901),COAL)
    box(Vector3(-14.89,1.755,-.60),Vector3(.188,3.504,6.74),COAL)
    box(Vector3(-12.45,1.75,-3.91),Vector3(5.018,3.51,.17),COAL)
    box(Vector3(-7.1,.526,-3.91),Vector3(5.74,1.04,.17),COAL)
    box(Vector3(-4.11,.526,-.61),Vector3(.191,1.04,6.717),COAL)
    for f in [[-14.35,1.28],[-10.325,1.893],[-5.02,2.03]]:
        box(Vector3(f[0],1.75,2.699),Vector3(f[1],3.492,.171),COAL)
    box(Vector3(17.896,4.311,-1.749),Vector3(6.159,.198,6.413),COAL)
    box(Vector3(20.897,2.098,-1.749),Vector3(.172,4.183,6.428),COAL)
    box(Vector3(14.908,1.403,-1.749),Vector3(.166,2.8,6.437),COAL)
    box(Vector3(17.898,1.555,-4.892),Vector3(6.146,3.10,.173),COAL)
    box(Vector3(15.60,2.098,1.384),Vector3(1.553,4.182,.157),COAL)
    box(Vector3(19.995,2.098,1.384),Vector3(1.96,4.182,.157),COAL)
    box(Vector3(-18.14,3.96,-1.687),Vector3(3.466,.113,3.122),COAL)
    box(Vector3(-18.14,1.87,-3.184),Vector3(3.351,3.58,.088),COAL)
    pipe(Vector3(-14.416,.048,-6.418),Vector3(-14.416,3.161,-6.418),.814,COAL,ZINC,8)
    box(Vector3(-10.5,1.644,-6.908),Vector3(3.76,3.097,.212),COAL)
    box(Vector3(13.55,1.644,-5.041),Vector3(1.854,3.097,.212),COAL)
    box(Vector3(1.93,3.994,-5.28),Vector3(20.875,.289,.294),COAL)
    for x:float in [-7.758,-5.527,-3.465,5.982,8.773,11.831]:
        box(Vector3(x,1.944,-5.28),Vector3(.178,3.655,.259),COAL)
    var proxy:=m.save_obj(assembly,"WorkshopSunMask",StandardMaterial3D.new())
    proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    m=framing
