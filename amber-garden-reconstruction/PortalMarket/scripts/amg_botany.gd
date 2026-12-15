extends RefCounted
## Portal Market 2.13 · ID9 only. The caller owns crop rules and persistence.
## This module owns only shapes, optical responses and visible seed sockets.
## No per-plant process, store timer, biological simulation or global resource.
const ROOT := &"AmberBotany"
const KIT := "res://scripts/amg_botany_fables.res"
const INK := "res://scripts/amg_botany.gdshader"
const VEIL := "res://scripts/amg_botany_glaze.gdshader"
const FAMILY := [0,1,2,0,1,3,0,3,4,2,1,5]
const ELDER := Vector3(-13.6,0.,-24.3)
# kind, root x,z, scale, facing angle, inclination, optional seed socket.
# The opening through z=8.1..9.0 leads under the corollas and around the water.
# West and east lanes keep legacy pollen, bud, table and deposits free.
const GIANTS := [
	[0,4.40,6.45,5.23,-.88,1.25,0],
	[1,6.95,6.46,6.17,-.41,1.08,1],
	[2,12.14,6.19,4.81,-.65,1.13,2],
	[3,16.0,6.60,6.92,-.88,1.18,3],
	[10,18.55,6.22,5.12,-.94,1.81,-1],
	[6,7.37,10.52,6.87,-2.16,1.18,-1],
	[7,12.02,10.26,3.98,-2.46,1.38,-1],
	[5,15.52,9.72,5.26,-2.74,1.51,-1],
	[4,-6.50,7.50,6.47,2.09,1.58,4],
	[5,-10.0,6.90,4.69,2.65,1.23,5],
	[7,-14.6,7.30,6.73,2.34,1.08,-1],
	[0,-17.39,7.80,5.35,1.13,1.25,-1],
	[8,17.,-25.,5.73,-.84,.85,6],
	[11,12.,-26.,6.73,.54,1.17,7],
	[9,18.12,-20.4,4.76,-1.69,1.11,-1],
	[7,4.46,2.35,3.81,-.53,1.45,-1],
	[10,4.61,-1.74,5.22,.16,1.67,-1],
	[0,-4.42,2.31,4.67,.76,1.23,-1],
	[3,-5.22,-2.45,3.17,.67,1.28,-1],
	[6,-4.39,-5.76,4.65,.82,.98,-1],
	[2,4.71,-5.62,3.74,-.59,1.03,-1],
	[4,-18.96,-11.87,4.81,2.66,1.54,-1],
	[1,-15.86,-15.14,4.11,.81,1.11,-1],
	[9,15.71,-28.19,7.71,-.28,1.08,-1]]
# x,z of seeds (visual) and x,z of a guaranteed approach on the ground.
const SOCKETS := [
	[4.4,6.80,4.30,7.92],[7.5,6.95,7.31,8.05],
	[11.5,6.70,11.44,7.83],[16.,6.95,15.23,7.68],
	[-6.50,7.1,-6.48,6.08],[-10.,6.5,-10.,5.46],
	[17.,-24.6,16.65,-23.63],[12.,-25.6,12.26,-24.68]]
const DISTANT := [
	[-32.,-2.,-3.,18.,.23],[-28.,-.4,12.,14.,-.72],
	[-22.,-2.,19.5,19.,1.4],[-8.,-3.,24.,16.,1.74],
	[14.,-1.,23.5,18.5,-1.3],[27.,-3.,16.,22.3,2.4],
	[33.,-2.,-3.,18.5,.4],[35.,-1.,-19.,21.6,1.2],
	[25.,-3.,-34.,19.,2.8],[5.,-1.6,-40.,15.4,.28],
	[-22.,-1.,-35.,14.1,.37],[-33.,-2.7,-19.,21.4,-1.17]]
const SECTORS := [
	# foliage arcs, anchored outside the main play lines rather than scattered
	# all over the map: x, z, radius, cluster scale, companion code
	[[4.28,6.62,.65,.79,3],[6.79,6.27,.64,.65,0],[7.36,10.45,.96,1.05,1],[9.90,10.11,.58,.52,3],
	 [11.96,6.32,.81,.95,0],[12.52,10.06,.65,.77,2],[16.36,6.31,.91,1.15,3],
	 [18.34,6.37,1.24,1.34,0],[15.6,9.65,.67,.91,1],[19.79,5.81,.61,.76,2]],
	[[-6.8,7.63,.65,.92,3],[-9.84,7.16,.60,.84,1],[-12.3,10.41,.84,.83,2],
	 [-14.6,7.34,1.14,.91,0],[-15.72,7.73,.46,1.1,3],[-13.40,7.46,.75,.91,2],
	 [-17.42,7.50,1.08,1.21,3],[-19.11,6.23,.85,1.04,1],
	 [-6.12,10.68,1.11,1.14,0],[-4.7,2.55,.61,.79,0],[4.63,2.53,.61,.72,3],
	 [-5.05,-2.78,.74,.91,2],[4.65,-1.62,.64,.72,1]],
	[[16.97,-25.57,1.32,1.22,0],[15.57,-28.06,.92,1.12,3],
	 [12.13,-26.44,1.1,.96,2],[19.18,-20.36,1.36,1.18,1],
	 [14.41,-27.12,1.41,1.47,0],[13.17,-26.32,.68,.84,3],[16.91,-26.42,.82,1.,1],
	 [17.33,-18.48,1.,1.65,0],[15.46,-16.24,1.17,.98,2]],
	[[-15.98,-15.33,.75,1.1,3],[-19.11,-11.96,1.26,.87,0],
	 [-20.94,-19.35,1.02,1.61,0],[-17.74,-23.66,.72,.95,2],
	 [-9.36,-25.82,.81,1.24,1],[-6.06,-25.53,.83,.72,3]]]
const EDGES := ["SeaFern","Spindle","Bonnet","Dew"]

class Grove extends Node3D:
	var dye:ShaderMaterial
	var film:ShaderMaterial
	var climate:=Vector3(.43,.21,0.)
	# Optional shared hook for the local weather director.
	func set_weather(wind:float,wetness:float)->void:
		climate.x=clampf(wind,0.,1.) if is_finite(wind) else .43
		climate.y=clampf(wetness,0.,1.) if is_finite(wetness) else .21
		dye.set_shader_parameter(&"wind",climate.x)
		film.set_shader_parameter(&"wind",climate.x)
		dye.set_shader_parameter(&"rain",climate.y)
	func set_dusk(amount:float)->void:
		climate.z=clampf(amount,0.,1.) if is_finite(amount) else .0
		dye.set_shader_parameter(&"dusk",climate.z)
	# Future quest logic may hide only the pearls, not the physical basket.
	func set_seed_ready(i:int,ready:bool)->void:
		var seeds:=get_node_or_null("AmberSeed%02d/SeedCluster"%i) as Node3D
		if seeds:seeds.visible=ready

static func _palette(data:Resource)->Array:
	# Owned by the lazy-loaded kit (and released with its last user). Direct
	# stand-alone calls to cultivar() also reuse the atlas and two shaders.
	if data.has_meta(&"_amg_inks"):return data.get_meta(&"_amg_inks")
	var image:=Image.create_from_data(192,192,false,Image.FORMAT_RGBA8,data.get_meta(&"pigment"))
	image.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(image)
	var dye:=ShaderMaterial.new()
	dye.shader=load(INK)
	dye.resource_name="AmberGouache"
	dye.set_shader_parameter(&"pigment",texture)
	var film:=ShaderMaterial.new()
	film.shader=load(VEIL)
	film.resource_name="AmberGlaze"
	film.set_shader_parameter(&"pigment",texture)
	var result:=[dye,film]
	data.set_meta(&"_amg_inks",result)
	return result

static func _make(base:Vector3,s:float=1.,yaw:float=0.,pitch:float=0.)->Transform3D:
	return Transform3D((Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)).scaled(Vector3.ONE*s),base)

static func _pt(row:Array)->Vector3:
	return Vector3(row[0],row[1],row[2])

static func _put(parent:Node3D,data:Resource,label:String,pose:Transform3D,title:String="")->MeshInstance3D:
	var setlist:Dictionary=data.get_meta(&"parts")
	var obj:=MeshInstance3D.new()
	obj.name=label if title.is_empty() else title
	obj.mesh=setlist[label]
	obj.material_override=_palette(data)[1 if label=="Film" else 0]
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.extra_cull_margin=.14
	obj.transform=pose
	parent.add_child(obj)
	return obj

static func _many(parent:Node3D,data:Resource,label:String,poses:Array,title:String)->MultiMeshInstance3D:
	var setlist:Dictionary=data.get_meta(&"parts")
	var batch:=MultiMesh.new()
	batch.mesh=setlist[label]
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.instance_count=poses.size()
	var bounds:=AABB()
	for i in poses.size():
		var pose:Transform3D=poses[i]
		batch.set_instance_transform(i,pose)
		var box:=pose*batch.mesh.get_aabb()
		bounds=box if i==0 else bounds.merge(box)
	batch.custom_aabb=bounds.grow(.16)
	var obj:=MultiMeshInstance3D.new()
	obj.name=title
	obj.multimesh=batch
	obj.material_override=_palette(data)[0]
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

static func _tag(parent:Node3D,key:String,at:Vector3,kind:int)->Marker3D:
	var marker:=Marker3D.new()
	marker.name=key
	marker.position=at
	marker.set_meta(&"kind",kind)
	parent.add_child(marker)
	return marker

## Standalone presentation for garden plots. kind 0..11; age 0 split pearl,
## 1 juvenile blades, 2 bud, 3 open flower, 4 fruit or seed lantern.
## No reward, currency, time manipulation, or dependency on the save format.
static func cultivar(kind:int,stage:int,q:int)->Node3D:
	var data:=load(KIT) as Resource
	if not data:return null
	var k:=clampi(kind,0,11)
	var age:=clampi(stage,0,4)
	var family:int=FAMILY[k]
	var actor:=Node3D.new()
	actor.name="AmberCultivar%02d_%d"%[k,age]
	actor.set_meta(&"fables",data)
	actor.set_meta(&"kind",k)
	actor.set_meta(&"stage",age)
	actor.set_meta(&"title",data.get_meta(&"names")[k])
	var h:float=data.get_meta(&"heights")[k]
	var tip:=Vector3.UP*h
	if age<2:
		var small:=("Pearl" if age==0 else "Shoots")+"%02d"%family
		_put(actor,data,small,_make(Vector3.ZERO,1.+.027*(k%3),.47*k))
	else:
		_put(actor,data,"Stem%02d"%k,Transform3D.IDENTITY)
		if age==2:
			_put(actor,data,"Lantern%02d"%family,_make(tip,1.,.51*k))
		elif age==3:
			var centre:=_make(tip,1.,0.,.39 if k not in [4,10] else .93)
			_put(actor,data,"Bloom%02d"%k,centre)
			var reach:float=data.get_meta(&"tips")[k]
			_tag(actor,"AmberPetal",centre*Vector3(0,reach,0),k).basis=centre.basis.orthonormalized()
		else:
			var fruit:=_put(actor,data,"Bounty%02d"%family,_make(tip,1.,.43*k))
			var bounds:=fruit.get_aabb()
			_tag(actor,"AmberPetal",tip+Vector3.UP*bounds.end.y,k)
		if k in [9,11] and age>=3:
			_put(actor,data,"Film",_make(tip*.68,.87,k*.48))
	_tune(actor,clampi(q,0,2))
	return actor

static func _solid(body:StaticBody3D,a:Vector3,b:Vector3,r:float)->void:
	var sweep:=CapsuleShape3D.new()
	sweep.radius=r
	sweep.height=a.distance_to(b)+2.*r
	var hull:=CollisionShape3D.new()
	hull.shape=sweep
	hull.transform=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)
	body.add_child(hull)

static func _seed(orchard:Node3D,data:Resource,seed:int,k:int,base:Vector3,seat:Vector3,sample:Callable)->void:
	var rec:Array=SOCKETS[seed]
	var basket:=Vector3(rec[0],base.y+1.,rec[1])
	var aim:=basket-seat
	var stretch:=Vector2(aim.x,aim.z).length()/.49
	var yaw:=atan2(aim.x,aim.z)
	var joint:=Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(1.,1.,stretch))
	_put(orchard,data,"Coffer",Transform3D(joint,basket),"AmberBasket%02d"%seed)
	var socket:=_tag(orchard,"AmberSeed%02d"%seed,basket,k)
	socket.set_meta(&"approach",Vector3(rec[2],sample.call(rec[2],rec[3]),rec[3]))
	socket.set_meta(&"socket",seed)
	_put(socket,data,"Seeds",_make(Vector3.ZERO,1.,yaw),"SeedCluster")

static func _specimens(orchard:Node3D,data:Resource,body:StaticBody3D,sample:Callable)->void:
	for i in GIANTS.size():
		var row:Array=GIANTS[i]
		var k:int=row[0]
		var base:=Vector3(row[1],sample.call(row[1],row[2]),row[2])
		var scale:float=row[3]
		var axis:float=row[4]
		var height:float=data.get_meta(&"heights")[k]
		var centre:=base+Vector3.UP*scale*height
		var face:=_make(centre,scale,axis,row[5])
		var stem:=_make(base,scale,axis)
		_put(orchard,data,"Stem%02d"%k,stem,"Stalk%02d"%i)
		_put(orchard,data,"Bloom%02d"%k,face,"Corolla%02d"%i)
		var reach:float=data.get_meta(&"tips")[k]
		_tag(orchard,"AmberBloom%02d"%i,face*Vector3(0,reach,0),k).basis=face.basis.orthonormalized()
		if k in [9,11]:
			_put(orchard,data,"Film",_make(base.lerp(centre,.68),scale*.84,axis),"Silk%02d"%i)
		# Only the solid lower bole blocks movement; walk below the petals.
		var bend:float=[.045,-.082,.059,-.039,.061,.084,.036,-.084,.048,-.053,.071,-.044][k]
		var high:=minf(2.42,scale*height)
		var middle:=base
		for j in 2:
			var y:=high*(j+1)*.5
			var t:=y/(scale*height)
			var next:=stem*Vector3(bend*sin(PI*t)*(1.+.31*cos(3.*t+k)),height*t,-.041*sin(t*PI)*cos(3.*t+k*.76))
			_solid(body,middle,next,scale*(.024 if j==0 else .015))
			middle=next
		if int(row[6])>=0:
			# Coffer heel is 52cm below the pearl. Seat it on the actual curved
			# stalk without moving the collection point or its approach.
			var u:=.48/(scale*height)
			var seat:=stem*Vector3(bend*sin(PI*u)*(1.+.31*cos(3.*u+k)),height*u,-.041*sin(u*PI)*cos(3.*u+k*.76))
			_seed(orchard,data,row[6],k,base,seat,sample)

static func _elder(orchard:Node3D,data:Resource,body:StaticBody3D)->void:
	_put(orchard,data,"Heartwood",_make(ELDER))
	_solid(body,ELDER-Vector3(.2,.6,.51),ELDER+Vector3(-.57,2.32,-.78),1.81)
	for pair:Array in data.get_meta(&"roots"):
		_solid(body,ELDER+_pt(pair[0]),ELDER+_pt(pair[1]),pair[2])
	var crowns:=[]
	for row:Array in data.get_meta(&"crowns"):
		crowns.append(_make(ELDER+_pt(row),row[3],row[4]))
	_many(orchard,data,"Crown",crowns,"GildedBoughs")
	var drapes:=[]
	for row:Array in data.get_meta(&"hangs"):
		drapes.append(_make(ELDER+_pt(row),row[3],row[0]))
	_many(orchard,data,"Tear",drapes,"AmberTassels")
	var i:=GIANTS.size()
	for row:Array in data.get_meta(&"bells"):
		var k:=int(row[3])
		var face:=_make(ELDER+_pt(row),row[4],row[5],row[6])
		_put(orchard,data,"Bloom%02d"%k,face,"ElderRose%02d"%i)
		var reach:float=data.get_meta(&"tips")[k]
		_tag(orchard,"AmberBloom%02d"%i,face*Vector3(0,reach,0),k).basis=face.basis.orthonormalized()
		i+=1
	_tag(orchard,"AmberSapEye",ELDER+Vector3(.4,7.10,-.50),-1)
	var hazes:=[[],[],[]]
	for j in DISTANT.size():
		var row:Array=DISTANT[j]
		hazes[j/4].append(_make(_pt(row),row[3],row[4]))
	for j in hazes.size():_many(orchard,data,"Outermost",hazes[j],"Horizon%02d"%j)

static func _undergrowth(orchard:Node3D,data:Resource,sample:Callable)->void:
	# Four habitat sectors, each with shared geometry. The largest fern thrives
	# at the sheltered edges rather than in front of the collection stations.
	for i in SECTORS.size():
		var batches:=[[],[],[],[]]
		for row:Array in SECTORS[i]:
			var k:int=row[4]
			var count:int=[3,4,5,6][k]
			for j in count:
				var yaw:float=2.41*j+.55*row[0]
				var r:float=row[2]*(j+.25)/count
				var x:float=row[0]+r*cos(yaw)
				var z:float=row[1]+r*sin(yaw)
				var scale:float=row[3]*(.72+.29*cos(j*2.7))
				var seat:=Vector3(x,sample.call(x,z),z)
				batches[k].append(_make(seat,scale,yaw))
		for k in batches.size():
			if batches[k].size():_many(orchard,data,EDGES[k],batches[k],"Habitat%d_%d"%[i,k])

static func _tune(actor:Node3D,q:int)->void:
	for obj in actor.get_children():
		if obj is Marker3D and obj.has_node("SeedCluster"):_tune(obj,q)
		if not obj is GeometryInstance3D:continue
		var mesh:ArrayMesh=obj.mesh if obj is MeshInstance3D else obj.multimesh.mesh
		var role:String=mesh.get_meta(&"role","")
		obj.lod_bias=[.31,.68,1.06][q]
		obj.visibility_range_end=0.
		match role:
			"hero":
				obj.lod_bias=[.46,.92,1.38][q]
				obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"membrane":
				obj.visible=q>0
				obj.visibility_range_end=[7.,11.,16.][q]
			"remote":obj.lod_bias=[.15,.42,.55][q]
			"small","flower":
				# The close/high-detail valley remains intact. Only Q0 can
				# cull entire specimens on the far side of the ravine.
				if q==0 and (String(obj.name).begins_with("Stalk") or String(obj.name).begins_with("Corolla")):
					obj.visibility_range_end=28.
			"crown","hanging":obj.lod_bias=[.28,.6,.83][q]
			"fringes":
				obj.visibility_range_end=[11.,16.,20.][q]
				obj.lod_bias=[.29,.49,.79][q]
			"socket":
				obj.visibility_range_end=[14.,21.,27.][q]
		obj.visibility_range_end_margin=1.1 if obj.visibility_range_end>0. else .0

static func quality(_app,root:Node3D,q:int)->void:
	if not is_instance_valid(root):return
	var orchard:Node3D=root if root.name==ROOT else root.get_node_or_null(NodePath(ROOT))
	if not orchard:return
	var grade:=clampi(q,0,2)
	_tune(orchard,grade)
	orchard.dye.set_shader_parameter(&"fine",grade>0)

static func build(_a,root:Node3D,q:int,sample:Callable)->Node3D:
	if not is_instance_valid(root) or not sample.is_valid():return null
	var prior:=root.get_node_or_null(NodePath(ROOT)) as Node3D
	if prior:return prior
	var data:=load(KIT) as Resource
	if not data or not data.has_meta(&"parts"):
		push_error("Missing Amber Garden model library: "+KIT)
		return null
	var orchard:=Grove.new()
	orchard.name=ROOT
	orchard.set_meta(&"fables",data)
	root.add_child(orchard)
	var book:=_palette(data)
	orchard.dye=book[0]
	orchard.film=book[1]
	var body:=StaticBody3D.new()
	body.name="AmberBoles"
	body.collision_layer=1
	body.collision_mask=0
	orchard.add_child(body)
	_specimens(orchard,data,body,sample)
	_elder(orchard,data,body)
	_undergrowth(orchard,data,sample)
	quality(_a,root,q)
	return orchard

