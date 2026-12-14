extends RefCounted

## Station 02 / work left unfinished. The unit of distribution is a spill,
## an outcrop or a repair site, not a random point on the world. The traffic
## marks conform to the walking surface; nothing here participates in physics.
const GROUP := "CubariumSpoil"
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RUST := Color("b7683e")
const PAINT := Color("f5ab42")
const IRON := Color("3c4051")
const DARK := Color("1d1929")
const ALLOY := Color("96a1b3")
const OAK := Color("a9744c")
const SAFE := [
	Vector2(-2,6), Vector2(2,5), Vector2(-4,3), Vector2(4,2), Vector2(0,1.3),
	Vector2(-6,-2), Vector2(6,-3), Vector2(-7,6), Vector2(7,7), Vector2(-5,-10),
	Vector2(5,-10), Vector2(0,-13), Vector2(4,8), Vector2(-4,8), Vector2(-2,-3), Vector2(3,-4),
	Vector2(3,3), Vector2(-5,-4), Vector2(7,4), Vector2(1,-10),
	Vector2(-16.4,6.1), Vector2(16.7,6.4), Vector2(-3.9,-25.1),
	Vector2(-1.41,-5.24), Vector2(1.35,-5.22), Vector2(0,11.55),
	Vector2(14.1,5.45),Vector2(14.1,2.6),Vector2(15.9,4),Vector2(1.6,7.55)]
enum { SHALE, QUARTZ, PYRITE, TURNINGS }
const TINT := [
	[Color("353347"), Color("655064"), Color("49405a"), Color("867280")],
	[Color("7750bc"), Color("d493ff"), Color("9983ed"), Color("f3d9fc")],
	[Color("9b5736"), Color("e6ad58"), Color("d68746"), Color("9b6849")],
	[Color("534a54"), Color("dda25b"), Color("717f92"), Color("9aa3b0")]]
# A single opaque finish throughout. The rock prototypes carry local bedding;
# the broken timber uses its own grain coordinates. No transparent projections.
const GRIT := "res://portal_surfaces/textures/field_finish/stone_tone.png"
const FINISH := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap, hint_default_white;
varying vec3 site;
void vertex() { site = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	float alloy = 0.;
	float smoothness = 0.;
	float fill = 0.;
	vec2 contact = site.xz + site.y*vec2(.45,.78);
	float coarse = texture(grain,contact*1.83).r-.879;
	float scuff = texture(grain,contact.yx*6.02).r-.879;
	float flake = clamp(2.56*coarse+1.67*scuff,-.52,.38);
	if (UV.x < .5) {
		float bed = dot(site,vec3(.11,1.,.31))+.078*coarse;
		c *= 1.+flake*.73;
		float seam = abs(fract(4.3*bed)-.5);
		c *= 1.0+.12*(1.-smoothstep(.0,.08+min(.3,fwidth(bed)*3.),seam))-.06*fract(7.*bed);
	} else if (UV.x < 1.5) {
		float edge = 1.-max(0.,dot(NORMAL,VIEW));
		c *= 1.+.21*flake;
		float fissure = abs(fract(dot(site,vec3(.71,.56,.27))+.09*coarse+.143)-.5);
		c += vec3(.175,.131,.21)*(1.-smoothstep(.0,.017+.4*fwidth(fissure),fissure));
		smoothness = .86;
		fill = .095+.25*edge*edge*edge;
	} else if (UV.x < 2.5) {
		float wear = smoothstep(.18,.48,-flake);
		c *= 1.+.61*flake;
		c = mix(c,vec3(.57,.276,.114),.49*wear);
		alloy = .41-.2*wear;
		smoothness = .54-.19*wear;
	} else if (UV.x < 3.5) {
		float strand = UV2.y*241.+1.45*sin(10.*UV2.x+UV2.y*17.)+3.*coarse;
		c *= 1.+.61*flake;
		c *= 1.+(.13*sin(strand)+.09*sin(2.31*strand))*(1.-smoothstep(.48,2.4,fwidth(strand)));
	} else {
		c *= 1.+1.17*flake;
	}
	if (!OUTPUT_IS_SRGB) { c = pow(max(vec3(.0),c),vec3(2.2)); }
	ALBEDO = c;
	METALLIC = alloy;
	ROUGHNESS = .91-.77*smoothness;
	EMISSION = c*fill;
}
"""
var floor_at: Callable
var holder: Node3D
var mat := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var prototypes: Array[ArrayMesh] = []
var buckets := {}
var geo := SurfaceTool.new()
var has_work := false
var pose := Transform3D.IDENTITY
var shade := PackedByteArray()
const S := 12
const W := 48*S
const H := 46*S

static func build(root: Node3D, at: Callable, q: int) -> void:
	if not is_instance_valid(root) or not at.is_valid(): return
	if not root.has_node(GROUP):
		var forge = new()
		forge._mount(root,at)
	quality(null,root,q)

# The main chips go first in each MultiMesh. Tier changes update the visible
# prefix and the cell's reach, never regenerate the terrain or allocate meshes.
static func quality(_app, root: Node3D, q: int) -> void:
	if not is_instance_valid(root): return
	var group := root.get_node_or_null(GROUP)
	if not group: return
	var tier := clampi(q,0,2)
	if int(group.get_meta("tier",-1)) == tier: return
	var copies := 0
	var triangles := 0
	for batch in group.get_children():
		var extent: float = batch.get_meta("padding")
		var n := 1
		if batch is MultiMeshInstance3D:
			n = batch.get_meta("limits")[tier]
			batch.multimesh.visible_instance_count = n
			copies += n
		batch.visibility_range_end = extent + [6.4,10.5,15.][tier]
		batch.visibility_range_end_margin = 1.1
		triangles += n * int(batch.get_meta("faces"))
	group.set_meta("stamps",copies)
	group.set_meta("triangles",triangles)
	group.set_meta("tier",tier)

func _mount(root: Node3D, at: Callable) -> void:
	floor_at = at
	holder = Node3D.new()
	holder.name = GROUP
	root.add_child(holder)
	rng.seed = 206051
	mat.shader = Shader.new()
	mat.shader.code = FINISH
	if ResourceLoader.exists(GRIT): mat.set_shader_parameter("grain",load(GRIT))
	mat.resource_name = "Cubarium • ore, oxide and worn tools"
	var soil := root.get_node_or_null("CubariumBenches") as MeshInstance3D
	if not soil: soil = root.get_node_or_null("../CubariumBenches") as MeshInstance3D
	var surface := soil.material_override as ShaderMaterial if soil else null
	if surface and surface.shader and surface.shader.code.contains("sampler2D mine_contact"):
		shade.resize(W*H)
		shade.fill(255)
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		_fragment(i)
		prototypes.append(_seal())
	_sites()
	if not shade.is_empty():
		var image := Image.create_from_data(W,H,false,Image.FORMAT_R8,shade)
		image.generate_mipmaps()
		surface.set_shader_parameter("mine_contact",ImageTexture.create_from_image(image))

func _sites() -> void:
	# Hand-selected shoulders of the paired druses, not the central approach.
	for sign_x: float in [-1.,1.]:
		_fall(Vector2(6.54*sign_x,9.78),Vector2(-sign_x,-.33),QUARTZ,16,.91)
		_fall(Vector2(6.56*sign_x,.54),Vector2(-sign_x,.27),QUARTZ,18,.84)
		_fall(Vector2(8.43*sign_x,-4.92),Vector2(-sign_x,-.25),SHALE,15,1.12)
		_fall(Vector2(3.43*sign_x,-6.76),Vector2(sign_x,.31),PYRITE,10,.68)
		_fall(Vector2(8.44*sign_x,2.57),Vector2(-sign_x,-.15),SHALE,9,.68)
		# Station steps: fastening on one side, splintered sleeper on the other.
		if sign_x < 0:
			_frame(-2.87,9.21,-.57)
			_sleeper()
			_fall(Vector2(-2.41,9.04),Vector2(1,.38),PYRITE,12,.54)
		else:
			_frame(3.06,9.48,.41)
			_mounting()
			_fall(Vector2(3.71,9.62),Vector2(-.76,.66),TURNINGS,13,.61)
		_flush("WestApron" if sign_x < 0. else "EastApron")
	# Traversing from the geode to daylight: progressively smaller quartz.
	_fall(Vector2(-20.78,3.01),Vector2(.93,.51),QUARTZ,28,1.41)
	_fall(Vector2(-17.31,-.98),Vector2(.85,.76),QUARTZ,22,1.12)
	_fall(Vector2(-16.54,1.68),Vector2(1,.46),QUARTZ,12,.42)
	_fall(Vector2(-20.87,7.77),Vector2(1,-.28),SHALE,18,1.22)
	_fall(Vector2(-13.04,5.63),Vector2(.93,.3),PYRITE,12,.65)
	_flush("AmethystFoot")
	# The tractor arcs inward toward the rail, then backs onto the service pad.
	_ruts(Vector2(13.45,-5.61),Vector2(13.05,-1.47),Vector2(15.82,1.86),26)
	_frame(16.25,-2.83,-.61)
	_anchor()
	_fall(Vector2(16.34,-3.15),Vector2(-.74,-.45),TURNINGS,15,.61)
	_fall(Vector2(12.32,-1.56),Vector2(.78,-.31),PYRITE,19,.83)
	_flush("CrawlerTurn")
	# Inside the sleeper clearance: only flaked scale and bits of hot swarf.
	for side: float in [-1.,1.]:
		for z in [2.19,3.44,6.25]:
			_fall(Vector2(18.8+side*.97,z+.24*side),Vector2(0,1),TURNINGS,8,.35,true)
	_frame(17.23,7.78,-.44)
	_sleeper()
	_fall(Vector2(17.52,7.92),Vector2(-1,-.26),PYRITE,12,.69)
	_flush("FreightSwarf")
	# Outer lip of the access drift. Neither the lock nor the ore seam is touched.
	_fall(Vector2(-7.71,-13.68),Vector2(.83,-.6),SHALE,20,1.33)
	_fall(Vector2(7.23,-14.01),Vector2(-1,-.28),PYRITE,17,1.11)
	_fall(Vector2(-15.53,-14.13),Vector2(.71,-.68),PYRITE,18,1.25)
	_flush("DriftFlakes")
	_ruts(Vector2(-12.72,-17.63),Vector2(-10.23,-19.95),Vector2(-10.76,-22.25),19)
	_fall(Vector2(-15.37,-20.3),Vector2(.93,.64),QUARTZ,22,1.32)
	_fall(Vector2(-12.23,-23.48),Vector2(.68,.77),SHALE,17,1.04)
	_fall(Vector2(-6.48,-23.3),Vector2(1,.51),QUARTZ,26,1.24)
	_frame(-9.01,-21.45,.78)
	_mounting()
	_fall(Vector2(-9.36,-21.5),Vector2(-1,.18),TURNINGS,12,.46)
	_flush("QuarryRamp")
	_fall(Vector2(15.35,-20.31),Vector2(-.85,-.56),QUARTZ,21,1.27)
	_fall(Vector2(11.62,-23.14),Vector2(.73,.41),PYRITE,17,1.01)
	_fall(Vector2(6.9,-23.69),Vector2(-1,.28),SHALE,19,1.02)
	_frame(5.36,-22.61,1.26)
	_anchor()
	_fall(Vector2(5.25,-22.65),Vector2(-.78,-.51),TURNINGS,12,.58)
	_flush("ViaductFoot")

# A chipped, subtly sheared bed, a quartz splinter and an oxidised shaving.
# Build each topology once. The repeated objects vary in aspect, heading,
# palette, burial and tilt, not just their uniform scale.
func _fragment(kind: int) -> void:
	var shape := [Vector2(-.56,-.11),Vector2(-.27,-.41),Vector2(.25,-.36),
		Vector2(.53,-.05),Vector2(.36,.34),Vector2(-.42,.5)]
	if kind == 1: shape = [Vector2(-.44,-.38),Vector2(.17,-.37),Vector2(.51,-.08),Vector2(.19,.46),Vector2(-.5,.15)]
	if kind == 2: shape = [Vector2(-.5,-.35),Vector2(.34,-.43),Vector2(.53,.19),Vector2(-.48,.38)]
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	for i in shape.size():
		var p := Vector3(shape[i].x,0.,shape[i].y)
		var offset := [Vector3(.05,.46,-.04),Vector3(-.14,.55,.09),Vector3(.02,.48,.0)][kind] as Vector3
		upper.append(p*([.76,.79,.92][kind])+offset+Y*(.08*sin(i*1.63)))
		lower.append(p-Y*.27)
	var tip := [Vector3(.11,.74,.08),Vector3(.34,1.,-.01),Vector3(.34,.62,.03)][kind] as Vector3
	for i in shape.size():
		var k := (i+1)%shape.size()
		var tint := Color.WHITE*(.71+.28*absf(sin(i*1.28+kind)))
		tint.a = 1.
		_quad(lower[i],lower[k],upper[k],upper[i],tint,kind,.36)
		_tri(upper[i],upper[k],tip,tint.lightened(.18),kind)

func _fall(center: Vector2, axis: Vector2, kind: int, count: int, scale: float, narrow := false) -> void:
	var ray := axis.normalized()
	var across := ray.orthogonal()
	for i in count:
		var t := float(i)/count
		var distance := t*t*1.59 + rng.randf_range(-.19,.25)
		var spread := rng.randf_range(-1.,1.)*(.25+.29*t)
		var p := center + ray*distance*scale + across*spread*(.041 if narrow else scale)
		if absf(p.x)<4.4 and p.y< -4.64 and p.y> -10.58: continue
		var near := false
		for point: Vector2 in SAFE:
			if p.distance_squared_to(point) < 1.05: near = true; break
		if near: continue
		var ore := kind if (i%4 != 1 and i%7 != 3) else SHALE
		var form := 1 if ore == QUARTZ else (2 if ore == TURNINGS else 0)
		var hue: Color = TINT[ore][rng.randi()%4]
		var size := scale*lerpf(.314,.054,t)*rng.randf_range(.62,1.22)
		var h := size*rng.randf_range(.3,.81)
		if ore == QUARTZ: h *= 1.22
		if ore == TURNINGS: h *= .37
		var dim := Vector3(size,h,size*rng.randf_range(.4,.96))
		var euler := Vector3(rng.randf_range(-.21,.21),rng.randf()*TAU,rng.randf_range(-.18,.18))
		var xf := Transform3D(Basis.from_euler(euler).scaled_local(dim),floor_at.call(p.x,p.y))
		var rank := 0 if i<3 or i%3==0 else (1 if i%3==1 else 2)
		if not buckets.has(form): buckets[form] = [[],[],[]]
		buckets[form][rank].append([xf,hue])
		if rank==0: _contact(xf.origin,size*.94,116.)

func _flush(district: String) -> void:
	if has_work:
		var work := MeshInstance3D.new()
		work.name = district
		work.mesh = _seal()
		_attach(work,work.mesh,work.mesh.get_aabb())
	for form: int in buckets:
		var orders: Array = buckets[form]
		var count := 0
		var limits := PackedInt32Array()
		for line: Array in orders:
			count += line.size()
			limits.append(count)
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.use_colors = true
		data.mesh = prototypes[form]
		data.instance_count = count
		var cursor := 0
		for line: Array in orders:
			for item: Array in line:
				data.set_instance_transform(cursor,item[0])
				data.set_instance_color(cursor,item[1])
				cursor += 1
		var node := MultiMeshInstance3D.new()
		node.name = district+["Slate","Quartz","Scale"][form]
		node.multimesh = data
		node.set_meta("limits",limits)
		_attach(node,data.mesh,data.get_aabb())
	buckets.clear()

func _attach(node: GeometryInstance3D, mesh: Mesh, box: AABB) -> void:
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.set_meta("padding",box.size.length()*.5)
	node.set_meta("faces",mesh.surface_get_array_index_len(0)/3)
	holder.add_child(node)

func _seal() -> ArrayMesh:
	has_work = false
	geo.index()
	var mesh := geo.commit()
	geo = SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	pose = Transform3D.IDENTITY
	return mesh

# SurfaceTool vertices in Godot use clockwise front faces.
func _v(p: Vector3, color: Color) -> void:
	geo.set_color(color)
	geo.set_uv2(Vector2(p.x,p.z))
	geo.add_vertex(pose*p)

func _tri(a: Vector3,b: Vector3,c: Vector3,tint: Color,kind: int) -> void:
	has_work = true
	geo.set_normal(pose.basis*((c-a).cross(b-a).normalized()))
	geo.set_uv(Vector2(kind,0))
	_v(a,tint)
	_v(b,tint)
	_v(c,tint)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color,kind: int,darken_bottom := 0.) -> void:
	has_work = true
	geo.set_normal(pose.basis*((c-a).cross(b-a).normalized()))
	geo.set_uv(Vector2(kind,0))
	var foot := tint.darkened(darken_bottom)
	_v(a,foot)
	_v(b,foot)
	_v(c,tint)
	_v(a,foot)
	_v(c,tint)
	_v(d,tint)

# Only the heavy elements write to the terrain's optional, mipmapped R8
# contact sheet. No separate shadow meshes on the walking surface.
func _contact(p: Vector3,r: float,dark: float) -> void:
	if shade.is_empty(): return
	var x := (p.x+24.)*S-.5
	var z := (p.z+31.)*S-.5
	var radius := maxf(1.05,r*S)
	for v in range(maxi(0,ceili(z-radius)),mini(H,1+floori(z+radius))):
		for u in range(maxi(0,ceili(x-radius)),mini(W,1+floori(x+radius))):
			var t := 1.-((x-u)*(x-u)+(z-v)*(z-v))/(radius*radius)
			if t>0.: shade[v*W+u] = mini(shade[v*W+u],255-roundi(dark*t*t))

# Paired crawler imprints; two broken lugs, a recessed centre stamp and a
# partly erased ridge of displaced dust, fading as the machine turns.
func _ruts(start: Vector2, bend: Vector2, end: Vector2, steps: int) -> void:
	pose = Transform3D.IDENTITY
	for i in steps:
		var t := float(i)/(steps-1)
		var f := (bend-start).lerp(end-bend,t).normalized()
		var right := Vector2(f.y,-f.x)
		var path := start.lerp(bend,t).lerp(bend.lerp(end,t),t)
		for side: float in [-1.,1.]:
			var p := path + right*.638*side
			var wear := (.45+.55*sin(t*PI))*rng.randf_range(.65,1.05)
			if wear < .4: continue
			var mud := Color("754f48").lerp(Color("392d39"),wear)
			var lip := Color("886153").lerp(Color("c08c64"),wear)
			_contact(floor_at.call(p.x,p.y),.41,75.*wear)
			for hand: float in [-1.,1.]:
				var w := .22*minf(1.05,wear+rng.randf_range(.03,.41))
				if i%7==3 and hand==side: w *= .56
				var a := p+right*(.012*hand)+f*.037
				var b := p+right*(w*hand)-f*.026
				var dir := (b-a).normalized()
				var across := Vector2(-dir.y,dir.x)
				var depth := .034*wear+.018
				var v0 := _soil(a-across*depth,.008)
				var v1 := _soil(b-across*depth*.84,.007)
				var v2 := _soil(b+across*depth*.7,.007)
				var v3 := _soil(a+across*depth,.008)
				_quad(v0,v1,v2,v3,mud,4,.21)
				if hand==1.:
					_quad(v3,v2,_soil(b+across*(depth+.011),.013),_soil(a+across*(depth+.008),.016),lip,4,.31)
				else:
					_quad(v1,v0,_soil(a-across*(depth+.01),.017),_soil(b-across*(depth+.008),.013),lip,4,.3)
			if i%5 != 3:
				var k := p-f*.078
				_quad(_soil(k-right*.045,.007),_soil(k+right*.045,.007),_soil(k+right*.037+f*.044,.008),_soil(k-right*.037+f*.044,.008),mud.lightened(.08),4)

func _soil(p: Vector2,y: float) -> Vector3:
	var ground: Vector3 = floor_at.call(p.x,p.y)
	return ground+Y*y

# Hardware seats use the average tangent of a real 0.6 m patch. The plate
# skirts dip below the datum, the stamps and the bolt heads sit on top.
func _frame(x: float,z: float,yaw: float) -> void:
	var a: Vector3 = floor_at.call(x-.3,z)
	var b: Vector3 = floor_at.call(x+.3,z)
	var c: Vector3 = floor_at.call(x,z-.3)
	var d: Vector3 = floor_at.call(x,z+.3)
	var n := (d-c).cross(b-a).normalized()
	var along := (b-a).normalized()
	pose = Transform3D(Basis(along,n,along.cross(n))*Basis(Y,yaw),floor_at.call(x,z))

func _plate(path: Array, bottom: float, top: float, tint: Color, kind:=2, chamfer:=.008) -> void:
	var tint_side := tint.darkened(.19)
	var center := Vector3.ZERO
	for p: Vector3 in path: center += p
	center /= path.size()
	for i in path.size():
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i+1)%path.size()]
		var e := a + (center-a).normalized()*chamfer + Y*top
		var f := b + (center-b).normalized()*chamfer + Y*top
		_quad(a+Y*bottom,b+Y*bottom,b+Y*(top-chamfer),a+Y*(top-chamfer),tint_side,kind,.41)
		_quad(a+Y*(top-chamfer),b+Y*(top-chamfer),f,e,tint.lightened(.15),kind)
		_tri(e,f,center+Y*top,tint,kind)

func _nut(p: Vector3, r: float, h: float, tint: Color, loose := false) -> void:
	for i in 6:
		var a := TAU*i/6. + p.z
		var b := a+TAU/6.
		var v := Vector3(cos(a),0,sin(a))*r
		var w := Vector3(cos(b),0,sin(b))*r
		var face := p+Y*h
		var shoulder := p+Y*h*.82
		_quad(p+v,p+w,shoulder+w,shoulder+v,tint.darkened(.18),2,.5)
		_quad(shoulder+v,shoulder+w,face+w*.86,face+v*.86,tint.lightened(.28),2)
		var f := .55 if loose else .39
		_quad(face+v*.86,face+w*.86,face+w*f,face+v*f,tint,2)
		_quad(face+v*f,face+w*f,p+w*f,p+v*f,DARK,2)
		if not loose: _tri(face+v*f,face+w*f,face,IRON.darkened(.52),2)

func _sleeper() -> void:
	# Two plies have different fracture lengths, exposed fibres and tie holes.
	var plank := [Vector3(-.67,0,-.139), Vector3(.38,0,-.134), Vector3(.285,0,-.04),
		Vector3(.5,0,.011),Vector3(.32,0,.06),Vector3(.41,0,.13), Vector3(-.66,0,.146)]
	_plate(plank,-.045,.083,OAK,3,.011)
	for i in 6:
		var z := -.118+i*.047
		var a := Vector3(-.67,.084,z)
		var b := Vector3(.22+.095*cos(i),.084,z+.009*sin(i))
		_tri(a,b,a+Z*(.006 if i%2 else .013),Color("66432f") if i%2 else Color("cca079"),3)
		_contact(pose*(X*(-.55+.154*i)),.32,118.)
	for z: float in [-.069,.073]:
		_nut(Vector3(-.51,.082,z),.038,.017,IRON)
		_tri(Vector3(-.51,.085,z-.009),Vector3(-.24,.085,z+.01),Vector3(-.49,.085,z+.012),DARK,3)
	# A heat-blued joint plate still hangs on the last pair of bolts.
	_plate([Vector3(-.35,0,-.128),Vector3(-.22,0,-.13),Vector3(-.215,0,.129),Vector3(-.35,0,.132)],.08,.111,IRON)
	for z: float in [-.085,.077]: _nut(Vector3(-.284,.109,z),.028,.023,ALLOY)
	_plate([Vector3(.47,0,-.09), Vector3(.87,0,-.196),Vector3(.88,0,-.054),Vector3(.52,0,.02)],-.04,.041,Color("cd9263"),3)
	_contact(pose*(X*.67-Z*.075),.24,98.)

func _mounting() -> void:
	# Broken dog plate and a worn ochre wedge, bright along the sheared edge.
	_plate([Vector3(-.37,0,-.18),Vector3(.16,0,-.175),Vector3(.24,0,-.1),
		Vector3(.14,0,.13),Vector3(-.27,0,.183),Vector3(-.38,0,.106)],-.037,.044,IRON)
	_plate([Vector3(-.31,0,-.099),Vector3(.13,0,-.077),Vector3(.097,0,.065),Vector3(-.31,0,.059)],.041,.076,RUST)
	_nut(Vector3(-.259,.075,-.021),.052,.047,ALLOY)
	var a := Vector3(-.17,.076,-.073)
	var b := Vector3(.116,.076,-.056)
	var c := Vector3(-.117,.18,-.07)
	var width := Z*.108
	_tri(a,b,c,PAINT,2)
	_tri(b+width,a+width,c+width,RUST,2)
	_quad(c,b,b+width,c+width,PAINT.darkened(.16),2)
	for t in [.14,.44,.74]:
		var start := c.lerp(b,t)+Y*.0025
		var end := c.lerp(b,t+.115)+Y*.0025
		_quad(start,end,end+width+X*.017-Y*.006,start+width+X*.017-Y*.006,IRON,2)
	_quad(a,c,c+width,a+width,ALLOY,2)
	_nut(Vector3(-.12,.043,.109),.041,.033,ALLOY)
	_nut(Vector3(.418,-.014,.06),.068,.046,ALLOY,true)
	_nut(Vector3(.262,-.013,.245),.047,.062,RUST,true)
	_contact(pose*(-X*.095),.487,143.)
	_contact(pose*(X*.414+Z*.063),.134,127.)
	_contact(pose*(X*.26+Z*.24),.135,97.)

func _anchor() -> void:
	var deck := [Vector3(-.29,0,-.158),Vector3(-.205,0,-.225),Vector3(.15,0,-.219),
		Vector3(.198,0,-.16),Vector3(.195,0,.219),Vector3(-.23,0,.212),Vector3(-.29,0,.155)]
	_plate(deck,-.052,.061,IRON)
	for x: float in [-.208,.133]:
		for z: float in [-.147,.145]:
			_nut(Vector3(x,.059,z),.042,.044,ALLOY)
	for z: float in [-.09,.09]:
		_plate([Vector3(-.18,0,z-.023),Vector3(.096,0,z-.024),
			Vector3(.085,0,z+.022),Vector3(-.18,0,z+.023)],.057,.136,RUST)
	_pipe([Vector3(-.065,.104,-.093),Vector3(-.061,.234,-.093),Vector3(-.041,.293,-.064),
		Vector3(-.034,.31,.0),Vector3(-.041,.293,.064),Vector3(-.061,.234,.093),
		Vector3(-.065,.104,.093)],.032,PAINT)
	# A slack service cable with swaged collar, torn jacket and copper strands.
	var curve := [Vector3(-.102,.157,-.051),Vector3(-.165,.194,.0),Vector3(-.081,.233,.041),
		Vector3(.054,.153,.025),Vector3(.232,.067,.013),Vector3(.4,.026,.008),
		Vector3(.614,.025,.073),Vector3(.824,.024,.062),Vector3(.98,.024,-.039),
		Vector3(1.035,.023,-.212),Vector3(.956,.022,-.351),Vector3(.809,.023,-.406),
		Vector3(.61,.021,-.389)]
	_pipe(curve,.026,DARK)
	_pipe([Vector3(-.105,.157,-.05),Vector3(.054,.128,-.026),Vector3(.21,.072,-.018)],.021,IRON)
	_pipe([Vector3(.164,.1,0),Vector3(.242,.065,0)],.046,ALLOY)
	_pipe([Vector3(.71,.022,-.397),Vector3(.633,.021,-.39)],.032,PAINT)
	for i in 3:
		_pipe([curve.back(),Vector3(.548,.014+i*.007,-.392+.009*i),
			Vector3(.4+.036*i,.007,-.443+i*.054)],.006,Color("e89350"),4)
	for p: Vector3 in curve: _contact(pose*p,.164,82.)
	_contact(pose.origin,.49,156.)

func _pipe(path: Array, radius: float, color: Color, sides:=6) -> void:
	var previous := PackedVector3Array()
	var u := Y
	for i in path.size():
		var p: Vector3 = path[i]
		var axis: Vector3 = (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		if absf(axis.dot(u))>.92: u = X if absf(axis.x)<.72 else Z
		u = (u-axis*u.dot(axis)).normalized()
		var across := u.cross(axis)
		var ring := PackedVector3Array()
		for j in sides:
			var a := TAU*j/sides
			ring.append(p+(u*cos(a)+across*sin(a))*radius)
		if i:
			for j in sides:
				var k := (j+1)%sides
				_quad(previous[j],previous[k],ring[k],ring[j],color,2)
		previous = ring
