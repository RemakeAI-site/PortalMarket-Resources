extends Node3D
## AmberGarden, ID9 only. The cultivation controller alone owns progress:
## this director can't grant an item, open the vault, or move an actor.
const MIX:=preload("res://scripts/amg_audio.gd")
const BATCH:=preload("res://scripts/amg_motion_batch.gd")
const DOORS:={
	&"AmberRoyalSouth":[0.,1.02],
	&"AmberRoyalEast":[PI*.5,.83],
	&"AmberRoyalNorth":[PI,.646]}
const BLOSSOM:=[&"pollinate",&"bloom",&"hybrid"]
const TAKE:=[&"seed",&"harvest",&"resin"]
const BURST_N:=[6,11,16]
var _app:Node
var _level:Node
var _grade:=2
var _quiet:=false
var _audio:=MIX.new()
var _batch:=BATCH.new()
var _leaf:Mesh
var _fans:Array[Dictionary]=[]
var _drop:MultiMeshInstance3D
var _kind:=&""
var _source:=Vector3.ZERO
var _age:=1.
var _timing:=.0
var _look:=.0
var _refresh:=.0

static func apply(app,q:int)->void:
	if not is_instance_valid(app) or not app.s or int(app.s.world)!=9 or not app.world or not app.world.new_amber:return
	if not is_instance_valid(app.level) or app.level.has_node(^"AmberMotion"):return
	var begin:=Time.get_ticks_usec()
	var stage:=new()
	stage.name=&"AmberMotion"
	app.level.add_child(stage)
	stage._install(app,clampi(q,0,2))
	stage.set_meta(&"mount_us",Time.get_ticks_usec()-begin)

static func quality(app,root:Node3D,q:int)->void:
	if not is_instance_valid(root) or not is_instance_valid(app) or not is_instance_valid(app.level):return
	var stage:Node=app.level.get_node_or_null(^"AmberMotion")
	if not stage or not stage.has_method("_tier") or not app.level.is_ancestor_of(root):return
	stage._tier(clampi(q,0,2))

func _install(app,q:int)->void:
	_app=app
	_level=app.level
	_quiet=app._held_quiet
	_grade=q
	_audio.name=&"Orchard"
	add_child(_audio)
	_audio.install(app,q)
	if is_instance_valid(_audio._sky):
		var sky:Node=_audio._sky
		if "wind" in sky and "wetness" in sky:set_weather(sky.wind,sky.wetness)
		if "light" in sky:set_light(sky.light)
		if "dusk" in sky:set_dusk(sky.dusk)
	_batch.apply(app,q)
	set_meta(&"batch",_batch.stats)
	_leaf=_leaf_form()
	for id:StringName in DOORS:
		var socket:=_level.find_child(id,true,false) as Node3D
		if socket:_fan(socket.global_position+Vector3.UP*2.274,DOORS[id][0],DOORS[id][1],false)
	if is_instance_valid(app.world.return_portal):
		var gate:Node3D=app.world.return_portal
		_fan(gate.to_global(Vector3(0,1.473,-.22)),PI,1.128,true)
	if not _quiet:_capsules()
	_reach()

func _tier(q:int)->void:
	_grade=q
	_audio.set_grade(q)
	_batch.quality(_app,q)
	_reach()

func _reach()->void:
	for item:Dictionary in _fans:
		item.visual.visibility_range_end=[8.5,12.,17.][ _grade ]
		item.visual.visibility_range_end_margin=1.2

func set_cultivation(data:Dictionary)->void:
	_audio.set_cultivation(data)

func set_light(v:float)->void:
	_audio._light=clampf(v,0.,1.) if is_finite(v) else .72

func set_dusk(v:float)->void:
	_audio._dusk=clampf(v,0.,1.) if is_finite(v) else .0

func set_weather(wind:float,wetness:float)->void:
	_audio._weather=Vector2(clampf(wind,0.,1.) if is_finite(wind) else 0.,clampf(wetness,0.,1.) if is_finite(wetness) else 0.)

func _live()->bool:
	return is_inside_tree() and is_instance_valid(_level) and _level==_app.level and _app.s and int(_app.s.world)==9 and _app.playing and not _app.switching and is_instance_valid(_app.cam) and (_app.ui.page.is_empty() or _app.ui.live_shop_page())

func cue(event:String,anchor:Variant=null)->void:
	var k:=StringName(event)
	if not MIX.CUES.has(k) or not _live():return
	var p:Vector3
	if anchor is Vector3:p=anchor
	elif anchor==null:p=_app.player.global_position+Vector3.UP*.9
	elif typeof(anchor)==TYPE_OBJECT and is_instance_valid(anchor) and anchor is Node3D and not anchor.is_queued_for_deletion() and _level.is_ancestor_of(anchor):p=anchor.global_position
	else:return
	if not p.is_finite():return
	_audio.cue(k,p)
	if _quiet or not is_instance_valid(_drop) or p.distance_squared_to(_app.cam.global_position)>32.:return
	if k not in BLOSSOM and k not in TAKE and k not in [&"plant",&"water",&"pour",&"mould",&"gate"]:return
	# A passive bloom should never interrupt a deliberate action.
	if k==&"bloom" and _age<1.:return
	_source=p
	_kind=k
	_age=0.
	_drop.global_position=p
	_drop.show()
	_stream(.0)

# Six cupped enamel leaves pivot in pairs beneath the mounted lanterns.
# Each pair shares one indexed, opaque mesh with gold edge & a raised rib.
static func _leaf_form()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var points:Array[Vector3]=[]
	var colours:=[Color("a4652d"),Color("e5bd69"),Color("158071"),Color("fcdd91"),Color("12635e"),Color("db9b3c"),Color("bd6b23")]
	for i in 8:
		var t:=float(i)/7.
		var w:=.013+.123*pow(sin(PI*t),.8)
		for j in 7:
			var dx:float=[-1.,-.91,-.085,.0,.085,.91,1.][j]
			points.append(Vector3(w*dx,-t,.095*sin(t*PI*.95)+(.067*(1.-absf(dx))+.019*float(j==3))*sin(PI*t)))
	for i in 7:
		for j in 6:
			var a:=i*7+j
			for c:int in [a,a+7,a+1,a+1,a+7,a+8]:
				var s:=float(c/7)/7.
				st.set_color(colours[c%7].lerp(Color("f9d776") if j in [0,5] else Color("8cbd8a"),s*.48))
				st.add_vertex(points[c])
	st.generate_normals()
	st.index()
	var form:=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.42
	mat.metallic=.21
	form.surface_set_material(0,mat)
	return form

func _fan(p:Vector3,yaw:float,w:float,is_gate:bool)->void:
	var visual:=MultiMeshInstance3D.new()
	var parts:=MultiMesh.new()
	parts.transform_format=MultiMesh.TRANSFORM_3D
	parts.mesh=_leaf
	parts.instance_count=6
	parts.custom_aabb=AABB(Vector3(-w-.61,-.61,-.18),Vector3(w*2.+1.22,1.22,.81))
	visual.name="GatePetals" if is_gate else "PetalTransom"+str(_fans.size())
	visual.multimesh=parts
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	visual.global_transform=Transform3D(Basis(Vector3.UP,yaw),p)
	var item:Dictionary={"visual":visual,"open":0.,"goal":0.,"w":w,"gate":is_gate,"trigger":false}
	_fans.append(item)
	_pose(item)

func _pose(fan:Dictionary)->void:
	var mm:MultiMesh=fan.visual.multimesh
	var gap:float=fan.w
	var open:float=smoothstep(.0,1.,fan.open)
	var length:=.337 if fan.gate else .422
	for i in 6:
		var side:=1. if i>=3 else -1.
		var vane:=float(i%3)-1.
		var theta:=side*(.04+vane*(.24+.52*open)+1.08*open)
		var rot:=Basis(Vector3.BACK,theta)*Basis(Vector3.RIGHT,-.21-.11*open)*Basis(Vector3.DOWN,side*vane*.12)
		var pose:=Transform3D(rot.scaled(Vector3.ONE*length*(1.-.2*absf(vane))),Vector3(side*gap,0.,(.04 if fan.gate else .224)+vane*.022))
		mm.set_instance_transform(i,pose)

func _apertures(dt:float)->void:
	_look-=dt
	var eye:Vector3=_app.cam.global_position
	for item:Dictionary in _fans:
		if _look<=0.:
			var to:Vector3=item.visual.global_position-eye
			var d:=to.length()
			var g:=1.-smoothstep(1.34,3.54,d)
			if item.gate:g*=smoothstep(-.02,.52,-_app.cam.global_basis.z.dot(to.normalized()))
			item.goal=g if not _quiet else (1. if g>.45 else .0)
			if g>.46 and not item.trigger:
				item.trigger=true
				if item.gate:cue("gate",item.visual.global_position)
				else:_audio.cue(&"hinge",item.visual.global_position)
			elif g<.12:item.trigger=false
		if absf(item.goal-item.open)<.003:continue
		item.open=move_toward(item.open,item.goal,1. if _quiet else dt*(2.14 if item.gate else 1.84))
		_pose(item)
	if _look<=0.:_look=[.144,.107,.079][_grade]

# One short-lived, depth-tested pool, not an emitter per plant. All
# positions are derived from live sockets; pickups fly towards the hand
# but fade by scaling away well before the camera near plane.
func _capsules()->void:
	_drop=MultiMeshInstance3D.new()
	_drop.name=&"SeedFlight"
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in 5:
		var a:=float(i)*TAU/5.
		var b:=a+TAU/5.
		var u:=Vector3(.58*cos(a),0.,.58*sin(a))
		var v:=Vector3(.58*cos(b),0.,.58*sin(b))
		for p:Vector3 in [u,Vector3.UP*1.6,v,u,v,Vector3.DOWN*.71]:st.add_vertex(p)
	st.generate_normals()
	st.index()
	mm.mesh=st.commit()
	mm.instance_count=BURST_N[2]
	mm.visible_instance_count=0
	mm.custom_aabb=AABB(Vector3.ONE*-4.,Vector3.ONE*8.)
	var glow:=StandardMaterial3D.new()
	glow.cull_mode=BaseMaterial3D.CULL_DISABLED
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo=true
	glow.vertex_color_is_srgb=true
	_drop.material_override=glow
	_drop.multimesh=mm
	_drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop.hide()
	add_child(_drop)

func _stream(dt:float)->void:
	if _age>=1.:return
	_age=minf(1.,_age+dt*(1.12 if _kind in BLOSSOM else 1.56))
	if _age>=1.:
		_drop.multimesh.visible_instance_count=0
		_drop.hide()
		return
	var camera:Camera3D=_app.cam
	var hand:Vector3=(camera.global_position-camera.global_basis.z*.69+camera.global_basis.x*.23-Vector3.UP*.26-_source).limit_length(2.64)
	var count:int=BURST_N[_grade]
	var colour:=Color("e79132")
	if _kind in [&"water",&"pour"]:colour=Color("78e6da")
	elif _kind in [&"hybrid",&"bloom"]:colour=Color("ff917e")
	elif _kind in [&"seed",&"plant"]:colour=Color("bfd76a")
	var mm:=_drop.multimesh
	for i in count:
		var f:=float(i)/float(count)
		var t:=clampf(1.32*_age-.315*f,0.,1.)
		var arc:=sin(PI*t)
		var a:=2.39996*i+t*1.83
		var radial:=Vector3(cos(a),0.,sin(a))
		var offset:=radial*(.04+.23*f)*arc
		if _kind in TAKE:offset+=hand*smoothstep(0.,1.,t)+Vector3.UP*.48*arc
		elif _kind in BLOSSOM:offset+=Vector3.UP*t*(.26+.54*f)
		elif _kind==&"gate":offset=radial.rotated(Vector3.RIGHT,PI*.5)*(.85-.68*t)+Vector3.FORWARD*.19
		elif _kind==&"plant":offset+=Vector3.UP*.39*(1.-t)
		else:offset+=Vector3.UP*(.16+.31*f)*arc
		var size:=.0001+maxf(.0,arc)*(.013+.015*f)
		var pose:=Transform3D(Basis(Vector3.BACK,a+2.*t).scaled(Vector3.ONE*size),offset)
		mm.set_instance_transform(i,pose)
		mm.set_instance_color(i,colour.lerp(Color("ffecab"),.72*f))
	mm.visible_instance_count=count

func _process(delta:float)->void:
	var dt:=clampf(delta,0.,.16)
	var live:=_live()
	_audio.advance(dt,live)
	if not live:return
	_timing+=dt
	_refresh-=dt
	if _refresh<=0.:
		_refresh=.87
		_batch.update_deposits(_app)
	var step:float=[.041,.033,.016][_grade]
	if _timing<step:return
	_apertures(_timing)
	_stream(_timing)
	_timing=.0
