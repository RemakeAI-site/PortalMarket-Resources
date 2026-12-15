extends SceneTree
func _initialize()->void: call_deferred("_go")
func _go()->void:
	var a:=OS.get_cmdline_user_args()
	assert(ProjectSettings.get_setting("application/config/version")=="2.11.0")
	assert(not ResourceLoader.exists("res://scripts/sun_world.gd"))
	assert(not ResourceLoader.exists("res://scripts/cpr_world.gd"))
	assert(ProjectSettings.load_resource_pack(a[0],false))
	assert(ResourceLoader.load("res://scripts/sun_world.gd"))
	assert(ResourceLoader.load("res://scripts/main.gd"))
	assert(ResourceLoader.load("res://scripts/expedition_frontier.gd"))
	assert(ResourceLoader.load("res://scripts/art.gd"))
	var scope:Script=load("res://scripts/world_perimeter.gd")
	assert(scope.safe_spawn(7,Vector2(17.5,-2.1)))
	assert(not scope.safe_spawn(7,Vector2(24.5,-10.1)))
	assert(ProjectSettings.load_resource_pack(a[1],false))
	assert(ResourceLoader.load("res://scripts/cpr_world.gd"))
	var tide:Script=load("res://scripts/recon/mech_7.gd")
	assert(str(tide.spec().intro).contains("Перед входом"))
	var proof:=13
	if "--full" in a:
		for n:String in ["ecology","materials","atmosphere","game","fishing","fishing_rod","salvage","journal","motion","audio"]:
			assert(ResourceLoader.load("res://scripts/sun_"+n+".gd"),n)
			proof+=1
		for payload:String in ["sun_ecology_reef.res","sun_materials_cast.bin","sun_atmosphere_passage.bin","sun_sound_bank.bin"]:
			assert(FileAccess.file_exists("res://scripts/"+payload),payload)
			proof+=1
	print("SUNKEN LAZY PACK version, phase-aware chart, ID7 shoreline, World 7 scripts/bank and Copper coexistence ",proof,"/",proof)
	quit()
