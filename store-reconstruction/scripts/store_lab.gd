extends RefCounted

# A separate skin for the two non-interactive lab branches. Nothing here is
# parented to the shutter, the slider, the rigs or the expedition desk.
const METAL = preload("res://portal_surfaces/lab_smooth_metal.tres")
const DUSK := Color("162731")
const WASH := Color("27424b")
const SHELL := Color("416571")
const EDGE := Color("69939a")
const IVORY := Color("d6ded1")
const COOL := Color("94babe")
const BRASS := Color("dea966")
const OXIDE := Color("936238")
const LIGHT := Color("f5d399")
const COPPER := Color("d57449")
const SEAL := Color("0d1921")
const STEEL := 0
const GOLD := 1
const GLAZE := 2
static var _cache: Dictionary = {}

# Indexed opaque geometry, three material submissions per assembly regardless
# of stage. Metric UVs are baked into the faces; no triplanar or extra passes.
class Sheet:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()

	func face(loop: PackedVector3Array, tint: Color, slope := 0.0) -> void:
		var n := (loop[1] - loop[0]).cross(loop[2] - loop[0]).normalized()
		var base := points.size()
		for i in loop.size():
			var p := loop[i]
			points.append(p)
			normals.append(n)
			colors.append(tint.darkened(slope if i < loop.size()/2 else 0.0))
			uv.append(Vector2(p.x + p.z * 0.59, p.y - p.z * 0.81) * 0.87)
			if i > 1:
				indices.append(base)
				indices.append(base+i)
				indices.append(base+i-1)

	func submit(mesh: ArrayMesh, mat: Material) -> void:
		if points.is_empty(): return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)

class Press:
	var layers: Array[Sheet] = [Sheet.new(), Sheet.new(), Sheet.new()]

	func finish(mats: Array) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for i in layers.size(): layers[i].submit(mesh, mats[i])
		return mesh

	# All dimensions in metres. Positive local depth faces the viewer.
	func strip(a: Vector2, b: Vector2, d: float, w: float, tint: Color, slot := 0) -> void:
		var v := (b-a).orthogonal().normalized() * (w * 0.5)
		layers[slot].face(PackedVector3Array([Vector3(a.x+v.x,a.y+v.y,d), Vector3(b.x+v.x,b.y+v.y,d),
			Vector3(b.x-v.x,b.y-v.y,d), Vector3(a.x-v.x,a.y-v.y,d)]),tint)

	func rect(x: float, y: float, d: float, w: float, h: float, tint: Color, slot := 0, fade := 0.0) -> void:
		var u := w * 0.5
		var v := h * 0.5
		layers[slot].face(PackedVector3Array([Vector3(x-u,y-v,d),Vector3(x+u,y-v,d),Vector3(x+u,y+v,d),Vector3(x-u,y+v,d)]),tint,fade)

	func profile(x: float,y: float,d: float,w: float,h: float,c: float) -> PackedVector3Array:
		var a := w * 0.5
		var b := h * 0.5
		c = minf(c,minf(a,b)*0.84)
		return PackedVector3Array([Vector3(x-a+c,y-b,d),Vector3(x+a-c,y-b,d),Vector3(x+a,y-b+c,d),Vector3(x+a,y+b-c,d),
			Vector3(x+a-c,y+b,d),Vector3(x-a+c,y+b,d),Vector3(x-a,y+b-c,d),Vector3(x-a,y-b+c,d)])

	func bevel(outer: PackedVector3Array, inner: PackedVector3Array, tint: Color, slot := 0, shade := 0.13) -> void:
		for i in outer.size():
			var j := (i+1) % outer.size()
			layers[slot].face(PackedVector3Array([outer[i],outer[j],inner[j],inner[i]]),tint,shade)

	func panel(x: float,y: float,d: float,w: float,h: float,c: float,b: float,tint: Color,slot := 0) -> void:
		var edge := minf(b,minf(w,h)*0.18)
		var outer := profile(x,y,d-b,w,h,c)
		var inner := profile(x,y,d,w-2.0*edge,h-2.0*edge,c*0.75)
		bevel(outer,inner,tint.lightened(0.10),slot,0.28)
		layers[slot].face(inner,tint,0.08)

	func ring(p: Vector2, r: float, d: float, n: int, offset := 0.0) -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in n:
			var a := TAU*float(i)/float(n) + offset
			out.append(Vector3(p.x+r*cos(a),p.y+r*sin(a),d))
		return out

	func disc(p: Vector2,r: float,d: float,clr: Color,slot: int,n := 16) -> void:
		layers[slot].face(ring(p,r,d,n),clr,0.09)

	func rim(p: Vector2,r: float,d: float,w: float,b: float,clr: Color,slot: int,n := 36) -> void:
		bevel(ring(p,r,d-b,n),ring(p,r-w,d,n),clr,slot)

	# A solid cable sweep with direction taken from the whole curve at each
	# sample: the two strands pass over and under, never flat painted stripes.
	func cable(points: PackedVector3Array,r: float,tint: Color,slot: int,n := 6) -> void:
		var old := PackedVector3Array()
		for i in points.size():
			var direction := (points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]).normalized()
			var u := direction.cross(Vector3.BACK).normalized()
			var v := direction.cross(u)
			var next := PackedVector3Array()
			for k in n:
				var a := TAU * float(k)/n
				next.append(points[i]+(u*cos(a)+v*sin(a))*r)
			if i: bevel(old,next,tint,slot,0.06)
			old = next

static func _materials() -> Array:
	var result := []
	for i in 3:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = [0.11,0.36,0.045][i]
		m.roughness = [0.88,0.78,0.33][i]
		m.metallic_specular = [0.33,0.48,0.42][i]
		if i != GLAZE:
			m.roughness_texture = METAL.roughness_texture
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		if i == STEEL:
			m.albedo_texture = METAL.albedo_texture
			m.albedo_color = Color(1.76,1.76,1.76)
		result.append(m)
	return result

static func _cover_previous(room: Node3D, rear: Node3D, ceiling: Node3D) -> void:
	# Normally apply runs before global_perf. In a late visual refresh only
	# remove source transforms with exact mesh, material and pose matches.
	var pool := room.get_node_or_null("StaticLabInstances")
	if pool:
		var shots := {}
		var inv := room.global_transform.affine_inverse()
		for old in [rear,ceiling]:
			for m: MeshInstance3D in old.find_children("*","MeshInstance3D",true,false):
				if m.visible: continue
				var key := [m.mesh,m.material_override]
				if not shots.has(key): shots[key] = []
				shots[key].append(inv*m.global_transform)
		for batch in pool.get_children():
			if not batch is MultiMeshInstance3D: continue
			var data: MultiMesh = batch.multimesh
			var key := [data.mesh,batch.material_override]
			if not shots.has(key) or data.use_colors or data.use_custom_data: continue
			var keep: Array[Transform3D] = []
			for i in data.instance_count:
				var tr := data.get_instance_transform(i)
				var found := false
				for expected: Transform3D in shots[key]:
					if expected.is_equal_approx(tr):
						found = true
						break
				if not found: keep.append(tr)
			if keep.is_empty():
				batch.hide()
			elif keep.size() < data.instance_count:
				# The optimiser can pool a few old strips with the side-wall
				# seams. Retain all the unrelated transforms and the original
				# batch node. Never change a potentially shared mesh resource.
				var filtered := MultiMesh.new()
				filtered.transform_format = MultiMesh.TRANSFORM_3D
				filtered.mesh = data.mesh
				filtered.instance_count = keep.size()
				for i in keep.size(): filtered.set_instance_transform(i,keep[i])
				batch.multimesh = filtered
	rear.hide()
	ceiling.hide()

static func apply(app, level: Node3D, shop, _q: int) -> void:
	if not is_instance_valid(level) or not shop or int(app.s.world) != 0: return
	var room := level.find_child("PortalLabSurfaces",true,false) as Node3D
	if not room or room.has_node("SecretLabArchitecture"): return
	var rear := room.get_node_or_null("PortalRearBulkhead") as Node3D
	var ceiling := room.get_node_or_null("PortalLabCeiling") as Node3D
	if not rear or not ceiling: return
	var stage := clampi(int(app.s.stage),1,5)
	var scale_id := maxi(2,stage)
	if not _cache.has(scale_id):
		var mats := _materials()
		var wall := Press.new()
		var roof := Press.new()
		var engraving := Press.new()
		var left := -3.0 - float(scale_id-2)*2.65
		var gates := mini(3,scale_id-1)
		_wall(wall,left,gates,stage==5)
		_roof(roof,left,gates,stage==5)
		for i in gates: _engrave(engraving,-1.19-2.65*i,i)
		_cache[scale_id] = [wall.finish(mats),roof.finish(mats),engraving.finish(mats)]
	var assembly := Node3D.new()
	assembly.name = "SecretLabArchitecture"
	room.add_child(assembly)
	for i in 3:
		var piece := MeshInstance3D.new()
		piece.name = ["RearServiceBay","EngineeredLabCanopy","BayEngraving"][i]
		piece.mesh = _cache[scale_id][i]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 0: piece.position.z = -8.395
		elif i == 2: piece.position.z = -8.1265
		else:
			piece.rotation.x = PI * 0.5
			piece.position.y = 3.219
		assembly.add_child(piece)
	_cover_previous(room,rear,ceiling)

static func _wall(p: Press,left: float,gates: int,terminal: bool) -> void:
	var right := 1.18
	var mid := 0.5*(right+left)
	var w := right-left
	p.rect(mid,1.601,0.008,w-0.032,3.187,SEAL)
	# Small return cabinet beside the oldest gate. An additional full-width
	# navigator panel appears only with the seven-route expedition terminal.
	var edge := -1.19-2.65*(gates-1)-1.316
	if terminal: _atlas(p,edge-1.355)
	var fill := edge-(2.65 if terminal else 0.0)-left
	var stop := left+0.5*fill
	p.panel(stop,1.59,0.104,fill-0.035,3.07,0.072,0.082,SHELL)
	p.panel(stop,1.60,0.134,fill-0.149,2.77,0.062,0.026,DUSK)
	for y in [0.78,1.82,2.46]:
		p.panel(stop,y,0.164,fill-0.174,0.405,0.055,0.022,EDGE)
		for j in 4: p.rect(stop,y-0.115+j*0.076,0.169,fill-0.238,0.039,SEAL)
	for i in gates: _bay(p,-1.19-2.65*i,i)
	_collector(p)
	# Continuous sill under all the equipment, interrupted by rig bases.
	p.rect(mid,0.089,0.122,w-0.075,0.114,DUSK)
	p.rect(mid,0.125,0.131,w-0.125,0.018,BRASS,GOLD)

static func _bay(p: Press,x: float,i: int) -> void:
	# Leave the existing physical ring's graphite backing untouched. Its back
	# starts 207.5 mm from our datum; bulkhead slats stay behind that plane.
	p.panel(x,1.565,0.076,2.632,3.084,0.151,0.051,SHELL)
	p.panel(x,1.423,0.11,2.54,2.601,0.185,0.031,SEAL)
	for hand in [-1,1]:
		var s := float(hand)
		var xx := x + s*1.251
		p.panel(xx,1.444,0.195,0.12,2.385,0.052,0.092,EDGE)
		p.rect(xx,1.42,0.200,0.055,2.16,DUSK)
		p.rect(xx,1.402,0.204,0.014,1.856,BRASS,GOLD)
		for j in 3:
			var yy := 0.518 + j*0.893
			p.panel(xx,yy,0.223,0.101,0.201,0.021,0.021,OXIDE,GOLD)
			p.disc(Vector2(xx,yy),0.031,0.227,LIGHT,GOLD,6)
			p.disc(Vector2(xx,yy),0.014,0.23,DUSK,STEEL,6)
	# Black header acts as a quiet optical backing to the live Cyrillic name.
	p.panel(x,2.881,0.155,2.56,0.449,0.121,0.068,EDGE)
	p.panel(x,2.891,0.194,2.402,0.354,0.078,0.033,DUSK)
	p.rect(x,3.016,0.20,1.805,0.012,BRASS,GOLD)
	for s in [-1,1]:
		var x1: float = x+s*0.99
		p.panel(x1,2.89,0.207,0.248,0.203,0.054,0.013,WASH)
		for k in 3:
			var xx: float = x1+(k-1)*0.051
			p.strip(Vector2(xx-0.021,2.844),Vector2(xx+0.021,2.939),0.214,0.021,LIGHT if k<=i else DUSK,GOLD)
		p.strip(Vector2(x+s*0.934,2.711),Vector2(x+s*1.227,2.435),0.219,0.064,OXIDE,GOLD)
		p.strip(Vector2(x+s*0.944,2.716),Vector2(x+s*1.238,2.439),0.222,0.012,LIGHT,GOLD)

# Entirely in the 91.5 mm gap between the backing face and the outer
# ring. Stamped corner gussets are independent of both the rig and its rotor.
static func _engrave(p: Press, x: float, id: int) -> void:
	for hand in [-1,1]:
		for half in [-1,1]:
			var sx := float(hand)
			var sy := float(half)
			var tip := Vector2(x+sx*1.126,1.39+sy*1.168)
			var u := Vector2(-sx,0)
			var v := Vector2(0,-sy)
			var c := tip+u*0.129+v*0.129
			var a := tip+u*0.50
			var b := tip+v*0.50
			# Brass and dark enamel are co-batched onto the metal sheet.
			p.strip(a,b,0.008,0.048,OXIDE,GOLD)
			p.strip(a,b,0.011,0.015,LIGHT,GOLD)
			p.strip(a,tip,0.006,0.024,BRASS,GOLD)
			p.strip(tip+v*0.012,b,0.007,0.024,BRASS,GOLD)
			p.disc(c,0.122,0.013,DUSK,GOLD,8)
			p.rim(c,0.105,0.019,0.015,0.004,BRASS,GOLD,12)
			if id == 0:
				for k in 3:
					p.disc(c+Vector2.from_angle(PI*0.5+TAU*k/3)*0.041,0.029,0.022,COOL,GOLD,6)
			elif id == 1:
				p.disc(c,0.079,0.022,COOL,GOLD,4)
				p.disc(c,0.043,0.025,DUSK,GOLD,4)
			else:
				p.strip(c+Vector2(-0.041,-0.052),c+Vector2(0.041,0.052),0.022,0.015,LIGHT,GOLD)
				p.strip(c+Vector2(-0.041,0.052),c+Vector2(0.041,-0.052),0.023,0.015,LIGHT,GOLD)
				for s in [-1,1]: p.rect(c.x,c.y+s*0.058,0.025,0.085,0.012,BRASS,GOLD)

static func _collector(p: Press) -> void:
	# Split winding, shellac insulators and a mechanical pressure gauge. The
	# right-hand cabinet is fully inside the shell, not a new interactable.
	var x := 0.604
	p.panel(x,1.59,0.064,0.924,3.103,0.134,0.047,SHELL)
	p.panel(x,1.69,0.094,0.829,2.726,0.118,0.029,DUSK)
	p.panel(x,1.619,0.111,0.712,1.981,0.097,0.016,SEAL)
	for s in [-1,1]:
		var xx := x+float(s)*0.343
		p.rect(xx,1.62,0.115,0.016,1.79,BRASS,GOLD)
		for j in 7:
			var yy := 0.848+j*0.244
			p.rect(xx-0.016*s,yy,0.12,0.041,0.011,COOL,GLAZE)
		var path := PackedVector3Array()
		for j in 41:
			var u := float(j)/40.0
			var angle: float = u*TAU*1.75+0.41+s*PI*0.5
			path.append(Vector3(x+cos(angle)*0.099,2.29+u*0.762,0.169+sin(angle)*0.044))
		p.cable(path,0.029,COPPER if s>0 else EDGE,GOLD)
		var trunk := PackedVector3Array()
		for j in 10:
			var t := float(j)/9.0
			trunk.append(Vector3(x+s*(0.175+0.085*sin(PI*t)),0.487+1.79*t,0.151))
		p.cable(trunk,0.023,BRASS,GOLD)
		for y in [0.92,1.63,2.18]:
			p.panel(x+s*(0.175+0.085*sin(PI*(y-0.487)/1.79)),y,0.188,0.101,0.047,0.017,0.025,SHELL)
	# Porcelain discs taper into the indented ferrules.
	p.panel(x,1.428,0.188,0.205,1.617,0.082,0.07,OXIDE,GOLD)
	for j in 10:
		var yy := 0.913+j*0.118
		var ww := 0.315+sin(float(j)*0.349)*0.043
		p.panel(x,yy,0.225,ww,0.091,0.035,0.034,IVORY,GLAZE)
		p.rect(x,yy-0.024,0.229,ww-0.105,0.014,COOL,GLAZE)
	for yy in [0.786,2.109]:
		p.panel(x,yy,0.217,0.39,0.108,0.041,0.027,BRASS,GOLD)
		p.rect(x,yy,0.22,0.269,0.019,LIGHT,GOLD)
	for yy in [0.439,2.271]:
		p.panel(x,yy,0.224,0.646,0.223,0.067,0.043,SHELL)
		for i in 6:
			p.rect(x+(float(i)-2.5)*0.079,yy,0.227,0.038,0.097,DUSK)
	p.panel(x,3.006,0.222,0.593,0.177,0.046,0.051,BRASS,GOLD)
	p.rect(x,3.013,0.225,0.425,0.038,OXIDE,GOLD)
	var center := Vector2(x,1.433)
	p.disc(center,0.236,0.231,DUSK,STEEL,32)
	p.rim(center,0.219,0.243,0.035,0.011,BRASS,GOLD,32)
	p.disc(center,0.183,0.245,IVORY,GLAZE,32)
	for k in 13:
		var a := -PI/6+float(k)*(PI*4.0/3.0)/12.0
		var v := Vector2(cos(a),sin(a))
		p.strip(center+0.137*v,center+0.16*v,0.248,0.012,OXIDE if k<3 else DUSK)
	p.strip(center+Vector2(-0.02,-0.032),center+Vector2(0.082,0.098),0.251,0.014,COPPER,GOLD)
	p.disc(center,0.026,0.255,DUSK,STEEL,10)

static func _atlas(p: Press,x: float) -> void:
	# Mechanical rose in relief behind the map desk. Three close bearings
	# and seven outer bezels echo the three on-site rigs + seven remote routes.
	p.panel(x,1.586,0.074,2.643,3.042,0.182,0.065,SHELL)
	p.panel(x,1.606,0.11,2.499,2.911,0.16,0.035,EDGE)
	p.panel(x,1.61,0.151,2.421,2.824,0.179,0.036,DUSK)
	var c := Vector2(x,1.805)
	p.disc(c,1.095,0.155,SEAL,STEEL,64)
	p.rim(c,1.071,0.18,0.049,0.019,BRASS,GOLD,64)
	p.disc(c,1.02,0.177,WASH,STEEL,64)
	p.rim(c,0.944,0.186,0.014,0.003,COOL,GLAZE,56)
	p.rim(c,0.69,0.186,0.013,0.003,BRASS,GOLD,48)
	p.rim(c,0.394,0.194,0.033,0.008,EDGE,STEEL,44)
	for k in 60:
		var v := Vector2.from_angle(k*TAU/60.0)
		p.strip(c+v*(0.892 if k%5==0 else 0.953),c+v*0.995,0.19,0.017 if k%5==0 else 0.011,LIGHT if k%5==0 else BRASS,GOLD)
	for k in 8:
		var v := Vector2.from_angle(k*TAU/8.0)
		var tangent := v.orthogonal()*0.093
		var tip := c+v*(0.894 if k%2==0 else 0.508)
		var heel := c+v*0.206
		var a := Vector3(tip.x,tip.y,0.198)
		var b := Vector3(heel.x,heel.y,0.221)
		var l := Vector3(heel.x+tangent.x,heel.y+tangent.y,0.198)
		var r := Vector3(heel.x-tangent.x,heel.y-tangent.y,0.198)
		p.layers[GOLD].face(PackedVector3Array([b,l,a]),OXIDE)
		p.layers[GOLD].face(PackedVector3Array([b,a,r]),LIGHT)
	for k in 7:
		var v := Vector2.from_angle(k*TAU/7.0+0.31)
		var pin := c+v*0.695
		p.disc(pin,0.092,0.212,DUSK,STEEL,12)
		p.rim(pin,0.079,0.227,0.02,0.012,BRASS,GOLD,12)
		p.disc(pin,0.048,0.228,COOL,GLAZE,12)
	p.disc(c,0.264,0.225,OXIDE,GOLD,32)
	p.rim(c,0.248,0.235,0.031,0.009,LIGHT,GOLD,32)
	p.disc(c,0.216,0.236,DUSK,STEEL,32)
	for k in 3:
		pin_diamond(p,c+Vector2.from_angle(PI*0.5+k*TAU/3.0)*0.117)
	for s in [-1,1]:
		for j in 9:
			p.rect(x+float(s)*0.789,0.374+j*0.041,0.156,0.529,0.021,SEAL)
	p.panel(x,0.47,0.187,0.764,0.252,0.067,0.031,SHELL)
	for i in 7:
		p.rect(x+(i-3)*0.083,0.47,0.19,0.046,0.109,BRASS,GOLD)

static func pin_diamond(p: Press,c: Vector2) -> void:
	p.disc(c,0.072,0.24,LIGHT,GOLD,4)
	p.disc(c,0.035,0.244,COOL,GLAZE,4)

static func _roof(p: Press,left: float,gates: int,terminal: bool) -> void:
	var right := 1.17
	var mid := 0.5*(right+left)
	var w := right-left
	p.rect(mid,-6.34,0.008,w-0.032,3.892,SEAL)
	# Folded cassettes line up over each bay, not with the retail grid.
	var n := gates+int(terminal)
	for i in n:
		var x := -1.19-2.65*i
		_fold(p,x,-7.276,1.494,i)
		_fold(p,x,-5.474,1.735,i)
		# The supply branches are twisted twin conduits hung on true ribs.
		p.panel(x,-6.292,0.114,0.373,3.521,0.076,0.067,DUSK)
		p.rect(x,-6.304,0.117,0.187,3.355,SEAL)
		for hand in [-1,1]:
			var s := float(hand)
			p.rect(x+0.138*s,-6.29,0.12,0.014,3.346,BRASS,GOLD)
			var path := PackedVector3Array()
			for k in 43:
				var u := float(k)/42.0
				var a := u*TAU*3.0+0.44+s*PI*0.5
				path.append(Vector3(x+cos(a)*0.051,-7.988+3.309*u,0.177+sin(a)*0.035))
			p.cable(path,0.025,COPPER if hand==1 else EDGE,GOLD)
		for z in [-7.963,-7.281,-5.469,-4.705]:
			p.panel(x,z,0.245,0.344,0.098,0.041,0.119,BRASS,GOLD)
			p.rect(x,z,0.249,0.206,0.024,OXIDE,GOLD)
	# Lateral return trunks meet the original wall-mounted service rails.
	for x in [left+0.258,0.628]:
		var ww := 0.412 if x<0 else 0.924
		p.panel(x,-6.357,0.116,ww,3.782,0.135,0.099,SHELL)
		for z in [-7.326,-5.449]:
			p.panel(x,z,0.137,ww-0.136,1.422,0.086,0.02,DUSK)
			for k in 11:
				p.rect(x,z+(k-5)*0.108,0.141,ww-0.222,0.046,EDGE)
	for z in [-8.137,-6.446,-4.499]:
		p.panel(mid,z,0.214,w-0.104,0.206,0.046,0.157,WASH)
		p.rect(mid,z,0.219,w-0.26,0.093,DUSK)
		p.rect(mid,z+0.029,0.223,w-0.284,0.019,BRASS,GOLD)
		if z == -6.446:
			for i in n:
				var x := -1.19-2.65*i
				p.panel(x,z,0.273,0.456,0.273,0.062,0.059,EDGE)
				p.panel(x,z,0.295,0.339,0.192,0.043,0.02,DUSK)
				for k in 3:
					p.rect(x+(k-1)*0.074,z,0.298,0.038,0.093,IVORY,GLAZE)
		for i in n:
			for hand in [-1,1]:
				var x: float = -1.19-2.65*i+hand*0.723
				p.rect(x,z-0.018,0.222,0.746,0.032,LIGHT,GOLD)

static func _fold(p: Press,x: float,z: float,h: float,index: int) -> void:
	# Two stamped wings per cassette. The facets catch light differently at
	# glancing angles; a depressed central field carries perforated edging.
	for sign_i in [-1,1]:
		var s := float(sign_i)
		var xx := x+s*0.721
		var frame := p.profile(xx,z,0.027,1.036,h,0.149)
		var lip := p.profile(xx,z,0.146,0.876,h-0.252,0.111)
		var seal := p.profile(xx,z,0.146,0.791,h-0.34,0.091)
		var dish := p.profile(xx,z,0.081,0.688,h-0.496,0.074)
		p.bevel(frame,lip,EDGE,STEEL,0.35)
		p.bevel(lip,seal,BRASS if sign_i==-1 else COOL,GOLD,0.09)
		p.bevel(seal,dish,WASH,STEEL,0.25)
		p.layers[STEEL].face(dish,COOL if index%2==0 else Color("8ba7aa"),0.13)
		var outer := xx+s*0.217
		p.rect(outer,z,0.084,0.107,h-0.742,DUSK)
		for k in 8:
			var zz := z+(float(k)-3.5)*(h-0.816)/8.0
			p.strip(Vector2(outer-0.035,zz-0.017),Vector2(outer+0.035,zz+0.017),0.087,0.02,EDGE)
		var rail := xx-s*0.164
		p.rect(rail,z,0.088,0.142,h-0.635,WASH)
		p.panel(rail,z,0.115,0.123,h-0.708,0.043,0.026,IVORY,GLAZE)
		p.rect(rail,z,0.119,0.03,h-0.857,Color("fbf6d8"),GLAZE)
		for direction in [-1,1]:
			p.rect(rail,z+float(direction)*(h-0.851)*0.5,0.122,0.127,0.031,OXIDE,GOLD)
		var joint := x+s*1.281
		p.rect(joint,z,0.043,0.041,h-0.183,OXIDE,GOLD)
