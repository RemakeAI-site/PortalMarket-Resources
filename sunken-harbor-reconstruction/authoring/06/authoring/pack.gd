extends SceneTree
## Convert metric authoring output to standard compressed Godot ArrayMesh resources.
func _initialize() -> void:
    var info:Array=JSON.parse_string(FileAccess.get_file_as_string("res://qa/mesh.json"))
    var dat:=FileAccess.open("res://qa/mesh.tmp",FileAccess.READ)
    var kit:=Resource.new()
    var meshes:={}
    for row:Dictionary in info:
        var n:=int(row.v)
        var t:=int(row.tri)
        var mesh:=ArrayMesh.new()
        var arr:=[]
        arr.resize(Mesh.ARRAY_MAX)
        arr[Mesh.ARRAY_VERTEX]=dat.get_buffer(n*12).to_vector3_array()
        arr[Mesh.ARRAY_NORMAL]=dat.get_buffer(n*12).to_vector3_array()
        arr[Mesh.ARRAY_COLOR]=dat.get_buffer(n*16).to_color_array()
        arr[Mesh.ARRAY_TEX_UV]=dat.get_buffer(n*8).to_vector2_array()
        arr[Mesh.ARRAY_INDEX]=dat.get_buffer(t*12).to_int32_array()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
        mesh.resource_name=row.key
        meshes[row.key]=mesh
    assert(dat.get_position()==dat.get_length())
    kit.resource_name="Три прилива • коралловый сад, обитатели и жемчужницы"
    kit.set_meta("colonies",meshes)
    kit.set_meta("pores",FileAccess.get_file_as_bytes("res://qa/pores.raw"))
    var result:=ResourceSaver.save(kit,"res://scripts/sun_ecology_reef.res",ResourceSaver.FLAG_COMPRESS)
    print("ECOSYSTEM ",meshes.size()," meshes; save=",result)
    quit(result)
