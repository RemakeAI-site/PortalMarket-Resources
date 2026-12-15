extends SceneTree
# Standard compressed ArrayMesh bundle. No runtime procedural generation.
func _initialize() -> void:
    var input: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://qa/stf_power.json"))
    var data:=FileAccess.open("res://qa/stf_power.raw",FileAccess.READ)
    var kit:=Resource.new()
    var shapes:={}
    var tris:=0
    var budget:=0
    for row: Dictionary in input.parts:
        var arr:=[]
        arr.resize(Mesh.ARRAY_MAX)
        var size:=int(row.v)
        arr[Mesh.ARRAY_VERTEX]=data.get_buffer(size*12).to_vector3_array()
        arr[Mesh.ARRAY_NORMAL]=data.get_buffer(size*12).to_vector3_array()
        arr[Mesh.ARRAY_COLOR]=data.get_buffer(size*16).to_color_array()
        arr[Mesh.ARRAY_TEX_UV]=data.get_buffer(size*8).to_vector2_array()
        arr[Mesh.ARRAY_TEX_UV2]=data.get_buffer(size*8).to_vector2_array()
        arr[Mesh.ARRAY_INDEX]=data.get_buffer(int(row.tri)*12).to_int32_array()
        var geo:=ArrayMesh.new()
        geo.resource_name=row.name
        geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
        geo.set_meta(&"tier",int(row.tier))
        geo.set_meta(&"pivot",Vector3(row.origin[0], row.origin[1],row.origin[2]))
        shapes[row.name]=geo
        tris+=int(row.tri)
        if int(row.tier)==0: budget+=int(row.tri)
    assert(data.get_position()==data.get_length())
    kit.resource_name="Грозовой Предел · Перо и венец"
    kit.set_meta(&"shapes",shapes)
    kit.set_meta(&"pins",input.meta)
    var art:=FileAccess.get_file_as_bytes("res://qa/stf_power_cast.rgba")
    assert(art.size()==192*192*4)
    kit.set_meta(&"weather",art)
    var err:=ResourceSaver.save(kit,"res://scripts/stf_power_foundry.res",ResourceSaver.FLAG_COMPRESS)
    print("STF 06 · mesh clusters=%d, total=%d distant=%d, pack=%d"%[shapes.size(),tris,budget,err])
    quit(err)
