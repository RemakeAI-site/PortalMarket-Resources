extends RefCounted

# Included exclusively in Lumoria's on-demand package.
const MODULES := ["lum_trees","lum_floorlife","lum_architecture","lum_waterhood","lum_civic","lum_sky","lum_life","lum_field","lum_flower","lum_budget"]

static func _read(name: String) -> GDScript:
 var path := "res://scripts/%s.gd" % name
 return load(path) if ResourceLoader.exists(path) else null

static func apply(app, q: int) -> void:
 var mats := _read("lum_surface")
 if mats and mats.has_method("set_quality"): mats.set_quality(q)
 var art := Node3D.new()
 art.name = "Lumoria25"
 app.level.add_child(art)
 var foot := Callable(app.world,"at")
 settle_spawn(app,art,app.player.position)
 for name in MODULES:
  var script := _read(name)
  if not script: continue
  if name=="lum_civic":
   script.guide(app.a,art,foot)
  elif script.has_method("build"):
   script.build(art,foot,q)
  if script.has_method("attach"):
   script.attach(app,art,q)
 if app.world and app.world.gate:
  app.world.gate.set_meta("lumoria_reconstructed",true)
 if OS.has_feature("web"): mark_first_frame(art)

static func adjust(app,q: int) -> void:
 var mats := _read("lum_surface")
 if mats and mats.has_method("set_quality"): mats.set_quality(q)
 var art: Node3D = app.level.get_node_or_null("Lumoria25")
 if not art: return
 for name in MODULES:
  var script := _read(name)
  if script and script.has_method("quality"): script.quality(app,art,q)

# Migration for saved foot positions in the handful of spots where a new tree,
# ruin or rock is now solid. Never moves a player already on a valid sector.
static func settle_spawn(app, anchor: Node3D, requested: Vector3) -> void:
 var tree := anchor.get_tree()
 await tree.physics_frame
 await tree.physics_frame
 if not is_instance_valid(anchor) or anchor.is_queued_for_deletion() or not app.level.is_ancestor_of(anchor): return
 var player: CharacterBody3D = app.player
 if Vector2(player.position.x,player.position.z).distance_to(Vector2(requested.x,requested.z)) > 2.0: return
 var capsule := CapsuleShape3D.new()
 capsule.radius = .331
 capsule.height = 1.77
 var query := PhysicsShapeQueryParameters3D.new()
 query.shape = capsule
 query.exclude = [player.get_rid()]
 query.collision_mask = 1
 query.margin = .005
 var map: GDScript = load("res://scripts/world_perimeter.gd")
 var landing := Vector3.INF
 var space := player.get_world_3d().direct_space_state
 var origin := Vector2(requested.x,requested.z)
 for radius in [0.,.43,.74,1.08,1.52,2.1,2.85,3.8,5.0]:
  for i in (1 if radius < .001 else 16):
   var p: Vector2 = origin + Vector2.from_angle(float(i)*TAU/16.)*float(radius)
   if not map.safe_spawn(1,p): continue
   if not app.g.flag("area1") and (p.y > -7.12)!=(origin.y > -7.12): continue
   var y: float = app.world.height(p.x,p.y)
   var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.30,p.y),Vector3(p.x,y-.65,p.y),1,[player.get_rid()])
   var hit := space.intersect_ray(ray)
   if hit.is_empty() or hit.normal.y<.69: continue
   var floor_position: Vector3 = hit.position
   if radius < .001 and requested.y > floor_position.y+.16:
    floor_position.y = requested.y
   query.transform.origin = floor_position + Vector3.UP*.96
   if space.intersect_shape(query,1).is_empty():
    landing = floor_position
    break
  if landing != Vector3.INF: break
 if landing == Vector3.INF:
  if not app.g.flag("area1") and requested.z < -7.12:
   landing = app.world.at(-.8,-8.55)
  else: landing = app.world.at(0.,9.34)
 if Vector2(landing.x,landing.z).distance_to(origin) > .10:
  player.position = landing+Vector3.UP*.055
  player.velocity = Vector3.ZERO
  app.s.pos = player.position

static func mark_first_frame(art: Node3D) -> void:
 await RenderingServer.frame_post_draw
 if is_instance_valid(art) and art.is_inside_tree() and not art.is_queued_for_deletion():
  JavaScriptBridge.eval("performance.mark('pm:lumoria-2.5.0-rendered')")
