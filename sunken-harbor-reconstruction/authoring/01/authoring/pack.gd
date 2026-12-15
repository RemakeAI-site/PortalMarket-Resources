extends SceneTree
# Convert original procedural source into standard Godot binary ArrayMesh
# resources. The browser never parses editor files or fabricates vertices.
func _initialize() -> void:
	var info: Array = JSON.parse_string(FileAccess.get_file_as_string("res://qa/shelf.json"))
	var dat := FileAccess.open("res://qa/shelf.tmp",FileAccess.READ)
	var kit := Resource.new()
	var meshes := []
	var shapes := {}
	for row: Dictionary in info:
		var n := int(row.vertices)
		var t := int(row.triangles)
		var m := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = dat.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = dat.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_COLOR] = dat.get_buffer(n*16).to_color_array()
		arr[Mesh.ARRAY_TEX_UV] = dat.get_buffer(n*8).to_vector2_array()
		arr[Mesh.ARRAY_INDEX] = dat.get_buffer(t*12).to_int32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		m.resource_name = row.name
		meshes.append(m)
		if int(row.hit)>0:
			var collision := ConcavePolygonShape3D.new()
			collision.backface_collision = false
			collision.set_faces(dat.get_buffer(int(row.hit)*36).to_vector3_array())
			shapes[row.name]=collision
	assert(dat.get_position()==dat.get_length())
	kit.resource_name = "Pilot Rock | limestone arches and intertidal marl"
	kit.set_meta(&"tiles",meshes)
	kit.set_meta(&"reefs",shapes)
	var code := ResourceSaver.save(kit,"res://scripts/sun_terrain_karst.res",ResourceSaver.FLAG_COMPRESS)
	print("SUN_TERRAIN cooked ",meshes.size()," mesh tiles; ",shapes.size()," reef collision shells; result=",code)
	quit(code)
