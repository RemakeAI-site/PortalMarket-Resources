extends Node3D
## Chronos • regulator gallery. Pitch radii (not tooth tips) are the mating
## dimensions. One opaque surface per moving assembly. All metalwork, including
## the reverse of the bobs, is real geometry; no light, physics or save nodes.

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const INK := Color("162438")
const BLUED := Color("254554")
const GREEN := Color("267777")
const STEEL := Color("93a8b1")
const SILVER := Color("d2dcda")
const SHADE := Color("78452e")
const COPPER := Color("bc6741")
const BRONZE := Color("cf894a")
const GOLD := Color("f0b968")
const LIGHT := Color("ffdb91")
const RUBY := Color("c23a37")

# Single opaque finish. Brushing stays in the workpiece frame, including on
# rotating wheels. Suppress machining marks before they become subpixel.
const BRUSH := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
varying vec3 surface_point;
void vertex() { surface_point=VERTEX; }
void fragment() {
    vec3 col=COLOR.rgb;
    if (!OUTPUT_IS_SRGB) col=pow(col,vec3(2.2));
    float pixel=max(length(dFdx(surface_point)),length(dFdy(surface_point)));
    float grain=0.;
    if (pixel<.027) {
        vec3 h=fract(floor(surface_point*vec3(97.,156.,103.))*vec3(.1031,.1030,.0973));
        h+=dot(h,h.yzx+33.33);
        float mark=fract((h.x+h.y)*h.z)-.5;
        float radial=sin(length(surface_point.xy)*330.)*.035;
        grain=(mark*.125+radial)*(1.-smoothstep(.004,.027,pixel));
    }
    ALBEDO=col*(1.+grain);
    METALLIC=UV.x;
    ROUGHNESS=clamp(UV.y+grain,.18,.84);
}
"""
static var _alloy: ShaderMaterial

static func _metal() -> ShaderMaterial:
	if not _alloy:
		var sh := Shader.new()
		sh.code = BRUSH
		_alloy = ShaderMaterial.new()
		_alloy.resource_name = "Chronos / turned brass and blued steel"
		_alloy.shader = sh
	return _alloy

class Forge:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var finish := PackedVector2Array()
	var indices := PackedInt32Array()

	# All construction uses right-handed faces. Only indices switch to Godot's
	# clockwise convention. The reverse side is separate, not double-sided.
	func face(c: Color,a: Vector3,b: Vector3,d: Vector3,e:=Vector3.INF) -> void:
		var n := (b-a).cross(d-a).normalized()
		var start := positions.size()
		var surface := Vector2(.42,.33)
		if c == INK or c == BLUED or c == GREEN: surface = Vector2(.19,.35)
		elif c == LIGHT or c == SILVER: surface = Vector2(.53,.235)
		elif c == SHADE or c == COPPER: surface = Vector2(.35,.47)
		elif c == RUBY: surface = Vector2(.07,.20)
		positions.append(a); positions.append(b); positions.append(d)
		if e != Vector3.INF: positions.append(e)
		for j in (3 if e == Vector3.INF else 4):
			normals.append(n); colors.append(c); finish.append(surface)
		indices.append(start); indices.append(start+2); indices.append(start+1)
		if e != Vector3.INF:
			indices.append(start); indices.append(start+3); indices.append(start+2)

	func bake(mat: Material) -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = positions
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = finish
		data[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		m.surface_set_material(0,mat)
		return m

	# A stack of turned profiles. Each pair is (radius, offset along axis);
	# the path goes up the outside and down the bore, or terminates at radius 0.
	func lathe(p: Vector3,n: int,pairs: PackedVector2Array,tones: Array,axis:=Z) -> void:
		var u := (Y if absf(axis.y)<.98 else -Z).cross(axis).normalized()
		var v := axis.cross(u)
		var prev := u
		for i in n:
			var a := TAU*(i+1)/n
			var cur := u*cos(a)+v*sin(a)
			for j in pairs.size()-1:
				var s := pairs[j]; var t := pairs[j+1]
				var s0 := p+axis*s.y; var t0 := p+axis*t.y
				if s.x == 0.: face(tones[j],s0,t0+cur*t.x,t0+prev*t.x)
				elif t.x == 0.: face(tones[j],s0+prev*s.x,s0+cur*s.x,t0)
				else: face(tones[j],s0+prev*s.x,s0+cur*s.x,t0+cur*t.x,t0+prev*t.x)
			prev = cur

	func pin(p: Vector3,r: float,d: float,c: Color,n:=8,axis:=Z) -> void:
		lathe(p,n,[Vector2(0,-d*.5),Vector2(r,-d*.5),Vector2(r,d*.5),Vector2(0,d*.5)],[c,c,c],axis)

	func bar(a: Vector3,b: Vector3,w: float,depth: float,c: Color,end_width:=.0,cap:=true) -> void:
		var axis := (b-a).normalized()
		var u := (Z if absf(axis.z)<.98 else Y).cross(axis).normalized()
		var v := axis.cross(u)*(.5*depth)
		var r := u*(.5*w)
		var t := u*(.5*end_width) if end_width>0. else r
		face(c,a-r-v,a+r-v,b+t-v,b-t-v)
		face(c,a+r-v,a+r+v,b+t+v,b+t-v)
		face(c,a+r+v,a-r+v,b-t+v,b+t+v)
		face(c,a-r+v,a-r-v,b-t-v,b-t+v)
		if cap:
			face(c,a-r+v,a+r+v,a+r-v,a-r-v)
			face(c,b-t-v,b+t-v,b+t+v,b-t+v)

static func _ray(a: float) -> Vector3:
	return Vector3(cos(a),sin(a),0.)

# Public wheel library. XY plane, shaft +Z, angle zero puts a tooth on +X.
# Equal module = 2*radius/teeth. For an even-tooth horizontal train start
# alternating gears at 0 and PI/teeth, then use opposite angular velocities
# inversely proportional to tooth counts. Width = tooth stock; boss ±.82w.
static func gear(radius: float,teeth: int,width: float) -> Mesh:
	var r := maxf(radius,.01)
	var n := clampi(teeth,8,144)
	var w := maxf(width,.001)
	var b := Forge.new()
	var m := 2.*r/n
	var root := r-1.17*m
	var tip := r+.88*m
	var inside := root-r*clampf(1.95/n,.085,.15)
	var pressure := deg_to_rad(20.)
	var base := r*cos(pressure)
	var tip_angle := acos(base/tip)
	var half_tooth := (PI*.5-.068)/n
	var flank := half_tooth+tan(pressure)-pressure
	var crest := flank-(tan(tip_angle)-tip_angle)
	var low_angle := acos(clampf(base/root,.0,1.))
	var low := flank-(tan(low_angle)-low_angle)
	var h := Z*(w*.5)
	var lip := Z*(w*.425)
	for i in n:
		var a := TAU*i/n
		var l := _ray(a-low)
		var u := _ray(a+low)
		var next := _ray(TAU*(i+1)/n-low)
		# A continuous rim with a dark bore. No overlapping boxes at the roots.
		for j in 2:
			var k := l if j==0 else u
			var t := u if j==0 else next
			b.face(BRONZE,k*root+h,t*root+h,t*inside+h,k*inside+h)
			b.face(BRONZE,k*inside-h,t*inside-h,t*root-h,k*root-h)
			b.face(SHADE,t*inside-h,k*inside-h,k*inside+h,t*inside+h)
			if j==1: b.face(COPPER,k*root-h,t*root-h,t*root+h,k*root+h)
		# Low polygon involute: base, pitch and addendum, relieved tips.
		var le := l*root; var ri := u*root
		var dz := h
		var knee := base-root > .15*m
		for j in range(0 if knee else 1,3):
			var angle := flank if j==0 else (half_tooth if j==1 else crest)
			var rr := base if j==0 else (r if j==1 else tip)
			var left := _ray(a-angle)*rr; var right := _ray(a+angle)*rr
			var ht := h if j<2 else lip
			var tint := BRONZE if j<2 else GOLD
			b.face(tint,le+dz,left+ht,right+ht,ri+dz)
			b.face(tint,ri-dz,right-ht,left-ht,le-dz)
			b.face(COPPER,le-dz,left-ht,left+ht,le+dz)
			b.face(COPPER,right-ht,ri-dz,ri+dz,right+ht)
			le=left; ri=right; dz=ht
		b.face(LIGHT,le-lip,ri-lip,ri+lip,le+lip)
	var legs := 5 if n<18 else (6 if n<32 else 8)
	for i in legs:
		var a := TAU*i/legs
		var foot := _ray(a)*r*.19
		var end := _ray(a+.115)*(inside+r*.008)
		var mid := foot.lerp(end,.47)
		b.bar(foot,mid,r*.154,w*.66,GOLD,r*.087,false)
		b.bar(mid,end,r*.087,w*.66,GOLD,r*.145,false)
		var perp := Z.cross((end-foot).normalized())*r*.018
		var a1 := foot.lerp(end,.115)
		var a2 := foot.lerp(end,.85)
		for side in [-1.,1.]:
			var sign := float(side)
			var offset := h*.68*sign
			var d := perp*sign
			b.face(BLUED,a1-d+offset,a2-d+offset,a2+d+offset,a1+d+offset)
		b.pin(_ray(a+.115)*(inside+(.44*(root-inside))),r*.026,w*1.11,STEEL,6)
	# Open journal hole; insert the shaft in the parent assembly.
	b.lathe(O,mini(24,n),[
		Vector2(r*.093,-w*.82),Vector2(r*.156,-w*.82),Vector2(r*.18,-w*.68),
		Vector2(r*.226,-w*.68),Vector2(r*.241,-w*.50),Vector2(r*.241,w*.50),
		Vector2(r*.226,w*.68),Vector2(r*.18,w*.68),Vector2(r*.156,w*.82),
		Vector2(r*.093,w*.82),Vector2(r*.093,-w*.82)],
		[SILVER,STEEL,LIGHT,BRONZE,SHADE,BRONZE,LIGHT,STEEL,SILVER,BLUED])
	var wheel := b.bake(_metal())
	wheel.resource_name = "Chronos / %dT / r %.4f" % [n,r]
	return wheel

const HOLDER := &"WestRegulator"
const HEIGHT := 5.55
const SPACING := 2.28
const LENGTHS := [2.19,2.54,2.31]
const RADII := [.435,.522,.435]
const SWING := [.245,.214,.236]
const START := [-1.25,.25,1.37]
const SIDES := [-1.,1.]
const GOVERNOR := Vector3(1.39,.03,.285)

var _tier := 2
var _head: Array[MeshInstance3D] = []
var _wall: Array[MeshInstance3D] = []
var _spindles: Array[MeshInstance3D] = []
var _counts: Array[int] = []
var _bobs: Array[MeshInstance3D] = []
var _frequency := PackedFloat64Array()
var _fly: MeshInstance3D
var _wall_train: Array[MeshInstance3D] = []
var _panel: Node3D
var _previous := -1.
var _app

static func build(root: Node3D,at: Callable,q: int) -> void:
	if not is_instance_valid(root) or root.find_child(HOLDER,true,false): return
	var beam := root.find_child("PendulumAnchor",true,false) as Node3D
	var standalone := beam==null
	if standalone:
		beam = Node3D.new()
		beam.name = &"PendulumAnchor"
		beam.position = at.call(-17.8,-1.8) if at.is_valid() else Vector3(-17.8,0.,-1.8)
		root.add_child(beam)
	var rig = new()
	rig.name = HOLDER
	beam.add_child(rig)
	rig.set_process(false)
	rig._make(clampi(q,0,2),standalone)

static func attach(app,root: Node3D,_q: int) -> void:
	var rig = root.find_child(HOLDER,true,false)
	if is_instance_valid(rig) and is_instance_valid(app):
		rig._app = app
		rig.set_process(true)

static func quality(_app_ref,root: Node3D,q: int) -> void:
	if not is_instance_valid(root): return
	var rig = root.find_child(HOLDER,true,false)
	if rig: rig._adjust(clampi(q,0,2))

func _make(q: int,standalone: bool) -> void:
	_tier = q
	var bridge := Forge.new()
	if standalone:
		bridge.bar(Vector3(-3.55,6.65,0),Vector3(3.55,6.65,0),.30,.48,BLUED)
	_train(bridge)
	for i in 3:
		var pivot := Vector3((i-1)*SPACING,HEIGHT,.18)
		var amp: float = SWING[i]
		var l: float = LENGTHS[i]
		var r: float = RADII[i]
		_frequency.append(sqrt(9.81/l)/(1.+amp*amp/16.+11.*pow(amp,4.)/3072.))
		_scale(bridge,pivot-Z*.725,l+r+.133,amp+.067)
		_bobs.append(_show("Pendulum%d" % (i+1),_weight(l,r,i==1),pivot))
	_show("SuspensionAndScales",bridge.bake(_metal()),O)
	_panel = Node3D.new()
	_panel.name = &"GovernorCase"
	_panel.position = Vector3(-3.97,2.76,2.65)
	_panel.rotation.y = PI*.5
	add_child(_panel)
	_regulator()
	_adjust(q)
	pose(0.)

func _show(tag: String,m: Mesh,origin: Vector3,panel:=false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = tag
	part.mesh = m
	part.position = origin
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if panel:
		_panel.add_child(part)
		_wall.append(part)
	else:
		add_child(part)
		_head.append(part)
	return part

func _adjust(q: int) -> void:
	_tier = q
	for part in _head:
		part.visibility_range_end = [22.,31.,44.][q]
		part.visibility_range_end_margin = 1.25
	for part in _wall:
		part.visibility_range_end = [12.,17.,24.][q]
		part.visibility_range_end_margin = 1.25

func _train(b: Forge) -> void:
	# Two idlers between three regulator pivots. A single pitch module sets
	# all five diameters. Each axle carries an independent pendulum journal.
	var counts := [20,22,32,22,20] if _tier>0 else [12,14,20,14,12]
	var step: float = SPACING/(counts[0]+counts[2]+2.*counts[1])
	var row := Vector3(0,HEIGHT,-.535)
	b.bar(row-X*3.23,row+X*3.23,.154,.146,BLUED)
	b.bar(row-X*3.22-Y*.077,row+X*3.22-Y*.077,.037,.157,BRONZE)
	var x := -SPACING
	var wheels := {}
	for i in 5:
		var teeth: int = counts[i]
		var r := step*teeth
		if i>0: x += step*(teeth+counts[i-1])
		var center := Vector3(x,HEIGHT,-.214)
		if not wheels.has(teeth): wheels[teeth] = gear(r,teeth,.145)
		_spindles.append(_show("Wheel%d_%dT" % [i+1,teeth],wheels[teeth],center))
		_counts.append(teeth)
		var p := row+X*x
		b.bar(p,p+Y*.902,.145,.116,BLUED,.208)
		b.bar(p+Y*.84+Z*.064,p+Y*.14+Z*.064,.06,.021,GOLD,.033)
		var top := Vector3(x,6.462,0.)
		b.bar(top-Z*.635,top+Z*.236,.255,.089,BRONZE)
		for s: float in SIDES:
			b.bar(p+Y*.135,p+Y*.892+X*.393*s,.062,.083,BRONZE,.089)
		b.lathe(p,12,[Vector2(0,-.116),Vector2(.16,-.116),Vector2(.197,-.072),
			Vector2(.197,.065),Vector2(.153,.103),Vector2(.119,.103),
			Vector2(.119,.175),Vector2(0,.175)],
			[BRONZE,GOLD,BLUED,BRONZE,GOLD,STEEL,SILVER])
		b.pin(p-Z*.131,.094,.048,STEEL,6)
		var end := .245 if i%2==0 else -.035
		b.pin(Vector3(x,HEIGHT,(end-.41)*.5),r*.092,end+.41,BLUED,10)
		if i%2==0:
			b.pin(Vector3(x,HEIGHT,.027),.083,.185,STEEL,12)
			b.pin(Vector3(x,HEIGHT,.074),.124,.049,COPPER,12)
		else:
			b.pin(Vector3(x,HEIGHT,-.062),.084,.055,STEEL,8)
			b.pin(Vector3(x,HEIGHT,-.026),.059,.031,GOLD,6)
	for s: float in SIDES:
		b.bar(row+X*(3.125*s),row+X*(2.45*s)+Y*.895,.105,.086,BRONZE,.093)
		b.pin(row+X*(3.11*s),.114,.226,GOLD,8)

# Plumb transit scales hang from the rear bearing beam. They remain fixed
# while the pointed adjusting nuts sweep in front of the zero marks.
func _scale(b: Forge,p: Vector3,r: float,sweep: float) -> void:
	var n := 18 if _tier>0 else 10
	var v := _ray(-PI*.5-sweep)
	for i in n:
		var t := _ray(-PI*.5-sweep+2.*sweep*(i+1)/n)
		var left := p+v*r; var right := p+t*r
		b.bar(left,right,.167,.076,INK,.0,false)
		for sign_value: float in SIDES:
			b.bar(left+v*.083*sign_value,right+t*.083*sign_value,.019,.084,GOLD,.0,false)
		v = t
	var ticks := 24 if _tier>0 else 12
	for i in range(1,ticks):
		var d := _ray(-PI*.5-sweep+2.*sweep*i/ticks)
		var major := i%(ticks/6)==0
		var point := p+d*(r-.06)
		b.bar(point,point+d*(.117 if major else .057),.027 if major else .013,.087,
			RUBY if i*2==ticks else (LIGHT if major else GOLD),.0,false)
	for s: float in SIDES:
		var end := p+_ray(-PI*.5+sweep*s)*r
		var start := Vector3(end.x,p.y,end.z)
		b.bar(start,end,.035,.038,BRONZE)
		b.bar(start-Y*.123,start-Y*.516,.075,.075,BLUED,.053)
		b.bar(end+Y*.086,end+Y*.297,.055,.052,GOLD,.044)
		b.pin(end,.118,.123,BRONZE)
		b.pin(end,.072,.15,BLUED,6)
		b.pin(end,.032,.17,LIGHT,6)

func _weight(l: float,r: float,central: bool) -> Mesh:
	var b := Forge.new()
	var center := -Y*l
	# Gridiron compensation frame. Steel and brass blades slide through
	# alternating crossbars; the stem terminates in an adjustable lower nut.
	b.bar(-Y*.085,center,.059,.067,GOLD)
	for s: float in SIDES:
		b.bar(-Y*.22+X*.092*s,center+X*.092*s,.032,.045,STEEL)
		b.bar(-Y*.081+X*.062*s,-Y*.34+X*.122*s,.066,.074,BRONZE,.039)
		b.bar(center+Y*(r+.27)+X*.092*s,center+Y*(r*.69)+X*(r*.56*s),.039,.056,GOLD,.074)
	for d: float in [.338,.455,l-r-.251,l-r-.17]:
		b.bar(-X*.145-Y*d,X*.145-Y*d,.052,.095,BLUED)
		if _tier>0:
			for s: float in SIDES: b.pin(-Y*d+X*.098*s,.023,.104,LIGHT,6)
	var y := (l-r)*.47
	b.bar(-Y*(y-.173),-Y*y,.051,.101,BRONZE,.227)
	b.bar(-Y*y,-Y*(y+.173),.227,.101,BRONZE,.051)
	b.pin(-Y*y,.072,.113,BLUED,8)
	b.pin(-Y*y,.044,.126,LIGHT,6)
	b.pin(O,.159,.144,BRONZE,16)
	b.pin(O,.119,.17,GOLD,12)
	b.pin(O,.081,.202,INK,8)
	b.pin(O,.058,.222,SILVER,6)
	var n := (32 if central else 24) if _tier>0 else 16
	var depth := r*.255
	# Convex, stepped bimetal bob. The inner chapter and the raised compass
	# have their own face on both sides, visible on the return walk as well.
	b.lathe(center,n,[Vector2(r,-depth*.38),Vector2(r,depth*.38)],[SHADE])
	for s: float in SIDES:
		var axis := Z*s
		var chapter := center+axis*depth
		b.lathe(center,n,[Vector2(r,depth*.38),Vector2(r*.927,depth*.75),
			Vector2(r*.862,depth*.75),Vector2(r*.832,depth*.64),Vector2(r*.773,depth*.84),
			Vector2(r*.701,depth*.92),Vector2(r*.645,depth),Vector2(0,depth)],
			[GOLD,LIGHT,SHADE,BRONZE,LIGHT,COPPER,BLUED if central else GREEN],axis)
		var divisions := 24 if _tier>0 else 12
		for i in divisions:
			var dir := _ray(TAU*i/divisions)
			var tangent := axis.cross(dir)*r*(.035 if i%3==0 else .015)
			var start := chapter+dir*r*(.481 if i%3==0 else .55)+axis*.004
			var stop := chapter+dir*r*.627+axis*.004
			b.face(LIGHT,start-tangent,stop-tangent,stop+tangent,start+tangent)
		var rays := 8 if central else 6
		for i in rays:
			var rot := TAU*i/rays
			var a := _ray(rot)
			var v := axis.cross(a)
			var base := chapter+axis*.005
			var t := base+a*r*(.487 if i%2==0 else .331)
			var foot := base+a*r*.135
			var high := foot+axis*.047
			b.face(LIGHT,foot-v*r*.10,t,high)
			b.face(BRONZE,high,t,foot+v*r*.10)
		b.lathe(chapter,12,[Vector2(r*.194,0.),Vector2(r*.181,.055),Vector2(r*.125,.079),
			Vector2(r*.076,.103),Vector2(0,.109)],[SHADE,GOLD,RUBY if central else STEEL,LIGHT],axis)
	var foot := center-Y*r
	b.lathe(foot,10,[Vector2(.055,-.031),Vector2(.055,.042),Vector2(.097,.042),
		Vector2(.097,.093),Vector2(.052,.105),Vector2(.052,.145),Vector2(0,.207)],
		[STEEL,BRONZE,GOLD,COPPER,STEEL,LIGHT],-Y)
	return b.bake(_metal())

func _regulator() -> void:
	# Shallow splayed case sunk into the west wall; all moving parts are
	# carried by journals, with the projecting flyballs above head height.
	var b := Forge.new()
	var path: Array[Vector3] = [
		Vector3(-1.66,-1.03,0),Vector3(1.66,-1.03,0),Vector3(1.866,-.823,0),
		Vector3(1.866,.823,0),Vector3(1.66,1.03,0),Vector3(-1.66,1.03,0),
		Vector3(-1.866,.823,0),Vector3(-1.866,-.823,0)]
	var face := Z*.049
	for i in 8:
		var a := path[i]; var t := path[(i+1)%8]
		b.face(SHADE,a-Z*.01,t-Z*.01,t+face,a+face)
		b.face(INK,face,a+face,t+face)
		b.bar(a+face,t+face,.087,.089,BRONZE)
		b.bar(a*.93+face,t*.93+face,.025,.048,GOLD)
		b.pin(a+Z*.065,.069,.102,STEEL,8)
		b.pin(a+Z*.117,.038,.03,GOLD,6)
	var counts := [26,16,12]
	var origin := Vector3(-1.05,.03,.15)
	var x := 0.
	for i in 3:
		if i>0: x += .025*(counts[i]+counts[i-1])
		var pivot := origin+X*x
		var r: float = .025*counts[i]
		var wheel := gear(r,counts[i],.084)
		_wall_train.append(_show("Pinion%d_%dT" % [i+1,counts[i]],wheel,pivot,true))
		b.pin(pivot-Z*.083,r*.28,.042,STEEL,12)
		b.pin(pivot-Z*.013,r*.092,.211,BLUED,10)
		b.pin(pivot+Z*.081,.083,.024,BRONZE,10)
		b.pin(pivot+Z*.093,.059,.029,LIGHT,6)
		b.bar(pivot+Z*.111-X*.034,pivot+Z*.111+X*.034,.012,.008,SHADE)
	# Calibrated sector, dial index, and a return tube into the drive housing.
	for i in 32:
		var angle := TAU*i/32
		var d := _ray(angle)
		var prev := _ray(angle-TAU/32)
		var p := origin-Z*.08
		b.bar(p+prev*.728,p+d*.728,.021,.029,STEEL,.0,false)
		b.bar(p+d*.739,p+d*(.819 if i%4==0 else .776),
			.039 if i%4==0 else .018,.03,LIGHT if i%4==0 else BRONZE,.0,false)
	b.bar(Vector3(-.052,-.253,.085),Vector3(-.052,-.632,.085),.083,.062,COPPER)
	b.bar(Vector3(-.052,-.632,.085),Vector3(1.397,-.632,.085),.083,.062,COPPER)
	for i in 5:
		b.bar(Vector3(.21+i*.24,-.696,.085),Vector3(.21+i*.24,-.566,.085),.053,.091,GOLD)
	var p := GOVERNOR
	for s: float in SIDES:
		var foot := p+Y*.631*s
		b.bar(foot-Z*.255,foot+Z*.056,.18,.115,BLUED,.156)
		b.pin(foot,.098,.147,BRONZE,12,Y)
		b.pin(foot+Y*.069*s,.069,.062,STEEL,8,Y)
		b.bar(foot+Y*.153*s-Z*.218,foot-Z*.027,.06,.062,GOLD)
		b.bar(p-X*.418+Y*.763*s-Z*.204,p-X*.027+Y*.763*s-Z*.204,.061,.053,GOLD)
	_show("CaseAndBearings",b.bake(_metal()),O,true)
	var fly := Forge.new()
	fly.pin(O,.031,1.27,STEEL,10,Y)
	fly.pin(Y*.427,.078,.099,BRONZE,10,Y)
	fly.pin(-Y*.216,.069,.112,BRONZE,10,Y)
	fly.pin(-Y*.433,.12,.099,BLUED,12,Y)
	fly.pin(-Y*.433,.122,.043,LIGHT,12,Y)
	for s: float in SIDES:
		var v := X*.145*s
		fly.bar(Y*.433,v,.042,.044,GOLD)
		fly.bar(-Y*.216,v,.042,.044,BRONZE)
		fly.lathe(v,10,[Vector2(0,-.091),Vector2(.058,-.068),Vector2(.089,-.026),
			Vector2(.089,.026),Vector2(.058,.068),Vector2(0,.091)],
			[COPPER,BRONZE,LIGHT,GOLD,BRONZE],Y)
	_fly = _show("FlyballGovernor",fly.bake(_metal()),p,true)

# Single time source. Phase from elapsed time rather than integrated rotations
# preserves tooth alignment after a pause or visibility change. The finite
# amplitude correction keeps tempo and turning points tied to each rod length.
func pose(seconds: float,show_wall:=true) -> void:
	for i in _bobs.size():
		var a: float = SWING[i]
		var u: float = seconds*_frequency[i]+START[i]
		_bobs[i].rotation.z = a*sin(u)+(a*a*a/192.)*(sin(u)+sin(3.*u))
	var half_periods: float = (seconds*_frequency[1]+START[1])/PI
	var f := half_periods-floorf(half_periods)
	var phase := (floorf(half_periods)+.30*f+.70*smoothstep(.03,.31,f))*TAU
	for i in _spindles.size():
		_spindles[i].rotation.z = wrapf(((PI-phase) if i%2 else phase)/_counts[i],-PI,PI)
	if not show_wall: return
	var roll := seconds*5.58
	_wall_train[0].rotation.z = wrapf(roll/26.,-PI,PI)
	_wall_train[1].rotation.z = wrapf((PI-roll)/16.,-PI,PI)
	_wall_train[2].rotation.z = wrapf(roll/12.,-PI,PI)
	_fly.rotation.y = wrapf(roll*.5,-PI,PI)

func sample(seconds: float,eye: Vector3) -> void:
	var d := eye.distance_squared_to(global_position)
	var reach := 25. if _tier==0 else (34. if _tier==1 else 47.)
	if d>reach*reach or not is_visible_in_tree(): return
	var elapsed := seconds-_previous
	var rate := .0 if d<125. and _tier>0 else (.030 if d<280. else .067)
	if elapsed>=0. and elapsed<rate: return
	_previous = seconds
	pose(seconds,d<400. or _tier==2)

func _process(_delta: float) -> void:
	if not is_instance_valid(_app) or not _app.active() or int(_app.s.world)!=3: return
	if _app._held_quiet or _app.g.settings.get("reduced_motion",false) or _app.g.settings.get("reduce_motion",false): return
	sample(_app.world.effect_time.local,_app.cam.global_position)
