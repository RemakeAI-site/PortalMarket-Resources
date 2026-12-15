extends RefCounted
## Physical attachment faces. Only layer-2 targets; the W1 owners' traversable
## floor, casing solids, arc markers and input routing remain authoritative.
const PORTS:={
	"forecast":["StormForecast","Прогноз",Vector3(.83,.56,.132)],
	"prepare":["StormPrepare","Подготовка",Vector3(.85,.54,.136)],
	"balance":["StormStabilize","Баланс",Vector3(.88,.54,.136)],
	"condense":["StormCondense","Конденсатор",Vector3(.82,.56,.147)],
	"output":["StormOutput","Выдача",Vector3(.83,.55,.136)],
	"a":["StormDialA","А · Перо",Vector3(.54,.54,.105)],
	"b":["StormDialB","Б · Венец",Vector3(.56,.56,.105)],
	"relay":["StormRelayDisplay","Релейная",Vector3(1.69,.67,.149)],
	"cave":["StormMineralCave","Северный грот",Vector3(.75,.63,.69)]
}
const DIRECTIONS:={
	"forecast":"В диспетчерскую справа за мостом. «Прогноз» у южного окна.",
	"prepare":"«Подготовка» напротив прогноза, у северной стены.",
	"a":"За южной дверью — ближняя мачта А. Наведитесь на круглый прибор.",
	"b":"К высокой мачте Б на дальнем краю поля. Найдите её циферблат.",
	"balance":"В диспетчерскую к шкале «Баланс» на северной стене.",
	"condense":"К аппарату «Конденсатор» на восточной стене, слева.",
	"output":"«Выдача» в диспетчерской, у южной двери."
}
var app
var owner:Node3D
var targets:Dictionary={}
var anchors:Dictionary={}
var signs:Dictionary={}
var where:Label3D
var _cast:Camera3D
var _tilt:=0.
var _view_sector:=-1
var _field_views:Array[Transform3D]=[]
var _active_mark:=""
var _active_route:=""
var _selected:=""
var _hidden:=false

func install(a,host:Node3D,land:Node3D)->bool:
	app=a
	owner=host
	for id:String in PORTS:
		var recipe:Array=PORTS[id]
		var mark:=land.find_child(recipe[0],true,false) as Marker3D
		if not mark:continue
		anchors[id]=mark
		var b:StaticBody3D=app.a.solid(owner,Vector3.ZERO,recipe[2],"storm:"+id,true)
		b.name=recipe[0]+"Action"
		b.global_transform=mark.global_transform
		b.global_position+=Vector3.UP*.305 if id=="cave" else mark.global_basis.z*(.06 if id=="relay" else .019)
		if id=="cave":b.rotation.y=-.83
		b.set_meta("storm_title",recipe[1])
		b.collision_mask=0
		targets[id]=b
		if id in ["a","b","relay","cave"]:
			var v:=Vector3(0,.405,.071) if id!="cave" else Vector3(0,.48,0)
			var sign:Label3D=app.a.label(owner,host.to_local(b.to_global(v)),recipe[1],.00217,"ffe8b5",b.global_rotation.y)
			sign.name="STF_"+id
			sign.font_size=42 if id in ["a","b"] else 32
			sign.outline_size=9
			if id in ["a","b"]:
				# At arm's length read the brass cast letter and actual controls.
				# The floating landmark is for approach, not the instrument face.
				sign.visibility_range_begin=2.65
				sign.visibility_range_begin_margin=.28
			sign.visibility_range_end=10.4 if id in ["a","b"] else 4.7
			sign.visibility_range_end_margin=.37
			if id=="cave":sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			signs[id]=sign
	for tag:String in ["A","B"]:
		var strike:=land.find_child("StormStrike"+tag,true,false) as Node3D
		if not strike:return false
		var eye:=Vector3(6.11,4.12,8.52) if tag=="A" else Vector3(10.27,5.84,7.17)
		var aim:=strike.global_position+Vector3.UP*(.79 if tag=="A" else 1.15)
		_field_views.append(Transform3D(Basis.looking_at(aim-eye,Vector3.UP),eye))
	where=app.a.label(host,Vector3.ZERO,"",.00211,"a3f4ea")
	where.name="StormLocalCue"
	where.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	where.font_size=38
	where.outline_size=8
	where.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.visibility_range_end=11.6
	where.visibility_range_end_margin=.4
	where.hide()
	return targets.size()==PORTS.size()

func update_route(ledger,site:String)->void:
	var next:String=ledger.where()
	var id:String=ledger.phase()
	if _active_mark==next and _active_route==id and _selected==site:return
	_active_mark=next
	_active_route=id
	_selected=site
	for k:String in signs:signs[k].visible=k!=site or k=="relay"
	where.hide()
	if not targets.has(next):return
	var b:Node3D=targets[next]
	var at:=Vector3(0.,.61,.045)
	if next=="balance" or next=="prepare":at.y=.58
	if next in ["a","b"]:at.y=.695
	if next=="forecast":at.y=.62
	where.global_position=b.to_global(at)
	where.text="▼"
	where.modulate=Color("82f2df" if next=="output" else "ffc983")
	where.visible=site.is_empty() and id!="idle"

func accessible(key:String,starting:bool)->bool:
	if not targets.has(key) or not is_instance_valid(app) or not is_instance_valid(app.cam):return false
	var body:StaticBody3D=targets[key]
	if not is_instance_valid(body) or not body.is_inside_tree() or not app.gathering.is_empty() or not app.build.is_empty():return false
	var origin:Vector3=app.cam.global_position
	var gap:=origin-body.global_position
	if gap.length()>3.25 or gap.length()<.13 or app.cam.is_position_behind(body.global_position):return false
	if key!="cave" and body.global_basis.z.dot(gap)<-.03:return false
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin-app.cam.global_basis.z*3.25,3)
	if app.player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")==body:return true
	if starting and not app.g.settings.touch:return false
	var v:Vector2=app.get_viewport().get_visible_rect().size
	if not Rect2(v*.09,v*.82).has_point(app.cam.unproject_position(body.global_position)):return false
	return app.a.context_targets.visible_from(app,{"pos":body.global_position,"body":body,"key":"storm:"+key})

func view(c:int)->void:
	if c not in [0,1] or _view_sector==c:return
	_view_sector=c
	if not is_instance_valid(_cast):
		_cast=Camera3D.new()
		_cast.name="StormFieldOptic"
		_cast.fov=65.
		_cast.far=app.cam.far
		_cast.near=app.cam.near
		owner.add_child(_cast)
	_cast.global_transform=app.cam.global_transform
	_cast.make_current()
	_tilt=0.

func follow(dt:float,phase:String,still:bool)->void:
	if _view_sector<0 or not is_instance_valid(_cast):return
	var target:=1. if phase in ["armed","capture"] else 0.
	_tilt=target if still else move_toward(_tilt,target,dt*1.14)
	_cast.global_transform=app.cam.global_transform.interpolate_with(_field_views[_view_sector],smoothstep(0.,1.,_tilt))
	if _tilt==0. and target==0.:dismiss()

func dismiss()->void:
	if _view_sector>=0 and is_instance_valid(app) and is_instance_valid(app.cam) and app.cam.is_inside_tree():
		app.cam.make_current()
	_view_sector=-1
	_tilt=0.
