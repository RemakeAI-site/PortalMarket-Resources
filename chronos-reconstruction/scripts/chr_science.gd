extends RefCounted

## The high meridian: an eight-bay observing drum and the House of Epochs.
## Coordinates below are local to the two pads. The approach follows the
## physical terraces, including both changes of gradient on each ramp.
const WEST := Vector2(-8.1,-24.6)
const EAST := Vector2(9.1,-24.6)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const ROCK := 0.
const METAL := 1.
const GLASS := 2.
const WOOD := 3.
const LINEN := 4.
const TILE := 5.
const SAND := Color("ceb99b")
const PALE := Color("ecd3a2")
const ASH := Color("9b8c81")
const JOINT := Color("504846")
const DARK := Color("262639")
const NIGHT := Color("182233")
const SLATE := Color("395267")
const BLUE := Color("27637b")
const GREEN := Color("3c857e")
const COPPER := Color("a65f3f")
const BRASS := Color("c88c48")
const GILT := Color("f6c477")
const MAHOGANY := Color("58322d")
const OAK := Color("8b5138")
const RED := Color("8e3736")
const PAPER := Color("f6d79c")
const LIGHT := Color("ffc471")
const ICE := Color("8ddfec")
const ASTRAL := Vector3(0,2.1,-.38)
const KEY := "MeridianInstitutes"
const INCLINATION := -.4091
const WREN := [Color("35354a"),Color("98684b"),Color("923739"),Color("286866"),Color("a26a43"),Color("693444"),Color("366484"),Color("315157")]

# Each sheet makes one opaque draw; the curved masonry has proper reveals,
# insides and soffits, no extra pass to render backfaces.
class Sheet:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	func add(a:Vector3,b:Vector3,e:Vector3,d:Vector3,ink:Color,tag:Vector2,triangle:=false) -> void:
		var normal := (b-a).cross(e-a).normalized()
		var base := v.size()
		v.append(a); v.append(b); v.append(e)
		idx.append(base); idx.append(base+2); idx.append(base+1)
		if not triangle:
			v.append(d)
			idx.append(base); idx.append(base+3); idx.append(base+2)
		for j in (3 if triangle else 4):
			n.append(normal); c.append(ink); uv.append(tag)
	func mesh() -> ArrayMesh:
		if v.is_empty(): return null
		var fields := []
		fields.resize(Mesh.ARRAY_MAX)
		fields[Mesh.ARRAY_VERTEX] = v
		fields[Mesh.ARRAY_NORMAL] = n
		fields[Mesh.ARRAY_COLOR] = c
		fields[Mesh.ARRAY_TEX_UV] = uv
		fields[Mesh.ARRAY_INDEX] = idx
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
		return result

class Orrery:
	extends MeshInstance3D
	var turn := .45
	func _process(dt:float) -> void:
		if not is_visible_in_tree(): return
		var camera := get_viewport().get_camera_3d()
		if not camera or camera.global_position.distance_squared_to(global_position)>324.: return
		turn = fmod(turn+dt*.19,TAU)
		basis = Basis(Vector3.BACK,-.4091)*Basis(Vector3.UP,turn)

var q := 0
var frame := Transform3D.IDENTITY
var shell := Sheet.new()
var room := Sheet.new()
var fine := Sheet.new()
var wheel := Sheet.new()
var m := shell
var blocks := []
var at_grade: Callable
static var _built := []
static var _level := -1

static func build(root:Node3D,at:Callable,quality_level:int) -> void:
	if not is_instance_valid(root) or not at.is_valid() or root.has_node(KEY): return
	var holder := Node3D.new()
	holder.name = KEY
	root.add_child(holder)
	var tier := clampi(quality_level,0,2)
	if tier!=_level:
		_built.clear()
		for place in 3:
			var draughtsman = new()
			_built.append(draughtsman._draw(place,tier,at))
		_level = tier
	var pigment := ShaderMaterial.new()
	pigment.shader = Shader.new()
	pigment.shader.code = FINISH
	pigment.resource_name = "Meridian / inland limestone, hammered copper & vellum"
	for i in 3:
		var base:Node3D = StaticBody3D.new() if i<2 else Node3D.new()
		base.name = ["Observatory","ArchiveOfEpochs","MeridianCourt"][i]
		holder.add_child(base)
		if i<2:
			var pos:Vector2 = [WEST,EAST][i]
			base.position = at.call(pos.x,pos.y)
			base.collision_layer = 1
			base.collision_mask = 0
			var inscription := Label3D.new()
			inscription.name = "Lintel"
			inscription.text = ["ОБСЕРВАТОРИЯ","АРХИВ ЭПОХ"][i]
			inscription.position = Vector3(0,3.535,3.638 if i==0 else 3.578)
			inscription.modulate = Color("ffe6af")
			inscription.outline_size = 3
			inscription.outline_modulate = NIGHT
			inscription.font_size = 56
			inscription.pixel_size = .0046
			inscription.visibility_range_end = 24.
			inscription.double_sided = false
			inscription.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
			base.add_child(inscription)
		var drawings:Array = _built[i]
		for k in 4:
			if not drawings[k]: continue
			var part:MeshInstance3D = Orrery.new() if k==3 else MeshInstance3D.new()
			part.name = ["Masonry","Interior","Filigree","Ecliptic"][k]
			part.mesh = drawings[k]
			part.material_override = pigment
			if k==3:
				part.position = ASTRAL
				part.basis = Basis(Z,INCLINATION)*Basis(Y,.45)
			base.add_child(part)
		for item in drawings[4]:
			var hit := CollisionShape3D.new()
			hit.transform = item[0]
			hit.shape = item[1]
			base.add_child(hit)
	quality(null,root,tier)

static func quality(_app,root:Node3D,tier:int) -> void:
	if not is_instance_valid(root): return
	var group := root.get_node_or_null(KEY)
	if not group: return
	tier = clampi(tier,0,2)
	for base in group.get_children():
		for part in base.get_children():
			if not part is MeshInstance3D: continue
			var masonry:bool = part.name==&"Masonry"
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if masonry and tier>0 and base is StaticBody3D else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not masonry:
				part.visibility_range_end = [9.5,12.5,17.][tier] if part.name==&"Filigree" else [16.,21.,26.][tier]
				part.visibility_range_end_margin = 1.
			else:
				part.material_override.set_shader_parameter(&"fine",tier>0)

func _draw(i:int,tier:int,grade:Callable) -> Array:
	q = tier
	at_grade = grade
	match i:
		0: _observatory()
		1: _archive()
		2: _court()
	return [shell.mesh(),room.mesh(),fine.mesh(),wheel.mesh(),blocks]

func _plane(p:Vector3=Vector3.ZERO,angle:=0.) -> void:
	frame = Transform3D(Basis(Y,angle),p)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ink:Color,kind:=ROCK,light:=0.) -> void:
	m.add(frame*a,frame*b,frame*c,frame*d,ink,Vector2(kind,light))

func _tri(a:Vector3,b:Vector3,c:Vector3,ink:Color,kind:=ROCK,light:=0.) -> void:
	m.add(frame*a,frame*b,frame*c,Vector3.ZERO,ink,Vector2(kind,light),true)

func _hit(p:Vector3,size:Vector3,b:=Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	blocks.append([frame*Transform3D(b,p),shape])

func _box(p:Vector3,size:Vector3,ink:Color,kind:=ROCK,b:=Basis.IDENTITY,light:=0.) -> void:
	var dx := b.x*size.x*.5
	var dy := b.y*size.y*.5
	var dz := b.z*size.z*.5
	var a := p-dx-dy+dz
	var e := p+dx-dy+dz
	var f := p+dx-dy-dz
	var h := p-dx-dy-dz
	var u := 2.*dy
	_quad(a,e,e+u,a+u,ink,kind,light)
	_quad(e,f,f+u,e+u,ink.darkened(.055),kind,light)
	_quad(f,h,h+u,f+u,ink,kind,light)
	_quad(h,a,a+u,h+u,ink.darkened(.06),kind,light)
	_quad(a+u,e+u,f+u,h+u,ink.lightened(.043),kind,light)
	_quad(h,f,e,a,ink.darkened(.27),kind,light)

func _solid(p:Vector3,size:Vector3,ink:Color,kind:=ROCK) -> void:
	_box(p,size,ink,kind)
	_hit(p,size)

func _panel(p:Vector3,w:float,h:float,ink:Color,kind:=METAL,light:=0.,b:=Basis.IDENTITY) -> void:
	var x := b.x*w*.5
	var y := b.y*h*.5
	_quad(p-x-y,p+x-y,p+x+y,p-x+y,ink,kind,light)

func _bar(a:Vector3,b:Vector3,w:float,ink:Color,d:float=0.,kind:=METAL,light:=0.) -> void:
	var y := (b-a).normalized()
	var x := y.cross(Z if absf(y.z)<.97 else X).normalized()
	_box((a+b)*.5,Vector3(w,a.distance_to(b),d if d>0. else w),ink,kind,Basis(x,y,x.cross(y)),light)

# An axially turned profile: (axial distance, radius). Reuse it for the
# observatory's bearing races, glazed insulators, spindles and paper scrolls.
func _turn(p:Vector3,axis:Vector3,path:Array,col:Array,steps:int,kind:=METAL,light:=0.,close:=false) -> void:
	var x := Y.cross(axis).normalized() if absf(axis.y)<.98 else X
	var y := axis.cross(x)
	var prev := x
	for i in steps:
		var t := TAU*float(i+1)/steps
		var next := x*cos(t)+y*sin(t)
		for j in range(1,path.size()):
			var f:Vector2 = path[j-1]
			var g:Vector2 = path[j]
			var a := p+axis*f.x
			var b := p+axis*g.x
			_quad(a+prev*f.y,a+next*f.y,b+next*g.y,b+prev*g.y,col[(j-1)%col.size()],kind,light)
		if close:
			var f:Vector2=path[0]
			var g:Vector2=path[-1]
			var a := p+axis*f.x
			var b := p+axis*g.x
			_tri(a,a+next*f.y,a+prev*f.y,col[0],kind,light)
			_tri(b,b+prev*g.y,b+next*g.y,col[-1],kind,light)
		prev = next

func _pin(p:Vector3,u:Vector3,r:float,h:float,ink:Color,n:=8,kind:=METAL,light:=0.) -> void:
	_turn(p,u,[Vector2(-h*.5,r),Vector2(h*.5,r)],[ink],n,kind,light,true)

func _rim(p:Vector3,u:Vector3,r:float,t:float,h:float,ink:Color,n:=18,light:=0.) -> void:
	_turn(p,u,[Vector2(-h*.5,r),Vector2(h*.5,r),Vector2(h*.5,r-t),Vector2(-h*.5,r-t),Vector2(-h*.5,r)],[ink.darkened(.2),ink,ink.darkened(.1),ink],n,METAL,light)

func _arch(c:Vector3,rx:float,ry:float,w:float,depth:float,col:Color,segments:int,top:=0.,kind:=ROCK) -> void:
	var n := Z*depth*.5
	var a := c+X*rx
	var b := a+X*w
	for i in segments:
		var t := PI*float(i+1)/segments
		var e := c+X*rx*cos(t)+Y*ry*sin(t)
		var f := e+(X*cos(t)+Y*sin(t))*w
		var ink:=col.lightened(.12) if absf(t-PI*.5)<.2 else (col if i%2 else col.darkened(.065))
		_quad(a+n,b+n,f+n,e+n,ink,kind)
		_quad(e-n,f-n,b-n,a-n,ink,kind)
		_quad(a-n,a+n,e+n,e-n,col.darkened(.23),kind)
		if top>0.:
			var u:=Vector3(b.x,top,b.z)
			var v:=Vector3(f.x,top,f.z)
			_quad(b+n*.72,u+n*.72,v+n*.72,f+n*.72,ASH)
			_quad(f-n*.72,v-n*.72,u-n*.72,b-n*.72,ASH)
			_quad(b+n,b-n,f-n,f+n,col.darkened(.16),kind)
		else: _quad(b+n,b-n,f-n,f+n,col.darkened(.13),kind)
		a=e
		b=f

func _lantern(p:Vector3,ink:Color) -> void:
	_box(p-Z*.135,Vector3(.19,.42,.18),NIGHT,METAL)
	_turn(p,Y,[Vector2(-.18,.065),Vector2(-.105,.12),Vector2(.115,.12),Vector2(.172,.08)],[ink,ink.lightened(.23),ink],6,GLASS,.76,true)
	for s:float in BOTH:
		_pin(p+Y*s*.179,Y,.113,.053,BRASS,6)
		if q>0: _box(p+Z*.064+X*s*.092,Vector3(.018,.355,.021),COPPER,METAL)

func _entrance(z:float) -> void:
	var n:=Z*z
	_arch(n+Y*2.15,1.135,.865,.235,.59,SAND,11 if q else 7,3.74)
	_arch(n+Y*2.15+Z*.311,1.141,.876,.041,.045,GILT,11 if q else 7,0.,METAL)
	for s:float in BOTH:
		var p := n+X*(s*1.265)
		_solid(p+Y*1.05,Vector3(.285,2.2,.59),SAND)
		_box(p+Y*.165,Vector3(.405,.35,.68),SLATE)
		_box(p+Y*2.151,Vector3(.404,.134,.684),PALE)
		_box(p+Y*2.04,Vector3(.335,.05,.635),BRASS,METAL)
		_box(p+Y*1.19+Z*.305,Vector3(.131,1.62,.052),DARK,METAL)
		_lantern(p+Y*1.716+Z*.503,LIGHT)
		_box(p+Y*1.0+Z*.342,Vector3(.032,.88,.032),BRASS,METAL)
	_box(n+Y*3.535+Z*.28,Vector3(2.92,.403,.18),NIGHT,METAL)
	for s:float in BOTH:
		_box(n+Y*(3.535+s*.176)+Z*.378,Vector3(2.891,.022,.03),BRASS,METAL)
		_box(n+Y*3.535+Z*.382+X*s*1.315,Vector3(.095,.095,.025),GILT,METAL,Basis(Z,.785))
	_hit(n+Y*3.34,Vector3(2.255,.605,.535))
	_box(n+Y*3.107+Z*.333,Vector3(.215,.215,.132),COPPER,METAL,Basis(Z,.785))
	_panel(n+Y*3.107+Z*.408,.121,.121,ICE,GLASS,.48,Basis(Z,.785))

# Eight full-depth arcades, alternate weather shutters and actual sight lines
# through the other windows. The east wall stops short of the northern find.
func _observatory() -> void:
	var r := 3.24
	for i in 8:
		var b := Basis(Y,i*PI*.25)
		frame = Transform3D(b,Vector3.ZERO)
		var p := Z*r
		if i==0: _entrance(r)
		else:
			_solid(p+Y*.414,Vector3(2.694,.93,.35),SAND)
			_box(p+Y*.132,Vector3(2.752,.29,.492),SLATE)
			_box(p+Y*.902,Vector3(2.736,.116,.525),ASH)
			_box(p+Y*.992,Vector3(2.734,.076,.441),BRASS,METAL)
			_arch(p+Y*2.52,1.067,.747,.208,.411,SAND,9 if q else 6,3.795)
			for s:float in BOTH:
				_box(p+X*s*1.206+Y*1.78,Vector3(.279,1.53,.39),SAND)
			if i in [3,4,5]:
				_solid(p+Y*2.362,Vector3(2.52,2.733,.167),NIGHT,METAL)
				_box(p+Y*2.001+Z*.107,Vector3(1.779,1.657,.103),SLATE,METAL)
				for s:float in BOTH:
					_box(p+X*s*.782+Y*2.04+Z*.165,Vector3(.071,1.559,.046),COPPER,METAL)
				_panel(p+Y*2.23+Z*.17,.613,.613,BRASS,METAL,.05,Basis(Z,.785))
				_panel(p+Y*2.23+Z*.175,.47,.47,NIGHT,METAL,0.,Basis(Z,.785))
				_star_chart(p-Z*.094,i)
			else:
				for x in [-.61,.61]:
					_box(p+X*x+Y*2.064,Vector3(.035,2.159,.05),COPPER,METAL)
				_box(p+Y*2.65,Vector3(2.119,.047,.079),BRASS,METAL)
				_hit(p+Y*2.154,Vector3(2.432,2.325,.087))
				_panel(p+Y*2.794+Z*.046,.187,.187,GILT,METAL,.16,Basis(Z,.785))
		# Rounded, load-bearing corner shafts with distinct bases and capitals.
		var a := p+X*1.342
		_turn(a,Y,[Vector2(-.04,.318),Vector2(.289,.318),Vector2(.397,.237),Vector2(2.634,.215),Vector2(2.728,.278),Vector2(2.85,.306),Vector2(3.704,.26)],[SLATE,ASH,PALE,BRASS,ASH,SAND],8 if q else 6,ROCK)
		_hit(a+Y*1.81,Vector3(.47,3.72,.47))
		_box(p+Y*3.825,Vector3(2.826,.205,.696),SLATE)
		_box(p+Y*3.946,Vector3(2.857,.057,.735),BRASS,METAL)
		_box(p+Y*4.097,Vector3(2.813,.245,.502),DARK,METAL)
		for s:float in BOTH:
			_box(p+Y*4.098+X*s*.703+Z*.258,Vector3(1.303,.075,.038),COPPER,METAL)
			_box(p+Y*3.862+X*s*1.167-Z*.361,Vector3(.112,.112,.031),GILT,METAL,Basis(Z,.785))
		if i%2: _lantern(a+Y*1.989+Z*.377,ICE)
		if q>0:
			m = fine
			for j in 8:
				_panel(p+Y*4.099+Z*.284+X*(j-3.5)*.298,.048,.155 if j%2 else .098,GILT,METAL,.077)
			m = shell
	_plane()
	# Octagonal sill with continuous floor, then the open split roof.
	_turn(Y*.011,Y,[Vector2(-.032,3.47),Vector2(.005,3.47)],[DARK],8,ROCK,0.,true)
	_dome()
	m = room
	_rose(Vector3(0,.026,-.38),2.52,32)
	_armillary()
	m = shell

func _star_chart(origin:Vector3,index:int) -> void:
	var old := m
	m = room
	var p := origin+Y*2.178
	var previous := Vector3.ZERO
	for j in 8:
		var t := j*1.06+index*.669
		var point := p+X*(-.898+j*.251)+Y*(.433*sin(t)+.169*cos(t*2.27))-Z*.008
		if j>0: _bar(previous,point,.016,GILT,.013,METAL,.23)
		var size := .037 if j%3 else .073
		_panel(point-Z*.011,size,size,ICE if j%2 else PAPER,GLASS,.68,Basis(Y,PI)*Basis(Z,.785))
		previous=point
	if q:
		for j in 21:
			var size := .013+.008*(j%3)
			var spot:=p+X*(.88*sin(j*871.933))+Y*(.893*cos(71.37*j+.49*index))-Z*.004
			_panel(spot,size,size,GILT,GLASS,.37,Basis(Y,PI))
	m = old

func _dome() -> void:
	var p := Y*4.185
	_rim(p,Y,3.538,.493,.194,COPPER,24)
	_rim(p+Y*.104,Y,3.565,.079,.084,GILT,24)
	var count := 24 if q else 16
	var steps := 7 if q else 5
	var gap := 2 if q else 1
	for i in count:
		var a := float(i)*TAU/count
		var b := float(i+1)*TAU/count
		var v := X*sin(a)+Z*cos(a)
		var w := X*sin(b)+Z*cos(b)
		var edge := i in [gap,count-gap,count/2+gap,count/2-gap]
		var closed := i>=gap and i<count-gap and absf(i+.5-count*.5)>gap
		for j in steps:
			var t := float(j)*1.39/steps
			var u := float(j+1)*1.39/steps
			var x0 := p+v*3.382*cos(t)+Y*2.83*sin(t)
			var x1 := p+w*3.382*cos(t)+Y*2.83*sin(t)
			var y0 := p+v*3.382*cos(u)+Y*2.83*sin(u)
			var y1 := p+w*3.382*cos(u)+Y*2.83*sin(u)
			if closed:
				var ink := SLATE.lerp(BLUE,.11*(i%3)+.07*(j%2))
				_quad(x0,x1,y1,y0,ink,TILE)
				_quad(x1,x0,y0,y1,DARK.lerp(SLATE,(i%3)*.1),TILE)
			if i%2==0 or edge:
				var width := .154 if edge else .072
				_bar(x0,y0,width,COPPER if not edge else GILT,width+.035)
			if q and closed and j in [1,3,5]:
				_bar(x0,x1,.026,ASH,.031)
	# Collar of the oculus. No glass cap: the night sky is visible from within.
	_rim(p+Y*2.782,Y,.702,.173,.215,BRASS,20)
	_rim(p+Y*2.922,Y,.668,.067,.095,GILT,20,.17)
	for s:float in BOTH:
		for f:float in BOTH:
			var a := p+Vector3(s*2.423,0,f*2.423)
			_turn(a,Y,[Vector2(-.37,.153),Vector2(.153,.145),Vector2(.368,.066),Vector2(.61,.018)],[DARK,BRASS,GILT],6)
			_pin(a+Y*.315,Y,.092,.13,ICE,6,GLASS,.49)

func _globe(p:Vector3,r:float,ink:Color,lit:float,large:=false) -> void:
	var cuts := 8 if large else 4
	var path := []
	for i in cuts+1:
		var t := lerpf(-1.5,1.5,float(i)/cuts)
		path.append(Vector2(r*sin(t),r*cos(t)))
	_turn(p,Y,path,[ink.darkened(.11),ink,ink.lightened(.11),ink],(16 if q else 12) if large else 8,GLASS,lit,true)

func _armillary() -> void:
	var base := ASTRAL-Y*ASTRAL.y
	var seg := 32 if q else 22
	_turn(base,Y,[Vector2(.011,1.298),Vector2(.117,1.3),Vector2(.155,1.243),Vector2(.233,1.225),Vector2(.305,1.112),Vector2(.397,1.09),Vector2(.416,.912),Vector2(.525,.86),Vector2(.797,.54),Vector2(.861,.52)],[DARK,BRASS,SLATE,GILT,BLUE,BRASS,SLATE,DARK,COPPER],seg,ROCK,0.,true)
	_rim(base+Y*.456,Y,.974,.138,.049,GILT,seg)
	var hull := CylinderShape3D.new()
	hull.radius = 1.335
	hull.height = 3.48
	blocks.append([Transform3D(Basis.IDENTITY,base+Y*1.74),hull])
	# Fixed meridian band on two bearing forks, trunnions and an inclined
	# through-axle. Moving parts are modelled in axle-local coordinates.
	_rim(ASTRAL,Z,1.285,.105,.156,BRASS,seg)
	var axis := Basis(Z,INCLINATION).y
	_pin(ASTRAL,axis,.041,2.59,GILT,10)
	for s:float in BOTH:
		var foot := base+X*s*.904
		var hub := ASTRAL+X*s*1.264
		_bar(foot+Y*.36,hub,.141,BRASS,.176)
		_bar(foot+Y*.37-X*s*.28,hub-Y*.289,.079,COPPER,.092)
		_bar(foot+Y*.372+X*s*.207,hub,.072,GILT,.085)
		_pin(hub,Z,.149,.315,DARK,10)
		_pin(hub+Z*.166,Z,.11,.053,GILT,10)
		_pin(hub+Z*.203,Z,.056,.031,ICE,8,GLASS,.49)
		_pin(ASTRAL+axis*s*1.182,axis,.089,.235,BRASS,10)
		_pin(ASTRAL+axis*s*1.294,axis,.064,.067,PAPER,8,GLASS,.316)
	# Engraved pitch graduations and chambered dial on the north-facing plinth.
	if q:
		for j in 60:
			var t := TAU*float(j)/60.
			var p := ASTRAL+(X*cos(t)+Y*sin(t))*1.231+Z*.082
			_panel(p,.064 if j%5==0 else .03,.019,GILT,METAL,.26,Basis(Z,t))
		for j in 24:
			var t := TAU*float(j)/24.
			_box(base+(Z*cos(t)+X*sin(t))*1.103+Y*.339,Vector3(.092,.048,.027),GILT,METAL,Basis(Y,t))
	m = wheel
	_globe(Vector3.ZERO,.431,BLUE,.345,true)
	for s:float in BOTH:
		_rim(Y*s*.218,Y,.379,.02,.018,GILT,20)
		_pin(Y*s*.464,Y,.069,.11,BRASS)
	_rim(Vector3.ZERO,Y,.449,.039,.037,ICE,seg,.29)
	_rim(Vector3.ZERO,Z,.452,.036,.027,GILT,seg,.107)
	_rim(Vector3.ZERO,X,.452,.036,.027,GILT,seg,.107)
	var tilt := Basis(X,.434)
	_rim(Vector3.ZERO,Y,1.041,.046,.078,COPPER,seg)
	_rim(Vector3.ZERO,tilt.y,.867,.055,.048,GILT,seg,.163)
	_rim(Vector3.ZERO,Z,1.082,.041,.051,GILT,seg,.073)
	_pin(Vector3.ZERO,X,.029,2.134,BRASS)
	for s:float in BOTH:
		_pin(X*s*1.018,X,.051,.114,BRASS)
		_pin(X*s*.842,X,.051,.115,COPPER)
		_globe(Z*s*1.014,.125 if s>0. else .089,LIGHT if s>0. else ICE,.64)
		_globe(tilt.z*s*.845,.083,ICE if s>0. else COPPER,.35)
	m = room

# Floor inlays sit only millimetres above the continuous walkable terrain.
# No invisible steps or raised curbs across either calibration station.
func _rose(p:Vector3,r:float,count:int) -> void:
	for i in count:
		var t:=TAU*float(i)/count
		var u:=TAU*float(i+1)/count
		var a:Vector3 = (Z*cos(t)+X*sin(t))*r
		var b:Vector3 = (Z*cos(u)+X*sin(u))*r
		_tri(p,p+a*.815,p+b*.815,DARK if i%2 else NIGHT,TILE)
		_quad(p+a*.815,p+a*.859,p+b*.859,p+b*.815,GILT,METAL,.05)
		_quad(p+a*.859,p+a*.968,p+b*.968,p+b*.859,BLUE if i%4 else GREEN,TILE)
		_quad(p+a*.968,p+a,p+b,p+b*.968,BRASS,METAL,.049)
		_quad(p+a*.881+Y*.003,p+a*.964+Y*.003,p+a.lerp(b,.098)*.964+Y*.003,p+a.lerp(b,.098)*.881+Y*.003,PALE,METAL)
	for i in 16:
		var t := i*PI/8.
		var a := (Z*cos(t)+X*sin(t))*r
		var tip := p+a*(.784 if i%4==0 else .626 if i%2==0 else .43)+Y*.004
		var left := p+(Z*cos(t-.19635)+X*sin(t-.19635))*r*.268+Y*.004
		var right := p+(Z*cos(t+.19635)+X*sin(t+.19635))*r*.268+Y*.004
		_tri(p+Y*.004,left,tip,GILT if i%2==0 else GREEN,METAL,.05)
		_tri(p+Y*.004,tip,right,COPPER if i%2==0 else BLUE,METAL,.05)
	_pin(p+Y*.005,Y,r*.133,.02,BRASS,16)
	_pin(p+Y*.019,Y,r*.086,.014,ICE,8,GLASS,.25)

func _terrain(x:float,z:float,h:float) -> Vector3:
	var p:Vector3 = at_grade.call(x,z)
	return p+Y*h

func _strip(x0:float,x1:float,z0:float,z1:float,h:float,ink:Color,kind:=METAL,light:=0.) -> void:
	_quad(_terrain(x0,z1,h),_terrain(x1,z1,h),_terrain(x1,z0,h),_terrain(x0,z0,h),ink,kind,light)

func _court() -> void:
	var rows := [-15.,-16.,-16.5,-17.,-17.5,-19.5,-20.,-20.5,-21.,-21.5,-22.,-22.75,-23.5,-24.25,-25.,-25.75,-26.5,-27.25,-28.]
	for j in range(1,rows.size()):
		var a:float = rows[j]
		var b:float = rows[j-1]
		if j==5: continue
		var w := .897 if j<10 else .637
		for s:float in BOTH:
			var x := s*w
			_strip(minf(x,.062*s),maxf(x,.062*s),a+.007,b-.007,.008,ASH if (j+int(s))%3 else SAND,ROCK)
			_strip(x-.073,x+.073,a,b,.011,SLATE,TILE)
			_strip(x-.015,x+.015,a,b,.015,BRASS,METAL,.074)
		_strip(-.065,.065,a,b,.013,Color("5a3e34"))
		_strip(-.0225,.0225,a,b,.017,Color("d59f60"),METAL,.13)
		if j%2==0:
			var p:= _terrain(0.,(a+b)*.5,.023)
			var left:=p-X*.195
			var right:=p+X*.195
			var tip:=_terrain(0.,(a+b)*.5-.227,.023)
			_tri(left,p,tip,GILT,METAL,.13)
			_tri(p,right,tip,BRASS,METAL,.078)
	for s:float in BOTH:
		for i in 10:
			var x0:=minf(s*i,s*(i+1))
			var x1:=x0+1.
			_strip(x0+.008,x1-.008,-19.49,-17.51,.009,SAND if i%3==0 else ASH,ROCK)
			for f:float in BOTH:
				var z := -18.5+f*.899
				_strip(x0,x1,z-.072,z+.072,.013,SLATE,TILE)
				_strip(x0,x1,z-.014,z+.014,.017,BRASS,METAL,.069)
			if not i: continue
			_strip(x0,x1,-18.561,-18.439,.014,JOINT)
			_strip(x0,x1,-18.518,-18.482,.017,BRASS,METAL,.082)
		var x := WEST.x if s<0. else EAST.x
		for j in range(4):
			var z:= -19.5-.5*j
			_strip(x-.864,x+.864,z-.491,z-.008,.01,SAND if j%2==0 else ASH,ROCK)
			for f:float in BOTH:
				var edge := x+.806*f
				_strip(edge-.049,edge+.049,z-.5,z,.013,SLATE,TILE)
				_strip(edge-.012,edge+.012,z-.5,z,.017,GILT,METAL,.08)
			_strip(x-.044,x+.044,z-.5,z,.015,BRASS,METAL,.09)
		_strip(x-.044,x+.044,-19.5,-18.5,.019,BRASS,METAL,.09)
	_rose(_terrain(0.,-18.5,.025),.964,32)
	_rose(_terrain(0.,-28.,.027),.673,24)

# Projected local grains avoid UV discontinuities on mitres and the curved
# roof. Single opaque pass. Low quality skips secondary weathering/noise.
const FINISH := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform bool fine = true;
varying vec3 local;
varying vec3 world;
varying vec3 slab;
void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slab = abs(NORMAL);
}
float grit(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+31.32);
	return fract((v.x+v.y)*v.z);
}
float patina(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(grit(g),grit(g+vec2(1.,0.)),f.x),
	           mix(grit(g+vec2(0.,1.)),grit(g+vec2(1.)),f.x),f.y);
}
void fragment() {
	vec3 ink = COLOR.rgb;
	vec2 panel = slab.y>.67 ? local.xz : (slab.x>slab.z ? local.zy : local.xy);
	float d = max(length(dFdx(local)),length(dFdy(local)));
	float near = 1.-smoothstep(.015,.056,d);
	float stain = .5;
	float grains = .5;
	if(fine) {
		stain = patina(panel*2.13);
		grains = patina(panel*vec2(31.,18.)+stain*2.4);
	}
	float rough = .82;
	float metal = 0.;
	vec3 glow = vec3(0.);
	float edge = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float chatter = (grit(floor(panel*171.))-.5)*near*(1.-smoothstep(.002,.011,d));
	if(UV.x<.5) {
		float grain = sin(local.y*76.+panel.x*.91+stain*4.+grains*1.61);
		ink *= .78+.244*stain+.17*grains+.082*chatter+.04*grain*near;
		ink *= 1.-.164*smoothstep(.72,.96,grains)*near;
	} else if(UV.x<1.5) {
		float verdigris = smoothstep(.62,.85,.67*stain+.33*grains);
		ink = mix(ink,vec3(.164,.35,.321),.35*verdigris);
		ink *= .87+.192*stain+.083*grains+.098*chatter;
		metal = .44;
		rough = .39+.215*verdigris+.06*grains;
		glow = ink*(.082+.102*edge*edge);
	} else if(UV.x<2.5) {
		rough = .225;
		glow = vec3(.12,.106,.08)*edge*edge;
		if(ink.b > ink.r+.145 && UV.y<.37) {
			float weather = smoothstep(.44,.67,stain*.84+grains*.16);
			ink = mix(ink,vec3(.17,.61,.58),weather);
			glow += vec3(.043,.112,.129)*weather;
		}
	} else if(UV.x<3.5) {
		float fibres = sin(panel.y*117.+3.*sin(panel.x*3.1+stain*1.88)+grains*2.01);
		ink *= .79+.291*stain+.12*grains+.091*fibres*near;
		rough = .683;
	} else if(UV.x<4.5) {
		ink *= .839+.146*stain+.162*grains+.155*chatter;
	} else {
		ink *= .74+.332*stain+.16*grains+.096*chatter;
		rough = .58;
	}
	// The lamp pools are fixed to the sconce and archivist's table, so
	// no overlapping shadow maps, point lights or alpha quads are required.
	vec3 p = world-vec3(world.x<0.?-8.1:9.1,1.35,-24.6);
	if(world.z < -20.1 && abs(p.x)<5.) {
		vec3 v = vec3(abs(p.x)-1.265,p.y-1.715,p.z-3.68);
		vec3 a = vec3(abs(p.x)-.993,p.y-2.21,p.z+2.42);
		vec3 b = p-(world.x<0.?vec3(0.,2.08,-.38):vec3(-2.42,1.32,.46));
		vec3 warm = vec3(.57,.247,.074)/(1.+dot(v,v)*4.1);
		warm += vec3(.61,.248,.085)/(1.+dot(a,a)*3.);
		if(world.x>0.) {
			vec3 c = p-vec3(4.29,1.74,.01);
			warm += vec3(.48,.229,.084)/(1.+dot(c,c)*2.1);
		}
		warm += (world.x<0.?vec3(.045,.296,.37):vec3(.72,.36,.15))/(1.+dot(b,b)*1.62);
		glow += warm*(.46+.47*ink);
		ink *= .691+.309*smoothstep(.013,.532,p.y);
	}
	if(!OUTPUT_IS_SRGB) {
		ink = pow(max(ink,vec3(.001)),vec3(2.2));
		glow = pow(max(glow,vec3(.001)),vec3(2.));
	}
	ALBEDO = ink;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = glow+ink*(UV.y+.037);
}
"""

# The archivist's hall is lit through the clerestory. Its eastern wall opens
# into the actual chart bay; the restored-book device occupies (0,0,1.35).
func _archive() -> void:
	_entrance(3.18)
	_solid(Vector3(0,1.857,-3.057),Vector3(6.991,3.8,.275),ASH)
	_solid(Vector3(-3.362,1.857,0),Vector3(.289,3.8,6.27),SAND)
	for s:float in BOTH:
		var x := 2.434*s
		_solid(Vector3(x,1.87,3.18),Vector3(2.139,3.8,.367),SAND)
		_box(Vector3(x,.159,3.21),Vector3(2.146,.372,.482),SLATE)
		_window(Vector3(x,.691,3.377),.607,1.648)
		for f:float in BOTH:
			var p:= Vector3(s*3.397,0,f*3.127)
			_box(p+Y*1.766,Vector3(.434,3.608,.573),ASH)
			_box(p+Y*1.712+Z*f*.239,Vector3(.264,2.683,.169),PALE)
			_box(p+Y*.212,Vector3(.511,.456,.665),SLATE)
			_box(p+Y*3.373,Vector3(.504,.249,.668),SAND)
			_box(p+Y*3.527,Vector3(.515,.064,.683),BRASS,METAL)
			_hit(p+Y*1.75,Vector3(.421,3.54,.552))
		_solid(Vector3(3.362,1.857,s*2.166),Vector3(.289,3.8,1.9),SAND)
		# Wrap exterior masonry courses around the rear and the two long walls.
		for j in 3:
			var y := [.204,.588,3.296][j] as float
			var h := [.407,.099,.098][j] as float
			var tone := SLATE if j==0 else ASH
			_box(Vector3(3.499,y,s*2.166),Vector3(.119,h,1.92),tone)
			if s<0.: _box(Vector3(-3.499,y,0),Vector3(.124,h,6.211),tone)
	_plane(Vector3(3.36,0,0),PI*.5)
	_arch(Y*2.146,1.008,.721,.218,.44,SAND,11 if q else 7,3.828)
	for s:float in BOTH:
		_solid(X*s*1.112+Y*1.065,Vector3(.222,2.211,.436),ASH)
		_box(X*s*1.112+Y*2.1,Vector3(.271,.128,.496),BRASS,METAL)
		_solid(X*s*1.217+Z*.73+Y*1.548,Vector3(.246,3.161,1.521),SAND)
	_solid(Z*1.516+Y*1.534,Vector3(2.706,3.167,.279),ASH)
	_box(Z*.832+Y*3.159,Vector3(2.952,.173,1.954),SLATE)
	_box(Z*.864+Y*3.275,Vector3(2.992,.081,1.947),BRASS,METAL)
	_window(Z*1.673+Y*.675,.707,1.308)
	_plane(Vector3(-3.531,0,0),-PI*.5)
	for j in 3:
		_window(Vector3((j-1)*1.83,.731,0),.562,1.639)
	_plane(Vector3(0,0,-3.215),PI)
	for j in 3:
		_window(Vector3((j-1)*2.13,.731,0),.572,1.639)
	_box(Y*.168,Vector3(6.98,.389,.132),SLATE)
	_plane()
	_archive_roof()
	# Borders screen the seams of the paired walnut boards and frame the
	# bronze chain of folios under the interactive restoration lectern.
	_box(Vector3(.0,-.021,.06),Vector3(6.49,.056,6.17),MAHOGANY,WOOD)
	_box(Vector3(3.931,-.014,0),Vector3(1.621,.041,2.252),OAK,WOOD)
	m=room
	for i in 16:
		var x := (i-7.5)*.406
		var rng := .055*sin(i*1.736)
		_box(Vector3(x,.008,.063),Vector3(.399,.013,6.076),OAK.lerp(MAHOGANY,.51+rng),WOOD)
	_box(Vector3(0,.015,.42),Vector3(2.389,.011,4.92),RED,LINEN)
	for s:float in BOTH:
		_box(Vector3(s*1.121,.023,.42),Vector3(.041,.005,4.894),PAPER,LINEN)
		_box(Vector3(s*.998,.023,.42),Vector3(.041,.005,4.894),DARK,LINEN)
		for j in 16:
			_panel(Vector3(s*1.058,.026,-1.895+.31*j),.063,.063,GILT,LINEN,0.,Basis(X,-PI*.5)*Basis(Z,.785))
	_rose(Vector3(0,.029,-.916),.865,24)
	for s:float in BOTH:
		_lantern(Vector3(s*.993,2.19,-2.311),LIGHT)
		_box(Vector3(s*.993,1.763,-2.694),Vector3(.134,3.495,.391),MAHOGANY,WOOD)
	# Symmetric cases at the back, stepped returns and a working side niche.
	for i in 3:
		_plane(Vector3((i-1)*1.986,0,-2.897))
		_case(i,1.887,5 if i!=1 else 4)
	_plane(Vector3(-3.196,0,1.86),PI*.5)
	_case(3,1.67,4)
	_plane(Vector3(-3.196,0,-1.851),PI*.5)
	_case(4,1.115,4)
	_plane(Vector3(4.715,0,0),-PI*.5)
	_case(5,1.941,3)
	_chart()
	_plane(Vector3(-2.482,0,-.301),PI*.5)
	_work_table()
	_archive_lining()
	_plane()
	m=shell

func _window(p:Vector3,w:float,h:float) -> void:
	_box(p+Y*h*.5,Vector3(w*2.+.159,h,.12),DARK,METAL)
	_panel(p+Y*(h*.51)+Z*.066,w*1.83,h-.207,LIGHT,GLASS,.476)
	var a:=p+X*w+Y*h
	for i in 8:
		var t:=float(i+1)*PI/8.
		var b:=p+X*w*cos(t)+Y*(h+.462*sin(t))
		_tri(p+Y*h+Z*.042,a+Z*.042,b+Z*.042,LIGHT,GLASS,.412)
		if i%2: _bar(p+Y*h+Z*.073,b+Z*.073,.026,BRASS)
		a=b
	_arch(p+Y*h,w,.466,.103,.188,ASH,8)
	_box(p+Z*.043,Vector3(w*2.+.356,.106,.245),ASH)
	_box(p+Y*(h-.059)+Z*.083,Vector3(w*2.+.098,.097,.097),BRASS,METAL)
	_box(p+Y*(h*.49)+Z*.083,Vector3(w*1.921,.045,.073),MAHOGANY,WOOD)
	for j in 3:
		_box(p+X*(j-1)*w*.487+Y*(h*.491)+Z*.081,Vector3(.038,h,.048),MAHOGANY,WOOD)

func _archive_roof() -> void:
	# Two swept slate aprons, copper hip seams and a raised lantern monitor.
	_box(Y*3.797,Vector3(7.478,.188,6.955),SLATE)
	_box(Y*3.913,Vector3(7.619,.075,7.049),BRASS,METAL)
	_box(Y*3.998,Vector3(7.698,.093,7.142),DARK,TILE)
	for side in 4:
		var front := side%2==0
		_plane(Vector3.ZERO,PI*.5*side)
		var u := 3.843 if front else 3.552
		var v := 3.552 if front else 3.843
		var a := 2.588 if front else .846
		var b := .846 if front else 2.588
		var lower := Vector3(-u,4.037,v)
		var upper := Vector3(-a,5.209,b)
		var count:=12 if front else 7
		for i in count:
			var x0:=float(i)/count
			var x1:=float(i+1)/count
			var p0:=lower+X*x0*2.*u
			var p1:=lower+X*x1*2.*u
			var p2:=upper+X*x1*2.*a
			var p3:=upper+X*x0*2.*a
			_quad(p0,p1,p2,p3,SLATE.lerp(NIGHT,.167*(i%3)),TILE)
			if i==0 or q>0 or i%2==0: _bar(p0,p3,.069 if i==0 else .038,COPPER if i==0 else SLATE)
		_box(Vector3(0,5.408,b),Vector3(2.*a,.494,.12),DARK,METAL)
		var bays := 8 if front else 3
		for i in bays:
			var x:=a*(float(2*i+1)/bays-1.)
			_panel(Vector3(x,5.398,b+.065),2.*a/bays-.076,.29,LIGHT if i%3 else PAPER,GLASS,.427)
		_quad(Vector3(-a-.169,5.727,b+.169),Vector3(a+.169,5.727,b+.169),Vector3(a*.749,6.185,0),Vector3(-a*.749,6.185,0),SLATE,TILE)
	_plane()
	_box(Y*5.686,Vector3(5.545,.112,2.055),BRASS,METAL)
	_box(Y*6.159,Vector3(4.174,.125,.129),COPPER,METAL)
	for s:float in BOTH:
		var p := X*s*2.024
		_turn(p,Y,[Vector2(6.131,.133),Vector2(6.298,.122),Vector2(6.448,.042),Vector2(6.69,.019)],[BRASS,DARK,GILT],6)
		_pin(p+Y*6.404,Y,.084,.093,LIGHT,6,GLASS,.356)
	# A projecting pediment over the south door: folded open-book tympanum.
	var e:=Z*3.586+Y*3.969
	_tri(e-X*1.616,e+X*1.616,e+Y*1.006,SLATE,TILE)
	for s:float in BOTH:
		var p:=e+X*s*1.616
		_bar(p,e+Y*1.006,.116,GILT,.163)
		_tri(p-Z*2.467+Y*1.01,p,e+Y*1.006,DARK,TILE)
		_bar(e+Y*.237+Z*.053,e+Y*.42+Z*.053+X*s*.453,.067,PALE)
		_bar(e+Y*.136+Z*.053,e+Y*.207+Z*.053+X*s*.473,.043,BRASS)
	_bar(e+Y*.136+Z*.057,e+Y*.62+Z*.057,.045,GILT)
	_panel(e+Y*.642+Z*.079,.127,.127,LIGHT,GLASS,.405,Basis(Z,.785))
	# Oak ceiling coffers, bearing corbels, suspended bronze reading lamps.
	m = room
	for j in 5:
		var z:= (j-2.)*1.295
		_box(Vector3(0,3.612,z),Vector3(6.604,.181,.159),MAHOGANY,WOOD)
		for s:float in BOTH:
			_bar(Vector3(s*3.236,2.973,z),Vector3(s*2.461,3.61,z),.113,OAK,.149,WOOD)
	for s:float in BOTH:
		_box(Vector3(s*1.754,3.634,0),Vector3(.131,.121,6.09),OAK,WOOD)
		var p:=Vector3(s*1.683,2.876,-.013)
		_pin(p+Y*.385,Y,.018,.789,BRASS,6)
		_turn(p,Y,[Vector2(-.152,.107),Vector2(-.066,.213),Vector2(.074,.224),Vector2(.122,.099)],[PAPER,LIGHT,LIGHT],8,GLASS,.747,true)
		_turn(p,Y,[Vector2(.056,.311),Vector2(.204,.091),Vector2(.234,.068)],[GREEN,BRASS],8,METAL,0.,true)
		_pin(p-Y*.146,Y,.134,.043,BRASS,8)
	m = shell

func _case(number:int,width:float,rows:int) -> void:
	var pitch:=.462
	var height:=.524+rows*pitch
	var half:=width*.5
	_hit(Vector3(0,height*.5,.221),Vector3(width,height,.447))
	_box(Vector3(0,height*.5,.034),Vector3(width,height,.061),MAHOGANY,WOOD)
	_box(Vector3(0,.248,.232),Vector3(width,.477,.428),MAHOGANY,WOOD)
	for s:float in BOTH:
		var x:=s*(half-.052)
		_box(Vector3(x,height*.5,.232),Vector3(.099,height,.425),OAK,WOOD)
		_panel(Vector3(x,height*.505,.447),.033,height*.881,BRASS,METAL)
		_box(Vector3(s*width*.217,.244,.453),Vector3(width*.405,.331,.033),OAK,WOOD)
		_panel(Vector3(s*width*.217,.254,.474),.21,.094,BRASS)
		_panel(Vector3(s*width*.217,.251,.478),.157,.053,PAPER,LINEN)
		_box(Vector3(s*width*.217,.148,.49),Vector3(.167,.028,.044),BRASS,METAL)
	_box(Vector3(0,height+.05,.217),Vector3(width+.064,.083,.51),OAK,WOOD)
	for row in rows+1:
		var y:=.511+row*pitch
		_box(Vector3(0,y,.251),Vector3(width,.053,.426),OAK,WOOD)
		_panel(Vector3(0,y,.467),width-.104,.017,BRASS,METAL)
		if row==rows: break
		var seed_value:=(number*5+row*3)%11
		var x:=-half+.114
		if seed_value in [1,4,8]:
			var stack := 2+seed_value%3
			for i in stack:
				var p:=Vector3(x+.246,.587+row*pitch+i*.091,.275)
				_box(p,Vector3(.429,.08,.314),WREN[(seed_value+i)%8],LINEN,Basis(Y,.039*i))
				_panel(p+Z*(.166+.004*i),.387,.045,PAPER,LINEN)
			x+=.487
		elif seed_value in [2,6]:
			for i in (3 if q else 2):
				var p:=Vector3(x+.073+.161*(i%2)+(.081 if i==2 else 0.),y+.105+(.135 if i==2 else 0.),.274)
				_pin(p,Z,.074,.384,PAPER,7,LINEN)
				_pin(p+Z*.193,Z,.035,.008,OAK,7,WOOD)
			x+=.337
		var j:=0
		while x<half-.209 and j<13:
			var code:=posmod(seed_value+5*j+row*7+number*2,17)
			var w:=minf(.126+.024*(code%5)+(.039 if q==0 else .0),half-.109-x)
			var h:=.271+.0144*(code%9)
			var d:=.271+.017*(code%4)
			var spine:=.409+.01*(code%5)
			var p:=Vector3(x+w*.5,y+.029+h*.5,spine-d*.5)
			var ink:Color=WREN[(code+row)%8]
			_box(p,Vector3(w-.008,h,d),ink,LINEN)
			var front:=p+Z*(d*.5+.003)
			_panel(front+Y*h*.29,w*.763,.018,GILT)
			_panel(front-Y*h*.34,w*.763,.012,GILT)
			if q or code%3==0:
				m=fine
				_panel(front+Y*h*.084,w*.615,h*.229,BRASS if code%3 else PAPER,LINEN)
				if code%2==0:
					_panel(front+Y*h*.084+Z*.003,w*.453,h*.12,ink,LINEN)
				m=room
			x+=w
			j+=1
	if number==1:
		var p := Vector3(0,height+.493,.198)
		_box(p-Z*.036,Vector3(width,.78,.164),DARK,WOOD)
		_rim(p+Z*.113,Z,.332,.036,.058,GILT,18,.091)
		_pin(p+Z*.119,Z,.282,.076,BLUE,18,GLASS,.134)
		for j in 8:
			var t:=j*PI*.25
			_bar(p+Z*.173,p+Z*.173+(X*cos(t)+Y*sin(t))*(.239 if j%2==0 else .167),.028,GILT)
		_pin(p+Z*.181,Z,.073,.053,LIGHT,8,GLASS,.39)
		for s:float in BOTH:
			for j in 3:
				_panel(p+X*(.464+.119*j)*s+Z*.061,.034,.399-.09*j,BRASS,METAL)

func _chart() -> void:
	var p:=Vector3(0,2.424,.174)
	_box(p,Vector3(1.754,.731,.088),MAHOGANY,WOOD)
	_panel(p+Z*.049,1.615,.632,PAPER,LINEN)
	for s:float in BOTH:
		_pin(p+Y*s*.321+Z*.078,X,.062,1.697,PAPER,8,LINEN)
		_pin(p+Y*s*.321+Z*.078,X,.031,1.767,OAK,8,WOOD)
		_rim(p+X*s*.413+Z*.063,Z,.223,.016,.009,COPPER,16)
		_rim(p+X*s*.413+Z*.066,Z,.151,.012,.009,OAK,14)
		_bar(p+X*s*.626+Y*.151+Z*.087,p+X*s*.218-Y*.118+Z*.087,.017,BLUE)
		_pin(p+X*s*.413+Z*.085,Z,.062,.015,RED,8,LINEN)

func _work_table() -> void:
	_hit(Vector3(.0,.454,.012),Vector3(1.916,.905,.921))
	_box(Y*.855,Vector3(1.963,.135,.89),OAK,WOOD)
	_box(Y*.744,Vector3(1.843,.131,.813),MAHOGANY,WOOD)
	_box(Y*.786+Z*.424,Vector3(1.919,.029,.028),BRASS,METAL)
	for s:float in BOTH:
		for f:float in BOTH:
			_box(Vector3(s*.813,.335,f*.338),Vector3(.123,.722,.116),MAHOGANY,WOOD)
			_box(Vector3(s*.813,.119,f*.338),Vector3(.141,.118,.139),BRASS,METAL)
		_box(Vector3(s*.813,.254,0),Vector3(.098,.097,.754),MAHOGANY,WOOD)
	_box(Vector3(0,.253,-.301),Vector3(1.677,.104,.104),MAHOGANY,WOOD)
	# Sloping double-page codex: a real folded spine, individual linework
	# and a wax seal. Brass pen tray and tied historical maps to the right.
	var tilt:=Basis(X,.285)
	_box(Vector3(-.121,.998,-.217),Vector3(.917,.151,.107),OAK,WOOD)
	for s:float in BOTH:
		var b:=tilt*Basis(Z,.101*s)
		var p:=Vector3(-.126+s*.22,1.061,.014)
		_box(p,Vector3(.46,.064,.61),RED,LINEN,b)
		_box(p+b.y*.049,Vector3(.424,.057,.572),PAPER,LINEN,b)
		for j in 8:
			var hit:=p+b.y*.081+b.z*(-.19+.052*j)
			_panel(hit,.311 if j%3 else .211,.012,RED if j==0 else OAK,LINEN,0.,b*Basis(X,-PI*.5))
		if s>0.: _pin(p+b.y*.091+b.z*.221+b.x*.126,b.y,.048,.019,RED,9,LINEN)
	for i in 2:
		var p:=Vector3(.687,.996,.181-i*.139)
		_pin(p,X,.063,.436,PAPER,8,LINEN)
		_pin(p,X,.072,.054,RED,8,LINEN)
		_pin(p+X*.223,X,.033,.016,MAHOGANY,8,WOOD)
	# Curved gooseneck and opal reading lamp.
	var lamp:=Vector3(-.765,.928,-.219)
	_pin(lamp+Y*.033,Y,.165,.066,BRASS,12)
	_bar(lamp,lamp+Y*.506,.041,BRASS)
	_bar(lamp+Y*.506,lamp+Y*.576+Z*.173,.041,BRASS)
	_bar(lamp+Y*.576+Z*.173,lamp+Y*.47+Z*.282,.037,BRASS)
	_turn(lamp+Y*.396+Z*.282,Y,[Vector2(-.058,.159),Vector2(.065,.092),Vector2(.101,.044)],[GREEN,GILT],10,METAL,0.,true)
	_pin(lamp+Y*.311+Z*.282,Y,.106,.084,LIGHT,8,GLASS,.76)

func _archive_lining() -> void:
	# Two matching inner window frames actually line up with the outer ones.
	# The inset alcove receives a lower wainscot, not a second fake doorway.
	for s:float in BOTH:
		_plane(Vector3(2.434*s,0,2.984),PI)
		_window(Y*.691,.607,1.648)
		_plane(Vector3(3.212,0,s*2.081),-PI*.5)
		_box(Y*.368,Vector3(1.698,.739,.072),MAHOGANY,WOOD)
		_box(Y*.746,Vector3(1.701,.07,.138),OAK,WOOD)
		for j in 3:
			_box(Vector3((j-1)*.52,.371,.038),Vector3(.441,.557,.035),OAK,WOOD)
		if q:
			# Cut wool banners. The sand streams downward through a pair of
			# bronze constrictions into the lower half of an hourglass.
			var p:=Y*2.154+Z*.13
			_pin(p+Y*.671,X,.038,1.161,BRASS,8)
			for side:float in BOTH:
				_box(p+X*side*.489+Y*.654-Z*.051,Vector3(.066,.118,.181),COPPER,METAL)
			_panel(p,.856,1.299,RED if s<0. else BLUE,LINEN)
			_tri(p-X*.428-Y*.648,p-Y*.943,p+X*.428-Y*.648,RED if s<0. else BLUE,LINEN)
			for side:float in BOTH:
				_panel(p+Z*.006+X*.371*side,.019,1.281,GILT,LINEN)
				_panel(p+Z*.01+Y*.451*side,.492,.035,GILT)
				_bar(p+Z*.021+X*.218*side-Y*.406,p+Z*.021-X*.218*side+Y*.406,.027,PALE)
			_tri(p+Z*.035,p+X*.134+Y*.259+Z*.035,p-X*.134+Y*.259+Z*.035,LIGHT,METAL,.198)
			_tri(p+Z*.035-Y*.229,p-X*.164-Y*.396+Z*.035,p+X*.164-Y*.396+Z*.035,LIGHT,METAL,.136)
			_panel(p+Z*.038-Y*.134,.019,.259,LIGHT,METAL,.147)
	_plane(Vector3(-3.193,0,-.183),PI*.5)
	# Meridian register in the reading bay: quadrant plate and calendar.
	var c:=Y*2.041+Z*.067
	_box(c,Vector3(1.567,1.308,.121),MAHOGANY,WOOD)
	_panel(c+Z*.072,1.469,1.203,NIGHT,LINEN)
	_rim(c+Z*.082,Z,.528,.046,.054,BRASS,22)
	_pin(c+Z*.082,Z,.421,.041,BLUE,20,GLASS,.11)
	if q:
		for j in 36:
			var t:=TAU*float(j)/36.
			_panel(c+Z*.114+(X*cos(t)+Y*sin(t))*.441,.081 if j%3==0 else .038,.014,GILT,METAL,.132,Basis(Z,t))
		_rim(c+Z*.116,Z,.307,.019,.023,COPPER,22)
		for s:float in BOTH:
			_panel(c+Z*.074+X*s*.621,.035,1.102,BRASS)
			_panel(c+Z*.074+Y*s*.56,1.357,.034,BRASS)
	_bar(c+Z*.134-X*.188-Y*.13,c+Z*.134+X*.342+Y*.239,.034,GILT)
	_pin(c+Z*.162,Z,.071,.061,LIGHT,8,GLASS,.391)
