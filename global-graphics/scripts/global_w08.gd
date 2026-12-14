extends RefCounted

# Amber Garden. All meshes are scenery-only, grouped by vista, with no callbacks.
const FINISH = preload("res://scripts/global_w08.gdshader")
const STONE = preload("res://portal_surfaces/textures/field_finish/stone_tone.png")
const DARK = Color("29433c03")
const COPPER = Color("bc733c14")
const HONEY = Color("ffac38b6")
const BARK = Color("73432905")
const LEAVES = [Color("26715912"),Color("7e9f4211"),Color("d9962d2b"),Color("b6552021"),Color("42784210")]
var st := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var outer: Node3D
var paint: ShaderMaterial
var cliff: ShaderMaterial

static func decorate(parent: Node3D, quality: int) -> void:
	var level := parent.get_parent()
	var atlas := level.find_child("AmberGardenAtlas",true,false)
	if not atlas or parent.get_child_count()!=0: return
	var garden = new()
	garden.outer=parent
	garden.rng.seed=401935
	garden.create(atlas,level.get_node_or_null("WorldPerimeter"),quality)

func finish(kind: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=FINISH
	mat.set_shader_parameter("finish",kind)
	mat.set_shader_parameter("mineral",STONE)
	return mat

func create(atlas: Node, rim: Node, quality: int) -> void:
	# Straight opaque branch meshes have redundant longitudinal tessellation.
	# Clone the unit primitive locally, keeping radial segments, caps and transforms.
	var replacements := {}
	for group in ["AmberOrchard","LivingAmberArch","AmberGlasshouse","AmberTerraces","OrchardFountain","SeedArchive","ResinWaterfall"]:
		var shrub := atlas.get_node_or_null(group)
		if not shrub: continue
		for twig in shrub.get_children():
			if not twig is MultiMeshInstance3D or not twig.multimesh: continue
			var mm: MultiMesh=twig.multimesh
			var rod := mm.mesh as CylinderMesh
			if not rod or not rod.rings or mm.instance_count<25 or rod.top_radius!=rod.bottom_radius: continue
			var mat := twig.material_override as ShaderMaterial
			if not mat or not mat.shader or mat.shader.code.contains("ALPHA"): continue
			var tint: Variant=mat.get_shader_parameter("tone")
			if not tint is Color or tint.to_html(false) not in ["303d34","332c26","493327"]: continue
			if not replacements.has(rod):
				var reduced := rod.duplicate() as CylinderMesh
				reduced.rings=0
				replacements[rod]=reduced
			mm.mesh=replacements[rod]
	cliff=finish(1)
	paint=finish(2)
	for mesh in atlas.get_node("AmberGround").get_children():
		if mesh is MeshInstance3D and mesh.mesh is PlaneMesh: mesh.material_override=finish(0)
	if rim:
		for key in ["TerrainFace","Crest"]:
			var skin:=rim.get_node_or_null(key) as MeshInstance3D
			if skin: skin.material_override=cliff
	var ravine:=atlas.get_node_or_null("AmberRavineWalls")
	if ravine:
		for mesh in ravine.get_children():
			if mesh is MeshInstance3D and mesh.mesh is ArrayMesh: mesh.material_override=cliff
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_x in [-1.,1.]:
		arbor(sign_x,quality)
	forest_floor(quality)
	batch("BraidedLivingArch",paint)
	archive()
	batch("SeedLantern",paint)
	var runners: Array[Vector3]=[]
	for side in [-1.,1.]:
		for i in 8:
			var px: float=side*(2.84+float(i)*1.61)
			var p:=Vector3(px,-.33,15.23-.13*maxf(absf(px)-6.,0.)+rng.randf_range(-.29,.49))
			var peak: float=2.76+sin(1.43*i+side)*.87+minf(i*.63,2.61)
			runners.append(outcrop(p,1.56,peak))
		for i in 10:
			var z:=6.-float(i)*3.94
			var x: float=(25.65-.15*maxf(-15.-z,0.)+rng.randf_range(-.2,.46))*side
			runners.append(outcrop(Vector3(x,-.45,z),2.3,rng.randf_range(5.3,9.1)))
		for i in 6:
			var x: float=side*(5.6+float(i)*3.91)
			var p:=Vector3(x,-.35,-33.5+rng.randf_range(-1.,1.))
			var h: float=6.9+5.25*(.5+.5*sin(i*1.35+side))+.76*i
			runners.append(outcrop(p,3.54,h))
	batch("HoneySlate",cliff)
	for j in runners.size():
		var p:=runners[j]
		var inward:=Vector3(-p.x,0,-8.-p.z).normalized()
		var lateral:=inward.cross(Vector3.UP)
		for i in 3:
			var q: Vector3=p+lateral*(i-1)*.52
			crown(q,Vector3(1.17,.54,1.01)*(1.-.11*i),LEAVES[(i+j/3)%5])
		if j%24<8:
			vine(p+inward*.74,1.54+.89*sin(j),j,.85)
	batch("HangingOrchards",paint)

func batch(label: String, mat: Material) -> void:
	var v:=MeshInstance3D.new()
	v.name=label
	v.mesh=st.commit()
	v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.material_override=mat
	outer.add_child(v)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	st.set_normal((c-a).cross(b-a).normalized())
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	tri(a,b,c,col)
	tri(a,c,d,col)

func tint(col: Color, amount: float) -> Color:
	return Color(col.r*amount,col.g*amount,col.b*amount,col.a)

# Swept, tapered stems with a stable transported cross section.
func sweep(points: Array, r: float, end: float, col: Color, sides: int=4) -> void:
	var previous: Array[Vector3]=[]
	var across:=Vector3.BACK
	for i in points.size():
		var axis: Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		if absf(axis.dot(across))>.98: across=Vector3.RIGHT
		var right:=axis.cross(across).normalized()
		across=right.cross(axis).normalized()
		var radius:=lerpf(r,end,float(i)/(points.size()-1))
		var section: Array[Vector3]=[]
		for j in sides:
			var angle:=TAU*float(j)/sides
			section.append(points[i]+radius*(cos(angle)*right+sin(angle)*across))
		if i>0:
			for j in sides:
				var k: int=(j+1)%sides
				quad(previous[j],previous[k],section[k],section[j],tint(col,.83+.17*cos(j*2.)))
		previous=section

func leaf(a: Vector3,dir: Vector3,width: float,col: Color) -> void:
	var axis:=dir.normalized()
	var across:=axis.cross(Vector3.BACK if absf(axis.z)<.91 else Vector3.UP).normalized()*width
	var mid:=a+dir*.43
	var spine:=mid+Vector3.BACK*.29*width+Vector3.UP*.1*width
	tri(a,mid-across,spine,tint(col,.84))
	tri(a,spine,mid+across,col)
	tri(mid-across,a+dir,spine,col)
	tri(spine,a+dir,mid+across,tint(col,1.18))

func crown(p: Vector3, size: Vector3, color: Color) -> void:
	var top:=p+Vector3.UP*size.y
	var low:=p-Vector3.UP*.81*size.y
	var last:=p+Vector3.RIGHT*size.x
	for i in 5:
		var theta:=TAU*(i+1)/5.
		var q:=p+Vector3(cos(theta),rng.randf_range(-.26,.29),sin(theta))*size
		tri(top,last,q,tint(color,rng.randf_range(.91,1.20)))
		tri(q,last,low,tint(color,.66))
		last=q

func drop(p: Vector3, size: float) -> void:
	var last:=p+Vector3.RIGHT*.41*size
	for i in 6:
		var theta:=TAU*(i+1)/6.
		var q:=p+Vector3(cos(theta),0,sin(theta))*.41*size
		tri(p+Vector3.UP*size,last,q,HONEY if i%2 else Color("ea741aac"))
		tri(q,last,p-Vector3.UP*.54*size,Color("ffe07edc") if i%3 else HONEY)
		last=q

func vine(origin: Vector3, h: float, phase: float, size: float=1.) -> void:
	var stalk: Array[Vector3]=[origin]
	for j in 6:
		var u: float=(j+1)/6.
		var q:=origin+Vector3(.128*sin(phase+u*5.)*size,-u*h,.096*cos(phase*1.8+u*5.))
		stalk.append(q)
		var side:=1. if j%2==0 else -1.
		leaf(q,Vector3(side*.32,-.18,.10)*size*(1.11-u*.34),.091*size,LEAVES[(int(absf(phase))+j/2)%5])
	sweep(stalk,.023*size,.008,Color("58623812"),3)
	drop(stalk[-1]-Vector3.UP*.17*size,.18*size)

func arbor(s: float,quality: int) -> void:
	var base:=Vector3(0,0,-1.62)
	var frame: Array[Vector3]=[Vector3(s*3.27,-.11,.03),Vector3(s*3.02,1.28,-.38),Vector3(s*3.08,2.77,-.32),Vector3(s*2.39,4.03,-.08),Vector3(s*1.22,4.89,.16),Vector3(s*.15,4.73,.34)]
	for j in 3:
		var path: Array[Vector3]=[base+Vector3(s*(3.74+.23*j),-.032,1.31-.53*j)]
		for i in 15:
			var u: float=i*.33333
			var k:=floori(u)
			var tangent: Vector3=(frame[k+1]-frame[k]).normalized()
			var ortho:=Vector3(tangent.y,-tangent.x,0)
			var theta: float=2.094*j+u*2.73+.37*s
			var at:=frame[k].lerp(frame[k+1],u-k)
			path.append(base+at+(.49-u*.063)*(ortho*sin(theta)+Vector3.BACK*cos(theta)))
		sweep(path,.139,.028,BARK if j!=1 else Color("97572c13"),5)
		if j==1:
			var seam: Array[Vector3]=[]
			for i in path.size():
				seam.append(path[i]+Vector3.BACK*lerpf(.136,.027,i/15.))
			sweep(seam,.026,.008,HONEY,3)
	var bough:=base+Vector3(s*4.48,4.34,.66)
	for i in 5:
		var angle: float=.36*i
		var tip:=bough+Vector3(s*(2.24-.45*i),sin(angle)*1.36+.20*cos(i+s),.88*cos(1.57*i+.4*s))
		sweep([bough-Vector3(s*.54,.15,.13),bough,tip],.123,.042,BARK)
		for j in 3:
			var pos:=tip+Vector3(s*(.55*j-.5),.31*sin(j*2.35+i),.42*cos(j*3.12+i))
			var k:=posmod(i+j+int(s),5)
			crown(pos,Vector3(.97,.48,.87),LEAVES[k])
			for t in (3 if quality==0 else 6):
				var a: float=t*2.4+i
				leaf(pos+Vector3(s*.37,.21,.23),Vector3(cos(a),.33+.36*sin(j+i+t),sin(a))*.88,.212,LEAVES[k])
		if i%2==0: vine(tip+Vector3(0,-.17,.4),1.25+.43*cos(i+s),i+2.*s,1.12)
	for i in 3:
		var pos:=base+frame[3].lerp(frame[4],i*.31)+Vector3(.07*s,.19,.12)
		crown(pos,Vector3(.78,.40,.6),LEAVES[i+1])
		if i==0: vine(pos+Vector3(-.26*s,0,.24),1.03,i+s,1.)
	for i in 7:
		var at:=base+Vector3(s*(3.08+.39*sin(i)),.12,.12+.4*cos(i))
		var t: float=1.48*i+.91*s
		leaf(at,Vector3(s*(.5+.54*cos(t)),.34+.44*absf(sin(t)),.43*sin(t)),.17,LEAVES[i%5])

func forest_floor(quality: int) -> void:
	for i in (112 if quality==0 else 188):
		var z:=rng.randf_range(-12.,10.4)
		var s:=1. if i%2 else -1.
		var p:=Vector3(.28*sin(z*.49)+s*rng.randf_range(1.15,3.46),.014,z)
		var t:=rng.randf_range(0,TAU)
		var d:=Vector3(cos(t),.039,sin(t))*rng.randf_range(.073,.25)
		var side:=Vector3(-d.z,.065*d.length(),d.x)*.34
		tri(p,p+d*.41+side,p+d,tint(LEAVES[i%5],.95))
		tri(p,p+d,p+d*.41-side,tint(LEAVES[i%5],.72))
	for s in [-1.,1.]:
		for j in 11:
			var p:=Vector3(s*rng.randf_range(1.97,3.48),-.024,8.63-j*1.46+rng.randf_range(-.43,.43))
			if absf(p.z-5.3)<.66 or absf(p.z-1.3)<.48: continue
			for i in 6:
				var t:=i*2.40+j
				leaf(p,Vector3(cos(t),.57+.56*absf(sin(i+j)),sin(t))*rng.randf_range(.21,.60),.094,LEAVES[(i+j)%5])

func outcrop(p: Vector3, r: float, h: float) -> Vector3:
	var summit:=p+Vector3(r*.19,h,r*.13)
	var previous: Array[Vector3]=[]
	for k in 3:
		var row: Array[Vector3]=[]
		var height: float=[0.,.61,.94][k]
		var radius: float=[1.0,.92,.72][k]
		for i in 6:
			var a:=TAU*i/6.+.42+.07*k
			var q:=p.lerp(summit,height)+Vector3(cos(a)*r,rng.randf_range(-.061,.035)*h,sin(a)*r)*radius
			row.append(q)
		for i in 6:
			var j: int=(i+1)%6
			if k>0: quad(previous[i],previous[j],row[j],row[i],Color.WHITE)
			if k==2: tri(summit,row[i],row[j],Color.WHITE)
		previous=row
	return summit

func archive() -> void:
	# A seed-pod cupola seated on the existing archive; leave its original title free.
	var foot:=Vector3(0,0,-19.51)
	var profile: Array[Vector2]=[Vector2(3.43,2.88),Vector2(3.60,3.33),Vector2(3.20,3.52),Vector2(2.91,4.85),Vector2(2.12,5.97),Vector2(.86,6.51),Vector2(.45,6.76)]
	var last: Array[Vector3]=[]
	for i in 17:
		var t:=TAU*i/16.
		var radial:=Vector3(cos(t),0,sin(t)*.24)
		var row: Array[Vector3]=[]
		for step in profile:
			row.append(foot+radial*step.x+Vector3.UP*step.y)
		if i>0:
			for j in profile.size()-1:
				var col: Color=[DARK,COPPER,Color("22605a16"),Color("e9913490"),Color("fab748af"),DARK][j]
				quad(last[j],last[j+1],row[j+1],row[j],tint(col,.84+.14*cos(i*2.)))
			for j in [1,3,5]:
				sweep([last[j],row[j]],.072,.072,COPPER,4)
			var center:=row[4].lerp(last[4],.5)
			sweep([last[3],center,row[3]],.037,.037,DARK,3)
			sweep(row,.117,.037,Color("79472c0f"),5)
		last=row
	drop(foot+Vector3.UP*7.,.52)
	for side in [-1.,1.]:
		for i in 3:
			var at:=foot+Vector3(side*(3.51+.7*i),3.02,-.05)
			crown(at,Vector3(1.14,.59,.72),LEAVES[i])
			vine(at+Vector3(.09,.15,.81),.81+.39*i,side*i,.93)
