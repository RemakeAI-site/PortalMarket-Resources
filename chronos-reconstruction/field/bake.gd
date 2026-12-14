extends SceneTree
# Original mechanical apparatus. Offline casting tools only; gameplay loads
# ready geometry and two index sets. No engine prims or CSG live in the scene.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const O := Vector3.ZERO
const S := [-1.,1.]
const BRASS := Color("cb8748")
const COP := Color("995734")
const STEEL := Color("475661")
const LIGHT := Color("a6c1c6")
const DARK := Color("252537")
const BLACK := Color("10192a")
const JADE := Color("246a68")
const TEAL := Color("164445")
const GOLD := Color("f6c371")
const ICE := Color("83dedc")
const ORANGE := Color("ffae46")
const RED := Color("86322f")
const PAPER := Color("f8e6bf")
const LINEN := Color("cdb99a")
const INK := Color("423035")
const OAK := Color("79422f")
const OIL := Color("48262a")
const SLAB := Color("847566")
const ROCK := Color("504952")
const PLUM := Color("664166")
const STONE := 0.
const METAL := 1.
const GLOW := 2.
const GEM := 3.
const ENAMEL := 4.
const BOOK := 5.
const WOOD := 6.
const AGE := 7.
const TARGET := 8.
const FACE := Vector3(0,1.204,.032)
const EPOCH := Vector3(0,1.301,-.013)
var verts := PackedVector3Array()
var ns := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var ix := PackedInt32Array()
var low := PackedInt32Array()
var fine := false
var store := {}
var rig := Transform3D.IDENTITY

func _initialize():
	for i in 4: cradle(i)
	desk()
	calibrator()
	bench()
	tools()
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_buffer("CW27".to_ascii_buffer())
	var totals:=0
	var raw:=var_to_bytes(store)
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	for k in store:
		var ar:Array=store[k]
		totals+=ar[4].size()/3
		print(k, "  ",ar[4].size()/3," / ",ar[5].size()/3)
	print("CW27: %s exports · %d triangles · %d unpacked · %d deflated" % [store.size(),totals,raw.size(),f.get_position()])
	f.close()
	quit()

func save(key:String):
	assert(not store.has(key))
	store[key]=[verts,ns,colors,uv,ix,low]
	verts=PackedVector3Array()
	ns=PackedVector3Array()
	colors=PackedColorArray()
	uv=PackedVector2Array()
	ix=PackedInt32Array()
	low=PackedInt32Array()
	fine=false
	rig=Transform3D.IDENTITY

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,kind:=METAL,light:=0.):
	var no:Vector3=rig.basis*((b-a).cross(c-a)).normalized()
	if no.length_squared()<.2: return
	var j:=verts.size()
	var quad:=d!=c
	var aa:=a
	for k in (4 if quad else 3):
		verts.append(rig*aa)
		ns.append(no)
		colors.append(col)
		uv.append(Vector2(kind,light))
		aa=b if k==0 else c if k==1 else d
	var rows:PackedInt32Array=[j,j+2,j+1,j,j+3,j+2] if quad else [j,j+2,j+1]
	ix.append_array(rows)
	if not fine: low.append_array(rows)

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,kind:=METAL,light:=0.):
	face(a,b,c,c,col,kind,light)

func box(p:Vector3,d:Vector3,col:Color,tag:=METAL,glow:=0.,basis:=Basis.IDENTITY):
	var v:=basis.x*d.x*.5
	var w:=basis.y*d.y*.5
	var z:=basis.z*d.z*.5
	var a:=p-v-w+z
	var b:=p+v-w+z
	var c:=p+v-w-z
	var e:=p-v-w-z
	var up:=w*2.
	face(a,b,b+up,a+up,col,tag,glow)
	face(b,c,c+up,b+up,col.darkened(.04),tag,glow)
	face(c,e,e+up,c+up,col,tag,glow)
	face(e,a,a+up,e+up,col.darkened(.06),tag,glow)
	face(a+up,b+up,c+up,e+up,col.lightened(.055),tag,glow)
	face(e,c,b,a,col.darkened(.22),tag,glow)

func beam(a:Vector3,b:Vector3,w:float,t:float,col:Color,tag:=METAL,glow:=0.):
	var y:=(b-a).normalized()
	var x:=y.cross(Z if absf(y.z)<.92 else -U).normalized()
	box((a+b)*.5,Vector3(w,(b-a).length(),t),col,tag,glow,Basis(x,y,x.cross(y)))

func lathe(p:Vector3,axis:Vector3,rows:Array,n:=12,phase:=0.,cap:=true):
	var y:=axis.normalized()
	var x:=y.cross(Z if absf(y.z)<.99 else -U).normalized()
	var z:=x.cross(y)
	var prev:PackedVector3Array=[]
	for j in rows.size():
		var row:Array=rows[j]
		var cen:=p+y*float(row[0])
		var col:Color=row[2]
		var tag:float=row[3] if row.size()>3 else METAL
		var glow:float=row[4] if row.size()>4 else 0.
		var pts:=PackedVector3Array()
		for i in n:
			var az:=phase+i*TAU/n
			pts.append(cen+(sin(az)*x+cos(az)*z)*float(row[1]))
		for i in n:
			var k:=(i+1)%n
			if j:
				face(prev[i],prev[k],pts[k],pts[i],col,tag,glow)
			if not cap:continue
			if j==0:tri(cen,pts[k],pts[i],col.darkened(.18),tag,glow)
			elif j==rows.size()-1:tri(cen,pts[i],pts[k],col,tag,glow)
		prev=pts

func tube(a:Vector3,b:Vector3,r:float,col:Color,n:=8,kind:=METAL,glow:=0.):
	lathe(a,b-a,[[0.,r,col,kind,glow],[a.distance_to(b),r,col,kind,glow]],n,.5*PI/n)

func unit(t:float)->Vector3:
	return Vector3(cos(t),sin(t),0.)

func band(p:Vector3,r:float,gauge:float,depth:float,col:Color,tag:=METAL,glow:=0.,n:=24,first:=0.,arc:=TAU,back:=false):
	var ri:=r-gauge
	var h:=Z*depth
	for i in n:
		var a:=unit(first+arc*i/n)
		var b:=unit(first+arc*(i+1)/n)
		face(p+a*ri,p+a*r,p+b*r,p+b*ri,col,tag,glow)
		if depth<=.0001:continue
		face(p+a*r-h,p+b*r-h,p+b*r,p+a*r,col.darkened(.21),tag,glow)
		face(p+b*ri-h,p+a*ri-h,p+a*ri,p+b*ri,col.darkened(.18),tag,glow)
		if back:face(p+a*ri-h,p+b*ri-h,p+b*r-h,p+a*r-h,col.darkened(.24),tag,glow)
		if arc<TAU-.001:
			if i==0:face(p+a*ri-h,p+a*r-h,p+a*r,p+a*ri,col.darkened(.2),tag)
			if i==n-1:face(p+b*r-h,p+b*ri-h,p+b*ri,p+b*r,col.darkened(.2),tag)

func case_at(p:Vector3,d:Vector3,b:float,col:Color,tag:=METAL):
	var a:=d.x*.5
	var z:=d.z*.5
	var y:=U*(d.y*.5)
	var rim:Array[Vector3]=[Vector3(-a+b,0,z),Vector3(a-b,0,z),Vector3(a,0,z-b),Vector3(a,0,-z+b),Vector3(a-b,0,-z),Vector3(-a+b,0,-z),Vector3(-a,0,-z+b),Vector3(-a,0,z-b)]
	for i in rim.size():
		var j:=(i+1)%rim.size()
		var v:=p+rim[i]
		var w:=p+rim[j]
		face(v-y,w-y,w+y,v+y,col.lightened(.055) if i%2 else col,tag)
		tri(v+y,w+y,p+y,col.lightened(.08),tag)
		tri(w-y,v-y,p-y,col.darkened(.29),tag)

func cog(p:Vector3,r:float,intch:int,col:Color,spokes:int,tag:=METAL):
	band(p,r,r*.18,r*.16,col,tag,.03,intch*2,0.,TAU,true)
	for j in intch:
		var t:=j*TAU/intch
		box(p+unit(t)*(1.025*r)-Z*r*.08,Vector3(.171*r,2.4*r/intch,r*.147),col,tag,.031,Basis(Z,t))
	for j in spokes:
		var t:=j*TAU/spokes
		box(p+unit(t)*r*.49-Z*r*.079,Vector3(.746*r,.09*r,r*.112),col,tag,.038,Basis(Z,t))
	lathe(p,Z,[[-r*.187,.193*r,COP],[.025*r,.182*r,col],[r*.09,r*.12,STEEL]],8)

func cradle(i:int):
	# A ruined register, a low temple or a toothed glass-lifter. Contrasting
	# silhouettes survive at distance; the inset marked wells point towards the route.
	var seat:=.261+i*.021
	var ink:Color=[JADE,RED,PLUM,TEAL][i]
	var jewel:Color=[ICE,ORANGE,Color("d8b8ff"),Color("82baf4")][i]
	var rim:int=[12,8,6,16][i]
	var angle:=PI/rim
	rig=Transform3D(Basis(U,.075*i),O)
	if i in [1,2]:
		case_at(U*.035,Vector3(.816,.122,.742),.095,ROCK,STONE)
		case_at(U*.099,Vector3(.746,.046,.712),.044,LINEN if i==1 else SLAB,STONE)
	else:
		lathe(O,U,[[-.048,.437,ROCK],[.038,.454,SLAB,STONE],[.095,.404,ROCK,STONE],[.115,.394,LINEN,STONE]],rim,angle)
	lathe(O,U,[[.104,.397,COP],[.14,.381,BRASS],[seat-.065,.342,ink,ENAMEL],[seat-.047,.368,jewel,GLOW,.39],[seat-.02,.366,COP],[seat,.343,GOLD],[seat,.315,DARK,ENAMEL]],rim,angle)
	var n:=[3,4,3,4]
	for j in n[i]:
		var t:float=j*TAU/n[i]+(PI*.25 if i%2 else 0.)
		var b:=Basis(U,t)
		var v:=b.z
		var point:=v*.355
		var h:=seat-.083
		box(point+U*(.101+.5*h),Vector3(.117,h,.077),COP if i%2 else STEEL,METAL,.0,b)
		box(point+U*(seat+.013),Vector3(.099,.055,.084),GOLD,METAL,.016,b)
		fine=true
		var screw:=point+U*(seat+.009)
		tube(screw+v*.035,screw+v*.058,.023,ink,6)
		var dot:=point+U*(seat-.063)+v*.043
		box(dot,Vector3(.032,.049,.015),jewel,GLOW,.57,b)
		fine=false
	fine=true
	for j in (20 if i%2==0 else 16):
		var t:=j*TAU/(20 if i%2==0 else 16)
		var b:=Basis(U,t)
		if i==3 or i==0:box(b.z*.295+U*(seat+.005),Vector3(.018,.009,.057 if j%4 else .099),LINEN if j%4 else GOLD,METAL,.053,b)
		if i==1:box(b.z*.38+U*.145,Vector3(.06,.029,.068),BRASS,METAL,0.,b)
		if i==2 and j%2==1:
			var p:=b.z*.388+U*.148
			beam(p,p-U*.084+b.z*.123,.067,.042,STEEL)
	fine=false
	if i==2:
		for side:float in S:
			var p:=Vector3(.344*side,.147,-.16)
			var q:=p+Vector3(.055*side,.241,-.056)
			beam(p,q,.055,.065,BRASS)
			tube(q-U*.015,q+U*.032,.035,jewel,6,GLOW,.34)
	save("Cradle"+str(i))

func desk():
	# Folded observatory ledger with red ribbon, route ink, sundial diagram.
	lathe(O,U,[[-.015,.399,ROCK],[.073,.407,SLAB,STONE],[.131,.349,LINEN,STONE],[.146,.328,BRASS],[.177,.252,DARK],[.225,.201,JADE,ENAMEL],[.667,.142,TEAL,ENAMEL],[.692,.207,BRASS],[.74,.256,STEEL]],10)
	for s:float in S:
		var bottom:=Vector3(s*.207,.17,.086)
		var top:=Vector3(s*.291,.761,.096)
		beam(bottom,top,.062,.047,BRASS)
		beam(top,top+U*.061,.103,.08,GOLD)
		fine=true
		beam(top,Vector3(.14*s,.489,.129),.021,.028,LINEN)
		fine=false
	rig=Transform3D(Basis(X,.43),U*.855)
	case_at(O,Vector3(1.02,.108,.709),.047,OIL,WOOD)
	case_at(U*.048,Vector3(1.04,.022,.714),.058,BRASS)
	case_at(U*.064,Vector3(.985,.019,.693),.043,JADE,ENAMEL)
	box(Vector3(0,.098,.308),Vector3(.908,.041,.045),COP)
	for side:float in S:
		rig=Transform3D(Basis(X,.43),U*.855)*Transform3D(Basis(Z,side*.084),U*.072)
		var paper:=Vector3(.207*side,.067,.002)
		box(paper-U*.052,Vector3(.433,.027,.536),RED,BOOK)
		box(paper-U*.024,Vector3(.41,.049,.512),LINEN,BOOK)
		box(paper,Vector3(.399,.008,.503),PAPER,BOOK,.038)
		fine=true
		for i in 3:
			box(paper+X*(side*.203)-U*(.013+.011*i),Vector3(.007,.003,.471),BRASS,BOOK)
		for j in 11:
			if (side<0. and j>=6) or side>0.:
				var x:=.057*cos(j*2.35)
				var off:=Vector3(-.03+.41*x,.005,-.137+j*.032)
				box(paper+off,Vector3(.264+x,.003,.009),INK if j else RED,BOOK)
		box(paper+Vector3(0,.006,-.19),Vector3(.321,.003,.017),RED,BOOK)
		if side<0.:
			for j in 12:
				var b:=Basis(U,TAU*j/12)
				box(paper-Z*.044+b.z*.075+U*.009,Vector3(.013,.005,.109 if j%3==0 else .058),TEAL if j%3 else COP,BOOK,0.,b)
			tube(paper-Z*.044,paper-Z*.044+U*.017,.028,RED,8)
		fine=false
		if side>0.:
			box(paper+Vector3(.132,.009,.11),Vector3(.037,.005,.392),RED,BOOK)
			box(paper+Vector3(.132,-.016,.303),Vector3(.037,.073,.017),RED,BOOK)
			tube(paper+Vector3(.132,.009,.16),paper+Vector3(.132,.021,.16),.042,BRASS,12)
	save("Ledger")
func calibrator():
	# One reversible meridian carriage, seated on granite in three sections.
	# Two original contract paints will illuminate the jewel in the crown.
	lathe(O,U,[[-.024,.46,ROCK],[.056,.467,ROCK,STONE],[.113,.428,SLAB,STONE],[.148,.429,LINEN,STONE],[.15,.366,SLAB,STONE],[.175,.372,COP],[.21,.321,GOLD],[.246,.303,DARK],[.525,.265,TEAL,ENAMEL],[.559,.339,JADE,ENAMEL],[.582,.342,BRASS]],12,PI/12.)
	for i in 12:
		var b:=Basis(U,i*TAU/12.)
		var p:=b.z*.299+U*.367
		beam(p-U*.178+b.z*.015,p+U*.157-b.z*.026,.041,.046,BRASS if i%3==0 else STEEL)
	case_at(U*.588,Vector3(.986,.072,.67),.097,OAK,WOOD)
	case_at(U*.628,Vector3(1.,.04,.68),.086,BRASS)
	case_at(U*.655,Vector3(.904,.031,.574),.074,TEAL,ENAMEL)
	for s:float in S:
		var p:=Vector3(.418*s,.623,-.012)
		lathe(p,U,[[.016,.098,STEEL],[.066,.099,BRASS],[.118,.076,GOLD],[.404,.058,JADE,ENAMEL],[.431,.085,COP],[.471,.082,GOLD],[.613,.069,STEEL],[.682,.085,BRASS],[.707,.072,GOLD],[.741,.044,COP],[.789,.019,GOLD]],8,PI/8.)
		beam(p+Vector3(.0,.121,-.113),FACE+Vector3(s*.121,.018,-.192),.071,.054,COP)
		tube(p+Vector3(0,.554,-.108),p+Vector3(0,.554,.123),.076,BRASS,8)
		var pin:=p+Vector3(0,.555,.108)
		lathe(pin,Z,[[.0,.049,STEEL],[.027,.049,JADE,ENAMEL],[.032,.024,GOLD]],8)
		fine=true
		for i in 4:
			var spot:=p+Vector3(s*.052,.027,.173-.102*i)
			tube(spot-U*.007,spot+U*.005,.015,STEEL,6)
		fine=false
	lathe(FACE,Z,[[-.24,.248,STEEL],[-.194,.362,TEAL,ENAMEL],[-.163,.401,COP],[-.141,.406,BRASS],[.076,.401,DARK,ENAMEL],[.088,.413,BRASS],[.112,.417,GOLD],[.133,.399,BRASS],[.139,.374,GOLD],[.14,.36,BLACK,ENAMEL]],44)
	band(FACE+Z*.143,.34,.06,.0,LINEN,BOOK,.11,44)
	band(FACE+Z*.145,.276,.009,.0,GOLD,METAL,.09,36)
	band(FACE+Z*.145,.221,.005,.0,JADE,ENAMEL,.42,32)
	band(FACE+Z*.146,.198,.007,.0,BRASS,METAL,.075,32)
	for i in 44:
		var t:=TAU*i/44.
		var r:=.307
		var b:=Basis(Z,t)
		var pos:=FACE+b.y*r+Z*.149
		var strong:=i%2==0
		fine=not strong
		box(pos,Vector3(.013 if strong else .008,.05 if strong else .025,.008),BLACK if strong else COP,ENAMEL,.0,b)
		if i%11==0:
			box(FACE+b.y*.244+Z*.147,Vector3(.022,.035,.01),GOLD,METAL,.19,b)
		fine=true
		if i%4==0:
			tube(FACE+b.y*.38+Z*.135,FACE+b.y*.38+Z*.149,.012,STEEL,6)
		fine=false
	fine=true
	for i in 8:
		var pos:=FACE+unit(TAU*i/8.)*.188
		tube(pos-Z*.269,pos-Z*.224,.018,COP,6)
		band(pos-Z*.272,.017,.007,.0,BRASS,METAL,0.,8)
	for i in 12:
		var p:=FACE-Z*.136+unit(TAU*i/12.)*.409
		box(p,Vector3(.033,.043,.19),STEEL,METAL,.02,Basis(Z,TAU*i/12))
	fine=false
	# Large spring-release key and cast action plate, centred on the ray.
	box(Vector3(0,.73,.208),Vector3(.79,.18,.117),BRASS,METAL,0.,Basis(X,-.24))
	box(Vector3(0,.741,.263),Vector3(.756,.144,.038),BLACK,ENAMEL,.04,Basis(X,-.24))
	for s:float in S:
		for y:float in S:
			var p:=Vector3(s*.35,.739+y*.052,.282-y*.011)
			tube(p-Z*.008,p+Z*.015,.014,BRASS,6)
	case_at(Vector3(0,1.614,.013),Vector3(.219,.085,.216),.042,COP)
	lathe(Vector3(0,1.611,.013),U,[[0.,.122,STEEL],[.044,.12,BRASS],[.065,.104,GOLD],[.082,.081,DARK]],12)
	for s:float in S:beam(Vector3(s*.199,1.548,-.035),Vector3(s*.062,1.669,.048),.023,.041,GOLD)
	save("MeridianCarriage")
func bench():
	# Walnut winding bench, cast legs, bevels, clasp drawers and tooled fittings.
	var span:=1.736
	for s:float in S:
		var x:=s*.675
		for j:float in S:
			var p:=Vector3(x,0.,j*.246)
			lathe(p,U,[[-.025,.105,STEEL],[.059,.121,TEAL,ENAMEL],[.129,.105,COP],[.166,.089,BRASS],[.487,.067,OIL,WOOD],[.553,.092,OAK,WOOD],[.589,.095,BRASS],[.694,.081,DARK]],8,PI/8.)
			var top:=Vector3(x-s*.126,.65,j*.245)
			beam(p+U*.313,top,.048,.045,BRASS)
			fine=true
			for i in 4:
				var b:=Basis(U,TAU*i/4.)
				box(p+U*.302+b.z*.074,Vector3(.022,.268,.024),OAK,WOOD,0.,b)
			fine=false
		box(Vector3(x,.199,0.),Vector3(.081,.091,.561),JADE,ENAMEL)
		beam(Vector3(x,.212,.233),Vector3(x,.539,-.223),.048,.043,COP)
		beam(Vector3(x,.212,-.233),Vector3(x,.539,.223),.048,.043,BRASS)
		var p:=Vector3(.594*s,.547,.188)
		box(p,Vector3(.324,.207,.255),OIL,WOOD)
		for j in 2:
			var c:=p+Vector3(0.,-.047+j*.092,.133)
			box(c,Vector3(.288,.081,.017),OAK,WOOD)
			box(c+Z*.016,Vector3(.112,.034,.024),BRASS)
			box(c+Z*.034,Vector3(.075,.019,.016),GOLD)
	beam(Vector3(-.662,.185,0.),Vector3(.662,.185,0.),.082,.081,OIL,WOOD)
	beam(Vector3(-.535,.578,-.165),Vector3(.535,.231,-.041),.045,.049,JADE,ENAMEL)
	beam(Vector3(.535,.578,-.165),Vector3(-.535,.231,-.041),.045,.049,JADE,ENAMEL)
	case_at(U*.67,Vector3(span-.098,.109,.706),.061,OIL,WOOD)
	case_at(U*.705,Vector3(span,.048,.826),.083,BRASS)
	case_at(U*.756,Vector3(span-.018,.076,.801),.071,OAK,WOOD)
	case_at(U*.793,Vector3(span,.018,.812),.071,GOLD)
	case_at(U*.804,Vector3(span-.044,.015,.777),.061,TEAL,ENAMEL)
	for s:float in S:
		var p:=Vector3(s*.592,.811,-.097)
		lathe(p,U,[[0.,.133,STEEL],[.048,.129,BRASS],[.084,.099,GOLD],[.146,.089,JADE,ENAMEL],[.449,.067,TEAL,ENAMEL],[.489,.098,COP],[.516,.093,BRASS],[.661,.078,STEEL],[.692,.104,COP],[.736,.104,GOLD],[.743,.074,JADE,ENAMEL],[.809,.056,BRASS],[.846,.025,GOLD]],10,PI/10.)
		beam(p+U*.635,EPOCH+Vector3(s*.31,.166,-.084),.095,.113,COP)
		beam(p+U*.142,EPOCH+Vector3(s*.361,-.127,-.093),.119,.16,STEEL)
		beam(p+Vector3(s*.153,.07,-.105),p+Vector3(0,.584,-.05),.047,.042,BRASS)
		var feed:=p+Z*.16
		lathe(feed,U,[[0.,.075,DARK],[.072,.061,COP],[.281,.049,STEEL],[.312,.051,BRASS]],10)
		var line:=p+Vector3(-s*.073,.217,-.113)
		tube(line,line+U*.453,.023,GOLD)
		tube(line+U*.453,line+Vector3(-s*.213,.504,.0),.023,BRASS)
		fine=true
		for j in 7:
			var a:=p+U*(.161+j*.039)
			tube(a,a+U*.015,.084,BRASS,10)
		for j in 3:
			var rivet:=Vector3(s*(.226+.24*j),.764,.393)
			tube(rivet,rivet+Z*.022,.015,GOLD,6)
		fine=false
	# This amber sector spans exactly 0.24 of one turn.
	lathe(EPOCH,Z,[[-.249,.243,ROCK],[-.201,.387,JADE,ENAMEL],[-.175,.41,STEEL],[-.15,.456,COP],[-.11,.47,BRASS],[.005,.467,TEAL,ENAMEL],[.021,.475,GOLD],[.044,.457,BRASS],[.045,.435,DARK],[.046,.379,BLACK,ENAMEL]],48)
	band(EPOCH+Z*.053,.452,.037,.008,Color("584459"),ENAMEL,.074,48)
	band(EPOCH+Z*.054,.415,.012,.007,LINEN,BOOK,.04,48)
	band(EPOCH+Z*.057,.458,.062,.007,ORANGE,TARGET,.64,13,.26*PI,.48*PI)
	for i in 48:
		var t:=TAU*i/48.
		var b:=Basis(Z,t)
		fine=i%2==1
		var p:=EPOCH+b.y*.431+Z*.063
		var accent:Color=OIL if i<6 or i>42 else PAPER if i%4==0 else BRASS
		box(p,Vector3(.013,.052 if i%4==0 else .024,.008),accent,METAL,.075,b)
		fine=false
	for i in 12:
		var b:=Basis(Z,i*TAU/12.)
		var at:=EPOCH+b.y*.325-Z*.242
		tube(at-Z*.006,at+Z*.049,.022,BRASS,6)
	for s:float in S:
		var p:=EPOCH+Vector3(s*.587,.015,.051)
		lathe(p,Z,[[-.124,.068,STEEL],[-.064,.099,BRASS],[.009,.095,COP],[.027,.071,GOLD],[.036,.054,JADE,ENAMEL]],12)
		var a:=EPOCH+Vector3(s*.317,.327,.072)
		var b:=EPOCH+Vector3(s*.276,.287,.072)
		tube(a,b,.017,PAPER,8,GLOW,.43)
		beam(Vector3(s*.519,.822,.217),Vector3(s*.447,1.012,.112),.047,.041,GOLD)
	# Inset legend and the release key.
	box(Vector3(0,.716,.415),Vector3(1.077,.218,.099),COP,METAL,.008,Basis(X,-.31))
	box(Vector3(0,.725,.449),Vector3(1.045,.191,.053),GOLD,METAL,.013,Basis(X,-.31))
	box(Vector3(0,.735,.477),Vector3(1.006,.166,.008),BLACK,ENAMEL,.013,Basis(X,-.31))
	for s:float in S:
		for j:float in S:
			var p:=Vector3(s*.468,.736+j*.055,.481-j*.017)
			tube(p-Z*.013,p+Z*.013,.012,GOLD,6)
		cog(Vector3(.67*s,1.095,.182),.157,18,BRASS,6)
		fine=true
		cog(Vector3(.567*s,1.565,.047),.095,14,STEEL,5)
		fine=false
	save("WindingBench")
func tools():
	# Round enamel pilots use the contract's original feedback material.
	lathe(O,U,[[0.,.079,JADE],[.058,.082,JADE],[.082,.064,JADE],[.096,.036,JADE]],12)
	save("Pilot")
	# Common contract hand turns on the anchored brass arbor.
	box(Vector3(0,.1,.015),Vector3(.034,.362,.024),BRASS,METAL,.031)
	box(Vector3(0,.136,.03),Vector3(.016,.313,.006),ICE,GLOW,.76)
	tri(Vector3(-.032,.253,.034),Vector3(.032,.253,.034),Vector3(0,.33,.034),ICE,GLOW,.58)
	lathe(O,Z,[[0.,.059,STEEL],[.041,.051,GOLD],[.052,.031,BRASS],[.059,.024,JADE,ENAMEL]],12)
	tube(-U*.092,-U*.092+Z*.038,.026,GOLD,8)
	save("LedgerHand")
	# Folding annulus. Four cast quarters, instanced once at each detent.
	band(O,.334,.059,.041,BRASS,AGE,.07,12,.013,PI*.5-.026,true)
	band(Z*.004,.319,.013,.004,GOLD,AGE,.04,12,.023,PI*.5-.046)
	band(Z*.003,.272,.024,.042,COP,AGE,.02,12,.013,PI*.5-.026,true)
	for j in 8:
		var t:=(j+.5)*PI/16.
		box(unit(t)*.347-Z*.021,Vector3(.044,.036,.038),GOLD if j%2 else BRASS,AGE,.031,Basis(Z,t))
	for t:float in [.245,1.324]:
		var a:=unit(t)*.267-Z*.021
		var b:=unit(t+.16)*.077-Z*.021
		beam(a,b,.021,.022,GOLD,AGE,.035)
		fine=true
		var p:=unit(t)*.296
		tube(p,p+Z*.011,.016,TEAL,8,AGE)
		fine=false
	var c:=unit(PI*.25)*.151
	band(c,.074,.016,.029,GOLD,AGE,.02,12,0.,TAU,true)
	beam(c+unit(PI*.25)*.061-Z*.019,c+unit(PI*.25)*.121-Z*.019,.021,.028,BRASS,AGE)
	beam(c-unit(PI*.25)*.068-Z*.019,c-unit(PI*.25)*.097-Z*.019,.022,.028,BRASS,AGE)
	save("Quarter")
	# Black backing gives contrast to this one glass inlay even over the hour teeth.
	box(Vector3(0,.104,0.),Vector3(.053,.533,.026),BLACK,ENAMEL)
	box(Vector3(0,.117,.016),Vector3(.021,.54,.009),ICE,GLOW,.88)
	tri(Vector3(-.053,.341,.025),Vector3(.053,.341,.025),Vector3(0,.459,.025),BLACK,ENAMEL)
	tri(Vector3(-.041,.351,.027),Vector3(.041,.351,.027),Vector3(0,.441,.027),ICE,GLOW,.84)
	tube(Vector3(0,-.139,0.),Vector3(0,-.139,.026),.043,GOLD,12)
	lathe(O,Z,[[-.032,.081,COP],[.031,.076,BRASS],[.043,.061,GOLD],[.052,.053,DARK],[.063,.041,RED,ENAMEL],[.071,.028,Color("ef9361"),GLOW,.46]],16)
	save("RewindHand")
	# Central key cam and guide plunger; these change silhouette on engagement.
	lathe(O,Z,[[0.,.128,STEEL],[.081,.117,TEAL,ENAMEL],[.092,.106,BRASS],[.115,.101,GOLD],[.12,.084,DARK],[.131,.079,RED,ENAMEL],[.142,.068,Color("ee8054"),GLOW,.28]],18)
	band(Z*.146,.049,.008,.0,PAPER,GLOW,.24,16)
	box(Vector3(0.,0.,.148),Vector3(.037,.013,.007),PAPER,GLOW,.43)
	save("Winder")
	for side:float in S:
		var p:=Vector3(side*.592,.96,.063)
		tube(p,p+U*.328,.024,LIGHT,8)
		var pin:=p+U*.322
		lathe(pin,U,[[-.051,.045,STEEL],[-.014,.042,GOLD],[.026,.061,BRASS],[.061,.039,GOLD]],8)
		beam(pin,pin-X*side*.101,.039,.037,JADE,ENAMEL)
	save("Clutch")
	# Three low sweeping markers relay the signal along the in-ground scale.
	for i in 3:
		var p:=-X*(i*.295)
		for s:float in S:beam(p-X*.135+Z*s*.122,p,.032,.034,ICE if i else PAPER,GLOW,.61)
	save("Courier")
