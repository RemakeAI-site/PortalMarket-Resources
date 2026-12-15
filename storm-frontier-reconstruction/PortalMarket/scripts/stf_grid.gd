extends RefCounted
## One visual copy of the active product, born at the actual condenser and
## transferred to the annex hatch, plus an in-situ cave inclusion. Both use
## the exact meshes put on shop shelves. Neither can grant a single item.
const World:=preload("res://scripts/stf_world.gd")
var app
var owner:Node3D
var anchors:Dictionary
var masts:Dictionary
var _sample:Node3D
var _model:Node3D
var _focus:Node3D
var _ore:Node3D
var _veil:MeshInstance3D
var _dial:MeshInstance3D
var _needle:Node3D
var _pointer:Node3D
var _blades:Array[Node3D]=[]
var _phase:=""
var _key:=""
var _ang:=0.
var _slide:=0.
var _spread:=0.
var _reveal:=0.
var _shard:Node3D
var _marker:Label3D
var _ring:Node3D
var _steady:=false
var _shell_stamp:=""
var _q:=1

func install(a,host:Node3D,pins:Dictionary,quality:int)->void:
	app=a
	owner=host
	anchors=pins
	_q=quality
	_steady=bool(app._held_quiet)
	_sample=app.a.group(owner)
	_sample.name="CondensingSample"
	_sample.hide()
	_ore=app.a.group(owner)
	_ore.name="StormStratum"
	_ore.global_transform=anchors.cave.global_transform
	_ore.rotation.y=-.87
	# Split vent in terrain, narrow ribbing, three independent lifting petals.
	# Resting topology remains as the mark of an exhausted deposit.
	for j:int in 6:
		var x:=cos(j*TAU/6.+.15)
		var z:=sin(j*TAU/6.+.15)
		var stone:Node3D=app.a.part(_ore,"gem",Vector3(.244*x,.023,.228*z),Vector3(.39,.17+.058*(j%3),.31),["414451","333c48","55535d"][j%3],Vector3(.18*z,j*1.1,.23*x))
		stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	app.a.batch(_ore)
	_focus=app.a.group(_ore,Vector3(0,.074,0))
	_focus.name="FreshVein"
	for j:int in 3:
		var holder:Node3D=app.a.group(_focus)
		holder.rotation.y=TAU*j/3.+.15
		var shell:Node3D=app.a.group(holder,Vector3(0,0,.1))
		_blades.append(shell)
		# Each fracture has a crust and a slim amber interior.
		app.a.part(shell,"gem",Vector3(0,.057,.169),Vector3(.22,.15,.46),"805445",Vector3(.17,0,-.18))
		app.a.part(shell,"gem",Vector3(0,.077,.139),Vector3(.09,.127,.432),"+e5ad61",Vector3(.15,0,-.16))
	_shard=app.a.product(_focus,Vector3.ZERO,"x8_7",1.94)
	_shard.rotation.y=.35
	_focus.hide()
	# The actual dial under the status display of the western repair bench.
	_ring=app.a.group(owner)
	_ring.name="EchoHarmonic"
	_ring.global_transform=anchors.relay.global_transform
	_ring.translate_object_local(Vector3(-.26,-.517,.324))
	app.a.tube(_ring,Vector3(0,-.014,0),Vector3(.239,.026,.239),"504842")
	app.a.ring(_ring,Vector3.ZERO,.248,"b89965",.04)
	_pointer=app.a.group(_ring)
	app.a.beam(_pointer,Vector3(0,.017,.007),Vector3(0,.017,-.103),.017,"+b4eaf5")
	for i:int in 3:
		var p:=Vector3(0,.017,-.092).rotated(Vector3.UP,TAU*i/3.)
		app.a.tube(_ring,p,Vector3(.018,.012,.018),"efc484")
	app.a.batch(_ring)
	# Meridian strips stay tactile: moving separation on the same display
	# where the player sees the needle and chooses the two fantasy shares.
	var scales:Node3D=app.a.group(owner)
	scales.global_transform=anchors.balance.global_transform
	scales.translate_object_local(Vector3(0.,-.157,.034))
	_dial=app.a.box(scales,Vector3.ZERO,Vector3(.414,.052,.025),"283540")
	_needle=app.a.group(scales)
	var edge:=app.a.box(_needle,Vector3.ZERO,Vector3(.01,.058,.032),"+fff5c3") as MeshInstance3D
	edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil=app.a.box(scales,Vector3(.185,0,.013),Vector3(.001,.036,.009),"+83d8f6")
	_marker=app.a.label(scales,Vector3(0.,-.076,.014),"",.00147,"ffeeab")
	_marker.font_size=34
	_marker.visibility_range_end=5.
	_marker.outline_size=4
	_dial.get_parent().hide()

func publish(view:Dictionary)->void:
	World.show_grid(app,view)
	if app.level.has_meta("storm_grid"):
		var callback:Callable=app.level.get_meta("storm_grid")
		if callback.is_valid():callback.call(view)

func notify(event:String,at:Vector3,amount:=1.)->void:
	if event.is_empty():return
	if app.level.has_meta("storm_tool_audio"):
		var callback:Callable=app.level.get_meta("storm_tool_audio")
		if callback.is_valid():
			callback.call(event,at,clampf(amount,0.,1.))
			return
	app.sound.play("bell" if event in ["stable","ready","repair"] else ("box" if event in ["claim","mineral","dock"] else "ui"))

func refresh(l)->void:
	var j:Dictionary=l.state.order
	var stamp:="%s/%d/%d/%d/%d/%d/%d/%s"%[l.phase(),l.state.seam,int(l.state.revealed),l.state.bearing,j.blue,j.tone,j.layers,str(j.docked)]
	if stamp==_shell_stamp:return
	_shell_stamp=stamp
	_pointer.rotation.y=TAU*l.state.bearing/3.
	_focus.visible=l.state.seam>0
	_shard.visible=_focus.visible and l.state.revealed
	_dial.get_parent().visible=l.phase()=="stabilize"
	if l.phase()=="stabilize":
		_needle.position.x=-.19+l.blue_target()*.0475
		_veil.scale.x=maxf(.001,j.blue*.0475)
		_veil.position.x=-.19+_veil.scale.x*.5
		_marker.text="%d : %d   /   %s"%[j.blue,8-j.blue,l.SIGNS[j.tone]]
	if _phase!=l.phase():
		var born:bool=_phase=="condense" and l.phase()=="ready"
		_phase=l.phase()
		_slide=0. if born else 1.
	if _phase not in ["condense","ready"]:
		_sample.hide()
		return
	if _key!=l.product() or not is_instance_valid(_model):
		if is_instance_valid(_model):_model.free()
		_key=l.product()
		_model=app.a.product(_sample,Vector3.ZERO,_key)
		_model.name="Formation_"+_key
	_sample.visible=j.docked
	_spread=l.progress()

func advance(l,dt:float)->void:
	if _focus.visible:
		var desired:=1. if l.state.revealed else 0.
		if desired!=_reveal:
			_reveal=move_toward(_reveal,desired,dt*1.47) if not _steady else desired
			_shard.position.y=-.235+.265*smoothstep(0.,1.,_reveal)
			for k:int in _blades.size():
				_blades[k].rotation.x=-.31*(1.-_reveal)
				_blades[k].position.z=.067+.121*_reveal
	if not _sample.visible:return
	var origin:Node3D=anchors.condense
	var destination:Node3D=anchors.output
	var made:=_phase=="ready"
	var factor:float=1. if made else clampf(_spread,.1,1.)
	if made:_slide=1. if _steady else move_toward(_slide,1.,dt*1.46)
	var travel:=smoothstep(0.,1.,_slide) if made else 0.
	var start:=origin.to_global(Vector3(0.,-.1,.139))
	var end:=destination.to_global(Vector3(0.,-.134,.187))
	_sample.global_transform=Transform3D(destination.global_basis,start.lerp(end,travel)+Vector3.UP*(.16*sin(travel*PI)))
	_model.scale=Vector3.ONE*(.31+.68*factor)
	if not _steady and not made:_ang=fposmod(_ang+dt*(1.73+.94*factor),TAU)
	elif made:_ang=lerp_angle(_ang,0.,minf(1.,dt*7.5))
	_model.rotation.y=_ang
