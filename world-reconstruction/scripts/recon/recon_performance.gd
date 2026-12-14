extends RefCounted

# A mount-time pass over explicitly static atlas districts. Nothing here runs
# per frame, edits an imported asset, changes the viewport or touches the sun.
const KEY := &"expedition_static_pass"
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const ATLAS := {
	1:"WorldAtlas", 2:"WorldAtlas", 3:"WorldAtlas", 5:"FrostArchiveAtlas",
	6:"CopperWastelandAtlas", 7:"SunkenHarborAtlas", 8:"StormThresholdAtlas",
	10:"QuietOrbitFreightBay", 11:"AstralObservatory"
}
# The entire AmberGardenAtlas has its own plant/quality pass in land_9.
# The copper foundry drive, carriers, drifting boats, animated instruments,
# weather rigs, portal, station bodies, loot and the new art are not targets.
const DISTRICTS := {
	1:"Landmark0 Landmark1 Landmark2 Landmark3",
	2:"Landmark0 Landmark1 Landmark2 Landmark3",
	3:"Landmark0 Landmark1 Landmark2 Landmark3",
	5:"PrismGate CryoGallery CrystalRidge VaultFacade NorthObservatory GlacialHorizon ArchiveTrailDetails SurveyCamp",
	6:"FreightLines FreightGantry CopperRefinery NorthernFoundry CoolingCistern FreightWorkshop",
	7:"DrownedArch LanternPoint WreckOfOriole HarborLock TideGarden CustomsOffice FishingPier DrownedQuarter/CustomHouseRuins DrownedQuarter/MerchantRow DrownedQuarter/CollapsedArcade DrownedQuarter/DrownedBelfry WetQuaysideLanes",
	8:"SuspensionRiftBridge BasaltColonnade StormPowerHall AntennaLookout SwitchgearHouse CableYard",
	10:"IntermodalCargoYard PanoramicObservation DryDock RaisedControlDeck EnamelTransitHall HabitatCapsules",
	11:"AstralMainArch CelestialCourt MeridianGallery MeridianDome NorthArchiveTower NorthTransitTower AstralLanternGarden"
}

static func apply(app, id: int, q: int) -> void:
	if not ATLAS.has(id) or not is_instance_valid(app.level) or not is_instance_valid(app.world):
		return
	var level: Node3D = app.level
	if level.has_meta(KEY):
		adjust_quality(app,id,q)
		return
	var atlas := level.find_child(ATLAS[id],true,false) as Node3D
	if atlas == null: return
	var state := {"world":id,"quality":-1,"trim":[],"grass":[],"shafts":0,"no_cast":0,"saved_batches":0}
	var cache := {"cyl":{},"surface":{}}
	if id == 1 and is_instance_valid(app.world.landscape):
		_forest(app.world.landscape,state)
	for zone in DISTRICTS[id].split(" "):
		var district := atlas.get_node_or_null(NodePath(zone)) as Node3D
		if district:
			_district(district,state,cache)
	# Anonymous top-level generated batches contain the coastal piles,
	# archive lamp rows or the original grove; skip all named effect rigs.
	if id in [1,5,7]:
		for child in atlas.get_children():
			if child is Node3D and _plain_container(child):
				if id == 1: _forest(child,state)
				_district(child,state,cache)
	level.set_meta(KEY,state)
	adjust_quality(app,id,q)

static func adjust_quality(app, id: int, q: int) -> void:
	if not ATLAS.has(id) or not is_instance_valid(app.level) or not app.level.has_meta(KEY): return
	var state: Dictionary = app.level.get_meta(KEY)
	var tier := clampi(q,0,2)
	if int(state.world) != id or tier == int(state.quality): return
	state.quality = tier
	# Only centimetre-sized fittings get a range gate, never a site or sign.
	# High keeps all of them. Margins add hysteresis, not alpha blending.
	for entry in state.trim:
		var n := entry[0] as GeometryInstance3D
		if is_instance_valid(n):
			n.visibility_range_end = 0.0 if tier == 2 else (16.0 if tier == 0 else 31.0) + float(entry[1])
			n.visibility_range_end_margin = 0.0 if tier == 2 else 1.5
	for n in state.grass:
		if is_instance_valid(n): n.lod_bias = [0.52,0.78,1.0][tier]

static func _plain_container(n: Node) -> bool:
	return n.get_class() == "Node3D" and String(n.name).begins_with("@Node3D@") and n.get_script() == null and n.get_meta_list().is_empty()

static func _plain_mesh(n: GeometryInstance3D) -> bool:
	if not n.is_visible_in_tree() or n.get_child_count() or n.get_script() or n.get_meta_list().size(): return false
	if n.layers != 1 or n.transparency or n.material_overlay or n.visibility_range_begin or n.visibility_range_end: return false
	if n.cast_shadow != OFF and n.cast_shadow != ON: return false
	if n.top_level or n.extra_cull_margin or n.custom_aabb != AABB() or not n.visibility_parent.is_empty(): return false
	if n is MeshInstance3D:
		return String(n.name).begins_with("@MeshInstance3D@") and n.mesh != null and n.mesh.get_surface_count() == 1 and not n.get_surface_override_material(0) and n.skin == null
	if n is MultiMeshInstance3D and String(n.name).begins_with("@MultiMeshInstance3D@"):
		var m: MultiMesh = n.multimesh
		return m != null and m.mesh != null and m.resource_path.is_empty() and m.transform_format == MultiMesh.TRANSFORM_3D and not m.use_custom_data and not m.use_colors and m.visible_instance_count < 0 and m.instance_count > 0 and m.custom_aabb == AABB()
	return false

static func _plain_material(mat: Material, known: Dictionary) -> bool:
	if mat == null or mat.next_pass != null: return false
	if mat is StandardMaterial3D:
		return mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not mat.emission_enabled
	if not mat is ShaderMaterial or mat.shader == null: return false
	var shader: Shader = mat.shader
	if not known.has(shader):
		# Restrict procedural skins to the old, opaque position/normal finishes.
		# Never merge shaders with instance-dependent paint or displacement.
		var code := shader.code
		known[shader] = code.contains("wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;") and code.contains("wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);") and not (code.contains("ALPHA") or code.contains("INSTANCE") or code.contains("instance uniform") or code.contains("TIME") or code.contains("VERTEX.") or code.contains("VERTEX="))
	return known[shader]

static func _district(zone: Node3D, state: Dictionary, cache: Dictionary) -> void:
	var local := zone.global_transform.affine_inverse()
	var groups := {}
	var candidates := zone.get_children()
	# Only one extra level of static, anonymous casing assemblies. Anything
	# named (motors, clock hands, bells, etc.) is deliberately out of scope.
	for child in zone.get_children():
		if _plain_container(child): candidates.append_array(child.get_children())
	for n in candidates:
		if not (n is MeshInstance3D or n is MultiMeshInstance3D): continue
		var geo := n as GeometryInstance3D
		if not _plain_mesh(geo) or not _plain_material(geo.material_override,cache.surface): continue
		var mm: MultiMesh = n.multimesh if n is MultiMeshInstance3D else null
		var mesh: Mesh = mm.mesh if mm else n.mesh
		if not (mesh is CylinderMesh or mesh is BoxMesh or mesh is SphereMesh or mesh is TorusMesh): continue
		# Straight side walls have no deformation; intermediate height loops
		# only retriangulate the same plane. Keep caps, radius, sides and UVs.
		if mesh is CylinderMesh and mesh.rings > 0:
			if not cache.cyl.has(mesh):
				var lean := mesh.duplicate() as CylinderMesh
				lean.rings = 0
				cache.cyl[mesh] = lean
			mesh = cache.cyl[mesh]
			if mm: mm.mesh = mesh # fresh, level-owned a.batch() MultiMesh
			else: n.mesh = mesh
			state.shafts += mm.instance_count if mm else 1
		var basis: Basis = geo.global_basis
		var extent := mesh.get_aabb().size
		var size := Vector3.ZERO
		if mm:
			for i in mm.instance_count:
				size = size.max((basis*mm.get_instance_transform(i).basis).get_scale().abs()*extent)
		else:
			size = basis.get_scale().abs()*extent
		var side := size[size.max_axis_index()]
		var slim := size[size.min_axis_index()]
		var mid := size.x + size.y + size.z - side - slim
		var tiny := side <= 0.22 and mid < 0.105
		var inset := (side < 0.9 and slim <= 0.042) or (side < 1.8 and mid < 0.073)
		if (tiny or inset or (mesh is TorusMesh and side < 0.51)) and geo.cast_shadow == ON:
			geo.cast_shadow = OFF
			state.no_cast += mm.instance_count if mm else 1
		# An 80 m long strip of shore already has its own instancing. Do
		# not turn two unrelated strips into one large frustum-culling unit.
		var bounds := geo.global_transform*geo.get_aabb()
		var radius := 0.5*bounds.size.length()
		if tiny and radius < 4.5: state.trim.append([geo,radius])
		if radius > 5.5 or tiny: continue
		var key := [mesh,geo.material_override,geo.cast_shadow]
		if not groups.has(key): groups[key] = []
		groups[key].append(geo)
	for members in groups.values():
		if members.size() < 2: continue
		var first: GeometryInstance3D = members[0]
		var bounds: AABB = first.global_transform*first.get_aabb()
		for n in members:
			bounds = bounds.merge(n.global_transform*n.get_aabb())
		if bounds.size.length() > 13.0: continue
		var poses: Array[Transform3D] = []
		for n in members:
			var tr: Transform3D = local*n.global_transform
			if n is MeshInstance3D:
				poses.append(tr)
			else:
				var mm: MultiMesh = n.multimesh
				for i in mm.instance_count: poses.append(tr*mm.get_instance_transform(i))
		var mesh: Mesh = first.mesh if first is MeshInstance3D else first.multimesh.mesh
		_instances(zone,mesh,poses,first.material_override,first.cast_shadow)
		for n in members: n.hide()
		state.saved_batches += members.size()-1

static func _instances(zone: Node3D, mesh: Mesh, poses: Array, mat: Material, shadow: int) -> void:
	var render := MultiMeshInstance3D.new()
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.mesh = mesh
	data.instance_count = poses.size()
	for i in poses.size(): data.set_instance_transform(i,poses[i])
	render.multimesh = data
	render.material_override = mat
	render.cast_shadow = shadow
	zone.add_child(render)

static func _forest(zone: Node3D, state: Dictionary) -> void:
	for n in zone.get_children():
		if not n is MultiMeshInstance3D or not _plain_mesh(n): continue
		var mm: MultiMesh = n.multimesh
		var path := mm.mesh.resource_path
		if not path.begins_with("res://assets/forest/"): continue
		var model := path.get_file().get_slice(".",0)
		if model in ["Grass_Common_Short","Flower_3_Group","Fern_1"]:
			state.grass.append(n)
			if n.cast_shadow == ON:
				n.cast_shadow = OFF
				state.no_cast += mm.instance_count
			continue
