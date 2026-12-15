extends SceneTree
const Save:=preload("res://scripts/save.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func yes(v:bool,msg:String)->void:
	checks+=1
	if not v:
		failures+=1
		push_error(msg)
func _click(app,k:String)->bool:
	var matches:Array=app.ui.find_children("*","Button",true,false).filter(func(x):return x.is_visible_in_tree() and x.text==k)
	if matches.is_empty():return false
	matches[0].pressed.emit()
	return true
func _run()->void:
	var final:bool="--production" in OS.get_cmdline_user_args()
	var app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.apply_settings()
	var game:Dictionary=app.survey_start_state()
	game.world=8;game.pos=Vector3(0,.08,9.34)
	app.start(game)
	app.set_process(false)
	app.set_physics_process(false)
	yes(int(app.s.world)==8 and app.world.new_storm,"fixture glue invokes the ID8 controller")
	var s:Script=app.world.storm_environment
	yes(app.cam.far==136. and app.level.find_child("StormBoundaryGantry",true,false)!=null,"camera and independent boundary frame")
	yes((app.level.find_child("TEST_ONLY_FLOOR",true,false)==null)==final,"fixture is never accepted as a production scene")
	var sky:=app.level.get_node_or_null("StormAtmosphere") as Node
	if final:yes(sky!=null and int(sky.get("effect_level"))==1,"mounted authored atmosphere starts in soft mode")
	yes(s.effects_level(app)==1,"soft default")
	app.ui.show_page("options")
	await process_frame
	yes(_click(app,"Без вспышек"),"phase accessible in actual options")
	await process_frame
	yes(s.effects_level(app)==0 and Save.read("options").get("stf_effects")==0,"off and isolated setting persisted")
	if final and sky:
		sky.call("capture",0)
		yes(int(sky.get("effect_level"))==0 and float(sky.get("flash"))==0.,"capture does not flash when option off")
	yes(_click(app,"Полные"),"full setting available")
	await process_frame
	yes(s.effects_level(app)==2,"full setting value")
	if final and sky:yes(int(sky.get("effect_level"))==2,"actual authored weather receives full effect")
	app._held_quiet=true
	yes(s.effects_level(app)==1,"system reduced motion caps full setting")
	app.ui.show_page("options")
	await process_frame
	yes(_click(app,"Без вспышек"),"explicit off accessible under system preference")
	await process_frame
	yes(s.effects_level(app)==0,"explicit off wins")
	yes(not FileAccess.file_exists(Save.slot_path("options")),"survey does not write normal settings")
	app.ui.close()
	await app.travel(0)
	app.ui.show_page("options")
	await process_frame
	yes(app.cam.far==83. and not _click(app,"Без вспышек"),"store restored, no global options clutter")
	app.free()
	for i in 12:await process_frame
	print("STF EFFECTS ",checks-failures,"/",checks," production" if final else " diagnostic only")
	quit(failures)
