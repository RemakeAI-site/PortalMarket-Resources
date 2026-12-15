extends Node3D
## Янтарный Сад · ID 9 · «Королевская оранжерея»
## The gameplay host mounts this only for an active expedition. One stateless
## mesh kit, no retained references to the expedition/player after teardown.
const NAME := &"AmberRoyal"
const ART := "res://scripts/amg_royal_art.res"
const GRAFT := "res://scripts/amg_botany.gd"
const OPAQUE := """
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D enamel : repeat_disable, filter_linear_mipmap;
uniform float wind = .48;
uniform float wetness = .2;
uniform vec3 signal_level = vec3(.0);
uniform bool fine = true;
varying vec3 world_p;
void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    float band = floor(UV2.x+.5);
    if ((band==5.||band==6.) && UV2.y>.00001) {
        float a = TIME*(1.12+.92*wind)+dot(world_p,vec3(.132,1.27,1.82));
        VERTEX += vec3(.87*sin(a),.25*cos(1.34*a),.48*cos(a*.78))*UV2.y*(.36+.77*wind);
    } else if (band==15.) {
        float t = .74*TIME+.12*sin(2.2*TIME);
        vec2 shift=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)))*UV-UV;
        VERTEX.zy+=vec2(-shift.x,shift.y);
    }
}
void fragment() {
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    float tag=floor(UV2.x+.5);
    vec3 base=COLOR.rgb;
    vec2 k=world_p.xz*.78+world_p.y*vec2(.397,.724);
    vec3 grit=texture(patina,k*.67).rgb;
    float edge=clamp(1.-abs(dot(n,VIEW)),0.,1.);edge*=edge;
    float metal=.0,rough=.71;
    float ambient=.31;
    vec3 spill=vec3(0.);
    if (tag==0.) {
        float snow=grit.y*.097+grit.x*.146;
        if(fine)snow+=.071*(texture(patina,UV*1.74).r-.5);
        base=base*(.866+snow);
        rough=.85-.17*grit.y;
    } else if (tag==1. || tag==3. || tag==15.) {
        bool glaze=tag==3.;
        float age=smoothstep(.57,.987,grit.y*.87+grit.r*.13);
        float moist=wetness*smoothstep(.32,.85,grit.g);
        if (!glaze)base=mix(base,vec3(.134,.45,.384),age*.36);
        base*=.871+.19*grit.x+.094*grit.y-.113*moist;
        rough=(glaze?.266:.371)+age*.261-moist*.164;
        metal=glaze?.066:.445;
        spill=vec3(.19,.317,.32)*edge*(.57+.41*moist);
        ambient=.34;
    } else if (tag==2.) {
        float fibre=texture(patina,UV*vec2(.286,1.45)).b;
        base*=.722+fibre*.418+.16*grit.x;
        rough=.76-.18*fibre;
    } else if (tag==4.) {
        ambient=.985;rough=.26;
        spill=vec3(.135,.056,.021);
    } else if (tag==5. || tag==6.) {
        float g=abs(UV.x-.5);
        float rib=abs(fract(UV.y*6.-g*1.94)-.5);
        float line=1.-smoothstep(.012,.036,g);
        float pulp=smoothstep(.452,.50,rib)*(1.-smoothstep(.29,.50,g));
        base*=.853+.192*grit.r+.105*line+.06*pulp;
        spill=base*(edge*.169+.079*UV.y);
        rough=tag==6.?.536:.648;
        ambient=tag==6.?.388:.329;
    } else if (tag==7. || tag==8.) {
        float wave=sin((world_p.x+world_p.z*.63)*17.31+world_p.y*13.9+TIME*4.3);
        float white=smoothstep(.67,.997,wave*.83+grit.x*.21);
        base=mix(base,vec3(.86,1.,.922),white*.58+.17*edge);
        rough=.19;metal=.054;ambient=tag==8.?.59:.378;
    } else if (tag==9.) {
        base=texture(enamel,UV).rgb*(.95+.08*grit.x);
        ambient=.467;rough=.551;metal=.039;
    } else {
        float power=.12;
        if (tag==12.)power=signal_level.x;
        else if (tag==13.)power=signal_level.y;
        else if (tag==14.)power=signal_level.z;
        if (tag==10.) power=.278;
        float flash=.72+.26*sin(2.2*TIME+.57*world_p.y);
        spill=base*(.33*power*flash+edge*.18);
        rough=.267;ambient=.391+.134*power;
    }
    vec3 c=base*(1.-ambient*.84);
    vec3 glint=base*ambient+spill;
    if (!OUTPUT_IS_SRGB) {
        c=pow(max(c,vec3(0.)),vec3(2.2));
        glint=pow(max(glint,vec3(0.)),vec3(2.2));
    }
    ALBEDO=c;
    NORMAL=n;
    ROUGHNESS=rough;
    EMISSION=glint;
    METALLIC=metal;
    SPECULAR=.34;
}
"""
const CLEAR := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float wetness = .2;
uniform bool fine = true;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 b=min(UV,vec2(1.)-UV);
    vec2 scale=world_p.xz*.388+world_p.y*vec2(.69,.243);
    vec2 grain=texture(patina,scale).rg;
    float rim=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
    float cut=1.-smoothstep(.008,.045,min(b.x,b.y));
    float scrape=1.-smoothstep(.021,.068,abs(UV.x+.48*UV.y-.85));
    float line=scrape+.59*(1.-smoothstep(.006,.018,abs(UV.x+.48*UV.y-.759)));
    float dew=wetness*smoothstep(.736,.982,grain.x);
    vec3 light=mix(COLOR.rgb,vec3(.96,.979,.896),.22*grain.y+.51*line+.18*cut);
    float amount=.096+.248*rim*rim+.089*line+.08*cut+.078*dew+.041*grain.y;
    if(!OUTPUT_IS_SRGB)light=pow(max(light,vec3(0.)),vec3(2.2));
    ALBEDO=light;
    ALPHA=amount*(fine?1.:.77);
}
"""
var _finish: ShaderMaterial
var _crystal: ShaderMaterial
var _tier := -1
var _shapes: Dictionary = {}
var _weather := Vector2(.48,.2)
var _signals := Vector3.ZERO
var _crop: Node3D
var _shown := Vector2i(-1,-1)

static func build(_a,root: Node3D,q: int,_sample: Callable) -> Node3D:
    if not is_instance_valid(root):
        return null
    var prev := root.get_node_or_null(NodePath(NAME)) as Node3D
    if prev:
        prev.call("_quality",q)
        return prev
    var t := Time.get_ticks_usec()
    var unit := new()
    unit.name=NAME
    if not unit._install(q):
        unit.free()
        push_error("Royal Garden: missing / invalid hothouse pack: "+ART)
        return null
    root.add_child(unit)
    unit.set_meta(&"build_us",Time.get_ticks_usec()-t)
    return unit

static func quality(_app,root: Node3D,q: int) -> void:
    if not is_instance_valid(root):return
    var inst:=root if root.name==NAME else root.find_child(NAME,true,false)
    if inst:inst.call("_quality",q)

static func _tex(bytes: PackedByteArray) -> Texture2D:
    var image:=Image.new()
    if image.load_png_from_buffer(bytes)!=OK:return null
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

static func _vec(u: Array,i:=0)->Vector3:
    return Vector3(u[i],u[i+1],u[i+2])

static func _material(source:String,grain:Texture2D)->ShaderMaterial:
    var mat:=ShaderMaterial.new()
    var s:=Shader.new()
    s.code=source
    mat.shader=s
    mat.set_shader_parameter(&"patina",grain)
    return mat

func _install(q:int)->bool:
    var data:=load(ART) as Resource
    if not data or not data.has_meta(&"mounts") or not data.has_meta(&"shapes"):return false
    var kit:Array=data.get_meta(&"mounts")
    var shapes:Dictionary=data.get_meta(&"shapes")
    if kit.size()!=3 or shapes.is_empty():return false
    var patina:=_tex(data.get_meta(&"grain"))
    var plate:=_tex(data.get_meta(&"plate"))
    if not patina or not plate:return false
    _finish=_material(OPAQUE,patina)
    _finish.set_shader_parameter(&"enamel",plate)
    _crystal=_material(CLEAR,patina)
    for k:String in shapes:
        var mesh:=shapes[k] as ArrayMesh
        var item:=MeshInstance3D.new()
        item.name=k
        item.mesh=mesh
        var pane:=k.ends_with("Glass")
        item.material_override=_crystal if pane else _finish
        item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if k=="Petals" or k=="Apparatus":item.extra_cull_margin=.105
        _shapes[k]=item
        add_child(item)
    var body:=StaticBody3D.new()
    body.name=&"RoyalFloors"
    body.collision_layer=1
    body.collision_mask=0
    add_child(body)
    for row:Array in kit[0]:
        var shape:=BoxShape3D.new()
        shape.size=_vec(row,4)
        var holder:=CollisionShape3D.new()
        holder.name=row[0]
        holder.shape=shape
        holder.transform=Transform3D(Basis(_vec(row,7),_vec(row,10),_vec(row,13)),_vec(row,1))
        body.add_child(holder)
    for row:Array in kit[1]:
        var pts:=PackedVector3Array()
        for v:Array in row[1]:pts.append(_vec(v))
        var shape:=ConvexPolygonShape3D.new()
        shape.points=pts
        var holder:=CollisionShape3D.new()
        holder.name=row[0]
        holder.shape=shape
        body.add_child(holder)
    for key:String in kit[2]:
        var socket:=Marker3D.new()
        socket.name=key
        socket.position=_vec(kit[2][key])
        if key=="AmberResinMould":socket.rotation.y=PI*.5
        var stance={
            "AmberResinMould":Vector3(-19.1,.18,-.24),
            "AmberSeedArchive":Vector3(-12.32,.18,-3.40),
            "AmberRoyalPlanter":Vector3(-13.36,.18,-.12),
            "AmberBotanyScope":Vector3(-19.55,.18,-3.40)}
        if stance.has(key):socket.set_meta(&"approach",stance[key])
        add_child(socket)
    _quality(q)
    _show_cultivar(3,3,false)
    return true

func _quality(q:int)->void:
    q=clampi(q,0,2)
    if _tier==q:return
    _tier=q
    _finish.set_shader_parameter(&"fine",q>0)
    _crystal.set_shader_parameter(&"fine",q>0)
    for k:String in _shapes:
        var part:=_shapes[k] as MeshInstance3D
        var reach:=62.
        var shadow:=false
        match k:
            "Chasing":reach=[6.,13.,23.][q]
            "Tracery":reach=[0.,15.,32.][q]
            "Balusters":reach=[6.7,12.,21.][q]
            "Nectar","Cabinetry":reach=[4.65,7.6,13.][q]
            "Fixtures":reach=[7.8,14.,19.][q]
            "Apparatus":reach=[11.,18.,25.][q]
            "Ivy":reach=[12.5,20.,32.][q]
            "Court","Suites":reach=[17.,24.,35.][q]
            "Petals":reach=[14.,22.,32.][q]
            "Spring","Aerial":reach=[16.,24.,34.][q]
            "WallGlass","RoofGlass":reach=[24.,36.,53.][q]
            "UpperGalleries","Peristyle":shadow=q>=1
            "Ribs":shadow=q>=2
        part.visible=reach>0.
        part.visibility_range_end=reach
        part.visibility_range_end_margin=.8
        part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_weather(wind:float,wetness:float)->void:
    var now:=Vector2(clampf(wind,0.,1.),clampf(wetness,0.,1.))
    if now.distance_squared_to(_weather)<.00016:return
    _weather=now
    _finish.set_shader_parameter(&"wind",now.x)
    _finish.set_shader_parameter(&"wetness",now.y)
    _crystal.set_shader_parameter(&"wetness",now.y)

func set_cultivation(snapshot:Dictionary)->void:
    var state:=Vector3(float(bool(snapshot.get("archive_ready",false))),float(bool(snapshot.get("mould_ready",false))),float(bool(snapshot.get("scope_ready",false))))
    _show_cultivar(clampi(int(snapshot.get("royal_kind",3)),0,11),clampi(int(snapshot.get("royal_stage",3)),0,4),bool(snapshot.get("royal_external",false)))
    if state==_signals:return
    _signals=state
    _finish.set_shader_parameter(&"signal_level",state)

## This is a specimen display, not a crop grant or a copy of the game state.
## The host may use royal_external=true and mount its own projected crop.
func _show_cultivar(kind:int,stage:int,external:bool)->void:
    var key:=Vector2i(-1,-1) if external else Vector2i(kind,stage)
    if _shown==key:return
    _shown=key
    if is_instance_valid(_crop):
        _crop.free()
        _crop=null
    if external or not ResourceLoader.exists(GRAFT):return
    var florist:=load(GRAFT) as Script
    if not florist or not florist.has_method("cultivar"):return
    _crop=florist.cultivar(kind,stage,_tier)
    if not _crop:return
    var h:=.0
    var radius:=.0
    for item:MeshInstance3D in _crop.find_children("*","MeshInstance3D",true,false):
        var bounds:AABB=item.transform*item.get_aabb()
        h=maxf(h,bounds.end.y)
        radius=maxf(radius,maxf(absf(bounds.position.x),absf(bounds.end.x)))
        item.visibility_range_end=13.0+4.0*_tier
    _crop.scale=Vector3.ONE*minf(1.0,minf(.70/maxf(.1,h),.342/maxf(.1,radius)))
    get_node("AmberRoyalPlanter").add_child(_crop)

## Only the elevated walking surface. When two storeys overlap, the host
## selects the one nearest the saved height; a lower room is not a teleport.
static func deck_y(x:float,z:float)->float:
    if not is_finite(x) or not is_finite(z):return NAN
    if x>=-19.585 and x<=-17.04 and z>=2.3375 and z<=3.5365:return .18+1.68*(-17.04-x)/2.545
    if x>=-20.902 and x<=-19.585 and z>=2.285 and z<=3.562:return 1.86
    if x>=-20.850 and x<=-19.616 and z>=.295 and z<=2.285:return 1.86+1.26*(2.285-z)/1.99
    if x>=-20.9 and x<=-19.565 and z>=-5.249 and z<=.295:return 3.12
    if x>=-19.565 and x<=-10.4 and z>=-5.249 and z<=-4.012:return 3.12
    if x>=-11.737 and x<=-10.4 and z>=-4.012 and z<=3.551:return 3.12
    if x>=-13.309 and x<=-11.737 and z>=2.333 and z<=3.547:return 3.12+1.037*(-11.737-x)/1.572
    if x>=-16.64 and x<=-13.309 and z>=2.291 and z<=3.553:return 4.157
    return NAN
