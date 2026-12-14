extends RefCounted
## Only the hand-built rigid fixtures in world 2. One local surface per
## finish per fixture; never turn the valley into a single visibility cell.
const KEY := &"cubarium_rigid_budget"
enum Part { FRAME, POST, FITTING, PIN, RIM }
# GeometryInstance range/hysteresis is supported by Compatibility. No
# transparent fades or player-distance polling; zero = full reach on High.
const REACH := [[0.,0.,0.], [27.,34.,0.], [16.,24.,0.], [11.,17.,0.], [0.,0.,0.]]

static func attach(app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or not app.world or app.world.w != 2: return
	if root.has_meta(KEY):
		quality(app,root,q)
		return
	var entries := []
	var cache := {}
	var posts := root.get_node_or_null("CubariumWayfinding")
	if posts:
		for post in posts.get_children():
			if post is Node3D: _pack(post,Part.POST,entries,cache)
	var land: Node3D = app.world.landscape
	for name in ["QuarryControlGate","NorthernGateConsole","QuarryRecord"]:
		_pack(land.get_node_or_null(name),Part.FRAME,entries,cache)
	var gate: Node3D = app.world.gate
	_pack(gate.get_node_or_null("CubariumGateworks"),Part.FRAME,entries,cache)
	_portal(gate.get_node_or_null("PortalRig"),entries)
	root.set_meta(KEY,entries)
	quality(app,root,q)

static func quality(_app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or not root.has_meta(KEY): return
	var tier := clampi(q,0,2)
	for e in root.get_meta(KEY):
		if not is_instance_valid(e[0]): continue
		var m: GeometryInstance3D = e[0]
		var kind: int = e[1]
		m.cast_shadow = e[2] if tier == 2 or (tier == 1 and kind == Part.FRAME) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = REACH[kind][tier]
		m.visibility_range_end_margin = 1.25 if m.visibility_range_end > 0. else 0.

# Reject scripted meshes, custom/animated materials, overrides and authored LODs.
static func _plain(n: Node) -> Mesh:
	if not (n is MeshInstance3D or n is MultiMeshInstance3D): return null
	if n.get_child_count() or n.get_script() or n.has_meta("use") or not n.visible: return null
	if n.layers != 1 or n.material_overlay or n.transparency or n.visibility_range_begin or n.visibility_range_end: return null
	var mat := n.material_override as StandardMaterial3D
	if not mat or mat.next_pass or mat.transparency or mat.albedo_color.a < .999: return null
	if n is MeshInstance3D:
		if not n.mesh or n.mesh.get_surface_count()!=1 or n.get_surface_override_material(0): return null
		return n.mesh
	var mm: MultiMesh = n.multimesh
	if not mm or mm.use_colors or mm.use_custom_data or mm.visible_instance_count >= 0: return null
	return mm.mesh

static func _pack(anchor: Node3D, kind: int, entries: Array, cache: Dictionary) -> void:
	if not anchor: return
	var groups := {}
	for node in anchor.get_children():
		var mesh := _plain(node)
		if not (mesh is CylinderMesh or mesh is BoxMesh or mesh is SphereMesh): continue
		var mat: StandardMaterial3D = node.material_override
		if mat.albedo_texture or mat.normal_enabled or mat.metallic or mat.vertex_color_use_as_albedo: continue
		if not is_equal_approx(mat.roughness,.86) or not is_equal_approx(mat.metallic_specular,.22): continue
		var part := kind
		if mat.emission_enabled:
			part = Part.PIN
		elif node is MultiMeshInstance3D:
			# Only the small bolts and the notebook's lettering, never
			# the collar or the arch. Check all instances before culling.
			var small := true
			for i in node.multimesh.instance_count:
				var xf: Transform3D = node.transform * node.multimesh.get_instance_transform(i)
				if xf.basis.get_scale().length_squared() > .13:
					small = false
					break
			if small: part = Part.FITTING
		var key := [part,mat if mat.emission_enabled else null,node.cast_shadow]
		if not groups.has(key): groups[key]=[]
		groups[key].append([node,mesh])
	for key: Array in groups:
		var pieces: Array = groups[key]
		var first: GeometryInstance3D = pieces[0][0]
		if pieces.size()==1:
			# A ready-made instance batch is already one submission.
			if first is MultiMeshInstance3D and pieces[0][1] is CylinderMesh:
				first.multimesh.mesh = _straight(pieces[0][1],cache)
			entries.append([first,key[0],key[2]])
			continue
		var out := MeshInstance3D.new()
		out.name = "CastEnamel" if key[1]==null else "GuidePins"
		if key[1]:
			out.material_override = key[1]
		else:
			if not cache.has("paint"):
				var paint := first.material_override.duplicate() as StandardMaterial3D
				paint.albedo_color = Color.WHITE
				paint.vertex_color_use_as_albedo = true
				paint.vertex_color_is_srgb = true
				cache.paint = paint
			out.material_override = cache.paint
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base := 0
		for pair: Array in pieces:
			var n: GeometryInstance3D = pair[0]
			var source: Mesh = pair[1]
			if source is CylinderMesh: source = _straight(source,cache)
			if not cache.has(source): cache[source] = source.surface_get_arrays(0)
			var arrays: Array = cache[source]
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var mm: MultiMesh = n.multimesh if n is MultiMeshInstance3D else null
			if not key[1]: tool.set_color(n.material_override.albedo_color)
			for k in (mm.instance_count if mm else 1):
				var xf := n.transform * mm.get_instance_transform(k) if mm else n.transform
				var normal_xf := xf.basis.inverse().transposed()
				for i in verts.size():
					tool.set_normal((normal_xf*normals[i]).normalized())
					tool.add_vertex(xf*verts[i])
				for index in indices: tool.add_index(base+index)
				base+=verts.size()
		out.mesh=tool.commit()
		anchor.add_child(out)
		entries.append([out,key[0],key[2]])
		for pair: Array in pieces: pair[0].free()

# The stock Art tube has four redundant loops along a straight side.
# Keep both caps and all 12 facets; the shared Art mesh is never mutated.
static func _straight(mesh: CylinderMesh, cache: Dictionary) -> CylinderMesh:
	if not cache.has(mesh):
		var lean := mesh.duplicate() as CylinderMesh
		lean.rings = 0
		cache[mesh] = lean
	return cache[mesh]

static func _portal(rig: Node3D, entries: Array) -> void:
	if not rig or rig.get_meta("signature",-1)!=2: return
	for child in rig.get_children():
		# The two crafts share a name; Godot auto-renames the second.
		# Recognize the mirrored fittings by their exact anchor. Ignore
		# Rotor, the animated membrane, GateClock, lights and particles.
		if child.get_class()=="Node3D" and not child.get_script() and is_equal_approx(absf(child.position.z),.163):
			for m in child.get_children():
				if _plain(m): entries.append([m,Part.FITTING,m.cast_shadow])
		elif _plain(child):
			# Preserve the complete silhouette, membrane rim and footings
			# at every distance. Only the principal profile needs sun shadows
			# in Medium. High restores the original shadow flags.
			var main := child.name == &"StructuralShell" or child.name == &"InlaidMetal"
			entries.append([child,Part.FRAME if main else Part.RIM,child.cast_shadow])
