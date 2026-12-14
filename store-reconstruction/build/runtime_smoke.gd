extends SceneTree

var checks := 0

func _initialize() -> void: call_deferred("_test")
func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("GLOBAL FAIL " + label)
		quit(1)
		assert(ok, label)
	checks += 1

func nodes_of(node: Node, category: String) -> int:
	var n: int = int(node.is_class(category))
	for c in node.get_children(): n += nodes_of(c,category)
	return n

func _test() -> void:
	var all := [1,2,3,5,6,7,8,9,10,11]
	var save = load("res://scripts/save.gd")
	check(ProjectSettings.load_resource_pack("pm-world-shared.pck",false),"shared mounts")
	for id in all:
		check(ProjectSettings.load_resource_pack("pm-world-%d.pck"%id,false),"world %d mounts"%id)
	var fn = load("res://scripts/main.gd")
	check(fn != null and fn.can_instantiate(),"main script")
	var app = fn.new()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	var normal: bool = not save.survey_mode()
	var smoke_only := "--shop-only" in OS.get_cmdline_user_args()
	var saved: Dictionary = save.read("auto") if "--keep-save" in OS.get_cmdline_user_args() else {}
	var original: Dictionary = saved.duplicate(true)
	app.start(saved)
	if not saved.is_empty():
		for k in ["stage","cash","gates","stock","bag","tool","pack"]:
			check(original.get(k)==app.s.get(k),"older save "+k)
	check(app.playing and int(app.s.world)==0 and app.shop!=null,"shop can start")
	if normal or smoke_only:
		check(app.s.stage==1 if normal else app.s.stage==5,"correct shop progression")
		check(not save.read("auto").is_empty(),"autosave")
		print("GLOBAL ORDINARY ",checks)
		app.free();quit();return
	check(not FileAccess.file_exists("user://auto.pm"),"survey does not use ordinary save")
	for id in all:
		if "--focus-first-wave" in OS.get_cmdline_user_args() and id not in [1,2,3,5,6,7]: continue
		var w0: int = int(app.s.world)
		check(w0==0,"left from shop")
		var t:=Time.get_ticks_msec()
		await app.travel(id)
		check(int(app.s.world)==id and app.world!=null,"arrived %d"%id)
		check(app.world.return_portal!=null,"return portal %d"%id)
		check(not app.switching and not app.ui.veil.visible,"transition cleared %d"%id)
		var layer: Node = app.level.get_node_or_null("GlobalWorldVisuals")
		if layer:
			check(layer.get_child_count()>0,"visual layer populated %d"%id)
			check(nodes_of(layer,"CollisionObject3D")==0,"layer has no collision %d"%id)
		print("WORLD ",id,", nodes ",nodes_of(app.level,"Node3D"),", transition ",Time.get_ticks_msec()-t, " ms")
		await app.travel(0)
		check(int(app.s.world)==0 and app.shop!=null,"returned %d"%id)
		check(not app.switching and not app.ui.veil.visible,"return cleared %d"%id)
	check(not FileAccess.file_exists("user://auto.pm"),"survey save isolation after runs")
	print("GLOBAL COMBINED ",checks)
	app.free();quit()
