extends RefCounted
## Only the storm's stamped metalwork. W1 in Main had 3×19 independent
## adornments just on the old puzzle casings; Art.batch needs equal colors.
## Consolidate per named fixture (NOT per level), preserving every transform,
## shadow, attachment, metal finish, label, motor, focus target and cull anchor.
const CASES:=["InsulatedLegacyCase","StormBoundaryGantry","StormEarthenGate","StormLockLattice"]

static func _static_type(obj:GeometryInstance3D)->Mesh:
	if not obj.visible or obj.material_overlay or obj.get_script() or obj.get_child_count()!=0 or not obj.get_meta_list().is_empty():return null
	if obj.visibility_range_end!=0. or obj.visibility_range_begin!=0. or obj.layers!=1 or obj.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON:return null
	var color:=obj.material_override as StandardMaterial3D
	if not color or color.resource_name!="" or color.next_pass:return null
	if color.albedo_texture or color.emission_enabled or color.normal_enabled or color.vertex_color_use_as_albedo or color.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:return null
	if color.metallic!=0. or not is_equal_approx(color.roughness,.86) or not is_equal_approx(color.metallic_specular,.22):return null
	var shape:Mesh
	if obj is MultiMeshInstance3D:
		if not obj.multimesh or obj.multimesh.use_custom_data or obj.multimesh.use_colors or obj.multimesh.visible_instance_count>=0:return null
		shape=obj.multimesh.mesh
	elif obj is MeshInstance3D:
		for i in obj.get_surface_override_material_count():
			if obj.get_surface_override_material(i):return null
		shape=obj.mesh
	return shape if shape is BoxMesh or shape is CylinderMesh else null

static func _fixture(owner:Node3D,paint:StandardMaterial3D,count:Dictionary)->void:
	var bins:Dictionary={}
	for item:Node in owner.get_children():
		if not (item is MeshInstance3D or item is MultiMeshInstance3D):continue
		var shared:=_static_type(item)
		if not shared:continue
		if not bins.has(shared):bins[shared]=[]
		bins[shared].append(item)
	for shape:Mesh in bins:
		var set_:Array=bins[shape]
		if set_.size()<=1:continue
		var capacity:=0
		for src in set_:
			capacity+=src.multimesh.instance_count if src is MultiMeshInstance3D else 1
		var bundle:=MultiMesh.new()
		bundle.transform_format=MultiMesh.TRANSFORM_3D
		bundle.use_colors=true
		bundle.mesh=shape
		bundle.instance_count=capacity
		var slot:=0
		for src in set_:
			var number:int=src.multimesh.instance_count if src is MultiMeshInstance3D else 1
			var hue:Color=src.material_override.albedo_color
			for i in number:
				var transform:Transform3D=src.transform
				if src is MultiMeshInstance3D:transform*=src.multimesh.get_instance_transform(i)
				bundle.set_instance_transform(slot,transform)
				bundle.set_instance_color(slot,hue)
				slot+=1
		var unified:=MultiMeshInstance3D.new()
		unified.multimesh=bundle
		unified.material_override=paint
		unified.name="EnamelStamp"+str(count.draws)
		owner.add_child(unified)
		count.before+=set_.size()
		count.draws+=1
		count.instances+=slot
		for src in set_:src.free()

static func install(level:Node,hub:Node3D)->Dictionary:
	var count:={"before":0,"draws":0,"instances":0}
	var paint:=StandardMaterial3D.new()
	paint.resource_name="STF • wet enamel tags / instanced metal"
	paint.albedo_color=Color.WHITE
	paint.metallic_specular=.22
	paint.roughness=.86
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	for tag:String in CASES:
		for owner in level.find_children(tag,"Node3D",true,false):_fixture(owner,paint,count)
	for hood in level.find_children("StormSequenceHousing*","Node3D",true,false):
		_fixture(hood,paint,count)
		for sub in hood.get_children():
			if sub is Node3D and not (sub is GeometryInstance3D) and not sub.get_script() and String(sub.name).begins_with("@Node3D@"):
				_fixture(sub,paint,count)
	for guide in hub.get_children():
		if guide is Node3D and String(guide.name).begins_with("@Node3D@") and not guide.get_script() and guide.find_children("*","Label3D",false,false).size()==2:
			_fixture(guide,paint,count)
	return count
