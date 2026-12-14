extends SceneTree
# Baseline 2.6.0, installed unchanged in this private fixture project.
func _initialize():call_deferred("_main")
func _main():
	var app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.g.settings.quality=0
	var d:Dictionary=app.survey_start_state()
	d.seed=225141
	d.world=3
	d.pos=Vector3(-5.4,.69,-17.6)
	d.time=8.
	d.next_event=999999.
	app.start(d)
	app.set_process(false)
	app.set_physics_process(false)
	for i in 3:await physics_frame
	var r=app.recon_activity
	if not r or r.module.WINDOW!=15.0 or app.s.world_contracts_v1.has("chr_epoch_27"):
		printerr("Incorrect legacy revision")
		quit(16)
		return
	r.activate("west")
	var ok:bool=app.save_game("before27-run")
	app.g.tick(4.5)
	r.activate("east")
	ok=ok and r.rec.ready and app.save_game("before27-ready")
	r.activate("west")
	ok=ok and r.rec.claimed and app.g.count(app.s.bag,"h1")==1 and app.save_game("before27-claimed")
	print("Legacy 2.6.0 fixtures ",ok," in ",OS.get_user_data_dir())
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)
