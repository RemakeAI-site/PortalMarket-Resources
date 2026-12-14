extends RefCounted

## Lumoria / the understorey. The unit of distribution is a family, not a
## grass point. Everything is rooted in the supplied, current walking surface.
## There are no physics bodies, transparent cards, lights or process callbacks.
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
enum { FERN, BLOOM, BELL, CAPS, SNAG, MOSS, SHINGLE, DRIFT, SHOOT }
const NAMES := ["HartFern","HoneyStars","DewBells","SaffronCaps","SnappedAlder",
	"RootPillows","RainShingle","LeafFall","NewShoots"]
const FLOOR := "LumoriaForestFloor"
const BASE := Color("244537")
const WARM := Color("b0c75b")
const SAGE := Color("63a854")
const GOLD := Color("e3a23d")
const CREAM := Color("ffedc4")
const WOOD := Color("6c462e")
const SHADE := Color("33291e")
const WATER := Color("70c6ba")
const SAFE := [
	Vector2(-2,6), Vector2(2,5), Vector2(-4,3), Vector2(4,2), Vector2(0,1.3),
	Vector2(-6,-2), Vector2(6,-3), Vector2(-7,6), Vector2(7,7), Vector2(-5,-10),
	Vector2(5,-10), Vector2(0,-13), Vector2(4,8), Vector2(-4,8), Vector2(-2,-3), Vector2(3,-4),
	Vector2(3,3), Vector2(-5,-4), Vector2(7,4), Vector2(1,-10),
	Vector2(-19,3.8), Vector2(18,3.8), Vector2(3.7,-24.8),
	Vector2(-1.41,-5.24), Vector2(1.35,-5.22), Vector2(-2.95,7.9), Vector2(2.5,-16),
	Vector2(1.3,7.15), Vector2(10.65,3.35), Vector2(14.3,-.65), Vector2(18.45,1.35)]
# Authored hedgerow guides. Sparse breaks at forks, recesses at working sites.
const PATHS := [
	[Vector2(0,11.55), Vector2(0,9), Vector2(-.42,6), Vector2(-.75,4.35), Vector2(-1.03,1.3),
	 Vector2(-.24,-1.7), Vector2(0,-5.24), Vector2(0,-7.12), Vector2(-.67,-10), Vector2(-1.12,-13), Vector2(0,-15.8)],
	[Vector2(-.75,4.35), Vector2(-4.2,4.4), Vector2(-7.6,3.85), Vector2(-10.5,1.9),
	 Vector2(-14,1.3), Vector2(-16.4,.85), Vector2(-18.5,1)],
	[Vector2(-.75,4.35), Vector2(2.3,4), Vector2(5.9,5.25), Vector2(9,4.7),
	 Vector2(11.4,3.8), Vector2(14,1.1), Vector2(17,.65), Vector2(18.2,-1.3)],
	[Vector2(0,-15.8), Vector2(-3.95,-18.3), Vector2(-7.3,-19.3), Vector2(-9.5,-19.67), Vector2(-9.5,-22.3),Vector2(-9.5,-27.8)],
	[Vector2(0,-15.8), Vector2(3.4,-17.4), Vector2(6.75,-19), Vector2(9.7,-21.6)],
	[Vector2(6.75,-19), Vector2(5,-22.3), Vector2(3.7,-24.8)],
	[Vector2(-.67,-10),Vector2(-3.8,-9.4),Vector2(-6.54,-8.93)],
	[Vector2(-16.4,.85),Vector2(-17.58,2.44),Vector2(-19,3.8)],
	[Vector2(16.4,.75),Vector2(17.25,2.12),Vector2(18,3.8)]]
const HALF := [1.16,.91,.91,1.,1.,.73,.64,.59,.59]

# One opaque material for all nine meshes. UV2.x selects a local finish: a
# folded blade, bark, spotted cap, moss or exposed end grain. UV2.y is wetness.
const PROGRAM := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D fleck : repeat_enable, filter_linear_mipmap;
uniform sampler2D bark : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec3 c = COLOR.rgb;
	float kind = UV2.x;
	float wet = UV2.y;
	float soft = 1.0 - smoothstep(.042,.25,max(fwidth(UV.x), fwidth(UV.y)));
	float dust = clamp((texture(fleck,UV).r-.87)*3.1,-.48,.37);
	float transmission = 0.;
	if (kind < .5) {
		c *= .99+dust*.41;
	} else if (kind < 1.5) {
		float span = abs(UV.x);
		float midrib = 1.-smoothstep(.007,.088,span);
		float pin = abs(fract((UV.y-span*.21)*9.)-.5);
		float veins = 1.-smoothstep(.01,.12,pin);
		c *= .97 + dust*.17 + .077*span + soft*(midrib*.23+veins*.115);
		transmission = FRONT_FACING ? .035 : .105;
	} else if (kind < 2.5) {
		float grain = texture(bark,UV*vec2(1.54,.48)).r;
		c *= clamp((grain-.88)*2.65+.99+dust*.29,.49,1.24);
	} else if (kind < 3.5) {
		// Inset the flecks into the crown. Never stretch a noise sample
		// across the near-vertical rim or across the cream gill surface.
		vec2 site = (UV-.5)*8.4;
		vec2 cell = floor(site);
		vec2 offset = fract(cell*vec2(.739,.463)+cell.yx*vec2(.382,.583))-.5;
		float dab = length(fract(site)-.5-.53*offset);
		float radius = .123+.077*cos(cell.x*1.3+cell.y*3.);
		float spot = (1.-smoothstep(radius-.045,radius+.045,dab))
			*(1.-smoothstep(.38,.477,length(UV-.5)))*soft;
		c = mix(c*(1.+dust*.16), vec3(.99,.88,.62),.87*spot);
	} else if (kind < 4.5) {
		c *= .96 + dust*.81;
		c += vec3(.086,.098,.021)*smoothstep(.1,.34,dust);
	} else {
		float rings = sin((length(UV)+.014*dust)*33.);
		c *= .96 + soft*rings*.14;
	}
	if (!OUTPUT_IS_SRGB) { c=pow(max(c, vec3(0.)), vec3(2.2)); }
	ALBEDO = c;
	EMISSION = c*transmission;
	ROUGHNESS = mix(.91,.28,wet);
	SPECULAR = mix(.16,.42,wet);
}
"""

var v := PackedVector3Array()
var ns := PackedVector3Array()
var ink := PackedColorArray()
var grain := PackedVector2Array()
var tag := PackedVector2Array()
var ix := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var q := 1
var at: Callable
var meshes: Array[ArrayMesh] = []
var buckets := {}
var cells := {}
var holder: Node3D
var mat: ShaderMaterial
var contact := PackedByteArray()

static func build(root: Node3D, ground_at: Callable, quality: int) -> void:
	if not is_instance_valid(root) or not ground_at.is_valid() or root.has_node(FLOOR): return
	var garden = new()
	garden._plant(root, ground_at, clampi(quality,0,2))

func _plant(root: Node3D, ground_at: Callable, tier: int) -> void:
	at = ground_at
	q = tier
	holder = Node3D.new()
	holder.name = FLOOR
	root.add_child(holder)
	mat = ShaderMaterial.new()
	mat.resource_name = "Lumoria · wet hummocks and young fronds"
	mat.shader = Shader.new()
	mat.shader.code = PROGRAM
	mat.set_shader_parameter("fleck",load("res://portal_surfaces/textures/field_finish/stone_tone.png"))
	mat.set_shader_parameter("bark",load("res://portal_surfaces/textures/field_finish/wood_tone.png"))
	_fern()
	_seal()
	_blooms()
	_seal()
	_bells()
	_seal()
	_caps()
	_seal()
	_snag()
	_seal()
	_bank(false)
	_seal()
	_bank(true)
	_seal()
	_leaf_fall()
	_seal()
	_tuft(Vector3(0,-.045,0),1.,7+q,1.23,WARM)
	_seal()
	_sow()
	_flush()
	_root_shade(root)

func _seal() -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = ns
	a[Mesh.ARRAY_COLOR] = ink
	a[Mesh.ARRAY_TEX_UV] = grain
	a[Mesh.ARRAY_TEX_UV2] = tag
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.resource_name = NAMES[meshes.size()]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	meshes.append(mesh)
	v = PackedVector3Array()
	ns = PackedVector3Array()
	ink = PackedColorArray()
	grain = PackedVector2Array()
	tag = PackedVector2Array()
	ix = PackedInt32Array()

func _v(p: Vector3, n: Vector3, c: Color, uv: Vector2, kind := 0, wet := .25) -> int:
	var i := v.size()
	v.append(p)
	ns.append(n.normalized())
	c.a = 1.
	ink.append(c)
	grain.append(uv)
	tag.append(Vector2(kind,wet))
	return i

# Correct winding even for mirrored leaflets. Only run when building prototypes.
func _f(a: int, b: int, c: int) -> void:
	var flip := (v[c]-v[a]).cross(v[b]-v[a]).dot(ns[a]+ns[b]+ns[c]) < 0.
	ix.append(a)
	ix.append(c if flip else b)
	ix.append(b if flip else c)

func _quad(a: int, b: int, c: int, d: int) -> void:
	_f(a,b,c)
	_f(a,c,d)

static func _ray(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

# A keeled diamond with asymmetrical shoulders. Half the leaf catches the sky.
func _blade(p: Vector3, span: Vector3, face: Vector3, width: float, lift: float,
		low: Color, tip: Color, petal := false) -> void:
	var d := span.normalized()
	var across := face.cross(d).normalized()
	var n := d.cross(across)
	var i := _v(p,n-d*.36,low,Vector2.ZERO,1,.46)
	if petal:
		var outer := p+span*.79+n*lift
		var inner := p+span*.38+n*(lift*.83-.009)
		var wing := tip.lerp(low,.19)
		_v(inner-across*width*.79,n-across*.22,low.lerp(tip,.45),Vector2(-1.,.38),1,.38)
		_v(inner+across*width*.79,n+across*.22,low.lerp(tip,.37),Vector2(1.,.38),1,.38)
		_v(outer-across*width*.8,n-across*.33-d*.1,wing,Vector2(-1.,.79),1,.45)
		_v(outer+across*width*.91,n+across*.33-d*.1,wing,Vector2(1.,.79),1,.45)
		_v(p+span,n-d*.33,tip,Vector2(.0,1.),1,.56)
		_v(p+span*.56+n*.003,n-d*.17,tip,Vector2(.0,.56),1,.56)
		_f(i,i+1,i+6)
		_f(i,i+6,i+2)
		_f(i+1,i+3,i+6)
		_f(i+2,i+4,i+6)
		_f(i+3,i+5,i+6)
		_f(i+4,i+5,i+6)
		return
	var t := .37+.11*sin(p.x*24.+p.z*8.33)
	var shoulder := p+span*t+n*lift
	var hue := low.lerp(tip,t)
	_v(shoulder-across*width,n-across*.56,hue*.91,Vector2(-1.,t),1,.34)
	_v(shoulder+n*width*.29,n,hue.lightened(.11),Vector2(.0,t),1,.62)
	_v(shoulder+across*width*.94+span*.045,n+across*.56,hue,Vector2(1.,t),1,.34)
	_v(p+span,n+d*.43,tip,Vector2(0,1),1,.5)
	_f(i,i+1,i+2)
	_f(i,i+2,i+3)
	_f(i+1,i+2,i+4)
	_f(i+2,i+3,i+4)

func _tuft(p: Vector3, size: float, count: int, phase: float, tip: Color) -> void:
	for i in count:
		var a := phase+i*2.39996
		var d := _ray(a)
		var r := size*(.78+.22*sin(a*2.3))
		var tall := .24+.14*sin(i*1.52+phase)
		var span := (d*(.43-tall*.74)+Y*tall)*r
		_blade(p,span,Y-d*.4,r*(.038+.013*sin(a)),r*.09,BASE,tip.lerp(SAGE,.5+.42*cos(a)))

# Tapered transported sections: stem, forked branch, or root with bark flutes.
func _stalk(path: Array, widths: Array, low: Color, high: Color, sides := 3,
		woody := false, broken := false) -> void:
	var axis := X
	var n := Y
	var u := Z
	var first := v.size()
	var kind := 2 if woody else 0
	for j in path.size():
		var p: Vector3 = path[j]
		var along: Vector3 = path[mini(j+1,path.size()-1)] - path[maxi(j-1,0)]
		n = along.normalized()
		if j == 0 and absf(n.x)>.84: axis = Z
		axis = (axis-n*n.dot(axis)).normalized()
		u = n.cross(axis)
		var t := float(j)/(path.size()-1)
		for k in sides:
			var a := TAU*k/sides+.06*j
			var normal := axis*cos(a)+u*sin(a)
			var col := low.lerp(high,t)
			var relief := (1.14 if k%2 else .8) if woody else 1.
			var cut := n*(.021*sin(a*3.1)) if broken and j==path.size()-1 else Vector3.ZERO
			_v(p+normal*float(widths[j])*(.84+.16*relief)+cut,normal,
				col*relief,Vector2(float(k)/sides,t),kind,.34)
		if j:
			var off := first+(j-1)*sides
			for k in sides:
				var m := (k+1)%sides
				_quad(off+k,off+m,off+m+sides,off+k+sides)
	if not broken: return
	var centre: Vector3 = path.back()
	var cap := _v(centre,n,Color("d4a467"),Vector2.ZERO,5,.22)
	for k in sides:
		var a := TAU*k/sides
		_v(v[cap-sides+k],n,Color("91603a"),Vector2(cos(a),sin(a)),5,.23)
	for k in sides: _f(cap,cap+1+k,cap+1+(k+1)%sides)

# Smooth upper pad, irregularly sunk hem. Also used for small buds.
func _pad(p: Vector3, r: Vector3, c: Color, sides: int, kind := 0, wet := .2) -> void:
	var apex := _v(p+Y*r.y,Y,c,Vector2(.54,.42),kind,wet)
	for k in sides:
		var a := TAU*k/sides
		var d := _ray(a)
		var w := .92+.13*sin(3.*a+5.23*p.z)
		var edge := d*r*w
		var uv := Vector2(d.x,d.z)*.58+Vector2(.54,.42)
		_v(p+edge-Y*(r.y*.52+.008),d-Y*.15,c*.41,uv*1.3,kind,wet*.46)
		_v(p+edge*.81+Y*r.y*(.62+.13*cos(3.*a+p.x)),d+Y*.88,c*(.78+.16*cos(a*3.)),
			uv,kind,wet)
	for k in sides:
		var a := apex+1+k*2
		var b := apex+1+((k+1)%sides)*2
		_quad(a,b,b+1,a+1)
		_f(apex,a+1,b+1)

func _fern() -> void:
	var count := 5+q
	var pairs := 4 if not q else 6
	for j in count:
		var a := j*2.39996
		var d := _ray(a)
		var side := Y.cross(d)
		var low := BASE.lerp(Color("256e4f"),.38+.27*sin(a))
		var high := Color("b1d959").lerp(Color("4cac71"),.42+.37*cos(a))
		var l := .72+.18*sin(a*1.23)
		var rise := .42+.21*cos(a*2.15)
		var prev := -1
		for i in pairs+2:
			var t := float(i)/(pairs+1)
			var pt := d*(l*pow(t,1.3))+Y*(-.039+rise*t+.218*sin(t*PI))+side*.075*sin(t*PI)
			var tangent := (d*l+Y*(rise+.57*cos(t*PI))).normalized()
			var n := tangent.cross(side)
			var hue := low.lerp(high,t)
			var width := .014-.01*t
			var stem := _v(pt-side*width,n,hue.lightened(.24),Vector2(0,t))
			_v(pt+side*width,n,hue.lightened(.16),Vector2(1,t))
			if prev>=0: _quad(prev,prev+1,stem+1,stem)
			prev = stem
			if i==0: continue
			if i>pairs:
				_blade(pt,tangent*.145-Y*.04,n,.04,.019,hue,high.lightened(.15))
				continue
			for sign_dir in [-1.,1.]:
				var leaf := (.117+.128*sin(t*PI))*(1.09-.63*t)
				var span: Vector3 = side*sign_dir*leaf+tangent*(.092+.021*sign_dir)+n*.039
				_blade(pt,span,n,.069*(1.18-.57*t),.026,hue*.83,hue.lightened(.15))
	# A young fiddlehead emerges between mature fronds.
	if q:
		var curl := [Vector3(0,-.04,0),Vector3(-.06,.34,-.03),Vector3(-.03,.59,.0)]
		var sizes := [.017,.014,.013]
		for k in 8:
			var a := 2.49-.74*k
			curl.append(Vector3(.047,.59,.0)+Vector3(cos(a),sin(a),0)*(.082-.008*k))
			sizes.append(.014-.0005*k)
		_stalk(curl,sizes,BASE,Color("d4d376"),4)

func _blooms() -> void:
	_tuft(-Y*.03,1.12,6,2.,SAGE)
	for j in 2+mini(q,1):
		var d := _ray(1.4+j*2.42)
		var h := float([.64,.43,.54][j])
		var p := Y*h+d*(.16+.066*j)
		var elbow := d*.067+Y*h*.51
		_stalk([-Y*.045,elbow,p],[.014,.011,.007],BASE,WARM)
		_blade(elbow,d*.173+Y*.113,Y-d*.3,.058,.045,BASE,SAGE)
		var normal := (Y+d*(.35+.3*j)).normalized()
		var u := Y.cross(d)
		var t := normal.cross(u)
		var tone := Color("fffadb") if j!=1 else Color("ffbf4a")
		for k in 6:
			var a := TAU*k/6.+.87*j
			var dir := u*cos(a)+t*sin(a)
			var span := dir*(.127+.015*sin(k*2.76))+normal*(.038+.024*cos(k*2.6))
			_blade(p,span,normal,.06,-.006,Color("ecb04c"),tone,true)
		_pad(p+normal*.018,Vector3(.044,.029,.044),Color("f7ad28"),6)
		if q>1:
			for k in 3:
				_pad(p+normal*.053+_ray(k*2.094)*.023,Vector3(.009,.015,.009),CREAM,4)

func _bells() -> void:
	_tuft(-Y*.04,.93,6,.37,Color("5eb391"))
	for j in 3:
		var a := j*2.39996
		var d := _ray(a)
		var h := .5+.113*sin(a*2.38)
		var tip := d*.196+Y*h
		_stalk([-Y*.032,d*.068+Y*h*.72,tip-d*.062+Y*.055,tip],
			[.012,.011,.01,.007],BASE,Color("8abf7b"))
		var top := _v(tip,Y,Color("267f79"),Vector2(.5,.2),0,.68)
		var sides := 7+q
		for k in sides:
			var theta := k*TAU/sides
			var radial := _ray(theta)
			var uv := Vector2(float(k)/sides,.54)
			_v(tip+radial*.06-Y*.066,radial+Y*.33,WATER,uv,0,.7)
			_v(tip+radial*.045-Y*.125,radial-Y*.12,Color("a9e3ce"),uv+Vector2(0,.27),0,.71)
			var lip := tip+radial*.079-Y*(.137+.014*cos(theta*4.))
			_v(lip,radial+Y*.37,Color("e0f3cb"),uv+Vector2(0,.46),0,.81)
		for k in sides:
			var i := top+1+k*3
			var b := top+1+((k+1)%sides)*3
			_f(top,i,b)
			_quad(i,b,b+1,i+1)
			_quad(i+1,b+1,b+2,i+2)
		_stalk([tip-Y*.038,tip-Y*.17],[.009,.013],WATER,CREAM)

func _caps() -> void:
	# Saffron buttons have a rolled pale edge, a darker gill layer and a
	# bent stem. The tiny neighbours grow from the same piece of wood.
	for j in 3:
		var d := _ray(.96+j*2.39996)
		var foot := d*float([.047,.25,.238][j])-Y*.045
		var s := float([1.,.58,.73][j])
		var centre := foot+d*.055+Y*(.045+.292*s)
		_stalk([foot,foot+Y*.129,centre],[.041*s,.031*s,.026*s],Color("75593d"),CREAM,4)
		var cap := _v(centre+Y*.126*s,Y,Color("efae53"),Vector2(.5,.5),3,.58)
		var sides := 6 if q==0 else 10
		for k in sides:
			var a := k*TAU/sides
			var ray := _ray(a)
			var norm := ray+Y*.45
			var uv := Vector2(ray.x,ray.z)*.5+Vector2(.5,.5)
			var lip := centre+(ray*.175+Y*(.01+.017*sin(a*2.+j)))*s
			_v(centre+(ray*.134+Y*.079)*s,norm,Color("bb4722"),uv*.76+Vector2(.12,.12),3,.6)
			_v(lip,ray,Color("cf7131"),uv,3,.68)
			_v(lip-Y*.019*s,ray-Y*.38,Color("ffe2a9"),uv*1.14-Vector2(.07,.07),3,.24)
		var underside := _v(centre-Y*.045*s,-Y,Color("86624c"),Vector2(.5,.5),0,.2)
		for k in sides:
			var i := cap+1+k*3
			var b := cap+1+((k+1)%sides)*3
			_f(cap,i,b)
			_quad(i,b,b+1,i+1)
			_quad(i+1,b+1,b+2,i+2)
			_f(i+2,b+2,underside)

	_tuft(Vector3(.047,-.044,.177),.67,5,1.31,Color("97b443"))

func _snag() -> void:
	var joint := Vector3(-.09,.097,-.038)
	_stalk([Vector3(-.74,-.087,.076),Vector3(-.46,.066,.042),joint,
		Vector3(.37,.105,.07),Vector3(.68,.079,.03)],
		[.044,.086,.117,.146,.119],SHADE,Color("8e5e3b"),7,true,true)
	_stalk([joint,Vector3(.01,.13,-.27),Vector3(.23,.18,-.43)],
		[.062,.034,.027],WOOD,Color("9b7146"),5,true,true)
	_stalk([Vector3(.02,.13,-.27),Vector3(-.13,.205,-.39)],[.026,.007],SHADE,WOOD,4,true)
	_pad(Vector3(-.168,.161,-.024),Vector3(.197,.084,.093),Color("83983a"),7,4)
	_pad(Vector3(.34,.199,.072),Vector3(.193,.065,.092),Color("7c994a"),6,4)
	_tuft(Vector3(-.18,.208,-.02),.41,4,0.,SAGE)

func _bank(wet: bool) -> void:
	if wet:
		for j in 5:
			var a := 1.24+j*2.4
			var p := _ray(a)*(.09+.079*j)
			var r := .237-.036*j
			_pad(p-Y*.022,Vector3(r,r*.74,r*.84),Color("637e76").lerp(Color("a8a27a"),j*.16),6,0,.92)
		_tuft(Vector3(-.13,-.021,.09),1.04,5,.56,Color("88b875"))
		return
	_pad(Vector3(-.06,-.061,.0),Vector3(.447,.24,.31),Color("759542"),8,4)
	_pad(Vector3(.27,-.036,.1),Vector3(.238,.151,.236),Color("90a244"),7,4)
	_stalk([Vector3(-.56,-.075,.068),Vector3(-.32,.059,.183),Vector3(-.09,.113,.226),
		Vector3(.21,.029,.24),Vector3(.49,-.062,.18)],[.02,.049,.048,.045,.02],SHADE,WOOD,5,true)
	_tuft(Vector3(-.07,.116,-.037),.77,5,.86,SAGE)
	_tuft(Vector3(.247,.081,.099),.44,4,.3,WARM)

func _leaf_fall() -> void:
	for j in 6+q:
		var a := .734+j*2.39996
		var d := _ray(a)
		var p := d*(.033+.042*j)
		var c: Color = [Color("c29140"),Color("976636"),Color("749046"),Color("dab762")][j%4]
		var span := _ray(a+.85*sin(a*4.5)+1.4)*(.16+.075*cos(a*1.8))
		_blade(p+Y*.007,span+Y*(.011+.014*sin(j)),Y,.046,.023,Color("5a402a"),c)
	_stalk([Vector3(-.211,.018,.077),Vector3(-.015,.043,-.021),Vector3(.16,.024,-.045)],
		[.014,.011,.004],WOOD,Color("9a7341"))

const REACH := [1.01,.46,.31,.36,.78,.58,.52,.56,.35]

func _clear(p: Vector2, kind: int, r: float) -> bool:
	if absf(p.x)+r>23.7 or p.y-r < -30.6 or p.y+r>12.76: return false
	if absf(p.y+7.12)<.5+r or p.distance_squared_to(Vector2(0,11.55))<pow(2.42+r,2.): return false
	for safe: Vector2 in SAFE:
		if p.distance_squared_to(safe)<(.82+r)*(.82+r): return false
	# Keep all planted material and wood off the water and off the new
	# greenhouse foundation. Damp debris feathers in from the bank instead.
	if absf(p.x+19.) < 2.44+r and absf(p.y+1.53) < 1.77+r: return false
	if absf(p.x+7.6) < 1.78+r and absf(p.y+10.93) < 1.5+r: return false
	if absf(p.x+9.5) < 2.74+r and absf(p.y+24.3) < 2.22+r: return false
	if absf(p.x-9.7) < 2.28+r and absf(p.y+23.2) < 1.44+r: return false
	if p.distance_squared_to(Vector2(18.5,-1.8)) < (1.69+r)*(1.69+r): return false
	if p.distance_squared_to(Vector2(7.8,1.)) < (1.66+r)*(1.66+r): return false
	# Only fallen leaves are allowed to creep onto the very edge of a path.
	var margin := r*.83 if kind!=DRIFT else -.23
	for k in PATHS.size():
		var path: Array = PATHS[k]
		var w := float(HALF[k])+margin
		for i in range(1,path.size()):
			var c := Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
			if p.distance_squared_to(c)<w*w: return false
	return true

func _put(kind: int, p: Vector2, size: float, yaw: float, hue: Color) -> void:
	var r := size*float(REACH[kind])
	if not _clear(p,kind,r): return
	# Prevent coincident stamps even where two families meet at a bend.
	var cell := Vector3i(roundi(p.x*3.1),roundi(p.y*3.1),kind)
	if cells.has(cell): return
	cells[cell] = true
	var pos: Vector3 = at.call(p.x,p.y)
	# Tilt on the local tangent, especially for leaf litter and broken limbs.
	var span := .23 if kind!=SNAG else .45
	var east: Vector3 = at.call(p.x+span,p.y)
	var west: Vector3 = at.call(p.x-span,p.y)
	var south: Vector3 = at.call(p.x,p.y+span)
	var north: Vector3 = at.call(p.x,p.y-span)
	var up := (south-north).cross(east-west).normalized()
	var along := _ray(yaw)
	var right := along.cross(up).normalized()
	var frame := Basis(up.cross(right),up,right)
	var shape := Vector3(1.,.945+.127*sin(p.x*3.6),.966+.106*sin(p.y*4.2))
	if kind==DRIFT: pos.y += .005
	var t := Transform3D(frame.scaled_local(shape*size),pos)
	# Large families are spatially split. Single-spot and less frequent
	# species keep only two batches, one per side of the old lock.
	var district := 0 if p.y> -7.12 else 1
	if kind in [FERN,MOSS,SHOOT,DRIFT]: district += 2 if p.x>0. else 0
	var key := Vector2i(kind,district)
	if not buckets.has(key): buckets[key] = []
	buckets[key].append([t,hue])

func _r(a: float,b: float) -> float:
	return rng.randf_range(a,b)

func _piece(kind: int, spot: Vector2, scale: float, yaw: float) -> void:
	var tint := Color("fbffe7").lerp(Color("bde6da"),_r(.0,.79))
	if kind in [BLOOM,BELL,CAPS]: tint = Color("ffdfa2").lerp(Color.WHITE,_r(.32,1.))
	if kind in [DRIFT,SNAG]: tint = Color("c29a6d").lerp(Color.WHITE,_r(.23,.99))
	if kind==SHINGLE: tint = Color("86bdbc").lerp(Color("d3dcdb"),_r(.1,1.))
	_put(kind,spot,scale,yaw,tint)

func _family(centre: Vector2, species: int, size: float, a: float, seed_value: int) -> void:
	rng.seed = 419835+seed_value*709
	var along := Vector2(cos(a),sin(a))
	var out := Vector2(-along.y,along.x)
	_piece(species,centre,size,a+_r(-.31,.31))
	# Layer small plants off-centre, in a lee on one side, then taper them
	# down. Distinct vegetation responds to moisture, wood and sunlight.
	var secondary := MOSS
	match species:
		SHINGLE: secondary = BELL
		BELL: secondary = SHINGLE
		SNAG: secondary = CAPS
		BLOOM: secondary = BLOOM
		CAPS: secondary = FERN
		MOSS: secondary = FERN
	_piece(secondary,centre+along*size*_r(.39,.73)+out*(_r(.61,.76) if species==SNAG else _r(.24,.43)),
		size*_r(.64,.95),a+_r(.5,3.8))
	var damp := species==BELL or species==SHINGLE
	if q or seed_value%3==0:
		var under := SHINGLE if damp else (MOSS if species not in [FERN,MOSS] else DRIFT)
		_piece(under,centre-along*_r(.37,.84)+out*_r(-.21,.17),size*_r(.58,.93),a+.7)
	if q and species in [SNAG,BLOOM,BELL,FERN]:
		_piece(FERN if damp or species==SNAG else species,centre+out*_r(.82,1.37),
			size*_r(.79,1.12),a+_r(1.43,3.4))
	for j in 2+q:
		var s := centre+along*_r(-1.07,1.23)+out*_r(-.47,.73)
		_piece(SHOOT,s,size*_r(.61,1.18),a+_r(0.,TAU))
	if not damp:
		_piece(DRIFT,centre-out*_r(.53,1.07),_r(.69,1.15),a+_r(-.47,.48))

func _sow() -> void:
	# Entrance tableau / wet western slope / east sun / shaded northern rim.
	# Each row sets the main silhouette, spread and grain of a planting bed.
	var beds := [
		[-3.72,9.84,FERN,1.25,1.13],[2.43,9.71,BLOOM,1.17,-1.57],
		[3.54,10.81,SNAG,1.27,.13],[-4.92,10.88,CAPS,1.18,2.4],
		[2.62,6.45,FERN,1.0,-.8],[-4.84,6.52,SNAG,1.31,2.9],
		[4.93,6.57,BLOOM,1.15,.84],[6.36,9.96,FERN,1.52,1.6],
		[-2.89,1.02,FERN,1.18,1.63],[1.44,2.34,BLOOM,1.15,-1.36],
		[2.17,.04,CAPS,1.27,.32],[-3.4,-1.34,MOSS,1.14,2.05],
		[1.93,-2.36,FERN,1.04,-.48],[-3.38,-4.75,CAPS,1.21,2.58],
		[3.68,-5.51,FERN,1.37,.11],[-5.37,1.31,SNAG,1.17,-2.42],
		[-7.92,.98,SHINGLE,1.32,-1.47],[-9.12,-1.1,BELL,1.32,-1.42],
		[-8.9,-3.96,FERN,1.33,-2.31],[-10.74,4.72,FERN,1.51,.49],
		[-12.68,6.61,SNAG,1.27,1.27],[-14.28,3.1,BELL,1.25,1.09],
		[-16.22,2.75,SHINGLE,1.54,.21],[-16.01,-1.78,BELL,1.43,-1.32],
		[-16.8,-4.14,SHINGLE,1.32,-3.1],[-19.47,-4.45,FERN,1.29,-3.1],
		[-22.39,-1.04,SHINGLE,1.37,1.36],[-21.08,1.88,BELL,1.46,.74],
		[-19.78,1.88,SHINGLE,1.23,.09],[-17.63,5.51,FERN,1.52,1.8],
		[5.42,.09,SNAG,1.11,1.91],[7.95,-1.79,FERN,1.37,-2.5],
		[10.34,.73,CAPS,1.26,-.77],[8.46,2.96,BLOOM,1.06,.08],
		[10.08,6.86,BLOOM,1.36,.41],[13.31,4.89,SNAG,1.19,.43],
		[12.41,.4,FERN,1.23,.54],[14.58,-2.57,BLOOM,1.36,-.9],
		[15.72,3.48,BLOOM,1.32,1.23],[18.37,5.38,BLOOM,1.43,-.29],
		[20.61,2.94,BLOOM,1.09,-1.35],[21.69,-1.49,FERN,1.38,1.76],
		[20.73,-3.94,BLOOM,1.46,1.91],[17.01,-4.22,BLOOM,1.25,-2.23],
		[-3.94,-8.84,MOSS,1.28,-2.41],[2.34,-8.94,BLOOM,1.26,-.7],
		[-3.42,-11.88,SNAG,1.25,-1.17],[-7.54,-8.49,BELL,1.08,-.13],
		[-10.73,-9.6,SHINGLE,1.29,1.7],[-10.49,-12.43,BELL,1.17,-2.21],
		[-6.66,-13.75,SHINGLE,1.41,.1],[-4.67,-12.76,BELL,1.36,.63],
		[2.33,-12.23,FERN,1.37,.93],[5.41,-13.84,CAPS,1.26,-1.06],
		[8.91,-14.87,SNAG,1.44,.63],[-3.65,-14.69,FERN,1.14,-1.74],
		[-5.88,-16.53,CAPS,1.44,2.07],[-8.86,-18.85,FERN,1.37,2.05],
		[-2.41,-19.94,BLOOM,1.34,-.16],[-6.16,-21.89,MOSS,1.35,-1.1],
		[-5.63,-25.1,FERN,1.26,-1.31],[-8.9,-27.92,CAPS,1.25,.32],
		[-13.65,-24.29,SNAG,1.31,-.85],[-12.36,-21.21,BLOOM,1.21,2.3],
		[4.74,-15.99,MOSS,1.36,.29],[8.95,-17.29,FERN,1.35,1.23],
		[2.39,-19.25,FERN,1.11,-.72],[2.74,-22.3,SNAG,1.16,-1.2],
		[.07,-23.9,CAPS,1.39,2.5],[5.69,-25.49,FERN,1.43,-.46],
		[9.34,-26.46,FERN,1.49,-.71],[12.89,-25.04,MOSS,1.42,1.11],
		[13.12,-22.03,FERN,1.51,-.08],[11.68,-19.97,BLOOM,1.24,1.29]]
	for i in beds.size():
		var bed: Array = beds[i]
		_family(Vector2(bed[0],bed[1]),bed[2],bed[3],bed[4],i)
	# Leaf drifts and lower sprigs collect in irregular pockets at the verge.
	# The centre remains free, including both sides of the puzzle.
	for k in PATHS.size():
		var path: Array = PATHS[k]
		for i in range(1,path.size()):
			rng.seed = 42594+131*k+i*3
			var start: Vector2 = path[i-1]
			var end: Vector2 = path[i]
			var d := (end-start).normalized()
			var n := Vector2(-d.y,d.x)*(1. if rng.randf()>.5 else -1.)
			var w := float(HALF[k])
			var centre := start.lerp(end,_r(.19,.81))+n*(w+.15)
			var yaw := d.angle()
			_piece(DRIFT,centre,_r(.76,1.25),yaw)
			if not q and i%2: continue
			_piece(SHOOT,centre+n*.32+d*.24,_r(.72,1.08),yaw+.21)
			_piece(MOSS,centre+n*.47-d*.42,_r(.56,.87),yaw)
			if q: _piece(DRIFT,centre+d*_r(.41,.89),_r(.57,.93),yaw+1.73)

func _flush() -> void:
	var tris := 0
	var count := 0
	for key: Vector2i in buckets:
		var rows: Array = buckets[key]
		var mesh := meshes[key.x]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.use_colors = true
		mm.instance_count = rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_color(i,rows[i][1])
		var run := MultiMeshInstance3D.new()
		run.name = "%s_%d" % [NAMES[key.x], key.y]
		run.multimesh = mm
		run.material_override = mat
		run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		run.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		# Godot measures range from the centre of a batch. Include its radius
		# so that no near-camera leaves disappear at a cell boundary.
		var bounds := mm.get_aabb()
		var extra := 0.5*bounds.size.length()
		var reach := 8. if key.x in [DRIFT,SHOOT,SHINGLE] else 14.
		run.visibility_range_end = extra+reach+[0.,4.,11.][q]
		run.visibility_range_end_margin = 1.5
		holder.add_child(run)
		count += rows.size()
		tris += rows.size()*(mesh.surface_get_array_index_len(0)/3)
	holder.set_meta("triangles",tris)
	holder.set_meta("stamps",count)

# Small, local ambient occlusion baked once into an R8 texture. No projected
# quads, per-frame updates, alpha pass, collisions, lights or shadow casters.
# Coordinates use the same local datum as LumoriaWatershed (48 × 46 m).
const PPM := 8
const W := 48*PPM
const H := 46*PPM
const SHADOW := [.9,.45,.39,.45,.35,.55,.49,.43,.32]
const DARKEN := [86.,79.,82.,108.,121.,99.,109.,32.,66.]

func _shade(p: Vector3, r: float, weight: float) -> void:
	var cx := (p.x+24.)*PPM-.5
	var cz := (p.z+31.)*PPM-.5
	var a := r*PPM
	var inv := 1./(a*a)
	for z in range(maxi(0,ceili(cz-a)),mini(H,1+floori(cz+a))):
		var cap := 1.-(z-cz)*(z-cz)*inv
		var offset := z*W
		for x in range(maxi(0,ceili(cx-a)),mini(W,1+floori(cx+a))):
			var t := cap-(x-cx)*(x-cx)*inv
			if t>0.:
				var k := offset+x
				contact[k] = mini(contact[k],255-roundi(weight*t*t))

func _root_shade(root: Node3D) -> void:
	var soil := root.get_node_or_null("LumoriaWatershed") as MeshInstance3D
	if not soil: soil = root.get_node_or_null("../LumoriaWatershed") as MeshInstance3D
	if not soil: return
	var paint := soil.material_override as ShaderMaterial
	if not paint or not paint.shader or not paint.shader.code.contains("sampler2D root_contact"): return
	contact.resize(W*H)
	contact.fill(255)
	for key: Vector2i in buckets:
		var shade := float(DARKEN[key.x])
		for row: Array in buckets[key]:
			var tr: Transform3D = row[0]
			var r := tr.basis.x.length()*float(SHADOW[key.x])
			_shade(tr.origin,r,shade)
			if key.x==SNAG:
				for x in [-.42,-.22,.21,.42,.56]: _shade(tr*(X*x),r,shade*.91)
	var trees := root.get_node_or_null("LumoriaWindwood/Trunks")
	if trees:
		for node in trees.get_children():
			if node is CollisionShape3D and node.shape is CylinderShape3D:
				var rad: float = node.shape.radius
				_shade(node.position,rad*(2.45 if rad>1. else 2.15),117.)
	var img := Image.create_from_data(W,H,false,Image.FORMAT_R8,contact)
	img.generate_mipmaps()
	paint.set_shader_parameter("root_contact",ImageTexture.create_from_image(img))
