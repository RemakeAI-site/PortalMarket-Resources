extends SceneTree
# Blank sandbox project. Bond the world-only resources as raw files, then
# mount them and prove all shaders, sampler metadata and maps resolve.
const ENTRY := "res://scripts/amg_surfaces.gd"
var bad:=0
var count:=0
func check(ok:bool,what:String)->void:
	count+=1
	if not ok:
		push_error(what)
		bad+=1
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var source:=args[0]
	var file:=args[1]
	var pack:=PCKPacker.new()
	check(not ResourceLoader.exists(ENTRY),"do not ship in core")
	check(pack.pck_start(file)==OK,"begin PCK")
	var names:=DirAccess.get_files_at(source)
	names.sort()
	var total:=0
	for name in names:
		if not name.begins_with("amg_surfaces"):continue
		if name.get_extension() not in ["bin","gd","gdshader"]:continue
		check(pack.add_file("res://scripts/"+name,source.path_join(name))==OK,"add "+name)
		total+=1
	check(total==12,"complete payload")
	check(pack.flush()==OK,"flush")
	pack=null
	check(not ResourceLoader.exists(ENTRY),"nothing resolved before mount")
	check(ProjectSettings.load_resource_pack(file),"mount")
	check(ResourceLoader.exists(ENTRY),"load at world entry")
	var code:=load(ENTRY)
	for k:String in code.FAMILIES:
		var sh:=load(code.PREFIX+k+".gdshader") as Shader
		check(sh!=null,"missing "+k)
		var present:Dictionary={}
		for field:Dictionary in sh.get_shader_uniform_list():present[field.name]=true
		check(present.has("garden_grain") and present.has("garden_q"),"uniforms: "+k)
		check(not sh.code.contains("hint_screen_texture"),"no screen copy")
	var texel_bytes:=0
	for tag:String in code.PLATES:
		var tex:=code._plate(tag) as ImageTexture
		check(tex!=null,"plate "+tag)
		var data:=tex.get_image()
		check(data and data.has_mipmaps() and data.get_width()==int(code.PLATES[tag]),"mips: "+tag)
		texel_bytes+=data.get_data_size()
	check(texel_bytes==1485472,"full mips")
	var bytes:=FileAccess.open(file,FileAccess.READ).get_length()
	print("AMG8 PACK ",count-bad,"/",count," files=",total," pack=",bytes," VRAM raw full mips=",texel_bytes)
	quit(mini(bad,1))
