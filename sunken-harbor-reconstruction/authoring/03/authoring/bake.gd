extends SceneTree
func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var f:=FileAccess.open(args[0],FileAccess.READ)
    var header:Dictionary=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
    var r:=Resource.new()
    var cast:Array[ArrayMesh]=[]
    r.set_meta(&"atlas",f.get_buffer(256*256*4))
    for part:Array in header.parts:
        var n:=int(part[1])
        var arrays:Array=[]
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
        arrays[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
        arrays[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
        arrays[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
        arrays[Mesh.ARRAY_TEX_UV2]=f.get_buffer(n*8).to_vector2_array()
        arrays[Mesh.ARRAY_INDEX]=f.get_buffer(int(part[2])*4).to_int32_array()
        var mesh:=ArrayMesh.new()
        mesh.resource_name=part[0]
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        cast.append(mesh)
    r.set_meta(&"stonework",cast)
    r.set_meta(&"props",header)
    assert(f.get_position()==f.get_length())
    var result:=ResourceSaver.save(r,args[1],ResourceSaver.FLAG_COMPRESS)
    print("Baked ",cast.size()," districts; result ",result)
    quit(result)
