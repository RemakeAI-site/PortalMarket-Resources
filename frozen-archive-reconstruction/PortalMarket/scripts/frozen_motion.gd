extends Node3D
## World 5 / bearings, wind and pressure. The controller and all its meshes
## are children of this expedition. No save keys, input or physics hooks.
const RIGS := "res://scripts/frozen_motion_rigs.res"
const HORIZON := "res://scripts/frozen_motion_distance.res"
const HERE := "FrozenMotion"
const SHAFT := "GreatGlacier/HollowIcefall"
const MACHINE := Vector3(18.14, 3.92, -7.04)
const VANE := Vector3(-11.232, 8.066, -2.216)
const PUMP := Vector3(-10.324, .537, -2.397)
const ICE_NEAR := Vector3(16.48,2.,-7.49)
const VENT := Vector3(-10.587,6.055,-4.036)

var _app: Node
var _root: Node3D
var _weather: Node
var _game: Node
var _grade := 2
var _dock: Node3D
var _lamp: OmniLight3D
var _hull: MeshInstance3D
var _full: Mesh
var _distant: Mesh
var _offshore := false
var _pedestals: MultiMeshInstance3D
var _pickup_shadow: MultiMeshInstance3D
var _surfaces: Dictionary = {}
var _dirty := true
var _heartbeat := 0.
var _sample := 0.
var _burst := 20.
var _heat := 0.
var _charge := 0.
var _quiet := false
var _gust := 0.
var _speed := 0.

static func apply(app,q:int) -> void:
	if not is_instance_valid(app.level) or int(app.s.world)!=5:return
	var zone:=app.level.find_child("FrozenArchive29",true,false) as Node3D
	if not zone:return
	if zone.has_node(HERE):
		quality(app,zone,q)
		return
	var started:=Time.get_ticks_usec()
	var unit:=new()
	unit.name=HERE
	zone.add_child(unit)
	unit._mount(app,zone,clampi(q,0,2))
	unit.set_meta("install_usec",Time.get_ticks_usec()-started)

static func quality(_actor,zone:Node3D,q:int)->void:
	var unit:=zone.get_node_or_null(HERE) if zone else null
	if unit:unit._adjust(clampi(q,0,2))

func _mount(app,zone:Node3D,q:int) -> void:
	_app=app
	_quiet=bool(app._held_quiet)
	_root=zone
	_weather=app.level.get_node_or_null("FrozenAtmosphere")
	_game=app.level.get_node_or_null("FrozenExpeditionActivity")
	_dock=app.world.return_portal.get_node_or_null("PolarReturnDock")
	if _dock:
		var list:=_dock.find_children("*","OmniLight3D",false,false)
		if not list.is_empty():_lamp=list[0]
	_hull=zone.get_node_or_null(SHAFT)
	if _hull:_full=_hull.mesh
	var shell:=zone.get_node_or_null("PolarStation")
	if shell and shell.has_signal("seal_moving"):
		shell.connect("seal_moving",_seal)
	if ResourceLoader.exists(RIGS):
		var bank:=load(RIGS) as Resource
		if bank:_equipment(bank)
	# Every legacy stand is a direct child of the expedition level. New,
	# harvested and regrown stands trigger one deferred re-index, not a scan
	# of the level or an additional gameplay timer.
	app.world.root.child_order_changed.connect(_mark_dirty)
	_adjust(q)
	_sample_effects(0.)
	_step_motion(.016)

func _mark_dirty()->void:
	_dirty=true

func _seal(opening:bool)->void:
	if opening:_burst=0.

func _range(path:String,reach:float)->void:
	var inst:=_root.get_node_or_null(path) as GeometryInstance3D
	if inst:
		inst.visibility_range_end=reach
		inst.visibility_range_end_margin=.8

func _adjust(q:int)->void:
	_grade=q
	if _hull:
		if q<2 and not _distant and ResourceLoader.exists(HORIZON):
			var source:=load(HORIZON) as Resource
			if source:_distant=source.get_meta(&"parts",{}).get(SHAFT)
		if q==2:
			if _offshore:_hull.mesh=_full
			_offshore=false
			_distant=null
	# Keep the entire skyline, entrance and receiver at every grade. Behind
	# frosted panes: cull tiny, occluded objects before full-size furnishings.
	if q<2:
		for key:String in ["Plant","Research","Control","Quarters"]:
			_range("FrozenLab/"+key,[11.,15.][q])
		for key:String in ["Tools","Fittings","Lens","Sample","Impeller","Rotor"]:
			_range("FrozenLab/"+key,[8.,11.][q])
		_range("FrozenLab/Thaw",[13.,17.][q])
		_range("FrozenLab/Utilities",[10.,14.][q])
		_range("GreatGlacier/PressureFloor",[16.,24.][q])
		_range("GreatGlacier/GlacierRind",[16.,24.][q])
		for key:String in ["Cells","Stacks","GlassL","GlassR","Fan","LoomFrame","Loom","Shuttle","DoorL","DoorR","Specimen","Latch","Receiver"]:
			_range("FrozenBank/MemoryHall/"+key,[12.,17.][q])
	else:
		_range("GreatGlacier/PressureFloor",0.)
		_range("GreatGlacier/GlacierRind",0.)
		for key:String in ["Cells","Stacks","GlassL","GlassR","Fan","LoomFrame","Loom","Shuttle","DoorL","DoorR","Specimen","Latch","Receiver"]:
			_range("FrozenBank/MemoryHall/"+key,0.)
	# Small gate fittings remain visible; only the full shell and primary
	# support cast shadows. Never change portal masks or hover targets.
	if _dock:
		for item:GeometryInstance3D in _dock.get_parent().find_children("*","GeometryInstance3D",true,false):
			if item is Label3D:continue
			if item.name in [&"FacetedPressureShell",&"StructuralShell"]:
				item.cast_shadow=1 if q>0 else 0
			else:item.cast_shadow=0
	if _lamp:
		_lamp.visible=q>0
		_lamp.distance_fade_enabled=true
		_lamp.distance_fade_begin=[6.,8.,12.][q]
		_lamp.distance_fade_length=3.
	for light:OmniLight3D in _root.find_children("*","OmniLight3D",true,false):
		if not String(light.get_path()).contains("/PolarStation/"):continue
		light.distance_fade_enabled=true
		light.distance_fade_begin=[8.,12.,16.][q]
		light.distance_fade_length=5.
	_rig_quality(q)
	_dirty=true
	_heartbeat=0.

func _sample_effects(dt:float)->void:
	if not is_instance_valid(_app.cam):return
	var p:=to_local(_app.cam.global_position)
	if _distant and _hull:
		# Distances are to the art envelope, not the player or collision mesh.
		var r:float=[15.8,20.5,90.][ _grade ]
		r+=-1.0 if _offshore else 1.0
		var horizon:=p.distance_squared_to(ICE_NEAR)>r*r
		if horizon!=_offshore:
			_offshore=horizon
			_hull.mesh=_distant if horizon else _full
	var storm:=0.
	if is_instance_valid(_weather):storm=clampf(float(_weather.storm),0.,1.)
	_gust=lerpf(_gust,storm,1.-exp(-dt*3.5))
	var thaw:=str(_game.get_meta(&"thaw","idle")) if is_instance_valid(_game) else "idle"
	var balanced:=bool(_game.get_meta(&"balanced",false)) if is_instance_valid(_game) else false
	var loading:=1. if thaw=="heating" else (.35 if thaw=="loaded" else (.17 if thaw=="ready" else 0.))
	_heat=lerpf(_heat,loading,1.-exp(-dt*3.))
	_speed=lerpf(_speed,1. if balanced else 0.,1.-exp(-dt*1.6))
	_animate_weather(p)

func _process(dt:float)->void:
	if not is_instance_valid(_app) or not is_visible_in_tree() or not is_instance_valid(_app.cam):return
	if _dirty:
		_dirty=false
		if _pedestals:_sync_deposits()
	_sample+=dt
	_heartbeat-=dt
	if _heartbeat<=0.:
		var interval:=.16 if _grade==0 else .094
		_sample_effects(minf(.4,interval-_heartbeat))
		_heartbeat=interval
	if _sample<(.038 if _grade==0 else .015):return
	var step:=minf(_sample,.1)
	_sample=0.
	_step_motion(step)

# Vertex paint + two data channels. One opaque shader for the solid machinery.
# The sweep is computed per vertex; no dynamic lights, screen reads or post FX.
const ENAMEL := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform float style=0.;
uniform float activity=0.;
varying vec3 enamel;
varying float lamp;
void vertex(){
	float lit=step(.5,UV.x);
	float run=.5+.5*cos(UV.y*6.283185-TIME*1.41);
	float active_level=activity;
	vec3 tint=COLOR.rgb;
	if(style>3.5) {
		float open=smoothstep(UV.y-.10,UV.y+.11,active_level*1.25-.10);
		tint*=.21+.79*open;
		active_level=open;
		run=.5+.5*cos(UV.y*5.7-TIME*3.1);
	} else if (style>1.5 && style<2.5) {
		tint=mix(tint,vec3(.39,.99,.78),active_level*lit*.82);
	}
	enamel=tint;
	lamp=lit*(.31+.27*run+.31*active_level);
}
void fragment(){
	float rim=clamp(1.-dot(NORMAL,VIEW),0.,1.);
	vec3 c=enamel;
	c=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
	ALBEDO=c*(1.-lamp*.83);
	// Cold sky fill keeps the unmanned telemetry units readable in shade.
	float steel=(1.-step(1.5,style))*(1.-step(.25,lamp));
	EMISSION=c*(.082+lamp+.17*rim*rim+.28*steel)+vec3(.026,.038,.055)*steel;
	ROUGHNESS=.46-lamp*.11;
	METALLIC=.37-lamp*.18-steel*.17;
	SPECULAR=.32;
}
"""
const CANVAS := """
shader_type spatial;
render_mode cull_disabled;
uniform float storm=0.;
uniform float motion=1.;
void vertex(){
	float s=max(0.,VERTEX.x-.432)*.656;
	float t=TIME*2.5*motion;
	float gust=sin(t*.78)+.48*cos(t*1.5);
	VERTEX.z+=s*(.093*sin(t*2.7-s*7.8)+.054*gust)*motion;
	VERTEX.y+=s*(.067*cos(t*2.25-s*6.9)+.044*gust-s*(.37-.27*storm))*motion;
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 c=COLOR.rgb;
	c=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
	ALBEDO=c*.869;
	ROUGHNESS=.84;
	EMISSION=c*.132;
}
"""
const PRESSURE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform float source_mode=0.;
uniform float gust=0.;
uniform float delivery=0.;
varying float opacity;
varying float phase;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	float t=fract(TIME*(.31+.04*d.g)+d.r);
	float push=1.;
	float velocity=.72+gust*1.03;
	float radius=.13+t*.61;
	vec3 drift=vec3(.94*t*t*velocity,.06+1.47*t,.42*t*t*velocity);
	if(source_mode>.5 && source_mode<1.5){
		t=fract(TIME*.76+d.r);
		push=delivery;
		drift=vec3(t*(.36*d.a+.27*t*velocity),t*(.078-.325*t),-.046-.36*t);
		radius=.051+t*.343;
	} else if(source_mode>1.5){
		t=clamp((delivery-d.r*.18)*1.24,0.,1.);
		drift=vec3(-d.a*t*.42,t*.10,.031+.28*t);
		radius=.043+t*.42;
	} else {
		push=.67+.26*cos(TIME*1.12)+.41*delivery;
	}
	drift.x+=sin(d.r*19.+t*4.)*t*radius*.39;
	drift.y+=d.b*t*radius*.24;
	vec3 origin=MODEL_MATRIX[3].xyz+drift;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(origin,1.));
	VERTEX.xy*=radius*(.89+.39*d.g);
	opacity=max(0.,push*sin(t*3.14159265))*(source_mode<.5?.118:.158);
	phase=t*3.+d.r*15.;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float v=dot(p,p);
	float feather=clamp(1.-v,0.,1.);
	float roll=.89+.11*cos((p.x+p.y*.5)*7.+phase);
	vec3 c=vec3(.83,.936,1.);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
	ALPHA=opacity*feather*feather*roll;
}
"""
const FRACTURE := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float fall_rate=1.;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	float period=8.+3.7*d.g;
	float t=mod(TIME*fall_rate+period*d.r,period);
	float drop=4.905*t*t;
	// Inactive fragments have zero projected area. Their local displacement
	// remains bounded; no repeated teleporting flecks in the distance.
	float alive=1.-step(d.b,drop);
	VERTEX*=alive*(.81+d.g*.31);
	float c=cos(t*6.7),s=sin(t*6.7);
	VERTEX.xy=mat2(vec2(c,s),vec2(-s,c))*VERTEX.xy;
	VERTEX+=vec3(.026*t*d.a,-min(drop,d.b),.014*t);
}
void fragment(){
	vec3 c=COLOR.rgb;
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
"""
var _left:MeshInstance3D
var _right:MeshInstance3D
var _flow:MeshInstance3D
var _stripe:MeshInstance3D
var _cloth:MeshInstance3D
var _stack:MultiMeshInstance3D
var _outlets:MultiMeshInstance3D
var _seal_cloud:MultiMeshInstance3D
var _chips:Array[MultiMeshInstance3D]=[]
var _close_core:=false
var _close_plant:=false
var _close_gate:=false
var _close_stack:=false
var _phase:=0.
var _pump_angle:=0.
var _axis_a:=Basis(Quaternion(Vector3.UP,Vector3(-.176,1.,-.254).normalized()))
var _axis_b:=Basis(Quaternion(Vector3.UP,Vector3(.176,1.,.254).normalized()))

func _paint(sh:Shader,role:String,mode:float=-1.)->ShaderMaterial:
	var paint:=ShaderMaterial.new()
	paint.shader=sh
	paint.resource_name="Archive | "+role
	if mode>=0.:paint.set_shader_parameter(&"style",mode)
	_surfaces[role]=paint
	return paint

func _piece(key:String,mesh:Mesh,finish:Material,at:Vector3)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=key
	part.mesh=mesh
	part.position=at
	part.material_override=finish
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _run(key:String,mesh:Mesh,finish:Material,at:Vector3,n:int)->MultiMeshInstance3D:
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_custom_data=not (key=="PickupCradles" or key=="CradleSilhouettes")
	data.mesh=mesh
	data.instance_count=n
	var part:=MultiMeshInstance3D.new()
	part.name=key
	part.position=at
	part.multimesh=data
	part.material_override=finish
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _equipment(bank:Resource)->void:
	var models:Dictionary=bank.get_meta(&"rigs",{})
	var enamel:=Shader.new()
	enamel.code=ENAMEL
	if models.has("SurveySocket"):
		_pedestals=_run("PickupCradles",models.SurveySocket,_paint(enamel,"Sockets",0.),Vector3.ZERO,_app.world.deposits.size())
		# Depth-only proxy skirts cast the contact shape, not screws and strips
		# again in the directional light's cascaded shadow atlas.
		_pickup_shadow=_run("CradleSilhouettes",models.SocketShadow,null,Vector3.ZERO,_app.world.deposits.size())
		_pickup_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_sync_deposits()
	if _root.has_node("GreatGlacier/HeartOfTheGlacier"):
		var brass:=_paint(enamel,"Winding",2.)
		_left=_piece("LowerTransfer",models.Inductor,brass,MACHINE-Vector3.UP*.5)
		_right=_piece("UpperTransfer",models.Inductor,brass,MACHINE+Vector3.UP*.5)
		_left.basis=_axis_a
		_right.basis=_axis_b
		_left.extra_cull_margin=.45
		_right.extra_cull_margin=.45
	if _root.has_node("FrozenLab/Plant"):
		_flow=_piece("CoolantGauge",models.Pump,_paint(enamel,"Rotor",3.),PUMP)
		_flow.basis=Basis(Vector3.BACK,PI*.5)
	if _dock:
		_stripe=_piece("AirlockIndicators",models.PressureStrip,_paint(enamel,"Return",4.),to_local(_dock.global_position))
	if _root.has_node("PolarStation"):
		var sleeve:=Shader.new()
		sleeve.code=CANVAS
		_cloth=_piece("LeewardSleeve",models.Sleeve,_paint(sleeve,"Wind"),VANE)
		_surfaces.Wind.set_shader_parameter(&"motion",.28 if _quiet else 1.)
		_cloth.rotation.y=-.42
		_cloth.extra_cull_margin=.61
	var mist:=Shader.new()
	mist.code=PRESSURE
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(1.86,1.47)
	if _dock:
		_outlets=_vapour("SillOutlets",sheet,mist,to_local(_dock.global_position)+Vector3(0,.68,-.481),1,12,1.64)
	if _root.has_node("PolarStation"):
		_stack=_vapour("ReturnStack",sheet,mist,VENT,0,9,0.)
		_seal_cloud=_vapour("ChamberRelease",sheet,mist,Vector3(-15,.20,2.966),2,8,1.19)
	var fracture:=Shader.new()
	fracture.code=FRACTURE
	var ice:=_paint(fracture,"Rime")
	if _root.has_node("PolarStation"):
		_drops(models.Rime,ice,bank.get_meta("NearDetail"),"Overhang")
	if _root.has_node("GreatGlacier/BlueNeedles"):
		var points:PackedVector3Array=bank.get_meta("Needles")
		var south:=PackedVector3Array()
		var north:=PackedVector3Array()
		for p in points:
			if p.y>3.25:continue
			if p.z< -10.:north.append(p)
			else:south.append(p)
		_drops(models.Rime,ice,south,"IceLip")
		_drops(models.Rime,ice,north,"NorthLip")

func _vapour(key:String,mesh:Mesh,sh:Shader,origin:Vector3,mode:int,count:int,dx:float)->MultiMeshInstance3D:
	var paint:=_paint(sh,key)
	paint.set_shader_parameter(&"source_mode",float(mode))
	var plume:=_run(key,mesh,paint,origin,count)
	for i in count:
		var s:float=1. if i%2 else -1.
		plume.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(s*dx,0.,0.)))
		plume.multimesh.set_instance_custom_data(i,Color(float(i)/count,fmod(.438*i+.7,1.),sin(7.5*i),s))
	plume.extra_cull_margin=2.7 if mode==0 else .8
	return plume

func _drops(mesh:Mesh,paint:Material,points:PackedVector3Array,key:String)->void:
	if points.is_empty():return
	var origin:=points[0]
	var run:=_run(key,mesh,paint,origin,points.size())
	var box:=AABB(Vector3.ZERO,Vector3.ZERO)
	for i in points.size():
		var p:=points[i]
		var floor_y:float=_app.world.frozen_height(p.x,p.z)
		var d:=p-origin
		var distance:=maxf(.08,p.y-floor_y-.04)
		run.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,d))
		run.multimesh.set_instance_custom_data(i,Color(fposmod(.6542*i+.082,1.),fposmod(.38*i+.77,1.),distance,cos(1.77*i)))
		box=box.expand(d).expand(d-Vector3.UP*distance)
	run.multimesh.custom_aabb=box.grow(.15)
	_chips.append(run)

func _sync_deposits()->void:
	var data:=_pedestals.multimesh
	var count:=0
	var inverse:=global_transform.affine_inverse()
	for d:Dictionary in _app.world.deposits.values():
		var stand:=d.node as Node3D
		if not is_instance_valid(stand) or stand.is_queued_for_deletion() or not stand.is_inside_tree():continue
		if count>=data.instance_count:break
		if not stand.has_meta(&"frozen_pooled"):
			# Product, ray body, inventory and regrowth remain on their true owner.
			for item in stand.get_children():
				if item is MultiMeshInstance3D or (item is MeshInstance3D and item.mesh is PrimitiveMesh):
					if item.get_script()==null:item.visible=false
			stand.set_meta(&"frozen_pooled",true)
		var frame:=inverse*stand.global_transform
		data.set_instance_transform(count,frame)
		_pickup_shadow.multimesh.set_instance_transform(count,frame)
		count+=1
	data.visible_instance_count=count
	_pickup_shadow.multimesh.visible_instance_count=count
	_pedestals.visible=count>0
	_pickup_shadow.visible=_grade>0 and count>0

func _rig_quality(q:int)->void:
	if _pickup_shadow:_pickup_shadow.visible=q>0 and _pedestals.visible
	for bearing in [_left,_right]:
		if bearing:
			bearing.visibility_range_end=[11.,18.,26.][q]
			bearing.visibility_range_end_margin=.8
	if _stripe:_stripe.visibility_range_end=[10.,16.,22.][q]
	if _flow:_flow.visibility_range_end=[7.,9.,12.][q]
	for item in _chips:
		item.visible=q>0 and not _quiet
		item.visibility_range_end=[0.,7.5,10.5][q]
		item.multimesh.visible_instance_count=ceili(item.multimesh.instance_count*.61) if q==1 else -1
	for nozzle in [_outlets,_stack,_seal_cloud]:
		if not nozzle:continue
		nozzle.visible=q>0 and not _quiet and nozzle==_stack
		nozzle.multimesh.visible_instance_count=ceili(nozzle.multimesh.instance_count*.64) if q==1 else -1
		nozzle.visibility_range_end=[0.,15.,24.][q] if nozzle==_stack else 9.
		nozzle.visibility_range_end_margin=1.

func _animate_weather(p:Vector3)->void:
	_close_core=p.distance_squared_to(MACHINE)<[169.,400.,784.][_grade]
	_close_plant=p.distance_squared_to(PUMP)<[64.,100.,169.][_grade]
	_close_gate=_dock!=null and p.distance_squared_to(to_local(_dock.global_position))<100.
	_close_stack=_grade>0 and p.distance_squared_to(VENT)<730.
	if _cloth:
		var velocity:=Vector2(.913,.408)
		if is_instance_valid(_weather) and _weather.wind_speed.length_squared()>.01:
			velocity=_weather.wind_speed
		_cloth.rotation.y=lerp_angle(_cloth.rotation.y,-velocity.angle(),.11)
		_surfaces.Wind.set_shader_parameter(&"storm",_gust)
	if _stack and _close_stack:
		_surfaces.ReturnStack.set_shader_parameter(&"gust",_gust)
		_surfaces.ReturnStack.set_shader_parameter(&"delivery",_heat)
	if _left and _close_core:
		_surfaces.Winding.set_shader_parameter(&"activity",_speed)
	if _flow and _close_plant:
		_surfaces.Rotor.set_shader_parameter(&"activity",_heat)

func _step_motion(dt:float)->void:
	if _left and _close_core:
		_phase=fmod(_phase+dt*(.235+.489*_speed)*(.32 if _quiet else 1.),TAU*5.)
		_left.basis=_axis_a*Basis(Vector3.UP,_phase)
		_right.basis=_axis_b*Basis(Vector3.UP,-_phase*.80+.74)
	if _flow and _close_plant:
		_pump_angle=fmod(_pump_angle+dt*(1.23+_heat*5.33+_speed*.58)*(.28 if _quiet else 1.),TAU)
		_flow.basis=Basis(Vector3.BACK,PI*.5)*Basis(Vector3.UP,_pump_angle)
	if _seal_cloud:
		_burst=minf(20.,_burst+dt)
		if _grade>0 and not _quiet and _burst<1.06:
			_seal_cloud.visible=true
			_surfaces.ChamberRelease.set_shader_parameter(&"delivery",_burst)
		else:_seal_cloud.visible=false
	if _stripe and (_close_gate or _charge>.001):
		var eye:Vector3=_dock.to_local(_app.cam.global_position)
		var facing:Vector3=_dock.global_basis.inverse()*(-_app.cam.global_basis.z)
		var target:=1.-smoothstep(1.52,4.72,Vector2(eye.x,eye.z).length())
		target*=smoothstep(-.15,.61,facing.z)
		if _app.focus=="home" and _close_gate:target=1.
		_charge=move_toward(_charge,target,dt*(2.83 if target>_charge else 1.38))
		_surfaces.Return.set_shader_parameter(&"activity",_charge)
		if _lamp:_lamp.light_energy=.34+.29*_charge
		if _outlets:
			_outlets.visible=_charge>.08 and _grade>0 and not _quiet
			if _outlets.visible:
				_surfaces.SillOutlets.set_shader_parameter(&"delivery",_charge)
				_surfaces.SillOutlets.set_shader_parameter(&"gust",_gust)
