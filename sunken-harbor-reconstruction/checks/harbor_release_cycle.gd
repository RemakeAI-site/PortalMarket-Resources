extends SceneTree
## Controlled memory sampling. On Web, transfer and rendering timings are
## measured separately. GL may not expose all byte counters reliably.
var app:Node
var failures:=0
var out:Array=[]
func _initialize()->void: call_deferred("_run")

func settle(n:=3)->void:
	for i in range(n):
		await process_frame
		if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw

func memory(label:String)->Dictionary:
	return {"scene":label,
		"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"buffer_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
		"objects":Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}

func verify(v:bool,label:String)->void:
	if v:return
	failures+=1
	push_error(label)

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var outpath:=args[0] if not args.is_empty() and not str(args[0]).begins_with("--") else "user://sunken-memory.json"
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	app.start(app.survey_start_state())
	app.set_physics_process(false)
	await settle(3)
	out.append(memory("store-cold"))
	var cycles:=3
	for i in range(cycles):
		await app.travel(7)
		await settle(2)
		verify(int(app.s.world)==7,"harbor mounted")
		var weak:Array[WeakRef]=[weakref(app.level)]
		for name in ["SunkenHarbor211","SunkenOcean","SunkenFleet","GreatLighthouse","SunkenDocks","SunkenFishingActivity","SunkenHarborAtlas","TidalWater","SunkenAtmosphere","SunkenFinishes","SunkenMotion","Waterline","SilverWings"]:
			var n:Node=app.level.find_child(name,true,false)
			if is_instance_valid(n): weak.append(weakref(n))
		out.append(memory("harbor-%s"%i))
		print("SUNKEN MEM ",JSON.stringify(out.back()))
		await app.travel(0)
		await settle(4)
		verify(app.shop!=null and not is_instance_valid(app.world),"store remounted")
		for w in weak: verify(w.get_ref()==null,"every tracked world node released")
		out.append(memory("store-%s"%i))
		print("SUNKEN MEM ",JSON.stringify(out.back()))
	var stores:Array=out.filter(func(x): return str(x.scene).begins_with("store-") and x.scene!="store-cold")
	if stores.size()==3:
		verify(stores[2].orphans<=stores[0].orphans,"no progressive orphan growth")
		verify(stores[2].resources<=stores[0].resources+2,"no progressive resource growth")
		var a:int=stores[0].texture_bytes
		var b:int=stores[2].texture_bytes
		if a>0 and b>0: verify(b<=a+4096,"no progressive texture growth")
	FileAccess.open(outpath,FileAccess.WRITE).store_string(JSON.stringify(out,"  "))
	app.free()
	RenderingServer.force_sync()
	await settle(5)
	print("SUNKEN RELEASE CYCLES ",cycles," failures=",failures)
	quit(failures)
