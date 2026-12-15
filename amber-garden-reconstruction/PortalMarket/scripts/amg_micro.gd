extends Node3D
## Amber Garden 2.13 · sleeve garden, pressed flowers and seed instruments.
## Offline-draped on the W1 cut faces. No marker, timer, collision or save data.
const ACTOR:=&"AmberMicro"
const KIT:="res://scripts/amg_micro_lace.res"
const INK:="res://scripts/amg_micro.gdshader"
const WEAVE:="res://scripts/amg_terrain_weave.bin"
var _ink:ShaderMaterial
var _grade:=-1
var _air:=Vector2(-1.,-1.)
var _flow:=false

static func build(_a,root:Node3D,q:int,_sample:Callable)->Node3D:
	if not is_instance_valid(root):return null
	var existing:=root.get_node_or_null(NodePath(ACTOR)) as Node3D
	if existing:
		existing.call("_set_grade",q)
		return existing
	var start:=Time.get_ticks_usec()
	var book:=load(KIT) as Resource
	if not book or not book.has_meta(&"fringes"):
		push_error("Missing or incomplete Amber understorey kit")
		return null
	var garden:=new()
	garden.name=ACTOR
	garden._install(book,root)
	garden._set_grade(q)
	garden.set_weather(.31,.045)
	garden.set_meta(&"build_us",Time.get_ticks_usec()-start)
	root.add_child(garden)
	return garden

func _install(book:Resource,host:Node3D)->void:
	_ink=ShaderMaterial.new()
	_ink.resource_name="Amber | Sprig, shell and pressed copper"
	_ink.shader=load(INK)
	var weave:Texture2D
	# Reuse the local terrain texture. Isolated previews can load the same
	# baked tile without reaching through to any global scene/material.
	if host.has_meta(&"amg_terrain_material"):
		var soil:=host.get_meta(&"amg_terrain_material") as ShaderMaterial
		if soil:weave=soil.get_shader_parameter(&"field_map") as Texture2D
	if not weave:
		var data:=FileAccess.get_file_as_bytes(WEAVE)
		if data.size()==128*128*4:
			var image:=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,data)
			image.generate_mipmaps()
			weave=ImageTexture.create_from_image(image)
	if weave:_ink.set_shader_parameter(&"grain",weave)
	for packet:Array in book.get_meta(&"fringes"):
		var tile:=MeshInstance3D.new()
		tile.mesh=packet[0]
		tile.name=tile.mesh.resource_name
		tile.position=packet[1]
		tile.set_meta(&"lace_detail",packet[2])
		tile.extra_cull_margin=.032
		tile.visibility_range_end_margin=.73 if packet[2] else .95
		tile.material_override=_ink
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tile)

static func quality(_app,root:Node3D,q:int)->void:
	if not is_instance_valid(root):return
	var unit:=root if root.name==ACTOR else root.get_node_or_null(NodePath(ACTOR))
	if unit:unit.call("_set_grade",q)

func _set_grade(q:int)->void:
	q=clampi(q,0,2)
	if q==_grade:return
	_grade=q
	_ink.set_shader_parameter(&"fine",q>0)
	for tile in get_children():
		if not tile is MeshInstance3D:continue
		var fine:=bool(tile.get_meta(&"lace_detail",false))
		tile.visible=not fine or q>0
		# Distances are to the sector centre, not the closest point of its box.
		tile.visibility_range_end=[8.5,9.3,11.8][q] if fine else [10.7,13.4,16.9][q]

func set_weather(wind:float,wetness:float)->void:
	if not is_finite(wind) or not is_finite(wetness):return
	var now:=Vector2(clampf(wind,0.,1.),clampf(wetness,0.,1.))
	if now.distance_squared_to(_air)<.000036:return
	_air=now
	_ink.set_shader_parameter(&"wind",now.x)
	_ink.set_shader_parameter(&"damp",now.y)

func set_cultivation(snapshot:Dictionary)->void:
	var water:=bool(snapshot.get("irrigating",false))
	if water==_flow:return
	_flow=water
	_ink.set_shader_parameter(&"irrigation",water)
