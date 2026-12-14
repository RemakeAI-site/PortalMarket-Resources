extends RefCounted

## Moonwater: one deep, undercut grotto and a separate terraced spring.
## All surfaces are rooted in terrain space. No Nodes process per frame:
## water, droplets and reflected shimmer are driven on the GPU. Static,
## shallow pools are NOT blockers; only the bedrock that reaches eye level is.
const ROCK := preload("res://scripts/lum_waterhood_rock.gdshader")
const FLOW := preload("res://scripts/lum_waterhood_flow.gdshader")
const SPRAY := preload("res://scripts/lum_waterhood_spray.gdshader")
const GRAIN := preload("res://portal_surfaces/textures/field_finish/stone_tone.png")
const SEAMS := preload("res://portal_surfaces/textures/field_finish/ice_tone.png")
const UP := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const SLATE := Color("466466")
const SLATE_LIT := Color("688078")
const BLUESTONE := Color("3b5965")
const SHALE := Color("4a565f")
const LIME := Color("8ba66a")
const TEAL := Color("72c699")
const EMERALD := Color("285e4a")
const BRINE := Color("2a6a6d")
const HEART := Color("ffdfa2")

class Batch:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var pigment := PackedColorArray()
	var uv := PackedVector2Array()
	var props := PackedVector2Array()
	var indices := PackedInt32Array()

	func v(p:Vector3, n:Vector3, c:Color, tex:=Vector2.ZERO, attr:=Vector2.ZERO) -> int:
		var k := positions.size()
		positions.append(p)
		normals.append(n)
		pigment.append(c)
		uv.append(tex)
		props.append(attr)
		return k

	func tri(a:int,b:int,c:int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func quad(a:int,b:int,c:int,d:int) -> void:
		tri(a,b,c)
		tri(a,c,d)

	func emit(parent:Node3D, label:String, mat:ShaderMaterial, extra:float) -> int:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = positions
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = pigment
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = props
		a[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var node := MeshInstance3D.new()
		node.name = label
		node.mesh = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = mat
		node.extra_cull_margin = extra
		parent.add_child(node)
		return indices.size()/3

var stone:Batch
var pool:Batch
var cascade:Batch
var mist:Batch
var at:Callable
var site:Node3D
var q:int
var c:Vector3
var radii:Vector2
var west:bool
var rng := RandomNumberGenerator.new()
var wall_paint:ShaderMaterial
var flow_paint:ShaderMaterial
var spray_paint:ShaderMaterial
var cliffs:StaticBody3D

static func build(root:Node3D, floor_at:Callable, quality:int) -> void:
	if not is_instance_valid(root) or not floor_at.is_valid() or root.has_node("LumoriaMoonwater"): return
	var garden = new()
	garden._install(root, floor_at, clampi(quality,0,2))

func _install(root:Node3D, floor_at:Callable, quality:int) -> void:
	at = floor_at
	q = quality
	var group := Node3D.new()
	group.name = "LumoriaMoonwater"
	root.add_child(group)
	wall_paint = ShaderMaterial.new()
	wall_paint.resource_name = "Moonwater • wet slate, lichen and foxfire"
	wall_paint.shader = ROCK
	wall_paint.set_shader_parameter(&"flecks",GRAIN)
	wall_paint.set_shader_parameter(&"seams",SEAMS)
	flow_paint = _flow_material(true)
	spray_paint = ShaderMaterial.new()
	spray_paint.resource_name = "Moonwater • drifting spray and glow"
	spray_paint.shader = SPRAY
	spray_paint.render_priority = 2
	var triangles := _place(group,true)
	triangles += _place(group,false)
	group.set_meta(&"triangles",triangles)
	group.set_meta(&"quality",q)

func _flow_material(falling:bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "Moonwater • falling curtains" if falling else "Moonwater • depth and ripples"
	mat.shader = FLOW
	mat.render_priority = 1 if falling else -1
	mat.set_shader_parameter(&"grain_map",GRAIN)
	mat.set_shader_parameter(&"cell_map",SEAMS)
	mat.set_shader_parameter(&"vertical",falling)
	return mat

func _place(group:Node3D, is_west:bool) -> int:
	west = is_west
	rng.seed = 75119 if west else 35291
	radii = Vector2(2.40,1.52) if west else Vector2(1.65,1.27)
	c = Vector3(-19.,0.,-1.23) if west else Vector3(-7.66,0.,-10.85)
	# Probe the new shore, not the original sinusoid. Remove one outlier at
	# either end so a tuft/hill behind a ledge cannot raise the whole pool.
	var samples := PackedFloat32Array()
	for i in 12:
		var a := TAU*i/12.
		var p:Vector3 = at.call(c.x+radii.x*cos(a), c.z+radii.y*sin(a))
		samples.append(p.y)
	samples.sort()
	c.y = (samples[5]+samples[6])*.5 + (.057 if west else .062)
	site = Node3D.new()
	site.name = "MoonwaterGrotto" if west else "TerracedSpring"
	site.position = c
	group.add_child(site)
	stone = Batch.new()
	cascade = Batch.new()
	pool = Batch.new()
	mist = Batch.new()
	cliffs = StaticBody3D.new()
	cliffs.name = "Bedrock"
	site.add_child(cliffs)
	if west: _grotto()
	else: _spring()
	_rear_folds()
	_shore()
	var basin := _flow_material(false)
	basin.set_shader_parameter(&"impact",Vector2(-.18,-.78) if west else Vector2(-.12,-.55))
	var total := stone.emit(site,"UndercutSlateAndFoxfire",wall_paint,.03)
	total += pool.emit(site,"Shallows",basin,.03)
	total += cascade.emit(site,"WaterVeils",flow_paint,.09)
	total += mist.emit(site,"Spray",spray_paint,.91)
	site.set_meta(&"triangles",total)
	return total

func _floor(x:float,z:float) -> Vector3:
	var p:Vector3 = at.call(c.x+x,c.z+z)
	return p-c

static func _dir(a:float) -> Vector3:
	return Vector3(cos(a),0.,sin(a))

# Convex sections of the cliffs, not a box around the scenery. Their front
# edge is recessed under the overhang. The clear water remains walkable.
func _block(label:String, footprint:PackedVector2Array, h:float) -> void:
	var vertices := PackedVector3Array()
	for p in footprint:
		vertices.append(Vector3(p.x,-.82,p.y))
		vertices.append(Vector3(p.x,h,p.y))
	var hull := ConvexPolygonShape3D.new()
	hull.points = vertices
	hull.margin = .01
	var slot := CollisionShape3D.new()
	slot.name = label
	slot.shape = hull
	cliffs.add_child(slot)

# Stratified, sheared rock loft. The lip and underside are separate rings,
# so each overhang has real volume viewed from the water or from behind.
func _rock(p:Vector3, r:Vector3, hue:Color, seed:float, moss:=.25, count:=8) -> void:
	var sides := maxi(5,count-2+q)
	var little := r.x<.42
	var rows := 3 if little else 4
	var b := stone.v(p-UP*r.y,-UP,hue*.37)
	var top := stone.v(p+Vector3(.09*sin(seed),1.,.04)*r,UP,hue*1.16,Vector2.ZERO,Vector2(0,moss))
	var lift := .12*sin(seed*1.83)
	var lean := _dir(seed*1.17)*.13
	for j in rows:
		var band := j if rows==4 or j==0 else j+1
		var y:float = [-.78,-.46,.49,.82][band]
		var side_radius:float = [.71,1.,.96,.68][band]
		var light:float = [.51,.73,.96,1.15][band]
		var steep:float = [-.78,-.16,.19,1.07][band]
		for k in sides:
			var a := TAU*k/sides+seed
			var d := _dir(a)
			var stretch := .96+.096*sin(3.*a+seed)+.061*cos(5.*a+1.6*seed)+.04*sin(2.8*a+band)
			var h := y+(.12*sin(2.*a+seed)+lift*d.x)*(.68 if band==3 else 1.)
			var v := p + (d*side_radius*stretch+UP*h+lean*y)*r
			var n := (d+UP*steep+_dir(a+PI*.5)*.11*cos(a*3.+seed)).normalized()
			var tone := hue*light*(.96+.12*cos(a*4.+seed)+.07*sin(3.*a-seed))
			stone.v(v,n,tone,Vector2.ZERO,Vector2(.0,moss if band>=2 else .0))
			if j:
				var i := b+2+(j-1)*sides
				var next := (k+1)%sides
				stone.quad(i+k,i+next,i+next+sides,i+k+sides)
	for k in sides:
		var i := b+2
		var j := (k+1)%sides
		stone.tri(b,i+j,i+k)
		i += (rows-1)*sides
		stone.tri(top,i+k,i+j)

# A swept spline for the roots, the tresses and the fluted stalks.
func _stem(points:Array, widths:Array, a:Color, b:Color, sides:=5, glow:=.0) -> void:
	var axis := Vector3.ZERO
	var start := stone.positions.size()
	for i in points.size():
		var p:Vector3 = points[i]
		var span:Vector3 = points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var tangent := span.normalized()
		if i==0: axis = X if absf(tangent.x)<.8 else Z
		axis = (axis-tangent*tangent.dot(axis)).normalized()
		var second := axis.cross(tangent)
		var u := float(i)/(points.size()-1)
		for j in sides:
			var t := TAU*j/sides
			var n := axis*cos(t)+second*sin(t)
			var rad:float = widths[i]
			stone.v(p+n*rad,n,a.lerp(b,u)*(.99+.11*sin(t*3.)),Vector2(t,u),
				Vector2(2,glow) if glow>.0 else Vector2(3,0))
			if i:
				var k := start+(i-1)*sides
				var next := (j+1)%sides
				stone.quad(k+j,k+next,k+next+sides,k+j+sides)

# Raised central ridge and independently angled halves keep long leaves
# readable at the top of the arch, even with no cast shadows.
func _blade(p:Vector3, span:Vector3, normal:Vector3, w:float, bow:float, base:Color, tip:Color, glow:=.07) -> void:
	var d := span.normalized()
	var across := normal.cross(d).normalized()
	var n := d.cross(across)
	var i := stone.v(p,n,base,Vector2.ZERO,Vector2(1,.02))
	var mid := p+span*.49+n*bow
	var col := base.lerp(tip,.56)
	stone.v(mid-across*w,(n-across*.42).normalized(),col*.87,Vector2(-1.,.5),Vector2(1,.5*glow))
	stone.v(mid+n*w*.39,n,col*1.18,Vector2(0.,.5),Vector2(1,.67*glow))
	stone.v(mid+across*w,(n+across*.42).normalized(),col,Vector2(1.,.5),Vector2(1,.5*glow))
	stone.v(p+span,(n+d*.28).normalized(),tip,Vector2(.0,1.),Vector2(1,glow))
	stone.tri(i,i+2,i+1)
	stone.tri(i,i+3,i+2)
	stone.tri(i+1,i+2,i+4)
	stone.tri(i+2,i+3,i+4)

func _sprout(p:Vector3, r:float, tip:Color, phase:float, n:=7) -> void:
	for i in (n-2 if q==0 else n):
		var angle := phase+2.39996*i
		var d := _dir(angle)
		var reach := r*(.96+.23*sin(i*1.62+phase))
		var tall := .41+.28*sin(i*2.7+phase)
		_blade(p,(d*(1.-tall*.45)+UP*tall)*reach,(UP-d*.26).normalized(),
			reach*.135,reach*.25,Color("235443"),tip*(.97+.16*cos(angle)),.24)

# Very small soft quads are batched separately. UV2.x < 0: a foxfire
# halo. 0–1: an analytic droplet. 2–3: a mist puff; no CPU particles.
func _glow(p:Vector3, radius:float, tint:Color, mode:float=-1.) -> void:
	var i := mist.positions.size()
	for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		mist.v(p,Z,tint,uv,Vector2(mode,radius))
	mist.quad(i,i+1,i+2,i+3)

func _bead(p:Vector3,r:float,h:float,col:Color,glow:float) -> void:
	var top := stone.v(p+UP*h*.6,UP,col*.63,Vector2.ZERO,Vector2(2,glow*.52))
	var low := stone.v(p-UP*h*.4,-UP,col.lightened(.18),Vector2.ZERO,Vector2(2,glow))
	for j in 5:
		var d := _dir(TAU*j/5.)
		stone.v(p+d*r,d,col,Vector2.ZERO,Vector2(2,glow*.82))
	for j in 5:
		var a := top+2+j
		var b := top+2+(j+1)%5
		stone.tri(top,a,b)
		stone.tri(low,b,a)

# Kidney-shaped bracket fungus with a pale rolled lip, radial gills under
# the cap and a warm amber-to-coral gradient. It grows out of the rock face.
func _shelf(p:Vector3, heading:float, r:float, coral:bool, phase:float) -> void:
	var start := stone.positions.size()
	var span := 7+q*3
	var tip := Color("ff9056") if coral else Color("7be5cc")
	var low := Color("8b3552") if coral else Color("136482")
	var edge := Color("ffe6a3") if coral else Color("b1efdf")
	# Let the bracket emerge from a shaded split in the wall and curve
	# toward the light. The fruit body has a true stalk and underside.
	var arm := _dir(heading)
	_stem([p-arm*.52-UP*r*.26,p-UP*r*.16,p+arm*r*.27-UP*r*.045],
		[r*.24,r*.18,r*.16],Color("553341") if coral else Color("284f63"),tip,5,.31)
	start = stone.positions.size()
	for k in span+1:
		var t := float(k)/span
		var a := heading+(t-.5)*3.52
		var d := _dir(a)
		var length := r*(.63+.39*sin(t*PI)+.07*sin(a*5.+phase)+.055*cos(a*8.))
		var lift := .096*sin(a*3.6+phase)
		for j in 5:
			var f:float = [.05,.58,1.,.97,.06][j]
			var y:float = [.24,.20,.07,-.021,-.17][j]
			var n:Vector3 = [UP,(UP+d*.34).normalized(),(UP*.33+d).normalized(),(d*.4-UP).normalized(),-UP][j]
			var light:float = [.14,.27,.68,.78,.26][j]
			if not coral: light *= .84
			var col:Color = [low,low.lerp(tip,.55),tip,edge,low][j]
			stone.v(p+d*length*f+UP*r*(y+lift*f),n,col,Vector2(t*4.,f),Vector2(2,light))
			if j and k:
				var i := start+(k-1)*5+j
				stone.quad(i-1,i,i+5,i+4)
	var center := p+_dir(heading)*r*.77
	_glow(center,r*1.21,Color(tip,.22 if coral else .16))
	if q>0:
		for i in 3:
			var d := _dir(heading+.32*i-.62)
			var loc := p+d*r*(.43+.094*sin(i+phase))+UP*r*(.221+.045*sin(3.6*(heading+.32*i-.62)+phase))
			_bead(loc,r*.036,r*.086,edge,.57)

# A frond of round, luminous fruit hanging from a roof fissure.
func _tress(p:Vector3,h:float,phase:float) -> void:
	var chain := []
	var sizes := []
	var pieces := 4+q
	for i in pieces+1:
		var t := float(i)/pieces
		var point := p-UP*h*t+Vector3(.095*sin(phase+t*4.),0.,.12*sin(phase*.43+t*3.))*t
		chain.append(point)
		sizes.append(.027-.018*t)
		if i==0: continue
		var d := _dir(2.39996*i+phase)
		var l := minf(h*.31,.31)*(1.-.41*t)
		_blade(point,(d*.65-UP)*l,(d+Z*.39).normalized(),l*.31,l*.15,
			EMERALD,TEAL.lerp(Color("9bfddd"),t),.19+.23*t)
		if i==pieces or (q>0 and i%2==1):
			var bead := point-UP*.062
			_bead(bead,.038+.023*t,.162,Color("8affec"),.79)
			_glow(bead,.24,Color("49edec4b"))
	_stem(chain,sizes,Color("23392b"),TEAL,3)

func _pad(p:Vector3,r:float,phase:float,bloom:bool) -> void:
	var center := stone.v(p,UP,Color("29765c"),Vector2.ZERO,Vector2(1,.1))
	var count := 9+q*2
	for i in count+1:
		var a := phase+.15+(TAU-.35)*float(i)/count
		var d := _dir(a)
		var pt := p+d*r*(1.+.081*cos(a*3.1+phase))+UP*(.012+.006*sin(a*4.))
		stone.v(pt,(UP-d*.16).normalized(),LIME.lerp(TEAL,.5+.36*sin(a)),Vector2(.71*cos(a),.83*sin(a)),Vector2(1,.18))
		if i: stone.tri(center,center+i,center+i+1)
	if bloom:
		var tip := p+UP*.096
		_stem([p,tip],[.024,.016],EMERALD,TEAL,4)
		for i in 7:
			var d := _dir(phase+TAU*i/7.)
			_blade(tip,(d+UP*.39)*r*.77,UP,r*.222,-r*.14,Color("be467c"),Color("ffe5de"),.43)
			if q>0:
				_blade(tip,(_dir(phase+TAU*(i+.5)/7.)*.52+UP*.78)*r*.63,UP,
					r*.168,-r*.094,Color("f58179"),Color("fff3dc"),.47)
		_bead(tip+UP*.039,r*.23,r*.57,HEART,.7)
		_glow(tip+UP*.067,r*1.31,Color("ffd97446"))

# A small opening leaves the terraced pond at its southern edge, becomes a
# shallow rill and immediately disappears beneath the porous stone toe.
func _shore_point(a:float) -> Vector3:
	var d := _dir(a)
	var f := .974+.046*cos(3.*a+.5)+.035*sin(5.*a-.4)+.022*cos(8.*a)
	var point := Vector3(d.x*radii.x,0.,d.z*radii.y)*f
	if not west:
		var cut := smoothstep(.972,.999,d.z-.048*d.x)
		point.z += cut*.39
		point.x -= cut*.061
	return point

func _shore() -> void:
	var count := 36+q*10
	var center_floor := _floor(0,0)
	var center := pool.v(Vector3.ZERO,UP,Color.WHITE,Vector2.ZERO,Vector2(.0,clampf(-center_floor.y*7.7,.0,1.)))
	# Shaded bed underneath the transparent water and a continuous rim of
	# wet, buried slate. Independent shore, substrate and water geometry.
	var bed := stone.v(center_floor+UP*.012,UP,Color("1c4a48"),Vector2.ZERO,Vector2.ZERO)
	var steps := [0.35,.67,.87,.96,1.]
	var cuts := [0.37,.68,.85,.97,1.03,1.12,1.18]
	for i in count:
		var a := TAU*i/count
		var point := _shore_point(a)
		var d := _dir(a)
		var first := i*steps.size()+1
		var s := bed+i*cuts.size()+1
		var flat := not west and d.z>.97
		var edge := .048+.027*sin(a*8.)+.018*cos(a*13.)
		for j in steps.size():
			var r:float = steps[j]
			var p := point*r
			var ground := _floor(p.x,p.z)
			var depth := clampf(-ground.y*7.7,.0,1.)
			p.y = -.023 if j==steps.size()-1 else .0
			if flat: p.y -= .025*smoothstep(.78,.99,r)
			pool.v(p,UP,Color.WHITE,Vector2(p.x,p.z),Vector2(r,depth))
			var next := 1+((i+1)%count)*steps.size()+j
			if j==0: pool.tri(center,first,next)
			else: pool.quad(first+j-1,first+j,next,next-1)
		for j in cuts.size():
			var r:float = cuts[j]
			var pt := point*r
			var ground := _floor(pt.x,pt.z)
			var low := ground.y+.009
			var lip := -.026 if flat else edge
			var top:float = [low,low,maxf(low,-.05),lip-.031,lip+.007,low-.012,low-.117][j]
			pt.y = top
			var shade := Color("24474a").lerp(Color("75836c"),float(j)/6.)*(.92+.19*cos(a*7.+.34*j))
			var n := (UP+(float(j)-3.7)*d*.65).normalized()
			stone.v(pt,n,shade)
			var next := bed+1+((i+1)%count)*cuts.size()+j
			if j==0: stone.tri(bed,s,next)
			else: stone.quad(s+j-1,s+j,next,next-1)
	# Intentionally broken clumps, not a regular row of equal boulders.
	var groups := 18 if west else 13
	for i in groups:
		var a := .08+TAU*i/groups+rng.randf_range(-.09,.09)
		if a>3.74 and a<5.68: continue
		var d := _dir(a)
		if not west and d.z>.964: continue
		var point := _shore_point(a)
		var r := rng.randf_range(.15,.43) if west else rng.randf_range(.13,.30)
		if d.z>.53: r *= .67
		var v := _floor(point.x,point.z)
		v.y = minf(-.005,maxf(v.y,-.087))
		_rock(v,Vector3(r,r*.62+.06,.84*r),SLATE_LIT if i%2 else SHALE,a,.38,6)
		if i%3!=1:
			var root := point+d*r*.64
			var foot := _floor(root.x,root.z)
			_sprout(foot-UP*.03,r*1.52+.08,TEAL if i%2 else LIME,a)
		if q>0:
			for k in 2:
				var off := point+_dir(a+1.57)*r*(.58+.59*k)
				var pebble := _floor(off.x,off.z)
				var size := r*(.27+.23*k)
				_rock(pebble+UP*.014,Vector3(size,.08+size*.46,size*.89),BLUESTONE,a+k*.57,.12,5)
	for i in (9+q*5 if west else 6+q*3):
		var a := rng.randf_range(.0,TAU)
		var p := _shore_point(a)*rng.randf_range(.3,.86)
		var base := _floor(p.x,p.z)
		var size := rng.randf_range(.072,.22)
		_rock(base+UP*.017,Vector3(size,size*.37,size*.88),BRINE if i%2 else SLATE,a,.04,5)
	if west:
		for row in [[-1.42,.51,.28,1.27,true],[-1.09,.79,.18,2.1,false],[-1.59,.18,.18,.41,false],
				[1.16,-.11,.21,1.2,true],[1.54,.21,.21,.31,false],[.91,.16,.15,4.2,false],
				[.27,1.04,.22,2.45,true],[.58,1.04,.139,.23,false]]:
			_pad(Vector3(row[0],.014,row[1]),row[2],row[3],row[4])
	else:
		_rock(Vector3(-.12,.02,1.59),Vector3(.51,.21,.27),SLATE_LIT,.72,.44)
		_pad(Vector3(-.89,.44*.04,.29),.23,.1,true)
		_pad(Vector3(-.52,.017,.49),.17,4.4,false)
		_pad(Vector3(.81,.017,.47),.19,.7,false)

# Each tongue has its own travel time and trajectory. Radius breathes
# across the lip, draws together in the air and flares into individual
# scallops on impact. The water is curved in both axes.
func _fall(source:Vector3, strike:Vector3, width:float, fan:float, phase:float, landing:=true) -> void:
	var rows := 7+q*2
	var cols := (5+q*2) if width>.5 else (3+q)
	var root := cascade.positions.size()
	var drop := source.y-strike.y
	var speed := clampf(1.7/sqrt(drop),.81,1.94)
	for j in rows+1:
		var t := float(j)/rows
		var middle := source.lerp(strike,t)
		middle.y = source.y-drop*(.054*t+.946*t*t)
		middle.x += .073*sin(PI*t)*sin(phase)
		# A lip rolls outward before freefall rather than cutting a
		# triangular notch through the front face of the slate.
		middle.z += .25*sin(PI*t)*minf(.86,drop*.5)
		var normal := Vector3(0.,maxf(.0,strike.z-source.z),drop*(.054+1.89*t)).normalized()
		for i in cols+1:
			var u := float(i)/cols
			var stretch := lerpf(1.,fan,t*t)-.23*sin(PI*t)
			var v := middle + X*((u-.5)*width*stretch)
			v.z += (cos(u*5.7+phase)*.041+.036*sin(u*13.+phase))*minf(1.,width*2.)
			v.y += .028*cos(u*8.9+phase)*(1.-t)+.018*sin(u*5.+phase)*t
			v.x += .018*sin(t*4.6+phase+u*5.1)
			var shade := Color(.86+.14*cos(u*8.+phase),.94+.06*sin(u*9.+phase),1.,.94)
			cascade.v(v,normal,shade,Vector2(u,t),Vector2(phase,speed))
			if i and j:
				var k := root+j*(cols+1)+i
				cascade.quad(k-cols-2,k-cols-1,k,k-1)
	if landing:
		var drops := 4+roundi((10.+q*8)*width)
		for i in drops:
			var p := strike+Vector3(rng.randf_range(-.46,.46)*width*fan,.046,rng.randf_range(-.08,.14))
			_glow(p,rng.randf_range(.012,.036),Color("c7fff28e"),rng.randf())
		for j in (2+q*2):
			var p := strike+Vector3(rng.randf_range(-.41,.41)*width,.08,.04)
			_glow(p,rng.randf_range(.23,.44),Color("b1f5ee1c"),2.+rng.randf())

func _grotto() -> void:
	# Rear cliff, west and east buttresses. These three asymmetric polygons
	# hug the usable parts of the rock, leaving 4+ metres of open mouth.
	_block("RearShelf",[Vector2(-3.23,-3.04),Vector2(-2.78,-3.43),Vector2(-.76,-3.62),
		Vector2(2.84,-3.42),Vector2(3.28,-3.12),Vector2(3.32,-2.87),Vector2(2.48,-1.47),
		Vector2(1.34,-1.13),Vector2(-1.43,-1.15),Vector2(-2.51,-1.51)],3.73)
	_block("WestWing",[Vector2(-3.87,-1.59),Vector2(-3.46,-2.86),Vector2(-2.72,-3.32),
		Vector2(-1.49,-1.57),Vector2(-1.56,-.92),Vector2(-1.98,.31),
		Vector2(-2.26,.62),Vector2(-2.75,.79),Vector2(-3.43,.48),Vector2(-3.86,-.84)],3.41)
	_block("EastWing",[Vector2(1.52,-2.08),Vector2(3.24,-2.83),Vector2(3.65,-2.06),
		Vector2(3.71,-.57),Vector2(3.48,.06),Vector2(2.74,.59),
		Vector2(2.06,.22),Vector2(1.57,-.84)],3.33)
	# Hand placed masses define the void of the cave. The crown overlaps
	# the back wall; the underside projects almost to the front of the pool.
	for row in [
		[.0,1.65,-2.54,3.37,2.51,1.11,BLUESTONE,.12,.17],
		[-1.36,2.96,-2.36,1.83,1.94,1.19,SLATE,1.28,.44],
		[1.49,2.32,-2.18,1.72,2.24,1.05,SHALE,.69,.43],
		[-2.83,1.29,-1.47,1.19,2.18,1.87,SLATE,.31,.52],
		[-2.95,2.83,-1.43,1.23,1.69,1.55,BLUESTONE,2.2,.58],
		[-2.69,.55,.01,.95,1.18,1.02,SHALE,.36,.25],
		[-2.67,1.66,-.16,.83,.68,.86,SLATE_LIT,1.71,.64],
		[-2.76,2.55,-.12,.79,.76,.77,SLATE,.76,.62],
		[-2.45,3.37,-.31,1.05,.94,.84,BLUESTONE,.39,.63],
		[-2.13,4.23,-.83,1.64,.95,1.29,SLATE_LIT,1.07,.72],
		[2.74,1.28,-1.32,1.06,2.13,1.6,SHALE,.39,.4],
		[2.72,.52,-.17,.87,1.16,.88,BLUESTONE,.13,.61],
		[2.81,1.56,-.44,.87,.85,.85,SLATE,1.19,.43],
		[2.61,2.67,-.89,1.08,1.18,1.31,SLATE_LIT,.91,.52],
		[2.11,3.68,-.68,1.19,.81,1.1,SLATE,2.19,.61],
		[.31,4.28,-1.18,2.56,.86,1.55,BLUESTONE,.15,.65],
		[-.37,4.67,-1.32,2.66,.86,1.79,SLATE_LIT,1.11,.76],
		[-1.37,5.17,-1.73,1.55,.88,1.25,SLATE,.93,.8],
		[.79,4.93,-1.96,1.68,.78,1.13,SLATE,1.45,.75],
		[-.18,3.04,-2.01,1.82,.26,.59,BRINE,.73,.11],
		[-1.53,1.26,-1.63,.65,1.67,.66,SLATE,.18,.37],
		[1.68,1.65,-1.65,.62,1.89,.76,SHALE,1.81,.37],
		[.44,.36,-1.47,.72,.53,.49,SLATE,.61,.41],
		[-1.88,.18,-.71,.78,.54,.67,SLATE_LIT,2.91,.54],
		[1.84,.26,-.77,.67,.65,.78,SLATE,.46,.54],
		[-2.86,.13,.62,.94,.61,.68,SLATE,.67,.61],
		[2.86,.13,.42,.76,.49,.53,SLATE_LIT,1.71,.64]]:
		_rock(Vector3(row[0],row[1],row[2]),Vector3(row[3],row[4],row[5]),row[6],row[7],row[8],10)
	# Thin, cantilevered seams are broken into separate outcrops; there is
	# no regular tiled arch and no decorative stone floating in the aperture.
	for row in [
		[-2.53,1.14,.36,1.02,.16,.51],[-2.69,2.09,.22,.85,.19,.52],
		[-2.23,3.04,.08,1.07,.17,.54],[-1.18,4.07,.18,1.38,.16,.55],
		[.61,4.39,.12,1.13,.14,.56],[1.74,3.71,.13,.96,.16,.48],
		[2.51,2.15,.04,1.14,.19,.64],[2.65,.98,.17,.91,.16,.51],
		[1.55,1.74,-1.19,.71,.13,.46],[-1.46,2.08,-1.34,.57,.11,.41]]:
		_rock(Vector3(row[0],row[1],row[2]),Vector3(row[3],row[4],row[5]),
			SLATE_LIT,rng.randf()*3.,.83,8)
	# Three split curtains flow out of the eroded sill. One is separated
	# from the others by a broad dark pocket behind the water.
	_fall(Vector3(-.37,3.38,-1.61),Vector3(-.35,-.023,-.69),1.17,1.31,.19)
	_fall(Vector3(.69,3.36,-1.38),Vector3(.85,-.03,-.81),.61,1.26,1.65)
	_fall(Vector3(-1.17,3.39,-1.52),Vector3(-1.17,-.031,-.65),.23,1.29,2.34)
	if q>0:
		_fall(Vector3(.18,3.39,-1.39),Vector3(.16,-.032,-.51),.126,1.37,3.14)
		_fall(Vector3(1.11,3.36,-1.32),Vector3(1.12,-.033,-.73),.15,1.18,.42)
	# Fans of wet ferns along the skyline, on ledges and down the wings.
	for row in [
		[-2.81,.45,.82,.78],[-2.14,1.22,.51,.69],[-2.66,2.21,.49,.81],
		[-2.68,3.18,.31,.76],[-2.89,4.39,-.09,.95],[-1.43,4.13,.39,.72],
		[-.57,4.28,.23,.47],[.77,4.45,.37,.67],[1.81,3.82,.22,.81],
		[2.77,2.26,.24,.89],[2.98,1.08,.29,.88],[2.51,.45,.66,.68],
		[-1.58,2.16,-1.13,.57],[1.62,1.81,-.96,.56],[-1.82,.59,-.57,.48],
		[1.74,.76,-.54,.66],[-2.27,4.98,-.84,.84],[-1.39,5.78,-1.47,1.12],
		[-.33,5.28,-.89,1.36],[.66,5.36,-1.25,1.18],[1.61,4.94,-1.31,.86],
		[-3.34,.08,1.06,.87],[3.31,.06,.65,.76],[3.39,.04,-1.41,.66]]:
		_sprout(Vector3(row[0],row[1],row[2]),row[3],LIME if row[0]<0 else TEAL,row[1]*3.,8+q)
	# The bracket colonies follow two different seams. Their orange light
	# frames the opening without taking the cyan from the waterfall.
	for row in [
		[-2.69,1.85,.45,1.38,.61,true],[-2.31,1.58,.44,1.1,.42,true],
		[-2.87,1.44,.48,1.77,.29,true],[-2.14,.91,.47,1.29,.34,false],
		[-1.89,.77,.13,.9,.29,false],[-1.91,.68,-.09,.67,.18,false],
		[2.39,2.67,.19,1.92,.59,false],[2.14,2.41,.21,2.17,.36,false],
		[2.65,2.48,.29,1.64,.21,false],[2.64,1.58,.31,1.63,.46,true],
		[2.36,1.36,.41,2.17,.37,true],[2.87,1.25,.25,1.37,.26,true],
		[1.64,1.24,-.91,2.08,.29,false],[-1.62,1.74,-1.1,.93,.37,false]]:
		_shelf(Vector3(row[0],row[1],row[2]),row[3],row[4],row[5],row[0])
	# Thick, tapering roots actually bridge the oculus and terminate in
	# the rock. Pendant fruit clusters are attached to the root, not sky.
	var bark := Color("53382f")
	var damp := Color("66834c")
	var hair := [
		Vector3(-3.16,-.11,.65),Vector3(-3.06,.56,.99),Vector3(-3.25,1.22,.77),
		Vector3(-3.06,2.08,.61),Vector3(-2.71,2.78,.57),Vector3(-2.34,3.48,.55),
		Vector3(-1.74,3.92,.54),Vector3(-.94,4.34,.54),Vector3(-.19,4.47,.37),
		Vector3(.81,4.51,.31),Vector3(1.62,4.12,.29),Vector3(2.08,3.64,.32),
		Vector3(2.64,3.37,.41),Vector3(2.86,2.92,.26)]
	_stem(hair,[.083,.095,.123,.14,.17,.21,.24,.21,.176,.134,.119,.086,.055,.013],bark,damp,8)
	_stem([hair[6],Vector3(-1.63,4.63,.1),Vector3(-1.81,4.97,-.11),Vector3(-1.63,5.58,-.94)],
		[.16,.21,.29,.41],bark,damp,8)
	_stem([hair[7],Vector3(-.38,4.07,.51),Vector3(.43,3.99,.43),Vector3(1.28,4.22,.38),hair[11]],
		[.084,.078,.073,.04,.019],bark,damp)
	for branch in [[hair[4],2.14,.91],[hair[6],.79,.74],[hair[9],1.33,.81],[hair[11],.34,1.06],[hair[2],.54,.85],
		[Vector3(-2.01,.36,.02),1.73,.78],[Vector3(2.07,.42,.09),1.28,.71]]:
		_fern(branch[0],branch[1],branch[2])
	for i in range(5,13):
		_tress(hair[i],.77+.59*absf(sin(i*1.47)) if i not in [7,8,9] else .49+.22*sin(i*1.36),i*.86)
	for i in 5+q*3:
		var x := -1.78+i*(3.52/(4.+q*3))
		var fall := .15+.31*absf(sin(i*2.83))
		var p := Vector3(x,3.97+.1*cos(i*4.),-.35+.27*sin(i*1.67))
		_stem([p+UP*.21,p,p-UP*fall],[.144,.103,.015],SLATE,BRINE,5,.06)
		_bead(p-UP*fall,.032,.091,Color("b3ffea"),.79)

func _spring() -> void:
	# A stepped fault, deliberately NOT a miniature copy of the arch.
	# Wider upstream step spills into a suspended bowl. The spill then
	# forks around the exposed central slab into two offset lower falls.
	_block("SpringFault",[Vector2(-2.36,-1.11),Vector2(-2.39,-2.08),Vector2(-2.07,-2.46),
		Vector2(-1.51,-2.83),Vector2(.8,-2.45),Vector2(1.96,-1.93),Vector2(1.95,-1.15),
		Vector2(1.13,-.86),Vector2(-1.87,-.57),Vector2(-2.22,-.86)],3.06)
	for row in [
		[-.43,1.31,-2.01,2.06,2.06,.65,BLUESTONE,.52,.39],
		[-1.48,1.94,-1.91,1.04,2.21,.81,SLATE,1.24,.72],
		[-1.68,.78,-1.22,.81,1.43,.74,SLATE_LIT,2.53,.61],
		[-1.61,.22,-.59,.66,.68,.67,BLUESTONE,.26,.45],
		[-.86,2.83,-2.1,1.1,.94,.66,SLATE,.14,.56],
		[.88,.97,-1.71,1.19,1.76,.94,SHALE,1.08,.38],
		[1.16,.19,-.99,.86,.79,.64,SLATE,1.19,.47],
		[1.41,.84,-1.42,.51,.73,.68,BLUESTONE,2.19,.62],
		[.62,2.17,-1.71,.66,.66,.60,SLATE_LIT,1.93,.62],
		[-.18,.79,-1.41,1.26,.84,.64,BRINE,1.46,.13],
		[-.29,1.37,-1.27,1.37,.18,.39,SLATE_LIT,.18,.51],
		[-.15,1.5,-1.12,.28,.19,.3,SLATE,.44,.17],
		[-.38,2.98,-1.87,.99,.31,.46,BRINE,.65,.31],
		[-1.21,2.27,-1.11,1.12,.16,.49,SLATE_LIT,.34,.72],
		[-1.69,1.18,-.78,.76,.16,.43,SLATE_LIT,1.61,.65],
		[1.24,1.61,-1.19,.77,.14,.51,SLATE_LIT,.72,.69],
		[-1.59,3.37,-1.43,.76,.21,.6,BLUESTONE,1.98,.66]]:
		_rock(Vector3(row[0],row[1],row[2]),Vector3(row[3],row[4],row[5]),row[6],row[7],row[8],9)
	_fall(Vector3(-.49,3.35,-1.51),Vector3(-.39,1.565,-1.01),.9,1.2,2.13)
	_fall(Vector3(-.71,1.62,-1.12),Vector3(-.64,-.024,-.49),.69,1.14,.86)
	_fall(Vector3(.18,1.63,-1.13),Vector3(.34,-.037,-.59),.47,1.34,.39)
	if q>0:
		_fall(Vector3(.09,3.31,-1.45),Vector3(.13,1.53,-1.14),.14,1.27,1.09,false)
		_fall(Vector3(.68,1.61,-1.15),Vector3(.77,-.026,-.58),.18,1.28,2.72)
	for row in [
		[-1.41,3.86,-1.46,.87],[-1.23,3.56,-1.09,.61],[-.34,3.49,-1.45,.64],
		[-1.71,2.37,-.92,.74],[-1.46,1.31,-.59,.69],[-1.53,.76,-.28,.72],
		[.63,2.61,-1.35,.76],[1.28,2.16,-1.32,.82],[1.46,1.68,-1.06,.57],
		[1.41,.76,-.73,.54],[1.76,.14,-.38,.67],[-1.94,.04,.16,.64],
		[-2.08,.16,-1.11,.83],[-1.81,.74,-1.48,.67]]:
		_sprout(Vector3(row[0],row[1],row[2]),row[3],TEAL if row[0]<0 else LIME,row[1]*3.,8+q)
	for row in [
		[-1.57,1.97,-.89,1.54,.41,true],[-1.76,1.76,-.8,1.78,.35,true],
		[-1.34,1.58,-.74,1.2,.23,true],[1.24,1.14,-.86,1.93,.34,false],
		[1.12,.93,-.7,2.09,.26,false],[1.51,.92,-.88,1.2,.17,false],
		[-1.56,2.96,-1.11,1.63,.37,false],[-1.31,2.74,-1.1,1.38,.27,false]]:
		_shelf(Vector3(row[0],row[1],row[2]),row[3],row[4],row[5],row[0])
	_stem([Vector3(-2.33,.16,-.87),Vector3(-2.14,1.26,-.59),Vector3(-2.09,2.39,-.9),
		Vector3(-1.72,3.07,-.92),Vector3(-1.59,3.52,-.96),Vector3(-1.08,3.77,-1.33)],
		[.08,.119,.13,.11,.14,.24],Color("413229"),Color("85684d"),7)
	_fern(Vector3(-1.26,3.51,-1.06),1.34,.83)
	_fern(Vector3(-1.62,1.25,-.61),1.44,.78)
	_fern(Vector3(1.34,1.63,-.83),.79,.69)
	for p in [Vector3(-1.73,3.45,-1.03),Vector3(-2.12,2.39,-.91),Vector3(1.46,1.65,-.93)]:
		_tress(p,.63+.17*sin(p.x*4.),p.y)

func _fern(p:Vector3, heading:float, reach:float) -> void:
	var direction := _dir(heading)
	var across := _dir(heading+.5*PI)
	var path := []
	var widths := []
	var rings := 4+q
	for j in rings+1:
		var t := float(j)/rings
		var point := p+(direction*t + UP*(1.66*t-1.42*t*t))*reach
		path.append(point)
		widths.append(.019-.015*t)
		if j==0: continue
		var size := (.35-.21*t)*reach
		for side in [-1.,1.]:
			var span:Vector3 = (across*side+direction*(.41+.34*t)+UP*(.32-.39*t))*size
			_blade(point,span,(UP+direction*.46).normalized(),size*.28,size*.19,EMERALD,
				Color("c1d85b").lerp(TEAL,t),.27)
	_stem(path,widths,EMERALD,LIME,3)
	_blade(path.back(),(direction-UP*.83)*reach*.22,UP,reach*.053,.043,EMERALD,LIME,.19)

# The rear is accessible from the upper path. Layer the dry slip face and
# continue the overhanging roots down to the actual ground on that side.
func _rear_folds() -> void:
	var ledges := [
		[-2.2,1.04,-3.04,1.22,.42,.62],[-1.48,2.01,-3.27,1.43,.22,.66],
		[-1.31,3.34,-3.02,1.24,.34,.64],[.31,1.71,-3.46,1.19,.25,.49],
		[1.88,.84,-3.09,1.2,.36,.63],[1.56,2.63,-3.12,1.46,.29,.62],
		[.31,3.76,-3.05,1.63,.32,.61],[2.66,1.61,-2.56,.98,.46,.91],
		[3.44,.94,-1.16,.47,.23,1.06],[3.32,2.24,-1.53,.59,.22,1.11]] if west else [
		[-1.42,1.09,-2.43,.93,.29,.6],[-.81,2.27,-2.54,1.21,.31,.48],
		[.42,1.51,-2.44,1.06,.22,.49],[1.31,.91,-2.02,.76,.29,.65],
		[-1.58,2.96,-2.29,.89,.23,.54]]
	for i in ledges.size():
		var a:Array = ledges[i]
		var p := Vector3(a[0],a[1],a[2])
		var r := Vector3(a[3],a[4],a[5])
		var side := (X if west and i>=8 else -Z)
		_rock(p,r,SLATE_LIT if i%3 else SHALE,i*.96,.71,7)
		var sprout := p+side*r*.57+UP*r.y*.7
		_sprout(sprout,.65+.16*sin(.7*i),LIME if i%2 else TEAL,i*.7,6)
		if i in [1,3,7]:
			_tress(sprout,.72+.26*cos(i),i*.27)
		if i%3==0:
			_shelf(p+side*r*.64-UP*r.y*.54, .08 if side==X else -1.61,.26+.1*cos(i),i%2==0,i*.73)
	for layer in [1.,-1.]:
		var radius := 2.71 if west else 1.57
		var xyz := Vector3(radius*layer,0.,-3.52 if west else -2.83)
		var base := _floor(xyz.x,xyz.z)
		var path := [base-UP*.23,base+UP*.34,xyz+Vector3(-.48*layer,1.31,-.03),
			xyz+Vector3(-.81*layer,1.98,-.21),xyz+Vector3(-1.03*layer,2.62,-.09),
			xyz+Vector3(-.69*layer,3.52,.62),xyz+Vector3(-1.31*layer,3.96,1.27)]
		if not west:
			path.resize(5)
			path[4] = Vector3(layer*.74,2.57,-2.25)
		_stem(path,[.07,.16,.11,.12,.17,.22,.32],Color("4a332a"),Color("738749"),6)
		_sprout(base,.73,TEAL,layer)
		_rock(base,Vector3(.49,.43,.48),SLATE_LIT,layer,.42,7)
		if west:
			_fern(path[3],-1.24,.81)
