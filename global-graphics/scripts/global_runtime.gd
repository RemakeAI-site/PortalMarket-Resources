extends RefCounted

# New scenery lives and dies with this world, and contains only renderer-facing nodes.
static func mount(level: Node3D, world: int, quality: int) -> void:
	var skin: GDScript
	match world:
		1: skin = preload("res://scripts/global_w01.gd")
		2: skin = preload("res://scripts/global_w02.gd")
		3: skin = preload("res://scripts/global_w03.gd")
		5: skin = preload("res://scripts/global_w04.gd")
		6: skin = preload("res://scripts/global_w05.gd")
		7: skin = preload("res://scripts/global_w06.gd")
		8: skin = preload("res://scripts/global_w07.gd")
		9: skin = preload("res://scripts/global_w08.gd")
		10: skin = preload("res://scripts/global_w09.gd")
		11: skin = preload("res://scripts/global_w10.gd")
		_: return
	if world == 1:
		skin.decorate(level, quality)
		return
	var layer = Node3D.new()
	layer.name = "GlobalWorldVisuals"
	level.add_child(layer)
	skin.decorate(layer, quality)
