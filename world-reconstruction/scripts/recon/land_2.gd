extends RefCounted

# Кубариум • «Глубина разреза»
# Lightless scenery only. In this world the moving barrier is z=-7.12;
# the mineable seam occupies z=-9.5..-8.5. Neither owns any of these meshes.
# Keep the east siding x=11.9..16.4 at z=4 clear for the weighing operation.
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const DARK := Color("181929")
const STEEL := Color("313951")
const ENAMEL := Color("515c78")
const COPPER := Color("bb6e42")
const ROSE := Color("f6ae66")
const HONEY := Color("ffce82")
const ION := Color("a6e3ff")
const FLARE := Color("e2bcff")
const LOWER := Color("2c253e")
const SHALE := Color("453855")
const RIDGE := Color("786284")
const SIDES := [-1.0, 1.0]
const STONE := Vector2.ZERO
const ALLOY := Vector2(1,0)

var level: Node3D
var paint: Material
var quality := 0
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var tints := PackedColorArray()
var tags := PackedVector2Array()
var indices := PackedInt32Array()

static func build(root: Node3D, app, quality: int) -> void:
	if root.has_node("CutWorks"): return
	var cut = new()
	cut.quality = clampi(quality, 0, 2)
	cut.level = Node3D.new()
	cut.level.name = "CutWorks"
	root.add_child(cut.level)
	# Reuse the quarry's resident shader. No extra texture, pck or shader variant.
	var scene: Node3D = app.level if app != null and is_instance_valid(app.get("level")) else root
	var main := scene.get_node_or_null("GlobalWorldVisuals/CubariumHoist/Headframe") as MeshInstance3D
	if main and main.material_override:
		cut.paint = main.material_override
	else:
		var base := StandardMaterial3D.new()
		base.vertex_color_use_as_albedo = true
		base.vertex_color_is_srgb = true
		cut.paint = base
	cut._cut()
	cut._finish("Geode")
	cut._east()
	cut._finish("Sizer")
	cut._north()
	cut._finish("Incline")
	cut._south()
	cut._finish("PortalButtress")
	cut._atlas(scene)
	cut._scree(scene)
	cut._concourse()
	cut._finish("Concourse")

func _finish(label: String) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_TEX_UV] = tags
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := MeshInstance3D.new()
	out.name = label
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.mesh = mesh
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(out)
	verts = PackedVector3Array()
	norms = PackedVector3Array()
	tints = PackedColorArray()
	tags = PackedVector2Array()
	indices = PackedInt32Array()

func _tri(a: Vector3,b: Vector3,c: Vector3,ink: Color,tag := STONE) -> void:
	var n := (c-a).cross(b-a).normalized()
	var i := verts.size()
	verts.append(a)
	verts.append(b)
	verts.append(c)
	for k in 3:
		norms.append(n)
		tints.append(ink)
		tags.append(tag)
		indices.append(i+k)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color,tag := ALLOY) -> void:
	var n := (c-a).cross(b-a).normalized()
	var i := verts.size()
	verts.append(a)
	verts.append(b)
	verts.append(c)
	verts.append(d)
	for k in 4:
		norms.append(n)
		tints.append(ink)
		tags.append(tag)
	indices.append(i)
	indices.append(i+1)
	indices.append(i+2)
	indices.append(i)
	indices.append(i+2)
	indices.append(i+3)

func _beam(a: Vector3,b: Vector3,w: float,ink: Color,glow := 0.0,d := 0.0) -> void:
	var y := (b-a).normalized()
	var x := y.cross(X if absf(y.z) > .91 else Z).normalized()
	var z := x.cross(y)
	_brick((a+b)*.5,x*w*.5,(b-a)*.5,z*(w if d==0.0 else d)*.5,ink,glow)

func _box(p: Vector3,sz: Vector3,c: Color,glow := 0.0) -> void:
	_brick(p,X*sz.x*.5,UP*sz.y*.5,Z*sz.z*.5,c,glow)

func _brick(p: Vector3,x: Vector3,y: Vector3,z: Vector3,c: Color,glow: float) -> void:
	var a := p-x-y-z
	var b := p+x-y-z
	var d := p-x-y+z
	var e := p+x-y+z
	var h := 2.0*y
	var metal := Vector2(1.0,glow)
	_quad(a,b,b+h,a+h,c,metal)
	_quad(b,e,e+h,b+h,c.darkened(.06),metal)
	_quad(e,d,d+h,e+h,c,metal)
	_quad(d,a,a+h,d+h,c.darkened(.06),metal)
	_quad(a+h,b+h,e+h,d+h,c.lightened(.065),metal)
	_quad(d,e,b,a,c.darkened(.23),metal)

# Seams between staggered benches. The walkable edge and all its corners
# remain on the player's side; each row is cut further into the rock.
func _bank(p: Vector3,front: Vector3,span: float,profile: Array,depth: float,seed: float) -> void:
	var u := UP.cross(front)
	var prior := PackedVector3Array()
	var n := profile.size()-1
	var band := [LOWER,SHALE,RIDGE,Color("58416a"),Color("aa83ba"),Color("584664"),RIDGE,Color("6d5676")]
	for j in n+1:
		var t := float(j)/n
		var point := p+u*((t-.5)*span)
		var h: float = profile[j]
		var row := PackedVector3Array()
		var a := .37+.08*sin(j*2.7+seed)
		var b := .68+.069*cos(j*2.44+seed)
		var offsets := [0.0,.045,.17,.22,.262,.44,.49,.81,1.04]
		var rises := [-.16,a-.032,a,a+.041,b-.025,b,b+.044,1.0,.92]
		for k in offsets.size():
			var rough := sin(j*4.617+seed*3.764+k*.382)
			var bend := cos(j*14.37+seed*.918+k*.92)
			var x := 0.0 if j==0 or j==n else span/n*.164*rough
			var z: float = depth*(offsets[k]+.063+.054*bend)
			row.append(point+u*x+UP*(rises[k]*h)-front*z)
		if j>0:
			for k in band.size():
				var c: Color = band[k]
				c = c.lerp(Color("f9bb9a"),.04+.04*sin(k+seed+j))
				var glow := Vector2(0,.088) if k==4 else STONE
				_tri(prior[k],prior[k+1],row[k+1],c,glow)
				_tri(prior[k],row[k+1],row[k],c.darkened(.076+.061*cos(k*2.9+j)),glow)
		# Return end-caps avoid open silhouettes when the player walks
		# around the corner and looks parallel to this section of the pit.
		if j==0 or j==n:
			var foot := point-front*(depth*1.17)-UP*.39
			for k in band.size():
				if j==0: _tri(foot,row[k+1],row[k],SHALE)
				else: _tri(foot,row[k],row[k+1],SHALE)
		prior=row

# Quartz growth: shade the dull root, pale phantom band and oppositely
# cleaved tips separately. No alpha or transparent shell passes.
func _quartz(p: Vector3,axis: Vector3,r: float,k: int) -> void:
	var y := axis.normalized()
	var x := y.cross(X if absf(y.z)>.92 else Z).normalized()
	var z := x.cross(y)
	var hue: Color = [Color("673bc4"),Color("5551be"),Color("a955d1"),Color("7940b9"),Color("6850b0")][posmod(k,5)]
	var tip := p+axis+z*r*.22+x*r*.14
	var old_base := p
	var old_band := p
	var old_lip := p
	var n := 5 if quality==0 else 6
	for i in n+1:
		var t := (i%n)*TAU/n+k*.4216
		var v := (x*cos(t)+z*sin(t))*r
		var a := p+v*.92
		var b := p+v+axis*(.58+.081*cos(t+k))
		var c := p+v*.78+axis*(.77+.07*sin(t))
		if i>0:
			var face := hue.lerp(FLARE,.11+.19*sin(t*2.0+.33))
			_quad(old_base,a,b,old_band,face.darkened(.14),Vector2(2,.14))
			_quad(old_band,b,c,old_lip,face.lerp(ION,.17),Vector2(2,.22))
			_tri(old_lip,c,tip,face.lerp(FLARE,.44+.34*cos(t)),Vector2(2,.39))
		old_base=a
		old_band=b
		old_lip=c

# West cut: a concave basalt nodule broken open along the bedding plane.
# Its outline leans downhill. The quartz grows inward from successive
# terraces of the shell rather than standing straight up on the skyline.
func _cut() -> void:
	_bank(Vector3(-22.15,0,2.7),X,14.4,[3.4,4.6,5.1,7.5,6.9,8.0,7.1,8.2,8.5,9.2],3.64,.8)
	_bank(Vector3(-17.65,0,-8.5),X,9.0,[6.1,5.55,5.24,7.23,9.46,12.4,11.7,10.9],5.5,2.2)
	_bank(Vector3(-22.0,0,-18.95),X,12.9,[10.4,8.6,6.6,4.5,5.0,6.2,4.5,6.8,5.2],4.6,1.9)
	var front := Vector3(.69,0,.724).normalized()
	var along := UP.cross(front)
	var eye := Vector3(-19.64,7.72,-6.2)
	var limits := [1.01,.92,.75,.713,.618,.584,.48,.30,.15]
	var depth := [-1.25,-.13,.08,.08,.19,.16,-.16,-.67,-1.34]
	var names := ["53425e","775684","f8cecf","af70c6","f8d7e8","8735af","4c2b76","321b5e","232141"]
	var rays := 18 if quality==0 else 26
	var prev := PackedVector3Array()
	for i in rays+1:
		var j := i%rays
		var t := TAU*j/rays
		var rho := 1.0+.087*sin(t*3.0+.4)+.083*sin(t*4.0)+.044*cos(t*7.0)
		var d := along*(6.34*cos(t)-1.48*sin(t))+UP*(5.34*sin(t))
		var row := PackedVector3Array()
		for k in limits.size():
			var off := .18*sin(2*t+.23*k)+.104*cos(j*2.7+k*.96)
			var radius: float = rho*limits[k]+.026*sin(t*6.0+.192*k)
			row.append(eye+d*radius+front*(depth[k]+off))
		if i>0:
			for k in row.size()-1:
				var tint := Color(names[k]).darkened(.075+.077*sin(3.14*k+2.37*j))
				var tag := STONE if k<=1 else Vector2(2,.16 if k in [3,6,7] else .34)
				_tri(prev[k+1],row[k+1],row[k],tint,tag)
				_tri(prev[k+1],row[k],prev[k],tint.darkened(.075),tag)
			_tri(eye-front*1.9,row[-1],prev[-1],Color(names[-1]))
		if i<rays and (j%3!=1 or quality>=1):
			var length := 1.35+.68*cos(4.0*t+1.9)+.32*sin(j*2.9)
			var axis := (-d.normalized()+front*.46+UP*.11).normalized()
			var base := row[6]+d.normalized()*.14-front*.16
			_quartz(base,axis*length,.24+.109*cos(t*5.1),i)
			if quality==2 and j%2==1:
				_quartz(base+along*.18+front*.13,(axis+UP*.27)*length*.72,.16,i+2)
		prev=row
	# Companion cleavages where the lighter host rock has split off.
	_quartz(Vector3(-22.3,4.8,1.1),Vector3(-1.68,4.6,1.55),.83,1)
	_quartz(Vector3(-22.8,4.6,1.6),Vector3(.34,3.8,2.35),.54,2)
	_quartz(Vector3(-22.56,4.26,2.2),Vector3(.42,2.1,2.86),.51,0)
	_quartz(Vector3(-19.8,4.44,-11.5),Vector3(1.7,3.3,-1.9),.67,1)

# Panelled rotary classifiers on the high ledge inaccessible to the player.
# Tapered bands share vertices at each profile corner so the funnel and
# housing meet cleanly even in fast mode.
func _sizer(p: Vector3,s: float) -> void:
	var y := [.0,.25,1.24,1.39,3.23,3.38,3.82,3.92]
	var r := [.33,.33,1.01,1.05,1.05,1.08,.56,.56]
	var shade := [DARK,COPPER,ROSE,ENAMEL,COPPER,STEEL,HONEY]
	var n := 8 if quality==0 else 12
	for i in n:
		var t0 := i*TAU/n
		var t1 := (i+1)*TAU/n
		var v0 := Vector3(cos(t0),0,sin(t0))*s
		var v1 := Vector3(cos(t1),0,sin(t1))*s
		for j in y.size()-1:
			var u: Vector3 = p+UP*y[j]*s
			var w: Vector3 = p+UP*y[j+1]*s
			var color: Color = shade[j]
			if j==3 and i%3==0: color = STEEL
			_quad(u+v0*r[j],u+v1*r[j],w+v1*r[j+1],w+v0*r[j+1],color,Vector2(1,.32 if j==6 else .0))
		var top := p+UP*3.92*s
		_tri(top,top+v0*.56,top+v1*.56,STEEL)
		if i%2==0:
			var d := (v0+v1)*.52
			_beam(p+d+UP*1.32*s,p+d+UP*3.29*s,.078*s,ROSE)
			var face := (v0*.43+v1*.68)
			_beam(p+face+UP*2.35*s,p+face+UP*2.85*s,.09*s,HONEY,.61)
	_box(p+UP*4.12*s,Vector3(.5,.4,.48)*s,STEEL)
	_box(p+UP*4.43*s,Vector3(.17,.22,.21)*s,HONEY,.62)

func _east() -> void:
	_bank(Vector3(23.05,0,4.0),-X,11.92,[8.6,7.3,6.9,4.8,5.6,7.9,7.2,6.9,8.8],3.56,4.25)
	_bank(Vector3(20.0,0,-2.16),Z,5.72,[7.8,8.3,6.5,7.5,5.9],2.65,.6)
	_bank(Vector3(14.55,0,-7.2),Z,4.94,[5.8,5.5,6,4.6,6.04],2.85,4.9)
	_bank(Vector3(19.03,0,-16.86),-Z,12.7,[5.65,7,5.4,6.8,5.2,6.3,6.1,4.8],4.22,5.1)
	_bank(Vector3(20.13,0,-21.5),-X,8.84,[6.2,8.0,7.3,6.1,4.8,5.2,5.52],3.57,2.6)
	var origin := Vector3(17.92,5.74,-9.6)
	_box(origin,Vector3(6.23,.54,4.18),STEEL)
	_box(origin+UP*.24,Vector3(6.48,.13,4.34),COPPER)
	for s: float in SIDES:
		for t: float in SIDES:
			var a := origin+X*2.82*s+Z*1.88*t
			_box(a-UP*2.63,Vector3(.34,5.23,.34),DARK)
			_beam(a-UP*3.65,a-X*s*2.24,.22,COPPER)
			_beam(a-UP*2.81,a-Z*t*2.37,.19,STEEL)
		_box(origin+X*2.82*s+UP*2.32,Vector3(.24,4.88,.28),DARK)
		_box(origin+X*2.82*s+UP*4.57,Vector3(.38,.34,.43),ROSE)
		_box(origin+Z*2.16*s+UP*.67,Vector3(6.1,.69,.09),STEEL)
		for j in 8:
			var p := origin+Z*2.21*s+UP*.67+X*(j-3.5)*.753
			_box(p,Vector3(.51,.32,.053),HONEY,.52+.24*sin(j*2.3))
	_sizer(origin-X*1.37+UP*.24,1.36)
	_sizer(origin+X*1.35+UP*.24,1.09)
	_box(origin+UP*4.61,Vector3(6.2,.23,.33),STEEL)
	# Sloping reticulated feeder ends in the original hopper, behind its
	# moving rope. It remains at least 4.65 m above every playable surface.
	var start := origin+Vector3(-1.41,.331,1.99)
	var stop := Vector3(18.47,4.94,-1.66)
	var u := UP.cross(stop-start).normalized()
	var h := (stop-start).normalized().cross(u)
	var mid := (start+stop)*.5
	_brick(mid,u*.47,h*.13,(stop-start)*.5,DARK,0)
	for s: float in SIDES:
		var a := start+u*.48*s
		var b := stop+u*.48*s
		_beam(a,b,.136,COPPER)
		_beam(a+h*.63,b+h*.63,.097,ROSE)
		for i in 8:
			var left := a.lerp(b,float(i)/8.0)
			var right := a.lerp(b,float(i+1)/8.0)
			_beam(left+h*.63*(i%2),right+h*.63*((i+1)%2),.083,ENAMEL)
			if i%2==0: _box(left+UP*.1,Vector3(.15,.16,.17),HONEY,.68)
	if quality>0:
		for i in 9:
			var p := start.lerp(stop,(i+.29)/9.0)+h*.14
			_beam(p-u*.51,p+u*.51,.099,STEEL)
			if i%3==1: _quartz(p,h*.47+X*.12,.147,i)
	# Service bay: stack recessed fluted doors along the inside of the
	# retaining wall. The front sits beyond the x=23 world collision.
	for j in 3:
		var p := Vector3(23.039,1.3,1.1+3.06*j)
		_box(p,Vector3(.16,2.58,2.90),STEEL)
		_box(p-X*.11,Vector3(.11,1.94,2.52),DARK)
		for i in 5:
			_box(p-X*.175-UP*(i-2)*.34,Vector3(.07,.24,2.32),ENAMEL)
		for s: float in SIDES: _box(p-X*.14+Z*s*1.34,Vector3(.21,2.58,.12),COPPER)
		_box(p-X*.15+UP*1.14,Vector3(.13,.092,1.31),HONEY,.54)

# Flat, unboxed bedding plates. Only top faces are needed because the
# lip is a centimetre off the ground. Leave tie ends and rails exposed.
func _plate(p: Vector3,x: Vector3,z: Vector3,c: Color,glow := .0) -> void:
	_quad(p-x-z,p+x-z,p+x+z,p-x+z,c,Vector2(1,glow))

func _apron(a: Vector3,b: Vector3,width: float,panels: int,rim: Color) -> void:
	var axis := (b-a).normalized()
	var side := UP.cross(axis)
	var v := axis*(b.distance_to(a)/panels)
	for i in panels:
		var p := a+v*(i+.5)+UP*.012
		_plate(p,side*width*.5,v*.49,Color("3d384e") if i%2==1 else Color("443e54"))
		for s: float in SIDES:
			var lip := p+side*(width*.5-.09)*s+UP*.006
			_plate(lip,side*.084,v*.48,DARK)
			_plate(lip+UP*.005,side*.036,v*.41,rim,.15 if i%3==0 else .03)
			if quality>0 and i%2==0:
				_plate(lip-side*.16*s+UP*.002,side*.038,axis*.043,ROSE)
		if quality>0:
			_plate(p+UP*.003,side*(width*.5-.31),v*.018,LOWER)

func _north() -> void:
	_bank(Vector3(-16.87,0,-26.17),Z,9.79,[6.1,7.3,9.68,10.05,9.2,8.35,6.1],4.7,2.4)
	_bank(Vector3(.0,0,-30.12),Z,23.32,[6.1,7.2,6.4,6.6,4.7,5.9,5.8,4.9,4.5,4.7,5.4,6.6,6.15,7.2,8.06],3.54,8.13)
	_bank(Vector3(15.56,0,-26.12),Z,8.85,[7.1,8.7,9.2,6.85,7.2,6.1,5.9],4.47,.36)
	# The inclined bridge crosses from deep cut to loading gallery;
	# coincident pairs of rails and load beams meet masonry at both ends.
	var a := Vector3(-16.24,10.01,-29.68)
	var b := Vector3(12.74,7.69,-29.68)
	var l := (b-a).normalized()
	var top := Z.cross(l)
	var mid := (a+b)*.5
	_brick(mid,(b-a)*.5,top*.13,Z*.95,STEEL,0)
	_brick(mid-top*.95,(b-a)*.5,top*.09,Z*.83,DARK,0)
	for s: float in SIDES:
		_beam(a+Z*.91*s,b+Z*.91*s,.16,COPPER)
		_beam(a+top*.21+Z*.63*s,b+top*.21+Z*.63*s,.105,ENAMEL)
		_beam(a-top*.93+Z*.81*s,b-top*.93+Z*.81*s,.117,ROSE)
	for i in 23:
		var p := a.lerp(b,float(i)/23.0)
		var q := a.lerp(b,float(i+1)/23.0)
		_beam(p-top*.93*(i%2)+Z*.8,q-top*.93*((i+1)%2)+Z*.8,.116,STEEL)
		if i%2==1: _box(p+Z*.965,Vector3(.34,.15,.117),HONEY,.69)
		if i%5==1:
			var z := p+Z*.72
			for s: float in SIDES:
				var foot := z+X*.57*s-UP*(z.y+.17)
				_beam(foot,z+X*.45*s,.31,STEEL)
				if z.x>-11.5 and z.x<10.0:
					_box(foot+UP*.59,Vector3(.66,1.21,.69),DARK)
					_box(foot+UP*1.17,Vector3(.7,.19,.72),COPPER)
					_box(foot+UP*1.21+Z*.38,Vector3(.41,.085,.061),HONEY,.48)
					_beam(foot+UP*1.17,z-UP*1.12-X*.46*s,.119,ENAMEL)
				_beam(z-UP*3.1+X*.52*s,z-UP*.13+X*(1.17 if i==1 and s<0 else 2.15)*s,.229,COPPER)
			_box(z-UP*1.05,Vector3(1.81,.39,.39),STEEL)
			_box(z-UP*1.24,Vector3(1.95,.11,.44),ROSE)
	for end: Vector3 in [a,b]:
		_box(end+UP*.24,Vector3(.45,1.33,2.1),STEEL)
		_box(end+UP*.91,Vector3(.6,.11,2.24),ROSE)
		_box(end+UP*.23+Z*1.07,Vector3(.24,.56,.11),HONEY,.52)
		_beam(end+UP*.26,Vector3(end.x,.2,end.z),.52,DARK)
	for i in 3:
		var p := a.lerp(b,.40+.094*i)
		_brick(p+top*.45,l*1.14,top*.17,Z*.74,DARK,0)
		_brick(p+top*.97,l*1.12,top*.43,Z*.84,COPPER,0)
		_brick(p+top*1.44,l*1.19,top*.093,Z*.91,ROSE,.07)
		_brick(p+top*.96+Z*.86,l*.99,top*.31,Z*.045,STEEL,0)
		for s: float in SIDES:
			_box(p+top*.97+Z*.91+l*.63*s,Vector3(.1,.72,.07),ROSE)
		_brick(p+top*.96+Z*.922,l*.36,top*.085,Z*.031,HONEY,.61)
		_quartz(p+top*1.38,Vector3(.23,1.22,.13),.31,i+1)
		_quartz(p+top*1.39-X*.08,Vector3(-.72,.91,.05),.28,i+2)
		if quality>0: _quartz(p+top*1.31+X*.48,Vector3(.41,.78,.19),.23,i)
	# North transfer floor leads toward both cut and shaft, clear of the
	# gem stand at (-3.9,-25.1) and the trolley tracks along x=9.1.
	_apron(Vector3(-1.48,0,-13.21),Vector3(-1.48,0,-17.25),1.81,5,ROSE)
	_apron(Vector3(-1.65,0,-17.84),Vector3(-7.61,0,-23.07),1.76,9,FLARE)
	_apron(Vector3(-.37,0,-17.57),Vector3(7.86,0,-20.3),1.76,10,ROSE)
	_plate(Vector3(-1.45,.025,-17.58),X*1.34,Z*.79,STEEL)
	for j in 3:
		var p := Vector3(-1.41,.03,-17.11-.39*j)
		_plate(p,X*.87,Z*.043,ROSE,.15)
	# End of the lower tunnel has a ribbed shutter instead of a featureless
	# painted rectangle. The atlas supports and existing track remain visible.
	var stop := Vector3(9.1,1.23,-28.37)
	for j in 8:
		_box(stop+UP*(j-3.5)*.242,Vector3(2.49,.208,.077),ENAMEL if j%2==0 else STEEL)
	for s: float in SIDES:
		_box(stop+X*1.15*s+Z*.06,Vector3(.156,2.21,.161),DARK)
		_box(stop+X*.87*s+Z*.065,Vector3(.11,1.33,.093),COPPER)
		_box(stop+X*1.15*s+Z*.14,Vector3(.094,.42,.043),HONEY,.67)
		_beam(stop+X*.79*s+Z*.11-UP*.66,stop+Z*.11+UP*.05,.145,ROSE)
		_beam(stop+X*.79*s+Z*.11+UP*.10,stop+Z*.11+UP*.81,.145,ROSE)
		_box(Vector3(9.1+1.31*s,.20,-27.12),Vector3(.12,.17,2.16),DARK)
		_box(Vector3(9.1+1.31*s,.31,-27.12),Vector3(.07,.056,2.16),ION,.38)

func _south() -> void:
	_bank(Vector3(1.74,0,13.07),-Z,21.1,[7.2,5.6,6.8,7.6,5.1,4.4,4.83,6.8,7.4,5.9,7.3,8.2,6.82,5.5],3.45,3.8)
	_bank(Vector3(-15.53,0,10.12),-Z,12.85,[5.8,5.26,7.3,7.9,6.4,5.3,6.3,7.4],3.71,2.2)
	_bank(Vector3(15.57,0,13.12),-Z,6.89,[6.3,4.17,5.37,6.53,6.44],4.3,1.7)
	# Recess the portal in a bolted V-frame, with dark space behind the
	# moving ring and the existing return label. All feet sit at z>=12.76.
	_box(Vector3(0,1.54,13.16),Vector3(4.18,3.25,.37),DARK)
	_tri(Vector3(-2.10,3.16,12.975),Vector3(2.10,3.16,12.975),Vector3(0,4.52,12.975),DARK,ALLOY)
	var cap := Vector3(0,4.49,13.07)
	for s: float in SIDES:
		var foot := Vector3(2.08*s,0,13.04)
		var bend := foot+UP*3.1
		_beam(foot,bend,.39,STEEL)
		_beam(bend,cap,.44,STEEL)
		_beam(bend-Z*.24,cap-Z*.24,.093,ROSE,.16)
		_box(foot+UP*.4,Vector3(.75,.83,.5),ENAMEL)
		_box(foot+UP*.81,Vector3(.79,.12,.58),COPPER)
		_box(foot+UP*1.96-Z*.22,Vector3(.124,1.75,.073),FLARE,.58)
		for j in 3:
			var v := foot+UP*(.32+.18*j)-Z*.267
			_box(v,Vector3(.48,.068,.054),HONEY,.46 if j==2 else .06)
		_beam(foot+UP*.34+X*1.05*s,bend,.27,COPPER)
		_box(foot+UP*.218+X*1.05*s,Vector3(.68,.57,.45),STEEL)
		_box(foot+UP*.48+X*1.05*s,Vector3(.712,.11,.5),ROSE)
		_quartz(foot+X*2.09*s+UP*.72+Z*.34,Vector3(.74*s,3.02,0),.52,1)
		_quartz(foot+X*2.12*s+UP*.57+Z*.28,Vector3(-.59*s,2.15,-.06),.32,2)
		_quartz(foot+X*2.31*s+UP*.42+Z*.32,Vector3(1.64*s,1.72,.06),.39,4)
		# Anchoring struts under the portal lead down towards the fork.
		for j in 2:
			var x := 1.15+.09*j
			var edge := Vector3(x*s,.027,10.35)
			_plate(edge,X*.029,Z*.98,ROSE if j else DARK,.08)
	_box(cap-Z*.11,Vector3(.6,.5,.5),COPPER)
	_box(cap-Z*.39,Vector3(.34,.17,.1),FLARE,.55)
	_apron(Vector3(0,0,5.12),Vector3(0,0,10.99),2.13,7,ROSE)
	# Flush chevrons point home; no independent pickup or icon.
	for i in 2:
		var p := Vector3(0,.026,9.54+i*.51)
		for s: float in SIDES:
			var axis := Vector3(.51*s,0,-.29)
			_plate(p+axis*.5,UP.cross(axis).normalized()*.055,axis*.5,Color("bf9dd7"),.14)

# Keep the atlas labels; the existing pole projects 4 mm into the text.
# A little forward clearance also avoids depth shimmer in WebGL at distance.
func _atlas(scene: Node3D) -> void:
	var atlas := scene.get_node_or_null("WorldAtlas")
	if atlas == null: return
	for sign: Label3D in atlas.find_children("*","Label3D",true,false):
		if sign.position.distance_to(Vector3(0,1.23,.081))>.001: continue
		sign.position.z = .112
		var b := sign.get_parent() as Node3D
		var t: Transform3D = scene.global_transform.affine_inverse()*b.global_transform
		var p := t*Vector3(0,1.22,0)
		var x := t.basis.x
		var z := t.basis.z
		_brick(p+UP*.231,x*1.35,UP*.041,z*.097,COPPER,0)
		_brick(p-UP*.231,x*1.35,UP*.036,z*.097,STEEL,0)
		for s: float in SIDES:
			_brick(p+x*s*1.31,x*.051,UP*.23,z*.095,ENAMEL,0)
			_brick(p+x*s*1.308+z*.098,x*.025,UP*.115,z*.013,HONEY,.51)

# Only the non-interactive bright floor blocks at the end of Art.batch
# become scree. Block 19 ALSO supplies the mine columns: never hide the
# entire batch, and never edit the model, material or shared transform buffer.
func _scree(scene: Node3D) -> void:
	if not scene.has_node("WorldAtlas") or scene.get_child_count()==0: return
	for n in scene.get_child(0).get_children():
		if not n is MultiMeshInstance3D: continue
		var mm: MultiMesh = n.multimesh
		if not mm or not mm.mesh or mm.visible_instance_count>=0: continue
		var path := mm.mesh.resource_path.get_slice("::",0)
		if not path in ["res://assets/voxel/block 3.gltf","res://assets/voxel/block 9.gltf","res://assets/voxel/block 19.gltf","res://assets/voxel/block 26.gltf"]: continue
		var keep := mm.instance_count
		var original := mm.mesh.get_aabb()
		while keep>0:
			var bounds := mm.get_instance_transform(keep-1)*original
			if bounds.size.distance_to(Vector3(.37,.23,.37))>.002 or absf(bounds.position.y+.04)>.002: break
			keep-=1
			var p := bounds.get_center()
			if absf(p.x)<3.58 or absf(p.x)>8.82 or absf(p.z-4.0)<1.17 or absf(p.z+12.1)<1.24: continue
			if quality==0 and keep%2==1: continue
			p.y=-.018
			var u := Vector3(sin(keep*1.67),0,cos(keep*1.67))*(.16+.048*sin(keep*.94))
			var v := UP.cross(u)*.7
			var h := p+UP*(.08+.042*sin(keep*2.35))
			_tri(p-v,p-u,h,SHALE)
			_tri(p+u,p-v,h,RIDGE)
			_tri(p+v,p+u,h,Color("524357"))
			_tri(p-u,p+v,h,Color("735779"))
			_tri(p+v*.45,p+u*.48,h+UP*.002,Color("a87aab"),Vector2(2,.035))
		if keep!=mm.instance_count: mm.visible_instance_count=keep

func _concourse() -> void:
	for s: float in SIDES:
		# Distinguish the loading and extraction portals with a small
		# enamel cart / crystal emblem suspended ABOVE the 2.7 m rail gap.
		for z in [4.0,-11.0]:
			var p := Vector3(9.15*s,0,z)
			for k: float in SIDES:
				var a := p+Z*1.46*k
				_box(a+UP*1.53,Vector3(.34,3.09,.32),STEEL)
				_box(a+UP*.25,Vector3(.42,.51,.51),DARK)
				_box(a+UP*.51,Vector3(.44,.116,.53),ROSE)
				_box(a-X*s*.18+UP*1.82,Vector3(.08,1.62,.1),COPPER)
				_box(a-X*s*.22+UP*2.15,Vector3(.058,.37,.11),HONEY,.57)
				_beam(a+UP*2.81,p+UP*3.86+Z*.67*k,.203,ENAMEL)
				_box(a+UP*2.82,Vector3(.42,.24,.46),COPPER)
			_box(p+UP*3.12,Vector3(.31,.44,3.0),STEEL)
			_box(p+UP*2.874,Vector3(.37,.088,2.52),HONEY,.47)
			if z>0:
				var q := p+UP*3.54
				_box(q,Vector3(.43,1.14,1.23),DARK)
				q-=X*.25*s
				var tint := FLARE if s<0 else HONEY
				for k: float in SIDES:
					_box(q+Z*.57*k,Vector3(.078,1.19,.083),ROSE)
					if s<0:
						_beam(q+UP*.41,q+Z*.36*k,.073,tint,.64)
						_beam(q-UP*.41,q+Z*.36*k,.073,tint,.64)
						_beam(q+UP*.41*k,q+Z*.04,.055,tint,.51)
					else:
						_beam(q+UP*.28+Z*.42*k,q-UP*.14+Z*.25*k,.076,tint,.64)
						_box(q-UP*.31+Z*.23*k,Vector3(.099,.125,.126),tint,.64)
				if s>0:
					_box(q+UP*.28,Vector3(.08,.084,.945),tint,.61)
					_box(q-UP*.14,Vector3(.08,.085,.58),tint,.61)
		# Two short ventilation galleries cantilever out over each aisle.
		# They give the original levitating samples a magnetic cradle.
		for z in [-5.0,1.0,7.0]:
			var p := Vector3(9.23*s,0,z)
			_box(p+UP*2.28,Vector3(.38,4.52,.46),STEEL)
			_box(p+UP*.56,Vector3(.48,1.13,.77),DARK)
			_box(p+UP*1.13,Vector3(.48,.16,.78),COPPER)
			_box(p+UP*3.45,Vector3(.54,.56,.71),ENAMEL)
			_beam(p+UP*3.41,p+UP*3.41-X*1.88*s,.15,STEEL)
			_beam(p+UP*2.04,p+UP*3.41-X*1.69*s,.145,COPPER)
			_box(p-X*1.87*s+UP*3.48,Vector3(.58,.16,.56),DARK)
			_box(p-X*1.87*s+UP*3.58,Vector3(.43,.078,.41),FLARE,.69)
			if quality>0:
				for i in 4:
					_box(p-X*.206*s+UP*(1.46+.158*i),Vector3(.06,.069,.29),ROSE)
		# Dark reveal framing the real return face; nothing crosses
		# the opening or the interaction plane of the ore-bearing wall.
		var back := Vector3(2.51*s,4.42,-15.69)
		_box(back,Vector3(4.93,1.13,.13),STEEL)
		_box(back-UP*.51-Z*.088,Vector3(4.84,.086,.1),ROSE)
		for j in 6:
			var at := back+X*(j-2.5)*.75-Z*.085
			_box(at,Vector3(.57,.56,.071),DARK)
			_box(at-Z*.038,Vector3(.44,.37,.023),HONEY,.21+.19*cos(j*2.1))
		# Forecourt braking stripes are flush, outside the coal seam.
		_apron(Vector3(s*1.72,0,2.91),Vector3(s*1.72,0,-4.58),.37,8,ROSE)
		var p := Vector3(s*3.6,.01,-5.27)
		for i in 5: _plate(p+X*(i*.31*s),Vector3(.067,0,.0),Vector3(.17,0,.42),COPPER)
	_desks()

func _desks() -> void:
	# The original walls, prompt labels, active ring and hit targets remain
	# authoritative. These narrow trims never cross the face of the dial.
	for s: float in SIDES:
		var drive := s>0
		var base := Vector3(1.35,0,-5.22) if drive else Vector3(-1.41,0,-5.24)
		var half := Vector3(.355,.64,.34) if drive else Vector3(.415,.605,.39)
		var face := base+Z*half.z
		_box(base+UP*.092,Vector3(half.x*2.0+.11,.18,half.z*2.0+.11),STEEL)
		_box(base+UP*.18,Vector3(half.x*2.0+.12,.053,half.z*2.0+.12),COPPER)
		_box(base+UP*(half.y*2.0-.049),Vector3(half.x*2.0+.06,.081,half.z*2.0+.06),ROSE)
		for side: float in SIDES:
			_box(face+X*side*(half.x-.017)+UP*half.y,Vector3(.071,half.y*1.77,.062),ENAMEL)
			_box(base+UP*.66+X*side*half.x,Vector3(.03,.81,.39),DARK)
			if quality>0:
				for i in 5:
					_box(base+UP*(.46+.107*i)+X*side*(half.x+.025),Vector3(.038,.044,.27),COPPER)
		_box(face+UP*.367,Vector3(half.x*1.42,.235,.044),DARK)
		for i in 6:
			_box(face+UP*.361+X*(i-2.5)*.069+Z*.03,Vector3(.03,.124,.022),ROSE if i<4 else STEEL,.22)
		if drive:
			var pivot := face+UP*.88+Z*.069
			for i in 9:
				var t := .15+i*(PI-.3)/8.0
				var radial := Vector3(cos(t),sin(t),0)
				_beam(pivot+radial*.151,pivot+radial*.213,.024,ION if i==3 else HONEY,.44)
			_beam(pivot+Z*.011,pivot+Vector3(.075,.13,.011),.029,ION,.78)
			_box(pivot,Vector3(.085,.085,.044),COPPER)
		else:
			var cover := base+UP*1.312
			_box(cover,Vector3(.59,.032,.51),Color("602f35"))
			_box(cover+UP*.042,Vector3(.556,.062,.479),Color("f8ce91"))
			_box(cover+UP*.082,Vector3(.59,.023,.51),Color("82453f"))
			_box(cover+Z*.25+UP*.037,Vector3(.6,.11,.041),Color("804239"))
			_box(cover+UP*.092,Vector3(.37,.023,.23),Color("4d3144"))
			for k: float in SIDES:
				_box(cover+UP*.052+X*.209*k+Z*.249,Vector3(.041,.108,.055),ROSE)
			var clasp := face+UP*.809+Z*.024
			_box(clasp,Vector3(.532,.473,.05),STEEL)
			for i in 4:
				_box(clasp+UP*(.128-.081*i)+Z*.04,Vector3(.341 if i<3 else .18,.029,.03),HONEY,.15)
