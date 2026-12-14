extends RefCounted

# Хронос / Палата мер. Visual layer only. Existing gates, the two time
# volumes, map markers, deposit transforms and the old motors remain intact.
# The regulator hangs between the observatory and gear archive, not over
# the approach to the journal. Both stations use the same physical datum.
const CENTERS := [Vector2(-6.5, -18.5), Vector2(6.5, -18.5)]
const INK := Color("102038")
const SLATE := Color("384561")
const GLAZE := Color("17516a")
const VERDIGRIS := Color("20858b")
const TURQUOISE := Color("5ec4b8")
const ROSE := Color("853b54")
const OXIDE := Color("9d5346")
const BRASS := Color("d98b48")
const GOLD := Color("ffcd77")
const CREAM := Color("ffe6ae")
const PEARL := Color("c2ffeb")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

var detail: int
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var metal := StandardMaterial3D.new()
var uvs := PackedVector2Array()

static func build(root: Node3D, app, quality: int) -> void:
	if app != null and int(app.s.world)!=3: return
	if not is_instance_valid(root) or root.has_node("BureauOfMeasures"):
		return
	var chamber := Node3D.new()
	chamber.name = "BureauOfMeasures"
	root.add_child(chamber)
	var maker = new()
	maker.detail = clampi(quality, 0, 2)
	maker.metal.resource_name = "Chronos · brushed brass and cloisonné"
	maker.metal.vertex_color_use_as_albedo = true
	if maker.detail > 0:
		# Reuse the current world's satin wash; planar UVs are baked per facet.
		maker.metal.albedo_texture = load("res://portal_surfaces/textures/field_finish/metal_tone.png")
		maker.metal.emission_enabled = true
		maker.metal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		maker.metal.emission = Color("ffe6be")
		maker.metal.emission_energy_multiplier = 0.091
	maker.metal.roughness = 0.48
	maker.metal.metallic = 0.16
	maker.metal.metallic_specular = 0.37
	maker.metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	maker._south()
	maker._study()
	maker._commit(chamber, "BellFoundry")
	maker._bridge()
	maker._observatory()
	maker._archives()
	maker._commit(chamber, "MeridianBridge")
	maker._calibration()
	maker._crosswalk()
	maker._commit(chamber, "MeasuringFloor")
	maker._gardens(app.level if app!=null and is_instance_valid(app.level) else root)
	maker._commit(chamber, "CopperTerraces")
	maker._skyline()
	maker._commit(chamber, "WatershedTowers")
	maker._pendulum()
	maker._commit(chamber, "TransitPendulum", Vector3(0, 6.32, -25.42))

func _commit(parent: Node3D, title: String, pivot := Vector3.ZERO) -> void:
	if vertices.is_empty(): return
	var shape := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vertices
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = indices
	if detail>0: a[Mesh.ARRAY_TEX_UV] = uvs
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.position = pivot
	m.name = title
	m.material_override = metal
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
	uvs = PackedVector2Array()

# Face vertices read counterclockwise; indices use Godot winding.
func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color, d := Vector3.INF) -> void:
	var n := (b - a).cross(c - a).normalized()
	if detail>0:
		var u := Z if absf(n.x) > maxf(absf(n.z),absf(n.y)) else X
		var v := Z if absf(n.y) >= maxf(absf(n.z),absf(n.x)) else Y
		u *= 0.63
		v *= 0.83
		uvs.append(Vector2(a.dot(u),a.dot(v)))
		uvs.append(Vector2(b.dot(u),b.dot(v)))
		uvs.append(Vector2(c.dot(u),c.dot(v)))
		if d!=Vector3.INF: uvs.append(Vector2(d.dot(u),d.dot(v)))
	var i := vertices.size()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	normals.append(n)
	normals.append(n)
	normals.append(n)
	colors.append(tint)
	colors.append(tint)
	colors.append(tint)
	indices.append(i)
	indices.append(i + 2)
	indices.append(i + 1)
	if d != Vector3.INF:
		vertices.append(d)
		normals.append(n)
		colors.append(tint)
		indices.append(i)
		indices.append(i + 3)
		indices.append(i + 2)

# A cross-section swept from a to b. u and v are its two half-vectors.
func _section(a: Vector3, b: Vector3, u: Vector3, v: Vector3, tint: Color, taper := 1.0, ends := false) -> void:
	var f := u + v
	var r := u - v
	_face(a+f, a-r, b-r*taper, tint, b+f*taper)
	_face(a-r, a-f, b-f*taper, tint.darkened(0.13), b-r*taper)
	_face(a-f, a+r, b+r*taper, tint, b-f*taper)
	_face(a+r, a+f, b+f*taper, tint.lightened(0.05), b+r*taper)
	if ends:
		_face(a+f, a+r, a-f, tint.darkened(0.2), a-r)
		_face(b+f*taper, b-r*taper, b-f*taper, tint.lightened(0.1), b+r*taper)

func _bar(a: Vector3, b: Vector3, w: float, d: float, tint: Color, taper := 1.0, close := false) -> void:
	var axis := (b - a).normalized()
	var across := (Z if absf(axis.z)<0.96 else X).cross(axis).normalized()
	_section(a, b, across * (w * 0.5), axis.cross(across) * (d * 0.5), tint, taper, close)

func _spoke(t: float) -> Vector3:
	return Vector3(cos(t), sin(t), 0)

func _radial(t: float) -> Vector3:
	return Vector3(cos(t), 0, sin(t))

# Hollow, bevelled fret, not a polyline. Also used for the domed windows.
func _rim(p: Vector3, radius: float, width: float, tint: Color, n: int, rise := 0.0, u := X, v := Y, start := 0.0, sweep := TAU) -> void:
	var f := u.cross(v).normalized() * rise
	var a := u*cos(start) + v*sin(start)
	for i in n:
		var t := start + sweep * float(i+1) / n
		var b := u*cos(t) + v*sin(t)
		_face(p+a*(radius-width), p+a*radius+f, p+b*radius+f, tint.darkened(0.075+0.075*cos(t*3.0)), p+b*(radius-width))
		a=b

func _shell(p: Vector3, r0: float, r1: float, h: float, tint: Color, n: int, axis := Y, u := X) -> void:
	var v := u.cross(axis)
	var a := u
	for i in n:
		var t := TAU * float(i+1) / n
		var b := u*cos(t) + v*sin(t)
		_face(p+a*r0, p+a*r1+axis*h, p+b*r1+axis*h, tint.darkened(0.04 if i%2 else 0.0), p+b*r0)
		a=b

func _gem(p: Vector3, r: float, h: float, tint: Color, count := 5) -> void:
	var a := p + X*r
	for i in count:
		var b := p + _radial(TAU * float(i+1) / count) * r
		_face(a,p+Y*h*0.52,b,tint.lightened(0.1 if i%2 else 0.0))
		_face(b,p-Y*h*0.48,a,tint.darkened(0.06 if i%2 else 0.18))
		a=b

func _rosette(p: Vector3, r: float, tint: Color, count := 8) -> void:
	for i in count:
		var t := TAU*float(i)/count
		var top := p + _spoke(t)*r*(0.66 if i%2 else 1.0)
		var center := p + Z*r*0.23
		_face(center, p+_spoke(t-PI/count)*r*0.35, top, tint)
		_face(center, top, p+_spoke(t+PI/count)*r*0.35, tint.darkened(0.25))

func _surface(x: float, z: float) -> float:
	return 0.27*sin(x*0.53)*cos(z*0.34) + 0.18*sin(z*0.56) + 0.1*cos(x*0.61+z*0.46)

# The floor is two triangles per metre. Sample the shipped triangle diagonal
# instead of the analytical wave, so thin radial marquetry stays above it.
func _ground(p: Vector2, lift: float) -> Vector3:
	var x := floorf(p.x)
	var z := floorf(p.y)
	var u := p.x-x
	var v := p.y-z
	var y := (1.0-maxf(u,v))*_surface(x,z)+minf(u,v)*_surface(x+1.0,z+1.0)
	if u>v: y += (u-v)*_surface(x+1.0,z)
	else: y += (v-u)*_surface(x,z+1.0)
	return Vector3(p.x, y+lift, p.y)

# Two musical registers grow from the capitals beside the old clock.
# Their high clear spans preserve the axial view and both walkable time rings.
func _south() -> void:
	for s: float in [-1.0,1.0]:
		var inner := Vector3(3.13*s, 4.12+_surface(3.13*s,-1.7), -1.7)
		var outer := Vector3(8.6*s, 4.03+_surface(8.6*s,-2), -2)
		var span := outer-inner
		var volute := inner.lerp(outer,0.5)
		var n := 10 if detail==0 else (14 if detail==1 else 20)
		var p := inner
		var color := VERDIGRIS if s<0 else ROSE
		for i in n:
			var t := PI*float(i+1)/n
			var q := volute-span*(cos(t)*0.5)+Y*(1.64*sin(t))
			_bar(p,q,0.28,0.37,GLAZE if i%2 else INK)
			_bar(p+Z*0.209,q+Z*0.209,0.12,0.058,BRASS if i%2 else GOLD)
			p=q
		_bar(inner+Y*0.06,outer+Y*0.06,0.12,0.26,OXIDE)
		_bar(inner+Y*0.152,outer+Y*0.152,0.061,0.31,GOLD)
		var pivot := volute+Y*0.16
		for j in 9:
			var t := PI*float(j+1)/10.0
			var q := volute-span*(cos(t)*0.49)+Y*(1.58*sin(t))
			var m := q.lerp(pivot,0.24)
			var cut := (q-pivot).normalized().cross(Z)*0.118
			_face(pivot,m-cut,q,color,m+cut)
			_bar(pivot+Z*0.052,q+Z*0.052,0.061,0.082,BRASS)
		_rim(pivot+Z*0.12,0.56,0.105,GOLD,14,0.092,X,Y,0,PI)
		_rosette(pivot+Z*0.22,0.36,PEARL)
		for j in range(-2,3):
			if detail==0 and j%2!=0: continue
			var length := 0.53+0.185*(2-absi(j))
			var mount := volute+span*(j*0.123)
			var end := mount-Y*length
			_bar(mount,end,0.045,0.06,BRASS)
			_shell(end,0.109,0.075,0.29,color,6)
			_shell(end-Y*0.12,0.163,0.109,0.12,GOLD,6)
			_gem(end-Y*0.14,0.057,0.2,CREAM,4)
	# West gallery: staggered organ pipes provide resonators for five pendulums.
	var west := Vector3(-19.1, _surface(-19.1,-1.3)+4.58, -3.72)
	for j in range(-5,6):
		var h := 0.62+0.34*absi(j)
		var p := west+X*(0.515*j)
		_shell(p,0.209,0.181,h,GLAZE if absi(j)%2 else VERDIGRIS,7)
		_shell(p+Y*h,0.181,0.237,0.092,GOLD,7)
		if detail>0:
			var m := p+Y*(h-0.31)+Z*0.185
			_bar(m-X*0.096,m+X*0.096,0.106,0.046,INK)
			_bar(m-X*0.102+Y*0.075,m+X*0.102+Y*0.075,0.041,0.057,GOLD)
	_rim(west+Z*0.97,2.44,0.078,GOLD,24,0.058,X,Y,0,PI)
	_rim(west+Z*0.94,2.26,0.104,ROSE,24,0.089,X,Y,0,PI)
	_astrolabe(west+Vector3(0,1.05,1.17),1.01)
	# East court: the original sun now sits at the focus of a graduated quadrant.
	var east := Vector3(19.2, _surface(19.2,-0.6)+3.0, -4.12)
	_rim(east,3.16,0.29,ROSE,32,0.13,X,Y,0,PI)
	_rim(east+Z*0.132,3.21,0.073,GOLD,32,-0.061,X,Y,0,PI)
	_rim(east,2.85,0.069,BRASS,32,0.015,X,Y,0,PI)
	for s: float in [-1.0,1.0]:
		var pier := east+Vector3(3.22*s,-0.39,0.57)
		_bar(pier,east+X*(s*3.015),0.29,0.28,BRASS,0.7)
	for i in range(1,24):
		if detail==0 and i%2!=0: continue
		var ray := _spoke(PI*i/24)
		var major := i%4==0
		var base := east+Z*0.155
		_bar(base+ray*3.13,base+ray*(2.62 if major else 2.92),0.104 if major else 0.044,0.081,CREAM)
		if major:
			var tip := east+ray*2.49
			_bar(east+ray*0.38, east+ray*2.83, 0.051, 0.093, GOLD)
			var shoulder := east+ray*1.72
			var side := Z.cross(ray)*0.21
			_face(east+ray*0.78,shoulder-side,tip,VERDIGRIS)
			_face(tip,shoulder+side,east+ray*0.78,GLAZE)
	_bar(east+Vector3(-1.51,-0.987,0.27),east+Vector3(2.58,1.686,0.27),0.092,0.112,GOLD)
	_gem(east+Vector3(2.58,1.686,0.27),0.145,0.41,CREAM)

# The womb, offset ecliptic, rete and alidade of a planispheric astrolabe.
# The continuous cutouts between the spokes keep the sunset visible.
func _astrolabe(p: Vector3, r: float) -> void:
	var n := 24 if detail==0 else (36 if detail==1 else 48)
	_rim(p-Z*r*0.082,r,r*0.15,INK,n,r*0.074)
	_rim(p,r,r*0.039,GOLD,n,-r*0.03)
	_rim(p,r*0.86,r*0.048,BRASS,n,r*0.054)
	_rim(p+Y*r*0.193,r*0.607,r*0.055,VERDIGRIS,n,r*0.058)
	_rim(p-Y*r*0.283,r*0.538,r*0.045,GOLD,n,r*0.041)
	_rim(p+Y*r*1.08,r*0.136,r*0.048,BRASS,14,r*0.03)
	for i in 12:
		var ray := _spoke(TAU*i/12)
		var m := p+Z*(r*0.018)
		_bar(m+ray*r*0.86,m+ray*r*0.956,0.044*r,0.049*r,CREAM)
		if i%3==0:
			_bar(m+ray*r*0.12,m+ray*r*0.836,0.045*r,0.047*r,BRASS)
		elif detail>0:
			_rosette(m+ray*r*0.718,r*0.086,CREAM,4)
	var axis := _spoke(0.61)
	var q := p+Z*r*0.121
	_bar(q-axis*r*0.935,q+axis*r*0.938,0.074*r,0.077*r,GOLD,0.57,true)
	_rosette(q+Z*r*0.052,r*0.284,PEARL)
	_gem(q+Z*r*0.126,r*0.079,r*0.207,GOLD)

# Calibrated aqueduct with open spandrels; rests on the existing east capital
# of the observatory and west pilaster of the clockmaker's archive.
func _bridge() -> void:
	var left := Vector3(-4.84,3.19,-25.99)
	var right := Vector3(5.62,3.85,-26.64)
	var top := 6.05
	var n := 12 if detail==0 else (16 if detail==1 else 24)
	for end in [left,right]:
		_shell(end,0.42,0.3,top-end.y,GLAZE,8)
		for h in [end.y+0.21,top-0.45,top]:
			_shell(Vector3(end.x,h,end.z),0.44,0.423,0.124,GOLD,8)
		var tower := Vector3(end.x,top+0.1,end.z)
		_shell(tower,0.31,0.164,1.36,INK,8)
		_shell(tower+Y*1.355,0.217,0.119,0.21,GOLD,8)
		_gem(tower+Y*1.89,0.206,0.71,TURQUOISE,6)
	var a := Vector3(left.x,top,left.z)
	var b := Vector3(right.x,top,right.z)
	_bar(a,b,0.273,0.96,INK)
	_bar(a+Y*0.148,b+Y*0.148,0.088,1.07,BRASS)
	for s: float in [-1.0,1.0]:
		var delta := Vector3(0,0.855,0.453*s)
		_bar(a+delta,b+delta,0.076,0.084,GOLD)
		for i in range(1,16,2 if detail==0 else 1):
			var foot := a.lerp(b,float(i)/16.0)+Z*(0.453*s)
			_bar(foot+Y*0.16,foot+Y*0.86,0.071,0.081,GLAZE if i%2 else GOLD)
			if i%2 and detail==2:
				_rim(foot+Y*0.522,0.297,0.031,BRASS,10,0.026)
	var p := left
	for i in n:
		var t := PI*float(i+1)/n
		var k := 0.5-0.5*cos(t)
		var q := left.lerp(right,k)
		q.y = lerpf(q.y,top-0.37,sin(t))
		_bar(p,q,0.457,0.632,SLATE if i%2 else GLAZE)
		for s: float in [-1.0,1.0]:
			var ledge := Z*0.346*s
			_bar(p+ledge,q+ledge,0.139,0.101,GOLD if i%2 else BRASS)
		if i%2 and q.y<top-0.78:
			var foot := Vector3(q.x,top-0.08,q.z)
			_bar(q,foot,0.104,0.185,GLAZE)
			_gem(foot.lerp(q,0.5),0.146,minf(0.83,top-q.y-0.34),TURQUOISE,4)
		p=q
	# Forward bearing for the movable pendulum.
	_bar(Vector3(0,6.32,-26.48),Vector3(0,6.32,-25.43),0.54,0.45,INK)
	_astrolabe(Vector3(0,7.77,-25.75),1.34)
	for s: float in [-1.0,1.0]:
		_bar(Vector3(s*2.66,6.17,-26.23),Vector3(s*0.91,8.68,-25.79),0.121,0.134,BRASS)
		_gem(Vector3(s*2.66,6.94,-25.8),0.093,0.28,CREAM,4)

# Model space zero is the shaft, so motion can follow the existing game clock.
func _pendulum() -> void:
	var bob := Vector3(0,-2.36,0)
	_shell(-Z*0.144,0.294,0.244,0.291,BRASS,12,Z)
	_rim(Z*0.145,0.245,0.132,GOLD,16,0.044)
	_gem(Z*0.187,0.116,0.246,PEARL)
	for s: float in [-1.0,1.0]:
		_bar(X*s*0.123,bob+X*s*0.171,0.074,0.121,GOLD)
	_bar(-Y*0.215,bob,0.069,0.073,VERDIGRIS)
	_shell(bob-Z*0.11,0.697,0.697,0.22,OXIDE,24,Z)
	for s: float in [-1.0,1.0]:
		_rim(bob+Z*s*0.11,0.7,0.152,GOLD,24,-0.074*s)
		_rim(bob+Z*s*0.11,0.553,0.32,GLAZE,24,0.019*s)
		_rim(bob+Z*s*0.134,0.46,0.048,TURQUOISE,24,0.013*s)
	_rosette(bob+Z*0.158,0.477,CREAM)
	_gem(bob,0.253,0.471,PEARL,8)
	_gem(bob-Y*0.8,0.133,0.455,GOLD)

func _observatory() -> void:
	var base := Vector3(-8.1, _surface(-8.1,-24.6), -25.99)
	var spring := base+Y*3.59
	var n := 24 if detail==0 else (36 if detail==1 else 48)
	_shell(spring-Y*0.384,3.162,3.29,0.22,GLAZE,n)
	_shell(spring-Y*0.174,3.292,3.373,0.087,GOLD,n)
	_shell(spring-Y*0.4,3.092,3.179,0.071,BRASS,n)
	# Retracted copper shutters leave three open sight lines over the orrery.
	var segments := 4 if detail==0 else 7
	for i in 8:
		var t := TAU*float(i)/8
		var mid := _radial(t+PI*0.125)
		var p := spring+mid*3.263-Y*0.237
		_gem(p,0.129,0.319,PEARL if i%2 else GOLD)
		if i in [1,2,5]: continue
		var a := _radial(t+0.013)
		var b := _radial(t+PI*0.25-0.013)
		var c := mid*1.015
		var start := 3.265
		var h := 0.0
		for j in segments:
			var theta := (j+1)*1.44/segments
			var end := 3.265*cos(theta)
			var y := 2.213*sin(theta)
			var q := spring+Y*h
			var w := spring+Y*y
			var tint := VERDIGRIS if (i+j)%3 else GLAZE
			_face(q+a*start,w+a*end,w+c*end,tint,q+c*start)
			_face(q+c*start,w+c*end,w+b*end,tint.darkened(0.127),q+b*start)
			if detail==2: _bar(q+c*start,w+c*end,0.055,0.058,BRASS)
			start=end
			h=y
	# Split trunnions and an angled brass refractor with finder and lens.
	var mount := spring+Y*2.17
	_shell(mount,0.608,0.478,0.231,GLAZE,16)
	_shell(mount+Y*0.224,0.538,0.538,0.1,GOLD,16)
	var hub := mount+Y*0.88
	var axis := Vector3(-0.818,0.492,0.299).normalized()
	var normal := Y.cross(axis).normalized()
	var orth := axis.cross(normal)
	for s: float in [-1.0,1.0]:
		var delta: Vector3 = normal*0.337*s
		_bar(mount+delta,hub+delta,0.232,0.181,GLAZE)
		_shell(hub+delta,0.24,0.179,0.23,BRASS,10,normal*s,axis)
	var lens := hub+axis*2.51
	_shell(hub-axis*1.53,0.137,0.265,1.42,OXIDE,14,axis,normal)
	_shell(hub-axis*0.18,0.273,0.432,2.38,GLAZE,16,axis,normal)
	_shell(hub+axis*2.16,0.475,0.487,0.35,BRASS,16,axis,normal)
	_rim(lens,0.487,0.069,GOLD,16,0.079,normal,orth)
	_rim(lens,0.421,0.284,TURQUOISE,16,-0.063,normal,orth)
	_rim(lens+axis*0.009,0.15,0.1,PEARL,16,0.0,normal,orth)
	for k: float in [-1.57,-0.78,0.61,1.85]:
		var r := 0.19+0.074*(k+1.57)
		_shell(hub+axis*k,r,r,0.113,GOLD,14,axis,normal)
	if detail>0:
		var small := hub+orth*0.551-axis*0.705
		_shell(small,0.062,0.091,1.38,BRASS,8,axis,normal)
		for f in [0.196,1.19]:
			_bar(small+axis*f,small+axis*f-orth*0.381,0.063,0.089,GOLD)
	# Engraved pedestal laminations below the moving arms.
	_shell(base+Y*0.231,1.511,1.368,0.261,GLAZE,20)
	_shell(base+Y*0.481,1.378,1.255,0.107,GOLD,20)
	_shell(base+Y*0.689,0.91,0.68,0.23,ROSE,16)

func _archives() -> void:
	var base := Vector3(9.1, _surface(9.1,-24.6)+3.691, -26.91)
	# Shingled hip roof above the gear cases, backed by an open bell loft.
	for side: float in [-1.0,1.0]:
		var eave := base+Z*(0.804*side)
		for i in 14:
			var x := (i-7.0)*0.555
			var u := base+X*x+Y*1.28
			var v := eave+X*x
			_face(v,v+X*0.555,u+X*0.555,ROSE if i%2 else OXIDE,u)
			if detail>0: _bar(v,u,0.041,0.055,BRASS)
		_bar(eave-X*3.94,eave+X*3.94,0.147,0.117,GOLD,1.0,true)
	_bar(base+Y*1.29-X*3.97,base+Y*1.29+X*3.97,0.157,0.21,BRASS,1.0,true)
	var loft := base+Y*1.19
	for side: float in [-1.0,1.0]:
		var post := loft+X*(1.189*side)
		_bar(post,post+Y*2.05,0.285,0.663,INK)
		_bar(post+Z*0.348,post+Z*0.348+Y*2.05,0.083,0.067,GOLD)
		_bar(post+Y*1.91,loft+Y*2.78,0.17,0.736,GLAZE)
		_bar(post+Y*1.998+Z*0.411,loft+Y*2.87+Z*0.411,0.122,0.094,GOLD)
		_bar(post+Y*1.39,loft+X*(3.25*side),0.161,0.213,BRASS)
		_gem(loft+X*(3.401*side)+Y*0.126,0.207,0.792,CREAM,6)
	_bar(loft-X*1.29+Y*1.88,loft+X*1.29+Y*1.88,0.16,0.611,BRASS)
	# A flared cast bell, with a clapper visible below the rim.
	var lip := loft+Y*0.391
	_shell(lip,0.803,0.742,0.131,GOLD,16)
	_shell(lip+Y*0.13,0.745,0.542,0.276,BRASS,16)
	_shell(lip+Y*0.406,0.543,0.445,0.669,OXIDE,16)
	_shell(lip+Y*1.061,0.454,0.237,0.165,GOLD,16)
	_shell(lip+Y*1.22,0.236,0.161,0.201,BRASS,12)
	_gem(lip-Y*0.114,0.159,0.463,GOLD,6)
	_gem(loft+Y*3.09,0.161,0.861,CREAM,6)
	if detail>0:
		for i in 10:
			var dir := _radial(i*TAU/10)
			_gem(lip+dir*0.503+Y*0.747,0.057,0.169,GOLD,4)

# Twin brass sockets. Central clearance belongs to each real station; no
# labels, links, or interaction shapes are created by the visual layer.
func _calibration() -> void:
	var n := 24 if detail==0 else (36 if detail==1 else 48)
	for center: Vector2 in CENTERS:
		var tint := VERDIGRIS if center.x<0 else ROSE
		var a := Vector2.RIGHT
		for i in n:
			var b := Vector2.from_angle((i+1)*TAU/n)
			var lo := _ground(center+a*0.424,0.032)
			var hi := _ground(center+b*0.424,0.032)
			var e := _ground(center+a*0.812,0.041)
			var f := _ground(center+b*0.812,0.041)
			_face(lo,hi,f,tint if (i/(n/12))%2 else INK,e)
			var r := _ground(center+a*0.899,0.034)
			var s := _ground(center+b*0.899,0.034)
			_face(e,f,s,BRASS if i%2 else GOLD,r)
			if i%(n/12)==0:
				var p := a.orthogonal()
				var inner := _ground(center+a*0.491,0.057)
				var outer := _ground(center+a*0.79,0.059)
				var m := _ground(center+a*0.671-p*0.073,0.061)
				var w := _ground(center+a*0.671+p*0.073,0.061)
				_face(inner,w,outer,CREAM if i%(n/4)==0 else GOLD,m)
			a=b
		# The horizontal measuring scale stops at the original central inlay.
		var sign_x := signf(center.x)
		for i in 12:
			var x := (1.281+0.357*i)*sign_x
			var reach := 0.249 if i%3==0 else 0.101
			var z := center.y
			var u := _ground(Vector2(x,z-reach),0.038)
			var v := _ground(Vector2(x,z+reach),0.038)
			_face(u,v,v+X*0.062,CREAM if i%3==0 else BRASS,u+X*0.062)
			for s: float in [-1.0,1.0]:
				var line := z+s*0.304
				var m := _ground(Vector2(x,line),0.039)
				var p := _ground(Vector2(x+0.329*sign_x,line),0.039)
				_face(m,p,p+Z*0.045,GOLD,m+Z*0.045)

# The transverse enamel path has a different diagonal on each stone.
# Set the brass scoring to the actual facets, never intersecting the bevel.
func _crosswalk() -> void:
	for s: float in [-1.0,1.0]:
		for i in range(2,20):
			if detail==0 and i%3: continue
			var x := i*s
			var a := Vector3(x-0.455,_surface(x-0.455,0.815)+0.072,0.815)
			var b := Vector3(x-0.455,_surface(x-0.455,1.485)+0.072,1.485)
			var c := Vector3(x+0.455,_surface(x+0.455,1.485)+0.072,1.485)
			var d := Vector3(x+0.455,_surface(x+0.455,0.815)+0.072,0.815)
			var m := (a+c)*0.5
			var e := m.lerp(a,0.89)
			var f := m.lerp(b,0.89)
			var g := m.lerp(c,0.89)
			var h := m.lerp(d,0.89)
			_face(a,b,f,BRASS,e)
			_face(b,c,g,BRASS,f)
			_face(c,d,h,GOLD,g)
			_face(d,a,e,GOLD,h)
			var left := (e+f)*0.5
			var right := (g+h)*0.5
			var top := (f+g)*0.5
			var low := (e+h)*0.5
			_face(m,left,top,OXIDE if i%3==0 else GLAZE)
			_face(m,right,low,ROSE if i%3==0 else VERDIGRIS)
			if i%3==0:
				var p := m+Y*0.012
				_face(p,left.lerp(p,0.47),top.lerp(p,0.46),GOLD)
				_face(p,right.lerp(p,0.47),low.lerp(p,0.46),CREAM)

# The 14 wall profiles are read only as geometry references. The blocking
# plane is 15 cm inside the survey polygon. Panel faces stop short of that edge.
func _gardens(root: Node3D) -> void:
	var perimeter := root.get_node_or_null("WorldPerimeter/ContourCollision")
	if not perimeter and is_instance_valid(root.get_parent()):
		perimeter = root.get_parent().get_node_or_null("WorldPerimeter/ContourCollision")
	if perimeter==null: return
	var index := 0
	for child in perimeter.get_children():
		var marker := child as CollisionShape3D
		if not marker or not marker.shape is BoxShape3D: continue
		var length: float = marker.shape.size.x-0.65
		var along := marker.basis.x
		var normal := -marker.basis.z
		var origin := marker.position+normal*0.34-Y*marker.position.y
		var start := origin-along*length*0.5
		var end := origin+along*length*0.5
		var bays := maxi(1, roundi(length/3.58))
		var pitch := length/bays
		var h := 2.01+0.26*sin(index*3.61)
		# Two courses of a retaining wall, with a bright copper drip edge.
		_face(start-Y*0.66,start+Y*h,end+Y*h,SLATE,end-Y*0.66)
		_bar(start+Y*0.216,end+Y*0.216,0.173,0.13,INK)
		_bar(start+Y*(h-0.092),end+Y*(h-0.092),0.173,0.164,GLAZE)
		_bar(start+Y*h,end+Y*h,0.051,0.207,BRASS)
		for j in bays:
			var p := start+along*((j+0.5)*pitch)
			var edge := p-along*(pitch*0.5)
			var top := h+0.399+0.38*sin(index*2.425)
			var w := pitch*0.386
			var eave := p+Y*(h-0.24)+normal*0.032
			var sill := p+Y*0.325+normal*0.032
			_face(sill-along*w,eave-along*w,eave+along*w,INK,sill+along*w)
			var center := (eave+sill)*0.5+normal*0.037
			var radius := (h-0.72)*0.5
			var trim := VERDIGRIS if index%2 else OXIDE
			if index%3==0:
				# Slender paired lights in the old working quarters.
				for side: float in [-1.0,1.0]:
					var c := center+along*(w*0.461*side)
					var pane := along*w*0.263
					var sill_y := c-Y*radius*0.82
					var crown := c+Y*radius*0.30
					var apex := c+Y*radius*0.92
					_face(sill_y-pane,crown-pane,crown+pane,trim,sill_y+pane)
					_face(crown-pane,apex,crown+pane,BRASS)
					if detail>0:
						var lower := sill_y+Y*0.04+normal*0.017
						var upper := crown+normal*0.017
						var gap := along*0.033
						for k: float in [-1.0,1.0]:
							_face(lower+gap*k,upper+gap*k,upper+pane*k*0.766,CREAM if index%2 else TURQUOISE,lower+pane*k*0.766)
			elif index%3==1:
				# A winged seal cast in relief, distinct from the collectible pedestals.
				var spine := center+normal*0.029
				for side: float in [-1.0,1.0]:
					var tip := center+along*w*0.95*side+Y*radius*0.65
					_face(spine,spine+Y*radius*0.83,tip,VERDIGRIS)
					_face(spine,tip,tip-Y*radius*0.65,BRASS)
					_face(spine,tip-Y*radius*0.81,spine-Y*radius,GLAZE)
				_face(spine-Y*0.32,spine-along*0.175,spine+Y*0.32,CREAM,spine+along*0.175)
			else:
				for s: float in [-1.0,1.0]:
					var shoulder := center+along*(w*0.92*s)
					var high := center+Y*radius
					var low := center-Y*radius
					var corner := shoulder+Y*radius*0.86
					var foot := shoulder-Y*radius*0.86
					_face(high,corner,shoulder,GLAZE)
					_face(low,shoulder,foot,trim)
					var diamond := center+along*(w*0.53*s)
					_face(center,high,diamond,BRASS if s<0.0 else GOLD)
					_face(center,diamond,low,trim if s<0.0 else GLAZE)
				if detail>0:
					var eye := center+normal*0.029
					_face(eye-Y*0.269,eye-along*0.137,eye+Y*0.269,PEARL if index%3 else CREAM,eye+along*0.137)
			# Pilasters flank the vitrines rather than intruding into the paths.
			_section(edge-Y*0.48,edge+Y*top,along*0.173,normal*0.111,GLAZE,0.831,true)
			_section(edge+Y*(top-0.217),edge+Y*top,along*0.184,normal*0.12,BRASS,1.266,true)
			# A broken silhouette of moss, glazed leaves and copper fruits.
			if index%4==0 or (detail>0 and index%5==1):
				_vines(edge+Y*top,along,normal,index)
			index+=1

func _vines(p: Vector3, along: Vector3, normal: Vector3, seed_id: int) -> void:
	var stems := 3+detail
	for i in stems:
		var ratio := (i+0.5)/stems
		var offset := 0.25+0.63*sin(ratio*PI)
		var upper := p+normal*0.081+along*(ratio-0.5)*0.14-Y*0.066
		var tip := upper+along*(ratio-0.5)*1.46+Y*(0.37+0.46*cos(4.62*i))
		var mid := upper.lerp(tip,0.61)+Y*(0.191*offset)
		_face(upper,mid-along*0.12,tip,VERDIGRIS)
		_face(upper,tip,mid+along*0.11,TURQUOISE)
		if detail>0 and i%2==0 and (detail==2 or i==0):
			var point := p+normal*0.115+along*(ratio-0.5)*0.31
			var count := 2+(i+seed_id)%3
			for k in count:
				var next := point-Y*0.235+along*(0.123*sin(i+k))
				var side := along*(0.195 if k%2 else -0.181)
				var m := point.lerp(next,0.73)
				_face(point,next,m+side,GLAZE)
				_face(point,m+side,m+side*0.68+Y*0.117,VERDIGRIS)
				point=next
			_gem(point,0.067,0.193,BRASS if i%4 else TURQUOISE,4)

# The old distant wall fragments are 2.65 x 2.60 m. Clad them in
# weatherhouses with unequal roof pitches. Their platform plan follows
# Expedition.border(); the two possible maximum elevations are 10.33/7.86.
# No random sampling or changes to the save's seed are needed.
func _skyline() -> void:
	for i in 58:
		if i%3==2: continue
		var t := TAU*i/58
		var p := Vector3(sin(t)*(32.2+3.3*sin(i*0.81)),0,cos(t)*(32.5+3*cos(i*0.61))-8.65)
		var along := Vector3(cos(t),0,-sin(t))
		var inward := Vector3(-sin(t),0,-cos(t))
		var y := (10.44 if i%4==0 else 7.94)+0.59*absf(sin(i*1.21))
		var cap := p+Y*y
		var hue := GLAZE if i%2 else SLATE
		var tint := ROSE if i%5==1 else (GLAZE if i%4==1 else VERDIGRIS)
		var height := 0.94+2.28*pow(absf(sin(i*0.861)),3.0)
		var a := along*1.382
		var b := inward*1.356
		_section(p-Y*0.45,cap,a,b,hue)
		_section(cap-Y*0.29,cap,a,b,BRASS,1.146)
		# A mix of observatory cupolas, hipped roofs, flat service terraces
		# and spires rather than identical turrets on every platform.
		var top := cap+Y*height
		if i%4==0:
			_section(cap,cap+Y*0.23,a*1.16,b*1.16,INK,0.86,true)
			if detail>0:
				_shell(cap+Y*0.21,1.38,1.29,height*0.42,tint,9)
				_shell(cap+Y*(0.21+height*0.42),1.29,0.89,height*0.397,tint,9)
				_shell(cap+Y*(0.21+height*0.817),0.89,0.13,height*0.23,BRASS,9)
				top=cap+Y*(0.21+height*1.047)
			else:
				_section(cap+Y*0.193,top,a,b,tint,0.31,true)
		elif i%5==1:
			_section(cap,top,a*1.156,b*1.156,tint,0.268)
			_section(top,top+Y*0.38,along*0.44,inward*0.44,BRASS,0.98,true)
		elif i%5==3 or i%7==3:
			_section(cap,cap+Y*0.295,a*1.139,b*1.139,INK,0.965,true)
			_section(cap+Y*0.288,cap+Y*0.731,a*0.723,b*0.723,tint,0.927,true)
		else:
			var r := a*1.167
			var out := b*1.158
			var peak := a*0.73
			_face(cap+out-r,top-peak,top+peak,tint,cap+out+r)
			_face(cap-out-r,top-peak,top+peak,tint,cap-out+r)
			_face(cap-out-r,cap+out-r,top-peak,GLAZE)
			_face(cap-out+r,cap+out+r,top+peak,GLAZE)
			if detail>0: _bar(top-peak,top+peak,0.096,0.119,BRASS)
		if i%4==0:
			_section(top,top+Y*1.56,along*0.109,inward*0.109,GOLD,0.16)
			_gem(top+Y*0.276,0.227,0.60,CREAM,4)
		var center := cap+inward*1.38-Y*1.409
		_face(center-along*1.13-Y*0.88,center-along*1.13+Y*0.82,center+along*1.13+Y*0.82,INK,center+along*1.13-Y*0.88)
		for j in range(-1,2):
			var foot := center+inward*0.035+along*(j*0.667)-Y*0.708
			var v := foot+Y*(1.06 if j!=0 else 1.34)
			var u := along*0.203
			var lamp := Color("fbba6c") if (i+j)%3 else TURQUOISE
			_face(foot-u,v-u,v+u,lamp,foot+u)
			if detail>0: _face(v-u,v+Y*0.212,v+u,lamp)
		if detail>0:
			_section(cap-Y*2.531,cap-Y*2.34,a*1.085,b*1.085,OXIDE,0.951)
			for side: float in [-1.0,1.0]:
				var lower := cap+along*1.396*side-Y*2.23
				var side_u := inward*0.294
				_face(lower-side_u,lower-side_u+Y*1.658,lower+side_u+Y*1.658,OXIDE if i%2 else BRASS,lower+side_u)
				var corner := cap+inward*1.39+along*side*1.199
				_face(corner,corner-Y*4.44,corner-Y*4.44+along*0.105,BRASS,corner+along*0.105)
			if i%4==0:
				var q := center-Y*2.736+inward*0.017
				_rim(q,1.05,0.176,GOLD,12,0.037,along,Y)
				for s: float in [-1.0,1.0]:
					_face(q,q+Y*0.76,q+along*s*0.25,CREAM)
					_face(q,q-Y*0.66,q+along*s*0.25,VERDIGRIS)

# Dress the existing journal and drive, not extra interactables. The body,
# puzzle label, illuminated dial and the changing gate state remain visible.
func _study() -> void:
	var arch := Vector3(0,2.053,-6.399)
	var n := 12 if detail==0 else 24
	_rim(arch,2.53,0.394,GLAZE,n,0.034,X,Y*0.791,0.0,PI)
	_rim(arch+Z*0.042,2.583,0.076,GOLD,n,-0.032,X,Y*0.791,0.0,PI)
	_rim(arch+Z*0.013,2.188,0.094,BRASS,n,0.034,X,Y*0.791,0.0,PI)
	for i in range(1,12):
		if i==6: continue
		var ray := _spoke(PI*i/12)
		var p := arch + Vector3(ray.x*2.347,ray.y*1.86,0.055)
		_rosette(p,0.139,CREAM if i%2 else TURQUOISE,4)
	for side: float in [-1.0,1.0]:
		var note := side<0
		var x := -1.41 if note else 1.35
		var z := -5.24 if note else -5.22
		var p := Vector3(x,_surface(x,z),z)
		var w := 0.415 if note else 0.355
		var d := 0.39 if note else 0.34
		var front := p+Z*(d+0.015)
		var shade := ROSE if note else GLAZE
		for h in [0.09,1.142]:
			_section(p+Y*h,p+Y*(h+0.074),X*(w+0.036),-Z*(d+0.03),BRASS,0.992)
		for s: float in [-1.0,1.0]:
			var edge := front+X*((w-0.039)*s)
			_bar(edge+Y*0.135,edge+Y*1.165,0.057,0.039,GOLD)
			var jamb := Vector3(2.241*s,0.147,-6.375)
			if note:
				_bar(jamb,jamb+Y*1.958,0.209,0.078,GLAZE)
				_bar(jamb+Z*0.05,jamb+Z*0.05+Y*1.958,0.039,0.05,GOLD)
		var short := 1.112 if note else 0.564
		var edge := X*(w-0.102)
		_face(front+Y*0.197-edge,front+Y*0.197+edge,front+Y*short+edge,shade,front+Y*short-edge)
		var seal := front+Y*(0.62 if note else 0.4)+Z*0.021
		_rosette(seal,0.235 if note else 0.132,CREAM,8 if detail>0 else 4)
		if note:
			# Bound leaves, gilded page edge, a jewel bookmark and ink rules.
			var spine := p+Y*1.331
			for s: float in [-1.0,1.0]:
				var wing := X*(0.301*s)+Y*0.062
				var low := spine+Z*0.207
				var high := spine-Z*0.207+Y*0.046
				_face(low,high,high+wing,CREAM if s<0 else Color("f5c995"),low+wing)
				_face(low,low+wing,low+wing-Y*0.052,BRASS,low-Y*0.052)
				_face(low+wing,high+wing,high+wing-Y*0.052,ROSE,low+wing-Y*0.052)
				if detail>0:
					for j in 5:
						var line := low.lerp(high,0.21+j*0.127)+Y*0.003
						var a := line+wing*0.14
						var b := line+wing*(0.68 if j%3==0 else 0.87)
						_face(a,b,b-Z*0.011,OXIDE,a-Z*0.011)
			_bar(spine+Z*0.211,spine+Z*0.428-Y*0.027,0.034,0.021,ROSE)
			_gem(spine+Z*0.428-Y*0.045,0.034,0.109,GOLD,4)
		else:
			var axle := front+Y*0.88+Z*0.066
			_rim(axle,0.184,0.155,INK,16,-0.018)
			_rosette(axle+Z*0.015,0.145,GOLD,4)
			var knob := p+Vector3(0.178,1.43,0)
			_shell(p+Y*1.279,0.209,0.176,0.065,GLAZE,10)
			_bar(p+Y*1.304,knob,0.045,0.042,BRASS)
			_gem(knob,0.078,0.142,PEARL,6)
