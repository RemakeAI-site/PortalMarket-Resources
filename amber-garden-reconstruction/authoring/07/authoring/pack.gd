extends SceneTree
# Baking on headless uses indexed ArrayMesh, not multi-instance state.
func _init()->void:
	var directory:Array=JSON.parse_string(FileAccess.get_file_as_string("res://authoring/shapes.json"))
	var file:=FileAccess.open("res://authoring/shapes.bin",FileAccess.READ)
	var kit:=Resource.new()
	var shapes:Array=[]
	for row:Array in directory:
		var nv:=int(row[1]);var nt:=int(row[2])
		var data:=file.get_buffer(nv*14*4).to_float32_array()
		var ix:=file.get_buffer(nt*3*4).to_int32_array()
		var geom:Array=[]
		var v:=PackedVector3Array()
		var normals:=PackedVector3Array()
		var pigment:=PackedColorArray()
		var uv:=PackedVector2Array()
		var uv2:=PackedVector2Array()
		geom.resize(Mesh.ARRAY_MAX)
		for j in nv:
			var k:=14*j
			v.append(Vector3(data[k],data[k+1],data[k+2]))
			normals.append(Vector3(data[k+3],data[k+4],data[k+5]))
			pigment.append(Color(data[k+6],data[k+7],data[k+8],data[k+9]))
			uv.append(Vector2(data[k+10],data[k+11]))
			uv2.append(Vector2(data[k+12],data[k+13]))
		geom[Mesh.ARRAY_VERTEX]=v
		geom[Mesh.ARRAY_NORMAL]=normals
		geom[Mesh.ARRAY_COLOR]=pigment
		geom[Mesh.ARRAY_TEX_UV]=uv
		geom[Mesh.ARRAY_TEX_UV2]=uv2
		geom[Mesh.ARRAY_INDEX]=ix
		var mesh:=ArrayMesh.new()
		mesh.resource_name=str(row[0])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,geom)
		shapes.append(mesh)
	assert(file.get_position()==file.get_length() and shapes.size()==14)
	file.close()
	kit.set_meta(&"flight_shapes",shapes)
	var err:=ResourceSaver.save(kit,"res://scripts/amg_fauna_codex.res",ResourceSaver.FLAG_COMPRESS)
	quit(0 if err==OK else 1)
