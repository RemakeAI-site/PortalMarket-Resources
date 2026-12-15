extends "res://scripts/main_previous.gd"

const STA1 = "res://scripts/store_architecture.gd"
const STA2 = "res://scripts/store_openings.gd"
const STA3 = "res://scripts/store_ceiling.gd"
const STA4 = "res://scripts/store_materials.gd"
const STA5 = "res://scripts/store_retail.gd"
const STA6 = "res://scripts/store_warehouse.gd"
const STA7 = "res://scripts/store_lab.gd"
const STA8 = "res://scripts/store_city.gd"
const STA9 = "res://scripts/store_lighting.gd"
const STA10 = "res://scripts/store_motion.gd"
const STA11 = "res://scripts/store_performance.gd"

const SHAPED_PERIMETER = "res://scripts/world_perimeter.gd"
const PORTAL_SIGNATURES = "res://scripts/portal_rig.gd"
const WORLD_OPACITY = "res://scripts/world_opacity.gd"
const WORLD_ATMOSPHERE = "res://scripts/world_atmosphere.gd"
const ORIGINAL_VISUALS = "res://scripts/original_visuals.gd"
const GLOBAL_RENDER = "res://scripts/global_runtime.gd"
const GLOBAL_MATERIALS = "res://scripts/global_materials.gd"
const GLOBAL_LIGHT = "res://scripts/global_lighting.gd"
const GLOBAL_PERFORMANCE = "res://scripts/global_perf.gd"
const TRIAD_SCENIC = "res://scripts/scenic_finish.gd"
const TRIAD_SKY = "res://scripts/triad_sky.gd"
const NORTH_VISUALS = "res://scripts/north_visuals.gd"

const MATERIALS_ORIGINAL = "res://scripts/materials_original.gd"
const MATERIALS_NORTH = "res://scripts/materials_north.gd"
const MATERIALS_FAR = "res://scripts/materials_far.gd"


const WORLD_ACTIVITY = "res://scripts/recon_activity.gd"
const RECON_LAYERS := ["materials","atmosphere","lighting","items","vfx","motion","portals","audio","performance"]
var recon_activity: Node3D
var frozen_activity: Node3D
var copper_activity: Node3D
var copper_camera_active := false
var sunken_activity: Node3D
var sunken_camera_active := false
var storm_activity: Node3D
var storm_camera_active := false
var amber_activity:Node3D
var amber_camera_active:=false

func prompt_for(key: String) -> String:
	if key.begins_with("alc:") and playing and s and int(s.world)==1 and _scene_scripts.has("res://scripts/alc_field.gd"):
		return _scene_scripts["res://scripts/alc_field.gd"].prompt(self,key)
	if key.begins_with("chr:") and s and int(s.world)==3 and world and world.new_chronos and world.chr_game and world.chr_game.has_method("prompt"):
		return world.chr_game.prompt(self,key)
	if key.begins_with("cub:") and s and int(s.world)==2 and world and world.new_cubarium and world.cub_game and world.cub_game.has_method("prompt"):
		return world.cub_game.prompt(self,key)
	if key.begins_with("amber:") and is_instance_valid(amber_activity):
		return amber_activity.prompt(key)
	if key.begins_with("storm:") and is_instance_valid(storm_activity):
		return storm_activity.prompt(key)
	if key.begins_with("sunken:") and is_instance_valid(sunken_activity):
		return sunken_activity.prompt(key)
	if key.begins_with("copper:") and is_instance_valid(copper_activity):
		return copper_activity.prompt(key)
	if key.begins_with("frozen:") and is_instance_valid(frozen_activity):
		return frozen_activity.prompt(key)
	if key.begins_with("contract:") and is_instance_valid(recon_activity):
		return recon_activity.prompt(key.get_slice(":",1))
	return super.prompt_for(key)

func _mount_reconstruction(id: int, q: int) -> void:
	var path := "res://scripts/recon/land_%d.gd" % id
	if ResourceLoader.exists(path) and not (id==9 and world and world.new_amber) and not (id == 8 and world and world.new_storm) and not (id == 7 and world and world.new_sunken) and not (id == 6 and world and world.new_copper) and not (id == 5 and world and world.new_frozen) and not (id == 1 and world and world.new_lumoria) and not (id == 2 and world and world.new_cubarium) and not (id == 3 and world and world.new_chronos):
		var style := Node3D.new()
		style.name = "ReconstructedScenery"
		level.add_child(style)
		_scene_script(path).build(style,self,q)
	var logic := "res://scripts/recon/mech_%d.gd" % id
	if ResourceLoader.exists(logic):
		recon_activity = _scene_script(WORLD_ACTIVITY).new()
		recon_activity.name = "FieldContract"
		level.add_child(recon_activity)
		recon_activity.install(self,id,_scene_script(logic))
	if id == 1 and world and world.new_lumoria:
		if ResourceLoader.exists("res://scripts/lum_scene.gd"):
			_scene_script("res://scripts/lum_scene.gd").apply(self,q)
		if ResourceLoader.exists("res://scripts/alc_scene.gd") and ResourceLoader.exists("res://scripts/alc_field.gd"):
			_scene_script("res://scripts/alc_field.gd")
			_scene_script("res://scripts/alc_scene.gd").attach(self,q)
		return
	if id==2 and world and world.new_cubarium:
		_scene_script("res://scripts/cub_scene.gd").apply(self,q)
		return
	if id==3 and world and world.new_chronos:
		_scene_script("res://scripts/chr_scene.gd").apply(self,q)
		return
	if id == 5 and world and world.new_frozen:
		_scene_script("res://scripts/frozen_world.gd").apply(self,q)
		return
	if id == 6 and world and world.new_copper:
		_scene_script("res://scripts/cpr_world.gd").apply(self,q)
		return
	if id == 7 and world and world.new_sunken:
		_scene_script("res://scripts/sun_world.gd").apply(self,q)
		return
	if id==8 and world and world.new_storm:
		_scene_script("res://scripts/stf_world.gd").apply(self,q)
		return
	if id==9 and world and world.new_amber:
		_scene_script("res://scripts/amg_world.gd").apply(self,q)
		return
	for layer in RECON_LAYERS:
		var file := "res://scripts/recon/recon_%s.gd" % layer
		if ResourceLoader.exists(file):
			_scene_script(file).apply(self,id,q)

func _adjust_reconstruction(id: int, q: int) -> void:
	for layer in RECON_LAYERS:
		var file := "res://scripts/recon/recon_%s.gd" % layer
		if _scene_scripts.has(file) and _scene_scripts[file].has_method("adjust_quality"):
			_scene_scripts[file].adjust_quality(self,id,q)


func perform_interaction() -> void :
	if focus.begins_with("alc:") and playing and s and int(s.world)==1 and _scene_scripts.has("res://scripts/alc_field.gd"):
		_scene_scripts["res://scripts/alc_field.gd"].activate(self,focus)
		return
	if focus.begins_with("chr:") and s and int(s.world)==3 and world and world.new_chronos and world.chr_game and world.chr_game.has_method("activate"):
		world.chr_game.activate(self,focus)
		return
	if focus.begins_with("cub:") and s and int(s.world)==2 and world and world.new_cubarium and world.cub_game and world.cub_game.has_method("activate"):
		world.cub_game.activate(self,focus)
		return
	if focus.begins_with("amber:") and playing and is_instance_valid(amber_activity):
		amber_activity.activate(focus)
		return
	if focus.begins_with("storm:") and playing and is_instance_valid(storm_activity):
		storm_activity.activate(focus)
		return
	if focus.begins_with("sunken:") and playing and is_instance_valid(sunken_activity):
		sunken_activity.activate(focus)
		return
	if focus.begins_with("copper:") and playing and is_instance_valid(copper_activity):
		copper_activity.activate(focus)
		return
	if focus.begins_with("frozen:") and playing and is_instance_valid(frozen_activity):
		frozen_activity.activate(focus)
		return
	if focus.begins_with("contract:") and is_instance_valid(recon_activity):
		recon_activity.activate(focus.get_slice(":",1))
		return
	if focus == "rack:3" and g.flag("signal") and not g.flag("moved"):
		g.mark("moved")
		var rack = g.shelf(3)
		if rack != null:
			rack.p.x = -1.56
		tasks.refresh()


		sound.play("door")
		save_game()
		return
	super.perform_interaction()

func load_level() -> void :
	if int(s.world) == 0 and g.flag("moved"):
		var rack = g.shelf(3)
		if rack != null:
			rack.p.x = -1.56
	var id: int = int(s.world)
	if id > 0 and _scene_script(SHAPED_PERIMETER).OUTLINES.has(id):
		var spot: Vector3 = s.pos
		if not _scene_script(SHAPED_PERIMETER).safe_spawn(id, Vector2(spot.x, spot.z)):
			s.pos = Vector3(0, 0.68, 9.34)
	if amber_camera_active and id!=9:
		cam.far=83.0
		amber_camera_active=false
	if storm_camera_active and id!=8:
		cam.far=83.0
		storm_camera_active=false
	if sunken_camera_active and id!=7:
		cam.far=83.0
		sunken_camera_active=false
	if copper_camera_active and id!=6:
		cam.far=83.0
		copper_camera_active=false
	_scene_script(PORTAL_SIGNATURES).current_world = id
	super.load_level()
	recon_activity = null
	frozen_activity = null
	copper_activity = null
	sunken_activity = null
	storm_activity = null
	amber_activity = null
	if id==5 and world and world.new_frozen:
		var foot: Vector3 = s.pos
		var legacy_frozen: bool = int(s.get("frozen_spawn_schema",0))<1 and not s.has("frozen_signals_v1")
		# The old geometry predates the lab, ice and archive colliders. Only
		# the original landing apron is guaranteed compatible on first load.
		var legacy_apron: bool = absf(foot.x)<.90 and foot.z>=8.7 and foot.z<=10.4 and foot.y>=-.03 and foot.y<1.1
		if (legacy_frozen and not legacy_apron) or not world.frozen_environment.safe_spawn(foot):
			foot = Vector3(0,0.68,9.34)
			s.rot=Vector2(0,.035)
			player.rotation.y=0.0
			cam.rotation.x=.035
		s["frozen_spawn_schema"]=1
		foot.y=maxf(foot.y,world.frozen_height(foot.x,foot.z)+.058)
		player.position=foot
		s.pos=foot
		_mount_reconstruction(5,int(g.settings.quality))
		return
	if id==6 and world and world.new_copper:
		var foot: Vector3 = s.pos
		var legacy := int(s.get("copper_spawn_schema",0))<1
		var apron := absf(foot.x)<.9 and foot.z>=8.7 and foot.z<=10.4 and foot.y>=-.03 and foot.y<1.1
		if legacy and not apron:
			foot=Vector3(0,.68,9.34)
			s.rot=Vector2(0,-.08)
			player.rotation.y=0.0
			cam.rotation.x=-.08
		s["copper_spawn_schema"]=1
		foot.y=maxf(foot.y,world.copper_height(foot.x,foot.z)+.058)
		player.position=foot
		s.pos=foot
		copper_camera_active=true
		_mount_reconstruction(6,int(g.settings.quality))
		return
	if id==9 and world and world.new_amber:
		var spot:Vector3=s.pos
		var initial:=int(s.get("amber_spawn_schema",0))<1
		var pad:=absf(spot.x)<.92 and spot.z>8.6 and spot.z<10.5 and spot.y>-.025 and spot.y<1.10
		if (initial and not pad) or not world.amber_environment.safe_spawn(spot,bool(world.progress.opened)):
			spot=Vector3(0,.68,9.34)
			s.rot=Vector2(0,.076)
			player.rotation.y=0.
			cam.rotation.x=.076
		s["amber_spawn_schema"]=1
		spot.y=maxf(spot.y,world.amber_environment.restored_floor(spot)+.058)
		player.position=spot
		s.pos=spot
		amber_camera_active=true
		_mount_reconstruction(9,int(g.settings.quality))
		return
	if id==8 and world and world.new_storm:
		var foot:Vector3=s.pos
		var initial := int(s.get("storm_spawn_schema",0))<1
		var start_pad := absf(foot.x)<.95 and foot.z>=8.56 and foot.z<=10.50 and foot.y>=-.025 and foot.y<1.10
		var hills:Script=world.storm_environment.terrain()
		var invalid:=not foot.is_finite() or foot.y<-3.45 or foot.y>16.5
		if not invalid and hills.has_method("safe_spawn"): invalid=not hills.safe_spawn(foot)
		if (initial and not start_pad) or invalid:
			foot=Vector3(0,.68,9.34)
			s.rot=Vector2(0,.06)
			player.rotation.y=0.
			cam.rotation.x=.06
		s["storm_spawn_schema"]=1
		foot.y=maxf(foot.y,world.storm_dry_y(foot.x,foot.z)+.058)
		player.position=foot
		s.pos=foot
		storm_camera_active=true
		_mount_reconstruction(8,int(g.settings.quality))
		return
	if id==7 and world and world.new_sunken:
		var foot: Vector3 = s.pos
		var legacy := int(s.get("sunken_spawn_schema",0)) < 1
		var apron := absf(foot.x)<.95 and foot.z>=8.7 and foot.z<=10.48 and foot.y>=-.03 and foot.y<1.09
		if (legacy and not apron) or foot.y < -3.55 or foot.y > 14.5:
			foot = Vector3(0,.68,9.34)
			s.rot = Vector2(0,.045)
			player.rotation.y=0.0
			cam.rotation.x=.045
		s["sunken_spawn_schema"]=1
		foot.y=maxf(foot.y,world.sunken_height(foot.x,foot.z)+.058)
		player.position=foot
		s.pos=foot
		sunken_camera_active=true
		_mount_reconstruction(7,int(g.settings.quality))
		return
	if id == 1 and world and world.new_lumoria:
		_mount_reconstruction(1,int(g.settings.quality))
		return
	if id == 2 and world and world.new_cubarium:
		_mount_reconstruction(2,int(g.settings.quality))
		return
	if id==3 and world and world.new_chronos:
		_mount_reconstruction(3,int(g.settings.quality))
		return
	if id == 0 and is_instance_valid(level) and shop:
		_scene_script(STA1).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA2).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA3).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA4).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA5).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA6).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA7).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA8).apply(self, level, shop, int(g.settings.quality))
	_scene_script(GLOBAL_PERFORMANCE).apply(self, id)
	if id == 0: _scene_script(GLOBAL_LIGHT).apply(self, id, int(g.settings.quality))
	if id == 0 and is_instance_valid(level) and shop:
		_scene_script(STA9).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA10).apply(self, level, shop, int(g.settings.quality))
		_scene_script(STA11).apply(self, level, shop, int(g.settings.quality))
	if id > 0:
		var q: = int(g.settings.quality)
		level.set_meta("world_opacity", _scene_script(WORLD_OPACITY).inspect(level, id))
		_scene_script(WORLD_ATMOSPHERE).apply(level, env, id, q)
		if id <= 3: _scene_script(ORIGINAL_VISUALS).apply(level, id, q)
		if id in [5, 6, 7]: _scene_script(NORTH_VISUALS).apply(level, id, q)

		if id <= 3: _scene_script(MATERIALS_ORIGINAL).apply(level, id)
		elif id <= 7: _scene_script(MATERIALS_NORTH).apply(level, id)
		else: _scene_script(MATERIALS_FAR).apply(level, id)
		_scene_script(MATERIALS_FAR).adjust_quality(level, id, q)
		_scene_script(TRIAD_SCENIC).apply(level, id, q)
		_scene_script(GLOBAL_MATERIALS).apply(level, id, q)
		_scene_script(GLOBAL_RENDER).mount(level, id, q)
		_scene_script(TRIAD_SKY).install(self, id)
		_scene_script(GLOBAL_LIGHT).apply(self, id, int(g.settings.quality))
		_mount_reconstruction(id,q)

func apply_settings():
	super.apply_settings()
	if is_instance_valid(level) and s and int(s.world) == 0: _scene_script(GLOBAL_LIGHT).apply(self, 0, int(g.settings.quality))
	if is_instance_valid(level) and s and int(s.world) == 0 and shop:
		_scene_script(STA9).apply(self, level, shop, int(g.settings.quality))
	if is_instance_valid(level) and s and int(s.world) > 0:
		var id: = int(s.world)
		if id == 1 and world and world.new_lumoria:
			if _scene_scripts.has("res://scripts/lum_scene.gd"): _scene_script("res://scripts/lum_scene.gd").adjust(self,int(g.settings.quality))
			if _scene_scripts.has("res://scripts/alc_scene.gd"): _scene_scripts["res://scripts/alc_scene.gd"].quality(self,int(g.settings.quality))
			return
		if id==2 and world and world.new_cubarium:
			if _scene_scripts.has("res://scripts/cub_scene.gd"): _scene_script("res://scripts/cub_scene.gd").adjust(self,int(g.settings.quality))
			return
		if id==3 and world and world.new_chronos:
			if _scene_scripts.has("res://scripts/chr_scene.gd"):_scene_script("res://scripts/chr_scene.gd").adjust(self,int(g.settings.quality))
			return
		if id == 5 and world and world.new_frozen:
			_scene_script("res://scripts/frozen_world.gd").adjust(self,int(g.settings.quality))
			return
		if id==6 and world and world.new_copper:
			_scene_script("res://scripts/cpr_world.gd").adjust(self,int(g.settings.quality))
			return
		if id==9 and world and world.new_amber:
			_scene_script("res://scripts/amg_world.gd").adjust(self,int(g.settings.quality))
			return
		if id==8 and world and world.new_storm:
			_scene_script("res://scripts/stf_world.gd").adjust(self,int(g.settings.quality))
			return
		if id==7 and world and world.new_sunken:
			_scene_script("res://scripts/sun_world.gd").adjust(self,int(g.settings.quality))
			return
		_scene_script(WORLD_ATMOSPHERE).apply(level, env, id, int(g.settings.quality))
		if id <= 3: _scene_script(ORIGINAL_VISUALS).apply(level, id, int(g.settings.quality))
		_scene_script(NORTH_VISUALS).adjust_quality(level, id, int(g.settings.quality))
		_scene_script(MATERIALS_FAR).adjust_quality(level, id, int(g.settings.quality))
		_scene_script(TRIAD_SCENIC).adjust_quality(level, id, int(g.settings.quality))
		_scene_script(GLOBAL_MATERIALS).apply(level, id, int(g.settings.quality))
		_scene_script(TRIAD_SKY).install(self, id)
		_scene_script(GLOBAL_LIGHT).apply(self, id, int(g.settings.quality))
		_adjust_reconstruction(id, int(g.settings.quality))

const PORTAL_IN: = 0.145
const PORTAL_OUT: = 0.195
const PORTAL_LABEL_DELAY: = 0.3
var portal_sequence: = 0
var portal_waiting: = false
var prefetch_candidate: = -1
var prefetch_candidate_since: = 0
var expedition_poll: = 0.0
var allow_background_worlds: = true

func _ready():
	if OS.has_feature("web"):
		allow_background_worlds = not bool(JavaScriptBridge.eval("Boolean(navigator.connection && (navigator.connection.saveData || /^(slow-)?2g$/.test(navigator.connection.effectiveType)))"))
	super._ready()

func prefetch_near_portal():
	if not allow_background_worlds or not shop or not (g.flag("moved") or s.door or Save.survey_mode()): return

	var pos: = Vector2(player.position.x, player.position.z)
	var cam_vec: Vector3 = - cam.global_basis.z
	var facing: = Vector2(cam_vec.x, cam_vec.z).normalized()
	var best: = -1
	var score: = 1000000.0
	var opened: = 0
	for i in s.gates.size():
		if s.gates[i] > 0: opened += 1
	for i in s.gates.size():
		if not s.gates[i] or web_packs.ready(i + 1): continue
		var delta: Vector2 = shop.portal_position(i) - pos
		var distance: = delta.length()
		var look_dot: = facing.dot(delta.normalized())
		var range_m: = 6.7 if i == 0 and opened == 1 else 4.7
		if distance > range_m or (distance > 3.05 and look_dot < 0.36): continue
		var candidate_score: = distance - 1.45 * look_dot
		if focus == "gate:%d" % i: candidate_score -= 2.5
		if candidate_score < score:
			score = candidate_score
			best = i + 1
	if best < 0 and is_instance_valid(shop.expedition_terminal):
		var spot: Vector3 = shop.expedition_terminal.global_position
		var direction: = Vector2(spot.x, spot.z) - pos
		if direction.length() < 4.25 and facing.dot(direction.normalized()) > 0.38:
			best = next_open_expedition()
	if best != prefetch_candidate:
		prefetch_candidate = best
		prefetch_candidate_since = Time.get_ticks_msec()
	if best > 0 and Time.get_ticks_msec() - prefetch_candidate_since >= 165:
		web_packs.prefetch(best)

func next_open_expedition() -> int:
	var upcoming: int = EXP.next_world(g)
	if upcoming and EXP.gate_level(s, upcoming) and not web_packs.ready(upcoming): return upcoming
	for id in EXP.EXTRA:
		if EXP.gate_level(s, id) and not web_packs.ready(id): return id
	return -1

func _process(dt):
	super._process(dt)
	if playing and not switching and s and int(s.world)==1 and is_instance_valid(level) and ui.page in ["","alchemy"] and _scene_scripts.has("res://scripts/alc_scene.gd"):
		_scene_scripts["res://scripts/alc_scene.gd"].step(self,dt)
	if playing and not switching and ui.page.is_empty() and is_instance_valid(recon_activity):
		recon_activity.refresh()
	if not OS.has_feature("web") or not allow_background_worlds or not playing or switching or not shop: return
	if ui.page != "expeditions":
		expedition_poll = 0.0
		return
	expedition_poll -= dt
	if expedition_poll > 0.0: return
	expedition_poll = 0.75

	for id in EXP.EXTRA:
		if web_packs.pending.has(id): return
	var id: = next_open_expedition()
	if id > 0: web_packs.prefetch(id)

func show_slow_portal(sequence: int, dest: int) -> void :
	await get_tree().create_timer(PORTAL_LABEL_DELAY).timeout
	if sequence != portal_sequence or not portal_waiting or not switching: return
	portal_loading.text = "Открываем портал: " + str(g.worlds[dest].name) + "…"
	portal_loading.show()

func travel(dest):
	if switching or not EXP.accept_world(dest) or int(s.world) == dest: return
	if dest > 0:
		if not EXP.gate_level(s, dest): return
		if EXP.energy(s, dest) < 20: return toast("Стабилизатор заряжается")
	switching = true
	portal_sequence += 1
	prefetch_candidate = -1
	portal_loading.hide()
	var frost_fast: bool = OS.has_feature("web") and int(g.settings.quality)==0 and (int(dest) in [5,6,7,8,9] or int(s.world) in [5,6,7,8,9])
	if OS.has_feature("web") and int(dest)==9: JavaScriptBridge.eval("performance.mark('pm:amber-travel-requested')")
	if OS.has_feature("web") and int(dest)==8: JavaScriptBridge.eval("performance.mark('pm:storm-travel-requested')")
	if OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark('pm:sunken-travel-requested')")
	if OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark('pm:copper-travel-requested')")
	if OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark('pm:frozen-travel-requested')")
	ui.veil.color = Color("101b26").lerp(Color(g.worlds[dest].accent), 0.17)
	ui.veil.color.a = 1.0 if frost_fast else 0.0
	var seal: Tween
	if not frost_fast:
		_scene_script(PORTAL_SIGNATURES).bind_veil(ui.veil, int(dest) if dest > 0 else int(s.world))
		seal = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		seal.tween_property(ui.veil, "color:a", 1.0, PORTAL_IN)
	ui.veil.show()
	portal_waiting = not web_packs.ready(dest)
	if portal_waiting: show_slow_portal(portal_sequence, dest)

	var storm_low_fetch:bool=OS.has_feature("web") and int(dest) in [8,9] and frost_fast and portal_waiting
	var old_3d_disabled:bool=get_viewport().disable_3d
	# Q0 already uses an opaque 2D portal veil. Do not waste the mobile/
	# software renderer on an invisible shop while Terrain 8 downloads.
	if storm_low_fetch:get_viewport().disable_3d=true
	var success: bool = await web_packs.ensure(dest)
	if storm_low_fetch and not success:get_viewport().disable_3d=old_3d_disabled
	portal_waiting = false
	if seal and seal.is_running(): await seal.finished
	portal_loading.hide()
	if not success:
		if frost_fast:
			ui.veil.hide()
			ui.veil.material = null
		else: await reveal_portal()
		switching = false
		toast("Не удалось загрузить мир. Проверьте сеть и попробуйте ещё раз.")
		return
	if OS.has_feature("web") and int(dest)==9: JavaScriptBridge.eval("performance.mark('pm:amber-pack-mounted')")
	if OS.has_feature("web") and int(dest)==8: JavaScriptBridge.eval("performance.mark('pm:storm-pack-mounted')")
	if OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark('pm:sunken-pack-mounted')")
	if OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark('pm:copper-pack-mounted')")
	if OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark('pm:frozen-pack-mounted')")
	if dest > 0 and not Save.survey_mode(): EXP.use_energy(s, dest, 20)
	sound.play("portal")
	ui.close()
	s.world = dest
	if dest > 0:
		if not s.visits.has(dest): s.visits.append(dest)
		s.pos = Vector3(0, 0.68, 9.34)
		s.rot = Vector2(0,.035 if int(dest)==5 and ResourceLoader.exists("res://scripts/frozen_world.gd") else -.116)
		if int(dest)==8 and ResourceLoader.exists("res://scripts/stf_atmosphere.gd"): s.rot.y=.087
		if int(dest)==9 and ResourceLoader.exists("res://scripts/amg_terrain.gd"):s.rot.y=.076
	else:
		s.pos = Vector3(-1.88, 0.12, -6.32)
		s.rot = Vector2(PI, -0.1)
		s.door = true
	load_level()
	if storm_low_fetch:get_viewport().disable_3d=old_3d_disabled
	if OS.has_feature("web") and int(dest)==9: JavaScriptBridge.eval("performance.mark('pm:amber-scene-built')")
	if OS.has_feature("web") and int(dest)==8: JavaScriptBridge.eval("performance.mark('pm:storm-scene-built')")
	if OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark('pm:sunken-scene-built')")
	if OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark('pm:copper-scene-built')")
	if OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark('pm:frozen-scene-built')")
	if frost_fast:
		# In the browser fast profile, do not spend several software-rendered frames fading out.
		ui.veil.hide()
		ui.veil.material = null
	else:
		if DisplayServer.get_name() != "headless": await get_tree().process_frame
		await reveal_portal()
	switching = false
	if OS.has_feature("web") and int(dest)==5 and world and world.new_frozen:
		_report_frozen_frame.call_deferred(portal_sequence)
	if OS.has_feature("web") and int(dest)==6:
		_report_copper_frame.call_deferred(portal_sequence)
	if OS.has_feature("web") and int(dest)==9:
		_report_amber_frame.call_deferred(portal_sequence)
	if OS.has_feature("web") and int(dest)==8:
		_report_storm_frame.call_deferred(portal_sequence)
	if OS.has_feature("web") and int(dest)==7:
		_report_sunken_frame.call_deferred(portal_sequence)
	save_game()
	toast(g.worlds[dest].name + "   /   " + ("Портал позади вас" if dest else "Товар можно выставить прямо из рюкзака"))

func _report_amber_frame(seq:int)->void:
	await RenderingServer.frame_post_draw
	if seq==portal_sequence and active() and int(s.world)==9:
		JavaScriptBridge.eval("performance.mark('pm:amber-controls-ready')")

func _report_storm_frame(seq:int) -> void:
	await RenderingServer.frame_post_draw
	if seq==portal_sequence and active() and int(s.world)==8:
		JavaScriptBridge.eval("performance.mark('pm:storm-controls-ready')")

func _report_sunken_frame(seq: int) -> void:
	await RenderingServer.frame_post_draw
	if seq == portal_sequence and active() and int(s.world)==7:
		JavaScriptBridge.eval("performance.mark('pm:sunken-controls-ready')")

func _report_copper_frame(seq: int) -> void:
	await RenderingServer.frame_post_draw
	if seq == portal_sequence and active() and int(s.world)==6:
		JavaScriptBridge.eval("performance.mark('pm:copper-controls-ready')")

func _report_frozen_frame(seq: int) -> void:
	await RenderingServer.frame_post_draw
	if seq == portal_sequence and active() and int(s.world)==5:
		JavaScriptBridge.eval("performance.mark('pm:frozen-controls-ready')")

func reveal_portal() -> void :
	var fade: = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(ui.veil, "color:a", 0.0, PORTAL_OUT)
	await fade.finished
	ui.veil.hide()
	ui.veil.material = null
