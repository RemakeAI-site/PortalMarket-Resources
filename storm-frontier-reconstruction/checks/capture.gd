extends SceneTree
# Confirmed same player-height coordinates in ordinary Geometry, with survey
# availability to exercise the northern sector without altering normal saves.
var app: Node
var rows: Array = []
var sample_count := 12
var views := PackedStringArray()
var sky_clock := 36.0
var weather:Node
func _initialize() -> void: call_deferred("_capture")

func _view(name: String, p: Vector2, d: Vector3, out: String, lifted := 0.0) -> void:
	if not views.is_empty() and name not in views: return
	var y := 0.058
	if app.world.has_method("storm_dry_y"): y+=float(app.world.storm_dry_y(p.x,p.y))
	app.player.global_position = Vector3(p.x,y+lifted,p.y)
	app.player.velocity = Vector3.ZERO
	var v := d.normalized()
	app.player.rotation.y = atan2(-v.x,-v.z)
	app.cam.rotation.x = asin(v.y)
	# Apply the area-sensitive shelter and shore colors only after moving the camera.
	await process_frame
	if weather and weather.has_method("seek"): weather.seek(sky_clock)
	print("STORM_VIEW ",name," camera=",app.cam.global_position)
	if sample_count>0: await create_timer(.31).timeout # settled statistical sample
	for frame in 2: await RenderingServer.frame_post_draw
	var ms: Array[float] = []
	for i in sample_count:
		var tick := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		ms.append(float(Time.get_ticks_usec() - tick)/1000.0)
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var im := root.get_texture().get_image()
	assert(im.get_width() > 900 and calls > 0 and tris > 0)
	assert(im.save_jpg(out.path_join(name+".jpg"),.95)==OK)
	ms.sort()
	var result: Dictionary={"name":name,"draw_calls":calls,"primitives":tris,"samples":sample_count}
	if sample_count>0:
		result["median_frame_ms"]=ms[sample_count/2]
		result["p90_frame_ms"]=ms[mini(sample_count-1,floori(sample_count*.9))]
	rows.append(result)
	print("STORM_CAPTURE ",JSON.stringify(rows.back()))

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var count_slot := args.find("--samples")
	if count_slot>=0: sample_count=clampi(int(args[count_slot+1]),2,120)
	if "--shots-only" in args: sample_count=0
	var view_slot:=args.find("--views")
	if view_slot>=0: views=args[view_slot+1].split(",",false)
	DirAccess.make_dir_recursive_absolute(out)
	app = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality = int(args[1]) if args.size() > 1 else 2
	app.apply_settings()
	var state: Dictionary = app.survey_start_state()
	state.world=8
	state.pos=Vector3(0,.055,9.34)
	app.start(state)
	if "--portal-shell" in args:
		var frame:Node3D=app.world.return_portal
		for child:Node in frame.get_children():
			if child is Label3D: child.hide()
		var shell:=load("res://scripts/stf_portal.gd") as Script
		shell.build(app.a,frame,int(app.g.settings.quality))
		assert(frame.get_node_or_null("StormEarthenGate"))
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.hide()
	app.hand.hide()
	assert(app.world != null and int(app.s.world)==8)
	print("STORM_SCENE_MOUNTED")
	weather=app.level.get_node_or_null("StormAtmosphere")
	if "--storm" in args: sky_clock=116.0
	if "--night" in args: sky_clock=229.0
	var slot:=args.find("--weather-second")
	if slot>=0: sky_clock=float(args[slot+1])
	for i in maxi(2,mini(10,sample_count)): await RenderingServer.frame_post_draw
	await _view("entry",Vector2(0,9.34),Vector3(.04,.087,-1),out)
	await _view("west",Vector2(-12.28,4.35),Vector3(-5.81,.94,-5.27),out)
	await _view("east",Vector2(6.10,5.25),Vector3(10.3,1.51,-4.41),out)
	await _view("rift",Vector2(.94,2.77),Vector3(3.4,-.92,-2.89),out)
	await _view("north",Vector2(1.51,-15.60),Vector3(-1.5,2.12,-6.8),out)
	await _view("home",Vector2(.26,7.36),Vector3(-.035,.13,1),out)
	await _view("dispatch",Vector2(-7.12,-4.53),Vector3(-4.22,.96,-5.24),out)
	await _view("rear",Vector2(7.84,-25.1),Vector3(-10.2,2.21,6.78),out)
	if not views.is_empty():
		await _view("rim",Vector2(3.2,3.65),Vector3(-.2,-1.45,-1.),out)
		await _view("slot",Vector2(1.206,1.44),Vector3(1.,-1.6,-.64),out)
		await _view("span",Vector2(-13.81,-14.46),Vector3(-1.,.524,.46),out)
	if "--album-storm-dir" in args:
		var side_path:String=args[args.find("--album-storm-dir")+1]
		DirAccess.make_dir_recursive_absolute(side_path)
		var old_rows:=rows.duplicate()
		rows.clear()
		views=PackedStringArray()
		sky_clock=116.
		await _view("entry",Vector2(0,9.34),Vector3(.04,.087,-1),side_path)
		await _view("rift",Vector2(.94,2.77),Vector3(3.4,-.92,-2.89),side_path)
		await _view("rim",Vector2(3.2,3.65),Vector3(-.2,-1.45,-1.),side_path)
		await _view("slot",Vector2(1.206,1.44),Vector3(1.,-1.6,-.64),side_path)
		await _view("home",Vector2(.26,7.36),Vector3(-.035,.13,1),side_path)
		sky_clock=148.
		await _view("clearing",Vector2(0,9.34),Vector3(.04,.087,-1),side_path)
		sky_clock=72.35
		await _view("span",Vector2(-13.81,-14.46),Vector3(-1.,.524,.46),side_path)
		FileAccess.open(side_path.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
		rows=old_rows
	FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	app.free()
	RenderingServer.force_sync()
	for _i in 3: await process_frame
	quit()
