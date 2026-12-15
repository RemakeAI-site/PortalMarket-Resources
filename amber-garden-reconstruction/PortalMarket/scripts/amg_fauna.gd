extends Node3D
## Chrysalis · ID9, the hand-woven visitors of the Amber Garden.
## Seven local MultiMeshes, one ticking node. No particles, navigation,
## ownership of a crop, input actions, collision, economy or persistent timer.
const ACTOR := "AmberFauna"
const CABINET := "res://scripts/amg_fauna_codex.res"
const SAIL := preload("res://scripts/amg_fauna.gdshader")
const NAMES := ["CoralFan","HoneyPlum","GlassArrow","StarLeaf","JadeDuke","Kiwi","Nutkin"]
enum { FAN, PLUM, ARROW, STAR, DUKE, KIWI, NUTKIN }
enum { VALLEY, WEST, TERRACE, ROYAL, GROVE, TREE, POOL, GLOW, CULTIVAR }
const BIOMES := ["meadow","west","lantern","royal","grove","tree","pond","lights","planter"]
const WINGS := [1.05,.96,1.28,.6,1.,1.16,.93]
const CAPS := [13.,18.5,23.]
const TICK := [.034,.021,.0]
const LIMB := .94
const SWAY := [.165,.079,.0,.0,.077,.095,.049]

class Visitor:
	var species:int
	var zone:int
	var home:Vector3
	var origin_normal:=Vector3.UP
	var bloom_normal:=Vector3.UP
	var resting_normal:=Vector3.UP
	var flower:Vector3
	var via:Vector3
	var back:Vector3
	var root:Vector3
	var radius:float
	var length:float
	var scale_m:float
	var shift:float
	var seed:float
	var lod:int
	var field:=-1
	var age:=0.
	var attention:=0.
	var dodge:=Vector3.ZERO
	var facing:=0.
	var tilt:=0.
	var station:="away"
	var position:=Vector3.ZERO
	var flight:=0.
	var pollen:=0.
	var posed:=false
	var visible:=false

var _shots:Array[Visitor]=[]
var _nests:Array[Visitor]=[]
var _batches:Array[MultiMeshInstance3D]=[]
var _shapes:Array=[]
var _ink:ShaderMaterial
var _grade:=-1
var _fine:=PackedByteArray()
var _used:=PackedInt32Array()
var _nearest:=PackedFloat32Array()
var _grounds:Dictionary={}
var _normals:Dictionary={}
var _cam:Camera3D
var _light_source:DirectionalLight3D
var _traveller:Node3D
var _quiet:=false
var _credit:=0.
var _day:=0.
var _twilight:=0.
var _inside:=0.
var _t:=0.
var _sun:=.86
var _brightness:=-1.
var _sky_wind:=.16
var _rain:=0.
var _wind:=.16
var _wet:=0.
var _lookup:=0.
var _stages:=PackedInt32Array([-1,-1,-1])
var _kinds:=PackedInt32Array([0,0,0])
var _awakened:=PackedByteArray([0,0,0])
var _linking:=false
var _last_eye:=Vector3(0,1.64,9.34)

static func build(_a,root:Node3D,q:int,sample:Callable)->Node3D:
	if not is_instance_valid(root):return null
	var existing:=root.get_node_or_null(ACTOR)
	if existing:
		existing._quality(q)
		return existing
	var box:=load(CABINET) as Resource
	if not box or not box.has_meta(&"flight_shapes"):
		push_error("Missing Amber visitor cabinet")
		return null
	var f:=new()
	f.name=ACTOR
	root.add_child(f)
	f._shapes=box.get_meta(&"flight_shapes")
	f._create(root,sample)
	f._quality(q)
	f._advance(0.)
	return f

static func quality(app,root:Node3D,q:int)->void:
	if not is_instance_valid(root):return
	var f=root if root.name==ACTOR else root.get_node_or_null(ACTOR)
	if not f:return
	if is_instance_valid(app):
		f._cam=app.get("cam") as Camera3D
		f._light_source=app.get("sun") as DirectionalLight3D
		f._traveller=app.get("player") as Node3D
		var game=app.get("g")
		if game!=null:
			var opts=game.get("settings")
			if opts is Dictionary:
				f._quiet=bool(opts.get("reduced_motion",false)) or bool(opts.get("reduce_motion",false))
		var held=app.get("_held_quiet")
		if held is bool and held:f._quiet=true
	f._quality(q)
	f._advance(0.)

func _quality(q:int)->void:
	_grade=clampi(q,0,2)
	_ink.set_shader_parameter(&"detail",0. if _grade==0 else 1.)
	_credit=0.

# Work in the actor parent's coordinates even while an expedition is staged
# outside the scene tree. Do not retain a Marker3D from a retired garden.
func _anchor(point:Node,owner_root:Node)->Vector3:
	var p:=Vector3.ZERO
	var here:=point
	while is_instance_valid(here) and here!=owner_root:
		if here is Node3D:p=here.transform*p
		here=here.get_parent()
	return p

func _axis(point:Node,owner_root:Node)->Vector3:
	var d:=Vector3.UP
	var here:=point
	while is_instance_valid(here) and here!=owner_root:
		if here is Node3D:d=here.transform.basis*d
		here=here.get_parent()
	return d.normalized() if d.length_squared()>.0001 else Vector3.UP

func _create(root:Node3D,sample:Callable)->void:
	_ink=ShaderMaterial.new()
	_ink.shader=SAIL
	_ink.resource_name="Amber · enamel & silk"
	var east:Array[Vector3]=[]
	var west:Array[Vector3]=[]
	var grove:Array[Vector3]=[]
	var tree:Array[Vector3]=[]
	var royal:Array[Vector3]=[]
	for p:Node in root.find_children("AmberBloom*","Marker3D",true,false):
		var x:=_anchor(p,root)
		_normals[x]=_axis(p,root)
		if x.z < -10.:
			if x.x>0.:grove.append(x)
			else:tree.append(x)
		elif x.x>0.:east.append(x)
		else:west.append(x)
	for p:Node in root.find_children("RoyalBloom*","Marker3D",true,false):
		royal.append(_anchor(p,root))
	var lamp:=root.find_child("AmberLantern",true,false)
	_grounds={"east":east.size(),"west":west.size(),"grove":grove.size(),"tree":tree.size(),"royal":royal.size(),"lantern":int(lamp!=null)}
	# Flower correspondences are disjoint between flights. Formation members
	# share a loop duration and distinct docking windows at each end.
	if east.size()>=2:
		var low:=Vector3(1.28,1.98,6.12)
		_visit(FAN,VALLEY,east[1],east[0],.735,19.7,.302,0,low)
		_visit(PLUM,VALLEY,east[1],east[0],.186,19.7,.555,0,Vector3(3.47,2.66,8.43))
		_visit(PLUM,VALLEY,east[1],east[0],.148,19.7,.782,1,Vector3(4.02,2.51,8.9))
		_visit(PLUM,VALLEY,east[1],east[0],.167,19.7,.046,2,Vector3(3.02,2.21,8.12))
	if east.size()>=6:
		_visit(KIWI,VALLEY,east[5],east[2],.548,14.4,.221,0,Vector3(9.38,1.52,6.6))
		_visit(KIWI,VALLEY,east[5],east[2],.245,14.4,.54,1,Vector3(10.24,2.29,7.34))
	if east.size()>=7:
		_visit(FAN,VALLEY,east[3],east[6],.366,15.2,.085,1)
		_visit(PLUM,VALLEY,east[3],east[6],.231,15.2,.423,0)
		_visit(PLUM,VALLEY,east[3],east[6],.206,15.2,.751,2)
	if east.size()>=5 and lamp is Marker3D:
		var point:=_anchor(lamp,root)
		_visit(DUKE,TERRACE,east[4],point,.618,15.9,.45,0,Vector3(17.16,3.04,4.46))
		_visit(FAN,TERRACE,east[4],point,.214,15.9,.787,1,Vector3(18.9,3.34,4.04))
	if west.size()>=2:
		_visit(DUKE,WEST,west[1],west[0],.682,17.4,.304,0,Vector3(-3.48,2.27,5.87))
		_visit(FAN,WEST,west[1],west[0],.268,17.4,.752,1,Vector3(-8.11,2.73,6.27))
	if west.size()>=4:
		_visit(PLUM,WEST,west[3],west[2],.242,13.2,.389,0,Vector3(-15.53,2.,5.72))
		_visit(PLUM,WEST,west[3],west[2],.216,13.2,.701,1,Vector3(-16.17,2.58,6.35))
		_visit(NUTKIN,WEST,west[3],west[2],.387,13.2,.034,2)
	if royal.size()>=2:
		_visit(FAN,ROYAL,royal[0],royal[1],.304,11.8,.24,0)
		_visit(PLUM,ROYAL,royal[0],royal[1],.145,11.8,.66,1)
		if royal.size()>2:_visit(KIWI,ROYAL,royal[2],royal[0],.209,11.8,.372,1)
	if grove.size()>=2:
		_visit(NUTKIN,GROVE,grove[0],grove[1],.506,14.1,.663,0,Vector3(14.55,3.48,-23.22))
		_visit(KIWI,GROVE,grove[0],grove[1],.43,14.1,.307,1)
		if grove.size()>2:_visit(PLUM,GROVE,grove[1],grove[2],.209,14.1,.454,2)
	# Deep-canyon bells are perched on the trunk, not on the distant crowns.
	# Choose the two lowest blossoms facing the open view over the resin.
	var cascade:Array[Vector3]=[]
	for p:Vector3 in tree:
		if p.z< -20. and p.y<7.:cascade.append(p)
	if cascade.size()>=2:
		_visit(FAN,TREE,cascade[0],cascade[1],.932,19.2,.551,0,Vector3(-11.45,4.27,-20.4))
		_visit(NUTKIN,TREE,cascade[0],cascade[1],.51,19.2,.216,1)
	if tree.size()>=2:_visit(KIWI,TREE,tree[0],tree[1],.386,16.3,.215,1,Vector3(-15.53,2.1,-13.6))
	if east.size()>=10:
		_visit(PLUM,VALLEY,east[8],east[9],.238,13.4,.15,0,Vector3(2.44,2.04,1.24))
		_visit(FAN,VALLEY,east[8],east[9],.242,13.4,.46,1)
	if west.size()>=7:_visit(KIWI,WEST,west[5],west[6],.279,12.84,.165,0,Vector3(-2.51,1.82,-2.14))
	# Patrolling species do not take pollen or pretend to land on invisible
	# plants. The water and resin routes are entirely airborne.
	var y:=.14
	if sample.is_valid():
		var bed=sample.call(9.38,6.54)
		if bed is float or bed is int:y=clampf(float(bed),-.12,1.)
	for k in 3:
		_visit(ARROW,POOL,Vector3(9.42,.84+y+k*.15,6.4),Vector3(9.28,.124,1.94),[.455,.245,.21][k],11.13,.124+k*.307,k)
	for j in 3:
		var home:Vector3=[Vector3(7.5,1.4,5.02),Vector3(-10.86,1.76,-19.67),Vector3(14.33,2.61,-22.46)][j]
		for k in 4:
			_visit(STAR,GLOW,home,Vector3(1.16,.48,.61),.129+.015*k,9.08+j*.74,.191*j+.25*k,[0,0,1,2][k])
	# A cultivator visitor can only emerge over a verified flowering marker.
	for i in 3:
		var plan:=root.find_child("AmberPlanter%d"%(i+1),true,false)
		if not plan is Marker3D:continue
		var seat:=_anchor(plan,root)
		_grounds["bay%d"%i]=seat
		var f:=_visit(PLUM,CULTIVAR,seat+Vector3(.279,.85,.39),seat,.142,7.83+i*.5,.13,0)
		f.field=i
		_nests.append(f)
	for species in 7:
		var batch:=MultiMeshInstance3D.new()
		batch.name=NAMES[species]
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.extra_cull_margin=1.25
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_custom_data=true
		m.use_colors=true
		m.mesh=_shapes[species]
		# Seven tiny fixed buffers include room to switch the three flowering
		# visitors between plum and kiwi without reallocation.
		var count:=0
		for f in _shots:
			if f.field<0 and f.species==species:count+=1
		if species==PLUM or species==KIWI:count+=_nests.size()
		m.instance_count=maxi(1,count)
		for j in m.instance_count:m.set_instance_color(j,Color.WHITE)
		m.visible_instance_count=0
		batch.multimesh=m
		batch.material_override=_ink
		add_child(batch)
		_batches.append(batch)
		_nearest.append(INF)
		_used.append(0)
		_fine.append(0)
	_refresh_bays()

func _visit(species:int,zone:int,a:Vector3,b:Vector3,size_m:float,duration:float,phase:float,lod:int,via:=Vector3.INF)->Visitor:
	var f:=Visitor.new()
	f.home=a
	f.flower=b
	f.origin_normal=_normals.get(a,Vector3.UP)
	f.bloom_normal=_normals.get(b,Vector3.UP)
	f.lod=lod
	f.zone=zone
	f.species=species
	f.scale_m=size_m
	f.length=duration
	f.shift=phase
	f.seed=fposmod((_shots.size()+1)*.61803398875,.99)
	var mid:=a.lerp(b,.5)
	var bow:=(b-a).cross(Vector3.UP).normalized()*(.56+.9*f.seed)
	var altitude:=maxf(a.y,b.y)+.79+.56*f.seed
	f.via=Vector3(mid.x+bow.x,altitude,mid.z+bow.z) if via==Vector3.INF else via
	f.back=Vector3(mid.x-bow.x,altitude+.26,mid.z-bow.z)
	if zone==ROYAL:
		f.via=Vector3(mid.x-.31,5.024,mid.z+.23)
		f.back=Vector3(mid.x+.32,5.39,mid.z-.22)
	if zone==POOL or zone==GLOW:
		f.root=a
		f.radius=6.12 if zone==POOL else 1.99
	else:
		f.root=mid
		f.radius=maxf(maxf(f.root.distance_to(a),f.root.distance_to(f.via)),f.root.distance_to(f.back))+2.
	f.facing=atan2(a.x-b.x,a.z-b.z)
	_shots.append(f)
	return f

func set_weather(wind:float,wetness:float)->void:
	if is_finite(wind):_sky_wind=clampf(wind,-1.,1.)
	if is_finite(wetness):_rain=clampf(wetness,0.,1.)

func set_light(brightness:float)->void:
	if is_finite(brightness):_brightness=clampf(brightness,-1.,1.)

func set_dusk(amount:float)->void:
	if is_finite(amount):_brightness=1.-clampf(amount,0.,1.)

func _value(data:Dictionary,key:String,minimum:int,maximum:int,default_value:int)->int:
	var x=data.get(key,default_value)
	if (x is int or x is float) and is_finite(float(x)):
		return clampi(int(x),minimum,maximum)
	return default_value

# An input snapshot is read once. No reference is kept; a repeat notification
# cannot mint a crop or queue another flight. Missing fields are ignored.
func set_cultivation(data:Dictionary)->void:
	var v=data.get("light")
	if v is float or v is int:set_light(float(v))
	var linking=data.get("pollinating",false)
	_linking=linking is bool and linking
	var plots=data.get("plots",data.get("beds"))
	if not plots is Array:return
	var changed:=false
	for i in 3:
		var row:Dictionary=plots[i] if i<plots.size() and plots[i] is Dictionary else {}
		var stage:=_value(row,"stage",0,4,-1 if not row.is_empty() else 0)
		var kind:=_value(row,"kind",0,11,0)
		var seen=row.get("pollinated",false)
		var awake:=1 if (seen is bool and seen) else 0
		if stage!=_stages[i] or kind!=_kinds[i] or awake!=_awakened[i]:
			changed=true
			_stages[i]=stage
			_kinds[i]=kind
			_awakened[i]=awake
	if changed:_refresh_bays()

func _refresh_bays()->void:
	if _nests.is_empty() or not is_instance_valid(get_parent()):return
	var root:=get_parent()
	var petals:=root.find_children("AmberPetal","Marker3D",true,false)
	for f in _nests:
		var j:=f.field
		var seat:Vector3=_grounds["bay%d"%j]
		var best:=LIMB*LIMB
		var found:=Vector3.INF
		if _stages[j]<0 or _stages[j]>=3:
			for mark:Node in petals:
				if mark.is_queued_for_deletion() or (mark.is_inside_tree() and not mark.is_visible_in_tree()):continue
				var p:=_anchor(mark,root)
				var d:=Vector2(p.x-seat.x,p.z-seat.z).length_squared()
				if d<best and p.y>=seat.y and p.y<seat.y+2.:
					best=d
					found=p
					f.bloom_normal=_axis(mark,root)
		if not found.is_finite():
			f.attention=0.
			continue
		if f.attention<.1 or f.flower.distance_to(found)>.4:
			f.posed=false
			f.age=0.
		f.attention=1.
		f.species=KIWI if _awakened[j]==1 or _kinds[j]==4 else PLUM
		f.scale_m=.178 if f.species==KIWI else .14
		f.flower=found
		f.home=found+Vector3(.35 if j==0 else -.35,.32,.32)
		f.via=found+Vector3(-.14,.42,.49)
		f.back=found+Vector3(.18,.36,-.17)
		f.root=found
		f.radius=1.2

func _process(delta:float)->void:
	if not is_visible_in_tree():return
	_credit+=minf(delta,.17)
	if _credit+.00001<TICK[_grade]:return
	var elapsed:=_credit
	_credit=0.
	_advance(elapsed)

func _advance(dt:float)->void:
	var eye:=_last_eye
	var forward:=Vector3.ZERO
	var aperture:=0.
	if is_inside_tree():
		if not is_instance_valid(_cam) or not _cam.is_inside_tree() or not _cam.current:
			_cam=get_viewport().get_camera_3d()
		if is_instance_valid(_cam):
			eye=to_local(_cam.global_position)
			forward=-(global_transform.basis.inverse()*_cam.global_transform.basis.z).normalized()
			var view:=get_viewport().get_visible_rect().size
			if _cam.projection==Camera3D.PROJECTION_PERSPECTIVE and view.x>0. and view.y>0.:
				var ratio:=view.x/view.y if _cam.keep_aspect==Camera3D.KEEP_HEIGHT else view.y/view.x
				aperture=cos(atan(sqrt(1.+ratio*ratio)*tan(deg_to_rad(_cam.fov)*.5))+.071)
		elif is_instance_valid(_traveller) and _traveller.is_inside_tree():
			eye=to_local(_traveller.global_position)+Vector3.UP*1.52
	_last_eye=eye
	var power:=.91
	if _brightness>=0.:power=_brightness
	elif is_instance_valid(_light_source):
		power=clampf(_light_source.light_energy*.78,0.,1.) if _light_source.visible else .0
	var smooth:=1.-exp(-dt*1.62)
	_sun=lerpf(_sun,power,smooth)
	_wind=lerpf(_wind,_sky_wind,smooth)
	_wet=lerpf(_wet,_rain,smooth)
	var sky:=_sun*(1.-.44*_wet)
	var speed:=0. if _quiet else dt
	_t+=speed
	_day+=speed*(.32+.68*sky)
	_twilight+=speed*(1.17-.52*sky)
	_inside+=speed
	_lookup+=dt
	# Some harvest rebuilds happen after a route update. Rebind the three
	# living heads only near the hall, never search the tree each frame.
	if _lookup>=.84:
		_lookup=.0
		if eye.distance_squared_to(Vector3(14.4,1.9,-4.88))<127.:_refresh_bays()
	_ink.set_shader_parameter(&"garden_clock",_t)
	_ink.set_shader_parameter(&"light",sky)
	_ink.set_shader_parameter(&"wind",_wind)
	_used.fill(0)
	_nearest.fill(INF)
	for f in _shots:
		f.visible=false
		if f.lod>_grade or (f.field>=0 and f.attention<.1):continue
		var limit:float=CAPS[_grade]*clampf(.62+f.scale_m,.63,1.32)
		if f.root.distance_squared_to(eye)>(limit+f.radius)*(limit+f.radius):
			f.posed=false
			continue
		var phase:=_inside if (f.zone==ROYAL or f.zone==CULTIVAR) else (_twilight if f.zone==GLOW else _day)
		if f.field>=0:
			f.age+=speed
			phase=f.age
		var u:=fposmod(phase/f.length+f.shift,1.)
		var t:=phase+f.seed*TAU
		var before:=f.position
		var p:=_over_water(f,u,t,sky) if f.zone==POOL or f.zone==GLOW else _route(f,u,t,sky)
		var d:=p-eye
		var distance:=d.length()
		if distance>limit or (d.dot(forward)+f.scale_m*1.5+.34<distance*aperture and distance>2.):
			f.posed=false
			continue
		var sensitive:=1.29+f.scale_m*.82
		var startle:=(1.-smoothstep(.42,sensitive,distance)) if not _quiet else 0.
		var away:=Vector3(d.x,.77,d.z).normalized()
		var escape:=.32 if (f.zone==CULTIVAR or f.zone==ROYAL) else .87
		f.dodge=f.dodge.lerp(away*startle*escape,1.-exp(-dt*(9.6 if startle>.0 else 3.9)))
		if f.dodge.length_squared()>.0016:
			f.station="lift"
			f.flight=maxf(f.flight,smoothstep(.03,.16,f.dodge.length()))
		p+=f.dodge
		var velocity:=p-before
		if f.posed and velocity.length_squared()>.00000016 and f.flight>.14:
			var aim:=atan2(-velocity.x,-velocity.z)
			f.facing=lerp_angle(f.facing,aim,1.-exp(-dt*9.5))
			f.tilt=lerpf(f.tilt,clampf(velocity.normalized().y*.49,-.47,.36),1.-exp(-dt*6.))
		elif not f.posed:
			var axis:=f.flower-f.home
			f.facing=atan2(-axis.x,-axis.z)+(PI if u>.60 else 0.)
			f.tilt=0.
		else:
			f.tilt=lerpf(f.tilt,-.073-.049*sin(t*4.32),1.-exp(-dt*5.2))
		f.posed=true
		f.position=p
		var zoom:=1.-smoothstep(limit-1.6,limit,distance)
		if f.field>=0 and not _quiet:zoom*=smoothstep(0.,.42,f.age)
		if zoom<=.01:continue
		var bank:=sin(t*2.7)*.115*f.flight
		var axes:=Basis.from_euler(Vector3(f.tilt,f.facing,bank))
		if f.flight<.999 and f.resting_normal.y<.999:
			var orient:=Quaternion(Vector3.UP,f.resting_normal)
			axes=Basis(Quaternion.IDENTITY.slerp(orient,1.-f.flight))*axes
		axes=axes.scaled(Vector3.ONE*zoom*f.scale_m)
		var k:=f.species
		var batch:=_batches[k].multimesh
		var data:=Color(f.seed,f.flight,f.pollen,clampf(startle+float(_awakened[f.field] if f.field>=0 else 0),0.,1.))
		batch.set_instance_transform(_used[k],Transform3D(axes,p))
		batch.set_instance_custom_data(_used[k],data)
		_used[k]+=1
		_nearest[k]=minf(_nearest[k],distance/(f.scale_m*WINGS[k]))
		f.visible=true
	for i in 7:
		var batch:=_batches[i]
		var m:=batch.multimesh
		batch.visible=_used[i]>0
		if m.visible_instance_count!=_used[i]:m.visible_instance_count=_used[i]
		var sharp:=_grade>0 and _nearest[i]<(21. if _grade==2 else 13.)+float(_fine[i])*3.
		if int(sharp)!=_fine[i]:
			_fine[i]=int(sharp)
			m.mesh=_shapes[i+_fine[i]*7]

func _over_water(f:Visitor,u:float,t:float,sky:float)->Vector3:
	var a:=u*TAU
	f.pollen=0.
	f.flight=1.
	f.station="patrol"
	if f.zone==GLOW:
		var spread:=1.23-.58*sky
		f.station="lantern"
		var swirl:=Vector3(sin(a+.4*sin(2.1*t)),.27*cos(2.*a)+.15*sin(3.9*t),.75*cos(a*2.+f.seed*2.))
		return f.home+spread*swirl+Vector3.UP*(.24-.47*sky)
	# A glasswing holds over the water, darts to a second position and turns.
	var stride:=smoothstep(.1,.42,u)*(1.-smoothstep(.59,.945,u))
	var p:=f.home
	p.z-=3.66*stride
	p.x+=.6*sin(a+.24*sin(t))+.21*sin(a*2.)
	p.y+=.138*cos(a*2.)+.057*sin(t*4.42)-.194*stride+.114*sky
	return p

func _route(f:Visitor,u:float,t:float,sky:float)->Vector3:
	var returning:=u>.601
	var elapsed:=smoothstep(.601,1.,u) if returning else smoothstep(.138,.451,u)
	var from:=f.flower if returning else f.home
	var to:=f.home if returning else f.flower
	var target:=f.back if returning else f.via
	var indoors:=f.zone==ROYAL or f.field>=0
	var loadable:=f.species!=NUTKIN
	var gather:=smoothstep(.462,.568,u) if u>.222 else 1.-smoothstep(.0,.121,u)
	f.pollen=gather if loadable else 0.
	f.station="return" if returning else "out"
	if u<=.138:f.station="roost"
	elif u>=.451 and not returning:f.station="pollen" if loadable else "perch"
	# Leave each inclined corolla along its own lift vector, including the
	# pendent bells. Fade to the navigator's horizontal frame in open air.
	var ridge:=sin(elapsed*PI)
	var bow:=ridge*ridge
	var span:=to-from
	var arc:=target-(from+to)*.5
	var p:=from+span*smoothstep(.0,1.,elapsed)+arc*bow
	var lift:float=.36 if f.field>=0 else (1.35 if f.zone==ROYAL else 1.98)
	f.resting_normal=f.bloom_normal if (returning==(elapsed<.5)) else f.origin_normal
	var axis:=f.origin_normal.lerp(f.bloom_normal,1.-elapsed if returning else elapsed)
	p+=axis*lift*ridge*(1.-ridge)
	f.flight=smoothstep(.025,.53,ridge)
	if f.field>=0 and _linking:f.pollen=maxf(f.pollen,.8+.18*sin(t*5.))
	if f.field>=0 and u<.246:
		f.flight=1.
		f.station="watch"
	if f.field>=0 and u>.855:f.flight=1.
	if f.zone==ROYAL:p.y+=.62*ridge*(1.-ridge)
	if not indoors:
		p.x+=windward(t)*ridge
		p.y+=.24*(sky-.54)*bow
		p.z+=.169*sin(t*2.13)*ridge
	var wiggle:float=SWAY[f.species]
	p.y+=sin(t*4.57+u*5.25)*wiggle*ridge
	return p

func windward(t:float)->float:
	return .14*sin(2.16*t)+.21*_wind

# Detached diagnostics for a keeper/QA. No Node references, Mutable input data,
# score, reward or process control. Off-view visitors are deliberately not poses.
func snapshot()->Dictionary:
	var poses:Array=[]
	var tris:=0
	for f in _shots:
		if not f.visible:continue
		poses.append({"species":NAMES[f.species],"zone":BIOMES[f.zone],"state":f.station,
			"position":f.position,"from":f.home,"to":f.flower,"wings":f.flight,
			"payload":f.pollen,"slot":f.field,"id":f.seed,"scale":f.scale_m})
	for i in 7:
		if _used[i]>0:
			tris+=_used[i]*int(_batches[i].multimesh.mesh.surface_get_array_index_len(0)/3.)
	return {"poses":poses,"available":_shots.size(),"light":_sun*(1.-_wet*.44),"rain":_wet,
		"wind":_wind,"grade":_grade,"perches":_grounds.duplicate(true),"quiet":_quiet,
		"triangles":tris,"batches":_batches.size(),"active":poses.size(),"fine":_fine.duplicate()}
