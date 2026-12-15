extends RefCounted
## World 5 owns these resources. Do not preload its art from the menu.
const TERRAIN := "res://scripts/frozen_terrain.gd"
const MODULES := [
	["ice", true], ["station", false], ["lab", false],
	["glacier", true], ["bank", false], ["detail", true]
]
const AURORA := "res://scripts/frozen_atmosphere.gd"
const GAME := "res://scripts/frozen_game.gd"
const FINISH := "res://scripts/frozen_materials.gd"
const MOTION := "res://scripts/frozen_motion.gd"

static func height(x: float,z: float) -> float:
	return load(TERRAIN).height(x,z)

static func safe_spawn(pos: Vector3) -> bool:
	const CAVE := "res://scripts/frozen_glacier.gd"
	if not ResourceLoader.exists(CAVE): return true
	var cave: Script = load(CAVE)
	return not cave.has_method("safe_spawn") or cave.safe_spawn(Vector2(pos.x,pos.z))

static func build(a, root: Node3D, q: int) -> void:
	var all: Node3D = a.group(root)
	all.name = "FrozenArchive29"
	load(TERRAIN).build(a,all,q)
	var sampler := Callable(load(TERRAIN),"height")
	for row: Array in MODULES:
		var file := "res://scripts/frozen_%s.gd" % row[0]
		if not ResourceLoader.exists(file): continue
		var m: Script = load(file)
		if row[1]: m.build(a,all,q,sampler)
		else: m.build(a,all,q)
	_sign(a,all,Vector3(-3.1,0,5.08),"ВЕКТОР ←", "СТАНЦИЯ • ЛАБОРАТОРИЯ", -0.22, "eb8f46")
	_sign(a,all,Vector3(3.30,0,4.52),"ЛЕДНИК →", "РАЗЛОМ • ГРОТЫ", 0.24, "72d0eb")
	_sign(a,all,Vector3(-3.9,0,-13.6),"ОБСЕРВАТОРИЯ ←", "СТВОР 03 • СЕВЕР", -0.30, "edab6c")
	_sign(a,all,Vector3(2.26,0,-15.0),"БАНК ПАМЯТИ ↑", "МЕРИДИАН • АРХИВ", 0.14, "93cbe1")
	_sign(a,all,Vector3(3.4,0,-1.7),"В МАГАЗИН ↑", "ПОЛЯРНЫЕ ВРАТА  •  ЮГ", PI, "efb371")

static func apply(app,q: int) -> void:
	app.cam.far = 83.0
	adjust(app,q)
	if ResourceLoader.exists(FINISH):
		var finish: Script = app._scene_script(FINISH)
		if finish and finish.has_method("apply"): finish.apply(app,q)
	if ResourceLoader.exists(GAME):
		var extension: Script = app._scene_script(GAME)
		if extension:
			app.frozen_activity = extension.new()
			app.frozen_activity.name = "FrozenExpeditionActivity"
			app.level.add_child(app.frozen_activity)
			app.frozen_activity.install(app,q)
	if ResourceLoader.exists(MOTION):
		var motion: Script = app._scene_script(MOTION)
		if motion and motion.has_method("apply"): motion.apply(app,q)

static func adjust(app,q: int) -> void:
	var world := app.level.find_child("FrozenArchive29",true,false) as Node3D
	if world:
		for key: String in ["terrain","ice","station","lab","glacier","bank","detail","motion","materials"]:
			var path := "res://scripts/frozen_%s.gd" % key
			if not ResourceLoader.exists(path): continue
			var mod: Script = app._scene_script(path)
			if mod and mod.has_method("quality"): mod.quality(app,world,q)
	if ResourceLoader.exists(AURORA):
		var sky: Script = app._scene_script(AURORA)
		if sky:
			sky.apply(app,q)
			return
	app.env.fog_enabled = true
	app.env.fog_density = 0.0075
	app.env.fog_light_color = Color("7999ba")
	app.env.fog_sky_affect = 0.08
	app.env.ambient_light_color = Color("bacbe2")
	app.env.ambient_light_energy = 0.64
	app.sun.light_color = Color("ffdbb1")
	app.sun.light_energy = 0.9
	app.sun.rotation_degrees = Vector3(-25,64,0)
	app.sun.shadow_enabled=q>0

static func _sign(a,root: Node3D,p: Vector3,line: String,sub: String,yaw: float,accent: String) -> void:
	p.y = height(p.x,p.z)
	var s: Node3D = a.group(root,p)
	s.rotation.y = yaw
	a.part(s,"cap",Vector3(0,.067,0),Vector3(.58,.14,.56),"5a6976")
	a.box(s,Vector3(0,.57,-.056),Vector3(.126,1.1,.132),"252f3d")
	a.box(s,Vector3(0,1.25,0),Vector3(1.66,.53,.112),"1d2630")
	a.box(s,Vector3(0,1.456,.061),Vector3(1.59,.033,.016),accent)
	var h: Label3D = a.label(s,Vector3(0,1.30,.087),line,.0038,"f1e8d7")
	h.font_size=38
	h.outline_size=3
	h.visibility_range_end=13
	var j: Label3D = a.label(s,Vector3(0,1.10,.087),sub,.0031,"b8d3e2")
	j.font_size=27
	j.outline_size=3
	j.visibility_range_end=10
	a.box(s,Vector3(0,1.438,-.061),Vector3(1.54,.022,.014),accent)
	for i in 3:
		a.box(s,Vector3(.595+i*.078,1.074,-.061),Vector3(.051,.031,.013),"647888")
	a.batch(s)

static func portal(a,frame: Node3D,q: int) -> void:
	# Leave the original home target, film, save and portal rotor untouched.
	var dock: Node3D = a.group(frame)
	dock.name = "PolarReturnDock"
	var backbone:=StandardMaterial3D.new()
	backbone.albedo_color=Color("2c3949")
	backbone.metallic=.6
	backbone.roughness=.54
	var metal:=StandardMaterial3D.new()
	metal.albedo_color=Color("9a7860")
	metal.metallic=.62
	metal.roughness=.46
	var trim:=StandardMaterial3D.new()
	trim.albedo_color=Color("c4d2d7")
	trim.metallic=.27
	trim.roughness=.58
	var band: Array[Vector2] = [Vector2(-1.72,.16),Vector2(-1.78,1.26),Vector2(-1.50,2.50),Vector2(-.83,3.04),Vector2(.83,3.04),Vector2(1.50,2.50),Vector2(1.78,1.26),Vector2(1.72,.16)]
	var inner: Array[Vector2] = [Vector2(-1.33,.16),Vector2(-1.39,1.18),Vector2(-1.23,2.27),Vector2(-.68,2.69),Vector2(.68,2.69),Vector2(1.23,2.27),Vector2(1.39,1.18),Vector2(1.33,.16)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in band.size()-1:
		var j:=i+1
		var z0:=-.41
		var z1:=.23
		for z: float in [z0,z1]:
			_quad(st,Vector3(band[i].x,band[i].y,z),Vector3(band[j].x,band[j].y,z),Vector3(inner[j].x,inner[j].y,z),Vector3(inner[i].x,inner[i].y,z),z==z1)
		_quad(st,Vector3(band[i].x,band[i].y,z0),Vector3(band[j].x,band[j].y,z0),Vector3(band[j].x,band[j].y,z1),Vector3(band[i].x,band[i].y,z1),false)
		_quad(st,Vector3(inner[i].x,inner[i].y,z0),Vector3(inner[j].x,inner[j].y,z0),Vector3(inner[j].x,inner[j].y,z1),Vector3(inner[i].x,inner[i].y,z1),true)
		var u:=band[i].lerp(inner[i],.44)
		var v:=band[j].lerp(inner[j],.44)
		a.beam(dock,Vector3(u.x,u.y,-.42),Vector3(v.x,v.y,-.42),.095,trim)
		a.beam(dock,Vector3(u.x*.985,u.y,-.47),Vector3(v.x*.985,v.y,-.47),.024,"+62c1e0")
	st.generate_normals()
	var shell:=MeshInstance3D.new()
	shell.mesh=st.commit()
	backbone.cull_mode=BaseMaterial3D.CULL_DISABLED
	shell.material_override=backbone
	dock.add_child(shell)
	shell.name="FacetedPressureShell"
	for side: float in [-1,1]:
		var x := 1.64*side
		a.part(dock,"cap",Vector3(x,.104,-.04),Vector3(.73,.208,.85),"859ba8")
		a.box(dock,Vector3(x,.19,-.02),Vector3(.55,.18,.72),backbone)
		a.box(dock,Vector3(x,.67,-.39),Vector3(.21,.88,.115),"184761")
		a.beam(dock,Vector3(x,.26,-.45),Vector3(x+side*.21,.80,-.58),.099,metal)
		for j in 6:
			a.box(dock,Vector3(x,.47+j*.089,-.457),Vector3(.14,.026,.014),trim)
		a.solid(dock,Vector3(x,.64,-.13),Vector3(.40,1.12,.62))
	a.box(dock,Vector3(0,3.16,-.11),Vector3(1.89,.16,.51),metal)
	a.box(dock,Vector3(0,3.245,-.12),Vector3(1.96,.053,.54),"859ba8")
	for i in 7:
		a.box(dock,Vector3((i-3)*.153,3.155,-.372),Vector3(.105,.029,.026),"+efd28d" if i%3==0 else "184761")
	a.batch(dock)
	var lamp:=OmniLight3D.new()
	lamp.name="PolarReturnLight"
	lamp.light_color=Color("a4ddff")
	lamp.light_energy=.34
	lamp.omni_range=3.8
	lamp.position=Vector3(0,2.43,-.44)
	lamp.visible=q>0
	dock.add_child(lamp)

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,rev:bool) -> void:
	for v in ([a,b,c,a,c,d] if not rev else [a,c,b,a,d,c]):
		st.add_vertex(v)
