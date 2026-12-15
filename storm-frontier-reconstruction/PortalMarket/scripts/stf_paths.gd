extends Node3D
## Грозовой Предел • пролёт 07 и подъём к Дозору. ID8 pack only.
## Static routes, including an inclined collision surrogate for the 12 treads.
## Cargo is an isolated visual projection; never occupied by a player.
const NAME := &"StormPaths"
const KIT := "res://scripts/stf_paths_art.bin"
const BRIDGE_A := Vector3(1.76,2.55,2.75)
const BRIDGE_B := Vector3(1.76,2.55,-2.75)
const WEST_LANDING := Vector3(-13.1,1.60,-16.4)
const EAST_LANDING := Vector3(-7.7,0.,-16.4)
const OFF_DECK := -10000.
const HOIST_TRAVEL := 2.24
const COATING := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D steel_grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D markings : repeat_disable, filter_linear_mipmap;
uniform float wind : hint_range(0.,1.) = .54;
uniform float wetness : hint_range(0.,1.) = .62;
uniform float carriage : hint_range(0.,1.) = 0.;
uniform float power : hint_range(0.,1.) = 0.;
uniform bool fine = true;
varying vec3 world_p;
varying float up;
void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    up = max((MODEL_NORMAL_MATRIX*NORMAL).y,0.);
    if(UV2.x>10.5) {
        // Rope travel tapers to zero at the fixed sheave.
        VERTEX.y += UV2.y*carriage;
    } else if (UV2.y > .0001) {
        // Only the pennants and the centre of loose stays have weight.
        float t = dot(world_p,vec3(4.5,.9,1.9)) + TIME*(1.9+wind*1.6);
        float extent = UV2.y * (.33+.67*wind);
        VERTEX += vec3(.08*sin(t*1.3), .46*cos(t), .9*sin(t)+.21*cos(1.76*t))*extent;
    }
}
void fragment() {
    float type=floor(UV2.x+.5);
    vec3 col=COLOR.rgb;
    vec2 sample_at=world_p.xz*.51+world_p.y*vec2(.31,.66);
    vec3 pat=texture(steel_grain,sample_at).rgb;
    float rim=1.-abs(dot(NORMAL,VIEW));
    rim*=rim;
    float rain=wetness*smoothstep(.22,.93,.35*up+.9*pat.g);
    float metal=.30, rough=.53;
    vec3 bounce=vec3(.0);
    float glow=.255;
    if(type==0. || type==1. || type==3. || type==7.) {
        float grain=fine?texture(steel_grain,UV*vec2(1.4,.75)+.2).r:.5;
        float age=smoothstep(.58,.93,pat.g*.86+grain*.14);
        metal=type==3.?.11:(type==1.?.53:.36);
        if(type==1.) col=mix(col,vec3(.20,.46,.41),age*.49);
        if(type==7.) {
            // Alternating embossed tread on the sheet between open gratings.
            float emboss=texture(steel_grain,world_p.xz*1.31).b;
            col*=.76+.51*emboss;
            grain+=.44*(emboss-.51);
            rough=.67;
        }
        col*=.79+grain*.24+.152*pat.r-.16*rain;
        rough-=rain*.24+.10*(grain-.31);
        bounce=vec3(.19,.254,.32)*rim*(.50+.67*rain);
        glow=.305;
    } else if(type==4. || type==8.) {
        // Low constant path lamps. The blue conductor reflects charge, not time.
        metal=.04;
        glow=type==4.?1.0:.63+.32*power;
        rough=.29;
        bounce=col*(.058+.14*rim);
    } else if(type==9.) {
        col=texture(markings,UV).rgb*(.9+.20*pat.r);
        metal=.12;
        glow=.4;
        rough=.56;
    } else if(type==10.) {
        col*=.91+.17*pat.g;
        rough=.27;
        metal=.07;
        bounce=vec3(.21,.26,.28)*rim;
    } else {
        float braid=type==6.?sin(dot(world_p,vec3(65.,71.,84.))):0.;
        col*=.88+.20*pat.r+.067*braid;
        metal=type==6.?.20:.035;
        rough=.82-.17*rain;
    }
    vec3 indirect=col*glow+bounce;
    col*=1.-min(glow*.81,.91);
    if(!OUTPUT_IS_SRGB) {
        col=pow(max(col,vec3(0.)),vec3(2.2));
        indirect=pow(max(indirect,vec3(0.)),vec3(2.2));
    }
    ALBEDO=col;
    EMISSION=indirect;
    METALLIC=metal;
    ROUGHNESS=clamp(rough,.15,.96);
    SPECULAR=.34;
}
"""
var _finish: ShaderMaterial
var _lift := -1.
var _weather := Vector2(.54,.62)
var _cargo: MeshInstance3D
var _counter: MeshInstance3D
var _trim: Array[GeometryInstance3D]=[]
var _power := -1.
var _target := 0.
var _speed := 0.

static func deck_y(x: float,z: float) -> float:
    if absf(x)<=1.50 and absf(z)<=3.25: return 0.
    if x>=-13.10001 and x<=-7.69999 and absf(z+16.40)<=1.04001:
        return clampf((-x-8.)/3.,0.,1.60)
    return OFF_DECK

static func build(_a,root: Node3D,q: int,_height: Callable) -> void:
    if not is_instance_valid(root) or root.has_node(NodePath(NAME)): return
    var started:=Time.get_ticks_usec()
    var path:=new()
    path.name=NAME
    if not path._install(q):
        path.free()
        push_error("Storm crossing mesh kit is missing or damaged: "+KIT)
        return
    root.add_child(path)
    path.set_meta(&"build_us",Time.get_ticks_usec()-started)

static func quality(_app,root: Node3D,q: int) -> void:
    if not is_instance_valid(root):return
    var path:=root if root.name==NAME else root.find_child(NAME,true,false)
    if path:path.call("_adjust",q)

static func _tex(bytes: PackedByteArray) -> Texture2D:
    var im:=Image.new()
    if im.load_png_from_buffer(bytes)!=OK:return null
    im.generate_mipmaps()
    return ImageTexture.create_from_image(im)

static func _v(a: Array,i:=0) -> Vector3:
    return Vector3(a[i],a[i+1],a[i+2])

static func _copies(id: String) -> Array[Transform3D]:
    var list: Array[Transform3D]=[]
    var mirrored:=Basis(Vector3.UP,PI)
    if id.begins_with("Mast"):
        for z_: float in [-2.75,2.75]:
            list.append(Transform3D(Basis.IDENTITY,Vector3(1.62,0.,z_)))
            list.append(Transform3D(mirrored,Vector3(-1.62,0.,z_)))
    elif id.begins_with("String") or id=="Anchors":
        list.append(Transform3D.IDENTITY)
        list.append(Transform3D(mirrored,Vector3.ZERO))
    elif id.begins_with("Grate"):
        for i in 8:
            list.append(Transform3D(Basis.IDENTITY,Vector3(0.,0.,(i-3.5)*.8125)))
    return list

func _piece(id: String,data: Array) -> void:
    var arrays: Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=data[0]
    arrays[Mesh.ARRAY_NORMAL]=data[1]
    arrays[Mesh.ARRAY_COLOR]=data[2]
    arrays[Mesh.ARRAY_TEX_UV]=data[3]
    arrays[Mesh.ARRAY_TEX_UV2]=data[4]
    arrays[Mesh.ARRAY_INDEX]=data[5]
    var mesh:=ArrayMesh.new()
    mesh.resource_name="STF • "+id
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var copies:=_copies(id)
    var instance: GeometryInstance3D
    if copies.is_empty():
        var piece:=MeshInstance3D.new()
        piece.mesh=mesh
        instance=piece
    else:
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=mesh
        mm.instance_count=copies.size()
        for idx in copies.size():mm.set_instance_transform(idx,copies[idx])
        var set_node:=MultiMeshInstance3D.new()
        set_node.multimesh=mm
        instance=set_node
    instance.name=id
    instance.position=data[6]
    instance.material_override=_finish
    instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    instance.extra_cull_margin=.18
    add_child(instance)
    if id.ends_with("Trim"):_trim.append(instance)
    if id=="CargoCradle":_cargo=instance
    if id=="CargoCounter":_counter=instance

func _shape(body: StaticBody3D,id: String,form: Shape3D,t: Transform3D) -> void:
    var hull:=CollisionShape3D.new()
    hull.name=id+str(body.get_child_count())
    hull.shape=form
    hull.transform=t
    body.add_child(hull)

func _marker(id: String,point: Vector3) -> void:
    var node:=Marker3D.new()
    node.name=id
    node.position=point
    add_child(node)

func _install(q:int) -> bool:
    var f:=FileAccess.open(KIT,FileAccess.READ)
    if not f or f.get_buffer(4).get_string_from_ascii()!="CW12": return false
    var count:=f.get_32()
    if count<=0 or count>10000000:return false
    var bytes:=f.get_buffer(f.get_length()-8)
    f.close()
    var value: Variant=bytes_to_var(bytes.decompress(count,FileAccess.COMPRESSION_DEFLATE))
    if not value is Dictionary or not value.has_all(["mesh","surface","paint","boxes","guards"]):return false
    var kit: Dictionary=value
    _finish=ShaderMaterial.new()
    _finish.resource_name="STF • Overpass, salt and rain"
    _finish.shader=Shader.new()
    _finish.shader.code=COATING
    _finish.set_shader_parameter(&"steel_grain",_tex(kit.surface))
    _finish.set_shader_parameter(&"markings",_tex(kit.paint))
    for k: String in kit.mesh:_piece(k,kit.mesh[k])
    if not _cargo or not _counter:return false
    var body:=StaticBody3D.new()
    body.name="StaticWalkways"
    body.collision_layer=1
    body.collision_mask=0
    add_child(body)
    for data: Array in kit.boxes:
        var box:=BoxShape3D.new()
        box.size=_v(data,4)
        var basis_=Basis(_v(data,7),_v(data,10),_v(data,13))
        _shape(body,data[0],box,Transform3D(basis_,_v(data,1)))
    for data: Array in kit.guards:
        var points:=PackedVector3Array()
        for pt: Array in data[1]:points.append(_v(pt))
        var ramp:=ConvexPolygonShape3D.new()
        ramp.points=points
        ramp.margin=.001
        _shape(body,data[0],ramp,Transform3D.IDENTITY)
    _marker("StormBridgeA",BRIDGE_A)
    _marker("StormBridgeB",BRIDGE_B)
    _marker("StormBridgeLift",Vector3(-2.575,.28,.6))
    _marker("StormLookoutTop",WEST_LANDING)
    _marker("StormLookoutFoot",EAST_LANDING)
    _marker("StormBridgeCenter",Vector3.ZERO)
    _adjust(q)
    set_lift(0.)
    return true

func _adjust(q:int) -> void:
    _finish.set_shader_parameter(&"fine",q>0)
    for trim in _trim:
        trim.visible=q>0
        trim.visibility_range_end=10. if q<2 else 17.
        trim.visibility_range_end_margin=1.2

func set_wetness(amount:float) -> void:
    set_weather(_weather.x,amount)

func set_weather(wind: float,wetness: float) -> void:
    if not is_finite(wind) or not is_finite(wetness):return
    var next:=Vector2(clampf(wind,0.,1.),clampf(wetness,0.,1.))
    if next.distance_squared_to(_weather)<.00001:return
    _weather=next
    _finish.set_shader_parameter(&"wind",next.x)
    _finish.set_shader_parameter(&"wetness",next.y)

func _ready() -> void:
    set_process(false)

func set_lift(progress: float) -> void:
    # Direct, already eased pose for replay, photo mode and validation.
    if not is_finite(progress):return
    set_process(false)
    _target=clampf(progress,0.,1.)
    _speed=0.
    _pose(_target)

func _pose(t:float) -> void:
    if _lift==t:return
    _lift=t
    _cargo.position.y=t*HOIST_TRAVEL
    _counter.position.y=-t*HOIST_TRAVEL
    _finish.set_shader_parameter(&"carriage",t)

func set_power(snapshot: Dictionary) -> void:
    # One spring per lift, no animation tracks or physics items on the deck.
    var raw:Variant=snapshot.get("load")
    if not (raw is float or raw is int) or not is_finite(float(raw)):return
    var load_: float=clampf(float(raw),0.,1.)
    if absf(_power-load_)>.001:
        _power=load_
        _finish.set_shader_parameter(&"power",load_)
    _target=smoothstep(.0,1.,load_)
    if absf(_target-_lift)>.0005:set_process(true)

func _process(dt:float) -> void:
    # Exact critically damped response: stable on low-FPS devices and when
    # targets reverse. Idle frames cost nothing when either stop is reached.
    var step:=minf(dt,.085)
    var error:=_lift-_target
    var frequency:=4.25
    var decay:=exp(-frequency*step)
    var speed_term:=_speed+frequency*error
    var next:=_target+(error+speed_term*step)*decay
    _speed=(_speed-frequency*speed_term*step)*decay
    if absf(next-_target)<.0008 and absf(_speed)<.004:
        set_lift(_target)
    else:
        _pose(clampf(next,0.,1.))
