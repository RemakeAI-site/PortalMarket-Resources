extends SceneTree
const ATLAS:="res://authoring/impulse.bin"
func _initialize()->void:
	call_deferred("_start")
func _start()->void:
	var file := FileAccess.open(ATLAS,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="STF7":
		push_error("Missing Impulse baking: "+ATLAS)
		return
	var count := file.get_32()
	if count<66000 or count>64000000: return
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
		if l>0: lod[.016] = stream.get_data(4*l)[1].to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.resource_name = "Storm Frontier / "+key
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lod)
		batch[key]=mesh
	var kit:=Resource.new()
	kit.resource_name="Импульс • Сердце Грозы"
	kit.set_meta("meshes",batch)
	kit.set_meta("grain",img)
	kit.set_meta("solids",JSON.parse_string(FileAccess.get_file_as_string("res://authoring/solids.json")))
	var result:=ResourceSaver.save(kit,"res://scripts/stf_station_forms.res",ResourceSaver.FLAG_COMPRESS)
	print("Stored ",batch.size()," meshes ",result)
	quit(result)
