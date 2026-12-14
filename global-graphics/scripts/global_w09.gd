extends RefCounted

# Тихая Орбита / C-10. Two static, independently culled assemblies. The bodywork
# and the opal lenses have a surface each; no lights or per-frame updates.
const IVORY := Color("f5e5c4")
const BONE := Color("d5bd98")
const ALLOY := Color("94a79b")
const SATIN := Color("d69453")
const BRASS := Color("aa6336")
const OXIDE := Color("bd512a")
const PETROL := Color("346058")
const SEAL := Color("182e30")
const RUBBER := Color("142124")
const OPAL := Color("ffd699")
const LAMP := Color("ffac56")
const JADE := Color("ace1cd")

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	# Vertices follow the outer edge, counterclockwise seen from outside.
	func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Color) -> void:
		var n := (b - a).cross(d - a).normalized()
		var i := points.size()
		points.append(a); points.append(b); points.append(c); points.append(d)
		for j in 4:
			normals.append(n)
			colors.append(tone)
		indices.append(i); indices.append(i + 2); indices.append(i + 1)
		indices.append(i); indices.append(i + 3); indices.append(i + 2)

	func box(c: Vector3, size: Vector3, tone: Color, roll: float = 0.0, sweep: Vector2 = Vector2.ZERO) -> void:
		var x := Vector3(cos(roll), sin(roll), 0.0) * (size.x * 0.5)
		var y := Vector3(-sin(roll), cos(roll), 0.0) * (size.y * 0.5)
		var z := Vector3(sweep.x,sweep.y,size.z) * 0.5
		panel(c-x-y+z, c+x-y+z, c+x+y+z, c-x+y+z, tone)
		panel(c+x-y-z, c-x-y-z, c-x+y-z, c+x+y-z, tone)
		panel(c+x-y+z, c+x-y-z, c+x+y-z, c+x+y+z, tone)
		panel(c-x+y+z, c-x+y-z, c-x-y-z, c-x-y+z, tone)
		panel(c-x+y+z, c+x+y+z, c+x+y-z, c-x+y-z, tone)
		panel(c-x-y-z, c+x-y-z, c+x-y+z, c-x-y+z, tone)

	func emit(parent: Node3D, title: String, lit: bool) -> void:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = points
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_COLOR] = colors
		arr[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			mat.metallic = 0.24
			mat.roughness = 0.42
			mat.emission_enabled = true
			mat.emission = Color.WHITE
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission_energy_multiplier = 0.15
		var node := MeshInstance3D.new()
		node.name = title
		node.mesh = m
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

var body := Batch.new()
var lenses := Batch.new()

static func decorate(parent: Node3D, _quality: int) -> void:
	var hall := parent.get_parent().find_child("EnamelTransitHall", true, false) as Node3D
	if not hall or parent.has_node("ConcourseRibwork"): return
	var concourse = new()
	concourse.hall_frame(hall)
	concourse.body.emit(parent, "ConcourseRibwork", false)
	concourse.lenses.emit(parent, "ConcourseOpalLenses", true)
	var dock = new()
	dock.cradle()
	dock.body.emit(parent, "SwallowServiceCradle", false)
	dock.lenses.emit(parent, "ServiceCradleLenses", true)

# Lathed, chamfered section in the arch plane. Specify the section from its
# inner/rear corner towards the camera, then outward, then back to the shell.
func arch(c: Vector3, r: Vector2, section: Array, paint: Array, count: int, start: float = 0.0, finish: float = PI) -> void:
	var last := PackedVector3Array()
	for i in count + 1:
		var angle := lerpf(start, finish, float(i)/count)
		var ray := Vector3(cos(angle), sin(angle), 0.0)
		var cur := PackedVector3Array()
		var foot := c + ray * Vector3(r.x, r.y, 0.0)
		for q: Vector2 in section:
			cur.append(foot + ray*q.x + Vector3.BACK*q.y)
		if i != 0:
			for k in paint.size():
				var tint: Color = paint[k]
				var batch := lenses if tint == OPAL or tint == LAMP or tint == JADE else body
				batch.panel(last[k], last[k+1], cur[k+1], cur[k], tint)
		last = cur

func hall_frame(hall: Node3D) -> void:
	# The portholes follow the actual cut-outs in the original canopy:
	# 36 meridians, 16 stations along a gently flared elliptical roof.
	for j in [3, 6, 9, 12]:
		var d := float(j)/16.0
		var z := lerpf(12.32, -6.69, d)
		var rx := lerpf(9.49, 9.95, d)
		var ry := lerpf(6.7, 10.22, smoothstep(0.0, 1.0, d)) + 0.58*sin(d*PI)
		var c := Vector3(0, 0.63, z)
		var r := Vector2(rx, ry)
		var span := PI/12.0 + 0.028
		for s in [-1.0, 1.0]:
			var lo := 0.0 if s > 0 else PI - span
			arch(c, r, [Vector2(0.07,-0.17),Vector2(-0.15,-0.17),Vector2(-0.22,-0.11),Vector2(-0.22,0.11),Vector2(-0.15,0.17),Vector2(0.07,0.17)], [BONE,SATIN,IVORY,SATIN,BONE], 5, lo, lo + span)
			var x: float = s * (rx - 0.08)
			body.box(Vector3(x,0.47,z), Vector3(0.36,0.94,0.49), PETROL)
			body.box(Vector3(x,0.88,z), Vector3(0.4,0.13,0.5), BRASS)
			lenses.box(Vector3(x-s*0.19,0.58,z), Vector3(0.031,0.23,0.14), LAMP)
			if j == 6 or j == 12:
				# Sweep the sill's head to the opposite jamb, following both
				# the widening roof and its change in elevation.
				var nd := float(j-3)/16.0
				var nx := lerpf(9.49, 9.95, nd)
				var ny := lerpf(6.7, 10.22, smoothstep(0.0, 1.0, nd)) + 0.58*sin(nd*PI)
				var a := PI/12.0
				var lean := Vector2(s*(nx-rx)*cos(a), (ny-ry)*sin(a))
				var p := Vector3(s*(rx*cos(a)-0.073)+lean.x*0.5, 0.63+ry*sin(a)+lean.y*0.5, z+19.01*1.5/16.0)
				body.box(p, Vector3(0.31,0.26,3.79), SEAL,0.0,lean)
				body.box(p+Vector3(-s*0.11,-0.085,0), Vector3(0.24,0.13,3.71), BONE,0.0,lean)
				lenses.box(p+Vector3(-s*0.236,-0.087,0), Vector3(0.022,0.063,3.16), OPAL,0.0,lean*0.89)
	# Roll-formed midspan ring. The inner rail carries recessed amber lighting;
	# three banded fasteners per side lock it to the roof.
	var d := 9.0/16.0
	var c := Vector3(0, 0.63, lerpf(12.32,-6.69,d))
	var r := Vector2(lerpf(9.49,9.95,d),lerpf(6.7,10.22,smoothstep(0.0,1.0,d))+0.58*sin(d*PI))
	arch(c, r, [Vector2(0.04,-0.2),Vector2(-0.24,-0.2),Vector2(-0.33,-0.13),Vector2(-0.33,0.13),Vector2(-0.24,0.2),Vector2(-0.095,0.2),Vector2(-0.045,0.18),Vector2(0.05,0.18)], [BONE,BRASS,IVORY,SATIN,BONE,OXIDE,SEAL], 32, 0.27, PI-0.27)
	for j in 10:
		var step := (PI - 0.60)/10.0
		var a := 0.30 + step*j
		arch(c, r, [Vector2(-0.315,-0.105),Vector2(-0.36,-0.079),Vector2(-0.36,0.079),Vector2(-0.315,0.105)], [SEAL,OPAL,SEAL], 3, a+0.022, a+step-0.022)
		var b := a + 0.5*step
		var p := c + Vector3((r.x-0.34)*cos(b),(r.y-0.34)*sin(b),0.0)
		body.box(p,Vector3(0.12,0.17,0.46),PETROL,b)
		body.box(p+Vector3.BACK*0.23,Vector3(0.074,0.11,0.053),SATIN,b)
	# Recessed transom, with the original name and planet emblem intact.
	for label: Label3D in hall.find_children("*","Label3D",true,false):
		if not label.text.begins_with("ТИХАЯ ОРБИТА"): continue
		var width := label.get_aabb().size.x
		label.pixel_size = minf(0.0105, label.pixel_size * 6.28 / maxf(0.01,width))
		label.position = Vector3(0,2.795,-5.689)
		label.modulate = Color("ffebc5")
		label.outline_size = 3
		break
	body.box(Vector3(0,2.795,-6.034),Vector3(7.21,0.74,0.538),IVORY)
	body.box(Vector3(0,2.795,-5.763),Vector3(7.09,0.636,0.081),SEAL)
	body.box(Vector3(0,2.414,-6.039),Vector3(7.03,0.084,0.474),BRASS)
	body.box(Vector3(0,3.167,-5.94),Vector3(6.82,0.052,0.306),SATIN)
	for s in [-1.0,1.0]:
		var x: float = s*3.47
		body.box(Vector3(x,2.80,-5.752),Vector3(0.20,0.58,0.114),PETROL)
		for j in 3:
			lenses.box(Vector3(x,2.65+0.15*j,-5.684),Vector3(0.096,0.083,0.035),LAMP if j<2 else OPAL)
		# Swept wings tie the existing crest to the glazing sill.
		for j in 3:
			var width := 3.22 + 0.59*j
			var mid: float = s*(3.46 + 0.5*width)
			var y := 2.521 + j*0.158
			body.box(Vector3(mid,y,-6.067), Vector3(width,0.139,0.427), [OXIDE,BRASS,IVORY][j])
			if j == 2:
				lenses.box(Vector3(mid,y,-5.846),Vector3(width-0.42,0.067,0.029),OPAL)
		for k in 3:
			var p := Vector3(s*(7.99 + 0.298*k),2.638,-6.103)
			body.box(p, Vector3(0.205,0.51,0.239), PETROL,-s*0.43)
			lenses.box(p+Vector3.BACK*0.129,Vector3(0.108,0.36,0.041),LAMP,-s*0.43)
		# A fluted pressure lock on each shoulder of the picture window.
		var center := Vector3(0,0.63,-6.12)
		for j in 5:
			var a := 0.253 + 0.185*j
			if s < 0: a = PI - a
			var dir := Vector3(cos(a),sin(a),0)
			var p := center + dir * Vector3(9.44,9.65,0)
			body.box(p, Vector3(0.435,0.78,0.443), PETROL,a)
			body.box(p+Vector3.BACK*0.244, Vector3(0.384,0.66,0.091), BONE,a)
			body.box(p+Vector3.BACK*0.299, Vector3(0.20,0.476,0.035), SEAL,a)
			lenses.box(p+Vector3.BACK*0.328, Vector3(0.11,0.36,0.032), OPAL,a)

func cradle() -> void:
	# Dry dock 02: feet share the exact axes of the two pairs of mooring
	# bollards, leaving the shuttle, service aisle and overhead clearance open.
	var loc := Vector3(-15.2,0,-23.77)
	for row in 2:
		var c := loc + Vector3(0,1.88,1.76 if row == 0 else -1.73)
		var r := Vector2(4.30,4.55)
		arch(c,r,[Vector2(-0.32,-0.31),Vector2(-0.32,-0.16),Vector2(-0.32,0.16),Vector2(-0.32,0.31),Vector2(-0.22,0.398),Vector2(0.115,0.398),Vector2(0.243,0.334),Vector2(0.34,0.246),Vector2(0.34,-0.246),Vector2(0.243,-0.334),Vector2(-0.32,-0.31)], [BONE,SEAL,BONE,SATIN,IVORY,OXIDE,BONE,PETROL,BRASS,BONE],28)
		for j in 12:
			var a := j*PI/12.0
			arch(c,r,[Vector2(-0.339,-0.084),Vector2(-0.339,0.084)], [OPAL if row == 0 else JADE], 3, a+0.049, a+0.213)
			var b := a + PI/24
			var p := c + Vector3(4.29*cos(b),4.54*sin(b),0.412)
			body.box(p, Vector3(0.123,0.189,0.062),BRASS,b)
			body.box(p + Vector3.BACK*0.044,Vector3(0.077,0.093,0.041),IVORY,b)
		for s in [-1.0,1.0]:
			var foot := c + Vector3(s*4.3,0,0)
			body.box(foot+Vector3.UP*0.207,Vector3(0.80,0.47,0.875),SEAL)
			body.box(foot+Vector3.UP*0.50,Vector3(0.758,0.136,0.894),SATIN)
			body.box(foot+Vector3.UP*0.222+Vector3.BACK*0.45,Vector3(0.57,0.275,0.063),PETROL)
			for k in 3:
				lenses.box(foot+Vector3((k-1)*0.156,0.226,0.499),Vector3(0.082,0.187,0.036),LAMP if row==0 else JADE,-0.33)
			var a := PI/4 if s>0 else 3*PI/4
			var p := c + Vector3(4.3*cos(a),4.55*sin(a),0)
			body.box(p,Vector3(0.78,0.86,0.923),PETROL,a)
			body.box(p+Vector3.BACK*0.489,Vector3(0.559,0.631,0.122),SATIN,a)
			body.box(p+Vector3.BACK*0.564,Vector3(0.398,0.402,0.076),SEAL,a)
			lenses.box(p+Vector3.BACK*0.61,Vector3(0.237,0.225,0.028),OPAL,a)
	# The central rail links the two frames; a short retracted inspection
	# head and a pair of roof-mounted tie bars leave the cockpit exposed.
	for s in [-1.0,1.0]:
		body.box(loc+Vector3(s*3.08,5.117,0.015),Vector3(0.246,0.273,3.53),SATIN,s*0.788)
		body.box(loc+Vector3(s*0.487,6.43,0.015),Vector3(0.201,0.355,4.68),BONE)
		body.box(loc+Vector3(s*0.487,6.216,0.015),Vector3(0.136,0.099,4.54),OXIDE)
	body.box(loc+Vector3(0,6.205,0.49),Vector3(1.40,0.66,1.42),PETROL)
	body.box(loc+Vector3(0,5.88,0.49),Vector3(1.18,0.19,1.23),IVORY)
	body.box(loc+Vector3(0,5.56,0.49),Vector3(0.551,0.50,0.603),BRASS)
	body.box(loc+Vector3(0,5.286,0.49),Vector3(0.839,0.175,0.81),SEAL)
	lenses.box(loc+Vector3(0,5.185,0.49),Vector3(0.672,0.055,0.65),OPAL)
	for j in 5:
		lenses.box(loc+Vector3((j-2.0)*0.204,6.165,1.21),Vector3(0.10,0.252,0.06),LAMP,0.30)
