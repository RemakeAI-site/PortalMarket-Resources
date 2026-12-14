extends RefCounted

## Chronos • lapidary work at the street junctions.
## The hour rose, lunar seal, pendulum sector and sun are original inlays.
## All four and the four courses of trim share a single mipmapped atlas.
## Only the collars, double bevels, rivets and tools stand proud of the bed.
const GROUP := &"Lapidary"
const ATLAS := "res://scripts/chr_details_inlays.bin"
const STONE := "res://portal_surfaces/textures/field_finish/stone_tone.png"
const Y := Vector3.UP
const INK := Color("24202b")
const DARK := Color("382b30")
const IRON := Color("434651")
const BRONZE := Color("895438")
const BRASS := Color("c28a4c")
const LIGHT := Color("eab972")
const IVORY := Color("e4cda2")
const BLUE := Color("1d3851")
const JADE := Color("4c9489")
const ASH := Color("aba194")
const LIME := Color("82776e")
const SAND := Color("cab79c")
const CHISEL := Color("a5adb3")
const ZENITH := Vector2(0.,-11.8)
const ROSE := Vector2(0.,4.)
const MOON := Vector2(0.,-1.66)
const PENDULUM := Vector2(-18.18,5.02)
const SUN := Vector2(16.85,1.53)
const TEXEL := Vector2(1./2048.,1./1024.)
const CENTERS := [Vector2(512,512),Vector2(1280,256),Vector2(1792,256),Vector2(1280,768)]
const TRIM := [Vector2(566,34),Vector2(700,63),Vector2(830,38),Vector2(952,49)]
enum { LIMESTONE, ALLOY, ENAMEL, INLAY }

# Metallic response follows the brass, not the blue or graphite tesserae.
# The same mineral grain continues through the rim and the cast offcuts.
# No alpha, screen/depth sampling, additional light or per-frame updates.
const WEAR := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D plates : repeat_disable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D freckle : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform bool has_plates = false;
uniform bool has_grain = false;
uniform bool close_grain = true;
varying vec3 site;
void vertex() { site = VERTEX; }
void fragment() {
	vec3 c = COLOR.rgb;
	float alloy = 1.0-step(0.45,abs(UV2.x-1.0));
	float enamel = 1.0-step(0.45,abs(UV2.x-2.0));
	if (UV2.x>2.5 && has_plates) {
		c = texture(plates,UV).rgb;
		alloy = smoothstep(.08,.27,c.r-c.b);
		enamel = smoothstep(.04,.21,c.g-c.r);
	}
	vec2 patch = site.xz + site.y*vec2(.714,-.356);
	float fleck = 0.0;
	if (has_grain) {
		fleck = 2.45*(texture(freckle,patch*1.72).r-.88);
		if (close_grain) fleck += 1.63*(texture(freckle,patch.yx*6.92).r-.88);
	}
	float spotted = smoothstep(.16,.42,-fleck);
	c = mix(c,vec3(.143,.293,.277),alloy*spotted*.42);
	c *= 1.0+clamp(fleck,-.48,.24)*(.93-.32*enamel);
	if (!OUTPUT_IS_SRGB) { c=pow(max(c,vec3(.0)),vec3(2.2)); }
	ALBEDO = c;
	METALLIC = alloy*(.32-.16*spotted);
	ROUGHNESS = clamp(.86-.48*alloy-.32*enamel+.21*spotted,.36,.95);
}
"""

var floor_at: Callable
var holder: Node3D
var mat := ShaderMaterial.new()
var vertex := PackedVector3Array()
var normal := PackedVector3Array()
var dye := PackedColorArray()
var surface := PackedVector2Array()
var coords := PackedVector2Array()
var idx := PackedInt32Array()
var pose := Transform3D.IDENTITY
var exact := true
var pins := 0

static func build(root: Node3D, at: Callable, q: int) -> void:
	if not is_instance_valid(root) or not at.is_valid(): return
	if not root.has_node(NodePath(GROUP)):
		var mason = new()
		mason._lay(root,at,q)
	quality(null,root,q)

static func quality(_app,root: Node3D,q: int) -> void:
	if not is_instance_valid(root): return
	var group := root.get_node_or_null(NodePath(GROUP))
	if not group: return
	var tier := clampi(q,0,2)
	if int(group.get_meta("tier",-1)) == tier: return
	var total := 0
	var count := 0
	for batch in group.get_children():
		var fixture: bool = batch.get_meta("fixture")
		batch.visibility_range_end = batch.get_meta("pad") + ([6.6,9.3,13.7][tier] if fixture else [12.,17.,23.][tier])
		batch.visibility_range_end_margin = .9
		batch.material_override.set_shader_parameter(&"close_grain",tier>0)
		total += int(batch.get_meta("faces"))
		count += 1
	group.set_meta("faces",total)
	group.set_meta("batches",count)
	group.set_meta("tier",tier)

func _lay(root: Node3D,at: Callable,q: int) -> void:
	floor_at = at
	holder = Node3D.new()
	holder.name = GROUP
	root.add_child(holder)
	exact = q > 0
	mat.shader = Shader.new()
	mat.shader.code = WEAR
	mat.resource_name = "Chronos / marquetry and hand-set brass"
	if ResourceLoader.exists(STONE):
		mat.set_shader_parameter(&"freckle",load(STONE))
		mat.set_shader_parameter(&"has_grain",true)
	if FileAccess.file_exists(ATLAS):
		var panel := Image.new()
		if panel.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) == OK:
			if not exact: panel.shrink_x2()
			if panel.generate_mipmaps() == OK:
				mat.set_shader_parameter(&"plates",ImageTexture.create_from_image(panel))
				mat.set_shader_parameter(&"has_plates",true)
				holder.set_meta("mips",panel.get_mipmap_count())
	_entry()
	_branches()
	_heart()
	_workshop()
	holder.set_meta("stud_count",pins)

func _flush(label: String,fixture:=false) -> void:
	if idx.is_empty(): return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vertex
	a[Mesh.ARRAY_NORMAL] = normal
	a[Mesh.ARRAY_TEX_UV] = coords
	a[Mesh.ARRAY_TEX_UV2] = surface
	a[Mesh.ARRAY_COLOR] = dye
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var batch := MeshInstance3D.new()
	batch.name = label
	batch.mesh = mesh
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	batch.set_meta("pad",mesh.get_aabb().size.length()*.5)
	batch.set_meta("fixture",fixture)
	batch.set_meta("faces",idx.size()/3)
	holder.add_child(batch)
	vertex.clear(); normal.clear(); coords.clear(); surface.clear(); dye.clear(); idx.clear()
	pose = Transform3D.IDENTITY

func _put(p: Vector3,n: Vector3,c: Color,kind: int,st: Vector2) -> void:
	vertex.append(pose*p)
	normal.append(pose.basis*n)
	dye.append(c)
	surface.append(Vector2(kind,0))
	coords.append(st*TEXEL)

func _tri(a: Vector3,b: Vector3,c: Vector3,tone: Color,kind:=ALLOY,
		u:=Vector2.ZERO,v:=Vector2.ZERO,w:=Vector2.ZERO) -> void:
	var n := (c-a).cross(b-a).normalized()
	var i := vertex.size()
	_put(a,n,tone,kind,u); _put(b,n,tone,kind,v); _put(c,n,tone,kind,w)
	idx.append(i); idx.append(i+1); idx.append(i+2)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,kind:=ALLOY,
		u:=Vector2.ZERO,v:=Vector2.ZERO,w:=Vector2.ZERO,s:=Vector2.ZERO) -> void:
	var n := (c-a).cross(b-a).normalized()
	var i := vertex.size()
	_put(a,n,tone,kind,u); _put(b,n,tone,kind,v); _put(c,n,tone,kind,w); _put(d,n,tone,kind,s)
	idx.append(i); idx.append(i+1); idx.append(i+2)
	idx.append(i); idx.append(i+2); idx.append(i+3)

func _bed(p: Vector2,offset:=.012) -> Vector3:
	var h: Vector3 = floor_at.call(p.x,p.y)
	return h + Y*offset

func _rz(t: float) -> Vector3:
	return Vector3(cos(t),0.,sin(t))

# Floor pieces sit 5–16 mm above the bed. The continuous carved ramp is
# sampled at each 0.5 m pitch, including the edges of every cast section.
func _seal(p: Vector2,r: float,motif: int) -> void:
	var cuts := (72 if exact else 48) if motif == 0 else (48 if exact else 32)
	var origin: Vector2 = CENTERS[motif]
	var pane := 498. if motif == 0 else 248.
	var center := _bed(p,.016)
	for i in cuts:
		var a := Vector2.from_angle(i*TAU/cuts)
		var b := Vector2.from_angle((i+1)*TAU/cuts)
		var pa := _bed(p+a*r,.016)
		var pb := _bed(p+b*r,.016)
		var da := _bed(p+a*(r+.013),.009)
		var db := _bed(p+b*(r+.013),.009)
		_tri(center,pa,pb,BLUE,INLAY,origin,origin+a*pane,origin+b*pane)
		_quad(da,db,pb,pa,BRASS if i%6 else BRONZE)
		_quad(_bed(p+a*(r+.031),.005),_bed(p+b*(r+.031),.005),db,da,DARK,LIMESTONE)
	# Riveted bezel; the four side seals have a more restrained centre.
	if motif == 0:
		_stud(center,.048,.018,JADE,10)
		for j in 12:
			var ray := Vector2.from_angle((j+.5)*TAU/12.)
			_stud(_bed(p+ray*(r*.765),.016),.021,.009,BRASS,6)
		for j in 12:
			var ray := Vector2.from_angle(j*TAU/12.)
			_dart(p+ray*(r+.05),ray,.24 if j%3 else .18,.053 if j%3 else .078)
	elif motif == 3:
		_stud(center,.049,.015,BRASS,10)

func _dart(p: Vector2,axis: Vector2,length: float,span: float) -> void:
	var across := Vector2(-axis.y,axis.x)
	var a := _bed(p,.008)
	var b := _bed(p+axis*length*.33-across*span,.008)
	var c := _bed(p+axis*length,.008)
	var d := _bed(p+axis*length*.33+across*span,.008)
	var crest := _bed(p+axis*length*.41,.023)
	_tri(a,b,crest,BRONZE); _tri(b,c,crest,LIGHT)
	_tri(c,d,crest,BRASS); _tri(d,a,crest,DARK)

func _band(a: Vector2,b: Vector2,width: float,style: int,repeats: int) -> void:
	var side := Vector2(a.y-b.y,b.x-a.x).normalized()*width*.5
	var steps := maxi(1,ceili(a.distance_to(b)/float(repeats)/.475))
	var line: Vector2 = TRIM[style]
	var low := line.x-line.y
	var high := line.x+line.y
	for i in repeats:
		var start := a.lerp(b,float(i)/repeats)
		var end := a.lerp(b,float(i+1)/repeats)
		var stops: Array[float] = [0.,1.]
		# Terrain triangle slopes change exactly on the x lattice in both wings.
		if absf(end.x-start.x)>.01 and maxf(absf(end.x),absf(start.x))>=8.5:
			for mark in range(17,27):
				var t := (mark*.5*signf(start.x)-start.x)/(end.x-start.x)
				if t>.002 and t<.998: stops.append(t)
		elif absf(start.x) > 8.5 and absf(start.x) < 13.:
			for k in range(1,steps): stops.append(float(k)/steps)
		stops.sort()
		for j in stops.size()-1:
			var lo := start.lerp(end,stops[j])
			var hi := start.lerp(end,stops[j+1])
			var u := 1537.+510.*stops[j]
			var v := 1537.+510.*stops[j+1]
			var p := _bed(lo-side)
			var r := _bed(hi-side)
			var s := _bed(hi+side)
			var t := _bed(lo+side)
			_quad(p,r,s,t,BRONZE,INLAY,Vector2(u,low),Vector2(v,low),Vector2(v,high),Vector2(u,high))
			_quad(p-Y*.014,r-Y*.014,r,p,DARK)
			_quad(s-Y*.014,t-Y*.014,t,s,DARK)

func _line(a: Vector2,b: Vector2,width: float,c: Color,lift:=.012) -> void:
	var side := Vector2(a.y-b.y,b.x-a.x).normalized()*width*.5
	_quad(_bed(a-side,lift),_bed(b-side,lift),_bed(b+side,lift),_bed(a+side,lift),c)

func _pin(p: Vector2,size:=.047) -> void:
	_stud(_bed(p,.004),size,.019,BRASS,8 if exact else 6)

func _entry() -> void:
	_seal(ROSE,1.54,0)
	# A narrow spine, then a pair of measuring scales framing the approach.
	_band(Vector2(0.,5.83),Vector2(0.,10.69),.148,0,4)
	for side: float in [-1.,1.]:
		var x := side*.877
		_band(Vector2(x,6.42),Vector2(x,10.69),.094,3,3)
		_dart(Vector2(x,6.41),Vector2.UP,.43,.075)
		_dart(Vector2(x,10.72),Vector2.DOWN,.27,.078)
		for i in 4: _pin(Vector2(x,6.42+4.27*i/3.),.041)
		_line(Vector2(side*1.03,6.62),Vector2(side*1.03,10.36),.022,BRASS)
	# The original deposit at (0,1.3) remains framed, with a gap on each side.
	_band(Vector2(0.,2.15),Vector2(0.,1.89),.141,3,1)
	_seal(MOON,.947,1)
	_band(Vector2(0.,.69),Vector2(0.,-.64),.13,0,1)
	_band(Vector2(0.,-2.67),Vector2(0.,-4.77),.15,0,2)
	for side: float in [-1.,1.]:
		var d := Vector2(side,0.)
		_dart(MOON+d*1.02,d,.44,.09)
		for i in 3: _pin(Vector2(side*(.51+i*.14),-4.24),.041-i*.005)
	_dart(Vector2(0.,-4.80),Vector2.UP,.43,.101)
	_flush("HourRoseAndLunarSeal")

func _branches() -> void:
	# Leave the hour zone, gate controls, NPC and three near deposits uncovered.
	_band(Vector2(-1.85,4.),Vector2(-3.85,4.),.153,0,2)
	_band(Vector2(-8.2,4.),Vector2(-15.53,4.),.165,0,5)
	_dart(Vector2(-15.58,4.),Vector2.LEFT,.32,.068)
	_seal(PENDULUM,.84,2)
	for j in 5:
		var ray := Vector2.from_angle(PI*j/4.)
		_dart(PENDULUM+ray*.925,ray,.25,.056)
	_flush("PendulumWalk")
	_band(Vector2(1.85,4.),Vector2(5.89,4.),.145,0,3)
	_band(Vector2(8.09,4.),Vector2(15.7,4.),.161,0,5)
	_dart(Vector2(15.72,4.),Vector2.RIGHT,.44,.066)
	_seal(SUN,1.12,3)
	_band(Vector2(16.85,2.78),Vector2(16.85,4.23),.181,3,1)
	_band(Vector2(16.85,.30),Vector2(16.85,-1.47),.168,3,1)
	_dart(Vector2(16.85,-1.52),Vector2.UP,.39,.066)
	for side: float in [-1.,1.]:
		var d := Vector2(side,0.)
		_dart(SUN+d*1.19,d,.64,.097)
	_flush("ArtisanSun")

# Progressively finer concentric rings under the escapement. Their centre
# is open: the northern resource on the axis is still the nearest affordance.
func _orbit(center: Vector2,inner: float,outer: float,repeats: int,style: int) -> void:
	var segments := 6 if exact else 4
	var line: Vector2 = TRIM[style]
	for j in repeats:
		for i in segments:
			var u := float(i)/segments
			var v := float(i+1)/segments
			var a := Vector2.from_angle((u+j)*TAU/repeats)
			var b := Vector2.from_angle((v+j)*TAU/repeats)
			var l := _bed(center+a*outer)
			var r := _bed(center+b*outer)
			var x := _bed(center+b*inner)
			var y := _bed(center+a*inner)
			var ux := 1537.+u*510.
			var vx := 1537.+v*510.
			_quad(l,r,x,y,BRONZE,INLAY,Vector2(ux,line.x-line.y),Vector2(vx,line.x-line.y),Vector2(vx,line.x+line.y),Vector2(ux,line.x+line.y))
			_quad(l-Y*.014,r-Y*.014,r,l,DARK)
			_quad(x-Y*.014,y-Y*.014,y,x,DARK)

func _heart() -> void:
	_band(Vector2(0.,-7.55),Vector2(0.,-9.49),.138,0,2)
	_orbit(ZENITH,1.837,2.025,12,1)
	_orbit(ZENITH,.660,.772,6,0)
	for i in 12:
		var az := Vector2.from_angle(i*TAU/12.)
		var d := ZENITH+az*2.045
		_dart(d,az,.24 if i%3==0 else .178,.073 if i%3==0 else .047)
		_pin(ZENITH+az*1.78,.039)
		if i!=3: _dart(ZENITH+az*.814,az,.356 if i%3==0 else .24,.071)
	_stud(_bed(ZENITH,.002),.155,.025,BRONZE,18)
	_stud(_bed(ZENITH,.027),.096,.008,JADE,12)
	# Seam with the upstream meridian at z = -15 m. The accent is one
	# contiguous strip with bronze shoulders, not a second coplanar ribbon.
	for x in [-.04375,.04375]:
		_line(Vector2(x,-14.11),Vector2(x,-15.),.0425,Color("5a3e34"),.013)
	_line(Vector2(0.,-14.11),Vector2(0.,-15.),.045,Color("d59f60"),.017)
	_flush("EscapementRegister")

func _stud(p: Vector3,r: float,h: float,c: Color,n: int) -> void:
	pins += 1
	for i in n:
		var a := _rz(TAU*i/n)*r
		var b := _rz(TAU*(i+1)/n)*r
		var crown := p+Y*h
		var outer := p+Y*h*.51
		_quad(p+a,p+b,outer+b,outer+a,DARK)
		_quad(outer+a,outer+b,crown+b*.72,crown+a*.72,c.lightened(.23))
		_tri(crown,crown+a*.72,crown+b*.72,c)


# Only three scenes of repair; none on the circulation spine. The two
# workstones lie on level terraces, sampled directly at their four corners.
func _seat(x: float,z: float,yaw: float) -> void:
	var a := _bed(Vector2(x-.49,z),0.)
	var b := _bed(Vector2(x+.49,z),0.)
	var c := _bed(Vector2(x,z-.32),0.)
	var d := _bed(Vector2(x,z+.32),0.)
	var u := (b-a).normalized()
	var n := (d-c).cross(u).normalized()
	pose = Transform3D(Basis(u,n,u.cross(n))*Basis(Y,yaw),_bed(Vector2(x,z),0.))

func _workshop() -> void:
	_seat(2.94,9.34,.31)
	_caststone(BLUE)
	_dividers()
	_flush("MasonsDividers",true)
	_seat(-14.55,6.84,-.38)
	_archivolt()
	_flush("FallenArchivolt",true)
	_seat(14.29,2.1,-.38)
	_caststone(Color("21494f"))
	_winder()
	_flush("WindersStone",true)

func _piece(path: Array,foot: float,top: float,rim: float,color: Color,kind:=ALLOY) -> void:
	var center := Vector3.ZERO
	for point: Vector3 in path: center += point
	center /= path.size()
	for i in path.size():
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i+1)%path.size()]
		var e := a+Y*(top-rim)
		var f := b+Y*(top-rim)
		var j := a+(center-a).normalized()*rim+Y*top
		var k := b+(center-b).normalized()*rim+Y*top
		_quad(a+Y*foot,b+Y*foot,f,e,color.darkened(.21+.08*sin(i*2.7)),kind)
		_quad(e,f,k,j,color.lightened(.19),kind)
		_tri(j,k,center+Y*top,color,kind)

func _bar(a: Vector3,b: Vector3,width: float,width_b: float,h: float,c: Color) -> void:
	var d := (b-a).normalized()
	var t := Vector3(-d.z,0.,d.x)
	var p := a-t*width*.5
	var q := b-t*width_b*.5
	var r := b+t*width_b*.5
	var s := a+t*width*.5
	var y := Y*h
	_quad(p,q,q+y,p+y,c.darkened(.27))
	_quad(q,r,r+y,q+y,c.darkened(.31))
	_quad(r,s,s+y,r+y,c.darkened(.24))
	_quad(s,p,p+y,s+y,c.darkened(.26))
	_quad(p+y,q+y,r+y,s+y,c)

# Cut annulus with solid inside and outside edges, useful for the balance,
# bow and the tangent lip of the divider. No underside is visible on the slab.
func _loop(p: Vector3,inner: float,outer: float,h: float,c: Color,steps: int,a:=0.,b:=TAU) -> void:
	for i in steps:
		var v := _rz(lerpf(a,b,float(i)/steps))
		var w := _rz(lerpf(a,b,float(i+1)/steps))
		var e := p+v*outer
		var f := p+w*outer
		var k := p+w*inner
		var j := p+v*inner
		var y := Y*h
		_quad(e,f,f+y,e+y,c.darkened(.24))
		_quad(k,j,j+y,k+y,c.darkened(.38))
		_quad(e+y,f+y,k+y,j+y,c)
		if b-a<TAU-.001:
			if i==0: _quad(j,e,e+y,j+y,c.darkened(.3))
			if i==steps-1: _quad(f,k,k+y,f+y,c.darkened(.3))

func _caststone(enamel: Color) -> void:
	# Two courses of blue ashlar, with a snapped arris and a mitred band.
	var profile := [Vector3(-.63,0.,-.28),Vector3(-.57,0.,-.37),Vector3(.51,0.,-.37),
		Vector3(.605,0.,-.327),Vector3(.63,0.,.04),Vector3(.59,0.,.144),Vector3(.608,0.,.214),
		Vector3(.53,0.,.232),Vector3(.505,0.,.327),Vector3(.383,0.,.37),Vector3(-.545,0.,.37),
		Vector3(-.61,0.,.288)]
	var cap := []
	var foot := []
	for p: Vector3 in profile:
		cap.append(p*.946)
		foot.append(p*1.032)
	_piece(foot,-.027,.015,.006,INK,LIMESTONE)
	_piece(profile,.014,.058,.022,LIME,LIMESTONE)
	_piece(cap,.056,.091,.007,IRON,ENAMEL)
	_piece(profile,.09,.171,.021,ASH,LIMESTONE)
	_piece(cap,.169,.189,.009,enamel,ENAMEL)
	for side: float in [-1.,1.]:
		var z := side*.311
		var x := .372 if side>0. else .484
		_bar(Vector3(-.511,.188,z),Vector3(x,.188,z),.014,.014,.006,BRASS)
		_stud(Vector3(-.508,.19,z),.024,.012,BRASS,6)
		_stud(Vector3(x,.19,z),.024,.012,BRASS,6)
	# Inset palmette strip across the visible stone face, at the sunk seam.
	var a := Vector3(-.504,.061,.3515)
	var b := Vector3(.35,.061,.3515)
	var h := Y*.026
	_quad(b,a,a+h,b+h,BRASS,INLAY,Vector2(2047,1001),Vector2(1537,1001),Vector2(1537,903),Vector2(2047,903))

func _dividers() -> void:
	var pivot := Vector3(-.393,.193,-.043)
	var sweep := .318
	# Shallow beds in the enamel ground the old drafting instruments.
	for side: float in [-1.,1.]:
		var axis := _rz(side*sweep+.049)
		_bar(pivot-Y*.004,pivot+axis*.835-Y*.004,.123,.011,.002,INK)
	_loop(pivot,.355,.405,.018,BRASS,12,-sweep-.139,sweep+.139)
	for i in 17:
		var axis := _rz((i-8)*.047)
		var hub := pivot+Y*.018
		_bar(hub+axis*.402,hub+axis*(.364 if i%4==0 else .384),.006,.004,.0025,DARK)
	for side: float in [-1.,1.]:
		var axis := _rz(side*sweep+.049)
		var p := pivot+Y*.022
		_bar(p,p+axis*.152,.112,.058,.034,BRONZE)
		_bar(p+axis*.114,p+axis*.652,.058,.042,.035,BRASS)
		_bar(p+axis*.176+Y*.035,p+axis*.58+Y*.035,.017,.007,.004,LIGHT)
		_bar(p+axis*.611,p+axis*.688,.061,.061,.04,IRON)
		_bar(p+axis*.682,p+axis*.849,.038,.003,.022,CHISEL)
		_stud(p+axis*.378+Y*.034,.023,.009,BRONZE,6)
		_stud(p+axis*.654+Y*.039,.013,.012,LIGHT,6)
	_stud(pivot,.107,.081,BRONZE,14)
	_stud(pivot+Y*.081,.063,.029,BRASS,12)
	_bar(pivot+Vector3(-.031,.109,-.012),pivot+Vector3(.031,.109,.012),.013,.013,.003,DARK)
	# Watchmaker's loupe: dark handle, raised concentric bronze lip, tinted glass.
	var glass := Vector3(.304,.19,-.036)
	_loop(glass,.078,.115,.045,BRONZE,16)
	_loop(glass+Y*.044,.076,.109,.012,LIGHT,16)
	_stud(glass,.08,.048,JADE,16)
	_bar(glass+Vector3(.099,0.,-.004),glass+Vector3(.211,0.,.011),.043,.032,.029,IRON)
	_tri(glass+Vector3(-.037,.049,-.003),glass+Vector3(-.014,.049,-.038),glass+Vector3(.023,.049,-.033),Color("bdd9c4"),ENAMEL)

func _winder() -> void:
	# A broken balance, with two teeth sheared away, and its winding key.
	var p := Vector3(-.234,.19,-.004)
	var n := 28 if exact else 20
	_loop(p-Y*.001,.18,.256,.003,INK,n)
	_loop(p+Y*.002,.191,.246,.044,BRONZE,n)
	_loop(p+Y*.045,.192,.218,.008,LIGHT,n)
	for i in n:
		var dir := _rz(i*TAU/n)
		if i not in [1,2]: _bar(p+dir*.238,p+dir*.273,.033,.024,.038,BRASS)
		if i%4==0:
			_bar(p+dir*.045,p+dir*.198,.037,.023,.034,BRASS)
			_stud(p+dir*.204+Y*.053,.012,.008,IRON,5)
	_loop(p,.027,.077,.064,BRASS,14)
	_stud(p,.026,.072,IRON,8)
	_stud(p+Y*.072,.016,.014,CHISEL,6)
	var key := Vector3(.269,.191,-.131)
	for side: float in [-1.,1.]:
		_loop(key+Vector3(.087*side,0.,0.),.052,.084,.043,BRASS,14)
	_bar(key+Vector3(0.,0.,-.012),key+Vector3(0.,0.,.346),.081,.054,.052,BRONZE)
	_bar(key+Vector3(0.,0.,.111),key+Vector3(0.,0.,.139),.114,.114,.061,LIGHT)
	_bar(key+Vector3(0.,0.,.294),key+Vector3(0.,0.,.372),.079,.079,.065,IRON)
	_stud(key+Y*.052,.044,.023,LIGHT,9)

# A fallen course of a carved archivolt: two adjoining voussoirs, an
# engraved survey scale and the torn cramps that still hold the moulding.
func _archivolt() -> void:
	var center := Vector3(0.,0.,-1.42)
	for side: float in [-1.,1.]:
		var a := 1.577 if side>0. else 1.01
		var b := 2.113 if side>0. else 1.539
		var top := .202 if side>0. else .154
		var p := center + Vector3(-.03,0.,.04) if side>0. else center
		var profile := [Vector2(1.11,-.03),Vector2(1.11,.037),Vector2(1.174,.069),Vector2(1.174,top-.038),
			Vector2(1.212,top),Vector2(1.558,top),Vector2(1.585,top-.013),Vector2(1.631,top-.022),
			Vector2(1.654,top-.055),Vector2(1.653,.061),Vector2(1.688,.049),Vector2(1.69,-.028)]
		var colors := [LIME,SAND,ASH,SAND,ASH,IVORY,BRONZE,SAND,LIME,SAND,LIME]
		var n := 12 if exact else 8
		for i in n:
			var u := float(i)/n
			var v := float(i+1)/n
			var start := _rz(lerpf(a,b,u))
			var end := _rz(lerpf(a,b,v))
			for j in profile.size()-1:
				var pt: Vector2 = profile[j]
				var next: Vector2 = profile[j+1]
				var e := p+start*pt.x+Y*pt.y
				var f := p+end*pt.x+Y*pt.y
				var h := p+start*next.x+Y*next.y
				var g := p+end*next.x+Y*next.y
				_quad(h,g,f,e,colors[j],ALLOY if j==6 else LIMESTONE)
				if i==0: _tri(h,e,p+start*1.35+Y*.028,ASH.darkened(.15+.1*cos(j)),LIMESTONE)
				if i==n-1: _tri(f,g,p+end*1.35+Y*.028,ASH.darkened(.12+.1*sin(j)),LIMESTONE)
			var l := p+Y*(top+.003)
			var x := 1537.+u*510.
			var y := 1537.+v*510.
			_quad(l+start*1.486,l+end*1.486,l+end*1.321,l+start*1.321,BRASS,INLAY,
				Vector2(x,793.),Vector2(y,793.),Vector2(y,867.),Vector2(x,867.))
		for t in [a+.047,b-.047]:
			var d := _rz(t)
			var k := p+Y*(top+.002)
			_bar(k+d*1.229,k+d*1.543,.051,.048,.015,BRONZE)
			_stud(k+d*1.263+Y*.015,.028,.021,BRASS,7)
			_stud(k+d*1.514+Y*.015,.022,.021,IRON,7)
	# One small piece flaked off the fractured return.
	_piece([Vector3(.073,0.,.34),Vector3(.184,0.,.285),Vector3(.42,0.,.293),
		Vector3(.294,0.,.38),Vector3(.175,0.,.422)],-.018,.062,.025,SAND,LIMESTONE)
