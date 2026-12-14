extends RefCounted

## Кубариум · Главный разрез. The old survey footprint is invariant, including
## its re-entrant corners. At every quality the field, its continuous height
## sampler and the physics surface share one diagonal (NE to SW) per cell.
const LIMITS := "res://scripts/world_perimeter.gd"
const FINISH := "res://scripts/cub_finish.gd"
const PITCH := .5
const WEST := -24.0
const NORTH := -31.0
const NX := 97
const NZ := 93
const COUNT := NX*NZ

# Loose-material aprons; directions are survey metres, not texture repeats.
# The crossing east and west is level along the rails until the geode ramp.
const ROUTES := [
	[1.23,[Vector2(0,12.5),Vector2(.05,8.2),Vector2(-.37,5.3),Vector2(-.17,4.0),
		Vector2(-.9,1.58),Vector2(-.48,-1.7),Vector2(.02,-4.88),Vector2(0,-7.68)]],
	[1.39,[Vector2(-15.9,4),Vector2(14.55,4)]],
	[1.04,[Vector2(-12.2,4),Vector2(-15.1,3.54),Vector2(-17.7,1.63),Vector2(-19.1,1.31)]],
	[.69,[Vector2(-14.63,3.97),Vector2(-16.4,6.11)]],
	[.99,[Vector2(14,4),Vector2(16.79,4),Vector2(18.86,3.1),Vector2(19.2,.1)]],
	[.69,[Vector2(16.71,4),Vector2(16.7,6.4)]],
	[.78,[Vector2(-1,2.4),Vector2(-3.68,1.6),Vector2(-5.23,-1.7),Vector2(-5.03,-4)]],
	[.73,[Vector2(.81,3.55),Vector2(3.14,1.9),Vector2(4.91,-2.14),Vector2(5.97,-3)]],
	[.99,[Vector2(0,-7.6),Vector2(-2.39,-7.89),Vector2(-4.39,-8.32),
		Vector2(-4.53,-10.51),Vector2(-2.22,-12.1),Vector2(-1.28,-14.5)]],
	[.92,[Vector2(0,-7.6),Vector2(2.6,-7.97),Vector2(4.33,-8.45),
		Vector2(4.34,-10.83),Vector2(1.48,-13.1),Vector2(-.42,-14.66)]],
	[1.13,[Vector2(-.92,-13.5),Vector2(-1.53,-15.27),Vector2(-5.2,-17.35),
		Vector2(-7.51,-19.58),Vector2(-7.55,-21.19)]],
	[.77,[Vector2(-6.19,-18.54),Vector2(-9.31,-19.28),Vector2(-10.92,-20.6)]],
	[1.04,[Vector2(-1.42,-14.72),Vector2(2.55,-16.23),Vector2(6.39,-17.92),
		Vector2(8.99,-20.97),Vector2(9.1,-24.6)]],
	[.65,[Vector2(-5.66,-25.5),Vector2(-3.89,-25.1),Vector2(-2.38,-22.12),
		Vector2(-2,-18.51),Vector2(-1.37,-15.57)]],
]
# Degree of flattening is local. External pads, lock, tunnel and rail staging
# are already level by construction. Keep the four actor capsules and all
# existing hand-mined finds firmly seated even on the weathered shoulders.
const FEET := [
	Vector2(-2,6), Vector2(2,5), Vector2(-4,3), Vector2(4,2), Vector2(0,1.3),
	Vector2(-6,-2), Vector2(6,-3), Vector2(-7,6), Vector2(7,7), Vector2(-5,-10),
	Vector2(5,-10), Vector2(0,-13), Vector2(4,8), Vector2(-4,8), Vector2(-2,-3),
	Vector2(3,-4), Vector2(3,3), Vector2(-5,-4), Vector2(7,4), Vector2(1,-10),
	Vector2(-16.4,6.1), Vector2(16.7,6.4), Vector2(-3.9,-25.1)
]
static var _field := PackedFloat32Array()

static func height(x: float,z: float) -> float:
	if _field.is_empty(): _bake()
	var u := clampf((x-WEST)/PITCH,0.,float(NX-1))
	var v := clampf((z-NORTH)/PITCH,0.,float(NZ-1))
	var i := mini(NX-2,floori(u))
	var j := mini(NZ-2,floori(v))
	u -= i
	v -= j
	var k := j*NX+i
	if u+v<=1.:
		return _field[k]*(1.-u-v)+_field[k+1]*u+_field[k+NX]*v
	return _field[k+NX+1]*(u+v-1.)+_field[k+1]*(1.-v)+_field[k+NX]*(1.-u)

static func _bench(x: float,z: float) -> float:
	# Two northern extraction levels, 2.7 m apart; approach is by continuous
	# haul grades, not steps in collision or clip ramps under the scenery.
	if z < -13.:
		var low := -1.65*smoothstep(13.,19.5,-z)
		var high := 1.05*smoothstep(13.,22.,-z)
		var y := lerpf(low,high,smoothstep(-3.,4.,x))
		var shoulder := smoothstep(13.5,17.4,absf(x)-.27*sin(z*1.21))
		var lip := .26+.84*(1.-smoothstep(.72,5.2,absf(z+20.9+.38*sin(x))))
		if x < 0.: shoulder *= smoothstep(14.,15.4,-x)
		return y+shoulder*lip*smoothstep(13.,17.16,-z)
	# Centre of the basin: level breakable seam at y=0, reachable from both
	# end aisles. A shallow saddle on either side dies before the lock.
	if z < -6.:
		if absf(x)<6.5: return 0.
		var flank := smoothstep(6.5,10.,absf(x)+.16*cos(z*1.43))
		return .49*flank*(1.-smoothstep(.16,2.52,absf(z+10.84)))
	if absf(x)<=4.: return 0.
	# West ramp reaches the entire geode floor, including its secret alcove.
	# All weighing pads, the guide and the straight eastern siding stay at 0.
	var west := -.9*smoothstep(11.,16.,-x)*smoothstep(-6.,-4.,z)
	var a := absf(x)
	if z < 2.5:
		var axis := 8.82+.45*sin(z*.94)-.22*z
		var b := 1.-smoothstep(.33,4.03,absf(a-axis))
		b *= smoothstep(4.,6.,a)*(1.-smoothstep(10.,11.94,a))
		var hump := (1.-smoothstep(.14,3.15,absf(z+.65)))*smoothstep(-5.9,-2.32,z)
		return west + b*hump*(.78+.12*cos(x*.45-z*1.3))
	if z<=5.5 or a>15.5: return west
	var crest := 9.41+.34*(z-8.7)+sin(z*.72)*.44
	var banks := (1.-smoothstep(.66,5.29,absf(a-crest)))*smoothstep(4.,6.,a)
	return west+banks*smoothstep(5.5,10.43,z)*(.93+.19*cos(x*.75+z*.63))

static func _bake() -> void:
	_field.resize(COUNT)
	for j in NZ:
		for i in NX:
			_field[j*NX+i] = _bench(WEST+i*PITCH,NORTH+j*PITCH)
	for p: Vector2 in FEET:
		var y := height(p.x,p.y)
		var a := roundi((p.x-WEST)/PITCH)
		var b := roundi((p.y-NORTH)/PITCH)
		for j in range(b-3,b+4):
			for i in range(a-3,a+4):
				var r := Vector2(WEST+i*PITCH,NORTH+j*PITCH).distance_to(p)
				var k := i+j*NX
				_field[k] = lerpf(y,_field[k],smoothstep(.75,1.64,r))

# Distances are rasterised only inside each segment's expanded rectangle.
# No dynamic decals, textures per patch, or quadratic polygon-distance pass.
static func _paint(dst: PackedFloat32Array,a: Vector2,b: Vector2,r: float,border: float) -> void:
	var d := r+border
	var left := maxi(0,floori((minf(a.x,b.x)-d-WEST)/PITCH))
	var right := mini(NX-1,ceili((maxf(a.x,b.x)+d-WEST)/PITCH))
	var top := maxi(0,floori((minf(a.y,b.y)-d-NORTH)/PITCH))
	var bottom := mini(NZ-1,ceili((maxf(a.y,b.y)+d-NORTH)/PITCH))
	for j in range(top,bottom+1):
		for i in range(left,right+1):
			var p := Vector2(WEST+i*PITCH,NORTH+j*PITCH)
			var q := Geometry2D.get_closest_point_to_segment(p,a,b)
			var k := i+j*NX
			dst[k] = minf(dst[k],p.distance_to(q)-r)

static func _floor(root: Node3D,ring: PackedVector2Array,finish: Material) -> void:
	var track := PackedFloat32Array()
	track.resize(COUNT)
	track.fill(1.05)
	for route: Array in ROUTES:
		var line: Array = route[1]
		for k in range(1,line.size()): _paint(track,line[k-1],line[k],route[0],.98)
	var rim := PackedFloat32Array()
	rim.resize(COUNT)
	rim.fill(2.4)
	for k in ring.size(): _paint(rim,ring[k],ring[(k+1)%ring.size()],0.,2.4)
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var maps := PackedVector2Array()
	var minerals := PackedVector2Array()
	var indices := PackedInt32Array()
	positions.resize(COUNT)
	normals.resize(COUNT)
	colors.resize(COUNT)
	maps.resize(COUNT)
	minerals.resize(COUNT)
	indices.resize(6*(NX-1)*(NZ-1))
	var idx := 0
	var dark := Color("465968")
	var ash := Color("84919a")
	var ferric := Color("a37451")
	var ochre := Color("d0a770")
	var silica := Color("a1b5b9")
	for j in NZ:
		var z := NORTH+j*PITCH
		for i in NX:
			var k := j*NX+i
			var x := WEST+i*PITCH
			var y := _field[k]
			var dx := _field[k+int(i<NX-1)]-_field[k-int(i>0)]
			var dz := _field[k+NX*int(j<NZ-1)]-_field[k-NX*int(j>0)]
			var normal := Vector3(-dx,PITCH*2.,-dz).normalized()
			positions[k] = Vector3(x,y,z)
			normals[k] = normal
			# Dipping beds reappear in the roadbed and beside the other
			# quarry faces. Fines collect on level ground and thin at scarps.
			var dip := x*.76+z*1.14+.62*sin(z*.56-x*.32)
			var lens := sin(dip*.73+.55*cos(z*.8))*cos(.36*x-.22*z)
			var grit := sin(3.21*x-1.68*z+1.6*lens)*cos(3.17*z+.79*x)
			var strata := clampf(.52+.27*lens+.18*cos(dip*2.59)+grit*.15,.03,1.)
			var quartz := smoothstep(.44,.82,lens+.24*grit)
			var fault := smoothstep(.011,.093,1.-normal.y)
			var tread := 1.-smoothstep(-.57,.49,track[k]+.19*grit+.18*lens+.105*sin(.75*x-2.23*z))
			var edge := smoothstep(.04,1.58,rim[k])
			var roof := (1.-smoothstep(3.,7.25,absf(x)))*(1.-smoothstep(1.12,4.27,absf(z+9.99)))
			var col := dark.lerp(ash,strata).lerp(silica,.20*quartz+.13*fault)
			col = col.lerp(ferric.lerp(ochre,.49+.29*lens+.22*grit),tread*.82)
			col *= (.63+edge*.37)*(.97+grit*.086+.07*lens)*(1.-.23*roof)
			col.a = 1.
			colors[k] = col
			maps[k] = Vector2(tread,strata)
			minerals[k] = Vector2(0.,quartz)
			if i==NX-1 or j==NZ-1: continue
			# A sacrificial band of ground seals the irregular foot of the
			# cliff; the rest of the invisible outer rectangle is not drawn.
			if rim[k]>1. and not Geometry2D.is_point_in_polygon(Vector2(x,z),ring): continue
			indices[idx] = k
			indices[idx+1] = k+1
			indices[idx+2] = k+NX
			indices[idx+3] = k+1
			indices[idx+4] = k+NX+1
			indices[idx+5] = k+NX
			idx += 6
	indices.resize(idx)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = maps
	arrays[Mesh.ARRAY_TEX_UV2] = minerals
	arrays[Mesh.ARRAY_INDEX] = indices
	var ground := _put(root,"CubariumBenches",arrays,finish)
	# Uniformly scaled height maps match the rendered NE-SW triangles,
	# including raycasts by the contract guide at its legacy Y datum.
	var bed := StaticBody3D.new()
	bed.name = "BenchFloor"
	ground.add_child(bed)
	var elevations := PackedFloat32Array()
	elevations.resize(COUNT)
	for k in COUNT: elevations[k] = _field[k]/PITCH
	var hm := HeightMapShape3D.new()
	hm.map_width = NX
	hm.map_depth = NZ
	hm.map_data = elevations
	var hit := CollisionShape3D.new()
	hit.shape = hm
	hit.position = Vector3(WEST+(NX-1)*PITCH*.5,0.,NORTH+(NZ-1)*PITCH*.5)
	hit.scale = Vector3.ONE*PITCH
	bed.add_child(hit)

static func _put(parent: Node3D,label: String,arrays: Array,finish: Material) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.material_override = finish
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

static func _material() -> Material:
	if ResourceLoader.exists(FINISH):
		var library := load(FINISH)
		if library and library.has_method("terrain"): return library.terrain()
	# Also usable by the stand-alone migration/physics diagnostic scene.
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .91
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return mat

# Procedural walls use the same material sheet as the bench. COLOR : sRGB
# rock including contact shade. UV : haul dust, bedding grade. UV2 : cliff
# selector, silicification. Sharp normals preserve cleavage and ledge breaks.
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _palette := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()

func _emit(root: Node3D,label: String,finish: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _palette
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	_put(root,label,arrays,finish)
	_verts = PackedVector3Array()
	_normals = PackedVector3Array()
	_palette = PackedColorArray()
	_uv = PackedVector2Array()
	_uv2 = PackedVector2Array()

func _tri(a: Vector3,b: Vector3,c: Vector3,ink: Color,strata: float,quartz := 0.) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared()<.000000002: return
	n = n.normalized()
	_verts.append(a)
	_verts.append(b)
	_verts.append(c)
	for k in 3:
		_normals.append(n)
		_palette.append(ink)
		_uv.append(Vector2(0.,strata))
		_uv2.append(Vector2(1.,quartz))

# The physical face coincides with the existing save polygon. Each strip
# overlaps the next strip on the OUTSIDE only; no inward invisible corners.
static func _containment(root: Node3D,ring: PackedVector2Array) -> void:
	var body := StaticBody3D.new()
	body.name = "ContourCollision"
	root.add_child(body)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i+1)%ring.size()]
		var t := (b-a).normalized()
		var outside := Vector2(-t.y,t.x)
		var center := (a+b)*.5+outside*.38
		var shape := BoxShape3D.new()
		shape.size = Vector3(a.distance_to(b),9.,.76)
		var hit := CollisionShape3D.new()
		hit.shape = shape
		hit.name = "Fracture%02d"%i
		hit.position = Vector3(center.x,1.44,center.y)
		hit.rotation.y = -atan2(t.y,t.x)
		body.add_child(hit)

const LITHOLOGY := [
	Color("273642"), Color("344757"), Color("4a5d6e"), Color("798998"),
	Color("394556"), Color("506174"), Color("657686"), Color("93a6b0"),
	Color("4d6474"), Color("728896"), Color("465c6a"), Color("6c8390"),
	Color("879ca5"), Color("566b7a"), Color("79919e"), Color("8ba3ab"),
	Color("5a6975")
]

# One entire section of strata through the mountain. The endpoint vectors
# are mitres of the survey polygon: a ledge is continuous across the cuts
# at the weighbridge and the west geode, not a row of disjoint rock boxes.
static func _slab(p: Vector2,axis: Vector2,t: Vector2,s: float,span: float) -> PackedVector3Array:
	var pad := height(p.x,p.y)
	var folds := sin(.39*s+.8*cos(.218*s))*.57 + .30*cos(s*.76-.1) + .13*sin(1.38*s)
	var joint := .61*sin(2.117*s+.41)+.39*cos(4.278*s)
	var line := .67*cos(s*.28+1.5)+.33*sin(.74*s+2.01)
	var margin := .57+.23*sin(p.y*.82+.45*p.x)+.098*joint
	var rift := smoothstep(13.5,20.0,-p.x)*(1.-smoothstep(4.3,7.23,absf(p.y)))
	# Recess the north and west walls behind the geode shell instead of
	# cutting through the crystals or the hidden inner passage.
	var socket := (1.-smoothstep(-19.,-16.5,p.x))*(1.-smoothstep(4.24,6.45,absf(p.y)))
	# Eastern feeder meets its far abutment over the edge of the survey.
	var rail := smoothstep(9.,11.,p.x)*(1.-smoothstep(17.94,19.87,p.x))*smoothstep(24.,26.,-p.y)
	var glaze := smoothstep(8.7,13.,p.y)*(1.-smoothstep(.48,4.31,absf(p.x)))
	var notch := (1.-smoothstep(12.,17.,absf(p.x)))*smoothstep(22.,29.,-p.y)
	var h := 5.12+1.98*line+1.36*folds+.65*joint+.76*sin(.13*s+.45)
	h = maxf(h,3.31)
	h = lerpf(h,4.12+.78*folds+.55*joint,glaze)
	h = lerpf(h,3.32+1.05*folds+.37*joint,notch)
	h += 2.92*rift
	var knee := .97+.205*folds+.14*joint
	var sill := maxf(knee+.51,h*(.416+.053*folds+.09*sin(s*.51)))
	var back := lerpf(sill,h,.43+.12*cos(.48*s+.9))
	var brow := lerpf(back,h,.56+.21*line)
	var split := .49+.41*folds+.049*joint
	var reach := 1.+.105*line+.108*joint
	var row := PackedVector3Array()
	# metre-scale fracture displacement; exact floor intersection stays
	# within a few centimetres of the line where the player capsule stops.
	var offsets := [
		.01, -.055+.032*joint, .029+.077*folds, .022+.084*folds, .12+.17*split,
		.213+.11*line, .36+.147*line, .336+.125*line, .438+.133*line,
		.84+.37*split, .77+.36*split, 1.22+.24*line, 1.47+.35*split,
		1.98+.43*folds, 2.16+.31*folds, 2.68+.21*line, 3.31+.15*split, 3.8]
	var rise := [
		-.59, .08, margin*.74, margin*.74+.049, knee-.12, knee,
		lerpf(knee,sill,.67), lerpf(knee,sill,.67)+.057+.066*split, sill-.08,
		sill, sill+.123, back-.12, back, brow-.14, brow, h-.146, h, h-.54]
	var recess := [0.,0.,.04,.066,.266,.47,.69,.76,.82,.97,.99,1.,1.,1.,1.,1.,1.,1.]
	for k in offsets.size():
		var d := float(offsets[k])*reach
		var shift := (.72*joint+.28*sin(s*3.1+k*.59))*span*minf(1.,k*.19)
		# Tangential displacement is zero at the corners and attenuated
		# as the profile is extruded into a concave turn.
		shift *= 1.-smoothstep(1.86,3.5,d)
		var m := socket*float(recess[k])
		if m>0.: d = lerpf(d,3.85+.22*joint+.10*line,m)
		if rail>0.: d = maxf(d,1.35*rail*smoothstep(.15,1.78,float(rise[k])))
		var xy := p+axis*d+t*shift
		row.append(Vector3(xy.x,pad+float(rise[k]),xy.y))
	return row

# Projecting lentils of harder stone and fresh shear planes. Their roots are
# the actual vertices of a section. No free-standing decorative monoliths.
func _flake(a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color,i: int,k: int) -> void:
	var along := b-a
	var normal := (d-a).cross(along).normalized()
	var r := .5+.5*cos(i*2.186+k)
	var q := .5+.5*sin(i*.713-k*3.72)
	var mid := a.lerp(b,.32+.43*r)
	var peak := d.lerp(c,.43+.32*q)
	var width := .09+.24*q if k>8 else .087+.084*r
	var p := mid.lerp(peak,.3+.36*q)+normal*width
	var v := mid.lerp(peak,.69+.275*q)+normal*(width*.69)-along*(.1+.08*q)
	_tri(a,b,p,ink.darkened(.24),r)
	_tri(p,b,c,ink.darkened(.10),q)
	_tri(c,v,p,ink.lightened(.13),r)
	_tri(d,a,p,ink.darkened(.07),q)
	_tri(c,d,v,ink.lightened(.16),r)
	_tri(d,p,v,ink.lightened(.012),r)

func _walls(root: Node3D,ring: PackedVector2Array,q: int,mat: Material) -> void:
	var rows: Array[PackedVector3Array] = []
	var pitch: float = [1.71,1.23,.94][q]
	var dist := 0.
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i+1)%ring.size()]
		var t := (b-a).normalized()
		var n := Vector2(-t.y,t.x)
		var prev := (a-ring[posmod(i-1,ring.size())]).normalized()
		var next := (ring[(i+2)%ring.size()]-b).normalized()
		var m0 := n+Vector2(-prev.y,prev.x)
		var m1 := n+Vector2(-next.y,next.x)
		var length := a.distance_to(b)
		var steps := maxi(2,ceili(length/pitch))
		for j in steps:
			var u := float(j)/steps
			var axis := m0.lerp(m1,u)
			var span := 0. if j==0 else .19*length/steps
			var p := a.lerp(b,u)
			rows.append(_slab(p,axis,t,dist+u*length,span))
		dist += length
	var ferric := Color("bd8259")
	var pale := Color("b7d5da")
	var brown := Color("836552")
	for i in rows.size():
		var l := rows[i]
		var r := rows[(i+1)%rows.size()]
		var loc := l[1]+r[1]
		var rust := smoothstep(.02,.88,sin(.098*loc.x+.18*loc.z)+.22*cos(.52*loc.x-.74*loc.z))
		var split := .5+.5*cos(.17*loc.x-.19*loc.z+.62*sin(i*.31))
		for k in LITHOLOGY.size():
			var strain := .49+.25*sin(i*1.76+.66*k)+.20*cos(i*.64-k*.46)
			var col: Color = LITHOLOGY[k]
			col = col.lerp(brown,rust*(.09+.18*split))
			var vein := 0.
			if k in [2,6]:
				vein = smoothstep(.29,.83,strain+.21*split)
				col = col.lerp(pale.lerp(ferric,rust),.29+.48*vein)
			if k==9:
				col = col.lerp(ferric,rust*.63)
			col = col.darkened(.21*(1.-strain))
			var face := col.darkened(.054+.048*split)
			if (i+2*k)%3!=0:
				_tri(l[k],r[k],r[k+1],face,strain,vein)
				_tri(l[k],r[k+1],l[k+1],col,strain,vein)
			else:
				_tri(l[k],r[k],l[k+1],face,strain,vein)
				_tri(l[k+1],r[k],r[k+1],col,strain,vein)
			if k in [5,10,12,14] and strain>.66-.053*q and i%3!=2:
				_flake(l[k],r[k],r[k+1],l[k+1],col,i,k)
	_emit(root,"FoldedShale",mat)

# Distant Silica Range is another massif seen over the cut, not more copies
# of the near rampart. Both ridgelines sit within the existing 83 m camera.
func _range(root: Node3D,q: int,mat: Material) -> void:
	var n: int = [72,98,132][q]
	var palette := [Color("354858"),Color("566b7b"),Color("6b8593"),Color("8da5ad"),
		Color("5d798b"),Color("758f9f"),Color("92abb6"),Color("abc2c4")]
	var rows: Array[PackedVector3Array] = []
	for i in n:
		var theta := TAU*i/n
		var normal := Vector3(cos(theta),0.,sin(theta))
		var along := Vector3(-normal.z,0.,normal.x)
		var rough := .64*sin(i*2.283)+.36*cos(i*3.741)
		var skyline := .56*sin(theta*5.+.87)+.27*cos(theta*12.-.63)+.17*rough
		var tooth := .43*cos(theta*8.+.33)+.29*sin(theta*21.-1.4)+.28*rough
		var height1 := 9.16+4.4*tooth+2.4*sin(theta*3.29)+1.4*rough
		var height2 := 14.2+6.84*skyline+1.28*rough+1.22*sin(theta*29.0)
		var slope := .58+.25*tooth
		var base := Vector3(0,0,-8.5)
		var depths := [33.,34.5+rough,35.8+rough*.5,36.4+rough,37.4+rough,38.52,40.5,43.6+rough,45.8]
		var rise := [-7.,height1*.35,height1*slope,height1*.92,height1,height1*.36,height2*.62,height2*.945,height2]
		var row := PackedVector3Array()
		for k in depths.size():
			var bend := .18*rough+.72*sin(.54*k+theta*7.0)
			row.append(base+normal*float(depths[k])+Vector3.UP*float(rise[k])+along*bend)
		rows.append(row)
	for i in n:
		var l := rows[i]
		var r := rows[(i+1)%n]
		for k in palette.size():
			var shade := .51+.23*cos(i*2.73+k)+.26*sin(i*.27-k)
			var ink: Color = palette[k]
			ink = ink.darkened(.26*shade)
			# As seen from the bowl: the skyline samples run counter to the
			# survey outline, so reverse that winding on the mountain faces.
			_tri(r[k],l[k],r[k+1],ink.darkened(.105),shade)
			_tri(r[k+1],l[k],l[k+1],ink,shade)
	_emit(root,"SilicaRange",mat)

static func build(root: Node3D,at: Callable,q: int) -> void:
	if root.has_node("CubariumBenches"): return
	if _field.is_empty(): _bake()
	if OS.is_debug_build() and at.is_valid():
		var landing: Vector3 = at.call(9.1,-24.6)
		if absf(landing.y-1.05)>.003: push_warning("Cubarium: expedition.at() is not sampling the haul grades")
	var ring: PackedVector2Array = load(LIMITS).outline(2)
	var group := Node3D.new()
	group.name = "WorldPerimeter"
	root.add_child(group)
	var finish := _material()
	_floor(root,ring,finish)
	_containment(group,ring)
	var site = new()
	var grade := clampi(q,0,2)
	site._walls(group,ring,grade,finish)
	site._range(group,grade,finish)
