extends RefCounted

# These are original, opaque walkable surfaces, not new decals or contact
# geometry. Only one material per level, including the four basalt plates.
const FLOOR_SHADER := preload("res://scripts/global_mat_floor.gdshader")
const MAPS := preload("res://scripts/field_materials.gd")
const SITES := {
	2: ["", "s", 1],
	5: ["FrostArchiveAtlas/ArchiveFloor", "i", 1],
	7: ["SunkenHarborAtlas/HarborSeabed", "s", 1],
	8: ["StormThresholdAtlas/SplitBasaltPlateau", "s", 4],
	10: ["QuietOrbitFreightBay/ExpansionDeck", "m", 1],
}
const KEY := &"local_paving_material"

static func apply(level: Node3D, id: int, q: int) -> void:
	if not SITES.has(id) or level.get_child_count() == 0: return
	if level.has_meta(KEY):
		var prior := level.get_meta(KEY) as ShaderMaterial
		if prior: prior.set_shader_parameter("relief", q > 0)
		return
	var spec: Array = SITES[id]
	var base: Node = level if id == 2 else level.get_child(0).get_node_or_null(spec[0])
	if not base: return
	var parts: Array[MeshInstance3D] = []
	for n in base.get_children():
		var part := n as MeshInstance3D
		if not part: continue
		var m := part.material_override as ShaderMaterial
		if not m or not m.shader: continue
		if id == 2:
			# Only the vertex-tinted 48 x 46 m quarry bed; never the mineable wall.
			if not part.mesh is ArrayMesh: continue
			# Godot inflates flat AABBs to 1e-5 m on some renderers.
			if part.mesh.get_aabb().size.distance_to(Vector3(48, 0, 46)) > .001: continue
			if m.get_shader_parameter("vertex_mineral") != true: continue
		else:
			if not part.mesh is PlaneMesh or not is_zero_approx(part.position.y): continue
			if id == 10 and m.get_shader_parameter("floor_mode") != true: continue
			if id in [7, 8] and m.get_shader_parameter("style") != 0: continue
		parts.append(part)
	# If an atlas has changed, don't leave mixed materials at a shared seam.
	if parts.size() != spec[2]: return
	var finish := ShaderMaterial.new()
	finish.resource_name = "Expedition paving %d" % id
	finish.shader = FLOOR_SHADER
	finish.set_shader_parameter("district", id)
	finish.set_shader_parameter("stone", MAPS.TEX["s"][0])
	finish.set_shader_parameter("cleavage", MAPS.TEX["i"][0])
	finish.set_shader_parameter("satin", MAPS.TEX["m"][0])
	finish.set_shader_parameter("bump", MAPS.TEX[spec[1]][1])
	finish.set_shader_parameter("relief", q > 0)
	for part in parts: part.material_override = finish
	level.set_meta(KEY, finish)
