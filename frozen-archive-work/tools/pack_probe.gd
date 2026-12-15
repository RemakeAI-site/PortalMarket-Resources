extends SceneTree
# Confirm actual packed resources can be parsed by Godot, not just Python.
func _init() -> void: call_deferred("_probe")
func _probe() -> void:
	var args := OS.get_cmdline_user_args()
	print("VERSION ",ProjectSettings.get_setting("application/config/version"))
	assert(ProjectSettings.get_setting("application/config/version")=="2.9.0")
	assert(not ResourceLoader.exists("res://scripts/frozen_world.gd"))
	assert(ProjectSettings.load_resource_pack(args[0],false))
	assert(ResourceLoader.exists("res://scripts/frozen_world.gd"))
	for path in ["res://scripts/frozen_world.gd","res://scripts/main.gd","res://scripts/expedition_frontier.gd","res://scripts/world_perimeter.gd"]:
		assert(ResourceLoader.load(path)!=null)
	var bound: Script=load("res://scripts/world_perimeter.gd")
	assert(bound.safe_spawn(5,Vector2(18.45,-11.2)))
	print("PACK PARSE AND LAZY WORLD OK")
	quit()
