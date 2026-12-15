extends SceneTree
# Load the author's little-endian position/normal/colour/UV/index streams.
# Storing heights in the same native resource prevents mixed generations.
func _init() -> void:
	var f := FileAccess.open("res://.local/basin.dat", FileAccess.READ)
	var mesh := ArrayMesh.new()
	mesh.resource_name = "Oxide Basin | river of salt, great west arch and ore viaduct"
	mesh.set_meta(&"arroyo", f.get_buffer(105 * 97 * 4).to_float32_array())
	var nv := f.get_32()
	var ni := f.get_32()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
	data[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
	data[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
	data[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
	data[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	assert(f.get_position() == f.get_length())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var err := ResourceSaver.save(mesh, "res://scripts/cpr_terrain_basin.res", ResourceSaver.FLAG_COMPRESS)
	print("Oxide Basin: ", nv, " vertices, ", ni/3, " faces. ", error_string(err))
	quit(err)
