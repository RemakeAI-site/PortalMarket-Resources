from pathlib import Path
import sys
root = Path(__file__).resolve().parents[1]
src, dst = Path(sys.argv[1]), Path(sys.argv[2])
def write(path, text):
    temp=path.with_name('.'+path.name+'.cpr-tmp')
    temp.write_text(text)
    temp.replace(path)
def patch(name, changes):
    s=(src/'scripts'/name).read_text()
    for old,new in changes:
        assert s.count(old)==1, (name,old,s.count(old))
        s=s.replace(old,new)
    write(dst/'scripts'/name,s)
patch('expedition_frontier.gd',[
('\treward_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED','\treward_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED\n\tif new_copper:\n\t\treward_name.visibility_range_end=5.1\n\t\treward_name.visibility_range_end_margin=.30'),
('\tif new_frozen:\n\t\tvar rear: Label3D = a.label(sign,Vector3(0,1.39,-.126)','\tif new_frozen or new_copper:\n\t\tvar rear: Label3D = a.label(sign,Vector3(0,1.39,-.126)'),
('Vector3(1.16,.023,.011),"+7cc9e8")','Vector3(1.16,.023,.011),"+d29865" if new_copper else "+7cc9e8")'),
('var copper_art: Script\n','var copper_art: Script\nvar new_copper := false\nvar copper_environment: Script\n'),
('\t\t\telif copper_art: copper_art.pedestal(a, stand)','\t\t\telif new_copper: copper_environment.sample_bed(a,stand,str(d.k),str(id))\n\t\t\telif copper_art: copper_art.pedestal(a, stand)'),
('\t\t\ta.product(stand, Vector3(0, 0.33, 0), d.k, 2.12)','\t\t\tvar sample: Node3D = a.product(stand, Vector3(0, 0.33, 0), d.k, 2.12)\n\t\t\tif new_copper and sample.get_child_count() == 1:\n\t\t\t\tvar model := sample.get_child(0) as MeshInstance3D\n\t\t\t\tif model and model.mesh:\n\t\t\t\t\tvar bottom := (model.transform * model.mesh.get_aabb()).position.y\n\t\t\t\t\tsample.position.y = .236 - bottom * sample.scale.y'),

('\telif w == 9:\n\t\ta.part(station, "cap"','\telif new_copper:\n\t\tcores.append(copper_environment.station(a,station,i))\n\telif w == 9:\n\t\ta.part(station, "cap"'),
('\t\telse:\n\t\t\tskin.build(a, scenery, rng)', '''		elif w == 6 and ResourceLoader.exists("res://scripts/cpr_terrain.gd") and ResourceLoader.exists("res://scripts/cpr_world.gd"):
			copper_environment = load("res://scripts/cpr_world.gd")
			new_copper = copper_environment != null
			if new_copper:
				copper_environment.build(a,scenery,int(g.settings.quality))
				PERIMETER.mount(a,root,w,null,true)
			else:
				skin.build(a,scenery,rng)
				PERIMETER.mount(a,root,w,scenery)
		else:
			skin.build(a, scenery, rng)'''),
('func frozen_height(x: float,z: float) -> float:', '''func copper_height(x: float,z: float) -> float:
	return copper_environment.height(x,z) if new_copper else 0.0

func frozen_height(x: float,z: float) -> float:'''),
('\tif new_frozen: frozen_environment.portal(a,frame,int(g.settings.quality))','\tif new_frozen: frozen_environment.portal(a,frame,int(g.settings.quality))\n\tif new_copper: copper_environment.portal(a,frame,int(g.settings.quality))'),
('\ta.label(frame, Vector3(0,2.78,-.53 if new_frozen else -.13), Exp.RETURN_LABEL.to_upper(), 0.0056, "e1ffed", PI)','\tif not new_copper:\n\t\ta.label(frame, Vector3(0,2.78,-.53 if new_frozen else -.13), Exp.RETURN_LABEL.to_upper(), 0.0056, "e1ffed", PI)'),
('\ta.solid(gate_block, Vector3(0, 1.51, 0), Vector3(width, 3.0, 0.22), "exp_barrier")','\tif new_copper:\n\t\ta.solid(gate_block, Vector3(0, .18, 0), Vector3(width, 7.1, .28), "exp_barrier")\n\telse:\n\t\ta.solid(gate_block, Vector3(0, 1.51, 0), Vector3(width, 3.0, 0.22), "exp_barrier")'),
('\telif w == 6:\n\t\tfor i in range(-13, 14):','\telif w == 6:\n\t\tvar visual_end: float = 16.70 if new_copper else 26.65\n\t\tvar visual_size: float = visual_end + 26.65\n\t\tvar visual_center: float = (visual_end - 26.65) * .5\n\t\tfor i in range(-13, 9 if new_copper else 14):'),
('Vector3(0, 1.21, 0.029), Vector3(53.3,','Vector3(visual_center, 1.21, 0.029), Vector3(visual_size,'),
('Vector3(0, 0.37, 0.029), Vector3(53.3,','Vector3(visual_center, 0.37, 0.029), Vector3(visual_size,'),

('\t\tif new_frozen: point.y = frozen_height(point.x,point.z)','\t\tif new_frozen: point.y = frozen_height(point.x,point.z)\n\t\tif new_copper: point.y = copper_height(point.x,point.z)'),
('\t\t\t\tpoint.y = frozen_height(point.x,point.z)','\t\t\t\tpoint.y = frozen_height(point.x,point.z)\n\t\t\tif new_copper: point.y = copper_height(point.x,point.z)')
])
patch('world_perimeter.gd',[
('const COLOR_ACCENT =', 'const COPPER_OUTLINE := [[-7,13],[8,13],[16,10],[25,6],[25,0],[25,-7],[23,-17],[22.5,-21],[22,-25],[20,-29],[14,-32],[3,-31],[-6,-28],[-11,-22],[-16,-16],[-21,-12],[-25,-5],[-24,4],[-18,9]]\nconst COLOR_ACCENT ='),
('for p in OUTLINES[world]: pts.append(Vector2(p[0], p[1]))','var polygon: Array = COPPER_OUTLINE if world == 6 and ResourceLoader.exists("res://scripts/cpr_terrain.gd") else OUTLINES[world]\n\tfor p in polygon: pts.append(Vector2(p[0], p[1]))'),
('shape.size = Vector3(length + 0.65, 3.8, 0.98)','shape.size = Vector3(length + 0.65, 10.0 if world == 6 and collision_only else 3.8, 0.98)')
])
patch('main.gd',[
('var frozen_activity: Node3D','var frozen_activity: Node3D\nvar copper_activity: Node3D\nvar copper_camera_active := false'),
('\tif key.begins_with("frozen:")', '\tif key.begins_with("copper:") and is_instance_valid(copper_activity):\n\t\treturn copper_activity.prompt(key)\n\tif key.begins_with("frozen:")'),
('and not (id == 5 and world and world.new_frozen) and not (id == 1', 'and not (id == 6 and world and world.new_copper) and not (id == 5 and world and world.new_frozen) and not (id == 1'),
('\tfor layer in RECON_LAYERS:\n\t\tvar file := "res://scripts/recon/recon_%s.gd" % layer\n\t\tif ResourceLoader.exists(file):','\tif id == 6 and world and world.new_copper:\n\t\t_scene_script("res://scripts/cpr_world.gd").apply(self,q)\n\t\treturn\n\tfor layer in RECON_LAYERS:\n\t\tvar file := "res://scripts/recon/recon_%s.gd" % layer\n\t\tif ResourceLoader.exists(file):'),
('\tif focus.begins_with("frozen:")', '\tif focus.begins_with("copper:") and playing and is_instance_valid(copper_activity):\n\t\tcopper_activity.activate(focus)\n\t\treturn\n\tif focus.begins_with("frozen:")'),
('\tfrozen_activity = null\n','\tfrozen_activity = null\n\tcopper_activity = null\n'),
('\t_scene_script(PORTAL_SIGNATURES).current_world = id\n\tsuper.load_level()', '\tif copper_camera_active and id!=6:\n\t\tcam.far=83.0\n\t\tcopper_camera_active=false\n\t_scene_script(PORTAL_SIGNATURES).current_world = id\n\tsuper.load_level()'),
('\tif id == 1 and world and world.new_lumoria:\n\t\t_mount_reconstruction(1','''	if id==6 and world and world.new_copper:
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
	if id == 1 and world and world.new_lumoria:
		_mount_reconstruction(1'''),
('\t\t_scene_script(WORLD_ATMOSPHERE).apply(level, env, id, int(g.settings.quality))','\t\tif id==6 and world and world.new_copper:\n\t\t\t_scene_script("res://scripts/cpr_world.gd").adjust(self,int(g.settings.quality))\n\t\t\treturn\n\t\t_scene_script(WORLD_ATMOSPHERE).apply(level, env, id, int(g.settings.quality))'),
('var frost_fast: bool = OS.has_feature("web") and int(g.settings.quality)==0 and (int(dest)==5 or int(s.world)==5)','var frost_fast: bool = OS.has_feature("web") and int(g.settings.quality)==0 and (int(dest) in [5,6] or int(s.world) in [5,6])'),
('\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark(\'pm:frozen-travel-requested\')")','\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-travel-requested\')")\n\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark(\'pm:frozen-travel-requested\')")'),
('\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark(\'pm:frozen-pack-mounted\')")','\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-pack-mounted\')")\n\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark(\'pm:frozen-pack-mounted\')")'),
('\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark(\'pm:frozen-scene-built\')")','\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-scene-built\')")\n\tif OS.has_feature("web") and int(dest)==5: JavaScriptBridge.eval("performance.mark(\'pm:frozen-scene-built\')")'),
('\t\t_report_frozen_frame.call_deferred(portal_sequence)','\t\t_report_frozen_frame.call_deferred(portal_sequence)\n\tif OS.has_feature("web") and int(dest)==6:\n\t\t_report_copper_frame.call_deferred(portal_sequence)'),
('func _report_frozen_frame(seq: int) -> void:', 'func _report_copper_frame(seq: int) -> void:\n\tawait RenderingServer.frame_post_draw\n\tif seq == portal_sequence and active() and int(s.world)==6:\n\t\tJavaScriptBridge.eval("performance.mark(\'pm:copper-controls-ready\')")\n\nfunc _report_frozen_frame(seq: int) -> void:')

])
patch('recon_activity.gd',[
('\tvar label := Label3D.new()','\tif guide and world == 6 and app.world.new_copper:\n\t\tfor item_mesh in pedestal.get_children():\n\t\t\tif item_mesh is MeshInstance3D: item_mesh.hide()\n\t\tapp.world.copper_environment.journal(app.a,pedestal)\n\tvar label := Label3D.new()'),
('\tlabel.text = item.label','\tlabel.text = "СХЕМА ПРОМЫВКИ" if guide and world == 6 and app.world.new_copper else item.label')
])
patch('ui.gd',[
('func draw_page():\n','func draw_page():\n\tif page == "copper" and is_instance_valid(app.copper_activity):\n\t\tapp.copper_activity.draw_panel(self)\n\t\treturn\n')
])
patch('context_targets.gd',[
('"frozen": "ЛЕДОВАЯ ЭКСПЕДИЦИЯ",','"frozen": "ЛЕДОВАЯ ЭКСПЕДИЦИЯ",\n\t"copper": "МЕДНАЯ КУЗНЯ",'),
('var caption: = action','if kind == "copper": title = str(body.get_meta("copper_title","МЕДНАЯ КУЗНЯ")).to_upper()\n\tvar caption: = action'),
('or str(data.key).begins_with("frozen:")) and app.focus','or str(data.key).begins_with("frozen:") or str(data.key).begins_with("copper:")) and app.focus')
])
patch('world_action_card.gd',[
('or str(data.key).begins_with("frozen:")','or str(data.key).begins_with("frozen:") or str(data.key).begins_with("copper:")')
])
for path in (root/'root'/'scripts').glob('cpr_*.gd'):
    write(dst/'scripts'/path.name,path.read_text())
config=(src/'project.godot').read_text()
assert config.count('config/version="2.9.0"')==1
write(dst/'project.godot',config.replace('config/version="2.9.0"','config/version="2.10.0"'))
