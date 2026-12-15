extends SceneTree
func _init() -> void:
    var f:=FileAccess.open("res://authoring/mesh.raw",FileAccess.READ)
    assert(f!=null)
    var shapes:Array=JSON.parse_string(f.get_pascal_string())
    var kit:Dictionary={"boxes":shapes[0],"guards":shapes[1],"surface":FileAccess.get_file_as_bytes("res://authoring/fiber.png"),"paint":FileAccess.get_file_as_bytes("res://authoring/paint.png"),"mesh":{}}
    for i in f.get_32():
        var key:=f.get_pascal_string()
        var at:=Vector3(f.get_float(),f.get_float(),f.get_float())
        var count:=f.get_32()
        var indexes:=f.get_32()
        var vertices:=f.get_buffer(count*12).to_vector3_array()
        var normals:=f.get_buffer(count*12).to_vector3_array()
        var rgba:=f.get_buffer(count*4)
        var colors:=PackedColorArray()
        colors.resize(count)
        for j in count:
            colors[j]=Color8(rgba[j*4],rgba[j*4+1],rgba[j*4+2],rgba[j*4+3])
        var uv:=f.get_buffer(count*8).to_vector2_array()
        var uv2:=f.get_buffer(count*8).to_vector2_array()
        var ix:=f.get_buffer(indexes*4).to_int32_array()
        kit.mesh[key]=[vertices,normals,colors,uv,uv2,ix,at]
    assert(f.get_position()==f.get_length())
    f.close()
    var raw:=var_to_bytes(kit)
    f=FileAccess.open("res://scripts/stf_paths_art.bin",FileAccess.WRITE)
    f.store_buffer("CW12".to_ascii_buffer())
    f.store_32(raw.size())
    f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
    print("Baked ",kit.mesh.size()," groups: ",raw.size()," raw / ",f.get_position()," packed bytes")
    f.close()
    quit()
