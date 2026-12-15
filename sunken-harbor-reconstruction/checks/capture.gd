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
	if app.world.has_method("sunken_height"):
		if app.world.new_sunken and name in ["west","east","reef","entry","home"]:
			y += float(app.world.sunken_dry_y(p.x,p.y))
			if name in ["west","east"]: y=maxf(y,.408) # match the neighboring raised walkway eye height
		else: y += float(app.world.sunken_height(p.x,p.y))
	app.player.global_position = Vector3(p.x,y+lifted,p.y)
	app.player.velocity = Vector3.ZERO
	var v := d.normalized()
	app.player.rotation.y = atan2(-v.x,-v.z)
	app.cam.rotation.x = asin(v.y)
	# Apply the area-sensitive shelter and shore colors only after moving the camera.
	await process_frame
	if weather and weather.has_method("seek"): weather.seek(sky_clock)
	print("SUNKEN_VIEW ",name," camera=",app.cam.global_position)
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
	print("SUNKEN_CAPTURE ",JSON.stringify(rows.back()))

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
	state.world=7
	state.pos=Vector3(0,.055,9.34)
	app.start(state)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.hide()
	app.hand.hide()
	assert(app.world != null and int(app.s.world)==7)
	print("SUNKEN_SCENE_MOUNTED")
	weather=app.level.get_node_or_null("SunkenAtmosphere")
	if "--storm" in args: sky_clock=116.0
	if "--night" in args: sky_clock=229.0
	var slot:=args.find("--weather-second")
	if slot>=0: sky_clock=float(args[slot+1])
	for i in maxi(2,mini(10,sample_count)): await RenderingServer.frame_post_draw
	await _view("entry",Vector2(0,9.34),Vector3(.04,.105,-1),out)
	await _view("west",Vector2(-9.85,6.90),Vector3(-8.1,2.23,-7.52),out)
	await _view("east",Vector2(10.62,6.4),Vector3(6.66,1.22,-7.91),out)
	if "--paths" in args:
		await _view("west-path",Vector2(-10.66,6.9),Vector3(-7.2,2.33,-7.73),out)
		await _view("east-path",Vector2(10.75,5.68),Vector3(6.5,1.45,-7.2),out)
	await _view("lighthouse",Vector2(-5.0,8.9),Vector3(-12.75,4.93,-9.75),out)
	await _view("north",Vector2(1.51,-16.8),Vector3(9.65,.04,-7.51),out)
	await _view("home",Vector2(.26,7.36),Vector3(-.035,.13,1),out)
	await _view("quarter",Vector2(-3.70,-2.95),Vector3(-4.2,1.4,-5.8),out)
	await _view("reef",Vector2(11.98,-22.50),Vector3(.62,-.15,-1),out)
	if "--interiors" in args and app.world.new_sunken:
		var ship:Vector2=Vector2(17.48,-3.42)
		var ship_lift:float=.31-float(app.world.sunken_height(ship.x,ship.y))
		await _view("hold",ship,Vector3(.11,-.38,-2.63),out,ship_lift)
		var tower:=Vector2(-15.53,-.85)
		var tower_lift:float=10.50-float(app.world.sunken_height(tower.x,tower.y))
		await _view("gallery",tower,Vector3(21.5,-7.9,-17.6),out,tower_lift)
		await _view("harbor-stalls",Vector2(-10.43,5.72),Vector3(.16,.12,-1),out)
		await _view("silk-court",Vector2(-6.10,-19.47),Vector3(-.62,.03,-.88),out)
		await _view("bay-hoist",Vector2(13.96,-14.00),Vector3(.86,.08,-.48),out)
	FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	app.free()
	RenderingServer.force_sync()
	for _i in 3: await process_frame
	quit()
