extends SceneTree
const Save=preload("res://scripts/save.gd")
var app: Node
var tests:=0
var errors:=0
func _initialize()->void: call_deferred("_run")

func check(good:bool,why:String)->void:
	tests+=1
	if not good:
		errors+=1
		push_error(why)

func click(key:String, at:Vector3, eye:Vector3)->bool:
	app.player.position=eye
	app.player.velocity=Vector3.ZERO
	var direction:Vector3=(at-app.cam.global_position).normalized()
	app.player.rotation.y=atan2(-direction.x,-direction.z)
	app.cam.rotation.x=asin(direction.y)
	await physics_frame
	await physics_frame
	app.ray()
	var good:bool=app.focus==key and not app.prompt.is_empty()
	check(good,"physical ray resolves "+key)
	if not good: return false
	if app.g.settings.touch and key.begins_with("contract:"):
		var card:Dictionary=app.a.context_targets.choose(app)
		good=not card.is_empty() and card.key==key and app.interact_context(card.body,key)
		check(good,"touch resolves "+key)
	else:
		app.perform_interaction()
	await process_frame
	return good

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=1
	app.g.settings.touch="--touch" in args
	app.apply_settings()
	var data:Dictionary=app.survey_start_state()
	app.start(data)
	app.set_process(false)
	app.set_physics_process(false)
	check(app.shop!=null,"old store scene exists")
	await app.travel(7)
	check(app.world!=null and int(app.s.world)==7,"old portal travels to harbor")
	check(app.world.deposits.size()==10,"ten old deposits tracked")
	var contract:Node3D=app.recon_activity
	check(is_instance_valid(contract),"Machinery is mounted")
	for id in ["beacon","ivolga","chart"]:
		check(contract.sites.has(id),"old action "+id)
	for id in ["beacon","ivolga"]:
		var hit:Vector3=contract.sites[id].body.global_position
		var pos:=Vector3(hit.x,hit.y-.84,hit.z+1.48)
		app.s.time=12.72
		await click("contract:"+id,hit,pos)
		check(not contract.state.has(id),"high water denied "+id)
		app.s.time=2.56+float(id=="ivolga")*5.12
		await click("contract:"+id,hit,pos)
		check(contract.state.has(id),"low reading stored "+id)
	var goal:Vector3=contract.sites.chart.body.global_position
	var wait_at:=Vector3(goal.x,goal.y-.84,goal.z+1.43)
	app.s.time=13.3
	var before: int=app.g.count(app.s.bag,"x7_0")
	await click("contract:chart",goal,wait_at)
	check(bool(contract.rec.get("ready",false)),"chart accepts known values at high tide")
	await click("contract:chart",goal,wait_at)
	check(app.g.count(app.s.bag,"x7_0")==before+1,"actual original pearl is granted")
	await click("contract:chart",goal,wait_at)
	check(app.g.count(app.s.bag,"x7_0")==before+1,"no duplicate award")
	await click("home",Vector3(0,1.25,11.55),Vector3(0,.08,9.98))
	for i:int in range(65):
		if not app.switching: break
		await create_timer(.02).timeout
	check(app.shop!=null and int(app.s.world)==0,"actual return works")
	app.g.unload()
	check(app.g.count(app.s.stock,"x7_0")>0,"original reward reaches store stock")
	check(app.save_game("port-legacy"),"ordinary save API")
	var read: Dictionary=Save.read("port-legacy")
	check(not read.is_empty() and bool(read.world_contracts_v1["7"].claimed),"tide reward proof stored")
	if Save.survey_mode(): check(not FileAccess.file_exists(Save.slot_path("port-legacy")),"no ordinary survey write")
	app.free()
	for n:int in 8: await process_frame
	print("ID7 LEGACY ",tests," checks, ",errors," failures")
	quit(errors)
