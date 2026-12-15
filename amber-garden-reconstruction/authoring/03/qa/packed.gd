extends SceneTree
# Confirm clearance on the final Godot-compressed ArrayMesh, not just author XYZ.
func _initialize()->void:
	var area:=Node3D.new()
	var lib:=load("res://scripts/amg_micro.gd") as Script
	var body:Node3D=lib.build(null,area,2,Callable())
	var ink:ShaderMaterial=body.get_child(0).material_override
	var n:=0
	var min_gap:=INF
	for tile:MeshInstance3D in body.get_children():
		var surf:Array=tile.mesh.surface_get_arrays(0)
		var uv:PackedVector2Array=surf[Mesh.ARRAY_TEX_UV]
		var xyz:PackedVector3Array=surf[Mesh.ARRAY_VERTEX]
		var ix:PackedInt32Array=surf[Mesh.ARRAY_INDEX]
		for i in range(0,ix.size(),3):
			var a:Vector3=xyz[ix[i]]+tile.position
			var b:Vector3=xyz[ix[i+1]]+tile.position
			var c:Vector3=xyz[ix[i+2]]+tile.position
			if minf(minf(a.z,b.z),c.z)>11.63 or maxf(maxf(a.z,b.z),c.z)<-13.43:continue
			n+=1
			var gap:=maxf(minf(minf(a.x,b.x),c.x),-maxf(maxf(a.x,b.x),c.x))
			for j in 3:assert(uv[ix[i+j]].y<=1.001)
			min_gap=minf(min_gap,gap)
	var wind:=.019*.73*1.42*.98*1.001*1.001
	print("AMG03_COMPRESSED triangles_in_lane_z=",n," min_gap=",min_gap," wind_max_x=",wind," clear=",min_gap-wind)
	assert(min_gap-wind>1.42)
	body.call("set_cultivation",{"irrigating":true})
	assert(ink.get_shader_parameter("irrigation")==true)
	body.call("set_cultivation",{"irrigating":false})
	assert(ink.get_shader_parameter("irrigation")==false)
	lib.quality(null,body,-2)
	assert(ink.get_shader_parameter("fine")==false)
	lib.quality(null,body,99)
	assert(ink.get_shader_parameter("fine")==true)
	area.free()
	print("AMG03_PACKED_PASS")
	quit()
