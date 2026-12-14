extends RefCounted

# Lumoria: the rain orchard. All parts stay in the local coordinates of
# Expedition.ground; the surface is triangular, not a continuous height field.
# One indexed opaque draw per cullable group. No lights or processing nodes.
const UP := Vector3.UP
const PROGRAM := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform float wind = 1.;
void vertex(){
	// Only the blade tips have non-zero displacement weights. Woody joints,
	// wet cobbles, and the bases of every blade are welded to their supports.
	float wave=sin(TIME*1.14+VERTEX.x*.92+VERTEX.z*.77+VERTEX.y*.61)*wind*COLOR.a;
	VERTEX.xz+=wave*vec2(.045,.018);
}
void fragment(){
	vec3 c=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
	float lichen=clamp((texture(patina,UV).r-.84)*3.3+.64,.03,1.);
	float shine=UV2.y;
	if(shine>1.){
		shine-=1.;
		float span=abs(UV.x);
		float rib=sin((UV.y-span*.21)*40.);
		float narrow=1.-smoothstep(.0,.105,span);
		float footprint=max(fwidth(UV.y),fwidth(UV.x));
		float soft=1.-smoothstep(.035,.18,footprint);
		c*=.83+.24*lichen+.12*span+soft*(.061*rib+.24*narrow);
	}
	ALBEDO=c*mix(.61+lichen*.53,1.,max(min(1.,UV2.x),step(1.,UV2.y)*.65));
	ROUGHNESS=mix(.82,.31,shine);
	SPECULAR=.24+shine*.18;
	EMISSION=c*UV2.x;
}
"""
var positions:=PackedVector3Array()
var normals:=PackedVector3Array()
var paint:=PackedColorArray()
var grain:=PackedVector2Array()
var finish:=PackedVector2Array()
var faces:=PackedInt32Array()
var texture: ShaderMaterial
var quality:=1
var rng:=RandomNumberGenerator.new()
var holder:Node3D
var triangles:=0

static func decorate(parent: Node3D, quality: int) -> void:
	if parent.has_node("LumoriaRainOrchard"): return
	var garden=new()
	garden._build(parent,clampi(quality,0,2))

func _build(parent:Node3D, q:int)->void:
	quality=q
	holder=Node3D.new()
	holder.name="LumoriaRainOrchard"
	parent.add_child(holder)
	rng.seed=12371
	var shader:=Shader.new()
	shader.code=PROGRAM
	texture=ShaderMaterial.new()
	texture.resource_name="Wet boughs, porcelain glow and leaf lacquer"
	texture.shader=shader
	texture.set_shader_parameter("patina",load("res://portal_surfaces/textures/field_finish/stone_tone.png"))
	texture.set_shader_parameter("wind",0.0 if quality==0 else 1.0)
	_arrange()
	holder.set_meta("triangles",triangles)

func _seal(label:String)->void:
	if faces.is_empty():return
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=paint
	data[Mesh.ARRAY_TEX_UV]=grain
	data[Mesh.ARRAY_TEX_UV2]=finish
	data[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	triangles+=faces.size()/3
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=texture
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=.08
	holder.add_child(node)
	positions=PackedVector3Array()
	normals=PackedVector3Array()
	paint=PackedColorArray()
	grain=PackedVector2Array()
	finish=PackedVector2Array()
	faces=PackedInt32Array()

func _v(p:Vector3,n:Vector3,c:Color,glow:float=0.,wet:float=.36,sway:float=0.)->int:
	var index:=positions.size()
	positions.append(p)
	normals.append(n)
	c.a=sway
	paint.append(c)
	grain.append(Vector2(p.x*.62-p.z*.44,p.y*.84+p.z*.51))
	finish.append(Vector2(glow,wet))
	return index

func _tri(a:int,b:int,c:int)->void:
	faces.append(a)
	faces.append(b)
	faces.append(c)

func _quad(a:int,b:int,c:int,d:int)->void:
	_tri(a,b,c)
	_tri(a,c,d)

static func _height(x:float,z:float)->float:
	return .27*sin(x*.53)*cos(z*.34)+.18*sin(z*.56)+.1*cos(x*.61+z*.46)

static func _ground(x:float,z:float)->Vector3:
	var gx:=floorf(x)
	var gz:=floorf(z)
	var a:=x-gx
	var b:=z-gz
	var h:=_height(gx,gz)*(1.-maxf(a,b))+_height(gx+1.,gz+1.)*minf(a,b)
	h+=_height(gx+1.,gz)*(a-b) if a>b else _height(gx,gz+1.)*(b-a)
	return Vector3(x,h,z)

static func _rad(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

# Open sweep. Parallel transport prevents twists on bent trunks or tendrils.
func _branch(path:Array, radii:Array, low:Color, high:Color, sides:int=6, glow:float=0., grooved:bool=false)->void:
	var across:=Vector3.ZERO
	var index:=positions.size()
	for i in path.size():
		var p:Vector3=path[i]
		var span:Vector3=path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]
		var axis:=span.normalized()
		if i==0:across=Vector3.RIGHT if absf(axis.x)<.84 else Vector3.FORWARD
		across=(across-across.dot(axis)*axis).normalized()
		var second:=across.cross(axis)
		var t:=float(i)/(path.size()-1)
		var shade:=low.lerp(high,t)
		var r:float=radii[i]
		for s in sides:
			var a:=TAU*float(s)/sides
			var n:=across*cos(a)+second*sin(a)
			var bark:=1.0 if not grooved else (1.1 if s%2==0 else .7)
			_v(p+n*r*(.91+.09*bark),n,shade*bark,glow,.37)
			if i:
				var previous:=index+(i-1)*sides
				var j:=(s+1)%sides
				_quad(previous+s,previous+j,previous+j+sides,previous+s+sides)

# A ribbed, gently folded blade. The normal and pigment both change along
# the central keel, so the two sides catch the existing sun differently.
func _blade(p:Vector3,d:Vector3,face:Vector3,w:float,bow:float,base:Color,rim:Color,emit:float=0.,sway:float=.62)->void:
	var direction:=d.normalized()
	var across:=face.cross(direction).normalized()
	var n:=direction.cross(across)
	var i:=_v(p,n,base,emit*.38,1.62)
	grain[i]=Vector2(0,0)
	for row in 2:
		var t:=.32 if row==0 else .69
		var m:=p+d*t+n*bow*(.9 if row==0 else .76)
		var aim:=(n+direction*(-.36 if row==0 else .29)*signf(bow)).normalized()
		var color:=base.lerp(rim,t)
		var r:=w*(.8 if row==0 else 1.)
		var offset:=across*r
		_v(m-offset,(aim-across*.35).normalized(),color*.88,emit*t,1.64,sway*t)
		grain[-1]=Vector2(-1,t)
		_v(m+n*r*.33,aim,color.lightened(.11),emit*t*1.14,1.91,sway*t)
		grain[-1]=Vector2(0,t)
		_v(m+offset,(aim+across*.39).normalized(),color,emit*t,1.72,sway*t)
		grain[-1]=Vector2(1,t)
	_v(p+d,(n+direction*.46*signf(bow)).normalized(),rim,emit,1.79,sway)
	grain[-1]=Vector2(0,1)
	_tri(i,i+2,i+1)
	_tri(i,i+3,i+2)
	_quad(i+1,i+2,i+5,i+4)
	_quad(i+2,i+3,i+6,i+5)
	_tri(i+4,i+5,i+7)
	_tri(i+5,i+6,i+7)

# Closed faceted teardrop, from seed pebble to pendant of nectar.
func _dew(p:Vector3,r:float,h:float,base:Color,tip:Color,emit:float)->void:
	var count:=5 if quality>0 else 4
	var b:=_v(p-UP*h*.4,-UP,tip,emit,.93)
	var apex:=_v(p+UP*h*.6,UP,base,emit*.34,.57)
	for s in count:
		var d:=_rad(TAU*float(s)/count)
		_v(p+d*r-UP*h*.12,(d-UP*.16).normalized(),tip.lerp(base,.22),emit*.79,.94)
	for s in count:
		var a:=b+2+s
		var c:=b+2+(s+1)%count
		_tri(b,c,a)
		_tri(apex,a,c)

func _blossom(p:Vector3,r:float,face:Vector3,tone:Color,edge:Color,detailed:bool=false)->void:
	var n:=face.normalized()
	var u:=Vector3.RIGHT.cross(n).normalized()
	var v:=n.cross(u)
	var petals:=9 if detailed else 5
	var rot:=rng.randf_range(-.24,.24)
	for i in petals:
		var a:=TAU*float(i)/petals+rot
		var d:=u*cos(a)+v*sin(a)
		var len:=rng.randf_range(.85,1.14)*r
		_blade(p,d*len+n*len*(.26+.21*cos(a*3.)),n,
			(.275 if detailed else .41)*len,-len*.13,tone,edge, .32, minf(r,.52))
		if detailed:
			d=u*cos(a+PI/petals)+v*sin(a+PI/petals)
			_blade(p-n*r*.11,d*r*1.33-n*r*.29,n,r*.25,-r*.09,Color("102638"),Color("347761"),.15,.42)
			_blade(p+n*r*.06,d*r*.59+n*r*.57,n,r*.18,-r*.1,Color("da552e"),Color("fbd281"),.52,.23)
			var end:=p+d*r*.28+n*r*.48
			_dew(end,r*.052,r*.126,Color("ef854a"),Color("ffed92"),.71)
	_dew(p+n*r*.23,r*.255,r*.59,Color("f38043"),Color("ffe574"),.69)

func _leaves(p:Vector3,r:float,count:int,hue:int=0)->void:
	var phase:=rng.randf_range(0.,TAU)
	var low:Color=[Color("123c33"),Color("133645"),Color("3c3734")][hue]
	var top:Color=[Color("9abd52"),Color("5eb196"),Color("f5b04c")][hue]
	for i in count:
		var a:=phase+float(i)*2.39996
		var reach:=r*rng.randf_range(.65,1.04)
		var d:=_rad(a)
		var length:=reach*(.52 if i%3==0 else .91)
		var h:=reach*(1.07 if i%3==0 else rng.randf_range(.34,.7))
		var norm:=(UP-d*.29+_rad(a+PI*.5)*.24).normalized()
		_blade(p,d*length+UP*h,norm,reach*rng.randf_range(.115,.224),reach*.242,low,top*rng.randf_range(.74,1.),.105,.67)

func _fringe(p:Vector3,h:float,c:Color,tip:Color)->void:
	var fall:=-UP*h
	var m:=p+fall*.47+Vector3(.048,0,.026)
	var end:=p+fall
	_branch([p,m,end],[.035,.024,.009],Color("234334"),Color("869957"),3)
	var count:=5 if quality==0 else 8
	for i in count:
		var t:=(i+.25)/count
		var base:=p.lerp(m,t*2.) if t<.5 else m.lerp(end,(t-.5)*2.)
		var d:=_rad(i*2.39)
		var r:=minf(.45,h*.4)*(1.12-.63*t)
		var bloom:=Color("35634a").lerp(c,t)
		_blade(base,(d*.52-UP)*r,(d+Vector3.BACK*.53).normalized(),r*.26,r*.1,bloom,tip,.21+t*.12,.43)
	_dew(end,.059,.175,c,tip,.65)

func _ridge(p:Vector3,size:Vector3,low:Color,top:Color,sides:int=7)->void:
	var start:=positions.size()
	var yaw:=rng.randf_range(.0,.71)
	var tilt:=_rad(yaw*8.)*.093
	for row in 3:
		for i in sides:
			var a:=TAU*float(i)/sides+yaw
			var d:=_rad(a)
			var r:float=[.87,1.,.75][row]*(.95+.105*sin(3.*a+1.6))
			var h:float=[-.67,.4,.82][row]+.12*sin(2.*a)
			var n:Vector3=(d+UP*[-.04,.24,.87][row]).normalized()
			var tone:=low.lerp(top,[.0,.38,.82][row])*(.94+.157*cos(a*4.))
			_v(p+(d*r+UP*h+tilt*h)*size,n,tone,0.,.77)
			if row:
				var k:=start+sides*(row-1)
				var j:=(i+1)%sides
				_quad(k+i,k+j,k+j+sides,k+i+sides)
	var apex:=_v(p+(tilt+UP)*size,UP,top,0.,.47)
	for i in sides:
		_tri(apex,start+sides*2+i,start+sides*2+(i+1)%sides)

# The cap, gill and stem islands in Mushroom_Common are separate. Reuse
# the original hand-painted atlas and each original batch. No source mesh,
# texture, shared shader or pickup is modified.
const MUSHROOM := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 velvet : source_color;
uniform vec3 flush : source_color;
varying float vertical;

void vertex(){
	vertical=NORMAL.y;

}
void fragment(){
	vec3 tex=texture(skin,UV).rgb;
	vec3 c;
	float e=0.;
	if(UV.x>.82){
		float filament=sin(UV.x*586.+sin(UV.y*26.)*.6);
		c=mix(flush*.48,vec3(.71,.57,.45),smoothstep(.0,.36,UV.y))*(.92+filament*.067);
		c*=.47+tex*.61;
	}else if(vertical<-.26){
		float pleat=clamp((tex.r-.17)*3.1,.07,1.);
		c=mix(velvet*.65,flush,.23+pleat*.59);
		e=.15+.28*pleat;
	}else{
		vec2 local=(UV-vec2(.346,.276))*8.;
		float radial=length(local);
		vec2 sample_at=local*5.73+vec2(sin(local.y*6.),sin(local.x*4.))*.21;
		vec2 id=floor(sample_at);
		vec2 rand=fract(sin(mat2(vec2(17.,83.),vec2(61.,27.))*id)*4133.51);
		vec2 f=fract(sample_at)-.21-rand*.58;
		float dist=length(f);
		float aa=clamp(fwidth(sample_at.x)+fwidth(sample_at.y),.015,.38);
		float dot_r=.045+.145*rand.x*rand.y;
		float fleck=(1.-smoothstep(dot_r-aa*.43,dot_r+aa*.43,dist))*smoothstep(.25,.68,rand.y);
		float edge=smoothstep(.72,1.01,radial);
		c=velvet*(.48+.68*tex.r+.19*vertical);
		c=mix(c,flush,.08+edge*.69);
		c=mix(c,vec3(.99,.88,.69),fleck*.86);
		e=edge*.17+fleck*.22;
	}
	ALBEDO=c;
	ROUGHNESS=.42+.17*(1.-tex.r);
	SPECULAR=.32;
	EMISSION=c*e;
}
"""
func _mushrooms(parent:Node3D)->void:
	var shader:=Shader.new()
	shader.code=MUSHROOM
	var finish_by_tint:={}
	var palette:={
		"9761b7":["683d85","e39db1"],"ce6096":["9b2954","de8051"],
		"d19676":["b45936","ffdd6e"],"b9709d":["be496e","ffab88"],"9c79bc":["693a90","f493a3"]
	}
	var pieces:=0
	var groups:=[parent.get_child(0),parent.get_node_or_null("WorldAtlas/Landmark1")]
	for group in groups:
		if not group:continue
		for node in group.get_children():
			if not (node is MeshInstance3D or node is MultiMeshInstance3D):continue
			var source:=node.material_override as StandardMaterial3D
			if not source or not source.albedo_texture:continue
			var key:=source.albedo_color.to_html(false)
			if not palette.has(key) or not source.albedo_texture.resource_path.ends_with("/Mushrooms.png"):continue
			if not finish_by_tint.has(key):
				var m:=ShaderMaterial.new()
				m.shader=shader
				m.resource_name="Nectar bolete · "+key
				m.set_shader_parameter("skin",source.albedo_texture)
				m.set_shader_parameter("velvet",Color(palette[key][0]))
				m.set_shader_parameter("flush",Color(palette[key][1]))
				finish_by_tint[key]=m
			node.material_override=finish_by_tint[key]
			pieces+=node.multimesh.instance_count if node is MultiMeshInstance3D else 1
	holder.set_meta("mushroom_clusters",pieces)

# Two trunks take root against the outside faces of the existing gate piers.
# They gather above (not across) the lock. The old circular glyph stays clear.
func _living_lintel()->void:
	var bark:=Color("32242d")
	var moss:=Color("6d8d47")
	for side in [-1.,1.]:
		var root:=_ground(side*2.7,-6.91)
		var track:=[
			root-UP*.31,Vector3(side*2.9,.95,-6.65),Vector3(side*2.79,1.82,-6.41),
			Vector3(side*2.96,2.77,-6.66),Vector3(side*2.66,3.8,-7.01),
			Vector3(side*2.45,4.59,-6.81),Vector3(side*1.53,4.94,-6.86),
			Vector3(side*.7,5.6,-7.17),Vector3(.0,6.17,-6.86)]
		_branch(track,[.36,.21,.176,.22,.33,.32,.27,.198,.16],bark,moss,8,0.,true)
		var wrap:=[]
		var radii:=[]
		for j in 17:
			var a:float=j*.76*side
			var t:=float(j)/2.
			var p:Vector3=track[floori(t)].lerp(track[mini(8,floori(t)+1)],fmod(t,1.))
			var v:=p+_rad(a)*(.19+.067*maxf(0.,2.-absf(5.-t)))
			wrap.append(v)
			radii.append(.055+.02*cos(j*.38))
			if j%2==0 and j>0:_leaves(v,.34+.21*sin(j*.47)*side,3,int(j%3 in [0,1]))
		_branch(wrap,radii,Color("3e5740"),Color("c99c5f"),5)
		var bough:=[track[4],Vector3(side*3.36,4.74,-6.95),Vector3(side*4.12,5.21,-6.89),
			Vector3(side*5.31,5.55,-6.77),Vector3(side*6.66,6.32,-6.87)]
		_branch(bough,[.26,.24,.21,.148,.037],bark,Color("ad9250"),7,0.,true)
		var curl:=[]
		var sizes:=[]
		for j in 13:
			var t:=float(j)/12.
			var a:float=-PI*.57+TAU*t*.97
			var r:float=1.33-1.11*t
			curl.append(Vector3(side*(2.27+r*cos(a)),5.86+r*sin(a),-6.75+.23*sin(t*PI)))
			sizes.append(.19-.143*t)
		_branch(curl,sizes,Color("415632"),Color("dbac55"),6,0.,true)
		_dew(curl.back(),.124,.35,Color("ff923f"),Color("fffaaf"),.7)
		for j in range(1,5):
			var anchor:Vector3=bough[j]
			_leaves(anchor,1.36+.44*cos(j*2.7),7+quality,1 if j%2==0 else 0)
			_fringe(anchor,.88+.81*absf(sin(j*.96+side)),Color("aa498c"),Color("ffb29c"))
		for j in [2,4,7,9]:
			var anchor:Vector3=curl[j]
			_leaves(anchor,.61+.43*sin(j*.33),4+quality,j%2)
		for j in [5,6]:
			_fringe(track[j],1.28 if j==5 else .92,Color("755498"),Color("f7baff"))
		_blade(curl[3],Vector3(side*1.45,.69,-.13),Vector3.BACK,.29,.26,Color("23544a"),Color("72c478"),.2)
		_leaves(root,.94,7,1)
		_blooming_cluster(root+Vector3(side*.36,.02,.15),.62)
		for j in 2:
			var v:=Vector3(side*(3.52+j*.26),0.,-6.79+.86*j)
			_branch([root+UP*.45,root+Vector3(side*.46,.21,.32*j),_ground(v.x,v.z)-UP*.076],[.19,.11,.025],bark,moss,6)
	# A gilded, orchid-like seed crown. Its radial silhouette is different
	# from the portals, and the colour repeats in the lower blossoms.
	_blossom(Vector3(0,6.13,-6.65),1.52,Vector3(.11,-.28,1.),Color("9a153b"),Color("ff9455"),true)
	_blossom(Vector3(.09,6.08,-7.15),1.03,Vector3(-.2,-.26,-1.),Color("82437c"),Color("ffac8c"))
	_seal("OrchidCanopy")

func _blooming_cluster(p:Vector3,r:float)->void:
	var count:=3 if quality else 2
	for i in count:
		var d:=_rad(i*2.398+.52)
		var tip:=p+d*r*.32+UP*r*(1.17-.19*i)
		_branch([p-UP*.072,tip-d*.08-UP*.1,tip],[.019,.016,.009],Color("1c3937"),Color("a7ad45"),3)
		_blossom(tip,r*(.265 if i==0 else .19),UP*.8+d*.65,Color("dc5444"),Color("ffd678"))

# Glancing light across a shallow, uneven bed of stepping stones.
# Each profile is sunk into its *triangle* even in the rolling northern grove.
func _bank(x:float,z:float,r:float,flora:int)->void:
	var p:=_ground(x,z)
	var k:=rng.randf_range(.62,1.)
	_ridge(p,Vector3(r*.49,r*.32,r*.39),Color("22322e"),Color("73906f")*k,6)
	_leaves(p-UP*.024,r,5+quality,flora%2)
	_leaves(p+Vector3(.17,-.047,.18)*r,r*.71,3,1)
	if flora==2:
		_blooming_cluster(p+Vector3(.17,0,.03)*r,r*.65)
	if quality>0 and flora!=2:
		for i in 3:
			var offset:=_rad(i*2.91+z)*r*.49
			var q:=_ground(x+offset.x,z+offset.z)
			_dew(q+UP*.046,.106,.166,Color("496254"),Color("314344"),0.)

func _trail()->void:
	for row in [
		[-1.42,7.36,.69,2],[1.84,7.13,.91,1],[-2.8,7.82,.81,1],[2.46,6.71,.86,2],
		[-3.14,5.73,1.02,0],[-1.37,4.48,.57,1],[1.37,3.66,.47,0],
		[-2.08,2.9,.71,2],[2.38,1.94,.97,1],[-2.94,1.33,1.12,0],
		[-1.55,-.49,.62,1],[1.75,-.43,.5,2],[-2.31,-1.33,.66,0],
		[3.54,-1.3,1.22,0],[-3.69,-3.23,.83,1],[2.27,-3.87,.63,0],
		[-2.34,-5.56,.74,2],[3.1,-5.11,.75,1]]:
		_bank(row[0],row[1],row[2],row[3])
	for i in 24:
		var z:=8.17-i*.535
		var x:=sin(z*.66)*-.27+(.92+.43*rng.randf())*(-1. if i%2 else 1.)
		var p:=_ground(x,z)
		var r:=rng.randf_range(.09,.26)
		_ridge(p-UP*.012,Vector3(r,r*.43,r*.76),Color("31392e"),Color("a1a074")*.88,5)
		if quality>0:
			for j in 3:
				var pos:=_ground(x+rng.randf_range(-.26,.26),z+rng.randf_range(-.26,.26))
				var d:=_rad(rng.randf_range(.0,TAU))*.11
				var offset:=UP*.018
				_blade(pos+offset,_ground(pos.x+d.x,pos.z+d.z)-pos,UP,.043,.018,Color("936739"),Color("eabf6c"),0.,0.)
	_seal("TrailUnderstory")

func _arrange()->void:
	var post:=holder.get_parent().get_node_or_null("WorldAtlas/TrailDirections0") as Node3D
	if post and post.find_children("*","CollisionObject3D",true,false).is_empty():
		# The original sign was cut off at the near left of the arrival view.
		# Keep both forks and all deposits clear, and only move the visual prop.
		post.position=_ground(-3.64,4.42)-UP*.032
		post.rotation.y=.27
	_mushrooms(holder.get_parent())
	_dapple(holder.get_parent())
	_living_lintel()
	_trail()
	_grotto(Vector3(-19.,_height(-19.,-1.7),-2.72),.376341,2.65,true)
	_grotto(Vector3(-7.6,0.,-11.86),.24,2.7,false)
	_lamp_garden()
	_northern_grove()

# Only local render data changes. Keep the 1K forest material, UVs,
# topology, normals and the original trimesh collision at the same positions.
# Reuse one value per integer sample shared by adjacent triangles.
func _dapple(level:Node3D)->void:
	for child in level.get_children():
		if not child is MeshInstance3D or not child.mesh is ArrayMesh:continue
		if not child.material_override or not child.material_override.resource_path.ends_with("/lumoria_ground.tres"):continue
		var data:Array=child.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		if points.size()!=colors.size() or child.mesh.get_surface_count()!=1:continue
		var field:=PackedFloat32Array()
		field.resize(49*47)
		for tree in [
			Vector3(-6,3,9),Vector3(5,3,7),Vector3(9,3.8,1),Vector3(-5,3,0),
			Vector3(6,4,-6),Vector3(-9,3,-9),Vector3(-3,3,-13),Vector3(10,4,-12),
			Vector3(-10,3,3),Vector3(9,3,10),Vector3(4,3,-1),Vector3(-4,3,-6),
			Vector3(8,3,-9),Vector3(-8,3,-14),Vector3(-19,4.7,-2),Vector3(18,4,-2),
			Vector3(-9.5,4,-24),Vector3(9.7,4.8,-23),Vector3(0,4.9,-7),
			Vector3(-2,1.9,7),Vector3(2,1.9,7),Vector3(-2,1.9,3),Vector3(2,1.9,2),
			Vector3(-1,5.3,-26),Vector3(4,2.1,-16),Vector3(-12,2.8,-5)]:
			var radius:=ceili(tree.y)
			for ix in range(maxi(-24,roundi(tree.x)-radius),mini(25,roundi(tree.x)+radius+1)):
				for iz in range(maxi(-31,roundi(tree.z)-radius),mini(16,roundi(tree.z)+radius+1)):
					var idx:=(iz+31)*49+(ix+24)
					var dist:=Vector2(ix-tree.x,iz-tree.z).length()
					field[idx]=maxf(field[idx],1.-smoothstep(.0,tree.y,dist))
		var grid:={}
		for i in points.size():
			var p:=points[i]
			var key:=int(p.x)+24+(int(p.z)+31)*49
			if key<0 or key>=field.size():continue
			if not grid.has(key):
				var center:=absf(p.x+sin(p.z*.42)*.55)
				var light:=sin(1.7*p.x+.47*p.z)*cos(p.z*1.12-.43*p.x)
				var soil:=smoothstep(.05,1.79,center) if p.z>-15. else .83
				var shade:=.99-.11*soil+light*.093-field[key]*.37
				var c:=colors[i]*Color(shade*.95,shade*.97,shade+.024)
				# A broken path of warm ochre through cooler shaded moss.
				var path_distance:=center
				if p.z< -15.:
					path_distance=absf(absf(p.x)-(absf(p.z)-15.)*.99)
				elif absf(p.x)>4.4:
					path_distance=absf(p.z-1.6-.42*sin(p.x*.9))
				var track:=(1.-smoothstep(.1,1.7,path_distance))
				if p.z<9.: c=c.lerp(Color("be9b58")*shade,.59*track)
				# A moist low hollow leading from the waterfall to the west bank.
				if p.z> -13. and p.z<4.2:
					var river:=absf(p.x+8.23+sin(p.z*.41)*.97)
					var wet:=1.-smoothstep(.08,1.78,river)
					c=c.lerp(Color("174543"),.61*wet)
				c.a=1.
				grid[key]=c
			colors[i]=grid[key]
		data[Mesh.ARRAY_COLOR]=colors
		var local:=ArrayMesh.new()
		local.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		child.mesh=local
		holder.set_meta("ground_samples",grid.size())
		return

func _lily_pad(p:Vector3,w:float,an:float,flower:bool)->void:
	var hub:=_v(p,UP,Color("28493a"),0.,.77)
	for i in 11:
		var t:=an+.13+i*(TAU-.29)/10.
		var dir:=_rad(t)
		var edge:=p+dir*w*(.99+.088*sin(t*3.1))+UP*.012
		var cur:=_v(edge,(UP+dir*.1).normalized(),Color("699453")*(.78+.12*cos(t*5.)),.03,.86)
		if i>0:_tri(hub,cur-1,cur)
	if flower:_blossom(p+UP*.016,w*.71,UP,Color("a14c79"),Color("ffe2ee"))

# All stones sit below the existing floating rear ledge, behind the actual
# waterfall sheets or against the edges of the existing water basins.
func _grotto(p:Vector3,spring_height:float,width:float,deep:bool)->void:
	var wet:=Color("152e32")
	var moss:=Color("618355")
	var name:="Moonwater" if deep else "UpperCascade"
	for j in range(-3,4):
		var x:float=p.x+j*width*.3
		var z:=p.z-(1.14 if deep else .8)+.06*sin(j)
		var bottom:=_ground(x,z)-UP*.39
		var h:=2.03+.25*cos(j*.63) if deep else 1.41+.36*cos(j*.7)
		_ridge(bottom,Vector3(.92,h,1.02),wet,moss,8)
		if j==0 or abs(j)==1:continue
		var side:=signf(j)
		var outcrop:=_ground(p.x+side*(width*.69+.32*(absi(j)-2)),p.z+.05)
		_ridge(outcrop,Vector3(.68,1.66+.21*sin(j),.73),wet,Color("547565"))
		_leaves(outcrop+UP*.84,.76,5,0)
		if absi(j)==2:
			var origin:=p+Vector3(side*1.78,2.97,.14)
			var join:=p+Vector3(side*1.28,3.23,.09)
			_branch([outcrop-UP*.08,outcrop+UP*1.26,origin,join],[.197,.141,.129,.033],Color("413831"),Color("587448"),6)
			_fringe(join,.96+.26*side,Color("365a47"),Color("a7bb75"))
			_leaves(origin,.96,6,1)
	if deep:
		# Moor the fern line to a mossy cantilever rather than the air.
		_ridge(p+Vector3(0,1.24,-.58),Vector3(2.15,.84,.59),wet,moss,10)
		for j in 6:
			var shelf:=p+Vector3(-1.5+j*.6,3.16,-.084)
			_ridge(shelf,Vector3(.52,.38+.1*cos(j),.48),wet,moss,6)
			if j%2==0:_leaves(shelf+UP*.15,.78,5,j%2)
	var basin:=Vector3(p.x,spring_height,p.z+(1.34 if deep else 1.01))
	var size:=Vector2(2.26,1.52) if deep else Vector2(1.7,1.28)
	for i in 13:
		var a:=TAU*float(i)/13.+.117
		var rim:=basin+Vector3(cos(a)*size.x,.0,sin(a)*size.y)
		var bottom:=_ground(rim.x,rim.z)-UP*.135
		var r:=.43+.094*sin(a*4.2)
		var height:=maxf(.27,basin.y-bottom.y+.13+.064*cos(a*3.))
		_ridge(bottom,Vector3(r*1.4,height,r*1.16),wet,Color("58726a"),6)
		if i%3==0:_leaves(bottom+UP*(height*.64),.44,6,i%2)
	for i in 5:
		var a:=.55+i*.52
		var v:=Vector3(.66*size.x*cos(a),.018+i*.002,.54*size.y*sin(a))
		_lily_pad(basin+v,.123+absf(cos(i*1.2))*.126,a,i%2==0)
	# Broken crests and pale droplets only at the foot of the existing falls.
	for j in 20+quality*5:
		var x:=rng.randf_range(-1.27,1.27)
		var z:=p.z+rng.randf_range(.04,.61)
		var drop:=Vector3(p.x+x,basin.y+rng.randf_range(.012,.119),z)
		_dew(drop,rng.randf_range(.026,.066),rng.randf_range(.071,.189),Color("6dd1bb"),Color("ddfff4"),.34)
	_seal(name)

# Support all six lanterns at the precise ends of the old suspended rods.
func _lamp_garden()->void:
	var trunk:=Vector3(18.5,_height(18.5,-1.8),-1.8)
	for side in [-1.,1.]:
		var beam:=[trunk+Vector3(0,2.4,-.54)]
		for j in 3:
			var x:float=side*(.54+1.08*j)
			var tip:=trunk+Vector3(x,2.6+.21*absf(x),-.63)
			beam.append(tip)
			var pt:=tip-UP*.515
			_dew(tip,.076,.17,Color("713a25"),Color("e1a953"),.09)
			for i in 4:
				var d:=_rad(i*PI*.5)
				_blade(pt,d*.142-UP*.21,d,.052,.09,Color("b16528"),Color("e0a75c"),.21,.06)
		beam.append(trunk+Vector3(side*3.23,3.54,-.58))
		_branch(beam,[.174,.158,.107,.079,.031],Color("47302b"),Color("825639"),7,0.,true)
		_leaves(beam.back(),.72,7,2)
		_fringe(beam.back(),1.42,Color("b64c2c"),Color("ffb44c"))
		_blooming_cluster(_ground(trunk.x+side*2.7,-1.39),.74)
		_bank(trunk.x+side*1.3,.15,.61,0)
	_seal("LanternBoughs")

func _fern(p:Vector3,d:Vector3,h:float,reach:float,flipped:bool)->void:
	var count:=6+quality
	var across:=UP.cross(d)
	var spine:=[]
	var scale:=[]
	for i in count+1:
		var t:=float(i)/count
		var point:=p+UP*h*(1.9*t-.98*t*t)+d*reach*pow(t,1.44)
		spine.append(point)
		scale.append(.024+.14*(1.-t))
		if i<1:continue
		var len:=reach*(.18+.3*sin(PI*t))
		for sg in [-1.,1.]:
			var aim:Vector3=((across*sg+d*.47)*len+UP*(.26-t*.47)*len)
			var hue:=Color("36796c") if flipped else Color("76943b")
			_blade(point,aim,(UP+d*.31-Vector3.FORWARD*.52).normalized(),len*.234,len*.19,Color("123837"),hue.lightened(.12*t),.067,.65)
	_branch(spine,scale,Color("22322e"),Color("96af56"),5,0.,true)

func _northern_grove()->void:
	var obs:=Vector3(-9.5,_height(-9.5,-24.3),-24.3)
	for side in [-1.,1.]:
		var start:=_ground(obs.x+1.92*side,-24.61)
		_bank(start.x,start.z+.45,.82,1)
		var arc:=[start-UP*.17,start+Vector3(side*.07,.81,.19)]
		var widths:=[.169,.151]
		for i in 8:
			var a:float=.143+i*.211
			var node:=obs+Vector3(side*1.93*cos(a),1.04+sin(a)*2.1,-.38+sin(i*1.39)*.19)
			arc.append(node)
			widths.append(.128-.012*i)
			if i in [1,3,5]:_leaves(node,.71+.14*side,5,i%2)
		_branch(arc,widths,Color("4e3826"),Color("458255"),6,0.,true)
		_fringe(arc[6],.92,Color("216c54"),Color("a7db6b"))
	_blossom(obs+Vector3(0.,3.18,-.21),.62,Vector3(.31,-.17,1.),Color("792357"),Color("f39958"))
	_seal("AstrolabeIvy")
	# The terrace gains a swept skyline of royal ferns growing from the ridge.
	var root:=Vector3(9.7,_height(9.7,-23.2),-23.2)
	for side in [-1.,1.]:
		var stem:=root+Vector3(1.82*side,.23,-2.62)
		_fern(stem,Vector3(side*.8,0,-.6),4.77+side*.6,3.34,true)
		_fern(stem,-Vector3(side*.74,0,.673),3.49-side*.5,2.39,false)
		_fern(stem,Vector3(side*.57,0,.82),2.88+side*.4,2.21,true)
		var base:=_ground(9.7+side*2.75,-22.18)
		_leaves(base+UP*.04,.93,6,0)
		_blooming_cluster(base+Vector3(side*.21,0,-.04),.84)
	_seal("CrownFerns")
