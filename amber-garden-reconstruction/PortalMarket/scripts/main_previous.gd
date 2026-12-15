extends Node3D
const FIELD_MATERIALS = "res://scripts/field_materials.gd"
const State = preload("res://scripts/state.gd")
const Save = preload("res://scripts/save.gd")
const Art = "res://scripts/art.gd"
const Audio = preload("res://scripts/audio.gd")
const Shop = "res://scripts/shop.gd"
const Facility = preload("res://scripts/facility_layout.gd")
const Tasks = "res://scripts/tasks.gd"
const EXP = preload("res://scripts/expansion_progress.gd")
const Frontier = "res://scripts/expedition_frontier.gd"
const World = "res://scripts/expedition.gd"
const UI = preload("res://scripts/ui.gd")
const WebPacks = preload("res://scripts/web_packs.gd")
const ClockArt = "res://scripts/clockmaker_art.gd"
var g = State.new()
var a
const PremiumBackdrop = preload("res://scripts/premium_backdrop.gd")
const TitleMotion = preload("res://scripts/title_motion.gd")
var backdrop
var _launch_generation := 0
var _launch_prepare = preload("res://scripts/launch_prepare.gd").new()
var _scene_scripts: Dictionary = {}

# Strong references keep scripts/materials warm when the player revisits a
# scene. Loading one branch must not parse all ten destinations on the title.
func _scene_script(path: String) -> GDScript:
	if not _scene_scripts.has(path):
		_scene_scripts[path] = load(path)
	return _scene_scripts[path]


var sound = Audio.new()
var ui = UI.new()
var s
var web_packs = WebPacks.new()
var portal_loading: Label
var tasks
var shop
var world
var clock_customer: Node3D
var clock_mushroom: Node3D
var player = CharacterBody3D.new()
var cam = Camera3D.new()
var env = Environment.new()
var sun = DirectionalLight3D.new()
var regular_sky: = ProceduralSkyMaterial.new()
var level
var hand
# Only these visual offsets change. The camera, interaction ray and inventory stay authoritative.
var _held_key := ""
var _held_origin := Vector3.ZERO
var _held_draw := 0.0
var _held_gait := 0.0
var _held_phase := 0.0
var _held_action := Vector2.ZERO
var _held_quiet := false
var clock = 0.0
var accum = 0.0
var step = 0.0
var auto_at = 0.0
var playing = false
var switching = false
var focus = ""
var prompt = ""
var target = Vector3.ZERO
var context_focus: Dictionary = {}
var context_tick: = 0.0
var joystick = Vector2.ZERO
var build = {}
var ghost
var allowed = false
var gathering = ""
var elapsed = 0.0
var last_preview = ""

func _ready():
	add_child(sound)
	if OS.has_feature("web"):
		_held_quiet = bool(JavaScriptBridge.eval("Boolean(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches)"))
		get_viewport().size_changed.connect(_web_size_changed)
	preload("res://scripts/premium_device.gd").configure(g.settings, Save.read("options"))
	g.notice.connect(toast)
	g.effect.connect(sound.play)
	g.change.connect(changed)
	add_child(player)
	player.collision_layer = 4
	player.collision_mask = 1
	player.floor_snap_length = 0.25
	var hit = CollisionShape3D.new()
	hit.shape = CapsuleShape3D.new()
	hit.shape.height = 1.77
	hit.shape.radius = 0.246
	hit.position.y = 0.9
	player.add_child(hit)
	player.add_child(cam)
	cam.position.y = 1.57
	cam.fov = 72
	cam.near = 0.038
	cam.far = 83
	cam.current = true
	hand = Node3D.new()
	cam.add_child(hand)
	var e = WorldEnvironment.new()
	e.environment = env
	add_child(e)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = regular_sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f1f5ff")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.92
	add_child(sun)
	sun.rotation_degrees = Vector3(-46, -27, 0)
	sun.light_color = Color("fff2d6")
	sun.directional_shadow_max_distance = 36
	sun.shadow_bias = 0.06
	sun.shadow_blur = 2.1
	add_child(ui)
	ui.init(self)
	add_child(web_packs)
	portal_loading = Label.new()
	ui.veil.add_child(portal_loading)
	portal_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portal_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portal_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portal_loading.add_theme_font_size_override("font_size", 22)
	portal_loading.hide()
	apply_settings()
	title()

func _web_size_changed():
	_refresh_current_page.call_deferred()

func _refresh_current_page():
	if not is_instance_valid(ui) or switching: return
	if ui.page == "alchemy": return
	# A resize can share the same frame with Play. Never reopen the old page.
	if not ui.page.is_empty(): ui.show_page(ui.page, ui.arg, true)
	else: ui.reset_touch()

func apply_settings():
	var q = int(g.settings.quality)
	if is_instance_valid(backdrop):
		backdrop.set_quality(q)
		backdrop.set_reduced_motion(_held_quiet)
	get_viewport().msaa_3d = 0 if OS.has_feature("web") else [0, 1, 2][q]
	get_viewport().scaling_3d_scale = [0.72, 0.92, 1.0][q]
	sun.shadow_enabled = q > 0
	if world and s.get("world", 0) == 5: world.set_ice_quality(q)
	if world and s.get("world", 0) == 8: world.set_storm_quality(q)
	if world and s.get("world", 0) == 9: world.set_amber_quality(q)
	AudioServer.set_bus_volume_db(0, linear_to_db(max(1e-05, g.settings.volume)))
	ui.controls()

func title():
	if switching: return
	_launch_generation += 1
	playing = false
	if is_instance_valid(level):
		_release_level()
		rebuild_hand()
		tasks = null
	g.fresh()
	s = g.s
	if not is_instance_valid(backdrop):
		backdrop = PremiumBackdrop.new()
		add_child(backdrop)
		backdrop.setup(int(g.settings.quality), _held_quiet)
	# Reuse a cached menu theme on return; Web starts audio on interaction.
	sound.ambience(-1 if OS.has_feature("web") else 1)
	ui.show_page("title")
	_launch_frame(false, _launch_generation)

# Godot signals the host only after submitting a real frame. Changing scene
# before that point invalidates a queued signal; no timer gates the buttons.
func _launch_frame(playable: bool, generation: int) -> void:
	if not OS.has_feature("web"): return
	await RenderingServer.frame_post_draw
	if generation != _launch_generation or not is_inside_tree() or switching: return
	if playable:
		if active() and is_instance_valid(level):
			JavaScriptBridge.eval("window.__pmPlayReady = true; window.dispatchEvent(new Event('pm:play-ready'));")
	elif not playing and is_instance_valid(backdrop):
		JavaScriptBridge.eval("window.__pmMenuReady = true; window.__pmPlayReady = false; window.dispatchEvent(new Event('pm:menu-ready'));")

func survey_start_state():
	g.fresh()
	var data: Dictionary = g.s
	data.stage = 5
	data.cash = 20000
	data.rep = 95.0
	data.gates = [3, 3, 3]
	data.door = true
	data.tool = 6
	data.pack = 7
	data.notes = EXP.ORIGINAL.duplicate()
	for w in EXP.ORIGINAL:
		data.flags["area" + str(w)] = true
	data.flags.chapter = true
	data.flags.automated = true
	data.clockmaker_stage = 3
	data.clockmaker_track = false
	data.visits = EXP.ALL.duplicate()
	for w in EXP.EXTRA:
		data.exp_gates[w] = 1
		data.exp_energy[w] = 100.0
		var record: = EXP.record(data, w)
		record.step = 3
		record.opened = true
		record.reads = true
	return data

func start(data = {}):
	if switching: return
	var dest := int(data.get("world", 0))
	if OS.has_feature("web"):
		switching = true
		# Pointer lock needs the actual activation, before any async scene work.
		if not g.settings.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var caption := "Открываем магазин…" if dest == 0 else "Загрузка: " + str(g.worlds[dest].name) + "…"
		var curtain: Control = TitleMotion.begin_entry(ui, dest != 0 or Save.survey_mode(), _held_quiet, caption)
		if not web_packs.ready(dest): web_packs.request(dest)
		# Submit the transition and yield back to the browser before parsing.
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		var parsed: bool = await _launch_prepare.prepare(self, dest)
		# Network and code preparation overlap. Do not retry an already-failed
		# request here: the original CTA remains available to retry explicitly.
		while parsed and web_packs.pending.has(dest): await web_packs.finished
		var loaded: bool = parsed and web_packs.ready(dest)
		TitleMotion.end_entry(curtain, not loaded)
		switching = false
		if not loaded:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			toast("Не удалось загрузить мир. Проверьте сеть и попробуйте ещё раз." if parsed else "Не удалось загрузить игру. Обновите страницу.")
			return
	elif not web_packs.ready(dest):
		switching = true
		var loaded = await load_world_pack(dest)
		switching = false
		if not loaded: return
	# Keep the menu/camera intact if a saved world pack could not be fetched.
	_launch_generation += 1
	if is_instance_valid(backdrop):
		backdrop.dismiss()
		backdrop = null
	if a == null: a = _scene_script(Art).new(g)
	if data.is_empty():
		if Save.survey_mode(): g.s = survey_start_state()
		else: g.fresh()
	else: g.s = data
	EXP.migrate(g.s)
	s = g.s
	tasks = _scene_script(Tasks).new(g)
	# load_level() synchronises shop staff immediately before Shop.new().
	if s.world != 0: tasks.sync()
	playing = true
	clock = 0
	accum = 0
	auto_at = s.time + 45
	ui.close()
	load_level()
	save_game()
	_launch_frame(true, _launch_generation)

func save_game(slot = "auto"):
	if not playing or switching: return false
	s.pos = player.position
	s.rot = Vector2(player.rotation.y, cam.rotation.x)
	var ok = Save.write(slot, s)
	if not ok: toast("Не удалось записать сохранение")
	return ok

func _release_level() -> void:
	a.context_targets.reset()
	context_focus.clear()
	context_tick = 0.0
	gathering = ""
	focus = ""
	prompt = ""
	cancel_build()
	shop = null
	world = null
	clock_customer = null
	clock_mushroom = null
	if is_instance_valid(level): level.free()
	level = null

func load_level():
	_release_level()
	level = a.group(self)
	env.sky.sky_material = regular_sky
	var sky = regular_sky
	var cfg: Dictionary = g.worlds[s.world]
	var frontier: bool = s.world in EXP.EXTRA
	sky.sky_top_color = Color(cfg.sky)
	sky.sky_horizon_color = Color(cfg.fog).lightened(0.27) if frontier else (Color("ffeccd") if s.world != 1 else Color("defad9"))
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color(cfg.sky)
	env.ambient_light_color = Color(cfg.ambient) if frontier else Color(["fcf4ec", "c4e7ef", "e5d4ff", "babadf"][s.world])
	env.ambient_light_energy = 0.79 if frontier else [0.57, 0.62, 0.65, 0.64][s.world]
	sun.light_color = Color(cfg.sun) if frontier else Color(["fff7e9", "ffebbf", "ffd59b", "ffcf88"][s.world])
	sun.rotation_degrees = Vector3(-41, -32 + 12 * s.world, 0)
	env.fog_enabled = s.world != 0
	env.fog_light_color = Color(cfg.fog).darkened(0.1) if frontier else Color(cfg.sky).darkened(0.13)
	env.fog_density = (0.027 if s.world == 7 else 0.013) if frontier else [0, 0.022, 0.015, 0.021][s.world]
	env.fog_sky_affect = 0.2 if frontier else 1.0
	sun.light_energy = 0.45 if frontier else [0.51, 0.56, 0.53, 0.62][s.world]
	if s.world == 0:
		sun.rotation_degrees = Vector3(-31, 158, 0)
		sun.light_color = Color("fff0d9")
		sun.light_energy = 0.46
		env.ambient_light_color = Color("f4eee8")
		env.ambient_light_energy = 0.61
	if s.world == 1:
		sky.sky_top_color = Color("516d69")
		sky.sky_horizon_color = Color("ffe0a2")
		sky.ground_horizon_color = Color("dbcfad")
		sky.ground_bottom_color = Color("486058")
		env.ambient_light_color = Color("b8e4d8")
		env.ambient_light_energy = 0.55
		env.fog_light_color = Color("6b9b89")
		env.fog_density = 0.014
		env.fog_sky_affect = 0.26
		sun.rotation_degrees = Vector3(-31, -49, 0)
		sun.light_color = Color("ffe1ad")
		sun.light_energy = 0.69
	elif s.world == 2:
		sky.sky_top_color = Color("2b3158")
		sky.sky_horizon_color = Color("f7c78c")
		sky.ground_horizon_color = Color("b98272")
		sky.ground_bottom_color = Color("4a3e68")
		env.ambient_light_color = Color("bdb6fa")
		env.ambient_light_energy = 0.61
		env.fog_light_color = Color("8c7597")
		env.fog_density = 0.018
		env.fog_sky_affect = 0.26
		sun.rotation_degrees = Vector3(-33, 54, 0)
		sun.light_color = Color("ffd3a0")
		sun.light_energy = 0.75
	elif s.world == 3:
		sky.sky_top_color = Color("141334")
		sky.sky_horizon_color = Color("ac708e")
		sky.ground_horizon_color = Color("695875")
		sky.ground_bottom_color = Color("243355")
		env.ambient_light_color = Color("9fbdf4")
		env.ambient_light_energy = 0.51
		env.fog_light_color = Color("755f91")
		env.fog_density = 0.014
		env.fog_sky_affect = 0.12
		sun.rotation_degrees = Vector3(-24, -42, 0)
		sun.light_color = Color("ffd4aa")
		sun.light_energy = 0.78
	elif s.world == 5:
		sky.sky_top_color = Color("172342")
		sky.sky_horizon_color = Color("a599bd")
		sky.ground_horizon_color = Color("6887ab")
		sky.ground_bottom_color = Color("3b527c")
		env.ambient_light_color = Color("dadcef")
		env.ambient_light_energy = 0.66
		env.fog_light_color = Color("919abf")
		env.fog_density = 0.011
		env.fog_sky_affect = 0.16
		sun.rotation_degrees = Vector3(-32, 50, 0)
		sun.light_color = Color("ffe7d4")
		sun.light_energy = 0.78
	elif s.world == 6:
		sky.sky_top_color = Color("40334e")
		sky.sky_horizon_color = Color("e0a37c")
		sky.ground_horizon_color = Color("ac775b")
		sky.ground_bottom_color = Color("73423b")
		env.ambient_light_color = Color("a8c3d6")
		env.ambient_light_energy = 0.6
		env.fog_light_color = Color("b38787")
		env.fog_density = 0.0125
		env.fog_sky_affect = 0.25
		sun.rotation_degrees = Vector3(-23, 44, 0)
		sun.light_color = Color("ffcd94")
		sun.light_energy = 0.74
	elif s.world == 7:
		sky.sky_top_color = Color("101d39")
		sky.sky_horizon_color = Color("b89bb8")
		sky.ground_horizon_color = Color("607786")
		sky.ground_bottom_color = Color("2a4e62")
		env.ambient_light_color = Color("aec9e1")
		env.ambient_light_energy = 0.57
		env.fog_light_color = Color("6f889d")
		env.fog_density = 0.0155
		env.fog_sky_affect = 0.26
		sun.rotation_degrees = Vector3(-27, 50, 0)
		sun.light_color = Color("ffddaa")
		sun.light_energy = 0.72
	elif s.world == 8:
		sky.sky_top_color = Color("0b182c")
		sky.sky_horizon_color = Color("897c9f")
		sky.ground_horizon_color = Color("596078")
		sky.ground_bottom_color = Color("383e66")
		env.ambient_light_color = Color("adbedb")
		env.ambient_light_energy = 0.56
		env.fog_light_color = Color("697695")
		env.fog_density = 0.0145
		env.fog_sky_affect = 0.26
		sun.rotation_degrees = Vector3(-31, 45, 0)
		sun.light_color = Color("d3d8e2")
		sun.light_energy = 0.59
	elif s.world == 9:
		sky.sky_top_color = Color("193b49")
		sky.sky_horizon_color = Color("c49062")
		sky.ground_horizon_color = Color("526e62")
		sky.ground_bottom_color = Color("263a36")
		env.ambient_light_color = Color("9fbcc1")
		env.ambient_light_energy = 0.55
		env.fog_light_color = Color("677d70")
		env.fog_density = 0.0185
		env.fog_sky_affect = 0.22
		sun.rotation_degrees = Vector3(-24, 52, 0)
		sun.light_color = Color("ffd19a")
		sun.light_energy = 0.94
	elif s.world == 10:
		env.ambient_light_color = Color("bfc0ac")
		env.ambient_light_energy = 0.63
		env.fog_light_color = Color("676854")
		env.fog_density = 0.004
		env.fog_sky_affect = 0.0
		sun.rotation_degrees = Vector3(-31, 43, 0)
		sun.light_color = Color("f5dec2")
		sun.light_energy = 0.56

	elif s.world == 11:
		env.ambient_light_color = Color("aab6dd")
		env.ambient_light_energy = 0.66
		env.fog_light_color = Color("4e4e71")
		env.fog_density = 0.0095
		env.fog_sky_affect = 0.0
		sun.rotation_degrees = Vector3(-39, -42, 0)
		sun.light_color = Color("ffe0b7")
		sun.light_energy = 0.77

	if s.world == 0:
		tasks.sync()
		shop = _scene_script(Shop).new(g, a, level)
		tasks.refresh()
	elif frontier: world = _scene_script(Frontier).new(g, a, level)
	else: world = _scene_script(World).new(g, a, level)
	if s.world > 0 or _scene_scripts.has(FIELD_MATERIALS):
		_scene_script(FIELD_MATERIALS).reset()
	if s.world > 0:
		level.set_meta("field_finish_count", _scene_script(FIELD_MATERIALS).apply(level, int(s.world), int(g.settings.quality)))
	refresh_clock_scene()
	if world and s.world == 8:
		s.pos = world.storm_spawn(s.pos)
		var storm_background: Material = world.storm_sky_material()
		if storm_background: env.sky.sky_material = storm_background
	if world and s.world == 10:
		var orbit_background: Material = world.orbit_sky_material()
		if orbit_background: env.sky.sky_material = orbit_background
	if world and s.world == 11:
		var astral_background: Material = world.astral_sky_material()
		if astral_background: env.sky.sky_material = astral_background
	if world and ((s.world == 1 and world.new_lumoria) or (s.world == 2 and world.new_cubarium) or (s.world == 3 and world.new_chronos)):
		var foot: Vector3 = s.pos
		foot.y = maxf(foot.y,world.height(foot.x,foot.z)+.052)
		s.pos = foot
	player.position = s.pos
	player.rotation.y = s.rot.x
	cam.rotation.x = s.rot.y
	player.velocity = Vector3.ZERO
	rebuild_hand()
	sound.ambience(s.world)
	ui.controls()

func refresh_clock_scene() -> void :
	if not playing or not is_instance_valid(level): return
	if s.world == 0 and s.gates[0] > 0 and not is_instance_valid(clock_customer):
		clock_customer = _scene_script(ClockArt).customer(a, level)
	elif s.world == 1 and world:
		if g.clock_status() == 1 and not is_instance_valid(clock_mushroom):
			clock_mushroom = _scene_script(ClockArt).mushroom(a, level, world.at(_scene_script(ClockArt).GROVE.x, _scene_script(ClockArt).GROVE.y))
		elif g.clock_status() != 1 and is_instance_valid(clock_mushroom):
			clock_mushroom.queue_free()
			clock_mushroom = null

func clock_near() -> bool:
	return s.world == 0 and is_instance_valid(clock_customer) and player.global_position.distance_to(clock_customer.global_position) <= 2.65

func load_world_pack(dest: int) -> bool:
	ui.veil.color = Color("0b1925f5")
	ui.veil.show()
	portal_loading.text = "Загрузка: " + str(g.worlds[dest].name) + "…"
	portal_loading.show()
	var success = await web_packs.ensure(dest)
	portal_loading.hide()
	ui.veil.hide()
	if not success:
		toast("Не удалось загрузить мир. Проверьте сеть и попробуйте ещё раз.")
	return success

func travel(dest):
	if switching: return
	if not EXP.accept_world(dest): return
	if dest > 0:
		if not EXP.gate_level(s, dest): return
		if EXP.energy(s, dest) < 20: return toast("Стабилизатор заряжается")
	switching = true
	if not web_packs.ready(dest) and not await load_world_pack(dest):
		switching = false
		return
	if dest > 0 and not Save.survey_mode(): EXP.use_energy(s, dest, 20)
	sound.play("portal")
	ui.close()
	ui.veil.show()
	ui.veil.color = Color(g.worlds[dest].accent, 0)
	var tw = create_tween()
	tw.tween_property(ui.veil, "color:a", 1.0, 0.38)
	await tw.finished
	s.world = dest
	if dest > 0:
		if not s.visits.has(dest): s.visits.append(dest)
		s.pos = Vector3(0, 0.68, 9.34)
		s.rot = Vector2(0, - 0.116)
	else:
		s.pos = Vector3(-1.88, 0.12, -6.32)
		s.rot = Vector2(PI, - 0.1)
		s.door = true
	load_level()
	var fade = create_tween()
	fade.tween_property(ui.veil, "color:a", 0.0, 0.46)
	await fade.finished
	ui.veil.hide()
	switching = false
	save_game()
	toast(g.worlds[dest].name + "   /   " + ("Портал позади вас" if dest else "Товар можно выставить прямо из рюкзака"))

func toast(t):
	ui.toast(t)

func changed(key):
	if not playing: return
	if key == "milestone":
		save_game.call_deferred()
		return
	if key == "signal": sound.play("portal")
	if key == "gear": rebuild_hand()
	if key in ["clockmaker", "portals"]: refresh_clock_scene()
	if key == "celebrate" and shop:
		var confetti = a.sparks(level, Vector3(2, 1.46, 0.92), "ffce61", 54, 0.58, 2.44)
		confetti.one_shot = true
		confetti.finished.connect(confetti.queue_free)
	if not shop: return
	match key:
		"hand":
			shop.stock()
			rebuild_hand()
		"shelves": shop.goods()
		"expand":
			s.pos = player.position
			s.rot = Vector2(player.rotation.y, cam.rotation.x)
			load_level()
			save_game()
		"portals":
			shop.portals()
			save_game()
		"ad": shop.advert()
		"machine": shop.machine_state()

func rebuild_hand():
	var key := ""
	if playing:
		if s.world: key = "cutter:" + str(s.tool)
		elif s.hand.size(): key = "box:" + str(s.hand.keys()[0])
	hand.visible = playing
	# Stock notifications can fire even when the item in the player's hands did not change.
	if key == _held_key: return
	_held_key = key
	_held_draw = 0.0
	_held_gait = 0.0
	_held_phase = 0.0
	_held_action = Vector2.ZERO
	for c in hand.get_children(): c.free()
	if key.is_empty(): return
	if s.world:
		preload("res://scripts/cutter.gd").attach(a, hand, s.tool)
		_held_origin = Vector3(0.32, -0.34, -0.53)
	else:
		a.carton(hand, Vector3(0, -0.24, 0), s.hand.keys()[0])
		_held_origin = Vector3(0.235, -0.36, -0.65)
		a.product(hand, Vector3(0, 0.162, 0), s.hand.keys()[0], 0.54)
	_pose_held_item(0.0)

func _pose_held_item(dt: float) -> void:
	if _held_key.is_empty(): return
	var cutter := bool(s.world)
	var offset := Vector3.ZERO
	var angles := Vector3(-0.58 if cutter else 0.0, 0.0, 0.0)
	if not _held_quiet:
		_held_draw = minf(_held_draw + dt, 0.26)
		var lower := 1.0 - smoothstep(0.0, 0.26, _held_draw)
		offset = Vector3(0.044, -0.56, 0.032) * lower
		angles.x -= lower * 0.17
		var speed := 0.0
		if active() and player.is_on_floor():
			var v := player.get_real_velocity()
			speed = minf(Vector2(v.x, v.z).length(), 4.8)
		_held_gait = lerpf(_held_gait, minf(speed / 2.8, 1.0), 1.0 - exp(-12.0 * dt))
		_held_phase = fposmod(_held_phase + dt * speed * PI / 1.34, TAU)
		var sway := sin(_held_phase) * _held_gait
		offset.x += 0.004 * sway
		offset.y += 0.003 * sin(2.0 * _held_phase) * _held_gait
		angles.z += 0.009 * sway
		if cutter: offset.y += 0.0009 * sin(clock * 1.85)
	if cutter:
		# Wind up, reach, recover. Follow the existing progress at every cutter tier.
		# A lost target decays from the last displayed pose rather than snapping home.
		_held_action *= exp(-21.0 * dt)
		if gathering != "":
			var p := clampf(elapsed / 0.67, 0.0, 1.0)
			var wind := smoothstep(0.0, 0.18, p) * (1.0 - smoothstep(0.18, 0.51, p))
			var reach := smoothstep(0.18, 0.55, p) * (1.0 - smoothstep(0.64, 1.0, p))
			# Preserve any residual recovery if the player immediately acquires another target.
			_held_action.x = maxf(wind, _held_action.x) if p < 0.18 else wind
			_held_action.y = maxf(reach, _held_action.y) if p < 0.55 else reach
		var motion := _held_action * (0.18 if _held_quiet else 1.0)
		offset += Vector3(0.022, -0.009, 0.023) * motion.x + Vector3(-0.087, 0.064, -0.105) * motion.y
		angles += Vector3(0.09, -0.018, -0.022) * motion.x + Vector3(-0.32, 0.078, 0.111) * motion.y
	hand.position = _held_origin + offset
	hand.rotation = angles

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and playing and not switching:
		save_game()
		if ui.page == "": ui.show_page("pause")
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and not switching: ui.back()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and playing: save_game()

func _unhandled_input(e):
	if switching: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			ui.back()
			return
		if (e.physical_keycode == KEY_Q and ui.page == "manage") or (e.physical_keycode in [KEY_I, KEY_TAB] and ui.page == "bag") or (e.physical_keycode == KEY_J and ui.page == "quest"):
			ui.close()
			return
		if not active(): return
		match e.physical_keycode:
			KEY_E: interact()
			KEY_Q: ui.show_page("manage")
			KEY_B:
				if not s.world: ui.show_page("build")
			KEY_I, KEY_TAB: ui.show_page("bag")
			KEY_J: ui.show_page("quest")
			KEY_H: ui.toggle_guide()
			KEY_R: rotate_build()
			KEY_F5:
				if save_game("manual"): toast("Сохранено")
	if not active(): return
	if e is InputEventMouseMotion and not g.settings.touch and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look(e.relative * 0.0023)
	if e is InputEventMouseButton and e.pressed and not g.settings.touch:
		if e.button_index == MOUSE_BUTTON_LEFT: interact()
		if e.button_index == MOUSE_BUTTON_RIGHT:
			if build.size(): cancel_build()
			else: ui.show_page("manage")

func active():
	return playing and not switching and ui.page == ""

func look(delta):
	player.rotation.y -= delta.x * g.settings.sens
	cam.rotation.x = clamp(cam.rotation.x - delta.y * g.settings.sens, -1.47, 1.42)

func _physics_process(dt):
	if not active(): return
	var v = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	v = (v + joystick).limit_length()
	var speed = (4.8 if Input.is_key_pressed(KEY_SHIFT) else 3.15) if s.world else 2.71
	if world: speed *= world.local_rate(player.position)
	var move = player.basis * Vector3(v.x, 0, v.y) * speed
	player.velocity.x = move.x
	player.velocity.z = move.z
	player.velocity.y = max(-15, player.velocity.y - 18 * dt)
	player.move_and_slide()
	if player.position.y < -4: player.position = Vector3(0, 0.48, 9) if s.world else Vector3(0, 0.1, 1.6)
	if v.length() > 0.12 and player.is_on_floor():
		step += dt * speed
		if step > 1.34:
			step = 0.0
			var handled:=false
			if int(s.world)==8 and is_instance_valid(level):
				var shoe:Variant=level.get_meta(&"storm_shoe",Callable())
				if shoe is Callable and shoe.is_valid():
					shoe.call()
					handled=true
			elif int(s.world)==9 and is_instance_valid(level):
				var garden_shoe:Variant=level.get_meta(&"amber_shoe",Callable())
				if garden_shoe is Callable and garden_shoe.is_valid():handled=bool(garden_shoe.call())
			if not handled:sound.play("step")
	cam.position.y = 1.57 + 0.017 * sin(step * TAU / 1.34)
	if build.size():
		context_focus.clear()
		preview()
	else:
		ray()
		context_tick -= dt
		if context_tick <= 0.0:
			context_tick = 0.066
			context_focus = a.context_targets.choose(self) if gathering.is_empty() else {}
			if shop and OS.has_feature("web"): prefetch_near_portal()

func prefetch_near_portal():
	if player.position.z > -4.7: return
	var nearest = -1
	var distance = 3.0
	for i in s.gates.size():
		if not s.gates[i]: continue
		var d = Vector2(player.position.x, player.position.z).distance_to(shop.portal_position(i))
		if d < distance:
			distance = d
			nearest = i + 1
	if nearest > 0: web_packs.prefetch(nearest)
	elif is_instance_valid(shop.expedition_terminal) and player.position.distance_to(shop.expedition_terminal.position) < 2.5:
		var upcoming: = EXP.next_world(g)
		if upcoming and EXP.gate_level(s, upcoming): web_packs.prefetch(upcoming)

func _process(dt):
	if switching: return
	if not playing:
		if OS.has_feature("web") and ui.page == "title": _launch_prepare.idle(self, dt)
		return
	if ui.page != "" and not ui.live_shop_page(): return
	clock += dt
	accum += min(dt, 0.25)
	while accum >= 0.08333:
		accum -= 0.08333
		g.tick(0.08333)
		tasks.tick(0.08333)
	if s.time > auto_at:
		save_game()
		auto_at = s.time + 45
	if world: world.update(clock, dt, player.position)
	if shop: shop.update(clock, dt, player.position, tasks)
	if gathering != "" and active():
		elapsed += dt * g.cutter_speed()
		if gathering != focus or not world:
			gathering = ""
		elif elapsed >= 0.67:
			world.harvest(gathering.get_slice(":", 1))
			gathering = ""
	_pose_held_item(dt)
	if ui.page.is_empty(): ui.update_hud()
	else: ui.update_shop_header()

func ray():
	var from = cam.global_position
	var q = PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * (3.25 if s.world else 2.65), 3)
	var hit = player.get_world_3d().direct_space_state.intersect_ray(q)
	focus = ""
	prompt = ""
	if hit.is_empty(): return
	target = hit.position
	focus = hit.collider.get_meta("use", "")
	if focus == "": return
	if focus == "vein":
		var p = target - hit.normal * 0.06
		focus = "mine:vein_%d_%d" % [clampi(roundi(p.x), -3, 3), clampi(floori(p.y), 0, 1)]
	prompt = prompt_for(focus)

func prompt_for(key: String) -> String:
	var kind = key.get_slice(":", 0)
	var arg = key.get_slice(":", 1)
	var i = int(arg)
	var prompt_text: = ""
	match kind:
		"rack":
			var r = g.shelf(i)
			if i == 3 and g.flag("signal") and not g.flag("moved"): prompt_text = "Сдвинуть стеллаж"
			elif s.hand.size() and g.rack_free(r, s.hand.keys()[0]) > 0: prompt_text = "Выложить • " + g.items[s.hand.keys()[0]].name
			else: prompt_text = "Стеллаж • " + g.rack_status(r)
		"gate": prompt_text = "Портал • " + g.worlds[i + 1].name
		"exp_node":
			if s.world in EXP.EXTRA: prompt_text = world.prompt_node(i)
		"exp_vault":
			if s.world in EXP.EXTRA:
				prompt_text = "Изъять артефакт" if not world.progress.claimed else "Артефакт извлечён"
		"exp_barrier": prompt_text = "Хранилище закрыто"
		"exp_info": prompt_text = "Схема узлов и дневник"
		"exp_terminal": prompt_text = "Открыть карту экспедиций"
		"mine": prompt_text = "Добыть руду" if arg.begins_with("vein") else g.items[world.deposits[arg].k].source + " • " + g.items[world.deposits[arg].k].name
		"meet", "staff": prompt_text = g.people[i].name + " • " + g.people[i].kind
		"clockmaker": prompt_text = "Поговорить с Мироном"
		"clock_mushroom":
			if g.clock_status() == 1: prompt_text = "Собрать светогриб"
		"open": prompt_text = "Закрыть магазин" if s.open else "Открыть магазин"
		"secret": prompt_text = "Закрыть дверь" if s.door else "Открыть дверь"
		"till":
			var due = tasks.due(i)
			prompt_text = "Принять %d р." % (due.each * due.cargo.values()[0]) if due and due.cargo.size() else "Касса • управление"
		"clean":
			if s.dirt > 10: prompt_text = "Вымыть пол"
		_: prompt_text = {"depot": "Склад • коробки", "fuse": "Взять стабилизатор", "home": "Вернуться в магазин", "lab": "Лаборатория", "craft": "Мастерская", "garden": "Оранжерея", "museum": "Коллекция", "note": "Прочесть дневник", "puzzle": "Древний привод"}.get(kind, "")

	return prompt_text

func toggle():
	s.open = not s.open
	if s.open:
		var first_open: bool = not g.flag("opened")
		g.mark("opened")

		s.spawn = 4.0 if first_open else maxf(3.0, float(s.spawn))
	sound.play("bell")
	toast("Магазин открыт" if s.open else "Вход закрыт • обслужите оставшихся")

func interact():
	if not active(): return
	if build.size(): place();return
	if gathering != "": return
	ray()
	if prompt == "":
		if not context_focus.is_empty():
			interact_context(context_focus.body, context_focus.key)
		return
	perform_interaction()

func interact_context(body: StaticBody3D, expected: String) -> bool:
	var action: Dictionary = a.context_targets.validate(self, body, expected)
	if action.is_empty(): return false
	focus = action.key
	target = action.pos
	prompt = action.action
	perform_interaction()
	context_tick = 0.0
	return true

func perform_interaction() -> void :
	var i = int(focus.get_slice(":", 1))
	match focus.get_slice(":", 0):
		"rack":
			var r = g.shelf(i)
			if i == 3 and g.flag("signal") and not g.flag("moved"):
				g.mark("moved")
				tasks.refresh()
				shop.goods()
				sound.play("door")
				save_game()
			elif s.hand.size() and g.rack_free(r, s.hand.keys()[0]) > 0:
				if g.put(r, s.hand.keys()[0], s.hand): save_game()
				else: ui.show_page("rack", i)
			else: ui.show_page("rack", i)
		"secret":
			if g.flag("moved") and abs(player.position.z + 3.04) > 0.36:
				s.door = not s.door
				sound.play("door")
		"fuse":
			g.mark("fuse")
			level.get_node("Fuse").queue_free()
			sound.play("pick")
			toast("Стабилизатор найден • подойдите к порталу")
		"clockmaker": ui.show_page("clockmaker")
		"clock_mushroom": g.clock_collect()
		"open": toggle()
		"till":
			if not tasks.checkout(i): ui.show_page("manage")
		"home": travel(0)
		"exp_node":
			if s.world in EXP.EXTRA: world.operate_node(i)
		"exp_vault":
			if s.world in EXP.EXTRA: world.claim()
		"exp_barrier": toast("Откройте хранилище: настройте три узла.")
		"exp_info":
			if s.world in EXP.EXTRA:
				world.research_note()
				ui.show_page("expedition_note", s.world)
		"exp_terminal": ui.show_page("expeditions")
		"mine":
			gathering = focus
			elapsed = 0.0
			var fx = a.sparks(level, target, "fff9af", 14, 0.18, 1.46)
			fx.lifetime = 0.48
			fx.one_shot = true
			fx.finished.connect(fx.queue_free)
		"clean":
			s.dirt = 0.0
			sound.play("box")
		"puzzle":
			if not g.flag("area" + str(s.world)): world.unlock()
			else: toast("Проход открыт")
		"note":
			if not s.notes.has(s.world): s.notes.append(s.world)
			if s.notes.size() == 3: g.mark("chapter")
			ui.show_page("note", s.world)
		"meet":
			s.met[i] = true
			ui.show_page("meet", i)
		_: ui.show_page(focus.get_slice(":", 0), i)

func start_facility_move(key: String) -> void :
	if not shop or not Facility.keys(s.stage).has(key): return
	ui.close()
	cancel_build()
	build = Facility.layout(s, key)
	build.kind = Facility.LABELS[key]
	ghost = a.group(level)
	shop.preview_facility(ghost, key)
	last_preview = ""
	ui.controls()

func start_build(kind, id = 0):
	if not shop: return
	ui.close()
	cancel_build()
	build = g.rack(id, 0, 0, 0, kind)
	ghost = a.group(level)
	shop.rack_model(ghost, kind)
	a.box(ghost, Vector3(0, 0.06, 0.65), Vector3(0.48, 0.044, 0.48), "ffffff")
	last_preview = ""
	ui.controls()

func cancel_build():
	build = {}
	if is_instance_valid(ghost): ghost.free()
	ghost = null
	if is_node_ready(): ui.controls()

func rotate_build():
	if build.size(): build.dir = (build.dir + 1) % 4

func preview():
	var d = - cam.global_basis.z
	var p = cam.global_position + d * clamp(1.55 / max(0.1, - d.y), 1.2, 3.8)
	build.p = Vector2(p.x, p.z).snapped(Vector2.ONE * 0.25)
	ghost.position = Vector3(build.p.x, 0, build.p.y)
	ghost.rotation.y = build.dir * PI * 0.5
	var key = str(build.p) + str(build.dir) + str(player.position.snapped(Vector3.ONE * 0.2))
	if key == last_preview: return
	last_preview = key
	allowed = tasks.nav.valid(build, Vector2(player.position.x, player.position.z))
	for m in ghost.get_children():
		if m is GeometryInstance3D: m.material_override = a.mat("41fce893" if allowed else "ff636399")
	prompt = ("Можно поставить" if g.settings.touch else "Установить  •  R поворот") if allowed else "Занято или перекрыт проход"

func place():
	if not tasks.nav.valid(build, Vector2(player.position.x, player.position.z)): return toast("Оставьте свободный проход")
	if build.has("facility"):
		var key: String = build.facility
		if not s.get("facility_layout") is Dictionary: s.facility_layout = {}
		s.facility_layout[key] = {"p": build.p, "dir": build.dir}
		cancel_build()
		shop.reposition_facility(key)
		tasks.refresh()
		sound.play("box")
		save_game()
		toast("Перемещено · " + Facility.LABELS[key])
		return
	if build.id:
		var r = g.shelf(build.id)
		r.p = build.p
		r.dir = build.dir
	else:
		if not g.spend(ui.cost[build.kind], "Мебель"): return
		build.id = s.next_id
		s.next_id += 1
		s.shelves.append(build)
	var id = build.id
	cancel_build()
	shop.layout()
	var b = shop.fixtures[id].node
	b.scale.y = 0.25
	create_tween().tween_property(b, "scale:y", 1.0, 0.37).set_trans(Tween.TRANS_BACK)
	tasks.refresh()
	sound.play("box")
	save_game()
