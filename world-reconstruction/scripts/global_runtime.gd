extends RefCounted

# IDs are not contiguous: 4 belongs to the workshop, not a destination.
# Do not pull in the other nine art scripts (or their shader dependencies)
# when the first expedition starts. Keep only the scripts that have been
# used, as in main._scene_script. The cache holds no Node or scene data.
const ART_SLOT := {1:1, 2:2, 3:3, 5:4, 6:5, 7:6, 8:7, 9:8, 10:9, 11:10}

static var _skins := {}

static func mount(level: Node3D, world: int, quality: int) -> void:
	if not ART_SLOT.has(world) or not is_instance_valid(level) or level.has_meta(&"expedition_skin"):
		return
	var path := "res://scripts/global_w%02d.gd" % int(ART_SLOT[world])
	if not _skins.has(world): _skins[world] = load(path)
	var skin := _skins[world] as GDScript
	if not skin:
		push_error("Missing expedition artwork: " + path)
		return
	level.set_meta(&"expedition_skin", world)
	if world == 1:
		skin.decorate(level, quality)
		return
	var layer := Node3D.new()
	layer.name = "GlobalWorldVisuals"
	level.add_child(layer)
	skin.decorate(layer, quality)
