extends SceneTree
var app
var out: String
var entries: Array = []
func _initialize() -> void: call_deferred("_render")
func sample(tag: String, foot: Vector3, direction:Vector3) -> void:
	var d:=direction.normalized()
	app.player.position=foot
	app.player.velocity=Vector3.ZERO
	app.cam.position.y=1.57
	app.player.rotation.y=atan2(-d.x,-d.z)
	app.cam.rotation.x=asin(d.y)
	if tag=="17-corridor":
		for sub in 35:
			app.shop.update(12.0+(sub-35)/60.0,1.0/60,app.player.position,app.tasks)
	app.shop.update(12.0,1.0/60,app.player.position,app.tasks)
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	assert(calls>0 and tris>0 and image.get_width()>=600)
	assert(image.save_jpg(out.path_join(tag+".jpg"),.94)==OK)
	var row: Array=[tag,calls,tris,app.s.stage,str(foot),str(d)]
	entries.append(row)
	var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(entries,"  "))
	f.close()
	print("SHOP_FRAME ",JSON.stringify(row))
func stage(stage_id: int, unlocked: bool) -> void:
	seed(863)
	var state:Dictionary
	if stage_id==5:
		state=app.survey_start_state()
		state.shelves[0].assortment={"e0":2,"e1":2}
		state.shelves[1].assortment={"e1":2,"e2":1}
	else:
		app.g.fresh();state=app.g.s
	state.stage=stage_id
	state.open=true
	state.door=unlocked
	if unlocked: state.flags["moved"]=true
	state.dirt=0.0
	app.start(state)
	app.set_process(false);app.set_physics_process(false)
	app.ui.hide();app.hand.hide()
	await process_frame
func _render() -> void:
	var args:=OS.get_cmdline_user_args()
	var packs:String=args[0];out=args[1]
	DirAccess.make_dir_recursive_absolute(out)
	for suffix in ["shared",1,2,3,5,6,7,8,9,10,11]:
		assert(ProjectSettings.load_resource_pack(packs.path_join("pm-world-%s.pck"%suffix),false))
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	root.msaa_3d=0
	await stage(1,false)
	if args.size()<4 or args[3]!="stage5":
		await sample("01-entrance",Vector3(0,.033,1.98),Vector3(-.25,-.11,-1))
		await sample("02-ceiling",Vector3(.25,.033,1.95),Vector3(-.17,.81,-1))
		await sample("03-front-door",Vector3(-.28,.033,0),Vector3(.04,.04,1))
		await sample("04-window",Vector3(-1.94,.033,1.32),Vector3(-.28,.015,1))
	await stage(5,false)
	await sample("05-shop",Vector3(-.66,.033,1.89),Vector3(1,-.08,-.68))
	await sample("06-shelves",Vector3(.23,.033,-.61),Vector3(-1,-.065,-.38))
	await sample("07-store-hidden",Vector3(.34,.033,-.65),Vector3(-.18,-.03,-1))
	await sample("08-window2",Vector3(1.63,.033,2.38),Vector3(.38,.035,1))
	for pair in [[4.37,"09-window3"],[6.67,"10-window4"],[8.97,"11-window5"],[11.27,"12-window6"],[13.57,"13-window7"],[14.59,"14-window8"]]:
		await sample(pair[1],Vector3(pair[0],.033,1.55),Vector3(0,.025,1))
	await sample("15-city-perspective",Vector3(7.5,.033,2.4),Vector3(-.73,.02,1))
	await sample("16-stock",Vector3(2.16,.033,-3.48),Vector3(1,.035,-.41))
	await sample("17-corridor",Vector3(.22,.033,-3.54),Vector3(-1,-.027,-.13))
	# Fixed inspection camera outside the playable boundary, for facade comparison only.
	await sample("18-facade",Vector3(.34,.08,8.35),Vector3(-.54,.28,-5.15))
	await stage(5,true)
	await sample("19-lab-collector",Vector3(.06,.04,-4.9),Vector3(-.39,.05,-.92))
	await sample("20-portals",Vector3(.78,.04,-5.17),Vector3(-.884,.049,-.469))
	await sample("21-lab-ceiling",Vector3(-5.09,.04,-4.875),Vector3(.625,.255,-.738))
	print("SHOP_PHOTOS_OK ",entries.size())
	app.free();quit()
