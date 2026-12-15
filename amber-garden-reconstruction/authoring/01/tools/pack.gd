extends SceneTree
# Standard compressed ArrayMeshes with engine-selected LODs. No runtime
# construction of paths, overlays, height maps, normals or collision soup.
func _initialize()->void:
	var notes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://qa/bake.json"))
	var raw:=FileAccess.open("res://qa/bake.tmp",FileAccess.READ)
	var kit:=Resource.new()
	var scenery:Array=[]
	var shapes:Dictionary={}
	for meta:Dictionary in notes.mesh:
		var n:=int(meta.n)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=raw.get_buffer(n*12).to_vector3_array()
		data[Mesh.ARRAY_NORMAL]=raw.get_buffer(n*12).to_vector3_array()
		data[Mesh.ARRAY_COLOR]=raw.get_buffer(n*16).to_color_array()
		data[Mesh.ARRAY_TEX_UV]=raw.get_buffer(n*8).to_vector2_array()
		data[Mesh.ARRAY_INDEX]=raw.get_buffer(int(meta.tri[0])*12).to_int32_array()
		var lod:Dictionary={}
		for i in range(1,meta.tri.size()):
			lod[float(meta.dist[i-1])]=raw.get_buffer(int(meta.tri[i])*12).to_int32_array()
		var tile:=ArrayMesh.new()
		var flags:=0
		if not String(meta.name).begins_with("AmberRibbedSpan"):
			var tangents:=PackedFloat32Array()
			tangents.resize(n*4)
			for i in n:
				var normal:Vector3=data[Mesh.ARRAY_NORMAL][i]
				var axis:=normal.cross(Vector3.BACK if absf(normal.z)<.9 else Vector3.RIGHT).normalized()
				tangents[i*4]=axis.x
				tangents[i*4+1]=axis.y
				tangents[i*4+2]=axis.z
				tangents[i*4+3]=1.
			data[Mesh.ARRAY_TANGENT]=tangents
			flags=Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		tile.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lod,flags)
		tile.resource_name=meta.name
		scenery.append([tile,int(meta.minimum),float(meta.maximum),bool(meta.shadow)])
	for meta:Dictionary in notes.collision:
		var shell:=ConcavePolygonShape3D.new()
		shell.backface_collision=meta.name not in ["AmberSoftMarl"]
		shell.set_faces(raw.get_buffer(int(meta.n)*36).to_vector3_array())
		if meta.name!="AmberSoftMarl":shapes[meta.name]=shell
	assert(raw.get_position()==raw.get_length())
	kit.resource_name="Amber Garden | The two ways of the root"
	kit.set_meta(&"contours",scenery)
	kit.set_meta(&"hulls",shapes)
	var code:=ResourceSaver.save(kit,"res://scripts/amg_terrain_relief.res",ResourceSaver.FLAG_COMPRESS)
	print("Amber relief | ",scenery.size()," meshes / ",shapes.size()," statics / save code ",code)
	quit(code)
