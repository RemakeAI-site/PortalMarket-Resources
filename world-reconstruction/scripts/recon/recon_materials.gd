extends RefCounted

# Local finishes for *existing* opaque architecture only. All colours are
# taken from the old artists' materials. No resources are changed in place.
const MAPS = preload("res://scripts/field_materials.gd")
const FACET = preload("res://scripts/recon/recon_materials_facet.gdshader")
const PAVING = preload("res://scripts/recon/recon_materials_paving.gdshader")
const KEY := &"recon_surface_set"
enum Finish { BED, TIMBER, METAL, TREAD, HULL, SCARP }
# Restrict each recipe to both the named legacy assembly AND its original
# inks. In particular, blackboard faces, lettering, lamps and glass are not
# part of the treatment. Dock timber and desert sleepers are separate batches.
const DESIGNS := {
	1: {"WorldAtlas": {Finish.TIMBER: ["47372a","624931"]}},
	2: {"WorldAtlas": {
		Finish.BED: ["514456"], Finish.METAL: ["a88a86","e6bf9a"],
		Finish.TIMBER: ["383142"]}},
	3: {"WorldAtlas/MeridianInlay": {Finish.METAL: ["cb9350"]}},
	6: {"CopperWastelandAtlas/FreightLines": {
		Finish.TIMBER: ["635248","836154","4c3b38"], Finish.METAL: ["514747"]}},
	7: {"SunkenHarborAtlas": {Finish.TIMBER: ["775a4c","92705b","66564f"]},
		"SunkenHarborAtlas/FishingPier": {Finish.TIMBER: ["775a4c","92705b","66564f"]},
		"SunkenHarborAtlas/CustomsOffice": {Finish.TIMBER: ["775a4c","3b3940"], Finish.BED: ["536765","44725b","b1b396"]}},
	8: {"StormThresholdAtlas/SuspensionRiftBridge": {
		Finish.TREAD: ["22344c","262938","677c98"], Finish.BED: ["302f49"]}},
	9: {"AmberGardenAtlas/SeedArchive": {
		Finish.TIMBER: ["493327"], Finish.METAL: ["98623c"], Finish.BED: ["4e554f","686c5e","9b8c71"]}},
	10: {"QuietOrbitFreightBay/RaisedControlDeck": {Finish.TREAD: ["aa9b79","5c6e63"]},
		"QuietOrbitFreightBay/IntermodalCargoYard": {Finish.HULL: ["303b39"]}},
}
const STAMPED := {
	3: ["MeridianCraft/HoursArcade"],
	5: ["GlacierArchive/CopperChapters"],
	8: ["CollectorMetal"],
	11: ["TransitCircle","CelestialInstruments"],
}
const FLOORS := {1: "lumoria_ground", 3: "chronos_rock"}

static func apply(app, id: int, q: int) -> void:
	if not id in [1,2,3,5,6,7,8,9,10,11] or int(app.s.world) != id: return
	var level := app.level as Node3D
	if not is_instance_valid(level) or not is_instance_valid(app.world): return
	if level.has_meta(KEY):
		adjust_quality(app,id,q)
		return
	var finishes := {}
	var legacy: Node = level if id < 4 else level.get_child(0)
	var groups: Dictionary = DESIGNS.get(id,{})
	for path: String in groups:
		var group := legacy.get_node_or_null(path)
		if not group: continue
		var members := group.find_children("*","GeometryInstance3D",true,false) if id in [1,2] else group.get_children()
		# The two old docks share a single anonymous static details batch.
		# Never descend into named siblings such as DriftRig or WreckOfOriole.
		if path == "SunkenHarborAtlas":
			for group_child in group.get_children():
				if group_child.get_class()=="Node3D" and String(group_child.name).begins_with("@Node3D@"):
					members.append_array(group_child.get_children())
		for member: Node in members:
			var geo := member as GeometryInstance3D
			if not geo or not _unit_box(geo): continue
			var ink := _old_ink(geo.material_override, id)
			if ink.a < .99: continue
			var key := ink.to_html(false)
			for kind: int in groups[path]:
				if not key in groups[path][kind]: continue
				# This coal colour is also on the lamp posts; only ties
				# belong under the dual 106 mm rails.
				if id == 2 and kind == Finish.TIMBER:
					var bed := geo.get_parent().get_child(0) as MeshInstance3D
					if not bed or not is_equal_approx(bed.scale.x,2.07): continue
				geo.material_override = _facet(finishes,id,kind,ink,false)
		if id == 3:
			for n in group.get_children():
				if n is MeshInstance3D and n.mesh is ArrayMesh:
					_stamp(n,finishes,id,Finish.METAL)
	for path: String in STAMPED.get(id,[]):
		var batch := level.get_node_or_null("GlobalWorldVisuals/"+path) as MeshInstance3D
		if batch: _stamp(batch,finishes,id,Finish.METAL)
	# Only legacy rock banks with the plain, tiled stone. Snow, copper,
	# amber, brass and orbital silhouettes are the local artists' materials.
	if id in [1,2,7,8,11]:
		for piece in ["TerrainFace","Crest"]:
			var n := level.get_node_or_null("WorldPerimeter/"+piece) as MeshInstance3D
			if n and n.material_override is StandardMaterial3D and n.material_override.albedo_texture == MAPS.TEX.s[0]:
				_stamp(n,finishes,id,Finish.SCARP)
	if id in FLOORS:
		for n in level.get_children():
			if not n is MeshInstance3D or not n.mesh is ArrayMesh: continue
			var base := n.material_override as StandardMaterial3D
			if not base or base.resource_name != FLOORS[id] or not base.vertex_color_use_as_albedo: continue
			if not base.albedo_texture or not base.roughness_texture: continue
			var paving := _floor(finishes,id)
			paving.set_shader_parameter("aggregate",base.albedo_texture)
			paving.set_shader_parameter("polish",base.roughness_texture)
			n.material_override = paving
			break
	elif id == 11:
		var deck := legacy.get_node_or_null("AstralObservatory/AstralCauseway/AstralFlagstones") as MeshInstance3D
		if deck and deck.mesh is PlaneMesh and deck.material_override is ShaderMaterial and deck.material_override.get_meta("stone_cut","") == "honed_basalt":
			deck.material_override = _floor(finishes,id)
	level.set_meta(KEY,finishes.values())
	adjust_quality(app,id,q)

static func _unit_box(geo: GeometryInstance3D) -> bool:
	var m: Mesh
	if geo is MeshInstance3D: m = geo.mesh
	elif geo is MultiMeshInstance3D and geo.multimesh: m = geo.multimesh.mesh
	return m is BoxMesh and m.size.is_equal_approx(Vector3.ONE)

static func _old_ink(m: Material, id: int) -> Color:
	if id < 4 and m is StandardMaterial3D and not m.emission_enabled and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		return m.albedo_color
	if m is ShaderMaterial:
		if id == 10 and m.get_shader_parameter("floor_mode") != false: return Color.TRANSPARENT
		var col: Variant = m.get_shader_parameter("tint" if id == 10 else "tone")
		if col is Color: return col
	return Color.TRANSPARENT

static func _stamp(n: MeshInstance3D, finishes: Dictionary, id: int, kind: int) -> void:
	var m := n.material_override as StandardMaterial3D
	if not m or not n.mesh is ArrayMesh or not m.vertex_color_use_as_albedo: return
	if m.emission_enabled or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: return
	n.material_override = _facet(finishes,id,kind,m.albedo_color,true)

static func _facet(pool: Dictionary,id: int,kind: int,ink: Color,stamped: bool) -> ShaderMaterial:
	var key := "%d:%s:%d" % [kind,ink.to_html(false),int(stamped)]
	if pool.has(key): return pool[key]
	var finish := ShaderMaterial.new()
	finish.resource_name = "Atelier %d / %s" % [id,key]
	finish.shader = FACET
	var texture_id: String = ["s","w","m","m","m","s"][kind]
	finish.set_shader_parameter("wash",MAPS.TEX[texture_id][0])
	finish.set_shader_parameter("stone",MAPS.TEX.s[0])
	finish.set_shader_parameter("seams",MAPS.TEX.i[0])
	finish.set_shader_parameter("ink",ink)
	finish.set_shader_parameter("stamped",stamped)
	finish.set_shader_parameter("kind",kind)
	finish.set_shader_parameter("district",id)
	pool[key] = finish
	return finish

static func _floor(pool: Dictionary,id: int) -> ShaderMaterial:
	var floor_mat := ShaderMaterial.new()
	floor_mat.resource_name = "Atelier %d / paving" % id
	floor_mat.shader = PAVING
	floor_mat.set_shader_parameter("district",id)
	floor_mat.set_shader_parameter("stone",MAPS.TEX.s[0])
	floor_mat.set_shader_parameter("seams",MAPS.TEX.i[0])
	if id == 11:
		floor_mat.set_meta("finish_family","flagstones")
		floor_mat.set_meta("stone_cut","honed_basalt")
	pool["paving"] = floor_mat
	return floor_mat

static func adjust_quality(app, id: int, q: int) -> void:
	if id <= 0 or not is_instance_valid(app.level) or not app.level.has_meta(KEY): return
	for finish: ShaderMaterial in app.level.get_meta(KEY):
		finish.set_shader_parameter("grade",clampi(q,0,2))
