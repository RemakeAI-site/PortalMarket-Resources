"""Generate ID 8-only glue from the frozen 2.11 editor; never edit a hardlink in place."""
from pathlib import Path
import os
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'source/PortalMarket'
TARGET=Path(os.environ.get('STF_TARGET',ROOT/'build/PortalMarket'))
def load(p): return (BASE/p).read_text()
def change(txt,old,new):
    assert txt.count(old)==1,(old[:90],txt.count(old))
    return txt.replace(old,new,1)
def put(p,t):
    f=TARGET/p
    tmp=f.with_suffix(f.suffix+'.stf-temp')
    tmp.write_text(t)
    tmp.replace(f)

p='scripts/expedition_frontier.gd'; s=load(p)
s=change(s,'var storm_art: Script','var new_storm := false\nvar storm_environment: Script\nvar storm_art: Script')
s=change(s,'\t\telse:\n\t\t\tskin.build(a, scenery, rng)\n\t\t\tPERIMETER.mount(a, root, w, scenery)',"""		elif w == 8 and ResourceLoader.exists("res://scripts/stf_terrain.gd") and ResourceLoader.exists("res://scripts/stf_world.gd"):
			storm_environment = load("res://scripts/stf_world.gd")
			new_storm = storm_environment != null
			if new_storm:
				storm_environment.build(a,scenery,int(g.settings.quality))
				PERIMETER.mount(a,root,w,null,true)
			else:
				skin.build(a,scenery,rng)
				PERIMETER.mount(a,root,w,scenery)
		else:
			skin.build(a, scenery, rng)
			PERIMETER.mount(a, root, w, scenery)""")
s=change(s,'\t\tif storm_art:\n\t\t\tstorm_rain','\t\tif storm_art and not new_storm:\n\t\t\tstorm_rain')
s=change(s,'\t\tvar id = "%d_%d" % [w, i]', '\t\tif new_storm: point.y = storm_dry_y(point.x,point.z)\n\t\tvar id = "%d_%d" % [w, i]')
s=change(s,'\t\t\tdeposits[id] = {"k": cfg.resources', '\t\t\tif new_storm: point.y = storm_dry_y(point.x,point.z)\n\t\t\tdeposits[id] = {"k": cfg.resources')
s=change(s,'func sunken_height(','''func storm_dry_y(x:float,z:float) -> float:
	return storm_environment.dry_height(x,z) if new_storm else 0.

func sunken_height(''')
s=change(s,'\telif new_copper:\n\t\tcores.append(copper_environment.station(a,station,i))','\telif new_storm:\n\t\tcores.append(storm_environment.generic_station(a,station,i,int(g.settings.quality)))\n\telif new_copper:\n\t\tcores.append(copper_environment.station(a,station,i))')
s=change(s,'\t\tcores[i].material_override = a.mat("+" + tint if complete else tint)','\t\tif new_storm: cores[i].material_override = a.mat("+95ceb8" if complete else "718fa0")\n\t\telse: cores[i].material_override = a.mat("+" + tint if complete else tint)')
s=change(s,'func make_station(i: int, p: Vector3) -> void :\n', 'func make_station(i: int, p: Vector3) -> void :\n\tif new_storm: p.y = storm_dry_y(p.x,p.z)\n')
s=change(s,'if new_sunken: frame.position.y = sunken_height(0,11.55)','if new_sunken: frame.position.y = sunken_height(0,11.55)\n\tif new_storm: frame.position.y = storm_dry_y(0,11.55)')
s=change(s,'\tif not new_copper and not new_sunken:\n\t\ta.label(frame','\tif new_storm: storm_environment.portal(a,frame,int(g.settings.quality))\n\tif not new_copper and not new_sunken and not new_storm:\n\t\ta.label(frame')
s=change(s,'func make_vault() -> void :\n','func make_vault() -> void :\n\tif new_storm: storm_environment.gate_frame(a,root,int(g.settings.quality))\n')
s=change(s,'\telif w == 8:\n\t\tfor i in range(-12, 13):','\telif w == 8 and new_storm:\n\t\tstorm_environment.gate_shutters(a,gate_block,int(g.settings.quality))\n\telif w == 8:\n\t\tfor i in range(-12, 13):')
s=change(s,'\tif new_sunken: vault.position.y = sunken_height(VAULT.x,VAULT.z)','\tif new_sunken: vault.position.y = sunken_height(VAULT.x,VAULT.z)\n\tif new_storm: vault.position.y = storm_dry_y(VAULT.x,VAULT.z)')
s=change(s,'\tif new_copper:\n\t\treward_name.visibility_range_end=5.1', '\tif new_copper or new_storm:\n\t\treward_name.visibility_range_end=5.1')
s=change(s,'\tif new_copper or new_sunken:\n\t\ta.solid(gate_block','\tif new_storm:\n\t\ta.solid(gate_block,Vector3(0,0,0),Vector3(width,22.,.28),"exp_barrier")\n\telif new_copper or new_sunken:\n\t\ta.solid(gate_block')
s=change(s,'func storm_spawn(position: Vector3) -> Vector3:\n','func storm_spawn(position: Vector3) -> Vector3:\n\tif new_storm: return position\n')
s=change(s,'\tif not storm_art: return null','\tif not storm_art or new_storm: return null')
put(p,s)

p='scripts/main.gd';s=load(p)
s=change(s,'var sunken_camera_active := false\n','var sunken_camera_active := false\nvar storm_activity: Node3D\nvar storm_camera_active := false\n')
s=change(s,'\tif key.begins_with("sunken:") and is_instance_valid(sunken_activity):','\tif key.begins_with("storm:") and is_instance_valid(storm_activity):\n\t\treturn storm_activity.prompt(key)\n\tif key.begins_with("sunken:") and is_instance_valid(sunken_activity):')
s=change(s,'and not (id == 7 and world and world.new_sunken) and not (id == 6','and not (id == 8 and world and world.new_storm) and not (id == 7 and world and world.new_sunken) and not (id == 6')
s=change(s,'\tfor layer in RECON_LAYERS:\n\t\tvar file := "res://scripts/recon/recon_%s.gd" % layer\n\t\tif ResourceLoader.exists(file):',
'''	if id==8 and world and world.new_storm:
		_scene_script("res://scripts/stf_world.gd").apply(self,q)
		return
	for layer in RECON_LAYERS:
		var file := "res://scripts/recon/recon_%s.gd" % layer
		if ResourceLoader.exists(file):''')
s=change(s,'\tif focus.begins_with("sunken:") and playing and is_instance_valid(sunken_activity):','\tif focus.begins_with("storm:") and playing and is_instance_valid(storm_activity):\n\t\tstorm_activity.activate(focus)\n\t\treturn\n\tif focus.begins_with("sunken:") and playing and is_instance_valid(sunken_activity):')
s=change(s,'\tif sunken_camera_active and id!=7:','\tif storm_camera_active and id!=8:\n\t\tcam.far=83.0\n\t\tstorm_camera_active=false\n\tif sunken_camera_active and id!=7:')
s=change(s,'\tsunken_activity = null\n','\tsunken_activity = null\n\tstorm_activity = null\n')
s=change(s,'\tif id==7 and world and world.new_sunken:\n\t\tvar foot: Vector3 = s.pos','''	if id==8 and world and world.new_storm:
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
		var foot: Vector3 = s.pos''')
s=change(s,'\t\tif id==7 and world and world.new_sunken:\n\t\t\t_scene_script("res://scripts/sun_world.gd").adjust','\t\tif id==8 and world and world.new_storm:\n\t\t\t_scene_script("res://scripts/stf_world.gd").adjust(self,int(g.settings.quality))\n\t\t\treturn\n\t\tif id==7 and world and world.new_sunken:\n\t\t\t_scene_script("res://scripts/sun_world.gd").adjust')
s=change(s,'(int(dest) in [5,6,7] or int(s.world) in [5,6,7])','(int(dest) in [5,6,7,8] or int(s.world) in [5,6,7,8])')
s=change(s,'\tvar success: bool = await web_packs.ensure(dest)\n\tportal_waiting = false','''	var storm_low_fetch:bool=OS.has_feature("web") and int(dest)==8 and frost_fast and portal_waiting
	var old_3d_disabled:bool=get_viewport().disable_3d
	# Q0 already uses an opaque 2D portal veil. Do not waste the mobile/
	# software renderer on an invisible shop while Terrain 8 downloads.
	if storm_low_fetch:get_viewport().disable_3d=true
	var success: bool = await web_packs.ensure(dest)
	if storm_low_fetch and not success:get_viewport().disable_3d=old_3d_disabled
	portal_waiting = false''')
s=change(s,'\tload_level()\n\tif OS.has_feature("web") and int(dest)==7:', '\tload_level()\n\tif storm_low_fetch:get_viewport().disable_3d=old_3d_disabled\n\tif OS.has_feature("web") and int(dest)==7:')
for phase in ('travel-requested','pack-mounted','scene-built','controls-ready'):
    token=f'\tif OS.has_feature("web") and int(dest)==7: JavaScriptBridge.eval("performance.mark(\'pm:sunken-{phase}\')")'
    if token in s:s=change(s,token,token.replace('==7','==8').replace('sunken','storm')+'\n'+token)
s=change(s,'\tif OS.has_feature("web") and int(dest)==7:\n\t\t_report_sunken_frame.call_deferred(portal_sequence)','\tif OS.has_feature("web") and int(dest)==8:\n\t\t_report_storm_frame.call_deferred(portal_sequence)\n\tif OS.has_feature("web") and int(dest)==7:\n\t\t_report_sunken_frame.call_deferred(portal_sequence)')
s=change(s,'func _report_sunken_frame(seq: int) -> void:', '''func _report_storm_frame(seq:int) -> void:
	await RenderingServer.frame_post_draw
	if seq==portal_sequence and active() and int(s.world)==8:
		JavaScriptBridge.eval("performance.mark('pm:storm-controls-ready')")

func _report_sunken_frame(seq: int) -> void:''')
s=change(s,'\t\ts.rot = Vector2(0,.035 if int(dest)==5 and ResourceLoader.exists("res://scripts/frozen_world.gd") else -.116)','\t\ts.rot = Vector2(0,.035 if int(dest)==5 and ResourceLoader.exists("res://scripts/frozen_world.gd") else -.116)\n\t\tif int(dest)==8 and ResourceLoader.exists("res://scripts/stf_atmosphere.gd"): s.rot.y=.087')
put(p,s)

p='scripts/main_previous.gd';s=load(p)
s=change(s,'\t\t\tsound.play("step")', '''			var handled:=false
			if int(s.world)==8 and is_instance_valid(level):
				var shoe:Variant=level.get_meta(&"storm_shoe",Callable())
				if shoe is Callable and shoe.is_valid():
					shoe.call()
					handled=true
			if not handled:sound.play("step")''')
put(p,s)

p='scripts/world_perimeter.gd';s=load(p)
s=change(s,'10.0 if world in [6,7] and collision_only else 3.8','22.0 if world==8 and collision_only else (10.0 if world in [6,7] and collision_only else 3.8)')
put(p,s)

p='scripts/ui.gd';s=load(p)
s=change(s,'\tif page == "sunken" and is_instance_valid(app.sunken_activity): return true','\tif page == "storm" and is_instance_valid(app.storm_activity): return true\n\tif page == "sunken" and is_instance_valid(app.sunken_activity): return true')
s=change(s,'func draw_page():\n\tif page == "sunken"', '''func draw_page():
	if page=="storm" and is_instance_valid(app.storm_activity):
		app.storm_activity.draw_panel(self)
		return
	if page=="storm_field_guide" and is_instance_valid(app.storm_activity) and app.storm_activity.has_method("draw_guide"):
		app.storm_activity.draw_guide(self)
		return
	if page == "sunken"''')
put(p,s)

p='scripts/premium_device.gd';s=load(p)
s=change(s,'\t_button(credits, u, false, small)\n','''	_button(credits, u, false, small)
	if ui.app.playing and ui.s and int(ui.s.world)==8 and ui.app.world and ui.app.world.new_storm:
		_storm_effects(ui,u,small)

static func _storm_effects(ui,u:float,small:bool)->void:
	var area:=VBoxContainer.new()
	area.name="StormOnlyEffectOptions"
	ui.list.add_child(area)
	area.add_theme_constant_override("separation",roundi(6*u))
	var title:Label=ui.txt(area,"Вспышки и частицы грозы",roundi(16*u),IVORY)
	title.name="StormEffectsTitle"
	var row:=HBoxContainer.new()
	area.add_child(row)
	row.add_theme_constant_override("separation",roundi(4*u))
	var soft_default:=0 if ui.app._held_quiet else 1
	var choose:=func(value:int):
		for child:Button in row.get_children():
			_button(child,u,child.get_index()==value,true)
	for i:int in 3:
		var action:=func():
			ui.g.settings["stf_effects"]=i
			ui.app.apply_settings()
			Save.write("options",ui.g.settings)
			choose.call(i)
		var b:Button=ui.button(row,["Без вспышек","Мягко","Полные"][i],action)
		b.name="StormEffect%d"%i
		b.custom_minimum_size.y=roundf(51*u)
	choose.call(clampi(int(ui.g.settings.get("stf_effects",soft_default)),0,2))
	if ui.app._held_quiet:
		ui.txt(area,"Полные эффекты приглушены системной настройкой движения.",roundi(13*u),CYAN,true)
''')
put(p,s)

p='scripts/world_action_card.gd';s=load(p)
s=change(s,' or str(data.key).begins_with("sunken:")',' or str(data.key).begins_with("sunken:") or str(data.key).begins_with("storm:")')
put(p,s)

p='scripts/context_targets.gd';s=load(p)
s=change(s,'\t"sunken": "МОРСКОЙ ПРОМЫСЕЛ",','\t"sunken": "МОРСКОЙ ПРОМЫСЕЛ",\n\t"storm": "ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ",')
s=change(s,'\tif kind == "sunken": title = str(body.get_meta("sunken_title","МОРСКОЙ ПРОМЫСЕЛ")).to_upper()','\tif kind == "sunken": title = str(body.get_meta("sunken_title","МОРСКОЙ ПРОМЫСЕЛ")).to_upper()\n\tif kind == "storm": title = str(body.get_meta("storm_title","ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ")).to_upper()')
s=change(s,' or str(data.key).begins_with("sunken:")) and app.focus', ' or str(data.key).begins_with("sunken:") or str(data.key).begins_with("storm:")) and app.focus')
put(p,s)
s=load('project.godot')
put('project.godot',change(s,'config/version="2.11.0"','config/version="2.12.0"'))
print('Storm 2.12 ID8 shell integrated; fallback preserved until exact terrain present.')
