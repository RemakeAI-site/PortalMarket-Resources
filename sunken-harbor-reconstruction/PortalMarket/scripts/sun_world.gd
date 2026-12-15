extends RefCounted
## Sunken Harbor resources live in the ID7 deferred pack.
const ROOT_NAME := "SunkenHarbor211"
const TERRAIN := "res://scripts/sun_terrain.gd"
const MODULES := ["ocean","town","docks","fleet","lighthouse","ecology"]
const ATMOSPHERE := "res://scripts/sun_atmosphere.gd"
const FINISH := "res://scripts/sun_materials.gd"
const MOTION := "res://scripts/sun_motion.gd"
const GAME := "res://scripts/sun_game.gd"
const PORTAL := preload("res://scripts/sun_portal.gd")

static func height(x:float,z:float) -> float:
	var land := load(TERRAIN) as Script
	return land.height(x,z)

static func dry_height(x:float,z:float) -> float:
	var h:=height(x,z)
	const DOCKS := "res://scripts/sun_docks.gd"
	if ResourceLoader.exists(DOCKS):
		var dock:=load(DOCKS) as Script
		if dock and dock.has_method("deck_y"): return maxf(h,float(dock.deck_y(x,z)))
	return h

static func sea(t:float) -> float:
	var p:=fposmod(t,18.0)
	return -.418 + .35*smoothstep(9.1,13.2,p)*(1.0-smoothstep(15.0,18.0,p))

static func build(a, parent:Node3D, q:int) -> Node3D:
	var root: Node3D = a.group(parent)
	root.name=ROOT_NAME
	var land := load(TERRAIN) as Script
	land.build(a,root,q)
	var sample := Callable(land,"height")
	for k:String in MODULES:
		var path := "res://scripts/sun_%s.gd"%k
		if ResourceLoader.exists(path):
			var part: Script=load(path)
			if part and part.has_method("build"): part.build(a,root,q,sample)
	var ocean:=root.get_node_or_null("SunkenOcean")
	if is_instance_valid(ocean) and ocean.has_method("register_pile"):
		for pile: Node3D in root.find_children("SunPile*","Marker3D",true,false):
			ocean.register_pile(pile.global_position.x,pile.global_position.z,float(pile.get_meta("radius",.19)))
	_sign(a,root,Vector3(-3.15,0,7.0),"МАЯК ‹","РЫБАЦКАЯ ГАВАНЬ",-.16)
	_sign(a,root,Vector3(3.66,0,6.90),"К «ИВОЛГЕ» ›","ПРИЧАЛЫ И ГРУЗЫ",.16)
	_sign(a,root,Vector3(2.79,0,-6.20),"↑ СТАРЫЙ ГОРОД","МАСТЕРСКИЕ • РУИНЫ",.14)
	return root

static func portal(a,frame:Node3D,q:int) -> void:
	PORTAL.build(a,frame,q)

static func apply(app, q:int) -> void:
	app.cam.far=136.0
	adjust(app,q)
	for path: String in [FINISH,MOTION]:
		if not ResourceLoader.exists(path): continue
		var mod: Script=app._scene_script(path)
		if mod and mod.has_method("apply"): mod.apply(app,q)
	if ResourceLoader.exists(GAME):
		var actor: Script=app._scene_script(GAME)
		app.sunken_activity=actor.new()
		app.sunken_activity.name="SunkenFishingActivity"
		app.level.add_child(app.sunken_activity)
		app.sunken_activity.install(app,q)

static func adjust(app,q:int) -> void:
	var root:=app.level.find_child(ROOT_NAME,true,false) as Node3D
	if is_instance_valid(root):
		for k:String in ["terrain"]+MODULES+["materials","motion"]:
			var file:="res://scripts/sun_%s.gd"%k
			if not ResourceLoader.exists(file): continue
			var mod: Script=app._scene_script(file)
			if mod and mod.has_method("quality"): mod.quality(app,root,q)
	if ResourceLoader.exists(ATMOSPHERE):
		var sky: Script=app._scene_script(ATMOSPHERE)
		if sky and sky.has_method("apply"):
			sky.apply(app,q)
			return
	app.env.fog_enabled=true
	app.env.fog_light_color=Color("96b9bd")
	app.env.fog_density=.006
	app.env.fog_sky_affect=.06
	app.env.ambient_light_color=Color("a3c2c9")
	app.env.ambient_light_energy=.62
	app.sun.light_color=Color("ffdda5")
	app.sun.light_energy=1.02
	app.sun.rotation_degrees=Vector3(-35,-62,0)
	app.sun.shadow_enabled=q>0

static func _sign(a,root:Node3D,p:Vector3,main:String,sub:String,yaw:float) -> void:
	p.y=height(p.x,p.z)
	var stop:Node3D=a.group(root,p)
	stop.rotation.y=yaw
	# Slatted, anchored quay signs share the harbor's darker wet oak.
	for x:float in [-.57,.57]:
		a.box(stop,Vector3(x,.069,-.04),Vector3(.26,.138,.33),"646b68")
		a.box(stop,Vector3(x,.691,-.04),Vector3(.092,1.27,.113),"665548")
		a.beam(stop,Vector3(x,.31,-.18),Vector3(x,.71,-.048),.054,"4c4740")
	for j:int in 3:
		a.box(stop,Vector3(0,.96+j*.13,0),Vector3(1.43-.012*(j%2),.128,.079),["25464c","2a4c50","294b4d"][j])
	for x:float in [-.626,.626]:
		for y:float in [.998,1.211]:
			a.part(stop,"cap",Vector3(x,y,.050),Vector3(.042,.031,.041),"a48c5e",Vector3(PI*.5,0,0))
	var title: Label3D=a.label(stop,Vector3(0,1.121,.053),main,.0035,"f4ead0")
	title.font_size=38
	title.outline_size=3
	title.visibility_range_end=14.5
	var foot: Label3D=a.label(stop,Vector3(0,.967,.054),sub,.0029,"c4d2cc")
	foot.font_size=26
	foot.outline_size=2
	foot.visibility_range_end=10.5
	for z:float in [-.043,.045]:
		a.box(stop,Vector3(0,1.263,z),Vector3(1.30,.028,.023),"a59061")
	a.batch(stop)
