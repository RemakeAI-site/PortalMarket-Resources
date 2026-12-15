extends RefCounted

## ID 6: the Oxide Basin. Prebaked, one opaque material, no updates or
## physics outside the walking surface. Height returns dry ground; the
## separate rail viaduct overlaps it in plan and has its own deck.
const LAND := &"OxideBasin"
const RELIEF := "res://scripts/cpr_terrain_basin.res"
const SHADER := "res://scripts/cpr_terrain.gdshader"
const DUST := "res://scripts/cpr_terrain_silt.bin"
const LEFT := -26.0
const TOP := -33.0
const PITCH := 0.5
const NX := 105
const NZ := 97
const COUNT := NX * NZ
static var _samples := PackedFloat32Array()

static func _read_relief() -> ArrayMesh:
	if not ResourceLoader.exists(RELIEF): return null
	var basin := load(RELIEF) as ArrayMesh
	if not basin or not basin.has_meta(&"arroyo"): return null
	_samples = basin.get_meta(&"arroyo")
	return basin if _samples.size() == COUNT else null

static func height(x: float, z: float) -> float:
	if _samples.size() != COUNT and not _read_relief(): return 0.0
	# Godot HeightMapShape3D bisects each entry NE/SW. Interpolate the
	# correct plane instead of bilinear mixing across the rock cut.
	var u := clampf((x - LEFT) / PITCH, 0.0, NX - 1.0)
	var v := clampf((z - TOP) / PITCH, 0.0, NZ - 1.0)
	var i := mini(floori(u), NX - 2)
	var j := mini(floori(v), NZ - 2)
	var k := i + NX * j
	u -= i
	v -= j
	if u + v < 1.0:
		return _samples[k] * (1.0 - u - v) + _samples[k + 1] * u + _samples[k + NX] * v
	return _samples[k + NX + 1] * (u + v - 1.0) + _samples[k + NX] * (1.0 - u) + _samples[k + 1] * (1.0 - v)

static func _collider(parent: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "DryBasin"
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	var raw := _samples.duplicate()
	for j in COUNT: raw[j] /= PITCH
	var grid := HeightMapShape3D.new()
	grid.map_width = NX
	grid.map_depth = NZ
	grid.map_data = raw
	var floor_hit := CollisionShape3D.new()
	floor_hit.name = "WalkingSurface"
	floor_hit.shape = grid
	floor_hit.position = Vector3(LEFT + (NX - 1) * PITCH * .5, 0, TOP + (NZ - 1) * PITCH * .5)
	floor_hit.scale = Vector3.ONE * PITCH
	body.add_child(floor_hit)

static func _material(q: int) -> Material:
	if ResourceLoader.exists(SHADER) and FileAccess.file_exists(DUST):
		var bytes := FileAccess.get_file_as_bytes(DUST)
		if bytes.size() == 256 * 256 * 4:
			var im := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, bytes)
			im.generate_mipmaps()
			var m := ShaderMaterial.new()
			m.resource_name = "Oxide Basin | salt ribs, scree & laminae"
			m.shader = load(SHADER)
			m.set_shader_parameter(&"strata", ImageTexture.create_from_image(im))
			m.set_shader_parameter(&"fine", q > 0)
			return m
	var clay := StandardMaterial3D.new()
	clay.roughness = .90
	clay.vertex_color_use_as_albedo = true
	clay.vertex_color_is_srgb = true
	return clay

static func build(_a, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or root.has_node("OxideBasin"): return
	var land := MeshInstance3D.new()
	land.name = LAND
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(land)
	var basin := _read_relief()
	if basin:
		land.mesh = basin
		land.material_override = _material(q)
	else:
		# A partial pack should not turn every old position into a fall.
		push_error("Copper terrain pack incomplete: " + RELIEF)
		_samples.resize(COUNT)
		_samples.fill(0.)
		var pad := PlaneMesh.new()
		pad.size = Vector2((NX - 1) * PITCH, (NZ - 1) * PITCH)
		pad.center_offset = Vector3(0,0, TOP + (NZ - 1) * PITCH * .5)
		land.mesh = pad
	_collider(land)

static func quality(_app, root: Node3D, q: int) -> void:
	var land := root.get_node_or_null("OxideBasin") as MeshInstance3D
	if not land: return
	var m := land.material_override as ShaderMaterial
	if m: m.set_shader_parameter(&"fine", q > 0)
