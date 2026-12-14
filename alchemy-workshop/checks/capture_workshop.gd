extends "./e2e.gd"

var folder:String

func _shot(key:String) -> void:
 var art:GDScript=load("res://scripts/alc_art.gd")
 var lab:Node3D=app.level.get_node("Alchemy28/AlchemyLab")
 for i in 12:
  art.update(lab,_s(),2 if not app.g.settings.touch else 0)
  await process_frame
  await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 if im.get_width()<620:push_error("frame too small");quit(2);return
 var err:=im.save_png(folder.path_join(key+".png"))
 if err!=OK:push_error("image save "+str(err));quit(2)
 else: print("PHOTO ",key," ",im.get_width(),"x",im.get_height()," ",_s().phase)

func _main():
 var args:=OS.get_cmdline_user_args()
 var path:String=args[0]
 folder=args[1]
 DirAccess.make_dir_recursive_absolute(folder)
 for p in ["shared","world-1"]:
  assert(ProjectSettings.load_resource_pack(path.path_join(p+".pck"),false))
 app=load("res://Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.g.settings.touch=OS.has_environment("ALC_TOUCH")
 app.g.settings.quality=0 if app.g.settings.touch else 2
 app.apply_settings()
 root.msaa_3d=Viewport.MSAA_DISABLED
 var data:Dictionary=app.survey_start_state()
 data.seed=2864214
 data.world=1
 data.time=360.
 data.event=-1
 data.next_event=99999.
 data.pos=Vector3(-1.5,.1,-.28)
 app.start(data)
 await process_frame
 app.set_process(false)
 app.set_physics_process(false)
 for i in 6:await physics_frame
 engine=load("res://scripts/alc_engine.gd")
 catalog=load("res://scripts/alc_catalog.gd")
 products=load("res://scripts/alc_products.gd")
 var station:=_find("alc:lab")
 assert(is_instance_valid(station) and _aim("alc:lab",station.global_position))
 # Obtain the actual starter ingredients through ordinary inventory; field
 # ray inputs and costing are verified separately in e2e.gd.
 for k in ["l0","l1"]:app.g.take(k,1)
 assert(app.interact_context(station,"alc:lab"))
 assert(app.ui.page=="alchemy")
 var r:Dictionary=catalog.RECIPES[0]
 await _shot("book")
 act("select",0)
 var panel:Node=app.ui.overlay.get_node("AlchemyUI")
 panel.set("tab","work")
 panel.queue_redraw()
 for i:Array in r.inputs:
  act("add",i[0]);act("prep",[i[0],catalog.INGREDIENTS[i[0]].prep])
 await _shot("prep")
 act("next")
 for i:Array in r.inputs:act("dose",i[0])
 act("next");act("turn",r.turn);act("intensity",r.intensity)
 assert(wait_phase("stir"))
 act("next");act("heat",r.heat)
 for n in 14:engine.tick(_s(),.1)
 await _shot("thermal")
 assert(wait_phase("heat"))
 act("next");act("refine",r.refine)
 assert(wait_phase("refine"))
 act("next");act("field",r.field);act("power",r.power);act("hold",true)
 for n in 10:engine.tick(_s(),.1)
 await _shot("stabilizer")
 assert(wait_phase("stabilize"))
 act("next");act("vessel",r.vessel);act("pour",true)
 assert(wait_phase("pack"))
 act("seal")
 await _shot("result")
 var result:=act("collect")
 assert(not str(result.get("created")).is_empty())
 quit(0)
