extends SceneTree
const T=preload("res://scripts/amg_terrain.gd")
func _initialize()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var begin:=Time.get_ticks_usec()
	var geo:=T.build(null,stage,2)
	print("AMG_W01 smoke ",geo.get_child_count()," children ",Time.get_ticks_usec()-begin," μs")
	stage.free()
	quit()
