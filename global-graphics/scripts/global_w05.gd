extends RefCounted

# Медная Пустошь / the ore ropeway. Coordinates are those of CopperWastelandAtlas
# in world 6. No interaction, physics, progression or random-state changes.
const TEXTURE_ROOT := "res://portal_surfaces/textures/field_finish/"
const INK := Color("282933")
const STEEL := Color("4a4b52")
const DARK := Color("472e2c")
const RUST := Color("975034")
const CU := Color("ce7950")
const EDGE := Color("ffbe77")
const VERDE := Color("257371")
const SEA := Color("52a598")
const CREAM := Color("ffdfaa")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const SKIP_A := Vector3(17.86, 5.68, -1.67)
const SKIP_B := Vector3(.32, 10.83, -19.35)
const STONE := """
shader_type spatial;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
uniform sampler2D bed : filter_linear_mipmap,repeat_enable;
uniform bool floor_mode=false;
varying vec3 wp;
varying vec3 wn;
void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=abs(wn);
    vec2 p=n.y>max(n.x,n.z)?wp.xz:(n.x>n.z?wp.zy:wp.xy);
    float dirt=texture(grit,p*.153).r;
    float fine=texture(grit,p*1.23).r;
    if(floor_mode) {
        vec2 along=vec2(dot(p,vec2(.81,.59)),dot(p,vec2(-.59,.81)));
        float dune=texture(bed,along*vec2(.127,.18)+vec2(.035*dirt,.075*dirt)).r;
        float dust=smoothstep(.73,1.02,dirt*.79+dune*.21);
        vec3 clay=mix(vec3(.554,.297,.183),vec3(.788,.487,.324),dust);
        // Accumulated dark gravel, the groove under each rail and sloping shoulders.
        float ax=abs(p.x);
        float ballast=(1.-smoothstep(.88,1.42,ax+(dirt-.86)*.80+(fine-.85)*.41))
            *smoothstep(-29.6,-28.3,p.y);
        float worn=1.-smoothstep(.04,.31,abs(ax-.87));
        float soot=1.-smoothstep(0.,2.8,abs(p.y+19.2));
        float drive=(1.-smoothstep(.05,.21,abs(ax-1.54-.09*sin(p.y*.51))));
        float gravel=texture(grit,p*vec2(2.4,2.1)).r;
        vec3 fill=mix(vec3(.28,.183,.141),vec3(.53,.386,.301),smoothstep(.76,1.00,gravel));
        float transverse=1.-smoothstep(.48,1.02,abs(p.y-5.22));
        clay*=1.+.435*(fine-.86)+.175*(dune-.88)-.094*drive-.15*soot-.084*transverse;
        ALBEDO=mix(clay,fill*(1.-worn*.40),ballast*.93);
    } else {
        float across=wp.x*.44+wp.z*.22;
        float fold=wp.y*.405+across*.065+.11*dirt+.023*fine;
        float silt=texture(bed,vec2(across*.29,fold)).r;
        float fleck=texture(grit,p*vec2(.44,.114)).r;
        float seam=1.-smoothstep(.785,.859,silt);
        float broken=smoothstep(.86,.95,fleck)*smoothstep(.87,.971,silt);
        float crack=1.-smoothstep(.762,.827,fleck);
        ALBEDO=COLOR.rgb*(1.+.57*(fine-.87)+.72*(dirt-.87)+.99*(silt-.87)-seam*.13-crack*.21)
            +vec3(.116,.072,.036)*broken;
    }
    ROUGHNESS=.89;
    SPECULAR=.21;
}
"""
const METAL := """
shader_type spatial;
uniform sampler2D brushed : filter_linear_mipmap,repeat_enable;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=abs(wn);
    vec2 p=n.y>max(n.x,n.z)?wp.xz:(n.x>n.z?wp.zy:wp.xy);
    float scuff=texture(brushed,p*vec2(.78,1.67)).r;
    float streak=texture(grit,p*vec2(1.28,.46)).r;
    float ox=texture(grit,p*vec2(.30,.24)+vec2(.31,.1)).r;
    float oxide=1.-smoothstep(.789,.874,.42*streak+.58*ox);
    float green=smoothstep(.07,.22,COLOR.g-COLOR.r);
    float copper=smoothstep(.09,.27,COLOR.r-COLOR.b);
    vec3 patina=mix(vec3(.23,.17,.15),vec3(.30,.56,.47),copper);
    patina=mix(patina,vec3(.60,.34,.19),green);
    float dust=1.-smoothstep(-.05,.56,wp.y);
    vec3 metal=COLOR.rgb*(1.+.72*(streak-.88)+.82*(scuff-.90));
    metal=mix(metal,patina,oxide*.51);
    ALBEDO=mix(metal,vec3(.36,.20,.13),dust*.31);
    METALLIC=.28+.13*copper-.15*oxide;
    ROUGHNESS=.49+oxide*.30+.12*(1.-scuff);
    SPECULAR=.35;
}
"""
const MELT := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D slag : filter_linear_mipmap,repeat_enable;
void fragment(){
    vec2 p=UV*vec2(1.17,2.4);
    float t=TIME*.157;
    vec2 drag=vec2(.08*sin(4.2*p.y-t*2.),t);
    vec2 current=texture(slag,p*.37-drag).rg-.86;
    float flow=texture(slag,p*.71-drag+current*.86).r;
    float fleck=texture(slag,p*2.7-drag*2.2+current*.37).r;
    float edge=abs(UV.x-.5)*2.;
    float hot=flow*.75+fleck*.25-.142*edge*edge;
    vec3 lava=mix(vec3(.196,.079,.062),vec3(.91,.219,.054),smoothstep(.745,.853,hot));
    ALBEDO=mix(lava,vec3(1.,.865,.352),smoothstep(.843,.973,hot));
}
"""

# Only cache immutable meshes/materials, never scene or gameplay nodes.
static var prepared:Dictionary={}
static var finishes:Dictionary={}
var glass: ShaderMaterial
var stone: ShaderMaterial
var iron: ShaderMaterial
var detail := true
var layer: Node3D
var batch: SurfaceTool
var random := RandomNumberGenerator.new()
var metrics := {"replaced_meshes":0,"static_batches":0,"static_parts":0,"add_meshes":0,"add_triangles":0}
var count := 0

static func decorate(parent: Node3D, quality: int) -> void:
    if not parent or parent.has_node("CopperWorks"): return
    var self_builder = new()
    self_builder.install(parent, quality)

func install(parent: Node3D, quality: int) -> void:
    detail = quality > 0
    random.seed = 672314
    layer=Node3D.new()
    layer.name="CopperWorks"
    parent.add_child(layer)
    var atlas:=parent.get_parent().find_child("CopperWastelandAtlas",true,false) as Node3D
    iron = material(METAL,{"brushed":"metal","grit":"stone"})
    stone = material(STONE,{"grit":"stone","bed":"clay"})
    if atlas:
        refinish(atlas)
        # Only relocate the two original placards obscured at spawn. Their
        # interaction targets, text updates and owner transforms do not move.
        for body in parent.get_parent().find_children("*","StaticBody3D",true,false):
            var action:=str(body.get_meta("use",""))
            if action not in ["exp_node:1","exp_vault"]: continue
            for sign in body.get_parent().get_children():
                if not sign is Label3D: continue
                if action=="exp_node:1": sign.position.x=-.96
                else: sign.position.y=2.76
    if not prepared.has(detail):
        var meshes:=[]
        for method in [canyon,railbed,gate,furnace,ore_lift,dressing,skip,bucket,ore_load]:
            begin()
            method.call()
            meshes.push_back([batch.commit(),count])
        prepared[detail]=meshes
    var names:=["FlutedSandstone","BallastShoulders","GantryAndTrack","BellFurnace",
        "AerialFreight","YardFittings","SuspendedOreSkip","TiltingLadle","SkipLoad"]
    var nodes:Array[MeshInstance3D]=[]
    for i in names.size():
        var info:Array=prepared[detail][i]
        nodes.append(flush(names[i],stone if i<2 or i==8 else iron,info[0],info[1]))
    var car:=nodes[6]
    var pan:=nodes[7]
    var ore:=nodes[8]
    pan.reparent(car,false)
    pan.position=-UP*.778
    ore.reparent(pan,false)
    car.rotation.y=atan2(SKIP_A.x-SKIP_B.x,SKIP_A.z-SKIP_B.z)
    car.position=SKIP_A.lerp(SKIP_B,.29)
    if detail and car.is_inside_tree():
        var moving:=car.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        moving.tween_property(car,"position",SKIP_A.lerp(SKIP_B,.969),11.2)
        moving.tween_property(pan,"rotation:x",-1.96,.68)
        moving.tween_property(ore,"scale",Vector3(.62,.016,.62),.22)
        moving.tween_callback(ore.hide)
        moving.tween_property(pan,"rotation:x",0.,.77)
        moving.tween_property(car,"position",SKIP_A.lerp(SKIP_B,.083),12.8)
        moving.tween_interval(.42)
        moving.tween_callback(ore.show)
        moving.tween_property(ore,"scale",Vector3.ONE,.55)
    layer.set_meta("metrics",metrics)

func material(code:String, sources:Dictionary) -> ShaderMaterial:
    if finishes.has(code): return finishes[code]
    var mat:=ShaderMaterial.new()
    var sh:=Shader.new()
    sh.code=code
    mat.shader=sh
    for name in sources:
        mat.set_shader_parameter(name,load(TEXTURE_ROOT+str(sources[name])+"_tone.png"))
    finishes[code]=mat
    return mat

# Collapse only immutable style-2 metal into local spatial batches, keeping the
# exact mesh, transform, colour and shadow policy. Every moving part is excluded.
func refinish(atlas:Node3D) -> void:
    var inv:=layer.global_transform.affine_inverse()
    for zone in atlas.get_children():
        if not zone is Node3D: continue
        if zone.name==&"BadlandsFloor" or zone.name==&"FoundrySlagRun":
            for obj in zone.get_children():
                if obj is MeshInstance3D and obj.mesh is PlaneMesh:
                    if zone.name==&"BadlandsFloor":
                        var mat:=stone.duplicate() as ShaderMaterial
                        mat.set_shader_parameter("floor_mode",true)
                        obj.material_override=mat
                    else:
                        glass=material(MELT,{"slag":"stone"})
                        obj.material_override=glass
        if zone.name in [&"BadlandsFloor",&"CopperCanyon"]: continue
        if zone.name==&"CoolingCistern": clear_sightline(zone)
        var buckets:={}
        for obj in zone.find_children("*","GeometryInstance3D",true,false):
            if not (obj is MeshInstance3D or obj is MultiMeshInstance3D): continue
            if not obj.visible or obj.get_parent().has_meta("offset") or obj.get_parent().name==&"DriveWheelFront": continue
            var mat:=obj.material_override as ShaderMaterial
            if not mat or not mat.shader or not mat.shader.code.contains("uniform int style;"): continue
            if mat.get_shader_parameter("style")!=2: continue
            var shade:Color=mat.get_shader_parameter("tone")
            var mm:MultiMesh=obj.multimesh if obj is MultiMeshInstance3D else null
            var source:Mesh=mm.mesh if mm else obj.mesh
            if not (source is BoxMesh or source is CylinderMesh or source is SphereMesh): continue
            if mm and (mm.use_custom_data or mm.use_colors or mm.visible_instance_count>=0): continue
            var key:=str(source.get_instance_id())+":"+str(obj.cast_shadow)
            if not buckets.has(key):
                buckets[key]={"mesh":source,"cast":obj.cast_shadow,"tr":[],"paint":[],"objects":[]}
            var data:Dictionary=buckets[key]
            data.objects.push_back(obj)
            var transform:Transform3D=inv*obj.global_transform
            for i in (mm.instance_count if mm else 1):
                var t:Transform3D=transform*mm.get_instance_transform(i) if mm else transform
                data.tr.push_back(t)
                data.paint.push_back(shade)
        for data in buckets.values():
            var mult:=MultiMesh.new()
            mult.transform_format=MultiMesh.TRANSFORM_3D
            mult.use_colors=true
            mult.mesh=data.mesh
            mult.instance_count=data.tr.size()
            for i in mult.instance_count:
                mult.set_instance_transform(i,data.tr[i])
                mult.set_instance_color(i,data.paint[i])
            var inst:=MultiMeshInstance3D.new()
            inst.multimesh=mult
            inst.material_override=iron
            inst.cast_shadow=data.cast
            inst.name="CastIron_"+str(metrics.static_batches)
            layer.add_child(inst)
            for original in data.objects: original.hide()
            metrics.replaced_meshes+=data.objects.size()
            metrics.static_batches+=1
            metrics.static_parts+=mult.instance_count

# The old front lamp pierced the middle of ОХЛАДИТЕЛЬНЫЙ РЕЗЕРВУАР.
func clear_sightline(cistern:Node3D) -> void:
    var correction:=Vector3(-2.51,0,-1.04)
    for m in cistern.get_children():
        if m is MultiMeshInstance3D and m.multimesh:
            for i in m.multimesh.instance_count:
                var t:Transform3D=m.multimesh.get_instance_transform(i)
                if absf(t.origin.x)<.14 and absf(t.origin.z-3.21)<.09:
                    t.origin+=correction
                    m.multimesh.set_instance_transform(i,t)
        elif m is MeshInstance3D and absf(m.position.x)<.14 and absf(m.position.z-3.21)<.09:
            m.position+=correction

func begin() -> void:
    batch=SurfaceTool.new()
    batch.begin(Mesh.PRIMITIVE_TRIANGLES)
    count=0

func flush(tag:String,mat:Material,mesh:Mesh,triangles:int) -> MeshInstance3D:
    var g:=MeshInstance3D.new()
    g.name=tag
    g.mesh=mesh
    g.material_override=mat
    g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    layer.add_child(g)
    metrics.add_meshes+=1
    metrics.add_triangles+=triangles
    return g

# Clockwise faces. A low row of occlusion is baked into the vertex paint;
# thin raised edges catch the light without extra point lights.
func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,low:=1.) -> void:
    var shadow:=Color(col.r*low,col.g*low,col.b*low)
    batch.set_normal((c-a).cross(b-a).normalized())
    batch.set_color(shadow)
    batch.add_vertex(a)
    batch.set_color(col)
    batch.add_vertex(b)
    batch.add_vertex(c)
    batch.set_color(shadow)
    batch.add_vertex(a)
    batch.set_color(col)
    batch.add_vertex(c)
    batch.set_color(shadow)
    batch.add_vertex(d)
    count+=2

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
    batch.set_normal((c-a).cross(b-a).normalized())
    batch.set_color(col)
    batch.add_vertex(a)
    batch.add_vertex(b)
    batch.add_vertex(c)
    count+=1

func block(p:Vector3,size:Vector3,col:Color,b:=Basis.IDENTITY) -> void:
    var x:=b.x*size.x*.5
    var y:=b.y*size.y*.5
    var z:=b.z*size.z*.5
    for s:float in [-1.,1.]:
        var v:=p+z*s
        face(v-x*s-y,v-x*s+y,v+x*s+y,v+x*s-y,col,.86)
        v=p+x*s
        face(v+z*s-y,v+z*s+y,v-z*s+y,v-z*s-y,col,.82)
        v=p+y*s
        face(v-x+z*s,v-x-z*s,v+x-z*s,v+x+z*s,col if s>0 else col.darkened(.29))

func strut(a:Vector3,b:Vector3,w:float,d:float,col:Color) -> void:
    var axis:=b-a
    block((a+b)*.5,Vector3(w,axis.length(),d),col,Basis(Quaternion(UP,axis.normalized())))

func rod(a:Vector3,b:Vector3,r:float,col:Color,n:=8,top:=-1.,caps:=true) -> void:
    var frame:=Basis(Quaternion(UP,(b-a).normalized()))
    if top<0.: top=r
    var v:=frame.z
    for i in n:
        var t:=TAU*float(i+1)/n
        var u:=frame.x*sin(t)+frame.z*cos(t)
        face(a+v*r,b+v*top,b+u*top,a+u*r,col,.87)
        if caps:
            tri(b,b+u*top,b+v*top,col.lightened(.035))
            tri(a,a+v*r,a+u*r,col.darkened(.24))
        v=u

func hoop(p:Vector3,axis:Vector3,r:float,w:float,col:Color,n:=14) -> void:
    var frame:=Basis(Quaternion(UP,axis.normalized()))
    var a:=p+frame.z*r
    for i in n:
        var t:=TAU*float(i+1)/n
        var b:=p+(frame.x*sin(t)+frame.z*cos(t))*r
        strut(a,b,w,w,col)
        a=b

func joint(a:Vector3,b:Vector3,r:float,col:Color) -> void:
    rod(a,b,r,col,10)
    var axis:=(b-a).normalized()
    for t in [.14,.86]:
        var p:=a.lerp(b,t)
        rod(p-axis*.05,p+axis*.05,r*1.27,INK,10)
        rod(p-axis*.025,p+axis*.025,r*1.30,CU,10)

# A broken staircase of soft red beds, dark scree and pale hornstone.
# The large bases lie beyond the existing collision contour, not on the road.
func canyon() -> void:
    var forms:=[
        [-26.12,8.39,6.6,4.7,3.8],[-30.80,1.36,12.4,5.9,5.0],[-27.31,-10.69,8.8,4.8,4.8],
        [-19.55,-19.85,12.6,5.2,4.8],[-16.44,-22.24,6.02,3.7,4.7],[-10.62,-29.92,10.6,6.0,5.0],
        [-5.8,-32.1,14.4,4.3,4.9],[1.7,-35.84,8.5,5.0,5.0],[11.93,-38.07,10.4,6.2,6.1],
        [21.78,-34.86,14.0,6.0,5.5],[23.72,-24.42,7.9,4.7,5.6],[18.6,-16.5,10.3,5.1,5.7],
        [15.88,-14.42,7.21,4.2,3.9],[21.32,-11.4,11.4,4.8,4.9],[26.6,-6.8,7.8,5.2,4.7],
        [29.83,1.4,10.4,5.8,5.2],[24.94,10.7,8.12,4.8,5.3],[16.48,16.16,8.7,5.9,5.0],
        [9.63,16.9,6.9,4.2,3.5],[4.4,17.63,4.7,4.6,4.2],[-2.2,17.83,3.5,4.8,4.5],
        [-7.72,17.74,8.9,4.8,4.2],[-15.44,15.71,7.1,5.4,4.8]]
    for i in forms.size():
        var f:Array=forms[i]
        var loc:=Vector3(f[0],-.16,f[1])
        butte(loc,f[2],f[3],f[4],i)
        if i%3!=1:
            var offset:=(Vector3(0,0,-8)-loc).normalized()
            var spur:=loc+offset.cross(UP)*(2.89 if i%2 else -2.96)+offset*.71
            butte(spur,f[2]*(.84 if i%2 else .65),f[3]*.54,f[4]*.50,42+i)
    # Smaller angular scree at the contact between the rear reservoir and rock.
    for f in [[-25.78,-6.02,2.7],[-18.93,-15.17,2.4],[-7.93,-25.73,2.2],[7.83,-32.62,1.9],
            [18.58,-24.75,2.5],[12.48,-17.82,1.43],[13.42,-12.43,1.91],[19.97,-7.67,2.5],
            [25.18,4.18,1.7],[11.4,12.98,1.95],[-10.21,13.09,2.25],[-20.14,8.75,1.9]]:
        var pt:=Vector3(f[0],-.23,f[1])
        butte(pt,f[2],1.22,1.1,roundi(pt.x*3.1))
        if detail:
            var delta:=(Vector3(0,0,-8)-pt).normalized()
            for k in 6:
                var size:=random.randf_range(.1,.33)
                chip(pt+delta*random.randf_range(1.0,2.37)+delta.cross(UP)*random.randf_range(-1.23,1.23)+UP*.23,size,Color("9b5540"))
        
func butte(p:Vector3,h:float,rx:float,rz:float,id:int) -> void:
    var seed_angle:=float(id)*2.34
    var colors:=[Color("794235"),Color("b96140"),Color("c57545"),Color("8b482f"),
        Color("a4563c"),Color("db8851"),Color("86412e"),Color("b76846"),Color("c6815a")]
    var profiles:=[
        [[-.04,1.],[.22,.84],[.28,.75],[.34,.77],[.54,.59],[.62,.50],[.65,.53],[.83,.42],[.91,.37],[.97,.34]],
        [[-.04,1.],[.29,.94],[.32,.81],[.36,.78],[.51,.76],[.53,.61],[.64,.58],[.87,.59],[.90,.43],[.94,.39]],
        [[-.04,1.],[.14,.90],[.28,.86],[.30,.71],[.42,.58],[.48,.46],[.76,.49],[.81,.41],[.84,.32],[.975,.31]],
        [[-.04,1.],[.16,.87],[.31,.84],[.36,.75],[.54,.61],[.58,.69],[.65,.59],[.70,.52],[.93,.48],[.96,.39]]]
    var rows:Array=profiles[posmod(id,4)]
    var n:=8 if detail and h>4.0 else 6
    var previous:=PackedVector3Array()
    var roof:Vector3
    var lean:=Vector3(sin(seed_angle)*rx,0.,cos(seed_angle)*rz)*.255
    var slope:=.078+.091*absf(sin(seed_angle*.51))
    for k in rows.size():
        if h<3. or not detail or id>40:
            if k in [2,3,7]: continue
        var here:=PackedVector3Array()
        for i in n:
            var angle:=float(i)*TAU/n+seed_angle
            var drift:=sin(angle*3.0+seed_angle)
            var notch:=.055*sin(angle*2.7+k*1.1)
            var radial:float=rows[k][1]*(1.+.167*drift+notch)
            var y:float=rows[k][0]*(1.+slope*cos(angle+seed_angle*.47)+.061*drift)+.016*sin(angle)+.14*notch
            var ledge:=X*rx*.093*(sin(k*.86+seed_angle)-sin(seed_angle))
            var v:=p+Vector3(sin(angle)*rx*radial,h*y,cos(angle)*rz*radial)+lean*y+ledge
            here.append(v)
        if k>0:
            var base:Color=colors[k-1].lerp(Color("ac5840") if id%2 else Color("ea9454"),.13+.14*sin(id*.337))
            for i in n:
                var j:=(i+1)%n
                var shade:=base.darkened(.054+.07*sin(seed_angle+i*2.4)+.09*sin(id*.74))
                if detail and (k+i+id)%4==0:
                    tri(previous[i],here[i],here[j],shade)
                    tri(previous[i],here[j],previous[j],shade.darkened(.087))
                else: face(previous[i],here[i],here[j],previous[j],shade,.73 if k in [1,4,7] else .93)
        previous=here
    for v in previous: roof+=v
    roof=roof/n+UP*.046*h
    for i in n:
        tri(roof,previous[(i+1)%n],previous[i],Color("d38850"))

func chip(p:Vector3,r:float,col:Color) -> void:
    var b:=Basis(UP,random.randf()*TAU)
    var a:=p+b.x*r-b.z*.22*r
    var c:=p-b.x*.81*r-b.z*.53*r
    var d:=p-b.x*.16*r+b.z*.83*r
    var roof:=p+b.x*.09*r+UP*r*random.randf_range(.38,.93)
    tri(a,roof,c,col)
    tri(c,roof,d,col.darkened(.12))
    tri(d,roof,a,col.lightened(.1))

func railbed() -> void:
    var tones:=[Color("80503a"),Color("ad744d"),Color("794237"),Color("cf9461"),Color("705049")]
    for s:float in [-1.,1.]:
        var pieces:=230 if detail else 82
        for i in pieces:
            var z:=11.02-39.89*(i+random.randf())/pieces
            var edge:=random.randf_range(1.03,1.42)
            if absi(roundi(z*10)-52)<7: continue
            if absf(z+11.03)<.82 or absf(z+8.)<.85 or absf(z+20.1)<.45: continue
            var r:=random.randf_range(.032,.118)
            chip(Vector3(edge*s,-.005,z),r,tones[i%5])
        if not detail: continue
        for j in 35:
            var base:=Vector3(s*random.randf_range(1.71,2.18),0,random.randf_range(-28.5,9.34))
            for k in 3:
                chip(base+Vector3(random.randf_range(-.20,.20),-.006,random.randf_range(-.28,.28)),random.randf_range(.032,.108),tones[(j+k)%5])
    for cluster in [[-5.3,7.5],[4.3,1.4],[-4.8,-1.7],[7.2,-4.1],[12.45,-1.26],[-11.47,-5.7],
        [7.6,-11.1],[-6.58,-16.79],[4.63,-21.0],[15.46,-27.1],[19.25,2.8],[-14.3,2.2]]:
        var d:=Vector3(cluster[0],0,cluster[1])
        for i in (15 if detail else 6):
            chip(d+Vector3(random.randf_range(-1.,1.),-.008,random.randf_range(-.56,.56)),random.randf_range(.04,.19),tones[i%5])

# Entry structure: twin sheaves and the curved bearing cheek are supported
# by the existing piers. The sign and the original chain stay in view.
func gate() -> void:
    for s:float in [-1.,1.]:
        var x:=3.65*s
        var pier:=Vector3(x,0,-1.47)
        for y:float in [.39,2.5,3.94]:
            block(pier+UP*y+Z*.49,Vector3(.93,.108,.12),VERDE)
            block(pier+UP*(y+.057)+Z*.55,Vector3(.92,.025,.02),EDGE)
        for sign:float in [-1.,1.]:
            for y:float in [.4,2.5,3.95]:
                rod(pier+Vector3(sign*.32,y,.53),pier+Vector3(sign*.32,y,.61),.043,EDGE,6)
        var corner:=Vector3(s*2.06,2.55,-.84)
        var last:=corner+X*1.34*s
        for i in range(1,8):
            var a:=.5*PI*float(i)/7.
            var v:=corner+Vector3(s*cos(a)*1.34,sin(a)*1.45,0)
            strut(last,v,.158,.17,VERDE)
            strut(last+Z*.09,v+Z*.09,.057,.037,EDGE)
            if i in [3,5,7]: strut(v,Vector3(s*3.32,4.05,v.z),.082,.114,CU)
            last=v
        for xx:float in [2.28,3.71]:
            block(Vector3(s*xx,5.02,-1.5),Vector3(.104,.86,1.38),INK)
        var hub:=Vector3(s*2.82,5.08,-1.57)
        rod(hub-Z*.52,hub+Z*.59,.60,STEEL,14)
        rod(hub+Z*.584,hub+Z*.674,.55,VERDE,14)
        hoop(hub+Z*.695,Z,.51,.085,EDGE)
        for i in 8:
            var delta:=Vector3(cos(i*PI*.25),sin(i*PI*.25),0)
            strut(hub+Z*.72,hub+Z*.72+delta*.49,.067,.053,CU)
        rod(hub+Z*.67,hub+Z*.84,.175,INK,10)
        rod(hub+Z*.80,hub+Z*.88,.118,EDGE,8)
        strut(hub+UP*.57,hub+UP*.57-2.95*X*s,.052,.054,INK)
        block(Vector3(s*1.742,4.86,-.625),Vector3(.094,.59,.19),VERDE)
        for y:float in [4.625,5.091]:
            rod(Vector3(s*1.734,y,-.566),Vector3(s*1.734,y,-.498),.043,EDGE,6)
        # Fishplates and rail clips sit below the top of the original rails.
        for i in range(2,44,2 if detail else 4):
            var c:=Vector3(s*.771,.047,12.50-.93*i)
            block(c,Vector3(.108,.047,.122),STEEL)
            block(c+UP*.029,Vector3(.055,.027,.063),CU)
        for i in 7:
            block(Vector3(s*.926,.056,8.76-i*5.58),Vector3(.029,.053,.49),VERDE)
    for y:float in [4.575,5.172]:
        block(Vector3(0,y,-.575),Vector3(3.55,.058,.067),CU)
    # A small headstock for the hook, not a second portal.
    for s:float in [-1.,1.]: rod(Vector3(s*.325,3.72,-.926),Vector3(s*.325,4.23,-.926),.045,EDGE,7)
    block(Vector3(0,3.83,-.927),Vector3(.86,.111,.084),STEEL)
    block(Vector3(0,3.64,-.927),Vector3(.77,.054,.072),CU)

func furnace() -> void:
    var center:=Vector3(0,0,-19.35)
    # Bell furnace on the load-bearing original gate wall, with a charging
    # hopper and a curved flue entering the two existing smoking stacks.
    var profile:=[
        [3.76,1.63,INK],[4.43,1.72,VERDE],[4.69,1.76,CU],
        [5.15,1.48,STEEL],[5.85,1.49,VERDE],[6.06,1.53,CU],
        [6.79,1.23,VERDE],[7.28,1.03,SEA],[7.49,.79,CU],
        [7.71,.78,INK],[8.24,1.18,RUST],[8.34,1.24,EDGE]]
    for i in range(1,profile.size()):
        var f:Array=profile[i-1]
        var g:Array=profile[i]
        rod(center+UP*f[0],center+UP*g[0],f[1],g[2],16,g[1],false)
    rod(center+UP*8.145,center+UP*8.327,1.16,INK,16)
    for row in [[4.39,1.75],[5.19,1.57],[5.84,1.56],[6.71,1.34],[7.31,1.08],[7.63,.843]]:
        var pos:Vector3=center+UP*row[0]
        rod(pos-UP*.055,pos+UP*.07,row[1],INK,16)
        rod(pos-UP*.025,pos+UP*.025,row[1]+.027,EDGE,16)
    for i in 12:
        var t:float=TAU*(i+.5)/12.
        var radial:=X*sin(t)+Z*cos(t)
        var v:=center+radial*1.50+UP*5.52
        block(v,Vector3(.126,.64,.102),CU,Basis(UP,t))
        strut(center+UP*6.01+radial*1.51,center+UP*7.29+radial*1.04,.086,.084,CU)
        if detail: rod(v+UP*.31,v+UP*.31+radial*.112,.046,CREAM,6)
    for s:float in [-1.,1.]:
        var stack:=Vector3(s*4.71,0,-19.63)
        for y:float in [4.1,4.52,5.05]:
            rod(stack+UP*(y-.055),stack+UP*(y+.027),.586,CU if y<4.2 else INK,12)
        # Recessed furnace vents and side casings, visible also from the back.
        var v:=Vector3(s*4.29,0,-19.29)
        for j:float in [-1.,1.]:
            block(v+Vector3(j*1.508,1.84,-1.207),Vector3(.155,3.54,.18),VERDE)
            block(v+Vector3(j*1.546,1.84,1.198),Vector3(.163,3.54,.14),CU)
            if j>0.:
                for y:float in [.39,3.32]:
                    block(v+Vector3(0,y,-1.22),Vector3(3.21,.16,.154),CU)
        block(v+Vector3(0,.27,1.212),Vector3(3.47,.31,.16),VERDE)
        block(v+Vector3(0,1.83,-1.22),Vector3(2.42,2.4,.136),INK)
        for i in 8:
            block(v+Vector3(0,.84+.29*i,-1.33),Vector3(2.24,.148,.165),VERDE if i%2 else STEEL,Basis(X,-.24))
        for t:float in [.33,3.45]:
            block(v+Vector3(0,t,1.285),Vector3(3.41,.093,.162),INK)
        # Horizontal return bends at the cut-off ends of both pipes.
        var start:=Vector3(5.71*s,2.29,-17.59)
        rod(start-Z*.65,start+Z*.02,.188,VERDE,10)
        rod(start-X*.15*s,start+X*.20*s,.231,CU,10)
        var end:=Vector3(8.15*s,2.29,-17.59)
        rod(end-X*.16*s,end+X*.14*s,.224,CU,10)
        if s>0:
            var knee:=Vector3(8.56,2.29,-18.04)
            joint(end,knee,.182,VERDE)
            joint(knee+UP*.085,knee-UP*.83,.192,SEA)
        else:
            var elbow:=Vector3(-8.15,2.8,-17.59)
            joint(end-UP*.044,elbow+UP*.06,.186,VERDE)
            joint(elbow,Vector3(-8.15,2.8,-15.15),.19,SEA)
        var offset:=Vector3(s*1.20,6.42,-19.6)
        var bend:=stack+Vector3(-s*.76,6.42,0)
        joint(offset,bend,.225,VERDE)
        var lower:=stack+Vector3(-s*.43,5.28,0)
        joint(bend-X*s*.1,lower,.21,VERDE)
        rod(bend-UP*.18,bend+UP*.19,.237,CU,10)
        # Trussed scaffold for the upper inspection ring.
        strut(v+Vector3(-s*1.2,3.85,-.35),center+Vector3(s*1.57,5.67,-.29),.215,.24,INK)
        strut(v+Vector3(-s*1.0,3.91,.54),center+Vector3(s*1.38,4.17,.77),.142,.17,VERDE)
        block(center+Vector3(s*1.91,2.06,-1.19),Vector3(.215,4.1,.22),VERDE)
    # The previously blank, southern-facing loading shutter.
    var rear:=Vector3(0,0,-20.56)
    for i in range(-4,5):
        block(rear+Vector3(.39*i,1.99,0),Vector3(.33,3.53,.125),RUST if i%2 else DARK)
    for y:float in [.26,2.07,3.73]:
        block(rear+UP*y-Z*.084,Vector3(3.84,.113,.139),STEEL)
    for s:float in [-1.,1.]:
        strut(rear+Vector3(s*1.79,.31,-.15),rear+Vector3(0,1.97,-.15),.159,.088,CU)
        strut(rear+Vector3(s*1.79,3.7,-.15),rear+Vector3(0,2.02,-.15),.159,.088,CU)
        block(rear+Vector3(s*1.8,2.,-.10),Vector3(.135,3.72,.14),VERDE)
    rod(rear+UP*1.99-Z*.126,rear+UP*1.99-Z*.31,.74,INK,16)
    hoop(rear+UP*1.99-Z*.31,Z,.60,.093,EDGE)
    for i in 6:
        var t:=i*TAU/6.
        var pivot:=rear+UP*1.99-Z*.356
        strut(pivot,pivot+Vector3(sin(t),cos(t),0)*.59,.066,.082,VERDE)
    rod(rear+UP*1.99-Z*.32,rear+UP*1.99-Z*.44,.205,CU)
    # Ladle release: the existing slag source now joins the trough.
    var tap:=Vector3(8.56,.7,-17.56)
    for s:float in [-1.,1.]:
        block(tap+Vector3(.325*s,.399,-.058),Vector3(.108,.88,.166),STEEL)
        strut(tap+Vector3(.294*s,-.067,.07),tap+Vector3(.294*s,-.25,.67),.097,.105,CU)
        for j in 8:
            block(Vector3(8.56+s*1.368,.41,-17.76+j*.79),Vector3(.373,.35,.123),VERDE)
    block(tap+UP*.599,Vector3(.802,.137,.116),CU)
    block(tap+UP*.407,Vector3(.59,.16,.079),VERDE)
    for side:float in [-1.,1.]:
        strut(Vector3(8.56+side*1.22,.43,-12.15),Vector3(8.56+side*1.22,.43,-17.74),.063,.061,INK)

func ore_lift() -> void:
    var axis:=(SKIP_A-SKIP_B).normalized()
    var lateral:=UP.cross(axis).normalized()
    for s:float in [-1.,1.]:
        var off:=lateral*s*.33
        rod(SKIP_A+off,SKIP_B+off,.036,INK,6,-1.,false)
        var a:=Vector3(17.86+s*2.38,3.8,-1.67)
        strut(a,SKIP_A+off,.166,.216,VERDE)
        strut(a+Z*.22,SKIP_A+off+Z*.22,.086,.11,CU)
        strut(SKIP_B+off,Vector3(1.48*s,5.08,-19.28),.162,.184,STEEL)
        strut(SKIP_B+off,Vector3(3.45,3.86,-19.68+s*.42),.134,.15,CU)
    for p in [SKIP_A,SKIP_B]:
        rod(p-lateral*.61,p+lateral*.61,.259,STEEL,10)
        for s:float in [-1.,1.]:
            rod(p+lateral*s*.462,p+lateral*s*.548,.31,CU,12)
            rod(p+lateral*s*.535,p+lateral*s*.632,.134,EDGE,8)
    # A corrugated backwall to the ore terminal; the wheel remains untouched.
    block(Vector3(17.86,3.99,-1.902),Vector3(5.74,.17,1.514),VERDE)
    for s:float in [-1.,1.]:
        var post:=Vector3(16.8+s*1.07,0,1.79)
        block(post+UP*.539,Vector3(.101,1.11,.104),STEEL)
        block(post+UP*.14,Vector3(.199,.28,.205),CU)
        var frame:=Vector3(17.11,.31,0)
        block(frame+X*.469*s,Vector3(.131,.137,1.86),EDGE)
        block(frame+X*.718*s+UP*.456,Vector3(.093,.084,1.87),CU)
        rod(frame+Vector3(-.72,-.09,.67*s),frame+Vector3(.72,-.09,.67*s),.079,STEEL)
        block(frame+Z*.67*s,Vector3(1.28,.134,.115),INK)
        block(frame+Z*.918*s+UP*.456,Vector3(1.46,.096,.084),EDGE)

func skip() -> void:
    for s:float in [-1.,1.]:
        rod(X*s*.20,X*s*.45,.129,STEEL,8)
        rod(X*s*.35,X*s*.39,.193,EDGE,8)
        strut(X*s*.25-UP*.072,X*s*.568-UP*.775,.087,.073,INK)
    block(Vector3(0,-.076,0),Vector3(.74,.138,.169),VERDE)

func bucket() -> void:
    rod(-UP*.882,UP*.013,.46,VERDE,10,.66)
    rod(-UP*.932,-UP*.802,.51,INK,10)
    rod(-UP*.272,-UP*.193,.647,CU,10)
    rod(-UP*.068,UP*.039,.71,EDGE,10)
    for i in 8:
        var angle:=i*TAU/8.
        var radial:=X*sin(angle)+Z*cos(angle)
        strut(radial*.653-UP*.029,radial*.484-UP*.825,.044,.043,CU)

func ore_load() -> void:
    for i in 5:
        var t:=i*TAU/5.
        chip(Vector3(.29*sin(t),.042,.29*cos(t)),.34,STEEL if i%2 else RUST)

func dressing() -> void:
    # Socket plates for the boiler gauge and rails under the belt.
    var dial:=Vector3(-14.13,1.59,1.57)
    for i in 11:
        var ang:=lerpf(-2.2,2.2,float(i)/10.)
        var radial:=Vector3(sin(ang),cos(ang),0)
        strut(dial+radial*.174,dial+radial*.228,.014,.025,RUST if i>=9 else INK)
    rod(dial,dial+Z*.047,.047,CU)
    for s:float in [-1.,1.]:
        var outer:=Vector3(-13.42+s*.756,.45,-4.98)
        block(outer,Vector3(.127,.12,8.94),STEEL)
        for i in 5:
            var v:=outer+Z*(3.92-i*1.652)
            strut(v+UP*.24,v-UP*.24-Z*.687,.07,.07,VERDE)
            rod(v+X*s*.051,v+X*s*.116,.089,CU)
        var tankpost:=Vector3(12.99+s*1.28,0,-27.03)
        block(tankpost+UP*.45,Vector3(.105,.901,.135),INK)
        block(tankpost+UP*.13,Vector3(.22,.26,.23),CU)
        var brace:=Vector3(-8.55+s*1.96,0,-10.03)
        block(brace+UP*.43,Vector3(.084,.83,.08),STEEL)
        block(brace+UP*.11,Vector3(.18,.22,.21),CU)
    # Spare horizontal tanks and their bolted saddle, behind the stock label.
    var tank:=Vector3(12.99,2.38,-32.84)
    rod(tank-X*1.85,tank+X*1.85,.678,VERDE,12)
    for s:float in [-1.,1.]:
        rod(tank+X*s*1.78,tank+X*s*2.01,.71,CU,12,.49)
        rod(tank+X*s*1.99,tank+X*s*2.1,.44,STEEL,12,.36)
        for x:float in [.46,1.52]:
            var p:=tank+X*s*x
            rod(p-X*.07,p+X*.07,.744,INK,12)
            block(p-UP*.68,Vector3(.23,.44,1.12),RUST)
    joint(tank+UP*.56,tank+UP*1.12,.126,STEEL)
    hoop(tank+UP*1.12,UP,.296,.051,CU)
    # Seamed depot end panels, shutters and studs on the formerly featureless wall.
    var depot:=Vector3(8.31,0,1.34)
    for s:float in [-1.,1.]:
        var side:=depot+X*s*2.419
        for y:float in [.403,.61,2.15,2.34]:
            block(side+UP*y,Vector3(.12,.087,3.61),CU if y>.61 else VERDE)
        for k in 6:
            var p:=side+Z*(k-2.5)*.535
            block(p+UP*1.37,Vector3(.066,1.47,.492),VERDE if k in [1,2,3,4] else STEEL)
            block(p+UP*1.37+Z*.248,Vector3(.124,1.47,.037),INK)
            if k in [1,2,3,4]:
                block(p+UP*1.55+X*.059*s,Vector3(.06,.68,.397),INK)
                for i in 4:
                    block(p+UP*(1.363+i*.129)+X*.092*s,Vector3(.07,.058,.379),SEA if i==3 else CU)
        var column:=depot+Vector3(.879*s,0,1.907)
        block(column+UP*1.256,Vector3(.098,2.119,.10),CU)
        block(column+UP*.484,Vector3(.166,.357,.182),STEEL)
        block(depot+Vector3(1.16*s,.563,-1.8),Vector3(2.28,.32,.11),VERDE)
        for k in 4:
            block(depot+Vector3((.31+.552*k)*s,1.46,-1.812),Vector3(.497,1.51,.131),STEEL if k%2 else VERDE)
        strut(depot+Vector3(.08*s,3.301,2.),depot+Vector3(2.22*s,2.4,2.),.124,.087,CU)
    block(depot+Vector3(0,.183,2.13),Vector3(2.4,.24,.659),STEEL)
    block(depot+Vector3(0,.117,2.584),Vector3(2.65,.149,.374),VERDE)
    for i in 8:
        block(depot+Vector3((i-3.5)*.291,.195,2.682),Vector3(.148,.018,.131),EDGE,Basis(UP,.39))
