extends RefCounted

# Грозовой Предел / контур заземления. The old turbine, wheel, storm, signs,
# switches, deposits and pathing remain authoritative and animate untouched.
# Reuse this world's own indexed opaque geometry writer and its brass palette.
const Works := preload("res://scripts/global_w07.gd")
const Finishes := preload("res://scripts/field_materials.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const COAL := Color("172232")
const FRAME := Color("33536a")
const IRON := Color("8398a4")
const OXIDE := Color("4d8c8c")
const PORCELAIN := Color("b8e3da")
const BRASS := Color("df9a4f")
const EDGE := Color("ffcd81")
const HEAT := Color("ffb159")
const LIGHT := Color("ffdfa0")
const STRATA := [Color("363754"), Color("53567b"), Color("4b516b"), Color("495978"), Color("645978")]

var alloy := Works.Batch.new()
var glass := Works.Batch.new()
var rock := Works.Batch.new()
var hi := false
var mid := false
var level: Node3D

static func build(root: Node3D, _app, quality: int) -> void:
	var scene := new()
	scene.level = root
	scene.mid = quality > 0
	scene.hi = quality > 1
	scene.glass.burnish = false
	scene.basalt_range()
	scene.bridge()
	scene.earth_bus()
	scene.finish("Rift")
	scene.collectors()
	scene.tension()
	scene.finish("CollectorBank")
	scene.colonnade()
	scene.dispatch_house()
	scene.finish("Switchyard")
	scene.line_towers()
	scene.finish("Relay")

func finish(sector: String) -> void:
	alloy.submit(level, sector + "Structure", true)
	glass.submit(level, sector + "Lamplight", false)
	alloy = Works.Batch.new()
	glass = Works.Batch.new()
	glass.burnish = false

# Columnar joints: split irregular faces, dark fracture line, wet chamfer and
# skewed planes at the top. Silhouette and facets survive on the lowest tier.
func column(base: Vector3, r: float, h: float, seed_id: int, joint: bool) -> void:
	var tilt := Vector3(sin(seed_id*1.04)*.55,0,cos(seed_id*1.71)*.39)*r
	var tint: Color = STRATA[seed_id%STRATA.size()]
	var cap := base+Y*h+tilt
	var split := .28+.34*(.5+.5*cos(seed_id*1.79))
	var co := cap+Y*.024
	var foot := PackedVector3Array()
	var brow := PackedVector3Array()
	var lip := PackedVector3Array()
	var band := PackedVector3Array()
	var n := 6 if mid else 5
	for i in n:
		var t := TAU*i/float(n)+seed_id*.472
		var d := Vector3(cos(t),0,sin(t))*(r*(1.+.092*sin(i*1.84+seed_id)))
		var top := cap+d*.85+Y*r*(.17*cos(t+.69*seed_id)+.045*sin(t*3.1))
		foot.append(base+d*1.12)
		brow.append(top+d*.092-Y*minf(h*.09,r*.154))
		lip.append(top)
		if joint and mid:
			band.append(foot[i].lerp(brow[i],split)+Y*r*.113*sin(t*2.7+seed_id))
	for i in n:
		var j := (i+1)%n
		var tone := tint.lightened(.064*sin(seed_id+1.91*i))
		if joint and mid:
			var a := band[i].lerp(base+Y*h*split,-.049)-Y*.04*r
			var b := band[j].lerp(base+Y*h*split,-.049)-Y*.04*r
			rock.face(foot[i],foot[j],b,a,tone.darkened(.22))
			rock.face(a,b,band[j],band[i],tone.lightened(.23) if (i+seed_id)%5<2 else COAL)
			rock.face(band[i],band[j],brow[j],brow[i],tone)
		else:
			rock.face(foot[i],foot[j],brow[j],brow[i],tone)
		if mid:
			rock.face(brow[i],brow[j],lip[j],lip[i],tone.lightened(.23))
			cap_wedge(lip[i],lip[j],co,tone.lightened(.096))
		else:
			cap_wedge(brow[i],brow[j],co,tone.lightened(.17))

func cap_wedge(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var j := rock.points.size()
	var n := (c-a).cross(b-a).normalized()
	rock.points.append(a); rock.points.append(b); rock.points.append(c)
	for i in 3:
		rock.normals.append(n)
		rock.colors.append(color)
		rock.indices.append(j+i)

func basalt_range() -> void:
	# Hand-selected groups tangent to the impassable outline. The upper ribs
	# lie beyond it and the lower skirts touch it, never roofing over an aisle.
	var index := 0
	for run in [
		[Vector3(-22,0,-2), Vector3(-13,0,-4), 8, 6.7],
		[Vector3(-22,0,-18), Vector3(-20,0,-10), 5, 6.3],
		[Vector3(-13,0,-7), Vector3(-13,0,-4), 3, 5.2],
		[Vector3(23,0,1), Vector3(16,0,-3), 6, 6.8],
		[Vector3(16,0,-3), Vector3(12,0,-4), 4, 4.1],
		[Vector3(12,0,-7), Vector3(19,0,-9), 5, 5.4],
		[Vector3(23,0,-15), Vector3(24,0,-25), 6, 7.7],
		[Vector3(4,0,-32), Vector3(-8,0,-31), 6, 8.6],
		[Vector3(-8,0,-31), Vector3(-18,0,-26), 5, 6.9],
		[Vector3(-8,0,13), Vector3(8,0,13), 12, 6.4],
		[Vector3(15,0,10), Vector3(22,0,7), 5, 5.2],
		[Vector3(-19,0,9), Vector3(-8,0,13), 6, 6.1]
	]:
		var start: Vector3 = run[0]
		var span: Vector3 = run[1]-start
		var outside := span.normalized().cross(Y)
		var count: int = run[2]
		var pitch := span.length()/count
		for i in count:
			index += 1
			var u := (float(i)+.5)/count
			var ground := start+span*u-Y*.39
			var height := float(run[3])*(.94+.34*cos(u*5.91+index*.17)+.18*sin(index*3.57))
			var r := pitch*(.71+.12*cos(index*3.44))
			if ground.z>12.95 and absf(ground.x)<1.9: height *= .45
			column(ground+outside*(r+1.35),r,height,index,hi or index%3==0)
			if hi or (mid and index%2==0) or index%3==0:
				column(ground+outside*(.60*pitch+.06),pitch*.56,height*(.31+.22*absf(sin(index))),index+39,hi)
			if hi and index%3==1:
				column(ground+outside*.38+span.normalized()*.36,.35,1.1+.45*cos(index),index+97,false)
	# Lower broken benches along the remaining ten edges keep open saddles
	# between the tall clusters. Their foreground shelf stays on the far side.
	if mid:
		for span2 in [
			[Vector3(8,0,13),Vector3(15,0,10)], [Vector3(22,0,7),Vector3(23,0,1)],
			[Vector3(12,0,-4),Vector3(12,0,-7)], [Vector3(19,0,-9),Vector3(23,0,-15)],
			[Vector3(24,0,-25),Vector3(18,0,-30)], [Vector3(18,0,-30),Vector3(4,0,-32)],
			[Vector3(-18,0,-26),Vector3(-22,0,-18)], [Vector3(-20,0,-10),Vector3(-13,0,-7)],
			[Vector3(-22,0,-2),Vector3(-24,0,5)], [Vector3(-24,0,5),Vector3(-19,0,9)]
		]:
			var run: Vector3 = span2[1]-span2[0]
			var n := ceili(run.length()/(1.53 if hi else 2.75))
			var outward := run.normalized().cross(Y)
			for i in n:
				index += 1
				var radius := .54*run.length()/n
				var foot: Vector3 = span2[0]+run*((i+.5)/n)+outward*(radius*1.13+.057)-Y*.26
				column(foot,radius,1.08+2.01*absf(cos(index*1.28)),index+171,hi and i%3==0)
	# Stepped basalt spurs emerging between trusses and the old mist planes.
	for s: float in [-1.,1.]:
		for i in 5:
			column(Vector3(3.21*s,-8.4,-1.62+i*.91),.62,5.3+.64*sin(2.4*i+s),i+118,true)
	rock.submit(level,"BasaltFracture",true)
	var node := level.get_child(-1) as MeshInstance3D
	var surface := node.material_override as StandardMaterial3D
	surface.roughness = .62
	surface.metallic = .04
	if mid:
		surface.albedo_texture = Finishes.TEX["s"][0]
		surface.uv1_triplanar = true
		surface.uv1_world_triplanar = true
		surface.uv1_scale = Vector3.ONE*.72
		surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if hi:
			surface.normal_enabled = true
			surface.normal_texture = Finishes.TEX["s"][1]
			surface.normal_scale = .57
	rock = null

# A small service lantern, not a dynamic light source.
func lantern(p: Vector3, k: float) -> void:
	var frame := Vector3(.27,.072,.258)*k
	alloy.box(p+Y*k*.171,frame,BRASS)
	alloy.box(p-Y*k*.171,frame,FRAME)
	glass.box(p,Vector3(.188,.297,.184)*k,HEAT)
	if mid:
		for s: float in [-1.,1.]:
			alloy.box(p+(X*.089*s+Z*.098)*k,Vector3(.022,.31,.022)*k,COAL)

# Signs in both side yards used to hang free of their guard posts.
func sign_feet(center: Vector3, width: float, base_y: float, facing: float = 0.) -> void:
	var arm := X.rotated(Y,facing)
	var front := Z.rotated(Y,facing)
	var h := center.y-base_y
	for s: float in [-1.,1.]:
		var top := center+arm*s*(width*.5-.125)-front*.064
		var foot := top-Y*h
		alloy.box(foot+Y*.093,Vector3(.322,.19,.32),COAL)
		alloy.box(foot+Y*.195,Vector3(.279,.055,.27),BRASS)
		alloy.beam(foot+Y*.176,top,.123,.119,FRAME,front)
		alloy.beam(foot+Y*.32,top-arm*s*.421-Y*.17,.081,.078,BRASS,front)
		alloy.beam(top-Y*.26,top+Y*.29,.069,.154,BRASS,front)
		if mid:
			alloy.beam(top+Y*.278-front*.02,top+Y*.39+front*.1,.081,.079,FRAME,arm)
			glass.box(top+Y*.348+front*.135,Vector3(.163,.07,.111),LIGHT)
	alloy.beam(center-arm*(width*.5+.053)+Y*.266,center+arm*(width*.5+.053)+Y*.266,.061,.232,BRASS,front)

func wire(start: Vector3, end: Vector3, sag: float, radius: float = .047) -> void:
	var pt := start
	var n := 11 if hi else (7 if mid else 4)
	var ref := (end-start).cross(Y).normalized()
	for i in range(1,n+1):
		var f := i/float(n)
		var next := start.lerp(end,f)-Y*4.*sag*f*(1.-f)
		alloy.beam(pt,next,radius,radius,COAL,ref)
		if hi and (i==2 or i==n-1):
			var a := (next-pt).normalized()*.119
			alloy.beam(next-a,next+a,.101,.1,BRASS,ref)
		pt = next

func bridge() -> void:
	# The original under-deck lamps sat on air. Tie them to opposed webs.
	for s: float in [-1.,1.]:
		var hand := X*s
		var base := hand*2.27
		for y in [-.279,-1.316]:
			alloy.box(base+Y*y+Z*.18,Vector3(.254,.157,5.28),FRAME if y< -1. else BRASS)
		for j in 5:
			var p := base+Z*(-2.02+j*1.05)
			alloy.box(p-Y*.757,Vector3(.192,1.27,.154),IRON)
			if j<4:
				alloy.beam(p-Y*(.26 if j%2==0 else 1.31),p+Z*1.06-Y*(1.31 if j%2==0 else .26),.125,.179,BRASS,X)
			if j%2==0:
				alloy.box(p+hand*.133-Y*1.243,Vector3(.23,.331,.277),COAL)
				glass.box(p+hand*.257-Y*1.25,Vector3(.03,.144,.152),HEAT)
		for z in [-2.32,2.70]:
			var q := Vector3(s*3.25,.04,z)
			alloy.box(q,Vector3(2.48,.105,.28),FRAME)
			for t: float in [-1.,1.]:
				var foot := q+X*t*1.02
				alloy.beam(foot,foot-X*t*.631+Y*.721,.071,.082,BRASS)
				if hi: glass.box(foot+Y*.91,Vector3(.152,.054,.182),HEAT)
		# Two raking stays meet the brass suspension collars, not the deck.
		for z in [-3.34,3.69]:
			var post := Vector3(2.33*s,0,z)
			var corner := Vector3(4.47*s,.833,2.70 if z>0 else -2.32)
			alloy.beam(post+Y*2.805+hand*.199,corner,.119,.133,FRAME)
			alloy.beam(post+Y*2.79+hand*.212,corner+Z*.064,.051,.041,BRASS)
			alloy.box(corner,Vector3(.219,.238,.23),BRASS)
			if hi:
				for f in [.29,.71]:
					var anchor := (post+Y*2.805+hand*.199).lerp(corner,f)
					alloy.box(anchor,Vector3(.193,.16,.164),IRON)
	if hi:
		for i in 13:
			var z := -2.93+i*.49
			for s: float in [-1.,1.]:
				var a := Vector3(.096*s,.079,z-.09)
				var b := Vector3(.963*s,.079,z+.083)
				alloy.beam(a,b,.048,.009,FRAME,Y)
				alloy.beam(a+Z*.051,b+Z*.051,.015,.008,IRON,Y)

# All path branches are recessed strips, above the puddle pass (.012 m).
func trace(path: Array, grade: int) -> void:
	for i in path.size()-1:
		var p := Vector3(path[i].x,.018+.003*grade,path[i].y)
		var q := Vector3(path[i+1].x,p.y,path[i+1].y)
		var d := (q-p).normalized()
		var lateral := d.cross(Y)
		var center := (p+q)*.5
		var half := (q-p)*.5
		for stripe in [[0.,.229,COAL],[-.064,.046,BRASS],[.049,.03,OXIDE]]:
			var a := center+lateral*float(stripe[0])+Y*(0. if stripe[0]==0. else .004)
			var side := lateral*float(stripe[1])*.5
			alloy.face(a-half-side,a+half-side,a+half+side,a-half+side,stripe[2])
		if i>0:
			alloy.inlay(p+Y*.009,.286,.28,IRON)
			alloy.inlay(p+Y*.013,.164,.17,BRASS)
		if mid:
			for j in floori(half.length()*1.37):
				var t := p+d*(.57+j*1.46)+Y*.006
				alloy.face(t-lateral*.13-d*.039,t-lateral*.13+d*.039,t+lateral*.13+d*.039,t+lateral*.13-d*.039,IRON)

func earth_bus() -> void:
	trace([Vector2(-1.54,5.42),Vector2(-4.11,5.42),Vector2(-5.53,4.)],0)
	trace([Vector2(-6.48,4.),Vector2(-8.1,4.),Vector2(-9.01,3.09),Vector2(-9.01,-.86)],0)
	trace([Vector2(-9.01,1.94),Vector2(-10.31,.64),Vector2(-14.65,.64),Vector2(-15.45,1.44)],1)
	trace([Vector2(1.54,5.32),Vector2(5.2,5.32),Vector2(6.,4.52),Vector2(6.,.43)],0)
	trace([Vector2(6.45,0),Vector2(7.5,0),Vector2(8.7,1.2),Vector2(14.55,1.2),Vector2(15.53,.22)],0)
	trace([Vector2(6.,-.43),Vector2(6.,-3.93),Vector2(4.15,-5.78),Vector2(1.55,-5.78)],0)
	for p in [Vector3(-6,0,4),Vector3(6,0,0),Vector3(0,0,-8)]:
		alloy.turn(p,Y,[Vector2(.867,.01),Vector2(.796,.026),Vector2(.744,.023),Vector2(.51,.022)],[FRAME,EDGE,COAL],12)
		for i in 4:
			var dir := X.rotated(Y,PI*.5*i)
			alloy.inlay(p+dir*.754+Y*.034,.083,.086,BRASS)
			if mid:
				alloy.box(p+dir*.447+Y*.126,Vector3(.152,.223,.142),FRAME)
				alloy.box(p+dir*.447+Y*.252,Vector3(.159,.066,.148),BRASS)

# Bank of three live collectors: the original arc ends and glowing tips stay
# in clear air. Each lower core sits on a stack of flared ceramic shed skirts.
func collectors() -> void:
	var yard := Vector3(18.14,0,-1.73)
	sign_feet(yard+Vector3(0,1.23,2.81),3.77,0)
	var base := yard+Z*1.912
	alloy.box(base+Y*.077-X*.35,Vector3(8.42,.153,1.173),FRAME)
	alloy.box(base+Y*.184-X*.35+Z*.486,Vector3(8.39,.092,.087),BRASS)
	for i in 3:
		var tall := i==1
		var point := yard+Vector3((i-1)*2.1,0,.47 if tall else -.32)
		var h := 5.39 if tall else 3.61
		var n := 12 if hi else (8 if mid else 6)
		alloy.turn(point,Y,[Vector2(.94,.01),Vector2(.932,.24),Vector2(.826,.31),Vector2(.787,.374),Vector2(.763,.535),Vector2(.487,.592),Vector2(.353,.744),Vector2(.212,h*.88)],[COAL,BRASS,IRON,FRAME,BRASS,OXIDE,FRAME],n)
		for j in 4:
			var u := .252+.163*j
			var radius := .494-.053*j
			var p := point+Y*h*u
			alloy.turn(p,Y,[Vector2(radius*.58,-.143),Vector2(radius*.93,-.079),Vector2(radius,.005),Vector2(radius*1.052,.07),Vector2(radius*.89,.179),Vector2(radius*.57,.208)],[COAL,BRASS,OXIDE,PORCELAIN,IRON],n)
			if tall and hi:
				alloy.turn(p,Y,[Vector2(radius*.56,.204),Vector2(radius*.58,.242),Vector2(radius*.53,.363),Vector2(radius*.42,.414)],[BRASS,OXIDE,PORCELAIN],n)
		var end := point+Y*(.891*h)
		alloy.turn(end,Y,[Vector2(.37,-.286),Vector2(.517,-.201),Vector2(.507,-.087),Vector2(.486,.109),Vector2(.381,.201),Vector2(.178,.23)],[BRASS,COAL,OXIDE,EDGE,FRAME],n)
		for s: float in [-1.,1.]:
			var rail := point+Vector3(.699*s,.476,.285)
			var neck := end+X*.432*s+Z*.108
			alloy.beam(rail,neck,.101,.119,BRASS)
			alloy.beam(rail-X*s*.035+Z*.071,neck-X*s*.034+Z*.068,.036,.032,IRON)
			var crest := point+X*s*.63+Y*(h+.17)
			alloy.beam(neck,crest,.103,.119,FRAME)
			alloy.beam(crest,crest-X*s*.31+Y*.221,.105,.118,BRASS)
			if mid:
				alloy.box(crest-X*s*.31+Y*.217,Vector3(.12,.13,.115),EDGE)
				for k in 3:
					var v := rail.lerp(neck,.19+k*.266)
					alloy.box(v,Vector3(.184,.144,.186),FRAME)
					glass.box(v+Z*.097,Vector3(.106,.066,.026),HEAT)
		# A buried copper bond from every foot to the collector trunk.
		alloy.box(point+Vector3(0,.176,.99),Vector3(.294,.235,1.21),FRAME)
		alloy.box(point+Vector3(0,.298,.99),Vector3(.133,.026,1.194),BRASS)
		if i<2:
			var tip := yard+Vector3(i*2.1,.891*(5.39 if i==0 else 3.61),.47 if i==0 else -.32)
			wire(end+X*.362-Y*.12,tip-X*.362-Y*.12,.72,.061)
	# Original moving wheel at (-1.43,1.48,1.41) in yard coordinates.
	var wheel := yard+Vector3(-1.43,1.48,1.41)
	var axle := wheel-Z*.294
	alloy.box(axle-Z*.046,Vector3(.388,.378,.815),FRAME)
	alloy.turn(wheel,Z,[Vector2(.203,.111),Vector2(.221,.248),Vector2(.17,.306),Vector2(.024,.307)],[BRASS,EDGE,OXIDE],10)
	for s: float in [-1.,1.]:
		alloy.beam(axle+X*.51*s-Y*1.412,axle,.182,.171,IRON)
		alloy.beam(axle+X*.44*s-Y*1.184+Z*.81,axle+X*.332*s-Y*.89,.113,.11,BRASS)
	if mid:
		alloy.ring(wheel-Z*.114,Z,.646,.702,.073,FRAME,24 if hi else 12)
		for j in 4:
			var arm := X.rotated(Z,PI*j*.5+.7854)
			alloy.beam(axle,axle+arm*.682+Z*.15,.111,.134,IRON)
	for s: float in [-1.,1.]:
		var p := yard+X*(2.83*s)+Z*2.83
		alloy.box(p+Y*1.19,Vector3(.128,.62,.13),FRAME)
		lantern(p+Y*1.63,.98)
		alloy.beam(p+Y*.807,p-X*s*1.13+Y*.807,.075,.075,BRASS)
		alloy.beam(p+Y*.318,p-X*s*.728+Y*.81,.067,.067,FRAME)

func tension() -> void:
	var d := Vector3(10.43,0,3.01)
	var x := X.rotated(Y,.092)
	var z := Z.rotated(Y,.092)
	sign_feet(d+Y*1.031+z*1.42,3.,0.,.092)
	for i in 2:
		var a := d+x*(-.86+i*1.7)
		var hub := a+Y*.74+z*.49
		for s: float in [-1.,1.]:
			alloy.beam(hub,a+x*s*.568+Y*.16+z*.579,.095,.135,FRAME,z)
		alloy.turn(hub,z,[Vector2(.201,-.033),Vector2(.191,.116),Vector2(.113,.14),Vector2(.005,.14)],[FRAME,EDGE,OXIDE],8)
		if hi:
			for j in 6:
				var spoke := x*cos(TAU*j/6.)+Y*sin(TAU*j/6.)
				alloy.beam(hub+spoke*.184-z*.023,hub+spoke*.591-z*.023,.069,.056,BRASS,z)

# Western grounding organ. Its copper comb follows the stepped ridge instead
# of covering the original amethyst tips with another piece of architecture.
func colonnade() -> void:
	var c := Vector3(-17.19,0,-.61)
	sign_feet(c+Y*1.14+Z*2.04,3.92,0.)
	var old := Vector3.ZERO
	for i in 7:
		var h: float = [2.91,4.62,5.51,6.53,5.92,4.13,3.37][i]
		var p := c+Vector3((i-3)*.95,-.23,-1.94-.161*absf(i-3))
		column_for_comb(p,h,i)
		var crown := p+Y*h
		var link := crown+Y*.22+Z*.355
		if i>0:
			alloy.beam(old,link,.116,.087,BRASS)
			if mid: alloy.beam(old-Y*.173,link-Y*.173,.077,.081,FRAME)
		if i==3 or i==1 or i==5:
			alloy.box(crown+Y*.578,Vector3(.171,.84,.178),FRAME)
			alloy.turn(crown,Y,[Vector2(.146,.56),Vector2(.219,.72),Vector2(.12,.82),Vector2(.081,1.15),Vector2(.016,1.62)],[OXIDE,PORCELAIN,BRASS,EDGE],7)
			lantern(crown+Z*.295+Y*.232,.77)
		old = link
	for s: float in [-1.,1.]:
		var foot := c+X*s*2.60+Z*1.53
		alloy.box(foot+Y*1.142,Vector3(.144,.54,.153),IRON)
		lantern(foot+Y*1.614,1.163)
		alloy.beam(foot+Y*.802,foot-X*s*.783+Z*.46+Y*.815,.083,.086,BRASS)
		alloy.beam(foot+Y*.304,foot-X*s*.655+Z*.385+Y*.816,.091,.097,FRAME)
		var p := foot+Y*.741
		for j in 5:
			var q := p+Vector3(-s*.062,.442,-.47)
			alloy.beam(p,q,.117,.127,BRASS)
			alloy.box(p,Vector3(.176,.159,.165),OXIDE)
			p = q
		alloy.beam(p,p+Vector3(s*.493,-.152,-1.724),.127,.152,BRASS)
	# Solidly mounted discharge bar and inlaid earth symbol below the name.
	var face := c+Y*.471+Z*2.04
	alloy.box(face,Vector3(1.02,.743,.166),FRAME)
	for j in 3:
		alloy.box(face+Z*.092+Y*(.027-.109*j),Vector3(.536-.151*j,.054,.03),EDGE)
	alloy.box(face+Z*.092+Y*.163,Vector3(.056,.241,.03),EDGE)

func column_for_comb(p: Vector3, h: float, index: int) -> void:
	# Hand-split six-sided caps clamped by cast shoes, each with a feed strip.
	var r := .67+.096*cos(index*.86)
	alloy.turn(p,Y,[Vector2(r*1.18,0),Vector2(r*.98,h*.53),Vector2(r*.95,h*.55),Vector2(r*.85,h-.41),Vector2(r*.97,h-.328),Vector2(r*.959,h-.149),Vector2(.39,h+.033),Vector2(.33,h+.202),Vector2(.01,h+.226)],[STRATA[(index+1)%5],COAL,STRATA[index%5],FRAME,BRASS,OXIDE,IRON,FRAME],6)
	var crown := p+Y*h
	alloy.beam(crown+Z*.32+Y*.235,crown+Z*r*.846-Y*.22,.111,.122,BRASS,X)
	alloy.beam(crown+Z*r*.84-Y*.211,p+Z*r*1.027+Y*.516,.095,.119,BRASS)
	if mid:
		for j in 3:
			var pt := crown+Z*r*(.88+.037*j)-Y*(.74+.586*j)
			alloy.box(pt,Vector3(.289,.161,.161),FRAME)
			glass.box(pt+Z*.091,Vector3(.139,.063,.029),HEAT)

func dispatch_house() -> void:
	var x := X.rotated(Y,-.16)
	var f := Z.rotated(Y,-.16)
	var o := Vector3(-8.57,0,-1.67)-x*.69-f*1.96
	# Cover the open gable above the existing windows. Fold the ridge cap over
	# the two slopes and carry the downpipes all the way to the foundation.
	for side: float in [-1.,1.]:
		var sill := o+f*(1.858*side)
		var upper := sill+Y*3.153
		alloy.beam(sill+Y*2.675-x*1.894,sill+Y*2.675+x*1.894,.263,.102,FRAME,f)
		alloy.beam(sill+Y*2.903-x*1.136,sill+Y*2.903+x*1.136,.247,.101,FRAME,f)
		alloy.beam(sill+Y*3.07-x*.51,sill+Y*3.07+x*.51,.155,.101,FRAME,f)
		for s: float in [-1.,1.]:
			var edge := upper+x*2.574*s-Y*.716
			alloy.beam(upper+f*.132*side,edge+f*.132*side,.138,.155,BRASS,f)
			alloy.beam(sill+x*2.139*s+Y*1.954,edge,.122,.128,OXIDE,f)
		if mid:
			for i in 3:
				var p := upper-Y*(.11+i*.079)+f*(side*.077)
				var w := .163+.113*i
				alloy.beam(p-x*w,p+x*w,.047,.061,IRON,f)
	alloy.beam(o+Y*3.233-f*2.037,o+Y*3.233+f*2.037,.148,.272,OXIDE,x)
	for s: float in [-1.,1.]:
		var wall := o+x*s*2.264
		var drain := wall+f*1.556
		alloy.beam(wall+Y*2.49+x*s*.244-f*2.032,wall+Y*2.49+x*s*.244+f*2.032,.121,.155,BRASS,x)
		alloy.beam(drain+Y*2.49+x*s*.228,drain+Y*2.212,.135,.125,OXIDE,f)
		alloy.beam(drain+Y*2.212,drain+Y*.165,.123,.119,OXIDE,f)
		for j in 3:
			var p := drain+Y*(.37+j*.847)
			alloy.box(p,Vector3(.171,.09,.171),BRASS)
		for y in [.361,2.194]:
			alloy.beam(wall+Y*y-f*1.721,wall+Y*y+f*1.69,.107,.099,IRON,x)
		if mid:
			for i in 4:
				var p := wall+f*(-1.23+i*.717)
				alloy.beam(p+Y*.393,p+Y*2.196,.06,.098,FRAME,x)
				alloy.beam(p+Y*1.78,p+Y*2.412+x*s*.196,.131,.14,BRASS,x)
			var vent := wall+Y*1.36+x*s*.087-f*.19
			alloy.beam(vent-f*.912,vent+f*.912,1.02,.111,COAL,x)
			for i in 6:
				var p := vent+Y*(-.385+.158*i)+x*s*.087
				alloy.beam(p-f*.839,p+f*.839,.091,.119,OXIDE if i==0 else IRON,x)
		var door := o+f*2.019+x*s*.776
		alloy.beam(door+Y*.246,door+Y*2.237,.084,.093,BRASS,f)
		if mid: lantern(door+f*.17+Y*1.746,.745)
	var pole := o+f*.42
	alloy.box(pole+Y*3.309,Vector3(.374,.225,.371),COAL)
	alloy.box(pole+Y*3.843,Vector3(.143,1.07,.145),OXIDE)
	alloy.box(pole+Y*4.273,Vector3(.914,.127,.164),BRASS)
	for s: float in [-1.,1.]:
		var ins := pole+X*s*.356+Y*4.345
		alloy.turn(ins,Y,[Vector2(.095,0),Vector2(.163,.088),Vector2(.068,.159),Vector2(.123,.243),Vector2(.045,.296),Vector2(.038,.384)],[OXIDE,PORCELAIN,OXIDE,PORCELAIN,BRASS],7)
	wire(pole+Vector3(-.356,4.698,0),Vector3(-17.19,7.025,-2.55),1.08)
	wire(pole+Vector3(.356,4.698,0),Vector3(-3.09,4.417,-3.34),.707)

# Two distant switch towers carry the original substation feeders up to the
# peaks. Both footprints are outside the game's rock collision, not beyond
# an arbitrary rectangular map. Avoid crossing above the central turbine.
func line_towers() -> void:
	for s: float in [-1.,1.]:
		var origin := Vector3(-12.15,-.51,-31.55) if s<0. else Vector3(15.27,-.51,-10.65)
		var h := 13.53 if s<0. else 10.83
		var crown := origin+Y*h
		for t: float in [-1.,1.]:
			var a := origin+X*1.624*t+Z*.21
			var b := crown+X*.355*t
			alloy.beam(a,b,.334,.36,FRAME)
			alloy.beam(a-Z*1.77,b,.248,.232,IRON)
			for i in 4:
				var start := a.lerp(b,(i+1.)*.184)
				var end := (origin-X*1.624*t+Z*.21).lerp(crown-X*.355*t,(i+2.)*.184)
				alloy.beam(start,end,.131,.112,IRON if i%2 else BRASS)
			var v := crown+X*2.148*t
			alloy.beam(crown-Y*1.246,v,.192,.204,FRAME)
			alloy.box(v-Y*.387,Vector3(.192,.861,.182),IRON)
			for j in 3:
				alloy.box(v-Y*(.264+j*.186),Vector3(.452,.107,.382),PORCELAIN)
			glass.box(v-Y*.887,Vector3(.263,.176,.244),HEAT)
		alloy.box(crown,Vector3(4.79,.215,.49),BRASS)
		alloy.box(crown+Y*.399,Vector3(.246,.817,.216),FRAME)
		glass.box(crown+Y*.857,Vector3(.28,.211,.261),HEAT)
		var station := Vector3(s*4.85,6.324,-19.58)
		wire(station,crown-X*2.148*s-Y*.884,1.369,.063)
		var end := Vector3(-17.19,7.025,-2.55) if s<0. else Vector3(18.14,4.73,-1.26)
		wire(crown+X*2.148*s-Y*.884,end,2.313 if s<0. else 1.06,.062)
	# Collar the original floating side cutouts in bronze sockets and carry
	# their hidden ground path past the two isolated sections of feeder pipe.
	for s: float in [-1.,1.]:
		var p := Vector3(6.28*s,0,-19.42)
		alloy.turn(p,Y,[Vector2(.542,.008),Vector2(.419,.161),Vector2(.307,.228),Vector2(.287,.518),Vector2(.401,.55),Vector2(.322,.657),Vector2(.191,.672)],[FRAME,EDGE,OXIDE,FRAME,BRASS,IRON],8)
		alloy.beam(p+Y*.383,Vector3(s*6.45,.37,-21.03),.184,.172,BRASS,X)
		var cap := Vector3(8.69*s,1.53,-20.87)
		alloy.box(cap,Vector3(.378,.189,.375),BRASS)
		alloy.beam(cap,cap+Y*.451,.222,.216,OXIDE)
		lantern(cap+Y*.636,1.32)
	sign_feet(Vector3(12.88,1.09,-22.72),3.4,0.)
