extends RefCounted

## ID5 • hand-set footpaths and gear of the last ice survey.
## Each catchment is one draw with an authored far index buffer. There are
## no per-pebble nodes, physics, frame callbacks, light sources or save keys.
const KIT := "res://scripts/frozen_detail_survey.res"
const FINISH := "res://scripts/frozen_detail_surface.gdshader"
const PRINT := "res://scripts/frozen_detail_imprints.gdshader"
const GROUP := &"FrozenGroundNarrative"

static func build(_a,root: Node3D,q: int,height: Callable) -> void:
	if not is_instance_valid(root) or root.has_node(NodePath(GROUP)): return
	if not ResourceLoader.exists(KIT): return
	var kit := load(KIT) as Resource
	if kit==null: return
	# All marks are clipped to the actual Janus triangles. An older mesh on
	# newer terrain would hover. Fail closed on a stale optional art pack.
	if height.is_valid():
		for p: Vector3 in kit.get_meta(&"tie_points"):
			if absf(float(height.call(p.x,p.z))-p.y) > .003: return
	var survey := Node3D.new()
	survey.name=GROUP
	root.add_child(survey)
	var paint:=ShaderMaterial.new()
	paint.shader=load(FINISH)
	paint.resource_name="Wind-scoured moraine and aged survey equipment"
	var snow:=ShaderMaterial.new()
	snow.shader=load(PRINT)
	snow.resource_name="Compaction | surveyor and crawler"
	snow.set_shader_parameter(&"imprint",kit.get_meta(&"imprint"))
	for mesh: ArrayMesh in kit.get_meta(&"meshes"):
		var part:=MeshInstance3D.new()
		part.name=mesh.resource_name
		part.mesh=mesh
		part.material_override=snow if mesh.resource_name.begins_with("Trace") else paint
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		survey.add_child(part)
	quality(null,root,q)

static func quality(_app,root: Node3D,q: int) -> void:
	var survey:=root.get_node_or_null(NodePath(GROUP))
	if not survey: return
	var level:=clampi(q,0,2)
	var applied: ShaderMaterial
	for part: MeshInstance3D in survey.get_children():
		var track:=part.name.begins_with("Trace")
		# Keep at least 4 m beyond the 15.26 m radius of TraceNorth even at Q0.
		part.visibility_range_end=([21.,23.,25.][level] if track else [13.,21.,29.][level])
		part.visibility_range_end_margin=1.
		part.lod_bias=[.35,.70,1.][level]
		if not track and applied==null:
			applied=part.material_override as ShaderMaterial
			applied.set_shader_parameter(&"fine",level>0)
