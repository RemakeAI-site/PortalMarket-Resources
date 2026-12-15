extends Node3D
## Role 05 / ID 6 only. Offline indexed pressings + signage. Runtime strictly
## projects the game state: no input, timers, rewards, inventory, save or scene
## ownership. Collision layer 1 is equipment; layer 2 belongs to the game.
const ID := &"CopperInteriors"
const ART := "res://scripts/cpr_interiors_art.bin"
const PANEL := {
    "PrepPanel": Vector3(2.27,1.07,-18.74),
    "HeatPanel": Vector3(4.02,1.07,-18.74),
    "CastPanel": Vector3(5.39,1.07,-18.74),
    "CoolPanel": Vector3(6.74,1.07,-18.74)
}
const PHASES := ["idle","loading","loaded","heating","hot","casting","cast","cooling","ready"]
const SHAPES := [&"Ingot",&"Plate",&"Flange"]
const PIVOT := Vector3(4.994,1.906,-19.807)
const MOULD := Vector3(5.39,1.047,-19.807)
# One opaque shared shader per instance. UV.x is finish family, UV.y carries
# station/pip coordinates. Static, view-independent bounce is in vertex paint.
const FINISH := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec4 lamps = vec4(0.0);
uniform vec4 process = vec4(0.0);
uniform float travel = 0.0;
uniform bool fine = true;
varying vec3 p;
varying vec2 face;
void vertex() {
    p=VERTEX;
    vec3 n=abs(NORMAL);
    face=n.y>max(n.x,n.z)?VERTEX.xz:(n.x>n.z?VERTEX.zy:VERTEX.xy);
}
void fragment() {
    vec3 g=texture(wear,face*vec2(.72,1.18)).rgb;
    float t=UV.x;
    float polish=.42;
    float metal=.19;
    float glow=.31;
    float edge=1.-max(0.,dot(NORMAL,VIEW));
    float oxidation=smoothstep(.49,.87,g.b);
    vec3 c=COLOR.rgb;
    c*=.93+.14*g.r;
    if(t<.5) {
        polish=.39+.14*g.r;
    } else if(t<1.5) {
        metal=.57;
        polish=.22+.28*g.g;
        glow=.35;
        c*=.87+.27*g.g;
    } else if(t<2.5) {
        metal=.021;
        polish=.8+.14*g.r;
        glow=.21;
    } else if(t<3.5) {
        metal=.59;
        polish=.19+.26*g.g+.18*oxidation;
        c=mix(c,vec3(.22,.37,.31),.47*oxidation)*(.86+.26*g.g);
        glow=.36;
    } else if(t<4.5) {
        glow=.95;
        metal=.0;
    } else if(t<5.5) {
        float heat=process.x;
        float radial=length(p.xy-vec2(4.02,2.035));
        float turbulence=texture(wear,face*1.31+vec2(.07,-.17)*TIME).r;
        c=mix(vec3(.62,.143,.019),vec3(1.,.61,.093),heat);
        c+=vec3(.42,.28,.105)*(1.-smoothstep(.03,.42,radial))*(.57+heat);
        c*=.79+.47*turbulence;
        glow=.97;
        metal=.025;
    } else if(t<6.5) {
        c=mix(vec3(1.,.33,.024),vec3(1.3,1.04,.41),.23+.71*texture(wear,face*3.+vec2(0.,TIME*.87)).r);
        glow=.99;
        metal=.06;
    } else if(t<7.5) {
        c=mix(c,vec3(1.28,.56+.36*g.r,.072),process.y);
        glow=.37+.61*process.y;
        metal=.54;
        polish=.28;
    } else if(t<8.5) {
        float bank=floor(UV.y);
        float signal=bank<.5?lamps.x:(bank<1.5?lamps.y:(bank<2.5?lamps.z:lamps.w));
        float on=step(fract(UV.y),signal);
        c=mix(vec3(.147,.173,.168),mix(vec3(1.,.55,.13),vec3(.41,.96,.789),step(.999,signal)),on);
        glow=.61+.31*on;
    } else if(t<9.5) {
        float shimmer=.943+.075*sin(47.*p.y+TIME*11.);
        c*=(.37+.73*process.z)*shimmer;
        glow=.83;
        metal=.08;
    } else if(t<10.5) {
        c=mix(c,vec3(1.,.53,.17),.68*process.x);
        glow=.3+.52*process.x;
    } else if(t<11.5) {
        float slat=step(.83,fract(p.x*8.-travel));
        c*=.59+.65*slat;
        metal=.32;
        polish=.61;
    } else if(t<13.5) {
        c*=.86+.23*g.r;
        if(fine) c=mix(c,vec3(.32,.204,.127),oxidation*.66);
        polish=.37+.28*g.r;
        metal=.23;
    } else {
        glow=.94;
        metal=.027;
    }
    if(t<3.5 || t>11.5) {
        float d=length((p-vec3(4.06,2.09,-19.39))*vec3(.85,.75,1.));
        float hot=(1.-smoothstep(.06,1.66,d))*process.x;
        c+=vec3(.33,.078,.022)*hot;
        if(fine) {
            float stream=length((p-vec3(5.4,1.42,-19.83))*vec3(1.,.68,1.));
            c+=vec3(.38,.094,.018)*(1.-smoothstep(.09,1.02,stream))*process.w;
            float water=length(p-vec3(6.74,1.47,-19.83));
            c+=vec3(.017,.19,.172)*(1.-smoothstep(.04,1.12,water))*process.z;
            float scratch=texture(wear,face*vec2(1.07,2.16)).g;
            c*=.966+.068*scratch;
            polish-=.035*scratch;
        }
    }
    vec3 indirect=c*glow+metal*vec3(.24,.26,.251)*edge*edge;
    c*=1.-min(.93*glow,.88);
    if(!OUTPUT_IS_SRGB) {
        c=pow(max(c,vec3(0.)),vec3(2.2));
        indirect=pow(max(indirect,vec3(0.)),vec3(2.2));
    }
    ALBEDO=c;
    EMISSION=indirect;
    METALLIC=metal;
    ROUGHNESS=clamp(polish,.12,.99);
    SPECULAR=.34;
}
"""
var _coat: ShaderMaterial
var _pieces: Dictionary = {}
var _quality := 1
var _phase := -1
var _progress := -1.
var _form := -1
var _acc := 0.
var _shaft: MeshInstance3D

static func build(_a, root: Node3D, q: int, _height: Callable) -> void:
    if not is_instance_valid(root) or root.has_node(NodePath(ID)):
        return
    var floor_kit = new()
    floor_kit.name = ID
    if not floor_kit._install(q):
        floor_kit.free()
        push_error("CopperInteriors: missing or invalid " + ART)
        return
    root.add_child(floor_kit)

static func _deck(root: Node3D) -> Node:
    if not is_instance_valid(root):
        return null
    if root.name == ID:
        return root
    var child := root.get_node_or_null(NodePath(ID))
    return child if child != null else root.find_child(ID,true,false)

static func quality(_app,root: Node3D,q: int) -> void:
    var deck := _deck(root)
    if deck:
        deck.call("_adjust",q)

static func set_production(root: Node3D,phase: String,progress: float=0.,form: int=0) -> void:
    var deck := _deck(root)
    if deck:
        deck.call("drive",phase,progress,form)

func _adjust(q: int) -> void:
    _quality=clampi(q,0,2)
    _coat.set_shader_parameter(&"fine",_quality>0)
    for obj: MeshInstance3D in _pieces.values():
        var key := String(obj.name)
        var distance: float = [12.,17.,21.][_quality]
        if key in ["Forge","West","Dispatch","Power"]:
            distance=[16.,23.,29.][_quality]
        elif key.ends_with("Tools") or key.ends_with("Details"):
            distance=[8.5,11.,14.][_quality]
        elif key.ends_with("Ink"):
            distance=[12.5,17.,21.][_quality]
        obj.visibility_range_end=distance
        obj.visibility_range_end_margin=.54

static func _image(png: PackedByteArray) -> Texture2D:
    var src := Image.new()
    if src.load_png_from_buffer(png) != OK:
        return null
    src.generate_mipmaps()
    return ImageTexture.create_from_image(src)

func _install(q: int) -> bool:
    var input:=FileAccess.open(ART,FileAccess.READ)
    if input==null or input.get_buffer(4).get_string_from_ascii()!="CI21":
        return false
    var size:=input.get_32()
    if size<=0 or size>16000000:
        return false
    var packed:=input.get_buffer(input.get_length()-8)
    input.close()
    var value: Variant = bytes_to_var(packed.decompress(size,FileAccess.COMPRESSION_DEFLATE))
    if not value is Dictionary or not value.has_all(["mesh","blocks","signs","grain"]):
        return false
    var kit: Dictionary=value
    _coat=ShaderMaterial.new()
    _coat.resource_name="M06 / grained enamel, patinated copper and heat"
    _coat.shader=Shader.new()
    _coat.shader.code=FINISH
    _coat.set_shader_parameter(&"wear",_image(kit.grain))
    var ink:=StandardMaterial3D.new()
    ink.resource_name="M06 / ceramic stencils, plans, gauges"
    ink.albedo_texture=_image(kit.signs)
    ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    ink.texture_repeat=false
    ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    for key: String in kit.mesh:
        var data: Array=kit.mesh[key]
        var fields: Array=[]
        fields.resize(Mesh.ARRAY_MAX)
        fields[Mesh.ARRAY_VERTEX]=data[0]
        fields[Mesh.ARRAY_NORMAL]=data[1]
        fields[Mesh.ARRAY_COLOR]=data[2]
        fields[Mesh.ARRAY_TEX_UV]=data[3]
        fields[Mesh.ARRAY_INDEX]=data[4]
        var mesh:=ArrayMesh.new()
        mesh.resource_name="M06 / "+key
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
        var obj:=MeshInstance3D.new()
        obj.name=key
        obj.mesh=mesh
        obj.position=data[5]
        obj.material_override=ink if key.ends_with("Ink") else _coat
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(obj)
        _pieces[StringName(key)]=obj
    if not _pieces.has_all(["Ladle","Sifter","Iris","Carriage","LadlePool","Pour","ClampL","ClampR","Jets","Ingot","Plate","Flange","Charge"]):
        return false
    var body:=StaticBody3D.new()
    body.name="MachineGuards"
    body.collision_layer=1
    body.collision_mask=0
    add_child(body)
    for record: Array in kit.blocks:
        var hit:=CollisionShape3D.new()
        hit.name=record[0]
        hit.position=record[1]
        var box:=BoxShape3D.new()
        box.size=record[2]
        hit.shape=box
        body.add_child(hit)
    for key: String in PANEL:
        var anchor:=Marker3D.new()
        anchor.name=key
        anchor.position=PANEL[key]
        add_child(anchor)
    _shaft=_pieces.get(&"Alternator")
    set_process(_shaft!=null)
    _adjust(q)
    drive("idle")
    return true

# Explicit, time-reversible mapping: re-entering a saved stage reconstructs
# its exact pose. No fire-and-forget tweens, clock or deferred callbacks.
func drive(phase: String,progress: float=0.,form: int=0) -> void:
    var stage:=maxi(0,PHASES.find(phase))
    var u:=clampf(progress,0.,1.) if is_finite(progress) else 0.
    var kind:=clampi(form,0,2)
    if stage==_phase and u==_progress and kind==_form:
        return
    _phase=stage
    _progress=u
    _form=kind
    var load_p:=u if stage==1 else (1. if stage>=2 else 0.)
    var heat_p:=u if stage==3 else (1. if stage>=4 else 0.)
    var pour_p:=u if stage==5 else (1. if stage>=6 else 0.)
    var cool_p:=u if stage==7 else (1. if stage>=8 else 0.)
    var active_heat:=heat_p*(1.-.91*smoothstep(.24,.94,pour_p))
    var fill:=smoothstep(.21,.78,pour_p)
    var transfer:=smoothstep(.24,.68,cool_p)
    var coolant:=smoothstep(.52,.65,cool_p)*(1.-smoothstep(.92,1.,cool_p))
    _coat.set_shader_parameter(&"lamps",Vector4(load_p,heat_p,pour_p,cool_p))
    _coat.set_shader_parameter(&"process",Vector4(active_heat,1.-smoothstep(.55,.96,cool_p),coolant,sin(PI*pour_p)))
    _coat.set_shader_parameter(&"travel",load_p*5.+heat_p*6.+transfer*9.)
    var charge: MeshInstance3D=_pieces[&"Charge"]
    charge.visible=stage>0 and stage<=3 and heat_p<.73
    charge.position=Vector3(2.27+.655*smoothstep(.43,1.,load_p)+.631*heat_p,1.124+1.114*(1.-smoothstep(0.,.43,load_p)),-19.792)
    charge.rotation.z=load_p*.55
    _pieces[&"Sifter"].rotation.z=-TAU*load_p*1.5
    _pieces[&"Iris"].rotation.z=-1.9*heat_p+.6*pour_p
    var tilt:=smoothstep(.01,.277,pour_p)*(1.-smoothstep(.739,.985,pour_p))
    var pivot:=PIVOT+Vector3(.067*tilt,.054*tilt,0.)
    _pieces[&"Carriage"].position=pivot
    var ladle: MeshInstance3D=_pieces[&"Ladle"]
    ladle.position=pivot
    ladle.rotation.z=-.938*tilt
    var pool: MeshInstance3D=_pieces[&"LadlePool"]
    pool.visible=heat_p>.39 and pour_p<.777
    pool.transform=ladle.transform
    var stream: MeshInstance3D=_pieces[&"Pour"]
    stream.visible=pour_p>.213 and pour_p<.791
    if stream.visible:
        var lip: Vector3=ladle.transform*Vector3(.321,.202,0.)
        var foot:=MOULD+Vector3.UP*(.016+.099*fill)
        var axis:=lip-foot
        stream.transform=Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1.,axis.length(),1.)),foot)
    var open:=smoothstep(0.,.221,cool_p)
    for i in 2:
        var half: MeshInstance3D=_pieces[&"ClampL" if i==0 else &"ClampR"]
        half.position=Vector3(5.391+(-.121 if i==0 else .121)*open,1.036-.242*open,-19.807)
    for i in SHAPES.size():
        var piece: MeshInstance3D=_pieces[SHAPES[i]]
        piece.visible=i==kind and fill>.0001
        piece.position=MOULD+Vector3(1.35*transfer,0.,.172*smoothstep(.871,1.,cool_p))
        piece.scale.y=maxf(.012,fill)
    _pieces[&"Jets"].visible=coolant>.01

# Only the continuous alternator turns without input, and only nearby.
func _process(delta: float) -> void:
    _acc+=delta
    if _acc<(.05 if _quality==0 else .026):
        return
    var dt:=minf(.11,_acc)
    _acc=0.
    if not _shaft or not is_visible_in_tree():
        return
    var cam:=get_viewport().get_camera_3d()
    if cam and cam.global_position.distance_squared_to(_shaft.global_position)<125.:
        _shaft.rotate_z(-2.15*dt)

