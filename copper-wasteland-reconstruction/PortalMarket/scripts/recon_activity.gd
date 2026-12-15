extends Node3D
## Optional world contracts. The engine is intentionally independent of economy
## and save format: an activity uses a small namespaced entry in the save.
const FORMS := {"dial":"ring","lens":"gem","valve":"ring","relay":"box","cache":"box","sigil":"gem","lever":"cone"}
const DAY_COOLDOWN := 2
signal action_feedback(station_id: String, completed: bool)
var gauges := {}

var app
var module: GDScript
var cfg: Dictionary
var world: int
var rec: Dictionary
var state: Dictionary
var sites := {}
var last_update := -1.0
var claim_only := ""

func install(a, id: int, logic: GDScript) -> void:
	app = a
	world = id
	module = logic
	cfg = module.spec()
	if not app.s.get("world_contracts_v1") is Dictionary:
		app.s["world_contracts_v1"] = {}
	var records: Dictionary = app.s["world_contracts_v1"]
	var stored: Variant = records.get(str(id), {})
	rec = stored if stored is Dictionary else {}
	if not rec.get("work") is Dictionary: rec["work"] = {}
	records[str(id)] = rec
	state = rec["work"]
	renew_if_due()
	var table: Array = cfg["stations"]
	var at: Vector3 = cfg.get("guide_at", Vector3(-1.30, 0.02, 7.32))
	var accent: Color = cfg.get("accent", Color("9cded2"))
	station({"id":"__guide","at":at,"label":cfg.get("guide_label","Полевой журнал"),"form":"cache"}, accent, true)
	for item in table:
		station(item, accent)
		if item.get("claim", false): claim_only = item.id
	if id == 6:
		for i in ["inlet","bypass","receiver"].size():
			var needle := app.level.find_child("PressureNeedle%d" % i,true,false) as Node3D
			if is_instance_valid(needle):
				gauges[["inlet","bypass","receiver"][i]] = needle
	refresh(true)
	_settle_stations()

func station(item: Dictionary, accent: Color, guide := false) -> void:
	var pedestal := Node3D.new()
	pedestal.name = "FieldGuide" if guide else "Station_" + item.id
	add_child(pedestal)
	pedestal.position = item.at
	var floor := Color("333438")
	var metal := Color("9a7850")
	var handle_color: Color = item.get("color", accent)
	var form: String = item.get("form","relay")
	var m = app.a.part(pedestal, "cap", Vector3(0,.09,0), Vector3(.80,.18,.74), floor.to_html(false))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	app.a.part(pedestal, "cap", Vector3(0,.47,0), Vector3(.32,.68,.37), "4b5357")
	app.a.part(pedestal, "tube", Vector3(0,.74,0), Vector3(.59,.12,.59), metal.to_html(false))
	if guide:
		app.a.box(pedestal, Vector3(0, .87, .04), Vector3(.47,.08,.32), "b1a181", Vector3(-.25,0,0))
		app.a.box(pedestal, Vector3(0, .95, .04), Vector3(.43,.025,.27), "efdec1", Vector3(-.25,0,0))
	var visual: MeshInstance3D = app.a.part(pedestal, FORMS.get(form, "gem"), Vector3(0, .99 if not guide else .80, 0), Vector3(.42,.33,.40) if not guide else Vector3(.53,.07,.5), handle_color.to_html(false), Vector3(.12,0,.2))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = handle_color.darkened(.45)
	mat.roughness = .42
	mat.metallic = .35
	mat.emission_enabled = true
	mat.emission = handle_color
	mat.emission_energy_multiplier = .12
	visual.material_override = mat
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if guide and world == 6 and app.world.new_copper:
		for item_mesh in pedestal.get_children():
			if item_mesh is MeshInstance3D: item_mesh.hide()
		app.world.copper_environment.journal(app.a,pedestal)
	var label := Label3D.new()
	pedestal.add_child(label)
	label.position = Vector3(0, 1.36, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 34
	label.pixel_size = .0028
	label.outline_size = 8
	label.modulate = Color("fff3dc")
	label.text = "СХЕМА ПРОМЫВКИ" if guide and world == 6 and app.world.new_copper else item.label
	label.visibility_range_end = 10.8
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var target: StaticBody3D = app.a.solid(pedestal, Vector3(0, .91, 0), Vector3(.62,.80,.62), "contract:" + item.id, true)
	sites[item.id] = {"mesh":visual,"mat":mat,"label":label,"body":target,"base_text":item.label}

func _settle_stations() -> void:
	# Physics has registered the new floor after one physics update. Small
	# height corrections keep plinth bases seated without changing the map.
	await get_tree().physics_frame
	if not is_inside_tree() or not is_instance_valid(app.player): return
	for item: Dictionary in sites.values():
		var plinth: Node3D = item.body.get_parent()
		var pos: Vector3 = plinth.global_position
		var cast := PhysicsRayQueryParameters3D.create(pos + Vector3.UP*.43, pos - Vector3.UP*.71, 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(cast)
		if not hit.is_empty() and hit.normal.y > .72:
			plinth.global_position.y = float(hit.position.y) + .008

func renew_if_due() -> void:
	if not rec.get("claimed", false): return
	var day: int = app.g.day()
	if day - int(rec.get("day",day)) < DAY_COOLDOWN: return
	rec["claimed"] = false
	rec["ready"] = false
	state.clear()

func blocked() -> bool:
	var key: String = cfg.get("lock", "")
	if not key.is_empty() and not app.g.flag(key): return true
	return bool(cfg.get("requires_open",false)) and (not is_instance_valid(app.world) or not bool(app.world.progress.get("opened",false)))

func prompt(id: String) -> String:
	if not sites.has(id): return ""
	if id == "__guide": return "Прочесть полевой журнал"
	if blocked(): return "Доступ после открытия участка"
	if rec.get("claimed", false): return "Проба получена · журнал рядом с порталом"
	if rec.get("ready", false):
		return "Забрать пробу для магазина" if can_claim_at(id) else "Проба готова · " + claim_name()
	return module.prompt(id, state, float(app.s.time))

func guide() -> String:
	var name: String = cfg.title
	var r: String = cfg.intro
	var summary: String = module.summary(state, float(app.s.time)) if module.has_method("summary") else ""
	if blocked(): summary = "Сначала откройте следующий участок по основному заданию мира."
	if rec.get("ready", false) and not rec.get("claimed", false):
		summary = "Готово. Заберите пробу: " + claim_name() + "." if not claim_only.is_empty() else "Готово. Заберите пробу у любого прибора этого маршрута."
	if rec.get("claimed", false):
		summary = "Проба уже в рюкзаке или на складе. Следующая появится через два игровых дня."
	var reward: String = str(cfg.get("reward", ""))
	var product: String = str(app.g.items[reward].name) if app.g.items.has(reward) else "Местная проба"
	return name + "\n\n" + r + ("\n\n" + summary if not summary.is_empty() else "") + "\n\nНаграда: " + product + " ×1. Выгрузите на складе и выставьте на полку."

func activate(id: String) -> void:
	if not app.active() or not sites.has(id): return
	if id == "__guide":
		app.ui.show_page("recon_guide")
		return
	if blocked():
		app.toast("Сначала откройте участок по основному заданию мира")
		return
	if rec.get("claimed", false):
		app.toast("Проба уже взята. Загляните через два игровых дня.")
		return
	if rec.get("ready", false):
		if can_claim_at(id):
			if claim(): action_feedback.emit(id,true)
		else: app.toast("Проба готова · " + claim_name())
		return
	var outcome: Dictionary = module.act(id, state, float(app.s.time))
	if outcome.get("complete",false):
		rec["ready"] = true
		app.sound.play("bell")
		app.toast(str(outcome.get("message","Прибор настроен")) + " · заберите пробу")
		app.save_game()
	else:
		var snd: String = outcome.get("sound", "ui")
		app.sound.play(snd)
		var message: String = outcome.get("message", "")
		if not message.is_empty(): app.toast(message)
		if outcome.get("changed",true): app.save_game()
	action_feedback.emit(id,bool(outcome.get("complete",false)))
	refresh(true)

func can_claim_at(id: String) -> bool:
	return claim_only.is_empty() or id == claim_only

func claim_name() -> String:
	return str(sites[claim_only].base_text) if sites.has(claim_only) else "у любого прибора"

func claim() -> bool:
	if not rec.get("ready",false) or rec.get("claimed",false): return false
	var item: String = cfg.get("reward","")
	if not app.g.items.has(item) or int(app.g.items[item].origin) != world: return false
	if not app.g.take(item,1): return false
	rec["claimed"] = true
	rec["ready"] = false
	rec["day"] = app.g.day()
	app.sound.play("pick")
	app.toast("В рюкзаке · " + str(app.g.items[item].name) + " ×1")
	app.save_game()
	refresh(true)
	return true

func refresh(force := false) -> void:
	# Dynamic emissive cues with a stable location, no collision changes.
	var t: float = app.s.time
	if not force and (t - last_update) < .20: return
	last_update = t
	renew_if_due()
	for key in sites:
		var entry: Dictionary = sites[key]
		var strength := .30
		if key != "__guide":
			strength = .10 if blocked() or rec.get("claimed",false) else .26
			if not blocked() and not rec.get("claimed",false) and module.has_method("indicator"):
				strength += .48 * clampf(float(module.indicator(key,state,t)),0.0,1.0)
			if rec.get("ready",false) and not rec.get("claimed",false): strength = .78
		entry.mat.emission_energy_multiplier = strength
		# The screen-space action card takes over at close range. Don't let
		# a nearby billboard expand across the camera or cover that card.
		var label: Label3D = entry.label
		var distance := label.global_position.distance_to(app.cam.global_position)
		label.visible = distance >= 1.40
	for key in gauges:
		var needle: Node3D = gauges[key]
		if is_instance_valid(needle) and module.has_method("indicator"):
			needle.rotation.z = lerpf(2.12,-2.12,clampf(float(module.indicator(key,state,t)),0.0,1.0))
