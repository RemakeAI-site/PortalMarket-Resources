extends RefCounted

## Eastern icefall. One watertight, sculpted shell around the Heart chamber,
## a glacial spillway and the crooked north reliquary. This package is loaded
## only with Archive ID 5. All authored coordinates are in the terrain frame.
const DATA := "res://scripts/frozen_glacier.bin"
const ROOT := "GreatGlacier"
const HEART := Vector3(18.14, 3.80, -7.04)
const SAMPLES := [Vector3(18.45, .085, -3.85), Vector3(18.35, .085, -11.2)]
const SOUTH := Vector2(13., .7)
const WEST := Vector2(11., -7.)
const NORTH := Vector2(16.5, -15.8)
const CROSSING := Vector2(15.5, -9.6)
const NAMES := ["HollowIcefall", "PressureFloor", "HeartOfTheGlacier", "ViewingGallery", "AncientCompass", "GlacialCurtain", "BlueNeedles", "GlacierRind", "ColdBleed"]
const MASK_SIZE := Vector2i(135, 195)
const MASK_MIN := Vector2(9.75,-17.25)

static func build(_a, root:Node3D, q:int, height:Callable) -> void:
	if not is_instance_valid(root) or root.has_node(ROOT): return
	var t := Time.get_ticks_usec()
	var file := FileAccess.open(DATA, FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "FGA1":
		push_error("Missing or incompatible frozen_glacier.bin")
		return
	var length := file.get_32()
	if length < 1 or length > 12582912:
		push_error("Invalid glacier mesh header")
		return
	file.seek(8 + MASK_SIZE.x * MASK_SIZE.y)
	var buffer := file.get_buffer(file.get_length() - file.get_position()).decompress(length, FileAccess.COMPRESSION_DEFLATE)
	file.close()
	if buffer.size() != length: return
	var gl := Node3D.new()
	gl.name = ROOT
	root.add_child(gl)
	# The surrounding terrain and both sampling pads share the same datum.
	if height.is_valid():
		var bed = height.call(SOUTH.x,SOUTH.y)
		if bed is float or bed is int: gl.position.y = float(bed)
		elif bed is Vector3: gl.position.y = bed.y
	var cursor := StreamPeerBuffer.new()
	cursor.data_array = buffer
	var tri_count := 0
	var mat_cache := {}
	var groups := cursor.get_u32()
	for i in groups:
		var id := cursor.get_u32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for j in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			arrays[j] = cursor.get_var(false)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var part := MeshInstance3D.new()
		part.name = NAMES[id]
		mesh.resource_name = part.name
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := 0 if id < 7 else (1 if id == 7 else 2)
		if not mat_cache.has(m):
			var sh := Shader.new()
			sh.code = [ICE, GLAZE, VENTS][m]
			var mat := ShaderMaterial.new()
			mat.shader = sh
			mat.resource_name = ["Flow ice and enamel", "Blue ice rind", "Cold bleed"][m]
			mat_cache[m] = mat
		part.material_override = mat_cache[m]
		tri_count += int(arrays[Mesh.ARRAY_INDEX].size() / 3)
		gl.add_child(part)
	var walls := StaticBody3D.new()
	walls.name = "GlacierCollision"
	gl.add_child(walls)
	var surfaces:PackedVector3Array = cursor.get_var(false)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(surfaces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	walls.add_child(collider)
	gl.set_meta(&"glacier_triangles",tri_count)
	gl.set_meta(&"glacier_collision_faces",int(surfaces.size()/3))
	quality(_a,root,q)
	gl.set_meta(&"glacier_build_us",Time.get_ticks_usec()-t)

static func quality(_a,root:Node3D,q:int) -> void:
	var gl := root.get_node_or_null(ROOT)
	if not gl: return
	for part in gl.get_children():
		if not part is MeshInstance3D: continue
		var mat := part.material_override as ShaderMaterial
		if part.name == &"HollowIcefall":
			mat.set_shader_parameter(&"fine",q > 0)
		if part.name == &"ColdBleed":
			part.visible = q > 0
			part.visibility_range_end = 17. if q > 1 else 12.
		if part.name == &"BlueNeedles": part.visibility_range_end = [13.,21.,32.][clampi(q,0,2)]

## Save migration checks one indexed, pre-dilated occupancy cell, not a
## bounding box. Keep legitimate in-cave saves including the north exit.
static func safe_spawn(pos:Vector2) -> bool:
	var cell := Vector2i(((pos - MASK_MIN) * 10.).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= MASK_SIZE.x or cell.y >= MASK_SIZE.y: return true
	var file := FileAccess.open(DATA, FileAccess.READ)
	if not file: return false
	file.seek(8 + cell.y * MASK_SIZE.x + cell.x)
	return file.get_8() == 0
