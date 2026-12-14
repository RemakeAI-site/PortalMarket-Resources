extends SceneTree
var app
var passed := 0
var failed := 0
const OUTLINE = preload("res://scripts/world_perimeter.gd")
const SAVE = preload("res://scripts/save.gd")
const SECTOR := [
 ["вход",0.,9.34],["западная тропа",-13.,4.],["геода",-16.6,1.3],
 ["сортировка",17.25,2.4],["весовая",14.75,4.0],["жила",-1.0,-7.95],
 ["штольня",-8.1,-21.5],["виадук",9.6,-22.3],["обратный портал",0.,10.4]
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
 await app.travel(2)
 for f in 3: await physics_frame
 ck(app.s.world==2 and app.world.new_cubarium,"loads ID 2")
 app.set_physics_process(false)
 ck(app.world.deposits.size()==19,"original 19 deposit IDs")
 await _routes()
 await _resources()
 await _contract()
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
 ck(app.g.count(app.s.stock,"k0")>=1,"sample unloads to stock")
 _sell()
 await app.travel(1)
 ck(app.s.world==1 and app.world.new_lumoria and app.world.deposits.size()==19,"Lumoria unaffected")
 await app.travel(0)
 ck(not FileAccess.file_exists("user://auto.pm"),"survey does not create ordinary auto save")
 print("CUBARIUM_ROUTE_RESULT ",passed," ",failed)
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
   if not OUTLINE.safe_spawn(2,Vector2(x,z)): continue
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
  if not (key.begins_with("mine:") or key.begins_with("contract:") or key=="home" or key=="note" or key=="puzzle"): continue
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
 var tgt: Vector3=current["2_0"].p+Vector3.UP*.65
 var n: int=app.g.count(app.s.bag,"k0")
 if ck(_aim("mine:2_0",tgt),"aim at sample"):
  app.interact()
  for frame in 44:
   if app.gathering.is_empty(): break
   await physics_frame
  ck(app.g.count(app.s.bag,"k0")>n,"cut sample goes into backpack")
  ck(app.s.mined.get("2_0",0)>app.s.time,"ordinary regrowth persisted")

func _contract() -> void:
 var r=app.recon_activity
 if not ck(is_instance_valid(r),"field mechanic"):return
 for key in ["scoop","tray","scale"]:
  if not ck(r.sites.has(key),"site not changed "+key):continue
  var body: Node3D=r.sites[key].body
  var amount:int={"scoop":2,"tray":2,"scale":1}[key]
  for i in amount:
   if ck(_aim("contract:"+key,body.global_position),"aim weighing "+key):app.interact()
 ck(r.rec.get("ready",false),"22kg accepted")
 var claim: String=r.claim_only if not r.claim_only.is_empty() else "scale"
 var mark:Node3D=r.sites[claim].body
 var saved: Dictionary=app.s.bag.duplicate()
 var before: int=app.g.count(saved,"k0")
 app.s.bag.e0=app.g.bag_capacity()+1
 if ck(_aim("contract:"+claim,mark.global_position),"claim aim"):app.interact()
 ck(r.rec.get("ready",false) and not r.rec.get("claimed",false),"full backpack cannot destroy reward")
 app.s.bag=saved
 app.interact()
 app.interact()
 ck(app.g.count(app.s.bag,"k0")==before+1,"sample issued once")
 ck(SAVE.read("auto").get("world_contracts_v1",{}).has("2"),"survey saved contract through normal persistence")

func _sell() -> void:
 var sku: String="k0"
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
