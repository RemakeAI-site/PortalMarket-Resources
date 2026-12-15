extends Node3D
## World 5 only. All controls use the existing world ray / E / touch-card path.
## The two legacy contracts retain their original target bodies and authority.
const Cycle := preload("res://scripts/frozen_game_cycle.gd")
const Lab := preload("res://scripts/frozen_lab.gd")
const Glacier := preload("res://scripts/frozen_glacier.gd")
const Bank := preload("res://scripts/frozen_bank.gd")
const Field := "res://scripts/frozen_game_field.gd"
const Audio := "res://scripts/frozen_game_audio.gd"
const DIAL := Vector3(-13.758, 1.265, -3.90)
const SAMPLERS := {"light":Vector3(18.45,.95,-3.85),"echo":Vector3(18.35,.95,-11.2)}
const TITLE := {
	"light":"ИМПУЛЬСНЫЙ СЪЁМНИК 01","echo":"ИМПУЛЬСНЫЙ СЪЁМНИК 02",
	"bank":"АРХИВ · КАПСУЛА 07","read":"АРХИВ · СЧИТЫВАТЕЛЬ","thaw":"КАМЕРА 01",
	"dial":"МОЩНОСТЬ · ПРАВЫЙ ПУЛЬТ","desk":"ДИСПЕТЧЕРСКАЯ"
}
var app
var cycle := Cycle.new()
var world_root: Node3D
var targets := {}
var field
var audio
var _busy := false
var _last_thaw := ""
var _last_bank := -1
var _last_trace := {}
var _since := 0.
var _heat: Node3D

func install(a, q: int) -> void:
	if app != null or not a.s or int(a.s.world) != 5: return
	app = a
	world_root = app.level.find_child("FrozenArchive29",true,false)
	if not world_root: return
	cycle.install(app)
	_heat = app.recon_activity
	for key: String in SAMPLERS:
		var p: Vector3 = SAMPLERS[key]
		_track(key,app.a.solid(self,p,Vector3(.91,1.56,1.21),"frozen:"+key,true))
		# Walkable pad edge; the central optical frame is physically solid.
		app.a.solid(self,p-Vector3.UP*.135,Vector3(.654,1.53,.91))
	_track("thaw",app.a.solid(self,Lab.THAW,Vector3(1.71,1.72,.15),"frozen:thaw",true))
	_track("dial",app.a.solid(self,DIAL,Vector3(.708,1.32,.154),"frozen:dial",true))
	_track("desk",app.a.solid(self,Lab.DISPATCH,Vector3(1.04,.71,.143),"frozen:desk",true))
	_track("bank",world_root.get_node_or_null("FrozenBank/Extractor"))
	_track("read",world_root.get_node_or_null("FrozenBank/KeyReader"))
	if ResourceLoader.exists(Field):
		field = load(Field).new()
		add_child(field)
		field.install(self,q)
	if ResourceLoader.exists(Audio):
		audio = load(Audio).new()
		add_child(audio)
		audio.install(self)
	if is_instance_valid(_heat): _heat.action_feedback.connect(_heat_changed)
	_sync(true)

func _track(key: String, body: StaticBody3D) -> void:
	if not body: return
	if not body.has_meta("use"):
		body.set_meta("use","frozen:"+key)
		app.a.context_targets.track(body,"frozen:"+key)
	body.set_meta("frozen_title",TITLE[key])
	targets[key] = body

func _local() -> bool:
	return is_inside_tree() and is_instance_valid(app) and app.s and int(app.s.world)==5 and app.frozen_activity==self and is_instance_valid(world_root)

func prompt(full_key: String) -> String:
	if not _local() or not full_key.begins_with("frozen:"): return ""
	var key := full_key.trim_prefix("frozen:")
	return cycle.prompt(key) if targets.has(key) else ""

func activate(full_key: String) -> void:
	if _busy or not _local() or not app.active() or not full_key.begins_with("frozen:"): return
	var key := full_key.trim_prefix("frozen:")
	if not targets.has(key) or not app.gathering.is_empty() or not app.build.is_empty(): return
	var body: StaticBody3D = targets[key]
	if not is_instance_valid(body): return
	# Touch activation can be slightly off-centre, but cannot come from
	# outside the interaction range, through a wall, or from a stale card.
	var eye: Vector3 = app.cam.global_position
	var valid: bool = eye.distance_to(body.global_position)<=3.25 and app.a.context_targets.visible_from(app,{"pos":body.global_position,"body":body,"key":full_key})
	if not valid:
		# A large machine can have its front within reach before its centre.
		var test:=PhysicsRayQueryParameters3D.create(eye,eye-app.cam.global_basis.z*3.25,3)
		if get_world_3d().direct_space_state.intersect_ray(test).get("collider")!=body: return
	if key=="desk":
		_guide()
		app.ui.show_page("recon_guide")
		_play("chime",key)
		return
	_busy = true
	var result := cycle.act(key)
	if not result.text.is_empty(): app.toast(result.text)
	if not result.cue.is_empty(): _play(result.cue,key)
	if result.changed:
		_sync()
		_guide()
		app.save_game()
	app.context_tick=0.
	_busy = false

func _play(cue: String, key: String) -> void:
	if not is_instance_valid(audio): return
	var where: Vector3 = targets[key].global_position if targets.has(key) else _heat.sites[key].body.global_position
	audio.at(cue,where,key=="echo")

func _guide() -> void:
	if not is_instance_valid(_heat): return
	_heat.cfg.intro = "Ледовые сигналы\n"+cycle.field_note()+"\nНа метке «Захват» включите съёмник. Термос вмещает одну пробу. На западе, на станции «Вектор», нажмите на стекло камеры 01. Выберите мощность справа и дайте два импульса по подсказкам.\n\nКапсула 07 · "+("пуста." if cycle.state.bank == 3 else "в северном банке справа от входа. Для прохода нужны три узла.")+"\n\nТеплообмен · оба контура до −10 °C\nПереток у станции сближает показания, термостат у ледника сдвигает их вместе. На краю шкалы ход меняется. Награда ниже относится только к теплообмену."

func _heat_changed(id: String, complete: bool) -> void:
	if id not in ["flow","heat"]: return
	_sync_heat()
	_play("ready" if complete else "valve",id)
	if is_instance_valid(field): field.turn(id,complete)

func _sync_heat() -> void:
	if not is_instance_valid(_heat): return
	var balanced := bool(_heat.rec.get("ready",false) or _heat.rec.get("claimed",false))
	if not has_meta("balanced") or get_meta("balanced") != balanced:
		set_meta("balanced",balanced)
		Glacier.set_balanced(world_root,balanced)
	if is_instance_valid(field): field.temperature(_heat,balanced)

func _sync(initial := false) -> void:
	var phase := cycle.thaw()
	if initial or phase != _last_thaw or phase=="heating":
		Lab.set_thaw(world_root,phase,cycle.progress())
	if initial or phase != _last_thaw:
		if phase=="ready" and not initial: _play("ready","thaw")
		_last_thaw = phase
		set_meta("thaw",phase)
		_guide()
	if initial or _last_bank != cycle.state.bank:
		_last_bank = cycle.state.bank
		set_meta("bank_open", _last_bank == 2)
		var bank := world_root.get_node_or_null("FrozenBank")
		if bank: bank.set_extractor(1. if _last_bank == 2 else 0.,_last_bank==3)
	for key: String in SAMPLERS:
		var phase_signal := cycle.trace(key)
		if _last_trace.get(key) != phase_signal:
			if not initial and phase_signal=="align" and cycle.state.sample.is_empty():
				_play("chime",key)
			_last_trace[key]=phase_signal
	if initial: _sync_heat()
	if is_instance_valid(field): field.displays(cycle, _last_trace)

func _process(dt: float) -> void:
	if not _local() or not app.active(): return
	_since += dt
	if _since < .065: return
	_since = 0.
	_sync()
	if is_instance_valid(_heat):
		var solved := bool(_heat.rec.get("claimed",false) or _heat.rec.get("ready",false))
		if get_meta("balanced",false)!=solved: _sync_heat()
