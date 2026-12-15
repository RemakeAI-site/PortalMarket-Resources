extends SceneTree
## The actual original gameplay module and preserved inventory award, exercised
## through real rays in the complete editable Main and isolated save data.
const Save:=preload("res://scripts/save.gd")
const Mod:=preload("res://scripts/recon/mech_8.gd")
var app:Node
var tests:=0
var bad:=0
func _initialize()->void: call_deferred("_run")
func check(v:bool,msg:String)->void:
	tests+=1
	if not v:
		bad+=1
		push_error(msg)
func _click(key:String, target:Vector3, origin:Vector3)->bool:
	app.player.position=origin
	app.player.velocity=Vector3.ZERO
	var v:Vector3=(target-app.cam.global_position).normalized()
	app.player.rotation.y=atan2(-v.x,-v.z)
	app.cam.rotation.x=asin(v.y)
	await physics_frame
	await physics_frame
	app.ray()
	if app.focus!=key:return false
	if app.g.settings.touch:
		var data:Dictionary=app.a.context_targets.choose(app)
		if data.get("key")==key:
			if not app.interact_context(data.body,key):return false
			await process_frame
			return true
	app.perform_interaction()
	await process_frame
	return true

func _run()->void:
	var p:=Mod.spec()
	check(str(p.reward)=="x8_0" and p.stations.size()==3,"fixed legacy identity")
	check(p.stations[0].at==Vector3(-12.2,0,2.1) and p.stations[1].at==Vector3(8.05,0,4.) and p.stations[2].at==Vector3(6.2,0,-5.9),"IDs and anchor coordinates")
	var state:Dictionary={}
	check(Mod.act("bank",state,10.).get("changed")==false and state.is_empty(),"ground first")
	check(Mod.act("ground",state,10.).get("sound")=="door" and state.grounded,"ground accepted")
	check(Mod.act("bank",state,10.).get("sound")=="box" and state.pulse==10.,"start charge")
	check(Mod.indicator("bank",state,10.75)==.25,"1/3")
	check(Mod.act("bank",state,11.49).get("changed")==false,"early catch stays charging")
	check(Mod.indicator("bank",state,11.5)==.65,"2/3 exact")
	check(Mod.indicator("bank",state,16.)==1.,"3/3 exact")
	check(Mod.act("bank",state,16.).get("sound")=="pick" and state.pulse=="held","divert overflow")
	check(Mod.indicator("bank",state,965.)==.65,"isolated stable across time")
	check(bool(Mod.act("drain",state,972.).get("complete",false)) and state.pulse=="glass","glass created after safe isolation")
	check(not Mod.act("drain",state,973.).get("complete",false),"no second creation")
	var unheld:Dictionary={"grounded":true,"pulse":12.}
	check(not Mod.act("drain",unheld,13.).get("complete",false) and not unheld.has("pulse"),"fault safely vents")
	var forged:Dictionary={"grounded":true,"pulse":1.e15}
	check(not Mod.act("drain",forged,13.).get("complete",false),"future time not accepted")
	var revision:=str(ProjectSettings.get_setting("application/config/version"))
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.g.settings.touch="--touch" in OS.get_cmdline_user_args()
	app.apply_settings()
	var s:Dictionary=app.survey_start_state()
	s.world=8
	s.pos=Vector3(0,.08,9.34)
	app.start(s)
	app.set_process(false)
	app.set_physics_process(false)
	check(app.recon_activity!=null and int(app.s.world)==8,"complete Main storm scene")
	if "--legacy-art" in OS.get_cmdline_user_args():
		var dress=load("res://scripts/stf_legacy_furniture.gd")
		dress.apply(app,int(app.g.settings.quality))
		check(app.level.has_node("StormOldCircuitVisuals"),"legacy art installed locally")
		check(app.recon_activity.sites.ground.body.get_parent().has_node("InsulatedLegacyCase"),"old target preserved under new detailed case")
	check(app.g.items.x8_0.price==126 and app.g.items.x8_1.price==164 and app.g.items.x8_2.price==210 and app.g.items.x8_3.price==434,"unchanged prices")
	check(app.world.progress.order==[0,2,1] if app.world.progress.has("order") else app.world.cfg.order==[0,2,1],"three pre-existing lock nodes")
	for k:String in ["ground","bank","drain"]:
		var shop:Node3D=app.recon_activity.sites[k].body
		var point:=shop.global_position
		var view:=point+Vector3(0,-.8,1.45)
		app.s.time=20. if k=="ground" else (21. if k=="bank" else 42.)
		check(await _click("contract:"+k,point,view),"ray "+k)
		if k=="bank":
			app.s.time=27.1
			check(await _click("contract:bank",point,view),"ray isolates overflow")
	check(bool(app.recon_activity.rec.get("ready",false)), "isolation/fusion sets legacy ready first")
	var old_drain:Vector3=app.recon_activity.sites.drain.body.global_position
	check(await _click("contract:drain",old_drain,old_drain+Vector3(0,-.8,1.45)),"explicit claim sample at III")
	check(app.g.count(app.s.bag,"x8_0")==1,"actual legacy sample once")
	await _click("contract:drain",old_drain,old_drain+Vector3(0,-.8,1.45))
	check(app.g.count(app.s.bag,"x8_0")==1,"no duplicate after repeat activation")
	if "--portal-art" in OS.get_cmdline_user_args():
		var glass=load("res://scripts/stf_portal.gd")
		glass.build(app.a,app.world.return_portal,2)
		check(app.world.return_portal.get_node_or_null("StormEarthenGate")!=null,"real new shell attaches outside home collider")
	check(await _click("home",Vector3(0,1.24,11.55),Vector3(0,.06,9.76)),"real portal outside scope maintains return")
	for i in range(80):
		if not app.switching:break
		await create_timer(.02).timeout
	check(int(app.s.world)==0 and app.shop!=null,"shop actually loaded")
	app.g.unload()
	check(app.s.stock.get("x8_0")==1 and app.g.count(app.s.bag,"x8_0")==0,"existing warehouse transfer")
	check(app.save_game("storm-legacy"),"save real existing format")
	check(Save.read("storm-legacy").stock.get("x8_0")==1,"persist existing fulfilment")
	app.free()
	for i in 12:await process_frame
	print("STORM LEGACY ",tests," checks, ",bad," failures ",revision)
	quit(bad)
