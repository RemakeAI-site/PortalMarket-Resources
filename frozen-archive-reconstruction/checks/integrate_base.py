"""Rebase the Frozen Archive integration on the pristine editable Portal Market 2.8.0 tree."""
from pathlib import Path
import sys
src,dst=map(Path,sys.argv[1:3])
def edit(file, entries):
    s=(src/file).read_text()
    for before,after in entries:
        assert s.count(before)==1, (file,before,s.count(before))
        s=s.replace(before,after)
    t=(dst/file).with_suffix('.integration-tmp')
    t.write_text(s)
    t.replace(dst/file)
edit('project.godot',[('config/version="2.8.0"','config/version="2.9.0"')])
edit('scripts/world_perimeter.gd',[
('5: [[-7, 13], [8, 13], [15, 9], [22, 6], [22, 0], [16, -6], [13, -11], [16, -16], [21, -21], [20, -28], [13, -30], [3, -29], [-4, -27], [-14, -28], [-18, -26], [-18, -21], [-15, -16], [-16, -12], [-20, -7], [-23, 0], [-21, 7], [-14, 10]]','5: [[-7, 13], [8, 13], [15, 9], [22, 6], [23, 1], [23, -7], [22.8, -16.5], [21, -21], [20, -28], [13, -30], [3, -30], [-5, -30], [-14, -29], [-18, -27], [-18.5, -21], [-16, -16], [-17, -12], [-22, -7], [-23, 0], [-21, 7], [-14, 10]]'),
('world: int, scenery: Node3D = null) -> void :','world: int, scenery: Node3D = null, collision_only := false) -> void :'),
('\t\tstructure.add_child(block)\n\n\n\tvar seam:', '\t\tstructure.add_child(block)\n\n\tif collision_only: return\n\n\tvar seam:')])
edit('scripts/expedition_frontier.gd',[
('var ice_art: Script','var ice_art: Script\nvar new_frozen := false\nvar frozen_environment: Script'),
('\t\tskin.build(a, scenery, rng)\n\t\tPERIMETER.mount(a, root, w, scenery)', '''		new_frozen = w == 5 and ResourceLoader.exists("res://scripts/frozen_terrain.gd") and ResourceLoader.exists("res://scripts/frozen_world.gd")
		if new_frozen:
			frozen_environment = load("res://scripts/frozen_world.gd")
			frozen_environment.build(a,scenery,int(g.settings.quality))
			PERIMETER.mount(a,root,w,null,true)
		else:
			skin.build(a, scenery, rng)
			PERIMETER.mount(a, root, w, scenery)'''),
('\t\tvar id = "%d_%d" % [w, i]', '\t\tif new_frozen: point.y = frozen_height(point.x,point.z)\n\t\tvar id = "%d_%d" % [w, i]'),
('\t\t\tdeposits[id] = {"k": cfg.resources[index % 3], "p": spot[0], "i": index, "node": null}', '''			var point: Vector3 = spot[0]
			if new_frozen:
				if id == "5_atlas_l": point = Vector3(-17.32,0,4.52)
				point.y = frozen_height(point.x,point.z)
			deposits[id] = {"k": cfg.resources[index % 3], "p": point, "i": index, "node": null}'''),
('func set_ice_quality(q: int) -> void :','''func frozen_height(x: float,z: float) -> float:
	return frozen_environment.height(x,z) if new_frozen else 0.0

func set_ice_quality(q: int) -> void :'''),
('\tvar station: Node3D = a.group(root, p)\n\tvar materials:', '\tif new_frozen: p.y = frozen_height(p.x,p.z)\n\tvar station: Node3D = a.group(root, p)\n\tvar materials:'),
('\tvar frame: Node3D = a.group(root, Vector3(0, 0, 11.55))\n\treturn_portal = frame','''	var frame: Node3D = a.group(root, Vector3(0, 0, 11.55))
	if new_frozen: frame.position.y = frozen_height(0,11.55)
	return_portal = frame'''),
('\trotor = Rig.make(a, frame, 1.26, tint, true, 1, false)','''	rotor = Rig.make(a, frame, 1.26, tint, true, 1, false)
	if new_frozen: frozen_environment.portal(a,frame,int(g.settings.quality))'''),
('\tguide_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED','''	guide_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if new_frozen:
		var rear: Label3D = a.label(sign,Vector3(0,1.39,-.126),"СХЕМА УЗЛОВ",.0048,"d9e4ee",PI)
		rear.visibility_range_end=11
		a.box(sign,Vector3(0,1.18,-.106),Vector3(1.16,.023,.011),"+7cc9e8")'''),
('Vector3(0, 2.78, - 0.13), Exp.RETURN_LABEL.to_upper()', 'Vector3(0,2.78,-.53 if new_frozen else -.13), Exp.RETURN_LABEL.to_upper()'),
('\tvar vault: Node3D = a.group(root, VAULT)','''	var vault: Node3D = a.group(root, VAULT)
	if new_frozen: vault.position.y = frozen_height(VAULT.x,VAULT.z)''')])
edit('scripts/main.gd',[
('var recon_activity: Node3D', 'var recon_activity: Node3D\nvar frozen_activity: Node3D'),
('\tif key.begins_with("contract:") and is_instance_valid(recon_activity):', '''	if key.begins_with("frozen:") and is_instance_valid(frozen_activity):
		return frozen_activity.prompt(key)
	if key.begins_with("contract:") and is_instance_valid(recon_activity):'''),
('\tif ResourceLoader.exists(path) and not (id == 1', '\tif ResourceLoader.exists(path) and not (id == 5 and world and world.new_frozen) and not (id == 1'),
('\tfor layer in RECON_LAYERS:\n\t\tvar file := "res://scripts/recon/recon_%s.gd" % layer\n\t\tif ResourceLoader.exists(file):', '''	if id == 5 and world and world.new_frozen:
		_scene_script("res://scripts/frozen_world.gd").apply(self,q)
		return
	for layer in RECON_LAYERS:
		var file := "res://scripts/recon/recon_%s.gd" % layer
		if ResourceLoader.exists(file):'''),
('\tif focus.begins_with("contract:") and is_instance_valid(recon_activity):', '''	if focus.begins_with("frozen:") and playing and is_instance_valid(frozen_activity):
		frozen_activity.activate(focus)
		return
	if focus.begins_with("contract:") and is_instance_valid(recon_activity):'''),
('\trecon_activity = null\n\tif id == 1', '''	recon_activity = null
	frozen_activity = null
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
	if id == 1'''),
('\t\t_scene_script(WORLD_ATMOSPHERE).apply(level, env, id, int(g.settings.quality))', '''		if id == 5 and world and world.new_frozen:
			_scene_script("res://scripts/frozen_world.gd").adjust(self,int(g.settings.quality))
			return
		_scene_script(WORLD_ATMOSPHERE).apply(level, env, id, int(g.settings.quality))'''),
('\t\ts.rot = Vector2(0, -0.116)','\t\ts.rot = Vector2(0,.035 if int(dest)==5 and ResourceLoader.exists("res://scripts/frozen_world.gd") else -.116)'),
('\tportal_loading.hide()\n\tui.veil.color = Color("101b26")', '''	portal_loading.hide()
	var frost_fast: bool = OS.has_feature("web") and int(g.settings.quality)==0 and (int(dest)==5 or int(s.world)==5)
	if OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark('pm:frozen-travel-requested')")
	ui.veil.color = Color("101b26")'''),
('\tui.veil.color.a = 0.0\n\t_scene_script(PORTAL_SIGNATURES).bind_veil(ui.veil, int(dest) if dest > 0 else int(s.world))\n\tui.veil.show()\n\tvar seal: = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)\n\tseal.tween_property(ui.veil, "color:a", 1.0, PORTAL_IN)', '''	ui.veil.color.a = 1.0 if frost_fast else 0.0
	var seal: Tween
	if not frost_fast:
		_scene_script(PORTAL_SIGNATURES).bind_veil(ui.veil, int(dest) if dest > 0 else int(s.world))
		seal = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		seal.tween_property(ui.veil, "color:a", 1.0, PORTAL_IN)
	ui.veil.show()'''),
('\tif seal.is_running(): await seal.finished','\tif seal and seal.is_running(): await seal.finished'),
('\tif not success:\n\t\tawait reveal_portal()','''	if not success:
		if frost_fast:
			ui.veil.hide()
			ui.veil.material = null
		else: await reveal_portal()'''),
('\tif dest > 0 and not Save.survey_mode(): EXP.use_energy(s, dest, 20)', '''	if OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark('pm:frozen-pack-mounted')")
	if dest > 0 and not Save.survey_mode(): EXP.use_energy(s, dest, 20)'''),
('\tload_level()\n\n\tif DisplayServer.get_name() != "headless": await get_tree().process_frame\n\tawait reveal_portal()\n\tswitching = false\n\tsave_game()', '''	load_level()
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
	save_game()'''),
('func reveal_portal() -> void :','''func _report_frozen_frame(seq: int) -> void:
	await RenderingServer.frame_post_draw
	if seq == portal_sequence and active() and int(s.world)==5:
		JavaScriptBridge.eval("performance.mark('pm:frozen-controls-ready')")

func reveal_portal() -> void :''')])
edit('scripts/context_targets.gd',[
('\t"alc": "АЛХИМИЯ",','\t"alc": "АЛХИМИЯ",\n\t"frozen": "ЛЕДОВАЯ ЭКСПЕДИЦИЯ",'),
('\tif kind == "alc": title = str(body.get_meta("alc_title","АЛХИМИЯ")).to_upper()','\tif kind == "alc": title = str(body.get_meta("alc_title","АЛХИМИЯ")).to_upper()\n\tif kind == "frozen": title = str(body.get_meta("frozen_title","ЛЕДОВАЯ ЭКСПЕДИЦИЯ")).to_upper()'),
('or str(data.key).begins_with("alc:")) and app.focus', 'or str(data.key).begins_with("alc:") or str(data.key).begins_with("frozen:")) and app.focus')])
edit('scripts/world_action_card.gd',[
('var contract: bool = str(data.key).begins_with("contract:") or str(data.key).begins_with("alc:")',
 'var contract: bool = str(data.key).begins_with("contract:") or str(data.key).begins_with("alc:") or str(data.key).begins_with("frozen:")')])
edit('scripts/recon/mech_5.gd',[
('Слева, по пути к капсулам, «Переток»','Слева, перед станцией «Вектор», «Переток»'),
('Справа, за домиком «Кордон 01», «Термостат»','Справа, у ледника, «Термостат»'),
('Остался термостат за домиком.','Остался термостат у ледника.'),
('Выровняйте показания у капсул.','Выровняйте показания у станции.'),
('к термостату за домиком','к термостату у ледника'),
('к перетоку у капсул','к перетоку перед станцией')])
