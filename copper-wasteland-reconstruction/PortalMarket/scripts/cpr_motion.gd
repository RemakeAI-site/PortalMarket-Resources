extends Node3D
## ID 6. All mutable state is owned by the current expedition. Existing rail,
## interiors and forge animation clocks remain authoritative. A single sensor
## tick follows their motion and gates local audio; only the two new actuators
## update between ticks. No global bus, callbacks, saved state or reward logic.
const SOUND := preload("res://scripts/cpr_audio.gd")
const PRESS := "res://scripts/cpr_motion_press.res"
const DRIVE := "res://scripts/cpr_motion.gdshader"
const HERE := "CopperMotion"
const PUMP := Vector3(-13.028,.913,-6.54)
const HATCH := Vector3(0.,1.29,11.55)
const VALVES := ["inlet","bypass","receiver"]
const STATIC_FINISH := """
shader_type spatial;
render_mode cull_back;
void fragment(){
	vec3 c=COLOR.rgb;
	if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
	ALBEDO=c; ROUGHNESS=.86; METALLIC=0.; SPECULAR=.22;
	EMISSION=c*UV.x;
}
"""
const VENT := """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float age = 1.;
varying float veil;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	float t=clamp((age-d.r*.236)*1.32,0.,1.);
	veil=sin(t*3.14159265)*.257;
	vec3 pos=MODEL_MATRIX[3].xyz+vec3((.06+d.g*.09)*t+.26*t*t,.60*t+.091*d.b*t,(d.a-.5)*.31*t);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(pos,1.));
	VERTEX.xy*=.076+.38*t;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float rim=max(0.,1.-dot(p,p));
	ALPHA=veil*rim*rim;
	ALBEDO=vec3(.86,.837,.72);
}
"""
var _app:Node
var _zone:Node3D
var _wash:Node
var _game:Node
var _sound:Node3D
var _door:Node3D
var _motor:MeshInstance3D
var _clamps:MeshInstance3D
var _burst:MultiMeshInstance3D
var _bank:Dictionary={}
var _counts:Dictionary={}
var _casts:Dictionary={}
var _finish:ShaderMaterial
var _plain:ShaderMaterial
var _steel:ShaderMaterial
var _cloud:ShaderMaterial
var _contact:MultiMeshInstance3D
var _level:Node
var _grade:=1
var _local_step:=0.
var _poll:=0.
var _dirty:=false
var _quiet:=false
var _near_motor:=false
var _detent:=Vector2i.ZERO
var _run_left:=0.
var _speed:=0.
var _angle:=0.
var _height:=0.
var _goal:=0.
var _dock:=0.
var _demand:=0.
var _vent_age:=1.
var _opened:=false
var _phase:="idle"
var _pressure:=false
var _progress:=0.

static func apply(app,q:int)->void:
	if not is_instance_valid(app.level) or int(app.s.world)!=6:return
	var zone:=app.level.find_child("CopperWasteland210",true,false) as Node3D
	if not zone:return
	if zone.has_node(HERE):
		quality(app,zone,q)
		return
	var start:=Time.get_ticks_usec()
	var motion:=new()
	motion.name=HERE
	zone.add_child(motion)
	motion._mount(app,zone,clampi(q,0,2))
	motion.set_meta(&"install_usec",Time.get_ticks_usec()-start)

static func quality(_app_ref,world:Node3D,q:int)->void:
	var unit:=world.get_node_or_null(HERE) if world else null
	if unit:unit._tier(clampi(q,0,2))

func _mount(app,zone:Node3D,q:int)->void:
	_app=app
	_level=app.level
	_zone=zone
	_grade=q
	_quiet=bool(_app._held_quiet)
	_wash=app.recon_activity
	_opened=bool(app.world.progress.get("opened",false))
	_door=app.world.return_portal.get_node_or_null("CopperTransferBulkhead")
	_sound=SOUND.new()
	_sound.name="CopperAcoustics"
	add_child(_sound)
	_sound.install(app,zone)
	if is_instance_valid(_wash):
		_wash.action_feedback.connect(_valve)
		_detent=_reading()
		_height=_tank(_detent)
		_goal=_height
	# C10 is created later in the same mount transaction.
	call_deferred("_bind")
	if ResourceLoader.exists(PRESS):
		var kit:=load(PRESS) as Resource
		_bank=kit.get_meta("models",{})
		_counts=kit.get_meta("counts",{})
	if not _bank.is_empty():
		_prepare_casts()
		_equipment()
		app.world.root.child_order_changed.connect(_mark)
		_sync_cradles()
	_tier(q)

func _bind()->void:
	if not is_inside_tree() or not is_instance_valid(_app) or _app.level!=_level:return
	_game=_app.copper_activity
	if not is_instance_valid(_game):return
	if _game.has_signal("stage_changed") and not _game.is_connected("stage_changed",_stage):
		_game.connect("stage_changed",_stage)
	_phase=str(_game.get_meta(&"phase","idle"))
	_sound.stage(_phase,int(_game.get_meta(&"form",0)),true)
	_poll=0.

func _shader(code:String)->ShaderMaterial:
	var shader:=Shader.new()
	shader.code=code
	var paint:=ShaderMaterial.new()
	paint.shader=shader
	return paint

func _piece(parent:Node3D,key:String,mesh:Mesh,finish:ShaderMaterial)->MeshInstance3D:
	var unit:=MeshInstance3D.new()
	unit.name=key
	unit.mesh=mesh
	unit.material_override=finish
	unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(unit)
	return unit

# Only exact static subgroups produced by cpr_world/cpr_portal are eligible.
# Refuse unknown revisions. Do not traverse a product, core, label or ray body.
func _replace(group:Node3D,key:String,paint:ShaderMaterial)->void:
	if not group or not _bank.has(key) or group.has_node("CopperCasting"):return
	var old:Array[GeometryInstance3D]=[]
	for item in group.get_children():
		if item is MeshInstance3D or item is MultiMeshInstance3D:
			if item.get_script()!=null or item.get_child_count()>0:return
			old.append(item)
	if old.size()!=int(_counts.get(key,-1)):return
	var cast:=_piece(group,"CopperCasting",_bank[key],paint)
	if key.begins_with("Door") or key.begins_with("Node") or key.begins_with("Plate"):
		cast.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for item in old:item.free()
	_casts[key]=int(_casts.get(key,0))+1

func _prepare_casts()->void:
	_plain=_shader(STATIC_FINISH)
	_plain.resource_name="Copper / original enamels"
	_finish=_zone.get_meta(&"cpr_press_finish",_plain) as ShaderMaterial
	if not _finish:_finish=_plain
	for i in 3:
		var frame:=_app.level.find_child("BlastGateDisconnect%d"%i,true,false) as Node3D
		_replace(frame,"Node%d"%i,_finish)
	if _door:_replace(_door,"Door%d"%mini(_grade,1),_finish)
	var journal:=_app.level.find_child("CopperWashBook",true,false) as Node3D
	_replace(journal,"LogBook",_plain)
	for node in _zone.get_children():
		if not node is Node3D or not str(node.name).begins_with("@Node3D@"):continue
		var p:Vector3=node.position
		if absf(p.x+4.55)<.02 or absf(p.x+2.53)<.02:_replace(node,"Plate_e69b59",_plain)
		elif absf(p.x-3.38)<.02:_replace(node,"Plate_8dc3af",_plain)
		elif absf(p.x-3.63)<.02:_replace(node,"Plate_eaa76e",_plain)

func _mark()->void:_dirty=true

func _sync_cradles()->void:
	_dirty=false
	if not _contact:
		# A single silhouette draw, not the screws, coloured chips and labels
		# again for each sample in every shadow pass.
		var stamp:=BoxMesh.new()
		stamp.size=Vector3(.686,.213,.59)
		var stock:=MultiMesh.new()
		stock.transform_format=MultiMesh.TRANSFORM_3D
		stock.mesh=stamp
		stock.instance_count=_app.world.deposits.size()
		_contact=MultiMeshInstance3D.new()
		_contact.name="SocketContact"
		_contact.multimesh=stock
		_contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(_contact)
	var visible_count:=0
	for key:String in _app.world.deposits:
		var data:Dictionary=_app.world.deposits[key]
		var stand:=data.node as Node3D
		if not is_instance_valid(stand) or stand.is_queued_for_deletion() :continue
		var bed:=stand.get_node_or_null("CopperSampleCradle") as Node3D
		if not bed:continue
		var frame:=global_transform.affine_inverse()*bed.global_transform
		frame.origin.y+=.111
		_contact.multimesh.set_instance_transform(visible_count,frame)
		visible_count+=1
		if stand.has_meta(&"cpr_cast"):continue
		var part:=int(str(data.k).get_slice("_",1))
		var atlas:=int(key.begins_with("6_atlas"))
		_replace(bed,"Cradle%d%d"%[part,atlas],_finish)
		stand.set_meta(&"cpr_cast",true)
	_contact.multimesh.visible_instance_count=visible_count
	_contact.visible=_grade>0 and visible_count>0
	set_meta(&"press_runs",_casts.duplicate())

func _equipment()->void:
	_steel=ShaderMaterial.new()
	_steel.shader=load(DRIVE)
	_steel.resource_name="Copper / hydraulic clutch and crank"
	_steel.set_shader_parameter(&"fill",_height)
	if _zone.has_node("CopperIndustry/WestPump"):
		_motor=_piece(self,"WashPump",_bank.Piston,_steel)
		_motor.position=PUMP
		_motor.extra_cull_margin=.24
	if _door:
		_clamps=_piece(self,"DockLocks",_bank.DockCuffs,_steel)
		_clamps.position=to_local(_door.global_position)
		_clamps.extra_cull_margin=.6
	if _quiet:return
	_cloud=_shader(VENT)
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_custom_data=true
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(1.3,1.15)
	data.mesh=mesh
	data.instance_count=10
	for i in data.instance_count:
		data.set_instance_transform(i,Transform3D.IDENTITY)
		data.set_instance_custom_data(i,Color(float(i)*.10,sin(6.87*i),cos(4.4*i),fmod(.32*i,1.)))
	_burst=MultiMeshInstance3D.new()
	_burst.name="ShortPressureRelease"
	_burst.multimesh=data
	_burst.material_override=_cloud
	_burst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.custom_aabb=AABB(Vector3(-2.2,-.38,-.69),Vector3(4.4,1.72,1.38))
	_burst.visible=false
	add_child(_burst)

func _tier(q:int)->void:
	_grade=q
	_poll=0.
	if _contact:_contact.visible=q>0 and _contact.multimesh.visible_instance_count>0
	if _motor:
		_motor.visibility_range_end=[8.,13.,18.][q]
		_motor.visibility_range_end_margin=.68
	if _clamps:
		_clamps.visibility_range_end=[10.,16.,25.][q]
		_clamps.visibility_range_end_margin=.78
	if _burst:
		_burst.multimesh.visible_instance_count=[4,7,10][q]
		_burst.visibility_range_end=10.
	# Existing tiny shell highlights once cast 39 cascaded shadows near home.
	# Keep its structural ring and the cast hydraulic frame, not bolt shadows.
	if _door:
		var shell:=_door.get_parent().get_node_or_null("PortalRig")
		if shell:
			for child:GeometryInstance3D in shell.find_children("*","GeometryInstance3D",true,false):
				child.cast_shadow=1 if child.name==&"StructuralShell" and q>0 else 0
	# Behind walls, retire the unseen deep-room trims before the rooms.
	if q<2:
		var deck:=_zone.get_node_or_null("CopperInteriors")
		if deck:
			for node in deck.get_children():
				if not node is MeshInstance3D:continue
				var key:=str(node.name)
				var small:=key.ends_with("Details") or key.ends_with("Tools")
				var shell:bool=key in ["Forge","West","Dispatch","Power"]
				var far:=float(([7.5,10.] if small else ([13.,18.] if shell else [10.,14.]))[q])
				node.visibility_range_end=minf(node.visibility_range_end,far)
	# Quality is reversible: C05 restores its full range before this hook.
	# Do not alter the actual sky meshes, cameras, contract props or lights.

func _reading()->Vector2i:
	if not is_instance_valid(_wash):return Vector2i.ZERO
	return _wash.module._settings(_wash.state)

func _tank(value:Vector2i)->float:
	return clampf(.11+value.x*.065-(.115 if value.y==1 else 0.),.03,.93)

func _vent(p:Vector3,pair:=false)->void:
	if not _burst or _app.cam.global_position.distance_squared_to(p)>100.:return
	_burst.position=p
	for i in _burst.multimesh.instance_count:
		var shift:=1.36*(1. if i%2 else -1.) if pair else 0.
		_burst.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(shift,0,0)))
	_vent_age=0.
	_cloud.set_shader_parameter(&"age",0.)
	_burst.visible=true

func _valve(id:String,completed:bool)->void:
	if id not in VALVES:return
	var next:=_reading()
	var changed:=next!=_detent
	# A second receiver action is the payout, not another pressure cycle.
	if completed and _wash.rec.get("claimed",false):return
	_sound.valve(id,completed,changed)
	if changed:
		_detent=next
		_goal=_tank(next)
		_run_left=1.22+.035*next.x
		if id=="bypass" or next.x==0:_vent(Vector3(-10.49,.485,-6.19))
	elif id=="receiver" and completed:
		_vent(Vector3(13.55,1.55,-4.49))
	_poll=0.

func _stage(phase:String,form:int)->void:
	_phase=phase
	_sound.stage(phase,form)
	_poll=0.

func _sensor(dt:float)->void:
	var cam:=_app.cam as Camera3D
	var p:=cam.global_position
	if is_instance_valid(_game):
		_progress=float(_game.get_meta(&"progress",0.))
		_pressure=bool(_game.get_meta(&"pressure",false))
	if _wash:
		var now:=_reading()
		if now!=_detent:
			_detent=now
			_goal=_tank(now)
	_sound.sample(p,_phase,_progress,_pressure,dt)
	if not _app.active():return
	if not _opened and bool(_app.world.progress.get("opened",false)):
		_opened=true
		_sound.at("lock",Vector3(0.,1.,-9.6),.68)
		_vent(Vector3(0.,.58,-9.6),true)
	# No clocks for individual details. The portal reacts to an approach,
	# not every camera turn or inventory opening at the spawn point.
	if _clamps:
		var r:=p.distance_squared_to(HATCH)
		var asked:=r<3.34 or (r<23.5 and -cam.global_basis.z.dot((HATCH-p).normalized())>.61)
		var release:=r>29. or (r>7.3 and cam.is_position_behind(HATCH))
		if asked and _demand<.5:
			_demand=1.
			_sound.at("lock",HATCH,.97)
			_vent(Vector3(0.,1.88,11.19),true)
		elif release and _demand>.5:
			_demand=0.
			_sound.at("lock",HATCH,.79,-4.)
	_near_motor=p.distance_squared_to(PUMP)<[92.,218.,390.][_grade] and (p.distance_squared_to(PUMP)<14. or not cam.is_position_behind(PUMP))

func _advance(dt:float)->void:
	if not _steel:return
	if _run_left>0. or _speed>0. or not is_equal_approx(_goal,_height):
		_run_left=maxf(0.,_run_left-dt)
		var torque:=4.1+.54*_detent.x if _run_left>.21 else 0.
		_speed=move_toward(_speed,torque,dt*31.)
		var a:=_angle+dt*_speed*(.36 if _quiet else 1.)
		if floori(_angle/TAU)!=floori(a/TAU) and _near_motor:_sound.at("piston",PUMP,.94)
		_angle=fposmod(a,4.*TAU)
		_height=move_toward(_height,_goal,dt*.49)
		if _near_motor or (_speed==0. and _height==_goal):
			_steel.set_shader_parameter(&"tooth_phase",_angle)
			_steel.set_shader_parameter(&"fill",_height)
	if _dock!=_demand:
		_dock=move_toward(_dock,_demand,dt*1.42)
		_steel.set_shader_parameter(&"dock",smoothstep(.0,1.,_dock))
	if _burst and _burst.visible:
		_vent_age=minf(1.,_vent_age+dt*1.50)
		_cloud.set_shader_parameter(&"age",_vent_age)
		if _vent_age>=1.:_burst.visible=false

func _process(dt:float)->void:
	if not is_instance_valid(_app) or not is_instance_valid(_app.cam) or not is_visible_in_tree():return
	if not _app.s or int(_app.s.world)!=6 or _app.level!=_level:return
	if _dirty:_sync_cradles()
	_sound.footsteps()
	_poll-=dt
	if _poll<=0.:
		var cadence:=.134 if _grade==0 else .094
		_sensor(minf(.30,dt if dt>cadence else cadence))
		_poll=cadence
	if not _app.active():return
	if _run_left<=0. and _speed<=0. and _height==_goal and _dock==_demand and (not _burst or not _burst.visible):return
	_local_step+=dt
	if _local_step<(.034 if _grade==0 else .015):return
	_advance(minf(.122,_local_step))
	_local_step=0.
