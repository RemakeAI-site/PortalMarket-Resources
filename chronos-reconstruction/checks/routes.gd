extends SceneTree
var app
var passed := 0
var failed := 0
const OUTLINE = preload("res://scripts/world_perimeter.gd")
const SAVE = preload("res://scripts/save.gd")
const SECTOR := [
 ["entry",0.,9.34],["west arch",-17.8,2.1],["inner pendulum",-17.75,-1.7],
 ["city",17.25,2.4],["tower undercroft",0.,-11.35],["east calendar",6.5,-17.4],
 ["west calendar",-6.5,-17.4],["observatory",-8.1,-22.4],["archive",9.1,-22.4],
 ["home",0.,10.4]
]
const STEP := .4
var cap := CapsuleShape3D.new()
func _initialize(): call_deferred("_main")

func ck(value: bool, msg: String) -> bool:
 if value:
  passed+=1
 else:
  failed+=1
  printerr("FAIL ",msg)
 return value

func _main():
 var args := OS.get_cmdline_user_args()
 if args.size() > 0 and not args[0].begins_with("--"):
  for pkg in ["shared","world-1","world-2","world-3"]:
   ck(ProjectSettings.load_resource_pack(args[0].path_join(pkg+".pck"),false),"mount "+pkg)
 cap.height=1.77
 cap.radius=.24
 app=load("res://Main.tscn").instantiate()
 root.add_child(app)
 app.g.settings.quality=0
 var data: Dictionary=app.survey_start_state()
 data.seed=225141
 app.start(data)
 ck(app.s.world==0 and is_instance_valid(app.level),"shop launches")
 await app.travel(3)
 for f in 3: await physics_frame
 ck(app.s.world==3 and app.world.new_chronos,"loads ID 3")
 app.set_physics_process(false)
 ck(app.world.deposits.size()==19,"original 19 deposit IDs")
 await _check_old_puzzle()
 await _routes()
 await _resources()
 await _contract()
 if app.world.chr_game: await _age()
 app.set_physics_process(true)
 var home: Node3D=app.world.return_portal
 ck(_aim("home",home.global_position+Vector3.UP*1.35),"aim at real return gate")
 app.interact()
 if app.switching:
  for i in 150:
   await physics_frame
   if not app.switching: break
 ck(app.s.world==0,"return gate leads to real shop")
 app.g.unload()
 ck(app.g.count(app.s.stock,"h0")>=1,"sample unloads to stock")
 _sell()
 await app.travel(1)
 ck(app.s.world==1 and app.world.new_lumoria and app.world.deposits.size()==19,"Lumoria unaffected")
 await app.travel(0)
 await app.travel(2)
 ck(app.s.world==2 and app.world.new_cubarium and app.world.deposits.size()==19,"Cubarium unaffected")
 await app.travel(0)
 ck(not FileAccess.file_exists("user://auto.pm"),"survey does not create ordinary auto save")
 print("CHRONOS_ROUTE_RESULT ",passed," ",failed)
 app.queue_free()
 await process_frame
 quit(0 if failed==0 else 1)

func _clear(x:float,z:float) -> float:
 var y: float=app.world.height(x,z)
 var pp := PhysicsRayQueryParameters3D.create(Vector3(x,y+.28,z),Vector3(x,y-.65,z),1,[app.player.get_rid()])
 var hit: Dictionary=app.get_world_3d().direct_space_state.intersect_ray(pp)
 if hit.is_empty() or hit.normal.y<.69: return INF
 y=hit.position.y
 var q := PhysicsShapeQueryParameters3D.new()
 q.shape=cap;q.transform.origin=Vector3(x,y+.94,z);q.collision_mask=1;q.exclude=[app.player.get_rid()]
 return y if app.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty() else INF

func _routes() -> void:
 var nodes := {}
 var na := 0
 for iz in range(-76,37):
  for ix in range(-59,60):
   var x := ix*STEP
   var z := iz*STEP
   if not OUTLINE.safe_spawn(3,Vector2(x,z)): continue
   na+=1
   var y:=_clear(x,z)
   if not is_inf(y): nodes[Vector2i(ix,iz)]=y
 var seed := Vector2i(0,23)
 var visit := {seed:true}
 var queue: Array[Vector2i]=[seed]
 var i := 0
 if not ck(nodes.has(seed),"safe normal spawn cell"): return
 while i < queue.size():
  var p := queue[i];i+=1
  for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var n:Vector2i=p+d
   if not visit.has(n) and nodes.has(n) and absf(nodes[n]-nodes[p])<=STEP*.72:
    visit[n]=true
    queue.append(n)
 print("Reachable nodes ",visit.size()," / ",nodes.size()," of ",na)
 for pt in SECTOR:
  ck(_can_reach(visit,Vector2(pt[1],pt[2]),.87),"district "+pt[0])
 for body in app.level.find_children("*","StaticBody3D",true,false):
  if not body.has_meta("use"): continue
  var key: String = body.get_meta("use")
  if not (key.begins_with("mine:") or key.begins_with("contract:") or key.begins_with("chr:") or key=="home" or key=="note" or key=="puzzle"): continue
  var at: Vector3 = body.global_position
  ck(_can_reach(visit,Vector2(at.x,at.z),2.10),"approach "+key)
func _can_reach(visit:Dictionary, pos:Vector2, radius:float) -> bool:
 var c := Vector2i(roundi(pos.x/STEP),roundi(pos.y/STEP))
 var n := ceili(radius/STEP)
 for x in range(-n,n+1):
  for z in range(-n,n+1):
   var p := c+Vector2i(x,z)
   if visit.has(p) and (Vector2(p)*STEP).distance_to(pos) <= radius: return true
 return false

func _aim(id:String, tgt:Vector3) -> bool:
 for j in 18:
  for radius in [1.32,1.76,2.05]:
   var t:=j*TAU/18.0
   var p: Vector3 = tgt+Vector3(cos(t),0,sin(t))*radius
   var e := _clear(p.x,p.z)
   if is_inf(e): continue
   p.y=e+.018
   app.player.position=p
   app.player.velocity=Vector3.ZERO
   app.cam.look_at(tgt,Vector3.UP)
   app.ray()
   if app.focus==id: return true
 return false

func _resources() -> void:
 var current: Dictionary=app.world.deposits.duplicate()
 for key in current:
  var dep: Dictionary=current[key]
  ck(_aim("mine:"+key,Vector3(dep.p)+Vector3.UP*.65),"harvest look "+key)
 var tgt: Vector3=current["3_0"].p+Vector3.UP*.65
 var n: int=app.g.count(app.s.bag,"h0")
 if ck(_aim("mine:3_0",tgt),"aim at sample"):
  app.interact()
  for frame in 44:
   if app.gathering.is_empty(): break
   await physics_frame
  ck(app.g.count(app.s.bag,"h0")>n,"cut sample goes into backpack")
  ck(app.s.mined.get("3_0",0)>app.s.time,"ordinary regrowth persisted")

func _check_old_puzzle() -> void:
 app.s.flags.erase("area3")
 app.s.zone=0
 app.world.refresh()
 app.world.cliff.position.y=0.
 ck(not app.world.unlock(),"old Chronos lock rejects without the rings")
 ck(is_equal_approx(app.world.local_rate(app.world.at(-6,4)),.54) and app.s.zone==1,"old left slow field remains")
 ck(is_equal_approx(app.world.local_rate(app.world.at(5,-3)),1.62) and app.s.zone==2,"old right quick field remains")
 ck(bool(app.world.unlock()) and app.g.flag("area3"),"old criteria still open gate")
 app.world.cliff.position.y=-5.4
 for f in 3: await physics_frame

func _contract() -> void:
 var r=app.recon_activity
 if not ck(is_instance_valid(r),"field mechanic"):return
 if not ck(r.sites.has("west") and r.sites.has("east"),"stable legacy stations"):return
 var west:Node3D=r.sites["west"].body
 var east:Node3D=r.sites["east"].body
 if ck(_aim("contract:west",west.global_position),"real west control"):app.interact()
 if ck(_aim("contract:west",west.global_position),"operate same control carefully"):app.interact()
 ck(not r.rec.get("ready",false),"repeat same side does not synchronize")
 var old_time:float=app.s.time
 app.s.time=old_time+26.
 if ck(_aim("contract:east",east.global_position),"after timeout east control"):app.interact()
 ck(not r.rec.get("ready",false),"timeout begins fresh")
 if ck(_aim("contract:west",west.global_position),"cross-meridian west"):app.interact()
 ck(r.rec.get("ready",false),"synchronization")
 var mark:Node3D=r.sites["west"].body
 var saved:Dictionary=app.s.bag.duplicate()
 var before:int=app.g.count(saved,"h1")
 app.s.bag.e0=app.g.bag_capacity()+1
 if ck(_aim("contract:west",mark.global_position),"full bag interaction"):app.interact()
 ck(r.rec.get("ready",false) and not r.rec.get("claimed",false),"full backpack cannot destroy reward")
 app.s.bag=saved
 app.interact()
 app.interact()
 ck(app.g.count(app.s.bag,"h1")==before+1,"sample issued once")
 ck(SAVE.read("auto").get("world_contracts_v1",{}).has("3"),"survey saved contract through normal persistence")

func _age() -> void:
 var station:Node=app.level.find_child("EpochWorkshop",true,false)
 if not ck(is_instance_valid(station),"age workshop rendered"):return
 var stop:Node3D=station.get_node_or_null("Stop")
 if not ck(is_instance_valid(stop),"visible age lever"):return
 if not ck(_aim("chr:epoch",stop.global_position),"real aim at chrono lever"):return
 var before:float=app.s.time
 var stock:int=app.g.count(app.s.bag,"h8")
 app.interact()
 ck(is_equal_approx(app.s.time,before),"local act does not alter global clock")
 app.s.time=before+4.30
 app.interact()
 ck(is_equal_approx(app.s.time,before+4.30),"stopping machine does not alter global clock")
 app.s.time=before+5.25
 var saved:Dictionary=app.s.bag.duplicate()
 app.s.bag.e0=app.g.bag_capacity()+1
 app.interact()
 ck(app.g.count(app.s.bag,"h8")==stock,"full bag does not consume workshop item")
 app.s.bag=saved
 app.interact()
 app.interact()
 ck(app.g.count(app.s.bag,"h8")==stock+1,"rebuilt sample claim once")
 ck(SAVE.read("auto").get("world_contracts_v1",{}).has("chr_epoch_27"),"local state saved")
func _sell() -> void:
 var sku: String="h0"
 var rack=app.g.shelf(1)
 rack.kind=app.g.items[sku].equipment[0]
 app.tasks.refresh()
 ck(app.g.put(rack,sku,app.s.stock,1),"ore displayed on rack")
 app.g.set_item_retail(sku,mini(app.g.price(sku),app.g.buyer_price_limit(sku,0)))
 var n:int=int(app.s.sold.get(sku,0))
 var client=app.tasks.create(-1,0,Vector2(-1,1.8))
 client.job="choose"
 app.tasks.choose(client)
 ck(client.job=="shop","actual customer chooses ore")
 app.tasks.decide(client)
 ck(client.cargo.has(sku),"customer picks ore")
 client.p=app.tasks.register(client.till)
 client.path=[]
 ck(app.tasks.checkout(client.till),"ordinary checkout for ore")
 ck(int(app.s.sold.get(sku,0))==n+1,"sale recorded once")
