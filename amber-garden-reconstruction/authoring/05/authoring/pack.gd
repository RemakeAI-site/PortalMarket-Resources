extends SceneTree
# Tiled mesh assets for the active ID 9 pack. Construct directly in Godot so
# artist/source data never has to be decoded vertex by vertex on a web device.
func _init() -> void:
    var f := FileAccess.open("res://authoring/royal.raw",FileAccess.READ)
    assert(f != null)
    var layout: Array = JSON.parse_string(f.get_pascal_string())
    var kit := Resource.new()
    var shapes:={}
    var tris:=0
    kit.resource_name="Amber | House of Living Glass"
    kit.set_meta(&"mounts",layout)
    kit.set_meta(&"grain",FileAccess.get_file_as_bytes("res://authoring/mineral.png"))
    kit.set_meta(&"plate",FileAccess.get_file_as_bytes("res://authoring/enamel.png"))
    for _i in f.get_32():
        var key := f.get_pascal_string()
        var count := f.get_32()
        var indexes := f.get_32()
        var arr:Array=[]
        arr.resize(Mesh.ARRAY_MAX)
        arr[Mesh.ARRAY_VERTEX] = f.get_buffer(count*12).to_vector3_array()
        arr[Mesh.ARRAY_NORMAL] = f.get_buffer(count*12).to_vector3_array()
        var rgba := f.get_buffer(count*4)
        var colors := PackedColorArray()
        colors.resize(count)
        for j in count:
            colors[j] = Color8(rgba[j*4],rgba[j*4+1],rgba[j*4+2],rgba[j*4+3])
        arr[Mesh.ARRAY_COLOR] = colors
        arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(count*8).to_vector2_array()
        arr[Mesh.ARRAY_TEX_UV2] = f.get_buffer(count*8).to_vector2_array()
        arr[Mesh.ARRAY_INDEX] = f.get_buffer(indexes*4).to_int32_array()
        var mesh:=ArrayMesh.new()
        mesh.resource_name="AmberRoyal_"+key
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
        shapes[key]=mesh
        tris+=indexes/3
    assert(f.get_position() == f.get_length())
    f.close()
    kit.set_meta(&"shapes",shapes)
    var err:=ResourceSaver.save(kit,"res://scripts/amg_royal_art.res",ResourceSaver.FLAG_COMPRESS)
    print("Baked ",shapes.size()," groups / ",tris," triangles, result=",err)
    quit(err)
