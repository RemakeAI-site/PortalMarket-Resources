extends RefCounted
## Authorised W7-only draw consolidation. Keep the exact bevelled, coloured
## objects, and never touch labels, actions, colliders or the portal driver.
## The base Art.batch() joins only one material ID at a time. Here the
## three-wayfinder and ashlar families also share their finish parameters.
static func _mount(root:Node3D, counters:Dictionary)->void:
	var sets:Dictionary={}
	for n in root.get_children():
		if not (n is MeshInstance3D or n is MultiMeshInstance3D):continue
		var m:StandardMaterial3D=n.material_override as StandardMaterial3D
		if not m or m.resource_name!="" or not n.visible:continue
		if m.albedo_texture or m.emission_enabled or m.normal_enabled or m.vertex_color_use_as_albedo or m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		if m.next_pass or n.material_overlay or n.get_child_count()>0 or n.get_script() or n.get_meta_list().size()>0:continue
		if not is_equal_approx(m.roughness,.86) or not is_equal_approx(m.metallic_specular,.22) or m.metallic!=0.:continue
		if n is MultiMeshInstance3D:
			if not n.multimesh or n.multimesh.use_colors or n.multimesh.use_custom_data or n.multimesh.visible_instance_count>=0:continue
		var shape:Mesh=n.mesh if n is MeshInstance3D else n.multimesh.mesh
		if not (shape is BoxMesh or shape is CylinderMesh or shape is TorusMesh):continue
		if n.visibility_range_end!=0. or n.layers!=1 or n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON:continue
		if not sets.has(shape):sets[shape]=[]
		sets[shape].append(n)
	for shape:Mesh in sets:
		var pieces:Array=sets[shape]
		if pieces.size()<2:continue
		var capacity:=0
		for node in pieces:capacity+=1 if node is MeshInstance3D else node.multimesh.instance_count
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=shape
		batch.instance_count=capacity
		var cursor:=0
		var near_micro:=true
		for node in pieces:
			var count:int=1 if node is MeshInstance3D else node.multimesh.instance_count
			var hue:Color=node.material_override.albedo_color
			for i in count:
				var frame:Transform3D=node.transform
				if node is MultiMeshInstance3D:frame=frame*node.multimesh.get_instance_transform(i)
				batch.set_instance_transform(cursor,frame)
				batch.set_instance_color(cursor,hue)
				if frame.basis.get_scale().length_squared()>.023:near_micro=false
				cursor+=1
		var coat:StandardMaterial3D=pieces[0].material_override.duplicate() as StandardMaterial3D
		coat.resource_name="Sunken | dry mineral signs"
		coat.albedo_color=Color.WHITE
		coat.vertex_color_use_as_albedo=true
		coat.vertex_color_is_srgb=true
		var merged:=MultiMeshInstance3D.new()
		merged.name="Wayfinding"+str(counters.draws)
		merged.material_override=coat
		merged.multimesh=batch
		if near_micro:merged.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(merged)
		counters.draws+=1
		counters.before+=pieces.size()
		counters.instances+=capacity
		counters.tiny+=int(near_micro)
		for node in pieces:node.free()

static func install(world:Node3D,level:Node3D)->Dictionary:
	var counts:={"draws":0,"before":0,"instances":0,"tiny":0}
	for child in world.get_children():
		if not child is Node3D or child.get_script() or not String(child.name).begins_with("@Node3D@"):continue
		var labels:=child.find_children("*","Label3D",false,false)
		if labels.size()==2:_mount(child,counts)
	var gate:=level.find_child("SaltGateReturn",true,false) as Node3D
	if gate:_mount(gate,counts)
	return counts
