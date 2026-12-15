extends RefCounted
## Local static assembly optimizer. One small opaque draw per rigid fixture.
## The source still owns every moving action, label, collision and rich finish.
## Mismatched revisions keep the original geometry instead of a partial bake.
const KIT:="res://scripts/amg_motion_inlays.res"
const FIXED:=["AmberGoldenGate","AmberBarkInlay","AmberOriginalValve*","AmberSeedVaultFrame","AmberClosedVault","AmberValveInstructions","LivingAmberCabinet"]
const MESHES:=["BoxMesh","CylinderMesh","SphereMesh","TorusMesh"]
var _atlas:Dictionary={}
var _metal:StandardMaterial3D
var _grade:=2
var _sources:Dictionary={}
var stats:={"before":0,"after":0,"instances":0,"mismatch":0,"lod":0}

static func shape(src:GeometryInstance3D)->Mesh:
	if not src.visible or src.get_script() or src.layers!=1 or src.get_child_count()!=0 or src.material_overlay or not src.get_meta_list().is_empty():return null
	if src.visibility_range_begin!=0. or src.visibility_range_end!=0. or src.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON:return null
	var finish:=src.material_override as StandardMaterial3D
	if not finish or finish.resource_name!="" or finish.next_pass or finish.albedo_texture or finish.normal_enabled or finish.emission_enabled or finish.vertex_color_use_as_albedo or finish.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:return null
	if not is_equal_approx(finish.roughness,.86) or not is_equal_approx(finish.metallic_specular,.22) or finish.metallic!=0.:return null
	var mesh:Mesh
	if src is MeshInstance3D:
		if src.skeleton and src.skeleton!=^"..":return null
		for i in src.get_surface_override_material_count():
			if src.get_surface_override_material(i):return null
		mesh=src.mesh
	elif src is MultiMeshInstance3D:
		if not src.multimesh or src.multimesh.use_colors or src.multimesh.use_custom_data or src.multimesh.visible_instance_count!=-1:return null
		mesh=src.multimesh.mesh
	if not mesh or mesh.get_class() not in MESHES:return null
	return mesh

static func family(node:Node3D)->String:
	var id:=String(node.name)
	if id.begins_with("AmberOriginalValve"):return "Valve"
	if id=="LivingAmberCabinet":
		match String(node.get_parent().name):
			"FieldGuide":return "__guide"
			"Station_pollen":return "pollen"
			"Station_stock":return "stock"
			"Station_graft":return "graft"
	return id

static func signature(mesh:Mesh,c:Color,pose:Transform3D)->int:
	# Round to 0.1mm to make the fingerprint stable across WebGL and GL.
	var v:=PackedInt32Array([MESHES.find(mesh.get_class()),c.to_rgba32()])
	if mesh is CylinderMesh:v.append_array(PackedInt32Array([roundi(mesh.top_radius*1000),roundi(mesh.bottom_radius*1000),mesh.radial_segments]))
	elif mesh is SphereMesh:v.append_array(PackedInt32Array([mesh.rings,mesh.radial_segments]))
	elif mesh is TorusMesh:v.append_array(PackedInt32Array([mesh.rings,mesh.ring_segments,roundi(mesh.inner_radius*1000)]))
	for vec:Vector3 in [pose.basis.x,pose.basis.y,pose.basis.z,pose.origin]:
		v.append(roundi(vec.x*10000.))
		v.append(roundi(vec.y*10000.))
		v.append(roundi(vec.z*10000.))
	return hash(v)

func _fuse(item:Node3D,protected:Array)->void:
	var key:=family(item)
	if not _atlas.has(key) or item.has_node(^"AmberStamp"):return
	var nodes:Array[GeometryInstance3D]=[]
	var fingerprint:=PackedInt64Array()
	var raw:=PackedInt64Array()
	# Dummy cannot read back MultiMesh matrices. The coarse check still
	# includes all material/mesh counts and every non-instance transform.
	var dummy:=DisplayServer.get_name()=="headless"
	for child:Node in item.get_children():
		if not child is GeometryInstance3D or (child is MeshInstance3D and child in protected):continue
		var form:=shape(child)
		if not form:continue
		var hue:Color=child.material_override.albedo_color
		var many:=child is MultiMeshInstance3D
		var count:int=child.multimesh.instance_count if many else 1
		nodes.append(child)
		for i in count:
			var pose:Transform3D=child.transform
			if many and not dummy:pose*=child.multimesh.get_instance_transform(i)
			fingerprint.append(signature(form,hue,pose))
			raw.append(signature(form,hue,Transform3D.IDENTITY if many else pose))
	var selected:ArrayMesh
	fingerprint.sort()
	raw.sort()
	for candidate:Array in _atlas[key]:
		if candidate[2]==raw and (dummy or candidate[1]==fingerprint):
			selected=candidate[0]
			break
	if not selected:
		stats.mismatch+=1
		return
	var model:=MeshInstance3D.new()
	model.name=&"AmberStamp"
	model.mesh=selected
	model.material_override=_metal
	model.lod_bias=[.51,.83,1.][ _grade ]
	item.add_child(model)
	stats.before+=nodes.size()
	stats.after+=1
	stats.instances+=fingerprint.size()
	for child:GeometryInstance3D in nodes:child.free()

func apply(app,q:int)->void:
	_grade=clampi(q,0,2)
	if not ResourceLoader.exists(KIT):return
	var res:=load(KIT) as Resource
	if not res or not res.has_meta(&"inlays"):return
	_atlas=res.get_meta(&"inlays")
	_metal=StandardMaterial3D.new()
	_metal.resource_name="Amber | seedhouse instruments · per-vertex enamel"
	_metal.roughness=.86
	_metal.metallic_specular=.22
	_metal.vertex_color_use_as_albedo=true
	_metal.vertex_color_is_srgb=true
	var protect:Array=app.world.cores
	for key:String in FIXED:
		if key=="AmberBarkInlay":continue
		for target in app.level.find_children(key,"Node3D",true,false):_fuse(target,protect)
	update_deposits(app)
	quality(app,q)

func update_deposits(app)->void:
	# Re-grown world finds get a fresh local stamp. Never combine independent
	# sites, as taking one must remove only its own support and trigger.
	if _atlas.is_empty() or not app.world:return
	for id in app.world.deposits:
		var stand:Node3D=app.world.deposits[id].node
		if not is_instance_valid(stand) or stand.is_queued_for_deletion():
			_sources.erase(id)
			continue
		if _sources.get(id,-1)==stand.get_instance_id():continue
		_sources[id]=stand.get_instance_id()
		var base:=stand.get_node_or_null(^"AmberBarkInlay") as Node3D
		if base:_fuse(base,[])
		var goods:=stand.find_child("FrontierFind",true,false) as GeometryInstance3D
		if goods:_quality_find(goods)

func _quality_find(goods:GeometryInstance3D)->void:
	goods.lod_bias=[.27,.53,.82][_grade]
	goods.visibility_range_end=[19.,27.,37.][_grade]
	goods.visibility_range_end_margin=1.6

func quality(app,q:int)->void:
	_grade=clampi(q,0,2)
	var level:Node=app.level
	var garden:=level.find_child("AmberGarden213",true,false) as Node3D
	if not garden:return
	var found:=0
	for stand in level.find_children("FrontierFind","GeometryInstance3D",true,false):
		_quality_find(stand)
	for mi in level.find_children("AmberStamp","MeshInstance3D",true,false):
		mi.lod_bias=[.51,.83,1.][_grade]
	var botany:=garden.get_node_or_null(^"AmberBotany")
	if not botany:return
	for n in botany.get_children():
		if not n is GeometryInstance3D:continue
		var name_:String=n.name
		if name_.begins_with("Habitat"):
			n.lod_bias=[.16,.33,.51][_grade]
			n.visibility_range_end=[10.6,15.2,19.5][_grade]
		elif name_.begins_with("Horizon"):
			n.lod_bias=[.09,.22,.35][_grade]
		elif name_.begins_with("AmberBasket"):
			n.lod_bias=[.28,.6,.87][_grade]
		elif name_=="AmberTassels" or name_=="GildedBoughs":
			n.lod_bias=[.22,.46,.74][_grade]
		elif name_.begins_with("Corolla") or name_.begins_with("Stalk") or name_.begins_with("ElderRose"):
			n.lod_bias=[.26,.55,.91][_grade]
		else:continue
		found+=1
	stats.lod=found
