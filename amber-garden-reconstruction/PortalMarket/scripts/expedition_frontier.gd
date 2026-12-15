extends RefCounted

const PERIMETER = preload("res://scripts/world_perimeter.gd")

const Exp = preload("res://scripts/expansion_progress.gd")
const Backdrop = preload("res://scripts/expedition_backdrop.gd")
const Rig = preload("res://scripts/portal_rig.gd")
const STATIONS = [Vector3(-6, 0, 4), Vector3(6, 0, 0), Vector3(0, 0, -8)]
const VAULT = Vector3(0, 0, -11)
const DEPOSITS = [Vector3(-2.2, 0, 8.2), Vector3(2.4, 0, 6.6), Vector3(-2.45, 0, 1.3), Vector3(2.5, 0, -3.3), Vector3(-2.33, 0, -5.7), Vector3(2.3, 0, -12.1), Vector3(-2.5, 0, -12.4)]
const TIMERS = {6: 38.0, 8: 34.0}
var g
var s: Dictionary
var a
var root: Node3D
var w: int
var cfg: Dictionary
var progress: Dictionary
var tint: String
var rng = RandomNumberGenerator.new()
var deposits: Dictionary = {}
var labels: Array[Label3D] = []
var cores: Array[MeshInstance3D] = []
var gate_block: Node3D
var rotor: Node3D
var return_portal: Node3D
var reward_holder: Node3D
var reward_name: Label3D
var guide_sign: Label3D
var status_at: = 0.0
var finished_fx: Node3D
var ice_art: Script
var new_frozen := false
var frozen_environment: Script
var ice_snow: MultiMeshInstance3D
var copper_art: Script
var new_copper := false
var copper_environment: Script
var copper_winch: Node3D
var copper_cargo: Array[Node3D] = []
var harbor_art: Script
var new_sunken := false
var sunken_environment: Script
var sunken_ocean: Node3D
var sunken_docks: Node3D
var sunken_docks_style: Script
var sunken_tide_poll := 0.0
var harbor_water: Node3D
var harbor_lamp: Node3D
var harbor_bell: Node3D
var harbor_buoys: Array[Node3D] = []
var new_storm := false
var storm_environment: Script
var storm_art: Script
var storm_rain: MultiMeshInstance3D
var storm_wheel: Node3D
var storm_core: Node3D
var storm_pulse_light: OmniLight3D
var storm_pulse_arc: MeshInstance3D
var new_amber:=false
var amber_environment:Script
var amber_art: Script
var amber_pollen: MultiMeshInstance3D
var amber_canopy: MultiMeshInstance3D
var amber_ferns: MultiMeshInstance3D
var astral_art: Script
var astral_rotor: Node3D
var court_rotor: Node3D
var orbit_art: Script
var orbit_satellite: Node3D
var orbit_crane: Node3D

func _init(state, art, scene: Node3D):
	g = state
	a = art
	root = scene
	s = g.s
	w = int(s.world)
	cfg = g.worlds[w]
	progress = Exp.record(s, w)
	tint = str(cfg.accent).trim_prefix("#")
	rng.seed = int(cfg.seed) + int(s.seed)
	var scenery: Node3D = a.group(root)
	if w not in [5, 6, 7, 8, 9, 10, 11]:
		make_floor(scenery)
		var distance_art: Node3D = a.group(root)
		Backdrop.draw(a, distance_art, w, rng, cfg)
		a.batch(distance_art)
	var skin = load("res://scripts/expedition_art/world_%d.gd" % w)
	if skin:
		if w == 5: ice_art = skin
		if w == 6: copper_art = skin
		if w == 7: harbor_art = skin
		if w == 8: storm_art = skin
		if w == 9: amber_art = skin
		if w == 10: orbit_art = skin
		if w == 11: astral_art = skin
		new_frozen = w == 5 and ResourceLoader.exists("res://scripts/frozen_terrain.gd") and ResourceLoader.exists("res://scripts/frozen_world.gd")
		if new_frozen:
			frozen_environment = load("res://scripts/frozen_world.gd")
			frozen_environment.build(a,scenery,int(g.settings.quality))
			PERIMETER.mount(a,root,w,null,true)
		elif w == 6 and ResourceLoader.exists("res://scripts/cpr_terrain.gd") and ResourceLoader.exists("res://scripts/cpr_world.gd"):
			copper_environment = load("res://scripts/cpr_world.gd")
			new_copper = copper_environment != null
			if new_copper:
				copper_environment.build(a,scenery,int(g.settings.quality))
				PERIMETER.mount(a,root,w,null,true)
			else:
				skin.build(a,scenery,rng)
				PERIMETER.mount(a,root,w,scenery)
		elif w == 7 and ResourceLoader.exists("res://scripts/sun_terrain.gd") and ResourceLoader.exists("res://scripts/sun_world.gd"):
			sunken_environment = load("res://scripts/sun_world.gd")
			new_sunken = sunken_environment != null
			if new_sunken:
				var built: Node3D=sunken_environment.build(a,scenery,int(g.settings.quality))
				sunken_ocean=built.get_node_or_null("SunkenOcean") as Node3D
				sunken_docks=built.get_node_or_null("SunkenDocks") as Node3D
				if sunken_docks and ResourceLoader.exists("res://scripts/sun_docks.gd"):
					var style:=load("res://scripts/sun_docks.gd") as Script
					if style and style.has_method("tide_pose"):
						sunken_docks_style=style
						sunken_docks_style.tide_pose(sunken_docks,sunken_environment.sea(float(s.time)))
				PERIMETER.mount(a,root,w,null,true)
			else:
				skin.build(a,scenery,rng)
				PERIMETER.mount(a,root,w,scenery)
		elif w == 8 and ResourceLoader.exists("res://scripts/stf_terrain.gd") and ResourceLoader.exists("res://scripts/stf_world.gd"):
			storm_environment = load("res://scripts/stf_world.gd")
			new_storm = storm_environment != null
			if new_storm:
				storm_environment.build(a,scenery,int(g.settings.quality))
				PERIMETER.mount(a,root,w,null,true)
			else:
				skin.build(a,scenery,rng)
				PERIMETER.mount(a,root,w,scenery)
		elif w==9 and ResourceLoader.exists("res://scripts/amg_terrain.gd") and ResourceLoader.exists("res://scripts/amg_world.gd"):
			amber_environment=load("res://scripts/amg_world.gd")
			new_amber=amber_environment!=null and amber_environment.available()
			if new_amber:
				amber_environment.build(a,scenery,int(g.settings.quality))
				PERIMETER.mount(a,root,w,null,true)
			else:
				skin.build(a,scenery,rng)
				PERIMETER.mount(a,root,w,scenery)
		else:
			skin.build(a, scenery, rng)
			PERIMETER.mount(a, root, w, scenery)
		if astral_art:
			astral_rotor = scenery.find_child("AstralAxisRotor", true, false) as Node3D
			court_rotor = scenery.find_child("ArmillaryCourtRotor", true, false) as Node3D
		if orbit_art:
			orbit_satellite = scenery.find_child("SurveySatellite", true, false) as Node3D
			orbit_crane = scenery.find_child("CargoHoist", true, false) as Node3D
		if ice_art:
			ice_snow = scenery.find_child("ArchiveSnowfall", true, false) as MultiMeshInstance3D
			set_ice_quality(int(g.settings.quality))
		if copper_art:
			copper_winch = scenery.find_child("DriveWheelFront", true, false) as Node3D
			var belt: Node3D = scenery.find_child("OreConveyor", true, false) as Node3D
			if belt:
				for ch in belt.get_children():
					if ch is Node3D and ch.has_meta("offset"): copper_cargo.append(ch)
		if harbor_art:
			harbor_water = scenery.find_child("TidalWater", true, false) as Node3D
			harbor_lamp = scenery.find_child("LanternBeam", true, false) as Node3D
			harbor_bell = scenery.find_child("HarborBell", true, false) as Node3D
			var buoys: Node3D = scenery.find_child("DriftRig", true, false) as Node3D
			if buoys:
				for ch in buoys.get_children():
					if ch is Node3D and ch.has_meta("phase"): harbor_buoys.append(ch)
			update_harbor(0.0, 1.0)
		if storm_art and not new_storm:
			storm_rain = scenery.find_child("StormRain", true, false) as MultiMeshInstance3D
			storm_wheel = scenery.find_child("StormDynamoWheel", true, false) as Node3D
			storm_core = scenery.find_child("StormAccumulator", true, false) as Node3D
			storm_pulse_light = scenery.find_child("StormPulseLight", true, false) as OmniLight3D
			storm_pulse_arc = scenery.find_child("StormPulseArc", true, false) as MeshInstance3D
			set_storm_quality(int(g.settings.quality))
		if amber_art and not new_amber:
			amber_pollen = scenery.find_child("GoldenPollen", true, false) as MultiMeshInstance3D
			amber_canopy = scenery.find_child("WindborneCanopies", true, false) as MultiMeshInstance3D
			amber_ferns = scenery.find_child("WildFernUnderstory", true, false) as MultiMeshInstance3D
			set_amber_quality(int(g.settings.quality))
	else: push_error("Missing expedition scenery %d" % w)
	for i in STATIONS.size(): make_station(i, STATIONS[i])
	make_vault()
	make_return()
	make_archive_sign()
	for i in DEPOSITS.size():
		var sku: String = cfg.resources[i % 3]
		var point: Vector3 = DEPOSITS[i]
		# Same deposit IDs and regrowth records: place two Storm resources
		# in the clear alcoves rather than inside the bridge's collision posts.
		if storm_art and i == 2: point = Vector3(-3.82, 0, 4.0)
		if storm_art and i == 3: point = Vector3(3.85, 0, -3.85)
		if new_frozen: point.y = frozen_height(point.x,point.z)
		if new_copper: point.y = copper_height(point.x,point.z)
		if new_sunken: point.y = sunken_dry_y(point.x,point.z)
		if new_amber: point.y=amber_dry_y(point.x,point.z)
		if new_storm: point.y = storm_dry_y(point.x,point.z)
		var id = "%d_%d" % [w, i]
		deposits[id] = {"k": sku, "p": point, "i": i, "node": null}
	var expanded: Script = ice_art if ice_art else (copper_art if copper_art else (harbor_art if harbor_art else (storm_art if storm_art else (amber_art if amber_art else (orbit_art if orbit_art else astral_art)))))
	if expanded:
		var extra: Dictionary = expanded.EXTRA
		for id in extra:
			var spot: Array = extra[id]
			var index: int = spot[1]
			var point: Vector3 = spot[0]
			if new_frozen:
				if id == "5_atlas_l": point = Vector3(-17.32,0,4.52)
				point.y = frozen_height(point.x,point.z)
			if new_copper: point.y = copper_height(point.x,point.z)
			if new_sunken: point.y = sunken_dry_y(point.x,point.z)
			if new_amber: point.y=amber_dry_y(point.x,point.z)
			if new_storm: point.y = storm_dry_y(point.x,point.z)
			deposits[id] = {"k": cfg.resources[index % 3], "p": point, "i": index, "node": null}
	refresh()
	refresh_panels()

func amber_dry_y(x:float,z:float)->float:
	return float(amber_environment.dry_height(x,z)) if new_amber else 0.

func storm_dry_y(x:float,z:float) -> float:
	return storm_environment.dry_height(x,z) if new_storm else 0.

func sunken_height(x: float,z: float) -> float:
	return sunken_environment.height(x,z) if new_sunken else 0.0

func sunken_dry_y(x: float,z: float) -> float:
	return sunken_environment.dry_height(x,z) if new_sunken else 0.0

func copper_height(x: float,z: float) -> float:
	return copper_environment.height(x,z) if new_copper else 0.0

func frozen_height(x: float,z: float) -> float:
	return frozen_environment.height(x,z) if new_frozen else 0.0

func set_ice_quality(q: int) -> void :
	if is_instance_valid(ice_snow):
		ice_snow.multimesh.visible_instance_count = [72, 156, 264][clampi(q, 0, 2)]

func make_floor(scenery: Node3D) -> void :
	var ground: = Color(cfg.ground)
	a.wall(root, Vector3(0, - 0.16, -1.5), Vector3(26, 0.32, 30.5), ground.to_html(false))
	for side in [-1, 1]:
		var edge_x: float = 12.65 * side
		a.solid(root, Vector3(edge_x, 1.2, -1.4), Vector3(0.32, 2.4, 30))
		a.box(scenery, Vector3(edge_x, 0.19, -1.4), Vector3(0.46, 0.38, 30), "233346")
		for i in range(-13, 13, 3):
			a.box(scenery, Vector3(edge_x, 0.46, float(i)), Vector3(0.16, 0.33, 0.31), "+" + tint)
		var walk_x: float = 1.38 * side
		if w in [5, 8, 10]:
			a.box(scenery, Vector3(walk_x, 0.016, -1), Vector3(0.046, 0.025, 23.4), tint)
		else:
			for i in range(-9, 12):
				var bend: float = 0.47 * sin(float(i) * 0.27 + float(w))
				a.box(scenery, Vector3(walk_x + bend, 0.016, float(i)), Vector3(0.034, 0.024, 0.77), tint, Vector3(0, 0.12 * cos(float(i) * 0.27 + float(w)), 0))
	for z in [-16.1, 13.4]:
		a.solid(root, Vector3(0, 1.25, z), Vector3(26, 2.5, 0.36))
	if w in [5, 8, 10]:
		for i in range(-9, 12, 2):
			a.box(scenery, Vector3(0, 0.01, float(i)), Vector3(0.075, 0.019, 0.55), "ffffff35")
	for i in 34:
		var side: float = -1 if i % 2 == 0 else 1
		var point: = Vector3(side * rng.randf_range(2.75, 11.3), 0.007, rng.randf_range(-13.8, 10.7))
		var warm: Color = ground.lightened(0.064 if i % 3 == 0 else 0.13).darkened(0.2 if i % 4 == 0 else 0.0)
		var d: = Vector3(rng.randf_range(0.38, 2.45), 0.013, rng.randf_range(0.31, 1.6))
		if w in [6, 7, 9, 11]: a.part(scenery, "gem", point, d, warm.to_html(false), Vector3(0, rng.randf_range(0, TAU), 0))
		else: a.box(scenery, point, d, warm.to_html(false), Vector3(0, rng.randf_range( - 0.12, 0.12), 0))
	a.batch(scenery)

func make_station(i: int, p: Vector3) -> void :
	if new_amber:p.y=amber_dry_y(p.x,p.z)
	if new_storm: p.y = storm_dry_y(p.x,p.z)
	if new_frozen: p.y = frozen_height(p.x,p.z)
	if new_sunken: p.y = sunken_dry_y(p.x,p.z)
	var station: Node3D = a.group(root, p)
	var materials: Array = [tint + "bb", "875a43", "505c53", "37304f", "b58040", "476982", "565072"]
	var form: String = ["cap", "tube", "pot", "box", "cone", "tube", "pot"][w - 5]
	var base_material: String = "405675" if w == 5 else materials[w - 5]
	if astral_art:
		cores.append(astral_art.station(a, station, i))
	elif orbit_art:
		cores.append(orbit_art.station(a, station, i))
	elif new_storm:
		cores.append(storm_environment.generic_station(a,station,i,int(g.settings.quality)))
	elif new_copper:
		cores.append(copper_environment.station(a,station,i))
	elif w==9 and new_amber:
		cores.append(amber_environment.generic_station(a,station,i,int(g.settings.quality)))
	elif w == 9:
		a.part(station, "cap", Vector3.UP * 0.13, Vector3(0.98, 0.26, 0.9), "344942")
		a.part(station, "pot", Vector3.UP * 0.37, Vector3(0.72, 0.39, 0.69), "534435")
		a.tube(station, Vector3.UP * 0.59, Vector3(0.62, 0.085, 0.62), "91613a")
		for branch in 5:
			var angle: float = float(branch) * TAU / 5.0
			var radial: = Vector3(cos(angle), 0, sin(angle))
			a.beam(station, Vector3.UP * 0.38 + radial * 0.27, Vector3.UP * 0.95 + radial * 0.36, 0.092, "534435")
			a.beam(station, Vector3.UP * 0.95 + radial * 0.36, Vector3.UP * 1.26 + radial * 0.21, 0.073, "664936")
			a.part(station, "gem", Vector3.UP * 0.84 + radial * 0.38, Vector3(0.075, 0.12, 0.074), "+f8a847", Vector3(0.35, angle, 0.24))
		a.ring(station, Vector3.UP * 1.07, 0.72, "a27148")
		cores.append(a.part(station, "gem", Vector3.UP * 1.25, Vector3(0.26, 0.64, 0.27), "+ffae48", Vector3(0.14, 0.41, 0.13)))
		a.batch(station)
	else:
		a.box(station, Vector3(0, 0.1, 0), Vector3(0.93, 0.18, 0.84), base_material)
		a.part(station, form, Vector3(0, 0.638, 0), Vector3(0.6, 0.97, 0.56), base_material)
		for side in [-1, 1]:
			a.box(station, Vector3(side * 0.31, 0.53, 0), Vector3(0.03, 0.57, 0.23), "+" + tint)
		a.ring(station, Vector3(0, 1.08, 0), 0.82, "a5c7d7" if w == 5 else "+" + tint, 0)
		if w == 5:
			for j in 4:
				var theta: float = j * TAU / 4.0 + 0.785
				a.box(station, Vector3(cos(theta) * 0.33, 0.32, sin(theta) * 0.33), Vector3(0.065, 0.24, 0.065), "+ffc28b")
		cores.append(a.part(station, "gem", Vector3(0, 1.36, 0), Vector3(0.36, 0.44, 0.36), tint, Vector3(0.14, 0.41, 0.13)))
	var label: Label3D = a.label(station, Vector3(0, 1.94, 0.04), "", 0.005, "ffffff")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	labels.append(label)
	a.solid(station, Vector3(0, 0.84, 0), Vector3(0.85, 1.68, 0.78), "exp_node:" + str(i), true)

func make_archive_sign() -> void :
	var sign:Node3D=a.group(root,Vector3(2.22,amber_dry_y(2.22,9.3),9.3))
	if new_amber:
		guide_sign=amber_environment.guide(a,sign)
		a.solid(sign,Vector3(0,1.3,0),Vector3(1.39,.78,.28),"exp_info",true)
		return
	a.box(sign, Vector3(0, 0.49, 0), Vector3(0.18, 0.95, 0.18), "687d80")
	a.box(sign, Vector3(0, 1.32, 0), Vector3(1.34, 0.62, 0.2), "1c3e4c")
	a.box(sign, Vector3(0, 1.03, 0.115), Vector3(1.28, 0.026, 0.014), "+" + tint)
	guide_sign = a.label(sign, Vector3(0, 1.38, 0.13), "СХЕМА УЗЛОВ", 0.005, "e1ffed")
	guide_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if new_frozen or new_copper or new_sunken:
		var rear: Label3D = a.label(sign,Vector3(0,1.39,-.126),"СХЕМА УЗЛОВ",.0048,"d9e4ee",PI)
		rear.visibility_range_end=11
		a.box(sign,Vector3(0,1.18,-.106),Vector3(1.16,.023,.011),"+8bb8af" if new_sunken else ("+d29865" if new_copper else "+7cc9e8"))
	a.solid(sign, Vector3(0, 1.3, 0), Vector3(1.39, 0.78, 0.28), "exp_info", true)

func make_return() -> void :
	var frame: Node3D = a.group(root, Vector3(0, 0, 11.55))
	if new_frozen: frame.position.y = frozen_height(0,11.55)
	if new_sunken: frame.position.y = sunken_height(0,11.55)
	if new_storm: frame.position.y = storm_dry_y(0,11.55)
	if new_amber: frame.position.y = amber_dry_y(0,11.55)
	return_portal = frame
	rotor = Rig.make(a, frame, 1.26, tint, true, 1, false)
	if new_frozen: frozen_environment.portal(a,frame,int(g.settings.quality))
	if new_copper: copper_environment.portal(a,frame,int(g.settings.quality))
	if new_sunken: sunken_environment.portal(a,frame,int(g.settings.quality))
	a.solid(frame, Vector3.UP * 1.28, Vector3(2.34, 2.55, 0.47), "home", true)
	if new_storm: storm_environment.portal(a,frame,int(g.settings.quality))
	if new_amber:amber_environment.portal(a,frame,int(g.settings.quality))
	if not new_copper and not new_sunken and not new_storm and not new_amber:
		a.label(frame, Vector3(0,2.78,-.53 if new_frozen else -.13), Exp.RETURN_LABEL.to_upper(), 0.0056, "e1ffed", PI)

func make_vault() -> void :
	if new_amber:amber_environment.gate_frame(a,root,int(g.settings.quality))
	if new_storm: storm_environment.gate_frame(a,root,int(g.settings.quality))
	var vault: Node3D = a.group(root, VAULT)
	if new_frozen: vault.position.y = frozen_height(VAULT.x,VAULT.z)
	if new_sunken: vault.position.y = sunken_height(VAULT.x,VAULT.z)
	if new_storm: vault.position.y = storm_dry_y(VAULT.x,VAULT.z)
	if new_amber:vault.position.y=amber_dry_y(VAULT.x,VAULT.z)
	a.box(vault, Vector3(0, 0.16, 0), Vector3(1.93, 0.32, 1.44), "374c59")
	a.tube(vault, Vector3(0, 0.59, 0), Vector3(1.3, 0.57, 1.15), "6b776f")
	a.ring(vault, Vector3(0, 0.98, 0), 1.53, "+" + tint, 0)
	reward_name = a.label(vault, Vector3(0, 2.06, 0), "", 0.0055, "ffffff")
	reward_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if new_copper or new_storm or new_amber:
		reward_name.visibility_range_end=5.1
		reward_name.visibility_range_end_margin=.30
	reward_holder = a.group(vault, Vector3(0, 0.99, 0))
	a.product(reward_holder, Vector3.ZERO, cfg.relic, 2.22)
	a.solid(vault, Vector3(0, 0.92, 0), Vector3(1.42, 1.83, 1.23), "exp_vault", true)
	if progress.opened: return
	gate_block = a.group(root, Vector3(0, 0, -9.6))
	var width: float = 52.4 if w == 11 else (48.2 if w == 5 else (53.5 if w == 6 else (50.0 if w == 7 else (51.5 if w == 8 else (50.6 if w in [9, 10] else 25.5)))))
	if new_storm or new_amber:
		a.solid(gate_block,Vector3(0,0,0),Vector3(width,22.,.28),"exp_barrier")
	elif new_copper or new_sunken:
		a.solid(gate_block, Vector3(0, .18, 0), Vector3(width, 7.1, .28), "exp_barrier")
	else:
		a.solid(gate_block, Vector3(0, 1.51, 0), Vector3(width, 3.0, 0.22), "exp_barrier")
	if w == 5:
		for i in range(-23, 24):
			var center: bool = absi(i) <= 5
			if center or i % 2 == 0:
				var tall: float = 2.83 if center else 1.27
				a.box(gate_block, Vector3(i, tall * 0.5, 0), Vector3(0.035, tall, 0.044), "+74bbd9" if center else "5e8caf")
		for height in [0.084, 1.28]:
			a.box(gate_block, Vector3(0, height, 0), Vector3(47.7, 0.036, 0.039), "7bb3c4")
		a.box(gate_block, Vector3(0, 2.78, 0), Vector3(10.03, 0.049, 0.043), "+74bbd9")
		a.label(gate_block, Vector3(0, 2.55, 0.13), "СЕВЕРНЫЙ СЕКТОР ЗАКРЫТ", 0.0046, "e4f4fa")
		a.batch(gate_block)
	elif w == 6:
		var visual_end: float = 16.70 if new_copper else 26.65
		var visual_size: float = visual_end + 26.65
		var visual_center: float = (visual_end - 26.65) * .5
		for i in range(-13, 9 if new_copper else 14):
			var x: float = i * 2.0
			a.box(gate_block, Vector3(x, 0.66, 0), Vector3(0.126, 1.31, 0.119), "944d34")
			a.box(gate_block, Vector3(x, 1.34, 0.04), Vector3(0.15, 0.128, 0.16), "+df9156")
		a.box(gate_block, Vector3(visual_center, 1.21, 0.029), Vector3(visual_size, 0.065, 0.037), "b76645")
		a.box(gate_block, Vector3(visual_center, 0.37, 0.029), Vector3(visual_size, 0.037, 0.039), "b76645")
		a.box(gate_block, Vector3(0, 1.87, 0.01), Vector3(6.21, 0.041, 0.045), "+e5ab72")
		var warning: Label3D = a.label(gate_block, Vector3(0, 2.01, 0.07), "ШЛЮЗ ЗАКРЫТ", 0.0049, "ffe0c4")
		warning.outline_size = 4
		a.batch(gate_block)
	elif w == 7:
		for i in range(-15, 16):
			var x: float = i * 1.63
			a.tube(gate_block, Vector3(x, 0.66, 0), Vector3(0.17, 1.31, 0.148), "384e4d")
			a.tube(gate_block, Vector3(x, 1.34, 0.04), Vector3(0.231, 0.128, 0.202), "a18b61")
			if i % 3 == 0: a.part(gate_block, "gem", Vector3(x, 1.48, 0), Vector3(0.12, 0.23, 0.12), "+84d2cf")
		for height in [0.47, 1.13]:
			a.box(gate_block, Vector3(0, height, 0), Vector3(49.8, 0.047, 0.051), "608c85")
		a.box(gate_block, Vector3(0, 1.69, 0.048), Vector3(2.84, 0.29, 0.049), "344f50")
		a.label(gate_block, Vector3(0, 1.69, 0.083), "ПРИЧАЛ ЗАКРЫТ", 0.0049, "f6e1b5").outline_size = 4
		a.batch(gate_block)
	elif w == 8 and new_storm:
		storm_environment.gate_shutters(a,gate_block,int(g.settings.quality))
	elif w == 8:
		for i in range(-12, 13):
			var x: float = float(i) * 2.12
			a.box(gate_block, Vector3(x, 0.66, 0), Vector3(0.118, 1.31, 0.119), "697398")
			a.box(gate_block, Vector3(x, 1.36, 0.04), Vector3(0.146, 0.109, 0.15), "+b191f8")
		for height in [0.54, 1.18]:
			a.box(gate_block, Vector3(0, height, 0), Vector3(51.24, 0.037, 0.051), "857ba6")
		a.box(gate_block, Vector3(0, 1.62, 0.038), Vector3(2.69, 0.294, 0.051), "354360")
		a.label(gate_block, Vector3(0, 1.62, 0.073), "СЕКТОР ОБЕСТОЧЕН", 0.0049, "e9defc").outline_size = 4
		a.batch(gate_block)
	elif w==9 and new_amber:
		amber_environment.gate_shutters(a,gate_block,int(g.settings.quality))
	elif w == 9:
		for i in range(-13, 14):
			var x: float = i * 1.9
			a.part(gate_block, "cap", Vector3(x, 0.23, 0), Vector3(0.413, 0.455, 0.442), "716750")
			a.box(gate_block, Vector3(x, 0.78, 0), Vector3(0.107, 1.15, 0.117), "8a7047")
			a.part(gate_block, "gem", Vector3(x, 1.37, 0), Vector3(0.159, 0.196, 0.163), "+e5b970")
		for height in [0.49, 1.17]:
			a.box(gate_block, Vector3(0, height, 0), Vector3(50.15, 0.046, 0.054), "ad8d55")
		a.box(gate_block, Vector3(0, 1.68, 0.041), Vector3(3.2, 0.31, 0.053), "5e5137")
		a.label(gate_block, Vector3(0, 1.68, 0.083), "ХРАНИЛИЩЕ ЗАКРЫТО", 0.0049, "fff2cc").outline_size = 4
		a.batch(gate_block)
	elif astral_art:
		for i in range(-13, 14):
			var x: float = float(i) * 1.97
			a.part(gate_block, "cap", Vector3(x, 0.23, 0), Vector3(0.34, 0.46, 0.39), "343653")
			a.box(gate_block, Vector3(x, 0.77, 0), Vector3(0.083, 1.22, 0.095), "987643")
			a.part(gate_block, "gem", Vector3(x, 1.45, 0.027), Vector3(0.125, 0.218, 0.14), "+b5b4eb")
		for height in [0.49, 1.13]:
			a.box(gate_block, Vector3(0, height, 0.021), Vector3(52.22, 0.049, 0.043), "786089")
		a.box(gate_block, Vector3(0, 1.69, 0.035), Vector3(3.21, 0.31, 0.108), "25283e")
		a.label(gate_block, Vector3(0, 1.69, 0.098), "АРХИВ ЗАПЕЧАТАН", 0.0049, "e8d8ae").outline_size = 4
		a.batch(gate_block)
	elif orbit_art:
		for i in range(-13, 14):
			var x: float = float(i) * 1.89
			a.part(gate_block, "cap", Vector3(x, 0.23, 0), Vector3(0.456, 0.46, 0.54), "26344a")
			a.box(gate_block, Vector3(x, 0.79, 0), Vector3(0.137, 1.14, 0.127), "3e5366")
			a.box(gate_block, Vector3(x, 1.33, 0.071), Vector3(0.19, 0.13, 0.06), "+e5a84f")
		for height in [0.47, 1.19]:
			a.box(gate_block, Vector3(0, height, 0), Vector3(50.2, 0.055, 0.069), "688696")
		a.box(gate_block, Vector3(0, 1.69, 0.06), Vector3(3.21, 0.3, 0.15), "25384e")
		a.label(gate_block, Vector3(0, 1.69, 0.148), "ШЛЮЗ ЗАБЛОКИРОВАН", 0.0049, "e3f1f5").outline_size = 4
		a.batch(gate_block)
	else:
		for i in range(-12, 13):
			a.box(gate_block, Vector3(i, 1.41, 0), Vector3(0.033, 2.83, 0.036), "+" + tint)
		for y in [0.08, 2.78]:
			a.box(gate_block, Vector3(0, y, 0), Vector3(25, 0.061, 0.037), "+" + tint)
		a.label(gate_block, Vector3(0, 2.58, 0.13), "ХРАНИЛИЩЕ · ТРИ УЗЛА", 0.005, "ffffff")

func puzzle_tip() -> String:
	var sequence: PackedStringArray = []
	for marker in cfg.order: sequence.append(cfg.markers[marker])
	var more = ""
	match w:
		6, 8: more = " После первого узла осталось %d сек. на остальные; неверный порядок сбрасывает схему." % int(TIMERS[w])
		7: more = " Шлюз срабатывает на отливе. Его табличка показывает уровень воды."
		9: more = " Сначала положите в рюкзак по одному образцу с двух первых грядок. Они не расходуются."
		10: more = " У каждого узла тяга меняется. Оставьте два места в рюкзаке для прибора."
		11: more = " Архив можно открыть один раз; находку можно продать или поставить в коллекцию."
	return " → ".join(sequence) + "." + more

func prompt_node(i: int) -> String:
	if i < 0 or i >= STATIONS.size(): return ""
	if progress.opened: return "Связь установлена · " + str(cfg.markers[i])
	return "Настроить узел · " + str(cfg.markers[i])

func operate_node(i: int) -> bool:
	if progress.opened or i < 0 or i >= STATIONS.size(): return false
	if int(progress.step) not in [0, 1, 2]: progress.step = 0
	if TIMERS.has(w) and progress.step > 0 and s.time - float(progress.started) > TIMERS[w]:
		progress.step = 0
		refresh_panels()
		g.change.emit("milestone")
		return g.msg("Импульс погас. Начните со схемы у обратного кольца.")
	if w == 7 and i == 2 and fposmod(float(s.time), 18.0) >= 11.0:
		return g.msg("Шлюз под водой. Дождитесь отлива, порядок сохранён.")
	if w == 9 and progress.step == 0:
		for k in cfg.resources.slice(0, 2):
			if g.count(s.bag, k) < 1: return g.msg("Нужны два образца в рюкзаке. Грядки рядом со входом.")
	if int(cfg.order[progress.step]) != i:
		progress.step = 0
		refresh_panels()
		g.change.emit("milestone")
		return g.msg("Порядок сброшен. Схема у входа показывает следующий узел.")
	if progress.step == 0: progress.started = s.time
	progress.step += 1
	if progress.step >= 3:
		progress.opened = true
		if is_instance_valid(gate_block):
			gate_block.queue_free()
			gate_block = null
		if ice_art or copper_art or harbor_art or storm_art or amber_art or orbit_art or astral_art: refresh()
		g.msg("Хранилище открыто · заберите артефакт в конце прохода.")
	else: g.msg("Сигнал принят · %d/3" % progress.step)
	refresh_panels()
	g.effect.emit("portal")
	g.change.emit("milestone")
	return true

func research_note() -> void :
	progress.reads = true
	g.change.emit("milestone")

func claim() -> bool:
	if progress.claimed: return g.msg("Артефакт уже забран.")
	if not progress.opened: return g.msg("Сначала настройте три узла.")
	if not g.take(cfg.relic, 1): return false
	progress.claimed = true
	g.log_cash(int(cfg.reward), "Отчёт экспедиции • " + str(cfg.name))
	g.s.rep += 2.0
	refresh_panels()
	g.msg("Артефакт изъят · +%d р. за отчёт" % cfg.reward)
	g.effect.emit("cash")
	g.change.emit("milestone")
	return true

func refresh_panels() -> void :
	for i in labels.size():
		var complete: bool = progress.opened or cfg.order.slice(0, int(progress.step)).has(i)
		var partial: String = " · ПРИЛИВ" if w == 7 and i == 2 and fposmod(float(s.time), 18.0) >= 11.0 else ""
		labels[i].text = str(cfg.markers[i]).to_upper() + (" · ✓" if complete else partial)
		if new_amber:cores[i].material_override=a.mat("+d3bc68" if complete else "bc9858")
		elif new_storm: cores[i].material_override = a.mat("+95ceb8" if complete else "718fa0")
		else: cores[i].material_override = a.mat("+" + tint if complete else tint)
	guide_sign.text = "СХЕМА · %d/3" % int(progress.step)
	reward_holder.visible = not progress.claimed
	reward_name.text = "ЗАФИКСИРОВАНО" if progress.claimed else ("ЗАБРАТЬ АРТЕФАКТ" if progress.opened else "ХРАНИЛИЩЕ")

func refresh() -> void :
	for id in deposits.keys():
		var d: Dictionary = deposits[id]
		var accessible: bool = d.i < 5 or progress.opened
		var active: bool = accessible and float(s.mined.get(id, 0.0)) <= s.time
		if active and not is_instance_valid(d.node):
			var stand: Node3D = a.group(root, d.p)
			d.node = stand
			if ice_art: ice_art.pedestal(a, stand)
			elif new_copper: copper_environment.sample_bed(a,stand,str(d.k),str(id))
			elif copper_art: copper_art.pedestal(a, stand)
			elif harbor_art: harbor_art.pedestal(a, stand)
			elif storm_art: storm_art.pedestal(a, stand)
			elif new_amber:amber_environment.pedestal(a,stand,int(g.settings.quality))
			elif amber_art: amber_art.pedestal(a, stand)
			elif orbit_art: orbit_art.pedestal(a, stand)
			elif astral_art: astral_art.pedestal(a, stand)
			else:
				a.part(stand, "cap", Vector3(0, 0.17, 0), Vector3(0.82, 0.34, 0.82), "394f5b")
				a.ring(stand, Vector3(0, 0.24, 0), 0.91, tint, 0)
			var sample: Node3D = a.product(stand, Vector3(0, 0.33, 0), d.k, 2.12)
			if new_copper and sample.get_child_count() == 1:
				var model := sample.get_child(0) as MeshInstance3D
				if model and model.mesh:
					var bottom := (model.transform * model.mesh.get_aabb()).position.y
					sample.position.y = .236 - bottom * sample.scale.y
			a.solid(stand, Vector3(0, 0.6, 0), Vector3(0.78, 1.14, 0.79), "mine:" + str(id), true)
		elif not active and is_instance_valid(d.node):
			d.node.queue_free()
			d.node = null

func harvest(id: String) -> bool:
	if not deposits.has(id) or float(s.mined.get(id, 0.0)) > s.time: return false
	var d: Dictionary = deposits[id]
	if not is_instance_valid(d.node): return false
	var n: int = mini(3, g.cutter_yield())
	if not g.take(d.k, n):
		if n == 1 or not g.take(d.k): return false
		n = 1
	s.mined[id] = s.time + (68 + 18 * (d.i % 3)) * g.cutter_regrowth()
	refresh()
	g.msg("+%d · %s" % [n, g.items[d.k].name])
	g.effect.emit("pick")
	g.change.emit("milestone")
	return true

func local_rate(pos: Vector3) -> float:
	var p = Vector2(pos.x, pos.z)
	if new_sunken: return .82 if sunken_environment.sea(float(s.time)) - pos.y > .13 else 1.0
	if w == 7 and fposmod(float(s.time), 18.0) >= 11.0 and absf(pos.x) > 3.3: return 0.78
	if w == 8 and p.distance_to(Vector2(6, 0)) < 2.6: return 1.18
	if w == 10:
		if p.distance_to(Vector2(-6, 4)) < 3.0: return 0.68
		if p.distance_to(Vector2(6, 0)) < 3.0: return 1.26
	return 1.0

var effect_time: = Rig.MotionTime.new()
func update(_wall_time: float, dt: float, _pos: Vector3) -> void :
	var t: = effect_time.advance(dt)
	var visual_dt: = effect_time.step
	rotor.rotation.z += visual_dt * 0.32
	if is_instance_valid(astral_rotor): astral_rotor.rotation.y = - 0.23 + t * 0.12
	if is_instance_valid(court_rotor): court_rotor.rotation.y = 0.19 + t * 0.19 + 0.084 * sin(t * 0.56)
	if harbor_art: update_harbor(t, visual_dt)
	if is_instance_valid(orbit_crane):
		var pass_z: = sin(t * 0.3)
		orbit_crane.position.z = 0.25 + (1.5 * pass_z - 0.5 * pass_z * pass_z * pass_z) * 3.47
	if is_instance_valid(orbit_satellite):
		orbit_satellite.position = Vector3(9.0 + sin(t * 0.19) * 1.7, 12.8 + sin(t * 0.24) * 0.46, -42.2 + cos(t * 0.16) * 0.76)
		orbit_satellite.rotation = Vector3(0.15 * sin(t * 0.17), 0.2 + t * 0.062, 0.14 * cos(t * 0.14))
	if is_instance_valid(storm_wheel): storm_wheel.rotation.z = - t * 0.73
	if is_instance_valid(storm_core):
		storm_core.rotation.y = t * 0.27 + 0.052 * sin(t * 1.03)
		storm_core.rotation.z = 0.13 * sin(t * 0.71)
	if is_instance_valid(storm_pulse_light) and is_instance_valid(storm_pulse_arc):
		var burst: float = exp( - absf(fposmod(t, 9.3) - 4.5) / 0.43)
		storm_pulse_light.light_energy = 0.17 + burst * 0.94
		storm_pulse_arc.material_override.set_shader_parameter("forced", burst)
	if is_instance_valid(copper_winch): copper_winch.rotation.z = - t * 0.73
	for cargo in copper_cargo:
		var cycle: float = fposmod(t * 0.88 + float(cargo.get_meta("offset")), 8.8)
		cargo.position.z = -4.89 + cycle
		var clearance: float = minf(cycle, 8.8 - cycle)
		cargo.visible = clearance > 0.058
		cargo.scale.y = maxf(0.002, smoothstep(0.058, 0.62, clearance))
	if status_at <= s.time:
		status_at = s.time + 0.87
		refresh()
		refresh_panels()
	for i in cores.size():
		var phase: = i * 0.74
		var spin: = 0.5 * t + phase
		if w == 5: spin = 0.31 * t + phase + 0.051 * sin(1.86 * t + phase)
		elif w == 9: spin = 0.36 * t + phase + 0.17 * sin(1.21 * t + phase)
		cores[i].rotation.y = spin
	if reward_holder.visible: reward_holder.rotation.y = t * 0.27


func update_harbor(t: float, dt: float) -> void :
	if new_sunken:
		if is_instance_valid(sunken_ocean) and sunken_ocean.has_method("update_clock"):
			sunken_ocean.update_clock(float(s.time),dt)
		sunken_tide_poll += maxf(0.0,dt)
		if sunken_tide_poll>=.10 and is_instance_valid(sunken_docks) and sunken_docks_style:
			sunken_tide_poll=fposmod(sunken_tide_poll,.10)
			sunken_docks_style.tide_pose(sunken_docks,sunken_environment.sea(float(s.time)))
		return
	var part: float = fposmod(float(s.time), 18.0)
	var tide: float = 0.022 + 0.35 * smoothstep(9.1, 13.2, part) * (1.0 - smoothstep(15.0, 18.0, part))
	if is_instance_valid(harbor_water):
		harbor_water.position.y = lerpf(harbor_water.position.y, tide, 1.0 - exp( - maxf(0.0, dt) * 4.7))

		tide = harbor_water.position.y
	for buoy in harbor_buoys:
		var phase: float = buoy.get_meta("phase")
		buoy.position.y = tide + 0.07 * sin(t * 1.93 + phase * 0.93)
		buoy.rotation.z = 0.076 * sin(t * 1.39 + phase * 0.58)
	if is_instance_valid(harbor_lamp): harbor_lamp.rotation.y = t * 0.32
	if is_instance_valid(harbor_bell): harbor_bell.rotation.z = 0.137 * sin(t * 0.92)


func set_storm_quality(q: int) -> void :
	if is_instance_valid(storm_rain):
		storm_rain.multimesh.visible_instance_count = [58, 115, 186][clampi(q, 0, 2)]

func storm_spawn(position: Vector3) -> Vector3:
	if new_storm: return position
	var x: float = absf(position.x)
	if x >= 1.88 and x < 4.64 and position.z > -2.54 and position.z < 2.87:
		return Vector3(0.0, maxf(position.y, 0.24), clampf(position.z, -2.16, 2.52))
	return position


func storm_sky_material() -> Material:
	if not storm_art or new_storm: return null
	return storm_art.sky_material()


func set_amber_quality(q: int) -> void :
	var grade: int = clampi(q, 0, 2)
	if is_instance_valid(amber_pollen):
		amber_pollen.multimesh.visible_instance_count = [55, 106, 166][grade]
	if is_instance_valid(amber_ferns):
		amber_ferns.multimesh.visible_instance_count = [120, 182, 248][grade]
	if is_instance_valid(amber_canopy):
		var capacity: int = amber_canopy.multimesh.instance_count
		amber_canopy.multimesh.visible_instance_count = int(float(capacity) * [0.56, 0.8, 1.0][grade])


func orbit_sky_material() -> Material:
	if not orbit_art: return null
	return orbit_art.sky_material()

func astral_sky_material() -> Material:
	if not astral_art: return null
	return astral_art.sky_material()
