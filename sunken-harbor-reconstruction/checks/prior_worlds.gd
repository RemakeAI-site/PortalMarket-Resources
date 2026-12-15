extends SceneTree
## Short touchpoint regression, not a re-audit of previous locations.
func _initialize()->void: call_deferred("_run")
func _run()->void:
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	var data:Dictionary=app.survey_start_state()
	app.start(data)
	await app.travel(5)
	assert(app.world.new_frozen and app.level.find_child("FrozenArchive29",true,false)!=null)
	assert(app.frozen_activity!=null)
	await app.travel(0)
	assert(app.shop!=null)
	await app.travel(6)
	assert(app.world.new_copper and app.level.find_child("CopperWasteland210",true,false)!=null)
	assert(app.copper_activity!=null)
	var fixture:=Node3D.new()
	app.level.add_child(fixture)
	var model:Node3D=app.a.product(fixture,Vector3.ZERO,"x6_7",1.0)
	var mesh:=model.get_child(0) as MeshInstance3D
	assert(mesh and mesh.mesh and mesh.mesh.get_aabb().size.y>.04)
	await app.travel(0)
	assert(app.shop!=null and is_equal_approx(app.cam.far,83.0))
	app.free()
	for i in 8: await process_frame
	print("SUNKEN PREVIOUS WORLDS 8 checks passed, genuine prior Frost/Copper scenes, product and store")
	quit()
