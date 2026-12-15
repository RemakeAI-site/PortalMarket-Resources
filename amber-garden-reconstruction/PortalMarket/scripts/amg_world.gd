extends RefCounted
## Deferred ID9 runtime only. Never preload a garden asset in a global menu.
const ROOT := "AmberGarden213"
const TERRAIN := "res://scripts/amg_terrain.gd"
const MODULES := ["botany","architecture","royal","resin","fauna","micro"]
const ACTORS := ["AmberBotany","AmberSeedHall","AmberRoyal","AmberResin","AmberFauna","AmberMicro"]
const PORTAL := preload("res://scripts/amg_portal.gd")
const GATE := preload("res://scripts/amg_gate.gd")
const LEGACY := preload("res://scripts/amg_legacy.gd")
const DISPLAY := preload("res://scripts/amg_display_contract.gd")
static func terrain()->Script:
	return load(TERRAIN) as Script if ResourceLoader.exists(TERRAIN) else null
static func available()->bool:
	var land:=terrain()
	return land!=null and land.has_method("height") and land.has_method("build")

static func height(x:float,z:float)->float:
	var bed:=terrain()
	return float(bed.height(x,z)) if bed else 0.
static func elevated_decks(x:float,z:float)->Array[float]:
	var result:Array[float]=[]
	var ground:=terrain()
	if ground and ground.has_method("deck"):
		var deck:float=ground.deck(x,z)
		if is_finite(deck):result.append(deck)
	for role:String in ["architecture","royal"]:
		var path:="res://scripts/amg_%s.gd"%role
		if not ResourceLoader.exists(path):continue
		var art:=load(path) as Script
		if not art:continue
		var deck:float=NAN
		if art.has_method("deck"):deck=art.deck(x,z)
		elif art.has_method("deck_y"):deck=art.deck_y(x,z)
		if is_finite(deck):result.append(deck)
	return result
static func dry_height(x:float,z:float)->float:
	var bed:=height(x,z)
	# Historical quest/deposit feet are ground-based; use raised plinth
	# surfaces only where they are continuous with the ground apron.
	for deck:float in elevated_decks(x,z):
		if absf(deck-bed)<=.48:bed=maxf(bed,deck)
	return bed
static func restored_floor(pos:Vector3)->float:
	var ground:=terrain()
	var nearest:=float(ground.restore_height(pos)) if ground and ground.has_method("restore_height") else height(pos.x,pos.z)
	if not is_finite(nearest):nearest=height(pos.x,pos.z)
	for deck:float in elevated_decks(pos.x,pos.z):
		if absf(deck-pos.y)<absf(nearest-pos.y):nearest=deck
	return nearest
static func safe_spawn(pos:Vector3,gate_open:bool)->bool:
	if not pos.is_finite() or pos.y< -4.5 or pos.y>15.5:return false
	if not gate_open and pos.z< -9.19:return false
	var bed:=terrain()
	if bed and (not bed.has_method("safe_spawn") or bed.safe_spawn(pos)):return true
	for deck:float in elevated_decks(pos.x,pos.z):
		if absf(deck-pos.y)<.82:return true
	return false
static func build(a,parent:Node3D,q:int)->Node3D:
	var base:Node3D=a.group(parent)
	base.name=ROOT
	var terrain_script:=terrain()
	if not terrain_script or not terrain_script.has_method("build"):return base
	var terrain_actor:Node3D=terrain_script.build(a,base,q)
	if not is_instance_valid(terrain_actor):return base
	if terrain_actor.has_meta(&"amg_terrain_material"):base.set_meta(&"amg_terrain_material",terrain_actor.get_meta(&"amg_terrain_material"))
	var sample:=Callable(terrain_script,"height")
	for role:String in MODULES:
		var file:="res://scripts/amg_%s.gd"%role
		if not ResourceLoader.exists(file):continue
		var art:=load(file) as Script
		if art and art.has_method("build"):art.build(a,base,q,sample)
	return base
static func portal(a,frame:Node3D,q:int)->void:
	PORTAL.build(a,frame,q)
static func guide(a,sign:Node3D)->Label3D:
	return LEGACY.guide(a,sign)
static func generic_station(a,body:Node3D,i:int,q:int)->MeshInstance3D:
	return LEGACY.station(a,body,i,q)
static func pedestal(a,stand:Node3D,q:int)->void:
	LEGACY.item_stand(a,stand,q)
static func gate_frame(a,root:Node3D,q:int)->void:
	GATE.frame(a,root,q)
static func gate_shutters(a,group:Node3D,q:int)->void:
	GATE.shutters(a,group,q)
static func apply(app,q:int)->void:
	app.cam.far=124.
	DISPLAY.apply(app,q)
	adjust(app,q)
	for role:String in ["surfaces","motion"]:
		var file:="res://scripts/amg_%s.gd"%role
		if not ResourceLoader.exists(file):continue
		var layer:Script=app._scene_script(file)
		if layer and layer.has_method("apply"):layer.apply(app,q)
	var area:=app.level.find_child(ROOT,true,false) as Node
	if area and area.has_meta(&"amg_visual_actor_refs"):area.remove_meta(&"amg_visual_actor_refs")
	var file:="res://scripts/amg_game.gd"
	if ResourceLoader.exists(file):
		var actor:Script=app._scene_script(file)
		if actor and actor.can_instantiate():
			app.amber_activity=actor.new()
			app.amber_activity.name="AmberActivity"
			app.level.add_child(app.amber_activity)
			app.amber_activity.install(app,q)
static func adjust(app,q:int)->void:
	var area:Node3D=app.level.find_child(ROOT,true,false)
	if area:
		for role:String in ["terrain"]+MODULES+["surfaces","motion","game"]:
			var file:="res://scripts/amg_%s.gd"%role
			if not ResourceLoader.exists(file):continue
			var layer:Script=app._scene_script(file)
			if layer and layer.has_method("quality"):layer.quality(app,area,q)
	if app.world and is_instance_valid(app.world.return_portal):portal(app.a,app.world.return_portal,q)
	var path:="res://scripts/amg_atmosphere.gd"
	if ResourceLoader.exists(path):
		var sky:Script=app._scene_script(path)
		if sky and sky.has_method("apply"):
			sky.apply(app,q)
			return
	# Quiet fallback for the staged terrain while sunlight assets are isolated.
	app.env.fog_enabled=true
	app.env.fog_density=.0093
	app.env.fog_light_color=Color("a7a78e")
	app.env.fog_sky_affect=.086
	app.env.ambient_light_color=Color("d9d4c2")
	app.env.ambient_light_energy=.66
	app.sun.light_color=Color("ffe0ac")
	app.sun.light_energy=.94
	app.sun.rotation_degrees=Vector3(-39,-58,0)
	app.sun.shadow_enabled=q>0
static func _current(app)->bool:
	return is_instance_valid(app) and is_instance_valid(app.level) and app.s and int(app.s.world)==9
static func _actor_refs(level:Node,area:Node)->Array:
	if area.has_meta(&"amg_visual_actor_refs"):
		var prior:Variant=area.get_meta(&"amg_visual_actor_refs")
		if prior is Array:return prior
	var refs:Array[WeakRef]=[]
	for name:String in ACTORS+["AmberMotion"]:
		var actor:Node=level.find_child(name,true,false)
		if actor:refs.append(weakref(actor))
	area.set_meta(&"amg_visual_actor_refs",refs)
	return refs
static func show_cultivation(app,snapshot:Dictionary)->void:
	if not _current(app):return
	var area:Node=app.level.find_child(ROOT,true,false)
	if not area:return
	var normalized:=snapshot.duplicate()
	var plots:Variant=normalized.get("plots",normalized.get("beds",[]))
	if not plots is Array:plots=[]
	normalized["plots"]=plots
	normalized["beds"]=plots
	if normalized.has("light_level"):normalized["light"]=clampf(float(normalized.light_level),0.,1.)
	for ref:WeakRef in _actor_refs(app.level,area):
		var actor:=ref.get_ref() as Node
		if actor and actor.has_method("set_cultivation"):actor.set_cultivation(normalized)
static func show_light(app,brightness:float,dusk:float)->void:
	if not _current(app):return
	var area:Node=app.level.find_child(ROOT,true,false)
	if not area:return
	var bright:=clampf(brightness,0.,1.) if is_finite(brightness) else .72
	var d:=clampf(dusk,0.,1.) if is_finite(dusk) else 0.
	for ref:WeakRef in _actor_refs(app.level,area):
		var actor:=ref.get_ref() as Node
		if not actor:continue
		if actor.has_method("set_light"):actor.set_light(bright)
		if actor.has_method("set_dusk"):actor.set_dusk(d)
static func show_weather(app,wind:float,wetness:float)->void:
	if not _current(app):return
	var wind01:=clampf(wind,0.,1.) if is_finite(wind) else 0.
	var wet01:=clampf(wetness,0.,1.) if is_finite(wetness) else 0.
	var area:Node=app.level.find_child(ROOT,true,false)
	if area and area.has_meta(&"amg_terrain_material"):
		var soil:=area.get_meta(&"amg_terrain_material") as ShaderMaterial
		if soil:soil.set_shader_parameter(&"damp",wet01)
	if area:
		for ref:WeakRef in _actor_refs(app.level,area):
			var actor:=ref.get_ref() as Node
			if actor and actor.has_method("set_weather"):actor.set_weather(wind01,wet01)
