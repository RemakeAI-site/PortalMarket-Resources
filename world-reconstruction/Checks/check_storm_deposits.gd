extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	assert(ProjectSettings.load_resource_pack("pm-world-8.pck",false))
	var a=load("res://scripts/main.gd").new()
	root.add_child(a)
	a.g.settings.quality=0
	a.start()
	await a.travel(8)
	await physics_frame
	var space=a.get_world_3d().direct_space_state
	for p in [Vector3(-2.51,0,3.55), Vector3(2.50,0,-3.30),Vector3(-3.82,0,4.0),Vector3(3.85,0,-3.85)]:
		var s=BoxShape3D.new();s.size=Vector3(.74,1.10,.74)
		var q=PhysicsShapeQueryParameters3D.new()
		q.shape=s;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.61);q.collision_mask=1
		var results:Array=[]
		for hit in space.intersect_shape(q,8):
			results.append(str(hit.collider.name)+"/"+str(hit.collider.get_meta("use","")))
		print("DEPOSIT ",p,": ",results)
	a.free();quit()
