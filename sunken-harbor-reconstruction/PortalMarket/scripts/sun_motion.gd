extends Node3D
## ID 7 only. Ambient clock and capped foley. The one fishing authority drives
## net / salvaged chest / locker and the existing sea, fleet, shoals and tower
## retain their own clocks. In particular, no new rigid bodies or listeners.
const GULLS:=preload("res://scripts/sun_motion_gulls.gd")
const AUDIO:=preload("res://scripts/sun_audio.gd")
const TRIM:=preload("res://scripts/sun_motion_trim.gd")
const DOCKS:=preload("res://scripts/sun_docks.gd")
const NAME:=&"SunkenMotion"
var _app:Node
var _quiet:=false
var _ocean:Node3D
var _dock:Node3D
var _sling:MeshInstance3D
var _line:MeshInstance3D
var _fairlead:=Vector3.ZERO
var _crew:GULLS
var _audio:AUDIO
var _tier:=0
var _rig_state:=-1
var _clock:=0.
var _lift:=0.
var _skip:=0.
var _coast:=0.

static func apply(app,q:int)->void:
	if not is_instance_valid(app) or not is_instance_valid(app.level) or int(app.s.world)!=7:return
	var prior:Node=app.level.get_node_or_null(NodePath(NAME))
	if prior:
		prior._set_grade(q)
		return
	var harbor:=app.level.find_child("SunkenHarbor211",true,false) as Node3D
	if not harbor:return
	var crew:=new()
	crew.name=NAME
	app.level.add_child(crew)
	crew._install(app,harbor,q)

static func quality(app,_harbor:Node3D,q:int)->void:
	if not is_instance_valid(app) or not is_instance_valid(app.level) or int(app.s.world)!=7:return
	var current:Node=app.level.get_node_or_null(NodePath(NAME))
	if current:current._set_grade(q)

func _install(app,harbor:Node3D,q:int)->void:
	var stamp:=Time.get_ticks_usec()
	_app=app
	_quiet=app._held_quiet
	_tier=clampi(q,0,2)
	_ocean=harbor.get_node_or_null("SunkenOcean") as Node3D
	_dock=harbor.get_node_or_null("SunkenDocks") as Node3D
	if _dock:
		_sling=_dock.get_node_or_null("CargoSling") as MeshInstance3D
		_line=_dock.get_node_or_null("CargoLine") as MeshInstance3D
		if _sling and _line:
			_fairlead=_line.position
	var sky:=app.level.get_node_or_null("SunkenAtmosphere") as Node
	_audio=AUDIO.new()
	_audio.name="Waterline"
	add_child(_audio)
	_audio.install(app,_ocean,sky,self,_tier)
	_crew=GULLS.new()
	_crew.mount(self,_tier)
	set_meta(&"batch",TRIM.install(harbor,app.level))
	_set_grade(q)
	_cargo(.28,0.)
	set_meta(&"build_us",Time.get_ticks_usec()-stamp)

func _set_grade(q:int)->void:
	_tier=clampi(q,0,2)
	if _audio:_audio.set_grade(_tier)
	if _crew:
		_crew.grade(0 if _quiet else _tier)
		_crew.move(0.,float(_ocean.wind) if _ocean else .28,float(_ocean.storm) if _ocean else 0.)
	set_meta(&"quality",_tier)

func nearest_gull(ear:Vector3)->Vector3:
	return _crew.nearest(ear) if _crew else Vector3.INF

func _cargo(wind:float,gale:float)->void:
	if not _sling or not _line:return
	# At the top block the line never slips through the pulley. Rotate the
	# scaled fall from its upper end, then position the cargo eye exactly at
	# the other end. Leave the cage plumb; only a slight load twist remains.
	var t:=fposmod(_clock,19.87)
	var rise:=smoothstep(1.23,5.48,t)
	var fall:=smoothstep(9.16,14.01,t)
	var state:=0 if t<1.23 or t>=14.01 else (1 if t<5.48 else (2 if t<9.16 else 3))
	if state!=_rig_state:
		if _rig_state>=0:_audio.crane(state)
		_rig_state=state
	_lift=.04+.93*(rise-fall)*(1.-_coast*.43)
	DOCKS.cargo_pose(_dock,_lift)
	var strength:=(.021+wind*.021+gale*.012)*(.3 if _quiet else 1.)
	var pendulum:=strength*(.46+_lift*.54)
	var x:=sin(_clock*1.41+.98)*pendulum
	var z:=sin(_clock*1.83+.47)*pendulum*.67
	var rot:=Basis.from_euler(Vector3(x,0.,z))
	var free_length:=2.10-1.06*_lift
	_line.basis=rot.scaled_local(Vector3(1.,free_length/2.10,1.))
	_sling.position=_fairlead+rot*(Vector3.DOWN*free_length)+Vector3.DOWN*1.06
	_sling.rotation.y=sin(_clock*.76+.41)*(.091+wind*.057)

func _process(delta:float)->void:
	if not _app:return
	var live:bool=_app.playing and not _app.switching and int(_app.s.world)==7 and (_app.ui.page.is_empty() or _app.ui.live_shop_page())
	var dt:=clampf(delta,0.,.22)
	_audio.advance(dt,live)
	if not live:return
	# Respect reduced motion without slowing the weather, audio or bite clock.
	if _quiet:dt*=.38
	_clock+=dt
	var wind:=float(_ocean.wind) if _ocean else .28
	var gale:=float(_ocean.storm) if _ocean else 0.
	_coast=lerpf(_coast,gale,1.-exp(-dt*.74))
	_crew.move(dt,wind,gale)
	if not _line:return
	_skip+=dt
	var range_end:=float(_line.visibility_range_end)
	if range_end>0. and _app.cam.global_position.distance_squared_to(_line.global_position)>(range_end+4.2)*(range_end+4.2):
		if _skip<.23:return
	_skip=0.
	_cargo(wind,gale)

func _exit_tree()->void:
	if is_instance_valid(_app) and is_instance_valid(_app.level) and _app.level.has_meta(&"sun_tool_audio"):
		var callback:Callable=_app.level.get_meta(&"sun_tool_audio")
		if callback.get_object()==_audio:_app.level.remove_meta(&"sun_tool_audio")
	_crew=null
