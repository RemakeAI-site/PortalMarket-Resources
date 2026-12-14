extends RefCounted

## Chronos 2.7 — use the existing rigid anchors, not one mega-mesh. Each
## sign stays independent, and each set of accessories follows its torso.
## No polling, scene-wide quality mutation or shared Art mesh mutation.
const KEY := &"chronos_fixtures_27"
const GRAIN := "res://scripts/chr_terrain.gdshader"
enum Piece { SIGN, OUTFIT, PLINTH, BEZEL, TICK }
# All distances are larger than the corresponding interaction range. Pins
# and wardrobe trim have a separate, shorter reach than the intact frame.
const REACH := [[26.,34.,0.], [15.,23.,0.], [0.,0.,0.], [0.,0.,0.], [12.,18.,26.]]

static func attach(app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or not is_instance_valid(app.world) or app.world.w != 3: return
	if root.has_meta(KEY):
		quality(app,root,q)
		return
	var entries := []
	var cache := {}
	var level: Node3D = app.level
	# Both time-zone signs precede Chronos27, the remaining four belong
	# to it. Resolve only the civic post layout, never a journal or gauge.
	for parent: Node3D in [level,root]:
		for post in parent.get_children():
			if post.get_class()!=&"Node3D" or post.get_script() or post.get_child_count()!=8: continue
			var label := post.get_child(-1) as Label3D
			if label and label.position.is_equal_approx(Vector3(0,1.376,.093)):
				_join(post,Piece.SIGN,cache,entries)
	for actor: Dictionary in app.world.actors.values():
		var mount := actor.body.find_child("CharacterWardrobe",true,false) as BoneAttachment3D
		if mount and mount.bone_name==&"torso": _join(mount,Piece.OUTFIT,cache,entries)
	_portal(app.world.gate.get_node_or_null("PortalRig"),entries)
	# Terraces and coping share a single *per visit* shader material.
	var floor_node := level.get_node_or_null("ChronosTerraces") as MeshInstance3D
	var grain := floor_node.material_override as ShaderMaterial if floor_node else null
	if grain and (not grain.shader or grain.shader.resource_path!=GRAIN): grain=null
	root.set_meta(KEY,[entries,grain])
	quality(app,root,q)

static func quality(_app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root) or not root.has_meta(KEY): return
	var kit: Array = root.get_meta(KEY)
	var tier := clampi(q,0,2)
	if kit[1]: kit[1].set_shader_parameter(&"fine",tier>0)
	for item: Array in kit[0]:
		# A recruited actor can disappear before a later settings change.
		if not is_instance_valid(item[0]): continue
		var m: GeometryInstance3D = item[0]
		var part: int = item[1]
		var main := part==Piece.SIGN or part==Piece.PLINTH
		var casts := (tier>0 and main) or (tier==2 and part==Piece.OUTFIT)
		m.cast_shadow = item[2] if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = REACH[part][tier]
		m.visibility_range_end_margin = 1.15 if m.visibility_range_end>0. else 0.

static func _plain(n: Node) -> Mesh:
	if not (n is MeshInstance3D or n is MultiMeshInstance3D): return null
	if n.get_child_count() or n.get_script() or not n.visible or n.has_meta(&"use") or n.has_meta(&"chrono_motion"): return null
	if n.layers!=1 or n.transparency or n.material_overlay or n.visibility_range_begin or n.visibility_range_end: return null
	var mat := n.material_override as StandardMaterial3D
	if not mat or mat.transparency or mat.next_pass or mat.albedo_color.a<.999: return null
	if n is MeshInstance3D:
		if not n.mesh or n.mesh.get_surface_count()!=1 or n.get_surface_override_material(0) or n.skin: return null
		return n.mesh
	var mm: MultiMesh=n.multimesh
	if not mm or mm.use_custom_data or mm.use_colors or mm.visible_instance_count>=0: return null
	return mm.mesh

static func _join(anchor: Node3D, part: int, cache: Dictionary, entries: Array) -> void:
	var pieces := []
	for node in anchor.find_children("*","GeometryInstance3D",part==Piece.OUTFIT,false):
		var source := _plain(node)
		if not (source is BoxMesh or source is CylinderMesh or source is SphereMesh): continue
		if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
		var mat: StandardMaterial3D = node.material_override
		if mat.emission_enabled or mat.metallic or mat.albedo_texture or mat.normal_enabled or mat.vertex_color_use_as_albedo: continue
		if not is_equal_approx(mat.roughness,.86) or not is_equal_approx(mat.metallic_specular,.22): continue
		pieces.append([node,source])
	if pieces.size()<2: return
	# The cloth and skin are not included. Reproduce the matte, untextured
	# trim with one vertex-colour material shared only by this visit.
	if not cache.has(&"coat"):
		var paint := pieces[0][0].material_override.duplicate() as StandardMaterial3D
		paint.albedo_color=Color.WHITE
		paint.vertex_color_use_as_albedo=true
		paint.vertex_color_is_srgb=true
		cache[&"coat"]=paint
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offset := 0
	var local := anchor.global_transform.affine_inverse()
	for pair: Array in pieces:
		var n: GeometryInstance3D = pair[0]
		var mesh: Mesh = pair[1]
		if not cache.has(mesh): cache[mesh]=mesh.surface_get_arrays(0)
		var streams: Array = cache[mesh]
		var pts: PackedVector3Array = streams[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = streams[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = streams[Mesh.ARRAY_INDEX]
		var mm: MultiMesh = n.multimesh if n is MultiMeshInstance3D else null
		tool.set_color(n.material_override.albedo_color)
		var xf := n.transform if n.get_parent()==anchor else local*n.global_transform
		for i in (mm.instance_count if mm else 1):
			var pose := xf*mm.get_instance_transform(i) if mm else xf
			var normal_xf := pose.basis.inverse().transposed()
			for k in pts.size():
				tool.set_normal((normal_xf*normals[k]).normalized())
				tool.add_vertex(pose*pts[k])
			for index in indices: tool.add_index(offset+index)
			offset+=pts.size()
	var out := MeshInstance3D.new()
	out.name = "StationPlate" if part==Piece.SIGN else "TravelGear"
	out.mesh = tool.commit()
	out.material_override=cache[&"coat"]
	anchor.add_child(out)
	entries.append([out,part,out.cast_shadow])
	for pair: Array in pieces: pair[0].free()

static func _portal(rig: Node3D, entries: Array) -> void:
	if not rig or rig.get_meta(&"signature",-1)!=3: return
	for child in rig.get_children():
		# Godot auto-renames the second WorldCraft_03. The two fittings
		# are mirrored about the membrane and sit on the same .163 m datum.
		if child.get_class()==&"Node3D" and not child.get_script() and is_equal_approx(absf(child.position.z),.163):
			for fitting in child.get_children():
				if _plain(fitting) is BoxMesh: entries.append([fitting,Piece.TICK,fitting.cast_shadow])
		elif _plain(child):
			# Keep both main ring profiles and the feet as shadow casters.
			# The gasket, tiny clasps and light strips sit on that profile.
			# No edit to Rotor, GateClock, PortalMembrane or any particles.
			var inset := child.name in [&"RecessedGasket",&"LuminousFillet"] or child is MultiMeshInstance3D
			entries.append([child,Piece.BEZEL if inset else Piece.PLINTH,child.cast_shadow])
