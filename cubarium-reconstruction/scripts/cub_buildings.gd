extends RefCounted

## Shaft 02. Zero is the tramway sill; the terrain supplies the actual elevation.
## Ground level is a through route: the rail throat opens east at the turntable.
## An independent stair climbs to the walkable winding-house inspection deck.
## All pieces are authored as reusable indexed batches, never individual nodes.

const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const SIDE := [-1.,1.]
const T := 2.76
const SILL := 3.98
const LAND := -2.32
const RISE := T/(SILL-LAND)
const SLOPE := atan(RISE)
const MID := -3.365
const PALETTE := [Color("332d40"),Color("44394e"),Color("574962"),Color("72657c")]
const DARK := Color("171722")
const WEB := Color("242836")
const STEEL := Color("434e60")
const LIP := Color("778795")
const VERDIGRIS := Color("40817e")
const MOSS := Color("275252")
const OLD := Color("724032")
const COPPER := Color("bc6741")
const BRASS := Color("de944f")
const GOLD := Color("ffce81")
const MILK := Color("fff0b0")
const LIGHT := Color("ffba50")
const GLACIER := Color("88ebff")
const QUARTZ := Color("c999ff")
const PURPLE := Color("6645ac")
const INK := Color("162132")
const NAMES := [&"Incline02",&"SortingBay"]
const SITES := [Vector2(-7.55,-24.6), Vector2(22.65,1.75)]
const KEY := &"MineWorks"
const FULL := 0
const CLOSE := 1
const FINE := 2

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var codes := PackedVector2Array()
	var inks := PackedColorArray()
	var indices := PackedInt32Array()

	# Vertices CCW facing the author, indices reversed to match Godot.
	func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,tag:Vector2) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := points.size()
		points.append(a); points.append(b); points.append(c); points.append(d)
		for j in 4:
			normals.append(n); codes.append(tag); inks.append(col)
		indices.append(i); indices.append(i+2); indices.append(i+1)
		indices.append(i); indices.append(i+3); indices.append(i+2)

	func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,tag:Vector2) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := points.size()
		points.append(a); points.append(b); points.append(c)
		for j in 3:
			normals.append(n); codes.append(tag); inks.append(col)
		indices.append(i); indices.append(i+2); indices.append(i+1)

	func submit() -> ArrayMesh:
		if points.is_empty(): return null
		var m := ArrayMesh.new()
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = inks
		data[Mesh.ARRAY_TEX_UV] = codes
		data[Mesh.ARRAY_INDEX] = indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return m

static var _cache := []
static var _tier := -1
var q := 0
var main := Batch.new()
var near := Batch.new()
var small := Batch.new()
var m := main
var blocks := []

static func build(root:Node3D, at:Callable, quality:int) -> void:
	if not is_instance_valid(root) or not at.is_valid() or root.has_node(NodePath(KEY)): return
	quality = clampi(quality,0,2)
	var group := Node3D.new()
	group.name = KEY
	root.add_child(group)
	if _tier != quality:
		_cache.clear()
		for place in SITES.size():
			var artist = new()
			_cache.append(artist._make(place,quality))
		_tier = quality
	var paint := _paint(quality)
	for i in SITES.size():
		var p:Vector2 = SITES[i]
		var site := StaticBody3D.new()
		site.name = NAMES[i]
		site.position = at.call(p.x,p.y)
		site.collision_layer = 1
		site.collision_mask = 0
		group.add_child(site)
		var data:Array = _cache[i]
		for k in 3:
			if not data[k]: continue
			var piece := MeshInstance3D.new()
			piece.name = [&"Shell",&"Fittings",&"Fasteners"][k]
			piece.mesh = data[k]
			piece.material_override = paint
			_set_detail(piece,k,quality)
			site.add_child(piece)
		for spec in data[3]:
			var hit := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = spec[1]
			hit.shape = shape
			hit.position = spec[0]
			hit.basis = spec[2]
			site.add_child(hit)
		if i == 0:
			var plaque := Label3D.new()
			plaque.name = "ShaftMarker"
			plaque.text = "ШТОЛЬНЯ  02"
			plaque.position = Vector3(.337,3.717,3.783)
			plaque.font_size = 57
			plaque.pixel_size = .0052
			plaque.outline_size = 4
			plaque.outline_modulate = Color("10101b")
			plaque.modulate = Color("ffdda5")
			plaque.visibility_range_end = 24.
			plaque.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
			site.add_child(plaque)

static func quality(_app, root:Node3D, tier:int) -> void:
	var holder := root.get_node_or_null(NodePath(KEY))
	if not holder: return
	for site in holder.get_children():
		for k in 3:
			var piece := site.get_node_or_null(["Shell","Fittings","Fasteners"][k]) as MeshInstance3D
			if piece: _set_detail(piece,k,clampi(tier,0,2))

static func _set_detail(piece:MeshInstance3D,k:int,tier:int) -> void:
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == FULL and tier > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if k == FULL:
		var pigment := piece.material_override as ShaderMaterial
		if pigment: pigment.set_shader_parameter(&"fine",tier>0)
		return
	piece.visibility_range_end = [17.,23.,31.][tier] if k == CLOSE else [10.5,13.5,17.][tier]
	piece.visibility_range_end_margin = 1.25

static func _paint(tier:int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "Shaft 02 / cold iron, salts and hammered bronze"
	mat.shader = Shader.new()
	mat.shader.code = SHADER
	mat.set_shader_parameter(&"fine",tier>0)
	return mat

func _make(place:int,tier:int) -> Array:
	q = tier
	if place == 0:
		_shell()
		_stair()
		_throat()
		_bore()
		_gallery()
		_headhouse()
		_works()
		_plant()
	else:
		_east()
	return [main.submit(),near.submit(),small.submit(),blocks]

# Internal UV tags: 0 stone, 1 alloy, 2 enamel/glass. Y is local light.
func _block(p:Vector3,size:Vector3,b:=Basis.IDENTITY) -> void:
	blocks.append([p,size,b])

func _box(p:Vector3,d:Vector3,c:Color,light:=0.,b:=Basis.IDENTITY,kind:=1.) -> void:
	var x := b.x*d.x*.5
	var y := b.y*d.y*.5
	var z := b.z*d.z*.5
	var t := Vector2(kind,light)
	var a := p-x-y-z
	var e := p+x-y-z
	var f := p+x-y+z
	var h := p-x-y+z
	var j := y*2.
	m.face(e,a,a+j,e+j,c,t)
	m.face(h,f,f+j,h+j,c,t)
	m.face(a,h,h+j,a+j,c.darkened(.055),t)
	m.face(f,e,e+j,f+j,c.darkened(.055),t)
	m.face(a+j,h+j,f+j,e+j,c.lightened(.053),t)
	m.face(a,e,f,h,c.darkened(.26),t)

func _solid(p:Vector3,d:Vector3,c:Color,b:=Basis.IDENTITY,kind:=1.) -> void:
	_box(p,d,c,0.,b,kind)
	_block(p,d,b)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,d:=0.,light:=0.) -> void:
	var z := (b-a).normalized()
	var x := (U if absf(z.y)<.98 else Z).cross(z).normalized()
	_box((a+b)*.5,Vector3(w,d if d>0. else w,a.distance_to(b)),c,light,Basis(x,z.cross(x),z))

# Distances/radii of a turned part, along an arbitrary axis. Closed profiles are
# used for rims and open profiles with caps for pipes, drums and insulator bells.
func _lathe(p:Vector3,axis:Vector3,path:Array,n:int,inks:Array,light:=0.,caps:=false,kind:=1.) -> void:
	var x := (U if absf(axis.y)<.98 else X).cross(axis).normalized()
	var y := axis.cross(x)
	var tag := Vector2(kind,light)
	var prev := x
	for i in n:
		var t := TAU*float(i+1)/n
		var curr := x*cos(t)+y*sin(t)
		for k in range(1,path.size()):
			var f:Vector2 = path[k-1]
			var g:Vector2 = path[k]
			var a := p+axis*f.x
			var b := p+axis*g.x
			m.face(a+prev*f.y,a+curr*f.y,b+curr*g.y,b+prev*g.y,inks[(k-1)%inks.size()],tag)
		if caps:
			var start:Vector2 = path[0]
			var end:Vector2 = path[-1]
			var a := p+axis*start.x
			var b := p+axis*end.x
			m.tri(a,a+curr*start.y,a+prev*start.y,inks[0],tag)
			m.tri(b,b+prev*end.y,b+curr*end.y,inks[-1],tag)
		prev = curr

func _rod(a:Vector3,b:Vector3,r:float,c:Color,n:=8,light:=0.,caps:=false) -> void:
	_lathe(a,(b-a).normalized(),[Vector2(0,r),Vector2(a.distance_to(b),r)],n,[c],light,caps)

func _rim(p:Vector3,v:Vector3,r:float,w:float,d:float,c:Color,light:=0.,n:=14) -> void:
	_lathe(p,v,[Vector2(-d*.5,r),Vector2(d*.5,r),Vector2(d*.5,r-w),Vector2(-d*.5,r-w),Vector2(-d*.5,r)],n,[c.darkened(.29),c,c.darkened(.15),c],light)

func _nut(p:Vector3,axis:Vector3,r:=.037,c:=BRASS) -> void:
	if q == 0: return
	var old := m
	m = small
	var x := (U if absf(axis.y)<.98 else X).cross(axis).normalized()
	var y := axis.cross(x)
	var prev := x
	for i in 6:
		var t := TAU*float(i+1)/6.
		var v := x*cos(t)+y*sin(t)
		m.tri(p+prev*r,p+v*r,p+axis*r*.42,c.lightened(.055*sin(t)),Vector2(1,.07))
		prev = v
	m = old

# Lamp cages and thin service lines are one near batch. The glass remains
# visible at any distance so the two access points never lose their beacons.
func _cage(p:Vector3,axis:Vector3,r:float,tone:=LIGHT) -> void:
	var old := m
	m = main
	_lathe(p,axis,[Vector2(-1.3*r,.67*r),Vector2(-.87*r,.94*r),Vector2(.92*r,.94*r),Vector2(1.31*r,.62*r)],8,[tone,tone.lightened(.31),tone],.88,true,2.)
	m = near
	for s:float in SIDE:
		_lathe(p,axis*s,[Vector2(r*.98,r*1.12),Vector2(r*1.26,r*1.12),Vector2(r*1.58,r*.66)],8,[BRASS,STEEL],0.,true)
	_rim(p,axis,r*1.09,r*.19,r*.17,COPPER,0.,8)
	var x := (U if absf(axis.y)<.98 else X).cross(axis).normalized()
	var y := axis.cross(x)
	var n := 4 if not q else 6
	for i in n:
		var u := p+(x*cos(i*TAU/n)+y*sin(i*TAU/n))*r
		_bar(u-axis*r*1.09,u+axis*r*1.09,r*.115,BRASS)
	m = old

func _rail(a:Vector3,b:Vector3,h:float,segments:int) -> void:
	var v := b-a
	var side := U.cross(v).normalized()
	var c := U*h
	m = main
	_bar(a+c,b+c,.065,BRASS,.066)
	_bar(a+c*.5,b+c*.5,.04,STEEL)
	_bar(a+U*.076,b+U*.076,.067,OLD,.15)
	for i in segments+1:
		var p := a+v*(float(i)/segments)
		_bar(p,p+c,.073,STEEL)
		_box(p+c*.9,Vector3(.082,.08,.082),BRASS)
		if q>0: _nut(p+c*.2,side,.024)
	var run := v.normalized()
	var length := v.length()
	var r := Basis(side,run.cross(side),run)
	_block(a+v*.5+U*(h*.5),Vector3(.068,h*r.y.y,length),r)

# Tangential masonry voussoirs and their full-depth soffit. The fronts and
# returns are real faces; a player can stand on either side of every arch.
func _arch(p:Vector3,right:Vector3,w:float,h:float,web:float,depth:float,n:int,ink:Color,fill:=0.) -> void:
	var axis := right.cross(U)
	var dz := axis*depth*.5
	var tag := Vector2(1.,0.)
	var a := p+right*w
	var c := p+right*(w+web)
	for i in n:
		var t := float(i+1)*PI/n
		var b := p+right*w*cos(t)+U*h*sin(t)
		var d := p+right*(w+web)*cos(t)+U*(h+web)*sin(t)
		var edge := ink.lightened(.11 if absf(t-PI*.5)<.2 else (.042 if i%2 else 0.))
		m.face(a+dz,c+dz,d+dz,b+dz,edge,tag)
		m.face(b-dz,d-dz,c-dz,a-dz,edge.darkened(.13),tag)
		m.face(a-dz,a+dz,b+dz,b-dz,edge.darkened(.12),tag)
		m.face(c+dz,c-dz,d-dz,d+dz,edge.darkened(.09),tag)
		if fill>0.:
			var low := c
			var high := d
			var edge_y := fill
			if right == X and high.x< -1.02:
				if low.x> -1.02:
					high = low.lerp(high,(-1.02-low.x)/(high.x-low.x))
				else:
					edge_y = 2.692
			var u := low+U*(edge_y-low.y)
			var v := high+U*(edge_y-high.y)
			m.face(low+dz,u+dz,v+dz,high+dz,STEEL,tag)
			m.face(high-dz,v-dz,u-dz,low-dz,WEB,tag)
		if web>.115:
			var k := a.lerp(c,.47)+dz
			_nut(k,axis,.035)
		a=b; c=d

func _shell() -> void:
	m = main
	# Staggered shaft foundations. North wall backs onto the basalt escarpment.
	_solid(Vector3(-1.11,2.52,-4.59),Vector3(6.14,5.25,.36),PALETTE[0],Basis.IDENTITY,0.)
	_solid(Vector3(-4.18,1.31,-3.39),Vector3(.17,2.77,2.22),PALETTE[1],Basis.IDENTITY,0.)
	_solid(Vector3(-2.51,1.285,.53),Vector3(.18,2.61,6.1),WEB)
	for side:float in SIDE:
		# The side passage at z=-.90 opens underneath the incoming ore line.
		var reach := 1.18
		var far := 3.42 if side>0. else -4.46
		var inner := -.90+side*reach
		var z := (far+inner)*.5
		var length := absf(far-inner)
		_solid(Vector3(1.825,1.22,z),Vector3(.23,2.58,length),PALETTE[1],Basis.IDENTITY,0.)
		_solid(Vector3(1.825,3.83,z),Vector3(.23,2.64,length),MOSS)
		for y in 4:
			var dy := .277+y*.553
			_box(Vector3(1.695,dy,z),Vector3(.066,.535,length-.04),PALETTE[(y+2)%4],0.,Basis.IDENTITY,0.)
		_box(Vector3(1.972,1.23,z),Vector3(.095,1.98,length-.31),VERDIGRIS)
		_box(Vector3(1.985,2.37,z),Vector3(.15,.16,length),COPPER)
		_box(Vector3(1.97,.18,z),Vector3(.19,.36,length),WEB)
		for j in 4:
			_box(Vector3(2.033,1.23,z+(j-1.5)*(length-.27)/4.),Vector3(.05,1.96,.07),MOSS)
		var base := Vector3(1.83,0,inner+side*.065)
		_solid(base+U*1.35,Vector3(.44,2.73,.19),STEEL)
		_box(base+U*1.22+X*.239,Vector3(.05,2.44,.15),BRASS)
		_box(base+U*1.22-X*.239,Vector3(.05,2.44,.15),COPPER)
		_cage(base+U*1.71+X*.385,U,.118,GLACIER)
		_bar(base+U*1.97,base+U*1.97+X*.385,.08,STEEL)
	_box(Vector3(1.825,4.145,-.9),Vector3(.23,2.01,2.365),MOSS)
	_arch(Vector3(1.825,2.14,-.9),-Z,1.134,.69,.171,.484,10,STEEL,3.18)
	_arch(Vector3(2.082,2.14,-.9),-Z,1.163,.718,.06,.053,10,BRASS)
	_arch(Vector3(1.557,2.14,-.9),-Z,1.163,.718,.06,.055,10,BRASS)
	# Full-height buttresses, structural tie girders and countersunk base plates.
	for z:float in [-4.33,-2.25,.5,3.39]:
		var a := Vector3(1.855,0,z)
		_box(a+U*2.59,Vector3(.4,5.26,.24),WEB)
		_box(a+X*.165+U*2.5,Vector3(.126,4.99,.352),STEEL)
		_box(a-X*.173+U*2.5,Vector3(.122,4.98,.36),STEEL)
		_box(a+U*.205,Vector3(.62,.42,.49),PALETTE[2],0.,Basis.IDENTITY,0.)
		_box(a+U*.451,Vector3(.68,.079,.53),COPPER)
		_block(a+U*2.48,Vector3(.48,5.,.35))
		for y:float in [.58,2.05,4.56]:
			_nut(a+X*.235+U*y,X,.052)
	for x:float in [-4.19,-2.51,1.82]:
		_box(Vector3(x,4.965,-.52),Vector3(.2,.3,8.48),WEB)
		_box(Vector3(x,5.111,-.52),Vector3(.31,.065,8.62),COPPER)
	# Rear ventilation windows and continuous sills.
	for i in 6:
		var x := -3.60+i*.97
		var p := Vector3(x,4.11,-4.36)
		_box(p,Vector3(.87,1.49,.12),WEB)
		_box(p+Z*.069,Vector3(.755,1.303,.042),LIGHT if i%3!=1 else GLACIER,.52,Basis.IDENTITY,2.)
		for side:float in SIDE:
			_box(p+Z*.12+U*.244*side,Vector3(.86,.053,.05),STEEL)
		_box(p+Z*.12,Vector3(.056,1.37,.05),VERDIGRIS)
	_box(Vector3(-1.11,3.352,-4.23),Vector3(6.06,.11,.25),BRASS)
	# Stepped basalt support abutting the west staircase, with ore-weathered knees.
	for j in 4:
		var z := -3.35+j*1.87
		var p := Vector3(-4.193,0,z)
		_solid(p+U*2.53,Vector3(.175,5.09,.176),STEEL)
		_box(p+U*(2.84-.5*j),Vector3(.3,.188,.32),COPPER)
		_bar(p+U*4.05,p+U*4.93+X*.69,.135,OLD,.15)
	_box(Vector3(-4.2,4.69,.2),Vector3(.17,.18,7.53),COPPER)
	# Roofs are closed on both faces. Alternating lapped sheets with raised seams
	# run away from a narrower industrial roof monitor.
	for side:float in SIDE:
		var x := -1.11+side*1.605
		var b := Basis(Z,-side*.094)
		for i in 8:
			var z := -4.3+i*1.088
			_box(Vector3(x,5.322,z),Vector3(3.256,.123,1.102),STEEL if i%2==1 else Color("4c626b"),0.,b)
			_box(Vector3(x,5.403,z-.531),Vector3(3.25,.088,.078),VERDIGRIS,0.,b)
		_box(Vector3(x,5.24,3.86),Vector3(3.34,.216,.147),BRASS,0.,b)
	for z:float in [-4.34,-2.23,.56,2.12,3.392]:
		_box(Vector3(-1.12,4.919,z),Vector3(6.22,.205,.138),STEEL)
		_box(Vector3(-1.12,4.805,z),Vector3(6.3,.069,.226),OLD)
	# West platform can be seen through these ribs from the valley below.
	for x:float in [-2.49,-1.03]:
		_box(Vector3(x,3.91,3.55),Vector3(.102,2.31,.102),STEEL)
		_bar(Vector3(x,4.42,3.55),Vector3(x,4.95,2.88),.104,COPPER)

func _stair() -> void:
	m = main
	var b := Basis(X,SLOPE)
	var d := SILL-LAND
	var h := Vector3(MID,T*.5,(SILL+LAND)*.5)
	var run := Vector3(1.574,.155,sqrt(d*d+T*T))
	# Keep the plane tangent to the terrain; an invisible first riser causes the
	# actual player capsule to catch. No individual collision on the tread noses.
	_block(h-b.y*.0775,run,b)
	_box(h-b.y*.152,Vector3(run.x,.16,run.z),WEB,0.,b)
	var count := 18
	for j in count:
		var t := (j+.5)/count
		var p := Vector3(MID,T*t,SILL-d*t)
		_box(p-U*.079,Vector3(1.577,.166,d/count+.008),STEEL if j%2==0 else Color("515970"))
		_box(p+Z*(d/count*.445),Vector3(1.54,.033,.055),BRASS if j%3==0 else LIP)
		if q>0:
			m = small
			for i in 2:
				_box(p-Z*(.018+i*.097)+U*.008,Vector3(1.21,.012,.024),WEB)
			m = main
	for side:float in SIDE:
		var x := MID+side*.773
		var p := Vector3(x,0,SILL)
		var end := Vector3(x,T,LAND)
		_rail(p,end,.954,6)
		_box(h+X*(side*.768)-b.y*.144,Vector3(.124,.364,run.z),VERDIGRIS,0.,b)
		_box(Vector3(x,1.614,-3.42),Vector3(.13,2.3,2.17),WEB)
	# Side cheek of the incline: a real solid triangular bulkhead below the outer
	# stringer rather than an inaccessible shadow gap under decorative steps.
	var a := Vector3(-4.138,-.074,SILL)
	var g := Vector3(-4.138,-.074,LAND)
	var f := Vector3(-4.138,T,LAND)
	m.tri(a,g,f,PALETTE[1],Vector2.ZERO)
	m.tri(f,g,a,WEB,Vector2(1,0))
	# Outer stringer and rail carry the sloping collision. These low cheek
	# segments physically cover just the triangular space below it.
	for j in 3:
		var dy := T*(j+.5)/3.
		_block(Vector3(-4.132,dy*.5,SILL-(j+.5)*d/3.),Vector3(.092,dy,d/3.))
	for j in 7:
		var t := (j+1.)/8.
		var p := Vector3(-4.168,T*t*.5-.093,SILL-d*t)
		_box(p,Vector3(.066,T*t,.13),STEEL)
		_box(p+U*(T*t*.5-.11),Vector3(.094,.102,.164),BRASS)
	# Rear landing and projecting inside loggia. Railing breaks exactly at both
	# connections so the ascent remains traversable in both directions.
	_solid(Vector3(-1.166,T-.09,-3.372),Vector3(6.03,.18,2.104),STEEL)
	_solid(Vector3(-1.759,T-.09,.762),Vector3(1.505,.18,6.165),STEEL)
	for j in 12:
		var x := -3.919+j*.501
		_box(Vector3(x,T+.004,-3.387),Vector3(.484,.012,2.052),Color("606777") if j%3 else LIP)
	for j in 13:
		var z := LAND+.235+j*.473
		_box(Vector3(-1.75,T+.005,z),Vector3(1.474,.012,.456),Color("606777") if j%3 else LIP)
	for s:float in SIDE:
		_rail(Vector3(-1.75+s*.698,T,LAND+.04),Vector3(-1.75+s*.698,T,3.782),.963,5)
	_rail(Vector3(-2.449,T,3.782),Vector3(-1.05,T,3.782),.963,1)
	_rail(Vector3(-1.048,T,-2.357),Vector3(1.659,T,-2.357),.963,2)
	_rail(Vector3(-4.086,T,-4.318),Vector3(-4.086,T,LAND),.963,2)
	_box(Vector3(.284,T-.17,-2.341),Vector3(2.833,.268,.095),WEB)
	_box(Vector3(.284,T-.296,-2.339),Vector3(2.838,.053,.162),BRASS)
	_box(Vector3(-1.009,T-.166,.703),Vector3(.129,.277,6.1),WEB)
	_box(Vector3(-1.009,T-.28,.703),Vector3(.179,.069,6.1),COPPER)
	# Entry lanterns sit inside protected uprights at the first stair.
	for x:float in [MID-.774,MID+.774]:
		var p := Vector3(x,0,SILL)
		_solid(p+U*.593,Vector3(.188,1.19,.176),STEEL)
		_box(p+U*1.185,Vector3(.229,.088,.206),BRASS)
		_cage(p+U*1.398,U,.12,GLACIER)
	# Shield the underside of the gallery/truss line by the real support posts.
	for z:float in [-2.31,3.36]:
		var p := Vector3(-2.494,0,z)
		_solid(p+U*1.35,Vector3(.234,2.76,.264),STEEL)
		_box(p+U*2.432,Vector3(.289,.31,.309),COPPER)

func _throat() -> void:
	m = main
	# Three flanged rings, increasing in section toward daylight. The east side
	# is left clear between the last rib and the gantry from the landing.
	for i in 3:
		var z:float = [3.41,2.035,.565][i]
		var w := .18 if i==0 else .109
		var deep := .405 if i==0 else .168
		for side:float in SIDE:
			var p := Vector3(side*(1.558+w*.48),0,z)
			_solid(p+U*1.019,Vector3(w,2.1,deep),WEB)
			_box(p+U*.205,Vector3(w+.119,.41,deep+.074),STEEL)
			_box(p+U*.424,Vector3(w+.145,.096,deep+.098),BRASS)
			_box(p+U*1.972,Vector3(w+.124,.18,deep+.11),COPPER)
			for s:float in SIDE:
				_box(p+U*1.216+Z*(deep*.499*s),Vector3(w+.051,1.421,.054),STEEL)
			_box(p+U*1.199+Z*(deep*.5+.042),Vector3(.048,1.31,.04),BRASS)
			if i==0:
				_cage(p+Z*.46+U*1.68,U,.147)
				_bar(p+U*1.992,p+Z*.485+U*1.992,.096,COPPER)
				_bar(p+Z*.46+U*1.99,p+Z*.46+U*1.88,.096,BRASS)
				for k in 4:
					_nut(p+U*(.56+.38*k)+X*(side*.071)+Z*(deep*.5+.028),Z)
		var center := Vector3(0,2.,z)
		_arch(center,X,1.56,.754,w,deep,14 if q else 10,STEEL,3.664 if i==0 else 0.)
		_arch(center+Z*(deep*.5+.017),X,1.56,.754,.063,.078,14 if q else 10,BRASS if i==0 else COPPER)
		if i==0:
			_arch(center+Z*.25,X,1.703,.901,.047,.085,14 if q else 10,BRASS)
			for j in 9:
				var a := PI*(j+.5)/9.
				var p := center+X*(cos(a)*1.655)+U*(sin(a)*.844)+Z*.268
				var b := Basis(Z,a)
				_box(p,Vector3(.132,.079,.09),COPPER,0.,b)
				_nut(p+Z*.049,Z,.031,GOLD)
		else:
			_cage(center+U*.565,X,.106)
			_box(center+U*.677,Vector3(.465,.089,.2),COPPER)
	# A dark coffer behind each slotted soffit and transverse warm-lit panels.
	for j in 10:
		var a := PI*(j+.5)/10.
		var p := Vector3(cos(a)*1.728,2.001+sin(a)*.934,1.888)
		var b := Basis(Z,atan2(1.728*sin(a), .934*cos(a)))
		var edge := Vector2(1.728*sin(a), .934*cos(a)).length()*PI/10.
		var d := Vector3(.116,edge+.035,3.04)
		_box(p,d,PALETTE[(j+1)%3],0.,b,0.)
		if j in [2,7]: _box(p-b.x*.089,Vector3(.061,.106,3.19),COPPER,0.,b)
	_box(Vector3(.337,3.688,3.477),Vector3(2.714,.749,.326),WEB)
	_box(Vector3(.337,3.71,3.68),Vector3(2.596,.622,.143),BRASS)
	_box(Vector3(.337,3.713,3.744),Vector3(2.50,.544,.041),INK)
	for side:float in SIDE:
		_nut(Vector3(.337+side*1.173,3.71,3.768),Z,.048,GOLD)
		_bar(Vector3(.337+side*1.04,3.98,3.43),Vector3(.337+side*1.04,4.894,3.43),.12,STEEL)
	_box(Vector3(.337,4.103,3.612),Vector3(2.89,.104,.543),COPPER)
	for j in 7:
		var x := -.796+j*.372
		_box(Vector3(x,4.467,3.395),Vector3(.335,.665,.102),LIGHT if j%3!=0 else Color("de7e46"),.57,Basis.IDENTITY,2.)
	_box(Vector3(.32,4.486,3.455),Vector3(2.68,.066,.059),STEEL)
	# Inset roadbed. The Y=0 terrain stays the only floor at this level.
	_box(Vector3(-.311,-.056,-.439),Vector3(4.202,.122,8.015),STEEL,0.,Basis.IDENTITY,0.)
	_box(Vector3(0,-.045,.603),Vector3(2.851,.112,8.225),PALETTE[0],0.,Basis.IDENTITY,0.)
	_box(Vector3(.984,-.044,-.90),Vector3(2.197,.105,2.183),PALETTE[1],0.,Basis.IDENTITY,0.)
	m = near
	for i in 15:
		var z := 4.603-i*.548
		if absf(z+.90)<1.213: continue
		_box(Vector3(0,.019,z),Vector3(1.735,.044,.147),OLD if i%2 else STEEL)
		for side:float in SIDE:
			var p := Vector3(side*.538,.046,z)
			_box(p,Vector3(.207,.021,.148),COPPER.darkened(.21))
			_nut(p+X*side*.084+U*.012,U,.024,LIP)
	for side:float in SIDE:
		for span:Vector2 in [Vector2(-3.42,-1.815),Vector2(.011,4.648)]:
			var z := (span.x+span.y)*.5
			_box(Vector3(side*.538,.057,z),Vector3(.054,.064,span.y-span.x),STEEL)
			_box(Vector3(side*.538,.084,z),Vector3(.087,.029,span.y-span.x),LIP)
			_box(Vector3(side*.504,.096,z),Vector3(.013,.012,span.y-span.x),GOLD,.11)
		for j in 7:
			_box(Vector3(side*1.272,.014,4.135-j*.617),Vector3(.106,.019,.294),BRASS,.092)
		_box(Vector3(1.625,.057,-.9+side*.538),Vector3(1.44,.052,.086),LIP)
	for i in 3:
		_box(Vector3(1.267+.442*i,.021,-.9),Vector3(.147,.037,1.528),OLD)
	for i in 10:
		var p := Vector3(-1.886,.012,-3.797+i*.737)
		_box(p,Vector3(.869,.013,.712),STEEL if i%2 else PALETTE[2])
		for side:float in SIDE: _nut(p+U*.009+Z*(.268*side)+X*.327,U,.022)
	var pivot := Vector3(0,.065,-.9)
	_rod(pivot-U*.069,pivot,1.037,STEEL,24,0.,true)
	_rim(pivot,U,1.082,.054,.072,BRASS,0.,24)
	_rim(pivot+U*.013,U,.828,.033,.031,WEB,0.,24)
	for i in 16:
		var a := i*TAU/16.
		var v := X*sin(a)+Z*cos(a)
		_nut(pivot+v*.94+U*.013,U,.042)
		if i%2==1: _bar(pivot+v*.254,pivot+v*.811,.034,WEB,.021)
	_rim(pivot+U*.021,U,.237,.036,.03,BRASS,0.,12)
	for side:float in SIDE: _box(pivot+U*.02+X*.538*side,Vector3(.076,.03,1.85),LIP)
	m = main

# Fractured quartz seen through the circular pump bore. The centre is a small
# well of real depth, not a cut-out: annular flange, bevels, recessed liner,
# stepped radial face and offset crystal terminations.
func _bore() -> void:
	m = main
	var p := Vector3(.002,1.264,-3.39)
	var n := 22 if q>0 else 14
	_solid(Vector3(.005,1.183,-4.268),Vector3(2.788,2.366,.196),PALETTE[1],Basis.IDENTITY,0.)
	for s:float in SIDE:
		_box(Vector3(s*1.173,1.163,-3.914),Vector3(.362,2.233,.555),STEEL)
		_box(Vector3(s*1.316,1.163,-3.594),Vector3(.094,2.216,.127),COPPER)
	_block(Vector3(.005,1.18,-3.454),Vector3(2.48,2.36,.259))
	_lathe(p,Z,[Vector2(-.52,1.231),Vector2(.014,1.194),Vector2(.071,1.096),Vector2(.083,.938),Vector2(.009,.886),Vector2(-.555,.754)],n,[DARK,OLD,STEEL,BRASS,PALETTE[0]])
	_rim(p+Z*.096,Z,1.112,.045,.097,COPPER,0.,n)
	_rim(p-Z*.001,Z,.878,.045,.041,QUARTZ,.52,n)
	# The solid cross-wall behind the flange is rebated to make room for the seam.
	var core := p-Z*.634
	var center := core-X*.086+U*.095
	for j in n:
		var a := j*TAU/n
		var b := (j+1)*TAU/n
		var u := X*cos(a)+U*sin(a)
		var v := X*cos(b)+U*sin(b)
		var r := .52+.098*cos(a*7.)+.071*sin(a*4.)
		var s := .52+.098*cos(b*7.)+.071*sin(b*4.)
		var outer := core+u*.881
		var next := core+v*.881
		var first := core+u*r+Z*(.126+.091*sin(a*5.))
		var last := core+v*s+Z*(.126+.091*sin(b*5.))
		var shade:Color = [Color("604087"),Color("8255bb"),PURPLE,Color("3b305c")][j%4]
		m.face(outer,next,last,first,shade,Vector2(2,.267))
		m.tri(first,last,center,PALETTE[0].lerp(PURPLE,.42),Vector2(2,.054))
		# Broken hexagonal crystals grow towards the bore centre in two
		# interrupted seams, with eccentric pointed caps and pale break lines.
		if j%4!=3:
			var root := core+u*(.573+.063*sin(a*3.))+Z*.061
			var axis := (-u*(.621+.208*cos(a*4.))+Z*(.612+.451*sin(a*8.))+U*.133).normalized()
			var x := axis.cross(U if absf(axis.y)<.9 else X).normalized()
			var y := axis.cross(x)
			var length := .34+.243*(.5+.5*sin(a*7.+.4))
			var tip := root+axis*length+y*.047
			var rad := .09+.067*(.5+.5*cos(a*6.))
			var prev := x
			var kmax := 6 if q else 4
			for k in kmax:
				var t := TAU*float(k+1)/kmax
				var curr := x*cos(t)+y*sin(t)
				var first_r := root+prev*rad
				var next_r := root+curr*rad
				var last_r := root+curr*rad*.82+axis*length*.68
				var cap_r := root+prev*rad*.82+axis*length*.68
				var tint := shade.lerp(QUARTZ,.17+.18*cos(t+k))
				m.face(first_r,next_r,last_r,cap_r,tint,Vector2(2,.182+.173*sin(a*6.+1.)))
				m.tri(cap_r,last_r,tip,tint.lerp(GLACIER if j%5==1 else QUARTZ,.51+.37*sin(t*2.+a)),Vector2(2,.412+.192*cos(t)))
				prev = curr
		if j%2==0:
			var k := p+u*1.031+Z*.091
			_nut(k,Z,.061,BRASS)
			var rot := Basis(Z,a)
			_box(p+u*1.189+Z*.02,Vector3(.105,.191,.167),VERDIGRIS,0.,rot)
		else:
			_box(p+u*1.01+Z*.092,Vector3(.044,.075,.032),GLACIER,.71,Basis(Z,a))
	# Mechanical aft braces rooted into the tramway bumper.
	for side:float in SIDE:
		var a := Vector3(side*.697,.11,-3.358)
		_bar(a,a+Vector3(side*.421,.585,-.087),.138,COPPER)
		_box(a,Vector3(.347,.18,.572),WEB)
		_box(a+Z*.277+U*.044,Vector3(.291,.102,.069),LIGHT,.53)
	_box(Vector3(0,.234,-3.16),Vector3(1.961,.179,.183),STEEL)
	_block(Vector3(0,.167,-3.233),Vector3(1.943,.32,.332))
	for k in 6:
		_box(Vector3(-.801+k*.32,.24,-3.061),Vector3(.124,.125,.024),BRASS,.091,Basis(Z,-.43))

# Gauges are recessed beneath a sloping hood. Their needles, zero graduations
# and ceramic faces retain parallax when inspected at arm's length.
func _dial(p:Vector3,f:Vector3,r:float,tilt:float) -> void:
	var right := U.cross(f)
	_rod(p-f*.077,p+f*.023,r*1.14,WEB,12,0.,true)
	_rim(p+f*.028,f,r*1.12,r*.132,r*.305,BRASS,0.,14)
	_rod(p+f*.018,p+f*.042,r*.985,Color("d4c195"),14,.27,true)
	for j in 9:
		var t := -.62+j*.542
		var v := right*cos(t)+U*sin(t)
		_bar(p+f*.045+v*r*.73,p+f*.045+v*r*.919,r*.073,INK if j!=0 else Color("ad2916"))
	var u := right*cos(tilt)+U*sin(tilt)
	_bar(p+f*.058-u*r*.18,p+f*.058+u*r*.791,r*.086,Color("a42a20"))
	_rod(p+f*.051,p+f*.075,r*.156,DARK,6,0.,true)

func _gallery() -> void:
	m = main
	# Upper service desk faces the landing. The control housing and surface
	# coincide with its box, set back from the clear part of the gallery.
	var counter := Vector3(.131,T,-3.984)
	_solid(counter+U*.381,Vector3(2.617,.762,.499),MOSS)
	_box(counter+U*.795,Vector3(2.761,.085,.604),COPPER)
	_box(counter+U*1.049-Z*.095,Vector3(2.58,.497,.232),WEB,0.,Basis(X,-.126))
	_block(counter+U*1.049-Z*.078,Vector3(2.582,.51,.245))
	_box(counter+U*1.311-Z*.073,Vector3(2.675,.058,.33),BRASS)
	m = near
	for j in 3:
		_dial(counter+X*(-.897+j*.49)+Z*.052+U*1.062,Z,.163,.732+j*.923)
		var a := counter+X*(-.882+j*.46)+Z*.182+U*.861
		_box(a,Vector3(.32,.048,.125),DARK)
		for s:float in SIDE:
			_box(a+X*.073*s+U*.033,Vector3(.092,.023,.079),GLACIER if s<0. else LIGHT,.58)
	for k in 6:
		var h := .126+.198*(.55+.45*sin(k*2.7))
		var p := counter+X*(.5+k*.113)+U*.911+Z*.049
		_box(p+U*.147,Vector3(.073,.317,.039),STEEL)
		_box(p+U*h*.5+Z*.027,Vector3(.051,h,.019),GLACIER if k!=5 else LIGHT,.71)
	for j in 4:
		var p := counter+Vector3(-.956+j*.626,.38,.246)
		_box(p,Vector3(.58,.623,.047),VERDIGRIS)
		_box(p+U*.178+Z*.048,Vector3(.259,.044,.086),BRASS)
		for k in 3: _box(p-U*(.08+k*.065)+Z*.033,Vector3(.286,.029,.026),WEB)
	# Ceramic relays and pipe joints wrap the west wall, visible from both exits.
	m = main
	_solid(Vector3(-2.191,.615,-.766),Vector3(.479,1.229,2.52),MOSS)
	_box(Vector3(-2.151,1.261,-.766),Vector3(.64,.104,2.58),COPPER)
	for j in 4:
		var z := -1.697+j*.619
		var p := Vector3(-1.944,.623,z)
		_box(p,Vector3(.064,.992,.575),VERDIGRIS)
		_box(p+X*.055+U*.27,Vector3(.087,.072,.272),BRASS)
		_box(p+X*.054-U*.047,Vector3(.062,.194,.403),INK)
		_box(p+X*.091-U*.047,Vector3(.023,.055,.302),LIGHT if j%2==0 else GLACIER,.54)
		for s:float in SIDE: _nut(p+U*.424+X*.041+s*Z*.203,X)
		var h := 1.753+.13*sin(j*2.11)
		var base := Vector3(-2.113,1.343,z)
		_rod(base,Vector3(base.x,h,z),.107,QUARTZ if j%2 else GLACIER,8,.422)
		for y:float in [1.341,h]:
			_rod(Vector3(base.x,y-.052,z),Vector3(base.x,y+.048,z),.143,BRASS,8,0.,true)
		_bar(Vector3(base.x,h,z),Vector3(-2.409,h+.15,z),.083,STEEL)
	for j in 3:
		var p := Vector3(-2.29,1.979+j*.151,-4.41)
		_rod(p,p+Z*7.84,.052+j*.008,[COPPER,VERDIGRIS,BRASS][j],7)
		for k in 6:
			var u := p+Z*(.675+k*1.22)
			_rod(u,u+Z*.085,.084+j*.008,STEEL,7)
	# The entry lip of the gallery doubles as the sill of a lookout.
	m = near
	for j in 5:
		var p := Vector3(-.947,T+.009,-2.61-j*.354)
		_box(p,Vector3(.088,.015,.231),GOLD,.14,Basis(U,.265))
	for j in 4:
		var p := Vector3(-2.141,T+.014,2.365+j*.311)
		_box(p,Vector3(.522,.02,.031),COPPER)
	m = main
	for p:Vector3 in [Vector3(-1.734,4.474,-2.506),Vector3(-3.331,4.489,1.902)]:
		_cage(p,X,.124)
		for side:float in SIDE:
			_bar(p+X*.16*side,p+X*.16*side+U*.679,.032,BRASS)

# The upper hopper takes the R05 line, gauge 1.12 m; the beam flanges line up
# exactly with the deck at (-3, 3.975, -25.5). No footings above the ore pad.
func _headhouse() -> void:
	m = main
	var start := -.38
	var end := 4.55
	var mid := (start+end)*.5
	var length := end-start
	_box(Vector3(mid,5.5175,-.9),Vector3(length,.215,2.18),STEEL)
	for side:float in SIDE:
		_box(Vector3(mid,5.795,-.9+side*.56),Vector3(length,.11,.075),LIP)
		var p := Vector3(mid,5.135,-.9+side*.967)
		_box(p,Vector3(length,.495,.116),WEB)
		for s:float in SIDE:
			_box(p+U*.241*s,Vector3(length,.068,.177),COPPER)
		for j in 8:
			var x := start+.24+j*.598
			_box(Vector3(x,5.130,p.z+side*.064),Vector3(.091,.502,.087),VERDIGRIS)
		var a := Vector3(1.999,3.349,-.9+side*1.263)
		var b := Vector3(4.241,4.922,-.9+side*.96)
		_bar(a,b,.192,STEEL,.241)
		_bar(a+U*.105,b+U*.105,.086,BRASS)
		_bar(a+U*1.374,a+X*1.052+U*.74-Z*(.15*side),.103,VERDIGRIS)
		_box(a,Vector3(.29,.384,.35),COPPER)
		_nut(a+X*.146,X,.079,LIP)
	for j in 10:
		_box(Vector3(start+.205+j*.488,5.6825,-.9),Vector3(.171,.115,1.68),OLD)
	# Monitor with a semicircular fan, louvred luminous clerestory and steep
	# folded cap. Relatively narrow so its raised silhouette reads from the gate.
	var c := Vector3(-.203,0,-.878)
	for s:float in SIDE:
		var p := c+Z*(1.343*s)
		_box(p+U*6.361,Vector3(4.421,1.975,.149),MOSS)
		_box(p+U*5.676+Z*.096*s,Vector3(4.537,.162,.133),BRASS)
		_box(p+U*7.302+Z*.096*s,Vector3(4.591,.145,.151),COPPER)
		for i in 8:
			var u := p+X*(-1.873+i*.538)+Z*(.087*s)+U*6.511
			_box(u,Vector3(.471,1.234,.091),WEB)
			_box(u+Z*(.06*s),Vector3(.382,1.123,.059),LIGHT if (i%3)!=0 else Color("de7c4c"),.557,Basis.IDENTITY,2.)
			for k in 2:
				_box(u+Z*(.11*s)+U*(k-.5)*.352,Vector3(.404,.053,.043),VERDIGRIS)
		# Triangular end returns over the tracks. A hollow at the east face
		# accepts the gauge, beneath the geared ventilation fan in the gable.
		var e := c+X*(s*2.173)+U*7.29
		var tag := Vector2(1.,.04)
		m.tri(e-Z*(s*1.417),e+U*.963,e+Z*(s*1.417),STEEL,tag)
		var b := Basis(X,s*.56)
		_box(c+Vector3(0,7.828,.796*s),Vector3(4.817,.132,1.963),VERDIGRIS,0.,b)
		_box(c+Vector3(0,7.255,1.628*s),Vector3(4.953,.121,.121),BRASS)
		for j in 7:
			_box(c+Vector3(-2.339+j*.78,7.898,.816*s),Vector3(.065,.067,1.954),STEEL,0.,b)
		for k:float in SIDE:
			_box(c+Vector3(2.101*k,6.422,1.284*s),Vector3(.182,2.032,.216),STEEL)
			_bar(c+Vector3(2.126*k,6.728,1.287*s),c+Vector3(2.126*k,7.278,.674*s),.114,BRASS)
	_box(c+U*8.367,Vector3(4.951,.161,.167),COPPER)
	_box(c+Vector3(-2.1,6.372,0),Vector3(.128,2.217,2.64),DARK)
	_box(c+Vector3(2.143,7.27,0),Vector3(.199,.177,2.968),WEB)
	# External vent barrel with fan swept blades, mounted across the window run.
	var wheel := c+Vector3(.094,6.693,1.594)
	_rod(wheel-Z*.248,wheel,.94,DARK,20,0.,true)
	_rim(wheel+Z*.027,Z,.959,.128,.187,STEEL,0.,20)
	_rim(wheel+Z*.118,Z,.919,.048,.062,BRASS,0.,20)
	_rim(wheel+Z*.045,Z,.737,.048,.048,GLACIER,.64,20)
	for i in 8:
		var a := i*TAU/8.
		var v := X*cos(a)+U*sin(a)
		var u := -X*sin(a)+U*cos(a)
		var p := wheel+Z*.081
		m.face(p+v*.148-u*.022,p+v*.708-u*.242,p+v*.714+u*.06,p+v*.218+u*.103,VERDIGRIS.lightened(.058*(i%2)),Vector2(1.,.128))
		_nut(p+v*.861+Z*.079,Z,.052)
	_rod(wheel,wheel+Z*.182,.234,COPPER,12,.093,true)
	_rod(wheel+Z*.171,wheel+Z*.216,.157,BRASS,10,.092,true)

# Exhaust tower is fixed to the exposed bench, south of the northwest notch.
func _works() -> void:
	m = main
	var p := Vector3(-5.025,0,1.213)
	_solid(p+U*.269,Vector3(1.495,.63,1.62),PALETTE[2],Basis.IDENTITY,0.)
	_box(p+U*.567,Vector3(1.58,.173,1.692),STEEL)
	_lathe(p,U,[Vector2(.59,.676),Vector2(.83,.71),Vector2(1.15,.577),Vector2(4.14,.577),Vector2(4.67,.502),Vector2(5.41,.4),Vector2(8.164,.331),Vector2(8.39,.426),Vector2(8.581,.426),Vector2(8.582,.327),Vector2(8.198,.287)],12,[WEB,COPPER,VERDIGRIS,STEEL,COPPER,STEEL,COPPER,BRASS,WEB,DARK])
	_block(p+U*2.351,Vector3(1.121,3.713,1.125))
	for y:float in [.899,1.276,2.964,3.888,4.173,5.662,7.618,8.059]:
		var radius := .631 if y<4.2 else (.423 if y<7. else .371)
		_rod(p+U*(y-.055),p+U*(y+.047),radius,COPPER if y<4. else BRASS,12,0.,true)
	for i in 12:
		var v := X*cos(i*TAU/12.)+Z*sin(i*TAU/12.)
		_bar(p+v*.565+U*1.277,p+v*.565+U*4.137,.042,STEEL)
		_box(p+v*.568+U*3.415,Vector3(.158,.728,.159),LIGHT if i%2 else GLACIER,.69)
	for i in 2:
		var a := p+Z*(.339-.684*i)+U*(5.546+.334*i)
		_rod(a,a+X*2.086,.164,COPPER,9)
		_rod(a+X*2.005-U*.601,a+X*2.005+U*.098,.162,STEEL,9,0.,true)
		for j in 3:
			var b := a+X*(.657+j*.541)
			_rod(b-X*.067,b+X*.069,.21,VERDIGRIS,9,0.,true)
	# Connected pressure pipe wraps over the east entrance without intruding.
	for side:float in SIDE:
		var a := Vector3(2.218,.17,-.9+side*1.629)
		var b := Vector3(2.218,2.969,a.z)
		var c := Vector3(2.218,3.393,a.z-side*.415)
		_rod(a,b,.12,COPPER,9)
		_rod(b-U*.041,c+U*.036,.125,COPPER,9)
		_rod(c,c-Z*side*1.224,.12,COPPER,9)
		_block(a+U*1.375,Vector3(.227,2.77,.227))
		for y:float in [.31,1.009,2.25,2.739]:
			_rod(a+U*(y-.064),a+U*(y+.064),.152,VERDIGRIS,9,0.,true)
			_bar(a+U*y,a+U*y-X*.27,.078,STEEL)
		_box(a,Vector3(.352,.342,.341),WEB)

func _plant() -> void:
	m = main
	# The stair undercroft is enclosed by a bolted pump housing. A loop under the
	# landing would otherwise strand a player between the ramp and the rock face.
	_solid(Vector3(-3.313,1.224,-3.373),Vector3(1.61,2.514,2.141),PALETTE[1],Basis.IDENTITY,0.)
	_solid(Vector3(-1.956,1.226,-3.63),Vector3(1.029,2.453,1.471),MOSS)
	_box(Vector3(-1.963,1.266,-2.865),Vector3(.93,1.839,.144),WEB)
	for side:float in SIDE:
		_box(Vector3(-1.966+side*.47,1.244,-2.786),Vector3(.072,2.34,.097),COPPER)
	for j in 8:
		_box(Vector3(-1.963,.493+j*.127,-2.763),Vector3(.817,.066,.073),STEEL,0.,Basis(X,.304))
	var hand := Vector3(-1.964,1.786,-2.629)
	_rod(hand-Z*.301,hand,.079,LIP,8,0.,true)
	_rim(hand,Z,.329,.038,.071,COPPER,0.,12)
	for k in 3:
		var a := TAU*k/3.
		_bar(hand,hand+X*.296*cos(a)+U*.296*sin(a),.039,BRASS)
	# East wall: actual framed clerestory bays, double diagonal tie bars.
	for row in 2:
		var z := 1.928 if row==0 else -3.251
		var w := 2.52 if row==0 else 1.58
		var p := Vector3(1.974,3.664,z)
		_box(p,Vector3(.131,1.847,w),WEB)
		for j in 5:
			var glass := p+Z*((j-2.)*(w-.139)/5.)+X*.08
			_box(glass,Vector3(.072,1.623,(w-.291)/5.),LIGHT if (row+j)%3!=1 else Color("af6339"),.43,Basis.IDENTITY,2.)
			_box(glass-X*.437,Vector3(.035,1.453,(w-.281)/5.),GLACIER if (row+j)%3==1 else LIGHT,.416,Basis.IDENTITY,2.)
		for side:float in SIDE:
			_box(p+X*.157+U*.326*side,Vector3(.081,.061,w),VERDIGRIS)
			_box(p-X*.417+U*.321*side,Vector3(.072,.062,w),STEEL)
			_bar(p+X*.183+Z*(side*w*.456)-U*.835,p+X*.183+U*.851,.078,BRASS)
	# Protected west lane and handrail nose: the main arch no longer opens
	# onto a narrow slit between its pier and the stair.
	var base := Vector3(-2.073,0,3.391)
	_solid(base+U*1.201,Vector3(.698,2.428,.295),MOSS)
	for j in 7:
		_box(base+U*(.298+j*.129)+Z*.17,Vector3(.59,.076,.087),STEEL,0.,Basis(X,.312))
	_box(base+U*1.615+Z*.159,Vector3(.575,.804,.062),WEB)
	_box(base+U*1.615+Z*.201,Vector3(.464,.704,.052),VERDIGRIS)
	_bar(base+U*1.42+Z*.243,base+U*1.813+Z*.243,.063,MILK)
	for side:float in SIDE: _bar(base+U*1.642+X*(side*.161)+Z*.243,base+U*1.818+Z*.243,.066,MILK)
	# Exposed hull trim follows the horizontal bracing, not a floating screen.
	_box(Vector3(-1.758,2.597,3.854),Vector3(1.571,.316,.125),WEB)
	_box(Vector3(-1.758,2.475,3.927),Vector3(1.593,.051,.041),BRASS)
	for j in 7:
		var p := Vector3(-2.391+.212*j,2.644,3.924)
		_box(p,Vector3(.086,.162,.04),BRASS,.094,Basis(Z,-.46))
		_nut(p+U*.147+Z*.022,Z,.023)
	m = near
	# Running cable clamps and small clamps for the high-pressure return line.
	for j in 4:
		var p := Vector3(-2.398,1.276,.862+j*.636)
		_box(p,Vector3(.054,1.442,.557),STEEL)
		_box(p+X*.036,Vector3(.048,1.312,.433),MOSS)
		for s:float in SIDE: _nut(p+X*.071+U*.569*s,X,.045)
	m = main

# The east sorting line and all of its gameplay remain independent. Shallow
# maintenance façade on the cliff side, outside the gantry loading envelope.
func _east() -> void:
	m = main
	_solid(Vector3(.147,1.84,.069),Vector3(.253,3.913,7.146),WEB)
	for j in 3:
		var z := -2.302+j*2.363
		var h := [4.57,5.789,4.971][j] as float
		_solid(Vector3(.105,h*.5,z),Vector3(.156,h,2.286),STEEL)
		_box(Vector3(.074,h-.083,z),Vector3(.526,.168,2.439),COPPER)
		_box(Vector3(.022,1.253,z),Vector3(.06,1.801,2.081),MOSS)
		for i in 5:
			var p := Vector3(-.023,1.396,z+(i-2)*.39)
			_box(p,Vector3(.073,1.658,.351),VERDIGRIS if i%2==0 else Color("346b69"))
			_nut(p+U*.701-X*.038,-X,.034)
		for y:float in [.329,2.342,h-.39]:
			_box(Vector3(.047,y,z),Vector3(.266,.168,2.38),COPPER)
		for k in 6:
			var p := Vector3(.012,2.936,z+(k-2.5)*.352)
			_box(p,Vector3(.142,.763,.325),LIGHT if (k+j)%4!=0 else Color("d08653"),.544,Basis.IDENTITY,2.)
			_box(p-X*.093,Vector3(.061,.062,.337),STEEL)
		for k in 4:
			_box(Vector3(.015,3.457+k*.134,z),Vector3(.138,.075,1.99),WEB,0.,Basis(Z,.162))
		for side:float in SIDE:
			var p := Vector3(.062,0,z+side*1.155)
			_box(p+U*(h*.5),Vector3(.258,h,.101),STEEL)
			_box(p+U*1.216,Vector3(.289,2.494,.136),WEB)
			_box(p+U*.296,Vector3(.337,.649,.164),PALETTE[2],0.,Basis.IDENTITY,0.)
		if j==1:
			var p := Vector3(-.094,4.626,z)
			_rod(p+X*.109,p-X*.027,.647,DARK,16,0.,true)
			_rim(p-X*.084,-X,.669,.095,.134,BRASS,0.,16)
			for k in 7:
				var y := (k-3.)*.145
				_box(p+U*y-X*.077,Vector3(.124,.056,2.*sqrt(.56*.56-y*y)),VERDIGRIS,0.,Basis(Z,-.381))
	_box(Vector3(-.064,2.426,.073),Vector3(.196,.14,7.141),BRASS)
	_block(Vector3(-.027,1.265,.076),Vector3(.086,2.466,7.112))
	for j in 4:
		var z := -3.321+j*2.253
		_cage(Vector3(-.176,2.09,z),U,.098)
		_bar(Vector3(-.176,2.25,z),Vector3(-.176,2.429,z),.066,STEEL)

# A single opaque material with vertex pigments and separate emissive zones.
# Baked occlusion pockets, stratification, oxidation and brushed glints are
# evaluated at metre scale; no light nodes, alpha passes or imported textures.
const SHADER := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform bool fine = true;
varying vec3 site;
varying vec3 grain;
void vertex() {
	site = VERTEX;
	grain = abs(NORMAL);
}
float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}
float oxide(vec2 v) {
	vec2 i=floor(v); vec2 f=fract(v); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
void fragment() {
	vec3 ink = COLOR.rgb;
	vec2 p = vec2(site.x + site.z*.771,site.y + site.z*.327 - site.x*.221);
	vec2 sheet = grain.y>.8 ? site.xz : (grain.z>grain.x ? site.xy : site.zy);
	float d = max(length(dFdx(site)),length(dFdy(site)));
	float closeup = 1.-smoothstep(.012,.065,d);
	float stain = .5;
	float grainy = .5;
	if (fine) {
		stain = oxide(p*2.18);
		grainy = oxide(sheet*vec2(37.4,11.7)+stain*1.92);
	}
	float scratches = fract(sheet.y*91.0 + sheet.x*.12 + .49*grainy);
	float satin = (scratches-.5)*closeup*(1.-smoothstep(.003,.011,d));
	float rim = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float steel = step(.5,UV.x) - step(1.5,UV.x);
	float glass = step(1.5,UV.x);
	float rough = .87;
	if (UV.x < .5) {
		float seam = sin(26.*site.y+site.x*.447+site.z*1.9+stain*2.1);
		ink *= .717+.347*stain+.192*grainy+.113*seam;
		ink += vec3(.088,.054,.107)*smoothstep(.8,.92,grainy)*closeup;
	} else if (UV.x < 1.5) {
		float wear = smoothstep(.685,.86,stain*.652+grainy*.348);
		vec3 patina = ink.r>ink.b ? vec3(.149,.334,.322) : vec3(.457,.257,.196);
		ink *= .823+.264*stain+.127*grainy+.087*satin;
		ink = mix(ink, patina, .394*wear);
		rough = .482+.151*wear-.085*grainy;
	} else {
		rough = .23;
	}
	float occlusion = .682+.318*smoothstep(-.012,.653,site.y);
	ink *= occlusion;
	// Local glaze from the caged lamps, cold bore and control instruments.
	vec3 v = vec3(abs(site.x)-1.65,site.y-1.68,site.z-3.87);
	vec3 w = vec3(site.x, site.y-1.26,site.z+3.18);
	vec3 t = vec3(site.x+2.01,site.y-1.59,site.z+.69);
	vec3 spill = vec3(.315,.134,.042)/(1.+dot(v,v)*3.65)
		+ vec3(.164,.055,.338)/(1.+dot(w,w)*1.58)
		+ vec3(.016,.095,.113)/(1.+dot(t,t)*3.25);
	if (site.y < 3.8) ink += spill*(.47+steel*.38);
	if (!OUTPUT_IS_SRGB) { ink=pow(max(ink,vec3(.001)), vec3(2.2)); }
	ALBEDO = ink;
	METALLIC = steel*.335;
	ROUGHNESS = rough;
	EMISSION = ink*(UV.y+.077*steel+.035) + glass*vec3(.02,.028,.068)*rim*rim;
}
"""
