"""Install narrow compatibility hooks for Amber ID9. Input remains immutable."""
from pathlib import Path
import os
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'source/PortalMarket'
TARGET=Path(os.environ.get('AMG_TARGET',ROOT/'build/PortalMarket'))
def src(name):return (BASE/name).read_text()
def sub(s,old,new,count=1):
 if s.count(old)!=count:raise ValueError((s.count(old),count,old))
 return s.replace(old,new)
def dest(name,s):
 p=TARGET/name
 t=p.with_suffix(p.suffix+'.amg.tmp')
 t.write_text(s);t.replace(p)
p='scripts/expedition_frontier.gd';s=src(p)
s=sub(s,'var amber_art: Script','var new_amber:=false\nvar amber_environment:Script\nvar amber_art: Script')
s=sub(s,'\t\telse:\n\t\t\tskin.build(a, scenery, rng)\n\t\t\tPERIMETER.mount(a, root, w, scenery)',"""		elif w==9 and ResourceLoader.exists("res://scripts/amg_terrain.gd") and ResourceLoader.exists("res://scripts/amg_world.gd"):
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
			PERIMETER.mount(a, root, w, scenery)""")
s=sub(s,'\t\tif amber_art:\n\t\t\tamber_pollen','\t\tif amber_art and not new_amber:\n\t\t\tamber_pollen')
s=sub(s,'if new_storm: point.y = storm_dry_y(point.x,point.z)','if new_amber: point.y=amber_dry_y(point.x,point.z)\n\t\tif new_storm: point.y = storm_dry_y(point.x,point.z)',count=2)
# The expanded loop has one added level of indentation.
s=sub(s,'\t\t\tif new_amber: point.y=amber_dry_y(point.x,point.z)\n\t\tif new_storm:', '\t\t\tif new_amber: point.y=amber_dry_y(point.x,point.z)\n\t\t\tif new_storm:')
s=sub(s,'func storm_dry_y(', '''func amber_dry_y(x:float,z:float)->float:
	return float(amber_environment.dry_height(x,z)) if new_amber else 0.

func storm_dry_y(''')
s=sub(s,'func make_station(i: int, p: Vector3) -> void :\n','func make_station(i: int, p: Vector3) -> void :\n\tif new_amber:p.y=amber_dry_y(p.x,p.z)\n')
s=sub(s,'\tvar sign: Node3D = a.group(root, Vector3(2.22, 0, 9.3))','\tvar sign: Node3D = a.group(root, Vector3(2.22, amber_dry_y(2.22,9.3), 9.3))')
s=sub(s,'if new_storm: frame.position.y = storm_dry_y(0,11.55)','if new_storm: frame.position.y = storm_dry_y(0,11.55)\n\tif new_amber: frame.position.y = amber_dry_y(0,11.55)')
s=sub(s,'\tif not new_copper and not new_sunken and not new_storm:\n\t\ta.label(frame','\tif new_amber:amber_environment.portal(a,frame,int(g.settings.quality))\n\tif not new_copper and not new_sunken and not new_storm and not new_amber:\n\t\ta.label(frame')
s=sub(s,'func make_vault() -> void :\n','func make_vault() -> void :\n\tif new_amber:amber_environment.gate_frame(a,root,int(g.settings.quality))\n')
s=sub(s,'if new_storm: vault.position.y = storm_dry_y(VAULT.x,VAULT.z)','if new_storm: vault.position.y = storm_dry_y(VAULT.x,VAULT.z)\n\tif new_amber:vault.position.y=amber_dry_y(VAULT.x,VAULT.z)')
s=sub(s,'\tif new_copper or new_storm:\n\t\treward_name.visibility_range_end','\tif new_copper or new_storm or new_amber:\n\t\treward_name.visibility_range_end')
s=sub(s,'\tif new_storm:\n\t\ta.solid(gate_block,Vector3(0,0,0),Vector3(width,22.,.28),"exp_barrier")','\tif new_storm or new_amber:\n\t\ta.solid(gate_block,Vector3(0,0,0),Vector3(width,22.,.28),"exp_barrier")')
s=sub(s,'\telif w == 9:\n\t\tfor i in range(-13, 14):','\telif w==9 and new_amber:\n\t\tamber_environment.gate_shutters(a,gate_block,int(g.settings.quality))\n\telif w == 9:\n\t\tfor i in range(-13, 14):')
s=sub(s,'\tvar sign: Node3D = a.group(root, Vector3(2.22, amber_dry_y(2.22,9.3), 9.3))\n','\tvar sign:Node3D=a.group(root,Vector3(2.22,amber_dry_y(2.22,9.3),9.3))\n\tif new_amber:\n\t\tguide_sign=amber_environment.guide(a,sign)\n\t\ta.solid(sign,Vector3(0,1.3,0),Vector3(1.39,.78,.28),"exp_info",true)\n\t\treturn\n')
s=sub(s,'\telif w == 9:\n\t\ta.part(station','\telif w==9 and new_amber:\n\t\tcores.append(amber_environment.generic_station(a,station,i,int(g.settings.quality)))\n\telif w == 9:\n\t\ta.part(station')
s=sub(s,'\t\tif new_storm: cores[i].material_override','\t\tif new_amber:cores[i].material_override=a.mat("+d3bc68" if complete else "bc9858")\n\t\telif new_storm: cores[i].material_override')
s=sub(s,'\t\t\telif amber_art: amber_art.pedestal(a, stand)','\t\t\telif new_amber:amber_environment.pedestal(a,stand,int(g.settings.quality))\n\t\t\telif amber_art: amber_art.pedestal(a, stand)')
dest(p,s)

p='scripts/world_perimeter.gd';s=src(p)
s=sub(s,'static func outline(world: int) -> PackedVector2Array:', '''const AMBER_OUTLINE=[[-7,13],[6,13],[14,11],[23,7],[24,1],[21,-4],[20,-7],[18.5,-11],[20,-15],[23,-22],[20,-29],[14,-31],[6,-29],[1,-25],[-6,-26],[-14,-28],[-22,-24],[-24,-17],[-21,-11],[-21.5,-7],[-22.5,-4],[-23,-2],[-24,5],[-19,10]]

static func outline(world: int) -> PackedVector2Array:''')
s=sub(s,'\tif world == 7 and ResourceLoader.exists("res://scripts/sun_terrain.gd"): polygon=SUNKEN_OUTLINE','\tif world == 7 and ResourceLoader.exists("res://scripts/sun_terrain.gd"): polygon=SUNKEN_OUTLINE\n\tif world==9 and ResourceLoader.exists("res://scripts/amg_terrain.gd"):polygon=AMBER_OUTLINE')
s=sub(s,'22.0 if world==8 and collision_only','22.0 if world in [8,9] and collision_only')
dest(p,s)

p='scripts/main.gd';s=src(p)
s=sub(s,'var storm_camera_active := false\n','var storm_camera_active := false\nvar amber_activity:Node3D\nvar amber_camera_active:=false\n')
s=sub(s,'\tif key.begins_with("storm:") and is_instance_valid(storm_activity):','\tif key.begins_with("amber:") and is_instance_valid(amber_activity):\n\t\treturn amber_activity.prompt(key)\n\tif key.begins_with("storm:") and is_instance_valid(storm_activity):')
s=sub(s,'and not (id == 8 and world and world.new_storm)','and not (id==9 and world and world.new_amber) and not (id == 8 and world and world.new_storm)')
s=sub(s,'\tfor layer in RECON_LAYERS:\n\t\tvar file := "res://scripts/recon/recon_%s.gd" % layer\n\t\tif ResourceLoader.exists(file):','\tif id==9 and world and world.new_amber:\n\t\t_scene_script("res://scripts/amg_world.gd").apply(self,q)\n\t\treturn\n\tfor layer in RECON_LAYERS:\n\t\tvar file := "res://scripts/recon/recon_%s.gd" % layer\n\t\tif ResourceLoader.exists(file):')
s=sub(s,'\tif focus.begins_with("storm:") and playing and is_instance_valid(storm_activity):','\tif focus.begins_with("amber:") and playing and is_instance_valid(amber_activity):\n\t\tamber_activity.activate(focus)\n\t\treturn\n\tif focus.begins_with("storm:") and playing and is_instance_valid(storm_activity):')
s=sub(s,'\tif storm_camera_active and id!=8:','\tif amber_camera_active and id!=9:\n\t\tcam.far=83.0\n\t\tamber_camera_active=false\n\tif storm_camera_active and id!=8:')
s=sub(s,'\tstorm_activity = null\n','\tstorm_activity = null\n\tamber_activity = null\n')
s=sub(s,'\tif id==8 and world and world.new_storm:\n\t\tvar foot:Vector3=s.pos','''	if id==9 and world and world.new_amber:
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
		var foot:Vector3=s.pos''')
s=sub(s,'\t\tif id==8 and world and world.new_storm:\n\t\t\t_scene_script("res://scripts/stf_world.gd").adjust','\t\tif id==9 and world and world.new_amber:\n\t\t\t_scene_script("res://scripts/amg_world.gd").adjust(self,int(g.settings.quality))\n\t\t\treturn\n\t\tif id==8 and world and world.new_storm:\n\t\t\t_scene_script("res://scripts/stf_world.gd").adjust')
s=sub(s,'(int(dest) in [5,6,7,8] or int(s.world) in [5,6,7,8])','(int(dest) in [5,6,7,8,9] or int(s.world) in [5,6,7,8,9])')
s=sub(s,'\tvar storm_low_fetch:bool=OS.has_feature("web") and int(dest)==8 and frost_fast and portal_waiting','\tvar storm_low_fetch:bool=OS.has_feature("web") and int(dest) in [8,9] and frost_fast and portal_waiting')
s=sub(s,'\t\tif int(dest)==8 and ResourceLoader.exists("res://scripts/stf_atmosphere.gd"): s.rot.y=.087','\t\tif int(dest)==8 and ResourceLoader.exists("res://scripts/stf_atmosphere.gd"): s.rot.y=.087\n\t\tif int(dest)==9 and ResourceLoader.exists("res://scripts/amg_terrain.gd"):s.rot.y=.076')
for phase in ('travel-requested','pack-mounted','scene-built'):
 token=f'\tif OS.has_feature("web") and int(dest)==8: JavaScriptBridge.eval("performance.mark(\'pm:storm-{phase}\')")'
 if token in s:s=sub(s,token,token.replace('==8','==9').replace('storm','amber')+'\n'+token)
s=sub(s,'\tif OS.has_feature("web") and int(dest)==8:\n\t\t_report_storm_frame.call_deferred(portal_sequence)','\tif OS.has_feature("web") and int(dest)==9:\n\t\t_report_amber_frame.call_deferred(portal_sequence)\n\tif OS.has_feature("web") and int(dest)==8:\n\t\t_report_storm_frame.call_deferred(portal_sequence)')
s=sub(s,'func _report_storm_frame(seq:int) -> void:', '''func _report_amber_frame(seq:int)->void:
	await RenderingServer.frame_post_draw
	if seq==portal_sequence and active() and int(s.world)==9:
		JavaScriptBridge.eval("performance.mark('pm:amber-controls-ready')")

func _report_storm_frame(seq:int) -> void:''')
dest(p,s)

p='scripts/main_previous.gd';s=src(p)
s=sub(s,'\t\t\t\t\thandled=true\n\t\t\tif not handled:sound.play("step")','\t\t\t\t\thandled=true\n\t\t\telif int(s.world)==9 and is_instance_valid(level):\n\t\t\t\tvar garden_shoe:Variant=level.get_meta(&"amber_shoe",Callable())\n\t\t\t\tif garden_shoe is Callable and garden_shoe.is_valid():handled=bool(garden_shoe.call())\n\t\t\tif not handled:sound.play("step")')
dest(p,s)

p='scripts/ui.gd';s=src(p)
s=sub(s,'\tif page == "storm" and is_instance_valid(app.storm_activity): return true','\tif page in ["amber","amber_catalogue"] and is_instance_valid(app.amber_activity):return true\n\tif page == "storm" and is_instance_valid(app.storm_activity): return true')
s=sub(s,'func draw_page():\n\tif page=="storm"', '''func draw_page():
	if page=="amber" and is_instance_valid(app.amber_activity):
		app.amber_activity.draw_panel(self)
		return
	if page=="amber_catalogue" and is_instance_valid(app.amber_activity) and app.amber_activity.has_method("draw_catalogue"):
		app.amber_activity.draw_catalogue(self)
		return
	if page=="storm"''')
dest(p,s)

p='scripts/context_targets.gd';s=src(p)
s=sub(s,'\t"storm": "ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ",','\t"storm": "ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ",\n\t"amber": "СЕЛЕКЦИОННЫЙ САД",')
s=sub(s,'\tif kind == "storm": title = str(body.get_meta("storm_title","ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ")).to_upper()','\tif kind == "storm": title = str(body.get_meta("storm_title","ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ")).to_upper()\n\tif kind=="amber":title=str(body.get_meta("amber_title","СЕЛЕКЦИОННЫЙ САД")).to_upper()')
s=sub(s,'or str(data.key).begins_with("storm:")) and app.focus', 'or str(data.key).begins_with("storm:") or str(data.key).begins_with("amber:")) and app.focus')
dest(p,s)
p='scripts/world_action_card.gd';s=src(p)
s=sub(s,'or str(data.key).begins_with("storm:")','or str(data.key).begins_with("storm:") or str(data.key).begins_with("amber:")')
dest(p,s)

p='project.godot';s=src(p)
s=sub(s,'config/version="2.12.0"','config/version="2.13.0"')
dest(p,s)
