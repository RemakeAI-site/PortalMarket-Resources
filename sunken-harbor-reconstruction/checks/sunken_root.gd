extends SceneTree
var count:=0
var failures:=0
func _initialize()->void: call_deferred("_run")
func check(value:bool,label:String)->void:
	count+=1
	if not value:
		failures+=1
		push_error(label)
func _run()->void:
	var target_new:=ResourceLoader.exists("res://scripts/sun_terrain.gd")
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=7
	state.pos=Vector3(-6.45,.09,-4.21)
	app.start(state)
	await process_frame
	check(app.world!=null and int(app.s.world)==7,"actual port loads")
	check(app.world.new_sunken==target_new,"selects expected world variant")
	check(app.world.deposits.size()==10 and app.world.deposits.has("7_atlas_n"),"all ten old deposits and IDs")
	check(app.world.return_portal.position.is_equal_approx(Vector3(0,0,11.55)),"original return anchor")
	var work:Node3D=app.recon_activity
	check(is_instance_valid(work) and work.sites.size()==4,"actual old mechanic mounted")
	check(str(work.cfg.get("reward"))=="x7_0","old pearl reward maintained")
	var data:Dictionary={}
	work.module.act("beacon",data,12.01)
	check(not data.has("beacon"),"high tide rejected for old gauge")
	work.module.act("beacon",data,2.0)
	work.module.act("ivolga",data,10.01)
	check(data.has_all(["beacon","ivolga"]),"both old legitimate readings")
	check(bool(work.module.act("chart",data,13.2).get("complete",false)),"chart accepts stored values at any tide")
	if target_new:
		var a:Script=app.world.sunken_environment
		check(app.level.find_child("SunkenHarbor211",true,false)!=null,"new lazy root mounted")
		check(app.level.find_child("SunkenHarborAtlas",true,false)==null,"old opaque slab absent")
		check(app.world.return_portal.has_node("SaltGateReturn"),"new visible salt gate")
		check(absf(float(a.sea(2.0))+.418)<.005 and absf(float(a.sea(14.0))+.068)<.005,"tide law offsets same deterministic phase")
		check(is_equal_approx(app.cam.far,136.0),"sea horizon camera")
		check(int(app.s.get("sunken_spawn_schema",0))==1 and absf(app.s.pos.z-9.34)<.03,"legacy position migrates once")
		app.s.pos=Vector3(-15.53,10.56,-.85)
		app.load_level()
		check(absf(app.s.pos.y-10.56)<.04 and absf(app.s.pos.x+15.53)<.04,"valid modern lighthouse save Y unaffected")
	await app.travel(0)
	check(app.shop!=null and int(app.s.world)==0 and is_equal_approx(app.cam.far,83.0),"return restores original camera and store")
	app.free()
	for i:int in 5: await process_frame
	print("SUNKEN ROOT checks=",count," failures=",failures," new=",target_new)
	quit(failures)
