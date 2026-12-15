extends SceneTree
# Bake the hand-indexed patches into a lazy-load Godot resource. No third-party
# format or Python dependencies in the actual game. Do this in a private copy.
func _initialize()->void:
	var folder:=OS.get_cmdline_user_args()[0]
	var desc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("loom.json")))
	var stream:=FileAccess.open(folder.path_join("loom.data"),FileAccess.READ)
	var library:={}
	var compression:=OS.get_cmdline_user_args().find("--plain")==-1
	for part:Dictionary in desc.parts:
		var attr:=[]
		attr.resize(Mesh.ARRAY_MAX)
		var count:=int(part.count)
		var pos:=PackedVector3Array()
		var norms:=PackedVector3Array()
		var tangents:=PackedFloat32Array()
		var paint:=PackedColorArray()
		var tex:=PackedVector2Array()
		pos.resize(count)
		norms.resize(count)
		tangents.resize(count*4)
		paint.resize(count)
		tex.resize(count)
		var p:=stream.get_buffer(count*12).to_float32_array()
		var n:=stream.get_buffer(count*12).to_float32_array()
		var c:=stream.get_buffer(count*16).to_float32_array()
		var uv:=stream.get_buffer(count*8).to_float32_array()
		for j in count:
			var u:=j*3
			var w:=j*4
			pos[j]=Vector3(p[u],p[u+1],p[u+2])
			norms[j]=Vector3(n[u],n[u+1],n[u+2])
			var tangent:Vector3=norms[j].cross(Vector3.UP if absf(norms[j].y)<.91 else Vector3.RIGHT).normalized()
			tangents[w]=tangent.x
			tangents[w+1]=tangent.y
			tangents[w+2]=tangent.z
			tangents[w+3]=1.
			paint[j]=Color(c[w],c[w+1],c[w+2],c[w+3])
			tex[j]=Vector2(uv[j*2],uv[j*2+1])
		attr[Mesh.ARRAY_VERTEX]=pos
		attr[Mesh.ARRAY_NORMAL]=norms
		if compression:attr[Mesh.ARRAY_TANGENT]=tangents
		attr[Mesh.ARRAY_COLOR]=paint
		attr[Mesh.ARRAY_TEX_UV]=tex
		var lods:Dictionary={}
		for j in part.indices.size():
			var idx:=stream.get_buffer(int(part.indices[j])*4).to_int32_array()
			if j==0:attr[Mesh.ARRAY_INDEX]=idx
			else:lods[float(part.edges[j-1])]=idx
		var piece:=ArrayMesh.new()
		piece.resource_name=part.label
		piece.set_meta(&"counts",part.indices)
		piece.set_meta(&"role",part.role)
		piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attr,[],lods,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if compression else 0)
		assert(piece.get_surface_count()==1)
		library[part.label]=piece
	assert(stream.get_position()==stream.get_length())
	var kit:=Resource.new()
	kit.resource_name="Янтарный Сад · Долина колоколов"
	kit.set_meta(&"parts",library)
	for key:String in ["names","heights","tips","crowns","bells","hangs","roots"]:
		kit.set_meta(key,desc[key])
	var grain:=FileAccess.get_file_as_bytes(folder.path_join("pigment.rgba"))
	assert(grain.size()==192*192*4)
	kit.set_meta(&"pigment",grain)
	var path:="res://scripts/amg_botany_fables.res"
	var result:=ResourceSaver.save(kit,path,ResourceSaver.FLAG_COMPRESS)
	print("AMG02_PACK status=",result," parts=",library.size()," bytes=",FileAccess.open(path,FileAccess.READ).get_length())
	quit(result)

