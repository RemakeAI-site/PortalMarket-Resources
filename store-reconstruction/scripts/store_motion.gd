extends RefCounted

# Decoration in the far street only. No global scene signals or gameplay RNG.
# The built-in play clock already stops for pause/travel, but not the backpack.
static func apply(app, level: Node3D, _shop, _q: int) -> void:
	if not is_instance_valid(level) or not app.playing or app._held_quiet:
		return
	var city := level.get_node_or_null("ExteriorBayfrontCity")
	if city == null or not city.has_meta(&"street_paths") or level.has_node("ExteriorBayfrontMotion"):
		return
	var parade := Boulevard.new()
	parade.name = "ExteriorBayfrontMotion"
	parade.app = app
	level.add_child(parade)
	parade.compose(city.get_meta(&"street_paths"))

class Boulevard extends Node3D:
	var app
	var limits: Vector2
	var surface := ShaderMaterial.new()
	var actors: Array[MeshInstance3D] = []
	var routes: Array[Vector2] = []
	var last_time := -1.

	func compose(paths: Dictionary) -> void:
		limits = paths.extent
		var shader := Shader.new()
		shader.code = STREET_SHADER
		surface.shader = shader
		# Each vehicle has its own lane, each pedestrian its own direction
		# or a fixed gap. The seeded phase never reads the gameplay RNG.
		var rng := RandomNumberGenerator.new()
		rng.seed = 702319
		var walk: Vector3 = paths.pedestrian
		var east: Vector3 = paths.traffic_east
		var west: Vector3 = paths.traffic_west
		var far := Vector3(-1.,walk.y,walk.z+.44)
		for a in [
			["OrchardCompact",west,2.1,3.8,0],
			["HarbourWagon",east,-12.2,4.65,1],
			["HoneyScarf",walk,-3.45,1.11,2],
			["SeaCoat",far,6.99,1.28,3],
			["Mercer",walk,17.41,1.11,4]
		]:
			var lane: Vector3 = a[1]
			var kit := Fabric.new()
			kit.pace=Vector2(a[3],rng.randf())
			if int(a[4]) < 2:
				kit.auto_body(a[4]==1)
			else:
				kit.walker(a[4]-2)
			var n:=attach(a[0],kit)
			n.position=Vector3(a[2],lane.y,lane.z)
			n.basis=Basis.IDENTITY.scaled(Vector3(lane.x,1.,.78 if int(a[4])>=2 else 1.))
			n.extra_cull_margin=.33 if int(a[4])>=2 else .025
			actors.append(n)
			routes.append(Vector2(a[2],lane.x*a[3]))
		# Both runs finish inside a shaded, closed arcade. The return seam
		# is several metres past a solid back wall even for the longer car.
		var endcaps:=Fabric.new()
		endcaps.arcade(limits.x+3.4,1.)
		endcaps.arcade(limits.y-3.4,-1.)
		attach("QuayUnderpasses",endcaps)
		_process(0.)

	func attach(label: String, kit: Fabric) -> MeshInstance3D:
		var inst:=MeshInstance3D.new()
		inst.name=label
		inst.mesh=kit.finish(surface)
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
		return inst

	func _process(_delta: float) -> void:
		var t: float = app.clock
		if t == last_time or not is_visible_in_tree() or not app.playing or app.switching:
			return
		# Broad reject only when the entire view points towards the rear.
		# Absolute routes catch up in one step after a long look away.
		if app.cam.global_basis.z.z > .97:
			return
		last_time = t
		surface.set_shader_parameter(&"street_time",t)
		for i in actors.size():
			actors[i].position.x = wrapf(routes[i].x+routes[i].y*t,limits.x,limits.y)

# UV encodes the moving joint and pivot. UV2 is (speed, phase). One material
# and one draw per visible actor, including contact shadow, satchel and wheels.
const STREET_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float street_time = 0.0;
void vertex() {
	float role = abs(UV.x);
	float advance = street_time * UV2.x;
	if (role > 0.5 && role < 1.5) {
		vec2 hub = vec2(UV.y,0.285);
		float a = -advance / 0.285;
		VERTEX.xy = hub + mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * (VERTEX.xy-hub);
	} else if (role >= 1.5) {
		float beat = advance / 1.24 + UV2.y;
		float t = fract(beat + (UV.x < 0.0 ? 0.5 : 0.0));
		float lift = sin(PI * max(0.0,t*2.0-1.0));
		float bob = 0.015 * (1.0-cos(beat*4.0*PI));
		if (role < 2.5) {
			// The supporting sole travels backwards exactly as fast as the
			// body advances; the returning shoe rises in a small arc.
			float f = clamp((0.82-VERTEX.y)/0.70,0.0,1.0);
			float step_x = (t<0.5 ? 0.31-t*1.24 : -0.31+0.62*smoothstep(0.5,1.0,t));
			VERTEX.x += step_x*f + 0.40*lift*f*(1.0-f);
			VERTEX.y += mix(bob,lift*0.115,f);
		} else {
			if (role < 3.5) {
				float a = -0.265*cos(t*2.0*PI);
				VERTEX.x += (1.36-VERTEX.y)*sin(a);
				VERTEX.y += (1.36-VERTEX.y)*(1.0-cos(a));
			}
			VERTEX.y += bob;
		}
	}
	float x = (MODEL_MATRIX*vec4(VERTEX,1.0)).x;
	if (UV2.x>0.0) COLOR.rgb = mix(COLOR.rgb,vec3(0.094,0.149,0.18),smoothstep(30.2,35.8,abs(x-2.5)));
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
}
"""

class Fabric:
	const INK:=Color("18262e")
	const STEEL:=Color("87999d")
	const BONE:=Color("ffe5b6")
	const GLASS:=Color("6893a5")
	const SHADE:=Color("303840")
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var joints:=PackedVector2Array()
	var pacing:=PackedVector2Array()
	var joint:=Vector2.ZERO
	var pace:=Vector2.ZERO

	func finish(mat: Material) -> ArrayMesh:
		var a: Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=vertices
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_TEX_UV]=joints
		a[Mesh.ARRAY_TEX_UV2]=pacing
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(0,mat)
		return mesh

	func v(point:Vector3,c:Color) -> void:
		vertices.append(point)
		colors.append(c)
		joints.append(joint)
		pacing.append(pace)

	func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,top:=Color.TRANSPARENT) -> void:
		if top.a==0.: top=col
		v(a,col);v(b,col);v(c,top)
		v(a,col);v(c,top);v(d,top)

	func box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color) -> void:
		var p:=Vector3(x-w*.5,y-h*.5,z-d*.5)
		var u:=Vector3.RIGHT*w
		var a:=Vector3.UP*h
		var b:=Vector3.BACK*d
		face(p,p+u,p+u+a,p+a,c.darkened(.19),c)
		face(p,p+b,p+b+a,p+a,c.darkened(.29),c.darkened(.11))
		face(p+u,p+u+b,p+u+b+a,p+u+a,c.darkened(.15),c)
		face(p+a,p+a+u,p+a+u+b,p+a+b,c.lightened(.12))

	func disc(p:Vector3,r:float,c:Color,n:=12) -> void:
		var previous:=p+Vector3.RIGHT*r
		for i in range(1,n+1):
			var a:=TAU*i/n
			var current:=p+Vector3(cos(a),sin(a),0.)*r
			v(previous,c);v(current,c);v(p,c)
			previous=current

	func contact(w:float,d:float,outer:Color) -> void:
		var p:=Vector3.UP*.009
		var previous:=p+Vector3.RIGHT*w
		for i in range(1,17):
			var a:=TAU*i/16.
			var current:=p+Vector3(cos(a)*w,0.,sin(a)*d)
			v(previous,outer);v(current,outer);v(p,INK)
			previous=current

	# Chamfered hull sections: a proper wraparound windscreen, projecting
	# bonnet and roof, not stacked boxes or a flat side-view sprite.
	func frame(y:float,left:float,right:float,r:float) -> PackedVector3Array:
		var cut:=.117
		return PackedVector3Array([
			Vector3(left+cut,y,-r),Vector3(right-cut,y,-r),
			Vector3(right,y,-r+cut),Vector3(right,y,r-cut),
			Vector3(right-cut,y,r),Vector3(left+cut,y,r),
			Vector3(left,y,r-cut),Vector3(left,y,-r+cut)
		])

	func join(lo:PackedVector3Array,hi:PackedVector3Array,col:Color,top:Color) -> void:
		for i in 8:
			var j:=(i+1)%8
			var shade:float=[0.,.04,.13,.18,.21,.23,.27,.15][i]
			face(lo[i],lo[j],hi[j],hi[i],col.darkened(shade),top.darkened(shade))

	func cover(edge:PackedVector3Array,color:Color) -> void:
		for i in range(1,7):
			v(edge[0],color);v(edge[i],color);v(edge[i+1],color)

	func auto_body(wagon:bool) -> void:
		var paint:=Color("cc5635") if wagon else Color("158b8d")
		var shadow:=paint.darkened(.49)
		var rear:=-1.42 if wagon else -1.02
		var height:=1.405 if wagon else 1.302
		var left:=-1.84 if wagon else -1.706
		var axle:=-1.17 if wagon else -1.047
		contact(1.92,.723,Color("3c464f"))
		var sill:=frame(.205,left+.096,1.64,.602)
		var rim:=frame(.322,left,1.752,.68)
		var crown:=frame(.647,left+.04,1.71,.679)
		var deck:=frame(.752,left+.134,1.592,.617)
		join(sill,rim,INK,shadow)
		join(rim,crown,paint.darkened(.25),paint)
		join(crown,deck,paint,paint.lightened(.19))
		cover(deck,paint.lightened(.18))
		var low:=frame(.753,rear-.132,.965,.615)
		var high:=frame(height-.091,rear+.128,.386,.522)
		var roof:=frame(height-.054,rear+.066,.442,.568)
		var peak:=frame(height,rear+.20,.299,.461)
		join(low,high,INK,GLASS)
		join(high,roof,STEEL,BONE)
		join(roof,peak,BONE,Color("fff3d3"))
		cover(peak,Color("fff1ca"))
		for post in [[rear-.018,rear+.241,.054],[-.366,-.361,.042],[.861,.26,.043]]:
			var a:=Vector3(post[0],.753,-.62)
			var b:=Vector3(post[1],height-.086,-.527)
			var u:=Vector3.RIGHT*float(post[2])
			face(a-u,a+u,b+u,b-u,paint,paint.lightened(.17))
		for p in [-.20,.005]:
			var a:=Vector3(p,.792,-.612)
			var b:=Vector3(p+.23,height-.096,-.536)
			face(a,a+Vector3.RIGHT*.075,b+Vector3.RIGHT*.088,b,Color("3a6172"),Color("94b6bb"))
		box(-.015,.704,-.665,3.09,.025,.048,BONE)
		box(.0,.32,-.673,2.89,.056,.027,STEEL)
		for x in [-.659,-.19]:
			box(x,.598,-.687,.177,.034,.027,BONE)
		box(.675,.801,-.671,.151,.078,.147,paint.darkened(.33))
		for x in [left,1.753]:
			box(x,.322,0.,.083,.112,1.31,STEEL)
			box(x,.464,0.,.082,.166,.64,INK)
			box(x,.447,0.,.097,.099,.31,BONE)
			for s in [-1.,1.]:
				box(x,.586,s*.446,.092,.139,.243,Color("ffefb9") if x>0. else Color("f23830"))
			box(x-signf(x)*.088,.548,-.635,.117,.086,.061,Color("ffb640") if x>0. else Color("fe4130"))
		for x in [axle,1.064]:
			var hub:=Vector3(x,.285,-.696)
			disc(hub,.316,shadow,16)
			disc(hub+Vector3.FORWARD*.005,.284,Color("161c25"),16)
			disc(hub+Vector3.FORWARD*.01,.182,STEEL)
			disc(hub+Vector3.FORWARD*.015,.141,SHADE)
			joint=Vector2(1.,x)
			for i in 5:
				var p:=hub+Vector3.FORWARD*.021
				var a:=TAU*i/5.
				var d:=Vector3(cos(a),sin(a),0.)
				var w:=Vector3(-d.y,d.x,0.)*.021
				face(p-w,p+w,p+d*.149+w,p+d*.149-w,STEEL,BONE)
			disc(hub+Vector3.FORWARD*.027,.059,BONE,8)
			joint=Vector2.ZERO

	# Profile rings retain a readable face, coat and shoes at window scale.
	func form(z:float,rows:Array,c:Color) -> void:
		var old:=PackedVector3Array()
		for r in rows:
			var points:=PackedVector3Array()
			for i in 6:
				var a:=TAU*i/6.
				points.append(Vector3(r[0]+r[2]*cos(a),r[1],z+r[3]*sin(a)))
			if not old.is_empty():
				for i in 6:
					var j:=(i+1)%6
					var k:float=[.15,.22,.33,.23,.08,0.][i]
					var tone:=c.darkened(k)
					face(old[i],old[j],points[j],points[i],tone.darkened(.13),tone)
			old=points
		for i in range(1,5):
			v(old[0],c);v(old[i],c);v(old[i+1],c)

	func walker(index:int) -> void:
		var coat:Color=[Color("e9a23e"),Color("266888"),Color("9b4054")][index]
		var trim:Color=[Color("a83229"),BONE,Color("3aa5a0")][index]
		var skin:Color=[Color("ebaf80"),Color("b8784e"),Color("ffcea0")][index]
		var hair:Color=[Color("472833"),Color("251e25"),Color("99582f")][index]
		var hem:=.668 if index!=1 else .813
		contact(.398,.189,Color("b6a697"))
		for s in [-1.,1.]:
			var z:float=s*.084
			joint=Vector2(2.*s,0.)
			form(z,[[0.,.079,.062,.060],[0.,.407,.081,.077],[0.,.84,.113,.095]],INK if s<0 else Color("27394b"))
			form(z,[[.048,.013,.121,.07],[.049,.057,.123,.072],[.009,.12,.067,.063]],Color("493330"))
		joint=Vector2(4.,0.)
		form(0.,[[0.,hem,.179,.213],[.013,.968,.139,.174],[.039,1.28,.157,.222],[.045,1.388,.096,.131]],coat)
		form(0.,[[.046,1.329,.116,.14],[.054,1.406,.145,.164],[.061,1.432,.12,.147]],trim)
		form(0.,[[.088,1.412,.079,.09],[.067,1.526,.127,.144],[.05,1.661,.115,.129]],skin)
		box(.186,1.515,0.,.041,.039,.041,skin)
		box(.139,1.563,-.083,.022,.021,.027,INK)
		form(0.,[[.003,1.495,.097,.132],[.035,1.62,.153,.159],[.03,1.69,.122,.133],[.02,1.722,.065,.09]],hair)
		if index==1:
			form(0.,[[.045,1.611,.159,.165],[.05,1.688,.144,.151],[.05,1.738,.054,.083]],INK)
			box(.176,1.631,0.,.151,.027,.221,INK)
		elif index==0:
			form(0.,[[.029,1.632,.193,.181],[.028,1.661,.195,.19],[.012,1.688,.123,.143],[.0,1.751,.098,.119]],trim)
		else:
			form(0.,[[-.125,1.36,.055,.091],[-.11,1.602,.072,.118]],hair)
		for s in [-1.,1.]:
			var z:float=s*.195
			joint=Vector2(3.*s,0.)
			form(z,[[.044,.851,.049,.051],[.005,1.060,.064,.068],[.029,1.31,.082,.078],[.047,1.338,.044,.052]],coat.darkened(.14))
			form(z,[[.067,.772,.041,.045],[.051,.862,.052,.05]],skin)
			if s<0 and index!=1:
				box(.061,.624,z,.245,.242,.088,Color("95543c") if index==0 else BONE)
				box(.064,.686,z-.046,.216,.038,.013,trim)
				for x in [-.004,.122]: box(x,.782,z,.017,.106,.016,INK)

	func arcade(x:float,s:float) -> void:
		var rim:=x+4.18*s
		var deep:=Color("18262e")
		var line:=Color("b29778")
		var front:=Vector3(rim,-.096,3.396)
		var rear:=Vector3(x,-.096,3.396)
		var up:=Vector3.UP*8.6
		var dz:=Vector3.BACK*10.4
		face(rear,rear+dz,rear+dz+up,rear+up,deep)
		face(front,rear,rear+up,front+up,Color("8b7668"),Color("c4ab90"))
		face(front+dz,rear+dz,rear+dz+up,front+dz+up,SHADE)
		face(front+up,front+up+dz,rear+up+dz,rear+up,line)
		# Sidewalk, carriageway, opposite promenade.
		for bay in [[3.396,5.97,2.4],[5.97,10.05,3.18],[10.05,13.796,2.84]]:
			var mid:float=(bay[0]+bay[1])*.5
			var radius:float=(bay[1]-bay[0])*.5-.19
			for i in 2:
				var z:float=bay[i]+(.095 if i==0 else -.095)
				box(rim,1.02,z,.28,2.25,.192,line)
				box(rim,2.046,z,.38,.142,.258,BONE)
			var last:=Vector3(rim,2.12,mid-radius)
			for i in range(1,11):
				var t:=PI*i/10.
				var p:=Vector3(rim,2.12+(bay[2]-2.12)*sin(t),mid-radius*cos(t))
				var a:=Vector3(rim,8.52,last.z)
				var b:=Vector3(rim,8.52,p.z)
				face(last,p,b,a,Color("896453"),Color("cf9c74"))
				var edge:=Vector3(.022*s,.146,0.)
				face(last+Vector3.RIGHT*.022*s,p+Vector3.RIGHT*.022*s,p+edge,last+edge,line,BONE)
				last=p
			box(rim,5.1,mid,.242,1.54,1.22,INK)
			box(rim,5.12,mid,.252,1.37,1.061,GLASS)
			box(rim,5.12,mid,.267,1.37,.068,BONE)
			box(rim,5.36,mid,.267,.062,1.08,BONE)
		for y in [3.68,6.51,8.51]:
			box(rim,y,8.596,.345,.157,10.4,line)
