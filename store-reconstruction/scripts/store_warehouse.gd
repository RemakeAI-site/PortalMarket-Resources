extends RefCounted

# Portovaya 07 / receiving. One or four bays, matching Shop.build and
# Shop.stock. No new triggers, goods, lights or collision in the service lane.
const OAK := preload("res://portal_surfaces/shelf_wood.tres")
const DEEP := Color("162e30")
const JADE := Color("214942")
const EDGE := Color("467063")
const STEEL := Color("476066")
const BRASS := Color("c59352")
const LIGHT := Color("f5cd85")
const CREAM := Color("e6d6b3")
const OXIDE := Color("a74e34")
const INK := Color("152422")
const WOOD := Color(.89,.64,.44)
static var _enamel: StandardMaterial3D
static var _brass: StandardMaterial3D
static var _timber: StandardMaterial3D

# Build arrays directly, not hundreds of temporary Nodes. Local +Z points
# out of the selected wall; using the same basis for rails and details keeps
# the angled clips aligned even in the short stage 1/2 room.
class Batch:
	var axis := Transform3D.IDENTITY
	var shapes: Array[Transform3D] = []
	var pigments: Array[Color] = []
	func box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,roll:=0.,tilt:=0.) -> void:
		shapes.append(axis * Transform3D(Basis.from_euler(Vector3(tilt,0,roll)).scaled_local(Vector3(w,h,d)),Vector3(x,y,z)))
		pigments.append(c)
	func mount(parent:Node3D,title:String,mesh:Mesh,coat:Material) -> void:
		if shapes.is_empty(): return
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mesh
		m.use_colors=true
		m.instance_count=shapes.size()
		for i in shapes.size():
			m.set_instance_transform(i,shapes[i])
			m.set_instance_color(i,pigments[i])
		var run:=MultiMeshInstance3D.new()
		run.name=title
		run.multimesh=m
		run.material_override=coat
		run.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(run)

static func _materials() -> void:
	if _enamel: return
	_enamel = StandardMaterial3D.new()
	_enamel.vertex_color_use_as_albedo = true
	_enamel.vertex_color_is_srgb = true
	_enamel.roughness = .59
	_brass = _enamel.duplicate() as StandardMaterial3D
	_brass.metallic = .41
	_brass.roughness = .36
	_timber = OAK.duplicate() as StandardMaterial3D
	_timber.vertex_color_use_as_albedo = true
	_timber.vertex_color_is_srgb = true
	_timber.uv1_scale = Vector3(.69,2.4,.74)

# Original goods sit at x±.29 z=-5.53..-5.057, up to 2.33 m. Front
# posts live between them at x±.5. Beam faces stay inside the shelf height.
static func _racks(p:Batch,m:Batch,w:Batch,bays:int,detail:bool) -> void:
	var cx := 1.5 + .5*bays
	for i in bays:
		var x := float(i+2)
		# Folded sheet backing and pressed diagonal stays below the header.
		p.box(x,1.3,-5.599,.997,2.53,.022,DEEP)
		p.box(x,1.31,-5.58,.925,2.39,.018,Color("748681"))
		for j in 3:
			var y := .2 + j*.84
			var h := .75 if j<2 else .56
			p.box(x,y+.045+h*.5,-5.564,.877,h,.012,Color("a7afa0"))
			for dx in [-.29,0.,.29]:
				p.box(x+dx,y+.045+h*.5,-5.554,.022,h,.014,Color("82928b"))
			if j<2:
				p.box(x,y+.42,-5.545,1.065,.033,.012,STEEL,.697 if (i+j)%2==0 else -.697)
			# Brass pick lip, hardwood nose and two pressed corner brackets.
			p.box(x,y,-5.067,.99,.081,.017,JADE)
			w.box(x,y+.023,-5.052,.955,.031,.022,WOOD)
			m.box(x,y-.012,-5.056,.952,.009,.009,BRASS)
			for side in [-1,1]:
				p.box(x+side*.428,y-.038,-5.055,.084,.093,.019,STEEL)
				if detail: m.box(x+side*.425,y-.04,-5.04,.024,.024,.012,LIGHT,.785)
			if detail:
				p.box(x,y-.015,-5.043,.18,.043,.012,INK)
				m.box(x,y-.014,-5.035,.152,.025,.009,CREAM)
		# A bin index, not a quantity. Cut the digits out of the same
		# opaque geometry batch rather than adding one label node per bay.
		p.box(x,2.42,-5.27,.93,.12,.43,DEEP)
		w.box(x,2.459,-5.045,.954,.034,.033,WOOD)
		m.box(x,2.383,-5.048,.955,.012,.02,BRASS)
		p.box(x,2.438,-5.034,.264,.141,.032,INK)
		_number(m,x-.041,2.438,0)
		_number(m,x+.041,2.438,i+1)
	for i in range(bays+1):
		var x := 1.5+i
		p.box(x,1.30,-5.105,.068,2.548,.072,DEEP)
		p.box(x,1.295,-5.06,.041,2.50,.022,EDGE)
		p.box(x,1.297,-5.291,.042,2.55,.045,STEEL)
		for y in [.054,2.478]:
			p.box(x,y,-5.085,.10,.107,.116,JADE)
			m.box(x,y-.028,-5.085,.102,.018,.118,BRASS)
		for j in 3:
			var y:=.2+j*.84
			p.box(x,y,-5.365,.04,.067,.516,DEEP)
			for h in range(3 if detail else 2):
				p.box(x,y+.168+h*.119,-5.046,.016,.047,.009,INK)
	# Top plate and framed sign over the first bay, above even a full crate.
	w.box(cx,2.545,-5.35,bays+.124,.055,.633,WOOD)
	p.box(cx,2.57,-5.039,bays+.153,.05,.059,DEEP)
	m.box(cx,2.588,-5.006,bays+.131,.01,.011,BRASS)
	for side in [-1,1]:
		p.box(2+side*.32,2.62,-5.135,.038,.16,.043,JADE)
	p.box(2,2.751,-5.125,.981,.281,.07,DEEP)
	m.box(2,2.751,-5.086,.951,.252,.017,BRASS)
	p.box(2,2.751,-5.075,.928,.226,.016,JADE)
	for side in [-1,1]:
		m.box(2+side*.416,2.751,-5.062,.044,.044,.016,LIGHT,.785)

static func _number(m:Batch,x:float,y:float,digit:int) -> void:
	if digit==1:
		m.box(x, y, -5.015, .014, .1, .008, CREAM)
		m.box(x-.012, y+.038, -5.014, .028, .012, .008, CREAM, .56)
		m.box(x, y-.048, -5.014, .048, .012, .008, CREAM)
		return
	var bits:int=[119,36,93,109,46][digit]
	for i in 7:
		if bits & (1<<i):
			var sx := float(i%3-1) if i in [1,2,4,5] else 0.
			var dy := [2.,1.,1.,0.,-1.,-1.,-2.]
			var vertical := i not in [0,3,6]
			m.box(x+((sx*2.-1.)*.024 if vertical else 0.),y+dy[i]*.024,-5.015,.012 if vertical else .058,.047 if vertical else .012,.008,CREAM)

# Measured textile cards on a common rail. Cascading strips are swatch
# leaves, not merchandise, crate silhouettes or available stock.
static func _samples(p:Batch,m:Batch,w:Batch,detail:bool) -> void:
	p.box(0,1.51,.014,1.92,3.019,.028,Color("d3c4a6"))
	p.box(0,.47,.032,1.937,.921,.046,DEEP)
	for i in [-1,1]:
		p.box(i*.466,.469,.056,.879,.716,.03,JADE)
		p.box(i*.939,1.509,.043,.058,3.015,.079,JADE)
	w.box(0,.912,.056,1.937,.06,.068,WOOD)
	p.box(0,.082,.059,1.944,.115,.041,INK)
	m.box(0,.877,.075,1.92,.013,.028,BRASS)
	p.box(0,1.728,.046,1.461,1.243,.046,INK)
	w.box(0,1.728,.071,1.426,1.21,.025,WOOD)
	p.box(0,1.728,.089,1.366,1.145,.018,Color("435952"))
	w.box(0,2.363,.084,1.518,.049,.105,WOOD)
	m.box(0,2.167,.117,1.322,.024,.027,BRASS)
	var shades := [Color("91452e"),Color("bb7a43"),Color("dad3ba"),Color("508973"),Color("3c6675")]
	for i in 5:
		var x := (i-2)*.253
		var c:Color=shades[i]
		p.box(x,1.726,.105,.224,.799,.018,DEEP)
		for j in 4:
			var y:=1.456+j*.174
			var z:=.116+j*.009
			var shade := c.darkened(.22-j*.10) if j<3 else c.lightened(.20)
			p.box(x,y,z,.211,.211,.011,shade,0.,-.061)
			p.box(x,y-.092,z+.012,.21,.012,.008,shade.darkened(.19))
			if detail:
				for side in [-1,1]: p.box(x+side*.093,y,z+.008,.006,.178,.006,shade.lightened(.21))
		p.box(x,2.129,.149,.143,.055,.022,INK)
		m.box(x,2.143,.151,.078,.073,.041,LIGHT)
		p.box(x,1.251,.107,.116,.044,.017,CREAM)
		p.box(x-.029,1.251,.119,.029,.028,.008,c,.785)
	# Measuring-stick edge, with longer half-steps.
	w.box(0,1.102,.1,1.521,.084,.085,WOOD)
	for k in range(-15,16):
		p.box(k*.046,1.12,.146,.009,.045 if k%5==0 else .024,.008,DEEP)

# Slim invoice pockets and the stock-check clipboards on the end wall.
static func _orders(p:Batch,m:Batch,w:Batch,detail:bool) -> void:
	p.box(0,1.669,.039,1.354,1.152,.06,DEEP)
	w.box(0,1.669,.065,1.31,1.11,.031,WOOD)
	p.box(0,1.669,.083,1.25,1.048,.019,Color("937656"))
	p.box(0,2.228,.069,1.424,.041,.105,JADE)
	m.box(0,2.225,.125,1.419,.014,.015,BRASS)
	# Two hanging forms, each with a header, ruled quantity fields and
	# staggered ticks. No simulated buttons, indicators or purchase text.
	for i in 2:
		var x := -.407+.405*i
		var y := 1.80-.033*i
		p.box(x,y,.109,.349,.517,.028,Color("5f3928"))
		p.box(x,y,.126,.305,.467,.015,CREAM)
		m.box(x,y+.243,.117,.061,.137,.03,BRASS)
		m.box(x,y+.206,.144,.151,.054,.021,LIGHT)
		p.box(x-.04,y+.134,.135,.178,.024,.005,OXIDE if i==0 else JADE)
		for j in 5:
			p.box(x,y+.067-j*.052,.136,.255,.007,.005,Color("7d8470"))
			if j<=2+i:
				p.box(x+.093,y+.086-j*.052,.138,.027,.014,.005,JADE,-.25)
			if detail:
				p.box(x-.113+.017*(j%3),y+.086-j*.052,.138,.051+.034*(j%3),.007,.005,STEEL)
		p.box(x+.057,y-.05,.136,.006,.302,.006,STEEL)
	# Folded return lips support the papers, including on oblique views.
	for k in 3:
		var y:=1.319+.282*k
		p.box(.401,y+.094,.102,.382,.285,.019,DEEP)
		p.box(.386,y+.118,.13,.286,.179,.01,CREAM,(-.066 if k==1 else .043),.219)
		p.box(.462-.102*(k%2),y+.199,.154,.098,.039,.013,OXIDE if k==1 else BRASS)
		p.box(.401,y+.031,.158,.393,.16,.031,JADE,0.,.24)
		m.box(.401,y+.108,.181,.4,.017,.024,BRASS)
		p.box(.401,y+.012,.17,.117,.032,.018,CREAM)
		for sign_x in [-1,1]:
			p.box(.401+sign_x*.183,y+.04,.134,.023,.163,.08,EDGE)
	w.box(-.188,1.297,.14,.814,.045,.147,WOOD)
	p.box(-.188,1.343,.157,.638,.035,.038,INK)
	m.box(-.354,1.359,.16,.229,.017,.019,LIGHT)
	m.box(-.093,1.354,.164,.155,.019,.019,OXIDE)

# Recessed staff lockers face the racks in the extended depot. Their
# profiles and handles project less than the player's collision radius.
static func _lockers(p:Batch,m:Batch,w:Batch,detail:bool) -> void:
	p.box(0,1.258,.032,2.62,2.431,.065,DEEP)
	w.box(0,2.443,.087,2.677,.078,.144,WOOD)
	m.box(0,2.399,.131,2.63,.011,.036,BRASS)
	p.box(0,.098,.067,2.612,.195,.114,INK)
	for i in 4:
		var x := (i-1.5)*.64
		var coat:=Color("517268") if i<2 else Color("3b5f59")
		p.box(x,1.294,.084,.616,2.145,.071,coat)
		p.box(x,1.301,.116,.531,1.991,.026,DEEP)
		p.box(x,1.301,.131,.511,1.969,.013,coat)
		var side := 1. if i%2==0 else -1.
		p.box(x+side*.136,1.171,.147,.117,.322,.032,DEEP)
		for t in [-1,1]:
			m.box(x+side*.136,1.171+.104*t,.174,.059,.046,.054,BRASS)
		m.box(x+side*.136,1.171,.202,.03,.24,.035,LIGHT)
		for y in [.447,1.946]:
			p.box(x,y,.139,.341,.166,.017,INK)
			for j in 4:
				p.box(x,y+(j-1.5)*.041,.149,.352,.024,.029,EDGE,0.,-.31)
		m.box(x,1.701,.14,.18,.092,.03,BRASS)
		p.box(x,1.701,.157,.156,.061,.013,INK)
		p.box(x,1.701,.165,.135,.045,.009,CREAM)
		for y in [.378,1.23,2.11]:
			m.box(x-side*.281,y,.131,.036,.113,.039,BRASS)
		if detail:
			m.box(x-side*.263,1.23,.154,.009,.094,.012,LIGHT)

# Only the fixed pedestal below the active carton, never shop.boxes.
static func _dispatch(d:Batch) -> void:
	d.box(0,.392,.33,.648,.586,.02,DEEP)
	d.box(0,.41,.342,.622,.254,.005,JADE)
	d.box(.011,.061,0,.679,.12,.652,DEEP)
	d.box(.011,.122,0,.681,.017,.661,BRASS)
	d.box(.017,.749,0,.688,.06,.685,JADE)
	d.box(.017,.745,0,.689,.013,.688,BRASS)
	for side in [-1,1]:
		d.box(side*.311,.406,.329,.035,.551,.041,JADE)
		d.box(side*.268,.41,.345,.034,.034,.005,LIGHT,.785)
		d.box(0,.41+side*.124,.345,.595,.013,.006,BRASS)
	d.box(.344,.409,0,.013,.552,.557,JADE)
	for z in [-.229,.229]:
		d.box(.352,.409,z,.012,.525,.021,BRASS)
	d.box(0,.616,.343,.332,.077,.014,INK)
	d.box(0,.618,.363,.27,.026,.046,BRASS)
	for i in 3: d.box(0,.161+.027*i,.347,.35,.013,.016,EDGE)

static func apply(app,level:Node3D,shop,q:int) -> void:
	if not shop or not is_instance_valid(level) or level.has_node("StoreWarehouse"): return
	_materials()
	var group:=Node3D.new()
	group.name="StoreWarehouse"
	level.add_child(group)
	var p:=Batch.new()
	var m:=Batch.new()
	var w:=Batch.new()
	var small:bool=int(app.s.stage)<3
	var detail:=q>0
	_racks(p,m,w,1 if small else 4,detail)
	for run in [p,m,w]: run.axis=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(1.36,0,-4.108))
	_samples(p,m,w,detail)
	for run in [p,m,w]: run.axis=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(2.858 if small else 5.698,0,-4.116))
	_orders(p,m,w,detail)
	if not small:
		for run in [p,m,w]: run.axis=Transform3D(Basis(Vector3.UP,PI),Vector3(4.197,0,-3.143))
		_lockers(p,m,w,detail)
	var mesh:Mesh=shop.a.shape("box")
	p.mount(group,"ReceivingEnamel",mesh,_enamel)
	m.mount(group,"ReceivingHardware",mesh,_brass)
	w.mount(group,"ReceivingOak",mesh,_timber)
	var d:=Batch.new()
	d.axis=shop.warehouse.transform
	_dispatch(d)
	d.mount(group,"DispatchCounter",mesh,_enamel)
	# Retain the game's original localized labels. The original top carton
	# hid the receiving sign; the framed header is above the full stack.
	var shell:Node=level.get_child(0)
	for item in shell.get_children():
		if item is Label3D and item.text=="ПРИЁМКА" and item.position.is_equal_approx(Vector3(2.05,2.29,-5.58)):
			item.position=Vector3(2,2.751,-5.056)
			item.outline_size=0
			item.pixel_size=.00353
			item.modulate=Color("fce2ac")
	for item in shop.warehouse.get_children():
		if item is Label3D and item.text=="ГРУЗ":
			item.outline_size=0
			item.modulate=Color("fce2ac")
