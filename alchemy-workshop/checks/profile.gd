extends SceneTree
# Confirm each browser texture export can instantiate the deferred lab.
var app
func _initialize():call_deferred("_main")
func _main():
 var args:=OS.get_cmdline_user_args()
 var path:String=args[0]
 if not ProjectSettings.load_resource_pack(path.path_join("shared.pck"),false) or not ProjectSettings.load_resource_pack(path.path_join("world-1.pck"),false):quit(2);return
 app=load("res://Main.tscn").instantiate()
 root.add_child(app)
 app.g.settings.quality=0
 var data:Dictionary=app.survey_start_state()
 data.world=1
 app.start(data)
 for i in 12:await physics_frame
 var lab:Node3D=app.level.get_node_or_null("Alchemy28/AlchemyLab")
 var field:Node3D=app.level.get_node_or_null("Alchemy28/AlchemyField")
 var good:=is_instance_valid(lab) and is_instance_valid(field)
 var gs:Dictionary=app.g.items
 var active:bool=good and app.world.deposits.size()==19 and gs.has("li7") and gs.has("al24q5")
 print("ALCHEMY_PROFILE ",active," ",good," ",app.world.deposits.size())
 quit(0 if active else 1)
