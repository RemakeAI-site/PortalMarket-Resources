extends "res://scripts/global_w05.gd"

# 06 · Медная Пустошь / Южный медеплавильный узел.
# Old skyline: disconnected equipment on bare clay; the stock cylinder in the
# north floated above the bench. Keep the existing winch, skip and moving belt.
# New route: roll stand -> water-driven headframe -> two pressure take-offs
# -> overhead crusher -> furnace flume -> north bench. No physics or scripts
# on scene nodes. Local geometry & metal finish reuse the original atlas tools.
const WHEEL_C := Vector3(-18.78,5.75,-11.65)
const WHEEL_YAW := .76
const MINT := Color("78d0b1")
const PALE := Color("ffe6ae")
const IRIS := Color("143f46")
const OXIDE := Color("3b8376")
const FRESH := Color("e89248")
const BURNT := Color("b74723")
const WATER := Color("7ae3dc")
const COAL := Color("1f1f28")
const DIALS := [Vector3(-11.55,2.51,-6.62), Vector3(-9.45,2.51,-6.62), Vector3(13.55,2.51,-4.77)]
const WORKS := &"CopperHeadworks"
const STEPS := [
    [-16.75,-1.7,3.54,1.3],[-16.75,.95,3.74,1.21],[-13.42,-4.97,.91,4.61],
    [17.82,-.7,2.4,1.8],[8.31,1.36,2.56,1.92],[8.56,-15,1.49,3.15],
    [-8.4,-13.1,2.48,2.48],[0,-19.35,5.98,1.33],[12.99,-26.57,2.,.57],
    [-3.65,-2.14,.65,1.23],[3.65,-2.14,.65,1.23],[-10.5,-6.69,1.85,.29],
    [13.55,-4.85,1.12,.29],[0,11.55,1.48,.41],[2.22,9.3,.54,.31],
    [-6.,4.,.42,.4],[6.,0.,.42,.4],[0,-8,.42,.4],[0,-11,.97,.72],
    [-2.2,8.2,.36,.33],[2.4,6.6,.36,.33],[-2.45,1.3,.36,.33],
    [2.5,-3.3,.36,.33],[-2.33,-5.7,.36,.33],[2.3,-12.1,.36,.33],
    [-2.5,-12.4,.36,.33],[-14.6,3.8,.36,.33],[17.2,4.,.36,.33],[10.8,-23.9,.36,.33]
]
# Texture data is from the existing local field finish pack. Soil marks are a
# small single-channel layout map, not alpha decals or a per-frame paint pass.
const SOIL := """
shader_type spatial;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
uniform sampler2D bed : filter_linear_mipmap,repeat_enable;
uniform sampler2D track : filter_linear_mipmap,repeat_disable;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
    vec2 uv=(p+vec2(32.,36.))/vec2(64.,56.);
    vec2 wind=vec2(dot(p,vec2(.82,.57)),dot(p,vec2(-.57,.82)));
    float coarse=texture(grit,p*.107).r-.856;
    float sand=texture(grit,p*1.71).r-.86;
    float bedrock=texture(bed,wind*vec2(.19,.42)+vec2(.37*coarse,.16*coarse)).r-.87;
    float wear=texture(track,uv+vec2(.0016,.001)*coarse).r;
    float dark=1.-smoothstep(.045,.5,wear);
    float path=smoothstep(.50,.96,wear);
    float loose=texture(grit,p*vec2(4.31,3.95)).r-.878;
    vec3 dust=mix(vec3(.452,.216,.144),vec3(.796,.446,.306),smoothstep(-.214,.196,coarse+bedrock*.22+sand*.19));
    vec3 worn=mix(vec3(.65,.377,.247),vec3(.90,.617,.409),smoothstep(-.24,.21,sand*.56+coarse*.73+bedrock*.12));
    vec3 clay=mix(dust,worn,path*.84);
    // Twin cart ruts on the cross-bench road. A darker shoulder under sleepers.
    float ax=abs(p.x);
    float side=abs(p.y+3.74-.42*sin(p.x*.44)+coarse*.46);
    float rut=(1.-smoothstep(.037,.135,abs(side-.535)))*smoothstep(1.7,3.6,ax)*(1.-smoothstep(9.,11.18,-p.x))*(1.-smoothstep(11.,13.22,p.x));
    float ballast=(1.-smoothstep(.876,1.43,ax+.77*coarse+.45*sand))*smoothstep(-29.58,-28.3,p.y);
    float rail=1.-smoothstep(.04,.31,abs(ax-.87));
    float soot=(1.-smoothstep(.03,1.66,abs(p.y+19.2)))*(1.-smoothstep(5.8,8.2,ax));
    float hot=1.-smoothstep(.08,1.72,length(max(abs(p-vec2(8.56,-15.))-vec2(1.51,3.1),vec2(0.))));
    vec3 gravel=mix(vec3(.224,.144,.123),vec3(.556,.376,.319),smoothstep(-.123,.098,loose+.43*sand));
    float rut_edge=1.-smoothstep(.02,.19,abs(ax-1.55-.09*sin(.51*p.y)));
    clay*=1.+sand*.46+.17*bedrock+.32*loose-rut*.225-.089*rut_edge-.15*soot;
    ALBEDO=mix(clay,gravel*(1.-.44*rail),.96*ballast)*mix(vec3(1.),vec3(.54,.44,.47),dark);
    EMISSION=vec3(.23,.051,.003)*hot*hot;
    ROUGHNESS=.89;
    SPECULAR=.21;
}
"""
const BEDS := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
uniform sampler2D bed : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=abs(wn);
    vec2 side=n.z>n.x?wp.xy:wp.zy;
    vec2 p=n.y>.79?wp.xz:side;
    float coarse=texture(grit,p*vec2(.125,.24)).r-.86;
    float chip=texture(grit,p*1.72).r-.864;
    float fold=wp.y*.529+.056*wp.x+.084*wp.z+.151*sin(.34*wp.x+.29*wp.z)+.258*coarse+.066*chip;
    float ripple=texture(bed,vec2(.11*side.x,fold)).r-.86;
    float t=fract(fold*.81+.079*ripple);
    float hdr=smoothstep(.065,.142,t)*(1.-smoothstep(.339,.40,t));
    float ash=smoothstep(.515,.56,t)*(1.-smoothstep(.81,.86,t));
    float ochre=1.-smoothstep(.007,.048,abs(t-.458));
    float ledge=smoothstep(.37,.88,n.y);
    float rust=smoothstep(-.118,.155,coarse+ripple*.91+.42*chip);
    vec3 strata=mix(vec3(.42,.159,.119),vec3(.83,.367,.197),rust);
    strata+=vec3(.109,.064,.042)*ash+vec3(.204,.171,.097)*ochre-vec3(.139,.061,.019)*hdr;
    strata=mix(strata,vec3(.76,.433,.266),.43*ledge);
    float malachite=(1.-smoothstep(.009,.058,abs(t-.779)))*smoothstep(.008,.123,coarse+.63*ripple);
    strata=mix(strata,vec3(.143,.449,.368),malachite*.85);
    float base=.73+.27*smoothstep(-.16,1.19,wp.y);
    ALBEDO=strata*base*(.87+.158*COLOR.r+.91*chip+.69*ripple);
    ROUGHNESS=.925;
    SPECULAR=.15;
}
"""
const COOLANT := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
    vec2 p=wp.xz-vec2(-8.40,-13.10);
    vec2 q=p-vec2(1.08,-2.05);
    float r=length(q);
    float d=length(p);
    if(d>2.667) discard;
    vec2 drift=vec2(.036,-.047)*TIME;
    float a=texture(grit,p*.264+drift).r-.856;
    float b=texture(grit,p*.687-drift*2.35).r-.856;
    float ripple=sin(r*18.6-TIME*3.17+a*2.31+b*2.53);
    float ripple_weight=1.-smoothstep(.096,.26,fwidth(r));
    vec3 base=mix(vec3(.055,.218,.204),vec3(.212,.552,.494),smoothstep(-.19,.175,a*.62+b*.46+.025*ripple*ripple_weight));
    float foam=1.-smoothstep(.24,.58,r+b*.73+a*.42);
    float rim=smoothstep(2.51,2.673,d+.185*b);
    vec3 water=mix(base,vec3(.638,.868,.746),.78*foam+.41*rim);
    ALBEDO=water;
    EMISSION=water*.27;
    NORMAL_MAP=normalize(vec3(a*.52+ripple*.048*ripple_weight,b*.42,1.))*.5+.5;
    ROUGHNESS=.365;
    SPECULAR=.43;
}
"""
# Cache is bounded (fast + full). No nodes, app state, or random streams retained.
static var _built: Dictionary = {}
static var _tracks: Texture2D

static func build(root: Node3D, app, quality: int) -> void:
    if not is_instance_valid(root) or root.has_node(NodePath(WORKS)): return
    var kit = new()
    kit._raise(root,app,quality)

func _raise(root:Node3D,app,q:int) -> void:
    detail=q>0
    random.seed=6752481
    layer=Node3D.new()
    layer.name=WORKS
    root.add_child(layer)
    var level:=root
    if not level.find_child("CopperWastelandAtlas",true,false) and root.get_parent() is Node3D:
        level=root.get_parent()
    iron=material(METAL,{"brushed":"metal","grit":"stone"})
    stone=material(STONE,{"grit":"stone","bed":"clay"})
    _lay_rock(level)
    var labels:=["OreBenches","WaterEngine","MillRotor","PressureManifold","EasternTipple","NorthSalvage","EntranceWorks","BeaconEnamel"]
    if not _built.has(detail):
        var parts:=[]
        for fn in [_benches,_headframe,_wheel,_panels,_tipple,_north,_entry,_enamel]:
            begin()
            fn.call()
            parts.append([batch.commit(),count])
        begin()
        _needle()
        parts.append([batch.commit(),count])
        _built[detail]=parts
    var enamel:=StandardMaterial3D.new()
    enamel.vertex_color_use_as_albedo=true
    enamel.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    var hubs:Array[MeshInstance3D]=[]
    for i in labels.size():
        var piece:Array=_built[detail][i]
        var finish:Material=stone if i==0 else (enamel if i==7 else iron)
        hubs.append(flush(labels[i],finish,piece[0],piece[1]))
    for i in DIALS.size():
        var arrow:Array=_built[detail][8]
        var pin:=flush("PressureNeedle%d"%i,iron,arrow[0],arrow[1])
        pin.position=DIALS[i]+Z*.178
        pin.rotation.z=2.12
    var rotor:=hubs[2]
    rotor.position=WHEEL_C
    rotor.rotation.y=WHEEL_YAW
    layer.set_meta("metrics",metrics)

func _road(img:Image,points:Array,radius:float) -> void:
    for i in range(1,points.size()):
        var a:Vector2=points[i-1]
        var b:Vector2=points[i]
        var n:=maxi(1,ceili(a.distance_to(b)*5))
        for j in n:
            var v:Vector2=(a.lerp(b,float(j)/n)+Vector2(32,36))*4.
            for k in range(-int(radius*4.),int(radius*4.)+1):
                var d:=roundi(sqrt(maxf(0.,radius*radius*16.-k*k)))
                var y:=roundi(v.y)+k
                var x:=roundi(v.x)
                if d: img.fill_rect(Rect2i(x-d,y,2*d,1),Color(.96,.96,.96))

func _soilmap() -> Texture2D:
    if _tracks: return _tracks
    var image:=Image.create(256,224,false,Image.FORMAT_R8)
    image.fill(Color(.50,.50,.50))
    _road(image,[Vector2(-13.4,4.9),Vector2(-9.85,2.7),Vector2(-7.3,-1.05),Vector2(-7,-3.71),
        Vector2(-4,-4.12),Vector2(-2.2,-4.05),Vector2(1,-3.5),Vector2(4,-3.32),
        Vector2(8.8,-3.99),Vector2(12,-4.13),Vector2(15,-3.5),Vector2(17,1.79)],1.08)
    _road(image,[Vector2(-8.1,-3.8),Vector2(-10.2,-4.45),Vector2(-10.6,-5.8)],.79)
    _road(image,[Vector2(-6.8,-3.78),Vector2(-6.38,-7.2),Vector2(-4.3,-10.51),Vector2(-4.26,-14.5),Vector2(-2.3,-16.3)],.81)
    _road(image,[Vector2(16.5,4.8),Vector2(13.68,1.98),Vector2(13.14,-3.71)],.87)
    _road(image,[Vector2(6.7,-3.58),Vector2(8.1,-8.7),Vector2(6.32,-12.08),Vector2(6.72,-19.81),
        Vector2(8.84,-22.94),Vector2(12.49,-25.5),Vector2(15.7,-25.88)],.93)
    _road(image,[Vector2(-3.64,-21.89),Vector2(.16,-22.21),Vector2(6.8,-22.38),Vector2(10.98,-24.12)],.82)
    # Soft edges without the cost of a full-screen blur, even on mobile.
    image.resize(116,102,Image.INTERPOLATE_LANCZOS)
    image.resize(256,224,Image.INTERPOLATE_BILINEAR)
    for box in STEPS:
        _pad(image,box[0],box[1],box[2],box[3])
    for s:float in [-1.,1.]:
        for i in 4: _pad(image,s*(3.25+5.16*i),6.18,.27,.25)
        for i in 2: _pad(image,s*(2.32+.34*i),.07-17.08*i,.29,.26)
        for i in 2: _pad(image,8.31+s*2.33,3.89,.3,.28)
        _pad(image,17.86+s*2.38,-1.67,.51,.5)
    image.generate_mipmaps()
    _tracks=ImageTexture.create_from_image(image)
    return _tracks

func _pad(img:Image,x:float,z:float,r:float,h:float) -> void:
    var k:=Vector2(x+32.,z+36.)*4.
    for i in range(3,-1,-1):
        var w:=Vector2(r*4.+i,h*4.+i)
        var a:=Vector2i((k-w).round())
        var b:=Vector2i((k+w).round())
        img.fill_rect(Rect2i(a,b-a),Color(.105+.118*i,0.,0.))

func _lay_rock(level:Node3D) -> void:
    var ground:=level.find_child("BadlandsFloor",true,false)
    var strata:=material(BEDS,{"grit":"stone","bed":"clay"})
    if ground:
        for slab in ground.get_children():
            if slab is MeshInstance3D and slab.mesh is PlaneMesh:
                var soil:=material(SOIL,{"grit":"stone","bed":"clay"})
                soil.set_shader_parameter("track",_soilmap())
                slab.material_override=soil
    var tank:=level.find_child("CoolingCistern",true,false)
    if tank:
        for skin in tank.get_children():
            if skin is MeshInstance3D and skin.mesh is PlaneMesh:
                skin.material_override=material(COOLANT,{"grit":"stone"})
    var contour:=level.find_child("WorldPerimeter",true,false)
    if contour:
        for key in ["TerrainFace","Crest"]:
            var patch:=contour.get_node_or_null(key) as MeshInstance3D
            if patch: patch.material_override=strata
    for piece in contour.find_children("*","MultiMeshInstance3D",true,false):
            if piece.multimesh.mesh is SphereMesh or piece.multimesh.mesh is CylinderMesh:
                piece.material_override=strata
    var rock:=level.find_child("FlutedSandstone",true,false) as MeshInstance3D
    if rock: rock.material_override=strata
    # Keep the original silhouettes, but combine original colour-only clones of
    # each of the four static mesas. Exclude ore, labels, and moving assemblies.
    var canyon:=level.find_child("CopperCanyon",true,false) as Node3D
    if not canyon: return
    var bins:={}
    for node in canyon.get_children():
        if not (node is MeshInstance3D or node is MultiMeshInstance3D) or not node.visible: continue
        var multi:MultiMesh=node.multimesh if node is MultiMeshInstance3D else null
        var mesh:Mesh=multi.mesh if multi else node.mesh
        if not mesh is ArrayMesh: continue
        if multi and (multi.use_colors or multi.use_custom_data or multi.visible_instance_count!=-1): continue
        var slot:=str(mesh.get_instance_id())+":"+str(node.cast_shadow)
        if not bins.has(slot): bins[slot]={"mesh":mesh,"rows":[],"cast":node.cast_shadow,"old":[]}
        var family:Dictionary=bins[slot]
        var tr:Transform3D=layer.global_transform.affine_inverse()*node.global_transform
        for i in (multi.instance_count if multi else 1):
            family.rows.append(tr*multi.get_instance_transform(i) if multi else tr)
        family.old.append(node)
    for family in bins.values():
        var data:=MultiMesh.new()
        data.transform_format=MultiMesh.TRANSFORM_3D
        data.mesh=family.mesh
        data.instance_count=family.rows.size()
        for i in data.instance_count:
            data.set_instance_transform(i,family.rows[i])
        var next:=MultiMeshInstance3D.new()
        next.name="StratifiedMesa"+str(metrics.static_batches)
        next.multimesh=data
        next.cast_shadow=family.cast
        next.material_override=strata
        layer.add_child(next)
        for source in family.old: source.hide()
        metrics.static_batches+=1
        metrics.static_parts+=data.instance_count
        metrics.replaced_meshes+=family.old.size()

# Copper-rich benches run along the old, irregular collision polygon, never
# through its corners. High shelves retreat; only small gravel enters the path.
func _benches() -> void:
    var cliffs:=[
        [-7.,13.,-2.,13.,3.55],[2.,13.,8.,13.,2.74],[8.,13.,16.,10.,4.14],
        [16.,10.,24.,5.,4.71],[24.,5.,24.,0.,3.7],[24.,0.,19.,-7.,5.42],
        [19.,-7.,12.,-12.,4.76],[12.,-12.,10.,-17.,3.96],[10.,-17.,16.,-23.,3.53],
        [16.,-23.,20.,-29.,4.3],[20.,-29.,14.,-32.,3.5],[14.,-32.,3.,-31.,1.92],
        [3.,-31.,-6.,-26.,2.55],[-6.,-26.,-11.,-21.,3.53],[-11.,-21.,-16.,-16.,3.78],
        [-16.,-16.,-21.,-12.,4.9],[-21.,-12.,-25.,-5.,5.55],[-25.,-5.,-24.,4.,4.18],
        [-24.,4.,-18.,9.,3.8],[-18.,9.,-7.,13.,3.97]]
    for i in cliffs.size():
        var f:Array=cliffs[i]
        _cut(Vector3(f[0],0,f[1]),Vector3(f[2],0,f[3]),f[4],i)
    # Oxidized copper ore spilling from the tipple, rather than a loose ball pile.
    for q in [[19.12,-4.95,1.3],[20.75,-1.62,1.05],[19.85,.29,.82],[17.04,-6.8,.47],
            [-14.45,-8.91,.54],[-21.74,-3.3,.62],[16.4,-28.18,.78],[13.84,-22.38,.51]]:
        var pt:=Vector3(q[0],.02,q[1])
        for k in (8 if detail else 4):
            var dir:=Basis(UP,2.4*k).x
            var f:float=q[2]
            var r:=f*random.randf_range(.27,.63)
            var p:=pt+dir*sqrt(k*.18)*f
            _shard(p,r,[Color("874b3a"),OXIDE,Color("d77b40"),IRIS][k%4],absi(k)%2)
    for t in [[-13.5,2.63],[-8.3,1.78],[13.78,1.18],[9.1,-3.65],[-9.5,-4.32],
            [6.8,-10.52],[-5.21,-11.78],[2.5,-22.3],[9.52,-25.03],[14.3,-29.54]]:
        var p:=Vector3(t[0],0,t[1])
        for k in (11 if detail else 4):
            var dir:=X*random.randf_range(-.78,.78)+Z*random.randf_range(-.59,.59)
            chip(p+dir-UP*.008,random.randf_range(.025,.098),CU if k%4 else DARK)

func _shard(p:Vector3,r:float,hue:Color,lean:int) -> void:
    var spin:=random.randf_range(-1.,2.)
    var top:=p+UP*random.randf_range(1.0,1.66)*r-X*r*.42*(lean-.5)
    var a:=p+Basis(UP,spin).z*r
    var u:=top+(a-p)*.33
    for i in 5:
        var b:=p+Basis(UP,spin+TAU*(i+1)/5.).z*r*random.randf_range(.75,1.02)
        var v:=top+(b-p)*.33-UP*(r*.14 if i%2 else 0.)
        face(a,u,v,b,hue.lightened(.025*(i%3)),.57)
        tri(top,v,u,hue.lightened(.23))
        a=b
        u=v

func _cut(a:Vector3,b:Vector3,h:float,number:int) -> void:
    var tangent:=(a-b).normalized()
    var normal:=tangent.cross(UP)
    var n:=maxi(4,ceili(a.distance_to(b)/(1.11 if detail else 1.65)))
    var colors:=[Color("794235"),Color("be623c"),Color("efa369"),Color("9c462e"),Color("cc6543"),
        Color("9b5243"),Color("f1a569"),Color("a74930"),Color("b9673d"),Color("df8750"),Color("79433b")]
    var rows:=[[-.12,.06],[.12,.17],[.15,.095],[.193,-.12],[.405,-.13],[.432,-.085],
        [.456,-.44],[.492,-.38],[.729,-.55],[.75,-.79],[.939,-.98],[1.02,-1.79]]
    var previous:=PackedVector3Array()
    for k in rows.size():
        if not detail and k in [1,5,7,9]: continue
        var here:=PackedVector3Array()
        for j in n+1:
            var x:=float(j)/n
            var t:=x*3.2+number*2.15
            var notch:=sin(t*3.68)+.58*sin(t*7.7)
            var crest:=.89+.137*cos(t*2.65)+.066*notch
            var d:float=rows[k][1]+.081*notch+.042*cos(k*2.77+t)
            var y:float=rows[k][0]*h*crest
            var edge:=b.lerp(a,x)+tangent*(.085*sin(t*4.76+.49*k))
            here.append(edge+UP*y+normal*d)
        if k:
            for j in n:
                var c:Color=colors[k-1]
                var oxide:=k==7 and (number+j*3)%7<4
                if oxide: c=OXIDE if j%2 else MINT
                c=c.darkened(.11*sin(number*1.95+j*.97)+.09)
                face(previous[j],here[j],here[j+1],previous[j+1],c,.62 if k in [1,4,8] else .93)
            # End caps close the exposed lips, including next to the stock tank.
            for j in [0,n]:
                var v:=previous[j]
                var w:=here[j]
                var t0:=normal*(1.9 if k<10 else 1.08)
                if j==0: face(v-t0,w-t0,w,v,colors[k-1],.71)
                else: face(v,w,w-t0,v-t0,colors[k-1],.71)
        previous=here
    for j in n:
        var p:=b.lerp(a,(.20+j)/n)+normal*.241
        var r:=random.randf_range(.108,.43)
        _shard(p-UP*.054,r,colors[(number+j)%8],j%2)
        if detail: chip(p+normal*r*1.25,random.randf_range(.045,.149),RUST if j%3 else OXIDE)

# Closed annular section in the local XY plane. The front is raised above its
# bearing and the rear is recessed. No line primitives or double-sided glass.
func _rim(c:Vector3,r:float,width:float,depth:float,col:Color,steps:int) -> void:
    var up:=UP
    var f:=Z*depth*.5
    for i in steps:
        var t:float=TAU*(i+1)/steps
        var here:=X*sin(t)+UP*cos(t)
        var a:=c+up*(r-width)
        var b:=c+up*r
        var d:=c+here*(r-width)
        var e:=c+here*r
        face(a+f,b+f,e+f,d+f,col,.79)
        face(d-f,e-f,b-f,a-f,col,.78)
        face(b+f,b-f,e-f,e+f,col,.79)
        face(d+f,d-f,a-f,a+f,col,.63)
        up=here

func _sleeve(a:Vector3,b:Vector3,r:float,paint:Color,sides:int=8) -> void:
    var axis:=(b-a).normalized()
    rod(a,b,r,paint,sides,-1.,false)
    for pos in [a.lerp(b,.088),a.lerp(b,.912)]:
        rod(pos-axis*r*.27,pos+axis*r*.27,r*1.21,INK,sides)
        if detail: rod(pos-axis*r*.12,pos+axis*r*.12,r*1.26,FRESH,sides,-1.,false)

func _headframe() -> void:
    var B:=Basis(UP,WHEEL_YAW)
    var u:=B.x
    var f:=B.z
    # Deep axle with two split bearings on opposing triangulated cheeks.
    rod(WHEEL_C-f*1.4,WHEEL_C+f*1.47,.47,CU,12)
    for s:float in [-1.,1.]:
        var foot:=WHEEL_C+f*s*1.15-UP*5.82
        var pivot:=foot+UP*5.82
        for sign:float in [-1.,1.]:
            var a:=foot+u*2.95*sign
            strut(a,pivot,.39,.39,IRIS)
            strut(a+f*.23,pivot+f*.23,.094,.1,CU)
            block(a+UP*.54,Vector3(.78,1.16,.83),RUST,B)
            block(a+UP*1.04,Vector3(.92,.165,.98),CU,B)
            strut(a+UP*1.04,foot+UP*1.04,.26,.23,STEEL)
        block(pivot,Vector3(1.55,1.01,.54),VERDE,B)
        rod(pivot+f*.26,pivot+f*.45,.543,INK,12)
        rod(pivot+f*.42,pivot+f*.53,.378,FRESH,10)
        rod(pivot+f*.5,pivot+f*.635,.211,MINT,8)
    # Feed the pressure chamber from the cistern's existing cut-off pipe.
    var a:=Vector3(-11.93,2.8,-15.15)
    var b:=Vector3(-15.27,2.8,-15.15)
    var elbow:=Vector3(-15.27,4.35,-15.15)
    var bend:=WHEEL_C-f*2.07
    _sleeve(a,b,.302,VERDE)
    _sleeve(b-UP*.26,elbow+UP*.22,.31,OXIDE)
    _sleeve(elbow,bend,.295,CU)
    _sleeve(bend,WHEEL_C-f*1.34,.295,OXIDE)
    # Sloped box launder over the existing ingot conveyor, fed from the high bench.
    var throat:=Vector3(-13.42,3.54,-8.65)
    var crest:=WHEEL_C+f*2.35
    rod(WHEEL_C+f*1.35,crest+f*.12,.467,IRIS,12)
    rod(crest,crest+f*.18,.485,CU,12)
    rod(crest+f*.173,crest+f*.28,.246,MINT,8)
    var dir:=(throat-crest).normalized()
    var cross:=dir.cross(UP).normalized()
    strut(crest,throat,1.16,.84,IRIS)
    for s:float in [-1.,1.]:
        var q:=cross*.53*s
        strut(crest+q,throat+q,.129,.15,CU)
        strut(crest+q+UP*.37,throat+q+UP*.37,.084,.093,EDGE)
        for k in (7 if detail else 4):
            var p:=crest.lerp(throat,(k+.42)/(7. if detail else 4.))+q
            strut(p-UP*.18,p+UP*.41,.103,.119,VERDE)
        var anchor:=throat+X*.83*s
        strut(anchor-UP*2.91,anchor+UP*.23,.184,.174,INK)
        strut(anchor-UP*2.34,throat,.105,.115,CU)
    block(throat,Vector3(2.06,.39,1.72),VERDE)
    block(throat+UP*.19,Vector3(2.14,.084,1.79),EDGE)
    rod(throat-UP*1.42,throat-UP*.12,.391,CU,8,.95)
    rod(throat-UP*1.90,throat-UP*1.38,.412,IRIS,8)
    rod(throat-UP*1.89,throat-UP*1.78,.45,FRESH,8)
    # Guarded rollers and splash slots are lower than the moving copper slabs.
    if detail:
        for i in 10:
            var p:=Vector3(-13.42,.51,-8.98+i*.89)
            rod(p-X*1.03,p+X*1.03,.099,INK,6)
            rod(p+X*.96,p+X*1.05,.082,EDGE,6)
    # The previously isolated teal refinery header returns to the high feed.
    var start:=Vector3(-20.44,2.72,-.49)
    var end:=Vector3(-20.44,2.72,-5.64)
    _sleeve(start,end,.139,OXIDE)
    _sleeve(end,Vector3(-20.44,1.33,-5.64),.134,CU)
    _sleeve(Vector3(-20.44,1.33,-5.64),Vector3(-22.60,1.33,-5.64),.158,VERDE)
    for h:float in [1.71,2.34]:
        for x:float in [-17.79,-15.67]:
            block(Vector3(x,h,-.14),Vector3(.114,.112,.45),OXIDE)
    # A service grate covers the refinery's plain rectangular apron.
    for j in 17:
        var x:float=-20.17+.425*j
        block(Vector3(x,.181,1.021),Vector3(.071,.027,1.76),INK)
        if detail: block(Vector3(x+.093,.184,1.021),Vector3(.037,.036,1.76),CU)
    for z:float in [.18,.87,1.83]:
        block(Vector3(-16.75,.194,z),Vector3(7.04,.052,.082),VERDE)

func _wheel() -> void:
    var n:=28 if detail else 20
    # Staggered buckets, a dark drive band and an open radial spider.
    _rim(Vector3.ZERO,3.57,.22,1.36,IRIS,n)
    for s:float in [-1.,1.]:
        _rim(Z*s*.675,3.72,.26,.154,FRESH,n)
    _rim(Z*.739,3.02,.16,.13,MINT,n)
    _rim(Z*.798,1.32,.19,.15,CU,n)
    rod(-Z*.76,Z*.82,.91,OXIDE,14)
    for i in (16 if detail else 12):
        var t:=TAU*i/(16. if detail else 12.)
        var r:=UP*cos(t)+X*sin(t)
        var tangent:=X*cos(t)-UP*sin(t)
        var joint0:=r*3.52+Z*.731
        block(r*3.71+tangent*.071,Vector3(.217,.561,1.31),OXIDE if i%2 else VERDE,Basis(Z,-t-.34))
        strut(Z*.65+r*.73,Z*.65+r*3.48,.142,.162,CU if i%2 else EDGE)
        if i%2==0:
            strut(r*1.31+Z*.63,r*3.03+tangent*1.18+Z*.63,.114,.152,OXIDE)
            rod(joint0,joint0+Z*.171,.115,PALE,6)
            if detail:
                strut(-Z*.59+r*.81,-Z*.59+r*3.43,.156,.184,FRESH)

func _needle() -> void:
    var tip:=UP*.335
    var e:=X*.028
    face(-e-UP*.099,-X*.012+tip,X*.012+tip,e-UP*.099,COAL)
    rod(-Z*.01,Z*.028,.062,INK,8)
    rod(Z*.022,Z*.034,.036,BURNT,6)

func _dial(c:Vector3,id:int) -> void:
    var paint:=OXIDE if id==0 else (BURNT if id==1 else VERDE)
    var n:=20 if detail else 14
    rod(c-Z*.29,c+Z*.019,.57,IRIS,n)
    rod(c-Z*.01,c+Z*.108,.521,FRESH,n,.49)
    rod(c+Z*.096,c+Z*.138,.465,INK,n)
    rod(c+Z*.128,c+Z*.142,.426,PALE,n)
    for i in 13:
        var t:=lerpf(-2.12,2.12,float(i)/12.)
        var radial:=X*sin(t)+UP*cos(t)
        var at:=c+Z*.151
        strut(at+radial*(.295 if i%3==0 else .345),at+radial*.397,.019 if i%3 else .028,.009,
            BURNT if i>=10 else (IRIS if i>=4 else COAL))
    # One, two or three raised tablet marks identify the circuits without colour.
    for i in id+1:
        block(c+Z*.152-UP*.231+X*(i-id*.5)*.084,Vector3(.053,.081,.013),paint)
    for s:float in [-1.,1.]:
        var v:=c+X*.584*s-Z*.205
        block(v,Vector3(.184,.193,.19),paint)
        rod(v+Z*.081,v+Z*.141,.069,EDGE,6)
    var q:=c-UP*2.51
    block(q+UP*.064+Z*.76,Vector3(1.47,.112,1.05),IRIS)
    block(q+UP*.128+Z*.76,Vector3(1.28,.021,.87),paint)
    for s:float in [-1.,1.]:
        block(q+UP*.141+Z*.76+X*.621*s,Vector3(.042,.014,.85),EDGE)
    for j in 5:
        block(q+Vector3((j-2.)*.233,.124,1.194),Vector3(.128,.022,.103),PALE,Basis(UP,.39))
    # Visible supply line and a recessed, discoloured drain below the control.
    _sleeve(q+UP*.11+Z*.061,c-UP*.479+Z*.061,.131,paint)
    var v:=q+UP*.341+Z*.28
    rod(v-Z*.38,v+Z*.12,.146,CU,8)
    if detail:
        rod(v+Z*.064,v+Z*.119,.195,INK,8)
        rod(v+Z*.11,v+Z*.226,.148,VERDE,8)
        for k in 4:
            block(c+Vector3((k-1.5)*.13,-1.23,-.025),Vector3(.07,.075,.22),paint if k%2 else FRESH)

func _panels() -> void:
    for i in DIALS.size(): _dial(DIALS[i],i)
    for j in 2:
        var p:=Vector3(-10.5,0,-6.82) if j==0 else Vector3(13.55,0,-4.97)
        var w:=1.798 if j==0 else .913
        var mid:=p+UP*1.59
        block(mid-Z*.118,Vector3(w*2.0,2.93,.115),IRIS)
        var planks:=9 if j==0 else 5
        for i in planks:
            var x:float=(float(i)+.5)*2.*w/planks-w
            block(mid+X*x-Z*.046,Vector3(2.*w/planks-.04,2.8,.047),VERDE if i%3 else STEEL)
        for s:float in [-1.,1.]:
            var pier:=p+X*s*w
            block(pier+UP*1.6,Vector3(.14,3.2,.223),COAL)
            block(pier+UP*.204,Vector3(.306,.433,.447),CU)
            for y:float in [.398,1.65,2.93]:
                var v:=pier+UP*y
                block(v,Vector3(.23,.182,.266),OXIDE)
                rod(v+Z*.122,v+Z*.166,.048,EDGE,6)
            strut(pier+UP*2.61,pier+UP*3.19+Z*.595,.069,.083,FRESH)
        for h:float in [.39,1.75,3.07]:
            block(p+UP*h+Z*.05,Vector3(2*w+.2,.097,.117),CU if h>1.76 else INK)
        block(p+UP*3.21+Z*.161,Vector3(w*2+.48,.131,1.06),OXIDE,Basis(X,.065))
        block(p+UP*3.201+Z*.688,Vector3(w*2+.48,.105,.07),CU)
        if detail:
            for i in planks:
                var x:float=(float(i)+.5)*2.*w/planks-w
                block(p+UP*3.283+Z*.161+X*x,Vector3(.061,.039,1.07),CU,Basis(X,.065))
        # Shoulder-flanged distribution manifold with two bends and graded insulation.
        var bore:=p+UP*1.12-Z*.36
        _sleeve(bore-X*w,bore+X*w,.176,OXIDE)
        for s:float in [-1.,1.]:
            var elbow:=bore+X*w*s
            rod(elbow-UP*.22,elbow+UP*.192,.206,CU,8)
            _sleeve(elbow,elbow-UP*1.16,.155,VERDE)
    # Gauge at the east leg is below the ore conveyor, never across its cable.
    var anchor:=Vector3(-12.28,3.13,-6.92)
    _sleeve(anchor,Vector3(-13.42,3.31,-8.65),.14,VERDE)
    var knee:=Vector3(14.46,3.24,-5.24)
    _sleeve(knee,Vector3(17.39,3.24,-5.22),.143,CU)
    # The terminals are linked by a flush ground bus under the transversal roadway.
    for s:float in [-1.,1.]:
        var p:=Vector3(s*1.13,.027,-5.065)
        var q:=Vector3(-8.66,.027,-6.83) if s<0. else Vector3(12.6,.027,-4.87)
        var half:=Vector3(s*5.45,.027,-5.066)
        for segment in [[p,half],[half,q]]:
            var a:Vector3=segment[0]
            var b:Vector3=segment[1]
            var d:=(b-a).normalized()
            var r:=d.cross(UP)
            var deck:=Basis(-r,UP,d)
            var len:=b.distance_to(a)
            block((a+b)*.5,Vector3(.32,.048,len+.035),IRIS,deck)
            for sign:float in [-1.,1.]:
                block((a+b)*.5+UP*.03+r*.132*sign,Vector3(.033,.016,len),CU,deck)
            for k in ceili(len/.94):
                var center:=a+d*(.299+.94*k)+UP*.044
                if a.distance_to(center)>len-.14: continue
                block(center,Vector3(.227,.017,.089),VERDE,deck)
                block(center+d*.126,Vector3(.127,.017,.069),EDGE,deck)

func _tipple() -> void:
    # The high transfer line runs from a rock adit to the ore cart. Its lower
    # gallery stays behind the original moving skip (z <= -3.27 at x >= 18).
    var head:=Vector3(20.31,7.63,-6.38)
    var lower:=Vector3(19.04,3.81,-3.19)
    var upper:=Vector3(27.4,11.27,-12.52)
    for pair in [[head,upper,8],[lower,head,4]]:
        var a:Vector3=pair[0]
        var b:Vector3=pair[1]
        var segments:int=pair[2]
        var axis:=(b-a).normalized()
        var cross:=axis.cross(UP).normalized()
        var up:=cross.cross(axis)
        var length:=a.distance_to(b)
        block(a.lerp(b,.5),Vector3(1.28,.31,length+.14),STEEL,Basis(cross,up,-axis))
        for s:float in [-1.,1.]:
            var out:=cross*s*.68
            strut(a+out+UP*.097,b+out+UP*.097,.162,.183,CU)
            strut(a+out-UP*.71,b+out-UP*.71,.15,.152,VERDE)
            strut(a+out+UP*.74,b+out+UP*.74,.067,.067,EDGE)
            for i in segments:
                var v:=a.lerp(b,float(i)/segments)+out
                var w:=a.lerp(b,float(i+1)/segments)+out
                strut(v-UP*.65,w+UP*.106,.095,.105,OXIDE)
                if i%2==0 or detail: strut(v-UP*.69,v+UP*.766,.075,.083,INK)
        for i in segments:
            var p:=a.lerp(b,(i+.29)/segments)+UP*.155
            block(p,Vector3(1.27,.15,.113),IRIS,Basis(cross,up,-axis))
            if detail or i%2:
                var nugget:=p+UP*.12+cross*(.171 if i%2 else -.171)
                _shard(nugget,.398 if i%3 else .324,OXIDE if i%3 else RUST,i%2)
    for s:float in [-1.,1.]:
        for t:float in [-1.,1.]:
            var v:=head+Vector3(s*1.15,-7.77,t*1.11)
            var top:=head+Vector3(s*.96,.61,t*.83)
            strut(v,top,.33,.31,IRIS)
            block(v+UP*1.81,Vector3(.54,.42,.49),CU)
            block(top,Vector3(.44,.22,.46),CU)
        var near:=head+Vector3(s*1.01,0,1.003)
        strut(near-UP*3.1,near-X*2.02*s-UP*.58,.141,.182,CU)
        strut(near-UP*3.21,near-UP*.37,.12,.143,VERDE)
    # Operator's oriel, split hopper and inspection balcony.
    var cabin:=head+Vector3(0,1.347,0)
    block(cabin,Vector3(2.42,1.81,2.11),IRIS)
    block(cabin-UP*.74,Vector3(2.94,.26,2.72),VERDE)
    block(cabin+UP*.95,Vector3(3.05,.23,2.61),FRESH)
    block(cabin+UP*1.10,Vector3(3.22,.19,2.76),INK)
    for i in 4:
        block(cabin+Vector3((i-1.5)*.56,.21,1.108),Vector3(.064,1.06,.107),CU)
    for s:float in [-1.,1.]:
        var lower_post:=Vector3(19.04+s*.858,0,-3.19)
        block(lower_post+UP*1.85,Vector3(.212,3.8,.201),IRIS)
        strut(lower_post+UP*.77,lower_post+UP*3.73-Z*1.14,.161,.168,CU)
        strut(lower_post+UP*3.79,Vector3(20.24,3.41,-1.67),.123,.141,VERDE)
    block(lower,Vector3(2.04,.38,1.87),OXIDE)
    rod(lower-UP*1.38,lower-UP*.138,.421,FRESH,8,1.103)
    rod(lower-UP*1.57,lower-UP*1.33,.463,INK,8)
    _sleeve(Vector3(17.39,3.24,-5.22),Vector3(18.9,3.28,-4.65),.146,OXIDE)
    # The patinated return main used to project from the cliffs unsupported.
    for s:float in [-1.,1.]:
        for z:float in ([4.09,1.08,-1.94,-4.96] if s<0. else [3.91,.73,-1.89]):
            var v:=Vector3(22.60*s,0,z)
            block(v+UP*.167,Vector3(.65,.35,.594),RUST)
            block(v+UP*.725,Vector3(.235,1.219,.243),IRIS)
            block(v+UP*1.117,Vector3(.76,.136,.328),CU)
            rod(v+UP*1.33-Z*.071,v+UP*1.33+Z*.071,.209,OXIDE,8)
            strut(v+UP*.43,v+UP*1.07-X*.36*s,.089,.092,VERDE)
            if detail:
                rod(v+UP*1.31-X*.188*s,v+UP*1.31-X*.233*s,.062,FRESH,6)
        var down:=Vector3(s*22.6,1.33,4.42)
        rod(down-UP*1.35,down+UP*.159,.178,VERDE,8)
        rod(down-UP*1.31,down-UP*.97,.273,CU,8)

# Rear stock saddle against the cliff. The cylinder at (12.99,2.38,-32.84)
# was partly outside the perimeter. The projecting rails are carried by the
# bedrock instead of dropping a new blocking box or wall into the player zone.
func _north() -> void:
    var tank:=Vector3(12.99,2.38,-32.84)
    var rail:=Vector3(12.99,1.58,-31.85)
    block(rail,Vector3(5.3,.28,3.54),IRIS)
    block(rail+Z*1.76,Vector3(5.4,.136,.117),CU)
    for s:float in [-1.,1.]:
        var v:=rail+X*2.35*s+Z*1.56
        block(v-UP*.798,Vector3(.34,1.62,.39),STEEL)
        block(v-UP*1.37,Vector3(.66,.53,.78),RUST)
        strut(v-UP*1.26,v-X*s*1.28-UP*.07,.16,.17,OXIDE)
        strut(v,v+UP*1.45,.124,.13,CU)
        for k in 6:
            var x:=Vector3(s*(.19+k*.38),0,1.824)
            block(rail+x,Vector3(.168,.126,.041),PALE if k%2 else IRIS,Basis(Z,.47))
        var sleeve:=tank+X*s*2.19
        rod(sleeve-X*.13,sleeve+X*.13,.346,CU,10)
        _sleeve(sleeve,sleeve+Z*2.37,.158,OXIDE)
        _sleeve(sleeve+Z*2.37,sleeve+Z*2.37-UP*2.5,.161,VERDE)
    var cabin:=Vector3(16.34,0,-28.27)
    for s:float in [-1.,1.]:
        var post:=cabin+X*s*1.01
        block(post+UP*1.79,Vector3(.19,3.67,.24),IRIS)
        block(post+UP*.28,Vector3(.38,.56,.49),CU)
        strut(post+UP*1.97,post+UP*2.71-X*s*.62,.092,.146,OXIDE)
    block(cabin+UP*3.59,Vector3(2.44,.224,1.26),VERDE)
    block(cabin+UP*3.41,Vector3(2.19,.166,1.14),FRESH)
    # A rusted louvred back to the old sign: no duplicate wayfinding text.
    for i in 4:
        var q:=Vector3(12.99,0,-26.57)+X*.99*(i-1.5)
        block(q+UP*.52,Vector3(.87,.111,.959),VERDE)
        block(q+UP*.592,Vector3(.81,.057,.917),CU if i%2 else OXIDE)
        for s:float in [-1.,1.]:
            block(q+Vector3(s*.341,.324,.522),Vector3(.066,.52,.064),INK)
    for s:float in [-1.,1.]:
        var v:=Vector3(12.99+s*1.26,.865,-27.14)
        block(v,Vector3(.125,1.41,.138),CU)
        strut(v+UP*.46,v-UP*.65+Z*.59,.1,.11,VERDE)
    var gantry:=Vector3(12.99,1.52,-27.15)
    block(gantry,Vector3(3.43,.144,.49),OXIDE)
    for i in 6: block(gantry+Vector3(0,-.224-i*.098,-.06),Vector3(2.76,.051,.072),STEEL)
    # Tilted seam shutters and furnace tie-rods, with shallow mouldings around
    # the existing vents. The central plate covers no trigger or moving piece.
    var lock:=Vector3(0,1.86,-19.705)
    block(lock-UP*1.554,Vector3(3.85,.27,.11),IRIS)
    block(lock+UP*1.657,Vector3(3.8,.26,.12),OXIDE)
    for s:float in [-1.,1.]:
        var rib:=lock+X*s*1.735
        block(rib,Vector3(.132,3.19,.119),CU)
        strut(rib-UP*1.44+Z*.056,lock+Z*.056,.164,.149,VERDE)
        strut(rib+UP*1.47+Z*.056,lock+Z*.056,.162,.148,VERDE)
        for y:float in [-1.531,0.,1.606]:
            var a:=rib+UP*y
            block(a,Vector3(.38,.31,.215),INK)
            rod(a+Z*.1,a+Z*.174,.083,EDGE,6)
        var vent:=Vector3(s*4.29,1.92,-17.895)
        for t:float in [-1.,1.]:
            block(vent+X*t*1.241,Vector3(.146,2.38,.118),OXIDE)
            block(vent+UP*t*1.178,Vector3(2.66,.154,.157),CU)
            for k in 3:
                var b:=vent+X*(k-1)*.84+UP*t*1.178
                rod(b+Z*.054,b+Z*.144,.073,INK,6)
        var edge:=vent+UP*2.015
        block(edge,Vector3(3.68,.189,.91),IRIS)
        for k in 4:
            var a:=edge+X*(k-1.5)*1.13+Z*.394
            block(a+UP*.346,Vector3(.066,.816,.063),CU)
        for t:float in [.334,.72]:
            block(edge+UP*t+Z*.411,Vector3(3.53,.071,.061),OXIDE if t<.51 else EDGE)
    # Disc-shaped slide block and lift guides on the loading lock.
    rod(lock+Z*.06,lock+Z*.19,.641,IRIS,12)
    rod(lock+Z*.16,lock+Z*.22,.527,CU,12)
    rod(lock+Z*.205,lock+Z*.251,.42,STEEL,12)
    for s:float in [-1.,1.]:
        block(lock+Vector3(s*.19,.014,.283),Vector3(.162,.583,.092),OXIDE,Basis(Z,-s*.55))
    # Articulated slag interceptor, folded over the original flume. No geometry
    # crosses its walkable west edge x=7.13 at player height.
    var pivot:=Vector3(8.56,1.72,-15.27)
    for s:float in [-1.,1.]:
        var base:=pivot+X*s*1.292-UP*1.28
        block(base+UP*.738,Vector3(.203,1.544,.43),IRIS)
        block(base+UP*.232,Vector3(.34,.411,.682),CU)
        var lug:=base+UP*1.266
        var nose:=lug+Z*1.13-UP*.63
        var lift:=lug-Z*1.41-UP*.93
        strut(lug,nose,.174,.186,FRESH)
        strut(lift,lug,.156,.159,VERDE)
        rod(lug-X*.17,lug+X*.175,.242,CU,10)
        rod(lug+X*s*.17,lug+X*s*.271,.134,STEEL,8)
        strut(nose,lift,.078,.099,INK)
        rod(base+Z*1.08+UP*.115,nose,.096,OXIDE,6)
    rod(pivot-X*1.37,pivot+X*1.37,.118,IRIS,8)
    block(pivot+Z*1.13-UP*.63,Vector3(2.43,.184,.205),CU)
    for k in 7:
        var hang:=pivot+Z*1.13-UP*.737+X*.309*(k-3)
        block(hang-UP*.142,Vector3(.21,.341,.157),RUST if k%2 else IRIS)
    # Basin intake seal and elevated pipe run from the western drive.
    var tap:=Vector3(-7.32,1.227,-15.15)
    rod(tap-UP*.086,tap+UP*.09,.362,CU,12)
    rod(tap-UP*.153,tap-UP*.076,.308,STEEL,12)
    rod(tap-UP*.173,tap-UP*.147,.282,MINT,12)
    for k in 6:
        var v:=Vector3(-11.56+k*.734,2.8,-15.15)
        rod(v-X*.054,v+X*.054,.337,CU,10)
        if detail: rod(v+Z*.303,v+Z*.39,.062,INK,6)

func _entry() -> void:
    # Rolled copper coping, pin plates and an open-beaked truss above the name.
    var apex:=Vector3(0,6.12,-1.62)
    for s:float in [-1.,1.]:
        var end:=Vector3(s*4.634,5.46,-1.62)
        var slope:=Basis(Z,-s*.141)
        var mid:=apex.lerp(end,.5)
        block(mid,Vector3(4.72,.123,2.272),IRIS,slope)
        block(mid+Z*1.145,Vector3(4.72,.163,.093),FRESH,slope)
        for i in 6:
            var v:=apex.lerp(end,i/6.)
            block(v+UP*.08,Vector3(.074,.093,2.296),OXIDE,slope)
            if i<4:
                var foot:=Vector3(v.x,5.267,-.67)
                strut(foot,v+Z*.946,.097,.097,VERDE)
        var over:=end+Z*.993
        strut(over,Vector3(s*3.68,4.76,-.859),.136,.14,CU)
        var pole:=Vector3(s*3.663,.241,-.936)
        block(pole+UP*.98,Vector3(.544,1.474,.136),VERDE)
        block(pole+UP*.96+Z*.088,Vector3(.41,1.25,.071),IRIS)
        for i in 3:
            var v:=pole+UP*(.661+.358*i)+Z*.153
            for sign:float in [-1.,1.]:
                strut(v+X*sign*.147,v+UP*.112,.047,.044,FRESH)
        # Shaped brick surrounds to frame the reverse portal from the track.
        var portal:=Vector3(s*1.877,0,12.58)
        block(portal+UP*1.66,Vector3(.49,3.4,.684),IRIS)
        for y:float in [.294,.895,2.274,3.11]:
            block(portal+UP*y,Vector3(.61,.163,.743),CU)
        strut(portal+UP*2.216,Vector3(.846*s,3.54,12.58),.226,.34,VERDE)
        strut(portal+UP*2.816,Vector3(3.66*s,1.24,13.07),.222,.214,CU)
        var roof:=Vector3(0,3.795,12.58)
        block(roof+X*s*1.165-UP*.174,Vector3(2.456,.251,1.037),OXIDE,Basis(Z,-s*.151))
        block(roof+X*s*1.165-UP*.174-Z*.493,Vector3(2.464,.122,.133),EDGE,Basis(Z,-s*.151))
        for t:float in [-1.,1.]:
            block(portal+X*t*.18+UP*1.781-Z*.36,Vector3(.061,2.62,.07),OXIDE)
        # Service plates follow the existing east-west path; the closer joints
        # are ridged and bolted. Black metal remains visible between scuffs.
        for i in 12:
            var p:=Vector3(s*(3.25+1.72*i),.044,5.19)
            for t:float in [-1.,1.]:
                block(p+X*t*.701,Vector3(.041,.032,.981),VERDE)
                if i%3==0 or detail: block(p+X*t*.588-Z*.371,Vector3(.075,.034,.071),EDGE)
            block(p-Z*.477,Vector3(1.43,.022,.05),CU)
            if i%3==1:
                for j in 3:
                    block(p+X*(j-1)*.206,Vector3(.115,.023,.55),OXIDE,Basis(UP,s*.42))
    # Copper roof ridge with a cast faceted maker's seal.
    block(apex+UP*.046,Vector3(.196,.16,2.41),CU)
    var crest:=Vector3(0,5.663,-.539)
    rod(crest-Z*.165,crest+Z*.04,.302,CU,8)
    rod(crest+Z*.031,crest+Z*.094,.237,IRIS,8)
    # Add a transom and broad corner staves to the existing depot cold store.
    var depot:=Vector3(8.31,0,3.353)
    for s:float in [-1.,1.]:
        var v:=depot+X*s*2.396
        block(v+UP*1.349,Vector3(.174,2.321,.209),OXIDE)
        block(v+UP*.371,Vector3(.295,.414,.304),IRIS)
        strut(v+UP*1.94,v-X*s*.565+UP*2.57,.1,.138,CU)
        for h:float in [.786,2.094]:
            block(v+UP*h,Vector3(.259,.162,.257),CU)
        var p:=depot+X*s*1.478
        block(p+UP*2.121,Vector3(1.12,.128,.344),IRIS)
        block(p+UP*.845,Vector3(1.116,.081,.294),CU)
    block(depot+UP*2.67,Vector3(3.55,.128,.389),VERDE)
    block(depot+UP*2.744,Vector3(3.56,.047,.411),EDGE)
    # Empty back of the original node sign gets a route diagram rather than
    # another billboard. Three engraved destinations run from left to right.
    var board:=Vector3(2.22,1.32,9.188)
    block(board,Vector3(1.235,.532,.035),IRIS)
    for k in 3:
        var p:=board+X*(k-1)*.38-Z*.028
        rod(p,p-Z*.018,.094,CU if k==1 else VERDE,8)
        if k<2: block(p+X*.19,Vector3(.21,.028,.021),EDGE)
        for j in k+1: block(p-Z*.033+X*.047*(j-.5*k),Vector3(.026,.085,.014),PALE)

func _enamel() -> void:
    var amber:=Color("ffb365")
    var cream:=Color("ffe8b1")
    for p:Vector3 in DIALS:
        block(p+UP*.593+Z*.374,Vector3(.752,.049,.097),cream)
        # Glazed highlight/sectors, separated from the dial needle by 25 mm.
        for i in 12:
            var a:=lerpf(-2.145,2.145,float(i)/12.)
            var b:=lerpf(-2.145,2.145,float(i+1)/12.)
            var base:=p+Z*.145
            var da:=X*sin(a)+UP*cos(a)
            var db:=X*sin(b)+UP*cos(b)
            face(base+da*.384,base+da*.41,base+db*.41,base+db*.384,
                Color("bc5337") if i>=9 else (Color("55c3b4") if i>=4 else amber))
    for s:float in [-1.,1.]:
        block(Vector3(s*1.88,1.668,12.218),Vector3(.112,1.065,.047),WATER)
        block(Vector3(s*3.663,2.47,-.814),Vector3(.56,.071,.103),amber)
        block(Vector3(s*4.29,3.834,-17.415),Vector3(2.873,.056,.067),amber)
        block(Vector3(20.31+s*1.228,9.16,-6.38),Vector3(.072,.713,1.69),amber)
        block(Vector3(8.31+s*1.478,2.032,3.476),Vector3(.935,.045,.086),cream)
    block(Vector3(20.31,9.164,-5.308),Vector3(2.139,.717,.061),cream)
    block(Vector3(16.34,3.293,-27.974),Vector3(1.456,.128,.146),amber)
    block(Vector3(-13.42,1.611,-8.65),Vector3(.572,.099,.612),amber)
    block(Vector3(0,5.662,-.434),Vector3(.216,.216,.047),amber,Basis(Z,.785))
