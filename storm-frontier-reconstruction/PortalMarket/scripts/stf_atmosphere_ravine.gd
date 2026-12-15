extends RefCounted
## Progressive single-batch rain cover. From a platform the apparent bank
## stays at a physical location and slides past the basalt strata.
const MIST:=preload("res://scripts/stf_atmosphere_cataract.gdshader")
const RAIN:=preload("res://scripts/stf_atmosphere_sleet.gdshader")
const ORIGINALS:=[236,524,992]
var drops:MultiMeshInstance3D
var _rain:ShaderMaterial
var _banners:MeshInstance3D
var _flats:Array[MeshInstance3D]=[]
var _vapor:Array[ShaderMaterial]=[]
var _last_tier:=-1

func mount(parent:Node3D,shear:Texture2D)->void:
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=QuadMesh.new()
    mm.instance_count=ORIGINALS[2]
    var rng:=RandomNumberGenerator.new()
    rng.seed=8131743
    for i in mm.instance_count:
        mm.set_instance_transform(i,Transform3D.IDENTITY)
        mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    mm.custom_aabb=AABB(Vector3(-37,-11,-47),Vector3(74,38,78))
    _rain=ShaderMaterial.new()
    _rain.shader=RAIN
    _rain.render_priority=4
    drops=MultiMeshInstance3D.new()
    drops.name="Порыв"
    drops.multimesh=mm
    drops.material_override=_rain
    drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    drops.hide()
    parent.add_child(drops)
    for k in 3:
        var patch:=PlaneMesh.new()
        patch.size=Vector2(12.,9.2)
        patch.subdivide_width=14
        patch.subdivide_depth=12
        var item:=_pane(parent,shear,float([.01,.57,1.][k]),-8+k)
        item.mesh=patch
        item.position.y=[-14.2,-5.7,-1.96][k]
        item.extra_cull_margin=1.5
        _flats.append(item)
    _banners=_pane(parent,shear,-1.,-10)
    _banners.mesh=_ribbons()

func _pane(owner:Node3D,shear:Texture2D,bias:float,order:int)->MeshInstance3D:
    var mat:=ShaderMaterial.new()
    mat.shader=MIST
    mat.set_shader_parameter(&"shear",shear)
    mat.set_shader_parameter(&"height_bias",bias)
    mat.render_priority=order
    _vapor.append(mat)
    var piece:=MeshInstance3D.new()
    piece.name="Вирга" if bias<0 else "Перевал %d"%order
    piece.material_override=mat
    piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    owner.add_child(piece)
    return piece

func _ribbons()->ArrayMesh:
    # Not a cylinder or map-edge wall. These curved rain shadows have
    # gaps and grade out well above and below each of the valleys.
    var pt:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var col:=PackedColorArray()
    var ix:=PackedInt32Array()
    var id:=0
    for band:Vector4 in [Vector4(-1.22,.72,33.,16.),Vector4(-.59,.66,44.,20.),
        Vector4(.627,.73,40.,24.),Vector4(1.39,.628,31.,17.),
        Vector4(2.24,1.07,36.,29.),Vector4(3.16,.863,26.,12.),Vector4(-2.31,.84,36.,18.)]:
        for i in 12:
            var u:=i/11.
            var a:=band.x+(u-.5)*band.y
            var x:=band.z*sin(a)
            var z:=-8.-band.z*cos(a)
            var first:=pt.size()
            for v:int in 2:
                pt.append(Vector3(x+3.5*(1.-v),lerpf(-12.,band.w,v),z+1.3*(1.-v)))
                uv.append(Vector2(u,float(v)))
                col.append(Color(id*.14,0.,0.,1.))
            if i>0:ix.append_array(PackedInt32Array([first-2,first-1,first,first,first-1,first+1]))
        id+=1
    var m:=ArrayMesh.new()
    var a:=[]
    a.resize(Mesh.ARRAY_MAX)
    a[Mesh.ARRAY_VERTEX]=pt
    a[Mesh.ARRAY_COLOR]=col
    a[Mesh.ARRAY_TEX_UV]=uv
    a[Mesh.ARRAY_INDEX]=ix
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    return m

func show(t:float,drift:float,wind:float,storm:float,rain:float,shelter:float,flash:float,tier:int,mode:int,eye:Vector3)->void:
    if tier!=_last_tier:
        _last_tier=tier
        for mat in _vapor:mat.set_shader_parameter(&"tier",tier)
    var grade:=clampi(tier,0,2)
    var high:=Vector2(eye.x,eye.z).length() < 12.5
    for i in _flats.size():
        _flats[i].visible=high and (i!=1 or grade>0)
    _banners.visible=grade>0 or rain>.14
    var air:=Vector4(drift*.176,storm,flash,rain)
    for mat in _vapor:mat.set_shader_parameter(&"pressure",air)
    drops.visible=mode>0 and rain>.023 and shelter<.987
    if not drops.visible:return
    var budget:=int(ORIGINALS[grade]) if mode==2 else int(ORIGINALS[grade]*.592)
    if drops.multimesh.visible_instance_count!=budget:drops.multimesh.visible_instance_count=budget
    _rain.set_shader_parameter(&"fall",Vector4(t,drift,.7+5.8*wind,rain*(1.-shelter)))
    _rain.set_shader_parameter(&"mood",Vector2(flash,1. if mode==2 else .75))
