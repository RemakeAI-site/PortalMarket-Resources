extends RefCounted

## West: the pendulum hall, two real entrances under a ribbed lantern vault.
## East: the horologist's lane, with a working bay under the inhabited floors.
## All positions in the builders are measured from the level of the two sills.
## The terrain already owns the actual walkable surface; no duplicate floor body.
const SITE := [&"PendulumGallery",&"DialQuarter"]
const PINS := [Vector2(-17.8,-1.8),Vector2(18.,-.5)]
const GROUP := &"ChronosCity"
const SEGMENTS := [&"LoadBearing",&"Joinery",&"Inlays"]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIDE := [-1.,1.]
const ROCK := 0.
const METAL := 1.
const GLASS := 2.
const WOOD := 3.
const ASHLAR := 4.
const FLOOR := 5.
const LIME := Color("ded0ad")
const CREAM := Color("f5e1bd")
const GREY := Color("a99b87")
const BASE := Color("70635c")
const SLATE := Color("3c4651")
const IRON := Color("272f39")
const EDGE := Color("515c63")
const DARK := Color("1c212c")
const BRONZE := Color("705041")
const RUB := Color("a3744c")
const GOLD := Color("d6a467")
const GILT := Color("f0c77a")
const TEAL := Color("326063")
const VERDE := Color("497776")
const SHADE := Color("263844")
const INK := Color("1d3440")
const OAK := Color("8d513a")
const WALNUT := Color("593527")
const RED := Color("a1543c")
const LIGHT := Color("ffe6ad")
const HONEY := Color("ffbf64")
const AMBER := Color("d48947")
const SKY := Color("74a5a7")
const LOW := Color("36586a")
const DOCK := 4.18
const FRONT := 5.13
const REAR := -2.80
const CENTER := (FRONT+REAR)*.5
const LENGTH := FRONT-REAR

# Author faces counterclockwise and submit clockwise indices to Godot.
# UV.x is a physical finish (cut stone, patinated metal, leadlight, timber...);
# UV.y is local self-light. All finishes share a single opaque shader.
class Sheet:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var tags := PackedVector2Array()
	var idx := PackedInt32Array()
	func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ink:Color,tag:Vector2) -> void:
		var j:=verts.size()
		var n:=(b-a).cross(c-a).normalized()
		verts.append(a);verts.append(b);verts.append(c);verts.append(d)
		for i in 4:
			cols.append(ink);norms.append(n);tags.append(tag)
		idx.append(j);idx.append(j+2);idx.append(j+1)
		idx.append(j);idx.append(j+3);idx.append(j+2)
	func tri(a:Vector3,b:Vector3,c:Vector3,ink:Color,tag:Vector2) -> void:
		var j:=verts.size()
		var n:=(b-a).cross(c-a).normalized()
		verts.append(a);verts.append(b);verts.append(c)
		for i in 3:
			cols.append(ink);norms.append(n);tags.append(tag)
		idx.append(j);idx.append(j+2);idx.append(j+1)
	func cook() -> ArrayMesh:
		if verts.is_empty():return null
		var pack:=[]
		pack.resize(Mesh.ARRAY_MAX)
		pack[Mesh.ARRAY_VERTEX]=verts
		pack[Mesh.ARRAY_COLOR]=cols
		pack[Mesh.ARRAY_NORMAL]=norms
		pack[Mesh.ARRAY_TEX_UV]=tags
		pack[Mesh.ARRAY_INDEX]=idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pack)
		return mesh

static var stock := []
static var ink_shader:Shader
var shell:=Sheet.new()
var trim:=Sheet.new()
var fine:=Sheet.new()
var m:=shell
var hits:=[]
var basis:=Basis.IDENTITY
var offset:=Vector3.ZERO

static func build(root:Node3D,at:Callable,q:int) -> void:
	if not is_instance_valid(root) or not at.is_valid() or root.has_node(NodePath(GROUP)):return
	var group:=Node3D.new()
	group.name=GROUP
	root.add_child(group)
	if stock.is_empty():
		for i in 2:
			var drafter = new()
			stock.append(drafter._compile(i))
	if not ink_shader:
		ink_shader=Shader.new()
		ink_shader.code=PAINT
	var mat:=ShaderMaterial.new()
	mat.resource_name="Chronos · limestone, leaded glass and bronze"
	mat.shader=ink_shader
	for i in 2:
		var place:=StaticBody3D.new()
		place.name=SITE[i]
		var pin:Vector2=PINS[i]
		place.position=at.call(pin.x,pin.y)
		place.collision_layer=1
		place.collision_mask=0
		group.add_child(place)
		if i==0:
			var anchor:=Node3D.new()
			anchor.name="PendulumAnchor"
			place.add_child(anchor)
		for k in 3:
			if not stock[i][k]:continue
			var skin:=MeshInstance3D.new()
			skin.name=SEGMENTS[k]
			skin.mesh=stock[i][k]
			skin.material_override=mat
			place.add_child(skin)
		for hit in stock[i][3]:
			var block:=CollisionShape3D.new()
			block.shape=BoxShape3D.new()
			block.shape.size=hit[1]
			block.transform=Transform3D(hit[2],hit[0])
			place.add_child(block)
	quality(null,root,q)

static func quality(_app,root:Node3D,q:int) -> void:
	var city:=root.get_node_or_null(NodePath(GROUP))
	if not city:return
	q=clampi(q,0,2)
	for site in city.get_children():
		for k in 3:
			var b:=site.get_node_or_null(NodePath(SEGMENTS[k])) as MeshInstance3D
			if not b:continue
			b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k==0 and q>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k==0:
				b.material_override.set_shader_parameter(&"fine",q>0)
			else:
				b.visibility_range_end=[16.,22.,32.][q] if k==1 else [10.,13.,18.][q]
				b.visibility_range_end_margin=1.1

func _compile(i:int) -> Array:
	if i==0:
		_gallery()
	else:
		_quarter()
	return [shell.cook(),trim.cook(),fine.cook(),hits]

func _frame(p:=Vector3.ZERO,yaw:=0.) -> void:
	basis=Basis(Y,yaw)
	offset=p

func _wall(p:Vector3,d:Vector3) -> void:
	hits.append([basis*p+offset,d,basis])

func _box(p:Vector3,d:Vector3,c:Color,k:=ROCK,l:=0.,r:=Basis.IDENTITY)->void:
	var v:=basis*p+offset
	var b:=basis*r
	var x:=b.x*d.x*.5
	var y:=b.y*d.y*.5
	var z:=b.z*d.z*.5
	var t:=Vector2(k,l)
	var a:=v-x-y-z
	var e:=v+x-y-z
	var f:=v+x-y+z
	var h:=v-x-y+z
	var dy:=y*2.
	m.face(h,f,f+dy,h+dy,c,t)
	m.face(e,a,a+dy,e+dy,c,t)
	m.face(a,h,h+dy,a+dy,c.darkened(.04),t)
	m.face(f,e,e+dy,f+dy,c.darkened(.04),t)
	m.face(a+dy,h+dy,f+dy,e+dy,c.lightened(.045),t)
	m.face(a,e,f,h,c.darkened(.25),t)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,d:=0.,k:=METAL,l:=0.)->void:
	var z:=(b-a).normalized()
	var x:=(Y if absf(z.y)<.98 else Z).cross(z).normalized()
	_box((a+b)*.5,Vector3(w,d if d>0. else w,a.distance_to(b)),c,k,l,Basis(x,z.cross(x),z))

# Front-only embossed panels, flush inlays and lacquered strokes.
func _panel(p:Vector3,w:float,h:float,c:Color,k:=METAL,l:=0.,roll:=0.)->void:
	var a:=offset+basis*p
	var x:=basis*Vector3(cos(roll),sin(roll),0.)*(w*.5)
	var y:=basis*Vector3(-sin(roll),cos(roll),0.)*(h*.5)
	m.face(a-x-y,a+x-y,a+x+y,a-x+y,c,Vector2(k,l))

func _stripe(a:Vector3,b:Vector3,w:float,c:Color,k:=METAL,l:=0.)->void:
	_panel((a+b)*.5,a.distance_to(b),w,c,k,l,atan2(b.y-a.y,b.x-a.x))

func _floor(p:Vector3,wh:Vector2,c:Color,k:=METAL,roll:=0.) -> void:
	var a:=offset+basis*p
	var x:=basis*Vector3(cos(roll),0.,sin(roll))*(wh.x*.5)
	var z:=basis*Vector3(-sin(roll),0.,cos(roll))*(wh.y*.5)
	m.face(a-x-z,a-x+z,a+x+z,a+x-z,c,Vector2(k,0.))

# Extrude an arc of an elliptic annulus along local Z. For the barrel the
# extrusion runs the entire length, so the underside is a real vaulted ceiling.
func _band(p:Vector3,rx:float,ry:float,w:float,depth:float,col:Color,k:=METAL,n:=20,start:=0.,arc:=PI,l:=0.,stones:=false) -> void:
	var cr:=offset+basis*p
	var r:=basis.x
	var norm:=basis.z*depth*.5
	var tag:=Vector2(k,l)
	for i in n:
		var gap:=.006 if stones else 0.
		var a:=start+arc*float(i)/n+gap
		var b:=start+arc*float(i+1)/n-gap
		var c:=col.darkened([.07,.025,.11,.015][i%4]) if stones else col
		var pa:=cr+r*cos(a)*rx+Y*sin(a)*ry
		var pb:=cr+r*cos(b)*rx+Y*sin(b)*ry
		var ia:=pa-(r*cos(a)+Y*sin(a))*w
		var ib:=pb-(r*cos(b)+Y*sin(b))*w
		m.face(pa+norm,pb+norm,ib+norm,ia+norm,c,tag)
		m.face(ia-norm,ib-norm,pb-norm,pa-norm,c,tag)
		m.face(pa-norm,pb-norm,pb+norm,pa+norm,c.lightened(.035),tag)
		m.face(ia+norm,ib+norm,ib-norm,ia-norm,c.darkened(.12),tag)
		if stones or (i==0 and arc<TAU-.001):
			m.face(ia-norm,pa-norm,pa+norm,ia+norm,c.darkened(.32),tag)
		if stones or (i==n-1 and arc<TAU-.001):
			m.face(pb-norm,ib-norm,ib+norm,pb+norm,c.darkened(.32),tag)

func _disc(p:Vector3,rx:float,ry:float,c:Color,k:=METAL,l:=0.,n:=20,start:=0.,arc:=TAU) -> void:
	var ctr:=offset+basis*p
	var a:=ctr+basis.x*cos(start)*rx+Y*sin(start)*ry
	for i in n:
		var t:=start+arc*float(i+1)/n
		var b:=ctr+basis.x*cos(t)*rx+Y*sin(t)*ry
		m.tri(ctr,a,b,c,Vector2(k,l))
		a=b

func _face_ring(p:Vector3,r:float,w:float,c:Color,n:=32,l:=0.)->void:
	var ctr:=offset+basis*p
	var a:=basis.x
	for i in n:
		var t:=TAU*float(i+1)/n
		var b:=basis.x*cos(t)+Y*sin(t)
		m.face(ctr+a*r,ctr+b*r,ctr+b*(r-w),ctr+a*(r-w),c,Vector2(METAL,l))
		a=b

func _turned(p:Vector3,path:Array,col:Array,n:=8,k:=METAL,l:=0.) -> void:
	var ctr:=offset+basis*p
	var a:=basis.x
	for i in n:
		var t:=TAU*float(i+1)/n
		var b:=basis.x*cos(t)-basis.z*sin(t)
		for j in range(1,path.size()):
			var f:Vector2=path[j-1]
			var g:Vector2=path[j]
			var s:=ctr+Y*f.x
			var e:=ctr+Y*g.x
			var tone:Color=col[(j-1)%col.size()]
			m.face(s+a*f.y,s+b*f.y,e+b*g.y,e+a*g.y,tone,Vector2(k,l))
		a=b

# A continuous wall from an elliptical opening up to a horizontal cornice.
func _spandrel(p:Vector3,rx:float,ry:float,h:float,d:float,col:Color,n:=18)->void:
	var ctr:=offset+basis*p
	var z:=basis.z*d*.5
	var a:=ctr+basis.x*rx
	var tag:=Vector2(ASHLAR,0.)
	for i in n:
		var t:=PI*float(i+1)/n
		var b:=ctr+basis.x*rx*cos(t)+Y*ry*sin(t)
		var ga:=Vector3(a.x,ctr.y+h,a.z)
		var gb:=Vector3(b.x,ctr.y+h,b.z)
		m.face(a+z,ga+z,gb+z,b+z,col,tag)
		m.face(b-z,gb-z,ga-z,a-z,col,tag)
		m.face(b+z,b-z,a-z,a+z,GREY,tag)
		a=b

func _lamp(p:Vector3,scale:=1.)->void:
	var last:=m
	m=trim
	_box(p-Z*.125*scale,Vector3(.32,.54,.128)*scale,BRONZE,METAL)
	_box(p-Z*.211*scale,Vector3(.42,.69,.07)*scale,IRON,METAL)
	m=shell
	_turned(p,[Vector2(-.227,.123)*scale,Vector2(-.155,.177)*scale,Vector2(.192,.177)*scale,Vector2(.242,.148)*scale],[AMBER,LIGHT,HONEY],8,GLASS,.72)
	m=trim
	_turned(p,[Vector2(-.358,.066)*scale,Vector2(-.268,.21)*scale,Vector2(-.231,.168)*scale],[IRON,RUB],8)
	_turned(p,[Vector2(.231,.168)*scale,Vector2(.268,.21)*scale,Vector2(.358,.066)*scale],[RUB,IRON],8)
	for s:float in SIDE:
		_box(p+X*.126*s*scale+Z*.126*scale,Vector3(.027,.495,.026)*scale,IRON,METAL)
	_box(p-Y*.362*scale,Vector3(.116,.148,.116)*scale,GOLD,METAL,.11,Basis(Z,PI*.25))
	m=last

func _gallery() -> void:
	# Two longitudinal scores lead to the calibration scale below the bobs.
	m=shell
	_box(Vector3(0.,-.072,CENTER),Vector3(8.42,.172,LENGTH+.42),SLATE,FLOOR)
	for side:float in SIDE:
		_floor(Vector3(side*3.59,.018,CENTER),Vector2(.67,LENGTH+.26),GREY,FLOOR)
		_floor(Vector3(side*3.15,.019,CENTER),Vector2(.081,LENGTH+.26),RUB)
		_floor(Vector3(side*2.995,.019,CENTER),Vector2(.026,LENGTH+.26),GOLD)
		_floor(Vector3(side*1.16,.019,3.658),Vector2(.037,3.16),GOLD)
		_floor(Vector3(side*1.16,.021,5.148),Vector2(.169,.169),RUB,METAL,.78539)
		_floor(Vector3(side*1.16,.024,5.148),Vector2(.084,.084),GOLD,METAL,.78539)
	for i in 64:
		var t:=TAU*float(i)/64
		var r:=Vector3(cos(t),0.,sin(t))
		_floor(r*2.383+Y*.022,Vector2(.084,.238),DARK,METAL,t)
		_floor(r*2.372+Y*.025,Vector2(.034,.233),RUB,METAL,t)
		if i%2==0:
			_floor(r*2.185+Y*.026,Vector2(.30 if i%8==0 else .118,.042),GOLD if i%8==0 else RUB,METAL,t)
		if i%8==0:
			_floor(r*1.922+Y*.025,Vector2(.146,.146),GOLD,METAL,t+PI*.25)
	_floor(Vector3(0.,.022,5.239),Vector2(7.23,.063),RUB)
	_floor(Vector3(0.,.018,5.322),Vector2(7.25,.098),BRONZE)
	for s:float in SIDE:
		_floor(Vector3(.0,.026,.148*s),Vector2(3.21,.042),RUB)
		_floor(Vector3(s*1.644,.027,.0),Vector2(.053,.352),RUB)
	# A flush wind rose marks the actual pivot datum.
	m=trim
	for i in 8:
		var t:=TAU*float(i)/8.
		var v:=X*cos(t)+Z*sin(t)
		var h:=X*sin(t)-Z*cos(t)
		var c:=Y*.031
		var point:=c+v*(1.346 if i%2==0 else .798)
		var waist:=c+v*.338
		m.tri(c,point,waist+h*.116,GOLD,Vector2(METAL,.012))
		m.tri(c,waist-h*.116,point,BRONZE,Vector2(METAL,0.))
	for i in 16:
		var t:=TAU*float(i)/16.
		var a:=X*cos(t)+Z*sin(t)
		var b:=X*cos(t+PI*.125)+Z*sin(t+PI*.125)
		m.tri(Y*.037,Y*.037+b*.191,Y*.037+a*.191,DARK,Vector2(METAL,0.))
		m.tri(Y*.04,Y*.04+b*.131,Y*.04+a*.131,RUB,Vector2(METAL,0.))
	m=shell
	for sx:float in SIDE:
		for z:float in [REAR,0.,FRONT]:
			_column(sx*DOCK,z)
		_box(Vector3(sx*DOCK,6.87,CENTER),Vector3(.66,.36,LENGTH+.85),IRON,METAL)
		_box(Vector3(sx*DOCK,7.088,CENTER),Vector3(.81,.133,LENGTH+1.01),RUB,METAL)
		_box(Vector3(sx*DOCK,7.178,CENTER),Vector3(.85,.093,LENGTH+.94),CREAM)
		_box(Vector3(sx*DOCK,5.27,CENTER),Vector3(.55,.186,LENGTH+.39),LIME)
		_box(Vector3(sx*DOCK,5.445,CENTER),Vector3(.61,.163,LENGTH+.39),BRONZE,METAL)
		for z:float in [REAR*.5,FRONT*.5]:
			_clerestory(Vector3(sx*DOCK,5.51,z),absf(z)*2.-.49,1.21,true)
	# Hall wall, including the 27 cm relief of the separate gear mounting.
	_box(Vector3(-4.18,2.566,CENTER),Vector3(.42,5.3,LENGTH),LIME,ASHLAR)
	_box(Vector3(-4.18,.19,CENTER),Vector3(.57,.48,LENGTH),BASE)
	_box(Vector3(-4.18,.457,CENTER),Vector3(.615,.076,LENGTH),RUB,METAL)
	_wall(Vector3(-4.23,1.92,CENTER),Vector3(.58,4.145,LENGTH))
	_wall(Vector3(-3.835,2.355,2.65),Vector3(.271,1.552,3.82))
	# Blind arches relieve the exterior reverse; the inside retains a flat
	# rectangular plinth for the geared mechanism at x = -3.970.
	_frame(Vector3(-4.39,0.,0.),-PI*.5)
	for j in 3:
		_window(Vector3(-1.43+j*2.59,.77,0.),1.79,3.35,j!=1)
	_frame(Vector3(-3.97,0.,0.),PI*.5)
	_window(Vector3(1.40,.77,0.),1.62,3.23,false)
	_frame(Vector3(DOCK,0.,0.),PI*.5)
	# Passage on the town side faces +X. The narrow bay opens into the
	# same gallery north of the truss; no invisible wall across either path.
	_passage(-FRONT*.5,2.295,2.70,2.14,5.25)
	_passage(-REAR*.5,1.125,3.37,1.20,5.25)
	_frame()
	# Front and rear use the same vault profile. At the rear a deep, luminous
	# screen creates contrast behind the pendulums without coplanar overlays.
	_frame(Vector3(0.,0.,FRONT))
	_passage(0.,3.785,3.247,3.366,7.08)
	for s:float in SIDE:
		_box(Vector3(s*3.85,1.585,0.),Vector3(.34,3.42,.543),LIME,ASHLAR)
		_box(Vector3(s*3.85,1.417,.315),Vector3(.106,2.53,.125),BRONZE,METAL)
		_lamp(Vector3(s*4.18,2.437,.59),1.275)
	_fan(Vector3(0.,7.174,.025),4.09,2.375)
	_frame(Vector3(0.,0.,REAR))
	_box(Vector3(0.,3.47,0.),Vector3(8.34,7.147,.378),GREY,ASHLAR)
	_wall(Vector3(0.,2.55,0.),Vector3(8.43,5.35,.405))
	_box(Vector3(0.,.464,.093),Vector3(7.98,1.023,.398),SLATE,ASHLAR)
	_box(Vector3(0.,.977,.135),Vector3(8.15,.139,.487),RUB,METAL)
	_box(Vector3(0.,1.069,.145),Vector3(8.21,.083,.50),CREAM)
	_box(Vector3(0.,5.38,.118),Vector3(8.16,.23,.37),BRONZE,METAL)
	for i in 3:
		_window(Vector3((i-1)*2.46,1.21,.198),2.017,3.98,i==1)
		_lamp(Vector3((i-1)*2.46,5.932,.46),.95)
	_fan(Vector3(0.,7.174,.025),4.09,2.375)
	_frame(Vector3(0.,0.,REAR),PI)
	for i in 4:
		_window(Vector3((i-1.5)*1.955,.912,.19),1.501,3.697,i%2==0)
	_box(Vector3(0.,.412,.077),Vector3(8.18,.889,.496),BASE,ASHLAR)
	_box(Vector3(0.,.911,.109),Vector3(8.24,.124,.547),LIME)
	_box(Vector3(0.,5.087,.133),Vector3(8.14,.201,.451),BRONZE,METAL)
	for i in 3:_clerestory(Vector3((i-1)*2.451,5.527,.226),2.171,1.12,false)
	_frame()
	_vault()
	_crossbeam()

func _column(x:float,z:float) -> void:
	var p:=Vector3(x,0.,z)
	m=shell
	_wall(p+Y*2.05,Vector3(.811,4.45,.81))
	_box(p+Y*.127,Vector3(.93,.387,.91),SLATE)
	_box(p+Y*.388,Vector3(.836,.141,.825),GREY)
	_box(p+Y*.50,Vector3(.745,.099,.744),BRONZE,METAL)
	_box(p+Y*2.526,Vector3(.695,3.99,.692),LIME,ASHLAR)
	_box(p+Y*5.599,Vector3(.576,2.226,.579),SLATE,METAL)
	_box(p+Y*6.626,Vector3(.81,.321,.816),GREY)
	m=trim
	for i in 4:
		var theta:=i*PI*.5
		var r:=Basis(Y,theta)
		_box(p+Y*2.544+r.z*.347,Vector3(.252,3.794,.073),BASE,METAL,0.,r)
		_box(p+Y*2.545+r.z*.39,Vector3(.106,3.504,.035),RUB,METAL,0.,r)
		_box(p+Y*5.61+r.z*.292,Vector3(.091,1.662,.074),GOLD,METAL,0.,r)
		_box(p+Y*1.258+r.z*.42,Vector3(.16,.16,.061),GILT,METAL,.03,r*Basis(Z,.78539))
	for y:float in [.669,3.252,4.454,6.405]:
		_box(p+Y*y,Vector3(.76,.089,.758),BRONZE,METAL)
		_box(p+Y*(y+.047),Vector3(.766,.022,.764),GOLD,METAL)
	m=shell
	if z!=0.:
		# Hip finials, not freestanding towers.
		_box(p+Y*7.31,Vector3(.666,.405,.665),SLATE,METAL)
		_box(p+Y*7.554,Vector3(.76,.112,.756),GOLD,METAL)
		_turned(p,[Vector2(7.588,.328),Vector2(7.812,.314),Vector2(8.35,.092),Vector2(8.518,.14),Vector2(8.977,.014)],[BRONZE,TEAL,RUB,GOLD],8)

func _passage(cx:float,r:float,h:float,ry:float,top:float) -> void:
	m=shell
	var ct:=Vector3(cx,h,0.)
	_spandrel(ct,r,ry,top-h,.423,LIME)
	_band(ct,r+.10,ry+.10,.228,.538,GREY,ROCK,20)
	_band(ct,r-.094,ry-.094,.089,.534,BRONZE,METAL,20)
	for side:float in SIDE:
		_box(Vector3(cx+r*side,h*.5,0.),Vector3(.333,h,.45),LIME,ASHLAR)
		_box(Vector3(cx+(r-.159)*side,h*.5,0.),Vector3(.091,h,.501),BRONZE,METAL)
		_wall(Vector3(cx+(r-.059)*side,h*.5,0.),Vector3(.31,h,.496))
	m=trim
	for side:float in SIDE:
		_band(ct+Z*.291*side,r+.169,ry+.169,.271,.101,CREAM,ROCK,20,0.,PI,0.,true)
		_band(ct+Z*.336*side,r-.108,ry-.108,.044,.063,GOLD,METAL,20)
		_box(ct+Y*ry+Z*.294*side,Vector3(.27,.477,.203),BRONZE,METAL)
		_box(ct+Y*ry+Z*.409*side,Vector3(.148,.148,.041),GOLD,METAL,.02,Basis(Z,.78539))
		for s:float in SIDE:
			_box(Vector3(cx+s*r,h-.051,.27*side),Vector3(.497,.18,.23),RUB,METAL)
	m=shell

func _vault()->void:
	var ctr:=Vector3(0.,7.174,CENTER)
	m=shell
	_band(ctr,4.192,2.46,.125,LENGTH+.59,TEAL,METAL,24)
	# Standing seam ribs on the roof and, independently, the inner coffers.
	for z:float in [REAR,0.,FRONT*.5,FRONT]:
		var rib:=Vector3(0.,7.174,z)
		_band(rib,4.29,2.595,.364,.266,IRON,METAL,24)
		m=trim
		_band(rib,4.308,2.611,.079,.084,RUB,METAL,24)
		_band(rib,3.94,2.237,.048,.155,GOLD,METAL,24)
		m=shell
	for j in range(1,12):
		var t:=PI*float(j)/12.
		var p:=ctr+X*4.05*cos(t)+Y*2.33*sin(t)
		var rot:=Basis(Z,atan2(2.334*cos(t),-4.05*sin(t)))
		_box(p,Vector3(.115,.194,LENGTH+.31),BRONZE,METAL,0.,rot)
		if j%2==1:
			m=trim
			_box(p+rot.y*.109,Vector3(.049,.036,LENGTH+.25),HONEY,GLASS,.29,rot)
			m=shell
	for j in 3:
		var t:=PI*(.343+float(j)*.157)
		var p:=ctr+X*4.198*cos(t)+Y*2.456*sin(t)
		var rot:=Basis(Z,atan2(2.46*cos(t),-4.192*sin(t)))
		_box(p,Vector3(.206,.168,LENGTH+.742),SLATE,METAL,0.,rot)
	_box(ctr+Y*2.61,Vector3(.397,.126,LENGTH+.964),RUB,METAL)
	for side:float in SIDE:
		var z:=CENTER+side*(LENGTH*.5+.384)
		_band(Vector3(0.,7.174,z),4.372,2.706,.38,.187,LIME,ROCK,24)
		_band(Vector3(0.,7.174,z+side*.121),4.39,2.721,.087,.11,RUB,METAL,24)
		_box(Vector3(0.,7.082,z),Vector3(8.497,.213,.233),SLATE,METAL)
		_box(Vector3(0.,7.212,z),Vector3(8.65,.071,.302),GOLD,METAL)
		_turned(Vector3(0.,0.,z),[Vector2(9.78,.311),Vector2(9.955,.342),Vector2(10.075,.152),Vector2(10.21,.176),Vector2(10.79,.018)],[IRON,RUB,GOLD,BRONZE],8)

func _crossbeam() -> void:
	# The mechanical team's bearings touch the bottom flange at y = 6.50.
	m=shell
	_box(Vector3(0.,6.727,0.),Vector3(8.345,.41,.328),SLATE,METAL)
	_box(Vector3(0.,6.553,0.),Vector3(8.26,.106,.521),BRONZE,METAL)
	_box(Vector3(0.,6.903,0.),Vector3(8.26,.084,.524),RUB,METAL)
	_box(Vector3(0.,7.61,0.),Vector3(7.894,.119,.257),IRON,METAL)
	for s:float in SIDE:
		_bar(Vector3(s*3.567,6.86,0.),Vector3(s*3.935,7.784,0.),.127,IRON)
		_bar(Vector3(s*3.58,6.91,0.),Vector3(s*3.941,6.075,0.),.165,BRONZE)
	for i in 12:
		var x:=-3.6+.6*float(i)
		_bar(Vector3(x,6.92 if i%2==0 else 7.61,0.),Vector3(x+.6,7.61 if i%2==0 else 6.92,0.),.079,RUB,.128)
	m=trim
	for s:float in SIDE:
		for j in 9:
			var p:=Vector3((j-4)*.881,6.731,s*.175)
			_box(p,Vector3(.17,.316,.051),BRONZE,METAL)
			_box(p+Z*s*.035,Vector3(.076,.076,.033),GOLD,METAL,.04,Basis(Z,PI*.25))
	m=shell

func _fan(p:Vector3,w:float,h:float)->void:
	var last:=m
	# Stained panels are double faced. The primary spokes stay at all ranges.
	m=shell
	var a:=offset+basis*p
	var axis:=basis.x
	var pa:=a+axis*w
	for j in 20:
		var t:=PI*float(j+1)/20
		var pb:=a+axis*w*cos(t)+Y*h*sin(t)
		var c:Color=[LOW,SKY,TEAL,AMBER,LOW][j%5]
		var tag:=Vector2(GLASS,.16)
		m.tri(a,pa,pb,c,tag)
		m.tri(a,pb,pa,c,tag)
		pa=pb
		if j<19:_bar(p,p+X*w*cos(t)+Y*h*sin(t),.056,IRON,.097)
	_band(p,w*.709,h*.709,.081,.133,BRONZE,METAL)
	_band(p,w*.369,h*.369,.083,.151,GOLD,METAL)
	_band(p,.71,.71,.245,.21,IRON,METAL)
	m=trim
	for j in range(1,10):
		var t:=PI*float(j)/10
		_box(p+X*w*.704*cos(t)+Y*h*.704*sin(t),Vector3(.163,.163,.167),GOLD,METAL,.05,Basis(Z,PI*.25))
	m=last

func _clerestory(p:Vector3,w:float,h:float,side:bool) -> void:
	var old:=m
	var r:=Basis(Y,PI*.5 if side else 0.)
	m=shell
	_box(p+Y*h*.5,Vector3(w,h,.10),LOW,GLASS,.184,r)
	m=trim
	for i in 5:
		var x:=(i*.25-.5)*w
		_box(p+Y*h*.5+r.x*x,Vector3(.056,h,.195),IRON,METAL,0.,r)
		if i<4:
			var v:=p+Y*h*.5+r.x*(x+w*.125)
			_box(v,Vector3(.118,.118,.218),GOLD,METAL,.09,r*Basis(Z,.78539))
	for s:float in SIDE:
		_box(p+Y*h*(.5+s*.317),Vector3(w,.044,.205),RUB,METAL,0.,r)
	m=old

func _window(p:Vector3,w:float,h:float,warm:bool) -> void:
	var old:=m
	var r:=w*.5
	var spring:=h-r*.955
	var arch:=p+Y*spring
	m=shell
	var pane:=AMBER if warm else LOW
	_panel(p+Y*spring*.5+Z*.024,w,spring,pane,GLASS,.295 if warm else .106)
	_disc(arch+Z*.024,r,r*.955,pane,GLASS,.295 if warm else .106,12,0.,PI)
	_band(arch+Z*.056,r+.081,r*.955+.081,.136,.142,IRON,METAL,12)
	_box(p+Y*.016+Z*.077,Vector3(w+.231,.134,.21),GREY)
	for s:float in SIDE:
		_box(p+X*s*(r+.01)+Y*spring*.5+Z*.069,Vector3(.123,spring,.149),IRON,METAL)
	m=trim
	# Thin brass keyline on the leading surface; no hidden extrusion.
	var prev:=X
	for i in 12:
		var a:=PI*float(i+1)/12.
		var ray:=Vector3(cos(a),sin(a),0.)
		var o:=offset+basis*(arch+Z*.149)
		var f:=Vector3(r,.955*r,0.)
		var t:=f+Vector3(.034,.034,0.)
		m.face(o+basis*(prev*t),o+basis*(ray*t),o+basis*(ray*f),o+basis*(prev*f),RUB,Vector2(METAL,.04))
		prev=ray
	_box(arch+Z*.064,Vector3(w,.091,.115),BRONZE,METAL)
	for j in range(1,4):
		var t:=float(j)*PI*.25
		_stripe(arch+Z*.082,arch+Z*.082+X*r*cos(t)+Y*r*.955*sin(t),.045,IRON)
		var line:=p+Z*.065+X*r*float(j-2)*.5
		_panel(line+Y*spring*.5,.043,spring,IRON)
		_panel(line+Y*spring*.762+Z*.016,.116,.116,GOLD,METAL,.08,PI*.25)
	for s:float in SIDE:_panel(p+Y*(.5+s*.262)*spring+Z*.071,w,.043,IRON)
	m=fine
	for s:float in SIDE:_panel(p+Y*spring*.5+X*s*(r-.076)+Z*.153,.029,spring,GOLD)
	_disc(arch+Z*.147,.087,.087,GOLD,METAL,.036,10)
	_disc(arch+Z*.157,.052,.052,DARK,METAL,.0,8)
	m=old

# Horologist's lane. Local +Z points into the square for the sundial house
# and due west for the two attached workshops. Their roof ridges step down
# towards the south instead of making a wall of identical silhouettes.
func _quarter()->void:
	var dial:=Vector3(-1.55,0.,-1.855)
	var corner:=Vector3(1.218,0.,-2.296)
	var atelier:=Vector3(1.15,0.,1.985)
	m=shell
	_frame(dial)
	_house(5.545,2.52,8.094,LIME,.164)
	_wall(Vector3(0.,2.365,-1.26),Vector3(5.543,5.04,2.52))
	_door(Vector3(-.14,.005,0.),2.115,3.015)
	for s:float in SIDE:
		_window(Vector3(s*1.954,.575,0.),.946,2.345,s>0.)
		_lamp(Vector3(-.14+s*1.257,2.162,.289),.934)
		_box(Vector3(s*2.514,4.101,.102),Vector3(.34,7.90,.255),CREAM,ASHLAR)
	_sundial(Vector3(0.,5.731,.015))
	_roof(5.545,2.52,8.094,1.58,TEAL)
	_frame(dial-X*2.77-Z*1.26,-PI*.5)
	for j in 3:
		_window(Vector3(0.,.61+j*2.577,0.),1.405,2.032,j==1)
		if j==1:_balcony(Vector3(0.,3.136,.0),1.948,.637)
	_frame(dial-Z*2.52,PI)
	for j in 2:
		for x:float in [-1.766,0.,1.766]:
			_window(Vector3(x,.723+float(j)*3.131,0.),1.183,2.252,j==1 and x!=0.)
	_frame(corner,-PI*.5)
	_house(4.17,3.722,9.544,Color("b8775c"),.105)
	_wall(Vector3(0.,2.45,-1.862),Vector3(4.171,5.12,3.723))
	for j in 3:
		for s:float in SIDE:
			_window(Vector3(s*.864,.634+float(j)*3.105,0.),1.247,2.334,(j==1 or (j==2 and s<0.)))
		if j!=0:_balcony(Vector3(.0,.585+float(j)*3.105,.0),3.35,.76 if j==1 else .451)
	_roof(4.17,3.722,9.544,1.314,SLATE)
	_frame(corner-Z*2.084,PI)
	for j in 3:
		for x:float in [-2.646,-.986]:
			_window(Vector3(x,.643+float(j)*3.074,0.),1.071,2.192,j==2 and x> -1.5)
	_frame(atelier,-PI*.5)
	_open_house()
	_frame()
	# Narrow projecting blade sign: a wristwatch silhouette with a crown,
	# visible along the street without introducing floating screen text.
	var pin:=Vector3(.428,3.068,3.951)
	_box(pin+Vector3(.406,.472,0.),Vector3(1.351,.09,.109),IRON,METAL)
	_bar(pin+X*.768+Y*.194,pin+X*.311+Y*.48,.064,BRONZE)
	for s:float in SIDE:
		_box(pin+X*s*.106+Y*.355,Vector3(.034,.256,.057),RUB,METAL)
	_band(pin,.354,.354,.074,.118,RUB,METAL,20,0.,TAU)
	_clockface(pin+Z*.047,.279,true)
	_frame(pin,PI)
	_clockface(Z*.047,.279,true)
	_frame()

func _house(w:float,d:float,h:float,col:Color,lip:float)->void:
	m=shell
	_box(Vector3(0.,h*.5-.041,-d*.5),Vector3(w,h+.12,d),col,ASHLAR)
	_box(Vector3(0.,.184,-d*.5),Vector3(w+lip,.603,d+lip),BASE,ASHLAR)
	_box(Vector3(0.,.514,-d*.5),Vector3(w+lip+.047,.097,d+lip+.054),GREY)
	for y:float in [3.242,h-.31]:
		_box(Vector3(0.,y,-d*.5),Vector3(w+.169,.182,d+.19),CREAM)
		_box(Vector3(0.,y+.098,-d*.5),Vector3(w+.206,.064,d+.24),BRONZE,METAL)
	_box(Vector3(0.,h-.028,-d*.5),Vector3(w+.371,.237,d+.356),GREY)
	for side:float in SIDE:
		_box(Vector3(side*(w*.5-.083),h*.5,-.025),Vector3(.233,h,.27),GREY,ASHLAR)

func _roof(w:float,d:float,top:float,h:float,col:Color)->void:
	m=shell
	var half:=w*.5+.317
	var ridge:=Vector3(0.,top+h,-d*.5)
	var a:=ridge-X*half-Y*h
	var b:=ridge+X*half-Y*h
	var thick:=Vector3(0.,0.,d*.5+.307)
	var tag:=Vector2(ASHLAR,0.)
	m.tri(offset+basis*(a+thick),offset+basis*(b+thick),offset+basis*(ridge+thick),LIME,tag)
	m.tri(offset+basis*(b-thick),offset+basis*(a-thick),offset+basis*(ridge-thick),GREY,tag)
	for s:float in SIDE:
		var rot:=Basis(Z,-s*atan2(h,half))
		var grade:=Vector2(half,h).length()
		var p:=ridge+X*s*half*.5-Y*h*.5
		_box(p,Vector3(grade+.117,.185,d+.779),col,METAL,.0,rot)
		_box(p+Z*(d*.5+.39),Vector3(grade+.204,.254,.105),BRONZE,METAL,.0,rot)
		_box(p+Z*(d*.5+.452),Vector3(grade+.211,.064,.043),GOLD,METAL,.0,rot)
		_box(ridge+X*s*half-Y*h,Vector3(.134,.152,d+.989),EDGE,METAL)
		m=trim
		for i in 5:
			_box(p+rot.y*.093+rot.x*grade*(.2*i-.4),Vector3(.056,.067,d+.75),EDGE,METAL,.0,rot)
		for j in 5:
			var joint:=ridge+X*s*(.21+j*.2)*half-Y*(h+.164)
			_box(joint+Z*(d*.5+.213),Vector3(.11,.294,.307),BRONZE,METAL)
		m=shell
	_box(ridge+Y*.097,Vector3(.181,.184,d+1.092),RUB,METAL)
	_box(ridge+Z*thick.z-Y*h,Vector3(w+.667,.128,.267),IRON,METAL)
	# A ventilated oculus and a stepped smoke stack on each roof.
	var vent:=ridge+Z*(thick.z+.027)-Y*h*.64
	_disc(vent,.286,.286,INK)
	_band(vent,.346,.346,.071,.105,RUB,METAL,16,0.,TAU)
	for i in 3:_panel(vent+Z*.029+Y*(i-1)*.121,.442,.034,GOLD)
	var flue:=ridge+X*w*.218-Z*d*.14
	_box(flue,Vector3(.615,2.31,.576),GREY,ASHLAR)
	_box(flue+Y*1.109,Vector3(.722,.22,.711),BRONZE,METAL)
	for s:float in SIDE:
		_turned(flue+X*.164*s,[Vector2(1.215,.146),Vector2(1.547,.123),Vector2(1.581,.161),Vector2(1.663,.161),Vector2(1.663,.104),Vector2(1.364,.086)],[BRONZE,RUB,IRON,RUB,DARK],8)

func _door(p:Vector3,w:float,h:float)->void:
	m=shell
	_box(p+Y*h*.5+Z*.045,Vector3(w,h,.102),WALNUT,WOOD)
	_box(p+Y*(h-.194)+Z*.113,Vector3(w-.095,.277,.038),AMBER,GLASS,.25)
	for s:float in SIDE:
		var g:=p+X*s*w*.243
		_box(p+X*s*w*.504+Y*h*.5+Z*.078,Vector3(.127,h,.266),BRONZE,METAL)
		_box(g+Y*h*.453+Z*.101,Vector3(w*.452,h*.872,.091),OAK,WOOD)
		_box(g+Y*h*.575+Z*.154,Vector3(w*.327,h*.476,.046),DARK,METAL)
		_box(g+Y*h*.575+Z*.184,Vector3(w*.284,h*.437,.044),TEAL,GLASS,.115)
		_box(g+Y*h*.175+Z*.159,Vector3(w*.324,h*.21,.086),WALNUT,WOOD)
		m=trim
		_box(g+Y*h*.174+Z*.204,Vector3(w*.29,h*.184,.037),OAK,WOOD)
		_box(g+Y*h*.571+Z*.221,Vector3(.04,h*.461,.039),RUB,METAL)
		for y:float in [.483,.682]:
			_box(g+Y*h*y+Z*.224,Vector3(w*.314,.034,.031),RUB,METAL)
			_box(g+Y*h*y+Z*.244,Vector3(.109,.109,.032),GOLD,METAL,.0,Basis(Z,.78539))
		_box(p+X*s*.131+Y*1.047+Z*.219,Vector3(.071,.435,.116),GOLD,METAL)
		m=shell
	_box(p+Y*(h+.066)+Z*.106,Vector3(w+.477,.244,.335),GREY)
	_box(p+Y*(h+.127)+Z*.25,Vector3(w+.616,.132,.702),IRON,METAL)
	_wall(p+Y*1.308+Z*.09,Vector3(w+.098,2.753,.238))

func _balcony(p:Vector3,w:float,d:float)->void:
	var old:=m
	m=shell
	_box(p+Z*d*.5,Vector3(w,.181,d+.081),GREY)
	_box(p+Z*d+Y*.061,Vector3(w+.106,.071,.098),BRONZE,METAL)
	_box(p+Z*d+Y*.978,Vector3(w+.115,.079,.084),IRON,METAL)
	_box(p+Z*d+Y*.318,Vector3(w+.105,.038,.058),EDGE,METAL)
	for s:float in SIDE:
		var corner:=p+X*w*s*.5
		_box(corner+Z*d+Y*.526,Vector3(.081,1.003,.082),IRON,METAL)
		_box(corner+Z*d*.5+Y*.984,Vector3(.054,.062,d),RUB,METAL)
		_box(corner+Z*d+Y*1.065,Vector3(.095,.139,.095),GOLD,METAL,.0,Basis(Z,.78539))
		_bar(corner-X*s*.252-Y*.572,corner-X*s*.252+Z*d*.912-Y*.09,.093,BRONZE,.139)
	m=trim
	var n:=ceili(w/.211)
	for i in range(1,n):
		var mid:=p+X*w*(float(i)/n-.5)+Z*d
		_box(mid+Y*.527,Vector3(.032,.896,.034),IRON,METAL)
		if i%2!=0:
			_box(mid+Y*.638,Vector3(.104,.104,.045),RUB,METAL,.0,Basis(Z,.78539))
	for s:float in SIDE:
		for j in 2:
			_box(p+X*s*w*.5+Z*d*float(j+1)/3.+Y*.5,Vector3(.029,.855,.033),IRON,METAL)
	m=old

func _open_house()->void:
	# x = -2.196 .. 2.196 in the facade frame; floor flush with terrain.
	var w:=4.392
	var d:=3.752
	var h:=6.774
	var ceiling:=3.537
	m=shell
	_box(Vector3(0.,-.078,-d*.5),Vector3(w,.19,d+.31),BASE,FLOOR)
	_box(Vector3(0.,(ceiling+h)*.5,-d*.5),Vector3(w,h-ceiling,d),Color("c9bc99"),ASHLAR)
	_box(Vector3(.0,ceiling,-d*.5),Vector3(w+.092,.225,d+.187),WALNUT,WOOD)
	_box(Vector3(0.,1.73,-d+.148),Vector3(w,3.71,.31),TEAL,WOOD)
	_wall(Vector3(0.,1.75,-d+.148),Vector3(w,3.79,.31))
	_box(Vector3(0.,ceiling+.141,.05),Vector3(w+.13,.231,.305),LIME)
	_box(Vector3(0.,h-.131,-d*.5),Vector3(w+.268,.34,d+.278),LIME)
	_box(Vector3(0.,h-.375,-d*.5),Vector3(w+.161,.117,d+.201),BRONZE,METAL)
	for s:float in SIDE:
		var x:=(w*.5-.145)*s
		_box(Vector3(x,1.678,-d*.505),Vector3(.295,3.596,d*.994),LIME,ASHLAR)
		_wall(Vector3(x,1.717,-d*.5),Vector3(.296,3.72,d))
		_box(Vector3(x,h*.5,.014),Vector3(.354,h,.431),GREY,ASHLAR)
		_box(Vector3(x,.271,.011),Vector3(.478,.654,.51),BASE)
		_box(Vector3(x,.627,.014),Vector3(.462,.072,.51),RUB,METAL)
		_window(Vector3(s*.893,4.036,0.),1.225,2.29,s<0.)
		_lamp(Vector3(s*2.06,2.073,.436),.89)
	_passage(0.,1.932,2.175,1.055,3.512)
	_balcony(Vector3(.0,3.925,0.),3.61,.777)
	_roof(w,d,h,1.719,Color("486868"))
	for i in 5:
		_box(Vector3(.0,3.347,-.522-i*.692),Vector3(4.113,.206,.158),BRONZE,WOOD)
	_bench(d)
	_frame(Vector3(1.15,0.,1.985)+Z*w*.5,0.)
	# Front return visible to anyone approaching from the right deposit.
	for j in 2:
		_window(Vector3(.867+j*1.815,.827,.008),1.327,2.114,j==0)
		_window(Vector3(.867+j*1.815,4.037,.008),1.244,2.127,j==1)
	_box(Vector3(d*.5,.251,.014),Vector3(d,.631,.137),BASE,ASHLAR)
	_box(Vector3(d*.5,3.658,.014),Vector3(d,.295,.168),CREAM)
	_box(Vector3(d*.5,3.862,.014),Vector3(d,.089,.256),BRONZE,METAL)
	# Inset internal casements aligned with the two exterior windows.
	_frame(Vector3(1.15,0.,1.985)+Z*(w*.5-.296),PI)
	for j in 2:
		_window(Vector3(-.885-j*1.383,1.10,.015),1.069,1.814,j==0)
	_frame(Vector3(1.15,0.,1.985)-Z*(w*.5-.296))
	_window(Vector3(1.52,1.10,.014),1.776,1.841,false)

func _bench(depth:float)->void:
	var p:=Z*(-depth+.34)
	m=shell
	# Flush wall joinery: the toe kick and cabinet are a single collider.
	_box(p+Y*.441+Z*.405,Vector3(3.88,.973,.892),WALNUT,WOOD)
	_box(p+Y*.935+Z*.467,Vector3(3.984,.131,1.012),OAK,WOOD)
	_box(p+Y*.981+Z*.976,Vector3(3.90,.027,.035),RUB,METAL)
	_wall(p+Y*.495+Z*.489,Vector3(3.934,1.126,1.058))
	_box(p+Y*1.829+Z*.082,Vector3(3.923,1.736,.214),WALNUT,WOOD)
	_box(p+Y*2.731+Z*.082,Vector3(3.941,.091,.52),BRONZE,METAL)
	for i in 4:
		var v:=p+X*(float(i)-1.5)*.949
		for j in 3:
			var face:=v+Y*(.259+.24*float(j))+Z*.853
			_box(face,Vector3(.889,.212,.064),OAK,WOOD)
			m=trim
			_panel(face+Z*.035,.832,.166,WALNUT,WOOD)
			_box(face+Z*.062,Vector3(.226,.045,.065),RUB,METAL)
			m=fine
			_panel(face+Z*.096,.176,.022,GOLD)
			_panel(face+X*.328+Z*.041,.109,.057,RUB)
			_panel(face+X*.328+Z*.045,.082,.036,CREAM,ROCK)
			m=shell
	for j in 2:
		var shelf:=p+Y*(1.834+.822*j)+Z*.193
		_box(shelf,Vector3(3.954,.073,.483),OAK,WOOD)
		_box(shelf+Z*.231,Vector3(3.838,.047,.046),GOLD,METAL)
	for i in 6:
		_box(p+X*(float(i)-2.5)*.774+Y*1.839+Z*.183,Vector3(.145 if i==0 or i==5 else .063,1.634,.394),OAK,WOOD)
	for i in 5:
		for j in 2:
			var v:=p+X*float(i-2)*.775+Y*(1.449+.811*j)+Z*.247
			if (i+j*2)%3==0:
				_box(v,Vector3(.563,.673,.245),RUB,WOOD)
				_box(v+Y*.303,Vector3(.598,.086,.319),BRONZE,METAL)
				_clockface(v+Z*.128,.243,i!=3,float(i)*2.276+float(j)*1.44+.198)
			elif j==1:
				# Brass weights hung from a bronze rail.
				_box(v+Y*.262,Vector3(.62,.043,.054),RUB,METAL)
				for k in 3:
					var f:=v+X*float(k-1)*.178
					var z:=.128+float((i+k)%3)*.07
					_box(f+Y*(.253-z*.5),Vector3(.021,z,.024),GOLD,METAL)
					_turned(f-Y*z,[Vector2(-.031,.066),Vector2(.153,.069),Vector2(.198,.078),Vector2(.236,.027)],[RUB,GOLD,BRONZE],6)
			else:
				for k in 5:
					var h:=.315+float((i*3+k*7)%4)*.073
					var f:=v+X*float(k-2)*.112+Y*(h*.5-.399)
					_box(f,Vector3(.095,h,.192),[VERDE,WALNUT,RED,BRONZE,SLATE][(k+i)%5],WOOD)
					m=trim
					_panel(f+Y*.081+Z*.102,.083,.013,GOLD)
					_panel(f-Y*(h*.402)+Z*.102,.081,.017,RUB)
					_panel(f+Y*(h*.439)+Z*.102,.083,.016,RUB)
					m=shell
	# Bench loupe, lacquered parts tray and unfinished clock in its cradle.
	var bench:=p+Y*1.019+Z*.706
	_box(bench+X*.168,Vector3(.894,.085,.405),TEAL,WOOD)
	for j in 4:
		var t:=bench+X*(-.102+j*.176)+Y*.057
		_turned(t,[Vector2(-.03,.057),Vector2(.045,.054),Vector2(.049,.021),Vector2(.004,.021)],[BRONZE,GOLD,IRON],8)
	# Three recessed brass spine lines and a folded drafting card.
	m=fine
	_floor(bench+X*.732+Y*.001,Vector2(.251,.314),CREAM,ROCK,.128)
	for j in 3:
		_floor(bench+X*.733+Z*(.062*j-.078)+Y*.003,Vector2(.159,.012),BASE,ROCK,.128)
	_box(bench+X*.148+Y*.061+Z*.135,Vector3(.72,.023,.022),BRONZE,METAL)
	m=shell
	var glass:=bench+X*1.144+Y*.376
	_box(bench+X*1.32,Vector3(.376,.105,.31),IRON,METAL)
	_bar(bench+X*1.32,glass+Y*.078+X*.197,.042,BRONZE)
	_band(glass,.214,.214,.042,.062,GOLD,METAL,16,0.,TAU)
	m=fine
	_stripe(glass+Vector3(-.135,.038,.034),glass+Vector3(-.041,.133,.034),.013,SKY,GLASS,.306)
	_stripe(glass+Vector3(-.133,.008,.034),glass+Vector3(-.076,.065,.034),.008,SKY,GLASS,.217)
	m=shell
	var mantle:=bench-X*.918+Y*.425
	_box(mantle-Y*.356,Vector3(.887,.176,.436),WALNUT,WOOD)
	_box(mantle-Y*.292,Vector3(.894,.029,.438),RUB,METAL)
	_box(mantle-Y*.395,Vector3(.899,.027,.441),BRONZE,METAL)
	_box(mantle+Y*.397,Vector3(.121,.108,.073),RUB,METAL)
	for s:float in SIDE:_box(mantle+Y*.397+X*.167*s,Vector3(.047,.149,.061),RUB,METAL)
	_band(mantle+Y*.461,.187,.117,.037,.087,GOLD,METAL,10)
	_box(mantle-Y*.265,Vector3(.794,.057,.408),RUB,METAL)
	_band(mantle,.396,.396,.07,.29,BRONZE,METAL,24,0.,TAU)
	_clockface(mantle+Z*.138,.333,true,10.168)
	# Pendant lamp and headblock are supported by the ceiling joist.
	var lamp:=Vector3(.0,2.652,-1.906)
	_turned(lamp,[Vector2(.041,.064),Vector2(.643,.063)],[BRONZE],8)
	_turned(lamp,[Vector2(-.142,.409),Vector2(-.071,.404),Vector2(.167,.157),Vector2(.241,.138)],[GOLD,TEAL,RUB],12)
	_turned(lamp,[Vector2(-.143,.365),Vector2(-.212,.211),Vector2(-.243,.012)],[HONEY,LIGHT],12,GLASS,.801)
	_lamp(p+Y*2.961+Z*.259,.574)

func _clockface(p:Vector3,r:float,warm:bool,hour:=10.165)->void:
	var last:=m
	m=trim
	_disc(p,r,r,CREAM if warm else INK,ROCK,.124)
	_face_ring(p+Z*.002,r,r*.122,RUB,24)
	for i in 12:
		var t:=TAU*float(i)/12.
		_panel(p+Z*.004+(X*cos(t)+Y*sin(t))*r*.721,r*(.222 if i%3==0 else .118),r*.055,IRON if warm else GOLD,METAL,0.,t)
	var minute:=TAU*fposmod(hour,1.)
	var angle:=hour*TAU/12.
	var steel:=DARK if warm else CREAM
	var long_hand:=X*sin(minute)+Y*cos(minute)
	var short_hand:=X*sin(angle)+Y*cos(angle)
	_stripe(p+Z*.006-long_hand*r*.107,p+Z*.006+long_hand*r*.709,r*.044,steel)
	_stripe(p+Z*.008-short_hand*r*.112,p+Z*.008+short_hand*r*.498,r*.085,steel)
	_disc(p+Z*.012,r*.079,r*.079,GOLD,METAL,0.,8)
	m=fine
	for i in 48:
		if i%4==0:continue
		var t:=TAU*float(i)/48.
		_panel(p+Z*.007+(X*cos(t)+Y*sin(t))*r*.81,.046*r,.022*r,BRONZE if warm else GOLD,METAL,.01,t)
	_face_ring(p+Z*.006,r*.587,r*.012,BRONZE if warm else GOLD,24)
	_disc(p+Z*.015,r*.033,r*.033,BRONZE,METAL,.05,8)
	m=last

func _sundial(p:Vector3) -> void:
	# A south-facing vertical sundial with a fan of fine rays,
	# Roman hours following a curved chapter ring. The projecting gnomon and
	# its angled shadow read from the lane even when dynamic shadows are off.
	m=shell
	_disc(p,2.017,2.017,BASE,ROCK,0.,48)
	_band(p+Z*.041,2.016,2.016,.205,.168,CREAM,ROCK,36,0.,TAU,0.,true)
	_disc(p+Z*.083,1.842,1.842,Color("d4b68b"),ROCK,0.,48)
	_band(p+Z*.111,1.858,1.858,.104,.121,IRON,METAL,48,0.,TAU)
	_face_ring(p+Z*.166,1.797,.036,GOLD,48)
	_disc(p+Z*.092,1.425,1.425,TEAL,METAL,.05,48)
	_face_ring(p+Z*.109,1.45,.063,RUB,48)
	var pivot:=p+Y*.472+Z*.138
	for i in 13:
		var a:=(float(i)-6.)*PI/12.
		var dir:=Vector3(sin(a),-cos(a),0.)
		var target:=p+dir*1.351+Z*.138
		_stripe(pivot,target,.029 if i%3==0 else .014,GILT,METAL,.088)
		_disc(target,.044,.044,GOLD,METAL,.08,8)
		var roman:String=["VI","VII","VIII","IX","X","XI","XII","I","II","III","IV","V","VI"][i]
		_roman(p+dir*1.588+Z*.121,roman,.187)
	for j in 5:
		var t:=PI*float(j+1)/6.
		var v:=p+(X*cos(t)+Y*sin(t))*1.556+Z*.122
		_panel(v,.117,.117,RUB,METAL,.072,PI*.25)
	for i in 17:
		var a:=PI*float(i)/16.
		var dir:=Vector3(cos(a),sin(a),0.)
		_stripe(pivot+dir*.331,pivot+dir*(.628 if i%2!=0 else .819),.043 if i%2==0 else .024,GOLD,METAL,.048)
	_disc(pivot+Z*.012,.328,.328,RUB,METAL,.12,24)
	_face_ring(pivot+Z*.017,.317,.044,GILT,24)
	_disc(pivot+Z*.022,.205,.205,BRONZE,METAL,.087,20)
	_stripe(pivot+Z*.006,pivot+Vector3(.728,-1.504,.006),.072,INK,ROCK)
	var b:=pivot+Z*.039
	var tip:=b+Z*.981-Y*.613
	_bar(b,tip,.067,RUB)
	_bar(b-Y*.803,tip,.037,BRONZE)
	_box(b-Y*.388,Vector3(.082,.831,.071),BRONZE,METAL)
	_box(tip,Vector3(.109,.109,.115),GILT,METAL,.133,Basis(Z,.78539))
	m=trim
	for i in 48:
		var a:=TAU*float(i)/48.
		var v:=p+Z*.152+(X*cos(a)+Y*sin(a))*1.91
		_panel(v,.061,.061,RUB,METAL,.01,.78539)
	m=shell

func _roman(p:Vector3,letters:String,h:float)->void:
	var mid:=p-X*(letters.length()-1)*h*.349
	for i in letters.length():
		var a:=mid+X*i*h*.698
		var b:=a+Y*h*.5
		var c:=a-Y*h*.5
		match letters[i]:
			"I":
				_stripe(b,c,.027,INK,ROCK)
				_panel(b,.067,.017,INK,ROCK)
				_panel(c,.067,.017,INK,ROCK)
			"V":
				for s:float in SIDE:_stripe(b+X*s*h*.291,c,.026,INK,ROCK)
			"X":
				for s:float in SIDE:_stripe(b+X*s*h*.254,c-X*s*h*.254,.027,INK,ROCK)

const PAINT := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform bool fine = true;
varying vec3 site;
varying vec3 axis;
varying float west;
void vertex() {
	west=step(MODEL_MATRIX[3].x,0.);
	site=VERTEX;
	axis=abs(NORMAL);
}
float hash2(vec2 a) {
	vec3 v=fract(a.xyx*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
	           mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);
}
void fragment() {
	vec3 ink=COLOR.rgb;
	vec2 plane=axis.y>.73 ? site.xz : (axis.z>axis.x ? site.xy : site.zy);
	vec2 uv=plane+vec2(.07,.015);
	float d=max(length(dFdx(site)),length(dFdy(site)));
	float closeup=1.-smoothstep(.007,.044,d);
	float broad=.5;
	float pores=.5;
	if(fine){
		broad=noise2(uv*vec2(2.94,3.55));
		pores=noise2(uv*vec2(39.2,68.3)+broad*.73);
	}
	float metal=0.;
	float roughness=.789;
	float light=UV.y;
	float shine=0.;
	if (UV.x<.5 || UV.x>3.5) {
		// Irregularly cut limestone. Only large courses use mortar joints;
		// carved capitals and individual voussoirs do not inherit that grid.
		float wave=sin(uv.y*44.+uv.x*3.43+broad*4.68);
		ink*=.769+broad*.193+pores*.118+wave*.035*closeup;
		if(UV.x>3.5){
			vec2 joint=uv*(UV.x>4.5 ? vec2(1.42,1.42) : vec2(.923,2.124));
			if(UV.x<4.5) joint.x+=mod(floor(joint.y),2.)*.5;
			vec2 edges=abs(fract(joint)-.5);
			vec2 aa=max(fwidth(joint),vec2(.001));
			vec2 bevel=smoothstep(vec2(.493)-aa*.65,vec2(.493)+aa*.65,edges);
			float seam=max(bevel.x,bevel.y)*(1.-smoothstep(.025,.111,d));
			ink*=(.949+.097*hash2(floor(joint)))*(1.-.41*seam);
			if(UV.x>4.5)roughness=.512;
		}
	} else if (UV.x<1.5) {
		metal=.378;
		float verdigris=smoothstep(.71,.91,broad*.75+pores*.25);
		float brush=sin(uv.y*305.+broad*7.)*(1.-smoothstep(.004,.013,d));
		ink*=.861+.199*broad+.091*pores+.039*brush;
		if(ink.r>ink.g)ink=mix(ink,vec3(.185,.334,.322),verdigris*.491);
		roughness=.373+verdigris*.213+pores*.064;
		light+=.066;
	} else if (UV.x<2.5) {
		float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		float shift=sin(uv.x*7.8+uv.y*5.1+broad*.677);
		ink*=.94+shift*.056+pores*.077;
		shine=.036+rim*rim*.31;
		roughness=.225;
	} else {
		float stripe=sin(uv.y*213.+broad*12.01+sin(uv.x*2.08)*1.32+pores*3.94);
		ink*=.783+.284*broad+.149*pores+stripe*.042*closeup;
		roughness=.521;
	}
	float occ=.76+.24*smoothstep(.02,.53,site.y);
	if(axis.y>.88 && site.y<.10)occ=.931;
	// Local light pools are baked in the shared surface shader. They do
	// not introduce any extra light/shadow passes or frame callbacks.
	if(west>.5){
		vec3 lamp=vec3(abs(site.x)-4.18,site.y-2.437,site.z-5.676);
		ink+=vec3(.236,.118,.041)/(1.+dot(lamp,lamp)*4.47);
		if(site.y<.10){
			float wall=min(site.z+2.555,site.x+3.983);
			occ*=.584+.416*smoothstep(-.05,.771,wall);
		}
	} else {
		vec3 lamp=vec3(site.x-3.417,site.y-1.909,site.z-1.984);
		vec3 gate=vec3(site.x-1.05,site.y-2.01,abs(site.z-1.982)-2.06);
		ink+=vec3(.338,.169,.051)/(1.+dot(lamp,lamp)*1.553);
		ink+=vec3(.191,.096,.033)/(1.+dot(gate,gate)*4.76);
		if(site.y<.10){
			float wall=min(3.612-site.x,1.919-abs(site.z-1.984));
			occ*=.607+.393*smoothstep(-.05,.55,wall);
		}
	}
	ink*=occ;
	if(!OUTPUT_IS_SRGB)ink=pow(max(ink,vec3(.001)),vec3(2.2));
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=roughness;
	EMISSION=ink*(light+.044)+vec3(.58,.78,.85)*shine;
}
"""
