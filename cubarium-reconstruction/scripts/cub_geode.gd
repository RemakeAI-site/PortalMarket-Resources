extends RefCounted

## West cut. The mouth, undercut, exposed growth layers and outer hull are
## separate sections of the same rock. Coordinates below are relative to the
## bed of the heart; X faces the rails and -Z is the concealed side chamber.
const HEART := "res://scripts/cub_crystals.gd"
const GRAIN := "res://portal_surfaces/textures/field_finish/stone_tone.png"
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const MOUTH := [
	Vector3(-.29,-.46,3.54), Vector3(-.18,.54,3.22),
	Vector3(.11,1.05,3.41), Vector3(.28,1.76,3.21),
	Vector3(.64,2.52,3.46), Vector3(.41,2.94,3.27),
	Vector3(.47,3.64,3.61), Vector3(1.09,4.27,3.17),
	Vector3(.93,4.78,2.59), Vector3(1.37,5.55,2.43),
	Vector3(1.32,5.92,1.64), Vector3(1.85,6.35,.93),
	Vector3(2.07,6.49,.18), Vector3(2.1,6.28,-.43),
	Vector3(2.48,6.57,-1.00), Vector3(2.34,6.28,-1.54),
	Vector3(2.48,5.82,-2.16), Vector3(2.23,5.08,-2.58),
	Vector3(2.56,4.33,-2.45), Vector3(2.14,3.91,-2.82),
	Vector3(2.44,3.24,-2.75), Vector3(2.41,2.69,-2.21),
	Vector3(2.14,2.16,-2.27), Vector3(2.2,1.76,-2.06),
	Vector3(2.48,1.20,-2.19), Vector3(2.25,.78,-1.95),
	Vector3(2.26,-.46,-1.84)
]
const STONE := [Color("363143"),Color("45374c"),Color("52445b"),Color("49435c"),Color("66576a"),Color("463544")]
const ROOT := [Color("573298"),Color("4b36a4"),Color("9564c3"),Color("4f3c82"),Color("a5573c"),Color("347496")]
const TIP := [Color("efbbff"),Color("aecbff"),Color("ffdae9"),Color("dbbdff"),Color("ffdc86"),Color("a8f4ff")]

# One opaque surface; UV.x = finish, UV.y = trapped light. The grain is the
# already-mounted 128 px field swatch. No screen grab or transparent quartz.
const SURFACE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D flecks: repeat_enable, filter_linear_mipmap;
uniform bool textured = false;
varying vec3 site;
varying vec3 paint;
varying vec3 scatter;
void vertex(){
	site=VERTEX;
	paint=COLOR.rgb;
	vec3 d=(site-vec3(0.,2.15,0.))*vec3(.62,.27,.54);
	vec3 g=site-vec3(-1.72,1.42,-3.05);
	float a=max(0.,dot(NORMAL, normalize(-d+vec3(.001))));
	float b=max(0.,dot(NORMAL, normalize(-g+vec3(.001))));
	scatter=vec3(.134,.073,.249)*(.59+a)/(1.+dot(d,d)*.49);
	scatter+=vec3(.30,.118,.043)*(.40+b)/(1.+dot(g,g)*2.1);
}
void fragment(){
	vec3 p=site;
	vec3 c=paint;
	float glow=UV.y;
	float shine=max(0.,1.-max(0.,dot(VIEW,NORMAL)));
	vec3 e=scatter;
	float gloss=.23;
	if(UV.x<1.5) {
		vec2 k=vec2(p.x*.65-p.z*.74+.15*p.y,p.y+p.x*.15+p.z*.41);
		float grain=0.;
		float chips=0.;
		if(textured){
			grain=(texture(flecks,k*vec2(.31,.44)).r-.87)*5.5;
			chips=(texture(flecks,k.yx*vec2(.81,1.57)+p.xz*.19).g-.87)*4.6;
		}
		float cut=k.y+.068*sin(k.x*3.65+p.x)+.051*grain+.022*chips;
		float wide=abs(fract(cut*.98+sin(k.x*1.1)*.025)-.5);
		float aa=min(.29,fwidth(cut));
		float seam=(1.-smoothstep(.004,.012+aa,wide))*(1.-smoothstep(.014,.095,aa));
		float edge=smoothstep(.15,.55,grain+chips*.36);
		float ledge=.93+.085*sin(19.*cut+grain*.92);
		c*=clamp(ledge+.46*grain+.45*chips-.18*seam,.40,1.67);
		c+=vec3(.097,.071,.083)*edge;
		if (UV.x>.5) {
			float s=UV2.x+grain*.009+chips*.004+.017*sin(4.5*UV2.y);
			float falloff=1.-smoothstep(.007,.062,fwidth(s));
			float line=sin(s*120.+2.45*sin(s*45.));
			c*=1.+falloff*(.135*line+.09*sin(s*204.));
			glow+=falloff*.069*max(0.,line);
			gloss=.53;
		} else {
			vec3 iron=vec3(.20,.091,.029);
			c+=iron*seam*(.5+.47*sin(k.x*4.12+grain));
			if(UV.x<-.5){
				// Mineral bands shear at a fault rather than repeating like a tile.
				float a=p.y+.40*p.x-.32*p.z;
				a+=.54*abs(fract(p.z*.64+p.x*.18)-.5)
					+.18*abs(fract(k.x*1.76)-.5)+.086*grain+.043*chips;
				float delta=abs(a-2.44);
				float strand=abs(a-2.27+.63*abs(fract(k.x*.83)-.5));
				delta=min(delta,strand*2.15+.019);
				float f=1.-smoothstep(.005,.046+aa,delta);
				float glaze=1.-smoothstep(.02,.23,delta);
				float strength=smoothstep(.22,.91,.65+.28*sin(p.z*3.2+p.x)+.56*grain);
				vec3 quartz=mix(vec3(.35,.47,.86),vec3(.86,.43,.19),1.-smoothstep(-2.8,-1.7,p.z));
				c=mix(c,quartz,(f*.70+glaze*.23)*strength);
				e+=quartz*(f*.29+glaze*.09)*strength;
				gloss+=.26*f;
			}
		}
	} else {
		gloss=.86;
		e+=c*shine*shine*.38;
	}
	e+=c*glow;
	if(!OUTPUT_IS_SRGB){c=pow(max(c,vec3(0.)),vec3(2.2));e=pow(max(e,vec3(0.)),vec3(2.2));}
	ALBEDO=c;
	EMISSION=e;
	ROUGHNESS=.98-gloss*.85;
	SPECULAR=.16+.55*gloss;
}
"""
const SHAFT := """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
void fragment(){
	float face = abs(dot(NORMAL,VIEW));
	float s=1.-smoothstep(.05,.5,abs(UV.x-.5));
	float fall=smoothstep(.0,.13,UV.y)*(1.-smoothstep(.50,1.,UV.y));
	float streak=.82+.17*sin(UV.x*31.+.44*sin(TIME*.42));
	ALBEDO=vec3(.55,.74,1.);
	ALPHA=.092*face*s*fall*streak;
}
"""
var points := PackedVector3Array()
var ns := PackedVector3Array()
var colors := PackedColorArray()
var data := PackedVector2Array()
var growth := PackedVector2Array()
var ix := PackedInt32Array()
var q := 0
var shine := Vector2.ZERO
var oculus := Vector3.ZERO

static func build(root:Node3D, at:Callable, quality:int) -> void:
	if root.has_node("CrystalGeode"): return
	var geode := Node3D.new()
	geode.name = "CrystalGeode"
	root.add_child(geode)
	var bed:Vector3 = at.call(-20.1, .5)
	var stone = new()
	stone.q = clampi(quality,0,2)
	stone._make(geode,bed)
	load(HEART).heart(geode,bed+Y*.08,stone.q)

func _make(parent:Node3D, bed:Vector3) -> void:
	_vault()
	_foot()
	_pocket()
	_scree()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = ns
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_TEX_UV] = data
	a[Mesh.ARRAY_TEX_UV2] = growth
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mi := MeshInstance3D.new()
	mi.name = "CutAgate"
	mi.position = bed
	mi.mesh = mesh
	var sh := Shader.new()
	sh.code = SURFACE
	var finish := ShaderMaterial.new()
	finish.shader = sh
	finish.resource_name = "Cubarium / agate, micaceous shale and quartz"
	if ResourceLoader.exists(GRAIN):
		finish.set_shader_parameter(&"flecks",load(GRAIN))
		finish.set_shader_parameter(&"textured",true)
	mi.material_override = finish
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_collision(parent,bed)
	if q>0: _shafts(parent,bed)
	parent.set_meta("geode_faces",ix.size()/3)

func _v(p:Vector3,n:Vector3,c:Color,uv:Vector2) -> void:
	points.append(p)
	ns.append(n)
	colors.append(c)
	data.append(shine)
	growth.append(uv)

# Winding is decided from the illuminated side. A single cut can fold inward
# past vertical, both at the lip and where the opening pierces the ceiling.
func _tri(a:Vector3,b:Vector3,c:Vector3,side:Vector3,tone:Color) -> void:
	var n:Vector3 = (c-a).cross(b-a).normalized()
	var flip := n.dot(side)<0.
	if flip: n = -n
	var i := points.size()
	_v(a,n,tone,Vector2.ZERO)
	_v(c if flip else b,n,tone,Vector2.ZERO)
	_v(b if flip else c,n,tone,Vector2.ZERO)
	ix.append(i); ix.append(i+1); ix.append(i+2)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,side:Vector3,tone:Color,uv:=Vector3.ZERO) -> void:
	var n:Vector3 = (c-a).cross(b-a).normalized()
	var flip := n.dot(side)<0.
	if flip: n=-n
	var i:=points.size()
	_v(a,n,tone,Vector2(uv.x,uv.z))
	_v(b,n,tone,Vector2(uv.x,uv.z+1.))
	_v(c,n,tone,Vector2(uv.y,uv.z+1.))
	_v(d,n,tone,Vector2(uv.y,uv.z))
	ix.append(i); ix.append(i+2 if flip else i+1); ix.append(i+1 if flip else i+2)
	ix.append(i); ix.append(i+3 if flip else i+2); ix.append(i+2 if flip else i+3)

func _coarse(a:Vector3,b:Vector3,c:Vector3,d:Vector3,side:Vector3,tone:Color) -> void:
	_tri(a,b,c,side,tone)
	_tri(a,c,d,side,tone.darkened(.05))

func _axis(p:Vector3) -> Vector3:
	return Vector3(0,maxf(0.,p.y-2.67),p.z).normalized()

func _rim(i:int,p:Vector3) -> PackedVector3Array:
	var axis := _axis(p)
	var m := 1.05+.19*cos(i*1.65)+.17*sin(i*2.813)
	var cut := X*(.33+.14*cos(i*.92))
	var blade := PackedVector3Array([p])
	for move:Vector2 in [Vector2(.065,.31),Vector2(.17,.61),Vector2(.25,.68),Vector2(.49,.86),Vector2(.55,.93),Vector2(.79,.76),Vector2(1.16,.33),Vector2(1.53,-.57)]:
		var dx := .036*sin(2.91*i+move.x*11.)+.049*move.x*cos(i*2.32)
		var dy := .08*move.x*sin(i*2.33+move.y)
		blade.append(p+axis*(move.x*m+dy)+cut*move.y+X*dx)
	return blade

func _vault() -> void:
	var inside:Array[PackedVector3Array] = []
	var outside:Array[PackedVector3Array] = []
	var rim:Array[PackedVector3Array] = []
	var strata := [Color("785395"), Color("d2a8e4"), Color("634b79"), Color("332e47"), Color("dd945f"), Color("715264"), Color("4a3f51"),Color("312d3e")]
	var radii := [0.,.065,.17,.25,.49,.55,.79,1.16,1.53]
	for i in MOUTH.size():
		var p:Vector3 = MOUTH[i]
		var side := _axis(p)
		var lip := _rim(i,p)
		rim.append(lip)
		var inner := PackedVector3Array()
		var shell := PackedVector3Array()
		# Retreat the north springing above the concealed chamber. There is a
		# continuous floor between the drum and the north wall, not a dead prop.
		var wing := smoothstep(15.,22.,i)
		var end := Vector3(-1.72-.71*smoothstep(.32,2.4,p.y)+.056*cos(4.23*i),p.y,p.z)
		end.z += .18*sin(i*2.61)-2.51*wing
		end.y += .29*smoothstep(.38,3.1,p.y)
		for j in 6:
			var u:float = [0.,.115,.33,.54,.79,1.][j]
			var swell := sin(PI*u)
			var cut := .24*sin(j*2.71+i*1.91)+.1*cos(j*2.4+i*.82)
			var point := p.lerp(end,u)+side*swell*(.33+cut)
			point += Vector3(.13*cos(i*2.18+j),.096*sin(1.66*j+2.18*i),-.86*wing)*swell
			inner.append(point)
			var scale := 1.9+cut*1.2+.49*sin(.72*i+.55*j)
			shell.append(lip[-1] if j==0 else point+side*scale-X*(u*.88))
		# Gouged sides leave an asymmetric fissure rather than a square hatch.
		if i in [10,11,12]:
			var erosion:Vector3=[Vector3(-.25,.04,-.26),Vector3(.34,.18,.04),Vector3(-.08,-.07,.23)][i-10]
			shell[1]+=erosion; inner[1]+=erosion*.78
			shell[3]-=erosion*.28; inner[3]-=erosion*.43
		inside.append(inner)
		outside.append(shell)

	for i in MOUTH.size()-1:
		var a := rim[i]
		var b := rim[i+1]
		var axis := _axis((a[0]+b[0])*.5)
		for j in a.size()-1:
			var tone:Color = strata[j]
			var activity := .51+.24*sin(.92*i)+.23*cos(i*1.41)
			if j==1 or j==4: tone=tone.lerp(STONE[0],.85-.75*activity)
			shine=Vector2(1.,(.29 if j<=1 else (.34 if j==4 else .06))*activity)
			var face := (X+axis*(.7 if j>5 else -.58)).normalized()
			_face(a[j],b[j],b[j+1],a[j+1],face,tone.darkened(.06+.13*cos(i*1.38)),Vector3(radii[j],radii[j+1],i))
		shine=Vector2.ZERO
		for j in 5:
			# A true skylight. Omit both skins and bridge all four margins.
			if i in [10,11] and j in [1,2]: continue
			var dark:Color=STONE[posmod(j*5+i*7,6)]
			shine=Vector2(-1.,0.)
			_coarse(inside[i][j],inside[i+1][j],inside[i+1][j+1],inside[i][j+1],-axis,dark.darkened(.12+.14*j))
			shine=Vector2.ZERO
			_coarse(outside[i][j],outside[i+1][j],outside[i+1][j+1],outside[i][j+1],axis,STONE[(i*3+j)%6])
		_coarse(inside[i][-1],inside[i+1][-1],outside[i+1][-1],outside[i][-1],-X,STONE[(i+2)%6])
		# Tapered druses grow out of the lip in families, not a regular row.
		if i in [1,2,4,7,9,10,15,16,19,21,24,25]:
			var p:=a[0].lerp(b[0],.4)
			var size:float=[.52,.38,.28,.66,.54,.36,.78,.62,.45,.28,.48,.33][[1,2,4,7,9,10,15,16,19,21,24,25].find(i)]
			_rosette(p+axis*.06,(-axis+X*.42+Y*.21).normalized(),size,i,i%4)
		# Chipped shoulders break up the outer edge without hiding the agate.
		if i%2==1 or q>0:
			var p:=a[-1].lerp(b[-1],.37)-X*.23
			var s:=.61+.23*sin(i*.88)
			_stone(p,Vector3(.68,s,.76)*(.85+.13*cos(i)),i)
	_closure(inside)
	_lightwell(inside,outside)

func _closure(rows:Array[PackedVector3Array]) -> void:
	shine=Vector2(-1.,0.)
	var end := PackedVector3Array()
	for row in rows: end.append(row[-1])
	# Continuous west backing, below grade at the foot so no distant scenery
	# can shine through while the player looks over the heart from the side.
	var crease := Vector3(-2.12,2.26,-.26)
	var mid := PackedVector3Array()
	for i in end.size():
		var p:=end[i].lerp(crease,.39+.09*sin(i*1.2))
		p.x+=.22*sin(i*1.89)
		mid.append(p)
	for i in end.size():
		var j:=(i+1)%end.size()
		_coarse(end[i],end[j],mid[j],mid[i],X,STONE[i%6].darkened(.43))
		_tri(mid[i],mid[j],crease,X,STONE[(i+3)%6].darkened(.49))

func _lightwell(inner:Array[PackedVector3Array],outer:Array[PackedVector3Array]) -> void:
	oculus=(inner[10][1]+inner[12][3])*.5
	var steps:= [Vector2i(10,1),Vector2i(11,1),Vector2i(12,1),Vector2i(12,2),Vector2i(12,3),Vector2i(11,3),Vector2i(10,3),Vector2i(10,2)]
	for i in steps.size():
		var j:=(i+1)%steps.size()
		var a:Vector3=inner[steps[i].x][steps[i].y]
		var b:Vector3=inner[steps[j].x][steps[j].y]
		var c:Vector3=outer[steps[j].x][steps[j].y]
		var d:Vector3=outer[steps[i].x][steps[i].y]
		var side:Vector3=(oculus-(a+b)*.5).normalized()
		var u:=a.lerp(d,.044+.043*absf(sin(i*1.56)))+side*.033
		var v:=b.lerp(c,.044+.043*absf(sin(j*1.56)))+side*.033
		shine=Vector2(1.,.39)
		_face(a,b,v,u,side,Color("a5bcec"),Vector3(0,.19,i))
		shine=Vector2.ZERO
		_coarse(u,v,c,d,side,Color("615c78"))
		if i in [0,2,5,6]:
			_stone((c+d)*.5-Y*.16,Vector3(.34,.52,.33),.4+i)
			_splinter(u+Y*.05,(side-Y*.42).normalized()*(.19+.13*cos(i)),.076,i,1)

# A cleaved foot, a wide centre and a short bevel cut, bounded by the axes r.
func _stone(pos:Vector3,r:Vector3,key:float) -> void:
	shine=Vector2.ZERO
	var sides:=5 if q==0 else 7
	var base:Color=STONE[posmod(int(key),6)]
	var lo:=Vector3.ZERO
	var mid:=Vector3.ZERO
	var hi:=Vector3.ZERO
	for i in sides+1:
		var j:=i%sides
		var t:=TAU*float(j)/sides+key
		var u:=Vector3(cos(t),0,sin(t))
		var v:=u*(.89+.10*sin(j*3.48+key*2.09))
		var a:=pos+r*(v*.8-Y*.82)
		var b:=pos+r*(v+Y*(.22+.33*sin(key*2.2+t)))
		var c:=pos+r*(v*.68+Y*(.73+.16*cos(key+3.16*j))+X*.13)
		if i>0:
			var tone:=base.darkened(.11+.12*cos(key+1.43*j))
			_face(lo,a,b,mid,u,tone.darkened(.18))
			_face(mid,b,c,hi,u+Y*.58,tone)
			_tri(hi,c,pos+Y*r.y*.81,Y,tone.lightened(.08))
			_tri(a,lo,pos-Y*r.y*.82,-Y,tone.darkened(.33))
		lo=a;mid=b;hi=c

func _splinter(p:Vector3,axis:Vector3,r:float,key:float,tone:int) -> void:
	var dir:=axis.normalized()
	var ax:=dir.cross(Y if absf(dir.y)<.8 else Z).normalized()
	var az:=ax.cross(dir)
	var n:=4 if q==0 else 5
	var prev:=Vector3.ZERO
	var shoulder:=Vector3.ZERO
	var tip:=p+axis+ax*r*.17-az*r*.12
	var hue:Color=ROOT[tone]
	var frost:Color=TIP[tone]
	for i in n+1:
		var j:=i%n
		var t:=TAU*float(j)/n+key
		var u:=ax*cos(t)+az*sin(t)
		var a:=p+u*r*.76
		var b:=p+u*r+axis*(.68+.107*cos(2*t))
		if i>0:
			var v:=.51+.42*cos(t*1.87+key*2.26)
			shine=Vector2(2.,.13+.28*v)
			_tri(prev,a,b,u,hue.lerp(frost,.16*v).darkened(.2))
			_tri(prev,b,shoulder,u,hue.lerp(frost,.41*v))
			shine.y=.41+.28*v
			_tri(shoulder,b,tip,u+dir*.52,hue.lerp(frost,.34+.61*v))
		prev=a;shoulder=b

func _rosette(p:Vector3,axis:Vector3,length:float,key:float,tone:int) -> void:
	var ax:=axis.cross(Z if absf(axis.z)<.88 else X).normalized()
	var az:=ax.cross(axis)
	_splinter(p,axis*length,length*.195,key,tone)
	var n:=2+q*2
	for i in n:
		var t:=TAU*float(i)/n+key
		var side:=ax*cos(t)+az*sin(t)
		var s:=.51+.23*cos(i*2.26+key)
		var ray:=axis+side*(.35+.3*absf(sin(i+key)))
		_splinter(p+side*length*.136,ray.normalized()*s*length,length*.117,key+i+1,tone if i%2 else ((tone+1)%4 if tone<4 else tone))

func _foot() -> void:
	# The top of this in-situ ring is only 8 cm above grade. An irregular
	# ledge obscures the gap where each imported mineral enters the earth.
	var lo:=PackedVector3Array()
	var hi:=PackedVector3Array()
	var n:=17
	for i in n:
		var t:=TAU*float(i)/n
		var u:=Vector3(cos(t),0,sin(t))
		lo.append(u*(1.53+.15*sin(t*4.1))-Y*.12)
		hi.append(u*(1.23+.085*cos(t*6.79))+Y*(.149+.06*sin(t*2.33)))
	for i in n:
		var j:=(i+1)%n
		var a:=lo[i].lerp(hi[i],.67)
		var b:=lo[j].lerp(hi[j],.67)
		var c:=lo[j].lerp(hi[j],.78)
		var d:=lo[i].lerp(hi[i],.78)
		var side:Vector3=hi[i]+hi[j]+Y
		shine=Vector2.ZERO
		_face(lo[i],lo[j],b,a,side,Color("30283b"))
		shine=Vector2(1,.29)
		_face(a,b,c,d,side,Color("ba7852"),Vector3(0,.07,i))
		shine=Vector2.ZERO
		_face(d,c,hi[j],hi[i],side,Color("48354f"))
		_tri(hi[i],hi[j],Y*.08,Y,Color("34283e"))
		if i%3==0:
			_stone(hi[i],Vector3(.33,.31,.29),i+2)
			_rosette(hi[i]+Y*.11,(Y+hi[i]*.23).normalized(),.30+.13*cos(i*2.14),i+1,4 if i==3 else i%4)

func _pocket() -> void:
	# An amber-filled nodule in the hidden sidewall. Tilt the mouth toward
	# the bend in the path; its concentric cuts descend into a real cavity.
	var center:=Vector3(-1.84,1.39,-3.16)
	var across:=Vector3(-.19,0,.98).normalized()
	var forward:=Y.cross(across)
	var rings:Array[PackedVector3Array]=[]
	var steps:=[Vector2(1.07,-.39),Vector2(.91,.03),Vector2(.75,.11),Vector2(.71,.14),Vector2(.63,.14),Vector2(.55,.10),Vector2(.48,.07),Vector2(.34,-.03),Vector2(.19,-.07)]
	var palette:=[Color("332735"),Color("705259"),Color("b08360"),Color("4d3144"),Color("b26445"),Color("dda46b"),Color("995536"),Color("512c2c")]
	var count:=15 if q==0 else 23
	for i in count:
		var t:=TAU*float(i)/count
		var r:=(across*(cos(t)*.87)+Y*(sin(t)+cos(t)*.24))*(.92+.137*sin(4*t)+.09*cos(3*t))
		r+=Y*.086*sin(t*2.0+.11)
		var row:=PackedVector3Array()
		for step:Vector2 in steps:
			var jitter:=.024*cos(t*7.+step.x*4.15)
			row.append(center+r*(step.x+jitter)+forward*(step.y+.03*sin(t*4.0)))
		rings.append(row)
	for i in count:
		var a:=rings[i];var b:=rings[(i+1)%count]
		for j in steps.size()-1:
			shine=Vector2(1.,.21 if j==5 else .041)
			var outward:=forward+(a[j]-center)*(.65 if j<2 else -.55)
			_face(a[j],b[j],b[j+1],a[j+1],outward,palette[j],Vector3(steps[j].x,steps[j+1].x,i*.5))
		shine=Vector2.ZERO
		_tri(a[-1],b[-1],center-forward*.12,forward,Color("351b2a"))
		if i%2==0:
			var ray:Vector3=(center-a[6]+forward*.25).normalized()
			_splinter(a[6],ray*(.205+.08*sin(i*2.51)),.069+.01*cos(i*1.2),i,4)
	_rosette(center-forward*.11,(forward+Y*.54).normalized(),.37,.7,4)
	_stone(Vector3(-1.98,1.14,-2.04),Vector3(.34,1.54,.57),1.)
	_stone(Vector3(-2.08,.94,-3.96),Vector3(.56,1.46,.63),3.)
	_stone(Vector3(-1.95,.16,-2.94),Vector3(.51,.57,1.14),3.)
	_stone(Vector3(-2.07,2.62,-3.03),Vector3(.57,.48,1.16),2.)
	for i in 3:
		_rosette(Vector3(-1.62,.28,-2.52-.47*i),(Y+X*.43).normalized(),.25+.17*absf(sin(1.88*i)),2.3*i,4)

func _scree() -> void:
	# Detached pieces at the two abutments and the blind strip behind the
	# heart. The walkway and the ore stand at (-16.4,6.1) stay unobstructed.
	for i in 6:
		_stone(Vector3(-1.9,.41,-1.19+i*.46),Vector3(.49,.79,.51),i+.44)
	for k in [Vector3(-.44,.32,3.79),Vector3(-1.33,.55,3.67),Vector3(2.37,.42,-3.38),Vector3(2.47,.22,-2.25)]:
		_stone(k,Vector3(.77,.83,.88),k.z)
		_rosette(k+Y*.55,(X*.31+Y).normalized(),.52+.22*sin(k.z),k.z,1 if k.x<0 else 3)
	for i in 7+q*5:
		var a:=i*.83
		var v:=.055+.064*absf(sin(i*1.61))
		var p:=Vector3(cos(a),0,sin(a))*(1.94+.41*sin(i*2.11))
		_stone(p,Vector3(v,.49*v,v*1.41),i+.85)
	_stone(Vector3(-.69,.13,-4.58),Vector3(1.11,.61,.49),1.22)
	_rockfall()

func _rockfall() -> void:
	# Two remnants of a tilted bed split into unequal plates. Their outer
	# corners turn down into the floor. No decal overlap or walkable step.
	for layer in 2:
		var count:=15+layer*7
		for i in count:
			var t:=TAU*(i+.22*layer+.22*sin(i*1.63))/count
			var x:=Vector3(cos(t),0,sin(t))
			var z:=Vector3(-x.z,0,x.x)
			if layer==1 and (x.x<-.47 or i%5==1):continue
			var offset:=.11*sin(i*2.4+layer)+.10*cos(i*4.61)
			var r0:=1.15+layer*.52+offset
			var span:=.31+.46*absf(cos(i*1.217+.4*layer))-.21*layer
			var width:=.21+.162*absf(sin(i*1.92))-.126*layer
			var h:=.066+.044*cos(i*2.316)-.012*layer
			var mid:=x*(r0+span*.49)
			var u:=x.rotated(Y,1.12*sin(i*1.75+2.7*layer)+.55*cos(i*.82))
			var v:=Vector3(-u.z,0,u.x)
			var a:=mid-u*span*.48-v*width*.69+Y*h
			var b:=mid-u*span*.37+v*width*.54+Y*(h+.024)
			var c:=mid+u*span*.185+v*width*.87+Y*(.039+.024*sin(t*4.))
			var d:=mid+u*span*(.54+.115*cos(i))+v*width*.13+Y*(.026-.011*sin(i))
			var e:=mid+u*span*(.16+.2*cos(i*2.7))-v*width*.74+Y*.011
			var ink:Color=[Color("233141"),Color("453955"),Color("344659"),Color("4a4b67"),Color("383444")][(i+layer*2)%5]
			shine=Vector2.ZERO
			_tri(a,b,c,Y,ink)
			_tri(a,c,e,Y,ink.darkened(.13))
			_tri(e,c,d,Y,ink.lightened(.044))
			var edge:=[a,b,c,d,e]
			for j in 5:
				var p:Vector3=edge[j]
				var next:Vector3=edge[(j+1)%5]
				_face(p,next,next-Y*.16,p-Y*.16,(p+next)*.5-mid,ink.darkened(.37))
			if i%4==0:
				shine=Vector2(2.,.13)
				var seed:=a.lerp(b,.39)
				var tip:=e.lerp(c,.35)
				_tri(seed+Y*.002,tip+Y*.002,seed+v*.035+Y*.002,Y,Color("65929f"))
			if i%3==0:
				var m:=b.lerp(d,.6)-Y*.023
				_splinter(m,(Y+x*.48)*(.09+.048*absf(sin(i*2.))),.044,i,5 if i%2 else 3)
				_splinter(m+z*.08,(Y-z*.4)*.078,.032,i+.3,3)

func _collision(parent:Node3D,bed:Vector3) -> void:
	var body:=StaticBody3D.new()
	body.name="GeodeAbutments"
	parent.add_child(body)
	body.position=bed
	var foot:=CylinderShape3D.new()
	foot.radius=1.34
	foot.height=2.98
	var heart:=CollisionShape3D.new()
	heart.name="HeartSeat"
	heart.position.y=1.27
	heart.shape=foot
	body.add_child(heart)
	# Simple vertical footprints: no triangle soup, no new horizontal floor
	# and no accidental route around the northern story gate.
	_hull(body,"SouthShoulder",[Vector2(-2.3,3.12),Vector2(-1.25,3.04),Vector2(.14,3.11),Vector2(.6,3.96),Vector2(.47,5.31),Vector2(-2.4,5.46)])
	_hull(body,"NorthShoulder",[Vector2(.04,-4.57),Vector2(.3,-3.72),Vector2(1.42,-2.45),Vector2(2.3,-1.95),Vector2(2.96,-2.32),Vector2(2.9,-4.53)])
	_hull(body,"WestShelf",[Vector2(-2.33,-4.62),Vector2(-1.65,-4.42),Vector2(-1.58,-2.45),Vector2(-1.46,-1.13),Vector2(-1.41,1.31),Vector2(-1.91,2.48),Vector2(-2.38,2.66)])

func _hull(body:StaticBody3D,label:String,profile:Array) -> void:
	var shell:=ConvexPolygonShape3D.new()
	var pts:=PackedVector3Array()
	for p:Vector2 in profile:
		pts.append(Vector3(p.x,-.32,p.y))
		pts.append(Vector3(p.x,2.58,p.y))
	shell.points=pts
	var hull:=CollisionShape3D.new()
	hull.name=label
	hull.shape=shell
	body.add_child(hull)

func _shafts(parent:Node3D,bed:Vector3) -> void:
	var batch:=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in q+1:
		var a:=oculus+Vector3(.11*i,.16,.34*(i-1))
		var b:=Vector3(1.79+.1*i,.07,1.19+.44*i)
		var w:=Vector3(-.12,0,.49)*(.86 if i==0 else .44)
		var normal:=(b-a).cross(w).normalized()
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			batch.set_normal(normal)
			batch.set_uv(uv)
			batch.add_vertex(a.lerp(b,uv.y)+w*(uv.x*2.-1.)*(.54+.7*uv.y))
	var shaft:=MeshInstance3D.new()
	shaft.name="LightThroughCleavage"
	shaft.mesh=batch.commit()
	shaft.position=bed
	var sh:=Shader.new()
	sh.code=SHAFT
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	shaft.material_override=mat
	shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.visibility_range_end=22.
	parent.add_child(shaft)
