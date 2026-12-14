extends RefCounted

# Portovaya 07: an upholstered ceiling set into painted wooden coffers. The
# existing lamp cases, cornices, hanging aisle signs and fan lights stay put.
# Six spatially culled, opaque surfaces; no collision, light or process nodes.
const OAK_GRAIN := preload("res://portal_surfaces/shelf_wood.tres")
const PETROL := Color("244641")
const DEEP := Color("142c2b")
const LEAF := Color("47665d")
const GOLD := Color("c29a60")
const EDGE := Color("e6c38b")
const BARK := Color("705138")
static var _cloth: Texture2D
static var _last_stage := -1
static var _last_detail := false
static var _last_meshes: Array[ArrayMesh] = []

# All faces describe real lower surfaces. No backs, collision hulls, decals
# or extra shadow passes are necessary for the inaccessible roof cavity.
class CeilingBatch:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var pigments := PackedColorArray()
	var indices := PackedInt32Array()
	var uv := PackedVector2Array()
	var title: String
	var pitch: Vector2
	var coat: StandardMaterial3D

	func _init(label: String, roughness: float, metallic: float, texture: Texture2D = null, period := Vector2.ONE) -> void:
		title = label
		pitch = Vector2.ONE / period
		coat = StandardMaterial3D.new()
		coat.resource_name = label
		coat.vertex_color_use_as_albedo = true
		coat.vertex_color_is_srgb = true
		coat.metallic = metallic
		coat.roughness = roughness
		coat.albedo_texture = texture
		if texture:
			coat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	func surface() -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = positions
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = pigments
		data[Mesh.ARRAY_INDEX] = indices
		if not uv.is_empty(): data[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.resource_name = title
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		m.surface_set_material(0, coat)
		return m

	func vertex(p: Vector3, n: Vector3, c: Color) -> void:
		positions.append(p)
		normals.append(n)
		pigments.append(c)
		if coat.albedo_texture:
			uv.append(Vector2(p.x + p.y * absf(n.x), p.z + p.y * absf(n.z)) * pitch)

	# a,b are the outer edge, c,d the inner one. Sweeps run counterclockwise
	# in the XZ plane and are wound clockwise when seen from the shop below.
	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outer: Color, inner: Color) -> void:
		var n := (b - a).cross(c - a).normalized()
		var i := positions.size()
		vertex(a, n, outer)
		vertex(b, n, outer)
		vertex(c, n, inner)
		vertex(d, n, inner)
		indices.append_array(PackedInt32Array([i, i+2, i+1, i, i+3, i+2]))

	func strip(x: float, z: float, w: float, d: float, h: float, tint: Color) -> void:
		var a := Vector3(x - w*.5, h, z - d*.5)
		var b := a + Vector3(w,0,0)
		var e := a + Vector3(0,0,d)
		face(a, b, b+Vector3(0,0,d), e, tint, tint)

	func band(a: PackedVector3Array, b: PackedVector3Array, c0: Color, c1: Color) -> void:
		for i in a.size():
			var j := (i+1) % a.size()
			face(a[i], a[j], b[j], b[i], c0, c1)

	func inset(a: PackedVector3Array, tint: Color) -> void:
		var k := positions.size()
		for p in a:
			vertex(p, Vector3.DOWN, tint)
		for j in range(1, a.size()-1):
			indices.append_array(PackedInt32Array([k, k+j+1, k+j]))

	# A folded or moulded sheet with a narrow edge return and a relieved face.
	func panel(x: float, z: float, w: float, d: float, y: float, radius: float, bevel: float, tint: Color, lip: Color) -> void:
		var a := outline(x, z, w, d, y+bevel*.75, radius)
		var b := outline(x, z, w-2.*bevel, d-2.*bevel, y, maxf(.001,radius-bevel*.7))
		band(a, b, lip, tint)
		inset(b, tint)

	static func outline(x: float, z: float, w: float, d: float, y: float, r: float, steps := 1) -> PackedVector3Array:
		var v := PackedVector3Array()
		for i in 4:
			var corner := Vector3(x + (1. if i == 0 or i == 3 else -1.) * (w*.5 - r), y, z + (1. if i < 2 else -1.) * (d*.5 - r))
			for j in range(steps+1):
				var t := (i + float(j)/steps) * PI*.5
				v.append(corner + Vector3(cos(t)*r,0,sin(t)*r))
		return v

# A tiny seamless, mipmapped herringbone repeat. Built once; all detail in
# the textile recedes cleanly at shallow camera angles, including fast mode.
static func _linen() -> Texture2D:
	if _cloth: return _cloth
	var image := Image.new()
	var source := """<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 192 192">
<path fill="#fffdf7" d="M0 0H192V192H0Z"/>
<g fill="none" stroke="#936c4c" stroke-opacity=".14" stroke-width="2">"""
	for k in range(-2,13):
		source += '<path d="M0 %d l24 16 24 -16 24 16 24 -16 24 16 24 -16 24 16 24 -16"/>' % (16*k)
	source += '</g><g stroke="#764926" stroke-width="1" stroke-opacity=".19">'
	for k in 48:
		source += '<path d="M%d 0v192M0 %dh192"/>' % [k*4+1,k*4+2]
	source += '</g></svg>'
	if image.load_svg_from_string(source) == OK:
		image.generate_mipmaps()
		_cloth = ImageTexture.create_from_image(image)
	return _cloth

static func _bay(cloth: CeilingBatch, oak: CeilingBatch, trim: CeilingBatch, brass: CeilingBatch, x: float, z: float, w: float, d: float, detail: bool) -> void:
	# The broad inner chamfer carries baked edge fall-off. A thin burnished
	# reveal separates the oak rim and the tensioned acoustic fabric.
	var loops: Array[PackedVector3Array] = []
	for section in [[0.,3.243,.245],[.044,3.187,.226],[.094,3.166,.212],[.136,3.151,.184],[.158,3.151,.178],[.207,3.214,.154],[.234,3.216,.143],[.317,3.228,.126]]:
		var margin: float = section[0]*2.
		loops.append(CeilingBatch.outline(x,z,w-margin,d-margin,section[1],section[2],4 if detail else 2))
	trim.band(loops[0],loops[1],Color("776350"),Color("e9d8b7"))
	trim.band(loops[1],loops[2],Color("e9d5af"),Color("fff1d2"))
	oak.band(loops[2],loops[3],Color("b78d64"),Color("f5d399"))
	brass.band(loops[3],loops[4],EDGE,GOLD)
	trim.band(loops[4],loops[5],LEAF,DEEP)
	brass.band(loops[5],loops[6],BARK,GOLD)
	cloth.band(loops[6],loops[7],Color("a38d6e"),Color("f9ebce"))
	cloth.inset(loops[7],Color("f9ebce"))

static func _airway(trim: CeilingBatch, brass: CeilingBatch, x: float, z: float, w: float, detail: bool) -> void:
	# Recessed paired return slots with rolling aluminium blades and end caps.
	trim.panel(x,z,w,.226,3.157,.068,.025,PETROL,LEAF)
	trim.strip(x,z,w-.122,.131,3.152,DEEP)
	for s in [-1,1]:
		var dz: float = s*.066
		brass.strip(x,z+dz,w-.139,.012,3.149,GOLD)
		brass.strip(x+s*(w*.5-.043),z,.016,.07,3.148,GOLD)
	for i in range(-1,2):
		var d0 := z+i*.033
		var a := Vector3(x-w*.5+.068,3.15,d0-.009)
		var b := Vector3(x+w*.5-.068,3.15,d0-.009)
		var c := Vector3(0,-.013,.018)
		trim.face(a,b,b+c,a+c,DEEP,Color("798f80"))
	if detail:
		for i in [-1,1]:
			trim.strip(x+w*.246*i,z,.014,.124,3.135,LEAF)

static func _sales(fabric: CeilingBatch, wood: CeilingBatch, moulding: CeilingBatch, hardware: CeilingBatch, stage: int, detail: bool) -> void:
	# The final 3 m extension has just one central fixture instead of two.
	# Two half-bays remain clear of it, as do the sign droppers at z=.35.
	for i in range(stage+1):
		var lo := -2.741 if i == 0 else -2.918 + 3.*i
		var hi := 3.*i - (.259 if i == stage else .082)
		var x := (lo+hi)*.5
		var w := hi-lo
		for side in [-1,1]:
			_bay(fabric,wood,moulding,hardware,x,side*1.521,w,2.403,detail)
		# A continuous oak service spine, with two narrow bands in brass.
		wood.panel(x,0.,w,.564,3.205,.102,.052,Color("f8dfaf"),Color("926d4a"))
		for side in [-1,1]:
			moulding.panel(x,side*.226,w-.09,.074,3.175,.029,.015,PETROL,DEEP)
			hardware.strip(x,side*.224,w-.16,.015,3.171,EDGE)
		if i == stage:
			for side in [-1,1]:
				_airway(moulding,hardware,x+side*1.04,0.,.39,detail)
		else:
			for side in [-1,1]:
				_airway(moulding,hardware,x+side*(w*.25+.045),0.,w*.5-.228,detail)
			# One small woven brass knot, not a row of floating ornaments.
			for k in range(3):
				var h := 3.163-k*.006
				var radius := .137 - .038*k
				var p := Vector3(x,h,0.)
				var dx := Vector3(radius,0,0)
				var dz := Vector3(0,0,radius)
				var c: Color = [GOLD,PETROL,EDGE][k]
				hardware.face(p+dx,p+dz,p-dx,p-dz,c,c)

static func _stock(steel: CeilingBatch, stage: int, detail: bool) -> void:
	# Same centres as Shop._depot_ceiling(). Keep its structural rails,
	# operating lamps and original grille hardware visible below our skins.
	var bays := 1 if stage < 3 else 3
	var module := ((2.95 if stage < 3 else 5.79)-.065-1.324)/bays
	var zmid := -4.3525
	for i in bays:
		var x := 1.324 + (i+.5)*module
		var w := module-.163
		for side in [-1,1]:
			var z: float = zmid + (.724 if side > 0 else -.613)
			var depth := .963 if side > 0 else 1.162
			steel.panel(x,z,w,depth,3.115,.096,.047,Color("516661"),DEEP)
			steel.panel(x,z,w-.099,depth-.106,3.096,.074,.025,Color("b9baaa"),Color("dfd5ba"))
			if side > 0:
				# Supply louvers sit on the door side, across from the original returns.
				steel.panel(x,z,w-.225,.39,3.079,.066,.023,Color("25433f"),Color("846c4b"))
				for k in range(-3,4):
					var base := z+k*.044
					var a := Vector3(x-(w-.318)*.5,3.074,base-.012)
					var b := Vector3(x+(w-.318)*.5,3.074,base-.012)
					var fold := Vector3(0,-.021,.025)
					steel.face(a,b,b+fold,a+fold,Color("435d57"),Color("c4c6b6"))
				for t in [-1,1]:
					steel.strip(x+(w-.304)*.28*t,z,.019,.335,3.048,Color("92734d"))
			else:
				# Beaded inspection hatch, latch and hinges sit above stock racks.
				steel.panel(x,z+.132,w-.264,.519,3.086,.034,.013,Color("485954"),PETROL)
				steel.panel(x,z+.132,w-.298,.484,3.076,.023,.013,Color("cfccb4"),Color("ebe0c4"))
				steel.panel(x,z+.292,.27,.078,3.064,.026,.012,LEAF,DEEP)
				steel.strip(x,z+.292,.173,.027,3.059,GOLD)
				for s in [-1,1]:
					steel.strip(x+s*.311,z-.084,.142,.043,3.068,PETROL)
					steel.strip(x+s*.311,z-.084,.107,.016,3.064,GOLD)
			if detail:
				for a in [-1,1]:
					for b in [-1,1]:
						steel.panel(x+a*(w*.5-.107),z+b*(depth*.5-.109),.044,.044,3.081,.015,.006,LEAF,GOLD)

static func _corridor(liner: CeilingBatch, detail: bool) -> void:
	# A plain commercial soffit from the sliding service door to the shutter.
	# Stop 12 cm before its centreline. The luminous overhead rail at z=-3.503
	# and the lab on its far side are existing structures, not replaced here.
	for i in 4:
		var x := -2.2675 + i*.98
		liner.panel(x,-3.681,.967,1.017,3.092,.056,.031,Color("365450"),Color("192f30"))
		liner.panel(x,-3.681,.906,.966,3.077,.042,.022,Color("aaa997"),Color("d4c8ad"))
		for dz in [-.392,.392]:
			liner.strip(x,-3.681+dz,.746,.018,3.072,Color("5e7065"))
		if i in [0,3]:
			liner.panel(x,-3.874,.734,.288,3.066,.052,.016,Color("1c3937"),Color("926e45"))
			for k in range(-2,3):
				liner.strip(x,-3.874+k*.041,.642,.019,3.058,Color("a69d7d"))
		else:
			liner.panel(x,-3.881,.706,.296,3.066,.029,.013,Color("c7bfa5"),Color("79867a"))
			liner.strip(x,-3.945,.162,.047,3.063,LEAF)
			liner.strip(x,-3.944,.112,.018,3.059,GOLD)
		if detail:
			for side in [-1,1]:
				liner.strip(x+side*.388,-3.87,.024,.029,3.064,DEEP)
	for z in [-3.165,-4.194]:
		liner.panel(-.7975,z,3.945,.068,3.06,.019,.014,PETROL,DEEP)
		liner.strip(-.7975,z,3.882,.014,3.056,GOLD)

static func _build(stage: int, detail: bool) -> Array[ArrayMesh]:
	var cloth := CeilingBatch.new("WovenIvory",.94,.0,_linen(),Vector2(.553,.553))
	var oak := CeilingBatch.new("OiledOak",.64,.0,OAK_GRAIN.albedo_texture,Vector2(1.82,.81))
	var paint := CeilingBatch.new("CofferedEnamel",.58,.04)
	var brass := CeilingBatch.new("BurnishedBrass",.38,.29)
	var depot := CeilingBatch.new("ReceivingPanels",.52,.11)
	var hall := CeilingBatch.new("ServicePassage",.68,.06)
	_sales(cloth,oak,paint,brass,stage,detail)
	_stock(depot,stage,detail)
	_corridor(hall,detail)
	return [cloth.surface(),oak.surface(),paint.surface(),brass.surface(),depot.surface(),hall.surface()]

static func apply(app, level: Node3D, shop, q: int) -> void:
	if not shop or not is_instance_valid(level) or level.has_node("StoreCeiling"): return
	var stage := clampi(int(app.s.stage),1,5)
	var detail := q > 0
	# Keep the current shop's six surfaces for return trips, not the history
	# of every enlargement. On a stage change the old meshes are released.
	if _last_stage != stage or _last_detail != detail:
		_last_meshes = _build(stage,detail)
		_last_stage = stage
		_last_detail = detail
	var zone := Node3D.new()
	zone.name = "StoreCeiling"
	level.add_child(zone)
	for mesh in _last_meshes:
		var part := MeshInstance3D.new()
		part.name = mesh.resource_name
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(part)
