extends RefCounted

# Finish the original surfaces in-place. The structural floors, interactable dirt
# mesh and ServiceDeck light rails never change transforms, layers or ownership.
const FINISH = preload("res://scripts/store_paving.gdshader")
const MARKS = preload("res://scripts/store_footfall.gdshader")
const TILES = preload("res://portal_surfaces/floor_tiles.tres")
const CONCRETE = preload("res://portal_surfaces/utility_concrete.tres")
const OAK = preload("res://portal_surfaces/shelf_wood.tres")
const MAP = preload("res://scripts/field_materials.gd")
const KEY := &"portovaya_paving"

static func _surface(kind: int, label: String, edge: float, q: int, grain: Texture2D, bump: Texture2D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "Store / " + label
	mat.shader = FINISH
	mat.set_shader_parameter("zone",kind)
	mat.set_shader_parameter("east",edge)
	mat.set_shader_parameter("relief",q>0)
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("relief_tex",bump)
	mat.set_shader_parameter("aggregate",CONCRETE.albedo_texture)
	mat.set_shader_parameter("wear",CONCRETE.roughness_texture)
	if kind == 0:
		mat.set_shader_parameter("timber",OAK.albedo_texture)
		mat.set_shader_parameter("wear",TILES.roughness_texture)
	return mat

static func _place(n: MeshInstance3D, at: Vector3, dim: Vector3) -> bool:
	return n.position.is_equal_approx(at) and n.scale.is_equal_approx(dim)

static func apply(app,level: Node3D,shop,q: int) -> void:
	if not is_instance_valid(level) or not shop: return
	if level.has_meta(KEY):
		for material in level.get_meta(KEY):
			material.set_shader_parameter("relief",q>0)
		return
	var gallery := level.find_child("ShopWallFinish",true,false)
	if not gallery: return
	var h := gallery.get_parent()
	var edge := float(app.g.right())
	var stage := int(shop.s.stage)
	var hall := _surface(0,"Honed limestone and oak",edge,q,TILES.albedo_texture,TILES.normal_texture)
	var depot := _surface(1,"Receiving - cast concrete",edge,q,MAP.TEX.s[0],MAP.TEX.s[1])
	var sill := _surface(2,"Service sill",edge,q,MAP.TEX.m[0],MAP.TEX.m[1])
	var deck := _surface(3,"Inspected deck",edge,q,MAP.TEX.m[0],MAP.TEX.m[1])
	var rug := _surface(4,"Wool runner",edge,q,MAP.TEX.f[0],MAP.TEX.f[1])
	var old: Array[GeometryInstance3D] = []
	var changed := false
	for child in h.get_children():
		var part := child as MeshInstance3D
		var batch := child as MultiMeshInstance3D
		if batch and batch.multimesh:
			var group := batch.multimesh
			# Only the shop's 0.75 m legacy wood squares and the row of
			# translucent kickboard shadows. Both baked into the new finish.
			if group.mesh.resource_path.begins_with("res://assets/shop/floor-wood.glb::") and group.instance_count == 11+4*stage:
				old.append(batch)
			elif group.mesh is BoxMesh and batch.material_override is StandardMaterial3D:
				if group.instance_count == stage and batch.material_override.albedo_color.is_equal_approx(Color("5e6a761d")):
					old.append(batch)
				elif group.instance_count == 3 and batch.material_override == CONCRETE:
					# Original street() batched one outside slab with the two
					# receiving slabs. The shader preserves its stock UVs outside.
					batch.material_override = depot
			continue
		if not part: continue
		if part.mesh.resource_path.begins_with("res://assets/home/rugDoormat.glb::") and part.position.is_equal_approx(Vector3(-.935,0,2.9915)):
			part.material_override = rug
			continue
		if not (part.mesh is BoxMesh and part.material_override is StandardMaterial3D): continue
		var source := part.material_override as StandardMaterial3D
		if source.albedo_texture == TILES.albedo_texture and _place(part,Vector3((edge-3.)*.5,-.11,0),Vector3(edge+3.2,.21,6.1)):
			part.material_override = hall
			changed = true
		elif source == CONCRETE and (_place(part,Vector3(2.08,-.08,-4.39),Vector3(1.61,.16,2.88)) or _place(part,Vector3(4.32,-.08,-4.39),Vector3(3,.16,2.88))):
			part.material_override = depot
		elif source.albedo_color.is_equal_approx(Color("435360")) and is_equal_approx(part.position.z,-5.7) and is_equal_approx(part.scale.z,5.51):
			part.material_override = sill
		elif source.albedo_color.is_equal_approx(Color("5e6a761d")) and _place(part,Vector3(part.position.x,.007,-2.87),Vector3(5.9,.015,.25)):
			old.append(part)
	if changed:
		# This exact diamond batch is replaced by a flush, anti-aliased inlay,
		# not an extra plane, so it can't fight with grout at a grazing angle.
		var studs := gallery.get_node_or_null("TextileGallery/FloorInlay") as MultiMeshInstance3D
		if studs and studs.multimesh and studs.multimesh.mesh is PlaneMesh: old.append(studs)
		for overlay in old: overlay.hide()
	var ops := h.get_node_or_null("PortalOperations/ServiceDeck")
	if ops:
		for n in ops.get_children():
			var plates := n as MultiMeshInstance3D
			if not plates or not plates.multimesh or not plates.multimesh.mesh is BoxMesh: continue
			var enamel := plates.material_override as StandardMaterial3D
			if enamel and enamel.albedo_color.to_html(false) in ["7c8990","4c6267"]:
				plates.material_override = deck
	var spot := shop.floor_spot as MeshInstance3D
	if spot and spot.mesh is SphereMesh and spot.position.is_equal_approx(Vector3(.03,.008,.78)):
		var stain := ShaderMaterial.new()
		stain.resource_name = "Store / Muddy tread"
		stain.shader = MARKS
		stain.set_shader_parameter("grit",MAP.TEX.s[0])
		spot.material_override = stain
	level.set_meta(KEY,[hall,depot,sill,deck,rug])
