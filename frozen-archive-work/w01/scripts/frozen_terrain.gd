extends RefCounted

## Frozen Archive • the Janus caldera.
## The valley, gorge and three distant ranges are authored offline; this
## script never tessellates them on entry. The interactive surface is an
## exact subset of the same height field, including on the fast renderer.
const RELIEF := "res://scripts/frozen_terrain_relief.res"
const FINISH := "res://scripts/frozen_terrain.gdshader"
const SNOW := "res://scripts/frozen_terrain_snow.bin"
const LEFT := -24.0
const TOP := -31.0
const PITCH := 0.5
const NX := 97
const NZ := 93
const COUNT := NX * NZ
const ID := &"JanusCaldera"
static var _y := PackedFloat32Array()

static func _relief() -> ArrayMesh:
	if not ResourceLoader.exists(RELIEF): return null
	var relief := load(RELIEF) as ArrayMesh
	if not relief or not relief.has_meta(&"janus_heights"): return null
	if _y.is_empty(): _y = relief.get_meta(&"janus_heights")
	if _y.size() != COUNT: return null
	return relief

## Match the NE–SW triangle split of HeightMapShape3D, not a bilinear
## approximation. Assets anchored before build() can use the same sampler.
static func height(x: float, z: float) -> float:
	if _y.size() != COUNT and not _relief(): return 0.0
	var u := clampf((x - LEFT) / PITCH, 0.0, NX - 1.0)
	var v := clampf((z - TOP) / PITCH, 0.0, NZ - 1.0)
	var i := mini(NX - 2, floori(u))
	var j := mini(NZ - 2, floori(v))
	u -= i
	v -= j
	var k := j * NX + i
	if u + v <= 1.0:
		return _y[k] * (1.0 - u - v) + _y[k + 1] * u + _y[k + NX] * v
	return _y[k + NX + 1] * (u + v - 1.0) + _y[k + 1] * (1.0 - v) + _y[k + NX] * (1.0 - u)

static func _bed(parent: Node3D) -> void:
	var bed := StaticBody3D.new()
	bed.name = "ValleyBed"
	bed.collision_layer = 1
	bed.collision_mask = 0
	parent.add_child(bed)
	var elevations := PackedFloat32Array()
	elevations.resize(COUNT)
	for k in COUNT: elevations[k] = _y[k] / PITCH
	var hm := HeightMapShape3D.new()
	hm.map_width = NX
	hm.map_depth = NZ
	hm.map_data = elevations
	var hit := CollisionShape3D.new()
	hit.name = "Snowpack"
	hit.shape = hm
	hit.position = Vector3(LEFT + (NX - 1) * PITCH * 0.5, 0.0, TOP + (NZ - 1) * PITCH * 0.5)
	hit.scale = Vector3.ONE * PITCH
	bed.add_child(hit)

static func _skin(q: int) -> Material:
	if ResourceLoader.exists(FINISH) and FileAccess.file_exists(SNOW):
		var raw := FileAccess.get_file_as_bytes(SNOW)
		if raw.size() == 256 * 256 * 4:
			var atlas := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, raw)
			atlas.generate_mipmaps()
			var skin := ShaderMaterial.new()
			skin.resource_name = "Janus | sastrugi, striated slate and blue firn"
			skin.shader = load(FINISH)
			skin.set_shader_parameter("powder", ImageTexture.create_from_image(atlas))
			skin.set_shader_parameter("fine", q > 0)
			return skin
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return mat

static func build(_a, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or root.has_node("JanusCaldera"): return
	var land := MeshInstance3D.new()
	land.name = ID
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(land)
	var relief := _relief()
	if not relief:
		# Broken/missing optional pack: never allow the player to fall forever.
		push_error("Frozen Archive terrain pack incomplete: " + RELIEF)
		_y.resize(COUNT)
		_y.fill(0.0)
		var fallback := PlaneMesh.new()
		fallback.size = Vector2((NX - 1) * PITCH, (NZ - 1) * PITCH)
		fallback.center_offset = Vector3(0, 0, TOP + (NZ - 1) * PITCH * 0.5)
		land.mesh = fallback
	else:
		land.mesh = relief
		land.material_override = _skin(q)
	_bed(land)

static func quality(_app, root: Node3D, q: int) -> void:
	var land := root.get_node_or_null("JanusCaldera") as MeshInstance3D
	if not land: return
	var skin := land.material_override as ShaderMaterial
	if skin: skin.set_shader_parameter("fine", q > 0)
