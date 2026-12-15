extends Node3D
## ID 7 only. Equipment poses are reversible projections, not an authority on
## gameplay, rewards or saves. The grounded brig and shore crane never bob.
## Static deck, hulls and hold are on layer 1; interaction layer 2 belongs to
## the field controller. Geometry is lofted offline, packed into the world PCK.
const ID := &"SunkenFleet"
const ART := "res://scripts/sun_fleet_art.bin"
const LOCK := Vector3(17.50,1.10,-5.39)
const HOIST := Vector3(14.77,1.05,-14.00)
const SEA := &"SunkenOcean"
const LAUNCHES := {
    "OakSkiff":Vector3(9.90,1.58,1.92),
    "RedLugger":Vector3(-10.98,1.42,1.78),
    "WhiteTern":Vector3(37.,-1.10,-10.),
    "WestCaravel":Vector3(-58.,.33,-25.),
    "NorthPacket":Vector3(12.,-1.34,-63.),
    "Roadstead":Vector3(20.,2.43,56.)
}
const SAILS := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform sampler2D heraldry : filter_linear_mipmap, repeat_disable;
uniform float breeze = .47;
uniform float level = -.418;
uniform bool fine = true;
varying vec3 point;
varying float above;
void vertex() {
    point=VERTEX;
    above=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
    if(UV2.y>.0001) {
        // Hems and sheets share a field but only move between fixed stays.
        float theta=point.x*1.62+point.z*1.03+TIME*(1.34+breeze);
        float wave=sin(theta+1.64*point.y)+.28*sin(-2.41*theta+4.38*point.y);
        float amplitude=UV2.y*(.42+breeze)*wave;
        VERTEX+=vec3(-.43,.21,.81)*amplitude;
    }
}
void fragment() {
    float type=floor(UV2.x+.5);
    vec3 col=COLOR.rgb;
    vec3 shade=texture(wear,point.xz*.35+point.y*vec2(.28,.72)).rgb;
    float patina=smoothstep(.48,.84,shade.g);
    float rim=pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.);
    float metal=.015, rough=.66, glow=.215;
    vec3 glint=vec3(0.);
    if(type==0. || type==7.) {
        vec2 g=UV;
        if(type==7.)g.y=g.y*.49;
        vec3 grain=texture(wear,g*vec2(.55,1.14)).rgb;
        float detail=fine?texture(wear,g*vec2(1.4,2.8)+.175).r:.5;
        col*=.58+.58*grain.r+.20*detail+.10*grain.b;
        float salt=pow(max(shade.g-.41,.0)*1.46,2.);
        col+=vec3(.085,.097,.096)*salt;
        rough=.60+.26*grain.g;
        if(type==7.) {
            float edge=min(UV.y,1.-UV.y);
            float px=clamp(fwidth(UV.y),.003,.18);
            float bevel=smoothstep(.0,.062,edge+.2*px);
            col*=mix(.34,1.,bevel);
            col+=vec3(.072,.049,.028)*(1.-smoothstep(.0,.023,abs(edge-.063)+.31*px));
            float u=fract(UV.x*.41);
            if(point.y>1.03 && point.y<1.068 && abs(NORMAL.y)>.01) {
                vec2 nail=vec2(min(u,1.-u)*2.44-.067,(abs(UV.y-.5)-.262)*.214);
                float d=length(nail);
                float antialias=clamp(fwidth(d)*.48,.001,.017);
                float fade=1.-smoothstep(.028,.088,length(fwidth(UV)));
                col*=1.-(1.-smoothstep(.0,.012,min(u,1.-u)*2.44))*.73*fade;
                col=mix(col,vec3(.18,.1,.066),fade*(1.-smoothstep(.014-antialias,.014+antialias,d)));
                col=mix(col,vec3(.79,.51,.30),fade*(1.-smoothstep(.009-antialias,.009+antialias,d)));
            }
        }
    } else if(type==1. || type==3.) {
        metal=type==1.?.47:.13;
        rough=.23+.24*shade.b+.12*patina;
        if(type==1.) col=mix(col,vec3(.19,.51,.43),.39*patina);
        col*=.78+.43*shade.b;
        glow=.29;
        glint=vec3(.17,.20,.202)*rim;
    } else if(type==2. || type==12.) {
        rough=.39+.39*shade.b;
        col*=.83+.33*shade.r;
    } else if(type==4. || type==11.) {
        glow=type==4.?.94:1.12;
        rough=.23;
        glint=col*(.14+.20*rim);
    } else if(type==6.) {
        rough=.78;
        float braid=sin(dot(point,vec3(97.,105.,67.)));
        col*=.88+.24*shade.r+.09*braid;
    } else if(type==8. || type==5. || type==9.) {
        if(type!=5.)col=texture(heraldry,UV).rgb;
        if(type!=9.) {
            vec2 seam=UV*vec2(41.,28.);
            float weave=fine?texture(wear,seam*.44).b:.5;
            col*=.738+.36*shade.g+.165*weave;
            rough=.845;
            glow=.30;
        } else {
            rough=.55;
            col*=.93+.134*shade.b;
            glow=.45;
        }
    } else {
        col*=.78+.35*shade.r;
        rough=.59;
    }
    // Water stain at the tide line. No alpha overlays or distance dithering.
    float wet=1.-smoothstep(.016,.31,above-level+.14*(shade.g-.5));
    if(type<4. || type==6. || type==7.) {
        rough*=1.-.39*wet;
        col*=vec3(1.)-wet*vec3(.23,.097,.044);
    }
    vec3 indirect=col*glow+glint;
    col*=1.-min(glow*.86,.91);
    if(!OUTPUT_IS_SRGB) {
        col=pow(max(col,vec3(.0)),vec3(2.2));
        indirect=pow(max(indirect,vec3(.0)),vec3(2.2));
    }
    ALBEDO=col;
    EMISSION=indirect;
    METALLIC=metal;
    SPECULAR=.32;
    ROUGHNESS=clamp(rough,.125,.98);
}
"""
var _coat:ShaderMaterial
var _pieces:Dictionary={}
var _ship: Array[MeshInstance3D]=[]
var _sea:Node
var _q:=1
var _acc:=0.
var _clock:=0.
var _wind:=-1.
var _tide:=-9.
var _lid:=-1.
var _lift:=-1.

static func build(_a,root:Node3D,q:int,_height:Callable)->void:
    if not is_instance_valid(root) or root.has_node(NodePath(ID)):return
    var stamp:=Time.get_ticks_usec()
    var fleet:=new()
    fleet.name=ID
    if not fleet._install(q):
        fleet.free()
        push_error("Missing or damaged "+ART)
        return
    root.add_child(fleet)
    fleet._sea=root.get_node_or_null(NodePath(SEA))
    fleet._swell()
    fleet.set_meta(&"build_us",Time.get_ticks_usec()-stamp)

static func quality(_app,root:Node3D,q:int)->void:
    if not is_instance_valid(root):return
    var deck:=root if root.name==ID else root.find_child(ID,true,false)
    if deck:deck.call("_adjust",q)

static func _texture(bytes:PackedByteArray)->Texture2D:
    var im:=Image.new()
    if im.load_png_from_buffer(bytes)!=OK:return null
    im.generate_mipmaps()
    return ImageTexture.create_from_image(im)

static func _point(record:Array,start:=0)->Vector3:
    return Vector3(record[start],record[start+1],record[start+2])

func _install(q:int)->bool:
    var f:=FileAccess.open(ART,FileAccess.READ)
    if not f or f.get_buffer(4).get_string_from_ascii()!="SF11":return false
    var size:=f.get_32()
    if size<10 or size>20000000:return false
    var raw:=f.get_buffer(f.get_length()-8)
    f.close()
    var value:Variant=bytes_to_var(raw.decompress(size,FileAccess.COMPRESSION_DEFLATE))
    if not value is Dictionary or not value.has_all(["mesh","surface","paint","boxes","guards"]):return false
    var kit:Dictionary=value
    _coat=ShaderMaterial.new()
    _coat.resource_name="ID7 / Saltwind • oak, canvas, tarnished brass"
    _coat.shader=Shader.new()
    _coat.shader.code=SAILS
    _coat.set_shader_parameter(&"wear",_texture(kit.surface))
    _coat.set_shader_parameter(&"heraldry",_texture(kit.paint))
    for k:String in kit.mesh:
        var data:Array=kit.mesh[k]
        var fields:Array=[]
        fields.resize(Mesh.ARRAY_MAX)
        fields[Mesh.ARRAY_VERTEX]=data[0]
        fields[Mesh.ARRAY_NORMAL]=data[1]
        fields[Mesh.ARRAY_COLOR]=data[2]
        fields[Mesh.ARRAY_TEX_UV]=data[3]
        fields[Mesh.ARRAY_TEX_UV2]=data[4]
        fields[Mesh.ARRAY_INDEX]=data[5]
        var m:=ArrayMesh.new()
        m.resource_name="ID7 / "+k
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
        var n:=MeshInstance3D.new()
        n.name=k
        n.mesh=m
        n.position=data[6]
        n.material_override=_coat
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        n.extra_cull_margin=.38
        add_child(n)
        _pieces[k]=n
        if LAUNCHES.has(k):
            _ship.append(n)
            if k in ["NorthPacket","WestCaravel"]:
                n.set_meta(&"sunken_wake",Vector2(3.67,10.4))
                n.set_meta(&"sunken_slip",1.)
    var body:=StaticBody3D.new()
    body.name="Shipwright"
    body.collision_layer=1
    body.collision_mask=0
    add_child(body)
    for b:Array in kit.boxes:
        var shape:=CollisionShape3D.new()
        shape.name=b[0]
        shape.transform=Transform3D(Basis(_point(b,7),_point(b,10),_point(b,13)),_point(b,1))
        var box:=BoxShape3D.new()
        box.size=_point(b,4)
        shape.shape=box
        body.add_child(shape)
    for row:Array in kit.guards:
        var shape:=CollisionShape3D.new()
        shape.name=row[0]
        var convex:=ConvexPolygonShape3D.new()
        var points:=PackedVector3Array()
        for p:Array in row[1]:points.append(_point(p))
        convex.points=points
        shape.shape=convex
        body.add_child(shape)
    for row:Array in [["SunHoldLocker",LOCK],["SunBayHoist",HOIST]]:
        var marker:=Marker3D.new()
        marker.name=row[0]
        marker.position=row[1]
        add_child(marker)
    _adjust(q)
    set_lift(0.)
    set_locker(0.)
    return true

func _adjust(q:int)->void:
    _q=clampi(q,0,2)
    _coat.set_shader_parameter(&"fine",_q>0)
    for n:MeshInstance3D in _pieces.values():
        var key:=String(n.name)
        var r:=0.
        if key in ["Helm","OrioleTrim","BayRig","BayDrum","BayChest","BayLine"]:
            r=[12.,20.,28.][_q]
        elif key.begins_with("Hold") or key=="ChartTable":
            r=[8.5,11.,15.][_q]
        elif key.begins_with("GraveCoral"):
            r=[9.,16.,25.][_q]
        elif key in ["OakSkiff","RedLugger"]:
            r=[18.,25.,35.][_q]
        n.visibility_range_end=r
        n.visibility_range_end_margin=.64 if r>0. else 0.
    set_meta(&"quality",_q)

# The lid hinge lies parallel to X at the back edge. No Tween state to lose.
func set_locker(fraction:float)->void:
    var u:=clampf(fraction,0.,1.) if is_finite(fraction) else 0.
    if _lid==u:return
    _lid=u
    if _pieces.has("HoldLid"):_pieces.HoldLid.rotation.x=-1.48*u

# Head block is fixed. Pay out one fall while spinning the windlass drum and
# lowering the old cashbox in exact sync. Fraction 0 = submerged, 1 = surfaced.
func set_lift(fraction:float)->void:
    var u:=clampf(fraction,0.,1.) if is_finite(fraction) else 0.
    if _lift==u:return
    _lift=u
    if _pieces.has("BayDrum"):
        _pieces.BayDrum.rotation.z=-TAU*1.81*u
        _pieces.BayChest.position.y=lerpf(-1.64,.49,u)
        _pieces.BayLine.scale.y=2.63-(_pieces.BayChest.position.y+1.04)

func _process(dt:float)->void:
    _acc+=dt
    if _acc<(.041 if _q==0 else .021):return
    _clock+=_acc
    _acc=0.
    _swell()

func _swell()->void:
    if not is_instance_valid(_sea):
        if get_parent():_sea=get_parent().get_node_or_null(NodePath(SEA))
    var sea_active:=is_instance_valid(_sea) and _sea.has_method("water_height")
    var t:=float(_sea.clock) if sea_active else _clock
    var wind:=float(_sea.wind)+.44*float(_sea.storm) if sea_active else .43
    var tide:=float(_sea.tide) if sea_active else -.418
    if absf(wind-_wind)>.012:
        _wind=wind
        _coat.set_shader_parameter(&"breeze",wind)
    if absf(tide-_tide)>.007:
        _tide=tide
        _coat.set_shader_parameter(&"level",tide)
    for i in _ship.size():
        var launch:=_ship[i]
        var origin:Vector3=LAUNCHES[String(launch.name)]
        var phase:=i*3.71+1.12
        var roll:=sin(t*1.79+phase)+.43*sin(t*2.39+phase*.77)
        var pitch:=cos(t*1.44+phase*.71)
        var factor:=1. if i<2 else .54
        var heading:=origin.y
        if launch.has_meta(&"sunken_wake"):
            var a:=.088*t+phase
            origin+=Vector3(6.5*sin(a),0.,4.8*cos(a))
            heading=atan2(6.5*cos(a),-4.8*sin(a))
        var y:=float(_sea.water_height(origin.x,origin.z)) if sea_active else tide
        launch.position=Vector3(origin.x,y+.021*factor*roll,origin.z)
        launch.rotation=Vector3(.025*pitch*(.71+wind)*factor,heading+.014*sin(t*.63+phase),.052*roll*(.78+wind)*factor)
