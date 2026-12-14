extends Node
## Environmental Foley only. Leave the existing music, UI effects and master
## gain alone. Each visit owns its small mono buffers; no global audio cache.
const RATE := 11025
const JOIN := 448
enum { TOUCH, AIR, EVENT, SITE }
const LENGTH := [3859, 41344, 17640, 27562]
# Actual level-space landmark, secondary source, minimum interval in game s.
const SITES := {
	1: [Vector3(-19,1,-2), Vector3(17,4,-1), 8.], # grotto / orchard
	2: [Vector3(19,1,1), Vector3(-19,2,1.3), 9.], # siding / amethyst
	3: [Vector3(-19,2,-1), Vector3(0,5,-18.5), 13.], # pendulum / regulator
	5: [Vector3(-16.8,1,-.3), Vector3(18,2,-1), 12.], # cryopumps / ice ridge
	6: [Vector3(-16.75,2,-.42), Vector3(17.86,2,-.84), 9.], # foundry / yard
	7: [Vector3(13.13,1,1.58), Vector3(-13,6,1.3), 12.], # wreck / lighthouse
	8: [Vector3(18.14,2,-1.73), Vector3(-9,8,-17), 8.], # dynamo / storm
	9: [Vector3(-13.49,1,-25.23), Vector3(14,3,2), 8.], # resin / blossom
	10: [Vector3(-9,1,-17.4), Vector3(-18.53,3,0), 11.], # docking collar / cargo
	11: [Vector3(-13.95,2,-2.81), Vector3(0,5,-25.15), 14.] # court / dome
}
var app
var id := 0
var low := false
var joined := false
var rng := RandomNumberGenerator.new()
var noise := RandomNumberGenerator.new()
var opening := [0.,0.,0.,0.]
var voices := []
var stage := 0
var offset := 0
var pcm := PackedByteArray()
var brown := 0.
var soft := 0.
var level_gain := 0.
var near := 0.
var next_event := 0.
var last_action := -1.
var thunder := -1.
var flashed := false

static func apply(a, world: int, q: int) -> void:
	if not SITES.has(world) or a.level.has_node("FieldAcoustics"): return
	var layer := new()
	layer.name = "FieldAcoustics"
	layer.app = a
	layer.id = world
	layer.low = q == 0
	a.level.add_child(layer)

static func adjust_quality(a, _id: int, q: int) -> void:
	var layer = a.level.get_node_or_null("FieldAcoustics")
	if layer: layer.low = q == 0

func _open() -> void:
	rng.seed = 297193 + 8191 * id
	noise.seed = 962501 + 1193 * id
	for i in 4:
		var voice
		if i == AIR: voice = AudioStreamPlayer.new()
		else:
			voice = AudioStreamPlayer3D.new()
			voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			voice.panning_strength = .72
			voice.position = SITES[id][0 if i == SITE else 1]
		voice.name = ["Contact","Weather","Distance","Landmark"][i]
		voice.bus = &"Master"
		voice.volume_db = -80.
		add_child(voice)
		voices.append(voice)
	if is_instance_valid(app.recon_activity):
		app.recon_activity.action_feedback.connect(_touch)
	next_event = float(app.s.time) + rng.randf_range(3.2, 6.7)

func _process(dt: float) -> void:
	var active: bool = app.playing and not app.switching and app.active() and int(app.s.world) == id and float(app.g.settings.volume) > .00001
	if not active and level_gain <= 0.: return
	# Never render audio on the mount frame or wait on a worker on Web.
	if not joined:
		joined = true
		return
	if voices.is_empty(): _open()
	if active and stage < 4: _slice()
	var t := float(app.s.time)
	var pos: Vector3 = app.cam.global_position
	level_gain = move_toward(level_gain, 1. if active else 0., dt * (1.7 if active else 9.))
	var d := pos.distance_to(SITES[id][0])
	var local := 1. - smoothstep(3.,15.,d)
	near = lerpf(near, local, minf(dt * 5.,1.))
	# Independent gain envelopes prevent the wind / tide and the point source
	# from cycling together. Crossfade away from weather towards the machine.
	var swell := .84 + .1*sin(.63*t + id) + .06*sin(.279*t)
	if id == 7: swell = .73 + .24*cos(TAU * (t - 14.5) / 18.)
	_loop(AIR, .106 * swell * (1. - near*.41),dt)
	_loop(SITE, .143 * near,dt)
	if voices[TOUCH].playing: voices[TOUCH].volume_linear = .28 * level_gain
	if voices[EVENT].playing:
		var far := 1. - smoothstep(4.,54.,pos.distance_to(SITES[id][1]))
		voices[EVENT].volume_linear = (.068 + .133*far) * level_gain
	if not active or not voices[EVENT].stream: return
	if id == 8 and is_instance_valid(app.world.storm_pulse_light):
		var burst: bool = app.world.storm_pulse_light.light_energy > .70
		if burst and not flashed: thunder = t + .65
		flashed = burst
		if thunder < 0. or t < thunder: return
		thunder = -1.
	elif t < next_event: return
	next_event = t + float(SITES[id][2]) + rng.randf_range(.4, 6.)
	if low and (near > .12 or voices[TOUCH].playing): return
	voices[EVENT].pitch_scale = rng.randf_range(.87,1.09)
	voices[EVENT].volume_linear = .10*level_gain
	voices[EVENT].play()

func _loop(i: int, gain: float, dt: float) -> void:
	var voice = voices[i]
	if not voice.stream: return
	opening[i] = minf(1.,opening[i]+dt*1.4)
	voice.volume_linear = gain * level_gain * opening[i]
	if gain * level_gain < .00004:
		opening[i] = 0.
		if voice.playing: voice.stop()
	elif not voice.playing: voice.play()

func _touch(key: String, complete: bool) -> void:
	var t := float(app.s.time)
	if not app.active() or level_gain < .1 or t - last_action < .22 or not voices[TOUCH].stream: return
	if not app.recon_activity.sites.has(key): return
	last_action = t
	var voice: AudioStreamPlayer3D = voices[TOUCH]
	voice.global_position = app.recon_activity.sites[key].body.global_position
	voice.volume_linear = .28 * level_gain
	voice.pitch_scale = 1.15 if complete else .93 + .04 * (absi(key.hash()) % 5)
	voice.play()

func _slice() -> void:
	var end_at := Time.get_ticks_usec() + 470
	var count: int = LENGTH[stage]
	var looped := stage == AIR or stage == SITE
	var stop := count + (JOIN if looped else 0)
	if offset == 0:
		pcm.resize(count*2)
		brown = 0.
		soft = 0.
	while offset < stop:
		var limit := mini(stop, offset+64)
		for i in range(offset,limit):
			var t := float(i)/RATE
			var w := noise.randf_range(-1.,1.)
			soft += .28*(w - soft)
			brown += .041*(soft - brown)
			var sample := _wave(t, brown*3., soft, w-soft)
			if not looped: sample *= minf(1.,i/26.) * smoothstep(0.,.047,float(count-i)/RATE)
			var value := clampf(sample,-.95,.95)*32767.
			# Equal-power splice from the natural continuation into the head.
			if i >= count:
				var k := i-count
				var a := PI*.5*float(k)/JOIN
				value = value*cos(a) + pcm.decode_s16(2*k)*sin(a)
				pcm.encode_s16(2*k,clampi(int(value),-32767,32767))
			else: pcm.encode_s16(2*i,int(value))
		offset = limit
		if Time.get_ticks_usec() >= end_at: return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = pcm
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	voices[stage].stream = wav
	pcm = PackedByteArray()
	offset = 0
	stage += 1

# Pressure, middle band, and fine turbulent noise drive different materials.
# No copies of the music's four-note theme or the existing UI/cash effects.
func _wave(t: float, b: float, m: float, h: float) -> float:
	var p := TAU*t
	match stage:
		AIR:
			match id:
				1: return (m*.53 + h*.14) * (.77 + .22*sin(p*.8 + sin(p*2.)))
				2: return .68*b + .024*sin(81.*p + b)
				3: return .37*b + .14*m + .03*sin(p*321.)*sin(p*.8)
				5: return b*(.49+.15*sin(p*.53)) + m*.24 + .047*sin(373.*p + 13.*sin(p*.8))
				6: return b*.43 + m*.27 + h*(.026+.064*pow(absf(sin(p*.4)),8))
				7: return b*.42 + (.22*m+.16*h)*(.51+.47*sin(p*.267))
				8: return b*.47 + m*.32 + h*.132
				9: return m*.29 + h*.085 + .043*sin(2810.*p + 5.*sin(27.*p))*pow(absf(sin(p*1.6)),8)
				10: return b*.29 + m*.18 + .085*sin(97.*p + .56*sin(p*.8)) + .028*sin(194.*p)
				11: return b*.25 + .042*sin(348.*p)*sin(.534*p) + .036*sin(523.*p + 2.*sin(p*.8))
		SITE:
			match id:
				1: return (.62*m + .32*b + .13*h) * (.9+.08*sin(p*2.4))
				2: return .39*b + (m+sin(152.*p)*.36)*exp(-27.*fmod(t,.3125))
				3: return (.75*m+.32*sin(p*(470. if t<1.25 else 362.))+.16*h)*exp(-35.*fmod(t+.04,.625))
				5: return b*.48 + m*.23 + .08*sin(156.*p)*sin(.8*p)
				6: return (.48*b+.52*m)*(.8+.24*sin(4.*p)) + .13*sin(86.*p+.4*sin(4.*p))
				7: return m*.25 + (.46*b+.22*h)*pow(.5+.5*sin(p*.8),2.)
				8: return .48*m + b*.24 + .135*sin(p*130.+1.8*sin(2.4*p)) + .07*h
				9: return .44*m + (.28*sin(690.*p+7.*sin(8.*p))+h*.16)*exp(-13.*fmod(t+.11,.5))
				10: return b*.41 + .09*sin(147.*p)+m*.33*(.7+.3*sin(3.2*p))
				11: return .32*m + (.16*sin(p*785.)+.08*sin(p*1177.))*pow(absf(sin(p*.4)),3.)
		EVENT:
			match id:
				1: # Two short warbled calls above the trees.
					return .28*sin(p*1830. + 33.*sin(p*3.1)+3.*sin(19.*p))*exp(-33.*absf(t-.16)) + .19*sin(1420.*p+21.*sin(4.2*p))*exp(-21.*absf(t-.42))
				2: return (.31*sin(1341.*p)+.12*sin(2138.*p)+m*.52*exp(-48.*t))*exp(-4.3*t)
				3: return (.21*sin(351.*p)+.19*sin(354.*p)+.12*sin(872.*p))*exp(-2.2*t)
				5: return (m*.56+h*.25)*exp(-19.*t)+(.31*b+.16*sin(912.*p-750.*t*t))*exp(-4.8*t)
				6: return (b*.7+.25*sin(117.*p)+m*.31)*exp(-12.*fmod(t,.31))*exp(-2.*t)
				7: return (.23*sin(124.*p+.5*sin(p*1.7))+.13*sin(248.*p)+.063*m)*sin(1.9635*t)
				8: return (1.18*b + .33*m*exp(-9.*t))*(.62+.26*sin(4.*p)+.10*sin(7.*p))*exp(-1.85*t)
				9: return (.16*sin(218.*p + 12.*sin(p*1.9))+.07*sin(p*434.)+.1*m)*sin(1.9635*t)
				10: return (m*.58+h*.16)*exp(-5.*t)+.24*b*exp(-7.*absf(t-.61))
				11: return (.17*sin(696.*p)+.14*sin(697.*p)+.07*sin(1621.*p))*t*8.*exp(-3.5*t)
		TOUCH:
			match id:
				1, 9: return (.21*sin(p*(886. if id == 1 else 561.)+2.*sin(21.*p))+.21*m)*exp(-14.*t)
				2, 6: return (b*.7+m*.4+.24*sin(p*(162. if id == 2 else 273.)))*exp(-24.*t)
				3, 11: return (.4*h+.29*sin(p*(780. if id == 3 else 1220.)))*exp(-34.*t)
				5, 10: return (m*.62+h*.24)*exp(-14.*t) + .25*b*exp(-51.*absf(t-.118))
				7: return (.26*sin(p*460.+3510.*t*t)+.18*b)*exp(-17.*t)
				8: return (h*.46+.22*sin(70.*p))*exp(-29.*t)
	return 0.
