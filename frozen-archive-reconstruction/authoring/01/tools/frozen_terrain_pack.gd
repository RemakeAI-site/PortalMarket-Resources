extends SceneTree

# Reserialise the author's little-endian geometry into a native compressed
# ArrayMesh. Source streams and this tool do not ship with the game.
func _init() -> void:
	var stream := FileAccess.open("res://.local/frozen_terrain_raw.dat", FileAccess.READ)
	var mesh := ArrayMesh.new()
	mesh.resource_name = "Janus | tarn, hanging valley, glacier and horn ridges"
	mesh.set_meta(&"janus_heights", stream.get_buffer(97*93*4).to_float32_array())
	var vertices := stream.get_32()
	var indices := stream.get_32()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = stream.get_buffer(vertices * 12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = stream.get_buffer(vertices * 12).to_vector3_array()
	arrays[Mesh.ARRAY_COLOR] = stream.get_buffer(vertices * 16).to_color_array()
	arrays[Mesh.ARRAY_TEX_UV] = stream.get_buffer(vertices * 8).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = stream.get_buffer(indices * 4).to_int32_array()
	assert(stream.get_position() == stream.get_length())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var result := ResourceSaver.save(mesh, "res://scripts/frozen_terrain_relief.res", ResourceSaver.FLAG_COMPRESS)
	print("frozen terrain bake: ", vertices, " vertices, ", indices/3, " triangles; ", error_string(result))
	quit(result)
