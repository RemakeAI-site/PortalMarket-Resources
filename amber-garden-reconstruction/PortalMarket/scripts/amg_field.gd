extends RefCounted
## Physical receivers are a second collision layer, never a wall. Keys are
## deliberately separate from the original three "Живой янтарь" samples.
const H=preload("res://scripts/amg_hybrid.gd")
const SITES:={
	"plot0":["AmberPlanter1","Чаша I",Vector2(12.1,-4.47)],
	"plot1":["AmberPlanter2","Чаша II",Vector2(14.4,-3.68)],
	"plot2":["AmberPlanter3","Чаша III",Vector2(15.4,-3.48)],
	"plot3":["AmberRoyalPlanter","Чаша под куполом",Vector2(-13.36,-.12)],
	"pair":["AmberPair","Стол пары",Vector2(12.06,-2.72)],
	"observation":["AmberObservation","Листовая лупа",Vector2(15.4,-1.69)],
	"irrigation":["AmberIrrigation","Водоразбор",Vector2(11.94,-.34)],
	"archive":["AmberSeedArchive","Семенной архив",Vector2(-12.32,-3.4)],
	"mould":["AmberResinMould","Мастерская янтаря",Vector2(-19.1,-.24)],
	"scope":["AmberBotanyScope","Цветоскоп",Vector2(-19.55,-3.4)],
	"tap0":["AmberResinTap","Медовый сборщик",Vector2(-17.45,-6.57)],
	"tap1":["AmberRareTap","Сборщик у каскада",Vector2(-10.45,-18.53)]}
var app
var owner:Node3D
var spots:Dictionary={}
var anchors:Dictionary={}
var titles:Dictionary={}
var stance:Dictionary={}
var labels:Dictionary={}
var mothers:Array[Marker3D]=[]
var grove:Node3D
var lens:Camera3D
var _focus:=""
var _camera_start:Transform3D
var _camera_end:Transform3D
var _framing:=0.
var _far:=0.

func install(a,host:Node3D,land:Node3D)->bool:
	app=a
	owner=host
	grove=land.get_node_or_null(^"AmberBotany")
	if not grove:return false
	for i:int in 8:
		var seed:=grove.get_node_or_null("AmberSeed%02d"%i) as Marker3D
		if not seed or int(seed.get_meta("kind",-1))!=H.WILD[i] or not seed.has_meta("approach"):return false
		var point:=grove.to_global(seed.get_meta("approach"))
		_attach("seed"+str(i),seed,H.NAMES[H.WILD[i]],Vector2(point.x,point.z),Vector3(.51,.43,.48),.035)
	for key:String in SITES:
		var marker:=land.find_child(SITES[key][0],true,false) as Marker3D
		if not marker:return false
		var h:=.045
		var size:=Vector3(.68,.53,.58)
		if key.begins_with("plot"):
			size=Vector3(.68,.94,.68)
			h=.292
		elif key=="pair":
			size=Vector3(1.35,.67,.51)
			h=.146
		elif key.begins_with("tap"):size=Vector3(.59,.62,.34)
		_attach(key,marker,SITES[key][1],SITES[key][2],size,h)
	for target:String in ["AmberMotherA","AmberMotherB"]:
		var seat:=land.find_child(target,true,false) as Marker3D
		if not seat:return false
		mothers.append(seat)
	return spots.size()==20

func _attach(key:String,marker:Marker3D,title:String,approach:Vector2,size:Vector3,lift:float)->void:
	var body:StaticBody3D=app.a.solid(owner,Vector3.ZERO,size,"amber:"+key,true)
	body.name=String(marker.name)+"Use"
	body.global_transform=marker.global_transform
	body.global_position+=Vector3.UP*lift
	body.set_meta(&"amber_title",title)
	body.collision_mask=0
	spots[key]=body
	anchors[key]=marker
	titles[key]=title
	stance[key]=approach
	if key.begins_with("seed") or key.begins_with("plot") or key.begins_with("tap"):
		var label:Label3D=app.a.label(owner,owner.to_local(body.global_position+Vector3.UP*.30),title,.00195,"ffe0ab")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=4.2 if key.begins_with("seed") else 3.17
		label.visibility_range_end_margin=.26
		label.outline_size=9
		label.font_size=35
		label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.name="AMG_"+key
		labels[key]=label

func signs(data:Dictionary,site:String)->void:
	for key:String in labels:
		var i:=int(key.right(1))
		var label:Label3D=labels[key]
		label.visible=site.is_empty()
		if key.begins_with("seed"):
			label.text="Семя · "+str(titles[key]) if data.ready[i] else "Пустая чаша"
			label.modulate=Color(H.TINT[H.WILD[i]]).lightened(.28) if data.ready[i] else Color("c6ceb8")
			grove.set_seed_ready(i,data.ready[i])
		elif key.begins_with("plot"):
			var p:Dictionary=data.plots[i]
			label.text=titles[key] if p.kind<0 else str(H.NAMES[p.kind])+" · "+str(H.STAGE[p.stage])
			label.position.y=anchors[key].global_position.y-owner.global_position.y+(.24 if p.kind<0 else [.39,.48,.94,1.08,1.04][p.stage])
			if i==3 and p.kind>=0:label.position.y-=.14
			label.modulate=Color("98f1cf" if p.stage==4 else "ffedbe")
		else:
			label.text="Смола готова" if data.resin[i].phase=="ready" else str(titles[key])
			label.position.y=anchors[key].global_position.y-owner.global_position.y+.62

func accessible(key:String,starting:=false)->bool:
	if not spots.has(key) or not is_instance_valid(app) or not is_instance_valid(app.cam):return false
	var body:StaticBody3D=spots[key]
	if not is_instance_valid(body) or not body.is_inside_tree() or not app.gathering.is_empty() or not app.build.is_empty():return false
	var origin:Vector3=app.cam.global_position
	var gap:=origin-body.global_position
	if gap.length()>3.25 or gap.length()<.13 or app.cam.is_position_behind(body.global_position):return false
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-app.cam.global_basis.z*3.25,3)
	if app.player.get_world_3d().direct_space_state.intersect_ray(q).get("collider")==body:return true
	if starting and not app.g.settings.touch:return false
	var v:Vector2=app.get_viewport().get_visible_rect().size
	if not Rect2(v*.09,v*.82).has_point(app.cam.unproject_position(body.global_position)):return false
	return app.a.context_targets.visible_from(app,{"pos":body.global_position,"body":body,"key":"amber:"+key})

func view(key:String)->void:
	# A presentation camera only; never steer the character or his reach ray.
	if not is_instance_valid(lens):
		lens=Camera3D.new()
		lens.name="GardenOptic"
		owner.add_child(lens)
	_focus=key
	_framing=0.
	_camera_start=app.cam.global_transform
	var eye:=_camera_start.origin
	var aim:Vector3=anchors[key].global_position
	var span:=1.52
	if key.begins_with("plot"):
		aim.y+=.36 if key!="plot3" else .28
		span=1.81
	elif key=="pair":
		aim.y+=.15
		span=1.78
	elif key.begins_with("tap"):span=1.97
	elif key.begins_with("seed"):span=1.22
	var size:Vector2=app.get_viewport().get_visible_rect().size
	if size.y<500.:span*=1.24
	if size.x<size.y:span*=1.38
	var d:=eye.distance_to(aim)
	_far=clampf(rad_to_deg(2.*atan(span*.5/maxf(d,.16))),35.,91.)
	# Keep the blossom in the open region between the folio and tool strip.
	aim.y-=.072*span
	if absf((aim-eye).normalized().dot(Vector3.UP))>.995:return
	_camera_end=Transform3D(Basis.looking_at(aim-eye,Vector3.UP),eye)
	lens.near=app.cam.near
	lens.far=app.cam.far
	lens.fov=app.cam.fov
	lens.global_transform=_camera_start
	lens.make_current()

func follow(dt:float)->void:
	if _focus.is_empty() or not is_instance_valid(lens) or not lens.current or _framing>=1.:return
	_framing=1. if app._held_quiet else minf(1.,_framing+dt*5.2)
	var t:=smoothstep(0.,1.,_framing)
	lens.global_transform=_camera_start.interpolate_with(_camera_end,t)
	lens.fov=lerpf(app.cam.fov,_far,t)

func dismiss()->void:
	if not _focus.is_empty() and is_instance_valid(app) and is_instance_valid(app.cam) and app.cam.is_inside_tree():
		app.cam.make_current()
	_focus=""
