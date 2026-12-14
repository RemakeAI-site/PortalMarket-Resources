extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(c:bool, detail:String) -> bool:
	if not c:
		push_error("TRACE_FAIL "+detail)
		failures += 1
		return false
	checks += 1
	return true

func aim(a,r,id:String) -> bool:
	var body: StaticBody3D = r.sites[id].body
	var at := body.global_position
	for j in 12:
		var theta := j*TAU/12.0
		var point := at + Vector3(cos(theta)*1.71,0,sin(theta)*1.71)
		a.player.position = Vector3(point.x, at.y-.91, point.z)
		a.player.velocity=Vector3.ZERO
		a.cam.look_at(at,Vector3.UP)
		a.ray()
		if a.focus == "contract:"+id: return true
	return false

func run() -> void:
	var file_path: String = OS.get_environment("TRACE_FILE")
	var traces = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not check(traces is Dictionary,"trace input"):
		quit(1)
		return
	var a = load("res://scripts/main.gd").new()
	root.add_child(a)
	a.g.settings.quality=0
	a.start()
	check(ProjectSettings.load_resource_pack("pm-world-shared.pck",false),"shared mounts")
	var rooms := [1,2,3,5,6,7,8,9,10,11]
	for id in rooms:
		if not traces.has(str(id)): continue
		check(ProjectSettings.load_resource_pack("pm-world-%d.pck"%id,false),"world %d mounts"%id)
		await a.travel(id)
		await physics_frame
		await process_frame
		var r = a.recon_activity
		if not check(is_instance_valid(r),"activity "+str(id)): continue
		var item: String = r.cfg.reward
		var before: int = a.g.count(a.s.bag,item)
		var t: float = a.s.time
		for action in traces[str(id)]:
			var key: String = action[0]
			a.s.time=t+float(action[1])
			if check(r.sites.has(key),"known station "+key+" world "+str(id)) and check(aim(a,r,key),"clear ray "+key+" world "+str(id)):
				a.interact()
		check(r.rec.get("ready",false),"solved world "+str(id))
		var claim_at: String = r.claim_only
		if claim_at.is_empty(): claim_at = str(traces[str(id)][-1][0])
		# A full backpack must not destroy the reward.
		var held: Dictionary = a.s.bag.duplicate()
		a.s.bag["e0"] = a.g.bag_capacity()+1
		if check(aim(a,r,claim_at),"claim ray"):
			a.interact()
		check(r.rec.get("ready",false) and not r.rec.get("claimed",false),"reward retained with full bag")
		a.s.bag = held
		a.interact()
		check(a.g.count(a.s.bag,item)==before+1 and r.rec.get("claimed",false),"exactly one award")
		a.interact()
		check(a.g.count(a.s.bag,item)==before+1,"cannot double-claim")
		await a.travel(0)
		a.g.unload()
		check(a.g.count(a.s.stock,item)>=1,"reward in receiving stock")
		print("TRACE ",id," ",checks, " err ",failures)
	check(not FileAccess.file_exists("user://auto.pm"),"survey save isolated")
	a.free();print("TRACE_RESULT ",checks," ",failures);quit(0 if failures==0 else 1)
