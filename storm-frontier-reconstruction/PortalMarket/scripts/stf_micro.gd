extends Node3D
## После дождя · detail layer for ID8 only. Read-only, no net, no actions and
## no runtime model generation. All fragments seat against W01's triangle chart.
const NAME := &"StormMicroDetails"
const WEALD := "res://scripts/stf_micro_weald.res"
const COATING := "res://scripts/stf_micro.gdshader"
var coating:ShaderMaterial
var _weather:=Vector2(.42,.51)
var _preset:=-1

static func build(_a,root:Node3D,q:int,height:Callable)->Node3D:
	if not is_instance_valid(root):return null
	var existing:=root.get_node_or_null(NodePath(NAME)) as Node3D
	if existing:return existing
	# Fail closed on a different region instead of floating above old terrain.
	if not height.is_valid():return null
	if absf(float(height.call(11.6,4.0))-.65)>.016 or absf(float(height.call(16.3,1.3))-1.38)>.016:return null
	var mould:=load(WEALD) as Resource
	if not mould or not mould.has_meta(&"banks") or not mould.has_meta(&"reeds") or not mould.has_meta(&"grain"):
		push_error("STF 03 · missing rain garden resource")
		return null
	var garden:=new()
	garden.name=NAME
	garden._install(mould,q)
	root.add_child(garden)
	return garden

func _install(mould:Resource,q:int)->void:
	coating=ShaderMaterial.new()
	coating.resource_name="Грозовой Предел · каменная крошка, осока и стекло"
	coating.shader=load(COATING)
	coating.set_shader_parameter(&"grain",ImageTexture.create_from_image(mould.get_meta(&"grain")))
	var banks:Dictionary=mould.get_meta(&"banks")
	for key:String in banks:
		var tile:=MeshInstance3D.new()
		tile.mesh=banks[key]
		_attach(tile,key)
	var families:Dictionary=mould.get_meta(&"reeds")
	for key:String in families:
		var seedlings:=MultiMeshInstance3D.new()
		var row:Array=families[key]
		var patch:=MultiMesh.new()
		patch.transform_format=MultiMesh.TRANSFORM_3D
		patch.mesh=row[0]
		var block:PackedFloat32Array=row[1]
		patch.instance_count=block.size()/12
		patch.buffer=block
		patch.custom_aabb=row[2]
		seedlings.multimesh=patch
		_attach(seedlings,key)
	_apply(q)

func _attach(tile:GeometryInstance3D,key:String)->void:
	tile.name=key
	tile.material_override=coating
	tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.extra_cull_margin=.087
	add_child(tile)

static func quality(_app,root:Node3D,q:int)->void:
	if not is_instance_valid(root):return
	var garden:=root if root.name==NAME else root.get_node_or_null(NodePath(NAME))
	if garden:garden.call("_apply",q)

func _apply(q:int)->void:
	var level:=clampi(q,0,2)
	if level==_preset:return
	_preset=level
	coating.set_shader_parameter(&"fine",level>0)
	for tile:GeometryInstance3D in get_children():
		var foliage:=tile is MultiMeshInstance3D
		tile.lod_bias=[.31,.65,.98][level]
		tile.visibility_range_end=([9.8,12.5,16.0] if foliage else [7.6,11.3,15.2])[level]
		tile.visibility_range_end_margin=1.1

func set_weather(wind:float,wetness:float)->void:
	if not is_finite(wind) or not is_finite(wetness):return
	var next:=Vector2(clampf(wind,0.,1.),clampf(wetness,0.,1.))
	if next.distance_squared_to(_weather)<.00001:return
	_weather=next
	coating.set_shader_parameter(&"wind",next.x)
	coating.set_shader_parameter(&"wetness",next.y)

func set_wetness(amount:float)->void:set_weather(_weather.x,amount)
