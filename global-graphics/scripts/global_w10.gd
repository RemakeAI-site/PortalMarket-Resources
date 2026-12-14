extends RefCounted

# Астральный Рубеж — меридианный круг.
# The static frame, sighting scale and museum instruments use the existing
# architecture for support. Nothing is attached to the live telescope rotor.
const U := Vector3.UP
const R := Vector3.RIGHT
const F := Vector3.BACK
const BRONZE := Color("bd804a")
const COIN := Color("f5c379")
const SUN := Color("ffcb7a")
const HOT := Color("fff0ca")
const GLINT := Color("a1dcff")
const BLUE := Color("335578")
const DARK := Color("182439")
const SLATE := Color("555771")
const MALACHITE := Color("428386")
const BONE := Color("e1ceb5")
const GRAY := Color("9b95ac")
const ARCH := Vector3(0,3.08,-5.30)
const SCOPE := Vector3(0,1.078,-24.83)

class Sheet:
	var st:=SurfaceTool.new()
	func _init():
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
		st.set_color(col)
		st.set_normal((b-a).cross(c-a).normalized())
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)

	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
		# A cooler lower lip and lighter upper lip make small reliefs read at
		# long distances without an extra shader, texture or real-time light.
		var edge:=clampf((c.y-a.y)*5.,-1.,1.)
		var lo:=col.darkened(.21*edge) if edge>0. else col.lightened(-.095*edge)
		var hi:=col.lightened(.095*edge) if edge>0. else col.darkened(-.21*edge)
		st.set_normal((b-a).cross(c-a).normalized())
		st.set_color(lo); st.add_vertex(a)
		st.set_color(hi); st.add_vertex(c)
		st.set_color(col); st.add_vertex(b)
		st.set_color(lo); st.add_vertex(a)
		st.set_color(col); st.add_vertex(d)
		st.set_color(hi); st.add_vertex(c)

	func flat(p:Vector3,x:Vector3,y:Vector3,col:Color) -> void:
		quad(p-x-y,p+x-y,p+x+y,p-x+y,col)

	func block(p:Vector3,x:Vector3,y:Vector3,z:Vector3,col:Color) -> void:
		flat(p+z,x,y,col); flat(p-z,y,x,col)
		flat(p+x,y,z,col); flat(p-x,z,y,col)
		flat(p+y,z,x,col.lightened(.09)); flat(p-y,x,z,col.darkened(.17))

	func bar(a:Vector3,b:Vector3,w:float,d:float,col:Color,f:Vector3=Vector3.BACK) -> void:
		var y:=(b-a)*.5
		var x:=y.cross(f).normalized()*(w*.5)
		block((a+b)*.5,x,y,x.cross(y).normalized()*(d*.5),col)

	# Broken arcs are closed at the exposed ends. The smaller flush
	# calibration bands require only a single ribbon of triangles.
	func arc(p:Vector3,x:Vector3,y:Vector3,r:float,h:float,width:float,depth:float,col:Color,n:int,lo:float=0.,hi:float=TAU) -> void:
		var z:=x.cross(y)*(depth*.5)
		var prev:=p+(x*(r-width*.5)*cos(lo)+y*(h-width*.5)*sin(lo))
		var rim:=p+(x*(r+width*.5)*cos(lo)+y*(h+width*.5)*sin(lo))
		if depth>0. and hi-lo<TAU-.01: quad(prev-z,rim-z,rim+z,prev+z,col)
		for j in n:
			var a:=lerpf(lo,hi,float(j+1)/n)
			var inner:=p+x*(r-width*.5)*cos(a)+y*(h-width*.5)*sin(a)
			var outer:=p+x*(r+width*.5)*cos(a)+y*(h+width*.5)*sin(a)
			quad(prev+z,rim+z,outer+z,inner+z,col)
			if depth>0.:
				quad(prev-z,inner-z,outer-z,rim-z,col)
				quad(prev-z,prev+z,inner+z,inner-z,col.darkened(.13))
				quad(rim-z,outer-z,outer+z,rim+z,col.lightened(.09))
			prev=inner; rim=outer
		if depth>0. and hi-lo<TAU-.01: quad(prev+z,rim+z,rim-z,prev-z,col)

	func jewel(p:Vector3,x:Vector3,y:Vector3,z:Vector3,col:Color) -> void:
		for v in [x,y,-x,-y]:
			var u:Vector3=y if v==x else (-x if v==y else (-y if v==-x else x))
			tri(p+v,p+u,p+z,col)
			tri(p+u,p+v,p-z,col)

	func put(parent:Node3D,title:String,lit:bool) -> void:
		var node:=MeshInstance3D.new()
		node.name=title
		node.mesh=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		if lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			mat.metallic=.29
			mat.roughness=.38
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

var alloy:=Sheet.new()
var glass:=Sheet.new()
var scale:=Sheet.new()
var rear:=Sheet.new()
var hall:=Sheet.new()
var stars:=Sheet.new()
var fine:=false

static func decorate(parent:Node3D,quality:int) -> void:
	var maker=new()
	maker.fine=quality>0
	maker.meridian()
	maker.pavement()
	maker.museum()
	maker.summit()
	maker.alloy.put(parent,"TransitCircle",false)
	maker.glass.put(parent,"TransitLights",true)
	maker.scale.put(parent,"InlaidMinuteScale",false)
	maker.rear.put(parent,"ParapetLamps",false)
	maker.hall.put(parent,"CelestialInstruments",false)
	maker.stars.put(parent,"ObservatoryLanterns",true)

# Doubled backbone interrupted by two breaks, with a herringbone of radial ties.
func meridian() -> void:
	alloy.arc(ARCH+F*.395,R,U,4.78,3.46,.372,0.,BLUE,48,0,PI)
	alloy.arc(ARCH+F*.411,R,U,4.96,3.64,.055,0.,COIN,48,0,PI)
	alloy.arc(ARCH-F*.37,-R,U,4.67,3.35,.094,0.,BRONZE,36,0,PI)
	for span in [Vector2(0.,.61),Vector2(.72,2.52),Vector2(2.72,PI)]:
		var n:=ceili((span.y-span.x)*14.)
		alloy.arc(ARCH,R,U,5.51,4.15,.106,.17,BRONZE,n,span.x,span.y)
		alloy.arc(ARCH+F*.093,R,U,5.51,4.15,.035,0.,COIN,n,span.x,span.y)
	for i in 73:
		var t:=PI*i/72.
		var v:=R*cos(t)+U*sin(t)
		var b:=U*cos(t)-R*sin(t)
		var p:=ARCH+R*4.78*cos(t)+U*3.46*sin(t)
		var unit:=.148 if i%6==0 else (.094 if i%2==0 else .058)
		alloy.flat(p+v*(.14-unit)+F*.424,v*unit,b*(.031 if i%6==0 else .017),BONE if i%3 else COIN)
		if i%6==0:
			alloy.bar(p+v*.152,p+v*.82,.095,.154,BRONZE)
			alloy.block(p+v*.30,v*.18,b*.102,F*.28,SLATE)
			alloy.block(p+v*.30+F*.291,v*.115,b*.078,F*.026,COIN)
			glass.jewel(p+v*.3+F*.329,v*.102,b*.049,F*.056,GLINT)
			alloy.jewel(p+v*.824,v*.163,b*.087,F*.106,COIN)
		elif i%3==0 and (t<.6 or (.735<t and t<2.5) or t>2.75):
			alloy.bar(p+v*.19,p+v*.736,.043,.095,MALACHITE)
			if fine: alloy.jewel(p+v*.656,v*.074,b*.039,F*.073,COIN)
	var zenith:=ARCH+U*4.375
	alloy.arc(zenith,R,U,.56,.56,.11,.182,BRONZE,24)
	alloy.arc(zenith+F*.105,R,U,.539,.539,.038,0.,COIN,24)
	for i in 8:
		var t:=i*TAU/8.
		var v:=R*cos(t)+U*sin(t)
		var b:=U*cos(t)-R*sin(t)
		alloy.jewel(zenith+v*.45+F*.113,v*(.52 if i%2==0 else .329),b*.102,F*.086,COIN if i%2==0 else MALACHITE)
	glass.jewel(zenith+F*.137,R*.17,U*.243,F*.16,HOT)
	for side in [-1.,1.]:
		var x:Vector3=R*side
		# Brass equatorial shafts follow the existing solid columns.
		var base:=Vector3(4.68*side,0.,-5.3)
		for y in [.49,.611,2.61,2.731]:
			alloy.arc(base+U*y,R,-F,.542,.542,.071,.061,COIN if y==.49 or y==2.731 else BRONZE,10)
		for i in 6:
			var a:=i*TAU/6.
			var v:=R*cos(a)+F*sin(a)
			var b:=R*sin(a)-F*cos(a)
			alloy.block(base+v*.526+U*1.61,b*.046,U*.952,v*.031,BRONZE)
			alloy.flat(base+v*.559+U*1.61,b*.014,U*.873,COIN)
		# Oil lanterns in the empty spandrels: brackets reach the stone lintel.
		var p:=Vector3(side*6.37,2.061,-5.30)
		alloy.arc(p,R,U,.446,.466,.063,.078,BRONZE,16)
		alloy.bar(p-U*.43,p-U*.58,.082,.084,BRONZE)
		alloy.bar(p+U*.418,p+U*.612,.082,.088,BRONZE)
		alloy.jewel(p-U*.588,R*.069,U*.142,F*.07,BONE)
		glass.jewel(p,R*.118,U*.38,F*.124,SUN)
		for sign_x in [-1.,1.]:
			alloy.bar(p+R*sign_x*.28+U*.316,p+R*sign_x*.841+U*.623,.041,.067,COIN)
		# Stepped relics embedded into the wall behind the return aperture.
		var pillar:=Vector3(side*3.39,.589,13.33)
		for j in 4:
			var w:=.324-.047*j
			rear.block(pillar+U*(.179+j*.386),R*w,U*.188,F*w,SLATE if j%2==0 else BLUE)
			rear.block(pillar+U*(.37+j*.386),R*(w+.027),U*.026,F*(w+.027),BRONZE)
		var head:=pillar+U*1.924
		for j in 4:
			var face:Vector3=pillar+U*(.179+j*.386)-F*(.33-.047*j)
			rear.flat(face,-R*.085,U*.134,DARK)
			rear.flat(face-F*.007,-R*.021,U*.106,COIN)
			if j%2==1: rear.jewel(face-F*.018,R*.063,U*.091,F*.026,MALACHITE)
		rear.arc(head,R,U,.355,.42,.071,.094,COIN,16)
		glass.jewel(head,R*.078,U*.261,F*.096,SUN)
		rear.jewel(head+U*.496,R*.083,U*.164,F*.083,COIN)
		rear.arc(pillar+U*1.4+x*1.491,R,U,1.48,1.26,.184,.284,SLATE,10,.5*PI if side>0. else 0.,PI if side>0. else 1.14)
		rear.arc(pillar+U*1.4+x*1.491-F*.152,-R,U,1.46,1.24,.043,0.,COIN,10,0. if side>0. else PI-1.14,.5*PI if side>0. else PI)

# Leave the original compass rose visible. Irregular stone sectors, polished
# edges and minute marks sit around it, slightly above the existing tesserae.
func pavement() -> void:
	var p:=Vector3(0,.013,3.68)
	for j in 8:
		var a:=j*PI*.25+.049
		var b:=(j+1)*PI*.25-.049
		scale.arc(p,R,-F,1.205,1.205,.327,0.,BLUE if j%2==0 else MALACHITE,9,a,b)
		scale.arc(p+U*.002,R,-F,1.205,1.205,.266,0.,DARK,9,a+.009,b-.009)
		scale.arc(p+U*.002,R,-F,1.037,1.037,.028,0.,COIN,9,a,b)
		scale.arc(p+U*.002,R,-F,1.36,1.36,.025,0.,BRONZE,9,a,b)
		for k in range(1,10):
			var t:=PI*(j+k*.1)/4.
			var v:=R*cos(t)-F*sin(t)
			var b2:Vector3=U.cross(v)
			var l:=.123 if k==5 else (.077 if k%2==0 else .046)
			scale.flat(p+v*(1.337-l)+U*.004,v*l,b2*(.02 if k==5 else .012),COIN if k==5 else BONE)
		var t:=(j+.5)*PI/4.
		var v:=R*cos(t)-F*sin(t)
		var b2:=U.cross(v)
		var tip:=p+v*1.81
		scale.quad(tip-v*.233,tip-b2*.091,tip+v*.233,tip+b2*.091,COIN)
		scale.quad(tip-v*.145+U*.002,tip-b2*.051+U*.002,tip+v*.145+U*.002,tip+b2*.051+U*.002,MALACHITE)
		for k in range(1,7):
			var aa:=PI*(j+k/7.)/4.
			var r:=R*cos(aa)-F*sin(aa)
			scale.flat(p+r*1.61,r*(.076 if k%2 else .043),U.cross(r)*.016,BONE)
	scale.arc(p,R,-F,.229,.229,.033,0.,COIN,24)
	scale.arc(p,R,-F,.171,.171,.074,0.,DARK,24)
	for i in 4:
		var v:=R*cos(i*PI*.5)-F*sin(i*PI*.5)
		scale.tri(p+v*.194+U*.003,p+U.cross(v)*.052+U*.003,p-U.cross(v)*.052+U*.003,MALACHITE)
	for s in [-1.,1.]:
		var side:=Vector3(s*2.113,.018,.93)
		for i in 10:
			var z:=8.69-i*1.94
			for j in range(1,6):
				var center:=Vector3(side.x,.018,z-.32333*j)
				scale.flat(center,R*(.118 if j==3 else .061),-F*.019,COIN if j==3 else BONE)

# Three immobile, non-collectible exhibits mounted on the existing museum plinths.
# From left to right: altitude quadrant, armillary model, broken transit circle.
func museum() -> void:
	for i in 3:
		var base:=Vector3(14.86+(i-1)*3.28,.512,-5.05)
		hall.block(base+U*.049,R*.57,U*.054,F*.345,DARK)
		hall.block(base+U*.107,R*.474,U*.022,F*.277,BRONZE)
		hall.bar(base+U*.115,base+U*(.724 if i==0 else .54),.167,.177,MALACHITE)
		hall.block(base+U*.166,R*.144,U*.04,F*.147,COIN)
		hall.block(base+U*.391,R*.105,U*.035,F*.104,BRONZE)
		hall.flat(base+U*.277+F*.091,R*.021,U*.075,COIN)
		var p:=base+U*1.23
		if i==0:
			var pivot:=p-R*.46+U*.452
			hall.arc(pivot,R,U,1.111,1.111,.137,.134,BRONZE,15,-.5*PI,0.)
			hall.bar(pivot,pivot-U*1.167,.106,.112,COIN)
			hall.bar(pivot,pivot+R*1.166,.106,.112,COIN)
			hall.bar(pivot+F*.127,pivot+F*.127+R*.92-U*.933,.075,.069,MALACHITE)
			for k in 19:
				var t:=k*PI/36.
				var v:=R*cos(t)-U*sin(t)
				hall.flat(pivot+v*1.112+F*.072,v*(.064 if k%3==0 else .03),F.cross(v)*.013,BONE)
			stars.jewel(pivot+F*.183,R*.112,U*.112,F*.079,SUN)
		elif i==1:
			hall.arc(p,R,U,.767,.767,.092,.116,BRONZE,24)
			var tilt:=(R+U*.44).normalized()
			var axis:=F.cross(tilt)
			hall.arc(p,tilt,F,.586,.586,.057,.063,COIN,16)
			hall.arc(p,axis,F,.586,.586,.062,.066,MALACHITE,16)
			hall.bar(p-axis*.84,p+axis*.84,.059,.059,BRONZE)
			stars.jewel(p,tilt*.169,axis*.271,F*.177,GLINT)
		else:
			hall.arc(p,R,U,.722,.722,.123,.114,BRONZE,20,.61,TAU-.107)
			hall.arc(p,R,U,.526,.526,.056,.075,MALACHITE,14,1.02,TAU-.19)
			hall.bar(p-U*.767,p+U*.766,.066,.059,COIN)
			hall.bar(p-R*.764,p+R*.537,.064,.059,COIN)
			for k in 8:
				var t:=k*PI*.25
				var v:=R*cos(t)+U*sin(t)
				stars.jewel(p+v*.53,R*.051,U*.054,F*.049,SUN)
			stars.jewel(p+F*.054,R*.086,U*.143,F*.083,SUN)

func summit() -> void:
	# Sighting skirt fixed to the immobile pedestal below the moving fork.
	var skirt:=SCOPE+U*1.94
	hall.arc(skirt,R,-F,1.127,1.127,.211,.098,BRONZE,24)
	for i in 36:
		var t:=i*TAU/36.
		var v:=R*cos(t)+F*sin(t)
		var x:=U.cross(v)
		if i%3==0: hall.block(skirt+v*1.024-U*.684,x*.064,U*.66,v*.063,MALACHITE)
		if i%3==0:
			hall.flat(skirt+v*1.091-U*.685,x*.017,U*.582,COIN)
			hall.block(skirt+v*1.029-U*1.3,x*.096,U*.057,v*.094,BRONZE)
		hall.flat(skirt+v*1.236,x*.021,U*.043,BONE)
	# Meridian crown and ten bronze caps above the front stair.
	var crown:=Vector3(0,9.366,-25.15)
	hall.arc(crown,R,U,.434,.434,.086,.084,BRONZE,18)
	hall.bar(crown-U*.473,crown+U*.782,.062,.056,COIN)
	stars.jewel(crown,R*.119,U*.227,F*.111,HOT)
	for s in [-1.,1.]:
		for i in 5:
			var p:=Vector3(s*(2.14+i*1.35),.658,-20.154)
			hall.flat(p,R*.376,U*.019,COIN)
			stars.jewel(p+F*.015,R*.051,U*.086,F*.038,SUN)
		# Roof seams terminate at the original amber finials. Additional
		# clerestory panes are flush with the existing octagonal band.
		var c:=Vector3(s*10.91,0.,-23.14)
		for j in 8:
			var a:=j*PI*.25
			var v:=R*sin(a)+F*cos(a)
			var x:=U.cross(v)
			var edge:=R*sin(a+PI*.125)+F*cos(a+PI*.125)
			hall.bar(c+edge*2.424+U*5.82,c+edge*1.866+U*6.985,.075,.072,BRONZE,edge)
			hall.bar(c+edge*1.866+U*6.985,c+edge*.656+U*7.467,.075,.072,COIN,edge)
			var p:=c+v*2.186+U*5.361
			hall.flat(p,x*.685,U*.218,DARK)
			for k in [-1.,0.,1.]:
				var window:Vector3=p+x*.415*k+v*.012
				stars.flat(window,x*.143,U*.11,SUN if k!=0. else HOT)
				hall.flat(window+v*.007,x*.016,U*.113,BRONZE)
