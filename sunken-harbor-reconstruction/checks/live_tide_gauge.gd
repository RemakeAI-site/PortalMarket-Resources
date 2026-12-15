extends SceneTree
func _initialize()->void: call_deferred("_run")
func _run()->void:
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var seed:Dictionary=app.survey_start_state()
	seed.world=7
	seed.pos=Vector3(0,.06,9.34)
	seed.time=2.
	app.start(seed)
	app.set_process(false)
	app.set_physics_process(false)
	await physics_frame
	var world=app.world
	assert(world.new_sunken and is_instance_valid(world.sunken_ocean))
	var glass:MeshInstance3D=world.sunken_docks.get_node("SaltWeighhouse")
	var mate:ShaderMaterial=glass.material_override
	assert(is_equal_approx(float(mate.get_shader_parameter("staff_travel")),.022))
	world.sunken_tide_poll=0.0 # measure one exact polling interval
	app.s.time=14.
	world.update_harbor(0.0,.052)
	assert(is_equal_approx(float(mate.get_shader_parameter("staff_travel")),.022))
	world.update_harbor(0.0,.052)
	assert(is_equal_approx(float(mate.get_shader_parameter("staff_travel")),.372))
	assert(world.sunken_ocean.sea_level(14.)<0.)
	assert(str(app.recon_activity.prompt("beacon")).contains("Прилив"))
	app.s.time=20.
	world.update_harbor(0.0,.102)
	assert(is_equal_approx(float(mate.get_shader_parameter("staff_travel")),.022))
	assert(str(app.recon_activity.prompt("beacon")).contains("замерить"))
	assert(is_equal_approx(world.return_portal.position.y,0.))
	app.free()
	print("SUNKEN LIVE GAUGE 9/9 actual water-derived shader, legacy clock, safe portal")
	quit()
