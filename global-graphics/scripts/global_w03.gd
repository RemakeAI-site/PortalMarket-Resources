extends RefCounted

# Chronos / The two faces of the meridian.
# All relief is baked into indexed vertex-colour surfaces. No new lights,
# textures, physical bodies, scripts on scene nodes or per-frame updates.
const DIAL := Vector3(0, 5.3, -12)
const NAVY := Color("102b42")
const INDIGO := Color("253852")
const ENAMEL := Color("167b84")
const AQUA := Color("6bc9bc")
const BRASS := Color("bd7e46")
const GILT := Color("edb86a")
const IVORY := Color("ffdfa0")
const LIGHT := Color("ffeecc")
const OXIDE := Color("744434")

static func decorate(parent: Node3D, quality: int) -> void:
	if parent.has_node("MeridianCraft"):
		return
	var root := Node3D.new()
	root.name = "MeridianCraft"
	parent.add_child(root)
	var work = new()
	work.detail = clampi(quality, 0, 2)
	work._hands(parent.get_parent() if parent.name == "GlobalWorldVisuals" else parent)
	work._sun()
	work._finish(root, "DayDial", 0.32, 0.18)
	work._moon()
	work._finish(root, "LunarCalendar", 0.38, 0.14, true)
	work._arcade()
	work._paving()
	work._finish(root, "HoursArcade", 0.49, 0.19)

var detail: int
var origin := Vector3.ZERO
var basis := Basis.IDENTITY
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func _finish(root: Node3D, title: String, rough: float, metal: float, luminous := false) -> void:
	if vertices.is_empty(): return
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = 0.37
	if luminous:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("cddbe7")
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()

# Face vertices below are in conventional counterclockwise order.
# Godot uses clockwise winding, so reverse only the index order.
func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color, d := Vector3.INF) -> void:
	var n := basis * (b-a).cross(c-a).normalized()
	var i := vertices.size()
	vertices.append(origin+basis*a)
	vertices.append(origin+basis*b)
	vertices.append(origin+basis*c)
	normals.append(n)
	normals.append(n)
	normals.append(n)
	colors.append(tint)
	colors.append(tint)
	colors.append(tint)
	indices.append(i)
	indices.append(i+2)
	indices.append(i+1)
	if d != Vector3.INF:
		vertices.append(origin+basis*d)
		normals.append(n)
		colors.append(tint)
		indices.append(i)
		indices.append(i+3)
		indices.append(i+2)

func _spoke(a: float) -> Vector3:
	return Vector3(cos(a),sin(a),0)

# Lathed sloping lips rather than flat outlines. Two depths define the bevel.
func _lip(p: Vector3, inner: float, outer: float, rise: float, tint: Color, count: int) -> void:
	var v := Vector3.RIGHT
	var lift := Vector3.BACK*rise
	for i in count:
		var w := _spoke(TAU*(i+1)/count)
		var sheen := 0.11*sin((i+0.5)*TAU/count*3.0+0.43)
		_face(p+v*inner,p+v*outer+lift,p+w*outer+lift,tint.lightened(sheen),p+w*inner)
		v=w

func _disk(p: Vector3, radius: float, color: Color, count: int) -> void:
	var v := Vector3.RIGHT*radius
	for i in count:
		var w := _spoke(TAU*(i+1)/count)*radius
		_face(p,p+v,p+w,color)
		v=w

func _star(p: Vector3, r: float, angle: float, color: Color) -> void:
	for i in 4:
		var a := angle + i*PI*0.5
		var point := p+_spoke(a)*r*(1.0 if i%2 else 0.75)
		var middle := p + Vector3.BACK*r*0.085
		_face(p+_spoke(a-PI*0.25)*r*0.3,point,middle,color)
		_face(middle,point,p+_spoke(a+PI*0.25)*r*0.3,color.darkened(0.28))

func _hands(parent: Node) -> void:
	# Leave the hand transforms/animation and shared source materials intact.
	# Blue edges keep the hands readable even when aligned with a gold ray.
	if not parent or parent.get_child_count()==0: return
	var dial := parent.get_child(0).get_node_or_null("ChronosDial")
	if not dial: return
	var dark := StandardMaterial3D.new()
	dark.albedo_color=Color("07192b")
	dark.metallic=0.36
	dark.roughness=0.32
	var inset := StandardMaterial3D.new()
	inset.albedo_color=Color("d3fdf2")
	inset.emission_enabled=true
	inset.emission=Color("9cebd9")
	inset.emission_energy_multiplier=0.28
	inset.roughness=0.35
	for title in ["MinuteHand","HourHand"]:
		var hand := dial.get_node_or_null(title)
		if hand:
			for part in hand.get_children():
				if part is MeshInstance3D:
					part.material_override=inset if part.position.z>0.04 or part.mesh is CylinderMesh else dark

func _sun() -> void:
	# The original minute-hand tip starts at z=.385 relative to DIAL.
	# Deepest projection here is .353; the hub and Roman numbers stay clear.
	origin=DIAL
	basis=Basis.IDENTITY
	var facets := 48 if detail==0 else 72
	_lip(Vector3(0,0,0.301),0.38,0.69,0.018,GILT,24)
	_lip(Vector3(0,0,0.319),0.69,0.80,-0.035,BRASS,24)
	_lip(Vector3(0,0,0.28),0.80,2.52,0.0,NAVY,facets)
	_lip(Vector3(0,0,0.28),2.52,2.60,0.042,GILT,facets)
	_lip(Vector3(0,0,0.322),2.60,2.66,-0.034,OXIDE,facets)
	for i in 12:
		var a := i*TAU/12
		var v := _spoke(a)
		var side := _spoke(a+PI*0.5)
		var foot := v*0.65+Vector3.BACK*0.33
		var tip := v*2.39+Vector3.BACK*0.294
		var knee := v*1.17+Vector3.BACK*0.299
		var ridge := v*1.27+Vector3.BACK*0.353
		# Folded sunbeams, separated by dark radial channels.
		for s in [-1.0,1.0]:
			var edge: Vector3 = knee+side*(s*0.266)
			if s<0.0:
				_face(foot,edge,ridge,BRASS)
				_face(ridge,edge,tip,GILT)
			else:
				_face(foot,ridge,edge,GILT)
				_face(ridge,tip,edge,IVORY)
		var between := _spoke(a+PI/12)
		var pivot := between*1.22+Vector3.BACK*0.298
		var apex := between*2.38+Vector3.BACK*0.343
		var lo := _spoke(a+0.094)*1.99+Vector3.BACK*0.295
		var hi := _spoke(a+PI/6-0.094)*1.99+Vector3.BACK*0.295
		_face(pivot,lo,apex,ENAMEL)
		_face(pivot,apex,hi,Color("285d6e"))
		if detail>0:
			_star(between*1.94+Vector3.BACK*0.34,0.131,a+PI/12,AQUA)

# One lunation in eight brass bezels. The terminator is an elliptical arc:
# its offset changes continuously from new, to full, and back.
func _phase(p: Vector3, radius: float, phase: int, steps: int, tint: Color) -> void:
	if phase==0: return
	var side := 1.0 if phase<=4 else -1.0
	var factor := cos(phase*TAU/8)
	var last := p-Vector3.UP*radius
	var prev := last
	for j in range(1,steps+1):
		var a := PI*(float(j)/steps-0.5)
		var edge := p+Vector3(cos(a)*side,sin(a),0)*radius
		var cut := p+Vector3(cos(a)*side*factor,sin(a),0)*radius
		if j>1:
			if side>0: _face(prev,last,edge,tint)
			else: _face(last,prev,edge,tint)
		if j<steps:
			if side>0: _face(prev,edge,cut,tint)
			else: _face(prev,cut,edge,tint)
		prev=cut
		last=edge

func _moon() -> void:
	# The north side used to be a bare cylinder. Stay inside the clearance
	# between the back plate and the two existing load-bearing supports.
	origin=DIAL
	basis=Basis(Vector3.UP,PI)
	var n := 40 if detail==0 else 64
	_lip(Vector3(0,0,0.25),3.49,3.54,0.016,AQUA,n)
	_lip(Vector3(0,0,0.25),3.55,3.91,0.014,ENAMEL,n)
	_lip(Vector3(0,0,0.264),3.91,4.0,0.064,IVORY,n)
	_lip(Vector3(0,0,0.328),4.0,4.08,-0.076,BRASS,n)
	var count := 24 if detail==0 else 48
	for i in count:
		var v := _spoke(i*TAU/count)
		var w := Vector3(-v.y,v.x,0)
		var center := v*3.725+Vector3.BACK*0.286
		var r := 0.145 if i%(count/12)==0 else 0.083
		_face(center-w*r*0.44,center+v*r,center+w*r*0.44,GILT,center-v*r)
	var center := Vector3(0,0.57,0.259)
	_disk(center,1.655,Color("184259"),n)
	_lip(center,1.64,1.72,0.032,IVORY,n)
	_lip(center+Vector3.BACK*0.032,1.72,1.83,-0.033,BRASS,n)
	_phase(center + Vector3(-0.15,0,0.059),1.27,7,24,IVORY)
	_star(center+Vector3(0.47,0.19,0.065),0.62,0.28,LIGHT)
	for pt in [Vector3(0.03,1,0.14),Vector3(0.35,-0.74,0.17),Vector3(1,-0.28,0.09)]:
		_star(center+Vector3(pt.x,pt.y,0.052),pt.z,-0.23,AQUA)
	for j in 8:
		var a := PI*(0.106+0.788*(1.0-float(j)/7.0))
		var p := _spoke(a)*2.924+Vector3.BACK*0.25
		var k := 12 if detail==0 else 20
		_disk(p,0.389,NAVY,k)
		_lip(p,0.355,0.43,0.044,GILT,k)
		_phase(p+Vector3.BACK*0.042,0.287,j,8 if detail==0 else 12,IVORY)
	for j in 5:
		var a := PI*(1.241+j*0.1295)
		_star(_spoke(a)*2.88+Vector3.BACK*0.301,0.25 if j==2 else 0.149,a,IVORY)

	# Brass pin-joints are applied on the rear faces of the existing
	# support and crossbar, rather than adding legs on a walkable route.
	for x in [-2.7,2.7]:
		var p := Vector3(x,-1.67,1.056)
		for edge in [-0.126,0.126]:
			var v := p+Vector3(edge,-3.3,0)
			_face(v,v+Vector3.RIGHT*0.025,v+Vector3(0.025,4.76,0),BRASS,v+Vector3.UP*4.76)
		_star(p+Vector3.UP*1.35,0.169,0.0,IVORY)
		_star(p-Vector3.UP*3.06,0.161,0.0,GILT)
		_disk(p+Vector3.BACK*0.06,0.19,BRASS,12)
		_disk(p+Vector3.BACK*0.07,0.126,ENAMEL,12)
		_star(p+Vector3.BACK*0.08,0.105,0.0,LIGHT)
	for y in [-1.762,-1.608]:
		var base := Vector3(-2.542,y,1.106)
		_face(base,base+Vector3.RIGHT*5.084,base+Vector3(5.084,0.028,0),GILT,base+Vector3.UP*0.028)

# Same sloped foundation as expedition.height(). The twelve original
# broken corner blocks sit off-centre beneath their brass capitals.
func _ground(x: float, z: float) -> float:
	return 0.27*sin(x*0.53)*cos(z*0.34)+0.18*sin(z*0.56)+0.1*cos(x*0.61+z*0.46)

func _shaft(y1: float, y2: float, r1: float, r2: float, tint: Color, count: int) -> void:
	var a := PI/count
	var radial := Vector3(cos(a),0,sin(a))
	for i in count:
		a += TAU/count
		var next := Vector3(cos(a),0,sin(a))
		var ink := tint.darkened(0.13 if i%2 else 0.0)
		_face(radial*r1+Vector3.UP*y1,radial*r2+Vector3.UP*y2,next*r2+Vector3.UP*y2,ink,next*r1+Vector3.UP*y1)
		radial=next

func _pier() -> void:
	# Foundations and shaft stay inside the corresponding existing 1.07 m
	# collision square. Only the original high capitals flare outwards.
	_shaft(-0.25,0.28,0.526,0.519,INDIGO,8)
	_shaft(0.28,0.38,0.519,0.39,BRASS,8)
	_shaft(0.38,3.54,0.39,0.33,INDIGO,8)
	_shaft(3.54,3.79,0.33,0.722,ENAMEL,8)
	_shaft(3.88,4.12,0.772,0.772,NAVY,12)
	_shaft(3.84,3.88,0.749,0.772,BRASS,12)
	_shaft(4.12,4.16,0.772,0.749,GILT,12)
	if detail==0: return
	# Cloisonné panel on the inside bay faces.
	var foot := Vector3(0,0.64,0.379)
	var top := Vector3(0,3.38,0.34)
	var mid := Vector3(0,2.1,0.36)
	for s in [-1,1]:
		var side: Vector3 = Vector3.RIGHT*s*0.11
		var low := foot+Vector3.UP*0.25+side
		var high := top-Vector3.UP*0.18+side
		if s==1:
			_face(foot,low,high,ENAMEL,top)
		else:
			_face(foot,top,high,Color("206074"),low)
		_face(low,low+Vector3.RIGHT*0.029,high+Vector3.RIGHT*0.029,GILT,high)
	_star(mid+Vector3.BACK*0.018,0.145,0.0,IVORY)

# A four-metre bay has a sloping spring line: each arch is seated directly
# on its own pair of capitals, even where the terrain height diverges.
func _arch(z: float) -> void:
	var n := [6,10,12][detail] as int
	var rise := 0.57 if z==0.0 else (0.18 if absf(z)>6 else 0.0)
	var slope := (_ground(origin.x,z+2.0*basis.x.z)-_ground(origin.x,z-2.0*basis.x.z))*0.25
	var prev := PackedVector3Array()
	for i in n+1:
		var t := PI*i/n
		var cs := cos(t)
		var sn := sin(t)
		var skew := Vector3(cs,slope*cs,0)
		var lo := skew*1.58+Vector3(0,(0.89+rise)*sn,0.22)
		var hi := skew*2.00+Vector3(0,(1.30+rise)*sn,0.22)
		var notch := (hi-lo)
		var back := Vector3.FORWARD*0.44
		var now := PackedVector3Array([lo,lo+notch*0.175+Vector3.BACK*0.042,lo+notch*0.78+Vector3.BACK*0.042,hi,hi+back,lo+back])
		if i>0:
			_face(prev[0],prev[1],now[1],GILT,now[0])
			_face(prev[1],prev[2],now[2],ENAMEL if i%2 else Color("246875"),now[1])
			_face(prev[2],prev[3],now[3],BRASS,now[2])
			_face(prev[3],prev[4],now[4],INDIGO,now[3])
			_face(prev[4],prev[5],now[5],NAVY,now[4])
			_face(prev[5],prev[0],now[0],INDIGO,now[5])
		prev=now
	# Diamond centre rivet; pressed into the crown, not suspended below it.
	_star(Vector3(0,1.072+rise,0.275),0.195,0.0,IVORY)

func _arcade() -> void:
	for s in [-1.0,1.0]:
		var x: float = 8.6*s
		basis=Basis(Vector3.UP,-s*PI*0.5)
		for j in 6:
			var z := 10.0-j*4
			origin=Vector3(x,_ground(x,z),z)
			_pier()
			if j<5:
				origin=Vector3(x,4.13+0.5*(_ground(x,z)+_ground(x,z-4.0)),z-2.0)
				_arch(z-2.0)

# Original MeridianInlay paving is a non-planar pair of triangles per
# rectangle. Follow that exact diagonal, not an unsampled smooth terrain,
# so the thin brass mounts cannot intersect the painted surface.
var du := Vector3.ZERO
var dv := Vector3.ZERO
var twist := 0.0

func _tile(u: float,v: float) -> Vector3:
	return du*u + dv*v + Vector3.UP*(twist*minf(u,v))

func _paving() -> void:
	basis=Basis.IDENTITY
	for lane in [-1.0,1.0]:
		var x: float = lane*0.81-0.24
		for row in range(-23,12):
			var z := row-0.46
			var h := _ground(x,z)
			origin=Vector3(x,h+0.071,z)
			du=Vector3(0.48,_ground(x+0.48,z)-h,0)
			dv=Vector3(0,_ground(x,z+0.92)-h,0.92)
			twist=_ground(x+0.48,z+0.92)-h-du.y-dv.y
			var accent := row%3==0
			var tint := Color("71374b") if accent else Color("18545e")
			var a := _tile(0.055,0.038)
			var b := _tile(0.055,0.962)
			var c := _tile(0.945,0.962)
			var d := _tile(0.945,0.038)
			var e := _tile(0.118,0.078)
			var f := _tile(0.118,0.922)
			var g := _tile(0.882,0.922)
			var j := _tile(0.882,0.078)
			_face(a,b,f,BRASS,e)
			_face(b,c,g,BRASS.darkened(0.21),f)
			_face(c,d,j,GILT,g)
			_face(d,a,e,GILT,j)
			var mid := _tile(0.5,0.5)+Vector3.UP*0.005
			_face(e,f,mid,tint)
			_face(f,g,mid,tint.darkened(0.12))
			_face(g,j,mid,tint.lightened(0.07))
			_face(j,e,mid,tint.darkened(0.23))
			if accent:
				var lift := Vector3.UP*0.015
				var left := _tile(0.21,0.5)+lift
				var top := _tile(0.5,0.818)+lift
				var right := _tile(0.79,0.5)+lift
				var bottom := _tile(0.5,0.182)+lift
				_face(left,top,bottom,IVORY)
				_face(bottom,top,right,BRASS)
