extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("_probe")
func expect(x: bool, label: String) -> void:
	if x: return
	failures+=1
	push_error(label)
func _probe() -> void:
	var args:=OS.get_cmdline_user_args()
	var version: String=ProjectSettings.get_setting("application/config/version")
	expect(version=="2.10.0","version parsed by engine")
	expect(not ResourceLoader.exists("res://scripts/cpr_world.gd"),"Copper is absent until lazy pack")
	expect(not ResourceLoader.exists("res://scripts/frozen_world.gd"),"Frost remains lazy too")
	expect(ProjectSettings.load_resource_pack(args[0],false),"load Copper world pack")
	expect(ResourceLoader.exists("res://scripts/cpr_world.gd"),"Copper coordinator mounted")
	for path: String in ["res://scripts/cpr_world.gd","res://scripts/main.gd","res://scripts/expedition_frontier.gd","res://scripts/world_perimeter.gd","res://scripts/recon/mech_6.gd"]:
		expect(ResourceLoader.load(path)!=null,path)
	var bound: Script=load("res://scripts/world_perimeter.gd")
	expect(bound.safe_spawn(6,Vector2(19.1,-12)),"Widened east viaduct")
	expect(not bound.safe_spawn(6,Vector2(23.5,-20)),"No escape east")
	if args.size()>1:
		expect(ProjectSettings.load_resource_pack(args[1],false),"Frost pack still mounts")
		expect(ResourceLoader.load("res://scripts/frozen_world.gd")!=null,"Frost exact world preserved")
	print("COPPER PACK ", version," 13 checks; failures: ",failures)
	quit(failures)
