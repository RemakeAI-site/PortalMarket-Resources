extends SceneTree
# Baking only: shader parameters live in the scene, never in a shared resource.
func _initialize()->void:
	var rows:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://qa/raw/placements.json"))
	var raw:=FileAccess.open("res://qa/raw/moulds.bin",FileAccess.READ)
	var grain:=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,raw.get_buffer(65536))
	grain.generate_mipmaps()
	var tiles:Dictionary={}
	var reeds:Dictionary={}
	var kit:=Resource.new()
	for j:int in raw.get_16():
		var key:=raw.get_buffer(raw.get_8()).get_string_from_ascii()
		var v:=raw.get_32()
		var n:=raw.get_32()
		var l:=raw.get_32()
		var mesh:=ArrayMesh.new()
		mesh.resource_name=key
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=raw.get_buffer(v*12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL]=raw.get_buffer(v*12).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV]=raw.get_buffer(v*8).to_vector2_array()
		arr[Mesh.ARRAY_TEX_UV2]=raw.get_buffer(v*8).to_vector2_array()
		arr[Mesh.ARRAY_INDEX]=raw.get_buffer(n*4).to_int32_array()
		var lod:={}
		if l>0: lod[.0115]=raw.get_buffer(l*4).to_int32_array()
		# Chart and normals retain sub-mm tolerances. No geometry built at runtime.
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],lod,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		if key not in rows:
			tiles[key]=mesh
			continue
		var clusters:={}
		for r:Array in rows[key]:
			var p:=Vector3(r[0],r[1],r[2])
			var name_:=key+"_%02d_%02d"%[floori((p.x+26.)/13.),floori((p.z+35.)/12.)]
			if not name_ in clusters:clusters[name_]=[]
			clusters[name_].append(Transform3D(Basis(Vector3.UP,r[3])*Basis.from_scale(Vector3(r[4],r[5],r[4])),p))
		for name_:String in clusters:
			# The headless rendering server discards MultiMesh transforms on
			# import. Keep exact 3x4 rows; a single upload per patch in ID8.
			var chunk:=PackedFloat32Array()
			var bounds:=AABB()
			for t:Transform3D in clusters[name_]:
				var leaf_box:=t*mesh.get_aabb()
				bounds=leaf_box if chunk.is_empty() else bounds.merge(leaf_box)
				var axis:=t.basis
				chunk.append_array(PackedFloat32Array([
					axis.x.x,axis.y.x,axis.z.x,t.origin.x,
					axis.x.y,axis.y.y,axis.z.y,t.origin.y,
					axis.x.z,axis.y.z,axis.z.z,t.origin.z]))
			reeds[name_]=[mesh,chunk,bounds.grow(.095)]
	if raw.get_position()!=raw.get_length():
		push_error("STF 03 invalid authoring stream")
		quit(3)
		return
	kit.resource_name="Грозовой Предел / После дождя"
	kit.set_meta(&"banks",tiles)
	kit.set_meta(&"reeds",reeds)
	kit.set_meta(&"grain",grain)
	var result:=ResourceSaver.save(kit,"res://qa/raw/weald.res",ResourceSaver.FLAG_COMPRESS)
	if result==OK:result=DirAccess.rename_absolute("res://qa/raw/weald.res","res://scripts/stf_micro_weald.res")
	print("STF 03 ",tiles.size()," cut banks, ",reeds.size()," instanced gardens; status ",result)
	quit(result)
