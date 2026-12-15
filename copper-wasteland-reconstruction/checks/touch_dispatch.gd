extends SceneTree
var errors := 0
func _initialize() -> void: call_deferred("_run")
func ok(value: bool, text: String) -> void:
	if not value:
		push_error(text)
		errors+=1
func _run() -> void:
	root.size=Vector2i(844,390)
	var app: Node = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.touch=true
	app.g.settings.quality=0
	app.apply_settings()
	var state: Dictionary=app.survey_start_state()
	state.world=6
	state.pos=Vector3(0,.058,9.34)
	app.start(state)
	await physics_frame
	var machine: Node3D=app.copper_activity
	ok(is_instance_valid(machine),"fixture production driver installed")
	if not machine: quit(1); return
	var direction: Vector3=(machine.station.global_position-app.cam.global_position).normalized()
	app.player.rotation.y=atan2(-direction.x,-direction.z)
	app.cam.rotation.x=asin(direction.y)
	await physics_frame
	await process_frame
	app.ray()
	ok(str(app.focus)=="copper:fixture","camera ray selects Copper action")
	var card: Dictionary=app.a.context_targets.choose(app)
	ok(str(card.get("title",""))=="ПРОВЕРКА КУЗНИ","touch shows station title")
	if not card.is_empty():
		ok(app.interact_context(card.body,card.key),"touch action dispatch returns success")
	ok(int(machine.activations)==1,"one tap yields one activation")
	await app.travel(0)
	ok(is_equal_approx(app.cam.far,83.0),"store restored to legacy camera far plane")
	ok(not is_instance_valid(machine),"Copper production driver unloads")
	print("COPPER TOUCH 7 checks; failures: ",errors)
	app.free()
	quit(errors)
