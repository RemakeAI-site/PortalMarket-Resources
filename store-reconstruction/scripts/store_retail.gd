extends RefCounted

# Only skins objects already installed by Shop.  All dimensions are local to
# the movable fixture. In particular neither a rack's products nor its sliding
# node, interaction body or blinking signal is part of these cached meshes.
const RACK := preload("res://scripts/rack_display.gd")
const GRAIN := preload("res://portal_surfaces/textures/shelf_wood/Wood095_1K-JPG_Color.jpg")
const OAK := 0
const LACQUER := 1
const BRASS := 2
const MOSS := "235349"
const DEEP := "12372f"
const REVEAL := "162523"
const GOLD := "d7a563"
const LIGHT := "f3cf86"
const WALNUT := "ad8064"
const HONEY := "f2cc97"
static var _meshes := {}
static var _finishes := {}

# One surface per finish, shared by every matching fixture. Grain follows each
# piece (including stiles and end panels), never the world or the camera.
static func _mat(index: int) -> StandardMaterial3D:
	if _finishes.has(index): return _finishes[index]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = .68
	if index == OAK:
		m.albedo_texture = GRAIN
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.roughness = .54
	elif index == BRASS:
		m.metallic = .34
		m.roughness = .32
	_finishes[index] = m
	return m

class Joinery:
	var surfaces := {}
	var idx := [0,0,0]
	var frame := Basis.IDENTITY

	func _face(p: Vector3, u: Vector3, v: Vector3, col: String, kind: int, bottom := 1., top := 1.) -> void:
		if not surfaces.has(kind):
			var part := SurfaceTool.new()
			part.begin(Mesh.PRIMITIVE_TRIANGLES)
			surfaces[kind] = part
		var draw: SurfaceTool = surfaces[kind]
		var normal := frame * u.cross(v).normalized()
		var base := Color(col)
		var lower := Color(base.r*bottom,base.g*bottom,base.b*bottom)
		var upper := Color(base.r*top,base.g*top,base.b*top)
		var uv := Vector2(p.x*.31+p.z*.26, p.y*.69+p.z*.34)
		var du := Vector2(u.length()*.58,0)
		var dv := Vector2(0,v.length()*1.16)
		if u.length_squared() < v.length_squared():
			du = Vector2(0,u.length()*1.16)
			dv = Vector2(v.length()*.58,0)
		draw.set_normal(normal)
		draw.set_color(lower)
		draw.set_uv(uv)
		draw.add_vertex(frame*p)
		draw.set_color(upper)
		draw.set_uv(uv+dv)
		draw.add_vertex(frame*(p+v))
		draw.set_uv(uv+du+dv)
		draw.add_vertex(frame*(p+u+v))
		draw.set_color(lower)
		draw.set_uv(uv+du)
		draw.add_vertex(frame*(p+u))
		var n: int = idx[kind]
		for k in [0,1,2,0,2,3]: draw.add_index(n+k)
		idx[kind] += 4

	func box(x:float,y:float,z:float,w:float,h:float,d:float,c:String,k:=1) -> void:
		var u:=Vector3(w,0,0)
		var v:=Vector3(0,h,0)
		var t:=Vector3(0,0,d)
		var p:=Vector3(x,y,z)-(u+v+t)*.5
		_face(p+t,u,v,c,k,.87,1.)
		_face(p+u,-u,v,c,k,.87,1.)
		_face(p,t,v,c,k,.84,.96)
		_face(p+t+u,-t,v,c,k,.84,.96)
		_face(p+v+t,u,-t,c,k,.99,.83)
		_face(p,u,t,c,k,.64,.78)

	func face(x:float,y:float,z:float,w:float,h:float,c:String,k:=1,lo:=.88,hi:=1.) -> void:
		_face(Vector3(x-w*.5,y-h*.5,z),Vector3(w,0,0),Vector3(0,h,0),c,k,lo,hi)

	# Profiled quadrant facing: actual angled shoulder, not overlapping decals.
	func bead(x:float,y:float,z:float,w:float,h:float,r:float,c:String,k:=1) -> void:
		var p:=Vector3(x-w*.5,y-h*.5,z)
		var u:=Vector3(w,0,0)
		var v:=Vector3(0,h,0)
		face(x,y,z+r,w-2*r,h-2*r,c,k,.92,1.)
		_face(p,u,Vector3(0,r,r),c,k,.57,.87)
		_face(p+v+Vector3(0,-r,r),u,Vector3(0,r,-r),c,k)
		_face(p+Vector3(0,r,0),Vector3(r,0,r),v-Vector3(0,2*r,0),c,k,.78,.9)
		_face(p+u+Vector3(-r,r,r),Vector3(r,0,-r),v-Vector3(0,2*r,0),c,k,.84,.95)

	func gem(x:float,y:float,z:float,w:float,h:float,c:String,k:=2) -> void:
		_face(Vector3(x,y-h*.5,z),Vector3(w*.5,h*.5,0),Vector3(-w*.5,h*.5,0),c,k,.73,1.)

	func panel(x:float,y:float,z:float,w:float,h:float,s:float,c:String,edge:String) -> void:
		face(x,y,z,w,h,"152b26")
		bead(x,y,z+.0015,w-s*2,h-s*2,s*.47,c)
		for a in [-1.,1.]:
			face(x+a*(w*.5-s*.46),y,z+.003,s*.36,h-s*.68,edge,2)
			face(x,y+a*(h*.5-s*.46),z+.003,w-s*.98,s*.36,edge,2)

	func finish(get_mat: Callable) -> ArrayMesh:
		var data := ArrayMesh.new()
		for kind in surfaces:
			var sub: SurfaceTool = surfaces[kind]
			sub.set_material(get_mat.call(kind))
			sub.commit(data)
		return data

static func _attach(parent: Node3D, id: String, part_name: String, build: Callable) -> MeshInstance3D:
	if not _meshes.has(id):
		var b := Joinery.new()
		build.call(b)
		_meshes[id] = b.finish(_mat)
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = _meshes[id]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

# A timber carcass, shallow fluted lining and four stepped shelf nosings.
# Backing at -.143 clears the wainscot without eating into the model envelope
# (the largest product spans -.089 to +.206). All four deck heights are exact.
static func _case(b: Joinery, kind: String) -> void:
	var cold := kind == "cold"
	var glazed := kind == "glass"
	var paint := "335963" if cold else ("285450" if glazed else MOSS)
	var gleam := "b6ded8" if cold else GOLD
	var field := "88bfc0" if cold else ("bd966c" if glazed else "dfba86")
	b.box(0,1.023,-.207,1.557,1.90,.122,DEEP)
	for i in RACK.TOPS.size():
		var y: float = RACK.TOPS[i]
		var clear: float = .307 if i == 3 else .422
		# Directional darkening under each shelf, lighter reflected band below.
		var lower: float = clear*.62
		b.face(0,y+lower*.5,-.143,1.54,lower,field,OAK if not cold else LACQUER,.82,1.)
		b.face(0,y+(clear+lower)*.5,-.143,1.54,clear-lower,field,OAK if not cold else LACQUER,1.,.51)
		for j in range(-5,6):
			var x := j*.132
			b.face(x-.003,y+clear*.5,-.140,.008,clear,"354d50" if cold else "80573c",LACQUER,.92,.72)
			b.face(x+.0025,y+clear*.5,-.139,.004,clear,"b9dbcf" if cold else "e5b981",LACQUER,.96,.63)
		b.box(0,y-.029,.051,1.545,.058,.413,"a6c1bd" if cold else "edceac",LACQUER if cold else OAK)
		b.bead(0,y-.032,.259,1.535,.059,.006,paint)
		b.face(0,y-.012,.267,1.516,.009,gleam,BRASS)
		b.face(0,y-.052,.267,1.517,.007,"0e2d29")
		for side in [-1.,1.]:
			b.bead(.724*side,y-.057,.256,.051,.094,.009,WALNUT,OAK)
			b.gem(.724*side,y-.033,.269,.026,.026,LIGHT)
	b.box(0,.044,-.001,1.614,.089,.490,REVEAL)
	b.box(0,.104,0,1.659,.045,.528,DEEP)
	b.face(0,.11,.267,1.548,.01,gleam,BRASS)
	if cold:
		for i in 3:
			b.face(0,.034+i*.018,.247,1.346,.008,"749092")
	else:
		b.bead(0,.059,.248,1.52,.055,.009,WALNUT,OAK)
		for x in [-.477,0.,.477]: b.gem(x,.059,.259,.041,.026,GOLD)
	for side in [-1.,1.]:
		var x: float = .789*side
		b.box(x,1.016,-.006,.052,1.966,.52,DEEP)
		b.bead(x,1.021,.255,.077,1.846,.011,paint)
		b.face(x,1.018,.268,.025,1.742,REVEAL)
		b.face(x,1.018,.270,.010,1.685,gleam,BRASS)
		for y in [.126,1.868]:
			b.box(x,y,.245,.083,.077,.064,gleam,BRASS)
			b.gem(x,y,.279,.038,.045,DEEP,LACQUER)
		b.box(x,.044,0,.088,.085,.543,paint)
		b.face(x,.045,.273,.074,.009,gleam,BRASS)
		# Outer ends are visible on free-standing and rotated furniture.
		b.frame = Basis(Vector3.UP,side*PI*.5)
		b.panel(0,1.008,.816,.484,1.776,.020,paint,"99774c")
		b.bead(0,1.008,.828,.24,1.60,.008,WALNUT,OAK)
		b.face(0,1.008,.838,.185,1.55,DEEP)
		b.gem(0,1.008,.840,.147,.31,gleam)
		b.gem(0,1.008,.842,.107,.232,DEEP,LACQUER)
		b.gem(0,1.008,.844,.067,.153,gleam)
		for s in [-1.,1.]: b.face(0,1.008+s*.449,.840,.009,.465,gleam,BRASS)
		b.frame = Basis.IDENTITY
	# A matching paneled reverse, not the flat wall of the old freezer asset.
	b.frame = Basis(Vector3.UP,PI)
	for x in [-.504,0.,.504]:
		b.panel(x,1.032,.269,.477,1.741,.024,paint,"957144")
		b.gem(x,1.067,.284,.19,.348,gleam)
		b.gem(x,1.067,.286,.147,.275,DEEP,LACQUER)
		b.gem(x,1.067,.288,.061,.14,gleam)
		for side in [-1.,1.]: b.face(x,1.067+side*.451,.284,.009,.43,gleam,BRASS)
	b.frame = Basis.IDENTITY
	# Cap stays below the existing hidden-shelf signal and away from products.
	b.box(0,1.981,0,1.666,.074,.537,DEEP)
	b.box(0,2.025,0,1.69,.030,.567,HONEY,OAK)
	b.bead(0,1.980,.269,1.657,.095,.006,paint)
	for side in [-1.,1.]:
		b.face(0,1.98+side*.043,.277,1.636,.006,gleam,BRASS)
		b.gem(.743*side,1.979,.278,.068,.061,gleam)
		b.gem(.743*side,1.979,.280,.03,.025,DEEP,LACQUER)
		var bar:=.135 if glazed or cold else .30
		b.face(side*(.678-bar*.5),1.98,.278,bar,.008,gleam,BRASS)
	if cold or glazed:
		# Existing transparent door retained. Fittings hug the frame, leaving
		# the product slots clear and the merchandise tags foremost.
		for side in [-1.,1.]:
			b.face(side*.738,1.071,.275,.012,1.684,gleam,BRASS)
			for y in [.291,1.84]: b.box(.748*side,y,.264,.05,.058,.04,gleam,BRASS)
		b.box(.69,1.409,.281,.024,.219,.014,gleam,BRASS)
		for y in [1.315,1.504]: b.box(.69,y,.279,.041,.025,.018,gleam,BRASS)
		if cold: b.face(0,1.935,.245,1.46,.012,"b8f1f1")

# Large single-item slips are still displayed only when MerchandiseTag is.
static func _slip(b: Joinery) -> void:
	b.box(0,1.103,.282,1.481,.116,.026,DEEP)
	b.bead(0,1.103,.296,1.429,.107,.006,GOLD,BRASS)
	b.face(-.193,1.103,.304,.999,.088,"fff3d4")
	b.face(.487,1.103,.304,.340,.088,"f2cd88")
	for x in [-.723,.723]: b.gem(x,1.103,.298,.019,.019,LIGHT)

static func _ticket(b: Joinery) -> void:
	b.box(0,0,-.013,.443,.078,.026,"162c29")
	b.face(0,0,.002,.438,.073,"d7ad71")
	b.face(0,0,.004,.432,.062,"174038")

# Shop.goods() replaces mix_tags only on stock changes. Listen to the old
# group's exit once; never poll, hold the shop alive or modify the assortment.
static func _mixed(ref: WeakRef, id: int, owner_id: int) -> void:
	var shop = ref.get_ref()
	if not shop or not shop.fixtures.has(id): return
	var f: Dictionary = shop.fixtures[id]
	if not is_instance_valid(f.node) or f.node.get_instance_id()!=owner_id: return
	var group: Node3D = f.mix_tags
	if not is_instance_valid(group) or group.has_meta("retail_slips"): return
	group.set_meta("retail_slips",true)
	group.tree_exited.connect(_mixed.bind(ref,id,owner_id),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	if f.mix_labels.is_empty(): return
	if not _meshes.has("ticket"):
		var b:=Joinery.new()
		_ticket(b)
		_meshes.ticket=b.finish(_mat)
	var tags:=MultiMesh.new()
	tags.transform_format=MultiMesh.TRANSFORM_3D
	tags.mesh=_meshes.ticket
	tags.instance_count=f.mix_labels.size()
	var i:=0
	for label: Label3D in f.mix_labels.values():
		label.position.z=.312
		label.position.y-=.008
		label.outline_size=0
		label.modulate=Color("ffefcc")
		tags.set_instance_transform(i,Transform3D(Basis.IDENTITY,label.position-Vector3(0,0,.010)))
		i+=1
	var batch:=MultiMeshInstance3D.new()
	batch.name="MixedPriceHolders"
	batch.multimesh=tags
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(batch)

static func _fit(label:Label3D,width:float,height:float) -> void:
	label.outline_size=0
	label.font=ThemeDB.fallback_font
	var px:=label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size=minf(width/maxf(px,1.),height/label.font_size)

static func _racks(ref: WeakRef) -> void:
	var shop=ref.get_ref()
	if not shop or not is_instance_valid(shop.shelves_group): return
	var group: Node3D=shop.shelves_group
	if group.has_meta("retail_finish"): return
	group.set_meta("retail_finish",true)
	# A new layout replaces the entire shelf branch after purchase/relocation.
	group.tree_exited.connect(_racks.bind(ref),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	for r in shop.s.shelves:
		if not shop.fixtures.has(r.id): continue
		var f: Dictionary=shop.fixtures[r.id]
		var trim:=f.node.get_node_or_null("RackFinish") as Node3D
		if not trim: continue
		var key: String=r.kind
		if key not in ["rack","glass","cold"]: continue
		for child in trim.get_children():
			if child is Label3D:
				if key=="rack": child.text="СТЕЛЛАЖ   %02d" % int(r.id)
				child.position=Vector3(0,1.98,.285)
				child.modulate=Color("fff1cd")
				_fit(child,1.004 if key!="rack" else .677,.078)
			elif (child is MeshInstance3D or child is MultiMeshInstance3D) and child.name not in [&"CoolerGlass",&"ShowcaseGlass"]:
				child.free()
		_attach(trim,key,"Cabinetry",_case.bind(key))
		_contact(trim,false)
		for slip in f.tag.get_children():
			if slip is MeshInstance3D: slip.free()
		_attach(f.tag,"slip","PriceRail",_slip)
		_mixed(ref,r.id,f.node.get_instance_id())

# Cash wrap with a customer-facing fluted apron and separate drawer bank on
# the operating side. The original amount Label3D remains the only live screen.
static func _counter(b: Joinery) -> void:
	b.box(0,.041,0,1.574,.086,.65,REVEAL)
	b.box(0,.107,0,1.643,.067,.71,DEEP)
	b.box(0,.426,0,1.604,.588,.679,MOSS)
	b.box(0,.692,0,1.642,.048,.719,DEEP)
	b.box(0,.716,0,1.667,.019,.743,GOLD,BRASS)
	b.box(0,.761,0,1.696,.074,.773,HONEY,OAK)
	b.box(0,.795,0,1.678,.013,.752,"e8b582",OAK)
	for side in [-1.,1.]:
		b.frame=Basis(Vector3.UP,side*PI*.5)
		b.panel(0,.399,.803,.592,.477,.026,MOSS,GOLD)
		b.gem(0,.403,.82,.253,.316,GOLD)
		b.gem(0,.403,.822,.218,.268,DEEP,LACQUER)
		b.gem(0,.403,.824,.098,.137,GOLD)
		b.face(0,.104,.823,.63,.009,LIGHT,BRASS)
		b.face(0,.75,.849,.761,.012,"916540")
	b.frame=Basis(Vector3.UP,PI)
	for side in [-1.,1.]:
		b.bead(side*.757,.404,.34,.066,.542,.012,WALNUT,OAK)
		b.face(side*.757,.403,.354,.009,.437,GOLD,BRASS)
		b.panel(side*.562,.402,.34,.287,.489,.019,DEEP,GOLD)
		for j in range(-2,3):
			b.bead(side*.562+.046*j,.403,.352,.034,.417,.007,HONEY,OAK)
	b.panel(0,.402,.34,.787,.489,.022,MOSS,GOLD)
	b.bead(0,.403,.355,.692,.187,.014,DEEP)
	for x in [-.307,.307]: b.gem(x,.403,.372,.03,.039,LIGHT)
	b.face(0,.105,.357,1.583,.009,LIGHT,BRASS)
	b.face(0,.75,.388,1.685,.012,"805439")
	b.frame=Basis.IDENTITY
	for x in [-.385,.385]:
		for y in [.273,.529]:
			b.panel(x,y,.34,.718,.227,.018,MOSS,"bb8449")
			b.bead(x,y+.01,.353,.229,.064,.009,REVEAL)
			b.box(x,y+.012,.368,.189,.026,.027,GOLD,BRASS)
			b.face(x,y+.019,.383,.172,.008,LIGHT,BRASS)
	b.face(0,.105,.357,1.583,.009,LIGHT,BRASS)
	b.face(0,.75,.388,1.685,.012,"805439")
	# Leather wrapping mat and the inset optical scanner.
	b.box(-.38,.805,-.004,.752,.009,.614,"573825")
	b.box(-.38,.811,-.004,.728,.006,.591,"357066")
	b.box(-.385,.817,-.055,.278,.01,.231,GOLD,BRASS)
	b.box(-.385,.823,-.055,.259,.006,.211,REVEAL)
	b.box(-.385,.827,-.055,.215,.004,.161,"29545b")
	b.box(-.385,.83,-.055,.183,.002,.006,"f7c272")
	# Receipt slot, roller housing and control keys; no loose products.
	b.box(-.616,.842,.183,.173,.059,.165,DEEP)
	b.box(-.616,.879,.183,.162,.024,.149,"315550")
	b.box(-.616,.892,.177,.146,.006,.013,REVEAL)
	b.box(-.616,.901,.177,.121,.023,.004,"f8e6bf")
	b.box(-.676,.895,.231,.019,.007,.011,LIGHT,BRASS)
	b.box(.36,.824,-.028,.304,.048,.211,REVEAL)
	b.box(.36,.853,-.028,.257,.012,.16,GOLD,BRASS)
	b.box(.36,.997,-.02,.067,.287,.067,"34554e")
	for y in [.878,1.139]: b.box(.36,y,-.02,.082,.031,.083,GOLD,BRASS)
	b.box(.36,1.33,0,.588,.356,.108,DEEP)
	b.bead(.36,1.33,.055,.573,.343,.012,GOLD,BRASS)
	b.bead(.36,1.33,.068,.554,.321,.008,REVEAL)
	b.face(.36,1.33,.078,.515,.279,"183b40")
	b.face(.36,1.43,.08,.428,.008,"70cdb5")
	b.face(.36,1.23,.08,.428,.008,"70cdb5")
	b.frame=Basis(Vector3.UP,PI)
	b.panel(-.36,1.33,.055,.544,.312,.014,MOSS,GOLD)
	b.gem(-.36,1.35,.067,.126,.159,GOLD)
	b.gem(-.36,1.35,.069,.081,.106,DEEP,LACQUER)
	for j in range(-6,7): b.face(-.36+j*.025,1.225,.068,.012,.034,REVEAL)
	b.frame=Basis.IDENTITY
	b.box(.356,.816,.212,.53,.031,.188,REVEAL)
	b.box(.356,.833,.212,.511,.009,.176,"485851")
	for i in 4:
		for j in 12:
			var key := "e0c49a" if j<9 else "23433d"
			if i==3 and j==11: key="ec9751"
			b.box(.13+j*.041,.843,.154+.039*i,.034,.013,.031,key)

static func _blade(b: Joinery) -> void:
	for x in [-.54,.54]:
		b.box(x,.446,0,.019,.573,.019,GOLD,BRASS)
		b.box(x,.728,0,.083,.024,.083,WALNUT,OAK)
		b.box(x,.705,0,.046,.039,.045,GOLD,BRASS)
		b.box(x,.202,0,.065,.064,.055,GOLD,BRASS)
	b.box(0,0,0,1.627,.355,.113,WALNUT,OAK)
	b.box(0,.17,0,1.653,.023,.139,HONEY,OAK)
	b.box(0,-.17,0,1.653,.023,.139,HONEY,OAK)
	for a in [0.,PI]:
		b.frame=Basis(Vector3.UP,a)
		b.bead(0,0,.057,1.579,.328,.012,GOLD,BRASS)
		b.bead(0,0,.07,1.541,.291,.009,DEEP)
		b.bead(.602,0,.080,.242,.237,.006,MOSS)
		for side in [-1.,1.]:
			b.face(0,.126*side,.087,1.491,.006,GOLD,BRASS)
			b.gem(-.137+side*.531,0,.083,.064,.093,GOLD)
			b.gem(-.137+side*.531,0,.085,.032,.049,DEEP,LACQUER)
		b.face(.47,0,.082,.009,.246,GOLD,BRASS)
		b.face(.734,0,.082,.009,.246,GOLD,BRASS)
	b.frame=Basis.IDENTITY

static func _till(shop,key:String) -> void:
	var till: Node3D=shop.station_nodes[key]
	if till.has_node("WrapJoinery"): return
	var sign := till.get_node_or_null("CheckoutSign") as Node3D
	if not sign: return
	# Shop.cash_wrap has a single anonymous, visual-only branch followed by
	# the two till bodies, screen props and labels. Keep all interactive nodes.
	var wrap := till.get_child(0) as Node3D
	if not wrap or wrap.get_class()!="Node3D" or wrap==sign or wrap.get_script()!=null: return
	if not wrap.find_children("*","CollisionObject3D",true,false).is_empty(): return
	wrap.free()
	for n in till.get_children():
		if n is MeshInstance3D:
			n.free()
		elif n is Label3D:
			if n==shop.till[int(key.substr(4))]:
				n.position=Vector3(.36,1.33,.087)
				n.font_size=40
				n.pixel_size=.00225
				n.outline_size=0
			elif n.text.begins_with("КАССА"):
				n.position=Vector3(0,.403,-.377)
				n.rotation.y=PI
				n.modulate=Color("f7dfb0")
				_fit(n,.547,.105)
	for n in sign.find_children("*","MeshInstance3D",true,false): n.free()
	for label: Label3D in sign.find_children("*","Label3D",true,false):
		var title:=label.text=="КАССА"
		label.position=Vector3(-.137 if title else .602,0,.037)
		label.modulate=Color("fff1d2" if title else "f7cd89")
		_fit(label,.912 if title else .184,.229 if title else .147)
	_attach(till,"till","WrapJoinery",_counter)
	_attach(sign,"blade","SignJoinery",_blade)
	_contact(till,true)

static func apply(_app,level:Node3D,shop,_q:int)->void:
	if not is_instance_valid(level) or not shop: return
	_racks(weakref(shop))
	for key in shop.station_nodes:
		if key.begins_with("till"): _till(shop,key)

# Floor contact travels with the model. The soft roll-off is baked in the
# vertices of two small shared planes, with no projected lights or timers.
static func _contact(parent: Node3D, till:bool) -> void:
	var key:="till_shadow" if till else "case_shadow"
	if not _meshes.has(key):
		var shadow:=SurfaceTool.new()
		shadow.begin(Mesh.PRIMITIVE_TRIANGLES)
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo=true
		material.vertex_color_is_srgb=true
		material.albedo_color=Color("2a201a")
		shadow.set_material(material)
		var depth:=.338 if till else .248
		var strength:=[0.,.20,.49,.49,.20,0.]
		var xx:=[-.945,-.848,-.773,.773,.848,.945]
		var zz:=[-depth-.138,-depth-.05,-depth+.028,depth-.028,depth+.05,depth+.138]
		for row in 6:
			for col in 6:
				shadow.set_color(Color(1.,1.,1.,strength[row]*strength[col]*2.0))
				shadow.add_vertex(Vector3(xx[col],.0037,zz[row]))
				if row<5 and col<5:
					for k in [0,1,6,6,1,7]: shadow.add_index(row*6+col+k)
		_meshes[key]=shadow.commit()
	var n:=MeshInstance3D.new()
	n.name="BaseContact"
	n.mesh=_meshes[key]
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
