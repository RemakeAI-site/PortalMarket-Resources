extends SceneTree
var app:Node
var ok:=0
var bad:=0
func _initialize()->void:call_deferred("_test")
func ck(value:bool,what:String)->void:
	if value:ok+=1
	else:bad+=1;push_error(what)
func gate_ray(x:float,y:float)->bool:
	var v:=Vector3(x,y,-9.3)
	var params:=PhysicsRayQueryParameters3D.create(v,v+Vector3(0,0,-.7),1)
	var hit:Dictionary=app.player.get_world_3d().direct_space_state.intersect_ray(params)
	return not hit.is_empty() and hit.collider.get_meta("use","")=="exp_barrier"
func _test()->void:
	var argv:=OS.get_cmdline_user_args()
	var fixture:bool="--fixture" in argv
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=9;state.pos=Vector3(14.,.12,-6.8);state.bag={}
	state.expeditions[9]={"step":0,"started":0.0,"opened":false,"claimed":false,"reads":false}
	app.start(state)
	app.set_process(false);app.set_physics_process(false)
	await physics_frame
	await physics_frame
	ck(int(app.s.world)==9 and app.world.new_amber,"active ID9 reconstruction")
	ck(absf(app.cam.far-124.)<.01,"scoped composition camera")
	ck(absf(app.player.position.x)<.09 and absf(app.player.position.z-9.34)<.1,"2.12 saved pose moved to usable secure entry")
	ck(app.s.get("amber_spawn_schema",0)==1,"migration is recorded")
	ck(app.level.find_child("ReconstructedScenery",true,false)==null and app.level.find_child("AmberGardenAtlas",true,false)==null,"no legacy duplicate geometry")
	ck((app.level.find_child("AMBER_TEST_ONLY_FLOOR",true,false)!=null)==fixture,"diagnostic remains separately identified")
	if not fixture:
		ck(app.level.find_child("AmberRootCanyon",true,false)!=null,"shipped terrain is actually mounted")
		ck(app.level.find_child("AmberRootSpan",true,false) is Marker3D,"shipped root causeway marker")
		var ray=PhysicsRayQueryParameters3D.create(Vector3(0,.35,9.34),Vector3(0,-.55,9.34),1)
		var evidence:Dictionary=app.player.get_world_3d().direct_space_state.intersect_ray(ray)
		ck(not evidence.is_empty() and absf(float(evidence.position.y)-app.world.amber_dry_y(0,9.34))<.035,"visible arrival floor has exact shape")
	for name:String in ["AmberGarden213","AmberGoldenGate","AmberSeedVaultFrame","AmberClosedVault","FieldContract"]:
		ck(app.level.find_child(name,true,false)!=null,"node "+name)
	ck(app.world.deposits.size()==10,"old IDs all present")
	for i:int in 3:ck(app.level.find_child("AmberOriginalValve"+str(i),true,false)!=null,"custom valve still carries old trigger")
	ck(app.level.find_child("AmberValveInstructions",true,false)!=null,"two-sided shop advice sign")
	ck(app.level.find_child("AmberBarkInlay",true,false)!=null,"scope-local legacy deposit stand")
	ck(app.g.items.x9_0.price==144 and app.g.items.x9_3.price==452,"old prices preserved")
	for x:float in [-17.2,0.,15.2]:
		for y:float in [-6.,.65,4.]:ck(gate_ray(x,y),"closed gate volume")
	app.world.operate_node(1)
	ck(app.world.progress.step==0,"old gate requires original samples")
	app.s.bag={"x9_0":1,"x9_1":1}
	for i:int in [1,2,0]:app.world.operate_node(i)
	ck(app.world.progress.opened,"old seed/drip/leaf order")
	ck(app.g.count(app.s.bag,"x9_0")==1 and app.g.count(app.s.bag,"x9_1")==1,"old sample inspection never consumes")
	ck(is_instance_valid(app.level.find_child("AmberSeedVaultFrame",true,false)),"only shutters disappear")
	ck(app.world.claim() and app.g.count(app.s.bag,"x9_3")==1,"unchanged artifact granted")
	ck(not app.world.claim() and app.g.count(app.s.bag,"x9_3")==1,"no artifact duplicate")
	var actor:Node=app.recon_activity
	ck(actor.module.spec().title=="Живой янтарь" and actor.cfg.reward=="x9_0" and actor.sites.size()==4,"original optional contract plus journal")
	var s:Dictionary={}
	for mark:String in ["pollen","stock","stock"]:actor.module.act(mark,s,0.)
	ck(bool(actor.module.act("graft",s,0.).get("complete",false)),"old same-season light/resin contract still resolves")
	var weak:WeakRef=weakref(app.level.find_child("AmberGarden213",true,false))
	await app.travel(0)
	for _i in 3:await process_frame
	ck(weak.get_ref()==null and app.shop!=null and absf(app.cam.far-83.)<.01,"release ID9 and restore camera on store")
	# The long-lived game SFX pool is app-wide. Stop it and let the audio
	# thread drain before ending this single-process QA harness.
	for kind:String in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
		for speaker:Node in app.sound.find_children("*",kind,true,false):
			speaker.call("stop")
	await create_timer(.21).timeout
	app.free()
	for _i in 6:await process_frame
	print("AMG COMPAT ",ok," passed ",bad," failed. ", "diagnostic fixture" if fixture else "actual terrain")
	quit(bad)
