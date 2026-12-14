extends RefCounted

# A physical, two-sided return sign fitted to the *live* gate. The original
# label, film, clock, interaction, charging and travel sequence remain in charge.
const Rig = preload("res://scripts/portal_rig.gd")
const Trips = preload("res://scripts/expansion_progress.gd")

static func apply(app, id: int, _q: int) -> void:
	if not Trips.ALL.has(id) or not is_instance_valid(app.world): return
	var gate: Node3D = app.world.return_portal
	if not is_instance_valid(gate) or gate.has_node("ReturnMarquee"): return
	var rig := gate.get_node_or_null("PortalRig")
	if not rig or rig.get_meta("signature", -1) != id or not rig.has_node("PortalMembrane"): return
	var shell := rig.get_node_or_null("StructuralShell") as MeshInstance3D
	if not shell: return
	for child in gate.get_children():
		if child is Label3D and child.text == Trips.RETURN_LABEL.to_upper():
			var sign := MeshInstance3D.new()
			sign.name = "ReturnMarquee"
			sign.position.y = maxf(child.position.y, 2.84)
			sign.mesh = Marquee.new().build(id, shell.position.y - sign.position.y)
			sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gate.add_child(sign)
			# One front-facing caption per side, never mirrored lettering.
			child.position = Vector3(0, sign.position.y, -0.084)
			var back := child.duplicate(0) as Label3D
			back.name = "ReverseCaption"
			back.position = Vector3(0, 0, 0.084)
			back.rotation.y = 0.0
			sign.add_child(back)
			return

# One opaque vertex-coloured mesh: mounting shoes, polished bevel, inset
# enamel and luminous seals. No extra light, transparent surface or frame loop.
class Marquee:
	var st := SurfaceTool.new()
	var metal: Color
	var light: Color
	var ink: Color
	var face := 1.0

	func build(id: int, center: float) -> ArrayMesh:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		metal = Color(Rig.METALS[id])
		light = Color(Rig.ACCENTS[id])
		ink = Color("081622").lerp(metal, 0.09)
		var clip := 0.063 + 0.11 / float(Rig.SHAPES[id])
		for side in [-1.0, 1.0]:
			face = side
			# Fit the two struts to the actual profile, including asymmetric gates.
			for s in [-1.0, 1.0]:
				var foot: Vector2 = Rig.point(s * 0.49, id) * 1.08 + Vector2(0, center)
				var shoulder := Vector2(s * 0.59, -0.163)
				line(foot, shoulder, 0.082, metal.darkened(0.55), 0.028)
				line(foot, shoulder, 0.039, metal, 0.032)
				line(foot.lerp(shoulder, 0.17), shoulder, 0.016, light, 0.036)
			var outer := frame(1.034, 0.205, clip, 0.037)
			var bezel := frame(1.014, 0.185, clip * 0.92, 0.066)
			var inset := frame(0.974, 0.149, clip * 0.74, 0.057)
			for i in 8:
				var j := (i + 1) % 8
				var tint := metal.lightened(0.33) if i < 2 or i == 7 else metal.darkened(0.35)
				if side > 0.0:
					quad(outer[i], outer[j], outer[j] * Vector3(1,1,-1), outer[i] * Vector3(1,1,-1), metal.darkened(0.61))
				quad(outer[i], outer[j], bezel[j], bezel[i], tint)
				quad(bezel[i], bezel[j], inset[j], inset[i], metal.darkened(0.43) if i == 0 else metal)
				tri(inset[i], inset[j], Vector3(0,0,face * 0.057), ink)
			# A narrow lit seam under the metal lip and an engraved local seal.
			line(Vector2(-0.54,-0.165),Vector2(0.54,-0.165),0.012,light,0.067)
			for s in [-1.0, 1.0]:
				line(Vector2(s*0.695,-0.094),Vector2(s*0.695,0.094),0.012,metal,0.064)
				seal(id, Vector2(s*0.821,0))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(m)
		return st.commit()

	func frame(w: float, h: float, cut: float, depth: float) -> PackedVector3Array:
		var z := depth * face
		return PackedVector3Array([Vector3(cut-w,h,z),Vector3(w-cut,h,z),Vector3(w,h-cut,z),
			Vector3(w,cut-h,z),Vector3(w-cut,-h,z),Vector3(cut-w,-h,z),Vector3(-w,cut-h,z),Vector3(-w,h-cut,z)])

	func tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
		st.set_color(col)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

	func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
		tri(a,b,c,col)
		tri(a,c,d,col)

	func line(a: Vector2,b: Vector2,width: float,col: Color,depth := 0.069) -> void:
		var n := (b-a).orthogonal().normalized() * width * 0.5
		var p := Vector3(a.x,a.y,depth * face)
		var q := Vector3(b.x,b.y,depth * face)
		var v := Vector3(n.x,n.y,0)
		quad(p+v,p-v,q-v,q+v,col)

	func seal(id: int, p: Vector2) -> void:
		var tint := light.darkened(0.32)
		match id:
			1: # Branch with paired leaves.
				line(p+Vector2(0,-0.095),p+Vector2(0,0.098),0.022,light)
				for s in [-1,1]:
					for i in 2:
						var a := p + Vector2(0,i*0.065-0.065)
						line(a,a+Vector2(s*(0.084-0.032*i),0.062),0.033,light)
			2: # A cut quartz shard.
				for s in [-1,1]:
					var b := p+Vector2(0.078*s,0.015)
					line(p+Vector2(0,0.10),b,0.03,light)
					line(p-Vector2(0,0.10),b,0.03,light)
				line(p-Vector2(0,0.1),p+Vector2(0,0.1),0.022,tint)
			3,10: # Escapement / Saturn.
				var r := 0.087 if id == 3 else 0.064
				for i in 12:
					line(p+Vector2.from_angle(i*TAU/12)*r,p+Vector2.from_angle((i+1)*TAU/12)*r,0.022,light)
				if id == 3:
					line(p,p+Vector2(0,0.066),0.022,light)
					line(p,p+Vector2(0.044,-0.022),0.022,light)
				else:
					line(p-Vector2(0.107,0.042),p+Vector2(0.107,0.042),0.025,light)
			5: # Sixfold crystal.
				for i in 6:
					var v := Vector2.from_angle(i*TAU/6)
					line(p,p+v*0.104,0.021,light)
					for s in [-1,1]:
						line(p+v*0.051,p+v.rotated(s*0.41)*0.084,0.016,light)
			6: # Hot ingots in a stack.
				for i in 3:
					var a := p+Vector2(0,i*0.062-0.062)
					var v := Vector2(0.094-i*0.023,0)
					line(a-v,a+v,0.036,light if i == 2 else tint)
			7: # Beacon and two shafts over the quay.
				line(p+Vector2(0,-0.077),p+Vector2(0,0.094),0.039,light)
				line(p-Vector2(0.082,0.077),p+Vector2(0.082,-0.077),0.021,tint)
				for s in [-1,1]:
					line(p+Vector2(0,0.050),p+Vector2(s*0.103,0.015),0.025,light)
			8: # Storm flash.
				var v := Vector2(0.054,0.1)
				var h := Vector2(0.054,0)
				line(p+v,p-h,0.036,light)
				line(p-h,p+h,0.036,light)
				line(p+h,p-v,0.036,light)
			9: # Amber drop.
				for s in [-1,1]:
					var b := p+Vector2(0.069*s,-0.034)
					line(p+Vector2(0,0.104),b,0.029,light)
					line(b,p-Vector2(0,0.098),0.033,light)
				line(p+Vector2(-0.024,-0.029),p+Vector2(0,0.019),0.019,tint)
			11: # Compass rose.
				for i in 8:
					var v := Vector2.from_angle(i*TAU/8)
					var major := i % 2 == 0
					line(p+v*0.022,p+v*(0.109 if major else 0.074),0.025 if major else 0.019,light if major else tint)
