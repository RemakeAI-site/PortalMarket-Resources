extends SceneTree
# Fictional world-8 surface subpackage only. Mount from an otherwise empty
# project: missing include files or accidental fallback to disk must fail.
func _initialize()->void:call_deferred("_run")
var checks:=0
var issues:=0
func verify(ok:bool,what:String)->bool:
    checks+=1
    if not ok:
        issues+=1
        print("FAIL ",what)
    return ok
func _run()->void:
    var args:=OS.get_cmdline_user_args()
    var root_:String=args[0]
    var pack_file:String=args[1]
    var entries:=FileAccess.get_file_as_string(root_.path_join("SHA256SUMS")).split("\n",false)
    verify(entries.size()==14,"inventory")
    var pack:=PCKPacker.new()
    if not verify(pack.pck_start(pack_file)==OK,"open"):
        quit(1)
        return
    var names:Dictionary={}
    for line:String in entries:
        var name_:String=line.split("  ")[1]
        var key:="res://"+name_
        verify(not FileAccess.file_exists(key),"shadowing "+name_)
        verify(pack.add_file(key,root_.path_join(name_))==OK,"stage "+name_)
        names[key]=line.split("  ")[0]
    if not verify(pack.flush()==OK,"flush"):
        quit(1)
        return
    if not verify(ProjectSettings.load_resource_pack(pack_file,false),"mount"):
        quit(1)
        return
    var bytes:=0
    var shader_count:=0
    var lib:Script=load("res://scripts/stf_surfaces.gd")
    verify(lib!=null and lib.can_instantiate(),"library")
    for path:String in names:
        verify(FileAccess.file_exists(path),"visible "+path)
        verify(FileAccess.get_sha256(path)==names[path],"SHA-256 "+path)
        bytes+=FileAccess.get_file_as_bytes(path).size()
        if path.ends_with(".gdshader"):
            var mat:=load(path) as Shader
            if not verify(mat!=null,"shader "+path):continue
            shader_count+=1
            var uniforms:Dictionary={}
            for info:Dictionary in mat.get_shader_uniform_list():
                uniforms[info.name]=true
            verify(uniforms.has(&"storm_grade") and uniforms.has(&"wetness"),"shared inputs "+path)
            verify(uniforms.has(&"fault") or uniforms.has(&"bead"),"tile "+path)
        if path.ends_with(".gdshaderinc"):
            verify(load(path) is ShaderInclude,"include "+path)
    verify(shader_count==8,"program count")
    verify(bytes==541762,"runtime size")
    for pair:Array in [["fault",384],["bead",256]]:
        var tex:ImageTexture=lib._tile(pair[0],pair[1])
        verify(tex!=null and tex.get_width()==pair[1] and tex.get_image().has_mipmaps(),"packed tile "+str(pair))
    var file:=FileAccess.open(pack_file,FileAccess.READ)
    print("PACK ",checks," checks, ",issues," errors. ",names.size()," entries, ",shader_count," shaders, ",bytes," raw bytes, ",file.get_length()," standalone PCK bytes.")
    quit(1 if issues else 0)
