extends RefCounted

# The legacy service-room side panels and corridor vents are instanced
# per 1.5 m panel. global_perf batches loose meshes, not those small runs.
# Repack compatible runs once on load; retain four small culling bounds
# rather than one room-sized box spanning both sides of the player.
const MEMBER := &"ServiceCladdingRuns"

static func apply(_app, level: Node3D, _shop, _q: int) -> void:
	if not is_instance_valid(level) or not level.get_child_count():
		return
	var room := level.get_child(0).get_node_or_null("PortalLabSurfaces") as Node3D
	if not room or room.has_node(NodePath(MEMBER)):
		return
	var buckets := {}
	for panel in room.get_children():
		if panel.get_class() != "Node3D" or panel.get_script() != null:
			continue
		var zone := _zone(panel)
		if zone < 0: continue
		for child in panel.get_children():
			var run := child as MultiMeshInstance3D
			if not run or not _compatible(run): continue
			var key := [zone, run.multimesh.mesh, run.material_override, run.cast_shadow]
			if not buckets.has(key): buckets[key] = []
			buckets[key].append(run)
	var group := Node3D.new()
	group.name = MEMBER
	room.add_child(group)
	for runs in buckets.values():
		if runs.size() < 2: continue
		var first: MultiMeshInstance3D = runs[0]
		var count := 0
		for source: MultiMeshInstance3D in runs:
			count += source.multimesh.instance_count
		var merged := MultiMesh.new()
		merged.transform_format = MultiMesh.TRANSFORM_3D
		merged.mesh = first.multimesh.mesh
		merged.instance_count = count
		var index := 0
		for source: MultiMeshInstance3D in runs:
			var frame: Transform3D = source.get_parent().transform * source.transform
			for i in source.multimesh.instance_count:
				merged.set_instance_transform(index, frame * source.multimesh.get_instance_transform(i))
				index += 1
			source.hide()
		var draw := MultiMeshInstance3D.new()
		draw.multimesh = merged
		draw.material_override = first.material_override
		draw.cast_shadow = first.cast_shadow
		group.add_child(draw)

static func _zone(panel: Node3D) -> int:
	# Original portal_lab.gd: bulkhead() names the front skins, while
	# panel() places three anonymous sections on either side wall.
	if String(panel.name).begins_with("EntranceCladding"):
		return 0 if panel.position.x > -3.0 else 1
	if not String(panel.name).begins_with("@Node3D@"): return -1
	if not is_equal_approx(absf(panel.basis.z.x), 1.0): return -1
	for z in [-7.39, -5.70, -4.01]:
		if is_equal_approx(panel.position.z, z):
			return 2 if panel.position.x < 0.0 else 3
	return -1

static func _compatible(run: MultiMeshInstance3D) -> bool:
	if not run.is_visible_in_tree() or run.get_child_count() or run.get_script() != null or run.top_level:
		return false
	var mm := run.multimesh
	if not mm or not mm.mesh or mm.mesh.get_surface_count() != 1 or mm.transform_format != MultiMesh.TRANSFORM_3D:
		return false
	if mm.use_colors or mm.use_custom_data or mm.visible_instance_count != -1 or mm.instance_count < 1:
		return false
	var coat := run.material_override as StandardMaterial3D
	if not coat or coat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or coat.next_pass:
		return false
	if run.material_overlay or run.layers != 1 or run.transparency or run.visibility_range_begin or run.visibility_range_end:
		return false
	return run.custom_aabb == AABB() and not run.extra_cull_margin and not run.ignore_occlusion_culling
