extends RefCounted
## Only the World 6 lazy pack carries this script and its assets.
const TERRAIN := "res://scripts/cpr_terrain.gd"
const MODULES := ["geology","industry","interiors","rail","foundry","detail"]
const ATMOSPHERE := "res://scripts/cpr_atmosphere.gd"
const MATERIALS := "res://scripts/cpr_materials.gd"
const MOTION := "res://scripts/cpr_motion.gd"
const PRODUCTION := "res://scripts/cpr_game.gd"
const ROOT_NAME := "CopperWasteland210"
const PORTAL := preload("res://scripts/cpr_portal.gd")

static func height(x: float, z: float) -> float:
	var t := load(TERRAIN) as Script
	return t.height(x,z)

static func build(a, root: Node3D, q: int) -> void:
	var all: Node3D = a.group(root)
	all.name = ROOT_NAME
	var t := load(TERRAIN) as Script
	t.build(a,all,q)
	var sampler := Callable(t,"height")
	for tag: String in MODULES:
		var path := "res://scripts/cpr_%s.gd" % tag
		if not ResourceLoader.exists(path): continue
		var module: Script = load(path)
		if module and module.has_method("build"): module.build(a,all,q,sampler)
	_sign(a,all,Vector3(-4.55,0,6.20),"‹ РУДНЫЙ ДВОР","ДИСПЕТЧЕРСКАЯ",-.21,"e69b59")
	_sign(a,all,Vector3(3.38,0,4.54),"ЭНЕРГОБЛОК ›","КАНЬОН • ВИАДУК",.20,"8dc3af")
	_sign(a,all,Vector3(-2.53,0,-6.37),"СЕРДЦЕ КУЗНИ ↑","ПЕЧЬ • ОТЛИВКА",-.13,"e69b59")
	_sign(a,all,Vector3(3.63,0,-1.38),"↑ В МАГАЗИН","МЕДНЫЕ ВРАТА",PI,"eaa76e")

static func portal(a, frame: Node3D, q: int) -> void:
	PORTAL.build(a,frame,q)

static func apply(app, q: int) -> void:
	app.cam.far = 110.0
	adjust(app,q)
	for path: String in [MATERIALS,MOTION]:
		if ResourceLoader.exists(path):
			var part: Script = app._scene_script(path)
			if part and part.has_method("apply"): part.apply(app,q)
	if ResourceLoader.exists(PRODUCTION):
		var rules: Script = app._scene_script(PRODUCTION)
		app.copper_activity = rules.new()
		app.copper_activity.name = "CopperProduction"
		app.level.add_child(app.copper_activity)
		app.copper_activity.install(app,q)

static func adjust(app, q: int) -> void:
	var world := app.level.find_child(ROOT_NAME,true,false) as Node3D
	if not world: return
	for tag: String in ["terrain"] + MODULES + ["motion","materials"]:
		var file := "res://scripts/cpr_%s.gd" % tag
		if not ResourceLoader.exists(file): continue
		var module: Script = app._scene_script(file)
		if module and module.has_method("quality"): module.quality(app,world,q)
	if ResourceLoader.exists(ATMOSPHERE):
		var dust: Script = app._scene_script(ATMOSPHERE)
		if dust and dust.has_method("apply"):
			dust.apply(app,q)
			return
	app.env.fog_enabled = true
	app.env.fog_density = 0.006
	app.env.fog_light_color = Color("a58679")
	app.env.fog_sky_affect = 0.07
	app.env.ambient_light_color = Color("a7b8c7")
	app.env.ambient_light_energy = 0.67
	app.sun.light_color = Color("ffdfbd")
	app.sun.light_energy = 0.94
	app.sun.rotation_degrees = Vector3(-36,-54,0)
	app.sun.shadow_enabled = q>0

static func _sign(a, root: Node3D, p: Vector3, h: String, sub: String, yaw: float, color: String) -> void:
	p.y = height(p.x,p.z)
	var s: Node3D = a.group(root,p)
	s.rotation.y = yaw
	a.box(s,Vector3(0,.06,0),Vector3(.44,.12,.31),"5d4238")
	a.box(s,Vector3(0,.62,-.045),Vector3(.115,1.19,.125),"4d504e")
	a.box(s,Vector3(0,1.18,0),Vector3(1.55,.51,.12),"303339")
	a.box(s,Vector3(0,1.416,.065),Vector3(1.50,.024,.014),color)
	for x: float in [-.699,.699]:
		for y: float in [1.01,1.322]:
			a.part(s,"cap",Vector3(x,y,.075),Vector3(.034,.032,.034),"a37755",Vector3(PI*.5,0,0))
	var title: Label3D = a.label(s,Vector3(0,1.245,.08),h,.0036,"f5e9d8")
	title.font_size=37
	title.outline_size=3
	title.visibility_range_end=15
	var subtitle: Label3D = a.label(s,Vector3(0,1.065,.08),sub,.0031,"b5bcc3")
	subtitle.font_size=26
	subtitle.outline_size=3
	subtitle.visibility_range_end=12
	a.batch(s)

## Three preserved gate handwheel positions. Function returns the same mesh
## hook that the progression code already rotates/tints, no new game state.
static func station(a, parent: Node3D, i: int) -> MeshInstance3D:
	var cover: Node3D = a.group(parent)
	cover.name = "BlastGateDisconnect%d" % i
	var siding: String = ["715441","4f6563","574d54"][clampi(i,0,2)]
	a.box(cover,Vector3(0,.088,0),Vector3(.81,.176,.73),"61534e")
	a.box(cover,Vector3(0,.221,0),Vector3(.672,.091,.63),"283036")
	for s: float in [-1.0,1.0]:
		a.box(cover,Vector3(s*.28,.626,0),Vector3(.105,.79,.55),siding)
		a.beam(cover,Vector3(s*.292,.30,-.22),Vector3(s*.31,.88,.25),.051,"836955")
		for h: float in [.269,.899]:
			a.part(cover,"cap",Vector3(s*.33,h,.317),Vector3(.037,.04,.037),"b99a75",Vector3(PI*.5,0,0))
	a.box(cover,Vector3(0,.608,-.23),Vector3(.52,.77,.122),"35434b")
	a.box(cover,Vector3(0,.967,0),Vector3(.673,.094,.615),siding)
	a.box(cover,Vector3(0,1.011,.205),Vector3(.41,.111,.074),"2d3735")
	for j: int in 3:
		a.box(cover,Vector3(-.123+.123*j,1.014,.255),Vector3(.085,.021,.026),"+e5a768" if i==j else "6c6958")
	a.part(cover,"tube",Vector3(0,.81,.261),Vector3(.236,.118,.235),"4f3f33",Vector3(PI*.5,0,0))
	a.ring(cover,Vector3(0,.81,.342),.228,"ad896b",PI*.5)
	for j: int in 4:
		var k:=TAU/4.0*j
		a.beam(cover,Vector3(0,.81,.348),Vector3(cos(k)*.104,.81+sin(k)*.104,.348),.022,"737979")
	a.tube(cover,Vector3(0,1.113,0),Vector3(.19,.167,.19),"606e65")
	a.batch(cover)
	return a.part(parent,"gem",Vector3(0,1.278,0),Vector3(.19,.272,.19),"b37b53",Vector3(0,.33,0))

static func sample_bed(a, parent: Node3D, key: String, site: String) -> void:
	var finish: Node3D = a.group(parent)
	finish.name = "CopperSampleCradle"
	var variant: int = int(key.get_slice("_",1))
	var p: float = 0.041 if site.begins_with("6_atlas") else 0.0
	a.part(finish,"gem",Vector3(0,.067,0),Vector3(.81,.15,.76),"5d443e",Vector3(.05,.29+p,0))
	a.box(finish,Vector3(0,.134,0),Vector3(.72,.09,.62),"292e33")
	a.box(finish,Vector3(0,.202,0),Vector3(.565,.058,.492),"61584d")
	for j: int in 2:
		var x:=lerpf(-.285,.285,float(j))
		a.box(finish,Vector3(x,.222,0),Vector3(.061,.125,.551),"696452")
		for d: float in [-.189,.188]:
			a.part(finish,"cap",Vector3(x,.290,d),Vector3(.037,.025,.037),"a89475")
		a.box(finish,Vector3(x*.96,.118,.325),Vector3(.13,.031,.024),"b48251")
	a.box(finish,Vector3(0,.165,.323),Vector3(.24,.063,.024),"484044")
	for j: int in 3:
		var c: String = ["c78959","a9a674","c4a175"][variant%3] if j<=variant else "35383c"
		a.box(finish,Vector3(-.068+.068*j,.164,.341),Vector3(.036,.023,.012),c)
	a.batch(finish)

static func journal(a, parent: Node3D) -> void:
	var frame: Node3D=a.group(parent)
	frame.name="CopperWashBook"
	a.box(frame,Vector3(0,.086,0),Vector3(.67,.153,.53),"4c453d")
	for s: float in [-1.0,1.0]:
		a.beam(frame,Vector3(s*.196,.16,.09),Vector3(s*.147,.83,-.09),.096,"333f47")
		a.beam(frame,Vector3(s*.197,.21,-.154),Vector3(s*.184,.62,.114),.044,"7f6653")
		a.part(frame,"cap",Vector3(s*.157,.204,.177),Vector3(.041,.042,.043),"ac9271",Vector3(PI*.5,0,0))
	a.box(frame,Vector3(0,.796,-.015),Vector3(.53,.083,.362),"3a4046",Vector3(-.25,0,0))
	a.box(frame,Vector3(0,.852,-.022),Vector3(.462,.037,.31),"685542",Vector3(-.25,0,0))
	for s: float in [-1.,1.]:
		a.box(frame,Vector3(.109*s,.878,-.020),Vector3(.198,.020,.286),"d3b78f",Vector3(-.25,0,0))
		for j: int in 4:
			var z: float = -.088+.045*j
			a.box(frame,Vector3(.115*s,.893+z*.255,z),Vector3(.123+.022*(j%2),.004,.007),"876f59",Vector3(-.25,0,0))
	a.beam(frame,Vector3(0,.871,-.167),Vector3(0,.935,.11),.013,"a18052")
	a.batch(frame)
