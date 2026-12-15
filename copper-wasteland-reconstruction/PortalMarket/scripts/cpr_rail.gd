extends Node3D
## Уступ 6. Separate freight and inspection decks, world ID 6 only.
## No state or inventory writes: the ore shuttle is scenery. The reserved
## rail volume and gallery are static; no train/player collision callbacks.
const ROOT := "CopperRail"
const DATA := "res://scripts/cpr_rail_castings.res"
const FINISH := "res://scripts/cpr_rail.gdshader"
const CYCLE := 26.2
const TOW := 2.716
const DELIVERY := Vector3(12.05,3.50,-21.80)
const TIP_PIVOT := Vector3(-.720,1.056,0.)
const NAMES := [
	"ThroughTruss", "InspectionGallery", "RunningLineAndTurnout", "SouthCrusher", "NorthTransfer",
	"SheavesAndPlateBolts", "BallastChips", "TiePlates", "Locomotive", "OreCar", "ProvisionsSiding",
	"TipBox", "CopperLoad", "TipCascade", "LoadingStream", "GuidedHoist", "TransferOre"
]
const COATS := [0,0,0,0,0,0,0,0,1,1,0,0,0,3,2,4,5]
var _line := PackedVector3Array()
var _marks := PackedFloat32Array()
var _parts: Array[MeshInstance3D] = []
var _coats: Array[ShaderMaterial] = []
var _t := 8.38
var _arrival := 0.0
var _quality := 2
var _skip := 0.
var _speed := 0.0
var _stage := ""
var _loaded := 1.0
var _tilt := 0.0

static func build(_a, root:Node3D, q:int, height:Callable) -> void:
	if not is_instance_valid(root) or root.has_node(ROOT): return
	var t0 := Time.get_ticks_usec()
	var castings := load(DATA) as Resource
	if not castings or not castings.has_meta(&"castings"):
		push_error("Copper rail models are missing")
		return
	var rail := new()
	rail.name = ROOT
	if height.is_valid(): rail.position.y = float(height.call(15.86,-7.))
	root.add_child(rail)
	rail._assemble(castings)
	rail._fixed_collision()
	rail._set_quality(q)
	rail.seek(rail._t)
	rail.set_meta(&"rail_build_us",Time.get_ticks_usec()-t0)

static func quality(_a,root:Node3D,q:int) -> void:
	var rail := root.get_node_or_null(ROOT)
	if rail: rail._set_quality(q)

## Dry ground is lower than this second level. A saved position along the
## gallery can be resolved to the deck; a save below it keeps its dry-bed Y.
static func on_gallery(x:float,z:float) -> bool:
	return x > 15.20 and x < 16.54 and z >= -19.12 and z <= -6.88

func _assemble(source: Resource) -> void:
	var texels:PackedByteArray=source.get_meta(&"weathering")
	var pattern := Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,texels)
	pattern.generate_mipmaps()
	var finish := ImageTexture.create_from_image(pattern)
	var shader := load(FINISH) as Shader
	for i in 6:
		var coating := ShaderMaterial.new()
		coating.shader = shader
		coating.resource_name = "Rail finish %d" % i
		coating.set_shader_parameter(&"wear",finish)
		coating.set_shader_parameter(&"rig",float(i))
		_coats.append(coating)
	_line = source.get_meta(&"route")
	for station in _line: _marks.append(station.y)
	_arrival = _marks[490]+.02
	var pieces:Array = source.get_meta(&"castings")
	for id in pieces.size():
		var model := pieces[id] as ArrayMesh
		var item := MeshInstance3D.new()
		item.name = NAMES[id]
		item.mesh = model
		item.material_override = _coats[COATS[id]]
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id in [11,12]: _parts[9].add_child(item)
		else: add_child(item)
		_parts.append(item)
	_parts[13].position = Vector3(17.691,1.343,-21.8)
	_parts[13].extra_cull_margin = .72
	_parts[14].position = Vector3(22.49,2.251,2.72)
	_parts[14].extra_cull_margin = 1.02
	_parts[16].position = Vector3(16.76,4.123,-21.8)
	_parts[16].custom_aabb = AABB(Vector3(-5.12,-1.04,-.49),Vector3(5.46,1.55,.98))
	set_meta(&"rail_triangles",source.get_meta(&"triangles"))
	set_meta(&"rail_route_m",_arrival)

func _fixed_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "RailEnclosure"
	body.collision_mask = 0
	add_child(body)
	# One unobstructed 2.03 m deck at y=0, handrails, and matching
	# protection along the rail-only apron. Canyon is open below at z=-13.
	_block(body,"Gallery",Vector3(15.865,-.094,-13.),Vector3(2.03,.188,12.18))
	_block(body,"WestHandrail",Vector3(14.92,.561,-13.),Vector3(.14,1.15,12.14))
	_block(body,"SafetyRail",Vector3(16.845,.568,-13.),Vector3(.159,1.17,12.15))
	_block(body,"Railway",Vector3(18.735,.352,-13.),Vector3(3.71,1.982,12.12))
	_block(body,"SouthFan",Vector3(21.457,.417,-8.473),Vector3(1.854,1.784,2.982))
	_block(body,"SouthGate",Vector3(19.039,.48,-6.902),Vector3(4.42,1.066,.188),-.069)
	_block(body,"EastGate",Vector3(21.142,.48,-5.85),Vector3(.217,1.061,1.83),.14)
	_block(body,"LoadingYard",Vector3(22.786,.608,.34),Vector3(3.002,1.348,10.919))
	_block(body,"Siding",Vector3(19.312,.617,-22.451),Vector3(5.02,1.39,7.01))
	_block(body,"Hoist",Vector3(16.982,1.24,-21.8),Vector3(.937,2.5,1.421))
	# Below the deck, block only the real bearing shoes. Combined with the
	# terrain slope this leaves the whole central fault traversable both ways.
	for x in [17.13,20.44]:
		for z in [-9.,-17.]:
			var ex := float(x)
			if x>20.: ex = 22.002 if z>-10. else 20.59
			_block(body,"Abutment",Vector3(ex,-1.34,z),Vector3(.94,1.989,1.019))

func _block(body: StaticBody3D, title:String, at_point: Vector3, extent: Vector3, yaw:=0.) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extent
	collision.name = title
	collision.shape = shape
	collision.position = at_point
	collision.rotation.y = yaw
	body.add_child(collision)

func _set_quality(q:int) -> void:
	_quality = clampi(q,0,2)
	for c in _coats: c.set_shader_parameter(&"fine",q>0)
	for i in [0,8,9,11]:
		_parts[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _quality==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in [5,6,7]:
		_parts[i].visible = q>0
		_parts[i].visibility_range_end = [0.,14.5,24.][_quality]
		_parts[i].visibility_range_end_margin = 1.15

func _position(dist:float) -> Vector3:
	var k := clampi(_marks.bsearch(dist),1,_marks.size()-1)
	var u := (dist-_marks[k-1])/(_marks[k]-_marks[k-1])
	var p := _line[k-1].lerp(_line[k],u)
	p.y = 0.
	return p

func _body_at(part:MeshInstance3D,dist:float) -> void:
	# Two real bogie contacts determine the body chord on curved rail.
	var fore := _position(dist+.694)
	var aft := _position(dist-.694)
	part.position = (fore+aft)*.5
	var heading := aft-fore
	part.rotation.y = atan2(heading.x,heading.z)

func _travel(t:float) -> float:
	# Uniform middle speed with quadratic acceleration and braking.
	var k := clampf(t,0.,1.)
	if k < .18: return k*k/(.36*.82)
	if k > .82: return 1.-(1.-k)*(1.-k)/(.36*.82)
	return (k-.09)/.82

func seek(time_s:float) -> void:
	_t = fposmod(time_s,CYCLE)
	var out := (_t-3.4)/9.
	var back := (_t-16.32)/9.
	var d := _arrival*(_travel(out)-_travel(back))
	var run := out if out<1. else back
	_speed = _arrival/7.38*clampf(minf(run,1.-run)/.18,0.,1.)
	_body_at(_parts[8],d+TOW)
	_body_at(_parts[9],d)
	# Separate loading doors, guided side tip, charge lift and overhead belt.
	var loading := smoothstep(.18,.56,_t)*(1.-smoothstep(2.39,2.84,_t))
	_loaded = smoothstep(.53,2.85,_t)*(1.-smoothstep(13.57,14.55,_t))
	_tilt = smoothstep(12.91,14.13,_t)*(1.-smoothstep(14.786,15.872,_t))
	var swing := Basis(Vector3.BACK,_tilt*1.384)
	var pivot := TIP_PIVOT-swing*TIP_PIVOT
	_parts[11].transform = Transform3D(swing,pivot)
	_parts[12].visible = _loaded>.007
	var extent := Vector3(.763+.237*_loaded,maxf(.006,_loaded),.82+.18*_loaded)
	var charge := swing.scaled_local(extent)
	_parts[12].transform = Transform3D(charge,pivot+swing*(Vector3.UP*1.085)-charge*(Vector3.UP*1.085))
	_parts[13].visible = _t>13.64 and _t<14.73
	_parts[14].visible = _t>.41 and _t<2.73
	var lift := smoothstep(14.41,16.03,_t)*(1.-smoothstep(16.855,18.711,_t))
	var empty := 1.-smoothstep(13.704,14.552,_t)+smoothstep(16.035,16.465,_t)
	_parts[15].position = Vector3(16.438,.555+lift*3.493,-21.8)
	_parts[16].visible = _t>=16.075 and _t<19.64
	_coats[0].set_shader_parameter(&"loader",loading)
	_coats[0].set_shader_parameter(&"signal_state",1. if out>-.05 and out<1. else (-1. if back>-.05 and back<1. else 0.))
	_coats[1].set_shader_parameter(&"rolling",-d/.228)
	_coats[2].set_shader_parameter(&"clock_s",_t)
	_coats[3].set_shader_parameter(&"clock_s",_t)
	_coats[4].set_shader_parameter(&"emptying",empty)
	var chain := clampf((_t-16.077)/2.081,0.,1.681)
	_coats[0].set_shader_parameter(&"chain",chain)
	_coats[5].set_shader_parameter(&"chain",chain)
	if _t<.18 or _t>=25.32: _stage = "Ожидание"
	elif _t<3.4: _stage = "Загрузка"
	elif _t<12.4: _stage = "К кузне"
	elif _t<16.32: _stage = "Выгрузка"
	else: _stage = "Обратный ход"

func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	_skip += delta
	var eye := get_viewport().get_camera_3d()
	if eye:
		var dist := eye.global_position.distance_squared_to(global_position+Vector3(18.7,1.,-12.))
		if dist>1089. and _skip<.125: return
		if dist>484. and _skip<.05: return
		if _quality==0 and _skip<.031: return
	seek(_t+_skip)
	_skip=0.

func rail_speed() -> float: return _speed
func phase() -> String: return _stage
func at() -> Vector3: return _parts[8].global_position
