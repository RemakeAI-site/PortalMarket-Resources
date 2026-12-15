extends Node3D
## Four actual workstations. The legacy three nodes, mine cooldowns, receiver
## and unique vault remain the only authorities for their respective rewards.
const Production := preload("res://scripts/cpr_production.gd")
const InterfaceCard := preload("res://scripts/cpr_production_panel.gd")
const MARKERS := {"prep":"PrepPanel","heat":"HeatPanel","cast":"CastPanel","cool":"CoolPanel"}
const TITLES := {"prep":"01  /  ПОДАЧА", "heat":"02  /  ПЕЧЬ", "cast":"03  /  ОТЛИВКА", "cool":"04  /  ОХЛАЖДЕНИЕ"}
const STAGES := {
	"idle":"idle","loading":"prep","loaded":"prep","heating":"heat","hot":"heat",
	"casting":"cast","cast":"cast","cooling":"cool","ready":"dispatch"
}
signal stage_changed(phase: String, form: int)
var app
var cycle := Production.new()
var targets := {}
var deck
var forge
var wash
var _last := ""
var _powered := false
var _progress := -1.
var _throttle := 0.
var _base_intro := ""
var _token := 0
var _busy := false

func install(a,_q: int) -> void:
	if app != null or not a.s or int(a.s.world) != 6: return
	app = a
	deck = app.level.find_child("CopperInteriors",true,false)
	forge = app.level.find_child("GreatCopperForge",true,false)
	wash = app.recon_activity
	if not deck or not forge or not wash: return
	for key: String in MARKERS:
		var marker := deck.get_node_or_null(MARKERS[key]) as Marker3D
		if not marker: return
		var position_here := to_local(marker.global_position)
		var body: StaticBody3D = app.a.solid(self,position_here,Vector3(.89,.64,.19),"copper:"+key,true)
		body.name = MARKERS[key]+"Action"
		body.set_meta("copper_title",TITLES[key])
		body.collision_mask = 0
		targets[key]=body
	cycle.install(app)
	_base_intro = wash.cfg.intro
	wash.action_feedback.connect(_pressure_event)
	_sync(true)

func _local() -> bool:
	return is_inside_tree() and is_instance_valid(app) and app.s and int(app.s.world)==6 and app.copper_activity==self and is_instance_valid(deck) and is_instance_valid(forge) and targets.size()==4

func _near(key: String) -> bool:
	if not _local() or not targets.has(key): return false
	if not app.gathering.is_empty() or not app.build.is_empty(): return false
	var body: StaticBody3D = targets[key]
	if not is_instance_valid(body) or not body.is_inside_tree(): return false
	var eye: Vector3 = app.cam.global_position
	if app.cam.is_position_behind(body.global_position): return false
	# Face of the enclosure, not its centroid, can be inside the range of E.
	if eye.distance_to(body.global_position)<=3.25 and app.a.context_targets.visible_from(app,{"pos":body.global_position,"body":body,"key":"copper:"+key}): return true
	var query := PhysicsRayQueryParameters3D.create(eye,eye-app.cam.global_basis.z*3.25,3)
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider")==body

func prompt(full_key: String) -> String:
	if not _local() or not full_key.begins_with("copper:"): return ""
	return cycle.prompt(full_key.trim_prefix("copper:"))

func activate(full_key: String) -> void:
	if _busy or not _local() or not app.active() or not full_key.begins_with("copper:"): return
	var key := full_key.trim_prefix("copper:")
	if not _near(key): return
	var p := cycle.phase()
	if not cycle.opened() or p=="blocked":
		app.toast(cycle.instruction())
		return
	if key == "prep" or (key == "heat" and p == "loaded") or (key == "cast" and p == "hot"):
		app.ui.show_page("copper",key)
	elif key == "cool" and p in ["cast","ready"]:
		_commit("cool" if p=="cast" else "collect",null)
	else:
		app.toast(cycle.instruction())

func draw_panel(ui) -> void:
	if not _local() or ui.page!="copper" or not targets.has(ui.arg): return
	_token+=1
	InterfaceCard.draw(ui,cycle,str(ui.arg),_accept.bind(_token))

func _accept(action: String, value: Variant, token: int) -> void:
	if _busy or token!=_token or not _local() or app.switching or app.ui.page!="copper": return
	var key: String = app.ui.arg
	if not _near(key) or not cycle.opened(): return
	if (key=="prep" and action not in ["load","cancel"]) or (key in ["heat","cast"] and action!=key) or key=="cool": return
	_token+=1
	app.ui.close()
	_commit(action,value)

func _commit(action: String,value: Variant) -> void:
	_busy=true
	var outcome := cycle.execute(action,value)
	if not outcome.text.is_empty(): app.toast(outcome.text)
	if not outcome.cue.is_empty(): app.sound.play(outcome.cue)
	if outcome.changed: _sync()
	app.context_tick=0.
	_busy=false

func _pressure_event(_key: String,_complete: bool) -> void:
	if _local(): _sync()

func _guide() -> void:
	wash.cfg.intro = _base_intro + "\n\nКузня за шлюзом\n"+cycle.instruction()+"\nВозьмите медный катализатор или шлаковое ядро у дороги. Для двойного сплава нужны оба. После промывки идите на север за хранилище. В цехе пройдите пульты слева направо: 01 подача → 02 жар → 03 форма → 04 охлаждение и выдача. Вернуть сырьё можно на 01. Награда ниже относится к промывке."

func _sync(initial := false) -> void:
	var p := cycle.phase()
	if p=="blocked": p="idle"
	var powered := cycle.powered()
	var u := cycle.progress()
	if not initial and _last == p and _powered==powered and _progress==u: return
	var shape := cycle.shape()
	var switched := p!=_last
	deck.drive(p,u,shape)
	forge.set_production(STAGES[p],u,powered)
	set_meta("phase",p)
	set_meta("progress",u)
	set_meta("form",shape)
	set_meta("pressure",powered)
	if switched or initial or _powered!=powered:
		_guide()
		app.context_tick=0.
	_last=p
	_powered=powered
	_progress=u
	if switched and not initial: stage_changed.emit(p,shape)

func _process(dt: float) -> void:
	if not _local() or app.switching or not app.playing: return
	if not app.active() and not app.ui.live_shop_page(): return
	_throttle += dt
	if _throttle < (.032 if _last in ["loading","heating","casting","cooling"] else .23): return
	_throttle=0.
	_sync()
