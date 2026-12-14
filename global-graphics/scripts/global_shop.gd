extends RefCounted

# Static decoration only. Local coordinates of the sales room, before shop.gd
# batches its own props. No timers, lights, gameplay nodes or imported packs.
const INK = "183e38"
const LINER = "b38450"
const SHADOW = "372c22"
const TILES = preload("res://portal_surfaces/floor_tiles.tres")
static var _weave: StandardMaterial3D

# Group each architectural run across its many local coordinate systems.
# Only called for new, static finishes. The sliding door is never included.
static func combine(zone: Node3D) -> void:
	var batches := {}
	var rel := zone.global_transform.affine_inverse()
	for part: MeshInstance3D in zone.find_children("*", "MeshInstance3D", true, false):
		var mat := part.material_override
		var token := str(part.mesh.get_instance_id()) + ":" + str(mat.get_instance_id())
		if not batches.has(token):
			batches[token] = []
		batches[token].append(part)
	for parts in batches.values():
		if parts.size() < 2: continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = parts[0].mesh
		mm.instance_count = parts.size()
		var batch := MultiMeshInstance3D.new()
		batch.material_override = parts[0].material_override
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in parts.size():
			mm.set_instance_transform(i, rel * parts[i].global_transform)
			parts[i].free()
		batch.multimesh = mm
		zone.add_child(batch)

static func _shop_shell(parent: Node3D) -> void:
	# The former coffee poster included nine independent pieces of geometry.
	# Its left edge and six decorative tacks clipped through the sliding door.
	for part in parent.get_children():
		if part is Label3D:
			if part.text == "СВЕЖИЙ   КОФЕ" and part.position.is_equal_approx(Vector3(-1.98, 1.03, -2.88)):
				part.free()
		elif part is MeshInstance3D:
			var p: Vector3 = part.position
			if (p.x > -2.08 and p.x < -1.78 and p.y > 1.35 and p.y < 1.68 and p.z > -2.975 and p.z < -2.84) or (is_equal_approx(p.y, 2.5) and is_equal_approx(p.z, -2.956) and part.scale.is_equal_approx(Vector3(.052,.031,.05))):
				part.free()
			elif part.material_override == TILES:
				var surface := TILES.duplicate() as StandardMaterial3D
				surface.uv1_scale = Vector3.ONE / (8.0 * .6) # eight tiles per texture; .6 m pitch
				surface.albedo_color = Color(1.11, 1.053, .957)
				surface.normal_scale = .26
				part.material_override = surface

# All the pictured cloths share this small, original jacquard atlas. One
# upload on first entry. The two motifs are a walled garden and a tulip.
static func _cloth() -> StandardMaterial3D:
	if _weave: return _weave
	_weave = StandardMaterial3D.new()
	_weave.vertex_color_use_as_albedo = true
	_weave.vertex_color_is_srgb = true
	_weave.roughness = .97
	_weave.cull_mode = BaseMaterial3D.CULL_DISABLED
	_weave.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="768" height="512" viewBox="0 0 768 512">
<rect width="768" height="512" fill="#204b42"/>
<rect x="256" width="256" height="512" fill="#ac5035"/>
<rect x="512" width="256" height="512" fill="#d0994a"/>
"""
	for i in 3:
		svg += '<g transform="translate(%d 0)">' % (256*i)
		svg += """<path d="M12 12H244V500H12Z M20 20H236V492H20Z" fill="none" stroke="#f0c47e" stroke-width="3"/>
<path d="M128 43L151 65 128 87 105 65Z M128 425L151 447 128 469 105 447Z" fill="#f3d09a"/>
<path d="M128 52L140 65 128 78 116 65Z M128 434L140 447 128 460 116 447Z" fill="#9d472b"/>
<path d="M37 67H91 M165 67H219 M37 445H91 M165 445H219" stroke="#f5d992" stroke-width="4"/>"""
		if i == 0:
			svg += """<path d="M39 402V224Q39 151 128 98Q217 151 217 224V402Z" fill="#e1ae6d" stroke="#f5db9d" stroke-width="5"/>
<circle cx="128" cy="214" r="52" fill="#c76643"/><circle cx="128" cy="214" r="33" fill="#ffe2a1"/>
<path d="M40 266L94 236 155 262 216 232V393H40Z" fill="#b8794a"/>
<path d="M40 241L106 275 169 257 216 275V400H40Z" fill="#4a8272"/>
<path d="M40 304Q129 258 216 311V400H40Z" fill="#245549"/>
<path d="M92 402Q199 353 135 333Q98 326 130 314Q174 301 135 288Q152 300 116 311Q75 328 118 342Q166 355 56 402Z" fill="#efcb92"/>
<path d="M52 316Q34 239 66 189Q100 266 66 337ZM177 319Q147 268 189 200Q224 270 186 345Z" fill="#203d35"/>
<path d="M65 220L60 335 M189 230L182 352 M40 401H216" stroke="#d8ab65" stroke-width="4"/>"""
		else:
			svg += """<path d="M128 414Q109 352 132 296L128 185" stroke="#ffe0a2" stroke-width="6" fill="none"/>
<path d="M128 240Q80 171 128 99Q176 171 128 240Z" fill="#f9d689"/>
<path d="M128 240Q84 246 69 151Q118 171 128 240Q138 171 187 151Q172 246 128 240Z" fill="#fff1bc"/>
<path d="M127 318Q61 304 42 220Q107 229 127 318ZM130 349Q197 321 214 245Q151 260 130 349ZM124 388Q62 396 43 314Q98 319 124 388Z" fill="#205346"/>
<path d="M128 318L63 249 M129 349L192 280 M124 388L65 338" fill="none" stroke="#ebb765" stroke-width="4"/>
<circle cx="188" cy="372" r="17" fill="#fbd695"/><circle cx="188" cy="372" r="8" fill="#964936"/>"""
		svg += '</g>'
	for y in range(0,512,4):
		svg += '<path d="M0 %dH768" stroke="#341f13" stroke-opacity=".11"/>' % y
	var image := Image.new()
	if image.load_svg_from_string(svg + "</svg>") == OK:
		image.generate_mipmaps()
		_weave.albedo_texture = ImageTexture.create_from_image(image)
	else:
		_weave.albedo_color = Color("b67a46")
	return _weave

static func _fabric(st: SurfaceTool, frame: Transform3D, x: float, top: float, w: float, h: float, kind: int) -> void:
	# Real ripples in the hem and cloth, plus self-occlusion baked per fold.
	var prev := int(st.get_meta("next_index", 0))
	st.set_meta("next_index", prev+50)
	for i in 25:
		var t := i / 24.0
		var phase := TAU * (t * 4 + .025)
		var dip := sin(phase)
		var light := .91 + .084 * cos(phase + .58)
		for j in 2:
			st.set_color(Color(light,light,light))
			st.set_normal(frame.basis * Vector3(-.34 * cos(phase), 0, 1).normalized())
			st.set_uv(Vector2((kind + .004 + .992*t) / 3., .002 + j*.996))
			st.add_vertex(frame * Vector3(x+(t-.5)*w,top - j*(h+.009*dip), .011*dip + j*.008))
		if i>0:
			for n in [0,2,1,1,2,3]: st.add_index(prev+n)
			prev += 2

static func _bar(a, n: Node3D, pt: Vector3, size: Vector3, mat, yaw := 0.) -> MeshInstance3D:
	var piece: MeshInstance3D = a.box(n, pt, size, mat, Vector3(0,yaw,0))
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece

static func _panel(a, n: Node3D, cloth: SurfaceTool, center: Vector3, yaw: float, w: float, h: float, kind: int, brass) -> void:
	var frame := Transform3D(Basis(Vector3.UP,yaw),center)
	_bar(a,n,frame * Vector3(0,-h*.5,-.029),Vector3(w+.054,h+.04,.022),SHADOW,yaw)
	_bar(a,n,frame * Vector3(0,.026,0),Vector3(w+.107,.044,.052),brass,yaw)
	_bar(a,n,frame * Vector3(0,-h-.013,.003),Vector3(w+.06,.028,.03),LINER,yaw)
	if w > h:
		# Suspend portrait samples at their woven proportions; no stretched motif.
		for k in 3:
			_fabric(cloth,frame,(k-1)*w/3.,0.,w/3.-.017,h,(kind+k)%3)
	else:
		_fabric(cloth,frame,0.,0.,w,h,kind)

static func _trim(a, n: Node3D, right: float, oak, brass) -> void:
	var mid := (right - 3.) / 2.
	var full := right + 2.83
	for side in [-1,1]:
		var z: float = side*2.85
		var x: float = mid+side*(full/2.-.087)
		for profile in [[3.158,.085,.115,INK],[3.21,.081,.17,oak],[3.116,.016,.131,brass]]:
			_bar(a,n,Vector3(mid,profile[0],z),Vector3(full,profile[1],profile[2]), profile[3])
			_bar(a,n,Vector3(x,profile[0],0),Vector3(profile[2],profile[1],5.69), profile[3])
	for j in int(right/3.):
		var x := 3.*j
		_bar(a,n,Vector3(x,3.21,0),Vector3(.138,.08,5.62),oak)
		_bar(a,n,Vector3(x,3.163,0),Vector3(.067,.016,5.6),INK)
		_bar(a,n,Vector3(x,3.153,0),Vector3(.014,.011,5.57),LINER)
		if j>0:
			# Tie the former floating aisle signs to the ceiling.
			for side in [-1,1]:
				_bar(a,n,Vector3(x-1.52+side*.49,3.125,.35),Vector3(.014,.248,.014),brass)
	# The entrance transom obscured the original lettering.
	_bar(a,n,Vector3(0,3.014,2.878),Vector3(1.76,.216,.019),INK)
	for side in [-1,1]:
		_bar(a,n,Vector3(0,3.014+side*.098,2.865),Vector3(1.74,.01,.006),LINER)
	# Cover the fluorescent stock window header, leaving the full glass and
	# sliding entrance clear. The paired brass fasteners hold the woven valance.
	for span in [Vector2(-2.836,-1.067), Vector2(1.067,right-.161)]:
		var x: float = (span.x + span.y) * .5
		var length: float = span.y - span.x
		_bar(a,n,Vector3(x,2.658,2.838),Vector3(length,.416,.035),INK)
		for y in [2.478, 2.834]:
			_bar(a,n,Vector3(x,y,2.818),Vector3(length,.016,.009),LINER)
		var bays := maxi(2,roundi(length/1.18))
		for i in bays:
			var bx: float = span.x + (i+.5)*length/bays
			_bar(a,n,Vector3(bx,2.649,2.811),Vector3(.152,.152,.013),LINER,0.).rotation.z = PI*.25
			_bar(a,n,Vector3(bx,2.649,2.801),Vector3(.095,.095,.013),INK,0.).rotation.z = PI*.25
	# Printed address on the rear cornice, not a wayfinding or portal marker.
	var fascia := Vector3(-.368,2.823,-2.899)
	_bar(a,n,fascia,Vector3(2.84,.332,.05),INK)
	for side in [-1,1]:
		_bar(a,n,fascia+Vector3(0,side*.138,.027),Vector3(2.79,.011,.008),LINER)
		_bar(a,n,fascia+Vector3(side*1.168,0,.027),Vector3(.328,.008,.008),LINER)
	var wordmark: Label3D = a.label(n,fascia+Vector3(0,0,.038),"П О Р Т О В А Я    •    0 7",.00372,"ffe3a2")
	wordmark.outline_size=0
	# Recessed floor border, clear of the dirty-floor interaction at the centre.
	for side in [-1,1]:
		for line in [[2.187,.078,INK],[2.12,.025,LINER],[2.05,.014,INK]]:
			_bar(a,n,Vector3(mid,-.001,float(side)*line[0]),Vector3(full-1.46,.006,line[1]),line[2])
			_bar(a,n,Vector3(mid+side*(full*.5-2.915+line[0]),-.001,0),Vector3(line[1],.006,2.*line[0]-.009),line[2])
	# One instanced plane per inlaid stone; no transient per-tile scene nodes.
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	var inlay := MultiMesh.new()
	inlay.transform_format = MultiMesh.TRANSFORM_3D
	inlay.use_colors = true
	inlay.mesh = tile
	var count := roundi((right-3.)/.6)+7
	inlay.instance_count = 2*count*7
	var k := 0
	for i in range(-3,count-3):
		for j in range(-3,4):
			for edge in 2:
				var span := .119 if edge == 0 else .043
				var basis := Basis(Vector3.UP,PI*.25).scaled_local(Vector3(span,1.,span))
				inlay.set_instance_transform(k,Transform3D(basis,Vector3(.6*i,.0008+edge*.002,.6*j)))
				inlay.set_instance_color(k,Color(INK if edge == 0 else LINER))
				k+=1
	var bed := MultiMeshInstance3D.new()
	bed.name = "FloorInlay"
	var ceramic := StandardMaterial3D.new()
	ceramic.vertex_color_use_as_albedo = true
	ceramic.vertex_color_is_srgb = true
	bed.material_override=ceramic
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.multimesh=inlay
	n.add_child(bed)

static func install(a, parent: Node3D, skin: Node3D, right: float, oak, brass) -> void:
	_shop_shell(parent)
	var n: Node3D = a.group(skin)
	n.name = "TextileGallery"
	_trim(a,n,right,oak,brass)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_material(_cloth())
	# These three samples clear the sliding service door at both stops.
	for j in 3:
		var z := (j-1)*1.97
		_panel(a,n,cloth,Vector3(-2.828,2.957,z),PI*.5,1.36,.74,[1,0,2][j],brass)
		_panel(a,n,cloth,Vector3(right-.171,2.856,z),-PI*.5,1.06,1.63,[2,0,1][j],brass)
	_panel(a,n,cloth,Vector3(-2.479,2.852,-2.889),0,.587,1.68,0,brass)
	for j in range(1, int(right/3.)):
		var x := 3.*j + 1.22
		_panel(a,n,cloth,Vector3(x,2.99,-2.866),0,1.18,.53,[1,0,2,0][j-1],brass)
	var textile := MeshInstance3D.new()
	textile.name = "Jacquard"
	textile.mesh = cloth.commit()
	textile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.batch(n)
	n.add_child(textile)
