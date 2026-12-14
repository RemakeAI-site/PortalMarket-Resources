extends SceneTree
# Production scene, inventory, held tool, sky and gameplay camera; no visual overrides.
# Floor-relative feet at identical XZ and look vector, since 2.5 changes terrain.
var app
var report := []
var out_dir := ""
var qual := 2
const SHOTS := [
 ["entry", Vector2(0,9.34), Vector3(.10,.055,-1.0)],
 ["west", Vector2(-14.35,3.8), Vector3(-.86,.13,-.65)],
 ["heart", Vector2(-15.9,1.3), Vector3(-.973,.21,-.19)],
 ["east", Vector2(12.15,5.1), Vector3(.87,.10,-.31)],
 ["weigh", Vector2(12.65,4.35), Vector3(.979,-.16,-.08)],
 ["north", Vector2(-8.9,-17.5), Vector3(.02,.07,-.99)],
 ["mine", Vector2(-8.9,-23.0), Vector3(.02,.08,-.99)],
 ["viaduct", Vector2(2.75,-19.8), Vector3(.60,.17,-.76)],
 ["home", Vector2(0,6.65), Vector3(0,.045,1)],
 ["vein", Vector2(-2.2,-11.55), Vector3(.29,-.18,.96)],
 ["ground", Vector2(-3.9,6.65), Vector3(-.66,-.48,-.64)],
 ["boundary", Vector2(17.2,4.5), Vector3(.87,.08,-.47)]
]
func _initialize() -> void: call_deferred("_main")

func _main() -> void:
 var args := OS.get_cmdline_user_args()
 if args.size() < 1: quit(2); return
 out_dir = args[0]
 if args.size() > 2 and not args[2].begins_with("--"):
  var pk: String = args[2]
  if not ProjectSettings.load_resource_pack(pk.path_join("shared.pck"),false) or not ProjectSettings.load_resource_pack(pk.path_join("world-2.pck"),false): quit(81); return
 if args.size() > 1: qual = int(args[1])
 var stage: PackedScene = load("res://Main.tscn")
 app = stage.instantiate()
 root.add_child(app)
 await process_frame
 app.g.settings.quality = qual
 app.g.settings.wobble = false
 app.apply_settings()
 root.msaa_3d = Viewport.MSAA_DISABLED
 seed(225141)
 var data: Dictionary = app.survey_start_state()
 data.seed = 225141
 data.world = 2
 data.pos = Vector3(0,.68,9.34)
 data.time = 360.0
 data.event=-1
 data.next_event=999999.
 app.start(data)
 await process_frame
 app.set_process(false)
 app.set_physics_process(false)
 app.ui.update_hud()
 if app.world == null:
  push_error("No game world returned")
  quit(3)
  return
 for f in 3: await physics_frame
 var filter := OS.get_environment("CUB_SHOTS").split(",",false)
 for shot in SHOTS:
  if filter.is_empty() or shot[0] in filter: await _capture(shot)
 var f := FileAccess.open(out_dir.path_join("results.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"quality":qual,"version":ProjectSettings.get_setting("application/config/version"),"shots":report},"  "))
 print("CUBARIUM CAPTURE ",report.size())
 quit(0)

func _capture(s: Array) -> void:
 var tag: String = s[0]
 var xz: Vector2 = s[1]
 var dir: Vector3 = s[2].normalized()
 var y: float = app.world.height(xz.x,xz.y)
 var space: PhysicsDirectSpaceState3D = app.get_world_3d().direct_space_state
 var ray := PhysicsRayQueryParameters3D.create(Vector3(xz.x,y+.30,xz.y),Vector3(xz.x,y-.65,xz.y),1,[app.player.get_rid()])
 var hit := space.intersect_ray(ray)
 if not hit.is_empty() and hit.normal.y > .70: y = hit.position.y
 app.player.position = Vector3(xz.x,y+.018,xz.y)
 app.player.velocity = Vector3.ZERO
 app.player.rotation.y = atan2(-dir.x,-dir.z)
 app.cam.position.y = 1.57
 app.cam.rotation.x = asin(dir.y)
 if is_instance_valid(app.recon_activity): app.recon_activity.refresh(true)
 for frame in 1:
  await process_frame
  await RenderingServer.frame_post_draw
 var mark := Time.get_ticks_usec()
 await RenderingServer.frame_post_draw
 var ms := (Time.get_ticks_usec()-mark)/1000.0
 var pix := root.get_texture().get_image()
 if pix == null or pix.get_width()<600:
  push_error("No frame "+tag)
  quit(4)
  return
 pix.save_png(out_dir.path_join(tag+".png"))
 var eye: Vector3 = app.cam.global_position
 var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var triangles := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 var row := {"name":tag,"eye":[eye.x,eye.y,eye.z],"side":[xz.x,xz.y],"aim":[dir.x,dir.y,dir.z],"calls":calls,"primitives":triangles,"cpu_renderer_frame_interval_ms":ms}
 report.append(row)
 print(JSON.stringify(row))
