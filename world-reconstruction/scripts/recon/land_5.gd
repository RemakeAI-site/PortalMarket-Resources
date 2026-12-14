extends "res://scripts/global_w04.gd"

# 05 · Полярный тракт. The central cupola, clear view of the portal and all
# labels remain the focal points; the working archive extends into the hills.
# Dimensions are in metres, coordinates are in the level frame. One renderer
# branch only: no bodies, input, timers, save data or random-number consumption.
const VERMILION := Color("bd5137")
const RAISIN := Color("512e2c")
const LARCH := Color("865336")
const CARAMEL := Color("cd884a")
const TIN := Color("6486a1")
const TAR := Color("142c42")
const ROOF := Color("246370")
const TOAST := Color("f6ae57")
const MILK := Color("ffe6a9")
const GLAZE := Color("84c2d5")
const ICE_MAPS := preload("res://scripts/field_materials.gd")
const EXCHANGERS := [Vector3(-8.55,0,2.1), Vector3(8.35,0,-4.8)]

# Rime forms on upward-facing lips, blue laminae show on vertical fractures.
# No alpha, screen texture, triplanar texture loop, or world-space noise hash.
const RIME := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
uniform sampler2D fissure : repeat_enable, filter_linear_mipmap;
uniform bool shelf;
uniform bool additional_grain;
varying vec3 world_p;
varying vec3 direction;
void vertex(){
    world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    direction=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=abs(direction);
    vec2 p=n.y>max(n.x,n.z)?world_p.xz:(n.x>n.z?world_p.zy:world_p.xy);
    vec2 wind=vec2(dot(p,vec2(.884,.468)),dot(p,vec2(-.468,.884)));
    float crust=texture(powder,wind*vec2(.15,.43)).r-.88;
    float seam=texture(fissure,p*vec2(.236,.161)+crust*.18).r;
    float grit=additional_grain?texture(powder,p*2.13).r-.88:0.;
    float fine=1.-smoothstep(.02,.09,max(fwidth(p.x),fwidth(p.y)));
    float line=(1.-smoothstep(.896,.941,seam))*fine;
    float vertical=n.y+crust*1.12;
    float cap=smoothstep(.35,.76,vertical);
    vec3 tint=COLOR.rgb;
    if(shelf){
        float g=world_p.y*3.4+world_p.x*.26+world_p.z*.35+2.7*crust;
        float strata=.5+.5*sin(g+sin(g*1.54)*.59);
        vec3 blue=mix(vec3(.202,.394,.57),vec3(.427,.686,.754),strata*.91);
        blue+=vec3(.22,.23,.21)*line;
        vec3 snow=mix(vec3(.57,.725,.824),vec3(.877,.918,.959),cap);
        tint=mix(blue,snow,cap*.91+.066) * (.63+.45*COLOR.r);
        tint*=.81+.19*smoothstep(-.05,.74,world_p.y);
    }else{
        tint=mix(tint,vec3(.614,.827,.942),line*.27*(1.-cap));
    }
    tint*=1.+crust*.92+grit*.64*fine;
    ALBEDO=OUTPUT_IS_SRGB?max(tint,vec3(.001)):pow(max(tint,vec3(.001)),vec3(2.2));
    ROUGHNESS=mix(.37,.95,cap);
    SPECULAR=.26;
}
"""
static var _rime_shader: Shader
var _grade := 0

static func build(root: Node3D, app, quality: int) -> void:
	if not is_instance_valid(root) or root.has_node("PolarPostalRoute"): return
	var level: Node3D = app.level if app and is_instance_valid(app.level) else root
	var setpiece = new()
	setpiece._land(root, level, clampi(quality,0,2))

func _land(parent:Node3D, level:Node3D, quality:int) -> void:
	_grade=quality
	detail=quality>0
	_hinterland()
	_polar_stacks()
	_transfer()
	_return_court()
	_skywalk()
	_capsule_bays()
	_relief_trails()
	_drift_field()
	var node:=Node3D.new()
	node.name="PolarPostalRoute"
	frame.finish(node,"LarchAndCopper",.56,.19)
	lights.finish(node,"LampAndWindowGlass",.42,0.,true)
	winter.finish(node,"PackAndRime",.8,0.)
	woods.finish(node,"PolarRange",.94,0.)
	parent.add_child(node)
	var brass:=node.get_node("LarchAndCopper").material_override as StandardMaterial3D
	brass.albedo_texture=ICE_MAPS.TEX["m"][0]
	brass.texture_repeat=true
	brass.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	brass.uv1_scale=Vector3.ONE*.998
	brass.uv1_triplanar=true
	brass.uv1_world_triplanar=true
	var snow:=_frost(false)
	node.get_node("PackAndRime").material_override=snow
	var old:=level.get_node_or_null("GlobalWorldVisuals/GlacierArchive/WindPackedSnow") as MeshInstance3D
	if old: old.material_override=snow
	var berg:=_frost(true)
	for part in ["TerrainFace","Crest"]:
		var bank:=level.get_node_or_null("WorldPerimeter/"+part) as MeshInstance3D
		if bank: bank.material_override=berg

func _frost(shelf:bool) -> ShaderMaterial:
	if not _rime_shader:
		_rime_shader=Shader.new()
		_rime_shader.code=RIME
	var material:=ShaderMaterial.new()
	material.resource_name="Blue glacier" if shelf else "Wind-pressed rime"
	material.shader=_rime_shader
	material.set_shader_parameter("powder",ICE_MAPS.TEX.s[0])
	material.set_shader_parameter("fissure",ICE_MAPS.TEX.i[0])
	material.set_shader_parameter("shelf",shelf)
	material.set_shader_parameter("additional_grain",detail)
	return material

# Two irregular connected silhouettes close the voids between isolated old ice
# teeth. The mountain range is below the luminous curtain along the north axis.
func _hinterland() -> void:
	var center:=Vector3(0,0,-8)
	for row in (2 if detail else 1):
		var sections:=84 if row==0 else 69
		var prev:=PackedVector3Array()
		for i in sections+1:
			var j:=i%sections
			var a:=TAU*j/sections+row*.16
			var dir:=Vector3(sin(a),0,cos(a))
			var lateral:=Vector3(cos(a),0,-sin(a))
			var dist:=36.+row*11.+2.61*cos(a*7.+row)
			var height:float=6.9+row*2.2+2.48*sin(a*5.+.82+row)+1.85*cos(a*7.)+absf(sin(a*11.))*(3.74+1.94*sin(a*19.))
			var point:=center+dir*dist
			var foot:=center+dir*(dist-10.4)+Vector3.DOWN*2.
			var ridge:=point+Vector3.UP*height+lateral*(.48*sin(1.47*j))
			var shoulder:=point-dir*4.85+Vector3.UP*height*(.45+.16*cos(j*1.72))
			var snow:=shoulder.lerp(ridge,.24+.12*cos(j*2.36))
			var drop:=ridge.lerp(snow,.49+.27*sin(j*.91))-dir*.1
			var edge:=PackedVector3Array([foot,shoulder,snow,drop,ridge,point+dir*6.-Vector3.UP*3.])
			if i:
				var dusk:=Color("2b5272").lerp(Color("6188a1"),.32+.25*sin(j*6.96)+.16*row)
				var light:=Color("82a5bf").lerp(Color("d4ebf3"),.51+.33*sin(j*2.65))
				woods.face(prev[0],prev[1],edge[1],edge[0],TAR,dusk)
				woods.face(prev[1],prev[2],edge[2],edge[1],dusk,light.darkened(.29))
				woods.face(prev[2],prev[3],edge[3],edge[2],dusk,light)
				woods.face(prev[3],prev[4],edge[4],edge[3],light.darkened(.22),light)
				woods.face(prev[4],prev[5],edge[5],edge[4],light,TAR)
				woods.tri(prev[3],prev[1].lerp(edge[1],.43)-dir*.28,edge[3],light,Color("7196ab"))
			prev=edge
	# Different heights and breaks are important here: a single unbroken
	# tubular perimeter reads as an arena, not the edge of the snow shelf.
	_local(Vector3.ZERO)
	_strata(Vector3(-2.2,0,-27.26),Vector3(-9.46,0,-27.38),3.42,14,.62)
	_strata(Vector3(12.75,0,-29.47),Vector3(7.5,0,-29.18),2.42,10,1.51)
	_strata(Vector3(-17.62,0,-23.28),Vector3(-17.64,0,-21.32),2.54,5,4.41)
	_strata(Vector3(-17.49,0,-20.4),Vector3(-15.27,0,-16.37),2.43,10,2.3)
	_strata(Vector3(-21.34,0,5.25),Vector3(-20.87,0,6.83),1.26,6,2.45)
	_strata(Vector3(-20.33,0,6.96),Vector3(-14.21,0,9.51),1.63,10,.81)
	_strata(Vector3(18.91,0,-27.98),Vector3(14.03,0,-29.26),1.76,9,2.81)
	_strata(Vector3(20.3,0,-21.16),Vector3(19.55,0,-27.8),2.06,13,1.05)
	_strata(Vector3(15.09,0,-15.52),Vector3(13.16,0,-12.43),2.59,8,.91)
	_strata(Vector3(8.28,0,12.67),Vector3(11.98,0,10.5),1.93,8,2.17)
	_strata(Vector3(-11.12,0,10.72),Vector3(-7.17,0,12.67),1.67,8,.45)
	for s:float in [-1.,1.]:
		_fir(Vector3(s*3.47,.24,13.33),3.85,s*1.2)
		_fir(Vector3(s*8.46,.52,12.96),4.69,s*.6)
		if detail:
			_fir(Vector3(s*10.2,1.1,12.65),3.53,s*.71)
			_fir(Vector3(s*14.75,.37,9.27),3.68,s*2.5)
			_fir(Vector3(s*17.51,.21,8.35),2.83,s*1.87)
			_fir(Vector3(s*19.9,.13,-21.),3.04,s)


# Modular archive wings use local +Z for the face. The roof is closed at both
# gables and its overhang has a separate fascia and a weathered lower return.
func _eave(width:float, depth:float, wall:float, rise:float) -> void:
	var w:=width*.5+.27
	var d:=depth*.5+.29
	for side:float in [-1.,1.]:
		var z:=side*d
		var e:=Vector3(0,wall,z)
		var top:=Vector3.UP*(wall+rise)
		var v:=Vector3.RIGHT*w
		var lift:=Vector3.UP*.15
		_quad(e-v,top-v,top+v,e+v,TAR,ROOF)
		winter.face(xf*(e-v+lift),xf*(top-v+lift),xf*(top+v+lift),xf*(e+v+lift),SHADE,SNOW)
		_box(e,Vector3(w*2.03,.185,.135),LARCH)
		_rail(e-v+Vector3.UP*.065,e+v+Vector3.UP*.065,.069,.17,CARAMEL)
		var tip:=Vector3(w*side,wall,0)
		frame.tri(xf*(tip+Vector3.BACK*d),xf*(tip+Vector3.UP*rise),xf*(tip-Vector3.BACK*d),ROOF,TIN)
		for sx:float in [-1.,1.]:
			var p:=e+v*sx
			var r:=top+v*sx
			_rail(p,r,.17,.135,BRASS)
			_rail(p+lift,r+lift,.11,.21,ICE)
		if side>0.:
			_lip(e-v+lift,e+v+lift,Vector3.BACK*.154,clampi(roundi(width*2.8),8,34),.124,width*.87)
	_box(Vector3(0,wall+rise+.12,0),Vector3(w*2.03,.171,.27),ICE)

# Glazing is baked, not a pile of translucent quads. Vertical slit shadows,
# shutters and the silhouettes of bound folios indicate depth in the bays.
func _window(p:Vector3,w:float,h:float,style:int,books:bool=false) -> void:
	var amber:=style%4!=3
	var panel:=p+Vector3.BACK*.051
	_box(p,Vector3(w+.17,h+.18,.089),TAR)
	_rect(panel,w,h,Color("c25b34") if amber else Color("367891"),MILK if amber else GLAZE,true)
	_box(panel+Vector3(0,h*.215,.037),Vector3(w+.08,.06,.062),RAISIN if amber else TAR)
	_box(panel+Vector3(0,0,.039),Vector3(.059,h+.08,.064),LARCH if amber else TAR)
	_box(panel+Vector3(0,-h*.5-.076,.073),Vector3(w+.32,.114,.28),BRASS)
	if detail:
		_box(panel+Vector3(0,-h*.5-.003,.103),Vector3(w+.3,.064,.28),ICE)
		for s:float in [-1.,1.]:
			_box(panel+Vector3(s*(w+.07)*.5,0,.042),Vector3(.062,h+.134,.06),TIN)
		if books:
			for i in 7:
				var hh:=h*(.093+absf(.118*sin(i*1.72+style)))
				var x:=w*(i-3)/7.6
				if i==3 or (i+style)%5==0: continue
				_rect(panel+Vector3(x,-h*.5+.5*hh,.013),w*.101,hh,RAISIN,LARCH)
				_rect(panel+Vector3(x,-h*.5+.78*hh,.017),w*.088,.024,BRASS)

func _stacks(center:Vector3,yaw:float,count:int,y:float,depth:float,rise:float,index:int) -> void:
	_local(center,yaw)
	var width:=count*2.045+.37
	var z:=depth*.5
	_box(Vector3(0,y*.46,0),Vector3(width,y*1.09,depth),TAR)
	_box(Vector3(0,y-1.42,z),Vector3(width-.13,2.4,.175),LARCH)
	_box(Vector3(0,y-2.37,z+.095),Vector3(width+.18,.22,.33),ROOF)
	_box(Vector3(0,y-2.27,z+.17),Vector3(width+.21,.053,.27),BRASS)
	var low:=y-2.5
	if low>2.32:
		for i in count:
			var x:float=(float(i)-float(count-1)*.5)*2.045
			_box(Vector3(x,low*.47,z+.045),Vector3(1.71,low-.46,.182),DEEP)
			_rect(Vector3(x,low*.48,z+.149),1.33,low-.78,TAR,PATINA)
			for j in 3:
				_rect(Vector3(x+(j-1)*.386,low-.91,z+.168),.22,.42,GLAZE if (i+j)%3==0 else CARAMEL,MILK,true)
	for i in count:
		var x:float=(float(i)-float(count-1)*.5)*2.045
		_window(Vector3(x,y-1.265,z+.093),1.37,1.58,i+index,true)
		if detail:
			for s:float in [-1.,1.]:
				var p:=Vector3(x+s*.88,y-.822,z+.234)
				_rail(p,p+Vector3(-s*.34,.71,.084),.118,.127,LARCH)
	for k in count+1:
		var x:float=(float(k)-count*.5)*2.045
		_box(Vector3(x,y*.49,z+.145),Vector3(.18,y*.994,.26),ROOF)
		_box(Vector3(x,y-.385,z+.202),Vector3(.285,.115,.297),GOLD)
		if detail: _box(Vector3(x,y-1.33,z+.289),Vector3(.057,1.715,.057),CARAMEL)
	_eave(width,depth,y,rise)

func _polar_stacks() -> void:
	# Foundations are intentionally outside the walkable polygon, including
	# the two clipped corners of the shoreline behind the vault.
	_stacks(Vector3(.56,-.1,-31.79),-.105,8,6.45,3.8,1.46,0)
	_stacks(Vector3(-12.26,-.1,-31.03),.17,4,5.48,3.46,1.34,2)
	_stacks(Vector3(-22.69,-.1,-11.21),1.06,5,5.31,3.71,1.43,1)
	_stacks(Vector3(20.37,-.1,-11.21),-1.14,4,5.9,3.53,1.89,3)
	# Meridian recorder over the north reading hall. An inclined polar sight
	# and a circle with a single pointer, not a second portal on the ground.
	_local(Vector3(.56,-.1,-31.79),-.105)
	_box(Vector3(0,3.22,1.97),Vector3(3.92,6.51,1.37),DEEP)
	_box(Vector3(0,4.87,2.68),Vector3(3.51,2.64,.177),ROOF)
	for i in 16:
		var p:=Vector3(0,4.96,2.818)
		var d:=Vector3(sin(TAU*i/16.),cos(TAU*i/16.),0.)
		var t:=Vector3(sin(TAU*(i+1)/16.),cos(TAU*(i+1)/16.),0.)
		_rail(p+d*1.056,p+t*1.056,.088,.09,GOLD)
		_rail(p+d*.93,p+d*(.69 if i%4==0 else .798),.053,.091,ICE)
		for_ring(p,d,t)
	_rail(Vector3(-.31,4.37,2.89),Vector3(.47,5.83,2.89),.132,.126,GOLD)
	_box(Vector3(0,4.96,2.98),Vector3(.19,.19,.15),VERMILION)
	for s:float in [-1.,1.]:
		var p:=Vector3(0,7.79,2.91)
		var t:=Vector3(s*2.17,6.24,2.91)
		frame.tri(xf*p,xf*(p-Vector3.UP*1.46),xf*t,ROOF,PATINA)
		_rail(p,t,.271,.412,LARCH)
		_lip(p+Vector3.UP*.171,t+Vector3.UP*.171,Vector3.BACK*.208,9,.163,s)
		_box(Vector3(s*1.742,3.22,2.733),Vector3(.194,6.18,.263),BRASS)
		_window(Vector3(s*.82,2.36,2.671),1.1,1.85,1,true)
	_local(Vector3(-17.88,0,-12.58))
	_beacon(7.5,1.42)
	_local(Vector3(17.39,0,-13.75))
	_beacon(8.13,1.33)

func for_ring(p:Vector3, d:Vector3, t:Vector3) -> void:
	lights.tri(xf*p,xf*(p+d*.986),xf*(p+t*.986),Color("214453"),PATINA)

# A four-storey open-sided lantern over an octagonal masonry shaft.
func _beacon(h:float,r:float) -> void:
	var c:=Vector3.UP*h
	for i in 8:
		var a:=TAU*(i-.5)/8.
		var v:=Vector3(sin(a),0,cos(a))
		var w:=Vector3(sin(a+PI/4.),0,cos(a+PI/4.))
		_quad(v*r*1.13,c+v*r,c+w*r,w*r*1.13,TAR,DEEP)
		var top:=c+Vector3.UP*1.71
		var dj:=c+v*r
		var dk:=c+w*r
		_quad(dj-Vector3.UP*.162,dj+v*.211,dk+w*.211,dk-Vector3.UP*.162,BRASS,GOLD)
		_glass(dj+v*.016,top+v*(r+.016),top+w*(r+.016),dk+w*.016,Color("c66d3c"),MILK)
		_rail(dj,top+v*r,.146,.146,TAR)
		_rail(dj+Vector3.UP*1.086,dk+Vector3.UP*1.086,.092,.158,RAISIN)
		_rail(top+v*r,top+w*r,.221,.218,LARCH)
		_rail(dj,Vector3.UP*.13+v*r*1.13,.159,.178,TIN)
		_rail(dj-Vector3.UP*.37,dk-Vector3.UP*.37,.16,.155,ROOF)
		if detail:
			var q:=(dj+dk)*.5+(v+w)*.044
			var b:=(dk-dj)*.117
			_glass(q-Vector3.UP*2.57-b,q-Vector3.UP*.77-b,q-Vector3.UP*.77+b,q-Vector3.UP*2.57+b,ROOF,GLAZE)
		var lo:=top+Vector3.UP*.12
		var mid:=top+Vector3.UP*.58
		var k:=top+Vector3.UP*1.65
		_quad(lo+v*r*1.27,mid+v*r*.74,mid+w*r*.74,lo+w*r*1.27,ROOF,PATINA)
		_quad(mid+v*r*.74,k+v*.171,k+w*.171,mid+w*r*.74,PATINA,ICE)
		_rail(lo+v*r*1.27,lo+w*r*1.27,.138,.152,ICE)
		_rail(mid+v*r*.749,k+v*.171,.073,.072,GOLD)
	_box(c+Vector3.UP*3.86,Vector3(.121,1.32,.121),BRASS)
	_box(c+Vector3.UP*4.34,Vector3(.46,.13,.166),GOLD)


# Cable car for sealed core samples: two tied tracks, a yoke, deck, four
# corner braces and tiny top-lit cartridges. No animation script or timer.
func _transfer() -> void:
	_local(Vector3.ZERO)
	for side:float in [-1.,1.]:
		var beacon:=Vector3(-17.88,7.37,-12.58) if side<0. else Vector3(17.39,8.,-13.75)
		var receiver:=Vector3(side*6.66,6.45,-29.56+side*.69)
		var along:=(receiver-beacon).normalized()
		var lateral:=along.cross(Vector3.UP).normalized()
		_rail(receiver-Vector3.UP*.95,receiver+Vector3.UP*.28,.243,.241,ROOF)
		_rail(receiver-lateral*.52,receiver+lateral*.52,.158,.146,GOLD)
		var prev:=beacon
		for i in 12:
			var t:float=(i+1)/12.
			var end:=beacon.lerp(receiver,t)-Vector3.UP*(4.*t*(1.-t)*.62)
			for k:float in [-1.,1.]:
				var bias:=k*lateral*.341
				_rail(prev+bias,end+bias,.053,.054,TAR)
			if i in [3,8]:
				_rail(end-lateral*.41,end+lateral*.41,.079,.095,BRASS)
				for s:float in [-1.,1.]:
					_box(end+lateral*.396*s,Vector3(.158,.088,.093),ICE)
			prev=end
		var rider:=7./12. if side<0. else 4./12.
		var at:=beacon.lerp(receiver,rider)-Vector3.UP*(4.*rider*(1.-rider)*.62)
		_local(at,atan2(along.x,along.z))
		_box(Vector3.ZERO,Vector3(1.05,.17,.48),ROOF)
		for y in [-.47,-1.47]:
			_box(Vector3.UP*y,Vector3(1.19,.166,1.63),DEEP)
			_box(Vector3.UP*(y+.075),Vector3(1.21,.059,1.66),GOLD)
		_box(Vector3(0,-1.21,0),Vector3(1.083,.388,1.51),VERMILION)
		_box(Vector3(0,-.418,0),Vector3(1.22,.084,1.686),ICE)
		for s:float in [-1.,1.]:
			_rail(Vector3(0,0,s*.14),Vector3(0,-.391,s*.609),.112,.107,BRASS)
			for v:float in [-1.,1.]:
				_box(Vector3(v*.52,-.939,s*.705),Vector3(.123,1.,.112),TAR)
			var g:=s*.53
			_glass(Vector3(g,-1.03,-.698),Vector3(g,-.54,-.698),Vector3(g,-.54,.698),Vector3(g,-1.03,.698),Color("d1763f"),MILK)
			_glass(Vector3(-.5,-1.03,s*.727),Vector3(-.5,-.54,s*.727),Vector3(.5,-.54,s*.727),Vector3(.5,-1.03,s*.727),Color("d1763f"),MILK)
			for i in 3:
				_box(Vector3(g,-.785,(i-1)*.39),Vector3(.062,.48,.052),TAR)
		_local(Vector3.ZERO)

func _return_court() -> void:
	# Leave the view along the return axis completely open. Architecture
	# sits behind the southern collision rim, never through the spawn point.
	for s:float in [-1.,1.]:
		_stacks(Vector3(s*5.88,0,14.93),PI+s*.12,2,4.24,2.77,1.18,roundi(s)+1)
		_local(Vector3.ZERO)
		_banked(Vector3(4.93*s,0,12.31),2.72,1.11,.58,2.91*s)
		_banked(Vector3(2.94*s,0,11.86),1.43,.91,.29,5.47*s)
		_banked(Vector3(2.23*s,0,10.48),.73,1.36,.213,.58*s)
		# Low flanking snow-removal markers on the last metres of the return.
		for i in 4:
			var p:=Vector3(1.45*s,.026,10.23+i*.45)
			_box(p,Vector3(.177,.051,.23),DEEP)
			_box(p+Vector3.UP*.031,Vector3(.116,.018,.099),BRASS)
	# Cartographic face on the previously blank reverse of the diagram.
	_local(Vector3(2.22,0,9.3),PI)
	_rect(Vector3(0,1.317,.114),1.29,.549,ROOF,TAR)
	var v:=Vector3(-.479,1.19,.13)
	for j in [Vector3(-.204,1.19,.13),Vector3(-.204,1.429,.13),Vector3(.236,1.429,.13),Vector3(.236,1.266,.13),Vector3(.491,1.266,.13)]:
		_rail(v,j,.031,.023,GOLD)
		v=j
	for p in [Vector3(-.48,1.19,.147),Vector3(-.027,1.429,.147),Vector3(.49,1.266,.147)]:
		_rect(p,.09,.09,TOAST,MILK,true)
	_lip(Vector3(-.72,1.707,.088),Vector3(.72,1.707,.088),Vector3.BACK*.13,11,.088,1.73)
	_lip(Vector3(-.695,1.712,-.085),Vector3(.695,1.712,-.085),Vector3.FORWARD*.135,9,.074,2.04)
	_banked(Vector3(0,0,0),.392,.334,.114,.24)

# Hanging hexagonal reading lanterns. Use a single luminous batch for the
# glass; a metal hood, shaft, brass collar and seams make them legible unlit.
func _lantern(p:Vector3,hang:float,r:float) -> void:
	var c:=p-Vector3.UP*hang
	var e:=c-Vector3.UP*(r*1.72)
	_rail(p,c,.059,.059,BRASS)
	for i in 6:
		var v:=Vector3(sin(TAU*i/6.),0,cos(TAU*i/6.))*r
		var w:=Vector3(sin(TAU*(i+1)/6.),0,cos(TAU*(i+1)/6.))*r
		_glass(e+v*.78,c+v,c+w,e+w*.78,Color("d47239"),MILK)
		_quad(c+v*1.23,c+Vector3.UP*r*.71+v*.27,c+Vector3.UP*r*.71+w*.27,c+w*1.23,TAR,BRASS)
		_quad(e+v*.85,e+v*.43-Vector3.UP*r*.48,e+w*.43-Vector3.UP*r*.48,e+w*.85,ROOF,BRASS)
		if detail or i%2==0:
			_rail(c+v,e+v*.78,.031,.031,RAISIN)

# Thicken the single flat gateway into a snow shed tied to its two real
# rock piers. The clear width is preserved to 3.17 m above the walking plane.
func _skywalk() -> void:
	_local(Vector3(0,0,-1.54))
	for side:float in [-1.,1.]:
		var p:=Vector3(3.52*side,0,0)
		_box(p+Vector3(0,1.94,-.49),Vector3(.748,2.881,.122),DEEP)
		_rect(p+Vector3(0,1.893,-.557),.548,2.31,TAR,PATINA)
		for j in 3:
			var x:=side*3.52+(j-1)*.173
			_rect(Vector3(x,1.964,-.569),.062,1.36+.295*int(j==1),BRASS,TOAST,true)
		for k:float in [-1.,1.]:
			_box(p+Vector3(.389*k,1.87,-.511),Vector3(.069,2.89,.111),BRASS)
		_rail(p+Vector3(0,3.737,.17),p+Vector3(0,3.737,-2.61),.251,.31,ROOF)
		_rail(p+Vector3(0,2.48,-.48),p+Vector3(0,3.65,-2.419),.19,.21,LARCH)
		_rail(p+Vector3(-side*.108,2.48,-.48),p+Vector3(-side*.108,3.65,-2.419),.061,.062,GOLD)
		# Parallel ribs and a single slit for the aurora down the centre.
		var outer:=Vector3(side*3.59,3.84,0)
		var inner:=Vector3(side*1.969,5.578,0)
		var a:=Vector3.FORWARD*.42
		var b:=Vector3.FORWARD*2.691
		_quad(outer+a,inner+a,inner+b,outer+b,DEEP,ROOF)
		var lift:=Vector3.UP*.159
		winter.face(xf*(outer+a+lift),xf*(inner+a+lift),xf*(inner+b+lift),xf*(outer+b+lift),SHADE,ICE)
		for j in 3:
			var shift:=Vector3.FORWARD*(.486+j*1.056)
			_rail(outer+shift,inner+shift,.195,.134,BRASS)
			_rail(outer+shift+Vector3.DOWN*.143,inner+shift+Vector3.DOWN*.143,.114,.125,PATINA)
		_lip(outer+a+lift,outer+b+lift,Vector3.RIGHT*side*.155,9,.11,side)
		_lip(outer+b+lift,inner+b+lift,Vector3.FORWARD*.153,8,.108,side*.4)
		_box(inner+Vector3(0,-.04,-1.49),Vector3(.213,.238,2.46),TAR)
		_lantern(Vector3(side*2.61,4.67,-1.54),.516,.264)
		for j in 4:
			_rect(Vector3(side*(2.08+j*.33),4.97-j*.348,.659),.086,.092,GOLD)
	var beam:=Vector3(0,5.424,-2.617)
	_box(beam,Vector3(4.14,.309,.225),ROOF)
	_box(beam+Vector3(0,-.135,-.058),Vector3(4.03,.073,.206),BRASS)
	_lip(beam+Vector3(-2.082,.182,-.049),beam+Vector3(2.082,.182,-.049),Vector3.FORWARD*.22,14,.118,.86)
	# Cope with darkness when returning under the arch: three cream insets
	# in the cross-beam form a single chevron pointing at the return ring.
	for s:float in [-1.,1.]:
		for j in 3:
			var p:=beam+Vector3(j*.43,0,-.122)
			_rail(p+Vector3(-.11,0,0),p+Vector3(.11,.085*s,0),.041,.051,GOLD)


# Manifolds on the existing cryotubes, with ceramic separators and analogue
# gauges. A few turns of copper connect the glass to actual roof trusses.
func _capsule_bays() -> void:
	_local(Vector3(-16.8,0,-.3))
	_box(Vector3(0,3.862,-3.817),Vector3(5.57,.196,.399),LARCH)
	_box(Vector3(0,.965,-3.817),Vector3(5.32,.19,.336),DEEP)
	for i in 6:
		var x:float=-2.82+i*1.12
		_box(Vector3(x,2.4,-3.822),Vector3(.171,2.944,.223),ROOF)
		_box(Vector3(x,2.442,-3.697),Vector3(.047,2.741,.049),BRASS)
	# Support the visible backplates rather than leaving them hung in space.
	for side:float in [-1.,1.]:
		_rail(Vector3(side*2.78,3.71,-3.94),Vector3(0,5.386,-3.94),.128,.235,GOLD)
		_box(Vector3(side*2.08,3.791,-.54),Vector3(.171,.15,6.97),BRASS)
		_box(Vector3(side*2.08,3.703,-.54),Vector3(.093,.048,6.97),ROOF)
		_box(Vector3(side*2.166,.392,-3.803),Vector3(.147,1.123,.191),LARCH)
		_rail(Vector3(side*2.34,3.754,2.7),Vector3(side*1.244,4.708,2.7),.136,.129,CARAMEL)
		_rail(Vector3(side*2.125,3.76,2.71),Vector3(side*2.125,4.176,2.71),.093,.096,BRASS)
	for j in 4:
		var z:float=-3.3+j*1.83
		var h:=2.78+(j%2)*.34
		var point:=Vector3(-2.10,0,z)
		_box(point+Vector3.UP*(3.74+h)*.5,Vector3(.178,3.74-h,.181),TIN)
		_box(point+Vector3.UP*3.605,Vector3(.481,.134,.374),BRASS)
		_box(point+Vector3.UP*(h+.16),Vector3(.38,.095,.349),ROOF)
		for s:float in [-1.,1.]:
			var p:=point+Vector3(.28*s,h+.084,0)
			_rail(p,p+Vector3(-s*.156,.292,0),.068,.064,BRASS)
			if detail:
				var collar:=point+Vector3(.494*s,h*.46,0)
				for k in 6:
					var v:=Vector3(0,k*.119-.36,0)
					var w:=.209 if k%3==0 else .109
					_box(collar+v,Vector3(.087,.043,w),CARAMEL)
		# Offset collars with individual index dashes rather than 4 UI labels.
		_box(point+Vector3(.656,.313,0),Vector3(.128,.332,.588),LARCH)
		_box(point+Vector3(.72,.313,0),Vector3(.028,.228,.515),TAR)
		for k in j+1:
			_box(point+Vector3(.749,.313,(k-.5*j)*.109),Vector3(.034,.151,.05),GOLD)
	for z in [-2.49,.761]:
		_rail(Vector3(-2.48,3.702,z),Vector3(2.48,3.702,z),.106,.108,DEEP)
		_lantern(Vector3(.317,3.69,z),.329,.219)
	if detail:
		for j in 3:
			var z:float=-3.86+j*2.242
			for i in 6:
				_box(Vector3(-2.53+i*1.022,.109,z),Vector3(.12,.051,.172),BRASS)
	# Canopy rests on the same core footprints; the two aisles and the path
	# to the mineable at (13.9,-23.85) have no new vertical obstructions.
	_local(Vector3(16.7,0,-26.46))
	for j in 3:
		var x:float=(j-1)*1.48
		_box(Vector3(x,2.479,-.436),Vector3(.28,1.12,.243),ROOF)
		_box(Vector3(x,2.073,-.38),Vector3(.434,.142,.408),BRASS)
		_rail(Vector3(x,2.23,-.369),Vector3(x,2.936,1.056),.141,.186,LARCH)
		_rail(Vector3(x,2.35,-.469),Vector3(x,2.926,-.989),.143,.194,LARCH)
		_rect(Vector3(x,.126,1.557),.725,.147,TAR)
		for i in j+1:
			_rect(Vector3(x-.127*j+i*.254,.123,1.569),.119,.061,TOAST,MILK,true)
		_banked(Vector3(x,0,-.465),1.04,.779,.363,.67*j)
	_box(Vector3(0,2.921,1.019),Vector3(5.291,.215,.239),LARCH)
	_box(Vector3(0,2.931,-.941),Vector3(5.306,.248,.232),LARCH)
	_box(Vector3(0,2.181,-.398),Vector3(3.98,.178,.134),BRASS)
	_eave(5.02,2.207,3.06,.94)
	for s:float in [-1.,1.]:
		_lantern(Vector3(2.231*s,2.925,1.016),.254,.166)
		_banked(Vector3(s*2.04,0,-.46),1.246,1.54,.346,1.91*s)
	_lip(Vector3(-1.929,1.276,1.97),Vector3(1.929,1.276,1.97),Vector3.BACK*.154,14,.061,1.36)

# Low service plates beside the heat terminals. The centre is left entirely
# empty, including the floor, for the interactive model and its own marker.
func _heat_rim(center:Vector3) -> void:
	_local(center)
	for i in 12:
		var a:=TAU*i/12.
		var v:=Vector3(sin(a),0,cos(a))
		var w:=Vector3(sin(a+PI/6.),0,cos(a+PI/6.))
		var t:=Vector3.UP*.021
		var dark:=TAR if i%2==0 else DEEP
		_quad(v*.729+t,w*.729+t,w*1.014+t,v*1.014+t,dark)
		_quad(v*1.014-Vector3.UP*.022,v*1.014+t,w*1.014+t,w*1.014-Vector3.UP*.022,dark)
		_rail(v*.977+t,w*.977+t,.034,.037,BRASS)
		_rail(v*.746+t,w*.746+t,.033,.039,TIN)
		if i%2==0:
			var j:=((v+w)*.5).normalized()
			_rail(v*.871+t,j*.838+t,.063,.048,CARAMEL)
			_rail(j*.838+t,w*.871+t,.063,.048,TOAST)
		elif detail:
			for k in 3:
				var j:=v.lerp(w,.29+k*.208)
				_rail(j*.827+t,j*.946+t,.034,.036,TIN)

func _trunk(points:PackedVector3Array) -> void:
	_local(Vector3.ZERO)
	for i in points.size()-1:
		var a:=points[i]
		var b:=points[i+1]
		var along:=(b-a).normalized()
		var outward:=along.cross(Vector3.UP).normalized()
		var hip:=Vector3.UP*.018
		var offset:=outward*.132
		_quad(a+offset+hip,a-offset+hip,b-offset+hip,b+offset+hip,DEEP,TAR)
		for side:float in [-1.,1.]:
			var axis:=outward*side*.063+Vector3.UP*.034
			_rail(a+axis,b+axis,.054,.053,CARAMEL if side<0. else ROOF)
		var ties:=maxi(1,roundi(a.distance_to(b)/.768))
		for j in ties:
			var p:=a.lerp(b,float(j)/ties)+Vector3.UP*.047
			_rail(p-offset,p+offset,.058,.068,BRASS)
			if detail:
				_box(p+Vector3.UP*.039,Vector3(.066,.022,.069),ICE)
		_box(a+Vector3.UP*.038,Vector3(.227,.094,.214),TAR)

func _relief_trails() -> void:
	for p in EXCHANGERS:
		_heat_rim(p)
	_trunk(PackedVector3Array([Vector3(-9.57,0,2.1),Vector3(-11.98,0,2.1),Vector3(-13.68,0,.43),Vector3(-14.18,0,.43),Vector3(-14.18,0,2.48)]))
	_trunk(PackedVector3Array([Vector3(8.35,0,-3.79),Vector3(8.35,0,-2.14),Vector3(9.43,0,-1.06)]))
	# Small heat-exchange louvres on the rear cabin wall. The two copper
	# conduits terminate against this building, not in the middle of a path.
	xf=Transform3D(Basis(Vector3.UP,-.19), Vector3(8.7,0,2.13))*Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,-3.14))
	for i in 3:
		var x:float=(i-1)*.988
		_box(Vector3(x,1.42,.035),Vector3(.859,1.316,.11),LARCH)
		_rect(Vector3(x,1.42,.104),.729,1.088,Color("be623c"),MILK,true)
		for k in 6:
			_box(Vector3(x,1.002+k*.177,.138),Vector3(.816,.089,.075),TAR)
	_box(Vector3(0,.616,.148),Vector3(3.096,.166,.133),BRASS)
	_box(Vector3(0,2.147,.069),Vector3(3.329,.117,.247),LARCH)
	_lip(Vector3(-1.67,2.223,.066),Vector3(1.67,2.223,.066),Vector3.BACK*.176,14,.081,2.78)
	for s:float in [-1.,1.]:
		_rail(Vector3(s*.271,.62,.162),Vector3(s*.271,.013,.162),.131,.134,BRASS)
		_box(Vector3(s*.271,.282,.162),Vector3(.24,.086,.221),ROOF)
	# Ground the pre-existing slotted crossing and give the spine an edge.
	_local(Vector3.ZERO)
	for side:float in [-1.,1.]:
		_box(Vector3(side*11.267,.001,5.247),Vector3(18.813,.021,.946),DEEP)
		for t:float in [-1.,1.]:
			_box(Vector3(side*11.257,.019,5.247+t*.49),Vector3(18.784,.051,.071),ROOF)
		for j in 13:
			var x:float=side*(2.5+j*1.48)
			_box(Vector3(x,.035,4.807),Vector3(1.18,.052,.082),BRASS if j%3==0 else TIN)
			if detail:
				for k:float in [-1.,1.]:
					_box(Vector3(x+k*.557,.056,5.593),Vector3(.065,.024,.072),TIN)
		# Break rails at the crosswalk to keep the route readable.
		for ends in [Vector2(5.82,11.93),Vector2(-16.24,4.661)]:
			var mid:float=(ends.x+ends.y)*.5
			_box(Vector3(side*1.736,.001,mid),Vector3(.111,.032,ends.y-ends.x),TAR)
			_box(Vector3(side*1.82,.017,mid),Vector3(.036,.045,ends.y-ends.x),BRASS)
		for i in 9:
			var z:float=10.72-i*2.79
			_box(Vector3(1.756*side,.043,z),Vector3(.212,.064,.115),GOLD)


# An asymmetric ridge line, broad upwind surface and steep lee side. The
# crest breaks toward the ends; both ends and both toes close below ground.
func _dune(a:Vector3,b:Vector3,w:float,h:float,phase:float) -> void:
	var side:=(b-a).normalized().cross(Vector3.UP)
	var count:=12 if detail else 8
	var prev:=PackedVector3Array()
	var hues:=[Color("60829d"),Color("97b4ca"),Color("d4e4ed"),Color("b1cada"),Color("7796af"),Color("53748e")]
	for j in count+1:
		var t:=float(j)/count
		var swell:=maxf(0.,sin(PI*t))
		var size:float=sqrt(swell)*w
		var p:=a.lerp(b,t)+side*(.138*w*sin(phase+t*6.))
		var y:float=swell*h*(.89+.137*sin(phase+t*7.12)+.067*cos(phase+t*19.7))
		var top:=p+side*(size*(.15+.16*cos(phase+t*7.)))
		var edge:=PackedVector3Array([
			p-side*(size+.06)-Vector3.UP*.044,
			p-side*size*.61+Vector3.UP*(y*.58-.013),
			top+Vector3.UP*(y-.016),
			top+side*size*.22+Vector3.UP*(y*.914-.024),
			p+side*size*.613+Vector3.UP*(y*.421-.025),
			p+side*(size*.954+.06)-Vector3.UP*.047])
		if j>0:
			for k in 5: winter.face(prev[k],prev[k+1],edge[k+1],edge[k],hues[k],hues[k+1])
		prev=edge

func _drift_field() -> void:
	_local(Vector3.ZERO)
	# Root the older fir islands in the eastern ice face, down to the
	# contour toe, before laying the compacted wind streaks across it.
	const BOOTS:=[
		Vector4(14.71,2.93,-11.3,1.22),Vector4(15.36,3.83,-9.64,1.19),
		Vector4(15.46,3.12,-12.57,1.32),Vector4(18.22,3.45,-5.54,1.34),
		Vector4(20.20,3.97,-3.98,1.43),Vector4(21.95,2.93,-1.75,1.49),
		Vector4(23.34,2.94,1.19,1.45),Vector4(23.39,3.15,3.62,1.44),
		Vector4(23.13,2.45,5.44,1.16),Vector4(-16.76,2.49,-14.32,1.19),
		Vector4(-16.66,2.70,-15.59,1.22),Vector4(-17.41,2.06,-12.12,1.11),
		Vector4(-9.37,3.98,-28.80,1.26),Vector4(-7.06,3.38,-28.51,1.28)]
	for i in BOOTS.size():
		var v:Vector4=BOOTS[i]
		var at:=Vector3(v.x,0,v.z)
		var prev:=PackedVector3Array()
		for j in 9:
			var a:=TAU*j/8.
			var dir:=Vector3(sin(a),0,cos(a))
			var k:=v.w*(.91+.079*sin(i*1.22+a*2.83))
			var ridge:=at+Vector3.UP*(v.y-.13)
			var shape:=PackedVector3Array([
				at+dir*(v.w*1.29)-Vector3.UP*.179,
				at+dir*k+Vector3.UP*v.y*.48,
				ridge+dir*k*.781-Vector3.UP*(.33+.13*sin(i+a*2.)),
				ridge+dir*k*.743, ridge+Vector3.UP*.169])
			if j:
				winter.face(prev[0],prev[1],shape[1],shape[0],DEEP,TIN)
				winter.face(prev[1],prev[2],shape[2],shape[1],TIN,GLAZE)
				winter.face(prev[2],prev[3],shape[3],shape[2],SHADE,ICE)
				winter.tri(prev[3],shape[4],shape[3],SHADE,ICE)
			prev=shape
	for i in 2:
		var s:float=-1. if i==0 else 1.
		_dune(Vector3(s*2.02,0,9.17),Vector3(s*3.48,0,6.17),.54,.18,2.37*s)
		_dune(Vector3(s*4.85,0,4.23),Vector3(s*3.73,0,.39),.72,.24,1.31*s)
		_dune(Vector3(s*3.61,0,-2.14),Vector3(s*3.69,0,-6.27),.767,.27,2.39*s)
		_dune(Vector3(s*5.916,0,-5.73),Vector3(s*7.11,0,-9.76),.694,.176,3.79*s)
		_dune(Vector3(s*11.116,0,-13.21),Vector3(s*10.83,0,-19.16),.927,.461,1.52*s)
		_dune(Vector3(s*4.61,0,-16.),Vector3(s*7.62,0,-15.59),.683,.338,2.98*s)
		_dune(Vector3(s*4.68,0,-19.29),Vector3(s*8.46,0,-19.79),1.24,.39,1.8*s)
	_dune(Vector3(7.76,0,-28.91),Vector3(-6.34,0,-26.44),1.5,1.13,5.12)
	_dune(Vector3(10.47,0,-26.97),Vector3(3.21,0,-27.14),1.33,.64,2.38)
	_dune(Vector3(-16.84,0,-25.34),Vector3(-5.96,0,-26.69),1.238,.756,.345)
	_dune(Vector3(-14.76,0,-16.64),Vector3(-15.53,0,-10.65),1.437,.842,3.44)
	_dune(Vector3(-10.57,0,-8.13),Vector3(-13.49,0,-3.68),.94,.39,4.61)
	_dune(Vector3(-14.79,0,9.58),Vector3(-19.88,0,7.21),1.31,.739,4.323)
	_dune(Vector3(12.58,0,-8.54),Vector3(17.16,0,-4.41),1.256,.66,.472)
	_dune(Vector3(18.37,0,-21.21),Vector3(19.95,0,-27.51),1.37,.825,3.217)
	_dune(Vector3(8.18,0,10.82),Vector3(14.24,0,8.29),1.413,.519,1.182)

