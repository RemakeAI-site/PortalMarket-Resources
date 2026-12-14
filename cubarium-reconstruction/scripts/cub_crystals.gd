extends RefCounted

## Mineral outcrops of the cross-cut. These are parts of the rock, not
## freestanding pickups. All positions, optical phases and cuts are fixed.
## No collision, process callback, scene lights, alpha or global RNG.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const ROOT := "CubariumMineralBeds"
const HEART := "CathedralAmethyst"
enum { GRAPE, IRIS, MULBERRY, QUARTZ, CALCITE, MANGANESE, ELECTRUM }
const GEM := [Color("7134bb"),Color("5145b9"),Color("9e3cae"),Color("9f9cca"),
	Color("e69c5c"),Color("303047"),Color("37a8c0")]
const TIP := [Color("df98fd"),Color("aaaaff"),Color("ffa7e1"),Color("efe3ef"),
	Color("ffdfaa"),Color("82669c"),Color("95f2e8")]
const SKIN := [Color("2d243e"),Color("45314e"),Color("4d384b"),Color("343049")]
const BAND := [Color("a668c3"),Color("8584c3"),Color("a5638e"),Color("a096a5"),
	Color("ce8b59"),Color("644b75"),Color("4095a4")]

var p := PackedVector3Array()
var n := PackedVector3Array()
var tint := PackedColorArray()
var uv := PackedVector2Array()
var tag := PackedVector2Array()
var tang := PackedFloat32Array()
var ix := PackedInt32Array()
var holder: Node3D
var mat := ShaderMaterial.new()
var at: Callable
var grade := 1
var total := 0
var count := 0

static func build(root: Node3D, ground: Callable, q: int) -> void:
	if root.has_node(ROOT): return
	var beds = new()
	beds._start(root,ROOT,q)
	beds.at = ground
	beds._quarry()

static func heart(root: Node3D, origin: Vector3, q: int) -> void:
	if root.has_node(HEART): return
	var lens = new()
	lens._start(root,HEART,q)
	lens.holder.position = origin
	lens._cathedral()
	lens._seal("RoyalTwin",0.)

func _start(root: Node3D, label: String, q: int) -> void:
	grade = clampi(q,0,2)
	holder = Node3D.new()
	holder.name = label
	root.add_child(holder)
	mat.shader = load("res://scripts/cub_crystals_optics.gdshader")
	mat.set_shader_parameter(&"grade",grade)
	const STONE := "res://portal_surfaces/textures/field_finish/stone_tone.png"
	if ResourceLoader.exists(STONE):
		mat.set_shader_parameter(&"stonegrain",load(STONE))
		mat.set_shader_parameter(&"textured",true)
	mat.resource_name = "Opaque quartz / agate / specular iron"

func _seal(label: String, reach: float) -> void:
	if p.is_empty(): return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = tint
	arrays[Mesh.ARRAY_TANGENT] = tang
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = tag
	arrays[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.resource_name = label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var cell := MeshInstance3D.new()
	cell.name = label
	cell.mesh = mesh
	cell.material_override = mat
	cell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.:
		var base := mesh.get_aabb().size.length()*.5+reach
		cell.set_meta(&"bare_reach",base)
		cell.visibility_range_end = base + grade*5.
		cell.visibility_range_end_margin = 1.65
	holder.add_child(cell)
	total += ix.size()/3
	holder.set_meta(&"mineral_triangles",total)
	holder.set_meta(&"crystal_count",count)
	p = PackedVector3Array()
	n = PackedVector3Array()
	tint = PackedColorArray()
	uv = PackedVector2Array()
	tag = PackedVector2Array()
	tang = PackedFloat32Array()
	ix = PackedInt32Array()

# Duplicated edges are intentional: each cleavage has a different optical
# frame. The winding and tangent are consistent even on inverted druses.
func _v(a: Vector3, normal: Vector3, along: Vector3, color: Color, u: float, v: float, id: Vector2) -> void:
	p.append(a)
	n.append(normal)
	tint.append(color)
	uv.append(Vector2(u,v))
	tag.append(id)
	tang.append(along.x)
	tang.append(along.y)
	tang.append(along.z)
	tang.append(-1.)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,lo: Color,hi: Color,id: Vector2,v0:=0.,v1:=1.) -> void:
	var j := p.size()
	var along := (b-a).normalized()
	var normal := ((c-a).cross(b-a)+(d-a).cross(c-a)).normalized()
	along = (along-normal*normal.dot(along)).normalized()
	_v(a,normal,along,lo,0.,v0,id)
	_v(b,normal,along,lo,1.,v0,id)
	_v(c,normal,along,hi,1.,v1,id)
	_v(d,normal,along,hi,0.,v1,id)
	ix.append(j); ix.append(j+1); ix.append(j+2)
	ix.append(j); ix.append(j+2); ix.append(j+3)

func _tri(a: Vector3,b: Vector3,c: Vector3,lo: Color,hi: Color,id: Vector2,v0:=.76,v1:=1.) -> void:
	var j := p.size()
	var along := (b-a).normalized()
	var normal := (c-a).cross(along).normalized()
	_v(a,normal,along,lo,0.,v0,id)
	_v(b,normal,along,lo,1.,v0,id)
	_v(c,normal,along,hi,.5,v1,id)
	ix.append(j); ix.append(j+1); ix.append(j+2)

# A prismatic habit is specified by its crystallographic axis, not Euler
# rotations. Pale quartz has an offset apex, bladed iron is flattened,
# calcite has a shear plane and cyan bipyramids have no long parallel sides.
func _grow(foot: Vector3, axis: Vector3, r: float, mineral: int, k: float, broken:=false) -> void:
	count += 1
	var dir := axis.normalized()
	var across := dir.cross(Z if absf(dir.z)<.87 else X).normalized()
	var depth := across.cross(dir)
	var iron := mineral == MANGANESE
	var spar := mineral == CALCITE
	var cyan := mineral == ELECTRUM
	var faces := 4 if iron or spar or cyan or r < .087 else 6
	var polished := r > (.28 if grade==0 else .166) and not cyan
	var collar := polished or r > .123 or cyan
	var cut := .031 if not spar else .069
	var slope := .39 if iron else (.68 if spar else 1.)
	var angle := k*2.39
	var lop := .053*sin(k*4.69)
	var peak := foot+axis+(across*cos(k*8.)+depth*sin(k*4.7))*r*(.11 if cyan else .23)
	var body: Color = GEM[mineral]
	var frost: Color = TIP[mineral]
	var heel := body.darkened(.62).lerp(Color("281f34"),.38)
	var flat := broken or iron or spar
	var section := PackedVector3Array()
	var steps := PackedFloat32Array()
	for i in faces:
		var az := angle+float(i)*TAU/faces
		var point := (across*(cos(az)+(.29*sin(az) if spar else 0.))+depth*sin(az)*slope)
		section.append(point*r*(1.+.055*cos(i*4.4+k)))
		var lift := .76+lop+.039*cos(k*1.8+i*2.14)
		if spar or iron: lift = .86+.12*cos(az-angle+.6)
		if cyan: lift = .528+.07*cos(az+k)
		if broken: lift = .81+.13*sin(i*1.74+k*6.37)
		steps.append(lift)
	var previous_a := Vector3.ZERO
	var previous_b := Vector3.ZERO
	var previous_c := Vector3.ZERO
	var segs := faces*(2 if polished else 1)
	for j in segs+1:
		var cell := j%segs
		var i := cell/2 if polished else cell
		var next := (i+1)%faces
		var weight := (cut if cell%2==0 else 1.-cut) if polished else 0.
		var point := section[i].lerp(section[next],weight)
		var t := lerpf(steps[i],steps[next],weight)
		var a := foot+point*(.27 if cyan else .84)
		var b := foot+axis*.235+point*(.68 if cyan else 1.)
		var c := foot+axis*t+point*(1. if cyan else .95)
		if j>0:
			var bevel := polished and j%2==0
			var shift := fposmod(k*.754+float(j)*.61803,1.)
			var reflectance := .067+.126*cos(k*1.62+j*2.36)
			var tone := body.lerp(frost,reflectance)
			if iron: tone = body.lerp(frost,.095+.035*sin(k+j))
			if bevel: tone = body.lerp(frost,.35)
			var tip := tone.lerp(frost,.16+.15*shift)
			var data := Vector2(4. if bevel else 2.,shift)
			if collar:
				_quad(previous_a,a,b,previous_b,heel,tone.darkened(.27),data,0.,.235)
				_quad(previous_b,b,c,previous_c,tone.darkened(.27),tip,data,.235,.76)
			else:
				_quad(previous_a,a,c,previous_c,heel,tip,data,0.,.76)
			var end := peak
			if flat:
				end = foot+axis*(.632 if broken else .86)
				var glint := tone.lerp(frost,.45+shift*.41)
				_tri(previous_c,c,end,glint,body.darkened(.22) if broken else glint,Vector2(1.,shift))
			else:
				var glint := tone.lerp(frost,.28+.55*shift)
				_tri(previous_c,c,end,glint,frost,Vector2(3.,shift))
			# Bases are buried except on terraced twins. Close the section
			# so a player walking around a lateral cluster sees no holes.
			_tri(a,previous_a,foot,heel,heel,Vector2.ZERO)
		previous_a=a
		previous_b=b
		previous_c=c

# An angular geode rim set into its footing. Pairs of pale and dark bands
# follow the same torn contour, not concentric regular cylinders.
func _rind(foot: Vector3,span: Vector3,kind: int,k: float,rich:=true) -> void:
	var count_face := 10 if rich and grade>0 else 7
	var stone: Color = SKIN[posmod(floori(k),4)] if rich else Color("49505e")
	var agate: Color = BAND[kind]
	var tip := foot+Y*span.y+Vector3(.06*span.x,0,-.08*span.z)
	var aa := Vector3.ZERO
	var ab := Vector3.ZERO
	var ac := Vector3.ZERO
	var ad := Vector3.ZERO
	for j in count_face+1:
		var i := j%count_face
		var az := k+TAU*float(i)/count_face
		var ray := Vector3(cos(az)*span.x,0.,sin(az)*span.z)*(.94+.068*sin(i*7.9+k))
		var rise := span.y*(.67+.12*cos(i*2.7+k))
		if not rich: ray *= 1.24+.30*cos(i*2.13+k)
		var a := foot+ray-Y*maxf(.14,span.y*.57)
		var b := foot+ray*.922+Y*rise
		var c := foot+ray*.877+Y*(rise+.074*span.y)
		var d := foot+ray*(.49+.12*sin(az*2.))+Y*(.93*span.y)
		if not rich:
			a.y = _seat(Vector2(a.x,a.z)).y-.061
			b = foot+ray*.731
			b.y = _seat(Vector2(b.x,b.z)).y + span.y*(.308+.31*sin(k+az*3.))
			d = foot+ray*(.31+.12*sin(az*2.))+Y*(span.y*(.83+.208*cos(2.8*i)))
		if j>0:
			var tone := stone.lightened(.084+.072*cos(i*5.12+k))
			_quad(aa,a,b,ab,stone.darkened(.24),tone,Vector2.ZERO)
			if rich:
				var tooth := agate.lerp(tone,.14+.69*absf(sin(i*.67+k)))
				_quad(ab,b,c,ac,tooth.darkened(.28),tooth,Vector2(1.,k))
				_quad(ac,c,d,ad,tone.darkened(.16),stone,Vector2.ZERO)
			else:
				_quad(ab,b,d,ad,tone,stone,Vector2.ZERO)
			_tri(ad,d,tip,stone,stone.darkened(.38),Vector2.ZERO)
			_tri(a,aa,foot-Y*(span.y*.95),stone.darkened(.23),stone,Vector2.ZERO)
		aa=a; ab=b; ac=c; ad=d

# Interlocked, almost parallel children distinguish cathedral quartz from
# the broken radial fans further along the seam.
func _cathedral() -> void:
	_rind(Vector3.ZERO,Vector3(1.23,.42,1.31),GRAPE,6.1)
	_grow(Vector3(-.21,.04,.05),Vector3(.09,5.47,.36),.689,GRAPE,.48)
	_grow(Vector3(-.18,.06,-.4),Vector3(-.19,3.98,-.84),.49,IRIS,1.87)
	_grow(Vector3(-.25,.04,.46),Vector3(-.46,2.95,.87),.396,MULBERRY,2.6)
	_grow(Vector3(.08,.15,.37),Vector3(.36,3.62,.65),.37,IRIS,7.56)
	_grow(Vector3(.21,.12,-.41),Vector3(.34,2.31,-.82),.346,GRAPE,5.48)
	_grow(Vector3(.23,.18,-.07),Vector3(.37,2.85,-.26),.296,MULBERRY,6.1)
	_grow(Vector3(.42,.12,.02),Vector3(.29,1.89,.59),.31,GRAPE,.92)
	# Jacket points climb the two high faces. Their feet are inside the
	# parent prism; their terminations break up its silhouette.
	for i in 8+grade*2:
		var az := .52+2.39996*i
		var outward := Vector3(cos(az),0,sin(az))
		var height := .49+.45*float(i%5)+.28*cos(az)
		var socket := Vector3(-.18,height,.06+height*.067)+outward*.425
		_grow(socket,Y*(1.14+.4*sin(az*2.4))+outward*.24,.148+.049*sin(az),[GRAPE,IRIS,MULBERRY,GRAPE][i%4],i*.31)
	# A broken rose quartz side and dark iron comb anchor the front.
	for i in 12+grade*3:
		var az := i*2.4+.84
		var out := Vector3(cos(az),0,sin(az))
		var source := out*(.64+.115*sin(az)) + Y*.12
		var height := .61+.80*absf(sin(az*2.))
		_grow(source,Y*height+out*.385,.193+.055*cos(i*2.),[MANGANESE,IRIS,GRAPE,QUARTZ,MULBERRY][i%5],2.65*i,i%7==3)
	for i in 7:
		var d := float(i-3)*.21
		_grow(Vector3(.68,.23,-.52),Vector3(.32+d*.13,.68-.36*absf(d),-.15+d*.54),.121,CALCITE,1.82+d*.59)
	for i in 3:
		_grow(Vector3(.55,.22,.52),Vector3(.30,.46+.11*i,.27-.18*i),.153,ELECTRUM,.4+1.79*i)
	for i in 21+grade*16:
		var az := 2.39996*i
		var out := Vector3(cos(az),0,sin(az))
		var root := out*(.818+.12*cos(i*2.))+Y*.155
		var mineral: int = [MANGANESE,GRAPE,QUARTZ,IRIS,MANGANESE][i%5]
		_grow(root,Y*(.24+.29*absf(sin(az*1.54)))+out*.215,.073+.022*sin(i*4.9),mineral,az,i%5==1)


static func quality(_app, root: Node3D, q: int) -> void:
	var tier := clampi(q,0,2)
	for group in [root.get_node_or_null(ROOT),root.find_child(HEART,true,false)]:
		if not group or group.get_child_count()==0: continue
		var m := group.get_child(0).material_override as ShaderMaterial
		if m: m.set_shader_parameter(&"grade",tier)
		for cell: MeshInstance3D in group.get_children():
			if cell.has_meta(&"bare_reach"):
				cell.visibility_range_end = float(cell.get_meta(&"bare_reach"))+tier*5.

func _seat(pos: Vector2) -> Vector3:
	return at.call(pos.x,pos.y)

# Branching ore vein, with a buried dark matrix on either side. Each
# cross-section is sampled on the walkable surface, even on a ramp.
func _stringer(start: Vector2, axis: Vector2, width: float, mineral: int, k: float) -> void:
	var cross := Vector2(-axis.y,axis.x).normalized()
	var sections := ceili(axis.length()/.235)
	var prior := PackedVector3Array()
	var ore: Color = BAND[mineral]
	for j in sections+1:
		var t := float(j)/sections
		var wobble := .113*sin(t*9.2+k)+.062*cos(j*2.7+k)
		var center := start+axis*t+cross*wobble
		var w := width*(.38+.58*sin(t*PI))*(.89+.31*cos(j*2.6+k))
		var raise := w*(.261+.16*cos(j*1.52))
		var here := PackedVector3Array([
			_seat(center+cross*w*1.4)-Y*.04,
			_seat(center+cross*w*.34)+Y*raise,
			_seat(center-cross*w*.32)+Y*(raise*.71),
			_seat(center-cross*w*1.3)-Y*.04])
		if j>0:
			var stone: Color = SKIN[j%4].lerp(Color("757381"),.48)
			var edge := ore.lightened(.118)
			_quad(prior[0],prior[1],here[1],here[0],stone,stone,Vector2.ZERO)
			_quad(prior[1],prior[2],here[2],here[1],edge,ore,Vector2(1.,k))
			_quad(prior[2],prior[3],here[3],here[2],stone,stone,Vector2.ZERO)
		prior=here

# Three ground habits: a crescent of parallel honey blades, a sheared
# manganese comb, and radiating quartz intergrown with a darker second phase.
func _rose(center: Vector2, size: float, k: float, mineral: int, fractured: bool) -> void:
	var ground := _seat(center)
	var span := Vector3(.457,.182,.372)*size
	_rind(ground-Y*.038,span,mineral,k,false)
	var blades := mineral == CALCITE or mineral == MANGANESE
	var f := Vector3(cos(k),0,sin(k))
	var g := f.cross(Y)
	var many := (6 if blades else 4)+grade
	for i in many:
		var az := k+2.39996*i
		var radial := Vector3(cos(az),0,sin(az))
		var position := radial*(.048+.128*absf(sin(i+1.)))
		var direction := radial*(.19+.13*cos(i*1.83))+Y*(.37+.24*absf(cos(az*1.36)))
		var growth := mineral
		if blades:
			var angle := (float(i)/(many-1)-.5)*1.94
			position = f*angle*.17
			direction = (Y*cos(angle)+f*sin(angle)+g*(.28+.18*sin(az)))*(.47+.1*cos(i*2.31))
		elif i==0:
			direction = radial*.09+Y*.758
		elif i%3==0:
			growth = IRIS if mineral == GRAPE else QUARTZ
		var socket := ground+(position-Y*.02)*size
		_grow(socket,direction*size,(.116+.027*cos(i*1.47))*size,growth,k+2.83*i,fractured and i%3!=2)
	for j in 3+grade*2:
		var az := k+2.4*j
		var ray := Vector3(cos(az),0,sin(az))
		var foot := ground+(ray*.17-Y*.021)*size
		var axis := (ray*.17+Y*(.14+.15*absf(sin(az))))*size
		var kind := MANGANESE if j%3==1 else mineral
		if mineral==MANGANESE and j%4==0: kind=ELECTRUM
		_grow(foot,axis,.061*size,kind,az,j%4==3)

func _bed(site: Vector2,axis: Vector2,size: float,kind: int,k: float,fractured:=false) -> void:
	_stringer(site,axis,size*.10,kind,k)
	_rose(site,size,k,kind,fractured)
	var branch := Vector2(-axis.y,axis.x)*.36
	var fork := site+axis*.41
	var neighbor := QUARTZ if kind in [GRAPE,CALCITE] else IRIS
	_stringer(fork,axis*.21+branch,.055*size,neighbor,k+1.6)
	_rose(site+axis*.76,size*.53,k+3.46,neighbor,true)
	if grade>0:
		_rose(fork+branch*.74+axis*.12,size*.37,k+2.51,MANGANESE,false)
	# Isolated pressure splinters, partially submerged into the dip.
	for i in 3+grade*3:
		var az := k+2.4*i
		var point := site+axis*(.156+.431*absf(cos(az)))+branch*(.23*sin(az))
		var low := _seat(point)-Y*.04
		var chip := Vector3(.066*cos(az),.064+.073*absf(sin(az)),.12*sin(az))
		_grow(low,chip,.035+.037*absf(cos(az)),kind if i%2 else MANGANESE,az,true)

# Continuous fluted shafts, from below the floor to the contact band.
# The backs reach >3m into the mountain, including its recessed shelves.
func _buttress(base: Vector3, inward: Vector3, level: float, width: float, kind: int, k: float) -> void:
	var along := inward.cross(Y)
	var prior := PackedVector3Array()
	var faces := 11 if grade>0 else 8
	var mid := base-inward*1.44+Y*level
	for j in faces+1:
		var i := j%faces
		var az := TAU*float(i)/faces+.15*sin(k)
		var dip := .16*cos(i*1.57+k)
		var fast := .15*sin(i*2.37+k)
		var radial := inward*cos(az)
		var ray := along*(width*sin(az))
		var lower := base-inward*1.62+radial*1.68+ray*(1.08+dip)
		var root := base-inward*1.64+radial*(1.66+.055*cos(az*4.))+ray*(.96+fast)
		var mass := base-inward*1.61+radial*1.58+ray*(.81+dip)
		var contact := base-inward*1.54+radial*(1.78+dip)+ray*(.87+fast)
		var ledge := contact+Y*(level-.37+dip)
		var crown := mid+radial*1.501+ray*(.77+fast)+Y*(.19+dip+fast)
		var top := mid+radial*1.17+ray*.59+Y*(.44+fast)
		var here := PackedVector3Array([lower-Y*.49, root+Y*(.77+dip), mass+Y*(level*.65+fast),
			ledge,ledge+Y*(.067+.04*cos(i*1.94))+inward*.034,crown,top])
		if j>0:
			var slate := Color("455062").lightened(.081+.058*cos(az+k))
			var band: Color = BAND[kind]
			var edge := slate.lerp(band,.14+.41*absf(cos(k+az*2.1)))
			for row in 6:
				var lower_shade := slate.darkened(.11+.13*cos(row*2.1+az))
				var upper_shade := slate.lightened(.019+.047*sin(row*1.86+k))
				if row==3:
					lower_shade=edge.darkened(.32)
					upper_shade=edge
				elif row==4:
					upper_shade=slate.darkened(.26)
				_tri(prior[row],here[row],here[row+1],lower_shade,upper_shade,Vector2.ZERO)
				_tri(prior[row],here[row+1],prior[row+1],lower_shade,upper_shade,Vector2.ZERO)
			_tri(prior[6],here[6],mid+Y*.41,slate,slate.darkened(.29),Vector2.ZERO)
		prior=here

# Wall crystals emerge out of the inclined shaft rather than a shelf.
func _wall(x: float, z: float, inward: Vector3, level: float, h: float, kind: int, k: float) -> void:
	var base := _seat(Vector2(x,z))+Y*level
	var along := inward.cross(Y)
	var width := 1.15+.30*h
	_buttress(base-Y*level,inward,level,width,kind,k)
	var socket := base-inward*.79-Y*.32
	var lean := .36*sin(k*2.6)
	var mix_kind := IRIS if kind==GRAPE else QUARTZ
	if kind==MANGANESE: mix_kind=ELECTRUM
	if kind==QUARTZ: mix_kind=GRAPE
	var broken := kind==IRIS
	var blades := kind==MANGANESE or kind==CALCITE
	var many := 7 if blades else 5
	for i in many:
		var t := (float(i)/(many-1)-.5)*2.
		var dir := (Y*(1.-absf(t)*.35)+along*(lean+t*.32)+inward*(.26+.14*sin(k+i*2.14)))
		var r := .134+.04*sin(k+4.*i)
		var site := socket+along*t*h*.184-inward*(.16*cos(i))+Y*.11*cos(i*2.2+k)
		var length := h*(.882+.221*cos(i*2.66+k))
		if blades:
			dir = Y*(1.-.44*absf(t))+along*(t*.52+.22)+inward*(.46+.091*cos(k+i))
			r *= .94
		_grow(site,dir*length,h*r,kind,k+float(i)*.78,broken and i%2==0)
	for i in 4+grade:
		var t := cos(i*2.4+k)
		var site := socket+inward*.28+along*t*h*.213
		var axis := Y*(.42+.18*cos(k+i*3.23))+inward*.324+along*(t*.199)
		var tone := mix_kind if i%3==1 else kind
		_grow(site,axis*h,.087*h,tone,k+float(i)*.93,i%3==2)
	# Pendant terminations and tabular seeds. The lower tips end above 2m.
	for i in 3+grade*2:
		var t := sin(i*1.84+k)
		var site := base-inward*.34+along*t*width*.38-Y*.17
		var droop := minf(level-2.37,.14+.20*absf(sin(k+i))+.052*h)
		var axis := -Y*droop+inward*(.61+.46*absf(cos(i*1.73)))+along*t*.38
		_grow(site,axis,.098+.06*absf(t),mix_kind if i%4==2 else kind,k+i*1.47)
	if grade:
		for i in 3+grade*2:
			var t := sin(i*1.26+k)
			var site := base-inward*.28+along*t*h*.173-Y*.179
			var axis := Y*(.43+.46*cos(i))+inward*.82+along*t*.34
			_grow(site,axis,.125,[kind,MANGANESE,mix_kind][i%3],k+i*.42,i%4==3)

func _quarry() -> void:
	# Hand-sited on the loose shoulders. Keep the two haul routes, the
	# mineable seam, all nineteen finds and the four NPC approaches empty.
	for s: float in [-1.,1.]:
		var west := s<0.
		_bed(Vector2(s*6.96,.55),Vector2(s*2.67,-1.34),.99,GRAPE if west else CALCITE,1.96+s*.52)
		_bed(Vector2(s*7.16,9.96),Vector2(s*1.47,-1.17),.82,MANGANESE if west else IRIS,.49+s*.32,true)
		_seal("WestStringers" if west else "EastStringers",15.)
		_bed(Vector2(s*16.02,-20.3),Vector2(s*2.31,-.34),1.06,QUARTZ if west else MULBERRY,2.4+.84*s)
		_bed(Vector2(s*8.46,-10.51),Vector2(s*1.78,-1.56),.82,CALCITE if west else GRAPE,2.41+s*1.38,true)
		_seal("LowerBank" if west else "UpperBank",14.)
	# Preserve the distant silhouette when microdetails are culled.
	_wall(-6.07,13.,-Z,3.21,3.17,IRIS,.71)
	_wall(-22.,7.53,X,2.89,2.52,QUARTZ,2.93)
	_seal("WesternCollar",34.)
	_wall(8.15,13.,-Z,3.53,3.61,GRAPE,6.65)
	_wall(13.13,13.,-Z,2.86,1.89,MANGANESE,1.72)
	_seal("SunwardCollar",34.)
	_wall(-17.,-6.12,X,3.16,4.46,GRAPE,1.18)
	_wall(-17.,-10.68,X,2.83,1.93,CALCITE,4.23)
	_seal("WineCathedral",36.)
	_wall(17.,-4.61,-X,2.98,2.72,CALCITE,.83)
	_wall(12.,-12.72,-X,3.54,4.21,IRIS,3.74)
	_seal("HoneyComb",36.)
	_wall(-22.,-18.8,X,3.16,3.66,MANGANESE,.73)
	_wall(-17.53,-26.,Z,2.93,2.48,QUARTZ,1.92)
	_seal("IronRoses",34.)
	_wall(20.,-22.22,-X,3.58,2.77,MULBERRY,2.72)
	_wall(18.47,-17.,-Z,2.89,1.83,QUARTZ,4.77)
	_seal("RoseChimneys",34.)
	_wall(-.28,-30.,Z,3.62,4.46,GRAPE,5.23)
	_wall(4.41,-30.,Z,2.75,2.17,IRIS,6.57)
	_seal("NorthLattice",37.)
