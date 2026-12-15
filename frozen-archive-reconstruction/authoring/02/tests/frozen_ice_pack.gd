extends SceneTree

const Ice := preload("res://scripts/frozen_ice.gd")
const Ground := preload("res://scripts/frozen_terrain.gd")

func _init() -> void:
    var holder := Node3D.new()
    var signature := Ice._signature(Ground.height)
    assert(signature.size()>0 and signature[2]>0.0,"Missing terrain")
    for q in 3:
        var pack := Resource.new()
        var meshes := []
        var collisions := []
        var t := Time.get_ticks_usec()
        var bed := Ice.new()._mount(holder,q,Ground.height,false)
        var created := Time.get_ticks_usec()-t
        for child in bed.get_children():
            if child is MeshInstance3D: meshes.append(child.mesh)
            if child is StaticBody3D: collisions.append([child.position,child.get_child(0).shape])
        pack.set_meta("elevations",signature)
        pack.set_meta("forms",meshes)
        pack.set_meta("solids",collisions)
        var path := Ice.pack_path(q)
        var saved := ResourceSaver.save(pack,path,ResourceSaver.FLAG_COMPRESS)
        assert(saved==OK)
        bed.free()
        meshes.clear(); collisions.clear()
        pack = null
        t = Time.get_ticks_usec()
        var redrawn := Ice.build(null,holder,q,Ground.height)
        var loaded := Time.get_ticks_usec()-t
        assert(redrawn.get_meta("baked_forms",false))
        print("q=",q," gen_ms=",created*0.001," pack_ms=",loaded*0.001," pack_bytes=",FileAccess.get_size(path))
        redrawn.free()
    holder.free()
    quit()
