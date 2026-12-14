extends RefCounted

## The Lantern Arboretum. The only nodes added are culled, opaque render batches.
## All positions are in Expedition terrain space; no actor, landmark or physics
## node is moved. The winding path stays south of the lock until it opens.
const UP := Vector3.UP
const FORK := [Vector2(10.65, 3.35), Vector2(14.3, -.65), Vector2(18.45, 1.35)]
const DARK := Color("244141")
const PATINA := Color("43998a")
const GOLD := Color("ffbf5b")
const BRASS := Color("a36731")
const WOOD := Color("4a3030")
const MOSS := Color("94b459")

var holder: Node3D
var q := 1
var body: StandardMaterial3D
var glass: StandardMaterial3D
var points := PackedVector3Array()
var normals := PackedVector3Array()
var pigment := PackedColorArray()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
var triangles := 0

static func build(root: Node3D, app, quality: int) -> void:
	if app != null and int(app.s.world) != 1: return
	if not is_instance_valid(root) or root.has_node("LumoriaArboretum"): return
	var garden = new()
	garden._make(root, clampi(quality, 0, 2))

func _make(root: Node3D, quality: int) -> void:
	q = quality
	holder = Node3D.new()
	holder.name = "LumoriaArboretum"
	root.add_child(holder)
	body = StandardMaterial3D.new()
	body.resource_name = "Lumoria · lichen, brass and turquoise glaze"
	body.vertex_color_use_as_albedo = true
	body.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	body.roughness = .73
	body.metallic_specular = .31
	body.albedo_texture = load("res://portal_surfaces/textures/field_finish/stone_tone.png")
	glass = StandardMaterial3D.new()
	glass.resource_name = "Lumoria · honey lamps"
	glass.vertex_color_use_as_albedo = true
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pavilion()
	_orchard()
	_grove()
	_north()
	holder.set_meta("triangles", triangles)

func _seal(label: String, luminous := false) -> void:
	if indices.is_empty(): return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = pigment
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var batch := MeshInstance3D.new()
	batch.name = label
	batch.mesh = m
	batch.material_override = glass if luminous else body
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(batch)
	triangles += indices.size() / 3
	points = PackedVector3Array()
	normals = PackedVector3Array()
	pigment = PackedColorArray()
	uv = PackedVector2Array()
	indices = PackedInt32Array()

func _v(p: Vector3, n: Vector3, c: Color) -> int:
	var i := points.size()
	points.append(p)
	normals.append(n)
	c.a = 1.
	pigment.append(c)
	uv.append(Vector2(p.x*.62 - p.z*.39 + p.y*.08, p.z*.55 + p.x*.32 + p.y*.84))
	return i

func _tri(a: int, b: int, c: int) -> void:
	indices.append(a)
	indices.append(b)
	indices.append(c)

func _quad(a: int, b: int, c: int, d: int) -> void:
	_tri(a, b, c)
	_tri(a, c, d)

static func _d(angle: float) -> Vector3:
	return Vector3(cos(angle), 0., sin(angle))

static func _sample(x: float, z: float) -> float:
	return .27*sin(x*.53)*cos(z*.34) + .18*sin(z*.56) + .1*cos(x*.61+z*.46)

# Use the triangle split on the 1m terrain lattice, not just its seed function.
static func _at(x: float, z: float) -> Vector3:
	var gx := floorf(x)
	var gz := floorf(z)
	var a := x - gx
	var b := z - gz
	var h := _sample(gx, gz)*(1.-maxf(a,b)) + _sample(gx+1., gz+1.)*minf(a,b)
	h += _sample(gx+1., gz)*(a-b) if a > b else _sample(gx, gz+1.)*(b-a)
	return Vector3(x, h, z)

# Parallel-transport the section along the rail. The fluted variant alternates
# narrow sunken channels with much paler ridges, like twisting strips of bark.
func _rail(path: Array, widths: Array, low: Color, high: Color, sides := 5, fluted := false) -> void:
	var axis := Vector3.ZERO
	var start := points.size()
	for j in path.size():
		var p: Vector3 = path[j]
		var span: Vector3 = path[mini(j+1,path.size()-1)] - path[maxi(0,j-1)]
		var tangent := span.normalized()
		if j == 0: axis = Vector3.RIGHT if absf(tangent.x) < .85 else Vector3.FORWARD
		axis = (axis - tangent*axis.dot(tangent)).normalized()
		var lateral := axis.cross(tangent)
		var c := low.lerp(high, float(j)/(path.size()-1))
		for k in sides:
			var a := TAU*k/sides + (.14*j if fluted else 0.)
			var norm := axis*cos(a) + lateral*sin(a)
			var r: float = widths[j]
			var ridge := k%2 == 0
			if fluted and not ridge: r *= .84
			_v(p+norm*r, norm, c*((1.17 if ridge else .67) if fluted else (.97+.15*cos(a))))
			if j:
				var base := start + (j-1)*sides
				var next := (k+1)%sides
				_quad(base+k, base+next, base+next+sides, base+k+sides)

# Folded asymmetric blade with a raised, pale midrib and upturned tip.
func _blade(p: Vector3, span: Vector3, normal: Vector3, w: float, bow: float, base: Color, tip: Color) -> void:
	var d := span.normalized()
	var across := normal.cross(d).normalized()
	var n := d.cross(across)
	var i := _v(p, n, base)
	var b := p + span*.49 + n*bow
	var shade := base.lerp(tip,.55)
	_v(b-across*w, (n-across*.47).normalized(), shade*.85)
	_v(b+n*w*.48, n, shade.lightened(.16))
	_v(b+across*w, (n+across*.47).normalized(), shade)
	_v(p+span, (n+d*.32).normalized(), tip)
	_tri(i, i+2, i+1)
	_tri(i, i+3, i+2)
	_tri(i+1, i+2, i+4)
	_tri(i+2, i+3, i+4)

func _tuft(p: Vector3, scale: float, count: int, end: Color, phase: float) -> void:
	for i in count:
		var t := phase+i*2.39996
		var d := _d(t)
		var r := scale*(.83+.18*sin(2.14*t))
		_blade(p, (d*(.51+.33*cos(t*4.)) + UP*(.56+.31*sin(t*3.1)))*r,
			UP-d*.42, r*.127, r*.22, DARK, end*(.82+.14*cos(t)))

func _pebble(p: Vector3, rx: float, h: float, rz: float, top: Color, yaw: float, sides := 6) -> void:
	var apex := _v(p+UP*h, UP, top)
	var ex := _d(yaw)*rx
	var ez := _d(yaw+PI*.5)*rz
	for k in sides:
		var a := TAU*k/sides
		var v := _d(a+yaw)
		var r := .94+.095*sin(a*3.+yaw)
		var along := (ex*cos(a)+ez*sin(a))*r
		_v(p+along-UP*(h*.62+.04), v, DARK*.66)
		_v(p+along*.84+UP*(h*(.72+.12*cos(2.*a+yaw))), (v+UP*.88).normalized(), top*(.76+.15*cos(3.*a-yaw)))
	for k in sides:
		var a := apex+1+k*2
		var b := apex+1+((k+1)%sides)*2
		_quad(a, b, b+1, a+1)
		_tri(apex, a+1, b+1)

# A cantilevered conservatory with a real, open oculus around the living tree.
# The copper petals spring from the trunk, taper to a scalloped edge and meet
# an unbroken rim. Their pendants hang well above the actors and sightlines.
func _pavilion() -> void:
	var p := Vector3(18.5, _sample(18.5,-1.8), -2.25)
	var lamps := []
	var rim := []
	var rim_r := []
	var petals := 10
	var steps := 4 if q > 0 else 3
	var turn := TAU/petals
	for i in petals:
		var a := turn*i + .13
		var d := _d(a)
		var b := _d(a+PI*.5)
		var base := p+d*.53+UP*4.77
		var lip := p+d*3.82+UP*(3.74+.23*cos(3.*a))
		var mid := p+d*2.35+UP*4.59
		_rail([p+UP*3.23, p+d*1.22+UP*3.51, mid, lip],
			[.218,.142,.118,.053], WOOD, BRASS.lightened(.2), 5)
		# Three folded bands across each leaf roof. The space between leaves
		# stays open to the sky even at the lowest quality.
		var first := points.size()
		var edge := []
		var gold_r := []
		for j in steps+1:
			var t := float(j)/steps
			var spine := base.lerp(lip,t)+UP*(.41*sin(t*PI))
			var width := .082+.69*pow(sin(t*PI),.74)
			var n := (UP+d*(.13+.73*t)).normalized()
			var hue := Color("25545b").lerp(Color("58bca5"), t)
			var v := spine + n*width*.42
			_v(spine-b*width,(n-b*.45).normalized(),hue*.76)
			_v(v,n,hue.lightened(.15))
			_v(spine+b*width,(n+b*.45).normalized(),hue)
			edge.append(v)
			gold_r.append(.042)
			if j:
				var k := first+j*3
				_quad(k-3,k-2,k+1,k)
				_quad(k-2,k-1,k+2,k+1)
		_rail(edge,gold_r,BRASS,GOLD,4)
		# The outer arc rises halfway between supports; no free-floating trim.
		for j in steps:
			var t := float(j)/steps
			var f := a+turn*t
			rim.append(p+_d(f)*3.82 + UP*(3.74+.23*cos(3.*f)+.36*sin(t*PI)))
			rim_r.append(.067)
		var h := .37+.11*cos(a*3.36)
		var bud := lip - UP*h
		_rail([lip, bud+UP*.11, bud+UP*.037, bud],
			[.026,.026,.172,.181],GOLD,BRASS,5)
		lamps.append(bud)
		for side in [-1.,1.]:
			var lean: Vector3 = b*side
			_blade(lip,lean*.43+UP*.46+d*.31,d,.145,.12,BRASS,GOLD)
			_blade(bud,lean*.18-UP*.34,d,.074,.067,BRASS,GOLD)
		if i%2 == 0:
			_tuft(mid, .87, 5+q, MOSS, a)
	rim.append(rim[0])
	rim_r.append(.067)
	_rail(rim,rim_r,Color("be8549"),GOLD,5)
	# Support the previously isolated central lamp beam with a flared tree collar.
	_rail([p-UP*.33,p+UP*.53,p+Vector3(.09,1.79,-.08),
		p+Vector3(0,2.44,-.16), p+UP*3.29,p+UP*4.81],
		[.71,.495,.39,.45,.58,.63],WOOD,Color("728251"),10,true)
	for j in 6:
		var d := _d(j*TAU/6.+.18)
		var toe := _at(p.x+d.x*1.62,p.z+d.z*1.62)
		_rail([p+UP*1.4, p+d*.57+UP*.55, toe.lerp(p,.27)+UP*.16, toe-UP*.075],
			[.234,.179,.137,.049],WOOD,Color("8b904d"),5)
		_tuft(toe,.77,4+q,PATINA,j*.63)
	_seal("PetalConservatory")
	for lamp in lamps:
		_drop(lamp,.158,.48,Color("ff9939"),Color("fff3ae"))
		_drop(lamp-UP*.49,.047,.12,Color("ffd471"),Color("fffbd4"))
	_seal("NectarGlass", true)

func _drop(p: Vector3, r: float, length: float, c: Color, glow: Color) -> void:
	var top := _v(p+UP*length*.05,UP,c)
	var tip := _v(p-UP*length,-UP,c)
	var sides := 6 if q else 4
	for j in sides:
		var d := _d(TAU*j/sides)
		_v(p+d*r-UP*length*.21,d,c.lerp(glow,.51))
		_v(p+d*r*.77-UP*length*.65,d,glow)
	for j in sides:
		var a := top+2+j*2
		var b := top+2+((j+1)%sides)*2
		_tri(top,a,b)
		_quad(a,a+1,b+1,b)
		_tri(tip,b+1,a+1)

func _border(x: float, z: float, size: float, tint: Color) -> void:
	var p := _at(x,z)
	var a := x*.93 + z*1.35
	_pebble(p,size*.6,size*.33,size*.48,Color("748858"),a)
	_tuft(p+UP*size*.14,size,5+q,tint,a)
	for j in (0 if q==0 else 1+q):
		var b := a+j*2.35
		var sprout := _at(x+cos(b)*size*.59,z+sin(b)*size*.53)
		_tuft(sprout-UP*.019,size*.56,4,MOSS,b)
		if j == 0: _pebble(sprout,size*.31,size*.18,size*.34,Color("819c72"),b)

# The scales are embedded individually on the sloping bank. At the three
# working sites the middle of the rosette stays free for the station itself.
func _way(p: Vector2, dest: Vector2, yaw: float) -> void:
	var count := roundi(p.distance_to(dest)/(.49 if q else .62))
	var side := (dest-p).normalized().orthogonal()
	for k in range(2,count-1):
		var t := float(k)/count
		var pt := p.lerp(dest,t)+side*(.21*sin(TAU*t)+.18*(1. if k%2 else -1.))
		var v := _at(pt.x,pt.y)
		var r := .296+.07*sin(k*2.113)
		_pebble(v-UP*.018,r,.066,r*.65,Color("c0b078") if k%3==0 else Color("82947c"),yaw+.17*cos(k),5)
		if q > 0 and k%2 == 0:
			var spot := pt+side*.37
			_pebble(_at(spot.x,spot.y),.08,.044,.093,Color("adc075"),yaw*.67,4)

func _orchard() -> void:
	for i in FORK.size():
		var p: Vector2 = FORK[i]
		var count := 12 if q else 8
		for k in count:
			var a := TAU*k/count
			var r := .61 + .077*cos(3.*a)
			var pos := _at(p.x+cos(a)*r,p.y+sin(a)*r)
			_pebble(pos-UP*.011, .217,.073,.131,PATINA if k%4 else GOLD,a+.57,5)
		_way(Vector2(6.6,2.44) if i==0 else FORK[i-1],p,[1.55,.83,1.98][i])
	for row in [
		[8.54,4.14,.91], [10.55,1.69,.86], [11.77,3.8,.72],
		[12.52,-.72,1.15], [12.98,-1.7,.74], [13.71,2.16,.77],
		[15.59,-1.54,.89], [16.02,1.41,.63], [16.8,2.56,.84],
		[19.64,2.04,.7], [21.64,1.8,1.35], [21.45,3.81,1.15],
		[19.97,5.6,.81], [17.71,6.34,1.11], [14.76,6.31,1.25]]:
		_border(row[0],row[1],row[2],Color("68c6ab") if row[0]<14. else Color("e6af51"))
	_seal("LanternWalk")

func _roots(p: Vector3, yaw: float, length: float, count: int) -> void:
	for i in count:
		var a := yaw+i*TAU/count
		var b := _d(a)
		var d := _d(a+.35*sin(i*1.72))
		var l := length*(.89+.15*sin(i*2.7+yaw))
		var toe := _at(p.x+d.x*l,p.z+d.z*l)
		var hip := p + b*.38*l + UP*.23*l
		var knee := _at(p.x+d.x*l*.68,p.z+d.z*l*.68) + UP*l*.073
		_rail([p+UP*.65*l,hip,knee,toe-UP*.068],
			[.16*l,.116*l,.081*l,.023*l], WOOD, Color("7b8b4e"), 5)
		if i%2 == 0:
			_tuft(knee,l*.39,4+q,PATINA,a)
			_pebble(toe,l*.19,l*.12,l*.14,MOSS,a,5)

# The canopy is built from two layers of overlapping, folded leaves, not
# intersecting green spheres. Their colour rolls from a cold interior to a
# yellow-green edge. The roots only climb existing trees or the outer bank.
func _fan(p: Vector3, r: float, phase: float, tint: Color) -> void:
	var count := 5 if q==0 else 7+q
	for j in count:
		var a := phase+j*TAU/count
		var d := _d(a)
		var s := r*(.91+.13*sin(a*4.-phase))
		_blade(p, (d-UP*(.21+.19*sin(3.*a)))*s, UP+d*.12,s*.38,s*.24,DARK,tint)
		if (q > 0 and j%2==0) or j==0:
			_blade(p, (_d(a+.33)*.71+UP*.39)*s,UP-d*.22,s*.29,s*.2,
				Color("286251"),tint.lightened(.11))

func _drape(p: Vector3, h: float, phase: float) -> void:
	var m := p+_d(phase)*.108-UP*h*.46
	var toe := p-UP*h
	_rail([p,m,toe],[.037,.024,.01],DARK,MOSS,3)
	for j in 5+q:
		if q==0 and j%2: continue
		var t := float(j)/(4.+q)
		var stem := p.lerp(m,t*2.) if t<.5 else m.lerp(toe,(t-.5)*2.)
		var d := _d(phase+j*2.417)
		var l := (.35+.08*sin(j+phase))*(1.-t*.47)
		_blade(stem,(d*.7-UP)*l,d,l*.33,.084,Color("397554"),MOSS.lerp(GOLD,t))

func _elder(p: Vector3, out: Vector3, h: float, phase: float) -> void:
	var across := out.cross(UP)
	var shoulder := p+UP*.48*h+out*.62
	var fork := p+UP*.64*h+across*.29+out*.45
	var tip := p+UP*h+across*(.8*cos(phase))
	_rail([p-UP*.81, p+UP*.18*h-out*.25, shoulder, fork,
		p+UP*.79*h+across*.68, tip], [1.32,.82,.59,.63,.37,.09],WOOD,
		Color("7d8751"), 8+q*2, true)
	_fan(tip,h*.39,phase,MOSS)
	for j in [-1.,1.]:
		var tilt: Vector3 = (across*j+out*.52).normalized()
		var midway: Vector3 = fork+tilt*h*.23+UP*(.15+.4*j)
		var end: Vector3 = midway+tilt*h*.21+UP*h*(.21+.08*j)
		_rail([shoulder, midway, midway.lerp(end,.48)+UP*.51, end],
			[.51,.347,.26,.061],WOOD,Color("73854a"),6,true)
		_fan(end,h*.33,phase+j,Color("79bb86") if j>0. else MOSS)
		_drape(end,1.72+.65*j,phase+j)
		if q>0:
			var start: Vector3 = midway+UP*.03
			_fan(start,1.38,phase-j,PATINA)
			_drape(start,1.36+.2*j,phase-j)
	if q: _roots(p,phase,2.52,5)

func _grove() -> void:
	# Shoreward trunks stop outside the walkable perimeter. Only short soft
	# roots and cushions cross the join between vertical cliff and terrain.
	_elder(Vector3(-20.,.12,-10.84),Vector3.RIGHT,9.3,.24)
	_elder(Vector3(-20.37,.14,8.36), Vector3(.84,0,-.54),7.6,1.82)
	for r in [[-15.15,3.54,.87],[-16.47,2.9,.68],[-17.42,1.68,1.2],
		[-21.45,3.15,1.6],[-20.42,5.12,.97],[-18.84,6.53,.81],
		[-14.6,-2.14,1.04],[-13.,-.72,.7],[-13.43,5.75,1.41],[-10.6,6.8,.85]]:
		_border(r[0],r[1],r[2],Color("72cdb5"))
	_way(Vector2(-9.45,1.47),Vector2(-16.5,.85),1.68)
	_roots(_at(-10.,3.),.93,2.06,5)
	_roots(_at(-4.,-6.),.19,1.38,4)
	_seal("MoonwaterForest")
	if q: _elder(Vector3(15.1,.1,-11.32), Vector3.LEFT,10.15,.88)
	_roots(_at(4.,-1.),.3,1.64,5)
	_roots(_at(9.,10.),.96,1.92,4)
	_roots(_at(8.,-9.),1.8,1.36,4)
	for side in [-1.,1.]:
		# Soft shoulders behind, not in front of, the return terrace.
		var p := Vector3(5.83*side,.0,13.87)
		_elder(p,Vector3.FORWARD,8.52+.87*side,side+2.)
		for i in 4:
			_border(side*(3.46+1.67*i),12.1-.41*i,1.12+.33*sin(i),MOSS)
			_border(side*(6.36+1.31*i),-4.9+.38*i,.71+.22*cos(i),PATINA)
	_seal("HomeCanopy")

# The old astrolabe remains in the foreground. An incomplete meridian rises
# from the bank behind it, with an open centre and a broken east-hand arm.
func _north() -> void:
	var p := Vector3(-9.45,0.,-29.54)
	var along := Vector3(.94,0.,-.342)
	for side in [-1.,1.]:
		var start: Vector3 = p+along*(3.92*side)
		_rail([start-UP*.75,start+UP*.83,start+UP*2.9,start+UP*3.23],
			[.89,.63,.49,.67],DARK,Color("79a880"),8,true)
		var arc := []
		var border := []
		var sizes := []
		var handles := []
		for k in (7 if side>0. else 12):
			var a := k*.141
			var d: Vector3 = along*side*cos(a)+UP*sin(a)
			var m: Vector3 = p+UP*3.14+d*3.92
			arc.append(m)
			sizes.append(.34-.014*k)
			border.append(m-d*.32)
			handles.append(.062)
			_rail([m-d*.28,m-d*(.88 if k%3==0 else .58)],
				[.081,.018],BRASS,GOLD,4)
			if k in [1,4,8]:
				_tuft(m,.95,6,PATINA,a)
				_drape(m,1.52+.36*sin(k),a)
		_rail(arc,sizes,Color("466d62"),PATINA,8,true)
		_rail(border,handles,BRASS,GOLD,5)
		_pebble(arc[-1],.25,.25,.23,GOLD,side,7)
	_elder(Vector3(-16.48,.13,-22.16),Vector3.RIGHT,9.78,.6)
	_elder(Vector3(.75,.11,-30.58),Vector3.BACK,10.56,2.1)
	if q: _elder(Vector3(15.02,.16,-25.87),Vector3.LEFT,7.8,1.6)
	_way(Vector2(0.,-15.67),Vector2(-7.84,-22.35),-.94)
	_way(Vector2(0.,-15.67),Vector2(7.85,-21.82),.92)
	for side in [-1.,1.]:
		for i in 7:
			_border(side*(1.18+1.67*i),-27.64+.086*i*i,1.11+.28*sin(i),PATINA)
			if q or i%2==0:
				_border(side*(1.38+1.18*i),-18.75-.91*i,.71+.29*cos(i),MOSS)
			if i in [1,3,5]:
				_border(side*(5.1+1.26*i),-15.68-.71*i,1.11+.25*cos(i),MOSS)
	_seal("MeridianGrove")
