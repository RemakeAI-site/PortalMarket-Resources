extends SceneTree
const ATLAS:="res://qa/cpr_foundry_atlas.bin"
func _initialize()->void:
	call_deferred("_start")
func _start()->void:
	var file := FileAccess.open(ATLAS,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="CF01":
		push_error("Missing Forge data: "+ATLAS)
		return
	var count := file.get_32()
	if count<66000 or count>32000000: return
	var bytes := file.get_buffer(file.get_length()-8).decompress(count,FileAccess.COMPRESSION_DEFLATE)
	file.close()
	if bytes.size()!=count: return
	var stream := StreamPeerBuffer.new()
	stream.data_array = bytes
	var img := Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,stream.get_data(262144)[1])
	img.generate_mipmaps()
	
	var batch:={}
	for j in stream.get_u16():
		var key := stream.get_string(stream.get_u8())
		var v := stream.get_u32()
		var i := stream.get_u32()
		var l := stream.get_u32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = stream.get_data(12*v)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = stream.get_data(12*v)[1].to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = stream.get_data(8*v)[1].to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = stream.get_data(8*v)[1].to_vector2_array()
		a[Mesh.ARRAY_INDEX] = stream.get_data(4*i)[1].to_int32_array()
		var lod := {}
		if l>0: lod[.021] = stream.get_data(4*l)[1].to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.resource_name = "Great Copper Forge / "+key
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lod)
		batch[key]=mesh
	var kit:=Resource.new()
	kit.resource_name="Great Copper Forge • industrial castings"
	kit.set_meta("meshes",batch)
	kit.set_meta("grain",img)
	var result:=ResourceSaver.save(kit,"res://scripts/cpr_foundry_atlas.res",ResourceSaver.FLAG_COMPRESS)
	print("Stored ",batch.size()," meshes ",result)
	quit(result)
