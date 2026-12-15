extends SceneTree
# Diagnostic camera placements; this is not a physical traversal test.
var app:Node
var rows:Array=[]
var only:PackedStringArray=[]
var count:=0
var weather_time:=NAN
var atmosphere:Node
func _initialize()->void:call_deferred("_capture")
func shot(key:String,feet:Vector2,dir:Vector3,out:String,lift:=0.)->void:
	if not only.is_empty() and key not in only:return
	var y:=.058+lift
	if app.world.has_method("amber_dry_y"):y+=float(app.world.amber_dry_y(feet.x,feet.y))
	app.player.global_position=Vector3(feet.x,y,feet.y)
	app.player.velocity=Vector3.ZERO
	var axis:=dir.normalized()
	app.player.rotation.y=atan2(-axis.x,-axis.z)
	app.cam.rotation.x=asin(axis.y)
	await process_frame
	if is_instance_valid(atmosphere) and is_finite(weather_time):
		atmosphere.seek(weather_time)
	for i in 2:await RenderingServer.frame_post_draw
	var ms:Array[float]=[]
	for i in count:
		var t:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		ms.append(float(Time.get_ticks_usec()-t)/1000.)
	ms.sort()
	var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var image:=root.get_texture().get_image()
	assert(image.get_width()==1280 and image.get_height()==720 and calls>0 and tris>0)
	assert(image.save_jpg(out.path_join(key+".jpg"),.95)==OK)
	var result:Dictionary={"name":key,"eye":str(app.cam.global_position),"draw_calls":calls,"primitives":tris,"samples":count}
	if is_instance_valid(atmosphere):
		var sky:Dictionary=atmosphere.snapshot()
		result["weather"]={"phase":sky.phase,"elapsed":sky.elapsed,"rain":sky.rain,"light":sky.light}
	if count>0:
		result["median_frame_ms"]=ms[count/2]
		result["p90_frame_ms"]=ms[mini(count-1,floori(count*.9))]
	rows.append(result)
	print("AMBER_CAPTURE ",JSON.stringify(result))
func _capture()->void:
	var args:=OS.get_cmdline_user_args()
	var out:=args[0]
	var q:=int(args[1])
	var views:=args.find("--views")
	if views>=0:only=args[views+1].split(",",false)
	var n:=args.find("--samples")
	if n>=0:count=clampi(int(args[n+1]),2,96)
	var time_arg:=args.find("--weather-time")
	if time_arg>=0:weather_time=float(args[time_arg+1])
	DirAccess.make_dir_recursive_absolute(out)
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=q
	app.apply_settings()
	var state:Dictionary=app.survey_start_state()
	state.world=9
	state.pos=Vector3(0,.058,9.34)
	app.start(state)
	app.set_process(false);app.set_physics_process(false)
	app.ui.hide();app.hand.hide()
	atmosphere=app.level.get_node_or_null(^"AmberAtmosphere")
	if is_finite(weather_time):
		assert(is_instance_valid(atmosphere) and atmosphere.has_method("seek") and atmosphere.has_method("snapshot"))
	assert(app.world!=null and int(app.s.world)==9)
	print("AMBER_MOUNTED Q",q)
	for nframe in 2:await RenderingServer.frame_post_draw
	await shot("entry",Vector2(0,9.34),Vector3(.025,.076,-1),out)
	await shot("west",Vector2(-10.72,4.52),Vector3(-6.19,.98,-4.35),out)
	await shot("east",Vector2(9.78,4.82),Vector3(6.26,1.08,-5.27),out)
	await shot("arch",Vector2(.6,1.64),Vector3(-2.44,1.29,-3.96),out)
	await shot("gate",Vector2(1.05,-6.2),Vector3(-.25,.25,-1),out)
	await shot("cascade",Vector2(-10.34,-19.67),Vector3(-3.15,1.92,-5.56),out)
	await shot("greenhouse",Vector2(-16.91,2.38),Vector3(0,.22,-1),out)
	await shot("home",Vector2(.26,7.36),Vector3(-.035,.13,1),out)
	if not only.is_empty():
		await shot("cascade_wide",Vector2(-14.40,-16.30),Vector3(.8,2.1,-5.30),out)
		await shot("east_interior",Vector2(14.20,-1.62),Vector3(.50,.21,-1.),out)
		await shot("royal_entry",Vector2(-15.60,4.52),Vector3(-.02,.16,-1.),out)
		await shot("rare_grove",Vector2(14.30,-22.80),Vector3(2.40,1.31,-3.30),out)
		await shot("garden_overlook",Vector2(1.60,-19.40),Vector3(-.72,.09,-1.0),out)
	FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	app.free()
	RenderingServer.force_sync()
	for i in 3:await process_frame
	quit(0)
