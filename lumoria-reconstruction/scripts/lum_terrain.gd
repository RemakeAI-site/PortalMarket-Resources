extends RefCounted

## Lumoria • Moonwater watershed. A 48 × 46 m continuous height field.
## 0.50 m pitch; 97 × 93 shared vertices; one opaque surface, one collider.
## Every cell uses the NE -> SW diagonal in both height() and the triangles.
## There are no separate invisible ramps, moving colliders, or render LOD seams.
const STEP := 0.5
const WEST := -24.0
const NORTH := -31.0
const COLS := 97
const ROWS := 93
const COUNT := COLS * ROWS
const FINISH := "res://scripts/lum_surface.gd"
const SOIL := "res://portal_surfaces/lumoria_ground.tres"

# Width (radius, metres), then centre lines. The three coloured flower
# stations sit beside the eastern route, not in the middle of the tread.
const ROUTES := [
	[1.16, [Vector2(0,11.55), Vector2(0,9), Vector2(-.42,6), Vector2(-.75,4.35),
		Vector2(-1.03,1.3), Vector2(-.24,-1.7), Vector2(0,-5.24), Vector2(0,-7.12),
		Vector2(-.67,-10), Vector2(-1.12,-13), Vector2(0,-15.8)]],
	[.91, [Vector2(-.75,4.35), Vector2(-4.2,4.4), Vector2(-7.6,3.85), Vector2(-10.5,1.9),
		Vector2(-14,1.3), Vector2(-16.4,.85), Vector2(-18.5,1)]],
	[.91, [Vector2(-.75,4.35), Vector2(2.3,4), Vector2(5.9,5.25), Vector2(9,4.7),
		Vector2(11.4,3.8), Vector2(14,1.1), Vector2(17,.65), Vector2(18.2,-1.3)]],
	[1.0, [Vector2(0,-15.8), Vector2(-3.95,-18.3), Vector2(-7.3,-19.3), Vector2(-9.5,-19.67),
		Vector2(-9.5,-22.3), Vector2(-9.5,-27.8)]],
	[1.0, [Vector2(0,-15.8), Vector2(3.4,-17.4), Vector2(6.75,-19), Vector2(9.7,-21.6)]],
	[.73, [Vector2(6.75,-19), Vector2(5,-22.3), Vector2(3.7,-24.8)]],
	[.64, [Vector2(-.67,-10), Vector2(-3.8,-9.4), Vector2(-6.54,-8.93)]],
	[.59, [Vector2(-16.4,.85), Vector2(-17.58,2.44), Vector2(-19,3.8)]],
	[.59, [Vector2(16.4,.75), Vector2(17.25,2.12), Vector2(18,3.8)]],
]
# Existing mineral stands, NPCs, journal and drive. Flatten only their feet,
# not whole districts. The two gate piers and portal stand on level aprons.
const SEATS := [
	Vector2(-2,6), Vector2(2,5), Vector2(-4,3), Vector2(4,2), Vector2(0,1.3),
	Vector2(-6,-2), Vector2(6,-3), Vector2(-7,6), Vector2(7,7), Vector2(-5,-10),
	Vector2(5,-10), Vector2(0,-13), Vector2(4,8), Vector2(-4,8), Vector2(-2,-3),
	Vector2(3,-4), Vector2(-19,3.8), Vector2(18,3.8), Vector2(3.7,-24.8),
	Vector2(3,3), Vector2(-5,-4), Vector2(7,4), Vector2(1,-10),
	Vector2(-1.41,-5.24), Vector2(1.35,-5.22)
]
# Keep these four close to their original floor levels. FieldContract casts
# down from +0.43 m, with a limited reach below the old datum.
const STATIONS := [Vector3(1.3,-.326,7.15), Vector3(10.65,.086,3.35),
	Vector3(14.3,.136,-.65), Vector3(18.45,.117,1.35)]

# Deterministic scalar data only (36,084 bytes). No scene, material, game,
# physics or per-save references live beyond a level's lifetime.
static var _field := PackedFloat32Array()

static func height(x: float, z: float) -> float:
	if _field.is_empty(): _bake()
	var u := clampf((x-WEST)/STEP,0.0,float(COLS-1))
	var v := clampf((z-NORTH)/STEP,0.0,float(ROWS-1))
	var ix := mini(floori(u),COLS-2)
	var iz := mini(floori(v),ROWS-2)
	u -= ix
	v -= iz
	var i := iz*COLS+ix
	if u+v<=1.: return _field[i]*(1.-u-v)+_field[i+1]*u+_field[i+COLS]*v
	return _field[i+COLS+1]*(u+v-1.)+_field[i+1]*(1.-v)+_field[i+COLS]*(1.-u)

# Signed distance to the blended track envelope. Useful when planting the
# verges: negative on the path, positive in the understory.
static func trail_sdf(x: float, z: float) -> float:
	var p := Vector2(x,z)
	var d := INF
	for path: Array in ROUTES:
		var line: Array = path[1]
		for k in range(1,line.size()):
			var q := Geometry2D.get_closest_point_to_segment(p,line[k-1],line[k])
			d = minf(d,p.distance_to(q)-float(path[0]))
	return d

# A restricted distance transform: only the expanded bounds of individual
# path sections are touched. This avoids ~300k segment queries during mount.
static func _tread() -> PackedFloat32Array:
	var edges := PackedFloat32Array()
	edges.resize(COUNT)
	edges.fill(1.3)
	for path: Array in ROUTES:
		var line: Array = path[1]
		var width: float = path[0]
		var border := 1.3+width
		for k in range(1,line.size()):
			var a: Vector2 = line[k-1]
			var b: Vector2 = line[k]
			var left := maxi(0,floori((minf(a.x,b.x)-WEST-border)/STEP))
			var right := mini(COLS-1,ceili((maxf(a.x,b.x)-WEST+border)/STEP))
			var top := maxi(0,floori((minf(a.y,b.y)-NORTH-border)/STEP))
			var bottom := mini(ROWS-1,ceili((maxf(a.y,b.y)-NORTH+border)/STEP))
			for j in range(top,bottom+1):
				for i in range(left,right+1):
					var p := Vector2(i*STEP+WEST,j*STEP+NORTH)
					var q := Geometry2D.get_closest_point_to_segment(p,a,b)
					var n := j*COLS+i
					edges[n] = minf(edges[n],p.distance_to(q)-width)
	return edges

static func _basin(u: float, v: float, level: float, land: float) -> float:
	var d := sqrt(u*u+v*v)
	# Dry, level lip; the little depression sits under the water, not on it.
	var bowl := level-.07*(1.0-smoothstep(.22,.91,d))
	return lerpf(bowl,land,smoothstep(1.32,2.1,d))

static func _cut(x: float, z: float) -> float:
	# Two northern benches and the meandering gulch between them. The steps
	# are rounded earth ramps, never hard vertical jumps in the walk mesh.
	var north := -z
	var high := 1.45+.65*smoothstep(-3.5,6.0,x)
	var warp := .65*sin(.52*x+.18*z) + .24*sin(.87*z-.27*x)
	var first := smoothstep(10.1,14.4,north+warp*.45)
	var second := smoothstep(12.85,19.65,north+.29*warp)
	var y := .43*first+(high-.43)*second
	y += .085*sin(x*.47+.19*z)*cos(z*.57-x*.15) + .036*sin(.83*x+.53*z)
	if north>9.0:
		# High granite flanks overlooking the lower pool and the eastern pass.
		var west := absf(x+13.4+.22*(z+14.0)+.58*sin(z*.72))
		var east := absf(x-10.55+.45*(z+13.5)-.55*sin(.71*z))
		var bluff := (1.0-smoothstep(.95,5.8,west))*1.91 + (1.0-smoothstep(.68,5.7,east))*1.73
		y += bluff*smoothstep(9.0,14.6,north+warp*.29)*(1.0-smoothstep(15.,20.2,north))
		var stream := absf(x+.39+.89*sin(.44*z+.42))
		var depth := smoothstep(16.1,22.9,north)*(1.0-smoothstep(26.,30.6,north))
		# A broad recessed toe and a narrower second incision in the floor.
		y -= depth*(1.29*(1.0-smoothstep(.48,4.82,stream))+.58*(1.0-smoothstep(.16,2.46,stream)))
		y += .42*smoothstep(26.8,30.6,north+warp)
		# A broken, low promontory at the split, not a row of spherical hills.
		var spur := absf(x-3.68+.21*(z+13.)+.46*sin(z*.93))
		y += .47*(1.-smoothstep(.21,3.8,spur))*(1.-smoothstep(.85,3.82,absf(z+12.82)))
		# Fit actual greenhouse and lookout feet, including their doorways.
		if x < -3.0:
			var delta := maxf(absf(x+9.5)-4.0,absf(z+24.25)-4.75)
			y = lerpf(1.45,y,smoothstep(0.,2.15,delta))
		elif x > 3.2:
			var delta := maxf(absf(x-9.75)-3.75,absf(z+23.25)-3.75)
			y = lerpf(2.10,y,smoothstep(0.,2.32,delta))
		if x < -3.0 and north<14.8:
			y = _basin((x+7.66)/1.65,(z+10.85)/1.27,.04,y)
	elif z > -6.9:
		# Secondary roots on the approach and gradual shelving above the
		# western fork. The two edges of the worn tread have different banks.
		var root_w := absf(x+4.49-.34*sin(z*1.03)+.18*z)
		var root_e := absf(x-4.47-.43*sin(.83*z)-.22*z)
		y += .44*(1.-smoothstep(.44,3.21,root_w))*(1.-smoothstep(.4,4.95,absf(z+.18)))
		y += .31*(1.-smoothstep(.59,3.39,root_e))*(1.-smoothstep(.32,4.58,absf(z+1.6)))
		y += .28*(1.-smoothstep(.18,2.29,absf(x+5.25+.46*sin(z))))*smoothstep(4.5,8.4,z)
		# A low smoothed causeway passes between the two rear overlooks.
		var rise := smoothstep(3.3,9.7,z+.69*warp)
		var rear_w := (1.-smoothstep(.72,7.25,absf(x+13.35+.53*(z-8.))))*1.72
		var rear_e := (1.-smoothstep(1.,6.28,absf(x-10.79-.38*(z-9.))))*1.31
		y += rise*(rear_w+rear_e)
		if x < -3.:
			# The Moonwater falls disappear through the rock, re-emerging as
			# a wet mineral seam, not a shallow transparent water rectangle.
			var ridge := absf(x+13.15+1.01*sin(.48*z+.8))
			y += 1.34*(1.-smoothstep(.63,4.42,ridge))*(1.-smoothstep(.38,4.44,absf(z+2.55)))
			var bed := absf(x+8.43+.75*sin(z*.58))
			y -= .64*(1.-smoothstep(.44,3.1,bed))*(1.-smoothstep(.88,4.87,absf(z+1.76)))
			if x < -13.6 and z < 2.4:
				y = _basin((x+19.)/2.4,(z+1.23)/1.52,.10,y)
		elif x>3.:
			# The hero tree rises on a buttressed island, not a circular cone.
			var foot := sqrt(pow((x-7.8+.41*sin(1.09*z))/3.58,2.)+pow((z-1.)/3.07,2.))
			y = lerpf(.48,y,smoothstep(.49,1.32,foot))
			y += .88*(1.-smoothstep(.72,4.4,absf(x-11.1-.24*z)))*(1.-smoothstep(.0,3.75,absf(z+3.46)))
			var delta := maxf(absf(x-18.5)-3.5,absf(z+1.75)-3.25)
			y = lerpf(.12,y,smoothstep(0.,1.93,delta))
		# Full return portal with two stone uprights. Keep the spawn clear.
		if z>7.5 and absf(x)<5.5:
			var apron := maxf(absf(x)-3.0,absf(z-11.5)-1.0)
			y = lerpf(.09,y,smoothstep(0.,1.9,apron))
			y = lerpf(.0,y,smoothstep(.8,2.0,absf(z-9.35)+absf(x)))
	# Preserve the old barrier's unbroken foot across the full width.
	y *= smoothstep(.60,2.38,absf(z+7.12))
	# Existing outer retaining wall: bottom -0.62, top 3.18. Keep the apron
	# above the old -0.23 join and the high ledges well below the top.
	return clampf(y,-.83,2.67)

static func _seat(x: float, z: float, y: float, radius: float, feather: float) -> void:
	var r := radius+feather
	for j in range(maxi(0,ceili((z-r-NORTH)/STEP)),mini(ROWS,1+floori((z+r-NORTH)/STEP))):
		for i in range(maxi(0,ceili((x-r-WEST)/STEP)),mini(COLS,1+floori((x+r-WEST)/STEP))):
			var dx := i*STEP+WEST-x
			var dz := j*STEP+NORTH-z
			var n := j*COLS+i
			_field[n] = lerpf(y,_field[n],smoothstep(radius,r,sqrt(dx*dx+dz*dz)))

static func _bake() -> void:
	_field.resize(COUNT)
	for j in ROWS:
		for i in COLS:
			_field[j*COLS+i] = _cut(WEST+i*STEP,NORTH+j*STEP)
	for p: Vector2 in SEATS:
		_seat(p.x,p.y,height(p.x,p.y),.65,.97)
	for q: Vector3 in STATIONS:
		_seat(q.x,q.z,q.y,.88,1.27)

static func _finish(quality: int) -> Material:
	if ResourceLoader.exists(FINISH):
		return load(FINISH).terrain()
	# Also usable in the isolated physics scene with no world supplement.
	var base := StandardMaterial3D.new()
	if ResourceLoader.exists(SOIL): base = load(SOIL).duplicate() as StandardMaterial3D
	base.resource_name = "Lumoria • watershed fallback"
	base.vertex_color_use_as_albedo = true
	base.roughness = .87
	if quality == 0: base.roughness_texture = null
	return base

static func build(root: Node3D, at: Callable, quality: int) -> void:
	if root.has_node("LumoriaWatershed"): return
	if _field.is_empty(): _bake()
	# The public callable used for actors/props must route through this field.
	if at.is_valid() and OS.is_debug_build():
		var landing: Vector3 = at.call(9.7,-23.2)
		if absf(landing.y-2.1)>.004: push_warning("Lumoria: at() still uses the old ground.")
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var maps := PackedVector2Array()
	var climate := PackedVector2Array()
	var faces := PackedInt32Array()
	positions.resize(COUNT)
	normals.resize(COUNT)
	colors.resize(COUNT)
	maps.resize(COUNT)
	climate.resize(COUNT)
	faces.resize(6*(COLS-1)*(ROWS-1))
	var track := _tread()
	var shade_moss := Color("19493d")
	var sun_moss := Color("87a951")
	var soft_moss := Color("3c7254")
	var loam := Color("a47444")
	var ochre := Color("e3b46b")
	var slate := Color("42635d")
	var wash := Color("225e5d")
	var lichen := Color("67a378")
	var idx := 0
	for j in ROWS:
		var z := NORTH+j*STEP
		for i in COLS:
			var k := j*COLS+i
			var x := WEST+i*STEP
			var y := _field[k]
			positions[k] = Vector3(x,y,z)
			var dx := _field[k+int(i<COLS-1)]-_field[k-int(i>0)]
			var dz := _field[k+COLS*int(j<ROWS-1)]-_field[k-COLS*int(j>0)]
			var normal := Vector3(-dx,2.*STEP,-dz).normalized()
			normals[k] = normal
			# Forest soil, outcrops and rain shadows. These broad masks are
			# resolved into granular edges by lum_surface's opaque material.
			var cloud := sin(.493*x+.18*z+.98*cos(.682*z))*cos(.58*z-.14*x+.73*sin(.68*x))
			var grain := cos(2.31*x-1.68*z+.7*cloud)*sin(2.75*z+.55*x)
			var sun := clampf(.49+.38*cloud+.22*sin(1.19*x+.74*z+.36*cos(z))*sin(.59*x-1.05*z)+.15*grain,0.,1.)
			var groove := absf(x+8.43+.75*sin(z*.58)) + maxf(0.,z-1.6)+maxf(0.,-z-11.6)
			var chasm := absf(x+.39+.89*sin(.44*z+.42)) + maxf(0.,z+18.75)+maxf(0.,-z-26.7)
			var rim := Vector2((x+19.)/2.4,(z+1.23)/1.52).length()
			var wet := 1.-smoothstep(.36,2.38,minf(groove,minf(chasm,1.2*rim))+.16*grain)
			var rock := smoothstep(.035,.16,1.-normal.y+.017*grain)
			var width := track[k]+.128*grain+.116*sin(.74*x-1.61*z)+.15*cloud
			var tread := 1.-smoothstep(-.48,.29,width)
			var moss := shade_moss.lerp(sun_moss,sun*.89).lerp(soft_moss,.24+.19*cloud)
			moss = moss.lerp(slate.lerp(lichen,.31*sun),rock*.92)
			moss = moss.lerp(wash,wet*.87)
			# Narrow mineral glints follow damp stone rather than appearing as
			# random luminous dots across the whole map.
			var seam := wet*smoothstep(.38,.83,grain+cloud*.39)
			moss = moss.lerp(Color(.245,.65,.62),.44*seam)
			var c := moss.lerp(loam.lerp(ochre,.24+.71*sun),tread*.94)
			c *= .84+sun*.24+grain*.057+minf(.06,y*.032)
			c.a = 1.
			colors[k] = c
			maps[k] = Vector2(tread,wet)
			climate[k] = Vector2(rock,sun)
			if i==COLS-1 or j==ROWS-1: continue
			faces[idx] = k
			faces[idx+1] = k+1
			faces[idx+2] = k+COLS
			faces[idx+3] = k+1
			faces[idx+4] = k+COLS+1
			faces[idx+5] = k+COLS
			idx += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = maps
	arrays[Mesh.ARRAY_TEX_UV2] = climate
	arrays[Mesh.ARRAY_INDEX] = faces
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var land := MeshInstance3D.new()
	land.name = "LumoriaWatershed"
	land.mesh = surface
	land.material_override = _finish(quality)
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(land)
	var soil := StaticBody3D.new()
	soil.name = "WatershedFloor"
	land.add_child(soil)
	var collider := CollisionShape3D.new()
	# Both GodotPhysics and Jolt split a heightmap cell along NE -> SW.
	# Uniform, not anisotropic, collision scale; heights share its half pitch.
	# No world-size triangle BVH to rebuild or double for back-face contact.
	var solid := HeightMapShape3D.new()
	solid.map_width = COLS
	solid.map_depth = ROWS
	var heights := PackedFloat32Array()
	heights.resize(COUNT)
	for k in COUNT: heights[k] = _field[k]/STEP
	solid.map_data = heights
	collider.shape = solid
	collider.position = Vector3(WEST+(COLS-1)*STEP*.5,0.,NORTH+(ROWS-1)*STEP*.5)
	collider.scale = Vector3.ONE*STEP
	soil.add_child(collider)
