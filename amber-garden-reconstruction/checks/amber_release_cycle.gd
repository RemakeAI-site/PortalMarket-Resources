extends SceneTree
# Controlled local scene lifetimes. Native Dummy reports CPU object counters;
# do not interpret zero GL byte counters as zero physical GPU memory.
var app:Node
var failures:=0
var checks:=0
var evidence:Array=[]
func _initialize()->void:call_deferred("_run")
func ck(value:bool,what:String)->void:
	checks+=1
	if not value:failures+=1;push_error(what)
func ticks(n:int)->void:
	for i in n:
		await process_frame
		if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
func record(stage:String)->Dictionary:
	return {"stage":stage,"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var out:=args[0] if not args.is_empty() and not str(args[0]).begins_with("--") else "user://amber-release-cycles.json"
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	app.start(app.survey_start_state())
	app.set_physics_process(false)
	await ticks(3)
	evidence.append(record("initial store"))
	var ordinary_ledger:Dictionary=app.s.sold.duplicate()
	for i:int in range(3):
		await app.travel(9)
		await ticks(3)
		ck(int(app.s.world)==9 and app.world.new_amber and app.cam.far==124.,"warm-entry ID 9")
		var refs:Array[WeakRef]=[weakref(app.level)]
		for name:String in ["AmberGarden213","AmberBotany","AmberSeedHall","AmberRoyal","AmberResin","AmberFauna","AmberGoldenGate","AmberSeedVaultFrame","AmberAtmosphere","AmberActivity","AmberMotion","AmberMicro"]:
			var n:Node=app.level.find_child(name,true,false)
			if is_instance_valid(n):refs.append(weakref(n))
		var group:Node=app.level.find_child("AmberGarden213",true,false)
		if is_instance_valid(group) and group.has_meta(&"amg_terrain_material"):
			refs.append(weakref(group.get_meta(&"amg_terrain_material")))
		evidence.append(record("Amber mounted %s"%i))
		# A directly adjacent office is the store. On alternate pass explicitly
		# touch a former updated world without recreating its entire audit.
		if i==0:
			await app.travel(8)
			await ticks(4)
			ck(app.world.new_storm and app.cam.far==136. and app.level.find_child("StormFrontier212",true,false)!=null,"Storm still mounts")
			for w:WeakRef in refs:ck(w.get_ref()==null,"ID9 content released during adjacent world switch")
		await app.travel(0)
		await ticks(5)
		ck(app.shop!=null and int(app.s.world)==0 and app.cam.far==83.,"original store view restored")
		ck(not app.level.has_meta(&"amber_shoe") and not app.level.has_meta(&"amber_audio_live"),"no foreign audio hooks after departure")
		for w:WeakRef in refs:ck(w.get_ref()==null,"ID9 visual/component released")
		ck(app.s.sold==ordinary_ledger,"no trade produced by travel")
		evidence.append(record("return %s"%i))
	var rows:=evidence.filter(func(row):return str(row.stage).begins_with("return "))
	ck(rows.size()==3 and rows[2].orphans<=rows[0].orphans and rows[2].resources<=rows[0].resources+2,"no accumulating retained gameplay resources")
	FileAccess.open(out,FileAccess.WRITE).store_string(JSON.stringify(evidence,"  "))
	app.free()
	RenderingServer.force_sync()
	await ticks(5)
	print("AMG SCENE LIFETIME ",checks-failures,"/",checks)
	quit(failures)
