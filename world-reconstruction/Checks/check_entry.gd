extends SceneTree
var count := 0
func check(cond:bool, tag:String) -> void:
	if not cond:
		push_error("FAIL "+tag)
		quit(1)
		assert(cond,tag)
	count += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var main := load("res://scripts/main.gd")
	check(main != null and main.can_instantiate(),"parse")
	var app = main.new()
	root.add_child(app)
	check(app.ui.page == "title" and not is_instance_valid(app.level),"title no shop")
	app.g.settings.quality=0
	app.apply_settings()
	app.start()
	check(app.shop != null and app.s.world == 0,"shop")
	var SaveProbe = load("res://scripts/save.gd")
	check(SaveProbe.survey_mode(),"survey")
	var all := [1,2,3,5,6,7,8,9,10,11]
	check(ProjectSettings.load_resource_pack("pm-world-shared.pck",false),"shared mounts")
	for id in all:
		check(ProjectSettings.load_resource_pack("pm-world-%d.pck"%id,false),"world %d mounts"%id)
		var priors: Dictionary = app.s.bag.duplicate()
		await app.travel(id)
		check(app.s.world==id and is_instance_valid(app.world) and is_instance_valid(app.world.return_portal),"world return exists %d"%id)
		check(is_instance_valid(app.recon_activity) and app.recon_activity.sites.size() >= 3,"stations %d"%id)
		var w: Node3D = app.level.get_node_or_null("ReconstructedScenery")
		check(w != null and w.get_child_count()>0, "rebuilt scene %d"%id)
		var r = app.recon_activity
		check(r.world == id and app.g.items[r.cfg.reward].origin == id,"reward player origin %d"%id)
		r.activate("__guide")
		check(app.ui.page=="recon_guide","guide")
		app.ui.close()
		for key in r.sites:
			check(r.sites[key].body.collision_layer == 2, "ray only "+key)
			check(not r.prompt(key).is_empty(),"clickable "+key)
		var item: String = r.cfg.reward
		# Transition/gate/economy integration test independent of each world's solution harness.
		r.rec.ready = true
		check(r.claim() and not r.claim(), "claim once %d"%id)
		check(int(app.s.bag.get(item,0)) == int(priors.get(item,0))+1, "correct single item")
		await app.travel(0)
		check(app.s.world==0 and app.shop!=null and not is_instance_valid(app.recon_activity),"returns and unloads")
		app.g.unload()
		check(app.s.stock.has(item),"moves to shop inventory")
	check(not FileAccess.file_exists("user://auto.pm"),"survey isolation")
	print("WORLD_INTEGRATION_PASS ",count)
	app.free();quit()
