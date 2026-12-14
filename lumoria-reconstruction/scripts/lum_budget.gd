extends RefCounted

# Bake rigid details once, in the coordinates of the sign, book or torso bone.
# No frame callback, world-wide batches, or changes to shader/light globals.
const KEY := &"lumoria_rigid_groups"
const RANGE_KEY := &"lumoria_detail_reach"
const EXTENSION := [0.,4.,11.]
enum Kind { STRUCTURE, LANTERN, GEAR, BOOK }

static func attach(app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or not app.world or app.world.w != 1: return
	if root.has_meta(KEY):
		quality(app,root,q)
		return
	var groups := []
	var finishes := {}
	var signs := root.get_node_or_null("LumoriaWayfinding")
	if signs:
		for anchor in signs.get_children():
			var post := anchor.find_children("*","Label3D",false,false).is_empty()
			_join(anchor,groups,finishes,Kind.LANTERN if post else Kind.STRUCTURE)
	var land: Node3D = app.world.landscape
	for name in ["Mossweir", "LumoriaGroveDrive", "LumoriaJournalStand"]:
		var anchor := land.get_node_or_null(name) as Node3D
		if not anchor: continue
		_join(anchor,groups,finishes,Kind.STRUCTURE)
		# Do not flatten the separately animated lock, signal or page labels.
		var book := anchor.get_node_or_null("OpenFieldJournal") as Node3D
		if book: _join(book,groups,finishes,Kind.BOOK)
	for person in app.world.actors.values():
		var outfit := person.body.find_child("CharacterWardrobe",true,false) as BoneAttachment3D
		if outfit: _join(outfit,groups,finishes,Kind.GEAR)
	# Floorlife authored each batch with the cell radius included. Preserve
	# that padding when the player switches presets without rebuilding a map.
	var ranges := []
	var floor_cover := root.get_node_or_null("LumoriaForestFloor")
	if floor_cover:
		for batch in floor_cover.get_children():
			if batch is MultiMeshInstance3D and batch.visibility_range_end > 0.:
				var base: float = batch.visibility_range_end - EXTENSION[clampi(q,0,2)]
				ranges.append([batch,base,base+4.,base+11.])
	var pools := root.get_node_or_null("LumoriaMoonwater")
	if pools:
		# Only the tiny spray, never the cliffs, water surface or falls.
		for cloud in pools.find_children("Spray","MeshInstance3D",true,false):
			var radius: float = cloud.get_aabb().size.length()*.5
			ranges.append([cloud,radius+14.,radius+22.,0.])
	root.set_meta(RANGE_KEY,ranges)
	root.set_meta(KEY,groups)
	quality(app,root,q)

static func quality(_app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or not root.has_meta(KEY): return
	var tier := clampi(q,0,2)
	for entry in root.get_meta(RANGE_KEY):
		if not is_instance_valid(entry[0]): continue
		var cell: GeometryInstance3D = entry[0]
		cell.visibility_range_end = entry[tier+1]
		cell.visibility_range_end_margin = 1.5 if cell.visibility_range_end > 0. else 0.
	for group in root.get_meta(KEY):
		# Recruitment removes the character and its wardrobe mid-expedition.
		if not is_instance_valid(group[0]): continue
		var m: MeshInstance3D = group[0]
		var kind: int = group[1]
		var cast := tier == 2 or (tier == 1 and kind == Kind.STRUCTURE)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == Kind.GEAR:
			# The body, name, emblem and interaction target always remain.
			m.visibility_range_end = [17.,24.,0.][tier]
			m.visibility_range_end_margin = 1.5 if tier < 2 else 0.

static func _join(anchor: Node3D, groups: Array, finishes: Dictionary, kind: int) -> void:
	var plain := []
	var stone := []
	var recurse := kind == Kind.BOOK or kind == Kind.GEAR
	for node in anchor.find_children("*","MeshInstance3D",recurse,false):
		var m := node as MeshInstance3D
		if not (m.mesh is BoxMesh or m.mesh is CylinderMesh or m.mesh is SphereMesh): continue
		if m.get_child_count() or not m.visible or m.get_script() or m.layers != 1: continue
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
		if m.visibility_range_begin or m.visibility_range_end or m.material_overlay or m.get_surface_override_material(0): continue
		var mat := m.material_override as StandardMaterial3D
		if not mat or mat.emission_enabled or mat.next_pass or mat.transparency or mat.albedo_color.a < .999: continue
		if mat.resource_name.begins_with("Lumoria stone ") and mat.uv1_world_triplanar:
			stone.append(m)
		elif not mat.albedo_texture and not mat.normal_enabled and is_equal_approx(mat.roughness,.86) and is_equal_approx(mat.metallic_specular,.22):
			plain.append(m)
	for pieces in [plain,stone]:
		if pieces.size() < 2: continue
		var first: MeshInstance3D = pieces.front()
		# Two finishes reused throughout: painted trim and world-space stone.
		var texture: Texture2D = first.material_override.albedo_texture
		if not finishes.has(texture):
			var finish := first.material_override.duplicate() as StandardMaterial3D
			finish.albedo_color = Color.WHITE
			finish.vertex_color_use_as_albedo = true
			finish.vertex_color_is_srgb = true
			finishes[texture] = finish
		var build := SurfaceTool.new()
		build.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base := 0
		var local := anchor.global_transform.affine_inverse()
		for item: MeshInstance3D in pieces:
			var xf: Transform3D = item.transform if item.get_parent() == anchor else local * item.global_transform
			var normal_xf := xf.basis.inverse().transposed()
			var src := item.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
			build.set_color(item.material_override.albedo_color)
			for i in points.size():
				build.set_normal((normal_xf*normals[i]).normalized())
				build.add_vertex(xf*points[i])
			for i in indices: build.add_index(base+i)
			base += points.size()
		var batch := MeshInstance3D.new()
		batch.name = "CarvedStone" if texture else "CarvedDetails"
		batch.mesh = build.commit()
		batch.material_override = finishes[texture]
		anchor.add_child(batch)
		groups.append([batch,kind])
		for item in pieces: item.free()
