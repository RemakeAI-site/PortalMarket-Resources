extends RefCounted

# Грозовой Предел / Эстафета тока
# The collecting arch, two cable runs and the turbine form a single sightline.
# Only opaque, static geometry. Neither game nodes nor weather are patched.
const INK := Color("172536")
const BLUE := Color("2c4b65")
const AZURE := Color("436c84")
const STEEL := Color("7e9ab3")
const BRASS := Color("d19355")
const GOLD := Color("eabd78")
const PATINA := Color("49767a")
const GLAZE := Color("9cd6d4")
const AMBER := Color("ffbf76")
const ICE := Color("89e2fa")
const DUSK := Color("4187a1")
const FRONT := Vector3.BACK
const UP := Vector3.UP
const R := Vector3.RIGHT

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var burnish := true

	func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
		var j := points.size()
		var n := (c-a).cross(b-a).normalized()
		points.append(a); points.append(b); points.append(c); points.append(d)
		normals.append(n); normals.append(n); normals.append(n); normals.append(n)
		# Baked falloff on each relief edge: light along exposed lips,
		# blue shade beneath. No fragment shader or additional material.
		if burnish:
			var slope := clampf((c.y-a.y)*12.,-1.,1.)
			var dark := col.darkened(.13)
			var bright := col.lightened(.082)
			var lo := col.lerp(dark,slope) if slope>=0 else col.lerp(bright,-slope)
			var hi := col.lerp(bright,slope) if slope>=0 else col.lerp(dark,-slope)
			colors.append(lo); colors.append(hi); colors.append(hi); colors.append(lo)
		else:
			colors.append(col); colors.append(col); colors.append(col); colors.append(col)
		indices.append(j); indices.append(j+1); indices.append(j+2)
		indices.append(j); indices.append(j+2); indices.append(j+3)

	# Flat inlays are entirely opaque, with nothing drawn on the buried side.
	func inlay(p:Vector3,w:float,l:float,col:Color) -> void:
		var x := Vector3.RIGHT*w*.5
		var z := Vector3.BACK*l*.5
		face(p+z-x,p-z-x,p-z+x,p+z+x,col)

	func shape(p:Vector3,x:Vector3,y:Vector3,z:Vector3,col:Color) -> void:
		var a := p-x-y-z
		var b := p+x-y-z
		var c := p+x-y+z
		var d := p-x-y+z
		var h := y*2.
		face(d,d+h,c+h,c,col)
		face(b,b+h,a+h,a,col)
		face(c,c+h,b+h,b,col)
		face(a,a+h,d+h,d,col)
		face(d+h,a+h,b+h,c+h,col)
		face(a,d,c,b,col)

	func box(p:Vector3,size:Vector3,col:Color) -> void:
		shape(p,Vector3.RIGHT*size.x*.5,Vector3.UP*size.y*.5,Vector3.BACK*size.z*.5,col)

	# Rectangular beam with the deep axis perpendicular to the drawing plane.
	func beam(a:Vector3,b:Vector3,w:float,d:float,col:Color,ref:Vector3=Vector3.BACK) -> void:
		var v := b-a
		var x := v.cross(ref).normalized()
		shape((a+b)*.5,x*(w*.5),v*.5,x.cross(v).normalized()*(d*.5),col)

	# A revolved profile; each row is (radius, offset along axis).
	func turn(p:Vector3,axis:Vector3,profile:Array,tints:Array,n:int) -> void:
		var x := Vector3.RIGHT if absf(axis.x)<.001 else Vector3.UP.cross(axis).normalized()
		var z := x.cross(axis)
		var prev := x
		for i in range(1,n+1):
			var t := TAU*i/float(n)
			var next := x*cos(t)+z*sin(t)
			for k in tints.size():
				var m:Vector2 = profile[k]
				var v:Vector2 = profile[k+1]
				var a := p+axis*m.y
				var b := p+axis*v.y
				face(a+prev*m.x,a+next*m.x,b+next*v.x,b+prev*v.x,tints[k])
			prev=next

	func ring(p:Vector3,axis:Vector3,inner:float,outer:float,h:float,col:Color,n:int) -> void:
		turn(p,axis,[Vector2(inner,-h),Vector2(outer,-h),Vector2(outer,h),Vector2(inner,h),Vector2(inner,-h)],[col,col,col,col],n)

	func submit(parent:Node3D,title:String,lit:bool) -> void:
		if points.is_empty(): return
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		if lit:
			paint.metallic = .25
			paint.roughness = .37
		else:
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var node := MeshInstance3D.new()
		node.name = title
		node.mesh = mesh
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

var alloy := Batch.new()
var lamp := Batch.new()
var detail := false

static func decorate(parent:Node3D,quality:int) -> void:
	var scene = new()
	scene.detail = quality>0
	scene.lamp.burnish=false
	scene.bridge()
	scene.deck()
	scene.finish(parent,"Collector")
	scene.station()
	scene.finish(parent,"Induction")

func finish(parent:Node3D,title:String) -> void:
	alloy.submit(parent,title+"Metal",true)
	lamp.submit(parent,title+"Glass",false)
	alloy=Batch.new()
	lamp=Batch.new()
	lamp.burnish=false

# Scalloped ceramic sheds and their bronze terminal nuts, not loose rings.
func insulator(p:Vector3,k:float) -> void:
	var profile := [Vector2(.11,0), Vector2(.11,.08)]
	var colors := [BRASS]
	for j in 3:
		var h := .08+j*.17
		profile.append_array([Vector2(.217,h+.019),Vector2(.20,h+.065),Vector2(.11,h+.122),Vector2(.11,h+.17)])
		colors.append_array([PATINA,GLAZE,Color("c4e6d9"),AZURE])
	profile.append_array([Vector2(.146,.59),Vector2(.146,.677),Vector2(.005,.708)])
	colors.append_array([BRASS,GOLD,BRASS])
	for j in profile.size(): profile[j] *= k
	alloy.turn(p,UP,profile,colors,10 if detail else 6)

# Crown crest: the same metal lightning glyph is set into the pressure dial.
func flash(p:Vector3,u:Vector3,v:Vector3,k:float,floor_mark:bool=false) -> void:
	var metal := alloy if floor_mark else lamp
	var color := Color("efb769") if floor_mark else AMBER
	u*=k
	v*=k
	metal.face(p-u*.49-v*.06,p+u*.06+v*.78,p+u*.35+v*.78,p-u*.057-v*.06,color)
	metal.face(p-u*.49-v*.06,p-u*.34+v*.12,p+u*.49+v*.12,p+u*.34-v*.06,color)
	metal.face(p-u*.29-v*.81,p+u*.068+v*.12,p+u*.49+v*.12,p-u*.23-v*.81,color)

func bridge() -> void:
	# Leave the entire existing sign face and its line of sight unobstructed.
	var center := Vector3(0,3.713,3.69)
	alloy.box(Vector3(0,3.027,3.622),Vector3(4.41,.342,.189),BLUE)
	alloy.box(Vector3(0,3.33,3.67),Vector3(4.24,.152,.30),INK)
	alloy.box(Vector3(0,3.32,3.824),Vector3(3.64,.048,.042),GOLD)
	alloy.box(Vector3(0,2.744,3.67),Vector3(3.63,.068,.206),BRASS)
	alloy.box(center,Vector3(.68,.66,.23),BLUE)
	alloy.ring(center+FRONT*.129,FRONT,.312,.411,.08,GOLD,24 if detail else 14)
	lamp.ring(center+FRONT*.153,FRONT,.271,.302,.027,ICE,24 if detail else 14)
	flash(center+FRONT*.198,R,UP,.281)
	alloy.ring(center-FRONT*.118,-FRONT,.247,.321,.043,BRASS,16)
	flash(center-FRONT*.153,-R,UP,.252)
	alloy.box(Vector3(0,3.012,3.499),Vector3(.279,.243,.059),BRASS)
	for s:float in [-1.,1.]:
		var hand := R*s
		var near := Vector3(s*2.33,0,3.69)
		var far := Vector3(s*2.33,0,-3.34)
		# Rear of the nameplate is a braced housing, not a floating rectangle.
		alloy.box(Vector3(s*1.798,3.025,3.67),Vector3(.065,.596,.239),GOLD)
		alloy.beam(Vector3(s*2.16,2.48,3.678),Vector3(s*1.59,2.94,3.678),.118,.16,BRASS)
		alloy.beam(Vector3(s*1.85,3.30,3.658),Vector3(s*.36,3.809,3.658),.147,.18,BLUE)
		alloy.beam(Vector3(s*2.175,3.52,3.654),Vector3(s*.296,3.988,3.654),.13,.215,BRASS)
		for j in 3:
			var a := center+hand*(.365-j*.017)+UP*(.08-j*.111)+FRONT*.123
			var b := a+hand*(1.008-j*.218)-UP*(.191-j*.053)
			alloy.beam(a,b,.074,.061,GOLD)
		alloy.beam(Vector3(.21*s,3.188,3.548),Vector3(1.58*s,2.83,3.548),.076,.042,STEEL)
		# The stock bridge cable ends half a metre in front of this post.
		# Catch its actual endpoint with a cantilever and a finial.
		alloy.beam(near+UP*3.36+FRONT*.182,near+UP*4.344+FRONT*.51,.147,.13,BLUE,R)
		alloy.beam(near+UP*3.48+hand*.18,near+UP*4.272+FRONT*.5,.073,.092,BRASS,R)
		alloy.box(near+UP*4.245+FRONT*.5,Vector3(.379,.098,.31),BRASS)
		insulator(near+UP*4.284+FRONT*.5,.94)
		for p in [near,far]:
			alloy.box(p+UP*.337,Vector3(.86,.061,.874),GOLD)
			alloy.box(p+UP*.425,Vector3(.75,.143,.761),BLUE)
			alloy.box(p+UP*.224,Vector3(1.103,.084,1.173),PATINA)
			var front := -FRONT if p==far else FRONT
			# Brass sockets sit on existing pylons, outside the footpath.
			for h in [1.50,3.091]:
				alloy.box(p+UP*h+FRONT*.334,Vector3(.244,.095,.154),BRASS)
			for t:float in [-1.,1.]:
				alloy.box(p+UP*2.31+R*.149*t+FRONT*.303,Vector3(.063,1.522,.045),STEEL)
			alloy.box(p+UP*.895+front*.336,Vector3(.40,.37,.09),BLUE)
			for j in [-1.,0.,1.]:
				lamp.box(p+UP*.894+front*.387+R*.099*j,Vector3(.048,.172,.022),AMBER)
			# Pendant lamp carried on a projecting tapered arm.
			var hanger:Vector3 = p+hand*.89+UP*2.72
			alloy.beam(p+hand*.17+UP*2.77,hanger+UP*.24,.13,.159,BRASS)
			alloy.beam(p+hand*.18+UP*2.47,hanger-hand*.135+UP*.155,.09,.087,BLUE)
			alloy.box(hanger+UP*.14,Vector3(.091,.284,.09),STEEL)
			alloy.box(hanger,Vector3(.37,.092,.362),INK)
			lamp.box(hanger-UP*.187,Vector3(.235,.297,.223),AMBER)
			alloy.box(hanger-UP*.356,Vector3(.329,.078,.312),BRASS)
			for t:float in [-1.,1.]:
				alloy.box(hanger-UP*.193+hand*(.114*t)+FRONT*.115,Vector3(.035,.333,.034),BLUE)
			if detail:
				for t:float in [-1.,1.]:
					alloy.box(p+UP*.2+front*.576+R*.353*t,Vector3(.098,.186,.06),BRASS)
					alloy.box(hanger-UP*.193+hand*(.114*t)-FRONT*.115,Vector3(.035,.333,.034),BLUE)
		# A suspended feeder clears the route by several metres.
		var terminal := far+hand*.76+UP*3.744
		alloy.beam(far+UP*3.51,terminal,.142,.197,STEEL)
		alloy.beam(far+UP*3.055,terminal,.084,.093,BRASS)
		insulator(terminal,1.03)
		wire(terminal+UP*.681,Vector3(s*4.85,6.324,-19.58),1.38)
		# Guard rail and amber locators over each existing load-bearing cable.
		for j in 5:
			var z := -3.34+(3.+2.*j)*.502
			var foot := Vector3(s*1.989,.358,z)
			alloy.box(foot+UP*.329,Vector3(.08,.674,.085),STEEL)
			alloy.box(foot+UP*.631,Vector3(.154,.143,.149),GOLD)
			lamp.box(foot+UP*.68,Vector3(.169,.047,.155),AMBER if j%2==0 else ICE)
		for z in [-2.765,3.115]:
			var foot := Vector3(s*1.996,.346,z)
			alloy.box(foot+UP*.313,Vector3(.119,.68,.122),BLUE)
			alloy.box(foot+UP*.617,Vector3(.16,.104,.168),GOLD)
			var direction := FRONT*signf(z)
			alloy.beam(foot+UP*.617,foot+UP*.653+direction*.583+hand*.228,.091,.092,BRASS,UP)
		alloy.box(Vector3(s*1.996,.956,.175),Vector3(.097,.081,5.94),BLUE)
		alloy.box(Vector3(s*1.996,.72,.175),Vector3(.039,.042,5.909),BRASS)

func wire(a:Vector3,b:Vector3,sag:float) -> void:
	var old := a
	var n := 14 if detail else 9
	for i in range(1,n+1):
		var f := float(i)/n
		var pt := a.lerp(b,f)-UP*(4.*sag*f*(1.-f))
		alloy.beam(old,pt,.052,.054,INK,R)
		if i in [3,n-3]:
			var u := (pt-old).normalized()
			alloy.beam(pt-u*.13,pt+u*.13,.098,.105,BRASS,R)
		old=pt

func deck() -> void:
	# Inlaid busbars disappear under the switch pods rather than through them.
	for s:float in [-1.,1.]:
		for ends in [[3.21,9.97],[-18.32,-3.164]]:
			var lo:float=ends[0]
			var hi:float=ends[1]
			var v := Vector3(1.408*s,.001,(lo+hi)*.5)
			alloy.inlay(v+UP*.011,.304,hi-lo,BLUE)
			alloy.inlay(v+Vector3(-.119*s,.02,0),.046,hi-lo,GOLD)
			alloy.inlay(v+Vector3(.111*s,.02,0),.029,hi-lo,STEEL)
			for j in int((hi-lo)/.954):
				var z := lo+.387+j*.954
				lamp.inlay(Vector3(1.408*s,.026,z),.067,.328,DUSK if j%3!=0 else ICE)
		for z in [-8.,-11.]:
			var reach := .494 if z==-8. else .903
			alloy.inlay(Vector3(s*(1.4+reach)*.5,.015,z),1.4-reach,.199,BLUE)
			alloy.inlay(Vector3(s*(1.4+reach)*.5,.023,z),1.4-reach,.066,GOLD)
			alloy.inlay(Vector3(s*1.4,.03,z),.291,.253,BRASS)
		for j in 13:
			var v := Vector3(s*1.413,.083,-2.93+j*.49)
			alloy.inlay(v,.267,.414,BLUE)
			alloy.inlay(v-R*.113*s+UP*.009,.045,.412,GOLD)
			if j%2==0: lamp.inlay(v+UP*.01,.069,.167,ICE)
			if detail:
				for m in [-1.,1.]:
					alloy.inlay(v+Vector3(s*.079,.013,m*.131),.031,.044,STEEL)
	# Bronze casting in the approach floor, flush against wet basalt.
	var p := Vector3(0,.009,5.94)
	alloy.turn(p,UP,[Vector2(.977,.013),Vector2(.901,.013),Vector2(.895,.009),Vector2(.75,.009)],[GOLD,BRASS,BLUE],32)
	alloy.turn(p,UP,[Vector2(.62,.011),Vector2(.588,.011)],[BRASS],32)
	for i in 12:
		var d := Vector3(sin(TAU*i/12.),0,cos(TAU*i/12.))
		var u := d.cross(UP)*(.033 if i%3==0 else .015)
		var a := p+d*.66+UP*.018
		var b := p+d*.86+UP*.018
		alloy.face(a-u,b-u,b+u,a+u,GOLD)
	flash(p+UP*.019,R,-FRONT,.614,true)

func station() -> void:
	# Twin breaker towers seat on the existing roof, not on walkable ground.
	for s:float in [-1.,1.]:
		var o := Vector3(s*4.85,3.678,-19.58)
		alloy.box(o+UP*.113,Vector3(1.589,.28,1.12),BLUE)
		for t:float in [-1.,1.]:
			var pt := o+R*(.627*t)
			alloy.beam(pt+UP*.094+FRONT*.383,o+R*(.249*t)+UP*1.979,.166,.188,STEEL)
			alloy.beam(pt+UP*.094-FRONT*.383,o+R*(.249*t)+UP*1.979,.153,.175,BLUE)
			alloy.beam(pt+UP*.347+FRONT*.344,o-R*(.309*t)+UP*1.536+FRONT*.11,.091,.087,BRASS)
			alloy.box(pt+UP*.247,Vector3(.352,.18,1.029),BRASS)
			alloy.box(o+R*(.521*t)+UP*1.927,Vector3(.091,.391,.121),BRASS)
		for j in 3:
			alloy.box(o+UP*(.679+j*.426),Vector3(1.229-j*.159,.116,.677-.14*j),BLUE)
			lamp.box(o+UP*(.72+j*.426)+FRONT*(.337-.07*j),Vector3(.625-j*.118,.054,.039),ICE)
		alloy.box(o+UP*1.879,Vector3(1.47,.167,.519),GOLD)
		insulator(o+UP*1.964,1.043)
		var panel := Vector3(s*4.05,0,-18.456)
		for t:float in [-1.,1.]:
			var corner := panel+R*(1.556*t)
			alloy.box(corner+UP*1.582,Vector3(.166,3.24,.26),BRASS)
			alloy.box(corner+UP*1.77+FRONT*.14,Vector3(.083,2.542,.099),STEEL)
			alloy.box(corner+UP*.337,Vector3(.35,.598,.438),BLUE)
			alloy.beam(corner+UP*2.436,corner-R*.679*t+UP*3.114,.137,.166,BLUE)
		for j in 3:
			alloy.box(panel+UP*(.164+j*.093),Vector3(3.28,.071,.21),STEEL if j==2 else BLUE)
		alloy.box(panel+UP*.604,Vector3(3.14,.242,.247),BRASS)
		alloy.box(panel+UP*2.893,Vector3(3.173,.09,.16),STEEL)
		alloy.box(panel+UP*1.378,Vector3(3.118,.074,.123),BLUE)
		for j in 5:
			var intake := panel+R*((j-2.)*.548)+UP*.59
			alloy.box(intake+FRONT*.146,Vector3(.477,.195,.093),INK)
			lamp.box(intake+FRONT*.2,Vector3(.286,.055,.024),AMBER)
			if detail:
				for k in 3:
					alloy.box(intake+UP*(.281+k*.124),Vector3(.433,.079,.119),AZURE)
		# Cable trays from the roof to the main turbine.
		alloy.beam(o+UP*1.197,Vector3(s*3.006,4.04,-19.31),.136,.139,BRASS)
		alloy.beam(Vector3(s*3.05,4.052,-19.31),Vector3(s*2.2,3.775,-19.225),.154,.159,BRASS)
		alloy.box(Vector3(s*2.056,2.13,-19.196),Vector3(.145,4.238,.268),GOLD)
		for y in [.254,3.959]:
			alloy.box(Vector3(s*1.059,y,-19.194),Vector3(1.98,.129,.288),BLUE)
	var dial := Vector3(0,2.153,-19.018)
	# Recessed stationary guide vanes retain glimpses of the original grille.
	var steps := 32 if detail else 20
	alloy.ring(dial,FRONT,1.232,1.662,.214,BLUE,steps)
	alloy.ring(dial+FRONT*.214,FRONT,1.583,1.715,.082,GOLD,steps)
	alloy.ring(dial+FRONT*.236,FRONT,1.213,1.288,.097,BRASS,steps)
	lamp.ring(dial+FRONT*.237,FRONT,1.285,1.331,.026,ICE,steps)
	alloy.ring(dial,FRONT,.008,.578,.236,INK,steps)
	alloy.ring(dial+FRONT*.241,FRONT,.472,.597,.034,GOLD,steps)
	flash(dial+FRONT*.261,R,UP,.493)
	for i in 16:
		var t:=TAU*i/16.
		var u:=Vector3(sin(t),cos(t),0)
		var v:=Vector3(sin(t+.292),cos(t+.292),0)
		alloy.beam(dial+u*.489+FRONT*.06,dial+v*1.291+FRONT*.06,.162,.219,AZURE if i%2 else STEEL)
		var a:=dial+u*1.446+FRONT*.237
		alloy.beam(a-u*.09,a+u*.09,.091 if i%4==0 else .054,.061,GOLD)
		if i%4==0: lamp.beam(a-u*.05+FRONT*.036,a+u*.05+FRONT*.036,.046,.016,AMBER)
