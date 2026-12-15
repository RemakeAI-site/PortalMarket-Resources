extends SceneTree

func _init() -> void:
    for label in ["grain", "lake"]:
        var path: String = "res://scripts/frozen_ice_" + label + ".res"
        var raw: String = "res://tmp/frozen_ice_" + label + ".raw"
        var n := 192 if label == "grain" else 768
        var arr := FileAccess.get_file_as_bytes(raw)
        assert(arr.size() == n * n * 4)
        var img := Image.create_from_data(n,n,false,Image.FORMAT_RGBA8,arr)
        img.generate_mipmaps()
        var texture := ImageTexture.create_from_image(img)
        texture.resource_name = "FrozenArchive_" + label
        var result := ResourceSaver.save(texture, path, ResourceSaver.FLAG_COMPRESS)
        print(path," ",result," ",FileAccess.get_size(path))
        assert(result == OK)
    quit()
