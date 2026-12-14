extends SceneTree

var checks := 0
func _initialize() -> void: call_deferred("_test")
func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("LAUNCH FAIL " + label)
		quit(1)
		assert(ok, label)
	checks += 1
func _test() -> void:
	var script = load("res://scripts/main.gd")
	check(script != null and script.can_instantiate(), "main")
	var app = script.new()
	root.add_child(app)
	await process_frame
	check(not app.playing and app.ui.page == "title", "title")
	check(not is_instance_valid(app.level), "no shop on menu")
	app.ui.show_page("options")
	check(app.ui.page == "options", "settings")
	app.g.settings.quality = 0
	app.apply_settings()
	app.ui.back()
	check(app.ui.page == "title", "back from settings")
	app.start()
	while app.switching:
		await process_frame
	await process_frame
	check(app.playing and app.shop != null and app.s.world == 0, "play")
	check(app.ui.page == "", "play UI")
	var ss = load("res://scripts/save.gd")
	check(ss.survey_mode() or not ss.read("auto").is_empty(), "autosave")
	var data: Dictionary = app.s.duplicate(true)
	check(data.stage == (5 if ss.survey_mode() else 1), "progress")
	app.title()
	await process_frame
	check(not app.playing and not is_instance_valid(app.level), "title cleans shop")
	app.start(data)
	while app.switching:
		await process_frame
	await process_frame
	check(app.playing and app.shop != null and app.s.cash == data.cash, "continue")
	print("LAUNCH CHECKS ", checks)
	app.free();quit()
