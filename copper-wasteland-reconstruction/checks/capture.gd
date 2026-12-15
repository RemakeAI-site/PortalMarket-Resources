extends SceneTree
# Confirmed same player-height coordinates in ordinary Geometry, with survey
# availability to exercise the northern sector without altering normal saves.
var app: Node
var rows: Array = []
var sample_count := 12
var views := PackedStringArray()
func _initialize() -> void: call_deferred("_capture")

func _view(name: String, p: Vector2, d: Vector3, out: String, lifted := 0.0) -> void:
	if not views.is_empty() and name not in views: return
	var y := 0.058
	if app.world.has_method("copper_height"):
		y += float(app.world.copper_height(p.x,p.y))
	app.player.global_position = Vector3(p.x,y+lifted,p.y)
	app.player.velocity = Vector3.ZERO
	var v := d.normalized()
	app.player.rotation.y = atan2(-v.x,-v.z)
	app.cam.rotation.x = asin(v.y)
	if sample_count>0: await create_timer(.31).timeout # settled statistical sample
	await process_frame
	await RenderingServer.frame_post_draw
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
	print("COPPER_CAPTURE ",JSON.stringify(rows.back()))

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
	state.world=6
	state.pos=Vector3(0,.055,9.34)
	app.start(state)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.hide()
	app.hand.hide()
	assert(app.world != null and int(app.s.world)==6)
	print("COPPER_SCENE_MOUNTED")
	var weather := app.level.get_node_or_null("CopperAtmosphere") as Node
	if weather and "--storm" in args and weather.has_method("seek"): weather.seek(116.0)
	for i in mini(10,sample_count): await RenderingServer.frame_post_draw
	await _view("entry",Vector2(0,9.34),Vector3(-.13,.12,-1),out)
	await _view("west",Vector2(-8.2,5.35),Vector3(-.61,.11,-1),out)
	await _view("east",Vector2(8.7,3.8),Vector3(.63,.08,-1),out)
	await _view("north",Vector2(.4,-11.4),Vector3(.36,.18,-1),out)
	await _view("home",Vector2(.26,7.36),Vector3(-.035,.13,1),out)
	await _view("rail",Vector2(12.7,-7.5),Vector3(.6,.065,-1),out)
	await _view("forge",Vector2(1.79,-4.38),Vector3(2.37,6.28,-13.54),out)
	await _view("east-approach",Vector2(10,7.1),Vector3(.63,.12,-1),out)
	await _view("viaduct",Vector2(15.73,-6.12),Vector3(3.12,-.35,-6.88),out)
	if "--interiors" in args:
		await _view("dispatch",Vector2(-7.68,-1.86),Vector3(.66,.07,-1),out)
		await _view("repair",Vector2(-12.20,.4),Vector3(-.38,.05,-1),out)
		await _view("power-room",Vector2(17.68,.23),Vector3(.21,.07,-1),out)
		await _view("casting",Vector2(3.83,-16.01),Vector3(.76,.00,-1),out)
		await _view("forge-balcony",Vector2(1.76,-14.35),Vector3(3.10,3.26,-7.07),out,5.10)
		await _view("freight-deck",Vector2(15.86,-11.1),Vector3(.66,-.085,-1),out,2.1)
	FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	app.free()
	quit()
