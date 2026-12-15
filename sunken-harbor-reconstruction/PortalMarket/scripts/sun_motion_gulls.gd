extends RefCounted
## Silver gulls. One opaque articulated wing mesh, local wind, staggered
## flight lanes. Heights exclude rigging, tidal buildings and lantern glass.
const WINGS:=preload("res://scripts/sun_motion_wings.gdshader")
const COUNTS:=[3,5,8]
# Centre, extents, angular speed, phase, scale. No one steers by collisions.
const FLIGHTS:=[
	[Vector3(.3,8.94,-12.62),Vector2(9.25,2.77), .55,-1.87,1.07],
	[Vector3(.41,6.13,6.72),Vector2(11.21,2.12),-.51,2.44,.85],
	[Vector3(16.7,8.41,-22.82),Vector2(6.91,5.33),.68,.17,1.04],
	[Vector3(-17.96,11.48,-.42),Vector2(8.32,6.61),-.59,.46,1.03],
	[Vector3(-.18,10.83,-17.13),Vector2(11.72,4.72),.47,-1.61,.94],
	[Vector3(-.83,8.98,5.31),Vector2(14.26,2.14),.46,.90,1.01],
	[Vector3(5.26,13.28,-10.61),Vector2(17.92,10.46),-.39,3.58,.81],
	[Vector3(4.23,10.02,-24.89),Vector2(9.41,4.39),.68,2.15,1.10]
]
const COAST:=Color("e8e9dc")
const BELLY:=Color("d5dacd")
const MANTLE:=Color("8699a8")
const TIPS:=Color("34465c")
const FEET:=Color("cd7843")
const EYE:=Color("17232a")
var root:MultiMeshInstance3D
var _flock:MultiMesh
var _wings:ShaderMaterial
var _n:=0
var _places:=PackedVector3Array()
var _phase:=0.
var _flap:=0.

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color,feather:=false)->void:
	var normal:Vector3=(c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c]:
		st.set_color(col)
		st.set_normal(normal)
		st.set_uv(Vector2(clampf((absf(p.x)-.046)/.735,0.,1.),clampf((.16+p.z)*3.,0.,1.)) if feather else Vector2.ZERO)
		st.add_vertex(p)

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,feather:=false)->void:
	_tri(st,a,b,c,col,feather)
	_tri(st,c,d,a,col,feather)

static func _cross_section(c:Vector4,theta:float)->Vector3:
	return Vector3(c.x*sin(theta),c.y+c.w*cos(theta),c.z)

static func _loft()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Continuous tapered chest, neck, brow and beak. Local forward is -Z.
	var stations:=[Vector4(.004,.031,-.338,.003),Vector4(.020,.046,-.286,.017),Vector4(.032,.045,-.237,.026),Vector4(.053,.053,-.195,.052),Vector4(.049,.040,-.139,.054),Vector4(.078,.001,-.046,.074),Vector4(.061,.0,.085,.048),Vector4(.038,.004,.17,.021)]
	for k in range(stations.size()-1):
		for i in 7:
			var t0:=float(i)*TAU/7.
			var t1:=float(i+1)*TAU/7.
			var a:=_cross_section(stations[k],t0)
			var b:=_cross_section(stations[k],t1)
			var c:=_cross_section(stations[k+1],t1)
			var d:=_cross_section(stations[k+1],t0)
			var col:=Color("e59832") if k<2 else (MANTLE if (k>=4 and (i==0 or i==6)) else (BELLY if i in [2,3,4] else COAST))
			_quad(st,a,b,c,d,col)
	for s:float in [-1.,1.]:
		# Slit pupil, ruddy tarsi, white rectrices and charcoal-flecked tips.
		_tri(st,Vector3(s*.052,.068,-.203),Vector3(s*.052,.051,-.198),Vector3(s*.052,.063,-.185),EYE)
		_tri(st,Vector3(s*.034,-.029,.076),Vector3(s*.038,-.013,.206),Vector3(s*.012,-.021,.151),FEET)
		_quad(st,Vector3(0,.015,.091),Vector3(s*.039,.009,.10),Vector3(s*.115,.022,.263),Vector3(.0,.021,.284),COAST)
		# Swept leading edge and three-dimensional section through the fold.
		var arc:=[Vector4(.046,.031,-.081,.095),Vector4(.143,.067,-.072,.141),Vector4(.321,.116,-.107,.127),Vector4(.432,.109,-.111,.112),Vector4(.58,.053,-.049,.116),Vector4(.674,.004,.024,.135)]
		for i in range(arc.size()-1):
			var u:Vector4=arc[i]
			var v:Vector4=arc[i+1]
			var nose:=Vector3(u.x*s,u.y,u.z)
			var lip:=Vector3(v.x*s,v.y,v.z)
			var tip:=Vector3(v.x*s,v.y-.048,v.w)
			var rear:=Vector3(u.x*s,u.y-.048,u.w)
			var ridge:=nose.lerp(rear,.34)+Vector3.UP*.024
			var next:=lip.lerp(tip,.34)+Vector3.UP*.024
			_quad(st,nose,lip,next,ridge,MANTLE if i<4 else TIPS,true)
			_quad(st,ridge,next,tip,rear,Color("c4cfcf") if i<4 else Color("7a8896"),true)
			_tri(st,rear,tip,tip.lerp(rear,.46)+Vector3(0,-.01,.025),COAST,true)
		for i in 4:
			var t:=float(i)/3.
			var pin:=Vector3(s*(.605+.039*t),.017-.05*t,.031+.072*t)
			var tip:=Vector3(s*(.793-.114*t),-.064-.017*t,.11+.135*t)
			_tri(st,pin+Vector3(0,.016,-.04),tip,pin+Vector3(0,-.018,.038),TIPS,true)
			_tri(st,tip.lerp(pin,.14)+Vector3(0,.006,-.006),tip,tip.lerp(pin,.17)+Vector3(0,-.005,.011),COAST,true)
	st.index()
	return st.commit()

func mount(parent:Node3D,tier:int)->void:
	_flock=MultiMesh.new()
	_flock.transform_format=MultiMesh.TRANSFORM_3D
	# GL compatibility multiplies mesh COLOR by the per-instance attribute;
	# specify neutral tint explicitly rather than relying on the default.
	_flock.use_colors=true
	_flock.use_custom_data=true
	_flock.mesh=_loft()
	_flock.instance_count=FLIGHTS.size()
	_places.resize(FLIGHTS.size())
	for i in FLIGHTS.size():
		_flock.set_instance_color(i,Color.WHITE)
		_flock.set_instance_custom_data(i,Color(fposmod(i*.417+.127,1.),fposmod(i*.754+.34,1.),fposmod(i*.239+.126,1.),1.))
	_flock.custom_aabb=AABB(Vector3(-29.,3.,-34.),Vector3(57.,14.,49.))
	_wings=ShaderMaterial.new()
	_wings.shader=WINGS
	_wings.resource_name="Морская чайка / пепельная мантия"
	root=MultiMeshInstance3D.new()
	root.name="SilverWings"
	root.multimesh=_flock
	root.material_override=_wings
	root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(root)
	grade(tier)
	move(0.,.28,0.)

func grade(tier:int)->void:
	_n=COUNTS[clampi(tier,0,2)]
	_flock.visible_instance_count=_n

func move(dt:float,wind:float,storm:float)->void:
	_phase+=dt*(.91+wind*.16+storm*.13)
	_flap+=dt
	_wings.set_shader_parameter(&"seconds",_flap)
	_wings.set_shader_parameter(&"weather",wind*.60+storm*.40)
	for i in _n:
		var row:Array=FLIGHTS[i]
		var c:Vector3=row[0]
		var r:Vector2=row[1]
		var velocity:float=row[2]
		var t:float=_phase*velocity+row[3]
		var h:=sin(t)
		var k:=cos(t)
		var rising:=.51*sin(t*2.0+i*.94)+.17*h
		var p:=c+Vector3(r.x*k,rising,r.y*h)
		var tangent:=velocity*Vector3(-r.x*h,1.02*cos(t*2.0+i*.94)+.17*k,r.y*k)
		var attitude:=Basis.looking_at(tangent,Vector3.UP)
		var bank:=-signf(velocity)*(.128+.36*k*k)+.08*sin(t*3.)+.067*storm*sin(t*4.8+i)
		attitude=attitude*Basis(Vector3.BACK,bank)
		_flock.set_instance_transform(i,Transform3D(attitude.scaled_local(Vector3.ONE*float(row[4])),p))
		_places[i]=p

func nearest(p:Vector3)->Vector3:
	var best:=INF
	var result:=Vector3.INF
	for i in _n:
		var d:=p.distance_squared_to(_places[i])
		if d<best:
			best=d
			result=_places[i]
	return result
