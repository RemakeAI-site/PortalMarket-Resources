extends RefCounted

const PATH := "res://scripts/alc_field.gd"
const EQUIPMENT := "res://scripts/alc_art.gd"
const STEP := "res://scripts/alc_engine.gd"
static func attach(app,q:int) -> void:
 if not app.level or app.level.has_node("Alchemy28") or not ResourceLoader.exists(PATH):return
 var root:=Node3D.new()
 root.name="Alchemy28"
 app.level.add_child(root)
 root.set_meta(&"gfx",q)
 var field:GDScript=load(PATH)
 if field and field.can_instantiate():
  root.set_meta(&"field",field)
  field.attach(app,root,q)
 if OS.has_feature("web"):mark(root)

static func quality(app,q:int) -> void:
 var root:Node3D=app.level.get_node_or_null("Alchemy28")
 if not root:return
 root.set_meta(&"gfx",q)
 for p in [PATH,EQUIPMENT]:
  if not ResourceLoader.exists(p):continue
  var s:GDScript=load(p)
  if s and s.has_method("quality"):s.quality(app,root,q)

static func step(app,dt:float) -> void:
 var root:Node3D=app.level.get_node_or_null("Alchemy28")
 if not root:return
 var state:Dictionary=app.s.get("alchemy28",{})
 var panel:Node=app.ui.overlay.get_node_or_null("AlchemyUI") if app.ui.page=="alchemy" else null
 var live:=is_instance_valid(panel) and bool(panel.get_meta(&"alc_live",false))
 live=live and (DisplayServer.get_name()=="headless" or DisplayServer.window_is_focused())
 if live and not state.is_empty() and ResourceLoader.exists(STEP):
  var timer:GDScript=app._scene_script(STEP)
  if timer and timer.has_method("tick"):timer.tick(state,minf(dt,.10))
 var lab_audio:=root.get_node_or_null("AlchemyLab") as Node3D
 if lab_audio and (app.ui.page=="alchemy" or lab_audio.has_node("BenchSound")):
  var sound:GDScript=app._scene_script("res://scripts/alc_audio.gd")
  if sound:sound.pulse(lab_audio,state,live,dt)
 var accumulated:=float(root.get_meta(&"visual_clock",0.))+dt
 if accumulated>=.05:
  accumulated=0.
  var art:GDScript=app._scene_script(EQUIPMENT) if ResourceLoader.exists(EQUIPMENT) else null
  var lab:=root.get_node_or_null("AlchemyLab") as Node3D
  if art and art.has_method("update") and lab:art.update(lab,state,int(root.get_meta(&"gfx",1)))
 root.set_meta(&"visual_clock",accumulated)

static func mark(root:Node3D)->void:
 await RenderingServer.frame_post_draw
 if is_instance_valid(root) and root.is_inside_tree() and root.has_node("AlchemyLab"):
  JavaScriptBridge.eval("performance.mark('pm:alchemy-2.8.0-rendered')")
