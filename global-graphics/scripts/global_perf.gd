extends RefCounted

# The lab cladding is generated once per shop stage. These branches contain no doors,
# interactables, portals, inventory or animated parts. Never scan arbitrary scenery.
const _BATCH_NAME := &"StaticLabInstances"

static func apply(app, id: int) -> void:
	if id != 0 or not is_instance_valid(app.level):
		return
	var room := app.level.find_child("PortalLabSurfaces", true, false) as Node3D
	if room == null or room.has_node(NodePath(_BATCH_NAME)):
		return
	var buckets := {}
	for item in room.find_children("*", "MeshInstance3D", true, false):
		var m := item as MeshInstance3D
		if not m.is_visible_in_tree() or m.get_child_count() or m.get_script() != null:
			continue
		var mat := m.material_override as StandardMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.next_pass != null:
			continue
		if m.mesh == null or m.mesh.get_surface_count() != 1 or m.get_surface_override_material(0) != null:
			continue
		if m.layers != 1 or m.material_overlay or m.transparency or m.visibility_range_begin or m.visibility_range_end:
			continue
		var key := [m.mesh, mat, m.cast_shadow]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(m)

	# Preserve the original hierarchy for inspection; only the draw submissions change.
	var batches := Node3D.new()
	batches.name = _BATCH_NAME
	room.add_child(batches)
	var local := room.global_transform.affine_inverse()
	for nodes in buckets.values():
		if nodes.size() < 3:
			continue
		var first: MeshInstance3D = nodes[0]
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = first.mesh
		data.instance_count = nodes.size()
		for i in nodes.size():
			var source: MeshInstance3D = nodes[i]
			data.set_instance_transform(i, local * source.global_transform)
			source.hide()
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = data
		instance.material_override = first.material_override
		instance.cast_shadow = first.cast_shadow
		batches.add_child(instance)
