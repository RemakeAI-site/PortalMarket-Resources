extends RefCounted
## The surveyors' road • Copper Wasteland / ID6. Projected onto the dry
## basin's actual triangle planes during authoring. These non-interactive
## remnants do not cast shadows, obstruct movement or receive a ray.
const KEY := &"CopperDetail"
const SOURCE := "res://scripts/cpr_detail_remnants.res"
const COAT := "res://scripts/cpr_detail.gdshader"

static func build(_a, root: Node3D, q: int, height: Callable) -> void:
	if not is_instance_valid(root) or root.has_node(NodePath(KEY)) or not height.is_valid(): return
	var start := Time.get_ticks_usec()
	var kit := load(SOURCE) as Resource
	if not kit or not kit.has_meta(&"tiles"): return
	var basin := root.get_node_or_null("OxideBasin") as MeshInstance3D
	var district := Node3D.new()
	district.name = KEY
	var paint := ShaderMaterial.new()
	paint.resource_name = "Cu | wheel impressions, crushed ore and inspection fittings"
	paint.shader = load(COAT)
	paint.set_shader_parameter(&"wear",ImageTexture.create_from_image(kit.get_meta(&"grain")))
	for mesh: ArrayMesh in kit.get_meta(&"tiles"):
		var part := MeshInstance3D.new()
		part.name = mesh.resource_name
		part.mesh = mesh
		if mesh.resource_name == "WindReads":
			# Ground-projected lips share the source terrain material. No
			# additional texture set or draw per tyre/sole mark.
			if not basin or not basin.material_override:
				part.free()
				continue
			part.material_override = basin.material_override
		else:
			part.material_override = paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		district.add_child(part)
	root.add_child(district)
	quality(null,root,q)
	district.set_meta(&"build_us",Time.get_ticks_usec()-start)
	district.set_meta(&"triangles",kit.get_meta(&"triangles"))

static func quality(_app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root): return
	var district := root.get_node_or_null(NodePath(KEY))
	if not district: return
	var level := clampi(q,0,2)
	for part: MeshInstance3D in district.get_children():
		if part.name == &"WindReads": continue
		var size := part.get_aabb().size
		# Visibility is measured from the AABB centre, including long rows.
		part.visibility_range_end = Vector2(size.x,size.z).length()*.5+[5.2,8.5,12.2][level]
		part.visibility_range_end_margin = .84
		part.lod_bias = [.245,.62,1.0][level]
