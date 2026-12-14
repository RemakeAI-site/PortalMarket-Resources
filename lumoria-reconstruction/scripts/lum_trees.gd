extends RefCounted

## East of the gate, the colony's oldest tree bends towards the sun. Its
## hooked, divided silhouette is also a landmark from the two northern pads.
## All positions are fixed in the terrain's coordinate system. The LOD tier
## changes only rendering detail: every trunk, route and collider is stable.
const SURFACE := preload("res://scripts/lum_surface.gd")
const LEAF := preload("res://scripts/lum_trees_leaf.gdshader")
const HOLDER := "LumoriaWindwood"
const UP := Vector3.UP
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const WOOD := Color("805842")
const OLIVE := Color("657948")
const LEAF_TONES := [Color("88b649"),Color("52a779"),Color("599c58"),Color("91b660"),Color("69ad60"),Color("77ba84")]
# x, z, height to terminal, crown habit (0 spreading, 1 tall, 2 forked).
# Coordinates retain the gate's clear E/W corridor and all 19 resource pads.
const COPSES := [
	[[-6.65,11.38,8.7,2],[-11.6,6.35,8.54,0],[-13.2,11.52,10.26,1],
	[-17.42,8.14,6.43,0],[-21.45,5.86,8.37,2],[-21.98,11.6,10.5,1]],
	[[9.5,10.31,9.3,1],[13.46,7.63,6.96,2],[16.4,11.9,10.67,0],
	[20.88,6,8.25,2],[22,10.89,6.07,0],[4.4,12.41,6.22,0]],
	[[-5.91,-5.76,8.98,2],[-11.83,-3.3,7.8,1],[-12.17,-10.65,8.95,0],
	[-17.36,-10.4,7.3,1],[-21.59,-9.54,10.28,2],[-20.73,-14.35,8.01,0]],
	[[8.22,-9.63,8.25,2],[12.33,-4.18,7.57,1],[17.31,-11.65,8.17,0],
	[21.75,-9.9,10.47,2],[20.26,-15.86,6.52,0],[11.89,-14.3,9.52,1]],
	[[-4.61,-15.58,7.84,0],[-11.43,-15.56,6.03,1],[-17.73,-16.68,8.86,2],
	[-21.79,-20.56,8.24,0],[-17.91,-23.74,9.54,1],[-22.1,-28.43,10.83,0],[-16.35,-29.47,6.74,1]],
	[[4.94,-13.19,7.71,0],[17.51,-18.48,7.82,1],[21.63,-21.55,9.15,0],
	[16.7,-25.17,8.59,2],[20.77,-28.84,9.22,1],[13.63,-29.72,7.56,1]],
	[[-2.13,-23.48,7.61,1],[1.24,-28.68,10.61,2],[-4.7,-29.46,7.44,1],[5.41,-29.72,7.64,1]]
]

# Indexed rings and folded blades both feed the same small mesh builder.
class MeshWriter:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	func add(pos:Vector3, norm:Vector3, pigment:Color, coord:Vector2) -> int:
		var i := p.size()
		p.append(pos)
		n.append(norm)
		pigment.a=1.
		c.append(pigment)
		uv.append(coord)
		return i
	func tri(a:int,b:int,d:int) -> void:
		ix.append(a)
		ix.append(b)
		ix.append(d)
	func quad(a:int,b:int,d:int,e:int) -> void:
		tri(a,b,d)
		tri(a,d,e)
	func make(lods:Dictionary = {}) -> ArrayMesh:
		var a: Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=p
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=c
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_INDEX]=ix
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
		return m

var q := 0
var height_at: Callable
var windwood: Node3D
var obstacles: StaticBody3D
var bark: Material
var leaf: ShaderMaterial
var head: ArrayMesh
var skyline_head: ArrayMesh
var rgb: Array[Color] = []
var placements: Array[Transform3D] = []
var bough := MeshWriter.new()
var tassel := MeshWriter.new()
var amber := MeshWriter.new()
var shelf := MeshWriter.new()
var rng := RandomNumberGenerator.new()
var tri_count := 0
var heads := 0
var stems := 0

static func build(root:Node3D, at:Callable, quality:int) -> void:
	if not is_instance_valid(root) or not at.is_valid() or root.has_node(HOLDER):
		return
	new()._plant(root,at,clampi(quality,0,2))

func _plant(root:Node3D, at:Callable, tier:int) -> void:
	height_at=at
	q=tier
	windwood=Node3D.new()
	windwood.name=HOLDER
	root.add_child(windwood)
	obstacles=StaticBody3D.new()
	obstacles.name="Trunks"
	obstacles.collision_mask=0
	obstacles.collision_layer=1
	windwood.add_child(obstacles)
	bark=SURFACE.bark_uv()
	leaf=ShaderMaterial.new()
	leaf.shader=LEAF
	leaf.set_shader_parameter("broadleaf",_impression())
	leaf.resource_name="Windwood / sun and shade"
	head=_crown_mesh(q+1)
	skyline_head=_crown_mesh(0)
	rng.seed=121136
	_mother(_at(7.8,1.0))
	_store("Matriarch",false,q>0)
	_bits("HangingIvy",tassel,leaf,24.+q*10.)
	var gills:=StandardMaterial3D.new()
	gills.vertex_color_use_as_albedo=true
	gills.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	gills.cull_mode=BaseMaterial3D.CULL_DISABLED
	gills.roughness=.91
	_bits("VelvetFans",shelf,gills,19.+q*8.)
	var light := StandardMaterial3D.new()
	light.vertex_color_use_as_albedo=true
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.cull_mode=BaseMaterial3D.CULL_DISABLED
	_bits("HoneySeeds",amber,light,29.+q*7.)
	for k in COPSES.size():
		var count:=0
		for row in COPSES[k]:
			rng.seed=6768+315*k+count*13
			_tree(_at(row[0],row[1]),row[2],row[3],false)
			count+=1
		_store("Grove%02d"%k,false,q==2 and k<2)
	_skyline()
	windwood.set_meta("triangles",tri_count)
	windwood.set_meta("branch_heads",heads)
	windwood.set_meta("trunks",stems)
	windwood.set_meta("foliage_quality",q)

# A governor step replaces a single shared branch-head resource and limits
# close ornament range. It never relocates or reconstructs the grove.
static func quality(_app,root:Node3D,tier:int) -> void:
	var bank:=root.get_node_or_null(HOLDER)
	if not bank:return
	var target:=clampi(tier,0,2)
	if int(bank.get_meta("foliage_quality",target))==target:return
	var crown:ArrayMesh=new()._crown_mesh(target+1)
	for batch in bank.get_children():
		var label:=str(batch.name)
		if batch is MultiMeshInstance3D and not label.begins_with("FarBank"):
			batch.multimesh.mesh=crown
			batch.lod_bias=[.58,.78,1.][target]
		if batch is MeshInstance3D:
			var dynamic:bool=(label=="MatriarchBark" and target>0) or (label in ["Grove00Bark","Grove01Bark"] and target==2)
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if dynamic else OFF
			if label=="HangingIvy":batch.visibility_range_end=24.+target*10.
			if label=="HoneySeeds":batch.visibility_range_end=29.+target*7.
			if label=="VelvetFans":batch.visibility_range_end=19.+target*8.
	bank.set_meta("foliage_quality",target)

func _at(x:float,z:float) -> Vector3:
	return height_at.call(x,z)

static func _dir(angle:float) -> Vector3:
	return Vector3(cos(angle),0.,sin(angle))

func _collide(p:Vector3, radius:float, y:=2.8) -> void:
	var shape:=CylinderShape3D.new()
	shape.radius=radius
	shape.height=y
	var solid:=CollisionShape3D.new()
	solid.shape=shape
	solid.position=p+UP*(y*.5-.16)
	obstacles.add_child(solid)

func _bits(label:String, writer:MeshWriter, mat:Material, fade_out:=0., shadow:=false) -> void:
	if writer.ix.is_empty(): return
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=writer.make()
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else OFF
	if fade_out>0.:
		node.visibility_range_end=fade_out
		node.visibility_range_end_margin=1.5
	windwood.add_child(node)
	tri_count+=writer.ix.size()/3

func _store(section:String, skyline:=false, shadow:=false) -> void:
	_bits(section+"Bark",bough,bark,0.,shadow)
	bough=MeshWriter.new()
	if placements.is_empty(): return
	var mm:=MultiMesh.new()
	# Inflate a shared envelope to cover all branch-head LODs. This avoids
	# scanning every instance at render time when the governor swaps meshes.
	var unit:=AABB(Vector3(-1.32,-1.23,-1.32),Vector3(2.64,2.52,2.64))
	var hull:AABB=placements[0]*unit
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=skyline_head if skyline else head
	mm.instance_count=placements.size()
	for i in placements.size():
		mm.set_instance_transform(i,placements[i])
		mm.set_instance_color(i,rgb[i])
		hull=hull.merge(placements[i]*unit)
	mm.custom_aabb=hull
	var leaves:=MultiMeshInstance3D.new()
	leaves.name=section+"Leaves"
	leaves.multimesh=mm
	leaves.custom_aabb=hull
	leaves.material_override=leaf
	leaves.cast_shadow=OFF
	leaves.lod_bias=[.58,.78,1.0][q]
	leaves.extra_cull_margin=.14
	windwood.add_child(leaves)
	tri_count+=placements.size()*mm.mesh.surface_get_array_index_len(0)/3
	heads+=placements.size()
	placements.clear()
	rgb.clear()

# Bent, fluted stems. Use a transported ring frame so the local grain turns
# along the branch, not in world Y. The seam repeats an integer number of UVs.
func _wood(pts:Array, radii:Array, count:int, tint:Color, groove:=.081, moss:=.15) -> void:
	# Round the major forks with Catmull-Rom interpolation; leave the last
	# taper inside its flower head. Ambient twigs keep their simple profile.
	if count>=9 and pts.size()>3 and radii[0]>.24:
		var passing:Array=[pts[0]]
		var width:Array=[radii[0]]
		var last:=pts.size()-1
		var fine:=3 if count>12 else 2
		for i in last:
			var a:Vector3=pts[maxi(0,i-1)]
			var b:Vector3=pts[i]
			var c:Vector3=pts[i+1]
			var d:Vector3=pts[mini(last,i+2)]
			for j in range(1,fine):
				var t:=float(j)/fine
				passing.append(b.cubic_interpolate(c,a,d,t))
				width.append(lerpf(radii[i],radii[i+1],t))
			passing.append(c)
			width.append(radii[i+1])
		pts=passing
		radii=width
	var along:=0.
	var end:=pts.size()-1
	var x_axis:=Vector3.RIGHT
	var repeats:=maxi(1,roundi(TAU*radii[0]/5.4))
	var phase:=float(bough.p.size()%257)*.0893
	for i in pts.size():
		var p:Vector3=pts[i]
		var tangent:Vector3=(pts[mini(end,i+1)]-pts[maxi(0,i-1)]).normalized()
		if i==0 and absf(x_axis.dot(tangent))>.86: x_axis=Vector3.BACK
		x_axis=(x_axis-tangent*x_axis.dot(tangent)).normalized()
		var z_axis:=x_axis.cross(tangent)
		if i: along+=p.distance_to(pts[i-1])
		var curr:=bough.p.size()
		var v:=along*.25+phase
		var lift:=.74+.26*smoothstep(-.32,1.46,along)
		var ta:=phase+.172*along
		var u:float
		for j in count+1:
			u=float(j)/count
			var a:=TAU*u+ta
			var k:=TAU*u
			var rib:=sin(k*3.+phase+.146*along)*.76+cos(k*5.-phase)*.58+sin(k*2.+.35*along)*.34
			var n:=x_axis*cos(a)+z_axis*sin(a)
			var radial:float=radii[i]*(1.+rib*groove)
			var pigment:=tint.lerp(OLIVE,clampf(moss*(.45+.65*n.y+.37*cos(k*2.+phase)),0.,.97))
			pigment*=lift*(.943+rib*groove*1.02+.061*sin(k+phase))
			var outward:Vector3=(n+tangent*.109+(x_axis*-sin(a)+z_axis*cos(a))*groove*1.8*sin(k*3.8)).normalized()
			# Local growth stresses break up the longitudinal grain without
			# breaking the wrap: k differs by one whole turn on the seam.
			var whorl:=.032*sin(k*2.+phase+along*2.15)+.018*cos(k*3.-along*3.89)
			bough.add(p+n*radial,outward,pigment,Vector2(u*repeats+whorl,v))
			if i and j:
				var ii:=curr+j
				bough.quad(ii-count-2,ii-count-1,ii,ii-1)

# True curled, serrated blade with a pale raised vein. The broad tip can
# bunch together with other blades, but keeps its own cut silhouette.
static func _blade(w:MeshWriter, foot:Vector3, growth:Vector3, facing:Vector3, width:float, shade:Color, lit:Color, curl:float) -> void:
	var f:=growth.normalized()
	var across:=facing.cross(f).normalized()
	var n:=f.cross(across)
	var m:=foot+growth*.53+n*curl
	var middle:=shade.lerp(lit,.54)
	var start:=w.add(foot,n,shade,Vector2(.5,.015))
	w.add(m+across*width,(n+across*.47).normalized(),middle*.93,Vector2(1.,.51))
	w.add(m+n*.26*width,n,middle*1.075,Vector2(.5,.56))
	w.add(m-across*width,(n-across*.47).normalized(),middle*.98,Vector2(0.,.51))
	w.add(foot+growth,(n+f*.42).normalized(),lit,Vector2(.5,1.))
	w.tri(start,start+2,start+1)
	w.tri(start,start+3,start+2)
	w.tri(start+1,start+2,start+4)
	w.tri(start+2,start+3,start+4)

# One deeply scalloped small branch head, instanced in tilted overlapping
# bouquets. Outer rings of folded leaves peel away from the closed core.
func _crown_mesh(tier:int) -> ArrayMesh:
	var w:=MeshWriter.new()
	var sides:int=[5,6,7,8][tier]
	var bottom:=w.add(Vector3(.07,-.57,-.03),Vector3(0,-1.,0),Color(.55,.69,.76),Vector2(.5,-1.))
	var top:=w.add(Vector3(-.18,.92,.01),UP,Color(.98,1.,.85),Vector2(.5,-1.))
	for k in sides:
		var a:=TAU*k/sides
		var out:=_dir(a)
		var offset:=_dir(a+.43)
		var r:=.64+.136*cos(3.*a-.8)
		w.add(out*r+UP*(-.21+.171*sin(a*3.)),(out-UP*.36).normalized(),Color(.67,.84,.83)*(.88+.1*cos(k*3.)),Vector2(.5,-1.))
		w.add(offset*(1.29-r*.92)+UP*(.42+.18*sin(2.*a)),(offset+UP*.75).normalized(),Color(.9,.98,.89)*(.95+.071*cos(k)),Vector2(.5,-1.))
	for k in sides:
		var a:=2+k*2
		var b:=2+((k+1)%sides)*2
		w.tri(bottom,b,a)
		w.quad(a,b,b+1,a+1)
		w.tri(top,a+1,b+1)
	var lods:Dictionary={}
	for k in int([3,6,11,15][tier]):
		if k==4 and tier>0: lods[.026]=w.ix.duplicate()
		if k==9 and tier>1: lods[.012]=w.ix.duplicate()
		var a:=k*2.399961
		var out:=_dir(a)
		var t:=.031+.748*sin(k*1.81-.92)
		var hop:=.04+.228*cos(k*1.69+.87)
		var foot:=out*.28+UP*hop
		var grow:=_dir(a+.14*sin(k))*(.72+.19*cos(k*1.18))+UP*t
		var lip:=Color(.97,.98,.85).lerp(Color(.68,.87,.82),.5+.43*sin(k*1.51))
		var norm:=(UP+out*.81+_dir(a+PI*.5)*.52*sin(3.*a)).normalized()
		_blade(w,foot,grow,norm,.179+.071*cos(k*1.57),Color(.39,.66,.69),lip,.16)
	return w.make(lods)

func _spray(center:Vector3, radius:float, rgb0:Color, angle:float, amount:float, roll:=.0) -> void:
	var basis:=Basis(Vector3.UP,angle)*Basis(Vector3.FORWARD,roll)
	var sc:=Vector3(radius,amount*radius,radius*(.88+.12*cos(3.83*angle)))
	placements.append(Transform3D(basis.scaled_local(sc),center))
	rgb.append(rgb0)

func _tree(p:Vector3,h:float,habit:int,far:bool) -> void:
	stems+=1
	var angle:=rng.randf_range(.01,TAU)
	var d:=_dir(angle)
	var s:=d.cross(UP)
	var r:=h*rng.randf_range(.045,.065)
	if habit==1: r*=.82
	var spread:=h*(.272 if habit==0 else .19 if habit==1 else .25)
	var tint:Color=LEAF_TONES[rng.randi_range(0,LEAF_TONES.size()-1)]
	tint=tint.lerp(Color("266855"),.40 if far else 0.)
	var col:=WOOD.lerp(Color("604536"),.22+.21*cos(angle*2.7))
	if not far: _collide(p,r*1.03)
	var sweep:=.47+.62*sin(angle*2.83)
	if habit==2: sweep*=1.24
	var knee:=p+UP*h*.195+d*r*.28
	var fork:=p+UP*h*(.426+.049*cos(angle*3.47))+d*h*(.061*sweep)
	var shoulder:=p+UP*h*(.63+.058*cos(angle*3.47))+d*h*(.074*sweep)+s*h*.047
	var top:=p+UP*h+s*h*(.109*sweep)-d*h*.037
	var st:=[p-UP*r,knee,fork,shoulder,shoulder.lerp(top,.59)-d*.48,top]
	var thickness:=[r*1.63,r,r*.79,r*.72,r*.44,r*.105]
	if far:
		_wood([p-UP,fork,shoulder,top],[r*1.48,r*.76,r*.57,.08],5,col,.095,.46)
	else:
		_wood(st,thickness,6+q,col,.11,.39)
		# Low flaring roots follow the exact terrain rather than a level disc.
		for i in 3+q:
			var a:=angle+float(i)*2.39996
			var out:=_dir(a)
			var pos:=p+out*r*(2.27+.79*cos(a*3.))
			var toe:=_at(pos.x,pos.z)
			var heel:=p+out*r*.98
			var bend:=_at(heel.x,heel.z)+UP*r*.53
			_wood([p+UP*r*1.86,bend,toe-UP*.076],[r*.5,r*.41,r*.09],4+q,col,.12,.87)
	_spray(top,h*.229,tint.lightened(.084),angle,.75 if habit==1 else .58,.2)
	if q>0 and not far and habit!=1:
		var elbow:=fork-s*r+UP*.44
		var bud:=elbow-s*r*2.95+d*r*.61+UP*.55
		_wood([fork,elbow,bud],[r*.3,r*.24,.048],4,col,.11,.73)
		_spray(bud,r*2.48,tint*.91,angle-.75,.56,.27)
	for j in (3 if far else 4 if habit!=0 else 5):
		var a:=angle+j*2.39996
		var out:=_dir(a)
		var origin:Vector3=fork if j==0 or (habit==2 and j==2) else shoulder
		var reach:=spread*(1.12+.187*cos(a*2.36))
		var end:=origin+out*reach+UP*h*(.217+.119*sin(a*2.6))
		if j==0: end.y=maxf(end.y,p.y+3.83)
		var elbow:=origin+out*reach*.52+UP*(end.y-origin.y)*(.29+.29*sin(j+angle))+d*.28
		var mid:=elbow.lerp(end,.47)-s*.23
		if far:
			_wood([origin,elbow,end],[r*.62,r*.37,.05],4,col,.07,.45)
		else:
			_wood([origin,elbow,mid,end],[r*.57,r*.42,r*.30,r*.096],4+q,col,.093,.65)
		var shade:=tint.lerp(Color("276e51"),.14+.09*cos(j*2.15))
		var radius:=h*(.221+.031*sin(2.42*a))
		_spray(end,radius,shade,a,.63+.13*sin(a*1.34),.28*sin(a))
		if far or (q==0 and j%2==1): continue
		var side:=out.cross(UP)*(.78 if j%2==0 else -.76)
		var end2:=mid+side*radius+UP*radius*(.54+.35*sin(a*1.14))
		_wood([elbow,mid+side*r*.91,end2],[r*.29,r*.22,.043],4,col,.04,.65)
		var tip_shade:=tint.lerp(Color("bfca5e"),.12+.12*cos(3.47*a))
		_spray(end2,radius*.76,tip_shade,a+.27,.64,.41*sin(a*1.79))
		if q>0 and (q==2 or j%2==0):
			_spray(mid+UP*.34,radius*.72,shade*.82,a-.43,.55,.31*cos(a))
		if j==1 or (j==2 and q>0):
			var upper:=mid.lerp(top,.54)
			_spray(upper,radius*.98,tint*.94,a+.164,.73,.11*sin(a*1.67))

func _skyline() -> void:
	# Two irregular spruce-height waves tucked behind the contour. These
	# silhouettes belong to the valley, never to the walkable mesh.
	for edge in 4:
		rng.seed=177298+edge*17
		for i in 11:
			var u:float=(float(i)+rng.randf_range(.04,.84))/11.
			var ridge:=sin((u+.73*edge)*8.8)
			var off:=3.6+1.66*ridge+rng.randf_range(.24,4.87)
			var h:=12.3+2.94*sin(10.73*u+edge)+rng.randf_range(-2.2,3.8)
			var p:=Vector3.ZERO
			if edge<2:
				p=Vector3((24.+off)*(-1. if edge==0 else 1.),-.57,-36.+u*57.)
			else:
				p=Vector3(-29.+u*58.,-.84,14.+off if edge==2 else -31.-off)
			if q==0 and i in [3,7,9]:
				# Advance the private stream even when the most distant row is culled.
				rng.randf()
				rng.randf()
				rng.randi_range(0,LEAF_TONES.size()-1)
				continue
			_tree(p,h,i%3,true)
		_store("FarBank%02d"%edge,true)

func _mother(o:Vector3) -> void:
	stems+=1
	_collide(o+Vector3(-.09,0,0),1.08,3.7)
	var warm:=Color("7c503e")
	var dark:=Color("593f34")
	var axis:=[o-UP*.61,o+Vector3(.09,.37,-.06),o+Vector3(.08,1.31,-.06),
		o+Vector3(-.21,2.52,.17),o+Vector3(-.83,3.57,.23),
		o+Vector3(-1.07,4.34,.01),o+Vector3(-.74,5.09,-.34),
		o+Vector3(.73,6.43,-.75),o+Vector3(1.47,7.77,-.7),
		o+Vector3(1.16,8.65,-1.03),o+Vector3(2.21,9.98,-1.71),o+Vector3(1.73,11.86,-1.58)]
	var radii:=[1.89,1.52,1.17,1.02,1.17,1.08,.94,.77,.62,.47,.35,.094]
	_wood(axis,radii,18+q*6,warm,.135,.32)
	# Nine uneven buttresses. The long ones snake away from busy footpaths;
	# bracing ridges and short green tendrils emerge from their living cambium.
	for j in 9:
		var a:=.17+TAU*j/9.+.16*sin(j*2.15)
		var reach:float=[3.04,2.16,1.91,2.81,2.99,2.75,3.1,3.21,2.66][j]
		var out:=_dir(a)
		var far:=_dir(a+.32*sin(j*3.48)+.17)
		var side:=out.cross(UP)
		var p0:Vector3=axis[3]+out*.56+UP*.48*sin(j*2.46)
		var p1:Vector3=axis[2]+out*1.04+side*.21+UP*(.32+.34*cos(a*4.68))
		var p2:=o+out*1.38+UP*.77
		var p3:=o+out*reach*.75+side*.21*sin(j*2.)
		p3.y=_at(p3.x,p3.z).y+.21
		var p4:=o+far*reach
		p4.y=_at(p4.x,p4.z).y-.084
		_wood([p0,p1,p2,p3,p4],[.3,.403,.387,.219,.047],9+q,dark.lerp(warm,.57),.142,.69)
		if q>0:
			_wood([p1+out*.24,p2+out*.31,p3+UP*.163,p4],[.106,.084,.085,.013],4,OLIVE,.092,.73)
			var fork:=p3+side*.56+out*.56
			fork.y=_at(fork.x,fork.z).y-.084
			_wood([p2,p3+side*.132,fork],[.183,.152,.036],5,dark,.124,.67)
		_fern(p3+UP*.101,.29+.23*sin(j*6.59),a)
	# Forest-side arm, garden-side split, rear and over-trail crown.
	var arms:=[
		[4, Vector3(-2.15,4.68,.7),Vector3(-3.39,4.78,1.25),Vector3(-4.84,5.16,1.75),Vector3(-6.07,6.5,1.15),.77],
		[5, Vector3(-2.4,5.75,-.53),Vector3(-3.09,6.88,-1.63),Vector3(-3.46,7.13,-2.91),Vector3(-4.2,8.5,-3.3),.65],
		[6, Vector3(.26,5.37,.96),Vector3(1.95,5.22,1.31),Vector3(3.61,5.64,1.74),Vector3(4.44,6.83,2.02),.67],
		[7, Vector3(1.4,6.78,-2.2),Vector3(2.61,6.75,-3.27),Vector3(3.5,7.38,-4.76),Vector3(3.47,8.33,-5.27),.59],
		[6, Vector3(-1.36,5.99,.91),Vector3(-2.12,6.28,2.27),Vector3(-2.52,7.08,3.44),Vector3(-3.6,7.7,4.17),.54],
		[8, Vector3(.36,8.42,.25),Vector3(-1.22,8.4,.31),Vector3(-2.1,9.25,1.15),Vector3(-2.31,10.43,1.31),.48],
		[8, Vector3(2.39,8.82,-.19),Vector3(3.68,8.76,-.22),Vector3(4.61,9.35,.03),Vector3(5.3,10.6,-.65),.427],
		[9, Vector3(.13,9.53,-1.87),Vector3(-.28,9.98,-2.2),Vector3(-1.16,10.08,-2.58),Vector3(-1.72,10.85,-3.12),.34],
		[5, Vector3(-1.19,4.73,-1.17),Vector3(-.95,4.64,-2.98),Vector3(-1.57,5.37,-3.92),Vector3(-1.37,6.47,-5.12),.53]]
	for j in arms.size():
		var a:Array=arms[j]
		var pts:=[axis[a[0]],o+a[1],o+a[2],o+a[3],o+a[4]]
		var r:float=a[5]
		var dir:=Vector3(a[4].x,0.,a[4].z).normalized()
		var lateral:=dir.cross(UP)
		var hue:=Color("5bb874").lerp(Color("aec543"),.49+.4*cos(j*1.84))
		_wood(pts,[r,r*.87,r*.68,r*.51,r*.18],10+q,warm,.139,.53)
		_bouquet(pts[4],dir,2.03+.29*sin(j*2.76),hue,.77*j)
		for k in 2:
			var sign0:=1. if k else -1.
			var x:Vector3=pts[2+k]
			var v:=lateral*sign0
			var u:=x+v*.78+UP*(.37+.31*sin(j+k))
			var y:=u+dir*.84+v*.57+UP*.57
			var z:=y+dir*.37+UP*(.83+.28*cos(j*3.5+k))
			_wood([x,u,y,z],[r*.55,r*.43,r*.24,.06],5+q,warm,.143,.61)
			_bouquet(z,v,1.36+.36*cos(j*1.76+k),hue*.91,j+k*1.16)
			if q>0:
				var lower:Vector3=y+v*.76-dir*.21+UP*.22
				_wood([u,y,lower],[r*.29,r*.147,.021],4,warm,.076,.54)
				_spray(lower,1.04,hue*.82,.5*j,.5,.22*sin(j))
			if j<=4 or j==8:
				_ivy(y,1.52+.64*cos(j*3.71+k)+.47*k,j*3.+k,true)
				_ivy(pts[3].lerp(pts[2],.34+k*.23),1.29+.48*sin(j+k*1.67),j*3.69+k,false)
		_fern(pts[2]+UP*r*.56,.44,j)
		if j==0 or j==2 or j==8:
			_ivy(pts[3],1.92,j*3.+3.7,true)
	# A braid is grown from the same centreline, taking the load from the
	# lower forks. It is never a straight helix around a straight cylinder.
	for j in 7:
		var a:=j*TAU/7.
		var pts:=[]
		var radii2:=[]
		for k in 9:
			var angle:=a+.197*k+.387*sin(a*3.28+float(k)*.63)
			pts.append(axis[k]+_dir(angle)*radii[k]*(.929+.068*cos(k*1.9+a)))
			radii2.append((.199+.076*cos(k*.73+a))*radii[k])
		radii2[8]=.01
		_wood(pts,radii2,8+q,dark.lerp(warm,.43),.133,.39)
	_bouquet(axis[11],Vector3.RIGHT,2.62,Color("bdd05f"),.96)
	_bouquet(axis[10],Vector3.FORWARD,2.83,Color("819e3f"),.36)
	# Fungi follow the load-bearing bark ridges in uneven flights. Their pale
	# undersides catch the afternoon sun, not an emissive overlay or light.
	for patch in [[2.87,1.11,4],[1.84,2.04,5],[.23,1.39,4],[-1.33,1.05,3],[-2.63,2.31,4]]:
		for i in patch[2]:
			var a:float=patch[0]+sin(i*2.32)*.17+i*.109
			var h:float=patch[1]+i*.237
			var k:=1
			while axis[k+1].y-o.y<h:k+=1
			var t:=inverse_lerp(axis[k].y-o.y,axis[k+1].y-o.y,h)
			var stem:Vector3=axis[k].lerp(axis[k+1],t)
			var radius:=lerpf(radii[k],radii[k+1],t)
			var normal:=_dir(a)
			var heel:=stem+normal*radius*.75
			_bracket(heel,normal,.77+.15*sin(i*1.88+a)-i*.041,a)
			if i==1:_fern(heel+normal*.51,.32,a)

func _bouquet(p:Vector3,d:Vector3,r:float,hue:Color,a:float) -> void:
	_spray(p,r,hue,a,.7,.27*sin(a))
	var s:=d.cross(UP)
	_spray(p+d*.76*r+s*.26*r-UP*.16*r,r*.82,hue*.82,a+.53,.66,.37)
	_spray(p-d*.32*r-s*.566*r+UP*.21*r,r*.78,hue.lightened(.08),a-.73,.76,-.47)
	if q>0:
		_spray(p-d*.46*r+s*.52*r-UP*.09*r,r*.78,hue*.69,a-.52,.46,.31)
		_spray(p+d*.27*r+s*.46*r+UP*.44*r,r*.66,hue.lightened(.064),a+.65,.75,.22)
		if q>1:
			_spray(p+d*.67*r-s*.61*r+UP*.11*r,r*.52,hue*.94,a+.57,.71,-.32)

func _fern(p:Vector3,r:float,angle:float) -> void:
	for i in 6+q*2:
		var t:=angle+i*2.39996
		var d:=_dir(t)
		var growth:=(d*(.76+.24*cos(1.18*t))+UP*(.32+.43*sin(t*3.2)))*r
		_blade(tassel,p,growth,UP-d*.35,r*.131,Color("285437"),Color("c9ce66"),r*.26)

func _ivy(p:Vector3,length:float,a:float,pearls:bool) -> void:
	var side:=_dir(a)
	var middle:=p-UP*length*.46+side*.135
	var toe:=p-UP*length-side*.034
	_wood([p,middle,toe],[.037,.028,.012],3,Color("547148"),.06,.61)
	var n:=6+q*3
	for i in n:
		var t:=float(i+1)/(n+1)
		var stem:=p.lerp(middle,t*2.) if t<.5 else middle.lerp(toe,(t-.5)*2.)
		var d:=_dir(a+i*2.39996)
		var r:=(.38-.184*t)*(.95+.22*sin(a*.95+i*3.41))
		_blade(tassel,stem,(d*.66-UP)*r,d,r*.339,Color("296041"),Color("acc649"),.084)
	if pearls:
		_droplet(toe,.092+.041*cos(a*1.37))

func _droplet(p:Vector3,r:float) -> void:
	var start:=amber.add(p,UP,Color("dd862b"),Vector2.ZERO)
	amber.add(p-UP*r*3.1,-UP,Color("fff3ae"),Vector2.ZERO)
	for i in 6:
		var d:=_dir(TAU*i/6.)
		amber.add(p-UP*r*1.8+d*r,d,Color("ffba3d"),Vector2.ZERO)
	for i in 6:
		var a:=start+2+i
		var b:=start+2+(i+1)%6
		amber.tri(start,a,b)
		amber.tri(start+1,b,a)

# Original repeatable woodcut, 128 x 128 luminance only. Little folded
# blades are printed in four depths on the crowns. It is generated just
# once per grove; no image files, alpha channel or surface readbacks.
static func _impression() -> Texture2D:
	var brush := RandomNumberGenerator.new()
	brush.seed=329391
	var pixels:=PackedByteArray()
	pixels.resize(128*128)
	pixels.fill(64)
	for i in 148:
		var angle:=brush.randf_range(.01,TAU)
		var dx:=cos(angle)
		var dy:=sin(angle)
		var xx:=brush.randi_range(0,127)
		var yy:=brush.randi_range(0,127)
		var length:=brush.randf_range(9.,16.)
		var width:=brush.randf_range(3.9,7.2)
		var tint:=brush.randf_range(108.,204.)+15.*sin(i*.1)
		var spanx:=ceili(absf(dx)*length+absf(dy)*width)
		var spany:=ceili(absf(dy)*length+absf(dx)*width)
		for y in range(-spany,spany+1):
			for x in range(-spanx,spanx+1):
				var along:float=(dx*x+dy*y)/length
				if absf(along)>1.:continue
				var side:float=(dy*x-dx*y)/width+.26*along*along
				var h:=1.-absf(along)*(.43+.57*absf(along))
				if absf(side)>h:continue
				var lit:=tint+23.*along+(-16. if side<0. else 13.)
				if absf(side)<.085*(1.-along*.33): lit+=31.
				if absf(side)>.88*h: lit+=16.
				pixels[((yy+y)&127)*128+((xx+x)&127)]=clampi(roundi(lit),18,255)
	var stamp:=Image.create_from_data(128,128,false,Image.FORMAT_L8,pixels)
	stamp.generate_mipmaps()
	return ImageTexture.create_from_image(stamp)

func _bracket(p:Vector3,out:Vector3,r:float,tilt:float) -> void:
	var yaw:=out.cross(UP)
	var n:=6+q*2
	var base:=shelf.add(p-UP*.085,-UP,Color("bb7952"),Vector2.ZERO)
	var lip:=shelf.add(p+UP*.096,UP,Color("9b4421"),Vector2.ZERO)
	for k in n+1:
		var t:=2.*float(k)/n-1.
		var a:=t*1.22
		var d:=out*cos(a)+yaw*sin(a)*.75
		var radial:=d*r*(.919+.062*sin(k*2.39+tilt))
		var y:=UP*(.037*cos(k*1.84+tilt)+t*.066*cos(tilt*7.1))
		var v:=shelf.add(p+y+radial*.95-UP*.057,(-UP+d).normalized(),Color("f7c37a")*(.87+.13*cos(k*2.91)),Vector2.ZERO)
		shelf.add(p+y+radial,d,Color("ffd482"),Vector2.ZERO)
		shelf.add(p+y*.82+radial*.844+UP*.031,(UP+d*.46).normalized(),Color("ce6026"),Vector2.ZERO)
		shelf.add(p+y*.64+radial*.63+UP*.06,UP,Color("f6a64a"),Vector2.ZERO)
		if k:
			shelf.tri(base,v-4,v)
			shelf.quad(v-4,v-3,v+1,v)
			shelf.quad(v-3,v-2,v+2,v+1)
			shelf.quad(v-2,v-1,v+3,v+2)
			shelf.tri(lip,v-1,v+3)
