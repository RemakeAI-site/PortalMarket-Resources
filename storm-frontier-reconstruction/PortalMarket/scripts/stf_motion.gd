extends Node3D
## Storm Frontier, expedition 8 only. The sky, material wetness, receivers
## and station have their own authoritative drivers. This is supplementary
## visual linkage, not another simulation or another progression clock.
const RIDGE:=preload("res://scripts/stf_audio.gd")
const BATCH:=preload("res://scripts/stf_motion_batch.gd")
const MODEL:="res://scripts/stf_motion_motors.res"
const SEED:="res://scripts/stf_motion_seeds.gdshader"
const CAP:=Vector3(8.435,3.728,-5.17)
const CENTER:=Vector3(0.,1.42,11.55)
const ANCHOR:=Vector3(-2.575,1.65,.6)
const GUIDE:=&"StormMotion"
var _app:Node
var _level:Node
var _audio:RIDGE
var _profile:=1
var _low_motion:=false
var _gusts:=1
var _wind:=.28
var _water:=0.

var _gate_sound_at:=0.
var _clock:=0.
var _balance:=0.
var _speed:=0.
var _turn:=0.
var _wheel_y:=-1.
var _door:=0.
var _approach:=false
var _gauge_wait:=0.
var _local_wait:=0.
var _wings:MultiMeshInstance3D
var _pulleys:MultiMeshInstance3D
var _cradle:MeshInstance3D
var _post:MeshInstance3D
var _spindle:MeshInstance3D
var _paint:StandardMaterial3D
var _seeds:MultiMeshInstance3D
var _blade:ShaderMaterial
var _gate:Node3D
var _rim:StandardMaterial3D
var _rim_initial:=.42
var _hour:=0.

static func apply(app,q:int)->void:
	if not is_instance_valid(app) or not is_instance_valid(app.level) or int(app.s.world)!=8:return
	var previous:Node=app.level.get_node_or_null(NodePath(GUIDE))
	if previous:
		previous.set_grade(q)
		return
	var world:=app.level.find_child("StormFrontier212",true,false) as Node3D
	if not world:return
	var ridge:=new()
	ridge.name=GUIDE
	app.level.add_child(ridge)
	ridge._mount(app,world,q)

static func quality(app,_root:Node3D,q:int)->void:
	if not is_instance_valid(app.level) or int(app.s.world)!=8:return
	var ridge:Node=app.level.get_node_or_null(NodePath(GUIDE))
	if ridge:ridge.set_grade(q)

func _mount(app,world:Node3D,q:int)->void:
	var began:=Time.get_ticks_usec()
	_app=app
	_level=app.level
	_gate=_level.find_child("StormEarthenGate",true,false) as Node3D
	_cradle=world.find_child("CargoCradle",true,false) as MeshInstance3D
	_low_motion=app._held_quiet
	set_meta(&"batch",BATCH.install(app.level,world))
	_audio=RIDGE.new()
	_audio.name="Ridgeline"
	add_child(_audio)
	_audio.install(app,q)
	_level.set_meta(&"storm_grid",Callable(self,"set_grid"))
	var sky:=_level.get_node_or_null("StormAtmosphere")
	if sky and "rain" in sky and "wind" in sky:weather(sky.wind,sky.rain)
	var kit:=load(MODEL) as Resource
	if kit and kit.has_meta(&"motors"):_gear(kit.get_meta(&"motors"))
	set_grade(q)
	set_meta(&"mount_us",Time.get_ticks_usec()-began)

func _gear(meshes:Dictionary)->void:
	_paint=StandardMaterial3D.new()
	_paint.vertex_color_use_as_albedo=true
	_paint.vertex_color_is_srgb=true
	_paint.metallic=.43
	_paint.metallic_specular=.51
	_paint.roughness=.417
	_paint.resource_name="ИМПУЛЬС / лопатки, латунь и керамика"
	_post=_single("Mast",meshes.CupMast,CAP)
	_spindle=_single("Rose",meshes.WindRose,CAP+Vector3.UP*1.116)
	if _cradle:
		_pulleys=_copies("CoaxialBadges",meshes.PulleyFace,4,false)
		_pulleys.position=ANCHOR
		_pulleys.custom_aabb=AABB(Vector3(-.498,-.18,-.411),Vector3(1.,.36,.822))
		_drive(_cradle.position.y)
	if _gate:
		_wings=_copies("ThresholdWings",meshes.Threshold,2,false)
		_wings.global_transform=_gate.global_transform
		_wings.custom_aabb=AABB(Vector3(-1.93,1.10,-.62),Vector3(3.86,.93,.6))
		var fillet:=_gate.get_parent().get_node_or_null("PortalRig/LuminousFillet") as MeshInstance3D
		if fillet and fillet.material_override is StandardMaterial3D:
			# This gate's bronze catch strips share a local material, never
			# the configuration or resources of another world's portal.
			_rim=fillet.material_override as StandardMaterial3D
			_rim_initial=_rim.emission_energy_multiplier
		_key(0.)
	_seeds=_copies("AirborneSamara",meshes.Samara,12,true)
	_seeds.custom_aabb=AABB(Vector3(-4.64,.77,-3.18),Vector3(9.28,2.52,6.36))
	_blade=ShaderMaterial.new()
	_blade.shader=load(SEED)
	_seeds.material_override=_blade
	for i in 12:
		var cycle:=fposmod(.101+float(i)*.61374,1.)
		var shape:=Color(cycle,.753+.062*(i%9),sin(i*4.18+.36)*.89,.149+.061*(i%8))
		_seeds.multimesh.set_instance_transform(i,Transform3D.IDENTITY)
		_seeds.multimesh.set_instance_custom_data(i,shape)

func _single(key:String,mesh:Mesh,at:Vector3)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=key
	part.mesh=mesh
	part.position=at
	part.material_override=_paint
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _copies(key:String,mesh:Mesh,count:int,custom:bool)->MultiMeshInstance3D:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=custom
	batch.mesh=mesh
	batch.instance_count=count
	var piece:=MultiMeshInstance3D.new()
	piece.name=key
	piece.multimesh=batch
	piece.material_override=_paint
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.visibility_range_end_margin=.73
	add_child(piece)
	return piece

func set_grade(q:int)->void:
	_profile=clampi(q,0,2)
	set_meta(&"quality",_profile)
	if _audio:_audio.set_grade(_profile)
	if _post:
		_post.visibility_range_end=[19.8,29.,46.][_profile]
		_spindle.visibility_range_end=_post.visibility_range_end
	if _wings:_wings.visibility_range_end=[8.5,13.4,19.5][_profile]
	if _pulleys:_pulleys.visibility_range_end=[5.7,8.35,12.][_profile]
	if _seeds:
		_seeds.visibility_range_end=11.24
		_update_gusts()

func _update_gusts()->void:
	if not _seeds:return
	var mode:=clampi(int(_app.g.settings.get("stf_effects",0 if _low_motion else 1)),0,2)
	_gusts=0 if _low_motion or mode==0 or _profile==0 else (12 if mode==2 and _profile==2 else 5)
	_seeds.multimesh.visible_instance_count=_gusts
	_seeds.visible=_gusts>0 and _water<.85 and _wind>.145

func weather(wind:float,rain:float)->void:
	if not is_finite(wind) or not is_finite(rain):return
	
	_wind=clampf(wind,0.,1.)
	_water=clampf(rain,0.,1.)
	if _audio:_audio.weather(_wind,_water)
	if _paint:_paint.roughness=.438-.093*_water
	_update_gusts()

func strike(where:Vector3,power:float,captured:bool=false)->void:
	if _audio:_audio.strike(where,power,captured)

func set_grid(snapshot:Dictionary)->void:
	if _audio:_audio.grid(snapshot)

func _drive(carriage:float)->void:
	if not _pulleys or is_equal_approx(carriage,_wheel_y):return
	_wheel_y=carriage
	# Both badge faces ride the actual shaft; their centers are exactly
	# coincident with the two exposed sheaves in W05's metre-space model.
	for i in 4:
		var near:=i<2
		var point:=Vector3(-2.889 if i%2==0 else -2.288,1.65,.959 if near else .241)
		var rot:=Basis(Vector3.BACK,-carriage/.159)
		if not near:rot*=Basis(Vector3.UP,PI)
		_pulleys.multimesh.set_instance_transform(i,Transform3D(rot,point-ANCHOR))

func _key(opening:float)->void:
	if not _wings:return
	_door=opening
	var angle:=.075+opening*(.32 if _low_motion else .982)
	for i in 2:
		var hinge:=Vector3(-1.72 if i==0 else 1.72,1.36,-.341)
		var rot:=Basis(Vector3.BACK,angle if i==0 else PI-angle)
		_wings.multimesh.set_instance_transform(i,Transform3D(rot,hinge))
	if _rim:_rim.emission_energy_multiplier=_rim_initial+opening*(.078 if _low_motion else .282)

func _gate_pose(eye:Vector3,dt:float)->void:
	if not _wings:return
	var dist:=eye.distance_to(CENTER)
	var close:=dist<3.41 and dist>.12
	var target:=1.-smoothstep(1.8,4.27,dist)
	target*=smoothstep(.25,.82,-_app.cam.global_basis.z.z)
	if not _approach and close and target>.47 and _clock>1.17:
		_approach=true
		if _clock>_gate_sound_at:
			_audio.gate()
			_gate_sound_at=_clock+2.01
	elif _approach and (dist>4.39 or target<.073):_approach=false
	if absf(target-_door)>.0005:
		_key(lerpf(_door,target,1.-exp(-dt*5.42)))

func _process(delta:float)->void:
	if not is_instance_valid(_app) or not _audio:return
	var dt:=clampf(delta,0.,.25)
	var live:bool=_app.playing and not _app.switching and _app.level==_level and int(_app.s.world)==8 and (_app.ui.page.is_empty() or _app.ui.page=="storm" or _app.ui.live_shop_page())
	_audio.advance(dt,live)
	if not live:return
	var eye:Vector3=_app.cam.global_position
	_clock+=dt
	_local_wait+=dt
	_gauge_wait+=dt
	_hour+=dt
	if _hour>.38:
		_hour=0.
		_update_gusts()
	if _gauge_wait>=[.07,.037,.0][_profile]:
		var speed:=maxf(.0,(_wind-.044)*3.54)
		_speed=lerpf(_speed,speed,1.-exp(-_gauge_wait*1.85))
		_turn=wrapf(_turn+_speed*_gauge_wait*(.34 if _low_motion else 1.),0.,TAU)
		if _spindle and eye.distance_squared_to(CAP)<pow(_spindle.visibility_range_end+1.,2.) and not _app.cam.is_position_behind(CAP):
			_spindle.rotation.y=_turn
		if _seeds and _seeds.visible:
			_balance+=_gauge_wait*(.088+.596*_wind)
			if eye.length_squared()<166.:
				_blade.set_shader_parameter(&"drift",_balance)
				_blade.set_shader_parameter(&"wind",_wind)
				_blade.set_shader_parameter(&"exposure",smoothstep(.14,.41,_wind)*(1.-smoothstep(.39,.85,_water)))
		_gauge_wait=0.
	if _local_wait>=[.049,.029,.0][_profile]:
		if _cradle and _pulleys and eye.distance_squared_to(ANCHOR)<pow(_pulleys.visibility_range_end+1.,2.):_drive(_cradle.position.y)
		_gate_pose(eye,_local_wait)
		_local_wait=0.

func _exit_tree()->void:
	if _rim:_rim.emission_energy_multiplier=_rim_initial
	if is_instance_valid(_level):
		var callback:Variant=_level.get_meta(&"storm_grid",Callable())
		if callback is Callable and callback.get_object()==self:_level.remove_meta(&"storm_grid")
