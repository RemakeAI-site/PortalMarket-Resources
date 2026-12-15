extends RefCounted
## Only mounted by ExpeditionFrontier for ID8, after its deferred pack.
const ROOT := "StormFrontier212"
const TERRAIN := "res://scripts/stf_terrain.gd"
const MODULES := ["geology","paths","architecture","power","station","micro"]
const ATMOSPHERE := "res://scripts/stf_atmosphere.gd"
const SURFACES := "res://scripts/stf_surfaces.gd"
const MOTION := "res://scripts/stf_motion.gd"
const GAME := "res://scripts/stf_game.gd"
const PORTAL := preload("res://scripts/stf_portal.gd")
const GATE := preload("res://scripts/stf_gate.gd")
const LEGACY := preload("res://scripts/stf_legacy_furniture.gd")

static func terrain()->Script:
	return load(TERRAIN) as Script

static func height(x:float,z:float)->float:
	var hill:=terrain()
	return float(hill.height(x,z)) if hill else 0.

static func dry_height(x:float,z:float)->float:
	var bed:=height(x,z)
	for file:String in ["res://scripts/stf_paths.gd","res://scripts/stf_architecture.gd"]:
		if not ResourceLoader.exists(file):continue
		var owned:=load(file) as Script
		if owned and owned.has_method("deck_y"):bed=maxf(bed,float(owned.deck_y(x,z)))
	return bed

static func build(a,parent:Node3D,q:int)->Node3D:
	var storm:Node3D=a.group(parent)
	storm.name=ROOT
	var hills:=terrain()
	hills.build(a,storm,q)
	var sample:=Callable(hills,"height")
	for role:String in MODULES:
		var file:="res://scripts/stf_%s.gd"%role
		if not ResourceLoader.exists(file):continue
		var mod:=load(file) as Script
		if mod and mod.has_method("build"):mod.build(a,storm,q,sample)
	_waymark(a,storm,Vector2(-3.55,7.88),"‹ КОЛОННАДА","ЗАЩИТНЫЙ КОНТУР",-.19)
	_waymark(a,storm,Vector2(3.64,7.46),"КОЛЛЕКТОРЫ ›","ПОГОДА / ДОБЫЧА",.18)
	_waymark(a,storm,Vector2(3.10,-7.10),"↑ СТАНЦИЯ «ИМПУЛЬС»","СЕВЕРНЫЙ ПЕРЕХОД",.12)
	_waymark(a,storm,Vector2(-13.38,3.83),"‹ БАЗАЛЬТОВАЯ КОЛОННАДА","АРКА / ЗАПАДНАЯ ГРЯДА",.27)
	_waymark(a,storm,Vector2(3.05,9.77),"ГРОЗОВОЙ ПРЕДЕЛ","КОНТУР № 07",.05)
	_inlay(storm,Vector2(0.,6.57),q)
	return storm

static func _inlay(parent:Node3D,center:Vector2,q:int)->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wheel:=36 if q>0 else 24
	for i:int in wheel:
		var az0:float=TAU*i/wheel
		var az1:float=TAU*(i+1)/wheel
		var a:=Vector2(cos(az0),sin(az0))
		var b:=Vector2(cos(az1),sin(az1))
		_inlay_tri(tool,center,center+a*.83,center+b*.83,Color("26343d"))
		var hue:=Color("ad9361") if i%3!=0 else Color("697e81")
		_inlay_tri(tool,center+a*.79,center+a*.96,center+b*.96,hue)
		_inlay_tri(tool,center+a*.79,center+b*.96,center+b*.79,hue)
		if i%3==0:
			var tangent:=Vector2(-a.y,a.x)
			_inlay_tri(tool,center+a*.72,center+a*.91+tangent*.046,center+a*.91-tangent*.046,Color("e1c085"))
	var parts:Array[Vector2]=[Vector2(-.37,-.43),Vector2(.115,-.35),Vector2(-.024,-.045),Vector2(.36,-.105),Vector2(-.18,.52),Vector2(-.071,.11),Vector2(-.42,.155)]
	for t in [[0,1,2],[0,2,6],[2,5,6],[2,3,5],[3,4,5]]:
		_inlay_tri(tool,center+parts[t[0]],center+parts[t[1]],center+parts[t[2]],Color("e9be78"),.036)
	tool.generate_normals()
	var inlay:=MeshInstance3D.new()
	inlay.name="StormApproachInlay"
	inlay.mesh=tool.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.85
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	inlay.material_override=material
	inlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inlay)

static func _inlay_tri(st:SurfaceTool,a:Vector2,b:Vector2,c:Vector2,col:Color,clearance:=.022)->void:
	for p:Vector2 in [a,b,c]:
		st.set_color(col)
		st.add_vertex(Vector3(p.x,height(p.x,p.y)+clearance,p.y))

static func _waymark(a,root:Node3D,p:Vector2,l1:String,l2:String,yaw:float)->void:
	var sign:Node3D=a.group(root,Vector3(p.x,height(p.x,p.y),p.y))
	sign.rotation.y=yaw
	for x:float in [-.66,.66]:
		a.part(sign,"cap",Vector3(x,.074,-.028),Vector3(.32,.147,.36),"343b46")
		a.box(sign,Vector3(x,.69,-.027),Vector3(.066,1.26,.105),"626c75")
		a.beam(sign,Vector3(x,.31,-.183),Vector3(x,.69,-.028),.045,"4e555e")
		for y:float in [.956,1.252]:
			a.part(sign,"cap",Vector3(x,y,.072),Vector3(.047,.031,.047),"b3986c",Vector3(PI*.5,0,0))
	a.box(sign,Vector3(0,1.108,.019),Vector3(1.48,.384,.078),"2b4149")
	for y:float in [.918,1.298]: a.box(sign,Vector3(0,y,-.021),Vector3(1.53,.036,.13),"58656b")
	a.box(sign,Vector3(0,1.034,.063),Vector3(1.31,.014,.017),"b99966")
	var first:Label3D=a.label(sign,Vector3(0,1.152,.063),l1,.00325,"f5ead2")
	first.font_size=36
	first.outline_size=4
	first.visibility_range_end=16
	var hint:Label3D=a.label(sign,Vector3(0,.981,.062),l2,.0027,"9fd0d6")
	hint.font_size=28
	hint.outline_size=3
	hint.visibility_range_end=10.5
	# The same sign is seen backwards when returning to the portal.
	# Recess the service plate into the casing instead of leaving a blue slab.
	a.box(sign,Vector3(0,1.111,-.024),Vector3(1.34,.265,.022),"354957")
	for x:float in [-.60,.60]:
		a.box(sign,Vector3(x,1.111,-.048),Vector3(.058,.258,.019),"656f77")
		for y:float in [1.029,1.195]:
			a.part(sign,"cap",Vector3(x,y,-.066),Vector3(.035,.025,.035),"a99574",Vector3(PI*.5,0,0))
	a.box(sign,Vector3(0,1.074,-.039),Vector3(.74,.018,.024),"92795a")
	var stamp:Label3D=a.label(sign,Vector3(0,1.155,-.051),"КОНТУР № 07",.0022,"c0c6c2",PI)
	stamp.font_size=24
	stamp.visibility_range_end=5.
	a.batch(sign)

static func portal(a,frame:Node3D,q:int)->void:
	PORTAL.build(a,frame,q)

static func generic_station(a, parent:Node3D,index:int,q:int)->MeshInstance3D:
	# Leave the focus body and order logic in ExpeditionFrontier. This is the
	# staggered dark enamel face, a glass indicator and cast outriggers.
	var body:Node3D=a.group(parent)
	body.name="StormSequenceHousing%d"%index
	a.part(body,"cap",Vector3(0,.082,0),Vector3(.961,.164,.819),"343944")
	a.part(body,"cap",Vector3(0,.196,0),Vector3(.721,.125,.644),"626e79")
	var angle:=0. if index!=2 else PI*.5
	var skin:Node3D=a.group(body)
	skin.rotation.y=angle
	a.box(skin,Vector3(0,.563,0),Vector3(.487,.729,.480),"344b56",Vector3(.05,0,0))
	for x:float in [-.301,.301]:
		a.beam(skin,Vector3(x,.26,-.235),Vector3(x*.79,.996,.112),.087,"73828a")
		a.part(skin,"cap",Vector3(x,.269,.216),Vector3(.133,.069,.132),"b08b5e")
		for j:int in (4 if q>0 else 2):
			a.part(skin,"cap",Vector3(x,.64+j*.067,-.163),Vector3(.119,.041,.117),"b7c8bc")
	a.box(skin,Vector3(0,.948,.012),Vector3(.597,.091,.545),"ad8961")
	a.box(skin,Vector3(0,.532,.253),Vector3(.307,.293,.046),"21313c")
	for i:int in 3:
		a.box(skin,Vector3(-.097+i*.096,.548,.281),Vector3(.041,.032,.011),"83a7a5" if i==index else "667077")
	a.box(skin,Vector3(0,1.118,0),Vector3(.451,.161,.388),"354b57")
	a.batch(body)
	return a.part(parent,"cap",Vector3(0,1.214,0),Vector3(.288,.072,.227),"718fa0")

static func gate_frame(a,level:Node3D,q:int)->void:
	GATE.frame(a,level,q)

static func gate_shutters(a,gate:Node3D,q:int)->void:
	GATE.shutters(a,gate,q,Callable(terrain(),"height"))

static func show_grid(app,snapshot:Dictionary)->void:
	if not is_instance_valid(app.level) or not app.s or int(app.s.world)!=8:return
	for tag:String in ["StormCollectors","GreatStormStation","StormWesternRange","StormPaths"]:
		var art:Node=app.level.find_child(tag,true,false)
		if art and art.has_method("set_power"): art.set_power(snapshot)
		elif art and art.has_method("set_station"): art.set_station(snapshot)

static func apply(app,q:int)->void:
	app.cam.far=136.
	adjust(app,q)
	LEGACY.apply(app,q)
	for file:String in [SURFACES,MOTION]:
		if not ResourceLoader.exists(file):continue
		var mod:Script=app._scene_script(file)
		if mod and mod.has_method("apply"):mod.apply(app,q)
	if ResourceLoader.exists(GAME):
		var actor:Script=app._scene_script(GAME)
		app.storm_activity=actor.new()
		app.storm_activity.name="StormActivity"
		app.level.add_child(app.storm_activity)
		app.storm_activity.install(app,q)

static func show_weather(app,wind:float,wetness:float)->void:
	if not is_instance_valid(app.level) or not app.s or int(app.s.world)!=8:return
	var harbor:=app.level.find_child(ROOT,true,false) as Node3D
	if not harbor:return
	var wet:=clampf(wetness,0.,1.) if is_finite(wetness) else 0.
	var breeze:=clampf(wind,0.,1.) if is_finite(wind) else 0.
	for prop:StringName in [&"stf_terrain_material",&"stf_wet_glass"]:
		if harbor.has_meta(prop):
			var material:=harbor.get_meta(prop) as ShaderMaterial
			if material:material.set_shader_parameter(&"wetness",wet)
	for key:String in ["StormPaths","StormGeology","StormWesternRange","GreatStormStation","StormCollectors","StormMicroDetails"]:
		var art:=harbor.get_node_or_null(key)
		if art==null:art=harbor.find_child(key,true,false)
		if not art:continue
		if art.has_method("set_weather"):art.set_weather(breeze,wet)
		elif art.has_method("set_wetness"):art.set_wetness(wet)

static func effects_level(app)->int:
	var default_level:=0 if app._held_quiet else 1
	var stored:int=clampi(int(app.g.settings.get("stf_effects",default_level)),0,2)
	return mini(stored,1) if app._held_quiet else stored

static func adjust(app,q:int)->void:
	var root:=app.level.find_child(ROOT,true,false) as Node3D
	if root:
		for role:String in ["terrain"]+MODULES+["surfaces","motion"]:
			var file:="res://scripts/stf_%s.gd"%role
			if not ResourceLoader.exists(file):continue
			var mod:Script=app._scene_script(file)
			if mod and mod.has_method("quality"):mod.quality(app,root,q)
	if ResourceLoader.exists(ATMOSPHERE):
		var sky:Script=app._scene_script(ATMOSPHERE)
		if sky and sky.has_method("apply"):
			sky.apply(app,q)
			var weather:Node=app.level.get_node_or_null("StormAtmosphere")
			if is_instance_valid(weather) and weather.has_method("set_effect_level"):
				weather.set_effect_level(effects_level(app))
			return
	# Neutral, non-flashing fallback while W1 renders/test builds compile.
	app.env.fog_enabled=true
	app.env.fog_density=.009
	app.env.fog_light_color=Color("858f9e")
	app.env.fog_sky_affect=.1
	app.env.ambient_light_color=Color("a5b1c2")
	app.env.ambient_light_energy=.64
	app.sun.light_color=Color("f4d8b7")
	app.sun.light_energy=.78
	app.sun.rotation_degrees=Vector3(-36,-51,0)
	app.sun.shadow_enabled=q>0
