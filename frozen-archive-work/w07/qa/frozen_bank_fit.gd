extends SceneTree
const Bank := preload("res://scripts/frozen_bank.gd")
func _initialize() -> void:
	call_deferred("_start")
func _start() -> void:
	var level := Node3D.new()
	root.add_child(level)
	var bank := Bank.build(null,level,1)
	await physics_frame
	await physics_frame
	print("Bodies ",bank.find_children("*","StaticBody3D",true,false).size())
	for key:String in ["Extractor","KeyReader"]:
		var body := bank.get_node(key) as StaticBody3D
		var point := body.global_position
		var query := PhysicsRayQueryParameters3D.create(Vector3(point.x,1.59,point.z+1.45),point,3)
		var hit := bank.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.get("collider")!=body: push_error("blocked target: "+key); quit(1); return
		print("clear ",key," ",point)
	quit()
