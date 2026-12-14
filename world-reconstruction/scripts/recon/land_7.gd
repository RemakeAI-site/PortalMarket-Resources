extends "res://scripts/global_w06.gd"

## 07 / The flood line. Extend the existing harbour's timber, canvas and
## enamel toolkit, not a second set of shaders/textures. No new lights,
## collision shapes, interactable nodes or physics / animation callbacks.
const QUARTER := &"SaltExchange"
const LIMESTONE := Color("bdaf88")
const LIME := Color("d7cba8")
const ALGAE := Color("376f67")
const BASALT := Color("334859")
const REEF := Color("ef6852")
const COPING := Color("728379")
const AQUA := Color("57cfc3")
const BLUE := Color("325575")
const SAND := Color("d49362")
const IRIS := Color("77415a")

var q := 1
var district: Node3D
var harbor: Node3D

static func build(root: Node3D, app, quality: int) -> void:
	if not is_instance_valid(root) or root.has_node(NodePath(QUARTER)): return
	if app != null and int(app.s.world) != 7: return
	var kit = new()
	kit._install(root, app, clampi(quality,0,2))

func _install(root: Node3D, app, level: int) -> void:
	q = level
	detail = q > 0
	district = Node3D.new()
	district.name = QUARTER
	root.add_child(district)
	if app != null and is_instance_valid(app.level):
		var planks := app.level.get_node_or_null("GlobalWorldVisuals/SaltwoodQuay") as MeshInstance3D
		if planks != null: material = planks.material_override as ShaderMaterial
		harbor = app.level.find_child("SunkenHarborAtlas", true, false) as Node3D
	if not material:
		material = ShaderMaterial.new()
		material.shader = Shader.new()
		material.shader.code = FINISH
		material.set_shader_parameter("wood", load("res://portal_surfaces/textures/field_finish/wood_tone.png"))
		material.set_shader_parameter("salt", load("res://portal_surfaces/textures/field_finish/metal_tone.png"))
	if harbor:
		_clear_sign()
		_seat_shore_stones()
		_tide_finish()
	begin()
	_branches()
	_landing()
	finish(district, "InlaidWharfAndCrossings")
	begin()
	_shopfronts()
	_lock()
	finish(district, "TideworksAndFishmongers")
	begin()
	_west()
	finish(district, "KeepersTerrace")
	begin()
	_east()
	finish(district, "SalvageCrane")
	begin()
	_reef()
	finish(district, "DrownedVillage")

# Move only the ornamental lantern which pierced the first words of the
# lighthouse plaque. Position relative to its labelled stand, not world IDs.
func _clear_sign() -> void:
	var beacon := harbor.get_node_or_null("LanternPoint")
	if not beacon: return
	for node in beacon.find_children("*","Label3D",true,false):
		if node.text != "МАЯК СЕВЕРНОЙ КОСЫ": continue
		var plaque := node.get_parent()
		for trim in plaque.get_children():
			if trim is MeshInstance3D and absf(trim.position.x) < .20:
				trim.position += Vector3(-1.75,0,-.17)
		break

# Only the two decorative sizes emitted by world_7.shore, on the three
# crossings. No interaction mesh, physical body or original group is moved.
func _seat_shore_stones() -> void:
	var rig := harbor.get_node_or_null("DriftRig")
	if not rig or rig.get_index() < 1: return
	var shore := harbor.get_child(rig.get_index()-1)
	for batch in shore.get_children():
		if not batch is MultiMeshInstance3D: continue
		var mm: MultiMesh = batch.multimesh
		if not mm or not (mm.mesh is CylinderMesh or mm.mesh is SphereMesh): continue
		for i in mm.instance_count:
			var tr := mm.get_instance_transform(i)
			var pos := tr.origin
			if absf(pos.x)<8.7 or absf(pos.x)>11.1: continue
			var d := tr.basis.get_scale()
			var gem := d.is_equal_approx(Vector3(.86,.47,1.04))
			if not gem and not d.is_equal_approx(Vector3(1.02,.205,1.63)): continue
			if absf(pos.y-(.245 if gem else .074))>.002: continue
			var radius := .57 if gem else .83
			if absf(pos.z-5.38)>.615+radius and not (pos.x>0 and absf(pos.z+21.55)<.71+radius): continue
			tr.origin.y = -.21 if gem else -.111
			mm.set_instance_transform(i,tr)

# Very narrow ironwork, rigging and coral tips never need a faceted
# cylinder at this scale. Crossed ribbons preserve the silhouette along
# both sides of the quay. Round caps and the large crane posts stay solid.
func rod(a: Vector3,b: Vector3,r: float,col: Color,style: float=METAL,sides: int=4,ratio: float=1.,cap: bool=false) -> void:
	var threshold: float = [.124,.084,.066][q]
	if r>threshold or (cap and (r>.045 or q==2)):
		super.rod(a,b,r,col,style,mini(sides,4) if q==0 else sides,ratio,cap)
		return
	var f := (b-a).normalized()
	var rim := f.cross(Z if absf(f.z)<.87 else X).normalized()*r
	var back := f.cross(rim)
	quad(a-rim,b-rim*ratio,b+rim*ratio,a+rim,col,style)
	quad(a-back,b-back*ratio,b+back*ratio,a+back,col.darkened(.11),style)

func _box(p: Vector3, w: float, h: float, d: float, c: Color, style: float = WOOD) -> void:
	var i := X*w*.5
	var j := Y*h*.5
	var k := Z*d*.5
	for s: float in BOTH:
		var a := p + i*s
		quad(a-k-j,a-k+j,a+k+j,a+k-j,c.darkened(.13),style)
		a = p + k*s
		quad(a-i-j,a-i+j,a+i+j,a+i-j,c,style)
	quad(p-i+j-k,p+i+j-k,p+i+j+k,p-i+j+k,c.lightened(.09),style)
	quad(p-i-j-k,p+i-j-k,p+i-j+k,p-i-j+k,c.darkened(.31),style)

func _panel(p: Vector3, w: float, h: float, c: Color, style: float = WOOD) -> void:
	var dx := X*w*.5
	var dy := Y*h*.5
	quad(p-dx-dy,p-dx+dy,p+dx+dy,p+dx-dy,c,style)

func _strip(start: Vector3, end: Vector3, w: float, c: Color, style: float = WOOD) -> void:
	var dx := (end-start).cross(Y).normalized() * (w*.5)
	quad(start+dx, start-dx, end-dx, end+dx, c,style)

func _rope_fender(p: Vector3, height: float, flag: bool=false) -> void:
	rod(p-Y*.07,p+Y*height,.127,TAR,WOOD,6,.86,true)
	for j in (3 if detail else 1):
		var a := p+Y*(height-.38+j*.054)
		rod(a,a+Y*(.048 if detail else .15),.143,ROPE,LINE,6)
	rod(p+Y*(height-.12),p+Y*height,.158,OLD,METAL,6,1.1,true)
	if flag:
		rod(p+Y*height,p+Y*(height+.20),.091,AQUA,LAMP,6,.45,true)

# Board grain and nails run across the walk, dark cap rails along it. Nothing
# crosses the portal return footprint or alters the original tide envelope.
func _bridge(a: Vector3, b: Vector3, width: float, y: float, edge: Color) -> void:
	var f := (b-a).normalized()
	var r := f.cross(Y)
	var size := a.distance_to(b)
	var n := ceili(size/(.31 if detail else .41))
	var gap := size/n
	a += Y*y
	b += Y*y
	var w := r*(width*.5)
	var tint := [Color("935937"),Color("bb7e52"),Color("a96e46"),Color("8b563e")]
	_strip(a-Y*.035,b-Y*.035,width,TAR)
	for i in n:
		var u := a + f*(gap*i+.007)
		var v := u + f*(gap-.014)
		quad(u+w,u-w,v-w,v+w,tint[(i*3+i/4)%4],DECK)
		if detail:
			quad(u-w,u+w,u+w-Y*.048,u-w-Y*.048,SHADE,WOOD)
	for s: float in BOTH:
		var x := w*s
		quad(a+x,b+x,b+x-Y*(y+.038),a+x-Y*(y+.038),CEDAR,WOOD)
		x += Y*.008 - r*s*.047
		_strip(a+x,b+x,.095,edge,ENAMEL)
		x += Y*.003-r*s*.04
		_strip(a+x,b+x,.021,BRASS,METAL)
		for j in ceili(size/1.5):
			var c := a+x+f*(.21+j*1.5)+Y*.004
			if (c-a).dot(f) > size-.1: continue
			quad(c+f*.08,c+r*.038,c-f*.08,c-r*.038,IVORY,METAL)

func _branches() -> void:
	# Two lateral gangways connect the dry entry to the original tide piers.
	for s: float in BOTH:
		var end := 11.99 if s>0 else 11.91
		_bridge(Vector3(1.69*s,0,5.38),Vector3(end*s,0,5.38),1.23,.145,TEAL)
		# Low canal coping, with openings for the crosswalks. Short stone
		# joints and tide staining break up the original straight water line.
		for x in [2.38,3.47]:
			for i in 16:
				var p := Vector3(s*x,.074,4.14-i*1.26)
				var high := .022+.018*sin(i*1.8)
				var a := p+Z*.604
				var b := p-Z*.604
				_strip(a+Y*high,b+Y*high,.139,COPING if i%3 else LIMESTONE,LINE)
				for k: float in BOTH:
					var f := X*.068*k
					quad(a+f+Y*high,b+f+Y*high,b+f-Y*.078,a+f-Y*.078,ALGAE,LINE)
				if i%4==0:
					_strip(a+Y*(high+.005)-Z*.08,a+Y*(high+.005)-Z*.24,.138,OLD,METAL)
		_bridge(Vector3(s*1.72,0,-4.24),Vector3(s*4.54,0,-4.24),1.03,.115,TEAL)
		# Mooring cleats outside the travel line.
		for z in [3.74,-2.61,-6.84,-13.68]:
			var p := Vector3(s*3.49,.084,z)
			rod(p,p+Y*.25,.097,IRON,METAL,5)
			rod(p+Y*.24-Z*.205,p+Y*.24+Z*.205,.056,BRASS,METAL,6,1.,true)
			if detail:
				for k in 2:
					rod(p+Y*(.08+k*.041),p+Y*(.115+k*.041),.13,ROPE,LINE,6)
		# Edge boards and suspended rope line at the water's edge.
		for z in [6.36,8.35]:
			_rope_fender(Vector3(s*10.86,0,z),.81,z<7)
		cord(Vector3(s*10.86,.68,6.36),Vector3(s*10.86,.68,8.35),.22,.034,5)
		# The teal inlays meet the front of the centre trigger, not its core.
		_strip(Vector3(s*1.4,.022,-7.39),Vector3(s*1.4,.022,-16.52),.095,TEAL,ENAMEL)
		_strip(Vector3(s*1.46,.025,-7.39),Vector3(s*1.46,.025,-16.52),.024,BRASS,METAL)

func _landing() -> void:
	# Look back toward the shop: a ferry landing, left open to the horizon.
	frame = Transform3D(Basis(Y,PI),Vector3(0,0,13))
	_seawall(-6.9,8.7,1.14)
	for s: float in BOTH:
		var toe := Vector3(s*2.35,0,.19)
		_rope_fender(toe,1.32)
		var post := toe+Y*3.53
		rod(toe+Y*1.18,post,.093,CEDAR,WOOD,6,.67,true)
		var tip := post-X*s*.48-Y*.31
		rod(post+X*s*.17-Y*.31,tip,.059,OLD,METAL,5,1.,true)
		rod(post-Y*.82,tip,.04,TEAL,ENAMEL)
		lamp(tip,1.15)
		for i in 3:
			var a := toe+X*s*(i*1.49)+Y*.95
			cord(a,a+X*s*1.49,.2,.04,5)
		var far := Vector3(s*6.02,4.32,-1.03)
		rod(far-Y*3.35,far,.115,CEDAR,WOOD,6,.75,true)
		pennants(post,far,.62,6)
		# Narrow outline on stone behind the portal, no overhead bar.
		for i in 7:
			var a := Vector3(s*1.62,.105,.27+i*.47)
			_strip(a,a+Z*.449,.081,JADE,ENAMEL)
			_strip(a+X*.063*s,a+X*.063*s+Z*.449,.022,OLD,METAL)
	# Reverse of the chart board used to be a featureless blue rectangle.
	frame = Transform3D(Basis(Y,PI),Vector3(2.22,1.32,9.3))
	crest(Vector3(0,0,.115),.248)
	for s: float in BOTH:
		_panel(Vector3(.444*s,.042,.114),.245,.024,BRASS,METAL)
		_panel(Vector3(.411*s,-.042,.114),.175,.017,BRASS,METAL)
	frame = Transform3D.IDENTITY
	_house(Vector3(-5.3,.92,16.9),2.88,3.62,2.77,3.4,IRIS,.02,1)
	_house(Vector3(5.5,.87,15.87),3.29,3.78,2.34,2.98,BLUE,-.069,2)

func _canopy(lo: float, hi: float, y: float, z: float, reach: float, stripes: int, color: Color) -> void:
	# Rolled canvas over an iron frame; real scalloped edges on all settings.
	var width := (hi-lo)/stripes
	var v := Vector3(0,-.46,reach)
	for i in stripes:
		var a := Vector3(lo+i*width,y,z)
		var b := a+X*width
		var c := color if i%2==0 else IVORY
		var seam := v*.49-Y*.083
		quad(a,b,b+seam,a+seam,c,CLOTH)
		quad(a+seam,b+seam,b+v,a+v,c.lightened(.056),CLOTH)
		a += v
		b += v
		quad(a,b,b-Y*.132,a-Y*.132,c.darkened(.09),CLOTH)
		var l := a+X*(width*.27)-Y*.228
		var r := b-X*(width*.27)-Y*.228
		quad(a-Y*.132,b-Y*.132,r,l,c.darkened(.12),CLOTH)
		quad(a-Y*.113+Z*.004,b-Y*.113+Z*.004,b-Y*.129+Z*.004,a-Y*.129+Z*.004,GILT,METAL)
	var p := Vector3(lo,y,z)
	rod(p,p+X*(hi-lo),.061,OAK,WOOD,6,1.,true)
	rod(p+v,p+v+X*(hi-lo),.043,BRASS,METAL,5,1.,true)
	for x in [lo,hi]:
		var arm := Vector3(x,y,z)
		rod(arm-Y*.76,arm+v,.038,OLD)
		rod(arm,arm+v,.036,BRASS)

func _fish(o: Vector3, length: float, axis: Vector3, up: Vector3, tint: Color) -> void:
	var u := axis*length
	var v := up*length
	var normal := axis.cross(up)*length
	var tail := o-u*.28
	var crown := o-u*.028+v*.148
	var belly := o-u*.009-v*.132
	var head := o+u*.323
	quad(tail,crown,head,belly,tint,ENAMEL)
	tri(tail,o-u*.474+v*.151,o-u*.436-v*.154,tint,METAL)
	tri(tail+normal*.011,crown+normal*.011,head+normal*.011,BLUE,ENAMEL)
	tri(crown,o-u*.134+v*.235,o-u*.145+v*.078,JADE)
	var eye := o+u*.166+v*.026+normal*.02
	quad(eye-u*.028,eye+v*.027,eye+u*.026,eye-v*.027,IRON,LINE)

func _shopfronts() -> void:
	frame = Transform3D(Basis(Y,.18),Vector3(7.87,0,-4.43))
	_canopy(-1.33,2.53,2.74,.19,1.58,11,RED)
	_canopy(2.55,5.43,2.46,-.69,1.60,9,JADE)
	# Hanging painted fish, wicker trays of silver sprats and float cords.
	var arm := Vector3(3.91,2.68,.78)
	rod(arm-Z*1.63,arm,.041,BRASS)
	rod(arm,arm-Y*.37,.019,ROPE,LINE)
	_fish(arm-Y*.47,.88,X,Y,GILT)
	for i in 3:
		var c := Vector3(-.69+i*1.135,.639,1.238)
		_box(c-X*.015-Y*.259,1.066,.543,.464,CEDAR)
		_box(c,1.117,.106,.61,OAK)
		for s: float in BOTH:
			_box(c+X*.53*s+Y*.114,.048,.161,.64,OLD)
			_box(c+Y*.126+Z*.30*s,1.095,.148,.037,CEDAR)
		var h := Vector3(c.x,2.18,1.578)
		if i!=1:
			rod(h,h+Y*.25,.021,IRON)
			lamp(h,.69)
		for j in (5 if detail else 3):
			var offset := -.4+.80*j/(4 if detail else 2)
			_fish(c+X*offset+Y*.165,.52,-Z,X,IVORY if i!=1 else AQUA)
	# Two bright corner posts on the stall, on the line of the old railing.
	for x in [-1.12,2.41]:
		var home := Vector3(x,.08,1.56)
		rod(home,home+Y*2.24,.074,CEDAR,WOOD,5,.86,true)
		for h in [.66,.77,1.91]:
			rod(home+Y*h,home+Y*(h+.051),.084,BRASS,METAL,5)
	frame = Transform3D(Basis(Y,PI*.5),Vector3(-5.703,0,1.1))
	_canopy(-1.19,1.29,2.17,0,.53,7,TEAL)
	for s: float in BOTH:
		rod(Vector3(s*1.268,.28,0),Vector3(s*1.268,2.23,0),.079,CEDAR,WOOD,5)
	frame = Transform3D(Basis.IDENTITY,Vector3(-7.65,0,1.1))
	_box(Vector3(-1.24,2.98,-.45),.46,1.79,.44,IRIS,LINE)
	_box(Vector3(-1.24,3.89,-.45),.62,.17,.62,COPING,LINE)
	for s: float in BOTH:
		var x := s*1.76
		rod(Vector3(x,.21,1.39),Vector3(x,2.31,1.39),.097,CEDAR,WOOD,5)
		rod(Vector3(x,1.92,1.39),Vector3(x,1.92,1.93),.052,BRASS)
		lamp(Vector3(x,1.92,1.93),.73)
	rod(Vector3(-2.28,2.25,1.65),Vector3(2.28,2.25,1.65),.058,OLD)
	# Broken, seaweed-bound tracery in the old customs courtyard.
	frame = Transform3D(Basis(Y,-.12),Vector3(-7.57,0,-6.1))
	for i in 6:
		var a := (i+.41)*PI/6.
		var cur := Vector3(.1,2.26,.288)
		rod(cur,cur+Vector3(.65*cos(a),.52*sin(a),0),.032,OLD)
	for i in 9:
		var tip := Vector3(-2.31+i*.36,3.16+.30*cos(i*2.8),.29)
		var low := tip-Y*(.7+.66*absf(sin(i)))+X*.21
		cord(tip,low,.17,.035,3,ALGAE)
		for j in (4 if detail else 2):
			var c := arc(tip,low,.17,(j+.46)/4.)
			var f := X*.111*(1 if j%2 else -1)
			quad(c,c+f-Y*.05+Z*.03,c+f-Y*.18,c-Y*.103,JADE,WOOD)

func _wheel(o: Vector3, radius: float, n: int, c: Color) -> void:
	var last := o+X*radius
	for i in n:
		var a := TAU*(i+1)/n
		var next := o+(X*cos(a)+Y*sin(a))*radius
		rod(last,next,.062,c,METAL,4)
		if i%2==0: rod(o,next,.034,OLD,METAL,4)
		last = next
	rod(o-Z*.122,o+Z*.118,radius*.21,BRASS,METAL,6,.85,true)

func _lock() -> void:
	frame = Transform3D.IDENTITY
	for s: float in BOTH:
		_house(Vector3(s*4.97,3.03,-19.05),3.38,1.64,1.88,.0,TEAL if s<0 else IRIS,0,3)
		_wheel(Vector3(s*4.91,1.44,-18.095),.61,16 if detail else 12,TEAL)
		var o := Vector3(s*3.81,1.36,-18.12)
		_panel(o,.234,2.44,DEEP,ENAMEL)
		for i in 13:
			_panel(o+Y*((i-6)*.18)+Z*.011,.141 if i%3 else .21,.077,IVORY if i%3 else RED,ENAMEL)
		rod(Vector3(s*2.61,3.72,-18.13),Vector3(s*2.61,5.43,-18.13),.082,CEDAR,WOOD,5,.56,true)
		lamp(Vector3(s*2.61,4.78,-17.84),.91)
		rod(Vector3(s*2.61,4.78,-18.13),Vector3(s*2.61,4.78,-17.84),.041,BRASS)
		var u := Vector3(s*2.61,5.38,-18.13)
		var v := Vector3(s*4.97,5.75,-19.05)
		pennants(u,v,.21,4)

# Mixed-use waterfront terraces. Deep hoods, salt-stained ground level, lit
# upper bays and different degrees of subsidence. All masonry lies over
# existing solids or beyond the navigation contour.
func _house(o: Vector3, w: float, d: float, h: float, yaw: float, paint: Color, lean: float, seed_i: int) -> void:
	var save := frame
	frame = Transform3D(Basis(Y,yaw)*Basis(Z,lean),o)
	var z := d*.5
	var e := w*.5
	var rise := w*(.31+.077*(seed_i%3))
	_box(Y*(h*.5),w,h,d,paint,LINE)
	_box(Y*.185,w+.11,.37,d+.1,ALGAE,LINE)
	_box(Y*(h*.86),w+.08,.087,d+.081,TAR)
	for s: float in BOTH:
		var a := Vector3(e*s,h,z)
		var b := Vector3(e*s,h,-z)
		var peak := Vector3(0,h+rise,0)
		var lower := Vector3(s*.173,-.107,.171)
		var top := peak+Z*(z+.171)
		var end := peak-Z*(z+.171)
		quad(a+lower,b+lower-Z*.342,end,top,TEAL if seed_i%2 else BLUE,ENAMEL)
		rod(a+lower,b+lower-Z*.342,.084,CEDAR,WOOD,4)
		rod(a+lower,top,.072,OLD,METAL,5)
		rod(b+lower-Z*.342,end,.072,OLD,METAL,4)
		if detail:
			for i in 3:
				var p := (i+1.)*.25
				var t := top.lerp(a+lower,p)+Y*.023
				rod(t,t-Z*(d+.342),.029,JADE,ENAMEL,3)
		var p := Vector3(0,h,s*z)
		tri(p-X*e,p+X*e,p+Y*rise,paint.lightened(.11),WOOD)
		rod(p+Y*rise,p,.068,CEDAR,WOOD,4)
		for f: float in BOTH:
			var base := Vector3(f*e,0,s*z)
			rod(base,base+Y*h,.081,TAR,WOOD,4)
			rod(base+Y*h,p+Y*rise,.067,CEDAR,WOOD,4)
			rod(base+Y*h,p,.068,CEDAR,WOOD,4)
		# Salted plaster and iron straps on the gable's return wall.
		var side := Vector3((e+.011)*s,h*.585,0)
		for i in 2:
			var cp := side+Z*(i-.5)*d*.43
			quad(cp-Z*.253-Y*.37,cp+Z*.253-Y*.37,cp+Z*.253+Y*.37,cp-Z*.253+Y*.37,TAR,WOOD)
			cp += X*s*.014
			quad(cp-Z*.198-Y*.31,cp+Z*.198-Y*.31,cp+Z*.198+Y*.31,cp-Z*.198+Y*.31,LIGHT if i==0 else TEAL,LAMP if i==0 else ENAMEL)
			rod(cp-Y*.323,cp+Y*.323,.028,TAR,WOOD,3)
	rod(Vector3(0,h+rise,z+.19),Vector3(0,h+rise,-z-.19),.089,BRASS,METAL,5,1.,true)
	for i in 3:
		var p := Vector3((i-1)*w*.304,.579*h,z+.011)
		var lit := (i+seed_i)%3!=1
		_panel(p,.68,.945,TAR)
		_panel(p+Z*.016,.543,.765,LIGHT if lit else TEAL,LAMP if lit else ENAMEL)
		_panel(p+Z*.026,.057,.824,CEDAR)
		_panel(p+Z*.029+Y*.052,.62,.062,CEDAR)
		rod(p-X*.37-Y*.461,p+X*.37-Y*.461,.072,LIMESTONE,LINE,4,1.,true)
		if detail:
			for s: float in BOTH:
				var a := p+X*s*.335
				var b := p+X*s*.469+Z*.071
				quad(a-Y*.404,b-Y*.404,b+Y*.404,a+Y*.404,JADE if seed_i%2 else SAND,WOOD)
	var p := Vector3(.21*w,h+rise*.77,-.21*d)
	_box(p,.35,1.31,.38,SAND,LINE)
	_box(p+Y*.636,.455,.154,.47,IRON,LINE)
	if seed_i==3:
		var mast := Vector3(0,h+rise+.611,0)
		rod(mast-Y*.69,mast,.061,BRASS,METAL,5,.61,true)
		tri(mast,mast-Y*.416,mast+X*.94-Y*.27,RED,CLOTH)
	frame = save

func _seawall(left: float, right: float, h: float) -> void:
	var count := ceili((right-left)/1.69)
	var pitch := (right-left)/count
	for i in count:
		var a := Vector3(left+pitch*i,-.028,.018)
		var b := a+X*(pitch-.016)
		var height := h+.047*sin(i*1.95)
		for j in 3:
			var v := Y*(j*height*.3333)
			var u := Y*(height*.3333-.017)
			quad(a+v,b+v,b+v+u,a+v+u,[ALGAE,BASALT,COPING][j].lightened(.034*(i%3)),LINE)
		_box((a+b)*.5+Y*(height+.035)-Z*.117,pitch-.019,.134,.45,LIMESTONE if i%3==0 else COPING,LINE)
		if i%2==0:
			_rope_fender(a+X*.124+Z*.079,height+.42)
			if i+2<count:
				var c := a+X*.124+Z*.079+Y*(height+.22)
				cord(c,c+X*(pitch*2),.23,.038,5,TAR)

func _cliff(o: Vector3, rx: float, rz: float, h: float, seed_i: int) -> void:
	# Battered sea stacks with asymmetric faces, contrasting waterline,
	# horizontal salt seams and stepped windswept caps. No boulder spheres.
	var cuts := [0.,.23,.29,.612,.664,.91,1.]
	var scales := [1.01,1.,.819,.842,.671,.688,.476]
	var colors := [DEEP,ALGAE,BASALT,COPING,Color("3d6570"),Color("729189")]
	var n := 8 if detail else 6
	var last := PackedVector3Array()
	var slope := Vector3(.21*sin(seed_i),.0,.13*cos(seed_i)) * h
	for i in n+1:
		var f := float(i%n)
		var a := TAU*f/n+.23*seed_i
		var axis := Vector3(cos(a)*rx,0,sin(a)*rz)
		var skew := sin(a*3+seed_i)*.068+cos(f*2.18)*.068
		var curr := PackedVector3Array()
		for j in cuts.size():
			var point: Vector3 = o + slope*cuts[j] + axis*(scales[j]+.066*sin(f*1.37+seed_i+.39*j))+Y*(h*cuts[j]*(1.+skew))
			curr.append(point)
			if i>0 and j>0:
				var tint: Color = colors[j-1].lightened(.041*(i%3))
				quad(last[j-1],last[j],point,curr[j-1],tint,LINE)
		if i>0: tri(last[-1],curr[-1],o+Y*h+slope,COPING,LINE)
		last = curr

func _west() -> void:
	frame = Transform3D(Basis(Y,PI*.5),Vector3(-22,0,0))
	_seawall(-7.93,5.97,1.17)
	frame = Transform3D.IDENTITY
	_house(Vector3(-24.4,.51,5.35),3.41,3.54,3.47,1.32,SAND,-.077,0)
	_house(Vector3(-24.2,.06,2.24),3.02,3.08,3.27,1.51,IRIS,.119,1)
	_house(Vector3(-20.6,1.29,-9.41),3.21,3.38,3.01,.92,JADE,.074,2)
	_cliff(Vector3(-25.65,-.61,-4.23),3.55,3.48,5.83,6)
	_cliff(Vector3(-23.35,-.67,-7.77),2.57,2.56,4.46,13)
	_cliff(Vector3(-21.18,-.46,-13.1),2.55,3.63,5.86,17)
	if detail:
		_house(Vector3(-25.97,2.49,8.52),3.83,3.76,3.76,1.67,BLUE,.041,4)
		_cliff(Vector3(-29.1,-.28,1.95),4.61,4.54,6.93,4)
	# The keeper's enclosed upper gallery is beyond the lighthouse beam.
	var a := Vector3(-23.3,4.06,5.01)
	var b := Vector3(-24.32,5.93,8.61)
	if detail: pennants(a,b,.36,7)

func _east() -> void:
	frame = Transform3D(Basis(Y,-PI*.5),Vector3(22,0,0))
	_seawall(-1.95,6.96,1.22)
	frame = Transform3D.IDENTITY
	_cliff(Vector3(25.47,-.38,1.77),3.32,3.61,4.45,9)
	_cliff(Vector3(25.45,-.71,-4.75),3.31,4.07,5.94,15)
	_cliff(Vector3(24.85,-.37,-12.68),2.71,3.39,4.9,19)
	_house(Vector3(15.96,.28,-8.1),3.67,3.15,3.37,-1.23,SAND,.138,0)
	if detail:
		_house(Vector3(19.72,1.23,-7.18),3.81,3.73,3.54,-.74,BLUE,-.112,1)
		_house(Vector3(25.26,1.73,7.44),3.51,3.01,3.09,-1.28,JADE,.061,2)
	# The crane named by the original field note. A-frame and winch are on
	# the quay behind the walk limit. The loaded sling clears the water.
	frame = Transform3D(Basis(Y,-1.3),Vector3(23.18,0,3.9))
	var head := Vector3(0,6.85,0)
	var jib := Vector3(-3.64,5.86,.42)
	var foot := Vector3(0,1.92,0)
	var counter := Vector3(1.75,3.1,-.089)
	for s: float in BOTH:
		var a := Vector3(s*.98,.54,0)
		rod(a,head,.252,CEDAR,WOOD,6,.47,true)
		rod(a-Z*1.05,head,.163,TAR,WOOD,5,.64)
		rod(foot+X*.71*s,foot-X*.36*s+Y*2.51,.086,OLD,METAL,4)
		rod(foot+Z*.23*s,jib+Z*.067*s,.143,OAK,WOOD,6,.63,true)
		rod(head+Z*.085*s,jib+Z*.067*s,.045,ROPE,LINE,4)
	rod(jib-Y*.81,counter,.13,CEDAR,WOOD,5,.79,true)
	rod(counter,head,.052,IRON,METAL,4)
	rod(foot-X*.84,foot+X*.84,.154,TEAL,ENAMEL,6,1.,true)
	_box(counter-Y*.31,.81,.62,.76,TEAL,ENAMEL)
	_wheel(foot+Y*.82+Z*.39,.704,16 if detail else 12,BRASS)
	_wheel(jib+Z*.081,.186,8,OLD)
	var hook := jib-Y*2.51
	rod(jib+X*.143,hook,.036,TAR,LINE)
	rod(jib-X*.143,hook,.031,ROPE,LINE)
	rod(hook,hook-Y*.25,.089,BRASS,METAL,5)
	var crate := hook-Y*1.012
	_box(crate,1.04,.74,.84,OAK,WOOD)
	for s: float in BOTH:
		var x := X*.432*s
		rod(hook-Y*.17,crate+x+Y*.394,.03,TAR,LINE)
		_box(crate+x,.074,.79,.875,TEAL,ENAMEL)
		rod(crate-X*.49-Y*.31+Z*.43*s,crate+X*.49+Y*.31+Z*.43*s,.055,CEDAR,WOOD,4)
	lamp(counter+X*.173-Y*.59,.87)
	rod(head,head+Y*.94,.047,BRASS,METAL,5,.55,true)
	tri(head+Y*.94,head+Y*.485,head+X*1.16+Y*.608,RED,CLOTH)

func _antler(o: Vector3, scale: float, angle: float, tint: Color) -> void:
	var u := Vector3(cos(angle),0,sin(angle))*scale
	var v := Vector3(-sin(angle),0,cos(angle))*scale
	var w := Y*scale
	var top := o+w*.54+v*.063
	rod(o,top,.084*scale,tint.darkened(.21),LINE,5,.66)
	for i in (5 if detail else 3):
		var s := -1 if i%2 else 1
		var a := o.lerp(top,.36+.145*i)
		var b := a+u*(s*(.42-.064*i))+w*(.128+.076*i)+v*sin(i)*.146
		var tip := b+w*.286+u*(s*.064)
		rod(a,b,.054*scale,tint,LINE,4,.83)
		rod(b,tip,.045*scale,tint.lightened(.14),CLOTH,4,.63)
		rod(tip,tip+w*.078,.039*scale,IVORY,LAMP,4,.31,true)
		if q==2:
			var c := b+u*s*.12+w*.12
			rod(b,c,.032*scale,tint,CLOTH,4,.82)
			rod(c,c+w*.081,.028*scale,tint.lightened(.24),CLOTH,4,.48,true)

func _reef() -> void:
	# Behind the flooded garden, an inhabited hillside and tilted fish
	# auction hall. The gap between their roofs preserves the moon sightline.
	_house(Vector3(13.45,.42,-33.16),3.88,3.61,3.86,.12,SAND,.056,0)
	_house(Vector3(17.17,.71,-33.27),3.37,3.27,3.24,-.26,IRIS,-.114,1)
	_house(Vector3(22.84,1.23,-24.12),3.56,3.37,3.77,-1.12,JADE,-.13,3)
	_house(Vector3(18.86,.29,-21.05),3.62,3.11,2.87,-1.31,REEF,.061,2)
	_cliff(Vector3(9.46,-.47,-34.63),3.37,3.18,5.57,23)
	_cliff(Vector3(24.94,-.66,-28.31),3.48,3.64,7.12,24)
	_cliff(Vector3(21.3,-.56,-32.95),3.75,3.81,6.32,31)
	_cliff(Vector3(28.46,-.31,-22.49),4.49,3.77,5.82,32)
	if detail:
		_house(Vector3(11.04,2.13,-35.61),3.79,3.51,3.82,.64,BLUE,.042,4)
		_cliff(Vector3(27.27,-.82,-34.23),5.04,4.67,9.23,12)
		_cliff(Vector3(5.09,-.74,-35.98),3.49,4.74,4.73,8)
		_cliff(Vector3(-8.14,-.38,-28.91),4.67,3.86,5.43,10)
	frame = Transform3D(Basis(Y,-PI*.5),Vector3(16,0,0))
	_seawall(-22.8,-19.05,1.33)
	frame = Transform3D.IDENTITY
	_bridge(Vector3(7.36,0,-16.2),Vector3(8.67,0,-21.42),1.54,.129,TEAL)
	_bridge(Vector3(9.25,0,-21.55),Vector3(11.94,0,-21.55),1.42,.155,TEAL)
	# Keep the approach, plaque and collectible at (12.3, -24.3) open.
	for data in [[10.49,-19.66,.77],[15.18,-22.47,1.06],[15.36,-24.96,1.44],[13.74,-26.32,1.29],[11.35,-26.79,.93],[17.71,-25.72,1.37],[18.31,-27.1,1.81],[13.32,-23.41,.63],[9.69,-24.63,.67]]:
		var x: float = data[0]
		var z: float = data[1]
		var c: Color = [REEF,Color("f79960"),Color("d85f93"),AQUA][int(x*7)%4]
		_antler(Vector3(x,.027,z),data[2],.54*x,c)

# Recolour only the actual moving basins and two existing canal strips. No
# extra alpha sheets: one material on the original tide-controlled geometry.
const CURRENT := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D drift : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec2 x = wp.xz;
	float t = TIME;
	vec2 wind = vec2(.78*x.x-.62*x.y,.62*x.x+.78*x.y);
	float texture_a = texture(drift, wind*vec2(.115,.34)+vec2(.007,-.031)*t).r-.879;
	float texture_b = texture(drift, x*vec2(.37,.86)+vec2(-.017,.069)*t).r-.879;
	float roll = sin(dot(x,vec2(.75,2.41))-t*1.33+texture_a*5.);
	float cross_wave = cos(dot(x,vec2(-1.61,1.88))+t*.72+texture_b*3.);
	float wave = roll*.56+cross_wave*.33+texture_a*1.52;
	float lip = min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
	float bank = 1.-smoothstep(.0,.052,lip);
	float foam = smoothstep(.71,1.14,wave+bank*.35+texture_b*.65);
	float glitter = smoothstep(.42,.91,wave*.73+texture_b*2.32);
	float glass = smoothstep(-.77,.84,wave);
	vec3 sea = mix(vec3(.021,.164,.254),vec3(.039,.491,.492),glass);
	float seam = exp(-abs(x.x-18.2+texture_a*9.)*.58);
	float rim = .13+.24*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 moon = mix(vec3(.59,.82,.86),vec3(1.,.73,.46),seam);
	vec3 hint = moon*glitter*(rim+seam*.38);
	ALBEDO = mix(sea, vec3(.56,.88,.79),foam*.53)+hint;
	EMISSION = sea*.13 + hint*.375;
	NORMAL_MAP = normalize(vec3(.093*roll+.13*texture_a,.077*cross_wave+.19*texture_b,1.))*.5+.5;
	ROUGHNESS = .39-.1*glitter;
	METALLIC = .05;
	SPECULAR = .32;
	ALPHA = (.80+.11*foam)*smoothstep(.0,.008,lip);
}
"""

func _tide_finish() -> void:
	var tide := ShaderMaterial.new()
	tide.resource_name = "Harbour / fractured moonlight"
	tide.shader = Shader.new()
	tide.shader.code = CURRENT
	tide.set_shader_parameter("drift",load("res://portal_surfaces/textures/field_finish/stone_tone.png"))
	for path in ["TidalWater","WetQuaysideLanes"]:
		var group := harbor.get_node_or_null(path)
		if not group: continue
		for surface in group.get_children():
			if surface is MeshInstance3D and surface.mesh is PlaneMesh and surface.material_override is ShaderMaterial:
				surface.material_override = tide
