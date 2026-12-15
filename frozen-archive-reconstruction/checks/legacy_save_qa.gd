extends SceneTree
# One isolated user:// directory; do not run on a player's normal installation.
const Save=preload("res://scripts/save.gd")
var passed:=0
var failed:=0
func _initialize(): call_deferred("_run")
func check(ok:bool, msg:String) -> void:
	if ok:
		passed+=1
		print("PASS ",msg)
	else:
		failed+=1
		printerr("FAIL ",msg)
func _run() -> void:
	var writing := "--write-old" in OS.get_cmdline_user_args()
	var shop_test := "verify_shop_from_280"
	var frost_test := "verify_frost_from_280"
	var app: Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	if writing:
		check(ProjectSettings.get_setting("application/config/version")=="2.8.0","fixture built with actual prior game")
		var s: Dictionary=app.survey_start_state()
		s.cash=23811
		s.stock={"x5_0":2}
		s.bag={"x5_1":1}
		s.world=0
		s.pos=Vector3(0,.11,1.7)
		app.start(s)
		check(app.save_game(shop_test),"original save writer writes store fixture")
		var data: Dictionary=app.survey_start_state()
		data.world=5
		data.pos=Vector3(0,.18,9.10)
		data.expeditions[5]={"step":1,"started":5.0,"opened":false,"claimed":false,"reads":true}
		data["world_contracts_v1"]={"5":{"work":{"flow":1},"claimed":false,"ready":false}}
		data.mined["5_0"]=float(data.time)+310.
		data.bag={"x5_2":1}
		app.start(data)
		check(app.save_game(frost_test),"actual previous world writer saves contracts and deposits")
		var trapped: Dictionary=app.survey_start_state()
		trapped.world=5
		trapped.pos=Vector3(5,.058,-26)
		trapped.cash=19321
		trapped.bag={"x5_2":2}
		app.start(trapped)
		check(app.save_game("verify_old_collision"),"old reachable position saved under actual 2.8.0")
	else:
		check(ProjectSettings.get_setting("application/config/version")=="2.9.0","candidate version")
		var s: Dictionary=Save.read(shop_test)
		check(not s.is_empty() and int(s.cash)==23811,"new build reads old verified digest")
		if not s.is_empty():
			app.start(s)
			check(app.shop!=null and int(app.s.world)==0,"old shop opens")
			check(app.g.count(app.s.stock,"x5_0")==2 and app.g.count(app.s.bag,"x5_1")==1,"old stock and bag identical")
		var f: Dictionary=Save.read(frost_test)
		check(not f.is_empty() and int(f.world)==5,"reads verified earlier world save")
		if not f.is_empty():
			app.start(f)
			app.set_physics_process(false)
			check(app.world.new_frozen and not bool(app.world.progress.opened) and int(app.world.progress.step)==1,"old gate still closed with identical progress")
			check(int(app.recon_activity.state.get("flow",0))==1,"existing heat-exchange phase restored")
			check(app.g.count(app.s.bag,"x5_2")==1 and float(app.s.mined["5_0"])>float(app.s.time),"old inventory and regrowth remain")
			check(app.player.position.distance_to(Vector3(0,.18,9.1))<.50,"safe original position preserved")
			check(not app.world.harvest("5_0"),"reload does not duplicate original resource")
		var trapped: Dictionary=Save.read("verify_old_collision")
		check(not trapped.is_empty(),"reads old north-sector position")
		if not trapped.is_empty():
			app.start(trapped)
			app.set_physics_process(false)
			check(app.player.position.distance_to(Vector3(0,.68,9.34))<.16,"legacy indoor position moved to valid landing apron")
			check(app.g.count(app.s.bag,"x5_2")==2 and int(app.s.cash)==19321 and bool(app.world.progress.opened),"fallback retains bag, cash and gate")
			var pd: Vector3=Vector3(0,.058,-18.6)
			var anew: Dictionary=app.s.duplicate(true)
			anew.pos=pd
			app.start(anew)
			check(app.player.position.distance_to(pd)<.16,"valid 2.9.0 interior save position retained")
	print("FROZEN_LEGACY_SAVE ",writing," ",passed," passed / ",failed," failed")
	app.free();quit(1 if failed else 0)
