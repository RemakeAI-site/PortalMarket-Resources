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
			if new_frozen: point.y = frozen_height(point.x,point.z)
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
		if not world.frozen_environment.safe_spawn(foot):
			foot = Vector3(0,0.68,9.34)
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
('\tportal_loading.hide()\n\tui.veil.color = Color("101b26")', '''\tportal_loading.hide()\n\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark('pm:frozen-travel-requested')")\n\tui.veil.color = Color("101b26")'''),
('\tawait reveal_portal()\n\tswitching = false\n\tsave_game()', '''\tawait reveal_portal()\n\tswitching = false\n\tif OS.has_feature("web") and int(dest)==5 and world and world.new_frozen:\n\t\tJavaScriptBridge.eval("performance.mark('pm:frozen-controls-ready')")\n\tsave_game()''')])
edit('scripts/context_targets.gd',[
('\t"alc": "АЛХИМИЯ",','\t"alc": "АЛХИМИЯ",\n\t"frozen": "ЛЕДОВАЯ ЭКСПЕДИЦИЯ",'),
('\tif kind == "alc": title = str(body.get_meta("alc_title","АЛХИМИЯ")).to_upper()','\tif kind == "alc": title = str(body.get_meta("alc_title","АЛХИМИЯ")).to_upper()\n\tif kind == "frozen": title = str(body.get_meta("frozen_title","ЛЕДОВАЯ ЭКСПЕДИЦИЯ")).to_upper()'),
('or str(data.key).begins_with("alc:")) and app.focus', 'or str(data.key).begins_with("alc:") or str(data.key).begins_with("frozen:")) and app.focus')])
edit('scripts/world_action_card.gd',[
('var contract: bool = str(data.key).begins_with("contract:") or str(data.key).begins_with("alc:")',
 'var contract: bool = str(data.key).begins_with("contract:") or str(data.key).begins_with("alc:") or str(data.key).begins_with("frozen:")')])
