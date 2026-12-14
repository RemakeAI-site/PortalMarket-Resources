extends Node3D
## Lumoria • the glades and the apothecary. All game actions start from a
## physical first-person target. No extra menus, controls or inventory stores.
const BOTANY = preload("res://scripts/alc_field_flora.gd")
const LAB := "res://scripts/alc_art.gd"
const ENGINE := "res://scripts/alc_engine.gd"
const CATALOG := "res://scripts/alc_catalog.gd"
const PANEL := "res://scripts/alc_ui.gd"
const TAG := &"lumoria_alchemy_field"
const DAY_START := 480
const NIGHT_START := 1080
const DAY_LENGTH := 840
const SPOTS := [
	Vector2(4.29,5.96), Vector2(-5.4,5.65), Vector2(-9.35,1.48), Vector2(15.18,2.38),
	Vector2(11.9,5.04), Vector2(-17.27,-.55), Vector2(-7.20,-17.60), Vector2(5,-16.64)
]
# These are walkable points ON the trail from which to look at the plants.
# Keep the flowering side facing the path, not the bank behind it.
const APPROACH := [
	Vector2(3.71,4.56), Vector2(-4.82,4.25), Vector2(-8.77,2.88), Vector2(14.60,.98),
	Vector2(11.90,3.52), Vector2(-16.69,.85), Vector2(-6.62,-19.0), Vector2(3.93,-17.71)
]
const STATIONS := {
	"Ledger":["alc:lab","Книга алхимика","Открыть лабораторию"],
	"Mortar":["alc:station:prep","Ступка","Подготовить сырьё"],
	"Scales":["alc:station:dose","Весы","Отмерить ингредиенты"],
	"Cauldron":["alc:station:heat","Котёл","Смешивание и нагрев"],
	"Condenser":["alc:station:refine","Холодильник","Очистить смесь"],
	"Stabilizer":["alc:station:stabilize","Стабилизатор","Настроить поле"],
	"Bottling":["alc:station:pack","Розлив","Наполнить флакон"]
}
const ROMAN := ["I","II","III","IV","V"]
const REGROW := [43.,48.,55.,60.,67.,72.,80.,90.]
const REACH := 1.86
const CLOSE := 1.62
const GESTURE_TIMEOUT := 14.
const TAP_PERIOD := 2.45
const TAP_START := .68
const TAP_END := 2.12

static func attach(app, root:Node3D, q:int) -> void:
	if not is_instance_valid(root) or int(app.s.world)!=1 or root.has_node("AlchemyField"): return
	var garden=new()
	garden.name="AlchemyField"
	root.add_child(garden)
	app.level.set_meta(TAG,weakref(garden))
	garden._install(app,q)

static func quality(app, _root:Node3D, q:int) -> void:
	var garden=_find(app)
	if garden: garden._adjust(q)

static func _find(app):
	if not is_instance_valid(app.level) or int(app.s.world)!=1 or not app.level.has_meta(TAG):return null
	return app.level.get_meta(TAG).get_ref()

static func prompt(app,key:String) -> String:
	var garden=_find(app)
	return garden._hint(key) if garden else ""

static func activate(app,key:String) -> void:
	if not app.active() or not app.gathering.is_empty() or not app.build.is_empty():return
	var garden=_find(app)
	if garden: garden._use(key)

# 08:00..21:59, identical to the HUD's trading-day clock; no wall-clock reads.
static func night(app) -> bool:
	var day:float=maxf(.01,float(app.g.eco.day))
	var minutes:=DAY_START+int(fmod(float(app.s.time),day)/day*DAY_LENGTH)
	return minutes>=NIGHT_START

var game
var engine:GDScript
var catalog:GDScript
var atelier:GDScript
var lab:Node3D
var plants:Dictionary={}
var targets:Dictionary={}
var captions:Dictionary={}
var camera:Camera3D
var hand_shown:=false
var thumb:Dictionary={}
var q:=1
var timer:=0.
var twilight:Node
var mat_states:Dictionary={}

func _install(app,quality_level:int) -> void:
	game=app
	q=clampi(quality_level,0,2)
	engine=load(ENGINE)
	catalog=load(CATALOG)
	var state:Dictionary=engine.ensure(game.s)
	if ResourceLoader.exists(LAB):
		atelier=load(LAB)
		lab=atelier.build(get_parent(),Callable(app.world,"at"),q)
		if is_instance_valid(lab):
			atelier.update(lab,state,q)
			for handle in STATIONS:
				var station:=lab.get_node_or_null(handle) as Node3D
				if not station:continue
				var spec:Array=STATIONS[handle]
				var body:StaticBody3D=app.a.solid(station,Vector3.ZERO,Vector3(.595,.60,.57),spec[0],true)
				body.name="Touch"
				body.set_meta("alc_title",spec[1])
				targets[spec[0]]=body
				captions[spec[0]]=spec[2]
	var flora=BOTANY.new()
	flora.read()
	for i in SPOTS.size():
		var sku:="li"+str(i)
		var entry:Dictionary=catalog.INGREDIENTS[sku]
		var point:Vector2=SPOTS[i]
		var base:Node3D=app.a.group(self,app.world.at(point.x,point.y))
		base.name="Glade_"+sku
		var forward:Vector2=APPROACH[i]-point
		base.rotation.y=atan2(forward.x,forward.y)
		var model:MeshInstance3D=flora.bloom(base,i)
		plants[sku]=model
		var key:="alc:field:"+sku
		var body:StaticBody3D=app.a.solid(base,Vector3(0,.61,0),Vector3(.93,1.13,.77),key,true)
		body.name="Harvest"
		body.set_meta("alc_title",entry.name)
		targets[key]=body
	flora.pointer(self,app.a,app.world.at(-2.10,6.97))
	twilight=flora.dusk(self,app)
	_adjust(q)
	_refresh(state)

func _adjust(new_q:int) -> void:
	q=clampi(new_q,0,2)
	for model in plants.values():
		if not is_instance_valid(model):continue
		model.lod_bias=[.38,.79,1.2][q]
		model.visibility_range_end=[13.,20.,29.][q]
		model.visibility_range_end_margin=1.5
	if is_instance_valid(twilight):twilight.apply(game,true)

func _now() -> float:
	return float(game.s.time)

func _state() -> Dictionary:
	return game.s.get("alchemy28",{})

func _wait(state:Dictionary,sku:String) -> float:
	return maxf(0.,float(state.harvest.get(sku,0.))-_now())

func _blocked(sku:String,entry:Dictionary,state:Dictionary) -> String:
	if sku in ["li6","li7"] and not game.g.flag("area1"):return "Сначала откройте рощу"
	if int(state.tier)<int(entry.tier):return "Алхимия · нужен ур. "+ROMAN[int(entry.tier)-1]
	if entry.night and not night(game):return "Только ночью · 18–22 ч"
	var wait:=_wait(state,sku)
	if wait>0.:return "Восстановится · %d с"%ceili(wait)
	if not game.g.items.has(sku):return "Не найдено в атласе"
	var item:Dictionary=game.g.items[sku]
	if game.g.space()<item.size or game.g.count(game.s.bag,sku)>=item.stack:return "Освободите рюкзак"
	return ""

func _distance(key:String) -> float:
	var p:Vector3=game.player.global_position-targets[key].global_position
	return Vector2(p.x,p.z).length()

func _timing(sku:String) -> float:
	return fposmod(_now()-float(thumb[sku].time),TAP_PERIOD)

func _aligned(sku:String) -> bool:
	var t:=_timing(sku)
	return t>=TAP_START and t<=TAP_END

func _hint(key:String) -> String:
	if not targets.has(key):return ""
	if captions.has(key):return captions[key]
	var sku:=key.get_slice(":",2)
	var entry:Dictionary=catalog.INGREDIENTS[sku]
	var denied:=_blocked(sku,entry,_state())
	if not denied.is_empty():return denied
	var begun:=thumb.has(sku)
	match str(entry.mode):
		"brush":
			if _distance(key)>REACH:return "Подойдите с кистью"
			if begun and _now()-float(thumb[sku].time)<.36:return "Легче кистью…"
			return "Мазок кистью · %d/3"%(int(thumb[sku].n)+1 if begun else 1)
		"extract":
			if not begun:return "Приоткрыть створки" if sku=="li7" else "Отогнуть кору"
			if _distance(key)>CLOSE:return "Подойдите поближе"
			if _now()-float(thumb[sku].time)<.28:return "Приоткрывается…"
			return "Снять искру" if sku=="li7" else "Снять завиток"
		"draw":
			if not begun:return "Подставить флакон"
			if _distance(key)>REACH:return "Ближе к капле"
			return "Забрать каплю" if _now()-float(thumb[sku].time)>=.82 else "Капля стекает…"
		"thread":
			if not begun:return "Натянуть нить" if sku=="li3" else "Раскрыть сачок"
			if _distance(key)>REACH:return "Подойдите ближе"
			return "Ловите сейчас!" if _aligned(sku) else "Ждите вспышки…"
	return ""

func _reachable(key:String) -> bool:
	if not targets.has(key) or not is_instance_valid(targets[key]) or game.focus!=key:return false
	var body:StaticBody3D=targets[key]
	if not body.is_inside_tree() or not body.is_visible_in_tree() or not body.collision_layer:return false
	var eye:Vector3=game.cam.global_position
	var ray:=PhysicsRayQueryParameters3D.create(eye,eye-game.cam.global_basis.z*3.25,3)
	var space:PhysicsDirectSpaceState3D=game.player.get_world_3d().direct_space_state
	var first:=space.intersect_ray(ray)
	if first.get("collider")==body:return true
	# Mobile cards may target the small area around the reticle, never through
	# a table, tree or other interaction. Revalidate rather than trusting a key.
	if not game.g.settings.touch:return false
	var room:Vector2=game.get_viewport().get_visible_rect().size
	if game.cam.unproject_position(body.global_position).distance_to(room*.5)>room.x*.11:return false
	return not game.a.context_targets.validate(game,body,key).is_empty()

func _use(key:String) -> void:
	if not _reachable(key):return
	if captions.has(key):
		var mode:="lab" if key=="alc:lab" else key.get_slice(":",2)
		if mode=="heat" and _state().phase=="stir":mode="stir"
		load(PANEL).open(game,mode)
		_camera(.0,_state())
		return
	var sku:=key.get_slice(":",2)
	var state:=_state()
	var entry:Dictionary=catalog.INGREDIENTS[sku]
	var why:=_blocked(sku,entry,state)
	if not why.is_empty():
		game.toast("%s · %s"%[entry.name,why])
		return
	var method:=str(entry.mode)
	var begun:=thumb.has(sku)
	var near:=_distance(key)
	if (method=="brush" or begun) and near>(CLOSE if method=="extract" else REACH):
		game.toast("Подойдите ближе к находке")
		return
	if begun:
		var elapsed:=_now()-float(thumb[sku].time)
		if method=="draw" and elapsed<.82:return
		if method=="extract" and elapsed<.28:return
		if method=="thread" and not _aligned(sku):
			game.toast("Ловите, когда растение вспыхнет")
			return
		if method=="brush" and elapsed<.36:return
	if not begun or (method=="brush" and int(thumb[sku].n)<2):
		var n:=int(thumb[sku].n)+1 if begun else 1
		thumb[sku]={"time":_now(),"n":n}
		var feedback:={"draw":"Дождитесь капли и заберите её", "extract":"Аккуратно снимите находку вблизи", "brush":"Кисть · %d из 3. Ещё один лёгкий мазок"%n, "thread":"Ловите в момент вспышки"}
		game.sound.play("ui")
		game.toast(feedback[method])
		_refresh(state)
		return
	# Single award path. The engine's checked g.take() precedes any depletion.
	var result:Dictionary=engine.harvest(state,sku,game.g)
	if not result.ok:
		game.toast(result.message)
		return
	state.harvest[sku]=_now()+REGROW[int(sku.substr(2))]
	thumb.erase(sku)
	game.sound.play("pick")
	game.toast("+1   "+str(entry.name))
	_refresh(state)
	game.save_game()

func _refresh(state:Dictionary) -> void:
	if is_instance_valid(twilight):twilight.apply(game,false)
	var dark:=night(game)
	for sku in plants:
		var entry:Dictionary=catalog.INGREDIENTS[sku]
		var spent:=_wait(state,sku)>0.
		var asleep:bool=entry.night and not dark
		if thumb.has(sku) and (spent or asleep or _now()-float(thumb[sku].time)>GESTURE_TIMEOUT or _distance("alc:field:"+sku)>3.7):
			thumb.erase(sku)
		var pulse:=0.
		if thumb.has(sku):
			match str(entry.mode):
				"thread":pulse=1. if _aligned(sku) else .08
				"brush":pulse=.35*int(thumb[sku].n)
				"extract":pulse=.78
				"draw":pulse=1. if _now()-float(thumb[sku].time)>=.82 else .29
		var fresh:=.0 if spent else (.45 if asleep else 1.)
		var style:=Vector2(fresh,pulse)
		if mat_states.get(sku,Vector2(-1.,0.))==style:continue
		mat_states[sku]=style
		var item:=plants[sku] as MeshInstance3D
		if is_instance_valid(item):
			var coat:=item.material_override as ShaderMaterial
			coat.set_shader_parameter("bloom",fresh)
			coat.set_shader_parameter("pulse",pulse)

func _camera(dt:float,state:Dictionary) -> void:
	if game.ui.page!="alchemy" or game.switching or not is_instance_valid(lab) or not atelier.has_method("camera_pose"):
		_release_camera()
		return
	var first:=not is_instance_valid(camera)
	if first:
		camera=Camera3D.new()
		camera.name="AtBench"
		camera.near=.035
		camera.far=game.cam.far
		camera.fov=46.
		add_child(camera)
		if is_instance_valid(game.hand):
			hand_shown=game.hand.visible
			game.hand.hide()
	var pose:Transform3D=atelier.camera_pose(lab,state,camera)
	camera.global_transform=pose if first else camera.global_transform.interpolate_with(pose,1.-exp(-dt*8.))
	if first:camera.make_current()

func _release_camera() -> void:
	if not is_instance_valid(camera):return
	if is_instance_valid(game) and is_instance_valid(game.cam) and game.cam.is_inside_tree():
		game.cam.make_current()
		if is_instance_valid(game.hand):game.hand.visible=hand_shown
	camera.queue_free()
	camera=null

func _process(dt:float) -> void:
	if not is_instance_valid(game) or not game.playing:return
	var state:=_state()
	if is_instance_valid(camera) or game.ui.page=="alchemy":_camera(dt,state)
	if game.switching or (not game.active() and game.ui.page!="alchemy" and not game.ui.live_shop_page()):return
	timer-=dt
	if timer>0.:return
	timer=.065 if not thumb.is_empty() else (.11 if game.ui.page=="alchemy" else .25)
	_refresh(state)

func _exit_tree() -> void:
	_release_camera()
	game=null
