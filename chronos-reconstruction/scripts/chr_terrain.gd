extends RefCounted

## Chronos • hydraulic meridian. The level, physical contact surface and
## landmark sampler use exactly the same SW–NE split, including on fast.
const RIM := "res://scripts/world_perimeter.gd"
const PITCH := 0.5
const LEFT := -24.0
const TOP := -31.0
const NX := 97
const NZ := 93
const COUNT := NX*NZ
static var _y := PackedFloat32Array()

# The outer city is split in elevation; the gate still closes on a single
# datum at z=-7.12. A stair-like series of *slopes* rather than riser boxes
# climbs to the observatory. West/east inclines flank a broad level court.
static func _form(x: float,z: float) -> float:
	var a := absf(x)
	if z > -6.5:
		return -signf(x)*.65*smoothstep(8.5,13.,a)*clampf((z+6.5)/1.5,0.,1.)
	if z >= -7.5: return 0.
	if z <= -21.: return 1.35
	var d := -z
	var high := .675*clampf((d-16.)/1.5,0.,1.)+.675*clampf((d-19.5)/1.5,0.,1.)
	if a<=10.: return high
	# Two drained spillways in cut stone. The north and west branching
	# approaches have a gentle return grade; no dead-end pits.
	var river := 14.85+1.05*sin((d-8.)*.41)+.55*signf(x)
	var lateral := 1.-smoothstep(1.05,5.95,absf(a-river))
	var bank := smoothstep(10.,12.5,a)
	var hollow := smoothstep(7.5,13.,d)*(1.-smoothstep(13.,21.,d))
	var bankcrest := .52*smoothstep(17.,22.,a)*smoothstep(7.5,13.4,d)*(1.-smoothstep(15.,21.,d))
	var cut := -1.45*smoothstep(7.5,13.,d)+2.8*smoothstep(13.,21.,d)
	return lerpf(high,cut,lateral*bank)+bankcrest+.055*sin(x+z*.8)*hollow*bank

static func _bake() -> void:
	_y.resize(COUNT)
	for j in NZ:
		for i in NX:
			_y[j*NX+i] = _form(LEFT+PITCH*i,TOP+PITCH*j)

static func height(x: float,z: float) -> float:
	if _y.is_empty(): _bake()
	var u := clampf((x-LEFT)/PITCH,0.,NX-1.)
	var v := clampf((z-TOP)/PITCH,0.,NZ-1.)
	var i := mini(NX-2,floori(u))
	var j := mini(NZ-2,floori(v))
	u -= i
	v -= j
	var k := j*NX+i
	if u+v<=1.:
		return _y[k]*(1.-u-v)+_y[k+1]*u+_y[k+NX]*v
	return _y[k+NX+1]*(u+v-1.)+_y[k+1]*(1.-v)+_y[k+NX]*(1.-u)

const FINISH := "res://scripts/chr_terrain.gdshader"
const GRAIN := "res://scripts/chr_terrain_vellum.bin"

static func _skin(q: int) -> Material:
	if ResourceLoader.exists(FINISH) and FileAccess.file_exists(GRAIN):
		var data := FileAccess.get_file_as_bytes(GRAIN)
		if data.size()==256*256*4:
			var grain := Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,data)
			grain.generate_mipmaps()
			var sheet := ShaderMaterial.new()
			sheet.resource_name = "Chronos | weathered masonry and cast copper"
			sheet.shader = load(FINISH)
			sheet.set_shader_parameter("grain",ImageTexture.create_from_image(grain))
			sheet.set_shader_parameter("fine",q>0)
			return sheet
	# Physics-only probes and interrupted optional packs can still stand.

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .82
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return mat

static func _put(parent: Node3D,label: String,arrays: Array,mat: Material) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.material_override = mat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

static func _floor(root: Node3D,ring: PackedVector2Array,mat: Material) -> void:
	var pos := PackedVector3Array()
	var norm := PackedVector3Array()
	var tint := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	pos.resize(COUNT)
	norm.resize(COUNT)
	tint.resize(COUNT)
	uv.resize(COUNT)
	idx.resize(6*(NX-1)*(NZ-1))
	var off := 0
	var stone := Color("77808a")
	var ivory := Color("c2b19a")
	var deep := Color("405763")
	for j in NZ:
		var z := TOP+j*PITCH
		for i in NX:
			var k := j*NX+i
			var x := LEFT+i*PITCH
			var y := _y[k]
			pos[k] = Vector3(x,y,z)
			var dx := _y[k+int(i<NX-1)]-_y[k-int(i>0)]
			var dz := _y[k+NX*int(j<NZ-1)]-_y[k-NX*int(j>0)]
			norm[k] = Vector3(-dx,PITCH*2.,-dz).normalized()
			var track := minf(absf(x),minf(absf(z-4.),absf(z+18.5)))
			track = minf(track,absf(absf(x)-6.5)+maxf(0.,z+8.))
			var road := 1.-smoothstep(.68,1.43,track)
			var wet := smoothstep(.7,1.65,-y)
			var variation := .085*sin(x*.69-z*.36)*cos(z*1.1+x*.23)
			var ink := stone.lerp(ivory,.21+.67*road+variation).lerp(deep,.92*wet)
			tint[k] = ink
			uv[k] = Vector2(x,z)
			if i==NX-1 or j==NZ-1: continue
			# Retain a narrow overlap beneath the sill, not a floating square
			# of floor extending through the outer galleries.
			if not Geometry2D.is_point_in_polygon(Vector2(x+.25,z+.25),ring):
				var corner := Vector2(x,z)
				if not (Geometry2D.is_point_in_polygon(corner,ring) or Geometry2D.is_point_in_polygon(corner+Vector2(.5,.5),ring) or Geometry2D.is_point_in_polygon(corner+Vector2(0.,.5),ring) or Geometry2D.is_point_in_polygon(corner+Vector2(.5,0.),ring)): continue
			idx[off] = k
			idx[off+1] = k+1
			idx[off+2] = k+NX
			idx[off+3] = k+1
			idx[off+4] = k+1+NX
			idx[off+5] = k+NX
			off += 6
	idx.resize(off)
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = pos
	channels[Mesh.ARRAY_NORMAL] = norm
	channels[Mesh.ARRAY_COLOR] = tint
	channels[Mesh.ARRAY_TEX_UV] = uv
	var tags := PackedVector2Array()
	tags.resize(COUNT)
	channels[Mesh.ARRAY_TEX_UV2] = tags
	channels[Mesh.ARRAY_INDEX] = idx
	var ground := _put(root,"ChronosTerraces",channels,mat)
	var bed := StaticBody3D.new()
	bed.name = "MeridianFloor"
	ground.add_child(bed)
	var elevations := PackedFloat32Array()
	elevations.resize(COUNT)
	for k in COUNT: elevations[k] = _y[k]/PITCH
	var hm := HeightMapShape3D.new()
	hm.map_width = NX
	hm.map_depth = NZ
	hm.map_data = elevations
	var hit := CollisionShape3D.new()
	hit.shape = hm
	hit.position = Vector3(LEFT+(NX-1)*PITCH*.5,0.,TOP+(NZ-1)*PITCH*.5)
	hit.scale = Vector3.ONE*PITCH
	bed.add_child(hit)

static func _containment(root: Node3D,ring: PackedVector2Array) -> void:
	var body := StaticBody3D.new()
	body.name = "ContourCollision"
	root.add_child(body)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i+1)%ring.size()]
		var t := (b-a).normalized()
		var outward := Vector2(-t.y,t.x)
		var center := (a+b)*.5+outward*.38
		var shape := BoxShape3D.new()
		shape.size = Vector3(a.distance_to(b),9.,.76)
		var hit := CollisionShape3D.new()
		hit.shape = shape
		hit.name = "Embankment%02d"%i
		hit.position = Vector3(center.x,1.44,center.y)
		hit.rotation.y = -atan2(t.y,t.x)
		body.add_child(hit)

static func build(root: Node3D,at: Callable,q: int) -> void:
	if root.has_node("ChronosTerraces"): return
	if _y.is_empty(): _bake()
	if OS.is_debug_build() and at.is_valid():
		var pad: Vector3 = at.call(9.1,-24.6)
		if absf(pad.y-1.35)>.002: push_warning("Chronos: expedition.at() is not sampling the meridian")
	var ring: PackedVector2Array = load(RIM).outline(3)
	var group := Node3D.new()
	group.name = "WorldPerimeter"
	root.add_child(group)
	var skin := _skin(q)
	_floor(root,ring,skin)
	_containment(group,ring)
	var craft = new()
	var level := clampi(q,0,2)
	
	craft._coping(group,ring,skin)
	craft._viaducts(group,ring,level,skin)
	craft._roofline(group,level,skin)

# CPU-built architecture, batched into contiguous strips. Material selectors:
# 0 wear-polished paving, 1 ashlar, 2 relief/cornices, 3 copper, 4 lantern.
const ASH := Color("a99a88")
const LIMESTONE := Color("cdbda3")
const GRAPHITE := Color("45505c")
const DARK := Color("273542")
const COPPER := Color("497d7b")
const BRASS := Color("bc8f59")
const LIGHT := Color("ffcd88")
const INK := Color("172939")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var _pos := PackedVector3Array()
var _norm := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _kind := PackedVector2Array()
var _idx := PackedInt32Array()
var _basis := Transform3D.IDENTITY

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,surface: float=2.,start := 0.) -> void:
	var j := _pos.size()
	var n := (d-a).cross(b-a).normalized()
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	if w<.0001 or h<.0001: return
	_pos.append(a)
	_pos.append(b)
	_pos.append(c)
	_pos.append(d)
	_uv.append(Vector2(start,0.))
	_uv.append(Vector2(start+w,0.))
	_uv.append(Vector2(start+w,h))
	_uv.append(Vector2(start,h))
	var selector := Vector2(surface,0.)
	for k in 4:
		_norm.append(n)
		_color.append(col)
		_kind.append(selector)
	_idx.append(j)
	_idx.append(j+1)
	_idx.append(j+2)
	_idx.append(j)
	_idx.append(j+2)
	_idx.append(j+3)

func _flush(root: Node3D,label: String,mat: Material) -> void:
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = _pos
	channels[Mesh.ARRAY_NORMAL] = _norm
	channels[Mesh.ARRAY_COLOR] = _color
	channels[Mesh.ARRAY_TEX_UV] = _uv
	channels[Mesh.ARRAY_TEX_UV2] = _kind
	channels[Mesh.ARRAY_INDEX] = _idx
	_put(root,label,channels,mat)
	_pos = PackedVector3Array()
	_norm = PackedVector3Array()
	_color = PackedColorArray()
	_uv = PackedVector2Array()
	_kind = PackedVector2Array()
	_idx = PackedInt32Array()

# Cross-section: submerged foundation, battered stone toe, bevel mouldings,
# recessed wall, copper drip rail, two-piece coping and a continuous apron.
const EDGE := [
	Vector2(0.,-.81),Vector2(.0,.13),Vector2(.044,.182),Vector2(.099,.182),
	Vector2(.099,.69),Vector2(.042,.729),Vector2(.042,.783),Vector2(-.008,.783),
	Vector2(-.008,.892),Vector2(.051,.955),Vector2(.54,.955),
	Vector2(.61,.888),Vector2(.61,.05),Vector2(1.03,-.08),Vector2(1.03,-2.)
]
const COURSE := [GRAPHITE,ASH,GRAPHITE,ASH,DARK,BRASS,INK,GRAPHITE,LIMESTONE,
	Color("b09e84"),Color("7e776c"),DARK,Color("796857"),DARK]
const SURFACE := [2.,2.,2.,1.,2.,3.,2.,2.,3.,1.,2.,2.,2.,2.]

func _coping(root: Node3D,ring: PackedVector2Array,mat: Material) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i+1)%ring.size()]
		var t := (b-a).normalized()
		var outward := Vector2(-t.y,t.x)
		var prev := (a-ring[posmod(i-1,ring.size())]).normalized()
		var miter := (outward+Vector2(-prev.y,prev.x)).normalized()
		miter /= maxf(.6,miter.dot(outward))
		var count := ceili(a.distance_to(b)/1.62)
		for j in count:
			var p := a.lerp(b,float(j)/count)
			var n := miter if j==0 else outward
			var foot := Vector3(p.x,height(p.x,p.y),p.y)
			var row := PackedVector3Array()
			for cross: Vector2 in EDGE:
				row.append(foot+Vector3(n.x*cross.x,cross.y,n.y*cross.x))
			rows.append(row)
	var start := 0.
	for i in rows.size():
		var a := rows[i]
		var b := rows[(i+1)%rows.size()]
		for k in COURSE.size():
			_quad(a[k],b[k],b[k+1],a[k+1],COURSE[k],SURFACE[k],start)
		start += a[0].distance_to(b[0])
	_flush(root,"HewnLimestoneSill",mat)

func _panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,kind := 2.) -> void:
	_quad(_basis*a,_basis*b,_basis*c,_basis*d,col,kind)

# One frustum with independent taper and offset. No hidden backs under
# buttresses or roofs in the outer ring. Interior faces are shaded via
# colour so that turning off realtime shadows cannot flatten the profiles.
func _mass(p: Vector3,w: float,depth: float,h: float,col: Color,kind := 2.,cap_width: float=1.,cap_depth: float=1.,back := false,top := true) -> void:
	var dx := X*w*.5
	var dz := Z*depth*.5
	var rise := p+Y*h
	var a := p-dx-dz
	var b := p+dx-dz
	var c := p+dx+dz
	var d := p-dx+dz
	var e := rise-dx*cap_width-dz*cap_depth
	var f := rise+dx*cap_width-dz*cap_depth
	var g := rise+dx*cap_width+dz*cap_depth
	var k := rise-dx*cap_width+dz*cap_depth
	_panel(a,b,f,e,col,kind)
	_panel(d,a,e,k,col.darkened(.11),kind)
	_panel(b,c,g,f,col.darkened(.06),kind)
	if back: _panel(c,d,k,g,col,kind)
	if top: _panel(e,f,g,k,col,kind)

func _frieze(x: float,y: float,z: float,w: float,h: float,col: Color,kind := 2.) -> void:
	var p := Vector3(x-w*.5,y,z)
	_panel(p,p+X*w,p+X*w+Y*h,p+Y*h,col,kind)

func _arch(x: float,r: float,y: float,z: float,n: int,tint: Color,q: int) -> void:
	# Splayed reveals and discrete wedge stones, not flat arch textures.
	var origin := Vector3(x,y,z)
	var depth := .29
	var outer := r+.27
	var a := X
	for i in n:
		var t := PI*(i+1)/n
		var b := Vector3(cos(t),sin(t),0.)
		var key := (i==n>>1)
		var col := LIMESTONE if key else tint.darkened(.079*absf(sin(i*3.86)))
		var p := origin+a*r
		var s := origin+b*r
		var v := origin+a*outer
		var u := origin+b*outer
		_panel(p,v,u,s,col)
		_panel(s,s+Z*depth,p+Z*depth,p,GRAPHITE)
		if q>0:
			_panel(v,v+Z*.057,u+Z*.057,u,DARK)
			var m := origin+a*(outer+.061)
			var l := origin+b*(outer+.061)
			_panel(v,m,l,u,BRASS,3.)
		a = b
	for side: float in [-1.,1.]:
		var place := x+side*(r+.135)
		_mass(Vector3(place,-.34,z+.13),.27,.26,y+.34,tint,2.,1.,1.,false,false)
		_mass(Vector3(place,y-.086,z+.106),.406,.39,.115,LIMESTONE)
		_mass(Vector3(place,.61,z+.066),.45,.42,.28,GRAPHITE)

# Short rows of inhabited viaducts outside the original collision contour.
# The large gate, the two northern landmarks and the view behind the return
# portal retain deliberate sky corridors, not a featureless wall to the sky.
func _viaducts(root: Node3D,ring: PackedVector2Array,q: int,mat: Material) -> void:
	var id := 0
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i+1)%ring.size()]
		var t := (b-a).normalized()
		var out := Vector2(-t.y,t.x)
		var local := Basis(Vector3(t.x,0,t.y),Y,Vector3(out.x,0.,out.y))
		var count := maxi(1,roundi(a.distance_to(b)/4.32))
		var span := a.distance_to(b)/count
		for j in count:
			id += 1
			var p := a.lerp(b,(j+.5)/count)
			var foot := height(p.x,p.y)
			var center := Vector3(p.x,foot,p.y)
			_basis = Transform3D(local,center)
			var tier := .27*sin(i*1.225+j*.43)+.13*cos(id*1.37)
			var low := i in [0,1,7,13] or (i==4 and j>2) or (i==10 and j<2) or (id%7==0)
			var cap := (1.24+tier*.69 if low else 4.29+tier)
			var long := span+minf(span*.27,.65)
			var wall := GRAPHITE.lerp(Color("85776d"),.53+tier)
			var depth := 3.17+.28*sin(id*2.15)
			var front := depth-1.42
			_mass(Vector3(0.,-3.72,depth),long,2.84,cap+3.72,wall,1.,1.,1.,true,true)
			_mass(Vector3(0.,cap-.31,depth-.08),long+.14,3.09,.17,DARK)
			_mass(Vector3(0.,cap-.147,depth-.04),long+.19,3.19,.166,ASH)
			if low: continue
			var radius := minf(1.43,span*.331)
			var spring := cap-.81-radius
			var r0 := front-.306
			_frieze(0.,.11,front-.022,radius*2.+.16,spring-.03,INK)
			_arch(0.,radius,spring,r0,7 if q==0 else 11,ASH.lerp(LIMESTONE,.38),q)
			for k in 3:
				var u := (k-1)*radius*.56
				var w := radius*.3
				var y := .71+float((id+k)%3)*.07
				var h := spring-y-.13
				_frieze(u,y,front-.045,w+.104,h+.093,GRAPHITE)
				var lit := (id*3+k*5)%7<4 or id%4==0
				_frieze(u,y+.04,front-.067,w,h,LIGHT if lit else COPPER,4. if lit else 3.)
				if q>0:
					_frieze(u,y+.04,front-.079,.036,h,INK)
					_frieze(u,y+h*.63,front-.081,w,.048,INK)
			_mass(Vector3(-span*.5,.02,r0+.21),.55,.94,cap-.33,wall.lightened(.11),1.,.8,.85,false,true)
			_mass(Vector3(-span*.5,cap-.81,r0+.21),.61,1.,.18,BRASS,3.)
			if id%3!=1:
				_mass(Vector3(.0,cap+.018,depth),long,2.88,1.08+absf(tier),COPPER.darkened(.21+absf(tier)*.14),3.,.73,.11,true,true)
				_mass(Vector3(span*.22,cap+.48,depth+.26),.45,.49,1.31,GRAPHITE,1.)
				_mass(Vector3(span*.22,cap+1.79,depth+.26),.59,.66,.15,BRASS,3.)
	_flush(root,"ArcadedEmbankments",mat)

# Distant terrace: overlap the buildings at their feet so no open abyss
# shows between the inside frame and the inhabited pear-green rooftops.
func _roofline(root: Node3D,q: int,mat: Material) -> void:
	var n: int = [39,48,54][q]
	for i in n:
		var u := TAU*i/n
		var dir := Vector3(cos(u),0.,sin(u))
		var tan := Vector3(dir.z,0.,-dir.x)
		var r := 35.5+1.88*sin(u*8.15)+1.2*cos(i*1.363)
		_basis = Transform3D(Basis(tan,Y,dir),Vector3(0.,0.,-8.5)+dir*r)
		var tooth := .4*sin(u*11.)+.26*cos(u*21.)+.34*sin(i*1.76)
		var quiet := 1.-smoothstep(.0,.35,absf(dir.x))
		var roof := 6.93+tooth*3.94+sin(u*4.)*2.4-quiet*2.41
		var w := (TAU*r/n)*1.19
		var color := Color("526378").lerp(Color("877d77"),.39+tooth*.37)
		var patina := Color("315059").lerp(Color("59908b"),.45+tooth*.51)
		var loft := 1.65+.65*absf(tooth)
		_mass(Vector3(0,-6.7,0),w,5.51,roof+6.7,color,2.,1.,1.,true,true)
		_mass(Vector3(0,roof-.32,0),w+.18,5.83,.24,GRAPHITE)
		_mass(Vector3(0,roof-.08,0),w+.4,5.96,loft,patina,3.,.76,.11,true,true)
		for k in (3 if q==0 else 5):
			var bx := (float(k)-1. if q==0 else float(k)-2.)*w*(.27 if q==0 else .164)
			_frieze(bx,roof-2.37,-2.79,w*.085,1.45,DARK)
			if (k+3*i)%4!=0:
				_frieze(bx,roof-2.25,-2.81,w*.057,1.1,LIGHT.darkened(.11),4.)
		if i%4!=0 or quiet>.41: continue
		var watch := 2.73+absf(tooth)*3.76
		_mass(Vector3(0.,roof-.16,.36),w*.49,3.26,watch,color,1.,1.,1.,true)
		_mass(Vector3(0.,roof+watch-.34,.36),w*.56,3.61,.29,ASH,2.,1.,1.,true)
		_mass(Vector3(0.,roof+watch-.05,.36),w*.62,3.91,2.45,patina,3.,.1,.12,true)
		_mass(Vector3(0.,roof+watch+2.25,.36),.16,.16,1.16,BRASS,3.,.48,.48,true)
		for j in 3: _frieze((j-1)*w*.12,roof+watch-1.84,-1.31,w*.066,1.13,LIGHT,4.)
	_flush(root,"CopperGables",mat)
