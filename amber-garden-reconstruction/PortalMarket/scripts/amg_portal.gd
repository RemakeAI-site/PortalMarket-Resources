extends RefCounted
## Root-grown portal housing. Only art; the original ray/event remains authoritative.
const ROOT := "AmberGoldenGate"
const STONE := "596553"
const SLATE := "293934"
const BRASS := "a58151"
const EDGE := "d9b477"
const BASE := Color("755238")
const IVY := Color("386549")
const RESIN := Color("bf752b")
const SPIRAL := preload("res://scripts/amg_portal_amber.gdshader")

static func build(a,frame:Node3D,q:int)->Node3D:
	var existing:=frame.get_node_or_null(ROOT) as Node3D
	if existing:
		var vortex:=existing.get_node_or_null("GoldenPollenFilm") as MeshInstance3D
		if vortex and vortex.material_override is ShaderMaterial:
			(vortex.material_override as ShaderMaterial).set_shader_parameter(&"quality",q)
		return existing
	for child:Node in frame.get_children():
		if child is Label3D and str(child.text).to_upper()=="В МАГАЗИН":child.hide()
	var gate:Node3D=a.group(frame)
	gate.name=ROOT
	var wood:=SurfaceTool.new()
	var plant:=SurfaceTool.new()
	var lacquer:=SurfaceTool.new()
	for st:SurfaceTool in [wood,plant,lacquer]:st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.,1.]:
		root_strand(wood,side,0.,.0,q)
		root_strand(wood,side,.16,.51,q)
		root_strand(wood,side,-.16,1.08,q)
		for y:float in [.115,.245,.365]:
			var width:=lerpf(1.05,.72,y/.365)
			a.part(gate,"cap",Vector3(side*1.52,y,.09),Vector3(width,.177,.93),STONE if y<.21 else "786c51",Vector3(0,side*(.21+y),0))
		a.part(gate,"cap",Vector3(side*1.66,.47,-.15),Vector3(.58,.095,.56),BRASS,Vector3(0,side*.18,0))
		_taper(wood,Vector3(side*2.50,.041,-.44),Vector3(side*1.63,.69,-.27),.14,.095,BASE,2.1,8)
		_taper(wood,Vector3(side*2.29,.028,.53),Vector3(side*1.69,.67,.26),.125,.074,BASE.darkened(.13),3.7,8)
		for i:int in (9 if q>0 else 6):
			var t:=float(i)*.111
			var b:=Vector3(side*(1.71-.46*t),.78+1.84*t,-.28+.07*sin(i*.9))
			var v:=Vector3(side*(.21+.18*sin(i)),.19+.23*cos(i*2.1),-.12-.11*cos(i*.61))
			_leaf(plant,b,b+v,IVY.lerp(Color("989649"),.42+.33*cos(i*1.71)),.09+.018*cos(i))
			if i%2==0:
				_leaf(plant,b,b+Vector3(-v.x*.7,v.y*.6,.15),Color("59784c"),.061)
			if i%3==1:
				_taper(lacquer,b+Vector3(0.,.075,-.031),b+Vector3(side*.035,.172,-.075),.049,.022,RESIN.lightened(.23),float(i),6)
		for k:int in 5:
			var p:=Vector3(side*(1.12+.08*sin(k)),.55+k*.408,-.191)
			a.part(gate,"cap",p,Vector3(.11,.048,.095),BRASS,Vector3(.40,0.,side*(.24+k*.16)))
			if k in [1,3]:a.part(gate,"gem",p+Vector3(0.,.043,-.055),Vector3(.085,.12,.064),"+c78835")
	_mesh(gate,wood,"InterlacedRoots",.86,0.)
	_mesh(gate,plant,"BurredLeafMantle",.69,.03)
	_mesh(gate,lacquer,"AmberLivingInclusions",.52,.11)
	var plinth:Vector3=Vector3(0.,2.985,-.320)
	a.box(gate,plinth,Vector3(1.37,.237,.115),SLATE)
	a.box(gate,plinth+Vector3(0.,-.111,-.062),Vector3(1.42,.022,.028),EDGE)
	for j:float in [-1.,1.]:
		a.part(gate,"gem",plinth+Vector3(j*.66,.005,-.065),Vector3(.105,.12,.034),EDGE,Vector3(0.,0.,.73))
	var label:Label3D=a.label(gate,plinth-Vector3(0.,.0,.068),"В МАГАЗИН",.0044,"f4e3bf",PI)
	label.name="ReturnToShop"
	label.font_size=39
	label.outline_size=3
	label.visibility_range_end=18.
	a.batch(gate)
	var film:=MeshInstance3D.new()
	film.name="GoldenPollenFilm"
	var plane:=QuadMesh.new()
	plane.size=Vector2(2.15,2.20)
	film.mesh=plane
	film.position=Vector3(0,1.31,-.158)
	film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass:=ShaderMaterial.new()
	glass.shader=SPIRAL
	glass.set_shader_parameter(&"quality",q)
	film.material_override=glass
	gate.add_child(film)
	return gate

static func root_strand(st:SurfaceTool,side:float,dz:float,phase:float,q:int)->void:
	var steps:=23 if q>0 else 15
	var sides:=9 if q>0 else 7
	var rings:Array[PackedVector3Array]=[]
	var colours:Array[PackedColorArray]=[]
	for i:int in steps+1:
		var t:=float(i)/steps
		var point:=_root_center(side,t,dz,phase)
		var prev:=_root_center(side,maxf(0.,t-.5/steps),dz,phase)
		var following:=_root_center(side,minf(1.,t+.5/steps),dz,phase)
		var tangent:=(following-prev).normalized()
		var v:=Vector3.FORWARD.cross(tangent).normalized()
		if v.length_squared()<.45:v=Vector3.RIGHT.cross(tangent).normalized()
		var w:=tangent.cross(v).normalized()
		var radius:=.0505+.138*pow(1.-t,1.18)+.0105*sin(t*24.+phase)
		var scroll:=phase+2.53*t
		var pigment:=BASE.lerp(Color("9a7045"),.20+.22*sin(t*PI+phase))
		var ring:=PackedVector3Array()
		var paint:=PackedColorArray()
		for j:int in sides:
			var az:=TAU*float(j)/sides
			var wave:=1.+.117*sin(scroll+az*3.)+.067*cos(az*5.-scroll*.5)
			ring.append(point+(v*cos(az)+w*sin(az))*radius*wave)
			paint.append(pigment.lightened(.10*cos(az*3.+scroll)-.065*sin(az*4.)))
		rings.append(ring)
		colours.append(paint)
	for i:int in steps:
		var here:PackedVector3Array=rings[i]
		var ahead:PackedVector3Array=rings[i+1]
		var bark:PackedColorArray=colours[i]
		var next_bark:PackedColorArray=colours[i+1]
		for j:int in sides:
			var k:=(j+1)%sides
			_root_triangle(st,here[j],here[k],ahead[k],bark[j],bark[k],next_bark[k])
			_root_triangle(st,here[j],ahead[k],ahead[j],bark[j],next_bark[k],next_bark[j])
	# The overlapping crowns hide the end grain, but both ends are sealed
	# so the reverse side stays intact from a close diagonal camera.
	for j:int in sides:
		var k:=(j+1)%sides
		_root_triangle(st,_root_center(side,0.,dz,phase),rings[0][k],rings[0][j],BASE,colours[0][k],colours[0][j])
		_root_triangle(st,_root_center(side,1.,dz,phase),rings[steps][j],rings[steps][k],BASE,colours[steps][j],colours[steps][k])

static func _root_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ia:Color,ib:Color,ic:Color)->void:
	st.set_color(ia);st.add_vertex(a)
	st.set_color(ib);st.add_vertex(b)
	st.set_color(ic);st.add_vertex(c)

static func _root_center(side:float,u:float,z:float,phase:float)->Vector3:
	# Two massive parent roots curl across a common asymmetric keystone.
	var arc:=u*1.44
	var x:=cos(arc)*1.62-.23*u*u+.058*sin(u*14.+phase)*(1.-.4*u)
	var y:=.17+2.86*sin(arc)+.083*sin(u*14.+phase)*u
	return Vector3(side*x,y,z+.13*sin(9.*u+phase)+.014*side)

static func _taper(st:SurfaceTool,p:Vector3,q:Vector3,r1:float,r2:float,c:Color,phase:float,n:int)->void:
	var axis:Vector3=(q-p).normalized()
	var v:Vector3=Vector3.FORWARD.cross(axis).normalized()
	if v.length_squared()<.45:v=Vector3.RIGHT.cross(axis).normalized()
	var w:Vector3=axis.cross(v).normalized()
	for i:int in n:
		var az:=TAU*float(i)/n
		var bz:=TAU*float(i+1)/n
		var av:=v*cos(az)+w*sin(az)
		var bv:=v*cos(bz)+w*sin(bz)
		var wave:=1.+.117*sin(phase+az*3.)+.067*cos(az*5.-phase*.5)
		var nex:=1.+.117*sin(phase+bz*3.)+.067*cos(bz*5.-phase*.5)
		var ink:=c.lightened(.10*cos(az*3.+phase)-.065*sin(az*4.))
		_tri(st,p+av*r1*wave,p+bv*r1*nex,q+bv*r2*nex,ink)
		_tri(st,p+av*r1*wave,q+bv*r2*nex,q+av*r2*wave,ink)

static func _leaf(st:SurfaceTool,p:Vector3,q:Vector3,c:Color,size:float)->void:
	var d:=q-p
	var normal:=Vector3.FORWARD.cross(d).normalized()
	var x:=p+d*.44
	var mid:=x-Vector3(0,.01,.042)
	var f:=x+normal*size
	var g:=x-normal*size*.85
	var cap:=q+Vector3(0,.023,.009)
	_tri(st,p,f,mid,c)
	_tri(st,f,cap,mid,c.lightened(.13))
	_tri(st,p,mid,g,c.darkened(.11))
	_tri(st,g,mid,cap,c)
	_tri(st,mid,mid+normal*.012,cap,c.lightened(.23))

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ink:Color)->void:
	st.set_color(ink);st.add_vertex(a)
	st.set_color(ink);st.add_vertex(b)
	st.set_color(ink);st.add_vertex(c)

static func _mesh(parent:Node3D,st:SurfaceTool,title:String,rough:float,metal:float)->void:
	st.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.name=title
	mi.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=rough
	mat.metallic=metal
	mi.material_override=mat
	parent.add_child(mi)
