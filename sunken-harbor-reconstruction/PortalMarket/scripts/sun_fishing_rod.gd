extends Node3D
## Small presentation island: no input or save writes. The secondary camera
## never turns the player's head or changes the position saved by the base game.
const Products:=preload("res://scripts/expedition_products.gd")
const Reel:=preload("res://scripts/sun_fishing.gd")
var a
var lens:Camera3D
var sea
var stick:MeshInstance3D
var crank:MeshInstance3D
var cork:MeshInstance3D
var line:ImmediateMesh
var strand:StandardMaterial3D
var loop:MeshInstance3D
var sight:MeshInstance3D
var origin:=Vector3.ZERO
var forward:=Vector3.BACK
var float_at:=Vector3.ZERO
var aimed:=Vector3.ZERO
var swing:=0.
var pitch:=0.
var pitch_goal:=0.
var hand:=0.
var reduced:=false
var _award:Node3D
var _model:String=""
var _scale:=1.
var _elapsed:=0.
var _wrap:=0.
var _style:=false

func install(app,ocean) -> void:
	a=app.a
	reduced=app._held_quiet
	sea=ocean
	lens=Camera3D.new()
	lens.name="SaltwaterLens"
	add_child(lens)
	lens.fov=62.
	lens.far=app.cam.far
	lens.near=.03
	lens.current=false
	_build_rod()
	_build_cork()
	_line()
	loop=_ring("b8f7ed",.44,.012)
	sight=_ring("ffe4a0",.52,.021)
	hide()

func _object(parts:Node3D,parent:Node3D,what:String) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=what
	node.mesh=Products.bake(parts)
	node.scale=Vector3.ONE/.87
	node.material_override=Products.product_material()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	parts.free()
	return node

func _build_rod() -> void:
	var raw:=Node3D.new()
	var axis:=Vector3.FORWARD
	var bronze:="dcaf65"
	var enamel:="27665f"
	var wrap:="45332c"
	var brass:="f3cd87"
	# Tapered three-piece dark cane, turned cork handle, brass whipping,
	# raised eyelets and an independent spoked brass spool.
	a.beam(raw,axis*(-.13),axis*.31,.046,"a46940")
	for i in 11:
		var p:Vector3=axis*(.019*i-.10)
		a.beam(raw,p,p+axis*.004,.047,"724b32")
	for p:float in [-.128,.092,.163,.293]:
		a.beam(raw,axis*p,axis*(p+.023),.051,bronze)
	a.beam(raw,axis*.31,axis*.75,.025,enamel)
	a.beam(raw,axis*.75,axis*1.12,.017,"2c473f")
	a.beam(raw,axis*1.12,axis*1.49,.011,"243944")
	for i in 5:
		var t:float=[.334,.739,1.115,1.326,1.474][i]
		var w:float=[.03,.028,.022,.015,.015][i]
		var p:=axis*t
		a.beam(raw,p-axis*.018,p+axis*.015,w,bronze)
		a.beam(raw,p+axis*.015,p+axis*.041,w*.88,wrap)
		a.beam(raw,p-Vector3.UP*.005,p+Vector3.UP*.028,w*.39,"ae8659")
		a.ring(raw,p+Vector3.UP*.031,.037-i*.005,brass)
	var hub:=Vector3(-.026,.053,-.184)
	a.beam(raw,hub-Vector3.RIGHT*.057,hub+Vector3.RIGHT*.067,.102,enamel)
	for f:float in [-1.,1.]:
		var at:=hub+Vector3.RIGHT*f*.041
		a.beam(raw,at,at+Vector3.RIGHT*f*.009,.134,bronze)
		a.part(raw,"ring",at+Vector3.RIGHT*f*.011,Vector3.ONE*.145,brass,Vector3(0,0,PI*.5))
		for i in 7:
			var p:=at+Vector3(f*.011,.046*sin(TAU*i/7.),.046*cos(TAU*i/7.))
			a.beam(raw,p,p+Vector3.RIGHT*f*.004,.019,wrap)
	a.beam(raw,hub-Vector3.RIGHT*.034,hub+Vector3.RIGHT*.034,.119,"c9b58d")
	stick=_object(raw,lens,"CorkAndBrass")
	raw=Node3D.new()
	a.beam(raw,Vector3.ZERO,Vector3.UP*.072,.017,"ae7747")
	a.beam(raw,Vector3.UP*.072,Vector3(-.059,.072,0),.025,"432a26")
	a.ball(raw,Vector3(-.066,.072,0),Vector3(.033,.04,.042),"94582a")
	crank=_object(raw,stick,"ClickWheel")
	crank.scale=Vector3.ONE
	crank.position=(hub-Vector3.RIGHT*.056)*.87

func _build_cork() -> void:
	var raw:=Node3D.new()
	a.beam(raw,Vector3.DOWN*.123,Vector3.UP*.271,.021,"2f3636")
	a.ball(raw,Vector3.UP*.041,Vector3(.119,.175,.119),"fe6335")
	a.tube(raw,Vector3.UP*.046,Vector3(.123,.034,.123),"ffebc4")
	a.tube(raw,Vector3.UP*.153,Vector3(.038,.056,.038),"f9d95d")
	a.tube(raw,Vector3.UP*.231,Vector3(.038,.082,.038),"ff542e")
	a.ball(raw,Vector3.UP*.275,Vector3(.055,.055,.055),"+ffe778")
	cork=_object(raw,self,"Float")

func _ring(tint:String,diameter:float,wire:float) -> MeshInstance3D:
	var mesh:=TorusMesh.new()
	mesh.outer_radius=diameter*.5
	mesh.inner_radius=mesh.outer_radius-wire
	mesh.rings=40
	mesh.ring_segments=5
	var node:=MeshInstance3D.new()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh=mesh
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override=m
	add_child(node)
	return node

func _line() -> void:
	line=ImmediateMesh.new()
	strand=StandardMaterial3D.new()
	strand.cull_mode=BaseMaterial3D.CULL_DISABLED
	strand.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	strand.albedo_color=Color("f8ebc3")
	var wire:=MeshInstance3D.new()
	wire.name="SilkLine"
	wire.mesh=line
	wire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)

func _draw_line(tip:Vector3,end:Vector3,bow:Vector3,dashed:bool) -> void:
	line.clear_surfaces()
	var wide:=(end-tip).cross(lens.global_basis.z).normalized()*.0026
	if wide.length_squared()<.000001:wide=lens.global_basis.x*.0025
	var cam:Vector3=lens.global_position
	var prev:=tip
	var last:=wide
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLES,strand)
	var segments:=30 if dashed else 16
	for j in range(1,segments+1):
		var t:=float(j)/segments
		var p:=tip.lerp(end,t)+bow*4.*t*(1.-t)
		var r:=wide*maxf(1.,p.distance_to(cam)*.66)
		if not dashed or j%2:
			line.surface_add_vertex(prev-last)
			line.surface_add_vertex(prev+last)
			line.surface_add_vertex(p+r)
			line.surface_add_vertex(prev-last)
			line.surface_add_vertex(p+r)
			line.surface_add_vertex(p-r)
		last=r
		prev=p
	line.surface_end()

func open(marker:Node3D,f) -> void:
	origin=marker.global_position
	forward=-marker.global_basis.z.normalized()
	lens.global_position=origin+Vector3.UP*1.54+forward*(.76 if f.zone==2 else .12)
	lens.make_current()
	_style=true
	show()
	_move_target(f)
	pitch=pitch_goal
	frame(f,.0)

func _height(p:Vector3) -> float:
	return sea.water_height(p.x,p.z) if is_instance_valid(sea) else -.22

func _move_target(f) -> void:
	aimed=origin+f.direction()*f.distance()
	aimed.y=_height(aimed)
	var gap:Vector3=aimed-lens.global_position
	pitch_goal=atan2(lens.global_position.y+.242,maxf(1.,gap.dot(forward)))+.128

func frame(f,dt:float) -> void:
	if not visible or not _style:return
	_elapsed+=dt
	var p:String=f.phase
	_move_target(f)
	pitch=lerpf(pitch,pitch_goal,1.-exp(-dt*12.))
	var right:=forward.cross(Vector3.UP)
	var facing:=forward*cos(pitch)-Vector3.UP*sin(pitch)
	lens.look_at(lens.global_position+facing,Vector3.UP)
	var aim:=p=="aim"
	var air:=p=="cast"
	var flight:=clampf((float(f.age)-.15)/(Reel.AIR-.15),0.,1.)
	var snap:=sin(PI*minf(1.,float(f.age)*2.7)) if air else 0.
	var active:bool=p in ["wait","bite","fight"]
	var catch_on:=p=="landed"
	stick.visible=not catch_on
	cork.visible=(air and f.age>.15) or active
	sight.visible=aim
	loop.visible=active or aim
	var twitch:=float(f.motion)
	var drag:=float(f.stress) if p=="fight" else 0.
	var tilt:=.041 if reduced else sin(_elapsed*1.4)*.013
	var move:=.24*int(not reduced)+.07
	swing=lerpf(swing,(1.-float(f.lane))*-.115,minf(1.,dt*11.))
	stick.rotation=Vector3(.475+snap*move+tilt-.218*drag+move*.42*twitch,swing+.188,.068+sin(_elapsed*1.2)*.011)
	stick.position=Vector3(.332,-.354+snap*.06+twitch*.019,-.518)
	hand+=dt*twitch*(-18. if f.braking else 20.)
	crank.rotation.x=hand
	var tip:=stick.to_global(Vector3(0,.031,-1.484)*.87)
	var pos:=aimed
	if air:
		pos=tip.lerp(aimed,flight)+Vector3.UP*.55*4.*flight*(1.-flight)
	elif p=="fight":
		var to_shore:=float(f.line)*(.60 if f.zone!=2 else .20)
		pos=aimed.lerp(origin,to_shore)+right*sin(_elapsed*(4.+2.*drag))*(.16+drag*.19)
		pos.y=_height(pos)
	elif active:
		pos+=right*.032*sin(_elapsed*1.6)
		pos.y=_height(pos)
	float_at=pos
	loop.position=pos+Vector3.UP*.031
	sight.position=loop.position
	if p=="bite":
		pos.y-=.06+.064*sin(f.age*14.3)
		cork.rotation.z=.31*sin(f.age*9.8)
	elif active:
		pos.y+=.014*sin(_elapsed*6.)
		cork.rotation.z=.05*sin(_elapsed*5.)+.4*drag
	else:cork.rotation.z=0.
	loop.scale=Vector3.ONE*(.47+fposmod(_elapsed*(1.65 if p=="bite" else .96),1.)*(1.31 if p=="bite" else .62))
	cork.position=pos
	if aim:_draw_line(tip,aimed,Vector3.UP*.40,true)
	elif cork.visible:_draw_line(tip,pos+Vector3.UP*.115,Vector3.DOWN*(.224-.195*drag),false)
	else:line.clear_surfaces()

func close(app) -> void:
	_style=false
	if is_instance_valid(lens) and lens.current and is_instance_valid(app) and is_instance_valid(app.cam) and app.cam.is_inside_tree():
		app.cam.make_current()
	hide()
	clear_reward()

func clear_reward() -> void:
	if is_instance_valid(_award):_award.free()
	_award=null
	_model=""
	_wrap=0.

func showcase(k:String,dt:float,cam:Camera3D) -> void:
	if not visible:show()
	if not _style:
		stick.hide()
		loop.hide()
		sight.hide()
		cork.hide()
		line.clear_surfaces()
	if k!=_model or not is_instance_valid(_award):
		clear_reward()
		_award=a.product(self,Vector3.ZERO,k)
		_model=k
		var model:MeshInstance3D=_award.get_child(0)
		var bounds:=model.get_aabb()
		model.position=-bounds.get_center()
		_scale=.35/maxf(bounds.size.x,bounds.size.y)
		_wrap=.04
	_wrap+=dt
	var spin:=sin(_wrap*1.94)
	var swim:=0. if reduced else sin(_wrap*3.1)*.023
	var bank:=.96 if k=="hf_06" else (.31 if k=="x7_7" else .06)
	var arrive:=1. if reduced else smoothstep(.0,.49,_wrap)
	var rot:=Basis.from_euler(Vector3(bank+.11+swim,spin*.44,swim*2.))
	var basis3:Basis=cam.global_basis*rot
	var ratio:=cam.get_viewport().get_visible_rect().size.aspect()
	var z:=.81
	var fit:=minf(1.,ratio*1.49)
	var pivot:=Vector3(0.,.075+swim*.52,-z)
	_award.global_transform=Transform3D(basis3.scaled(Vector3.ONE*_scale*(.11+.89*arrive)*fit),cam.to_global(pivot))
