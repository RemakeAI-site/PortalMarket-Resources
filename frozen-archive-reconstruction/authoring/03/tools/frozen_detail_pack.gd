extends SceneTree
# Baking only; use a disposable copy with terrain and the matching .res.
func _init() -> void:
	var path := OS.get_cmdline_user_args()[0].path_join("frozen_detail_work.bin")
	if "--floor" in OS.get_cmdline_user_args():
		var input := load("res://scripts/frozen_terrain_relief.res")
		var ground: PackedFloat32Array = input.get_meta(&"janus_heights")
		assert(ground.size()==97*93)
		var write := FileAccess.open(path,FileAccess.WRITE)
		write.store_buffer(ground.to_byte_array())
		write.close()
		quit()
		return
	var f := FileAccess.open(path,FileAccess.READ)
	var kit := Resource.new()
	kit.resource_name="Traces of the last ice survey"
	var samples := f.get_32()
	kit.set_meta(&"tie_points",f.get_buffer(samples*12).to_vector3_array())
	var im:=Image.create_from_data(256,192,false,Image.FORMAT_RGBA8,f.get_buffer(256*192*4))
	im.generate_mipmaps()
	kit.set_meta(&"imprint",ImageTexture.create_from_image(im))
	var meshes: Array[ArrayMesh] = []
	for i in f.get_32():
		var mesh := ArrayMesh.new()
		mesh.resource_name=f.get_buffer(f.get_32()).get_string_from_ascii()
		var n:=f.get_32()
		var high:=f.get_32()
		var far:=f.get_32()
		var arrays: Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
		if mesh.resource_name.begins_with("Trace"):
			arrays[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX]=f.get_buffer(high*4).to_int32_array()
		var lods: Dictionary={}
		if far>0:
			lods[0.011]=f.get_buffer(far*4).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
		meshes.append(mesh)
	assert(f.get_position()==f.get_length())
	kit.set_meta(&"meshes",meshes)
	var result:=ResourceSaver.save(kit,"res://scripts/frozen_detail_survey.res",ResourceSaver.FLAG_COMPRESS)
	print("frozen detail | ",meshes.size()," regional batches | ",error_string(result))
	quit(result)
