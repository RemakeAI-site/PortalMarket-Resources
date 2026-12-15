extends SceneTree
# Standard compressed ArrayMesh and shape resources, no per-frame meshing.
func _initialize() -> void:
	var doc: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://qa/mesh.json"))
	var raw := FileAccess.open("res://qa/mesh.tmp",FileAccess.READ)
	var kit := Resource.new()
	var tiles := []
	var shapes := {}
	for info: Dictionary in doc.tiles:
		var n := int(info.vertices)
		var t := int(info.triangles)
		var mesh := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = raw.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = raw.get_buffer(n*12).to_vector3_array()
		arr[Mesh.ARRAY_COLOR] = raw.get_buffer(n*16).to_color_array()
		arr[Mesh.ARRAY_TEX_UV] = raw.get_buffer(n*8).to_vector2_array()
		arr[Mesh.ARRAY_INDEX] = raw.get_buffer(t*12).to_int32_array()
		var lods:Dictionary={}
		var limits: Array=[.024,.053] if str(info.name).begins_with("Cliff") else [.011,.024]
		for level in info.lods.size():
			var count:=int(info.lods[level])
			lods[limits[level]]=raw.get_buffer(count*12).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],lods)
		if lods.size()>0:mesh.set_meta(&"contours",info.lods)
		mesh.resource_name=info.name
		tiles.append(mesh)
	for obj: Dictionary in doc.shapes:
		var shell := ConcavePolygonShape3D.new()
		shell.backface_collision = String(obj.name)=="StormCaveShell"
		shell.set_faces(raw.get_buffer(int(obj.triangles)*36).to_vector3_array())
		shapes[obj.name]=shell
	assert(raw.get_position()==raw.get_length())
	kit.resource_name="Грозовой Предел | Ступени Ветра"
	kit.set_meta(&"faces",tiles)
	kit.set_meta(&"shapes",shapes)
	var code := ResourceSaver.save(kit,"res://qa/cuesta.res",ResourceSaver.FLAG_COMPRESS)
	if code==OK:code=DirAccess.rename_absolute("res://qa/cuesta.res","res://scripts/stf_terrain_cuesta.res")
	print("STF 01 | ",tiles.size()," contour meshes, ",shapes.size()," static surfaces, status ",code)
	quit(code)
