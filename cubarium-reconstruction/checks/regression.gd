extends SceneTree
# Standard routes, changed lock behavior and bounded scene residency.
var app
var checks := 0
var failed := 0
func _initialize(): call_deferred("_main")
func _check(v: bool,msg:String) -> void:
 if v: checks+=1
 else: failed+=1;printerr("FAIL ",msg)
func _main():
 var args:=OS.get_cmdline_user_args()
 if not args.is_empty() and not args[0].begins_with("--"):
  for n in ["shared","world-1","world-2"]:
   _check(ProjectSettings.load_resource_pack(args[0].path_join(n+".pck"),false),"mount "+n)
 app=load("res://Main.tscn").instantiate()
 root.add_child(app)
 app.g.settings.quality=0
 var data:Dictionary=app.survey_start_state()
 data.seed=288102
 data.flags.erase("area2")
 data.tool=1
 app.start(data)
 await app.travel(2)
 for frame in 3: await physics_frame
 _check(app.world.new_cubarium,"real world")
 _check(app.world.cliff.position.y==0.,"north barrier initially closed")
 _check(not app.world.unlock(),"tool required")
 app.s.tool=2
 _check(not app.world.unlock(),"coal required")
 app.s.bag.k1=1
 _check(app.world.unlock(),"open with existing requirements")
 _check(not app.s.bag.has("k1"),"uses exactly one coal")
 _check(app.world.cliff.position.y > -.3,"lock not teleported")
 for f in 85:await physics_frame
 _check(app.world.cliff.position.y <= -5.99,"lock animates fully open")
 await app.travel(0)
 for f in 5:await process_frame
 var counts := []
 var earlier := []
 for i in 3:
  var label := "Cycle"+str(i)
  counts.append(_count(app.level))
  earlier.append(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
  await app.travel(2)
  await physics_frame
  _check(app.level.has_node("Cubarium26"),label+" mounts on-demand")
  if FileAccess.file_exists("res://scripts/cub_game.gd"):
   _check(is_instance_valid(app.world.cub_game),label+" gameplay loader survives")
  app.g.settings.quality=1
  app.apply_settings()
  app.g.settings.quality=0
  app.apply_settings()
  await app.travel(0)
  for f in 6:await process_frame
  _check(not app.level.has_node("Cubarium26"),label+" not kept in shop")
 counts.append(_count(app.level))
 earlier.append(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
 _check(counts[0]==counts[-1],"no accumulated scene nodes")
 print("SHOP RESIDENCY NODES ",counts," RESOURCES ",earlier)
 print("CUBARIUM_REGRESSION ",checks," ",failed)
 app.queue_free()
 await process_frame
 quit(0 if failed==0 else 1)

func _count(x:Node) -> int:
 var total := 1
 for child in x.get_children():total+=_count(child)
 return total
