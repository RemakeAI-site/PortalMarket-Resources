extends RefCounted

# Archive of the long night, map 5. All dimensions below are in metres.
# Closed opaque batches; no game state, online resources or per-frame updates.
const INK := Color("162c43")
const DEEP := Color("24415d")
const SLATE := Color("486881")
const PATINA := Color("286471")
const TEAL := Color("3598a5")
const GOLD := Color("e6ad64")
const BRASS := Color("a87550")
const SHADE := Color("8ba7c4")
const SNOW := Color("e7f4ff")
const BLUE := Color("91d7f0")
const ICE := Color("c2e9fa")
const AMBER := Color("ffac4e")
const LIT := Color("ffdf91")
const STEM := Color("4a383c")

# Each face gets separate corners for hard edges; interpolation in the quad
# stores low-frequency contact shading and the light gradient in each pane.
class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()

	func face(a:Vector3, b:Vector3, c:Vector3, d:Vector3, low:Color, high:Color=Color.TRANSPARENT) -> void:
		var n := (c-a).cross(b-a).normalized()
		var base := points.size()
		points.append(a)
		points.append(b)
		points.append(c)
		points.append(d)
		if high.a == 0.0: high = low
		colors.append(low)
		colors.append(high)
		colors.append(high)
		colors.append(low)
		for _i in 4: normals.append(n)
		ids.append(base)
		ids.append(base+1)
		ids.append(base+2)
		ids.append(base)
		ids.append(base+2)
		ids.append(base+3)

	func tri(a:Vector3, b:Vector3, c:Vector3, low:Color, tip:Color=Color.TRANSPARENT) -> void:
		var n := (c-a).cross(b-a).normalized()
		var base := points.size()
		points.append(a)
		points.append(b)
		points.append(c)
		colors.append(low)
		colors.append(tip if tip.a > 0 else low)
		colors.append(low)
		for i in 3:
			normals.append(n)
			ids.append(base+i)

	func finish(parent:Node3D, label:String, rough:float, metal:float, glow:=false) -> void:
		if points.is_empty(): return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = points
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_COLOR] = colors
		arr[Mesh.ARRAY_INDEX] = ids
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = rough
		m.metallic = metal
		m.metallic_specular = 0.26
		if glow: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = mesh
		part.material_override = m
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(part)

var frame := Batch.new()
var winter := Batch.new()
var lights := Batch.new()
var woods := Batch.new()
var detail := true
var xf := Transform3D.IDENTITY

static func decorate(parent:Node3D, quality:int) -> void:
	if not is_instance_valid(parent) or parent.has_node("GlacierArchive"): return
	var build = new()
	build._make(parent, quality)

func _make(parent:Node3D, quality:int) -> void:
	detail = quality > 0
	_bank()
	_gate()
	_cabin()
	_gallery()
	_margins()
	var root := Node3D.new()
	root.name = "GlacierArchive"
	frame.finish(root,"CopperChapters",0.57,0.22)
	winter.finish(root,"WindPackedSnow",0.83,0.0)
	lights.finish(root,"ReadingRoomGlass",0.35,0.0,true)
	woods.finish(root,"FirLine",0.93,0.0)
	parent.add_child(root)

# Local frames align the ornament with angled walls, never with camera axes.
func _local(p:Vector3, yaw:=0.0) -> void:
	xf = Transform3D(Basis(Vector3.UP,yaw),p)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,top:Color=Color.TRANSPARENT) -> void:
	frame.face(xf*a,xf*b,xf*c,xf*d,col,top)

func _glass(a:Vector3,b:Vector3,c:Vector3,d:Vector3,low:Color,high:Color) -> void:
	lights.face(xf*a,xf*b,xf*c,xf*d,low,high)

func _rect(c:Vector3, w:float, h:float, low:Color, high:Color=Color.TRANSPARENT, emit:=false) -> void:
	var r := Vector3.RIGHT*w*0.5
	var u := Vector3.UP*h*0.5
	if emit:
		_glass(c-r-u,c-r+u,c+r+u,c+r-u,low,high)
	else:
		_quad(c-r-u,c-r+u,c+r+u,c+r-u,low,high)

func _prism(c:Vector3, x:Vector3, y:Vector3, z:Vector3, ink:Color) -> void:
	var a := c-x-y
	var b := c-x+y
	var e := c+x+y
	var d := c+x-y
	var dark := ink.darkened(0.18)
	_quad(a+z,b+z,e+z,d+z,dark,ink)
	_quad(d-z,e-z,b-z,a-z,dark,ink)
	_quad(b+z,b-z,e-z,e+z,ink)
	_quad(d+z,d-z,a-z,a+z,dark)
	_quad(a-z,b-z,b+z,a+z,dark,ink)
	_quad(d+z,e+z,e-z,d-z,dark,ink)

func _box(p:Vector3,size:Vector3,col:Color) -> void:
	_prism(p,Vector3.RIGHT*size.x*0.5,Vector3.UP*size.y*0.5,Vector3.BACK*size.z*0.5,col)

func _rail(a:Vector3, b:Vector3, width:float, depth:float, ink:Color) -> void:
	var dir := (b-a).normalized()
	var y := (Vector3.BACK if absf(dir.z)<0.98 else Vector3.RIGHT).cross(dir).normalized()
	_prism((a+b)*0.5,(b-a)*0.5,y*width*0.5,dir.cross(y)*depth*0.5,ink)

# Fold the edge of a bank under the ground. The crest is displaced leeward;
# two profiles plus a crest row give a softer drift than stacked half-spheres.
func _banked(p:Vector3, rx:float, rz:float, height:float, phase:float, base:Color=Color("657995"), cap:Color=Color("adbccc")) -> void:
	var count := 12 if detail else 8
	var mid := p + Vector3(rx*0.19,height,-rz*0.13)
	var prev := PackedVector3Array()
	var shades := [base,base.lerp(cap,0.72),cap]
	var scales := [1.0,0.69,0.35]
	var heights := [-0.035,height*0.52,height*0.89]
	for j in (3 if detail else 2):
		var next := PackedVector3Array()
		for i in count:
			var a := TAU*float(i)/count
			var wave := 0.086*cos(3*a+phase*1.7)+0.072*sin(5*a-phase)
			var k:float = scales[j]*(1.0+wave)
			var c := mid.lerp(p,scales[j])
			next.append(xf*Vector3(c.x+rx*cos(a)*k,p.y+heights[j]+height*wave*0.22,c.z+rz*sin(a)*k))
		if j>0:
			for i in count:
				var k := (i+1)%count
				winter.face(prev[i],next[i],next[k],prev[k],shades[j-1],shades[j])
		prev = next
	for i in count:
		winter.tri(prev[i],xf*mid,prev[(i+1)%count],cap if detail else shades[1],cap)

# Broken ice rims follow the slope of each existing cornice. The root is
# tucked into the cornice, not suspended below it. Tips taper unevenly.
func _lip(a:Vector3,b:Vector3,overhang:Vector3,units:int,deep:float,seed:float) -> void:
	var n := units if detail else maxi(3,roundi(units*0.57))
	var last_left := Vector3.ZERO
	var last_right := Vector3.ZERO
	var last_top := Vector3.ZERO
	for i in n+1:
		var u := float(i)/n
		var s := seed + i*2.347
		var at := a.lerp(b,u)
		var ridge := at + overhang*(0.69+0.12*sin(s)) + Vector3.UP*deep*(0.87+0.22*sin(s*1.4))
		var lip := at + overhang*(1.0+0.07*cos(s*0.44)) - Vector3.UP*deep*(0.27+0.19*cos(s))
		if i>0:
			winter.face(xf*last_left,xf*last_top,xf*ridge,xf*at,ICE,SNOW)
			winter.face(xf*last_right,xf*last_top,xf*ridge,xf*lip,SHADE,SNOW)
			if (i+roundi(seed))%4 != 0:
				var point := lip.lerp(last_right,0.44)
				var h := deep*(0.86+1.93*pow(absf(sin(s*1.32)),3.0))
				var r := minf(0.043,0.036*h/deep)
				var side := (b-a).normalized()*r
				var tip := point + Vector3(0.012*sin(s),-h,0.014*cos(s))
				point += Vector3.UP*deep*0.3-overhang.normalized()*0.02
				var tip_r := point+overhang.normalized()*r
				var tip_l := point-overhang.normalized()*r
				winter.tri(xf*(point-side),xf*tip,xf*tip_r,BLUE,SNOW)
				winter.tri(xf*tip_r,xf*tip,xf*(point+side),ICE,BLUE)
				if detail:
					winter.tri(xf*(point+side),xf*tip,xf*tip_l,SHADE,ICE)
					winter.tri(xf*tip_l,xf*tip,xf*(point-side),BLUE,ICE)
		last_left = at
		last_right = lip
		last_top = ridge

# Bands of the lantern above the archive, facing outwards in a 12-fold rhythm.
func _lathe(c:Vector3,h0:float,h1:float,r0:float,r1:float,low:Color,high:Color,glass:=false) -> void:
	for i in 12:
		var a := (i-0.5)*TAU/12.0
		var b := (i+0.5)*TAU/12.0
		var v := Vector3(sin(a),0,cos(a)*0.72)
		var w := Vector3(sin(b),0,cos(b)*0.72)
		var p := c+Vector3.UP*h0
		var q := c+Vector3.UP*h1
		if glass:
			_glass(p+v*r0,q+v*r1,q+w*r1,p+w*r0,low,high)
		else:
			_quad(p+v*r0,q+v*r1,q+w*r1,p+w*r0,low,high)

func _bank() -> void:
	_local(Vector3(0,0,-17.35))
	# Closed soffit and the recessed, keyed entrance below the existing lettering.
	_box(Vector3(0,4.29,-0.83),Vector3(4.87,0.93,1.88),DEEP)
	_box(Vector3(0,3.89,-0.88),Vector3(4.72,0.115,1.91),BRASS)
	_box(Vector3(0,4.45,0.19),Vector3(4.61,0.12,0.38),PATINA)
	_box(Vector3(0,4.52,0.38),Vector3(4.73,0.061,0.13),GOLD)
	for side in [-1.0,1.0]:
		var x:float = side*1.76
		_box(Vector3(x,1.2,-1.23),Vector3(0.21,2.4,0.19),PATINA)
		_box(Vector3(x,1.2,-1.124),Vector3(0.064,2.4,0.078),GOLD)
		var prev := Vector3(x,2.38,-1.15)
		for j in 5:
			var a := PI/10.0*(j+1)
			var to := Vector3(x*cos(a),2.38+1.3*sin(a),-1.15)
			_rail(prev,to,0.119,0.115,GOLD)
			prev = to
		_box(Vector3(side*2.18,4.16,0.235),Vector3(0.76,0.65,0.15),DEEP)
		_rail(Vector3(side*1.8,4.45,0.37),Vector3(side*2.26,3.94,0.37),0.11,0.11,GOLD)
		_banked(Vector3(side*2.43,-0.01,0.29),0.96,0.98,0.34,side)
		_banked(Vector3(side*7.64,-0.01,0.16),1.69,1.41,0.52,side*0.43)
		_banked(Vector3(side*5.19,0.0,1.22),1.67,0.51,0.29,side*7.17)
		# The sectors are indexed rows of cryogenic memory cells, warm slits
		# between the existing blue shutters rather than a second solid wall.
		var cx:float = side*5.25
		_box(Vector3(cx,3.47,0.52),Vector3(4.02,0.13,0.31),DEEP)
		_box(Vector3(cx,3.38,0.656),Vector3(3.84,0.046,0.076),GOLD)
		_box(Vector3(cx,0.62,0.58),Vector3(3.83,0.092,0.32),PATINA)
		for i in 4:
			var xcell:float = side*5.24-0.24+(i-1.5)*0.71
			_rect(Vector3(xcell,2.01,0.535),0.259,2.59,INK,SLATE)
			for j in 5:
				var p := Vector3(xcell,1.03+j*0.465,0.551)
				var warm:bool = (i+j*2+roundi(side))%3!=0
				_rect(p,0.178,0.331,AMBER if warm else PATINA,LIT if warm else ICE,true)
				if detail: _rect(p+Vector3(0,-0.092,0.004),0.179,0.031,INK)
		# Snow on the front ridge and the top of the original stepped vault.
		for slope in [-1.0,1.0]:
			_lip(Vector3(cx,4.83,0.073),Vector3(cx+slope*2.59,3.98,0.073),Vector3(0,0,0.23),9,0.119,cx+slope)
			_rail(Vector3(cx,4.53,0.28),Vector3(cx+slope*2.27,3.84,0.28),0.065,0.092,BRASS)
		_lip(Vector3(cx-1.98,3.53,0.575),Vector3(cx+1.98,3.53,0.575),Vector3(0,0,0.16),12,0.072,2.4+cx)
	_lip(Vector3(-3.56,5.308,0.41),Vector3(3.56,5.308,0.41),Vector3(0,0,0.21),28,0.113,3.6)
	# Clerestory, snow-patched copper dome and protective open finial.
	var c := Vector3(0,0,-1.36)
	_lathe(c,4.14,4.56,0.015,2.19,INK,DEEP)
	_lathe(c,4.56,5.27,2.19,2.35,INK,DEEP)
	_lathe(c,5.27,5.47,2.42,2.17,BRASS,GOLD)
	_lathe(c,5.47,5.86,2.12,2.12,Color("d16e39"),LIT,true)
	_lathe(c,5.86,6.53,2.12,2.12,LIT,Color("eb9949"),true)
	_lathe(c,6.50,6.61,2.17,2.41,BRASS,GOLD)
	_lathe(c,6.61,6.79,2.45,2.49,INK,PATINA)
	_lathe(c,6.79,7.27,2.49,2.10,PATINA,TEAL)
	_lathe(c,7.27,7.71,2.10,1.42,DEEP,PATINA)
	_lathe(c,7.71,8.05,1.42,0.51,ICE,SNOW)
	_lathe(c,8.05,8.18,0.54,0.49,BRASS,GOLD)
	_lathe(c,8.18,8.49,0.45,0.28,PATINA,TEAL)
	_lathe(c,8.49,8.59,0.31,0.16,BRASS,GOLD)
	_lathe(c,8.59,8.91,0.14,0.023,ICE,SNOW,true)
	_lathe(c,5.82,5.88,2.132,2.132,BRASS,BRASS)
	for i in 12:
		var theta := (i-0.5)*TAU/12
		var r := Vector3(sin(theta),0,0.72*cos(theta))
		var v := Vector3(sin(theta+PI/6),0,0.72*cos(theta+PI/6))
		var u := c+r*2.16
		_box(u+Vector3.UP*5.99,Vector3(0.165,1.19,0.18),DEEP)
		var e := c+r*2.51+Vector3.UP*6.79
		var t := c+r*2.13+Vector3.UP*7.28
		var d := c+r*1.43+Vector3.UP*7.74
		_rail(e,t,0.082,0.086,GOLD)
		_rail(t,d,0.082,0.086,GOLD)
		if detail:
			_rail(d,c+r*0.49+Vector3.UP*8.07,0.062,0.068,BRASS)
			var mid := c+(r+v)*1.074+Vector3.UP*6.45
			_rail(mid,c+r*2.16+Vector3.UP*6.12,0.051,0.053,BRASS)
			_rail(mid,c+v*2.16+Vector3.UP*6.12,0.051,0.053,BRASS)
		var rim := c+v*2.51+Vector3.UP*6.79
		var mid_peak := (e+rim)*0.5+Vector3.UP*(0.092+0.078*cos(i*13.0))-(r+v)*0.025
		winter.tri(xf*e,xf*mid_peak,xf*rim,BLUE,SNOW)
	# The rear receives an engraved rose, giving the vault a readable back.
	_local(Vector3(0,0,-19.075),PI)
	var center := Vector3(0,2.16,0.065)
	for i in 12:
		var dir := Vector3(sin(i*TAU/12),cos(i*TAU/12),0)
		var nxt := Vector3(sin((i+1)*TAU/12),cos((i+1)*TAU/12),0)
		_rail(center+dir*1.39,center+nxt*1.39,0.095,0.093,GOLD)
		lights.tri(xf*(center+dir*0.38),xf*(center+dir*(1.16 if i%2==0 else 0.84)),xf*(center+nxt*0.39),PATINA,ICE)
		_rail(center+dir*0.39,center+nxt*0.39,0.055,0.057,BRASS)
	_rect(center,0.31,0.31,AMBER,LIT,true)
	for side in [-1.0,1.0]:
		_box(Vector3(1.81*side,2.0,0.082),Vector3(0.12,3.82,0.13),PATINA)
		_box(Vector3(1.81*side,2.0,0.159),Vector3(0.032,3.63,0.047),BRASS)
		for j in 3:
			var x:float=5.24*side+(j-1)*1.09
			_box(Vector3(x,1.96,0.124),Vector3(0.90,2.56,0.69),INK)
			_rect(Vector3(x,1.96,0.483),0.71,2.22,DEEP,PATINA)
			for k in 5:
				var y:=1.0+k*0.47
				_rect(Vector3(x,y,0.493),0.56,0.33,BRASS if k%3==0 else PATINA,LIT if k%3==0 else BLUE,true)
				_rect(Vector3(x,y,0.505),0.033,0.35,INK)
		_lip(Vector3(side*5.24-1.62,3.26,0.261),Vector3(side*5.24+1.62,3.26,0.261),Vector3(0,0,0.27),11,0.105,side+0.8)
		_banked(Vector3(5.3*side,-0.01,0.08),2.42,1.06,0.42,side)
	_box(Vector3(0,3.80,0.065),Vector3(4.19,0.12,0.24),BRASS)
	_lip(Vector3(-2.09,3.85,0.013),Vector3(2.09,3.85,0.013),Vector3(0,0,0.21),15,0.116,2.4)

func _gate() -> void:
	_local(Vector3(0,0,-1.62))
	_lip(Vector3(-2.13,5.60,0.42),Vector3(2.13,5.60,0.42),Vector3(0,0,0.30),20,0.12,0.6)
	_lip(Vector3(-2.07,5.60,-0.27),Vector3(2.07,5.60,-0.27),Vector3(0,0,-0.26),16,0.105,0.2)
	for side in [-1.0,1.0]:
		var x:float=side*3.52
		_lip(Vector3(side*2.00,5.58,0.505),Vector3(side*3.66,3.83,0.505),Vector3(0,0,0.16),9,0.09,side*0.68)
		_lip(Vector3(x-0.553,3.87,0.514),Vector3(x+0.553,3.87,0.514),Vector3(0,0,0.204),7,0.107,side*0.87)
		_lip(Vector3(x-0.539,3.42,0.514),Vector3(x+0.539,3.42,0.514),Vector3(0,0,0.177),5,0.085,side*1.6)
		_box(Vector3(x,0.62,0.063),Vector3(1.05,0.078,1.076),BRASS)
		_box(Vector3(x,3.69,0.063),Vector3(0.963,0.084,1.032),GOLD)
		for edge in [-1.0,1.0]:
			_rect(Vector3(x+edge*0.244,1.993,0.582),0.032,2.52,BRASS,GOLD)
			_box(Vector3(x+edge*0.43,2.02,-0.37),Vector3(0.109,2.94,0.112),SLATE)
			_box(Vector3(x+edge*0.43,1.98,0.07),Vector3(0.087,2.53,0.145),PATINA)
		# Chamfered copper inset below the original steel header.
		for z in [-0.413,0.602]:
			_rail(Vector3(side*3.116,3.59,z),Vector3(side*1.76,5.037,z),0.123,0.072,BRASS)
			_rail(Vector3(side*1.76,5.037,z),Vector3(0,5.037,z),0.126,0.071,BRASS)
		_box(Vector3(side*3.075,3.42,0.09),Vector3(0.26,0.347,1.04),DEEP)
		_rail(Vector3(side*3.06,3.09,0.19),Vector3(side*2.31,4.466,0.19),0.131,0.24,DEEP)
		_rail(Vector3(side*3.06,3.09,0.322),Vector3(side*2.31,4.466,0.322),0.058,0.036,GOLD)
		for j in 3:
			var u:float=2.97-0.18*j
			var h:float = 3.09+(3.06-u)*1.835
			_rail(Vector3(side*u,h,0.185),Vector3(side*u,3.59+(3.116-u)*1.07,0.185),0.057,0.16,BRASS)
		# Snow gathers on the leeward side and leaves the wayfinding rails free.
		_banked(Vector3(x+side*0.29,0,0.38),1.51,0.94,0.44,side*1.93)
		_banked(Vector3(side*4.85,0,-0.96),1.91,1.14,0.51,side*0.74)
		_banked(Vector3(side*4.42,0,1.04),1.12,0.75,0.28,side+2.87)
		_banked(Vector3(side*2.84,0,1.94),0.69,0.43,0.187,side*1.2)
		for axis in [-1.0,1.0]:
			_box(Vector3(side*2.74+axis*0.162,1.25,1.91),Vector3(0.042,0.33,0.067),BRASS)
		_box(Vector3(side*2.74,1.43,1.91),Vector3(0.38,0.094,0.331),GOLD)
		_box(Vector3(side*2.74,1.47,1.91),Vector3(0.41,0.055,0.355),ICE)
		_box(Vector3(side*2.74,0.526,1.91),Vector3(0.385,0.064,0.392),BRASS)

func _cabin() -> void:
	var camp := Transform3D(Basis(Vector3.UP,-0.19), Vector3(8.7,0,2.13))
	var hut := camp*Transform3D(Basis.IDENTITY, Vector3(0,0,-1.62))
	xf = hut
	# Limewashed gable, timber bargeboards, snow curling over the front eave.
	frame.tri(xf*Vector3(-1.78,2.29,1.53),xf*Vector3(0,2.84,1.53),xf*Vector3(1.78,2.29,1.53),STEM,BRASS)
	for side in [-1.0,1.0]:
		_lip(Vector3(0,3.126,1.64),Vector3(side*2.073,2.444,1.64),Vector3(0,0,0.323),11,0.129,side+0.9)
		_lip(Vector3(side*1.963,2.472,-1.79),Vector3(side*1.963,2.472,1.79),Vector3(side*0.227,0,0),14,0.134,side*0.74)
		_rail(Vector3(0,2.882,1.909),Vector3(side*2.031,2.22,1.909),0.105,0.096,STEM)
		_rail(Vector3(0,2.913,1.962),Vector3(side*2.031,2.251,1.962),0.037,0.035,GOLD)
		_rail(Vector3(side*1.72,1.89,1.564),Vector3(side*1.39,2.368,1.564),0.11,0.128,STEM)
		# Framed warm windows. Lower panes are shaded by spruce sprigs, not decals.
		var x:float = side*1.17
		_box(Vector3(x,0.947,1.593),Vector3(0.94,0.139,0.228),STEM)
		_box(Vector3(x,2.068,1.546),Vector3(0.904,0.084,0.184),STEM)
		_box(Vector3(x,1.842,1.571),Vector3(0.665,0.037,0.052),STEM)
		_lip(Vector3(x-0.44,1.03,1.585),Vector3(x+0.44,1.03,1.585),Vector3(0,0,0.13),6,0.063,side*2.6)
		for edge in [-1.0,1.0]:
			_box(Vector3(x+edge*0.345,1.515,1.539),Vector3(0.076,1.066,0.097),STEM)
		if detail:
			for j in 7:
				var p := Vector3(x+(j-3)*0.109,1.028,1.684)
				var h := 0.094+0.064*sin(j*1.4)
				frame.tri(xf*(p-Vector3.RIGHT*0.085),xf*(p+Vector3(0.066*sin(j),h,0.01)),xf*(p+Vector3.RIGHT*0.102),INK,PATINA)
			for j in 4:
				_rect(Vector3(x-0.235+j*0.153,1.058,1.69),0.041,0.04,AMBER,LIT,true)
		# The threshold, unlike the path, is warm larch rather than blue stone.
		_box(Vector3(side*1.32,0.288,1.762),Vector3(1.34,0.111,0.086),BRASS)
		_banked(Vector3(1.65*side,0,1.87),0.94,0.76,0.362,side+2.03)
		_banked(Vector3(1.97*side,0,-0.38),0.77,1.82,0.352,side*3.13)
		_banked(Vector3(1.61*side,0,-1.72),1.02,0.69,0.431,side*1.42)
	_box(Vector3(0,0.191,2.249),Vector3(1.313,0.28,0.045),STEM)
	for j in 3:
		_box(Vector3(0,0.332,2.172-j*0.173),Vector3(1.33,0.056,0.156),BRASS if j%2==0 else Color("805845"))
	_box(Vector3(0,0.083,2.384),Vector3(1.504,0.159,0.33),STEM)
	_box(Vector3(0,0.166,2.407),Vector3(1.56,0.043,0.334),BRASS)
	_banked(Vector3(0.86,0,2.305),0.49,0.51,0.191,0.32)
	_banked(Vector3(-0.88,0,2.226),0.49,0.35,0.171,0.81)
	# Paneled door, strap hinges and a small evergreen hoop with brass tie.
	_rect(Vector3(0,1.046,1.571),0.829,1.304,INK,DEEP)
	for i in 6:
		_rect(Vector3(-0.33+0.132*i,1.052,1.58),0.122,1.19,DEEP,PATINA if i%2==0 else Color("285565"))
	_box(Vector3(0,0.581,1.59),Vector3(0.843,0.088,0.06),STEM)
	for y in [0.738,1.454]:
		_box(Vector3(-0.332,y,1.597),Vector3(0.259,0.071,0.039),BRASS)
		_rect(Vector3(-0.259,y,1.622),0.025,0.025,GOLD)
	_box(Vector3(0.338,1.085,1.619),Vector3(0.104,0.186,0.047),BRASS)
	_box(Vector3(0.284,1.107,1.659),Vector3(0.176,0.046,0.06),GOLD)
	var hook := Vector3(0,1.31,1.638)
	for j in 12:
		var theta := TAU*j/12.0
		var axis := Vector3(sin(theta),cos(theta),0)
		var perp := Vector3(cos(theta),-sin(theta),0)
		var c := hook+axis*0.202
		frame.face(xf*(c-axis*0.073-perp*0.107),xf*(c+axis*0.047-perp*0.076),xf*(c+axis*0.072+perp*0.116),xf*(c-axis*0.041+perp*0.073),Color("133d35"),Color("558964"))
		if j%2==0: _rect(c+Vector3.BACK*0.012,0.044,0.041,AMBER,LIT,true)
	for j in [-1.0,1.0]:
		_rail(hook+Vector3(0,-0.18,0.031),hook+Vector3(0.073*j,-0.33,0.03),0.058,0.034,Color("be4431"))
	_box(Vector3(0,1.838,1.613),Vector3(0.035,0.221,0.043),STEM)
	# Chimney collar and masonry cap.
	_box(Vector3(1.22,3.35,-0.88),Vector3(0.446,0.084,0.507),BRASS)
	_banked(Vector3(1.22,3.80,-0.88),0.293,0.313,0.116,1.64)
	# Narrow apertures bring warm light to the blank flank on approach.
	for side in [-1.0,1.0]:
		xf = hut * Transform3D(Basis(Vector3.UP,PI*0.5*side),Vector3(1.757*side,0,-0.07))
		_box(Vector3(0,1.46,0),Vector3(1.29,1.087,0.159),STEM)
		for j in 3:
			_rect(Vector3(-0.371+j*0.371,1.46,0.086),0.312,0.838,Color("c07542"),LIT,true)
		_box(Vector3(0,1.62,0.105),Vector3(1.205,0.066,0.049),STEM)
		_box(Vector3(0,0.931,0.106),Vector3(1.422,0.106,0.218),BRASS)
		_lip(Vector3(-0.684,0.995,0.091),Vector3(0.684,0.995,0.091),Vector3(0,0,0.148),7,0.084,side)
		if detail:
			_box(Vector3(0,2.034,0.091),Vector3(1.425,0.08,0.218),GOLD)
			_box(Vector3(0,0.505,0.008),Vector3(2.893,0.106,0.073),STEM)

func _gallery() -> void:
	_local(Vector3(-16.8,0,-0.3))
	# Restore the rhythm of the steel lattice above the cryopods. The apex
	# remains a slit to the sky; glazing is a solid low-cost reflected gradient.
	for side in [-1.0,1.0]:
		var x:float=side*2.675
		for j in 3:
			var z:float=-3.93+2.2567*j
			var lower := Vector3(x,3.892,z)
			var upper := Vector3(side*0.326,5.368,z)
			var offset := Vector3.BACK*2.2567
			_quad(lower,upper,upper+offset,lower+offset,DEEP,Color("5799af") if j%2==0 else Color("4a829d"))
			if detail:
				var p := lower.lerp(upper,0.22)+Vector3.DOWN*0.041
				var q := lower.lerp(upper,0.83)+Vector3.DOWN*0.041
				_rail(p+Vector3.BACK*0.093,q+Vector3.BACK*2.163,0.035,0.057,TEAL)
		for j in 4:
			var z:float = -3.93+2.2567*j
			_rail(Vector3(x,3.813,z),Vector3(side*0.28,5.312,z),0.103,0.113,BRASS)
		_box(Vector3(x,3.731,-0.54),Vector3(0.191,0.089,7.138),BRASS)
		_lip(Vector3(x,3.96,-4.145),Vector3(x,3.96,3.03),Vector3(side*0.221,0,0),24,0.165,side*0.6)
		_lip(Vector3(0,5.637,2.883),Vector3(side*2.834,3.856,2.883),Vector3(0,0,0.158),10,0.111,side*0.31)
		_banked(Vector3(side*2.66,0,2.81),0.89,0.691,0.282,side*0.73)
		_banked(Vector3(side*2.68,0,-3.9),0.92,0.997,0.426,side*0.39)
	if detail:
		for j in 4:
			var h:float = 2.78+(j%2)*0.34
			var p := Vector3(-2.10,h*1.048,-3.3+j*1.83)
			_banked(p,0.382,0.413,0.091,j*0.39)
		_lip(Vector3(0.485,1.363,3.27),Vector3(3.337,1.363,3.27),Vector3(0,0,0.137),14,0.031,1.61)
	# A copper register linking the pre-existing ribs, without closing the lens.
	_local(Vector3(-12.4,0,-23.3))
	for j in 6:
		var theta := TAU*j/6.0
		var r := Vector3(cos(theta),0,sin(theta))
		var t := Vector3(cos(theta+PI/3),0,sin(theta+PI/3))
		var p := r*2.148+Vector3.UP*4.32
		var q := t*2.148+Vector3.UP*4.32
		_rail(p,q,0.122,0.155,BRASS)
		_rail(p+Vector3.UP*0.092,q+Vector3.UP*0.092,0.084,0.147,ICE)
		_rail(p,Vector3.UP*4.99,0.095,0.103,GOLD)
		if detail:
			_banked(r*3.59,0.889,0.704,0.282,theta)
			for k in 3:
				var slot := p.lerp(q,(k+1)*0.25)
				_box(slot, Vector3(0.086,0.279 if k==1 else 0.175,0.085),SLATE)

# Alternating branch tips break the triangular silhouettes of the far trees.
# Trunks are rooted on the slope, outside the playable contour.
func _fir(p:Vector3,h:float,phase:float) -> void:
	var steps := 10 if detail and h > 4.0 else 8
	var layers := 5 if detail and h > 4.3 else 4
	var wd := minf(1.295, h*(0.232 + 0.024*cos(phase*1.8)))
	var tree_tone := Color("244656").lerp(Color("214e4f"),0.5+0.5*sin(phase))
	for j in layers:
		var t := float(j)/(layers-1)
		var r := wd*(1.0-t*0.68)
		var y := (0.117+t*0.577)*h
		var center := p+Vector3(0.135*sin(phase)*t,y,0.166*cos(phase)*t)
		var peak := center+Vector3.UP*h*(0.364-t*0.058)
		var lower := PackedVector3Array()
		var upper := PackedVector3Array()
		var under := center+Vector3.UP*h*0.068
		for i in steps:
			var a := i*TAU/steps + j*0.76 + phase
			var k := 0.764 + 0.104*cos(phase+2.8*i) + 0.24*(i%2)
			var dir := Vector3(r*sin(a)*k,h*(0.033*(1-i%2) + 0.018*sin(3.75*i+phase)),r*cos(a)*k)
			lower.append(center+dir)
			upper.append(center+dir*0.886 + Vector3.UP*h*(0.057+0.018*cos(phase+i*1.22)))
		for i in steps:
			var k := (i+1)%steps
			woods.tri(lower[i],under,lower[k],tree_tone,INK)
			woods.face(lower[i],upper[i],upper[k],lower[k],INK,tree_tone)
			var lit := Color("6b8da9") if i%2==0 else Color("84a7b9")
			woods.tri(upper[i],peak,upper[k],lit,Color("d4e6f1"))
	for j in 3:
		var a:=TAU*j/3
		var v:=Vector3(sin(a),0,cos(a))
		var w:=Vector3(sin(a+TAU/3),0,cos(a+TAU/3))
		woods.face(p+v*0.163-Vector3.UP*0.25,p+v*0.101+Vector3.UP*h*0.306,p+w*0.101+Vector3.UP*h*0.306,p+w*0.163-Vector3.UP*0.25,STEM,INK)

	# A broken, snow-shelved rock bed ties the trunk into the inclined
	# terrain even from below, where the crown can hide the actual contact.
	var rim := PackedVector3Array()
	for i in 6:
		var a:=TAU*i/6.0+phase
		var r:=0.67+0.125*sin(phase*1.65+a*2.9)
		rim.append(p+Vector3(sin(a)*r,-0.063+0.072*cos(a*3+phase),cos(a)*r))
	for i in 6:
		var j:=(i+1)%6
		var lo:=p.lerp(rim[i],0.42)-Vector3.UP*0.91
		var hi:=p.lerp(rim[j],0.42)-Vector3.UP*0.91
		woods.face(lo,rim[i],rim[j],hi,Color("3b5671"),Color("7797ae"))
		woods.tri(rim[i],p+Vector3.UP*0.179,rim[j],Color("93abc0"),Color("c5dcf2"))

# Blue compression bands at the foot of the most exposed grey ice wall.
# The ribbon recedes into the hillside as it rises; it cannot cut the route.
func _strata(a:Vector3,b:Vector3,height:float,n:int,phase:float) -> void:
	var along := (b-a).normalized()
	var out := Vector3(-along.z,0,along.x)
	var prev := PackedVector3Array()
	for i in n+1:
		var r := float(i)/n
		var p := a.lerp(b,r)
		var h:float = height*(0.29+0.71*pow(maxf(0.0,sin(PI*r)),0.72))*(0.84+0.14*cos(phase+1.6*i)+0.085*sin(phase+7.61*i))
		var shift := along*sin(phase+i*1.29)*0.103
		var edge := PackedVector3Array([
			p+out*0.043-Vector3.UP*0.28,
			p+out*(0.082+0.053*cos(4.0*i))+Vector3.UP*h*0.28+shift*0.6,
			p+out*(0.124+0.062*sin(1.4*i))+Vector3.UP*h*0.69+shift,
			p+out*0.163+Vector3.UP*h*0.933+shift,
			p+out*0.325+Vector3.UP*h,
			p+out*1.26+Vector3.UP*h*0.84
		])
		if i>0:
			var blue := Color("497ba0") if i%3==0 else Color("558eaf")
			winter.face(prev[0],prev[1],edge[1],edge[0],SLATE,blue)
			winter.face(prev[1],prev[2],edge[2],edge[1],blue,Color("7cbed3"))
			winter.face(prev[2],prev[3],edge[3],edge[2],Color("6496ba"),Color("94c5d5"))
			winter.face(prev[3],prev[4],edge[4],edge[3],ICE,SNOW)
			winter.face(prev[4],prev[5],edge[5],edge[4],ICE,SHADE)
			var bias:=out*(-0.009)
			winter.tri(prev[1]+bias,prev[3]+bias,prev[1].lerp(edge[1],0.112)+bias,blue,ICE)
			if detail:
				var p0:=prev[2].lerp(edge[2],0.127)+bias
				var p1:=prev[1].lerp(edge[1],0.514)+bias
				var p2:=prev[2].lerp(edge[2],0.221)+bias
				winter.tri(p0,p1,p2,ICE,blue)
		prev=edge

func _margins() -> void:
	_local(Vector3.ZERO)
	# XYZ feet are sampled from the pinned TerrainFace triangles at these
	# contour offsets; W is the remaining tree height above the slope.
	const TREES := [
		Vector4(-16.76,2.49,-14.32,4.61),Vector4(-16.66,2.70,-15.59,5.79),
		Vector4(-17.41,2.06,-12.12,4.26),Vector4(14.71,2.93,-11.30,5.56),
		Vector4(15.36,3.83,-9.64,3.28),Vector4(15.46,3.12,-12.57,4.70),
		Vector4(18.22,3.45,-5.54,3.77),Vector4(20.20,3.97,-3.98,5.02),
		Vector4(21.95,2.93,-1.75,3.35),Vector4(23.34,2.94,1.19,5.60),
		Vector4(23.39,3.15,3.62,4.05),Vector4(23.13,2.45,5.44,3.28),
		Vector4(-21.94,1.31,7.13,4.60),Vector4(-23.20,1.46,4.45,5.88),
		Vector4(-23.78,1.64,1.98,4.89),Vector4(-19.11,3.10,-25.10,3.28),
		Vector4(-19.35,3.32,-22.67,3.85),Vector4(10.21,1.91,-31.02,4.29),
		Vector4(12.57,1.22,-31.12,6.44),Vector4(15.32,1.56,-30.64,4.35),
		Vector4(-9.37,3.98,-28.80,3.28),Vector4(-7.06,3.38,-28.51,3.80),
		Vector4(-11.66,1.55,12.36,4.63),Vector4(14.52,1.59,10.78,4.30),
	]
	for j in TREES.size():
		if not detail and (j>16 or j%3==2): continue
		var v:Vector4 = TREES[j]
		_fir(Vector3(v.x,v.y-0.058,v.z),v.w,0.34+1.768*j)
	_strata(Vector3(21.28,0,-0.72), Vector3(16.67,0,-5.33),3.18,13,1.56)
	_strata(Vector3(22.0,0,5.23), Vector3(22.0,0,0.79),2.72,10,1.01)
	_strata(Vector3(-16.53,0,-11.34), Vector3(-19.42,0,-7.72),1.96,9,3.8)
	_strata(Vector3(15.62,0,-6.64), Vector3(13.45,0,-10.25),2.28,9,2.1)
	for side in [-1.0,1.0]:
		_banked(Vector3(side*12.23,0,-11.74),1.42,2.61,0.68,side)
		_banked(Vector3(side*11.87,0,-10.51),1.38,1.93,0.39,side*0.61)
		_banked(Vector3(side*14.6,0,6.74),1.87,0.64,0.288,0.31)
	_banked(Vector3(-6.19,0,8.56),3.36,1.36,0.44,0.51)
	_banked(Vector3(-8.04,0,9.34),2.34,1.12,0.51,0.92)
	_banked(Vector3(19.35,0,1.58),1.668,1.517,0.47,1.2)
	_banked(Vector3(19.58,0,-0.72),1.854,1.894,0.63,2.53)
	_lip(Vector3(14.27,1.35,2.398),Vector3(18.29,1.35,2.398),Vector3(0,0,0.156),16,0.035,0.3)
