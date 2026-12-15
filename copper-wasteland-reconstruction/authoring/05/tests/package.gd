extends SceneTree
## Run from a clean fixture with no scripts folder. Package and parse *runtime*
## scripts, not the Python source. This probes manual .bin inclusion exactly.
func _initialize()->void: run.call_deferred()
func run()->void:
    var args:=OS.get_cmdline_user_args()
    var src:String=args[0]
    var out:String=args[1]
    var paths:=["scripts/cpr_interiors.gd","scripts/cpr_interiors_art.bin"]
    var pck:=PCKPacker.new()
    var hashes:={}
    assert(pck.pck_start(out)==OK)
    for path:String in paths:
        var item:=src.path_join(path)
        assert(not FileAccess.file_exists("res://"+path))
        hashes[path]=FileAccess.get_sha256(item)
        assert(pck.add_file("res://"+path,item)==OK)
    assert(pck.flush()==OK)
    assert(ProjectSettings.load_resource_pack(out,true))
    for path:String in paths:
        assert(FileAccess.get_sha256("res://"+path)==hashes[path])
    var scene:=Node3D.new()
    root.add_child(scene)
    var script:=load("res://scripts/cpr_interiors.gd") as Script
    assert(script!=null)
    script.build(null,scene,0,Callable())
    var deck:=scene.get_node("CopperInteriors")
    assert(deck!=null)
    script.set_production(deck,"casting",.5,0)
    assert(deck.get_node("Pour").visible)
    assert(deck.get_node("Ingot").visible)
    assert(not deck.get_node("Plate").visible)
    assert(not deck.get_node("Flange").visible)
    script.set_production(scene,"ready",1.,2)
    assert(not deck.get_node("Pour").visible)
    assert(deck.get_node("Flange").visible)
    for path:String in paths:
        print("MOUNTED ",path," ",hashes[path])
    print("PACKAGED_INTERIORS OK, bytes=",FileAccess.get_file_as_bytes(out).size())
    scene.free()
    quit(0)
