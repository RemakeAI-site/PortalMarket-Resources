extends RefCounted
## Pilot Rock and the drowned neritic shelf. This module lives in the world 7
## pack only. Its raw chart is also the *exact* uncompressed physics surface.
const CHART := "res://scripts/sun_terrain_depth.bin"
const RELIEF := "res://scripts/sun_terrain_karst.res"
const SURFACE := "res://scripts/sun_terrain.gdshader"
const TEXTURE := "res://scripts/sun_terrain_grit.bin"
const OPUS := "res://scripts/sun_terrain_opus.bin"
const LAND := &"PilotRock"
const LEFT := -26.0
const TOP := -33.0
const PITCH := 0.4
const NX := 131
const NZ := 126
const COUNT := NX * NZ
static var _bed := PackedFloat32Array()

static func _chart() -> void:
	if _bed.size() == COUNT: return
	_bed = FileAccess.get_file_as_bytes(CHART).to_float32_array()
	if _bed.size() != COUNT:
		push_error("Missing chart: " + CHART)
		_bed.resize(COUNT)
		_bed.fill(0.)

static func height(x: float, z: float) -> float:
	if _bed.size() != COUNT: _chart()
	if x < LEFT or x > 26.0 or z < TOP or z > 17.0: return -4.0
	var u := (x - LEFT) / PITCH
	var v := (z - TOP) / PITCH
	var i := mini(floori(u), NX - 2)
	var j := mini(floori(v), NZ - 2)
	var k := j * NX + i
	u -= i
	v -= j
	# NE/SW diagonal, like HeightMapShape3D. Bilinear filtering would place
	# grounded mussels off the mud on steep banks at the outer slipways.
	if u + v <= 1.0:
		return _bed[k] * (1. - u - v) + _bed[k + 1] * u + _bed[k + NX] * v
	return _bed[k + NX + 1] * (u + v - 1.) + _bed[k + NX] * (1. - u) + _bed[k + 1] * (1. - v)

static func _floor(parent: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "WalkableShelf"
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	var samples := _bed.duplicate()
	for i in COUNT: samples[i] /= PITCH
	var map := HeightMapShape3D.new()
	map.map_width = NX
	map.map_depth = NZ
	map.map_data = samples
	var col := CollisionShape3D.new()
	col.name = "TidalChart"
	col.shape = map
	col.position = Vector3(0,0,-8)
	col.scale = Vector3.ONE * PITCH
	body.add_child(col)

static func _tex(path: String, fmt: Image.Format, stride: int) -> ImageTexture:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() != 256 * 256 * stride: return null
	var img := Image.create_from_data(256,256,false,fmt,bytes)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _stone(q: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "Pilot Rock | wet limestone, shell sand and green breccia"
	mat.shader = load(SURFACE)
	mat.set_shader_parameter(&"shore",_tex(TEXTURE,Image.FORMAT_RGBA8,4))
	mat.set_shader_parameter(&"opus",_tex(OPUS,Image.FORMAT_RGB8,3))
	mat.set_shader_parameter(&"fine",q > 0)
	return mat

static func build(_a, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or root.has_node("PilotRock"): return
	_chart()
	var land := Node3D.new()
	land.name = LAND
	root.add_child(land)
	_floor(land)
	var kit := load(RELIEF) as Resource
	if not kit or not kit.has_meta(&"tiles"):
		push_error("Sunken Harbor relief pack not mounted: " + RELIEF)
		return
	var surface := _stone(q)
	# Only the sea controller changes this one shared uniform, never per stone.
	root.set_meta(&"sunken_wet_sand",surface)
	for tile: ArrayMesh in kit.get_meta(&"tiles"):
		var patch := MeshInstance3D.new()
		patch.name = tile.resource_name + ("Face" if tile.resource_name == "PilotRock" else "")
		patch.mesh = tile
		patch.material_override = surface
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		land.add_child(patch)
	var reefs: Dictionary = kit.get_meta(&"reefs")
	var body := StaticBody3D.new()
	body.name = "CoastalRocks"
	body.collision_layer = 1
	body.collision_mask = 0
	land.add_child(body)
	for name: String in reefs:
		var col := CollisionShape3D.new()
		col.name = name
		col.shape = reefs[name]
		body.add_child(col)
	quality(null,root,q)

static func quality(_app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root): return
	var land := root.get_node_or_null("PilotRock")
	if not land: return
	var mat := root.get_meta(&"sunken_wet_sand",null) as ShaderMaterial
	if mat: mat.set_shader_parameter(&"fine",q>0)
	for tile in land.get_children():
		if tile is MeshInstance3D and String(tile.name).begins_with("Drift"):
			tile.visibility_range_end = [10.,17.,25.][clampi(q,0,2)]
			tile.visibility_range_end_margin = 1.4
