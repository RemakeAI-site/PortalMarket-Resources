extends RefCounted
## The Flood-Line Quarter. The meshes, UVs, pigments, silhouettes and static
## physics layout are baked offline from original authoring/main.py.
## Mount exclusively under the Sunken Harbor pack, never in the shop.
const KEY := "SunkenTown"
const MODEL := "res://scripts/sun_town.res"
const FINISH := "res://scripts/sun_town.gdshader"

static func build(_a, root:Node3D, q:int, _height:Callable) -> void:
    if not is_instance_valid(root) or root.has_node(KEY): return
    var archive := load(MODEL) as Resource
    if archive == null or not archive.has_meta(&"stonework"):
        push_error("Sunken Town: missing castings")
        return
    var town := Node3D.new()
    town.name = KEY
    root.add_child(town)
    var texels:PackedByteArray = archive.get_meta(&"atlas")
    var patina := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, texels)
    patina.generate_mipmaps()
    var material := ShaderMaterial.new()
    material.resource_name = "Gilded fish | lime, teak, verdigris and salt"
    material.shader = load(FINISH)
    material.set_shader_parameter(&"cast", ImageTexture.create_from_image(patina))
    var details:Dictionary = archive.get_meta(&"props")
    var triangles:=0
    var meshes:Array = archive.get_meta(&"stonework")
    for i in meshes.size():
        var part:=MeshInstance3D.new()
        part.name=details.parts[i][0]
        part.mesh=meshes[i]
        part.material_override=material
        part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        town.add_child(part)
        triangles+=int(details.parts[i][2])/3
    town.set_meta(&"triangles",triangles)
    var body:=StaticBody3D.new()
    body.name="HarbourMasonry"
    body.collision_mask=0
    body.collision_layer=1
    town.add_child(body)
    for i in details.collision.size():
        var d:Array=details.collision[i]
        var node:=CollisionShape3D.new()
        node.name="%s%02d" % [d[0],i]
        var shape:=BoxShape3D.new()
        shape.size=Vector3(d[4],d[5],d[6])
        node.shape=shape
        node.position=Vector3(d[1],d[2],d[3])
        node.basis=Basis(Vector3(d[7],d[10],d[13]),Vector3(d[8],d[11],d[14]),Vector3(d[9],d[12],d[15]))
        body.add_child(node)
    for t:Array in details.signs:
        var sign:=Label3D.new()
        sign.text=t[0]
        sign.font_size=48
        sign.modulate=Color("ffe6af")
        sign.outline_size=4
        sign.outline_modulate=Color("202e38")
        sign.pixel_size=minf(t[6],float(t[5])/(36.0*sign.text.length()))
        sign.position=Vector3(t[1],t[2],t[3])
        sign.rotation.y=t[4]
        sign.double_sided=false
        sign.visibility_range_end=28.0
        sign.visibility_range_end_margin=.4
        town.add_child(sign)
    for id in details.anchors:
        var a:Array=details.anchors[id]
        var m:=Marker3D.new()
        m.name=id
        m.position=Vector3(a[0],a[1],a[2])
        town.add_child(m)
    quality(_a,root,q)

static func quality(_app,root:Node3D,q:int) -> void:
    if not is_instance_valid(root):return
    var town:=root.get_node_or_null(KEY)
    if not town:return
    var level:=clampi(q,0,2)
    var set_grade:=false
    for item in town.get_children():
        if not item is MeshInstance3D:continue
        if not set_grade:
            item.material_override.set_shader_parameter(&"grade",level)
            set_grade=true
        var key:=str(item.name)
        if key.ends_with("Detail"):
            item.visibility_range_end=[7.5,13.6,21.0][level]
            item.visibility_range_end_margin=.85
        elif key in ["CustomsHall","SailLoft","MeridianChamber"]:
            item.visibility_range_end=[11.0,17.0,26.0][level]
            item.visibility_range_end_margin=1.0
        item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level==2 and key in ["Customs","Sailhouse","Guild","CanalTower","CarpGate"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
