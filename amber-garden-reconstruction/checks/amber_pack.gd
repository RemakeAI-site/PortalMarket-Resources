extends SceneTree
func _initialize()->void:call_deferred("_go")
func _go()->void:
	var argv:=OS.get_cmdline_user_args()
	var fixture:bool="--fixture" in argv
	assert(str(ProjectSettings.get_setting("application/config/version"))=="2.13.0")
	assert(not ResourceLoader.exists("res://scripts/amg_world.gd"))
	assert(not ResourceLoader.exists("res://scripts/stf_world.gd"))
	assert(ProjectSettings.load_resource_pack(argv[0],false))
	assert(ResourceLoader.load("res://scripts/amg_world.gd"))
	assert(ResourceLoader.load("res://scripts/amg_portal.gd"))
	assert(ResourceLoader.load("res://scripts/amg_gate.gd"))
	assert(ResourceLoader.load("res://scripts/main.gd"))
	assert(ResourceLoader.load("res://scripts/expedition_frontier.gd"))
	assert(not ResourceLoader.exists("res://scripts/stf_world.gd"))
	assert(ProjectSettings.load_resource_pack(argv[1],false))
	assert(ResourceLoader.load("res://scripts/stf_world.gd"))
	var old:Script=load("res://scripts/recon/mech_9.gd")
	assert(old.spec().reward=="x9_0")
	assert(old.spec().stations.size()==3)
	var checks:=14
	if not fixture:
		for n:String in ["terrain","botany","architecture","royal","resin","fauna","micro","surfaces","atmosphere","game","motion"]:
			assert(ResourceLoader.load("res://scripts/amg_%s.gd"%n),n);checks+=1
		var app:Node=load("res://Main.tscn").instantiate()
		root.add_child(app)
		app.g.settings.quality=0
		app.apply_settings()
		app.start(app.survey_start_state())
		app.set_physics_process(false)
		assert(app.shop!=null and int(app.s.world)==0 and app.amber_activity==null);checks+=1
		await app.travel(9)
		for i in 2:await process_frame
		assert(int(app.s.world)==9 and app.world.new_amber);checks+=1
		assert(is_instance_valid(app.amber_activity) and app.amber_activity.targets.size()==20);checks+=1
		assert(app.level.find_child("AmberAtmosphere",true,false) and app.level.find_child("AmberMotion",true,false));checks+=1
		await app.travel(8)
		assert(app.world.new_storm and app.amber_activity==null);checks+=1
		await app.travel(0)
		assert(app.shop!=null and app.cam.far==83.);checks+=1
		for kind:String in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
			for speaker:Node in app.sound.find_children("*",kind,true,false):speaker.call("stop")
		await create_timer(.21).timeout
		app.free()
		for i in 5:await process_frame
	print("AMG PACK ",checks,"/",checks," scoped World9 lazy and coexists with Storm"," diagnostic fixture" if fixture else " release candidate")
	quit()
