extends Node3D
## Great Copper Forge, destination 6. Decorative production feedback only:
## all materials, stations and progress are owned by the gameplay module.
const FORMS := "res://scripts/cpr_foundry_atlas.res"
const DECK := 5.10
const FOOT := -22.92
const TOP := -15.28
const STAGES := [&"idle", &"prep", &"heat", &"cast", &"cool", &"dispatch"]
const EYE := Vector3(4.70,11.40,-21.55)
const FAN := Vector3(9.006,2.137,-13.125)
var _parts := {}
var _mat:ShaderMaterial
var _grade := 1
var _stage:StringName = &"idle"
var _progress := 0.
var _pressure := false
var _power := .0
var _heat := .0
var _tap := .0
var _water := .0
var _phase := .0
var _belt := .0
var _next := .0
var _throttle := .0
var _near := true
var _rig := .0
var _time := .0
var _spray:ShaderMaterial
var _mist:MultiMeshInstance3D

static func build(_a,root:Node3D,q:int,_height:Callable) -> Node3D:
    var existing:=root.get_node_or_null("GreatCopperForge")
    if existing:
        existing.set_quality(q)
        return existing
    var forge:=new()
    forge.name="GreatCopperForge"
    root.add_child(forge)
    forge._fit()
    forge._install(q)
    return forge

static func quality(_a,root:Node3D,q:int) -> void:
    var forge:=root.get_node_or_null("GreatCopperForge")
    if forge: forge.set_quality(q)

func _body(tag:String)->StaticBody3D:
    var b:=StaticBody3D.new()
    b.name=tag
    b.collision_mask=0
    add_child(b)
    return b

func _shape(body:StaticBody3D,primitive:Shape3D,p:Vector3,rx:float=0.)->void:
    var hit:=CollisionShape3D.new()
    hit.shape=primitive
    hit.position=p
    hit.rotation.x=rx
    body.add_child(hit)

func _box(body:StaticBody3D,p:Vector3,size:Vector3,rx:float=0.)->void:
    var primitive:=BoxShape3D.new()
    primitive.size=size
    _shape(body,primitive,p,rx)

func _column(body:StaticBody3D,p:Vector3,r:float,h:float)->void:
    var primitive:=CylinderShape3D.new()
    primitive.radius=r
    primitive.height=h
    _shape(body,primitive,p)

func _fence(body:StaticBody3D,x1:float,z1:float,x2:float,z2:float)->void:
    _box(body,Vector3((x1+x2)*.5,DECK+.463,(z1+z2)*.5),Vector3(absf(x2-x1)+.08,1.04,absf(z2-z1)+.08))

func _stairs(body:StaticBody3D)->void:
    # The physics surface is continuous, against the visual nosings. Its
    # guard rails terminate vertically, so a capsule never hits a spur.
    var angle:float=-atan2(DECK,TOP-FOOT)
    var axis:=Vector3.UP.rotated(Vector3.RIGHT,angle)
    var length:=Vector2(DECK,TOP-FOOT).length()
    var centre:=Vector3(-.01,DECK*.5,(FOOT+TOP)*.5)
    _box(body,centre-axis*.104,Vector3(1.704,.208,length+.008),angle)
    for s:float in [-1.,1.]:
        var x:float=-.01+s*.815
        var pts:=PackedVector3Array()
        for dx:float in [-.066,.066]:
            for p:Vector2 in [Vector2(-.26,FOOT),Vector2(.982,FOOT),Vector2(DECK+.982,TOP),Vector2(DECK-.26,TOP)]:
                pts.append(Vector3(x+dx,p.x,p.y))
        var border:=ConvexPolygonShape3D.new()
        border.points=pts
        _shape(body,border,Vector3.ZERO)
        _box(body,Vector3(x,2.45,-15.16),Vector3(.153,4.99,.219))
    # No head-clearance trap under the bottom steps. Side doorway stays open.
    var lower:=ConvexPolygonShape3D.new()
    var back:=PackedVector3Array()
    for x:float in [-.89,.87]:
        for p:Vector2 in [Vector2(-.113,-22.769),Vector2(-.11,-19.786),Vector2(1.83,-19.786)]:
            back.append(Vector3(x,p.x,p.y))
    lower.points=back
    _shape(body,lower,Vector3.ZERO)
    _box(body,Vector3(.116,DECK-.163,-14.336),Vector3(2.048,.326,1.901))
    _fence(body,-.847,TOP,-.847,-13.49)
    _fence(body,-.847,-13.49,9.94,-13.49)
    _fence(body,1.08,TOP,1.08,-21.035)
    _fence(body,9.94,-13.49,9.94,-21.035)
    _fence(body,1.08,-21.035,2.24,-21.035)
    _fence(body,6.50,-21.035,9.94,-21.035)
    for x:float in [2.24,6.50]:_fence(body,x,-21.035,x,-19.65)
    _fence(body,2.24,-19.65,6.50,-19.65)

func _fit()->void:
    var shell:=_body("CastingHall")
    _box(shell,Vector3(5.50,-.122,-17.315),Vector3(9.18,.276,7.85))
    _box(shell,Vector3(5.50,4.875,-17.315),Vector3(9.22,.45,7.90))
    for x:float in [1.00,10.00]:
        _box(shell,Vector3(x,2.35,-14.437),Vector3(.62,4.8,1.92))
        _box(shell,Vector3(x,2.35,-19.818),Vector3(.62,4.8,2.798))
        _box(shell,Vector3(x,3.983,-16.90),Vector3(.38,1.48,3.11))
    for x:float in [1.993,9.007]:
        _box(shell,Vector3(x,2.343,-13.483),Vector3(1.989,4.771,.85))
    _box(shell,Vector3(5.5,3.994,-13.483),Vector3(5.061,1.336,.825))
    _box(shell,Vector3(4.143,2.337,-21.196),Vector3(6.303,4.756,.464))
    _box(shell,Vector3(9.83,2.337,-21.196),Vector3(.463,4.756,.464))
    _box(shell,Vector3(8.456,3.972,-21.177),Vector3(2.35,1.556,.441))
    _stairs(_body("InspectionWalk"))
    var tower:=_body("HearthAndReceiving")
    _column(tower,Vector3(4.70,6.03,-25.55),3.247,12.4)
    _column(tower,Vector3(1.999,8.,-28.06),1.137,16.3)
    _column(tower,Vector3(6.77,8.,-28.203),.827,16.3)
    _box(tower,Vector3(1.227,6.86,-23.985),Vector3(.865,13.98,1.05))
    _box(tower,Vector3(8.852,6.6,-25.013),Vector3(1.349,13.4,1.26))
    _box(tower,Vector3(9.68,.962,-26.727),Vector3(4.49,2.005,3.266))
    _column(tower,Vector3(8.926,4.49,-27.838),.974,9.04)
    _column(tower,Vector3(10.924,3.64,-27.836),.912,7.345)
    _box(tower,Vector3(12.431,1.424,-21.80),Vector3(.278,2.911,.954))
    _box(tower,Vector3(7.186,3.109,-21.814),Vector3(10.673,.449,.944),0.)
    _box(tower,Vector3(9.633,5.864,-19.41),Vector3(1.134,1.565,1.113))
    _box(tower,Vector3(9.313,5.407,-20.421),Vector3(.625,.657,1.263))
    _box(tower,Vector3(4.39,6.296,-20.767),Vector3(3.97,2.476,1.46))

func _install(q:int)->void:
    var kit:=load(FORMS) as Resource
    if not kit:
        push_error("Great Copper Forge data missing: "+FORMS)
        return
    var meshes:Dictionary=kit.get_meta("meshes")
    var grain:=ImageTexture.create_from_image(kit.get_meta("grain"))
    _mat=ShaderMaterial.new()
    _mat.resource_name="Charred copper, planished steel and furnace glass"
    _mat.shader=preload("res://scripts/cpr_foundry_finish.gdshader")
    _mat.set_shader_parameter(&"patina",grain)
    for key:String in meshes:
        var piece:=MeshInstance3D.new()
        piece.name=key
        piece.mesh=meshes[key]
        piece.material_override=_mat
        piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(piece)
        _parts[key]=piece
    _parts.ShadowMass.material_override=null
    _parts.Governor.position=EYE
    _parts.VentFan.position=FAN
    _parts.TransferLoad.custom_aabb=AABB(Vector3(1.813,2.62,-22.168),Vector3(10.451,1.43,.803))
    _rig_pose()
    _steam(grain)
    _labels()
    set_quality(q)

func set_quality(q:int)->void:
    _grade=clampi(q,0,2)
    if not _mat:return
    _mat.set_shader_parameter(&"tier",_grade)
    if _mist:_mist.multimesh.visible_instance_count=[8,14,20][_grade]
    for piece:MeshInstance3D in _parts.values():
        piece.lod_bias=[.52,.91,1.24][_grade]
    # Keep the large hopper under the railway outlet at ALL distances;
    # only small cargo and deep interior trims can be culled independently.
    for key:String in ["TransferLoad","ShopFloor"]:
        _parts[key].visibility_range_end=[14.,21.,27.][_grade]
        _parts[key].visibility_range_end_margin=1.
    _parts.ShadowMass.visible=_grade>0
    _parts.ShadowMass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    _parts.Foundations.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _grade>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _label(tag:String,p:Vector3,scale_px:float,title:String,col:String,reach:float)->void:
    var l:=Label3D.new()
    l.name=tag
    l.pixel_size=scale_px
    l.position=p
    l.text=title
    l.font_size=56
    l.modulate=Color(col)
    l.outline_size=3
    l.outline_modulate=Color("241812")
    l.double_sided=false
    l.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
    l.visibility_range_end=reach
    l.visibility_range_end_margin=.9
    add_child(l)

func _labels()->void:
    _label("HearthName",Vector3(5.50,4.007,-12.987),.00650,"ВЕЛИКАЯ МЕДНАЯ КУЗНЯ","ffdead",38.)
    _label("FurnaceCode",Vector3(1.986,1.658,-12.951),.00429,"М 06","ffeec9",12.)
    _label("QuenchCode",Vector3(10.456,.507,-24.98),.0021,"ОХЛАЖДЕНИЕ","fce6c1",8.4)
    _label("TapWarning",Vector3(4.37,5.589,-19.502),.00265,"ГОРЯЧИЙ СЛИВ","ffbf72",7.4)

func set_production(stage:String,progress:float,pressure:bool)->void:
    var tag:=StringName(stage)
    _stage=tag if tag in STAGES else &"idle"
    _progress=clampf(progress,0.,1.) if is_finite(progress) else 0.
    _pressure=pressure

func _process(dt:float)->void:
    if not _mat or not is_visible_in_tree():return
    _next-=dt
    if _next<=0.:
        _next=.31
        var cam:=get_viewport().get_camera_3d()
        _near=not cam or to_local(cam.global_position).distance_squared_to(Vector3(5.,3.,-19.7))<360.
    var next_power:=1. if _pressure else 0.
    if is_zero_approx(_rig) and is_zero_approx(_power) and not _pressure and is_zero_approx(_heat) and is_zero_approx(_tap) and is_zero_approx(_water):return
    _throttle+=dt
    if not _near and _throttle<.067:return
    var step:=minf(.16,_throttle)
    _throttle=0.
    _power=move_toward(_power,next_power,step*1.77)
    var furnace:=.0
    var pouring:=.0
    var cooling:=.0
    if _pressure:
        match _stage:
            &"prep":furnace=.14+.09*_progress
            &"heat":furnace=.29+.71*_progress
            &"cast":
                furnace=1.-.14*_progress
                pouring=smoothstep(.06,.274,_progress)*(1.-smoothstep(.77,.988,_progress))
            &"cool":
                furnace=.81-.61*_progress
                cooling=smoothstep(.06,.34,_progress)*(1.-smoothstep(.78,.996,_progress))
            &"dispatch":furnace=.18
    _heat=move_toward(_heat,furnace,step*1.34)
    _tap=move_toward(_tap,pouring,step*2.71)
    _water=move_toward(_water,cooling,step*2.31)
    _mat.set_shader_parameter(&"power",_power)
    _mat.set_shader_parameter(&"heat",_heat)
    _mat.set_shader_parameter(&"tapping",_tap)
    _mat.set_shader_parameter(&"quencher",_water)
    _phase=fmod(_phase+step*_power*(.31+1.04*_heat),TAU*20.)
    _parts.Governor.rotation.z=-_phase
    if _near:_parts.VentFan.rotation.z=_phase*6.4
    _time=fmod(_time+step*_power,2048.)
    _mat.set_shader_parameter(&"flow_time",_time)
    if _spray:
        _spray.set_shader_parameter(&"exhaust",_power*.45+_heat*.55)
        _spray.set_shader_parameter(&"quench",_water)
    var goal:=.0
    if _pressure:
        match _stage:
            &"prep":
                goal=.16+.51*_progress
                _belt=fmod(_belt+step*.206*(1.-smoothstep(.83,.997,_progress)),1.)
                _mat.set_shader_parameter(&"conveyor",_belt)
            &"heat":goal=.67+.33*_progress
            &"cast":goal=1.-.12*_progress
            &"cool":goal=.88-.58*_progress
            &"dispatch":goal=.3*(1.-_progress)
    _rig=move_toward(_rig,goal,step*.321)
    _rig_pose()

func _rig_pose()->void:
    var travel:=smoothstep(.06,.88,_rig)
    var drop:=1.96+3.58*(1.-sin(travel*PI))
    var hook:=Vector3(13.85-travel*3.12,13.421,-25.013)
    _parts.Trolley.position=hook+Vector3.UP*.248
    _parts.HoistLine.position=hook
    _parts.HoistLine.scale=Vector3(1.,drop,1.)
    _parts.Grab.position=hook-Vector3.UP*drop
    _parts.FurnaceLift.position=Vector3(8.852,4.043+7.148*travel,-24.057)
    _parts.Spillways.visible=_tap>.008
    _parts.TransferLoad.visible=_pressure and _stage==&"prep" and _progress<.998
    if _mist:_mist.visible=_power>.003 or _water>.003

# Local pressure breaths and short quench puffs, not a full particle
# simulation. One billboard batch; all other surfaces stay opaque.
const STEAM := """
shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform sampler2D patina : repeat_enable,filter_linear;
uniform float exhaust=0.;
uniform float quench=0.;
varying float fog;
varying float phase;
void vertex(){
    float id=float(INSTANCE_ID);
    float seed=fract(id*.618);
    float type=mod(id,4.);
    bool cooling=type>1.5;
    float t=fract(TIME*(cooling?.67:.378)+seed*.7);
    fog=sin(t*3.14159)*(cooling?quench*.346:exhaust*.242);
    phase=t+seed;
    vec3 shift=vec3(t*(.4+.76*seed),t*(1.5+1.49*seed),.27*(seed-.5)*t);
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
    VERTEX=VERTEX*(.34+t*1.21)+(vec4(shift,0.)*INV_VIEW_MATRIX).xyz;
}
void fragment(){
    float grain=texture(patina,UV*.747+vec2(.056,-.117)*phase).r;
    float r=length(UV-.5);
    ALBEDO=vec3(.86,.847,.764);
    ALPHA=fog*(1.-smoothstep(.049,.483,r))*(grain+.5);
}
"""

func _steam(grain:Texture2D)->void:
    _spray=ShaderMaterial.new()
    _spray.shader=Shader.new()
    _spray.shader.code=STEAM
    _spray.set_shader_parameter(&"patina",grain)
    var quad:=QuadMesh.new()
    quad.size=Vector2(1.73,1.5)
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=quad
    mm.instance_count=20
    var vents:=[Vector3(1.999,22.981,-28.06),Vector3(6.77,19.89,-28.203),Vector3(8.926,9.027,-27.838),Vector3(10.924,7.286,-27.836)]
    for i in 20:mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,vents[i%4]))
    _mist=MultiMeshInstance3D.new()
    _mist.name="FlueBreath"
    _mist.multimesh=mm
    _mist.custom_aabb=AABB(Vector3(.16,6.39,-29.773),Vector3(13.82,21.44,3.901))
    _mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _mist.material_override=_spray
    _mist.visible=false
    add_child(_mist)
