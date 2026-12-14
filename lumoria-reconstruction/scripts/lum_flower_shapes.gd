extends RefCounted

## Hand-shaped, vertex-painted pieces for the lantern flowers and the glasshouse.
## Each object below is one surface. Siblings (petals, wings) are instanced.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BRONZE := Color("bd8741")
const GOLD := Color("ffd783")
const BARK := Color("705035")
const INK := Color("1e3733")
const IVORY := Color("fff3bc")
const STEM := Color("347445")
const JADE := Color("287466")
const MOSS := Color("82af4c")

var v := PackedVector3Array()
var ns := PackedVector3Array()
var colors := PackedColorArray()
var ix := PackedInt32Array()

func _point(p: Vector3,n: Vector3,c: Color) -> void:
	v.append(p)
	ns.append(n)
	colors.append(c)

func triangle(a: Vector3,b: Vector3,c: Vector3,tone: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	var i := v.size()
	_point(a,n,tone)
	_point(b,n,tone)
	_point(c,n,tone)
	ix.append(i)
	ix.append(i+2)
	ix.append(i+1)

func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,top: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	var i := v.size()
	_point(a,n,tone)
	_point(b,n,tone)
	_point(c,n,top)
	_point(d,n,top)
	ix.append(i)
	ix.append(i+2)
	ix.append(i+1)
	ix.append(i)
	ix.append(i+3)
	ix.append(i+2)

func finish() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = ns
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

static func radial(t: float) -> Vector3:
	return Vector3(sin(t),0,cos(t))

func tube(a: Vector3,b: Vector3,wa: float,wb: float,color: Color,sides: int = 6) -> void:
	var dir := (b-a).normalized()
	var bent := dir.cross(X if absf(dir.x) < .96 else Z).normalized()
	var binormal := dir.cross(bent)
	var p := bent
	for k in sides:
		var t := TAU*float(k+1)/sides
		var m := bent*cos(t)+binormal*sin(t)
		var c := color.lightened(.07) if k%4==0 else color
		face(a+p*wa,a+m*wa,b+m*wb,b+p*wb,c.darkened(.13),c)
		p = m

func dot(p: Vector3,s: float,tone: Color) -> void:
	for i in 4:
		var a := radial(i*PI*.5)*s
		var b := radial((i+1)*PI*.5)*s
		triangle(p+a,p+b,p+U*s,tone)
		triangle(p+a,p-U*s,p+b,tone.darkened(.09))

func blade(p: Vector3,d: Vector3,len: float,up: float,width: float,tone: Color) -> void:
	var side := U.cross(d)
	var neck := p+d*len*.31+U*(up*.51+len*.17)
	var bow := p+d*len*.66+U*(up*.88+len*.21)
	var tip := p+d*len+U*up
	for f: float in [-1.,1.]:
		var a := neck+side*width*f*.84-U*width*.19
		var b := bow+side*width*f-U*width*.32
		var c := tone if f<0 else tone.lightened(.12)
		triangle(p,a,neck,c.darkened(.13))
		face(neck,a,b,bow,c.darkened(.04),c)
		triangle(bow,b,tip,c.lightened(.08))
		triangle(neck+U*.002,bow+U*.002,bow+side*.008*f+U*.002,GOLD.lerp(tone,.52))

static func stalk(kind: int,tone: Color) -> ArrayMesh:
	var art = new()
	# Knotted storage roots, broad leaves, gently double-curved flower stem.
	var n := Vector3(-.064,.34,.044)
	var m := Vector3(.016,.68,-.016)
	var base := U*.822
	art.tube(-U*.095,n,.108,.073,STEM,9)
	art.tube(n,m,.071,.044,JADE,8)
	art.tube(m,base,.051,.103,MOSS,8)
	for k in 9:
		var d := radial(k*2.39+kind*.27)
		var c: Color = [MOSS,JADE,STEM][k%3]
		var knuckle := d*.18+U*(.036+.012*sin(k))
		art.tube(U*.128,knuckle,.061,.041,Color("755f3e"),5)
		art.tube(knuckle,d*.416-U*.064,.042,.011,BARK,5)
		art.blade(d*.047+U*.066,d,.41+.087*cos(float(k)*4.),.089+.085*sin(k*2.2),.092,c)
		art.blade(n+U*(k*.026-.069),d,.318+.101*cos(k*.73),.15+.09*sin(k*2.3),.104+.015*cos(k*1.1),c.lerp(tone,.18))
		art.blade(U*.731,d,.286,.041,.067,JADE.lerp(tone,.35))
		if k%3==0:
			var bud := d*.253+U*(.412+.098*sin(k))
			art.tube(U*.186,bud,.014,.009,STEM,5)
			art.dot(bud,.032,tone)
			art.dot(bud+U*.025,.016,IVORY)
	# Fluted nectary with old gold bands.
	art.tube(U*.717,U*.766,.069,.094,BRONZE,10)
	art.tube(U*.764,U*.782,.095,.104,GOLD,10)
	art.tube(U*.78,U*.855,.106,.141,JADE.lerp(tone,.32),10)
	art.tube(base+U*.031,base+U*.047,.141,.129,BRONZE,10)
	return art.finish()

# Each petal is a separate hinge. Local +Z points from the pedicel to the tip.
static func petal(kind: int,tone: Color) -> ArrayMesh:
	var art = new()
	var widths: Array = [[.022,.104,.127,.072,.012],[.018,.081,.133,.123,.048],[.016,.071,.137,.144,.084]][kind]
	var lengths: Array = [.46,.426,.387]
	var deep := tone.lerp([Color("065b88"),Color("146342"),Color("b6402c")][kind],.82)
	var rim := tone.lerp(IVORY,.67)
	var mid := Vector3.ZERO
	var head := Vector3.ZERO
	for side: float in [-1.,1.]:
		var edge := X*.022*side
		var inside := X*.008*side
		for i in 4:
			var t := (i+1)*.25
			var w := float(widths[i+1])
			var p := Z*(float(lengths[kind])*t)+U*(.071*sin(PI*t)-.038*t*t)+X*(.037*sin(PI*t)*kind*.36)
			var out := p+X*side*w+U*(w*.33+.032*t*t)+Z*(.035*t*t if kind==1 else -.012*t)
			var band := out.lerp(p,.13)
			var ridge := p+U*.010
			var a := deep.lerp(tone,t-.25)
			var b := deep.lerp(tone,t)
			art.face(head,inside,band,ridge,a,b)
			art.face(inside,edge,out,band,a.lerp(rim,.44),b.lerp(rim,.63))
			art.face(mid,head,ridge,p,a.lerp(rim,.52),b.lerp(rim,.7))
			if i in [1,2]:
				art.triangle(head.lerp(inside,.13)+U*.004,ridge.lerp(band,.73)+U*.004,ridge.lerp(band,.61)+U*.004,rim)
			edge = out
			inside = band
			head = ridge
			mid = p
		head = Vector3.ZERO
		mid = Vector3.ZERO
	return art.finish()

# Pearlescent heart catches the existing contract's per-site pulse material.
static func seed_lamp() -> ArrayMesh:
	var art = new()
	var profile := [Vector2(.034,-.121),Vector2(.111,-.051),Vector2(.128,.041),Vector2(.074,.141),Vector2(.023,.177)]
	for i in 9:
		var l := TAU*i/9.
		var r := TAU*(i+1)/9.
		for j in 4:
			var a: Vector2 = profile[j]
			var b: Vector2 = profile[j+1]
			var m := radial(l+j*.21)*a.x+U*a.y
			var n := radial(r+j*.21)*a.x+U*a.y
			var o := radial(l+(j+1)*.21)*b.x+U*b.y
			var p := radial(r+(j+1)*.21)*b.x+U*b.y
			art.face(m,n,p,o,Color("c0cab2"),Color.WHITE)
		art.triangle(radial(l+.84)*.023+U*.177,radial(r+.84)*.023+U*.177,U*.204,Color.WHITE)
		var bud := radial(l)*.16+U*(.093+.017*cos(i*4.))
		art.tube(radial(l)*.09-U*.085,bud,.006,.003,IVORY,4)
		art.dot(bud,.019,Color.WHITE)
	return art.finish()

func _slab(p: Vector3,x: Vector3,y: Vector3,z: Vector3,c: Color) -> void:
	face(p-x-y-z,p-x-y+z,p+x-y+z,p+x-y-z,c,c)
	face(p-x+y-z,p+x+y-z,p+x+y+z,p-x+y+z,c,c)
	for f: float in [-1.,1.]:
		face(p+x*f-y-z,p+x*f-y+z,p+x*f+y+z,p+x*f+y-z,c.darkened(.18),c)
		face(p-x-y+z*f,p+x-y+z*f,p+x+y+z*f,p-x+y+z*f,c.darkened(.17),c)

static func herbarium() -> ArrayMesh:
	var art = new()
	var base := U*.948
	for k in 8:
		var d := radial(k*TAU/8.)
		art.blade(d*.037+U*.057,d,.46,.085+.078*sin(k*1.81),.093,JADE if k%2 else MOSS)
		if k%2:
			var toe := d*.358-U*.063
			art.tube(toe,d*.132+U*.624,.055,.046,BARK)
			art.tube(d*.132+U*.615,d*.281+U*.852,.042,.049,Color("98653b"))
			art.tube(d*.155+U*.555,d*.14+U*.612,.056,.055,BRONZE)
	for i in 3:
		art.tube(U*(.218+i*.183),U*(.25+i*.183),.211-i*.022,.204-i*.022,JADE,9)
	art.tube(-U*.031,U*.844,.116,.084,BARK,9)
	art.tube(U*.813,U*.86,.12,.19,BRONZE,9)
	var board := Basis(X,.296)
	var z := board.z
	var up := board.y
	art._slab(base-up*.043,X*.415,up*.036,z*.283,BARK)
	art._slab(base-up*.042+z*.271,X*.412,up*.044,z*.018,BRONZE)
	# Twin curved page blocks with a stitched central spine and leaf sketches.
	for side: float in [-1.,1.]:
		var d := X*side-up*.092
		var normal := up+X*side*.092
		var center := base+d*.184+up*.036
		art._slab(center,d*.19,normal*.032,z*.25,Color("31574a"))
		art._slab(center+normal*.037,d*.177,normal*.026,z*.236,Color("d4b37b"))
		var page := center+normal*.069
		art._slab(page,d*.177,normal*.006,z*.235,Color("f9dfac"))
		for i in 3:
			var line := page+normal*.007+z*(-.189+i*.021)
			art._slab(line,d*(.122 if i!=2 else .081),normal*.001,z*.003,BARK)
		var origin := page+z*.149+normal*.009
		var tip := origin-z*.235+d*.051
		art.tube(origin,tip,.004,.002,JADE,4)
		for j in 5:
			var stem := origin.lerp(tip,j*.169)
			var leaf := stem+d*.085*(-1 if j%2 else 1)-z*.044
			var b := leaf.lerp(stem,.42)
			var c := JADE if j%2 else MOSS
			art.face(stem,b-z*.022,leaf,b+z*.014,c,c.lightened(.14))
		art._slab(page+z*.211+normal*.009,d*.143,normal*.002,z*.003,BRONZE)
	art.tube(base+z*.247+up*.112,base-z*.247+up*.112,.009,.009,BRONZE)
	return art.finish()

# A moth wing painted as a pair of overlapping lobes. The dark edge provides
# contrast against glass as well as vegetation. Used in mirrored pairs.
static func wing() -> ArrayMesh:
	var art = new()
	var edge := [Vector2(.004,.016),Vector2(.047,.075),Vector2(.131,.106),Vector2(.17,.089),Vector2(.142,.029),Vector2(.112,.003),Vector2(.129,-.042),Vector2(.085,-.067),Vector2(.056,-.109),Vector2(.036,-.052),Vector2(.005,-.023)]
	var pupil := Vector3(.068,.008,0)
	for i in edge.size()-1:
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[i+1]
		var l := Vector3(a.x,a.y,0)
		var r := Vector3(b.x,b.y,0)
		var deep := Color("fff5bf") if i%3==0 else Color("feae5b")
		var n := l.lerp(pupil,.165)
		var m := r.lerp(pupil,.165)
		art.face(l,r,m,n,INK,Color("661c35"))
		art.triangle(n,m,pupil,deep)
		art.triangle(n,m.lerp(n,.88),pupil+Z*.001,Color("b54234"))
	for p in [Vector3(.108,.05,.002),Vector3(.073,-.032,.002)]:
		for i in 7:
			var a := Vector2.from_angle(TAU*i/7.)
			var b := Vector2.from_angle(TAU*(i+1)/7.)
			var l := Vector3(a.x,a.y,0)
			var r := Vector3(b.x,b.y,0)
			art.face(p+l*.02,p+r*.02,p+r*.012,p+l*.012,INK,INK)
			art.triangle(p+l*.012,p+r*.012,p,IVORY)
	art.tube(-U*.063,U*.034,.005,.012,INK,5)
	art.tube(U*.03,X*.031+U*.077,.002,.001,INK,3)
	art.dot(U*.036,.013,Color("ffefb0"))
	return art.finish()

# Jewel-veined leaves planted inside the three existing raised planters. The
# central eye of each leaf is where the player observes a moth, not a collider.
static func atlas_leaf(kind: int,tone: Color) -> ArrayMesh:
	var art = new()
	var stem := -U*.861-Z*.168
	var neck := -U*.28
	art.tube(stem,neck,.032,.019,JADE)
	for k in 4:
		var d := radial(k*2.17)
		art.blade(stem.lerp(neck,.31+.121*k),d,.27,.15,.082,MOSS if k%2 else JADE)
	var widths: Array = [[.016,.21,.289,.231,.109,.006],[.013,.219,.31,.267,.202,.006],[.016,.148,.315,.291,.156,.006]][kind]
	var dark := tone.lerp(INK,.66)
	for side: float in [-1.,1.]:
		var mid := neck
		var outer := mid+X*.016*side
		for j in 5:
			var t := (j+1)*.2
			var top := neck+U*.682*t+X*(.06*t*t)+Z*(.068*sin(t*PI))
			var tip := top+X*float(widths[j+1])*side-Z*.055-U*(.055*sin(PI*t))
			var m := outer.lerp(mid,.084)
			var n := tip.lerp(top,.084)
			art.face(mid,m,n,top,dark,tone.lerp(dark,.25 if (j+kind)%2 else .54))
			art.face(m,outer,tip,n,JADE.lerp(tone,.24),MOSS.lerp(tone,.62))
			art.triangle(mid+Z*.003,n+Z*.003,n.lerp(top,.102)+Z*.003,GOLD)
			art.tube(outer,tip,.005,.005,BRONZE,4)
			if side>0: art.tube(mid,top,.009,.007,GOLD,5)
			if j in [1,2,3]:
				var jewel := mid.lerp(n,.64)+Z*.012
				art.dot(jewel,.024,IVORY)
				art.dot(jewel+Z*.018,.014,INK)
			mid = top
			outer = tip
	return art.finish()
