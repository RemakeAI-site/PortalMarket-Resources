extends SceneTree
# Production PCK: walk up to the laboratory, use real targets, run each manual
# station, persist, export the result from Lumoria, and use the original checkout.
var app
var engine:GDScript
var catalog:GDScript
var products:GDScript
var checked:=0
var bad:=0

func _initialize():call_deferred("_main")

func check(v:bool,msg:String)->bool:
 checked+=1
 if not v:
  bad+=1
  printerr("FAIL ",msg)
 return v

func _s()->Dictionary:
 return engine.ensure(app.s)

func act(code:String, value:Variant=null, needs:=true)->Dictionary:
 var result:Dictionary=engine.apply(_s(),code,value,app.g)
 if needs:check(bool(result.get("ok",false)),str(_s().get("phase"))+" "+code+" "+str(value)+" — "+str(result))
 return result

func wait_phase(target:String, n:int=260) -> bool:
 var state:=_s()
 for f in n:
  if str(state.get("phase"))!=target or float(state.get("progress",0))>=.999:break
  engine.tick(state,.1)
 return float(state.get("progress",0))>=.999

func _aim(key:String,tgt:Vector3)->bool:
 var current:Vector3=app.player.position
 for j in 22:
  for radius in [1.32,1.66,2.4,1.05]:
   var t:=j*TAU/22.
   var p:Vector3=tgt+Vector3(cos(t),0,sin(t))*radius
   var y:float=app.world.height(p.x,p.z)
   var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.38,p.z),Vector3(p.x,y-.65,p.z),1,[app.player.get_rid()])
   var hit:Dictionary=app.get_world_3d().direct_space_state.intersect_ray(ray)
   if hit.is_empty() or hit.normal.y<.71:continue
   p.y=hit.position.y+.04
   var shaped:=PhysicsShapeQueryParameters3D.new()
   shaped.shape=app.player.get_child(0).shape
   shaped.collision_mask=1
   shaped.exclude=[app.player.get_rid()]
   shaped.transform.origin=p+Vector3.UP*.94
   if not app.get_world_3d().direct_space_state.intersect_shape(shaped,1).is_empty():continue
   app.player.position=p
   app.player.velocity=Vector3.ZERO
   app.cam.look_at(tgt,Vector3.UP)
   app.ray()
   var data:Dictionary=app.a.context_targets.choose(app)
   if app.focus==key or data.get("key")==key:return true
 app.player.position=current
 return false

func _find(which:String)->StaticBody3D:
 for b in app.level.find_children("*","StaticBody3D",true,false):
  if b.get_meta("use","")==which:return b
 return null

func _cut(key:String)->bool:
 var dep:Dictionary=app.world.deposits[key]
 var before:int=app.g.count(app.s.bag,dep.k)
 if not _aim("mine:"+key,Vector3(dep.p)+Vector3.UP*.68):return false
 app.interact()
 for f in 100:
  if app.gathering.is_empty():break
  await physics_frame
 return app.g.count(app.s.bag,dep.k)>before

func _main():
 var args:=OS.get_cmdline_user_args()
 var path:String=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
 if not path.is_empty():
  for p in ["shared","world-1","world-2","world-3"]:
   check(ProjectSettings.load_resource_pack(path.path_join(p+".pck"),false),"mount "+p)
 app=load("res://Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.g.settings.quality=0
 var data:Dictionary=app.survey_start_state()
 data.seed=2864214
 if not load("res://scripts/save.gd").survey_mode():
  data.stage=2
  data.gates=[1,0,0]
  data.tool=1
  data.pack=0
  data.flags.erase("area1")
  data.visits=[]
  data.cash=1000
 app.start(data)
 await app.travel(1)
 for i in 4:await physics_frame
 if not check(app.s.world==1 and is_instance_valid(app.level.get_node_or_null("Alchemy28")),"real Lumoria and laboratory layer"):quit(3);return
 engine=load("res://scripts/alc_engine.gd")
 catalog=load("res://scripts/alc_catalog.gd")
 products=load("res://scripts/alc_products.gd")
 check(app.world.deposits.size()==19,"original Lumoria deposits still 19")
 check(catalog.INGREDIENTS.size()==20 and catalog.RECIPES.size()==25 and products.PRODUCTS.size()==25,"catalog 20/25/25")
 check(await _cut("1_0"),"mine real l0 via original cutter")
 check(await _cut("1_1"),"mine real l1 via original cutter")
 var station:=_find("alc:lab")
 if check(is_instance_valid(station) and _aim("alc:lab",station.global_position),"real world journal accessible") and not OS.has_environment("ALC_PILOT"):
  app.interact_context(station,"alc:lab")
  await process_frame
  check(app.ui.page=="alchemy","lab opens from real input")
  app.ui.close()
  await process_frame
 var r:Dictionary=catalog.RECIPES[0]
 var crafted:=_perform(r,false)
 if not check(not crafted.is_empty(),"novice batch result"):quit(4);return
 check(int(crafted.get("quality",0))>=3,"good/ideal grade from careful settings")
 var crafted_key:String=crafted.get("created","")
 var archive:Dictionary=_s()
 check(archive.discovered.has(0),"recipe discovery recorded")
 var slots:GDScript=load("res://scripts/save.gd")
 check(app.save_game("manual"),"save completed experiment")
 var saved:Dictionary=slots.read("manual")
 check(saved.get("alchemy28",{}).get("discovered",{}).has(0) and saved.bag.has(crafted_key),"restore product and discovery")
 app.start(saved)
 for i in 3:await physics_frame
 check(app.s.world==1 and _s().discovered.has(0),"world re-entry restores notebook")
 var portal:Node3D=app.world.return_portal
 if check(_aim("home",portal.global_position+Vector3.UP*1.35),"real return portal target"):app.interact()
 for i in 160:
  if not app.switching:break
  await physics_frame
 if not check(app.s.world==0,"returns into original shop"):quit(5);return
 app.g.unload()
 check(app.g.count(app.s.stock,crafted_key)==1,"elixir transfer to ordinary warehouse")
 _sell(crafted_key)
 check(app.s.bag.is_empty(),"inventory debit conserved")
 var before_stock:int=app.g.count(app.s.stock,"l0")
 app.g.add(app.s.stock,"l0",1)
 check(app.g.alchemy_take_from_depot("l0") and app.g.count(app.s.bag,"l0")==1 and app.g.count(app.s.stock,"l0")==before_stock,"ordinary depot returns one ingredient to bag without duplication")
 check(not app.g.alchemy_take_from_depot(crafted_key),"finished bottles are not materials for depot shortcut")
 app.g.unload()
 print("ALCHEMY_PRODUCT ",crafted_key," quality ",crafted.get("quality")," save mode ",slots.survey_mode())
 if slots.survey_mode():
  check(not FileAccess.file_exists("user://auto.pm"),"survey does not write normal save")
  for dest in [2,3]:
   await app.travel(dest)
   check(int(app.s.world)==dest and app.world.deposits.size()==19 and not app.level.has_node("Alchemy28"),"existing world "+str(dest)+" without alchemy stage")
   await app.travel(0)
 print("ALCHEMY_E2E ",checked," ",bad)
 app.queue_free()
 await process_frame
 quit(0 if bad==0 else 1)

func _perform(r:Dictionary,free:bool)->Dictionary:
 act("select",-1 if free else int(r.id))
 for i:Array in r.inputs:
  for n in int(i[1]):
   act("add",i[0])
   act("prep",[i[0],catalog.INGREDIENTS[i[0]].prep])
 act("next")
 for i:Array in r.inputs:
  for n in int(i[1]):act("dose",i[0])
 act("next")
 act("turn",r.turn);act("intensity",r.intensity)
 check(wait_phase("stir"),"real mixing progress")
 act("next");act("heat",r.heat)
 for f in 7:engine.tick(_s(),.1)
 var paused:=_s().duplicate(true)
 var save:GDScript=load("res://scripts/save.gd")
 check(app.save_game("active_batch"),"heating saves while incomplete")
 var restored:Dictionary=save.read("active_batch")
 check(restored.get("alchemy28",{}).get("phase")=="heat","unsealed heating phase survives the file")
 app.start(restored)
 check(_s().phase=="heat" and is_equal_approx(float(_s().temperature),float(paused.temperature)),"resume flame and mixture from exact saved state")
 check(wait_phase("heat"),"real thermal progress")
 act("next");act("refine",r.refine)
 if r.refine=="filter":act("flow",55)
 if r.refine=="distill":act("fraction",2);act("cooling",60)
 check(wait_phase("refine"),"refining choice / flow")
 act("next");act("field",r.field);act("power",r.power);act("hold",true)
 check(wait_phase("stabilize"),"stability hold")
 act("next");act("vessel",r.vessel);act("pour",true)
 check(wait_phase("pack"),"actual fill")
 act("seal")
 var bag:Dictionary=app.s.bag.duplicate()
 app.s.bag.e0=app.g.bag_capacity()+1
 check(not act("collect",null,false).get("ok",false) and _s().phase=="ready","full bag retains sealed result")
 app.s.bag=bag
 var result:=act("collect")
 check(not act("collect",null,false).get("ok",false),"sealed result cannot duplicate")
 return result

func _sell(sku:String)->void:
 var r=app.g.shelf(1)
 r.kind=app.g.items[sku].equipment[0]
 app.tasks.refresh()
 if not check(app.g.put(r,sku,app.s.stock,1),"stock elixir on real store fixture"):return
 app.g.set_item_retail(sku,mini(app.g.price(sku),app.g.buyer_price_limit(sku,0)))
 var client=app.tasks.create(-1,0,Vector2(-1,1.8))
 client.job="choose"
 app.tasks.choose(client)
 if not check(client.job=="shop","real NPC selects elixir"):return
 app.tasks.decide(client)
 check(client.cargo.has(sku),"buyer selects the correct grade SKU")
 client.p=app.tasks.register(client.till)
 client.path=[]
 var money:int=app.s.cash
 check(app.tasks.checkout(client.till),"original checkout receives trade")
 check(int(app.s.sold.get(sku,0))==1 and app.s.cash>money,"profit and quantity use game economy")
