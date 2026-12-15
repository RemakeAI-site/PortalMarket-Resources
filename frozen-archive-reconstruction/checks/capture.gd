extends SceneTree
# Confirmed same player-height coordinates in ordinary Geometry, with survey
# availability to exercise the northern sector without altering normal saves.
var app: Node
var rows: Array = []
var sample_count := 12
var views := PackedStringArray()
func _initialize() -> void: call_deferred("_capture")

func _view(name: String, p: Vector2, d: Vector3, out: String) -> void:
	if not views.is_empty() and name not in views: return
	var y := 0.058
	if app.world.has_method("frozen_height"):
		y += float(app.world.frozen_height(p.x,p.y))
	app.player.global_position = Vector3(p.x,y,p.y)
	app.player.velocity = Vector3.ZERO
	var v := d.normalized()
	app.player.rotation.y = atan2(-v.x,-v.z)
	app.cam.rotation.x = asin(v.y)
	await create_timer(.31).timeout # settle room LOD; QA only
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
	rows.append({"name":name,"draw_calls":calls,"primitives":tris,"samples":sample_count,"median_frame_ms":ms[sample_count/2],"p90_frame_ms":ms[mini(sample_count-1,floori(sample_count*.9))]})
	print("FROZEN_CAPTURE ",JSON.stringify(rows.back()))

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var count_slot := args.find("--samples")
	if count_slot>=0: sample_count=clampi(int(args[count_slot+1]),2,120)
	var view_slot:=args.find("--views")
	if view_slot>=0: views=args[view_slot+1].split(",",false)
	DirAccess.make_dir_recursive_absolute(out)
	app = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality = int(args[1]) if args.size() > 1 else 2
	app.apply_settings()
	var state: Dictionary = app.survey_start_state()
	state.world=5
	state.pos=Vector3(0,.055,9.34)
	app.start(state)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.hide()
	app.hand.hide()
	assert(app.world != null and int(app.s.world)==5)
	print("FROZEN_SCENE_MOUNTED")
	var weather := app.level.get_node_or_null("FrozenAtmosphere") as Node
	if weather and "--storm" in args and weather.has_method("seek"): weather.seek(116.0)
	for i in mini(10,sample_count): await RenderingServer.frame_post_draw
	await _view("entry", Vector2(0,9.34), Vector3(-.14,.135,-1),out)
	await _view("west", Vector2(-9.0,5.25), Vector3(-.82,.095,-.56),out)
	await _view("east", Vector2(8.7,3.8), Vector3(.66,.09,-.75),out)
	await _view("north", Vector2(.35,-12.6), Vector3(-.07,.2,-1),out)
	await _view("home", Vector2(.26,7.36), Vector3(-.035,.13,1),out)
	await _view("observatory", Vector2(-11.1,-15.65), Vector3(-.16,.19,-1),out)
	if "--new-interiors" in args:
		await _view("lab", Vector2(-15.0,1.1), Vector3(-.06,.04,-1),out)
		await _view("tarn", Vector2(8.15,9.25), Vector3(.02,-.48,-1),out)
		await _view("glacier-mouth", Vector2(12.37,1.48), Vector3(.52,.12,-1),out)
		await _view("glacier-heart", Vector2(15.15,-3.48), Vector3(.82,.06,-.34),out)
		await _view("bank-interior", Vector2(.18,-17.07), Vector3(.03,.13,-1),out)
	FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	app.free()
	quit()
