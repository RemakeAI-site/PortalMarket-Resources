extends RefCounted

## ID 6 • the Earthen Choir. The red beds, chalcopyrite lenses and fault
## surfaces share a single opaque finish. Never load them in the store or menu.
const CHOIR := "res://scripts/cpr_geology_choir.res"
const FINISH := "res://scripts/cpr_geology.gdshader"
const GROUP := &"CopperGeology"
const HITS := &"Bedrock"

# The normal path is a zero-copy terrain match. A changed ground sampler can
# still seat each individual piece: the mesh resource itself remains immutable.
static func _seat(mesh: ArrayMesh, height: Callable) -> ArrayMesh:
    var ties:PackedVector3Array=mesh.get_meta(&"ties")
    var cuts:PackedInt32Array=mesh.get_meta(&"cuts")
    var arr:=[]
    var p:=PackedVector3Array()
    for j in ties.size():
        var anchor:=ties[j]
        var rise:=float(height.call(anchor.x,anchor.z))-anchor.y
        if absf(rise)<.0005: continue
        if arr.is_empty():
            arr=mesh.surface_get_arrays(0)
            p=arr[Mesh.ARRAY_VERTEX]
        for i in range(cuts[j],cuts[j+1]):
            p[i].y+=rise
    if arr.is_empty(): return mesh
    arr[Mesh.ARRAY_VERTEX]=p
    var copy:=ArrayMesh.new()
    copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
    copy.resource_name=mesh.resource_name
    return copy

static func build(_a, root:Node3D, q:int, height:Callable) -> Node3D:
    if not is_instance_valid(root): return null
    var prior:=root.get_node_or_null(NodePath(GROUP)) as Node3D
    if prior: return prior
    if not height.is_valid() or not ResourceLoader.exists(CHOIR) or not ResourceLoader.exists(FINISH): return null
    var kit:=load(CHOIR) as Resource
    if not kit: return null
    var mount:=Node3D.new()
    mount.name=GROUP
    root.add_child(mount)
    var rock:=ShaderMaterial.new()
    rock.resource_name="Cu | bedding, copper and malachite"
    rock.shader=load(FINISH)
    rock.set_shader_parameter(&"delta",ImageTexture.create_from_image(kit.get_meta(&"atlas")))
    # Use the actual basin surface on the narrow aprons. Their barycentric
    # vertex attributes are sampled from the terrain during the offline bake.
    var basin:=root.get_node_or_null("OxideBasin") as MeshInstance3D
    for mesh:ArrayMesh in kit.get_meta(&"tiles"):
        var layer:=MeshInstance3D.new()
        layer.name=mesh.resource_name
        layer.mesh=_seat(mesh,height)
        if layer.name==&"Footslope" and basin and basin.material_override:
            layer.material_override=basin.material_override
        else:
            layer.material_override=rock
        layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mount.add_child(layer)
    var outcrop:=StaticBody3D.new()
    outcrop.name=HITS
    outcrop.collision_layer=1
    outcrop.collision_mask=0
    for row:Array in kit.get_meta(&"shells"):
        var shape:=CollisionShape3D.new()
        var support:Vector3=row[1]
        shape.name=row[0]
        shape.position=Vector3(support.x,height.call(support.x,support.z),support.z)
        shape.shape=row[2]
        outcrop.add_child(shape)
    mount.add_child(outcrop)
    quality(null,root,q)
    return mount

static func quality(_app, root:Node3D, q:int) -> void:
    if not is_instance_valid(root): return
    var mount:=root.get_node_or_null(NodePath(GROUP))
    if not mount: return
    var tier:=clampi(q,0,2)
    var skin:ShaderMaterial
    for tile in mount.get_children():
        if not tile is MeshInstance3D or tile.name==&"Footslope": continue
        var detail:=tile.name.begins_with("Wash")
        tile.lod_bias=([.025,.085,.211][tier] if not detail else [.094,.18,.35][tier])
        if detail:
            tile.visibility_range_end=[15.,22.,29.][tier]
            tile.visibility_range_end_margin=1.4
        if not skin:
            skin=tile.material_override as ShaderMaterial
            if skin: skin.set_shader_parameter(&"fine",tier>0)
