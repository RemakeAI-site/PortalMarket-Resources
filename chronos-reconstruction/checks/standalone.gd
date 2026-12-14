extends SceneTree
var app
func _initialize():call_deferred("_main")
func _main():
 var args:=OS.get_cmdline_user_args()
 var path:String=args[0]
 if not ProjectSettings.load_resource_pack(path.path_join("shared.pck"),false) or not ProjectSettings.load_resource_pack(path.path_join("world-3.pck"),false):
  printerr("World pack not available");quit(2);return
 app=load("res://Main.tscn").instantiate()
 root.add_child(app)
 app.g.settings.quality=0
 app.start(app.survey_start_state())
 await app.travel(3)
 for i in 12:await physics_frame
 if app.s.world!=3 or not app.world.new_chronos or not is_instance_valid(app.recon_activity):
  printerr("Standalone world not ready");quit(3);return
 var p:Node=app.level.get_node_or_null("Chronos27/FieldWorks/EpochWorkshop")
 var expected:Dictionary={"workshop":is_instance_valid(p),"nodes":app.world.deposits.size(),"clock":is_instance_valid(app.level.find_child("GrandChronometer",true,false)),"material":ResourceLoader.exists("res://scripts/chr_materials.gd"),"lighting":ResourceLoader.exists("res://scripts/chr_light.gd")}
 print("STANDALONE ",expected)
 quit(0 if expected.workshop and expected.nodes==19 and expected.clock and expected.material and expected.lighting else 4)
