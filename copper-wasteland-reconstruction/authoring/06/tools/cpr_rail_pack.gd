extends SceneTree
## Bake mesh buffers once on the authoring computer instead of indexing,
## converting and uploading raw arrays during game entry.
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var f:=FileAccess.open(args[0],FileAccess.READ)
	assert(f.get_buffer(4).get_string_from_ascii()=="CR06")
	var length:=f.get_32()
	var stream:=StreamPeerBuffer.new()
	stream.data_array=f.get_buffer(f.get_length()-8).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	var pack:=Resource.new()
	pack.set_meta(&"weathering",stream.get_var(false))
	pack.set_meta(&"route",stream.get_var(false))
	var parts:Array[ArrayMesh]=[]
	var tri:=0
	for i in stream.get_u32():
		assert(i==stream.get_u32())
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:
			arrays[channel]=stream.get_var(false)
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		tri+=int(arrays[Mesh.ARRAY_INDEX].size()/3)
		parts.append(mesh)
	pack.set_meta(&"castings",parts)
	pack.set_meta(&"triangles",tri)
	assert(ResourceSaver.save(pack,args[1],ResourceSaver.FLAG_COMPRESS)==OK)
	print("RAIL offline res bytes=",FileAccess.get_file_as_bytes(args[1]).size())
	for k in 3:
		var begin:=Time.get_ticks_usec()
		var fresh:=ResourceLoader.load(args[1],"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		var read_us:=Time.get_ticks_usec()-begin
		var meshes:Array=fresh.get_meta(&"castings")
		assert(meshes.size()==parts.size())
		assert(fresh.get_meta(&"triangles")==tri)
		print("RAIL cold decode us=",read_us," meshes=",parts.size()," tri=",tri)
	quit()
