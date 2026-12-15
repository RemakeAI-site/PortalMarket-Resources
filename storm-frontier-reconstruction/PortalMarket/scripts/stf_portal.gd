extends RefCounted
## Insulated fictitious portal workshop housing. Keep the ordinary portal
## membrane/raycast and one tap return; no real electrics or weather condition.
const COAL:="28303b"
const ENAMEL:="2d464c"
const BRASS:="b38c5d"
const STEEL:="657581"
const IVORY:="ded9c1"
const STONE:="363b44"
const SHAPES: Array[Vector2]=[
	Vector2(-1.72,.24),Vector2(-1.72,1.52),Vector2(-1.37,2.60),
	Vector2(-.83,3.04),Vector2(.83,3.04),Vector2(1.37,2.60),
	Vector2(1.72,1.52),Vector2(1.72,.24)
]
const SURFACES: Array[Color]=[
	Color("535a65"),Color("737d81"),Color("928479"),Color("687779"),
	Color("928479"),Color("737d81"),Color("535a65")
]
static func build(a,frame:Node3D,q:int)->void:
	var gate:Node3D=a.group(frame)
	gate.name="StormEarthenGate"
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in range(SHAPES.size()-1):
		_link(st,SHAPES[i],SHAPES[i+1],SURFACES[i])
	st.generate_normals()
	var cast:=MeshInstance3D.new()
	cast.name="ChamferedWindCage"
	cast.mesh=st.commit()
	var metallic:=StandardMaterial3D.new()
	metallic.vertex_color_use_as_albedo=true
	metallic.vertex_color_is_srgb=true
	metallic.metallic=.61
	metallic.roughness=.47
	metallic.cull_mode=BaseMaterial3D.CULL_DISABLED
	cast.material_override=metallic
	gate.add_child(cast)
	for side:float in [-1.,1.]:
		var x:=side*1.73
		a.part(gate,"cap",Vector3(x,.118,0),Vector3(1.16,.237,1.32),STONE,Vector3(0,side*.13,0))
		a.part(gate,"cap",Vector3(x,.261,0),Vector3(.854,.158,.96),COAL,Vector3(0,-side*.08,0))
		a.box(gate,Vector3(x,.362,0),Vector3(.69,.067,.78),BRASS)
		a.solid(gate,Vector3(x,.39,0),Vector3(.55,.78,.70))
		# The rear braces tie to the footing visibly from the valley below.
		for z:float in [-.29,.29]:
			var low:=Vector3(side*2.15,.269,z)
			var high:=Vector3(side*1.62,1.129,z)
			a.beam(gate,low,high,.111,COAL)
			a.beam(gate,low+Vector3(0,.022,-.067),high+Vector3(0,.022,-.067),.048,BRASS)
			a.box(gate,low,Vector3(.202,.068,.207),STEEL)
		a.tube(gate,Vector3(x,.81,-.40),Vector3(.185,.607,.185),COAL)
		for j:int in (6 if q>0 else 4):
			var u:float=float(j)/float(5 if q>0 else 3)
			var r:float=.36+.045*sin(u*PI)
			a.part(gate,"cap",Vector3(x,.55+.521*u,-.40),Vector3(r,.061,r),IVORY if j%2==0 else "9caab0",Vector3(0,u*.28,0))
		a.tube(gate,Vector3(x,1.133,-.40),Vector3(.158,.159,.159),BRASS)
		for direction:float in [-1.,1.]:
			var p:=Vector3(x,.48,direction*.479)
			a.box(gate,p,Vector3(.498,.155,.029),ENAMEL)
			for j:int in 5:
				var fx:=x-.167+j*.082
				a.box(gate,Vector3(fx,.485,direction*.50),Vector3(.041,.032,.012),"d5b66d" if j%2==0 else "6f7980",Vector3(0,0,.49))
			if q>0:
				for tx:float in [-.207,.207]:
					a.part(gate,"cap",Vector3(p.x+tx,p.y+.049,direction*.507),Vector3(.040,.024,.041),BRASS,Vector3(PI*.5,0,0))
		var cable:=PackedVector3Array([Vector3(x,1.095,-.51),Vector3(side*2.02,.92,-.55),Vector3(side*2.19,.408,-.55),Vector3(side*2.54,.195,-.548),Vector3(side*2.91,.198,-.543)])
		for j:int in range(cable.size()-1):
			a.beam(gate,cable[j],cable[j+1],.044,COAL)
			a.beam(gate,cable[j]+Vector3(0,-.071,.053),cable[j+1]+Vector3(0,-.071,.053),.028,ENAMEL)
		a.part(gate,"cap",cable[4]-Vector3(0,.106,0),Vector3(.324,.164,.292),STONE)
		for j:int in (5 if q>0 else 3):
			var f:float=float(j)/float(4 if q>0 else 2)
			var t:=Vector3(side*lerpf(1.57,.96,f),lerpf(1.64,2.68,f),-.327)
			a.box(gate,t,Vector3(.096,.056,.043),"+65bdd1" if j%2==0 else "9db2b6")
	a.box(gate,Vector3(0,2.960,-.393),Vector3(1.32,.219,.098),COAL)
	a.box(gate,Vector3(0,2.864,-.451),Vector3(1.26,.012,.022),BRASS)
	var label:Label3D=a.label(gate,Vector3(0,2.966,-.462),"В МАГАЗИН",.00435,"f7f2d9",PI)
	label.font_size=38
	label.outline_size=3
	label.visibility_range_end=16
	a.box(gate,Vector3(0,3.045,.326),Vector3(.58,.066,.094),ENAMEL)
	for j:int in 3:
		a.box(gate,Vector3((j-1)*.14,3.05,.378),Vector3(.067,.029,.018),"+88c9dd" if j<2 else "cfac71")
	a.batch(gate)

static func _link(st:SurfaceTool,from:Vector2,to:Vector2,c:Color)->void:
	var unit:Vector2=(to-from).normalized()
	var cross_:Vector2=Vector2(-unit.y,unit.x)
	var lo:=from+.016*unit
	var hi:=to-.016*unit
	var pat: Array[Vector2]=[Vector2(-.185,-.239),Vector2(-.122,-.298),Vector2(.104,-.298),Vector2(.166,-.226),Vector2(.166,.247),Vector2(.097,.315),Vector2(-.109,.315),Vector2(-.185,.239)]
	var a:=PackedVector3Array()
	var b:=PackedVector3Array()
	for u:Vector2 in pat:
		a.append(Vector3(lo.x+cross_.x*u.x,lo.y+cross_.y*u.x,u.y))
		b.append(Vector3(hi.x+cross_.x*u.x,hi.y+cross_.y*u.x,u.y))
	for j:int in 8:
		var k:=posmod(j+1,8)
		var tone:=c.lightened(.11 if j%2==0 else -.035)
		_quad(st,a[j],a[k],b[k],b[j],tone)
		if j>0 and j<7:
			_tri(st,a[0],a[j+1],a[j],c.darkened(.24))
			_tri(st,b[0],b[j],b[j+1],c.darkened(.18))

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	for p:Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color)->void:
	_tri(st,a,b,c,tint)
	_tri(st,a,c,d,tint)
