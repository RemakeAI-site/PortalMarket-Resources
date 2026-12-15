extends RefCounted
## Three bounded batches, one update source. No emitters or per-grain Nodes.
const VEIL:=preload("res://scripts/amg_atmosphere_veil.gdshader")
const SILK:=preload("res://scripts/amg_atmosphere_silk.gdshader")
const RAIN:=preload("res://scripts/amg_atmosphere_rain.gdshader")
const DROPS:=[134,289,476]
const GRAINS:=[124,282,476]
const STREAMS:=[
    # x,y,z, width, reach, kind (beam / mist / low luminous vapour)
    [-1.89,.29,1.8,1.68,6.70,.0],[.94,.37,-3.95,.94,5.49,.0],
    [5.1,.18,8.48,1.48,5.21,.0],[-13.49,1.74,-21.59,2.1,8.87,.0],
    [-17.43,.34,-1.34,1.02,5.86,.0],[13.17,.71,-2.61,1.05,4.35,.0],
    [2.78,-2.86,-19.58,.74,4.24,.0],[13.84,.93,-24.94,1.79,6.08,.0],
    [-5.47,.07,2.4,6.4,1.53,.61],[9.25,.04,5.32,6.3,1.3,.61],
    [-.85,-2.69,-19.52,4.69,.71,.99],[15.11,.96,-25.17,6.82,1.42,.61],
    [-2.46,.27,2.11,.56,6.32,.0],[.36,.41,-4.29,1.32,5.41,.0],
    [8.98,.43,7.94,.91,4.26,.0],[-15.98,.72,-20.56,1.53,7.54,.0],
    [-12.96,.29,-2.62,1.7,4.77,.0],[15.75,.41,-4.49,.78,5.02,.0],
    [16.12,.66,-25.08,.81,4.69,.0],[-7.11,.44,8.31,1.74,5.33,.0],
    [-8.39,.16,7.21,6.2,1.59,.61],[-13.49,.81,-18.96,6.67,1.12,.61],
    [16.95,.31,5.09,5.79,1.07,.61],[6.26,-2.49,-19.9,3.98,.86,.99],
    [2.91,.09,-.36,5.64,1.36,.61],[-1.88,.41,-12.24,5.17,1.15,.61]]
const HAUNTS:=[
    Vector4(-2.2,2.38,4.,.1),Vector4(.75,2.,5.,.1),Vector4(-1.1,1.39,11.38,.26),
    Vector4(.89,2.49,11.48,.21),Vector4(4.2,1.66,6.28,.34),Vector4(-6.43,1.69,7.42,.24),
    Vector4(9.98,1.72,6.53,.24),Vector4(-11.45,1.83,1.27,.15),Vector4(12.45,1.65,1.08,.14),
    Vector4(-3.87,-1.48,-19.83,.98),Vector4(-.44,-1.38,-19.73,.97),
    Vector4(-13.36,3.10,-21.19,.25),Vector4(-13.28,5.92,-23.32,.28),
    Vector4(-17.51,2.16,-21.37,.35),Vector4(15.62,2.58,-24.46,.76),
    Vector4(12.76,1.93,-25.16,.82),Vector4(16.42,2.16,-23.79,.74)]
var _rays:MultiMeshInstance3D
var _gold:MultiMeshInstance3D
var _drops:MultiMeshInstance3D
var _dust:ShaderMaterial
var _glint:ShaderMaterial
var _summer:ShaderMaterial
var _prev:=-1

static func _brush(parent:Node3D,title:String,art:Shader,limit:int,priority:int)->MultiMeshInstance3D:
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=QuadMesh.new()
    mm.instance_count=limit
    mm.custom_aabb=AABB(Vector3(-33.,-8.,-41.),Vector3(66.,41.,66.))
    var mat:=ShaderMaterial.new()
    mat.shader=art
    mat.render_priority=priority
    var inst:=MultiMeshInstance3D.new()
    inst.name=title
    inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    inst.multimesh=mm
    inst.material_override=mat
    parent.add_child(inst)
    return inst

func mount(parent:Node3D,level:Node,velvet:Texture2D)->void:
    var rng:=RandomNumberGenerator.new()
    rng.seed=16272291
    _rays=_brush(parent,"Sunwoven",VEIL,STREAMS.size(),-1)
    _dust=_rays.material_override as ShaderMaterial
    _dust.set_shader_parameter(&"silk",velvet)
    for i in STREAMS.size():
        var row:Array=STREAMS[i]
        _rays.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(row[0],row[1],row[2])))
        _rays.multimesh.set_instance_custom_data(i,Color(row[3],row[4],row[5],rng.randf()))
    var emit:Array[Vector4]=[]
    for p:Vector4 in HAUNTS:emit.append(p)
    var orchard:=level.find_child("AmberBotany",true,false)
    if orchard:
        for n:Node in orchard.get_children():
            if n is Marker3D and String(n.name).begins_with("AmberBloom"):
                var kind:=int(n.get_meta(&"kind",-1))
                var p:Vector3=n.position
                emit.append(Vector4(p.x,p.y-.17,p.z,.72 if kind==9 or kind==11 else .26))
    _gold=_brush(parent,"FlowerDust",SILK,GRAINS[2],2)
    _glint=_gold.material_override as ShaderMaterial
    for i in GRAINS[2]:
        var at:Vector4=emit[i%emit.size()]
        var radius:float=.29 if at.w>.89 else .92
        var local:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.72,.52),rng.randf_range(-1.,1.))*radius
        var pos:=Vector3(at.x,at.y,at.z)+local
        _gold.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
        _gold.multimesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),at.w,rng.randf()))
    _drops=_brush(parent,"SummerRain",RAIN,DROPS[2],1)
    _summer=_drops.material_override as ShaderMaterial
    _drops.hide()
    for i in DROPS[2]:
        _drops.multimesh.set_instance_transform(i,Transform3D.IDENTITY)
        _drops.multimesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))

func show(t:float,travel:float,sun:Vector3,wind:float,dusk:float,rain:float,
        dew:float,mist:float,breeze:float,tier:int,quiet:bool)->void:
    var grade:=0 if quiet else tier
    if grade!=_prev:
        _prev=grade
        _gold.multimesh.visible_instance_count=GRAINS[grade]
        _drops.multimesh.visible_instance_count=DROPS[grade]
        _rays.multimesh.visible_instance_count=12 if grade==0 else STREAMS.size()
    var beams:=(1.-rain*.86)*(1.-dusk)*(.67+.52*dew+.35*mist)
    _dust.set_shader_parameter(&"lamp",Vector4(sun.x,sun.y,sun.z,beams))
    _dust.set_shader_parameter(&"layer",Vector4(t,dew,mist,dusk))
    _glint.set_shader_parameter(&"passage",Vector4(t,wind,dusk,rain))
    _glint.set_shader_parameter(&"density",Vector3(breeze,mist,.51 if quiet else 1.))
    _drops.visible=rain>.018
    if _drops.visible:
        _summer.set_shader_parameter(&"descent",Vector4(t,travel,wind,rain*(.48 if quiet else 1.)))
