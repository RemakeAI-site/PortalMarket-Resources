extends SceneTree
# Diagnostic only: this calls weather seek, not player traversal or harvest.
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func tick(count:=3)->void:
	for i in count:
		await process_frame
		if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
func _run()->void:
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=9
	state.pos=Vector3(0,.1,9.34)
	app.g.settings.quality=2
	app.apply_settings()
	app.start(state)
	app.set_process(false);app.set_physics_process(false)
	await tick()
	var land:Node=app.level.find_child("AmberGarden213",true,false)
	var sky:Node=app.level.get_node_or_null(^"AmberAtmosphere")
	var understory:Node=app.level.find_child("AmberMicro",true,false)
	var portal:Node=app.level.find_child("AmberGoldenGate",true,false)
	var holding:=app.world.return_portal as Node3D
	if not (land and sky and understory and portal and holding):
		push_error("Missing one of the interdependent Amber visual modules");quit(1);return
	var inks:Array=land.get_meta(&"amg_surface_inks",[])
	ck(inks.size()==11,"all eleven local override materials loaded")
	var refs:Array[WeakRef]=[weakref(land),weakref(sky),weakref(understory),weakref(portal)]
	for ink:ShaderMaterial in inks:refs.append(weakref(ink))
	var seeds:Node=land.get_node_or_null(^"AmberSeedHall")
	var royal:Node=land.get_node_or_null(^"AmberRoyal")
	var resin:Node=land.get_node_or_null(^"AmberResin")
	ck(seeds!=null and royal!=null and resin!=null,"all recipients remain mounted")
	var sky_colors:=[];
	for q:int in [2,0,1,2]:
		app.g.settings.quality=q
		app.apply_settings()
		var root_id:int=portal.get_instance_id()
		for value:float in [32.,60.,146.,166.]:
			sky.seek(value)
			await tick(2)
			var moment:Dictionary=sky.snapshot()
			ck(absf(float(moment.elapsed)-value)<.00001,"unscaled deterministic ambient seek")
			ck(float(moment.light)>=0. and float(moment.light)<=1. and float(moment.wetness)>=0. and float(moment.wetness)<=1.,"bounded ambient samples")
			ck(land.get_meta(&"amg_surface_inks")==inks,"weather must not replace the active set of material instances")
			ck(app.level.find_child("AmberGoldenGate",true,false).get_instance_id()==root_id and app.world.return_portal==holding,"preserve the live return portal target across grades and effects")
			var ground:ShaderMaterial=land.get_meta(&"amg_terrain_material")
			ck(int(ground.get_shader_parameter(&"garden_q"))==q,"grade reaches replaced terrain shader")
			ck(absf(float(ground.get_shader_parameter(&"damp"))-float(moment.wetness))<.0001,"replaced terrain shader receives the actual sky wetness")
			if value==60.:ck(float(moment.rain)>.7 and float(moment.wetness)>.5,"rain is local committed weather")
			if q==2 and sky_colors.size()<4:sky_colors.append([moment.phase,moment.light,moment.rain])
	ck(sky_colors.size()==4 and sky_colors[0][1]>sky_colors[3][1] and sky_colors[1][2]>sky_colors[0][2],"day, rain and night distinct")
	inks=[]
	await app.travel(0)
	await tick(5)
	ck(app.shop!=null and app.s.world==0 and app.cam.far==83.,"original store restored")
	for ref:WeakRef in refs:ck(ref.get_ref()==null,"Amber-only node or material was retained after departure")
	app.free()
	await tick(3)
	print("AMG VISUAL COEXISTENCE ",checks-failures,"/",checks," | ",sky_colors)
	quit(failures)
