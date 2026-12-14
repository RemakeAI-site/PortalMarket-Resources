extends RefCounted

## Кубариум · грузовой двор и северная эстакада. No runtime callbacks here:
## cub_motion may animate the seven named mesh origins, never individual parts.
## Traversal: the scale forecourt x<=17 and the crossing under the arch x=9.1
## are open. Only posts, rolling stock at rest, machinery and rails at chest
## height have bodies. The low rail bed and the footway follow the terrain.

const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const O := Vector3.ZERO
const S := [-1.,1.]
const BED := 18.80
const LINE := 21.10
const BRIDGE := -25.50
const CART := .36
const INK := Color("181c2a")
const COAL := Color("262a38")
const STEEL := Color("414c62")
const IRON := Color("637281")
const NICKEL := Color("afb4ae")
const POLISH := Color("e1d3b9")
const BLUE := Color("18545d")
const GREEN := Color("277179")
const GLASS := Color("408c97")
const SHADE := Color("7e3b2e")
const COPPER := Color("bd603b")
const HOT := Color("e88341")
const GOLD := Color("edaa55")
const LIP := Color("ffce7f")
const LAMP := Color("ffcf78")
const ICE := Color("9becf2")
const STONE := Color("615563")
const PALE := Color("92818a")
const SHINE := Color("c494f4")
const ORE := [Color("735090"), Color("624687"), Color("a475c7"), Color("695476"), Color("9256bc")]
const PINS := [.3,6.1,12.1,17.42]
const MARK := &"CubIndustry"

# One opaque finish. Vertex colour holds the painted colour before wear, UV.x
# distinguishes steel/oxide/stone and UV.y powers tiny embedded work lights.
# Noise is object-local: wear travels with a moving drum or mine car.
const LACQUER := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
varying vec3 site;
uniform bool fine = true;
void vertex() { site = VERTEX; }
float grain(vec3 p) {
    p=fract(p*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
void fragment() {
    vec3 c=COLOR.rgb;
    if(!OUTPUT_IS_SRGB) { c=pow(c,vec3(2.2)); }
    float polish=UV.x;
    float scratch=0.;
    if (fine) {
        float pixel=max(length(dFdx(site)),length(dFdy(site)));
        float speck=grain(floor(site*76.));
        float lines=grain(floor(site*vec3(9.,180.,13.)));
        float face=grain(floor(site*vec3(7.,11.,7.)));
        float mottled=(face-.5)*.045*(1.-smoothstep(.046,.16,pixel));
        scratch=(speck-.5)*(1.-smoothstep(.008,.028,pixel));
        float hair=(lines-.5)*(1.-smoothstep(.003,.011,pixel));
        c*=1.+mottled+scratch*mix(.19,.084,polish)+hair*.105;
    }
    ALBEDO=c;
    METALLIC=polish*.69;
    ROUGHNESS=clamp(.87-polish*.60+scratch*.11,.23,.96);
    EMISSION=c*UV.y;
}
"""

# Packed indexed faces keep the number of draw submissions independent of
# sleepers, truss bays, helical flights and fasteners. All normals authored
# outwards; indices use Godot clockwise winding. No scene-tree baking pass.
class Batch:
	var pts := PackedVector3Array()
	var paint := PackedColorArray()
	var norms := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	
	func tri(a: Vector3,b: Vector3,c: Vector3,tone: Color,m: float=.52,e: float=0.) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := pts.size()
		var mat := Vector2(m,e)
		pts.append(a); pts.append(b); pts.append(c)
		for j in 3:
			norms.append(n); paint.append(tone); uv.append(mat)
		idx.append(i); idx.append(i+2); idx.append(i+1)

	func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,m: float=.52,e: float=0.) -> void:
		var n := (b-a).cross(c-a).normalized()
		var i := pts.size()
		var mat := Vector2(m,e)
		pts.append(a); pts.append(b); pts.append(c); pts.append(d)
		for j in 4:
			norms.append(n); paint.append(tone); uv.append(mat)
		idx.append(i); idx.append(i+2); idx.append(i+1)
		idx.append(i); idx.append(i+3); idx.append(i+2)

	func finish() -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = pts
		data[Mesh.ARRAY_NORMAL] = norms
		data[Mesh.ARRAY_COLOR] = paint
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return m

var at: Callable
var level: int
var rig: Node3D
var solids: StaticBody3D
var alloy: ShaderMaterial
var b := Batch.new()

static func build(root: Node3D, foot: Callable, q: int) -> void:
	if not is_instance_valid(root) or not foot.is_valid() or root.has_node(NodePath(MARK)): return
	var kit = new()
	kit._install(root,foot,clampi(q,0,2))

func _install(root: Node3D,foot: Callable,q: int) -> void:
	level = q
	at = foot
	rig = Node3D.new()
	rig.name = MARK
	root.add_child(rig)
	solids = StaticBody3D.new()
	solids.name = &"Footings"
	solids.collision_mask = 0
	rig.add_child(solids)
	alloy = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = LACQUER
	alloy.shader = shader
	alloy.resource_name = "Cubarium / mill finish"
	alloy.set_shader_parameter(&"fine",level>0)
	_ground_rail()
	_flush(&"BrakeSiding")
	_gantry()
	_flush(&"TravellingBridge")
	_sorter()
	_flush(&"Concentrator")
	_moving_plant()
	_viaduct()
	_flush(&"CopperViaduct")
	_footpath()
	_flush(&"InspectorsWalk")
	_shuttle()
	_flush(&"OreShuttle",Vector3(7.6,4.2,BRIDGE))

static func quality(_app,root: Node3D,q: int) -> void:
	var holder := root.get_node_or_null(NodePath(MARK))
	if not holder: return
	var main := holder.get_node_or_null("TravellingBridge") as MeshInstance3D
	if not main: return
	main.material_override.set_shader_parameter(&"fine",q>0)
	for name in [&"TravellingBridge",&"Concentrator",&"CopperViaduct",&"BrakeSiding",&"OreShuttle"]:
		var m := holder.get_node_or_null(NodePath(name)) as MeshInstance3D
		if m: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _flush(tag: StringName,p:=O,parent: Node3D=null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = tag
	mesh.mesh = b.finish()
	mesh.mesh.resource_name = tag
	mesh.position = p
	mesh.material_override = alloy
	if level==0 or tag not in [&"TravellingBridge",&"Concentrator",&"CopperViaduct",&"BrakeSiding",&"OreShuttle"]:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent: parent.add_child(mesh)
	else: rig.add_child(mesh)
	b = Batch.new()
	return mesh

func _solid(p: Vector3,size: Vector3,slope:=.0) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position = p
	collider.rotation.z = slope
	solids.add_child(collider)

# Extrude an oriented rectangle, with optional taper or skew.
func _span(a: Vector3,c: Vector3,x: Vector3,y: Vector3,r: Vector3,t: Vector3,col: Color,m:=.52,lit:=.0,cap:=true) -> void:
	var a0:=a-x-y; var a1:=a+x-y; var a2:=a+x+y; var a3:=a-x+y
	var b0:=c-r-t; var b1:=c+r-t; var b2:=c+r+t; var b3:=c-r+t
	b.quad(a0,a1,b1,b0,col.darkened(.16),m,lit)
	b.quad(a1,a2,b2,b1,col,m,lit)
	b.quad(a2,a3,b3,b2,col.lightened(.047),m,lit)
	b.quad(a3,a0,b0,b3,col,m,lit)
	if cap:
		b.quad(a3,a2,a1,a0,col,m,lit)
		b.quad(b0,b1,b2,b3,col,m,lit)

func _box(p: Vector3,d: Vector3,c: Color,m:=.52,e:=.0) -> void:
	var a:=X*(d.x*.5); var h:=U*(d.y*.5); var k:=Z*(d.z*.5)
	_span(p-k,p+k,a,h,a,h,c,m,e)

func _bar(a: Vector3,c: Vector3,w: float,col: Color,h:=.0,m:=.52,e:=.0,cap:=true) -> void:
	var axis := (c-a).normalized()
	var r := (U if absf(axis.y)<.98 else Z).cross(axis).normalized()
	var t := axis.cross(r)
	r*=w*.5
	t*=(h if h>0. else w)*.5
	_span(a,c,r,t,r,t,col,m,e,cap)

func _taper(a: Vector3,w: float,d: float,c: Vector3,ww: float,dd: float,col: Color,m:=.47) -> void:
	_span(a,c,X*(w*.5),-Z*(d*.5),X*(ww*.5),-Z*(dd*.5),col,m)

# Lathed detail around cardinal or inclined axes. Caps can be omitted at joints.
func _cyl(p: Vector3,axis: Vector3,length: float,radius: float,c: Color,n: int=8,m:=.62,e:=.0,caps:=true) -> void:
	if level==0: n=mini(n,8 if radius>.17 else 6)
	var r := (U if absf(axis.y)<.98 else Z).cross(axis).normalized()*radius
	var t := axis.cross(r)
	var a:=p-axis*(length*.5); var f:=p+axis*(length*.5)
	var v:=r
	for j in n:
		var angle := TAU*(j+1)/n
		var d := r*cos(angle)+t*sin(angle)
		b.quad(a+v,a+d,f+d,f+v,c,m,e)
		if caps:
			b.tri(a,a+d,a+v,c.darkened(.07),m,e)
			b.tri(f,f+v,f+d,c,m,e)
		v=d

func _rim(p: Vector3,r: Vector3,t: Vector3,thick: float,band: float,c: Color,n:=12,m:=.74) -> void:
	var h := r.cross(t).normalized()*thick*.5
	var v:=r
	var k:=1.-band/r.length()
	for j in n:
		var angle := TAU*(j+1)/n
		var d := r*cos(angle)+t*sin(angle)
		b.quad(p+v-h,p+d-h,p+d+h,p+v+h,c,m)
		b.quad(p+v+h,p+d+h,p+d*k+h,p+v*k+h,c,m)
		b.quad(p+v*k+h,p+d*k+h,p+d*k-h,p+v*k-h,c.darkened(.28),m)
		b.quad(p+v*k-h,p+d*k-h,p+d-h,p+v-h,c,m)
		v=d

# The exposed end of an embedded hexagonal fastening does not need a cylinder.
func _bolt(p: Vector3,normal: Vector3,r:=.035,c:=NICKEL) -> void:
	if level==0 and r<.04: return
	var x := (U if absf(normal.y)<.98 else Z).cross(normal).normalized()*r
	var y := normal.cross(x)
	var k:=x*.5; var h:=y*.866
	var a:=p+x; var d:=p-x
	b.quad(a,p+k+h,p-k+h,d,c,.79)
	b.quad(d,p-k-h,p+k-h,a,c.darkened(.14),.79)

func _curve(a: Vector3,mid: Vector3,end: Vector3,w: float,c: Color,steps:=7) -> void:
	var p:=a
	for j in steps:
		var t:=float(j+1)/steps
		var q:=a.lerp(mid,t).lerp(mid.lerp(end,t),t)
		var d:=(q-p).normalized()*w*.18
		_bar(p-d,q+d,w,c,w,.4,0.,false)
		p=q

# Angled warning plates sit on a continuous painted backing. No transparency.
func _hazard(p: Vector3,face: Vector3,w: float,h: float,count: int) -> void:
	var r:=U.cross(face)
	var half:=r*w*.5
	var v:=U*h*.5
	b.quad(p-half-v,p+half-v,p+half+v,p-half+v,INK,.23)
	var unit:=w/count
	for j in count:
		var a:=p-half+r*(j+.06)*unit+face*.005
		var lean:=r*unit*.41
		b.quad(a-v,a-v+lean,a+v+lean*2.,a+v+lean,HOT if j%3==2 else GOLD,.32,.045)

func _crystal(p: Vector3,h: float,r: float,k: int) -> void:
	var offset:=Vector3(.34*sin(k*1.83),1.,.26*cos(k*2.7))*h
	var high:=p+offset*.72
	var tip:=p+offset
	var n:=5 if level==0 else 6
	var prev:=X*r
	var tone: Color=ORE[posmod(k,ORE.size())]
	for i in n:
		var t:=TAU*(i+1)/n
		var pt:=(X*cos(t)-Z*sin(t))*r
		var silk:=tone.lerp(SHINE,.16+.15*sin(t*2.+k))
		b.quad(p+prev*.82,p+pt*.82,high+pt,high+prev,silk,.32,.14)
		b.tri(high+prev,high+pt,tip,silk.lightened(.22),.6,.24)
		prev=pt

# Both tracks use the same metre gauge, steel section, joint plates and sleeper
# pitch. At ground level the bed is recessed so it never trips the player.
func _track(a: Vector3,axis: Vector3,length: float,ground: bool) -> void:
	var v := axis.cross(U)
	var rail_h := .065 if ground else .11
	var tie_h := .083 if ground else .115
	var count := roundi(length/.59)
	var step := length/count
	for j in count:
		var p := a+axis*(j+.5)*step-U*(rail_h+tie_h*.5)
		var wood := [Color("5b403d"),Color("513934"),Color("6d4c40"),Color("64483f")][posmod(j*3,4)] as Color
		_bar(p-v*.84,p+v*.84,.188,wood,tie_h,.09)
		if level>0:
			for s: float in S:
				var chair:=p+v*.56*s+U*(tie_h*.5+.006)
				_bar(chair-v*.129,chair+v*.129,.174,STEEL,.023)
				_bolt(chair+v*.098*s+U*.013,U,.019)
				if level>1: _bolt(chair-v*.098*s+U*.013,U,.019)
	for s: float in S:
		var p:=a+v*.56*s
		var end:=p+axis*length
		_bar(p-U*(rail_h-.013),end-U*(rail_h-.013),.139,STEEL,.026,.55)
		_bar(p-U*rail_h*.5,end-U*rail_h*.5,.048,IRON,rail_h-.024,.52)
		_bar(p-U*.014,end-U*.014,.075,NICKEL,.028,.89)
		for j in range(1,count,7):
			var q:=p+axis*step*j-U*.048+v*.039*s
			_bar(q-axis*.183,q+axis*.183,.03,COAL,.046)
			if level>0:
				for k: float in S: _bolt(q+axis*.112*k+v*s*.016,v*s,.019)

# Local car length axis L and side A are kept orthogonal; one design fits
# the east spur and the overhead wagon. Wheels touch the polished rail heads.
func _truck(p: Vector3,l: Vector3,large: bool) -> void:
	var a:=l.cross(U)
	var len:=.93 if large else .82
	_bar(p-l*len+U*.391,p+l*len+U*.391,1.34,COAL,.17)
	for s: float in S:
		var axle:=p+l*len*.66*s+U*.207
		_cyl(axle,a,1.34,.075,IRON,6,.63,0.,false)
		for k: float in S:
			var wheel:=axle+a*k*.56
			_cyl(wheel,a,.132,.206,STEEL,10)
			_cyl(wheel-a*k*.068,a,.034,.23,COAL,10)
			if level>0: _cyl(wheel+a*k*.068,a,.025,.136,INK,10)
			_cyl(wheel+a*k*.086,a,.068,.084,GOLD,7)
			_bolt(wheel+a*k*.121,a*k,.041,STEEL)
			var hanger:=wheel+a*k*.122
			_bar(hanger+U*.10,hanger+U*.29,.14,IRON,.15)
		var buffer:=p+l*s*(len+.044)+U*.364
		_bar(buffer-a*.45,buffer+a*.45,.09,SHADE,.14)
		_bar(buffer,buffer+l*s*.122,.195,STEEL,.103)
		if level>0:
			var spring:=p+a*s*.644+U*.31
			for i in 3: _bar(spring-l*(.33-.061*i)-U*.039*i,spring+l*(.33-.061*i)-U*.039*i,.061,IRON,.026)

func _wagon(p: Vector3,l: Vector3,large: bool) -> void:
	_truck(p,l,large)
	var a:=l.cross(U)
	var len:=.89 if large else .78
	var bot:=p+U*.471; var lip:=p+U*.978
	_span(bot,lip,a*.456,l*len*.78,a*.688,l*len,COPPER,.42)
	_bar(lip-l*(len+.042),lip+l*(len+.042),1.45,GOLD,.067,.65)
	_bar(lip-l*(len-.014)+U*.063,lip+l*(len-.014)+U*.063,1.31,COAL,.064,.03)
	for s: float in S:
		var face:=lip+a*s*.719
		var base:=bot+a*s*.474
		_bar(face-l*len-U*.07,face+l*len-U*.07,.062,SHADE,.075)
		for j: float in [-1.,0.,1.]:
			var foot:=base+l*j*len*.66
			var head:=face+l*j*len*.87
			_bar(foot,head,.059,STEEL,.058)
			_bolt(head+a*s*.026-U*.045,a*s,.023)
		if level>0:
			var tag:=lip+l*s*len+U*.03
			_hazard(tag+l*s*.046,l*s,.82,.084,7)
	for j in (7 if level==0 else 12):
		var r:=.116+.035*sin(2.42*j)
		var q:=lip+U*.082+l*len*.69*sin(2.41*j)+a*.404*sin(j*.91+1.6)
		_crystal(q,.25+.205*cos(.7*j)*cos(.7*j),r,j+7)

func _ground_rail() -> void:
	_box(Vector3(BED,-.062,3.8),Vector3(1.86,.152,10.53),Color("39333f"),.08)
	_track(Vector3(BED,.10,-1.47),Z,10.54,true)
	for z: float in [-1.23,8.75]:
		var p:=Vector3(BED,.106,z)
		var sign_z:=signf(z)
		for s: float in S:
			var q:=p+X*s*.56
			_bar(q-Z*sign_z*.55,q+U*.47,.103,STEEL)
			_bar(q,q+U*.47,.115,IRON)
		_box(p+U*.46,Vector3(1.62,.202,.16),COAL)
		_hazard(p+U*.46-Z*sign_z*.083,-Z*sign_z,1.48,.152,8)
		for s: float in S: _box(p+U*.46+X*.71*s+Z*sign_z*.09,Vector3(.12,.115,.032),LAMP,.43,.63)
		_solid(p+U*.20-Z*sign_z*.174,Vector3(1.52,.68,.49))
	_wagon(Vector3(BED,.1,CART),Z,true)
	_solid(Vector3(BED,.53,CART),Vector3(1.38,1.23,1.99))

# Twin skewed portals stand on four bolted plinths. The load passes from
# transverse running beams through knee braces into the two longitudinal ways.
func _gantry() -> void:
	for s: float in S:
		var x := 19.82+s*2.35
		var middle:=Vector3(x,0.,.85)
		for k: float in S:
			var pad:=middle+Z*2.06*k
			var knee:=pad+U*1.01
			var head:=middle+Z*.8*k+U*4.44
			_taper(pad-U*.045,.735,.74,pad+U*.30,.65,.636,STONE,.04)
			_box(pad+U*.327,Vector3(.68,.092,.66),STEEL)
			_box(pad+U*.401,Vector3(.482,.08,.51),COPPER)
			_box(pad+U*.684,Vector3(.375,.54,.42),BLUE)
			_box(knee-U*.07,Vector3(.424,.18,.468),GOLD)
			_span(knee,head,X*.178,-Z*.201,X*.12,-Z*.18,BLUE)
			for side: float in S:
				var bottom:=knee+Z*.212*side
				var top:=head+Z*.184*side
				_bar(bottom,top,.391,STEEL,.066)
				if level>0:
					_bar(bottom+Z*.041*side,top+Z*.041*side,.271,COPPER,.035,.61)
				for m: float in S:
					_bolt(pad+X*.257*m+Z*.244*side+U*.378,U,.046)
			for j in (3 if level>0 else 1):
				var strip:=knee.lerp(head,.071+j*.067)
				_box(strip,Vector3(.397,.078,.494),HOT if j!=1 else INK)
			var corner:=head-X*s*1.16
			if k<0.: corner+=U*.307-Z*.138
			_bar(knee.lerp(head,.65),corner,.16,COPPER,.214)
			_box(pad+U*.672+Z*.219*k,Vector3(.241,.21,.028),COAL)
			_box(pad+U*.694+Z*.237*k,Vector3(.16,.064,.022),LAMP,.43,.84)
			_solid(pad+U*.94-Z*k*.061,Vector3(.56,2.13,.685))
		var rail:=middle+U*4.46
		_box(rail,Vector3(.508,.339,2.64),COAL)
		_box(rail+U*.18,Vector3(.546,.089,2.71),COPPER)
		_box(rail+U*.243,Vector3(.17,.067,2.67),NICKEL,.81)
		for j in 5:
			var point:=rail-Z*1.064+Z*.532*j
			_box(point+X*s*.268,Vector3(.074,.332,.093),IRON)
			_bolt(point+X*s*.308,X*s,.047)
		# A lower tension rod leaves the side of the gantry open to view.
		var bearing:=middle+U*3.59
		_bar(bearing-Z*1.092,bearing+Z*1.092,.126,GOLD)
		for k: float in S:
			_bar(bearing+Z*1.07*k,rail+Z*.29*k,.083,STEEL)
			var wheel:=Vector3(x,4.861,CART+k*.45)
			_cyl(wheel,X,.201,.148,STEEL,10)
			_cyl(wheel+X*s*.117,X,.063,.071,GOLD,8)
		_box(Vector3(x,5.062,CART),Vector3(.291,.264,1.67),STEEL)
		_box(Vector3(x,5.18,CART),Vector3(.376,.09,1.751),HOT)

	for s: float in S:
		var p := Vector3(19.82,4.93,CART+.446*s)
		_box(p,Vector3(4.62,.428,.114),SHADE)
		_box(p+U*.216,Vector3(4.744,.078,.247),GOLD)
		_box(p-U*.207,Vector3(4.718,.096,.268),HOT)
		_box(p+U*.28,Vector3(4.238,.066,.094),NICKEL,.85)
		for j in 9:
			var brace:=p-X*2.04+X*.51*j+Z*.089*s
			_box(brace,Vector3(.086,.355,.101),COPPER)
			if level>0:
				for side: float in S: _bolt(brace+U*side*.108+Z*s*.055,Z*s,.023)
			if j<8: _bar(brace-U*.164,brace+X*.509+U*.164,.047,GOLD,.063)
		for k: float in S:
			_box(p+U*.322+X*k*2.019,Vector3(.135,.235,.21),COAL)
			var light:=Vector3(19.82+k*1.57,4.56,CART+.446*s)
			_box(light+U*.052,Vector3(.484,.14,.194),COAL)
			_box(light-U*.018,Vector3(.414,.07,.155),LAMP,.28,.8)
	# Service platform and safety rail on the south face; messenger cable
	# droops between brass junctions. No connection across the moving drum.
	var deck:=Vector3(19.82,4.36,1.395)
	_box(deck,Vector3(5.156,.136,.556),COAL)
	_box(deck+Z*.281,Vector3(5.145,.142,.051),COPPER)
	_hazard(deck+Z*.311,Z,2.054,.129,11)
	for j in 7:
		var p:=deck+X*(j-3)*.827+Z*.213
		_bar(p,p+U*.81,.05,GOLD)
		if j%2==0:
			_bar(p-Z*.35,p+U*.447-Z*.671,.072,IRON)
			_box(p-U*.104,Vector3(.194,.11,.13),STEEL)
			_box(p-U*.139+Z*.068,Vector3(.132,.073,.018),LAMP,.35,.82)
		if j<6 and level>0: _curve(p+U*.445,p+X*.414+U*.272,p+X*.827+U*.445,.025,INK,4)
	for h: float in [.446,.82]:
		_box(deck+U*h+Z*.214,Vector3(5.067,.044,.047),GOLD if h>.5 else COPPER)
	# Driver's cabinet with sealed inspection glass and ribbed heat sinks.
	var cab:=Vector3(17.541,3.66,1.38)
	_box(cab,Vector3(.844,1.186,.875),BLUE)
	_box(cab+U*.58,Vector3(.995,.139,1.035),STEEL)
	_box(cab-U*.546,Vector3(.95,.184,.97),COAL)
	_box(cab-U*.43,Vector3(.92,.094,.938),HOT)
	for face in [-X,Z,X]:
		var n: Vector3=face
		var t:=U.cross(n)
		var a:=cab+n*.443+U*.167
		_bar(a-t*.35,a+t*.35,.063,INK,.565)
		_bar(a-t*.31+n*.036,a+t*.31+n*.036,.023,GLASS,.472,.76,.19)
		_bar(a-t*.307+n*.052+U*.201,a+t*.307+n*.052+U*.201,.013,ICE,.039,.41,.42)
		_bar(a-U*.276+n*.058,a+U*.249+n*.058,.033,STEEL)
		if level>0:
			for j in 3: _bar(a-t*.264-U*(.375+j*.052),a+t*.264-U*(.375+j*.052),.046,IRON,.024)
	var electrical:=Vector3(17.177,1.834,2.51)
	_box(electrical,Vector3(.276,.683,.481),STEEL)
	_box(electrical-X*.141,Vector3(.038,.534,.396),COAL)
	for i in 3:
		_box(electrical-X*.174+U*(.148-.117*i),Vector3(.047,.046,.273),ICE if i==0 else GOLD,.48,.65 if i==0 else .03)
		_curve(electrical+Z*(.112*i-.112)-U*.191,Vector3(17.138,1.014-i*.098,1.43),cab-U*.53+X*i*.061,.044,INK if i!=1 else COPPER,8 if level else 5)

# The running assembly has four independent local origins. Drum and twin
# falls share tangent points at x=+/-0.19. Scaling Falls.y never stretches
# the hook: the latter is a sibling translated by the corresponding length.
func _moving_plant() -> void:
	for s: float in S:
		_box(Vector3(.0,.188,.64*s),Vector3(.723,.365,.129),GREEN)
		_box(Vector3(.0,.461,.64*s),Vector3(.788,.182,.162),GOLD)
		_box(Vector3(.0,.818,.64*s),Vector3(.779,.176,.129),COPPER)
		for k: float in S:
			var p:=Vector3(.294*k,.616,.64*s)
			_box(p,Vector3(.127,.482,.149),STEEL)
			_cyl(Vector3(.271*k,.902,.446*s),Z,.201,.106,STEEL,8)
			_cyl(Vector3(.271*k,.902,.605*s),Z,.229,.048,NICKEL,6)
		_box(Vector3(0.,-.028,.471*s),Vector3(.743,.266,.153),BLUE)
		_box(Vector3(0.,-.072,.577*s),Vector3(.517,.081,.072),LAMP,.41,.81)
		_bar(Vector3(-.281,-.06,.546*s),Vector3(-.281,.28,.638*s),.114,IRON)
		_bar(Vector3(.281,-.06,.546*s),Vector3(.281,.28,.638*s),.114,IRON)
	_box(U*.303,Vector3(.833,.171,1.309),COAL)
	_box(U*.955,Vector3(.82,.123,1.44),STEEL)
	_box(U*1.03,Vector3(.624,.051,1.171),HOT)
	var traverse := _flush(&"Traverse",Vector3(BED,4.32,CART))

	_cyl(O,Z,.684,.184,IRON,12)
	for k: float in S:
		_cyl(Z*.288*k,Z,.071,.239,HOT,12)
		_cyl(Z*.355*k,Z,.112,.105,STEEL,8)
		_bar(Vector3(-.126,-.152,.152*k),Vector3(.126,-.152,.152*k),.023,GOLD)
	if level>0:
		for j in 5: _cyl(Z*(j-2.)*.081,Z,.038,.193,NICKEL,10,.79,0.,false)
	_flush(&"Drum",O,traverse)
	for k: float in S:
		_bar(X*.19*k,X*.19*k-U,.038,COAL,.038,.4,.0,false)
		if level>0: _bar(X*(.19*k+.014)-Z*.016,X*(.19*k+.014)-Z*.016-U,.011,NICKEL,.011,.69,.0,false)
	var falls:=_flush(&"Falls",O,traverse)
	falls.scale.y=1.34

	_cyl(O,Z,.198,.192,STEEL,12)
	for k: float in S:
		_cyl(Z*.122*k,Z,.069,.154,HOT,10)
		_cyl(Z*.156*k,Z,.048,.057,GOLD,8)
		_box(X*.189*k+U*.021,Vector3(.071,.192,.197),COPPER)
		_box(X*.19*k+U*.144,Vector3(.069,.092,.084),NICKEL)
	_box(-U*.162,Vector3(.441,.134,.286),SHADE)
	_hazard(-U*.164+Z*.146,Z,.41,.103,4)
	_cyl(-U*.282,U,.154,.081,NICKEL,9)
	_cyl(-U*.326,U,.061,.099,GOLD,9)
	# A curved forged open hook, not a closed loop.
	var prev_hook:=Vector3(.004,-.333,.0)
	for j in 9:
		var t:=.5+(j+1)*.517
		var c:=Vector3(-.121*sin(t),-.468+.125*cos(t),.0)
		_bar(prev_hook,c,.066 if j<8 else .041,NICKEL,.078 if j<7 else .044,.84,.15)
		prev_hook=c
	_flush(&"Hoist",-U*1.34,traverse)

	# Cleats repeat every 0.6 m. First and last lie inside the respective
	# hopper and intake shrouds for the entire [0,0.6] offset.
	for i in 7:
		var p:=Z*i*.6
		_box(p-U*.009,Vector3(.722,.055,.051),IRON,.4)
		for j in (2 if level==0 else 4):
			var q:=p+X*(.203*sin(2.24*j+.98))+Z*(.21+.066*cos(j*2.4))-U*.028
			_crystal(q,.152+.119*absf(sin(.67+j)),.072+.035*cos(j*2.83),j+3)
	_flush(&"OreBelt",Vector3(LINE,1.055,.45))
	# Screw sorter wound along +Z. Each flight has inner and outer faces,
	# a separate polished lip, and a hundred millimetres of hub clearance.
	_cyl(O,Z,1.984,.119,STEEL,12)
	var n:=32 if level==0 else (48 if level==1 else 60)
	var r:=X
	for j in n:
		var t:=TAU*3.5*(j+1.)/n
		var v:=X*cos(t)+U*sin(t)
		var p:=Z*(-.904+j*1.808/n)
		var q:=Z*(-.904+(j+1)*1.808/n)
		var a:=p+r*.112; var c:=p+r*.395
		var h:=q+v*.112; var f:=q+v*.395
		var thick:=Z*.047
		b.quad(h,f,c,a,COPPER,.66)
		b.quad(a+thick,c+thick,f+thick,h+thick,HOT,.55)
		b.quad(f,f+thick,c+thick,c,LIP,.86)
		r=v
	_cyl(Z*1.06,Z,.243,.138,COPPER,10)
	_box(Z*1.185,Vector3(.199,.069,.041),GOLD)
	_flush(&"Auger",Vector3(LINE,1.283,5.587))

# Receiving throat -> belted feed -> screw classifier -> two receiving bins.
# The inlet lip, transfer hood and outlet chute cover both ends of each drive.
func _sorter() -> void:
	var start := Vector3(LINE,0.,CART)
	var screw := Vector3(LINE,1.283,5.587)
	_box(Vector3(LINE,.058,3.737),Vector3(1.644,.149,8.52),STONE,.07)
	for side: float in S:
		var foot:=start+X*side*.702
		var sill:=foot+U*.234+Z*3.06
		_box(sill,Vector3(.119,.177,6.998),STEEL)
		for j in 6:
			var p:=foot+Z*(j*1.286-.275)
			_box(p+U*.239,Vector3(.272,.203,.302),COAL)
			_box(p+U*.369,Vector3(.226,.096,.244),GOLD)
			_box(p+U*.642,Vector3(.14,.46,.159),BLUE)
			_bar(p+U*.469,p+Z*.261+U*.862,.067,COPPER)
			if level>0:
				for k: float in S: _bolt(p+U*.271+X*.142*side+Z*k*.091,X*side,.026)
		# Bed, skirt, friction rollers and slotted take-up at both ends.
		var p := start+X*.566*side+U*.86
		_box(p+Z*2.166,Vector3(.166,.278,4.74),GREEN)
		_box(p+Z*2.166+U*.14,Vector3(.199,.069,4.791),GOLD)
		_box(p+Z*2.166-U*.123,Vector3(.176,.071,4.794),STEEL)
		_box(p+Z*2.161+U*.242,Vector3(.051,.199,4.61),COPPER)
		for j in 8:
			var wheel:=p+X*side*.102+Z*(.099+.549*j)
			_cyl(wheel,X,.084,.093,COAL,8,.35)
			_bolt(wheel+X*side*.044,X*side,.051,GOLD)
			if level>0 and side<0.:
				_box(wheel+U*.109,Vector3(.088,.185,.049),IRON)
		for j: float in [0.,3.885]:
			var q:=p+X*.179*side+Z*(.272+j)-U*.027
			_box(q,Vector3(.096,.168,.423),STEEL)
			_box(q+X*.051*side,Vector3(.017,.082,.347),INK)
			_cyl(q+X*.067*side,Z,.36,.027,POLISH,6)
			_cyl(q+X*.071*side+Z*.089,Z,.074,.061,GOLD,6)
		_curve(foot+U*.704+Z*1.137,foot-U*.204+Z*2.227,foot+U*.641+Z*3.64,.059,COAL)
		if level>0: _curve(foot+U*.609+Z*1.137,foot-U*.268+Z*2.227,foot+U*.595+Z*3.64,.041,COPPER)

	_box(start+Z*2.073+U*.951,Vector3(.995,.149,4.447),INK,.1)
	_box(start+Z*2.073+U*.626,Vector3(.919,.081,4.42),COAL,.08)
	for i: float in [0.,4.274]: _cyl(start+U*.799+Z*i,X,1.128,.219,IRON,12)
	# Roll-formed flared hopper; internal dark liner recedes to an ore throat.
	var inlet:=start+U*1.181
	_box(inlet,Vector3(1.26,.224,1.116),STEEL)
	_taper(inlet,.968,.856,inlet+U*.704,1.546,1.466,COPPER,.41)
	_box(inlet+U*.707,Vector3(1.587,.094,1.508),GOLD)
	_box(inlet+U*.755,Vector3(1.405,.036,1.335),INK,.02)
	for s: float in S:
		var p:=inlet+X*.796*s+U*.786
		_box(p,Vector3(.137,.171,1.578),STEEL)
		_box(p+U*.093,Vector3(.154,.063,1.624),HOT)
		var a:=inlet+Z*.727*s+U*.791
		_box(a,Vector3(1.491,.168,.124),COAL)
		_hazard(a+Z*.066*s,Z*s,1.454,.131,9)
		for t: float in S:
			var q:=inlet+X*.54*s+Z*.453*t
			_bar(q,p+Z*.601*t,.093,BLUE)
			_bar(q-X*.026*s,p+Z*.61*t,.044,IRON)
			_bolt(p+Z*.615*t+X*.074*s,X*s,.04)
	for j in (5 if level==0 else 10):
		var q:=inlet+U*.765+X*.481*sin(j*1.46)+Z*.466*sin(j*2.37+.65)
		_crystal(q,.151+.122*sin(2.98*j+.41),.112+.049*sin(1.42*j),j)

	# Bearing blocks and exposed helical classifier. Side rails intentionally
	# leave the west inspection aperture open; the auger remains readable.
	_box(screw-U*.556,Vector3(1.58,.204,2.184),BLUE)
	_box(screw-U*.437,Vector3(1.362,.063,2.131),HOT)
	for s: float in S:
		var p:=screw+Z*.953*s
		_box(p-U*.141,Vector3(1.323,.706,.157),COAL)
		_cyl(p,Z,.176,.558,STEEL,14)
		_rim(p+Z*.071*s,X*.559,U*.559,.089,.074,GOLD,14)
		_cyl(p+Z*.107*s,Z,.052,.23,COPPER,10)
		for k in 6:
			var t:=TAU*k/6.
			_bolt(p+(X*sin(t)+U*cos(t))*.408+Z*.092*s,Z*s,.047)
		_box(screw+X*s*.562-U*.323,Vector3(.078,.173,2.028),STEEL)
		_box(screw+X*s*.553+U*.321,Vector3(.07,.072,2.023),GOLD)
		_box(screw+X*s*.427+U*.49,Vector3(.085,.061,2.036),IRON)
		# Inspection cage ribs, stronger at both ends.
		for j: float in [-1.,1.]:
			var a:=p+X*.565*j
			_bar(a-U*.41,a+U*.34,.066,COPPER)
			_bar(a+U*.34,p+X*.361*j+U*.55,.068,HOT)
	_box(screw+U*.541,Vector3(.856,.081,2.044),BLUE)
	_box(screw+U*.597,Vector3(.56,.069,1.721),GREEN)
	_box(screw-X*.482+U*.451,Vector3(.062,.074,1.287),LAMP,.32,.78)
	if level>0:
		for j in range(1,6):
			var p:=screw+Z*(j-3)*.286
			_bar(p-X*.55-U*.31,p-X*.55+U*.301,.024,IRON)
			_box(p+U*.647,Vector3(.441,.055,.091),STEEL)
	# Intake bell, return line and the two sorting outlets.
	var feed:=screw-Z*1.079
	_taper(feed-U*.263-Z*.211,1.172,.595,feed+U*.156,1.041,.371,BLUE)
	_box(feed+U*.155,Vector3(1.122,.087,.426),GOLD)
	_hazard(feed-U*.026-Z*.289,-Z,.846,.142,7)
	var drive:=screw-U*.762-X*.66
	_cyl(drive,Z,1.076,.218,COAL,12)
	for i in (3 if level==0 else 6):
		var p:=drive+Z*(float(i)/(2. if level==0 else 5.)-.5)*.81
		_cyl(p,Z,.055,.237,COPPER,10,.66,.0,false)
	_curve(drive-Z*.496,drive-Z*.853-X*.19+U*.208,screw-Z*.935-X*.619-U*.027,.076,INK)
	_curve(drive+Z*.491,drive+Z*1.3-X*.16,screw+Z*1.069-X*.549-U*.065,.059,HOT)
	for s: float in S:
		var top:=screw+Z*1.039+X*.331*s-U*.163
		var end:=top+Z*.552-U*.431+X*.084*s
		var bin:=Vector3(LINE+.399*s,.133,7.416)
		_bar(top,end,.418,IRON,.096)
		for k: float in S:
			_bar(top+X*.21*k+U*.058,end+X*.21*k+U*.058,.049,GOLD,.142)
		_taper(bin,.687,.788,bin+U*.481,.774,1.001,BLUE if s<0. else SHADE)
		_box(bin+U*.487,Vector3(.779,.078,1.022),COPPER if s>0. else IRON)
		_box(bin+U*.528,Vector3(.663,.041,.901),COAL,.04)
		for j in 5:
			var p:=bin+U*.547+X*.214*cos(j*2.25)+Z*.334*sin(j*1.82)
			if s<0: _crystal(p,.209+.062*sin(j),.105,j+1)
			else: _taper(p,.2,.17,p+U*.136+X*.068,.163,.124,STONE,.06)
	# Solid only where the machine actually fills the floor plan.
	_solid(Vector3(LINE,1.,.51),Vector3(1.592,2.026,1.591))
	_solid(Vector3(LINE,.613,2.78),Vector3(1.398,1.24,2.96))
	_solid(Vector3(LINE,.913,5.55),Vector3(1.53,1.882,2.54))
	_solid(Vector3(LINE,.372,7.336),Vector3(1.473,.729,1.197))

# Top of rail and both deck edges are the physical joint with the west shed.
# The cuts have different levels, so each shoe samples its own ground.
func _viaduct() -> void:
	var start:=Vector3(-3.,4.2,BRIDGE)
	var middle:=start+X*10.5
	_track(start,X,21.,false)
	_box(middle-U*.3325,Vector3(21.,.215,2.18),COAL)
	for s: float in S:
		var girder:=middle+Z*.887*s
		_box(girder-U*.62,Vector3(21.,.377,.19),BLUE)
		_box(girder-U*.809,Vector3(21.,.103,.294),STEEL)
		_box(girder-U*.422,Vector3(21.,.085,.249),COPPER)
		_box(girder-U*.271+Z*.211*s,Vector3(21.,.127,.087),HOT)
		_box(girder-U*.366+Z*.218*s,Vector3(21.,.044,.101),IRON)
		for j in 35:
			if level==0 and j%2==0 and j%5!=1: continue
			var p:=girder+X*(j-17)*.6-U*.618+Z*s*.113
			_box(p,Vector3(.059,.346,.106),IRON if j%5!=0 else HOT)
			if level>0:
				for k: float in S: _bolt(p+U*k*.112+Z*s*.056,Z*s,.023)
			if j%5==1:
				_box(p+Z*s*.127,Vector3(.457,.193,.162),COAL)
				_box(p+Z*s*.216,Vector3(.299,.085,.044),LAMP,.46,.74)
	# Ribbed underside visible on the walking route. No inverted single planes.
	for j in 15:
		if level==0 and j%2==0: continue
		var p:=middle+X*(j-7)*1.4
		_box(p-U*.51,Vector3(.149,.162,1.81),STEEL)
		if level>0:
			_box(p-U*.593,Vector3(.211,.046,1.84),IRON)
			if j<14: _bar(p-U*.492-Z*.709,p-U*.492+X*1.4+Z*.709,.108,COPPER,.11)
	for j in PINS.size():
		var x: float = PINS[j]
		_pier(x,j)
		var prev: float = -3. if j==0 else PINS[j-1]
		_arch(prev,x)
		_catenary(prev,x)
	# Guard stops, lead-in abutment and a breaker box at the quarry end.
	var stop:=Vector3(17.91,4.2,BRIDGE)
	_box(stop+U*.285,Vector3(.149,.843,1.843),STEEL)
	_hazard(stop+U*.346-X*.078,-X,1.74,.242,9)
	for k: float in S:
		_bar(stop-U*.11-X*.534+Z*k*.695,stop+U*.519+Z*k*.695,.113,COPPER)
		_box(stop+U*.741+Z*.726*k,Vector3(.175,.151,.197),LAMP,.41,.76)
	var foot: Vector3 = at.call(18.47,BRIDGE)
	_taper(foot-U*.36,1.61,2.5,Vector3(18.41,3.763,BRIDGE),1.08,2.26,STONE,.04)
	_box(Vector3(18.448,3.832,BRIDGE),Vector3(1.075,.25,2.27),IRON)
	_solid(Vector3(18.48,(foot.y+3.89)*.5,BRIDGE),Vector3(1.308,4.18-foot.y,2.306))

func _pier(x: float,index: int) -> void:
	var base: Vector3 = at.call(x,BRIDGE)
	var cap:=Vector3(x,3.21,BRIDGE)
	var plinth:=base+U*.432
	# Deep broad shoes enter the cut, including on the steep west grade.
	_taper(base-U*.61,1.812,2.511,plinth,1.415,2.245,STONE,.086)
	_box(plinth,Vector3(1.552,.175,2.407),PALE,.068)
	_box(plinth+U*.125,Vector3(1.383,.091,2.266),SHADE)
	_taper(plinth+U*.16,1.24,2.059,cap-U*.262,.98,1.903,STONE,.053)
	_box(cap-U*.202,Vector3(1.348,.243,2.163),IRON)
	_box(cap-U*.092,Vector3(1.583,.112,2.242),GOLD)
	_box(cap+U*.036,Vector3(1.649,.191,2.277),COAL)
	_box(cap+U*.123,Vector3(1.692,.071,2.32),COPPER)
	var rise:=cap.y-plinth.y
	for k: float in S:
		var p:=plinth+Z*k*1.052
		var h:=cap+Z*k*.993
		_bar(p+U*.119,h-U*.28,.818,COAL,.079)
		for s: float in S:
			var a:=p+X*s*.517
			var c:=h+X*s*.392
			_bar(a+U*.131,c-U*.237,.132,BLUE,.169)
			_bar(a+U*.131+Z*k*.1,c-U*.236+Z*k*.1,.057,GOLD,.04)
			if level>0:
				for j in 3:
					var v:=a.lerp(c,.177+j*.249)+Z*k*.123
					_bolt(v,Z*k,.042)
		var lamp:=p+U*(rise*.452)+Z*k*.061
		_box(lamp,Vector3(.313,rise*.522,.149),STEEL)
		_box(lamp+Z*.084*k,Vector3(.205,rise*.457,.064),INK)
		_box(lamp+Z*.121*k,Vector3(.109,rise*.355,.027),ICE if index==1 or index==2 else LAMP,.36,.83)
		for j: float in [-1.,1.]:
			_box(lamp+Z*.14*k+U*.185*j*rise,Vector3(.263,.065,.055),COPPER)
			var shoe:=cap+Z*k*.845+X*j*.411+U*.176
			_box(shoe,Vector3(.404,.102,.473),STEEL)
			_bolt(shoe+Z*k*.241,Z*k,.037)
		if level>0:
			for j in range(1,ceili(rise/.417)):
				var y:=plinth.y+j*.377
				if y>cap.y-.383: break
				var w:=lerpf(1.241,.992,(y-plinth.y-.16)/(rise-.42))
				_box(Vector3(x+w*.5*k,y,BRIDGE),Vector3(.024,.024,1.854),COAL,.06)
	_solid(Vector3(x,(base.y+3.14)*.5,BRIDGE),Vector3(1.362,3.627-base.y,2.251))

# Pressed-steel arched spandrels. The arch is a continuous series of tapered
# webs, not a row of floating braces. Front lip and intrados share endpoints.
func _arch(x0: float,x1: float) -> void:
	var sections:=12 if level>0 else 6
	for s: float in S:
		var z:=BRIDGE+s*.872
		var first:=Vector3(x0+.405,2.38,z)
		var a:=first
		var previous:=Vector3(a.x,3.475,z)
		for i in sections:
			var t:=float(i+1)/sections
			var x:=lerpf(x0+.405,x1-.405,t)
			var lift:=pow(maxf(.0,4.*t*(1.-t)),.407)
			var c:=Vector3(x,2.38+.901*lift,z)
			var next:=Vector3(x,3.475,z)
			var back:=Z*.116
			var tint:=GREEN if i%2 else BLUE
			b.quad(a+back,c+back,next+back,previous+back,tint,.4)
			b.quad(previous-back,next-back,c-back,a-back,tint.darkened(.16),.36)
			b.quad(a-back,c-back,c+back,a+back,COAL,.45)
			_bar(a,c,.313,COPPER,.089,.51,.0,false)
			_bar(a+Z*.161*s,c+Z*.161*s,.045,GOLD,.081,.69,.0,false)
			if i!=sections-1 and level>0:
				_bar(c+Z*.141*s,next+Z*.141*s,.065,STEEL,.074)
				if level>0: _bolt(c+Z*.179*s+U*.056,Z*s,.026)
			a=c; previous=next
		# Broad clamp at the crown doubles as an inspection-light housing.
		var p:=Vector3((x0+x1)*.5,3.327,z)
		_box(p,Vector3(.312,.219,.432),STEEL)
		_box(p+Z*.23*s,Vector3(.211,.119,.052),GOLD)
		_box(p-U*.127,Vector3(.188,.044,.297),LAMP,.35,.72)
	# Straight tie rods connect the two arch faces.
	for t: float in [.14,.86]:
		var f:=Vector3(lerpf(x0,x1,t),3.24,BRIDGE)
		_bar(f-Z*.799,f+Z*.799,.118,STEEL)

func _catenary(left: float,right: float) -> void:
	var line:=Vector3(right,6.45,BRIDGE)
	_mast(line)
	if left< -2.99: _mast(Vector3(-2.884,6.45,BRIDGE))
	var a:=Vector3(left,6.45,BRIDGE)
	_bar(a,line,.034,NICKEL,.041)
	_curve(a+U*.469,a.lerp(line,.5)+U*.034,line+U*.469,.036,COAL,6)
	if level>0:
		for k: float in [.25,.5,.75]:
			var p:=a.lerp(line,k)
			_bar(p,p+U*(.469-.87*k*(1.-k)),.017,IRON)

func _mast(line: Vector3) -> void:
	var support:=line-Z*.932
	_box(support-U*.982,Vector3(.121,3.132,.134),STEEL)
	_box(support-U*2.193,Vector3(.268,.541,.281),BLUE)
	_box(support-U*1.908,Vector3(.291,.082,.304),GOLD)
	_box(support+U*.6,Vector3(.213,.138,.215),GOLD)
	_bar(support+U*.491,line+Z*.261+U*.491,.103,IRON)
	_bar(support-U*.575,line+U*.484,.079,COPPER)
	_box(support+U*.734,Vector3(.086,.192,.086),LAMP,.45,.53)
	_box(line+U*.232,Vector3(.068,.417,.068),COPPER)
	for j in 3: _box(line+U*(.104+j*.112),Vector3(.136,.071,.151),GREEN)

# Terrain is piecewise linear at 0.5 m. Sample actual corners, not a centre
# and a flat slab; the walking camera never has to jump over the grade.
func _footpath() -> void:
	var front:=-22.
	var rear:=-24.
	for j in 39:
		var x:=-1.5+j*.5
		var tone:=STEEL if j%3==0 else Color("4a5362")
		for i in 4:
			var z:=rear+i*.5
			var a: Vector3=at.call(x,z)
			var c: Vector3=at.call(x+.5,z)
			var d: Vector3=at.call(x,z+.5)
			var e: Vector3=at.call(x+.5,z+.5)
			var lift:=U*.039
			b.tri(a+lift,d+lift,c+lift,tone,.39)
			b.tri(d+lift,e+lift,c+lift,tone,.39)
			if level>0:
				var p:=a.lerp(c,.17)+U*.045
				var q:=d.lerp(e,.17)+U*.045
				b.quad(p,q,d.lerp(e,.204)+U*.045,a.lerp(c,.204)+U*.045,COAL,.42)
		for z: float in [front,rear]:
			var a: Vector3=at.call(x,z)
			var c: Vector3=at.call(x+.5,z)
			if level==0:
				var offset:=Z*.076
				var up:=U*.063
				b.quad(a+up-offset,a+up+offset,c+up+offset,c+up-offset,IRON,.52)
			else: _bar(a+U*.029,c+U*.029,.143,IRON,.092,.52,0.,false)
			if j%4!=3:
				var p:=a+U*.09
				var r:=a.lerp(c,.74)+U*.09
				var span:=Z*.042
				b.quad(p-span,p+span,r+span,r-span,GOLD,.51,.08)
			if level>0: _bolt(a.lerp(c,.865)+U*.083,U,.029)
	# Gaps at x=2.7 and 9.1 connect both edges. Rear east end is permanently
	# guarded where the rock shoulder rises high under the last truss.
	for r in [[-1.42,1.21,rear],[4.12,7.38,rear],[10.78,17.74,rear],
			[-.54,1.08,front],[4.58,7.26,front],[11.3,12.99,front],[15.2,17.61,front]]:
		_guard(r[0],r[1],r[2])
	for x: float in PINS:
		var p: Vector3=at.call(x,rear)
		var a:=p+U*.194
		_bar(a,a-Z*.514+U*.182,.117,BLUE)
		_bar(a+U*.273,a-Z*.512+U*.185,.073,HOT)

func _guard(x0: float,x1: float,z: float) -> void:
	var count:=ceili((x1-x0)/1.45)
	var last:=O
	for i in count+1:
		var x:=lerpf(x0,x1,float(i)/count)
		var p: Vector3=at.call(x,z)
		_box(p+U*.11,Vector3(.202,.188,.207),COAL)
		if level>0: _box(p+U*.21,Vector3(.195,.072,.191),COPPER)
		_box(p+U*.567,Vector3(.079,.842,.079),STEEL)
		if level>0: _box(p+U*.898,Vector3(.115,.148,.116),GOLD)
		if i==0 or i==count: _box(p+U*1.02,Vector3(.096,.117,.091),LAMP,.4,.7)
		if i>0:
			_bar(last+U*.96,p+U*.96,.068,GOLD,.076)
			if level>0: _bar(last+U*.617,p+U*.617,.039,IRON)
			_bar(last+U*.294,p+U*.294,.064,BLUE,.089)
			if level>0: _curve(last+U*.521,last.lerp(p,.5)+U*.271,p+U*.521,.018,COAL,4)
			_solid((last+p)*.5+U*.489,Vector3(p.distance_to(last)+.069,1.,.112),atan2(p.y-last.y,p.x-last.x))
		last=p

# Two-car inspection train. The visible pantograph contacts the straight
# conductor (world y=6.45) even when the ore wagon slides between pillars.
func _shuttle() -> void:
	var engine:=X*1.033
	_truck(engine,X,false)
	_wagon(-X*1.03,X,false)
	_box(U*.362,Vector3(.535,.097,.126),IRON)
	_box(engine+U*.512,Vector3(1.681,.204,1.34),COPPER)
	_box(engine+U*.769,Vector3(1.516,.328,1.213),BLUE)
	_box(engine+U*.96,Vector3(1.562,.099,1.277),GOLD)
	var cab:=engine+U*1.282-X*.241
	_box(cab,Vector3(.873,.592,1.151),GREEN)
	_box(cab+U*.351,Vector3(1.063,.132,1.393),STEEL)
	_box(cab+U*.422,Vector3(.942,.051,1.302),COPPER)
	_box(cab+U*.49,Vector3(.666,.086,1.031),COAL)
	for s: float in S:
		var p:=cab+Z*.583*s
		_box(p,Vector3(.747,.493,.045),COAL)
		_box(p+Z*.024*s,Vector3(.657,.415,.017),GLASS,.83,.31)
		_box(p+Z*.052*s,Vector3(.054,.463,.037),GOLD)
		_box(p+Z*.041*s+U*.169,Vector3(.636,.049,.024),ICE,.43,.27)
		var h:=engine+U*.748+Z*.609*s
		_box(h+X*.467,Vector3(.469,.242,.067),COAL)
		for j in 4: _box(h+X*(.301+j*.101)+Z*s*.04,Vector3(.044,.211,.028),IRON)
		_hazard(h-U*.226+Z*s*.063,Z*s,1.243,.133,8)
		var light:=engine+X*.797+U*.787+Z*.408*s
		_cyl(light,X,.159,.124,STEEL,8)
		_cyl(light+X*.083,X,.046,.09,LAMP,8,.35,.91)
		var window:=cab+X*.441*s
		_box(window,Vector3(.038,.493,1.036),COAL)
		_box(window+X*.024*s,Vector3(.019,.421,.956),GLASS,.84,.25)
		var shoe:=cab+U*.537+Z*.168*s
		for k: float in S:
			_bar(shoe,shoe+X*.306*k+U*.196,.044,IRON)
			_bar(shoe+X*.306*k+U*.196,shoe+U*.402,.044,GOLD)
	_box(cab+U*.938,Vector3(.23,.059,.632),NICKEL)
	_box(engine+X*.5+U*1.08,Vector3(.491,.211,1.046),BLUE)
	for j in 5: _box(engine+X*(.327+.078*j)+U*1.202,Vector3(.041,.032,.894),IRON)
