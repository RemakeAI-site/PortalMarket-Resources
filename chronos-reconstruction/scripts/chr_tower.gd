extends RefCounted

## Хронос / Большой хронометр
## The two galleries meet beneath a working escapement. Its four piers are
## the only floor obstacles. All distances below are in metres from the
## intersection of the two axes, not from the entrance of the expedition.
const KEY := "GrandChronometer"
const TRAIN := "res://scripts/chr_gears.gd"
const THROAT := Vector3(0.,3.60,0.)
const AXLE := Vector3(0.,9.00,0.)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIGNS := [-1.,1.]
const BLACK := Color("181827")
const EARTH := Color("484050")
const ASH := Color("80737a")
const STONE := Color("b5a493")
const CHALK := Color("dacab1")
const CREAM := Color("ffedc4")
const OXIDE := Color("5f3d37")
const BRONZE := Color("985737")
const COPPER := Color("cc7946")
const GILT := Color("edb76b")
const BLUE := Color("13223c")
const PORCELAIN := Color("193e5b")
const VERDE := Color("206b71")
const PATINA := Color("329597")
const ICE := Color("8bebdf")
const BLUEFIRE := Color("b8fef2")
const EMBER := Color("eb7436")
const HONEY := Color("ffbb57")
const MILK := Color("ffe9ab")
# Channel x selects limestone, cast metal, enamel or the quartz heart;
# y is the light trapped in a particular facet.
const LIME := Vector2(0.,0.)
const CAST := Vector2(1.,.017)
const EDGE := Vector2(1.,.15)
const GLAZE := Vector2(2.,.015)
const JADE := Vector2(2.,.32)
const WICK := Vector2(2.,.88)
const GLYPH := Vector2(2.,.51)
const GEM := Vector2(3.,.43)
const SIDES := 48

class Batch:
	var points := PackedVector3Array()
	var perpendicular := PackedVector3Array()
	var color := PackedColorArray()
	var codes := PackedVector2Array()
	var indices := PackedInt32Array()

	# Source loops are counter-clockwise; Godot's rasterizer is clockwise.
	func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ink:Color,tag:Vector2) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := points.size()
		points.append(a); points.append(b); points.append(c); points.append(d)
		for j in 4:
			perpendicular.append(n); color.append(ink); codes.append(tag)
		indices.append(i); indices.append(i+2); indices.append(i+1)
		indices.append(i); indices.append(i+3); indices.append(i+2)

	func tri(a:Vector3,b:Vector3,c:Vector3,ink:Color,tag:Vector2) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := points.size()
		points.append(a); points.append(b); points.append(c)
		for j in 3:
			perpendicular.append(n); color.append(ink); codes.append(tag)
		indices.append(i); indices.append(i+2); indices.append(i+1)

	func submit() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = perpendicular
		a[Mesh.ARRAY_COLOR] = color
		a[Mesh.ARRAY_TEX_UV] = codes
		a[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

var q := 0
var frame := Batch.new()
var tracery := Batch.new()
var detail := Batch.new()
var m := frame
var coat:ShaderMaterial
var house:Node3D


static func build(root:Node3D,at:Callable,quality_level:int) -> void:
	if not is_instance_valid(root) or not at.is_valid() or root.has_node(KEY): return
	var tower = new()
	tower.q=clampi(quality_level,0,2)
	tower._raise(root,at.call(0.,-11.8))

static func quality(_app,root:Node3D,tier:int) -> void:
	var tower := root.get_node_or_null(KEY)
	if not tower: return
	var main := tower.get_node("Arcades") as MeshInstance3D
	main.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tier>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := main.material_override as ShaderMaterial
	mat.set_shader_parameter(&"fine", tier>0)
	var trim := tower.get_node("GoldsmithsWork") as MeshInstance3D
	trim.visibility_range_end = [19.,24.,32.][clampi(tier,0,2)]
	trim.visibility_range_end_margin = 1.15
	for side in ["SouthWheel","NorthWheel"]:
		for j in 3:
			var wheel:=tower.get_node_or_null(side+str(j)) as MeshInstance3D
			if not wheel: continue
			wheel.visibility_range_end=([26.,32.,0.] if side=="SouthWheel" else [19.,29.,0.])[clampi(tier,0,2)]
			wheel.visibility_range_end_margin=1.5 if tier<2 else 0.

func _raise(root:Node3D,datum:Vector3) -> void:
	house = Node3D.new()
	house.name = KEY
	house.position = datum
	root.add_child(house)
	coat = ShaderMaterial.new()
	coat.resource_name = "Chronos / etched marble, verdigris, honeyed quartz"
	coat.shader = Shader.new()
	coat.shader.code = SURFACE
	var foot := StaticBody3D.new()
	foot.name = "PierFootings"
	foot.collision_layer = 1
	foot.collision_mask = 0
	house.add_child(foot)
	for sx:float in SIGNS:
		for sz:float in SIGNS:
			var p := Vector3(sx*3.06,0.,sz*2.18)
			_pier(p,sz)
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(1.33,4.,1.35)
			col.shape = shape
			col.position = p+Y*1.83
			foot.add_child(col)
	_vault()
	_chamber()
	_clock()
	_steeple()
	_heart()
	# Only opaque masonry, the barrel roof and load-bearing profiles cast.
	# Stamps, lancet mullions, division marks and faces are never redrawn
	# into every sun cascade; their self-shade is baked into the profiles.
	_put(house,"Arcades",frame,Vector3.ZERO)
	_put(house,"Tracery",tracery,Vector3.ZERO)
	_put(house,"GoldsmithsWork",detail,Vector3.ZERO)
	quality(null,root,q)

func _put(anchor:Node3D,label:String,batch:Batch,center:Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = batch.submit()
	part.position = center
	part.material_override = coat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(part)
	return part

func _drive(part:Node3D,axis:Vector3,speed:float,phase:=0.) -> void:
	part.basis=Basis(axis,phase)
	part.set_meta(&"chrono_motion",{"kind":"spin","axis":axis,"speed":speed,"phase":phase})

# Tapered cross sections (section normal is u.cross(v)).
func _span(a:Vector3,b:Vector3,u:Vector3,v:Vector3,c:Color,tag:Vector2,taper:=1.,cap:=true) -> void:
	var s:=u+v
	var l:=u-v
	m.face(a+s,a-l,b-l*taper,b+s*taper,c,tag)
	m.face(a-l,a-s,b-s*taper,b-l*taper,c.darkened(.055),tag)
	m.face(a-s,a+l,b+l*taper,b-s*taper,c.darkened(.12),tag)
	m.face(a+l,a+s,b+s*taper,b+l*taper,c,tag)
	if cap:
		m.face(a+s,a+l,a-s,a-l,c.darkened(.14),tag)
		m.face(b+s*taper,b-l*taper,b-s*taper,b+l*taper,c.lightened(.058),tag)

func _box(p:Vector3,d:Vector3,c:Color,tag:=CAST,rot:=Basis.IDENTITY) -> void:
	var h := rot.z*d.z*.5
	_span(p-h,p+h,rot.x*d.x*.5,rot.y*d.y*.5,c,tag)

func _rib(a:Vector3,b:Vector3,w:float,c:Color,tag:=CAST,taper:=1.) -> void:
	var n:=(b-a).normalized()
	var u:=(Y if absf(n.y)<.96 else X).cross(n).normalized()*w*.5
	_span(a,b,u,n.cross(u),c,tag,taper,false)

# A profile describes axial offset, outside radius; a returning profile
# cuts a true aperture through both faces and the lip of an annulus.
func _turn(center:Vector3,n:Vector3,profile:Array,colors:Array,tag:=CAST,count:=16,caps:=false) -> void:
	var u:=(Y if absf(n.y)<.98 else Z).cross(n).normalized()
	var v:=n.cross(u)
	var prev:=u
	if q==0:
		if count>=32: count=32
		elif count>=16: count=12
		elif count>=9: count=8
	for i in count:
		var t:=TAU*float(i+1)/count
		var curr:=u*cos(t)+v*sin(t)
		for j in range(1,profile.size()):
			var r0:Vector2=profile[j-1]
			var r1:Vector2=profile[j]
			var a:=center+n*r0.x
			var b:=center+n*r1.x
			m.face(a+prev*r0.y,a+curr*r0.y,b+curr*r1.y,b+prev*r1.y,colors[(j-1)%colors.size()],tag)
		if caps:
			var f:Vector2=profile.front()
			var g:Vector2=profile.back()
			var a:=center+n*f.x
			var b:=center+n*g.x
			m.tri(a,a+curr*f.y,a+prev*f.y,colors.front(),tag)
			m.tri(b,b+prev*g.y,b+curr*g.y,colors.back(),tag)
		prev=curr

func _rim(p:Vector3,n:Vector3,r:float,w:float,d:float,c:Color,tag:=CAST,k:=16) -> void:
	var h:=d*.5
	_turn(p,n,[Vector2(-h,r),Vector2(h,r),Vector2(h,r-w),Vector2(-h,r-w),Vector2(-h,r)],
		[c.darkened(.24),c,c.darkened(.31),c],tag,k)

func _rod(a:Vector3,b:Vector3,r:float,c:Color,tag:=CAST,k:=8,caps:=false) -> void:
	_turn(a,(b-a).normalized(),[Vector2(0,r),Vector2(a.distance_to(b),r)],[c],tag,k,caps)

func _stone_block(p:Vector3,y0:float,y1:float,r0:float,r1:float,c:Color,tag:=LIME) -> void:
	# Hand-cut corners, stepped mouldings. Their setbacks also break up the
	# silhouette when the four piers are seen obliquely from the arcades.
	var corner := .73
	var edge := [Vector3(-1,0,corner),Vector3(-corner,0,1),Vector3(corner,0,1),Vector3(1,0,corner),
		Vector3(1,0,-corner),Vector3(corner,0,-1),Vector3(-corner,0,-1),Vector3(-1,0,-corner)]
	var a:=p+Y*y0
	var b:=p+Y*y1
	for j in 8:
		var u:Vector3=edge[j]
		var v:Vector3=edge[(j+1)%8]
		m.face(a+u*r0,a+v*r0,b+v*r1,b+u*r1,c.darkened(.095 if j%2==0 else .0),tag)
		m.tri(b,b+u*r1,b+v*r1,c.lightened(.048),tag)
		m.tri(a,a+v*r0,a+u*r0,c.darkened(.24),tag)

func _pier(p:Vector3,sz:float) -> void:
	m=frame
	_stone_block(p,-.37,.15,.69,.69,EARTH)
	_stone_block(p,.15,.24,.68,.603,ASH)
	_stone_block(p,.24,.53,.598,.598,STONE)
	m=tracery
	_stone_block(p,.53,.61,.637,.60,OXIDE,CAST)
	_stone_block(p,.61,.704,.58,.54,CHALK)
	m=frame
	_stone_block(p,.702,2.127,.534,.517,STONE)
	m=tracery
	_stone_block(p,2.121,2.315,.545,.632,CHALK)
	_stone_block(p,2.308,2.39,.664,.664,OXIDE,CAST)
	m=frame
	_stone_block(p,2.39,2.54,.695,.695,CHALK)
	_stone_block(p,2.54,5.25,.55,.55,STONE)
	m=tracery
	for n:Vector3 in [Z*sz,X*signf(p.x)]:
		var u:=Y.cross(n)
		var rot:=Basis(u,Y,n)
		var h:=p+n*.546+Y*3.872
		_box(h,Vector3(.346,2.087,.047),ASH,LIME,rot)
		_box(h+n*.026,Vector3(.312,2.043,.044),EARTH,CAST,rot)
		_box(h+n*.054,Vector3(.208,1.919,.016),PORCELAIN,GLAZE,rot)
		for low:float in [-.69,.72]:
			var o:=h+Y*low+n*.072
			# One relief profile, not three overlapping capped cylinders.
			_turn(o,n,[Vector2(-.049,.196),Vector2(.029,.196),Vector2(.046,.126),
				Vector2(.067,.082)],[BRONZE,COPPER,GILT],CAST,8)
			for k in 8:
				var a:=u*cos(TAU*k/8.)+Y*sin(TAU*k/8.)
				var b:=u*cos(TAU*(k+1)/8.)+Y*sin(TAU*(k+1)/8.)
				m.tri(o+n*.076,o+n*.067+a*.082,o+n*.067+b*.082,ICE,JADE)
		_rib(h-Y*.65+n*.081,h+Y*.64+n*.081,.042,GILT,EDGE)
	m=detail
	_stone_block(p,.48,.512,.607,.607,GILT,EDGE)
	_stone_block(p,2.323,2.354,.67,.67,GILT,EDGE)
	for j in 4:
		var n:=Z.rotated(Y,j*PI*.5)
		var u:=Y.cross(n)
		var f:=Basis(u,Y,n)
		var h:=p+Y*1.42+n*.526
		m=tracery
		_box(h,Vector3(.58,1.355,.044),EARTH,CAST,f)
		m=detail
		_box(h+n*.026,Vector3(.496,1.301,.034),BLUE,GLAZE,f)
		for s:float in SIGNS:
			_box(h+n*.039+u*.247*s,Vector3(.023,1.3,.019),COPPER,CAST,f)
		var mid:=h+n*.051
		# Champlevé dart set into the fluted stone. The glass and border
		# are separate surfaces, avoiding transparent layers in WebGL.
		for i in 2:
			var k:=1.-.125*i
			var o:=mid+n*.007*i
			m.face(o-Y*.57*k,o+u*.183*k,o+Y*.57*k,o-u*.183*k,GILT if i==0 else VERDE,EDGE if i==0 else GLAZE)
		if n.z*sz>.5:
			_sconce(mid)
		else:
			var t:=mid+n*.018
			for s:float in SIGNS:
				var broad:=t+Y*.189*s
				var neck:=t+Y*.01*s
				m.tri(neck,broad+u*.078*s,broad-u*.078*s,MILK,JADE)
				_rib(broad+u*.111,broad-u*.111,.026,GILT,EDGE)
			for s:float in SIGNS:
				_rib(t+Y*.18+u*.096*s,t-Y*.18+u*.096*s,.012,BRONZE)
		for s:float in SIGNS:
			_box(p+n*.507+u*.36*s+Y*1.408,Vector3(.054,1.432,.091),CHALK,LIME,f)
	m=frame

func _sconce(p:Vector3) -> void:
	m=tracery
	var n:=Z*signf(p.z)
	var origin:=p+n*.117+Y*.25
	_rod(origin-n*.125,origin,.06,BRONZE)
	_turn(origin,Y,[Vector2(-.33,.034),Vector2(-.19,.152),Vector2(.18,.152),Vector2(.33,.034)],
		[OXIDE,EMBER,OXIDE],CAST,8,true)
	_turn(origin,Y,[Vector2(-.18,.158),Vector2(.09,.158),Vector2(.155,.141)],[HONEY,MILK],WICK,8,true)
	m=detail
	for j in 4:
		var off:=X.rotated(Y,PI*.25+j*PI*.5)*.15
		_rib(origin+off-Y*.2,origin+off+Y*.18,.023,OXIDE)
	for s:float in SIGNS:
		_rim(origin+Y*.18*s,Y,.177,.079,.04,GILT,EDGE,8)

# Elliptical masonry arch with radial joints, a hollow soffit and separately
# inset band. The opening is never closed by a plane, even from the rear.
func _arch(c:Vector3,right:Vector3,w:float,h:float,web:float,d:float,segments:int,top:float) -> void:
	var n:=right.cross(Y)
	var f:=n*(d*.5)
	var a:=c+right*w
	var a1:=c+right*(w+web)
	for i in segments:
		var t:=PI*float(i+1)/segments
		var b:=c+right*(w*cos(t))+Y*(h*sin(t))
		var b1:=c+right*((w+web)*cos(t))+Y*((h+web)*sin(t))
		var key:=i==segments/2
		var stone:=CHALK if key else STONE.lightened(.044*(i%3))
		var dz:=f+n*(.09 if key else .016)
		var u:=a1+Y*(top-a1.y)
		var v:=b1+Y*(top-b1.y)
		m=frame
		m.face(a1+f,u+f,v+f,b1+f,ASH,LIME)
		m.face(b1-f,v-f,u-f,a1-f,ASH,LIME)
		m.face(b-f,b1-f,a1-f,a-f,stone.darkened(.093),LIME)
		m.face(a-f,a+dz,b+dz,b-f,stone.darkened(.175),LIME)
		m.face(a1+dz,a1-f,b1-f,b1+dz,OXIDE,LIME)
		m.face(a+dz,a1+dz,b1+dz,b+dz,EARTH,LIME)
		m=tracery
		var start:=a.lerp(b,.023)+dz+n*.011
		var end:=b.lerp(a,.023)+dz+n*.011
		var lower:=a1.lerp(b1,.023)+dz+n*.011
		var upper:=b1.lerp(a1,.023)+dz+n*.011
		m.face(start,lower,upper,end,stone,LIME)
		var link:=n*.014
		m.face(start.lerp(lower,.19)+link,start.lerp(lower,.67)+link,
			end.lerp(upper,.67)+link,end.lerp(upper,.19)+link,PORCELAIN if not key else BRONZE,GLAZE)
		var p:=start.lerp(lower,.43)+link*1.41
		var r:=end.lerp(upper,.43)+link*1.41
		var radial:=((lower+upper)-(start+end)).normalized()
		var mid:=(p+r)*.5
		m.face(p.lerp(mid,.26),mid+radial*.062,r.lerp(mid,.26),mid-radial*.062,GILT if key else ICE,JADE)
		var inlay:=-radial*.005
		m.face(a+f*.56+inlay,b+f*.56+inlay,b+f*.11+inlay,a+f*.11+inlay,EARTH,CAST)
		var o:=-radial*.010
		m.face(a+f*.50+o,b+f*.50+o,b+f*.15+o,a+f*.15+o,OXIDE,CAST)
		if key:
			m.face(a+f,a1+f,a1+dz,a+dz,COPPER,CAST)
			m.face(b+dz,b1+dz,b1+f,b+f,COPPER,CAST)
		a=b; a1=b1

func _vault() -> void:
	m=frame
	for s:float in SIGNS:
		_arch(Z*2.18*s+Y*2.53,X*s,2.46,2.035,.432,.954,19,5.25)
		_arch(X*3.06*s+Y*2.53,-Z*s,1.56,1.705,.397,.91,15,5.25)
		_box(X*3.06*s+Y*4.953,Vector3(1.19,.15,5.19),CHALK,LIME)
		# The canopy is suspended at four corners of the crossing.
		for w:float in SIGNS:
			var seat:=Vector3(2.64*s,3.54,1.81*w)
			var hang:=Vector3(1.42*s,4.36,0.)
			_rib(seat,hang,.183,OXIDE,CAST,.70)
			_rib(seat+Y*.114,hang+Y*.11,.053,GILT,EDGE)
			if w>0.:
				_rod(Vector3(1.42*s,3.60,0.),Vector3(1.42*s,4.994,0.),.072,BRONZE)
				for k in [3.68,4.317,4.446,4.895]:
					_rod(Vector3(1.42*s,k,0.),Vector3(1.42*s,k+.064,0.),.139,GILT,EDGE,8,true)
				_rod(Vector3(1.42*s,4.025,-.103),Vector3(1.42*s,4.025,.103),.156,OXIDE,CAST,10,true)
				for side:float in SIGNS:
					_rim(Vector3(1.42*s,4.025,side*.112),Z,.132,.066,.042,GILT,EDGE,10)
					_rod(Vector3(1.42*s,4.025,side*.1),Vector3(1.42*s,4.025,side*.149),.063,ICE,JADE,8,true)
			_rib(seat+Y*.83,Vector3(.88*s,5.117,.75*w),.16,BRONZE,CAST,.69)
	m=frame
	_box(Y*5.25,Vector3(7.43,.197,5.56),EARTH,LIME)
	_box(Y*5.375,Vector3(7.65,.124,5.75),STONE,LIME)
	_box(Y*5.467,Vector3(7.72,.076,5.8),OXIDE,CAST)
	m=tracery
	# Recessed celestial ceiling. All concentric profiles face down.
	_turn(Y*5.13,-Y,[Vector2(-.04,1.97),Vector2(.065,1.94),Vector2(.18,1.72),Vector2(.11,1.42),
		Vector2(.103,.57),Vector2(.208,.45),Vector2(.207,.31),Vector2(.045,.274)],
		[BLACK,OXIDE,BRONZE,BLUE,COPPER,VERDE,GILT],CAST,32,true)
	_rim(Y*4.966,Y,1.741,.044,.031,GILT,EDGE,32)
	_rim(Y*5.012,Y,1.322,.043,.039,ICE,JADE,32)
	_rod(Y*4.796,Y*5.173,.132,BRONZE,CAST,12,true)
	for j in 16:
		var u:=X.rotated(Y,TAU*j/16.)
		var t:=u.cross(Y)
		var end:=u*(1.297 if j%2==0 else 1.174)+Y*4.984
		var start:=u*.49+Y*4.976
		m.tri(start+u*.36+t*.084,start,end,COPPER,EDGE)
		m.tri(start+u*.36-t*.084,end,start,GILT,EDGE)

func _balustrade(a:Vector3,b:Vector3,count:int) -> void:
	var run:=(b-a).normalized()

	_rib(a,b,.12,EARTH)
	_rib(a+Y*.67,b+Y*.67,.073,BRONZE)
	_rib(a+Y*.703,b+Y*.703,.035,GILT,EDGE)
	_rib(a+Y*.162,b+Y*.162,.045,COPPER)
	for j in count+1:
		var p:=a.lerp(b,float(j)/count)
		_rib(p,p+Y*.72,.087 if j%2==0 else .042,OXIDE)
		if j%2==0:
			_box(p+Y*.599,Vector3(.116,.081,.116),GILT,EDGE)
		if j==count: break
		var mid:=p+Y*.421+(b-a)*.5/count
		var off:=run*(a.distance_to(b)*.436/count)
		# A pierced quatrefoil railing: no translucent pane between bars.
		for s:float in SIGNS:
			_rib(mid+Y*.231*s,mid+off,.027,VERDE,GLAZE)
			_rib(mid+Y*.231*s,mid-off,.027,VERDE,GLAZE)

func _chamber() -> void:
	# Two arcaded sides frame the escapement. Their setbacks continue the
	# piers, and the back face is an open service gallery, not a second dial.
	m=frame
	for s:float in SIGNS:
		for w:float in SIGNS:
			m=frame
			var foot:=Vector3(s*3.066,0.,w*2.089)
			_stone_block(foot,5.49,5.808,.568,.467,CHALK)
			_stone_block(foot,5.81,11.168,.464,.416,STONE)
			_stone_block(foot,11.168,11.35,.441,.535,CHALK)
			_stone_block(foot,11.35,11.473,.545,.545,OXIDE,CAST)
			m=tracery
			_rib(foot+Y*11.40,Vector3(.0,12.453,w*2.089),.293,BRONZE)
			_rib(foot+Y*10.08,Vector3(1.42*s,12.03,w*2.089),.138,OXIDE)
			for k:float in SIGNS:
				_box(foot+Vector3(s*.451,8.513,k*.21),Vector3(.055,5.48,.06),OXIDE)
			var slit:=foot+X*s*.453+Y*8.507
			_box(slit,Vector3(.072,4.56,.278),PORCELAIN,GLAZE)
			_box(slit+X*s*.045,Vector3(.028,3.422,.064),ICE,JADE)
			_box(foot+Z*w*.451+Y*8.519,Vector3(.322,4.559,.065),PORCELAIN,GLAZE)
			_box(foot+Z*w*.501+Y*8.519,Vector3(.114,4.287,.039),BRONZE,CAST)
			for k in [6.554,8.519,10.484]:
				_box(foot+Z*w*.548+Y*k,Vector3(.229,.229,.098),GILT,EDGE,Basis(Z,PI*.25))
				_box(foot+Z*w*.607+Y*k,Vector3(.156,.156,.044),ICE,JADE,Basis(Z,PI*.25))
		var n:=X*s
		var u:=-Z*s
		var rot:=Basis(u,Y,n)
		# Balcony and corbel outriggers over the east and west openings.
		m=frame
		_box(n*3.427+Y*5.684,Vector3(1.456,.14,4.917),EARTH,LIME)
		m=tracery
		_box(n*3.438+Y*5.782,Vector3(1.45,.077,4.848),OXIDE,CAST)
		for j in 4:
			var corner:=n*3.5+Z*(j-1.5)*1.388
			_rib(corner+Y*5.022,corner+Y*5.635+n*.558,.139,OXIDE,CAST,.68)
		_balustrade(n*4.046+Y*5.82+Z*2.29,n*4.046+Y*5.82-Z*2.29,10)
		for w:float in SIGNS:
			_balustrade(n*3.509+Y*5.82+Z*2.29*w,n*4.046+Y*5.82+Z*2.29*w,1)
		# A high trio of lancet windows behind the catwalk. Lattice and
		# glazing live at different depths so parallax survives up close.
		m=frame
		_box(n*2.81+Y*8.695,Vector3(.29,6.414,3.65),BLACK,GLAZE)
		_box(n*3.16+Y*11.05,Vector3(.772,.84,3.79),STONE,LIME)
		m=tracery
		_box(n*3.31+Y*11.414,Vector3(.666,.16,4.55),OXIDE)
		for j in range(-1,2):
			var base:=n*3.014+u*j*1.05+Y*6.082
			var h:=3.82 if j else 4.17
			_box(base+Y*h*.5,Vector3(.858,h,.143),VERDE,GLAZE,rot)
			_box(base+Y*h*.5+n*.083,Vector3(.674,h-.152,.051),Color("72aeab"),JADE,rot)
			var tip:=base+Y*h
			m.tri(tip+n*.11-u*.337,tip+n*.11+u*.337,tip+n*.11+Y*.475,ICE,JADE)
			for w:float in SIGNS:
				var p:=base+u*w*.467+n*.191
				_box(p+Y*h*.5,Vector3(.113,h,.316),OXIDE,CAST,rot)
				_rib(p+Y*h,tip+n*.19+Y*.59,.145,BRONZE)
				for i in 3:
					var f:=base+n*.126+Y*(i+.58)*(h/3.)
					_rib(f-u*.353,f+u*.353+Y*w*.9,.035,PORCELAIN,GLAZE)
			_rib(base+n*.147,tip+n*.147+Y*.56,.058,BRONZE)
			_box(base+n*.21,Vector3(.969,.142,.318),CHALK,LIME,rot)
		# Diagonal bracing for the rear bearings.
		_rib(Vector3(3.043*s,5.58,-1.678),Vector3(.0,11.668,-1.678),.195,OXIDE)
		_rib(Vector3(3.043*s,11.273,-1.702),Vector3(.0,6.31,-1.702),.136,BRONZE)
	_box(Y*5.616-Z*2.40,Vector3(6.11,.202,.973),ASH,LIME)
	_balustrade(Vector3(-2.688,5.718,-2.756),Vector3(2.688,5.718,-2.756),12)
	# Circular trusses at the two ends of the vault carry the drum above.
	m=frame
	_turn(AXLE,Z,[Vector2(-2.34,2.643),Vector2(-2.29,2.763),Vector2(2.17,2.763),Vector2(2.17,2.614),Vector2(-2.34,2.52),Vector2(-2.34,2.643)],
		[BRONZE,BLUE,OXIDE,BLACK,PORCELAIN],CAST,36)
	m=tracery
	_rim(AXLE-Z*2.274,Z,2.831,.199,.19,OXIDE,CAST,36)
	_rim(AXLE-Z*2.376,Z,2.797,.053,.048,GILT,EDGE,36)
	for j in 24:
		var a:=TAU*j/24.
		var v:=Y.rotated(Z,a)
		var p:=AXLE+v*2.696-Z*2.398
		_box(p,Vector3(.065,.117,.037),ICE if j%6==0 else COPPER,JADE if j%6==0 else CAST,Basis(Z,a))

# Draft the Roman chapter ring directly into the enamel, in one draw. Each
# serif is a true-width stroke and the lower numerals turn towards the viewer.
func _stroke(p:Vector3,q1:Vector3,w:float,c:Color) -> void:
	var u := Z.cross(q1-p).normalized()*(w*.5)
	m.face(p-u,q1-u,q1+u,p+u,c,GLYPH)

func _numeral(index:int) -> void:
	var a:=-TAU*index/12.
	var up:=Y.rotated(Z,a)
	var u:=X.rotated(Z,a)
	var caption:String=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][index]
	var h:=.233 if index%3==0 else .211
	var center:=AXLE+Z*2.636+up*2.438
	if index>=4 and index<=8:
		up=-up
		u=-u
	var span:=0.
	for glyph in caption: span+=.169 if glyph=="I" else .335
	var o:=center-u*span*.5
	var ink:=MILK if index%3 else CREAM
	for glyph in caption:
		var len:=.169 if glyph=="I" else .335
		var b:=o+u*len*.5
		var hi:=b+up*h
		var lo:=b-up*h
		if glyph=="I":
			_stroke(lo,hi,.074,ink)
			for k in [hi,lo]: _stroke(k-u*.068,k+u*.068,.037,ink)
		else:
			var v:=u*.122
			var foot:=v*.91 if glyph=="X" else Vector3.ZERO
			_stroke(hi-v,lo+foot,.076,ink)
			_stroke(hi+v,lo-foot,.054,ink)
			for s:float in SIGNS:
				_stroke(hi+v*s-u*.045,hi+v*s+u*.045,.035,ink)
		o+=u*len

func _clock() -> void:
	m=frame
	# Rolled rim / return / recess / enamel chapter ring / dark inner bevel.
	_turn(AXLE,Z,[Vector2(1.954,3.124),Vector2(2.047,3.301),Vector2(2.509,3.301),Vector2(2.605,3.176),
		Vector2(2.616,3.071),Vector2(2.548,3.023),Vector2(2.548,1.947),Vector2(2.67,1.901),
		Vector2(2.678,1.797),Vector2(2.503,1.668),Vector2(1.94,1.668),Vector2(1.954,3.124)],
		[OXIDE,EARTH,BRONZE,GILT,OXIDE,BLUE,BRONZE,GILT,PORCELAIN,BLACK,EARTH],CAST,SIDES)
	m=tracery
	_rim(AXLE+Z*2.608,Z,3.283,.036,.044,GILT,EDGE,SIDES)
	_rim(AXLE+Z*2.563,Z,2.799,.041,.046,COPPER,EDGE,SIDES)
	_rim(AXLE+Z*2.567,Z,2.111,.032,.043,VERDE,JADE,SIDES)
	_rim(AXLE+Z*2.537,Z,1.699,.04,.055,ICE,JADE,SIDES)
	for i in 12:
		var start:=-PI/12.-i*PI/6.
		var rot:=Basis(Z,start)
		# Scalloped midnight sectors behind the raised lettering.
		var old:=Y.rotated(Z,start+.008)
		for j in 4:
			var dir:=Y.rotated(Z,start+.008+(j+1)*(PI/6.-.016)/4.)
			var p:=AXLE+Z*2.578
			m.face(p+old*2.103,p+old*2.749,p+dir*2.749,p+dir*2.103,
				PORCELAIN if i%2 else PORCELAIN.darkened(.17),GLAZE)
			old=dir
		var a:=AXLE+Z*2.603+rot.y*2.435
		m.face(a-rot.y*.274,a+rot.x*.054,a+rot.y*.274,a-rot.x*.054,VERDE,JADE)
		_numeral(i)
	for i in 60:
		var t:=TAU*i/60.
		var axis:=Y.rotated(Z,t)
		var rot:=Basis(Z,t)
		var big:=i%5==0
		_box(AXLE+axis*2.918+Z*2.591, Vector3(.093,.191,.07) if big else Vector3(.033,.099,.063),
			CREAM if big else GILT,GLYPH if big else EDGE,rot)
		if big:
			_box(AXLE+axis*3.204+Z*2.646,Vector3(.126,.133,.105),VERDE,JADE,Basis(Z,t+PI*.25))
		if i%2==0:
			_box(AXLE+axis*1.996+Z*2.609,Vector3(.047,.085,.057),COPPER,EDGE,rot)
	# Opposing trunnions carry the entire weight into the masonry towers.
	for s:float in SIGNS:
		var p:=AXLE+X*s*3.445
		_box(p+Z*2.305,Vector3(.443,.75,.93),OXIDE)
		_box(p+Z*2.788,Vector3(.338,.625,.102),COPPER)
		_rim(p+Z*2.855,Z,.139,.058,.081,GILT,EDGE,10)
		_rod(p+Z*2.733,p+Z*2.917,.08,ICE,JADE,8,true)
		_rib(p+Z*2.361,Vector3(s*3.468,5.551,2.361),.27,BRONZE,CAST,1.41)
		_rib(p+Z*2.361,Vector3(s*3.468,11.15,2.361),.20,OXIDE)
		_rib(Vector3(2.96*s,5.527,2.448),Vector3(1.764*s,6.493,2.448),.212,OXIDE)
	_mechanism()
	_hand(false)
	_hand(true)
	m=tracery
	_turn(AXLE,Z,[Vector2(2.621,.144),Vector2(2.938,.145),Vector2(2.975,.248),Vector2(3.043,.219),
		Vector2(3.07,.153),Vector2(3.10,.131)],[BLACK,OXIDE,COPPER,GILT,OXIDE],CAST,16,true)
	_turn(AXLE,Z,[Vector2(3.105,.114),Vector2(3.159,.066)],[ICE],GLYPH,12,true)

func _mechanism() -> void:
	# Two orthogonal trains at opposite ends of one keyed through-shaft.
	# Each contact pair has the same pitch, .0875, and opposed tangential
	# speed. The rear inspection gallery shows the second train in full.
	m=tracery
	_rod(AXLE-Z*2.17,AXLE+Z*2.956,.096,GILT,EDGE,12,true)
	var gears := load(TRAIN) as GDScript if ResourceLoader.exists(TRAIN) else null
	var main:Mesh = gears.gear(1.05,24,.208) if gears else null
	var satellite:Mesh = gears.gear(.7,16,.174) if gears else null
	var alloy:=coat.duplicate() as ShaderMaterial
	alloy.set_shader_parameter(&"train",true)
	alloy.resource_name="Chronos / backlit bronze escapement"
	for face:float in SIGNS:
		var n:=Z*face
		var u:=X if face>0. else Y
		var center:=AXLE+n*2.09
		_rib(AXLE+n*1.788-u*2.74,AXLE+n*1.788+u*2.74,.277,BRONZE)
		if face<0.:
			# Brass and cobalt stepped flange provides contrast behind the wheel train.
			_rim(AXLE-Z*1.394,Z,2.589,.156,.089,VERDE,GLAZE,36)
			_rim(AXLE-Z*1.397,Z,2.455,.041,.093,GILT,EDGE,36)
			_rim(AXLE-Z*1.384,Z,1.349,.075,.133,BRONZE,CAST,32)
			for j in 12:
				var d:=X.rotated(Z,TAU*j/12.)
				_rib(AXLE-Z*1.396+d*1.325,AXLE-Z*1.396+d*2.497,.057,COPPER,CAST,.69)
		for j in range(-1,2):
			var p:=center+u*1.75*j
			var pin:=.096 if not j else .062
			_rod(p-n*.34,p+n*.183,pin,GILT,EDGE,10,true)
			if not (j==0 and face>0.):
				_turn(p,n,[Vector2(.153,.212),Vector2(.186,.202),Vector2(.249,.133),Vector2(.266,.119)],
					[OXIDE,COPPER,VERDE],CAST,12,true)
				_rod(p+n*.26,p+n*.282,.073,ICE,JADE,8,true)
			if gears:
				var disk:=MeshInstance3D.new()
				disk.name=("SouthWheel" if face>0. else "NorthWheel")+str(j+1)
				disk.mesh=main if not j else satellite
				disk.material_override=alloy
				disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				disk.position=p
				house.add_child(disk)
				_drive(disk,Z,-TAU/36. if not j else TAU/24.,0. if not j else PI/16.)

func _hand(minute:bool) -> void:
	m=Batch.new()
	var reach:=2.889 if minute else 2.163
	var hue:=BLUEFIRE if minute else MILK
	var width:=.138 if minute else .198
	# Chased outline and an open spear point, each on a separate arbor.
	var stem:=Y*(reach-.565)
	_span(-Y*.49,stem,X*width*.637,-Z*.037,OXIDE,CAST,.792)
	_span(-Y*.465+Z*.048,stem+Z*.048,X*width*.353,-Z*.019,hue,GLYPH,.692)
	for s:float in SIGNS:
		var off:=X*width*s+stem+Y*.204
		_rib(stem-Y*.165,off,.105,GILT,EDGE)
		_rib(off,Y*reach,.089,hue,GLYPH,.42)
	_rim(-Y*.495,Z,.153,.064,.084,GILT,EDGE,12)
	_box(-Y*.495,Vector3(.093,.093,.055),VERDE,JADE,Basis(Z,PI*.25))
	var hand:=_put(house,"MinuteHand" if minute else "HourHand",m,AXLE+Z*(2.913 if minute else 2.764))
	_drive(hand,Z,-TAU/216. if minute else -TAU/2592.,-PI/3. if minute else .966)
	m=frame

func _steeple() -> void:
	# A barrel roof in seamed green copper. The taller off-axis bell lantern
	# is carried by the western pier; the companion on the east is truncated.
	m=frame
	var left:=Vector3(-3.53,11.361,0)
	for i in 14:
		var t:=PI*(i+1)/14.
		var end:=Vector3(-3.53*cos(t),11.361+1.329*sin(t),0.)
		var d:=Z*2.387
		var c:=VERDE if i%2==0 else VERDE.darkened(.162)
		m=frame
		m.face(left+d,end+d,end-d,left-d,c,CAST)
		m.face(left-d,end-d,end+d,left+d,EARTH,LIME)
		m=tracery
		_rib(left+d,end+d,.104,BRONZE)
		_rib(left-d,end-d,.104,BRONZE)
		_rib(left-d,left+d,.065,PATINA)
		for s:float in SIGNS:
			var corner:=Vector3(.0,11.10,s*2.194)
			var off:=Z*s*2.194
			m.tri(corner,end+off,left+off,PORCELAIN,GLAZE)
			m.tri(corner,left+off,end+off,BLUE,LIME)
		left=end
	for s:float in SIGNS:
		var base:=Vector3(s*3.06,11.463,2.089)
		var high:=s<0.
		var height:=1.977 if high else 1.06
		m=frame
		_turn(base,Y,[Vector2(-.063,.642),Vector2(.202,.692),Vector2(.416,.539),Vector2(height+.228,.476),Vector2(height+.423,.624)],
			[OXIDE,CHALK,STONE,BRONZE],LIME,8,true)
		m=tracery
		for j in 8:
			var u:=X.rotated(Y,TAU*(j+.5)/8.)
			var a:=base+Y*.49+u*.485
			var b:=base+Y*(height+.15)+u*.447
			_rib(a,b,.203,BLUE,GLAZE)
			_rib(a+u*.104,b+u*.104,.089,HONEY,JADE)
		var top:=base+Y*(height+.405)
		_turn(top,Y,[Vector2(-.087,.592),Vector2(.034,.709),Vector2(.141,.669),Vector2(.225,.494)],
			[EARTH,COPPER,OXIDE],CAST,8,true)
		if high:
			_turn(top,Y,[Vector2(.171,.229),Vector2(.301,.39),Vector2(.934,.366),Vector2(1.052,.23)],
				[HONEY,MILK,HONEY],GLYPH,8,true)
			for j in 8:
				var d:=X.rotated(Y,TAU*j/8.)*.525
				_rib(top+d+Y*.095,top+d+Y*1.104,.094,OXIDE)
			top+=Y*.922
		var rise:=1.516 if high else 1.193
		_turn(top,Y,[Vector2(.099,.636),Vector2(.184,.719),Vector2(.333,.523),Vector2(.66,.36),Vector2(rise,.052)],
			[BRONZE,PATINA,VERDE,PORCELAIN],CAST,8,true)
		_rod(top+Y*rise,top+Y*(rise+.605),.035,GILT,EDGE,6,true)
		_rim(top+Y*(rise+.187),Z,.161,.064,.08,GILT,EDGE,12)
	# The ridge finial rises directly out of the copper barrel roof.
	_box(Vector3(0,12.606,1.956),Vector3(.553,.301,.591),OXIDE)
	_rod(Y*12.62+Z*1.956,Y*13.931+Z*1.956,.061,GILT,EDGE,8,true)
	_rim(Y*13.228+Z*1.956,Z,.462,.093,.13,BRONZE,CAST,24)
	_box(Y*13.228+Z*1.956,Vector3(.279,.279,.23),ICE,GLYPH,Basis(Z,PI*.25))

func _heart() -> void:
	m=tracery
	var heart:=Node3D.new()
	heart.name="HeartOfTime"
	heart.position=THROAT
	house.add_child(heart)
	for s:float in SIGNS:
		var arm:=X*s
		_turn(THROAT,arm,[Vector2(.992,.053),Vector2(1.179,.053),Vector2(1.21,.183),Vector2(1.343,.189),
			Vector2(1.369,.137),Vector2(1.504,.107)], [GILT,OXIDE,COPPER,VERDE,BRONZE],CAST,12,true)
		_rim(THROAT+arm*1.28,arm,.202,.036,.047,GILT,EDGE,12)
	# Each pivot is carried by the preceding ring; rotating the entire assembly
	# around a single axis would shear the bearings through the mechanism.
	var anchor:Node3D=heart
	for j in 3:
		m=Batch.new()
		var r:=1.089-.229*j
		var pins:=Y if j%2==0 else X
		var depth:=.13-j*.012
		var paint:Color=[BRONZE,VERDE,OXIDE][j]
		var count:=24 if q==0 else 36
		var thick:=.047-j*.005
		var d:=depth*.5
		_turn(Vector3.ZERO,Z,[Vector2(-d,r-thick),Vector2(-d*.65,r),Vector2(d*.65,r),Vector2(d,r-thick),
			Vector2(d,r-.116),Vector2(-d,r-.116),Vector2(-d,r-thick)],
			[GILT,paint,COPPER,paint,GILT,paint],CAST,count)
		_rim(Vector3.ZERO,Z,r+.001,.021,d*.411,ICE if j==1 else GILT,JADE if j==1 else EDGE,count)
		for s:float in SIGNS:
			# Axles occupy only the gap between the moving rings.
			var low:=r-.27 if j<2 else .353
			_rod(pins*low*s,pins*r*s,.039,COPPER,EDGE,8,true)
			_turn(pins*s*(r-.05),Z,[Vector2(-d-.052,.057),Vector2(-d-.014,.086),Vector2(d+.014,.086),
				Vector2(d+.053,.056),Vector2(d+.056,.035)], [COPPER,OXIDE,GILT,VERDE],CAST,8,true)
			_rod(pins*s*(r-.05)+Z*(d+.048),pins*s*(r-.05)+Z*(d+.076),.038,ICE,JADE,8,true)
		var nt:=48 if j==0 else 24
		for i in nt:
			var t:=TAU*i/nt
			var u:=X.rotated(Z,t)
			var v:=Y.rotated(Z,t)
			var major:=i%4==0
			var p:=u*(r-.077)
			var dx:=u*(.029 if major else .016)
			var dy:=v*(.022 if major else .012)
			for s:float in SIGNS:
				var o:=p+Z*s*(d+.002)
				m.face(o-dx-dy*s,o+dx-dy*s,o+dx+dy*s,o-dx+dy*s,BLUEFIRE if major else MILK,GLYPH)
		var part:=_put(anchor,["OuterGimbal","MeridianYoke","QuartzCradle"][j],m,Vector3.ZERO)
		_drive(part,X if j%2==0 else Y,[.174,-.234,.29][j],[-.129,.934,-1.226][j])
		anchor=part
	m=Batch.new()
	# Staggered rows of facets surround a luminous vein; no alpha shells.
	var lat:=7 if q==0 else 9
	var lon:=12 if q==0 else 16
	var south:=-Y*.382
	var north:=Y*.382
	for j in lat:
		var t0:=PI*(float(j)/lat-.5)
		var t1:=PI*(float(j+1)/lat-.5)
		var r0:=cos(t0)*.382
		var r1:=cos(t1)*.382
		var p0:=Y*sin(t0)*.382
		var p1:=Y*sin(t1)*.382
		var offset:=PI*(j%2)/lon
		var next:=PI*((j+1)%2)/lon
		for i in lon:
			var u:=TAU*float(i)/lon
			var v:=TAU*float(i+1)/lon
			var a:=p0+X.rotated(Y,u+offset)*r0
			var b:=p0+X.rotated(Y,v+offset)*r0
			var c:=p1+X.rotated(Y,v+next)*r1
			var d:=p1+X.rotated(Y,u+next)*r1
			var hue:=ICE.lerp(PATINA,float((i+2*j)%5)*.217)
			if not j: m.tri(south,c,d,hue,GEM)
			elif j==lat-1: m.tri(a,b,north,hue,GEM)
			else:
				m.tri(a,b,c,hue,GEM)
				m.tri(a,c,d,hue.lightened(.162),GEM)
	# R09 owns the station clock. The named jewel accepts values on [0,1].
	var sync:=_put(heart,"Sync",m,Vector3.ZERO)
	var jewel:=coat.duplicate() as ShaderMaterial
	jewel.resource_name="Chronos / Heart of Time – meridian state"
	sync.material_override=jewel
	sync.set_meta(&"chrono_sync",true)
	m=frame

const SURFACE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform bool fine = true;
uniform bool train = false;
uniform float alignment : hint_range(0.,1.) = 0.;
varying vec3 site;
varying vec3 axis;
varying vec3 ambient_glaze;
void vertex(){
	site=VERTEX;
	axis=abs(NORMAL);
	vec3 p=vec3(abs(site.x)-3.06,site.y-1.67,abs(site.z)-2.89);
	vec3 b=site-vec3(0.,3.60,0.);
	ambient_glaze=vec3(.267,.121,.026)/(1.+dot(p,p)*3.42)
		+vec3(.013,.113,.139)/(1.+dot(b,b)*.72);
	// A soft bounce on the south-facing brass, under the sunset backlight.
	float front=smoothstep(.04,2.1,site.z)*smoothstep(2.1,6.6,site.y);
	ambient_glaze+=COLOR.rgb*vec3(.266,.217,.151)*front*(.58+.42*max(0.,NORMAL.z));
}
float hash(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.1030,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float vein(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec3 c=COLOR.rgb;
	vec3 e=ambient_glaze;
	float metal=0.;
	float rough=.45;
	float fresnel=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float d=max(length(dFdx(site)),length(dFdy(site)));
	float closeup=1.-smoothstep(.012,.065,d);
	vec2 uv=axis.y>.78 ? site.xz : (axis.x>axis.z ? site.zy : site.xy);
	float stain=.5;
	float scratches=.5;
	if(fine && UV.x<1.5 && !train){
		stain=vein(uv*vec2(2.14,1.58)+site.xz*.19);
		if(closeup>.01) scratches=vein(uv*vec2(47.7,30.2)+stain);
	}
	if(train){
		metal=UV.x;
		rough=UV.y;
		e=c*vec3(.195,.143,.086);
		if(closeup>.005) c*=1.+.037*sin(length(site.xy)*330.)*closeup;
	}else if(UV.x<.5){
		float course=site.y*2.15+.05*sin(uv.x*2.08+stain);
		float cut=abs(fract(course)-.5);
		float joint=(1.-smoothstep(.008,.025+d,cut))*closeup*(1.-step(.7,axis.y));
		float line=uv.y*13.+uv.x*2.231+stain*7.+scratches*.76;
		float grain=.064*sin(line)+.041*sin(line*3.1)*closeup;
		float pits=1.-smoothstep(.0,.117,scratches);
		float fossil=0.;
		if(fine && closeup>.015){
			float t=uv.x*.79+uv.y+sin(uv.y*1.1)*.33+stain*.37+scratches*.014;
			fossil=(1.-smoothstep(.002,.021+d,abs(fract(t*.61)-.5)))*smoothstep(.456,.72,stain);
			grain+=(hash(floor(uv*197.))-.5)*.11*(1.-smoothstep(.003,.012,d));
		}
		c*=.77+.317*stain+.123*scratches+grain-.174*joint-.116*pits*closeup-.166*fossil;
		c*=.62+.38*smoothstep(-.046,.65,site.y);
		c=mix(c,vec3(.369,.399,.392),smoothstep(.64,.99,stain)*.27);
		rough=.84;
	}else if(UV.x<1.5){
		float weather=smoothstep(.633,.92,stain*.652+scratches*.348);
		vec3 oxide=c.r>c.g ? vec3(.086,.335,.329) : vec3(.162,.233,.279);
		c=mix(c,oxide,.423*weather);
		c*=.808+.256*stain+.127*scratches;
		metal=.31;
		rough=.392+.204*weather;
		e+=vec3(.092,.066,.059)*fresnel*fresnel;
	}else if(UV.x<2.5){
		rough=.224;
		e+=vec3(.043,.061,.084)*fresnel*fresnel;
		if(fine && closeup>.01) c*=.98+.06*scratches;
	}else{
		vec3 n=normalize(site);
		float w=clamp(1.-dot(n,normalize(vec3(.32,.68,.4))),0.,1.);
		float line=abs(n.y+.075*sin(n.z*7.)-.132*sin(n.x*8.));
		float band=1.-smoothstep(.01,.054+d,line);
		float flame=pow(1.-fresnel,5.);
		c=mix(c,vec3(.99,.52,.163),.81*alignment);
		float fleck=step(.994,hash(floor(n.xy*41.+n.z*16.)));
		e=vec3(.362,.584,.539)*flame+.621*band*vec3(1.,.823,.568)+fleck*vec3(.46,.51,.525);
		c*=.67+.267*flame;
		e+=c*(.14+.26*fresnel+.063*w)+vec3(.22,.064,.012)*alignment;
		rough=.213;
	}
	e+=c*(.057+(train ? 0. : UV.y));
	if(!OUTPUT_IS_SRGB){c=pow(max(c,vec3(0.)),vec3(2.2));e=pow(max(e,vec3(0.)),vec3(2.2));}
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=rough;
	EMISSION=e;
}
"""
