extends RefCounted

const Finish = preload("res://scripts/field_materials.gd")


const LIMITS = {
	1: Vector3(23.86, -30.85, 13.85), 
	2: Vector3(23.86, -30.85, 13.85), 
	3: Vector3(23.86, -30.85, 13.85), 
	5: Vector3(23.86, -30.7, 13.4), 
	6: Vector3(26.65, -32.9, 13.4), 
	7: Vector3(24.77, -32.28, 13.4), 
	8: Vector3(25.46, -32.44, 13.4), 
	9: Vector3(25.02, -32.4, 13.43), 
	10: Vector3(25.14, -32.4, 13.43), 
	11: Vector3(26.0, -32.4, 13.43), 
}
const FOUNDATIONS = {
	1: "2d4840", 2: "3e344a", 3: "2e4157", 5: "516779", 6: "684535", 
	7: "30464b", 8: "302f39", 9: "584536", 10: "37434a", 11: "42394b", 
}
const STYLE = {1: "s", 2: "s", 3: "m", 5: "i", 6: "c", 7: "s", 8: "s", 9: "s", 10: "m", 11: "s"}


const OUTLINES = {
	1: [[-8, 13], [8, 13], [16, 10], [22, 6], [23, 1], [19, -5], [13, -9], [16, -15], [17, -21], [12, -28], [5, -30], [-5, -29], [-12, -28], [-15, -25], [-15, -19], [-18, -14], [-22, -8], [-23, -1], [-22, 6], [-17, 10]], 
	2: [[-9, 13], [18, 13], [18, 10], [23, 10], [23, -2], [17, -2], [17, -7], [12, -7], [12, -17], [20, -17], [20, -26], [11, -26], [11, -30], [-12, -30], [-12, -26], [-22, -26], [-22, -13], [-17, -13], [-17, -4], [-22, -4], [-22, 10], [-9, 10]], 
	3: [[-8, 13], [9, 13], [9, 10], [19, 10], [23, 5], [23, -16], [18, -25], [11, -30], [-12, -30], [-21, -25], [-23, -16], [-23, 5], [-19, 10], [-8, 10]], 
	5: [[-7, 13], [8, 13], [15, 9], [22, 6], [23, 1], [23, -7], [22.8, -16.5], [21, -21], [20, -28], [13, -30], [3, -30], [-5, -30], [-14, -29], [-18, -27], [-18.5, -21], [-16, -16], [-17, -12], [-22, -7], [-23, 0], [-21, 7], [-14, 10]], 
	6: [[-7, 13], [8, 13], [16, 10], [24, 5], [24, 0], [19, -7], [12, -12], [10, -17], [16, -23], [20, -29], [14, -32], [3, -31], [-6, -26], [-11, -21], [-16, -16], [-21, -12], [-25, -5], [-24, 4], [-18, 9]], 
	7: [[-10, 13], [7, 13], [8, 10], [19, 10], [22, 7], [22, -2], [14, -2], [14, -10], [22, -10], [22, -19], [16, -19], [16, -23], [21, -25], [22, -30], [8, -31], [-3, -31], [-3, -25], [-12, -25], [-18, -18], [-18, -9], [-22, -6], [-22, 8], [-19, 11]], 
	8: [[-8, 13], [8, 13], [15, 10], [22, 7], [23, 1], [16, -3], [12, -4], [12, -7], [19, -9], [23, -15], [24, -25], [18, -30], [4, -32], [-8, -31], [-18, -26], [-22, -18], [-20, -10], [-13, -7], [-13, -4], [-22, -2], [-24, 5], [-19, 9]], 
	9: [[-7, 13], [6, 13], [14, 11], [23, 7], [24, 1], [19, -4], [13, -7], [14, -11], [20, -15], [23, -22], [20, -29], [14, -31], [6, -29], [1, -25], [-6, -26], [-14, -28], [-22, -24], [-24, -17], [-21, -11], [-15, -7], [-17, -4], [-23, -2], [-24, 5], [-19, 10]], 
	10: [[-8, 13], [8, 13], [8, 9], [19, 9], [24, 4], [24, -6], [19, -11], [13, -11], [13, -19], [22, -19], [24, -23], [24, -28], [20, -32], [-20, -32], [-24, -28], [-24, -23], [-20, -19], [-13, -19], [-13, -11], [-19, -11], [-24, -6], [-24, 4], [-19, 9], [-8, 9]], 
	11: [[-8, 13], [8, 13], [15, 10], [22, 7], [25, 0], [24, -8], [20, -14], [24, -20], [23, -27], [18, -31], [9, -32], [1, -30], [-5, -26], [-12, -27], [-20, -23], [-24, -16], [-24, -7], [-22, 0], [-25, 6], [-20, 10], [-13, 11]], 
}
const COPPER_OUTLINE := [[-7,13],[8,13],[16,10],[25,6],[25,0],[25,-7],[23,-17],[22.5,-21],[22,-25],[20,-29],[14,-32],[3,-31],[-6,-28],[-11,-22],[-16,-16],[-21,-12],[-25,-5],[-24,4],[-18,9]]
const SUNKEN_OUTLINE := [[-10,13],[7,13],[8,10],[19,10],[22,7],[22.5,1],[23,-6],[22.5,-15],[22,-21],[22,-27],[19.2,-30],[8,-31],[-3,-31],[-7,-29],[-12,-25],[-18,-18],[-18,-11],[-22,-6],[-22,8],[-19,11]]
const COLOR_ACCENT = {1: "668060", 2: "785c85", 3: "b48a52", 5: "85b7d4", 6: "b5794e", 7: "426c70", 8: "665776", 9: "ba8245", 10: "6292aa", 11: "8881a2"}

const AMBER_OUTLINE=[[-7,13],[6,13],[14,11],[23,7],[24,1],[21,-4],[20,-7],[18.5,-11],[20,-15],[23,-22],[20,-29],[14,-31],[6,-29],[1,-25],[-6,-26],[-14,-28],[-22,-24],[-24,-17],[-21,-11],[-21.5,-7],[-22.5,-4],[-23,-2],[-24,5],[-19,10]]

static func outline(world: int) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	var polygon: Array = OUTLINES[world]
	if world == 6 and ResourceLoader.exists("res://scripts/cpr_terrain.gd"): polygon=COPPER_OUTLINE
	if world == 7 and ResourceLoader.exists("res://scripts/sun_terrain.gd"): polygon=SUNKEN_OUTLINE
	if world==9 and ResourceLoader.exists("res://scripts/amg_terrain.gd"):polygon=AMBER_OUTLINE
	for p in polygon: pts.append(Vector2(p[0], p[1]))
	if world not in [1, 5, 9, 11]: return pts
	var beveled: = PackedVector2Array()
	var k: = 0.21 if world in [1, 9] else 0.11
	for i in pts.size():
		var a: = pts[i]
		var b: = pts[(i + 1) % pts.size()]
		beveled.append(a.lerp(b, k))
		beveled.append(a.lerp(b, 1.0 - k))
	return beveled

static func contains(world: int, pos: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(pos, outline(world))

static func safe_spawn(world: int, pos: Vector2) -> bool:
	var ring: = outline(world)
	if not Geometry2D.is_point_in_polygon(pos, ring): return false
	for i in ring.size():
		var near: = Geometry2D.get_closest_point_to_segment(pos, ring[i], ring[(i + 1) % ring.size()])
		if near.distance_squared_to(pos) < 0.55 * 0.55: return false
	return true

static func mount(a, root: Node3D, world: int, scenery: Node3D = null, collision_only := false) -> void :
	var limits: Vector3 = LIMITS[world]
	if scenery: remove_old_boundary(scenery, limits)
	var p: Node3D = a.group(root)
	p.name = "WorldPerimeter"
	var ring: = outline(world)
	var cache: Dictionary = {}
	var batches: Array[Node3D] = []
	for j in 4:
		var b: Node3D = a.group(p)
		b.name = "ContourQuarter%d" % j
		batches.append(b)
	var structure: = StaticBody3D.new()
	structure.name = "ContourCollision"
	p.add_child(structure)

	for i in ring.size():
		var v: = ring[i]
		var nxt: = ring[(i + 1) % ring.size()]
		var t: = (nxt - v).normalized()
		var outward: = Vector2( - t.y, t.x)
		var center: = (v + nxt) * 0.5
		var length: = v.distance_to(nxt)
		var yaw: = - atan2(t.y, t.x)
		var block: = CollisionShape3D.new()
		var shape: = BoxShape3D.new()
		shape.size = Vector3(length + 0.65, 22.0 if world in [8,9] and collision_only else (10.0 if world in [6,7] and collision_only else 3.8), 0.98)
		block.shape = shape
		block.position = Vector3(center.x + outward.x * 0.34, 1.28, center.y + outward.y * 0.34)
		block.rotation.y = yaw
		structure.add_child(block)

	if collision_only: return

	var seam: = SurfaceTool.new()
	seam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width: = 0.46 if world in [7, 8] else 0.97
	var inside: = PackedVector2Array()
	var outside: = PackedVector2Array()
	for i in ring.size():
		var vertex: = ring[i]
		var outgoing: = (ring[(i + 1) % ring.size()] - vertex).normalized()
		var incoming: = (vertex - ring[posmod(i - 1, ring.size())]).normalized()
		var n: = Vector2( - outgoing.y, outgoing.x)
		var prev: = Vector2( - incoming.y, incoming.x)
		var joint: = (n + prev).normalized()
		joint /= maxf(0.54, joint.dot(n))
		inside.append(vertex - joint * width)
		outside.append(vertex + joint * 0.68)
	for i in ring.size():
		var j: = (i + 1) % ring.size()
		for q in [inside[i], outside[j], inside[j], inside[i], outside[i], outside[j]]:
			var lum: = 0.72 + 0.1 * sin(q.x * 0.68 + q.y * 0.48)
			seam.set_color(Color(lum, lum, lum))
			seam.add_vertex(Vector3(q.x, -0.23, q.y))
	seam.generate_normals()
	var seal: = MeshInstance3D.new()
	seal.name = "OpaqueTerrainJoin"
	seal.mesh = seam.commit()
	var seal_mat: = detail(a.mat(FOUNDATIONS[world]), world, cache).duplicate() as StandardMaterial3D
	seal_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	seal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	seal_mat.vertex_color_use_as_albedo = true
	seal.material_override = seal_mat
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(seal)

	rim(a, p, world, ring, batches, cache)
	for b in batches: merge_side(b, world, cache)



const CROSS = {
	1: [[0, -0.12], [0.27, 0.23], [1.75, 0.49], [2.91, 0.76], [4.81, 1.0], [6.45, 0.65], [8.0, -0.25]], 
	2: [[0, -0.13], [0.12, 0.46], [1.35, 0.46], [1.42, 0.76], [2.8, 0.76], [2.88, 1.0], [4.9, 1.0], [5.3, -0.28]], 
	3: [[0, -0.15], [0.15, 0.58], [0.62, 0.74], [1.7, 0.74], [2.05, 1.0], [2.85, 1.0], [3.1, -0.3]], 
	5: [[0, -0.14], [0.21, 0.34], [1.21, 0.57], [1.8, 0.76], [3.03, 1.0], [5.7, 0.46], [7.25, -0.25]], 
	6: [[0, -0.15], [0.15, 0.34], [1.41, 0.38], [1.88, 0.68], [3.44, 0.69], [4.05, 1.0], [5.96, 0.94], [7.5, -0.22]], 
	7: [[0, -0.52], [0.04, 0.55], [0.38, 0.59], [0.62, 1.0], [1.9, 1.0], [2.62, 0.35], [4.2, -0.5]], 
	8: [[0, -0.18], [0.11, 0.35], [0.88, 0.55], [1.8, 0.83], [2.8, 1.0], [4.9, 0.68], [6.3, -0.4]], 
	9: [[0, -0.1], [0.12, 0.36], [0.68, 0.5], [1.6, 0.52], [2.85, 0.77], [4.32, 1.0], [6.2, 0.83], [6.9, -0.3]], 
	10: [[0, -0.36], [0.04, 0.48], [0.42, 0.67], [1.33, 0.67], [2.12, 1.0], [2.88, 1.0], [4.78, 0.48], [5.4, -0.38]], 
	11: [[0, -0.16], [0.1, 0.4], [0.75, 0.53], [1.2, 0.82], [2.62, 1.0], [3.51, 0.73], [5.25, -0.25]], 
}
const HIGHLANDS = {
	1: [0.2, 0.7, 1.0, 0.38, 0.1, 0.2, 0.62, 1.0, 0.73, 0.2, 0.1, 0.45], 
	2: [0.03, 0.15, 0.62, 0.62, 0.2, 0.78, 0.91, 0.91, 0.45, 0.22, 0.64, 0.26], 
	3: [0.12, 0.55, 0.1, 0.91, 0.91, 0.24, 0.18, 0.75, 0.4, 0.16, 0.63, 0.15], 
	5: [0.16, 0.22, 0.39, 0.96, 0.63, 0.18, 0.27, 0.81, 0.98, 0.44, 0.23, 0.18], 
	6: [0.19, 0.4, 0.79, 1.0, 0.73, 0.48, 0.24, 0.25, 0.49, 0.72, 0.85, 0.4], 
	7: [0.09, 0.35, 0.19, 0.18, 0.12, 0.68, 0.71, 0.13, 0.09, 0.45, 0.44, 0.21], 
	8: [0.12, 0.69, 0.72, 0.04, 0.16, 0.87, 1.0, 0.5, 0.66, 0.15, 0.06, 0.47], 
	9: [0.12, 0.42, 0.63, 0.37, 0.73, 0.92, 0.23, 0.13, 0.73, 0.81, 0.32, 0.16], 
	10: [0.38, 0.39, 0.51, 0.2, 0.14, 0.74, 0.74, 0.74, 0.23, 0.2, 0.67, 0.35], 
	11: [0.21, 0.33, 0.86, 0.36, 0.16, 0.53, 0.97, 0.71, 0.21, 0.16, 0.7, 0.43], 
}
const RELIEF = {1: Vector2(1.58, 4.0), 2: Vector2(1.66, 3.8), 3: Vector2(1.39, 3.5), 5: Vector2(1.53, 5.6), 6: Vector2(1.58, 5.9), 7: Vector2(0.82, 2.4), 8: Vector2(1.1, 5.1), 9: Vector2(1.47, 4.1), 10: Vector2(1.05, 3.1), 11: Vector2(1.16, 4.6)}
const CRESTS = {1: "668256", 2: "776180", 3: "a08362", 5: "c7ecf2", 6: "b4744d", 7: "6e9184", 8: "6d667d", 9: "b88952", 10: "698a9a", 11: "807693"}
const SIGNATURES = {1: [0.14, 0.4, 0.62, 0.84], 2: [0.1, 0.27, 0.56, 0.65, 0.86], 3: [0.13, 0.3, 0.55, 0.78], 5: [0.22, 0.34, 0.65, 0.71, 0.84], 6: [0.11, 0.3, 0.55, 0.78, 0.84], 7: [0.08, 0.27, 0.48, 0.72, 0.88], 8: [0.15, 0.33, 0.51, 0.6, 0.88], 9: [0.16, 0.32, 0.45, 0.68, 0.87], 10: [0.11, 0.24, 0.45, 0.54, 0.64, 0.81, 0.9], 11: [0.15, 0.32, 0.55, 0.7, 0.88]}

static func rim(a, root: Node3D, w: int, ring: PackedVector2Array, batches: Array[Node3D], cache: Dictionary) -> void :
	var natural: = w in [1, 5, 6, 8, 9, 11]
	var profile: Array = CROSS[w]
	var highs: Array = HIGHLANDS[w]
	var dims: Vector2 = RELIEF[w]
	var controls: = PackedFloat32Array([0.0])
	for i in ring.size():
		controls.push_back(controls[-1] + ring[i].distance_to(ring[(i + 1) % ring.size()]))
	var total: = controls[-1]
	var rows: Array[PackedVector3Array] = []
	var ts: = PackedFloat32Array()
	for i in ring.size():
		var v: = ring[i]
		var nxt: = ring[(i + 1) % ring.size()]
		var t: = (nxt - v).normalized()
		var prev: = (v - ring[posmod(i - 1, ring.size())]).normalized()
		var n: = Vector2( - t.y, t.x)
		var prev_n: = Vector2( - prev.y, prev.x)
		var blend: = (prev_n + n).normalized()
		var corner: = blend / maxf(0.65, blend.dot(n))
		var steps: = maxi(1, ceili(v.distance_to(nxt) / (1.35 if natural else 2.45)))
		for j in steps:
			var frac: = j / float(steps)
			var progress: = lerpf(controls[i], controls[i + 1], frac) / total
			var index: = progress * highs.size()
			var k: = floori(index)
			var height: = dims.x + dims.y * lerpf(highs[k], highs[(k + 1) % highs.size()], smoothstep(0.0, 1.0, index - k))
			if natural: height += sin(progress * TAU * (11 + w)) * 0.26 + sin(progress * TAU * 23.0 + float(w)) * 0.21
			var base: = v.lerp(nxt, frac)
			var outward: = corner if j == 0 else n
			var row: = PackedVector3Array()
			for k2 in profile.size():
				var layer: Array = profile[k2]
				var wave: = sin(progress * TAU * (4 + w) + float(k2) * 0.46) + 0.29 * sin(progress * TAU * 19.0 + float(k2))
				var swell: = 1.0 + wave * (0.26 if natural else 0.07)
				var foot: = base + outward * (0.14 + float(layer[0]) * swell)
				var jitter: = 0.0
				if natural and k2 > 0 and k2 < profile.size() - 1:
					jitter = sin(progress * TAU * (19.0 + w) + float(k2) * 1.59) * 0.23
				row.push_back(Vector3(foot.x, float(layer[1]) * height + jitter, foot.y))
			rows.append(row)
			ts.push_back(progress)



	for pass_id in 2:
		var surf: = SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in rows.size():
			var nxt: = (i + 1) % rows.size()
			if pass_id == 0:
				var p0: = rows[i][0]
				var p1: = rows[nxt][0]
				var floor0: = Vector3(p0.x, minf(-0.26, p0.y), p0.z)
				var floor1: = Vector3(p1.x, minf(-0.26, p1.y), p1.z)
				for vtx in [p0, p1, floor0, floor0, p1, floor1]:
					surf.set_color(Color(0.69, 0.69, 0.69))
					surf.add_vertex(vtx)
			for q in profile.size() - 1:
				if (pass_id == 1) != (q >= profile.size() - 3 and q < profile.size() - 2): continue
				for vtx in [rows[i][q], rows[nxt][q + 1], rows[i][q + 1], rows[i][q], rows[nxt][q], rows[nxt][q + 1]]:
					var layer: = sin(vtx.y * (5.2 if w in [5, 6, 8] else 3.2) + vtx.x * 0.1)
					var stone: = sin(vtx.x * 0.78 + vtx.z * 0.49) * cos(vtx.z * 1.28 - vtx.x * 0.37)
					var fleck: = sin(vtx.x * 2.7 + vtx.y * 3.1 - vtx.z * 1.61)
					var shade: = 0.8 + 0.13 * layer + 0.14 * stone + 0.08 * fleck
					var tint: = Color(shade, shade, shade).lerp(Color(1.0, 0.93, 0.79) if w in [1, 6, 9] else Color(0.76, 0.91, 1.0), maxf(0.0, stone) * 0.3)
					surf.set_color(tint)
					surf.add_vertex(vtx)
		surf.generate_normals()
		var mesh: = MeshInstance3D.new()
		mesh.name = "Crest" if pass_id == 1 else "TerrainFace"
		mesh.mesh = surf.commit()
		var base_mat: Material = a.mat(CRESTS[w] if pass_id == 1 else FOUNDATIONS[w])
		var mat: = detail(base_mat, w, cache).duplicate() as StandardMaterial3D
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = mat.albedo_color.lerp(Color(CRESTS[w]), 0.32 if pass_id == 0 else 0.0).lightened(0.17 if w == 5 else 0.085)
		if w == 10:
			mat.metallic = 0.38
			mat.roughness = 0.54
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	var profile_marks: Array = SIGNATURES[w]
	for j in profile_marks.size():
		var progress: float = profile_marks[j]
		for s in ring.size():
			if progress * total > controls[s + 1]: continue
			var v: = ring[s]
			var nxt: = ring[(s + 1) % ring.size()]
			var t: = (nxt - v).normalized()
			var n: = Vector2( - t.y, t.x)
			var center: = v.lerp(nxt, inverse_lerp(controls[s], controls[s + 1], progress * total)) + n * (3.25 if natural else 2.48)
			var stage: Node3D = a.group(batches[mini(3, floori(progress * 4.0))], Vector3(center.x, 0, center.y))
			stage.rotation.y = - atan2(t.y, t.x)
			dressing(a, stage, w, j)
			break
	if natural:
		var material: String = FOUNDATIONS[w]
		var accent: String = CRESTS[w]
		var spur_count: = 29 if w in [1, 5, 8] else 21
		for i in spur_count:

			var progress: = (float(i) + 0.21 + 0.12 * sin(float(i) * 2.71)) / float(spur_count)
			var amplitude: = 0.64 + 0.55 * absf(sin(float(i) * 1.13 + float(w))) + 0.52 * pow(absf(sin(progress * TAU * 3.0)), 3.0)
			for s in ring.size():
				if progress * total > controls[s + 1]: continue
				var v: = ring[s]
				var nxt: = ring[(s + 1) % ring.size()]
				var t: = (nxt - v).normalized()
				var n: = Vector2( - t.y, t.x)
				var sp: = v.lerp(nxt, inverse_lerp(controls[s], controls[s + 1], progress * total)) + n * (1.18 + 0.72 * amplitude)
				var stage: Node3D = a.group(batches[mini(3, floori(progress * 4.0))], Vector3(sp.x, 0, sp.y))
				stage.rotation.y = - atan2(t.y, t.x)
				var form: = "cap" if w in [6, 8] else "gem"
				var h: = amplitude * (2.17 if w == 5 else 1.68)
				a.part(stage, form, Vector3(0, h * 0.42, 0.12), Vector3(amplitude * 1.97, h, amplitude * 1.46), material, Vector3(0.25, i * 0.62, 0.21 * sin(i * 1.6)))
				a.part(stage, form, Vector3(-0.49, h * 0.4, -0.12), Vector3(amplitude * 0.91, h * 0.92, 0.96), accent, Vector3(-0.19, i * 0.62 + 0.8, 0.38 * sin(i * 0.91)))
				break

static func dressing(a, p: Node3D, w: int, j: int) -> void :
	var color: String = FOUNDATIONS[w]
	var accent: String = COLOR_ACCENT[w]
	match w:
		1:
			for i in 4:
				var x: = float(i - 2) * 1.24
				var h: = 3.6 + float((i + j * 3) % 4) * 0.78
				a.part(p, "tube", Vector3(x, h * 0.68, 0.9 + i * 0.23), Vector3(0.36, h * 1.35, 0.42), "4e4137", Vector3(0, j * 0.2, (i - 1) * 0.1))
				for k in 3:
					var v: = float(k)
					a.part(p, "ball", Vector3(x + v * 0.32, h * 1.15 + v * 0.39, 0.77 + i * 0.23), Vector3(2.06, 1.23, 1.86), accent if k == 1 else "425e43")
		2:
			for i in 5:
				var v: = float(i)
				a.box(p, Vector3((v - 2.0) * 1.04, 1.55 + fmod(v + j, 3.0) * 1.15, v * 0.29), Vector3(2.1, 3.7 - v * 0.35, 2.45), accent if i == 3 else color, Vector3(v * 0.09, j * 0.37, v * 0.11))
		3:
			for i in 3:
				var v: = float(i)
				var h: = 2.6 + fmod(v + j, 3.0) * 1.12
				a.part(p, "tube", Vector3((v - 1.0) * 1.6, h * 0.63, 0), Vector3(0.75, h * 1.22, 0.75), color, Vector3(0, 0, (v - 1.0) * 0.1))
				a.part(p, "cap", Vector3((v - 1.0) * 1.6, h * 1.19, 0), Vector3(1.12, 0.44, 1.12), accent)
			if j % 2 == 0: a.part(p, "ring", Vector3(0, 4.35, -0.1), Vector3(2.65, 2.65, 2.65), accent, Vector3(PI * 0.39, 0.2, 0.37))
		5:
			for i in 5:
				var v: = float(i)
				var h: = 3.4 + float((i * 3 + j) % 5) * 0.83
				a.part(p, "gem", Vector3((v - 2.0) * 1.05, h * 0.59, 0.35 + v * 0.37), Vector3(1.42, h * 1.29, 1.98), "a3cddd" if i % 2 == 0 else accent, Vector3(v * 0.09, j * 0.36, (v - 1.7) * 0.16))
		6:
			if j in [1, 3]:
				for s in [-1.0, 1.0]:
					a.box(p, Vector3(s * 1.54, 2.65, 0.22), Vector3(0.23, 5.9, 0.6), "513a2f", Vector3(0, 0, s * 0.17))
				a.box(p, Vector3(0, 5.4, 0.25), Vector3(3.55, 0.36, 0.87), "985e39")
			else:
				for k in 3:
					a.part(p, "gem", Vector3((k - 1) * 1.34, 2.36 + k * 0.47, k * 0.44), Vector3(2.5, 5.4 + k * 0.56, 2.64), accent if k == 1 else color, Vector3(0.22, k * 0.65, k * 0.1))
		7:
			for i in 3:
				var v: = float(i)
				a.part(p, "tube", Vector3((v - 1.0) * 0.81, 0.53 + v * 0.15, -1.34), Vector3(0.4, 1.16 + v * 0.35, 0.4), "56523c", Vector3(0, 0, (v - 1.0) * 0.1))
				a.part(p, "tube", Vector3((v - 1.0) * 0.81, 0.8 + v * 0.32, -1.34), Vector3(0.47, 0.12, 0.47), accent)
			if j in [1, 4]:
				a.box(p, Vector3(0, 1.73, 0.2), Vector3(0.18, 4.85, 0.28), "5d5547", Vector3(0.24, 0, 0.41))
				a.box(p, Vector3(-0.68, 2.85, 0.05), Vector3(2.7, 0.16, 0.26), "5d5547", Vector3(0, 0, 0.29))
		8:
			for i in 5:
				var v: = float(i)
				var h: = 2.65 + float((i * 3 + j) % 5) * 0.96
				a.part(p, "cap", Vector3((v - 2.0) * 0.89, h * 0.53, v * 0.33), Vector3(1.55, h * 1.08, 1.76), accent if i == 2 else color, Vector3(0.08, j * 1.09, (v - 1.8) * 0.14))
		9:
			for i in 3:
				var v: = float(i)
				var h: = 3.2 + fmod(v * 2.0 + j, 3.0) * 0.66
				a.part(p, "tube", Vector3((v - 1.0) * 1.48, h * 0.63, v * 0.4), Vector3(0.36, h * 1.48, 0.41), "69503e", Vector3(0, 0, (v - 1.0) * 0.17))
				a.part(p, "ball", Vector3((v - 1.0) * 1.56, h * 1.23, v * 0.4), Vector3(2.9, 1.31, 2.1), accent if i != 0 else "855f39")
		10:
			for i in 3:
				var v: = float(i)
				a.box(p, Vector3((v - 1.0) * 0.96, 0.75 + 0.3 * v, 0), Vector3(0.42, 2.55, 3.2), color, Vector3(0.22, 0, 0.16 * (v - 1.0)))
			if j in [1, 5]:
				a.box(p, Vector3(0, 2.24, -1.15), Vector3(3.4, 0.27, 0.71), accent)
				a.box(p, Vector3(0, 2.24, -1.52), Vector3(2.6, 0.068, 0.035), "+72b9c9")
		11:
			for i in 3:
				var v: = float(i)
				a.part(p, "gem", Vector3((v - 1.0) * 1.19, 2.37 + fmod(v + j, 3.0) * 1.16, 0.43 * v), Vector3(1.72, 4.0 + v * 0.95, 2.42), accent if i == 2 else color, Vector3(0.17, j * 0.7, (v - 1.0) * 0.38))
			if j in [0, 2, 4]: a.part(p, "ring", Vector3(0, 4.91, 0.2), Vector3(2.85, 2.85, 2.85), accent, Vector3(PI * 0.42, -0.16, 0.43))

static func remove_old_boundary(p: Node, limits: Vector3) -> void :


	for n in p.find_children("*", "StaticBody3D", true, false):
		if not n is StaticBody3D or n.has_meta("use") or n.get_child_count() != 1:
			continue
		var c: = n.get_child(0) as CollisionShape3D
		if not c or not c.shape is BoxShape3D:
			continue
		var d: Vector3 = c.shape.size
		var q: Vector3 = n.global_position
		var on_x: = absf(absf(q.x) - limits.x) < 0.02 and d.x < 0.6 and d.z > 41.0
		var on_z: = minf(absf(q.z - limits.y), absf(q.z - limits.z)) < 0.02 and d.z < 0.6 and d.x > 45.0
		if (on_x or on_z) and d.y > 2.5 and q.y > 0.9:
			n.free()

static func merge_side(side_root: Node3D, world: int, cache: Dictionary) -> void :

	var groups: Dictionary = {}
	var work: Array[Node3D] = []
	for n in side_root.get_children():
		if n is Node3D and not n is CollisionObject3D:
			work.append(n)
	var result_inverse: = side_root.global_transform.affine_inverse()
	var to_free: = work.duplicate()
	while not work.is_empty():
		var n: Node3D = work.pop_back()
		for c in n.get_children():
			if c is Node3D: work.append(c)
		var mesh: Mesh
		var mat: Material
		if n is MeshInstance3D:
			mesh = n.mesh
			mat = n.material_override
		elif n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			mat = n.material_override
		else:
			continue
		if not is_instance_valid(mesh) or not is_instance_valid(mat): continue

		var key: = "%d:%d" % [mesh.get_instance_id(), mat.get_instance_id()]
		if not groups.has(key):
			groups[key] = {"mesh": mesh, "material": detail(mat, world, cache), "transforms": []}
		var transforms: Array = groups[key].transforms
		var t: = result_inverse * n.global_transform
		if n is MultiMeshInstance3D:
			for i in n.multimesh.instance_count:
				transforms.append(t * n.multimesh.get_instance_transform(i))
		else: transforms.append(t)
	for g in groups.values():
		var out: = MultiMeshInstance3D.new()
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g.mesh
		mm.instance_count = g.transforms.size()
		for i in mm.instance_count: mm.set_instance_transform(i, g.transforms[i])
		out.multimesh = mm
		out.material_override = g.material
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		side_root.add_child(out)
	for n in to_free: n.free()

static func detail(base: Material, world: int, cache: Dictionary) -> Material:
	if not base is StandardMaterial3D or base.emission_enabled:
		return base
	var key: = base.get_instance_id()
	if cache.has(key): return cache[key]
	var style: String = STYLE[world]
	var name: String = base.albedo_color.to_html(false)
	if world == 9 and name in ["493128", "69503e", "76543b", "5b3c2b", "9d7143"]: style = "w"
	if world == 6 and name in ["976046", "c88b55", "382f2a", "caab67"]: style = "m"
	if world == 5 and name in ["364e65", "536d83"]: style = "m"
	var data: Array = Finish.TEX[style]
	var m: = base.duplicate() as StandardMaterial3D
	m.albedo_texture = data[0]
	m.uv1_scale = Vector3.ONE * float(data[2]) * 1.36
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = float(data[3])
	cache[key] = m
	return m
