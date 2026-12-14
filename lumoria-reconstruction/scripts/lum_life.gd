extends Node3D
## Only the walking layer. All motion shares a pause-aware clock. No gameplay
## RNG, lights, particle emitters, interaction targets, physics or save data.
const HOLDER := "LumoriaMoonwings"
const UP := Vector3.UP
const INK := Color("262342")
const GILT := Color("f7bb50")
const PEARL := Color("fff3cf")
const FLIGHTS := [Vector2(-1.19,6.91),Vector2(-7.96,-19.58)]
# The first entry in each group marks a single tuft; higher tiers add the
# smaller cups. No stations, signs, deposits or NPCs use these coordinates.
const TUFTS := [
	Vector2(-1.52,6.87),Vector2(-8.35,2.38),Vector2(-15.27,.05),
	Vector2(4.64,5.94),Vector2(-5.41,-8.12),Vector2(-1.95,-14.45),
	Vector2(-7.96,-18.95),Vector2(5.43,-17.07)
]
# Samaras grow near the old plane tree, alder copse and upper stream, not
# uniformly in empty sky. +X/+Z agrees with the wind in the crowns.
const GROVES := [Vector2(5.76,2.61),Vector2(-4.82,8.52),Vector2(-3.87,-16.3),Vector2(8.81,-2.14)]

# UV.x: 0 still, 1 flower hinge, ±2 wing hinge, 3 windborne key.
# UV.y: pigment transmission. MultiMesh CUSTOM.rg: phase, variation.
# All of these belong to one level-local, opaque Compatibility material.
const PROGRAM := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float flight = 0.0;
uniform vec2 feet = vec2(0., 9.34);
uniform float motion = 1.0;
varying float transmitted;
mat2 turn(float a) { return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); }
void vertex() {
	float role = abs(UV.x);
	transmitted = UV.y;
	vec3 base = MODEL_MATRIX[3].xyz;
	if (role > .5 && role < 1.5) {
		// The cup unfolds at the calyx, rooted stem and stamens stay still.
		float close_by = 1.0 - smoothstep(.72, 2.85, distance(base.xz, feet));
		float inhale = sin(flight*1.52 + INSTANCE_CUSTOM.r*6.283185);
		float opening = (.035*inhale + .60*close_by)*motion;
		vec2 radial = normalize(VERTEX.xz);
		vec2 bend = turn(-opening)*vec2(length(VERTEX.xz),VERTEX.y-.392);
		VERTEX.xz = radial*bend.x;
		VERTEX.y = .392 + bend.y;
		NORMAL = normalize(NORMAL + vec3(-radial.x,.38,-radial.y)*opening*.54);
		transmitted += .058*inhale*motion + .31*close_by;
		COLOR.rgb = mix(COLOR.rgb,vec3(.42,.93,1.),.29*close_by);
	} else if (role > 1.5 && role < 2.5) {
		// Left and right hinge on opposite edges of the thorax. Each
		// hindwing trails its forewing slightly on the downstroke.
		float side = sign(UV.x);
		float beat = flight*24.3 + base.x*.87;
		float hover = .82 + .18*sin(flight*2.7 + base.z);
		float angle = side*(.43+.75*sin(beat-2.65*VERTEX.z)*hover);
		mat2 swing = turn(angle);
		vec2 hinge = vec2(side*.006,0.);
		VERTEX.xy = hinge + swing*(VERTEX.xy-hinge);
		NORMAL.xy = swing*NORMAL.xy;
	} else if (role > 2.5) {
		float age = fract(INSTANCE_CUSTOM.r + flight*(.057+.026*INSTANCE_CUSTOM.g));
		float w = flight*1.16 + dot(base.xz,vec2(.31,.22));
		float fall = age*6.283185;
		float grow = smoothstep(0.,.11,age) * (1.-smoothstep(.85,1.,age));
		mat2 roll = turn(fall*5.+w*.75);
		VERTEX.xy = roll*VERTEX.xy;
		NORMAL.xy = roll*NORMAL.xy;
		mat2 spin = turn(fall*3.+INSTANCE_CUSTOM.g*6.283185);
		VERTEX.xz = spin*VERTEX.xz;
		NORMAL.xz = spin*NORMAL.xz;
		VERTEX *= grow;
		VERTEX += vec3(1.48*age+.19*sin(w),-.03+(1.-age)*3.95+.09*cos(w*1.5),
				.77*age+.26*cos(fall*2.+w*.34));
	}
}
void fragment() {
	vec3 c = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALBEDO = c*(1.-.44*transmitted);
	EMISSION = c*transmitted;
	ROUGHNESS = .78;
}
"""

var app
var paint := ShaderMaterial.new()
var moths: Array[MeshInstance3D] = []
var roots: Array[Vector3] = []
var flowers: MultiMeshInstance3D
var keys: MultiMeshInstance3D
var tier := 0
var quiet := false
var clock := 0.
var previous := Vector2.INF

static func attach(game,root:Node3D,q:int)->void:
	if not is_instance_valid(root) or root.has_node(HOLDER): return
	var life = new()
	life.name = HOLDER
	life.app = game
	root.add_child(life)
	life._plant(Callable(game.world,"at"),q)

static func quality(_game,root:Node3D,q:int)->void:
	var life = root.get_node_or_null(HOLDER)
	if life: life._detail(q)

func _quiet()->bool:
	return bool(app._held_quiet) or bool(app.g.settings.get("reduced_motion",false)) or bool(app.g.settings.get("reduce_motion",false))

func _detail(q:int)->void:
	tier=clampi(q,0,2)
	quiet=_quiet()
	paint.set_shader_parameter(&"motion",0. if quiet else 1.)
	flowers.multimesh.visible_instance_count = [8,13,18][tier]
	keys.multimesh.visible_instance_count = [0,11,22][tier]
	keys.visible=not quiet and tier>0
	moths[0].visible=not quiet
	moths[1].visible=not quiet and tier>0

func _plant(at:Callable,q:int)->void:
	paint.shader=Shader.new()
	paint.shader.code=PROGRAM
	paint.resource_name="Moonwings • cut silk and translucent cups"
	paint.set_shader_parameter(&"flight",0.)
	flowers=_batch("BlueCups",_cup(),18,.16)
	keys=_batch("SycamoreKeys",_key(),22,4.7)
	var rng:=RandomNumberGenerator.new()
	rng.seed=18091
	for i in 18:
		var p:Vector2=TUFTS[i%TUFTS.size()]
		if i>=8:
			p += Vector2.from_angle(2.77*i)*(.23 if i<16 else .37)
		var origin:Vector3=at.call(p.x,p.y)
		_place(flowers,i,origin,rng.randf_range(.91,1.14) if i<8 else rng.randf_range(.65,.89),rng)
	for i in 22:
		var p:Vector2=GROVES[i%4]+Vector2.from_angle(i*2.74)*rng.randf_range(.29,1.74)
		var origin:Vector3=at.call(p.x,p.y)
		_place(keys,i,origin,rng.randf_range(.76,1.24),rng)
	for i in 2:
		var m:=MeshInstance3D.new()
		m.name="DawnMoth" if i==0 else "GlassMoth"
		m.mesh=_moth(i==1)
		m.material_override=paint
		m.extra_cull_margin=.17
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end=12.8
		m.visibility_range_end_margin=1.2
		add_child(m)
		moths.append(m)
		var p:Vector2=FLIGHTS[i]
		roots.append(at.call(p.x,p.y))
		_fly(i)
	_detail(q)
	_feet()

func _batch(title:String,geometry:ArrayMesh,n:int,margin:float)->MultiMeshInstance3D:
	var b:=MultiMeshInstance3D.new()
	b.name=title
	b.multimesh=MultiMesh.new()
	b.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	# Compatibility multiplies vertex colour by the instance tint; provide
	# one explicitly rather than an unset attribute beside INSTANCE_CUSTOM.
	b.multimesh.use_colors=true
	b.multimesh.use_custom_data=true
	b.multimesh.mesh=geometry
	b.multimesh.instance_count=n
	b.material_override=paint
	b.extra_cull_margin=margin
	b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	return b

func _place(b:MultiMeshInstance3D,i:int,p:Vector3,s:float,rng:RandomNumberGenerator)->void:
	# Keep falling keys aligned to the same prevailing breeze. Their
	# individual spin is local to the mesh and cannot rotate the drift.
	var yaw:=rng.randf()*TAU
	var axes:=Basis(UP,yaw if b==flowers else 0.).scaled(Vector3.ONE*s)
	b.multimesh.set_instance_transform(i,Transform3D(axes,p))
	b.multimesh.set_instance_color(i,Color.WHITE)
	b.multimesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0.,1.))

func _feet()->void:
	var pos:Vector3=app.player.position
	var here:=Vector2(pos.x,pos.z)
	if here!=previous:
		paint.set_shader_parameter(&"feet",here)
		previous=here

func _process(dt:float)->void:
	if not is_instance_valid(app) or not app.active() or not is_visible_in_tree(): return
	if quiet!=_quiet(): _detail(tier)
	_feet()
	if quiet: return
	clock+=minf(dt,.1)
	paint.set_shader_parameter(&"flight",clock)
	for i in moths.size():
		if moths[i].visible and roots[i].distance_squared_to(app.player.position)<225.: _fly(i)

func _fly(i:int)->void:
	# Two winding loops which slow down over the cups, then climb into the
	# breeze. The tangent never goes to zero, so there is no snapping yaw.
	var t:=clock*(.82 if i==0 else .69)+1.62*i
	var u:=t+.27*sin(t)
	var hover:=1.06+.22*cos(u*1.42)+.064*sin(t*4.76)
	moths[i].position=roots[i]+Vector3(.51*sin(u),hover,.34*cos(2.*u+.45))
	moths[i].rotation=Vector3(.17*sin(u*1.42),atan2(-.51*cos(u),.68*sin(2.*u+.45)),.22*cos(2.*u))

# Compact indexed geometry. The builder is discarded immediately after mount.
class Form:
	var points:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var tags:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var role:=0.
	var light:=.06
	func v(p:Vector3,c:Color,n:=Vector3.UP)->int:
		var k:=points.size()
		points.append(p)
		colors.append(c)
		normals.append(n)
		tags.append(Vector2(role,light))
		return k
	func tri(a:int,b:int,c:int)->void:
		indices.append(a)
		indices.append(b)
		indices.append(c)
	func quad(a:int,b:int,c:int,d:int)->void:
		tri(a,b,c)
		tri(a,c,d)
	func gem(origin:Vector3,r:Vector3,c:Color)->void:
		var t:=v(origin+Vector3.UP*r.y,c.lightened(.18))
		var b:=v(origin-Vector3.UP*r.y,c.darkened(.21),Vector3.DOWN)
		for j in 5:
			var dir:=Vector3(cos(j*TAU/5.),0.,sin(j*TAU/5.))
			v(origin+dir*r,c,dir)
		for j in 5:
			var k:=b+1+j
			var h:=b+1+(j+1)%5
			tri(t,k,h)
			tri(b,h,k)
	func mesh()->ArrayMesh:
		var a: Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=points
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_TEX_UV]=tags
		a[Mesh.ARRAY_INDEX]=indices
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

func _cup()->ArrayMesh:
	var f:=Form.new()
	var stalk:=Color("448e65")
	var crown:=UP*.392
	# A fluted stem and three folded leaves, not a crossed billboard.
	for i in 4:
		var ray:=Vector3(cos(i*PI*.5),0.,sin(i*PI*.5))
		f.v(ray*.012-UP*.036,Color("214835"),ray)
		f.v(crown+ray*.009,stalk,ray)
	for i in 4: f.quad(i*2,i*2+1,(i*2+3)%8,(i*2+2)%8)
	for i in 4:
		var d:=Vector3(cos(i*2.4),0.,sin(i*2.4))
		var w:=d.cross(UP)*.048
		var p:=UP*(.037+i*.039)
		var top:=p+d*(.18-.014*i)+UP*(.127+.019*i)
		var mid:=p.lerp(top,.59)
		var a:=f.v(p,Color("255941"))
		var b:=f.v(mid-w,Color("528758"),(UP-w*12.).normalized())
		var c:=f.v(mid+UP*.039,Color("9abc65"))
		var e:=f.v(mid+w,Color("367459"),(UP+w*12.).normalized())
		var tip:=f.v(top,Color("92b765"))
		f.quad(a,b,tip,c)
		f.quad(a,c,tip,e)
	f.light=.41
	f.gem(crown+UP*.017,Vector3(.037,.03,.037),Color("ffc65c"))
	for j in 3:
		var k:=Vector3(cos(j*TAU/3.),0.,sin(j*TAU/3.))
		var foot:=crown+k*.012
		var head:=foot+UP*(.072+.012*j)
		var w:=k.cross(UP)*.003
		f.quad(f.v(foot-w,GILT),f.v(foot+w,GILT),f.v(head+w,PEARL),f.v(head-w,PEARL))
		f.gem(head,Vector3(.009,.011,.009),PEARL)
	f.role=1.
	f.light=.31
	for j in 6:
		var d:=Vector3(cos(j*TAU/6.),0.,sin(j*TAU/6.))
		var w:=d.cross(UP)*.049
		var n:Vector3=(UP-.75*d).normalized()
		var base:=f.v(crown+d*.009,Color("3642bb"),n)
		var mid:=crown+d*.059+UP*.074
		var top:=crown+d*.105+UP*(.135+.021*sin(j*4.))
		var a:=f.v(mid-w,Color("3159d7"),n)
		var c:=f.v(mid+UP*.011,Color("77cbff"),n)
		var b:=f.v(mid+w,Color("426be4"),n)
		var l:=f.v(top-w*.65,Color("559ff5"),n)
		var r:=f.v(top+w*.65,Color("82d9ff"),n)
		var tip:=f.v(top+d*.028+UP*.016,Color("c7f7ff"),n)
		f.tri(base,a,c)
		f.tri(base,c,b)
		f.quad(a,l,tip,c)
		f.quad(c,tip,r,b)
	return f.mesh()

func _key()->ArrayMesh:
	var f:=Form.new()
	f.role=3.
	f.light=.36
	f.gem(Vector3.ZERO,Vector3(.009,.014,.009),Color("bb7138"))
	for j in [-1,1]:
		var a:=f.v(Vector3.ZERO,GILT)
		var b:=f.v(Vector3(.017*j,.012,-.009),Color("d69240"))
		var c:=f.v(Vector3(.037*j,.025,-.002),PEARL)
		var d:=f.v(Vector3(.029*j,.032,.011),Color("ffe391"))
		var e:=f.v(Vector3(.008*j,.015,.006),GILT)
		f.quad(a,b,c,e)
		f.tri(e,c,d)
	return f.mesh()

func _moth(cool:bool)->ArrayMesh:
	var f:=Form.new()
	var silk:=Color("65d9c8") if cool else Color("ffa341")
	var center:=Color("c0ffdb") if cool else Color("ffe28c")
	f.light=.18
	f.gem(Vector3(0,0,.011),Vector3(.012,.012,.059),INK)
	f.gem(Vector3(0,.002,-.033),Vector3(.014,.012,.013),Color("60363d"))
	for j in [-1,1]:
		var tip:=Vector3(j*.032,.022,-.079)
		var o:=Vector3(j*.005,.008,-.036)
		f.tri(f.v(o,INK),f.v(o+Vector3.RIGHT*.004,INK),f.v(tip,INK))
		f.gem(tip,Vector3(.003,.003,.004),GILT)
	# Curved, scalloped forewings and smaller swallow-tailed hindwings.
	# Every lobe has distinct inset silk cells with dark margins and veins.
	var fore:=[Vector2(.016,-.039),Vector2(.079,-.084),Vector2(.122,-.091),
		Vector2(.137,-.074),Vector2(.136,-.05),Vector2(.115,-.024),Vector2(.11,-.006),
		Vector2(.088,.012),Vector2(.072,.017),Vector2(.009,.009)]
	var hind:=[Vector2(.011,.005),Vector2(.082,-.004),Vector2(.099,.024),
		Vector2(.09,.049),Vector2(.069,.057),Vector2(.061,.084),
		Vector2(.047,.063),Vector2(.027,.059),Vector2(.008,.028)]
	for side in [-1,1]:
		f.role=2.*side
		for k in 2:
			var rim:Array=fore if k==0 else hind
			var pivot:=Vector3(.016*side,.003-.006*k,-.011+.033*k)
			f.light=.17
			var hub:=f.v(pivot,INK)
			for j in rim.size():
				var p:Vector2=rim[j]
				var pos:=Vector3(side*p.x,.002-.005*k+.009*sin(p.x*19.),p.y)
				f.v(pos,INK)
			for j in rim.size():
				var a:=hub+1+j
				var b:=hub+1+(j+1)%rim.size()
				if j==0 or j>=rim.size()-1:
					f.tri(hub,a,b)
					continue
				var left:=f.points[a]
				var right:=f.points[b]
				var e:=pivot.lerp(left.lerp(right,.055),.83)
				var h:=pivot.lerp(right.lerp(left,.055),.83)
				var tint:=center if j==2 or j==5 else silk
				# Silk, dark veins and pearl spots tile a single skin. No
				# coplanar decals (they shimmer in the web depth buffer).
				f.light=.38
				f.tri(f.v(pivot,silk),f.v(e,tint),f.v(h,center))
				f.light=.17
				var l:=f.v(e,INK)
				var r:=f.v(h,INK)
				f.tri(hub,a,l)
				f.tri(hub,r,b)
				if j==2 or j==4:
					var pearl:=(e+h)*.5
					var x:=left.lerp(right,.26)
					var y:=left.lerp(right,.74)
					var m:=f.v(pearl,INK)
					f.tri(a,l,m)
					f.tri(b,m,r)
					f.tri(a,m,f.v(x,INK))
					f.tri(b,f.v(y,INK),m)
					f.tri(f.v(x,PEARL),f.v(pearl,PEARL),f.v(y,PEARL))
				else:
					f.quad(a,l,r,b)
	return f.mesh()
