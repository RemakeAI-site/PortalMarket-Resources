extends SceneTree
func _initialize()->void:call_deferred("_go")
func _go()->void:
	var argv:=OS.get_cmdline_user_args()
	assert(str(ProjectSettings.get_setting("application/config/version"))=="2.12.0")
	assert(not ResourceLoader.exists("res://scripts/stf_world.gd"))
	assert(not ResourceLoader.exists("res://scripts/sun_world.gd"))
	assert(ProjectSettings.load_resource_pack(argv[0],false))
	assert(ResourceLoader.load("res://scripts/stf_world.gd"))
	assert(ResourceLoader.load("res://scripts/stf_portal.gd"))
	assert(ResourceLoader.load("res://scripts/stf_gate.gd"))
	assert(ResourceLoader.load("res://scripts/main.gd"))
	assert(ResourceLoader.load("res://scripts/expedition_frontier.gd"))
	assert(not ResourceLoader.exists("res://scripts/sun_world.gd"))
	assert(ProjectSettings.load_resource_pack(argv[1],false))
	assert(ResourceLoader.load("res://scripts/sun_world.gd"))
	var old:Script=load("res://scripts/recon/mech_8.gd")
	assert(old.spec().reward=="x8_0")
	assert(old.spec().stations.size()==3)
	var checks:=14
	if "--full" in argv:
		for n:String in ["geology","architecture","paths","power","station","micro","surfaces","atmosphere","game","motion"]:
			assert(ResourceLoader.load("res://scripts/stf_%s.gd"%n),n)
			checks+=1
	print("STF PACK ",checks,"/",checks," scoped World8 lazy and coexists with Sunken")
	quit()
