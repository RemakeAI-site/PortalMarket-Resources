extends SceneTree
# Guard the real ID9 glue for weather, optional contract art and its teardown.
var errors:=0
var checks:=0
func _initialize()->void:call_deferred("_test")
func ck(value:bool,msg:String)->void:
	checks+=1
	if not value:errors+=1;push_error(msg)
func _test()->void:
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=9;state.pos=Vector3(0,.68,9.34)
	app.start(state)
	app.set_process(false);app.set_physics_process(false)
	var land:Node=app.level.find_child("AmberGarden213",true,false)
	var art:Script=app.world.amber_environment
	ck(land!=null and not land.has_meta(&"amg_visual_actor_refs"),"first update starts without cached refs")
	art.show_weather(app,.57,.67)
	art.show_light(app,.48,.61)
	art.show_cultivation(app,{"plots":[],"light_level":.41})
	ck(land.has_meta(&"amg_visual_actor_refs"),"weather caches local actors instead of global references")
	var paint:ShaderMaterial=land.get_meta(&"amg_terrain_material",ShaderMaterial.new())
	ck(absf(float(paint.get_shader_parameter(&"damp"))-.67)<.00001,"real terrain receives wetness")
	var rc:Node=app.recon_activity
	ck(rc.sites.size()==4 and rc.cfg.title=="Живой янтарь","legacy activity preserved")
	for key:String in ["__guide","pollen","stock","graft"]:
		var site:Dictionary=rc.sites[key]
		ck(site.body.get_parent().has_node("LivingAmberCabinet"),"reference cabinet installed "+key)
		ck(site.body.get_meta("use","")=="contract:"+key,"original action volume unchanged "+key)
	var guide:=rc.sites["pollen"].body.get_parent().get_node("LivingAmberCabinet/ContractNeedle") as Node3D
	rc.state["pollen"]=2
	rc.action_feedback.emit("pollen",false)
	ck(absf(guide.position.x-.197)<.001,"actual original event updates its physical selector")
	var wr:WeakRef=weakref(land)
	await app.travel(0)
	for _i in 3:await process_frame
	ck(wr.get_ref()==null and app.shop!=null,"all cached visual actors go with ID9 scene")
	app.free()
	for _i in 3:await process_frame
	print("AMG BRIDGE ART ",checks-errors,"/",checks)
	quit(errors)
