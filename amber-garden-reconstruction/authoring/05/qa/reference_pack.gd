extends SceneTree
# Editable source data is not shipped. Palette, marker and body records live in
# one ID9 package with the indexed mesh buffers. No engine importer required.
func _init() -> void:
    var f := FileAccess.open("res://authoring/royal.raw",FileAccess.READ)
    assert(f != null)
    var layout: Array = JSON.parse_string(f.get_pascal_string())
    var kit := {"boxes":layout[0],"guards":layout[1],"markers":layout[2],"grain":FileAccess.get_file_as_bytes("res://authoring/mineral.png"),"plate":FileAccess.get_file_as_bytes("res://authoring/enamel.png"),"mesh":{}}
    for _i in f.get_32():
        var key := f.get_pascal_string()
        var count := f.get_32()
        var indexes := f.get_32()
        var vertices := f.get_buffer(count*12).to_vector3_array()
        var normals := f.get_buffer(count*12).to_vector3_array()
        var rgba := f.get_buffer(count*4)
        var colors := PackedColorArray()
        colors.resize(count)
        for j in count:
            colors[j] = Color8(rgba[j*4],rgba[j*4+1],rgba[j*4+2],rgba[j*4+3])
        var uv := f.get_buffer(count*8).to_vector2_array()
        var uv2 := f.get_buffer(count*8).to_vector2_array()
        var ix := f.get_buffer(indexes*4).to_int32_array()
        kit.mesh[key] = [vertices,normals,colors,uv,uv2,ix]
    assert(f.get_position() == f.get_length())
    f.close()
    var raw := var_to_bytes(kit)
    f = FileAccess.open("res://scripts/amg_royal_art.bin",FileAccess.WRITE)
    f.store_buffer("RGL1".to_ascii_buffer())
    f.store_32(raw.size())
    f.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
    print("Baked ",kit.mesh.size()," groups: ",raw.size()," raw / ",f.get_position()," packed bytes")
    f.close()
    quit()
