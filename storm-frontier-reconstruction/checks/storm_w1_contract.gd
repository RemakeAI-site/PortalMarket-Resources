extends SceneTree
const EXPECTED: Array[String] = ["StormFrontier212","StormGeology","StormPaths","StormWesternRange","StormCollectors","GreatStormStation","StormEarthenGate","StormBoundaryGantry","StormOldCircuitVisuals"]
var app:Node
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_run")
func ck(b:bool,what:String)->void:
	checks+=1
	if not b:failures+=1;push_error(what)
func scan_edge(x:float,y:float)->bool:
	var v:=Vector3(x,y,-9.31)
	var q:=PhysicsRayQueryParameters3D.create(v,v+Vector3(0,0,-.58),1)
	var hit:Dictionary=app.player.get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit.collider.get_meta("use","")=="exp_barrier"

func _run()->void:
	var argv:=OS.get_cmdline_user_args()
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=1
	app.apply_settings()
	var game:Dictionary=app.survey_start_state()
	game.world=8
	game.expeditions[8]={"step":0,"started":0.0,"opened":false,"claimed":false,"reads":false}
	game.pos=Vector3(11.25,.04,-6.0) # legitimate 2.11 save, unsafe now
	app.start(game)
	app.set_process(false)
	app.set_physics_process(false)
	await physics_frame
	await physics_frame
	ck(app.world.new_storm and int(app.s.world)==8,"actual mounted world")
	ck(is_equal_approx(app.cam.far,136.),"distant composition scope")
	ck(app.player.position.distance_to(Vector3(0,.68,9.34))<.2,"2.11 pose migrates to safe entry")
	ck(app.s.has("storm_spawn_schema") and app.s.storm_spawn_schema==1,"migration is recorded")
	ck(not app.level.find_child("StormRain",true,false) and not app.level.find_child("ReconstructedScenery",true,false),"no previous storm decorator")
	for k:String in EXPECTED: ck(app.level.find_child(k,true,false)!=null,"world node "+k)
	for n:String in ["StormForecast","StormPrepare","StormStabilize","StormCondense","StormOutput","StormStrikeA","StormStrikeB","StormMineralCave"]:
		ck(app.level.find_child(n,true,false) is Marker3D,"agreed footprint "+n)
	var count:int=app.world.deposits.size()
	ck(count>=10,"old world natural deposit records preserved")
	ck(not app.world.progress.opened and is_instance_valid(app.world.gate_block),"legacy gate locked")
	for x:float in [-18.1,-.8,14.2]:
		for y:float in [-7.0,-2.0,.8,4.0]:ck(scan_edge(x,y),"barrier remains at %s/%s"%[x,y])
	var time:float=float(app.s.time)
	app.s.time=time+3.
	app.world.operate_node(0)
	app.s.time=time+6.
	app.world.operate_node(2)
	app.s.time=time+9.
	app.world.operate_node(1)
	ck(app.world.progress.opened and not is_instance_valid(app.world.gate_block),"existing unlock order frees only barrier")
	ck(is_instance_valid(app.level.find_child("StormBoundaryGantry",true,false)),"framework does not disappear")
	var before:int=app.g.count(app.s.bag,"x8_3")
	ck(app.world.claim() and app.g.count(app.s.bag,"x8_3")==before+1,"original vault item")
	ck(not app.world.claim() and app.g.count(app.s.bag,"x8_3")==before+1,"no duplicate original award")
	var stub:Node=app.level.find_child("StormFrontier212",true,false)
	var weak:WeakRef=weakref(stub)
	await app.travel(0)
	ck(weak.get_ref()==null and app.shop!=null and int(app.s.world)==0 and app.cam.far==83.,"world unload plus original store far clip")
	app.free()
	for i in 12:await process_frame
	print("STF W1 ",checks-failures,"/",checks," provisional integrated checks")
	quit(failures)
