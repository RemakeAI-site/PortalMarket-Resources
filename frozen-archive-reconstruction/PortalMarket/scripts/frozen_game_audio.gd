extends Node3D
## Short original, pre-rendered noise beds and impulses. The game controls
## master volume, so this never alters a global bus or a neighbouring world.
const SOUNDS := "res://scripts/frozen_game_sounds.bin"
const DOOR := Vector3(-15,1.3,2.77)
const HEART := Vector3(18.14,3.8,-7.04)
const VOLUMES := {"chime":-15.5,"hatch":-12.5,"heat":-13.,"valve":-12.,"scan":-12.5,"snow":-15.,"deck":-17.5,"ice":-15.5,"fracture":-14.}
var samples := {}
var beds: Array[Dictionary] = []
var channel: Array[AudioStreamPlayer3D] = []
var gust := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var _audio_index := 0
var _root
var _app
var _sky
var _step := 0.
var _wait := 0.
var _crack := 16.
var _rng := RandomNumberGenerator.new()

func install(controller) -> void:
	name = "FrozenAcoustics"
	_root = controller
	_app = controller.app
	_sky = _app.level.get_node_or_null("FrozenAtmosphere")
	_rng.seed = 48523
	_step = _app.step
	var raw := FileAccess.open(SOUNDS,FileAccess.READ)
	if not raw or raw.get_buffer(4).get_string_from_ascii()!="FRS1":
		push_error("Missing or invalid Frozen Archive audio")
		set_process(false)
		return
	var rate := raw.get_32()
	var count := raw.get_32()
	for i in count:
		var width := raw.get_8()
		var looped := raw.get_8()
		var size := raw.get_32()
		var key := raw.get_buffer(width).get_string_from_ascii()
		var track := AudioStreamWAV.new()
		track.resource_name = "Archive / "+key
		track.format = AudioStreamWAV.FORMAT_16_BITS
		track.mix_rate = rate
		track.data = raw.get_buffer(size)
		if looped:
			track.loop_mode = AudioStreamWAV.LOOP_FORWARD
			track.loop_end = size >> 1
		samples[key] = track
	raw.close()
	for i in 5:
		var player := AudioStreamPlayer3D.new()
		player.max_distance = 13.
		player.unit_size = 2.
		player.max_db = -6.
		add_child(player)
		channel.append(player)
	for b: AudioStreamPlayer in [wind,gust]:
		b.stream = samples.wind if b==wind else samples.squall
		b.volume_db = -57.
		add_child(b)
	_bed("vent",Vector3(-17.7,2.2,-4.13),9.2,-19.5)
	_bed("pump",Vector3(-11.0,1.33,-4.51),5.4,-20.)
	_bed("vent",Vector3(0,3.1,-23.),11.,-20.5)
	_bed("pump",Vector3(2.65,1.2,-20.4),5.5,-18.)
	_bed("pump",Vector3(-8.55,.73,2.1),5.1,-16.)
	_bed("pump",Vector3(8.35,.73,-4.8),5.1,-16.)
	_bed("heart",HEART,10.,-16.)
	var station := controller.world_root.get_node_or_null("PolarStation") as Node3D
	if station and station.has_signal("seal_moving"):
		station.connect("seal_moving",_hatch)
		station.connect("seal_end",_lock)

func _hatch(opening: bool) -> void:
	at("hatch",DOOR,not opening)

func _lock(opened: bool) -> void:
	at("lock",DOOR,not opened)

func _bed(key: String, p: Vector3, distance: float, db: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = samples[key]
	player.max_distance = distance
	player.volume_db = db
	player.unit_size = 3.2
	player.max_db = db+1.6
	player.position = p
	add_child(player)
	beds.append({"player":player,"reach":distance*distance,"key":key})

func at(key: String,p: Vector3,low := false) -> void:
	if not samples.has(key) or not is_inside_tree() or not is_instance_valid(_app.cam): return
	if _app.g.settings.volume <= 0. or _app.cam.global_position.distance_squared_to(p)>152.: return
	var speaker := channel[_audio_index]
	_audio_index = (_audio_index+1) % channel.size()
	speaker.stop()
	speaker.stream = samples[key]
	speaker.position = p
	speaker.volume_db = VOLUMES.get(key,-10.)
	speaker.pitch_scale = _rng.randf_range(.937,1.033)*(.745 if low else 1.)
	speaker.play()

func _loop(voice: AudioStreamPlayer,db: float) -> void:
	voice.volume_db = lerpf(voice.volume_db,db,.31)
	if db < -52. and voice.volume_db < -49.:
		if voice.playing: voice.stop()
	elif not voice.playing: voice.play()

func _process(dt: float) -> void:
	if not _root._local(): return
	var p: Vector3 = _app.cam.global_position
	var in_station := p.x < -9.2 and p.x > -20.8 and p.z < 2.71 and p.z > -5.7
	var in_bank := absf(p.x) < 5.94 and p.z < -15.85 and p.z > -28.35
	var cave := p.x > 11.1 and p.x < 22.0 and p.z < .6 and p.z > -15.8
	var terrain_ice := Vector2(p.x-8.,p.z-7.).length_squared()<6.8
	if _app.active() and _step > .66 and _app.step < _step:
		# The original footstep supplies the thud. Layer just the local surface.
		at("deck" if in_station or in_bank else ("ice" if cave or terrain_ice else "snow"), _app.player.global_position+Vector3.UP*.13)
	_step = _app.step
	_wait -= dt
	if _wait>0.: return
	_wait=.115
	var storm := 0.
	var shelter := .86 if cave else 0.
	if is_instance_valid(_sky):
		storm = clampf(float(_sky.storm),0.,1.)
		shelter = maxf(shelter,clampf(float(_sky.shelter),0.,1.))
	if in_station or in_bank: shelter = maxf(.95,shelter)
	var quiet: bool = not _app.active() or _app.g.settings.volume <= 0.
	_loop(wind, -58. if quiet else -20.5+4.*storm-23.*shelter)
	_loop(gust, -58. if quiet or storm<.07 else -15.+linear_to_db(storm)-30.*shelter)
	for item: Dictionary in beds:
		var speaker: AudioStreamPlayer3D = item.player
		if quiet or p.distance_squared_to(speaker.position)>=item.reach:
			if speaker.playing: speaker.stop()
		else:
			if item.key=="pump": speaker.pitch_scale = .81 if _root.get_meta("balanced",false) else 1.
			if item.key=="heart": speaker.pitch_scale = 1.15 if _root.get_meta("balanced",false) else 1.
			if not speaker.playing: speaker.play()
	if quiet or in_station or in_bank: return
	_crack -= .115
	if _crack<=0.:
		_crack = _rng.randf_range(16.,33.)
		var away := Vector3(_rng.randf_range(-4.,4.),_rng.randf_range(1.,4.),_rng.randf_range(-5.,1.))
		at("fracture",p+away,cave)

func _exit_tree() -> void:
	for player in get_children():
		if player is AudioStreamPlayer3D or player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	samples.clear()
