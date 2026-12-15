"""Mount Sunken Harbor only when its own lazy world pack is present."""
from pathlib import Path
import sys
R=Path(__file__).resolve().parents[1]
old,new=Path(sys.argv[1]),Path(sys.argv[2])
def write(out:Path,content:str):
    tmp=out.with_name(out.name+'.sun-tmp')
    tmp.write_text(content)
    tmp.replace(out)
def patch(name, *edits):
    p=old/'scripts'/name
    code=p.read_text()
    for a,b in edits:
        assert code.count(a)==1,(name,a,code.count(a))
        code=code.replace(a,b)
    write(new/'scripts'/name,code)

patch('expedition_frontier.gd',
('\tif new_frozen or new_copper:\n\t\tvar rear: Label3D = a.label(sign,','\tif new_frozen or new_copper or new_sunken:\n\t\tvar rear: Label3D = a.label(sign,'),
('"+d29865" if new_copper else "+7cc9e8"','"+8bb8af" if new_sunken else ("+d29865" if new_copper else "+7cc9e8")'),
('var harbor_art: Script\n','var harbor_art: Script\nvar new_sunken := false\nvar sunken_environment: Script\nvar sunken_ocean: Node3D\nvar sunken_docks: Node3D\nvar sunken_docks_style: Script\nvar sunken_tide_poll := 0.0\n'),
('''		else:
			skin.build(a, scenery, rng)
			PERIMETER.mount(a, root, w, scenery)
		if astral_art:''','''		elif w == 7 and ResourceLoader.exists("res://scripts/sun_terrain.gd") and ResourceLoader.exists("res://scripts/sun_world.gd"):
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
		else:
			skin.build(a, scenery, rng)
			PERIMETER.mount(a, root, w, scenery)
		if astral_art:'''),
('func copper_height(x: float,z: float) -> float:', '''func sunken_height(x: float,z: float) -> float:
	return sunken_environment.height(x,z) if new_sunken else 0.0

func sunken_dry_y(x: float,z: float) -> float:
	return sunken_environment.dry_height(x,z) if new_sunken else 0.0

func copper_height(x: float,z: float) -> float:'''),
('if new_frozen: p.y = frozen_height(p.x,p.z)','if new_frozen: p.y = frozen_height(p.x,p.z)\n\tif new_sunken: p.y = sunken_dry_y(p.x,p.z)'),
('if new_frozen: frame.position.y = frozen_height(0,11.55)','if new_frozen: frame.position.y = frozen_height(0,11.55)\n\tif new_sunken: frame.position.y = sunken_height(0,11.55)'),
('if new_copper: copper_environment.portal(a,frame,int(g.settings.quality))','if new_copper: copper_environment.portal(a,frame,int(g.settings.quality))\n\tif new_sunken: sunken_environment.portal(a,frame,int(g.settings.quality))'),
('if not new_copper:\n\t\ta.label(frame,','if not new_copper and not new_sunken:\n\t\ta.label(frame,'),
('if new_frozen: vault.position.y = frozen_height(VAULT.x,VAULT.z)','if new_frozen: vault.position.y = frozen_height(VAULT.x,VAULT.z)\n\tif new_sunken: vault.position.y = sunken_height(VAULT.x,VAULT.z)'),
('if new_copper:\n\t\ta.solid(gate_block, Vector3(0, .18, 0)','if new_copper or new_sunken:\n\t\ta.solid(gate_block, Vector3(0, .18, 0)'),
('\n\t\tif new_copper: point.y = copper_height(point.x,point.z)','\n\t\tif new_copper: point.y = copper_height(point.x,point.z)\n\t\tif new_sunken: point.y = sunken_dry_y(point.x,point.z)'),
('\n\t\t\tif new_copper: point.y = copper_height(point.x,point.z)','\n\t\t\tif new_copper: point.y = copper_height(point.x,point.z)\n\t\t\tif new_sunken: point.y = sunken_dry_y(point.x,point.z)'),
('func update_harbor(t: float, dt: float) -> void :','''func update_harbor(t: float, dt: float) -> void :
	if new_sunken:
		if is_instance_valid(sunken_ocean) and sunken_ocean.has_method("update_clock"):
			sunken_ocean.update_clock(float(s.time),dt)
		sunken_tide_poll += maxf(0.0,dt)
		if sunken_tide_poll>=.10 and is_instance_valid(sunken_docks) and sunken_docks_style:
			sunken_tide_poll=fposmod(sunken_tide_poll,.10)
			sunken_docks_style.tide_pose(sunken_docks,sunken_environment.sea(float(s.time)))
		return'''),
('var p = Vector2(pos.x, pos.z)\n\tif w == 7 and fposmod','var p = Vector2(pos.x, pos.z)\n\tif new_sunken: return .82 if sunken_environment.sea(float(s.time)) - pos.y > .13 else 1.0\n\tif w == 7 and fposmod'))
patch('world_perimeter.gd',
('const COLOR_ACCENT =','const SUNKEN_OUTLINE := [[-10,13],[7,13],[8,10],[19,10],[22,7],[22.5,1],[23,-6],[22.5,-15],[22,-21],[22,-27],[19.2,-30],[8,-31],[-3,-31],[-7,-29],[-12,-25],[-18,-18],[-18,-11],[-22,-6],[-22,8],[-19,11]]\nconst COLOR_ACCENT ='),
('var polygon: Array = COPPER_OUTLINE if world == 6 and ResourceLoader.exists("res://scripts/cpr_terrain.gd") else OUTLINES[world]','''var polygon: Array = OUTLINES[world]
	if world == 6 and ResourceLoader.exists("res://scripts/cpr_terrain.gd"): polygon=COPPER_OUTLINE
	if world == 7 and ResourceLoader.exists("res://scripts/sun_terrain.gd"): polygon=SUNKEN_OUTLINE'''),
('10.0 if world == 6 and collision_only else 3.8','10.0 if world in [6,7] and collision_only else 3.8'))

patch('main.gd',
('var copper_camera_active := false','var copper_camera_active := false\nvar sunken_activity: Node3D\nvar sunken_camera_active := false'),
('\tif key.begins_with("copper:")','\tif key.begins_with("sunken:") and is_instance_valid(sunken_activity):\n\t\treturn sunken_activity.prompt(key)\n\tif key.begins_with("copper:")'),
('and not (id == 6 and world and world.new_copper) and not (id == 5','and not (id == 7 and world and world.new_sunken) and not (id == 6 and world and world.new_copper) and not (id == 5'),
('\t_scene_script("res://scripts/cpr_world.gd").apply(self,q)\n\t\treturn','\t_scene_script("res://scripts/cpr_world.gd").apply(self,q)\n\t\treturn\n\tif id == 7 and world and world.new_sunken:\n\t\t_scene_script("res://scripts/sun_world.gd").apply(self,q)\n\t\treturn'),
('\tif focus.begins_with("copper:")','\tif focus.begins_with("sunken:") and playing and is_instance_valid(sunken_activity):\n\t\tsunken_activity.activate(focus)\n\t\treturn\n\tif focus.begins_with("copper:")'),
('\tif copper_camera_active and id!=6:', '\tif sunken_camera_active and id!=7:\n\t\tcam.far=83.0\n\t\tsunken_camera_active=false\n\tif copper_camera_active and id!=6:'),
('\tcopper_activity = null','\tcopper_activity = null\n\tsunken_activity = null'),
('\t\t_mount_reconstruction(6,int(g.settings.quality))\n\t\treturn','''		_mount_reconstruction(6,int(g.settings.quality))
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
		return'''),
('\t\t_scene_script("res://scripts/cpr_world.gd").adjust(self,int(g.settings.quality))\n\t\t\treturn','\t\t_scene_script("res://scripts/cpr_world.gd").adjust(self,int(g.settings.quality))\n\t\t\treturn\n\t\tif id==7 and world and world.new_sunken:\n\t\t\t_scene_script("res://scripts/sun_world.gd").adjust(self,int(g.settings.quality))\n\t\t\treturn'),
('int(dest) in [5,6] or int(s.world) in [5,6]','int(dest) in [5,6,7] or int(s.world) in [5,6,7]'),
('\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-travel-requested\')")','\tif OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark(\'pm:sunken-travel-requested\')")\n\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-travel-requested\')")'),
('\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-pack-mounted\')")','\tif OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark(\'pm:sunken-pack-mounted\')")\n\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-pack-mounted\')")'),
('\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-scene-built\')")','\tif OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark(\'pm:sunken-scene-built\')")\n\tif OS.has_feature("web") and int(dest)==6: JavaScriptBridge.eval("performance.mark(\'pm:copper-scene-built\')")'),
('\t\t_report_copper_frame.call_deferred(portal_sequence)','\t\t_report_copper_frame.call_deferred(portal_sequence)\n\tif OS.has_feature("web") and int(dest)==7:\n\t\t_report_sunken_frame.call_deferred(portal_sequence)'),
('func _report_copper_frame(seq: int) -> void:', 'func _report_sunken_frame(seq: int) -> void:\n\tawait RenderingServer.frame_post_draw\n\tif seq == portal_sequence and active() and int(s.world)==7:\n\t\tJavaScriptBridge.eval("performance.mark(\'pm:sunken-controls-ready\')")\n\nfunc _report_copper_frame(seq: int) -> void:'))

patch('context_targets.gd',
('"copper": "МЕДНАЯ КУЗНЯ",','"copper": "МЕДНАЯ КУЗНЯ",\n\t"sunken": "МОРСКОЙ ПРОМЫСЕЛ",'),
('var caption: = action','if kind == "sunken": title = str(body.get_meta("sunken_title","МОРСКОЙ ПРОМЫСЕЛ")).to_upper()\n\tvar caption: = action'),
('or str(data.key).begins_with("copper:")) and app.focus','or str(data.key).begins_with("copper:") or str(data.key).begins_with("sunken:")) and app.focus'))

patch('world_action_card.gd',
('or str(data.key).begins_with("copper:")','or str(data.key).begins_with("copper:") or str(data.key).begins_with("sunken:")'))
patch('art.gd',
('\t\t\t\texpedition_finds.put(b, int(it.origin) * 10 + int(k.get_slice("_", 1)))','\t\t\t\tvar sku: int = int(it.origin) * 10 + int(k.get_slice("_", 1))\n\t\t\t\t# Sunken fish need their own range; x7_10 must not alias the Storm loot.\n\t\t\t\tif int(it.origin)==7 and str(k).begins_with("hf_"):\n\t\t\t\t\tsku = 700 + clampi(int(str(k).get_slice("_",1)),1,39)\n\t\t\t\texpedition_finds.put(b,sku)'))
patch('ui.gd',
('func live_shop_page() -> bool:\n','func live_shop_page() -> bool:\n\tif page == "sunken" and is_instance_valid(app.sunken_activity): return true\n'),
('func draw_page():\n','func draw_page():\n\tif page == "sunken" and is_instance_valid(app.sunken_activity):\n\t\tapp.sunken_activity.draw_panel(self)\n\t\treturn\n\tif page == "sunken_journal" and is_instance_valid(app.sunken_activity) and app.sunken_activity.has_method("draw_journal"):\n\t\tapp.sunken_activity.draw_journal(self)\n\t\treturn\n'))
patch('recon/mech_7.gd',
('За старой таможней, у руин гостиного двора, сверьте замеры на карте.','Перед входом в старую таможню слева от центральной дороги сверьте замеры на карте.'),
('2/2 · карта за таможней','2/2 · карта у таможни'))

for p in (R/'root/scripts').glob('sun_*.gd'):
    write(new/'scripts'/p.name,p.read_text())
original=(old/'project.godot').read_text()
assert original.count('config/version="2.10.0"')==1
write(new/'project.godot',original.replace('config/version="2.10.0"','config/version="2.11.0"'))
