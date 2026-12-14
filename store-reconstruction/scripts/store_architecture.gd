extends RefCounted

# Portovaya 07: like a draper's hall, the entrance remains in the first
# two bays as more shop windows open to its right. All dimensions in metres.
# z >= 3.205 outside the moving door/glass; the inside stays above the dado.
const STONE = preload("res://portal_surfaces/textures/shop_wall/limewash_color.jpg")
const HONEY := Color("bd8643")
const GOLD := Color("efbd74")
const DARK := Color("162d2a")
const JADE := Color("23564c")
const WALNUT := Color("563722")
const CREAM := Color("f6dcad")
const STRIPE := Color("30644f")

# Colour-instanced mouldings. No transient scene nodes per brick or flute.
class Run:
	var frames: Array[Transform3D] = []
	var shades := PackedColorArray()
	var frame := Transform3D.IDENTITY

	func part(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color, axes := Basis.IDENTITY) -> void:
		frames.append(frame * Transform3D(axes.scaled_local(Vector3(w,h,d)), Vector3(x,y,z)))
		shades.append(tint)

	func line(a: Vector3, b: Vector3, w: float, tint: Color) -> void:
		var axis := b-a
		var cross := Vector3.RIGHT if absf(axis.normalized().x) < .96 else Vector3.UP
		var center := (a+b)*.5
		part(center.x,center.y,center.z,w,w,axis.length()+.002,tint,Basis.looking_at(axis,cross))

	func mount(root: Node3D, title: String, mat: Material, shape: Mesh) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shape
		mm.instance_count = frames.size()
		for i in frames.size():
			mm.set_instance_transform(i, frames[i])
			mm.set_instance_color(i, shades[i])
		var group := MultiMeshInstance3D.new()
		group.name = title
		group.multimesh = mm
		group.material_override = mat
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(group)

# The raised segmental head and the scallops are cut along the actual curve,
# not a transparent rectangle. Clockwise indices face the sidewalk (+Z).
class Cut:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
		var n := (b-a).cross(d-a).normalized()
		var base := points.size()
		for p in [a,b,c,d]:
			points.append(p)
			colors.append(tint)
			normals.append(n)
		for j in [0,2,1,0,3,2]:
			indices.append(base+j)
	func mount(root: Node3D) -> void:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		var surface := StandardMaterial3D.new()
		surface.vertex_color_use_as_albedo = true
		surface.vertex_color_is_srgb = true
		surface.roughness = .89
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		var skin := MeshInstance3D.new()
		skin.name = "ScallopedLinenAndFanlight"
		skin.mesh = mesh
		skin.material_override = surface
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(skin)

static func _tint(roughness: float, metallic := 0.) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = roughness
	m.metallic = metallic
	return m

static func _pier(stone: Run, bronze: Run, x: float, width: float, corner: bool) -> void:
	# Sloping rebates and a recessed mortar core let each course catch light.
	stone.part(x,1.395,3.301,width-.026,2.77,.19,Color("947555"))
	stone.part(x,.13,3.354,width+.095,.265,.296,Color("8e7b66"))
	stone.part(x,.31,3.35,width+.05,.092,.271,Color("cfb394"))
	stone.part(x,.37,3.363,width+.022,.026,.29,Color("f1d4ab"))
	var ashlar := [Color("e1c19b"),Color("eacaa2"),Color("d9b891"),Color("efcea6")]
	var h := .316
	for i in 7:
		var color: Color = ashlar[posmod(i + roundi(absf(x)*3),4)]
		var y := .386+h*(i+.5)
		stone.part(x,y,3.34,width,h-.011,.249,color.darkened(.085))
		stone.part(x,y,3.463,width-.025,h-.037,.034,color)
	stone.part(x,2.61,3.343,width+.041,.055,.276,Color("bd996e"))
	stone.part(x,2.678,3.361,width+.084,.083,.301,Color("efd3aa"))
	stone.part(x,2.736,3.35,width+.125,.039,.286,Color("a4865d"))
	if corner:
		stone.part(x,3.324,3.321,width+.06,1.13,.221,Color("d6b38c"))
		stone.part(x,3.913,3.357,width+.113,.054,.308,Color("ffe1b3"))
		stone.part(x,3.978,3.358,width+.079,.078,.296,Color("957855"))
		bronze.part(x,4.031,3.355,width+.125,.034,.32,HONEY)

static func _window_run(stone: Run, join: Run, bronze: Run, start: float, end: float) -> void:
	var width := end-start
	var center := (end+start)*.5
	var panes := maxi(1,roundi(width/1.18))
	stone.part(center,.14,3.324,width,.285,.228,Color("9f8875"))
	join.part(center,.446,3.288,width,.392,.161,DARK)
	bronze.part(center,.623,3.369,width,.028,.064,HONEY)
	stone.part(center,.667,3.327,width,.064,.233,Color("e1c39f"))
	for i in panes:
		var dx := width/panes
		var x := start + dx*(i+.5)
		join.part(x,.437,3.371,dx-.102,.261,.031,JADE)
		for s in [-1,1]:
			bronze.part(x,.437+s*.129,3.391,dx-.09,.012,.014,HONEY)
			bronze.part(x+s*(dx*.5-.045),.437,3.391,.012,.268,.014,HONEY)
		bronze.part(x,.437,3.394,.068,.068,.022,GOLD,Basis(Vector3.BACK,PI*.25))
		if i<=0: continue
		join.part(x-dx*.5,1.684,3.245,.085,2.019,.08,JADE)
		bronze.part(x-dx*.5,1.687,3.289,.019,2.003,.014,HONEY)
		if i%2==0 and i<panes-1:
			_pier(stone,bronze,x-dx*.5,.204,false)

static func _pediment(stone: Run, join: Run, bronze: Run, cut: Cut, right: float) -> void:
	var mid := (right-3.)*.5
	var w := right+3.32
	join.part(mid,3.074,3.263,w,.648,.112,DARK)
	join.part(mid,2.786,3.274,w,.102,.136,JADE)
	join.part(mid,3.138,3.332,w,.432,.06,JADE)
	for y in [2.945,3.332]:
		bronze.part(mid,y,3.373,w,.022,.026,HONEY)
	stone.part(mid,3.515,3.272,w,.227,.284,Color("d1b28e"))
	stone.part(mid,3.693,3.288,w+.05,.121,.317,Color("efcea1"))
	join.part(mid,3.763,3.295,w+.08,.042,.35,DARK)
	bronze.part(mid,3.797,3.297,w+.114,.032,.382,HONEY)
	# Traditional crown supported by individual oak corbels.
	var n := roundi(w/.27)
	for j in n:
		var x := mid-w*.5 + w/n*(j+.5)
		stone.part(x,3.536,3.43,.107,.116,.13,Color("f9d8ae"))
	# A solid fan-shaped crest. Front, top and lateral ends are real surfaces.
	var base := 3.29
	var rise := .79
	var edge := 1.53
	for i in 24:
		var a := i*PI/24.
		var b := (i+1)*PI/24.
		var x0 := -cos(a)*edge
		var x1 := -cos(b)*edge
		var low0 := Vector3(x0,base,3.514)
		var low1 := Vector3(x1,base,3.514)
		var top0 := low0 + Vector3.UP*(.15+sin(a)*rise)
		var top1 := low1 + Vector3.UP*(.15+sin(b)*rise)
		cut.quad(low0,low1,top1,top0,DARK)
		cut.quad(top0,top1,top1-Vector3.BACK*.349,top0-Vector3.BACK*.349,Color("c99961"))
		var depth := Vector3.BACK*.017
		cut.quad(top0-Vector3.UP*.13+depth,top1-Vector3.UP*.13+depth,top1+depth,top0+depth,Color("ead0a3") if i%2 else Color("dfbb8b"))
		cut.quad(top0-Vector3.UP*.17+depth,top1-Vector3.UP*.17+depth,top1-Vector3.UP*.15+depth,top0-Vector3.UP*.15+depth,GOLD)
	join.part(0.,3.333,3.437,3.072,.106,.236,DARK)
	bronze.part(0.,3.299,3.56,3.154,.034,.061,HONEY)
	for s in [-1,1]:
		join.part(1.53*s,3.364,3.34,.042,.145,.351,DARK)
		bronze.part(s*1.126,3.601,3.534,.223,.022,.018,GOLD)
		bronze.part(s*.909,3.601,3.534,.083,.083,.023,GOLD,Basis(Vector3.BACK,PI*.25))
	# Reminiscent of a thread bobbin on the stone keystone.
	for y in [3.872,3.996]:
		bronze.part(0.,y,3.546,.197,.025,.048,GOLD)
	for i in 4:
		bronze.part((i-1.5)*.032,3.933,3.549,.023,.1,.036,HONEY,Basis(Vector3.BACK,-.24))

static func _canopy(cut: Cut, join: Run, bronze: Run, start: float, end: float, center: bool, q: int) -> void:
	var w := end-start
	var mid := (start+end)*.5
	var at := 3.532
	var lip := 4.586 if center else 4.068
	var upper := 3.134 if center else 2.894
	var lower := 2.784 if center else 2.661
	var drop := .129 if center else .100
	var repeats := roundi(w/.22)
	if repeats%2==0: repeats+=1
	var period := w/repeats
	# A shallow catenary under each panel and a separate ochre braid following
	# the hem. All panels share a single opaque, double-sided draw.
	var sag := .049 if center else .031
	var half := (at+lip)*.5
	var low := (upper+lower)*.5-sag
	for k in repeats:
		var tint := CREAM if k%2 else STRIPE
		var left := start+k*period
		var right := left+period
		var left_top := Vector3(left,upper,at)
		var right_top := Vector3(right,upper,at)
		var left_m := Vector3(left,low,half)
		var right_m := Vector3(right,low,half)
		var left_edge := Vector3(left,lower,lip)
		var right_edge := Vector3(right,lower,lip)
		cut.quad(left_top,left_m,right_m,right_top,tint)
		cut.quad(left_m,left_edge,right_edge,right_m,tint)
		var parts := 4 if q<=0 else 8
		for i in parts:
			var a := i*1./parts
			var b := (i+1.)/parts
			var p := Vector3(left+a*period,lower,lip)
			var r := Vector3(left+b*period,lower,lip)
			var u := p-Vector3.UP*(drop+.063*sin(a*PI))
			var v := r-Vector3.UP*(drop+.063*sin(b*PI))
			cut.quad(u,v,r,p,tint.darkened(.06))
			cut.quad(u-Vector3.UP*.016,v-Vector3.UP*.016,v,u,Color("d9a14e"))
	join.part(mid,upper,at-.128,w+.045,.069,.296,DARK)
	bronze.part(mid,upper+.037,at-.037,w+.07,.018,.093,GOLD)
	bronze.part(mid,lower-.032,lip-.032,w-.012,.041,.045,HONEY)
	var brackets := maxi(2,roundi(w/2.1)+1)
	for i in brackets:
		var x := start+.075+(w-.15)*i/(brackets-1)
		var p := Vector3(x,upper-.049,at-.045)
		var r := Vector3(x,lower-.053,lip-.038)
		var a := Vector3(x,lower-.225,at-.04)
		var elbow := Vector3(x,low-.042,half)
		bronze.line(p,elbow,.035,HONEY)
		bronze.line(elbow,r,.031,HONEY)
		bronze.line(a,elbow,.022,HONEY)
		join.part(x,(p.y+a.y)*.5,at-.194,.062,p.y-a.y+.058,.309,DARK)

static func _returns(stone: Run, join: Run, right: float) -> void:
	# Return the coursing around both corners. Do not cover shop windows or
	# grow a side wall into the expanded portal room behind the shop.
	for s in [-1,1]:
		var x: float = -3.225 if s<0 else right+.225
		var tr := Transform3D(Basis(Vector3.UP,s*PI*.5),Vector3(x,0.,0.))
		stone.frame = tr
		join.frame = tr
		stone.part(0.,1.657,0.,6.241,3.326,.057,Color("e9cda3"))
		stone.part(0.,.26,.043,6.245,.522,.128,Color("9d8670"))
		stone.part(0.,.545,.044,6.26,.083,.167,Color("f7dfb4"))
		for i in 3:
			var side_x := (i-1)*2.035
			stone.part(side_x,1.799,.036,1.773,2.073,.052,Color("b49770"))
			stone.part(side_x,1.787,.054,1.676,1.954,.05,Color("edd6ae"))
		join.part(0.,3.2,.047,6.31,.169,.145,DARK)
		stone.part(0.,3.35,.04,6.33,.142,.25,Color("cfac81"))
	stone.frame = Transform3D.IDENTITY
	join.frame = Transform3D.IDENTITY

static func _reveal(oak: Run, metal: Run, at: Vector3, yaw: float, start: float) -> void:
	# Shallow enamel returns stop short of the shelf backs even at the
	# corners. Align exactly with the existing side cornice and rails.
	var corner := absf(at.z)>2.7 and not is_zero_approx(yaw)
	var size := Vector3(.69 if corner else 1.,1.,.276 if not is_zero_approx(yaw) else .786)
	var tr := Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at)
	oak.frame = tr
	metal.frame = tr
	var top := 3.054
	var rise := top-start
	var y := (top+start)*.5
	var depth := .411 if not is_zero_approx(yaw) else .165
	oak.part(0.,y,.0235-.5*depth,.156,rise,depth,DARK)
	oak.part(0.,y,.027,.132,rise-.152,.025,WALNUT)
	# Concave channels remain actual negative space between bevelled oak reeds.
	for i in [-1,0,1]:
		oak.part(i*.042,y,.041,.023,rise-.156,.028,Color("98633a") if i else Color("ac774a"),Basis(Vector3.UP,PI*.25))
	for s in [-1,1]:
		metal.part(s*.074,y,.035,.01,rise-.084,.019,HONEY)
		var k: float = y+s*(rise*.5-.053)
		oak.part(0.,k,.033,.183,.107,.079,JADE)
		metal.part(0.,k-s*.045,.069,.197,.018,.03,GOLD)
		metal.part(0.,k+s*.012,.076,.056,.056,.015,HONEY,Basis(Vector3.BACK,PI*.25))
		oak.part(0.,k+s*.012,.084,.032,.032,.009,DARK,Basis(Vector3.BACK,PI*.25))

static func apply(app, level: Node3D, shop, q: int) -> void:
	if not is_instance_valid(level) or not shop: return
	var right := float(app.g.right())
	var old := level.get_node_or_null("StoreArchitecture")
	if old:
		if old.get_meta("extent",0.)==right and old.get_meta("quality",-1)==q: return
		old.free()
	var root := Node3D.new()
	root.name = "StoreArchitecture"
	root.set_meta("extent",right)
	root.set_meta("quality",q)
	level.add_child(root)
	var stone := Run.new()
	var flank := Run.new()
	var join := Run.new()
	var bronze := Run.new()
	var oak := Run.new()
	var inlay := Run.new()
	var cut := Cut.new()
	# Bridge the original floor to the street (z 3.38), without a lip,
	# collision, or any intersection with the two sliding entrance leaves.
	stone.part((right-3.)*.5,-.043,3.218,right+3.517,.07,.36,Color("aa9583"))
	join.part(0.,-.025,3.213,1.882,.04,.32,DARK)
	for i in range(-2,3):
		bronze.part(0.,-.008,3.213+i*.061,1.879,.012,.02,HONEY)
	_returns(flank,flank,right)
	_pier(stone,bronze,-3.024,.464,true)
	_pier(stone,bronze,right+.024,.464,true)
	for s in [-1,1]:
		_pier(stone,bronze,1.078*s,.289,false)
		join.part(s*.931,1.36,3.271,.071,2.724,.13,DARK)
		bronze.part(s*.921,1.365,3.342,.021,2.68,.027,HONEY)
	_window_run(stone,join,bronze,-2.927,-1.03)
	_window_run(stone,join,bronze,1.03,right-.091)
	_pediment(stone,join,bronze,cut,right)
	_canopy(cut,join,bronze,-1.254,1.254,true,q)
	_canopy(cut,join,bronze,-2.912,-1.279,false,q)
	_canopy(cut,join,bronze,1.279,right-.088,false,q)
	# Align to the existing uprights. The left shelves run across z=±.987
	# up to y=2.04; their capitals begin above that. No new solid bodies.
	for z in [-2.778,-5.92/6.,5.92/6.,2.778]:
		_reveal(oak,inlay,Vector3(-2.811,0.,z),PI*.5,2.125 if absf(z)<1.1 else .949)
		_reveal(oak,inlay,Vector3(right-.189,0.,z),-PI*.5,.949)
	for j in range(1,roundi(right/3.)):
		_reveal(oak,inlay,Vector3(3.*j,0.,-2.861),0.,.949)
	# The upper plaster sheets meet at the existing door-head height.
	# Short rails end at the jambs. Lower edge 2.382, above both the
	# moving panel (2.37) and the travelling rack (2.11). Behind fabric.
	oak.frame = Transform3D.IDENTITY
	for span in [Vector2(-2.87,-.759), Vector2(.76,1.343), Vector2(2.799,right-.155)]:
		var w: float = span.y-span.x
		if w<.12: continue
		var cx: float = (span.y+span.x)*.5
		oak.part(cx,2.406,-2.937,w,.048,.045,WALNUT)
		oak.part(cx,2.419,-2.913,w,.016,.014,Color("9e6d44"))
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var rock := _tint(.91)
	rock.albedo_texture = STONE
	rock.albedo_color = Color(1.12,1.22,1.41)
	var oil := _tint(.58)
	var gilding := _tint(.38,.42)
	stone.mount(root,"CutLimestone",rock,cube)
	flank.mount(root,"SideReturns",rock,cube)
	join.mount(root,"StreetJoinery",oil,cube)
	bronze.mount(root,"BronzeIronwork",gilding,cube)
	oak.mount(root,"FlutedOak",oil,cube)
	inlay.mount(root,"InlaidCapitals",gilding,cube)
	cut.mount(root)
	var nameplate := Label3D.new()
	nameplate.name = "FacadeAddress"
	nameplate.position = Vector3(0.,3.605,3.552)
	nameplate.text = "П О Р Т О В А Я   •   0 7"
	nameplate.modulate = Color("ffe4a3")
	nameplate.font_size = 64
	nameplate.pixel_size = .00211
	nameplate.outline_size = 0
	nameplate.double_sided = false
	nameplate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(nameplate)
