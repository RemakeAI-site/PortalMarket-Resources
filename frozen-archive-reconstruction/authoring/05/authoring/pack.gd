extends SceneTree
# Offline-only compiler: keep raw Python arrays out of the web and game runtime.
func _init() -> void:
    var f := FileAccess.open("res://authoring/mesh.raw", FileAccess.READ)
    assert(f != null)
    var kit := {"mesh": {}, "blocks": [], "signs": FileAccess.get_file_as_bytes("res://authoring/atlas.png"), "bounce": FileAccess.get_file_as_bytes("res://authoring/bounce.png"), "grain": FileAccess.get_file_as_bytes("res://authoring/grain.png")}
    for i in f.get_32():
        var name_ := f.get_pascal_string()
        var at := Vector3(f.get_float(), f.get_float(), f.get_float())
        var size := Vector3(f.get_float(), f.get_float(), f.get_float())
        kit.blocks.append([name_, at, size])
    for i in f.get_32():
        var name_ := f.get_pascal_string()
        var at := Vector3(f.get_float(), f.get_float(), f.get_float())
        var count := f.get_32()
        var indexes := f.get_32()
        var points := f.get_buffer(count * 12).to_vector3_array()
        var normals := f.get_buffer(count * 12).to_vector3_array()
        var rgba := f.get_buffer(count * 4)
        var colors := PackedColorArray()
        colors.resize(count)
        for k in count:
            colors[k] = Color8(rgba[k*4],rgba[k*4+1],rgba[k*4+2],rgba[k*4+3])
        var uv := f.get_buffer(count * 8).to_vector2_array()
        var index := f.get_buffer(indexes * 4).to_int32_array()
        kit.mesh[name_] = [points, normals, colors, uv, index, at]
    assert(f.get_position() == f.get_length())
    f.close()
    var raw := var_to_bytes(kit)
    f = FileAccess.open("res://scripts/frozen_lab_art.bin", FileAccess.WRITE)
    f.store_buffer("FL29".to_ascii_buffer())
    f.store_32(raw.size())
    f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
    print("Baked ", kit.mesh.size(), " groups: ", raw.size(), " raw / ", f.get_position(), " packed bytes")
    f.close()
    quit()
