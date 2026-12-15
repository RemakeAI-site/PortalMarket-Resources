extends RefCounted
## Грозовой Предел / Каменный орган. Only in the ID8 expedition pack.
## Ten terrain sectors, two shared opaque materials and a static collision owner;
## no game clock changes, copy of terrain, per-rock script or idle process.
const GROUP := &"StormGeology"
const CHOIR := "res://scripts/stf_geology_choir.res"
const STONE := "res://scripts/stf_geology.gdshader"

class Choir extends Node3D:
    # One world-local weather target, no per-stone processing. The two
    # palette materials always represent the same rainfall.
    var applied_wetness:=-2.0
    func set_wetness(value:float)->void:
        var rain:=clampf(value,0.,1.) if is_finite(value) else .57
        if is_equal_approx(applied_wetness,rain):return
        applied_wetness=rain
        for skin:ShaderMaterial in get_meta(&"stf_geology_materials",[]):
            skin.set_shader_parameter(&"wetness",rain)

# Most of the time the chart and the bake are identical: no vertex copy.
# Just the scattered angular debris follows a changed terrain sampler; the
# hero arch is one structure with buried roots and a protected opening.
static func _seat(mesh:ArrayMesh, height:Callable)->ArrayMesh:
    if not mesh.has_meta(&"ties"):return mesh
    var ties:PackedVector3Array=mesh.get_meta(&"ties")
    var cut:PackedInt32Array=mesh.get_meta(&"cuts")
    var patch:=[]
    var p:=PackedVector3Array()
    for j in ties.size():
        var ref:=ties[j]
        var offset:=float(height.call(ref.x,ref.z))-ref.y
        if absf(offset)<.002:continue
        if patch.is_empty():
            patch=mesh.surface_get_arrays(0)
            p=patch[Mesh.ARRAY_VERTEX]
        for i in range(cut[j],cut[j+1]):p[i].y+=offset
    if patch.is_empty():return mesh
    patch[Mesh.ARRAY_VERTEX]=p
    var result:=ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,patch,[],mesh.get_meta(&"fallback_lod"))
    result.set_meta(&"kind","toe")
    result.set_meta(&"lod",mesh.get_meta(&"lod"))
    result.resource_name=mesh.resource_name
    return result

static func build(_a,root:Node3D,q:int,height:Callable)->Node3D:
    if not is_instance_valid(root) or not height.is_valid():return null
    var prior:=root.get_node_or_null(NodePath(GROUP)) as Node3D
    if prior:return prior
    var kit:=load(CHOIR) as Resource
    if not kit or not kit.has_meta(&"tiles"):
        push_error("Storm geology missing: "+CHOIR)
        return null
    var mount:=Choir.new()
    mount.name=GROUP
    root.add_child(mount)
    var image:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,kit.get_meta(&"strata"))
    image.generate_mipmaps()
    var skin:=ShaderMaterial.new()
    skin.resource_name="STF_BASALT"
    skin.shader=load(STONE)
    skin.set_shader_parameter(&"grain",ImageTexture.create_from_image(image))
    var remote:=ShaderMaterial.new()
    remote.resource_name="STF_BASALT_DISTANT"
    remote.shader=skin.shader
    remote.set_shader_parameter(&"grain",skin.get_shader_parameter(&"grain"))
    remote.set_shader_parameter(&"distant",true)
    mount.set_meta(&"stf_geology_materials",[skin,remote])
    mount.set_wetness(.57)
    for tile:ArrayMesh in kit.get_meta(&"tiles"):
        var item:=MeshInstance3D.new()
        var kind:String=tile.get_meta(&"kind")
        item.name=tile.resource_name
        item.mesh=_seat(tile,height)
        item.material_override=remote if kind=="remote" or kind=="isle" else skin
        item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mount.add_child(item)
    var body:=StaticBody3D.new()
    body.name="ColumnJoints"
    body.collision_layer=1
    body.collision_mask=0
    mount.add_child(body)
    for shell:ConvexPolygonShape3D in kit.get_meta(&"shells"):
        var hull:=CollisionShape3D.new()
        hull.name=shell.resource_name
        hull.position=shell.get_meta(&"pose")
        hull.shape=shell
        body.add_child(hull)
    var markers:Dictionary=kit.get_meta(&"tips")
    for tag:String in markers:
        var anchor:=Marker3D.new()
        anchor.name=tag
        anchor.position=markers[tag]
        mount.add_child(anchor)
    quality(null,root,q)
    return mount

static func quality(_app,root:Node3D,q:int)->void:
    if not is_instance_valid(root):return
    var mount:=root.get_node_or_null(NodePath(GROUP))
    if not mount:return
    var grade:=clampi(q,0,2)
    for item in mount.get_children():
        if not item is MeshInstance3D:continue
        var kind:String=item.mesh.get_meta(&"kind")
        item.lod_bias=[.23,.56,1.14][grade]
        if kind=="toe":
            item.visibility_range_end=[10.8,16.9,22.4][grade]
            item.visibility_range_end_margin=1.5
        if item.name==&"BasaltColonnade":
            item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if grade>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for skin:ShaderMaterial in mount.get_meta(&"stf_geology_materials"):
        skin.set_shader_parameter(&"fine",grade>0)
