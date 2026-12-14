extends RefCounted

const MODULES := ["chr_city","chr_tower","chr_science","chr_details","chr_gears","chr_materials","chr_light","chr_game","chr_motion","chr_budget"]

static func _module(name:String) -> GDScript:
 var path := "res://scripts/%s.gd" % name
 return load(path) if ResourceLoader.exists(path) else null

static func apply(app,q:int) -> void:
 var style := Node3D.new()
 style.name="Chronos27"
 app.level.add_child(style)
 var at := Callable(app.world,"at")
 var art:=_module("chr_civic")
 for data in [[3.3,8.04,"‹  МАЯТНИКИ     ·     ГОРОД  ›",2.69],[-3.40,-1.7,"ХРОНОМЕТР  ↑",1.94],[5.20,-15.10,"МЕРИДИАН   ·   СЕВЕР",2.29],[-3.7,-20.4,"‹  ОБСЕРВАТОРИЯ   ·   АРХИВ  ›",3.41]]:
  art.signpost(app.a,style,at.call(data[0],data[1]),data[2],data[3])
 for key in MODULES:
  var module:=_module(key)
  if not module: continue
  if module.has_method("build"): module.build(style,at,q)
  if module.has_method("attach"): module.attach(app,style,q)
 settle_spawn(app,style,app.player.position)
 if OS.has_feature("web"): mark_first_frame(style)

static func adjust(app,q:int) -> void:
 var style:Node3D=app.level.get_node_or_null("Chronos27")
 if not style: return
 for key in MODULES:
  var module:=_module(key)
  if module and module.has_method("quality"):module.quality(app,style,q)

static func settle_spawn(app,style:Node3D,requested:Vector3) -> void:
 var tree:=style.get_tree()
 await tree.physics_frame
 await tree.physics_frame
 if not is_instance_valid(style) or style.is_queued_for_deletion() or not app.level.is_ancestor_of(style):return
 var player:CharacterBody3D=app.player
 var origin:=Vector2(requested.x,requested.z)
 if Vector2(player.position.x,player.position.z).distance_to(origin)>2.:return
 var shape:=CapsuleShape3D.new()
 shape.height=1.77
 shape.radius=.25
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=shape
 q.exclude=[player.get_rid()]
 q.collision_mask=1
 q.margin=.007
 var map:GDScript=load("res://scripts/world_perimeter.gd")
 var space:=player.get_world_3d().direct_space_state
 var target:=Vector3.INF
 for radius in [0.,.42,.73,1.08,1.52,2.1,2.85,3.8,5.0]:
  for i in (1 if radius <.001 else 16):
   var p:Vector2=origin+Vector2.from_angle(float(i)*TAU/16.)*float(radius)
   if not map.safe_spawn(3,p):continue
   if not app.g.flag("area3") and (p.y>-7.12)!=(origin.y>-7.12):continue
   var y:float=app.world.height(p.x,p.y)
   var high:=y+.34
   if radius<.001 and requested.y>y+.42: high=requested.y+.13
   var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,high,p.y),Vector3(p.x,y-.74,p.y),1,[player.get_rid()])
   var hit:=space.intersect_ray(ray)
   if hit.is_empty() or hit.normal.y<.71:continue
   var foot:Vector3=hit.position
   q.transform.origin=foot+Vector3.UP*.94
   if not space.intersect_shape(q,1).is_empty():continue
   if radius>.001:
    var exits:=0
    var prev:=q.transform.origin
    for v in [Vector3(.53,0,0),Vector3(-.53,0,0),Vector3(0,0,.53),Vector3(0,0,-.53)]:
     var f:Vector3=foot+v
     if not map.safe_spawn(3,Vector2(f.x,f.z)):continue
     var cy:float=app.world.height(f.x,f.z)
     if absf(cy-foot.y)>.46:continue
     q.transform.origin=Vector3(f.x,cy+.94,f.z)
     if space.intersect_shape(q,1).is_empty():exits+=1
    q.transform.origin=prev
    if exits==0:continue
   target=foot
   break
  if target!=Vector3.INF:break
 if target==Vector3.INF:
  if not app.g.flag("area3") and requested.z< -7.12:target=app.world.at(0.,-9.)
  else:target=app.world.at(0.,9.34)
 if Vector2(target.x,target.z).distance_to(origin)>.09:
  player.position=target+Vector3.UP*.055
  player.velocity=Vector3.ZERO
  app.s.pos=player.position

static func mark_first_frame(style:Node3D) -> void:
 await RenderingServer.frame_post_draw
 if is_instance_valid(style) and style.is_inside_tree() and not style.is_queued_for_deletion():
  JavaScriptBridge.eval("performance.mark('pm:chronos-2.7.0-rendered')")
