extends SceneTree
# Original procedural surfaces are baked offline. This script, data and tests are
# not hard references from the game scene, and are not needed in a player's pack.
func v3(a:Array)->Vector3:
    return Vector3(a[0],a[1],a[2])

func _initialize()->void:
    var input := "res://.work/"
    var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(input+"panels.json"))
    var stream:=FileAccess.open(input+"panels.bin",FileAccess.READ)
    var room:= Node3D.new()
    room.name="FoldedLeaf"
    var all_tris:=0
    var names:=["Body","Fittings","Pins","Windows"]
    for entry:Array in data.meshes:
        var count:=stream.get_32()
        var icount:=stream.get_32()
        var tier:=int(entry[1])
        var obj:=MeshInstance3D.new()
        obj.name=entry[0]+names[tier]
        obj.set_meta(&"tier",tier)
        obj.set_meta(&"tris",icount/3)
        var a:=[]
        a.resize(Mesh.ARRAY_MAX)
        a[Mesh.ARRAY_VERTEX]=stream.get_buffer(12*count).to_vector3_array()
        a[Mesh.ARRAY_NORMAL]=stream.get_buffer(12*count).to_vector3_array()
        a[Mesh.ARRAY_COLOR]=stream.get_buffer(16*count).to_color_array()
        a[Mesh.ARRAY_TEX_UV]=stream.get_buffer(8*count).to_vector2_array()
        a[Mesh.ARRAY_INDEX]=stream.get_buffer(4*icount).to_int32_array()
        var mesh:=ArrayMesh.new()
        mesh.resource_name=obj.name
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
        obj.mesh=mesh
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        room.add_child(obj)
        obj.owner=room
        check(icount==3*int(entry[2]),"index count")
        check(mesh.get_surface_count()==1,"batch missing")
        all_tris+=icount/3
    check(stream.get_position()==stream.get_length(),"incomplete data")
    stream.close()
    var contacts:=StaticBody3D.new()
    contacts.name="Contacts"
    contacts.collision_layer=1
    contacts.collision_mask=0
    room.add_child(contacts)
    contacts.owner=room
    var n:=0
    for entry:Array in data.blocks:
        var obj:=CollisionShape3D.new()
        var form:=BoxShape3D.new()
        form.size=v3(entry[1])
        obj.shape=form
        var arr:Array=entry[2]
        var b:= Basis(v3(arr.slice(0,3)),v3(arr.slice(3,6)),v3(arr.slice(6,9)))
        obj.transform=Transform3D(b,v3(entry[0]))
        obj.name="Contact%02d"%n
        contacts.add_child(obj)
        obj.owner=room
        n+=1
    # One continuous convex finish for the chamfered tiled conservatory.
    var slab:=CollisionShape3D.new()
    var hull:=ConvexPolygonShape3D.new()
    var floor_pts:=PackedVector3Array()
    for y in [.082,.19]:
        for xz in [[10.95,-1.08],[17.65,-1.08],[17.65,-4.42],[12.625,-6.94],[10.95,-6.94]]:
            floor_pts.append(Vector3(xz[0],y,xz[1]))
    hull.points=floor_pts
    slab.shape=hull
    slab.name="ObliqueFloor"
    contacts.add_child(slab)
    slab.owner=room
    n+=1
    for key:String in data.anchors.keys():
        var m:=Marker3D.new()
        m.name=key
        m.position=v3(data.anchors[key])
        room.add_child(m)
        m.owner=room
    for item:String in ["inscriptions","patina"]:
        var texture:=Image.load_from_file(input+item+".png")
        check(texture!=null,"missing "+item)
        # Keep the compressed originals in the packed scene. Decode only on entry;
        # avoids storing pre-expanded mips in every web build.
        room.set_meta(item,texture.save_png_to_buffer())
    var target:=PackedScene.new()
    check(target.pack(room)==OK,"unable to pack FoldedLeaf")
    var dst:="res://scripts/amg_architecture_leaf.res"
    check(ResourceSaver.save(target,dst,ResourceSaver.FLAG_COMPRESS)==OK,"unable to write model")
    print("AMG04_BAKE tris=%s batches=%s contacts=%s markers=%s bytes=%s"%[all_tris,data.meshes.size(),n,data.anchors.size(),FileAccess.get_file_as_bytes(dst).size()])
    room.free()
    quit()

func check(ok:bool,what:String)->void:
    if not ok:
        push_error(what)
        quit(1)
        assert(false,what)

