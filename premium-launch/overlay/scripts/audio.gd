extends Node

# Unchanged pitches, lengths and gain. Synthesise only sounds that are used;
# in particular, never generate nine effects and a four-second bed in _ready.
const RATE := 16000
const LOOPS := 4
const SAMPLES := LOOPS * RATE
const EFFECTS := {
	"ui": [[498, 740], 0.115, 0.12, 0.0],
	"cash": [[659, 831, 988, 1318], 0.63, 0.32, 0.0],
	"bell": [[990, 740], 0.55, 0.18, 0.0],
	"step": [[77], 0.13, 0.14, 0.56],
	"box": [[112, 81], 0.24, 0.26, 0.24],
	"mine": [[128, 1314, 830], 0.41, 0.29, 0.26],
	"portal": [[146, 220, 294, 440, 587, 880], 1.29, 0.31, 0.06],
	"pick": [[440, 660, 880], 0.43, 0.29, 0.0],
	"door": [[64, 74, 60], 0.46, 0.21, 0.45]
}
const THEMES := [[196, 293.66, 369.99, 493.88], [261.63, 392, 493.88, 587.33], [146.83, 220, 329.63, 440], [174.61, 261.63, 349.23, 523.25], [], [104, 156, 234, 312], [110, 164, 218, 329], [123, 185, 246, 369], [130, 195, 292, 389], [156, 234, 312, 391], [98, 196, 293, 440], [174, 261, 392, 587]]

var fx: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var bed := AudioStreamPlayer.new()
var last := 0
var world := -1
var _loops: Dictionary = {}
var _pcm := PackedByteArray()
var _cycles := PackedFloat64Array()
var _offset := 0
var _noise := RandomNumberGenerator.new()

func _ready() -> void:
	set_process(false)
	for i in 7:
		var b := AudioStreamPlayer.new()
		add_child(b)
		players.append(b)
	add_child(bed)

func _stream(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = SAMPLES
	return stream

func _effect(notes: Array, duration: float, volume: float, noise: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var n := int(duration * RATE)
	data.resize(n * 2)
	for i in n:
		var t := float(i) / n
		var u := t * notes.size()
		var f := float(notes[mini(int(u), notes.size() - 1)])
		var phase := fmod(u, 1.0)
		var grain := _noise.randf_range(-noise, noise) if noise > 0 else 0.0
		var wave := (sin(TAU * t * f * duration) * (0.83 - noise) + grain) * minf(1.0, phase * 16) * pow(1.0 - phase, 1.6)
		data.encode_s16(i * 2, int(wave * volume * 32000))
	return _stream(data, false)

func ambience(i: int) -> void:
	if i == world: return
	bed.stop()
	world = i
	_offset = 0
	set_process(false)
	if i < 0:
		bed.stream = null
		return
	if _loops.has(i):
		bed.stream = _loops[i]
		bed.play()
		return
	_pcm.resize(SAMPLES * 2)
	_cycles.resize(4)
	for j in 4:
		_cycles[j] = TAU * roundf(float(THEMES[i][j]) * LOOPS)
	set_process(true)

func _process(_dt: float) -> void:
	# Bounded chunks work in the non-threaded Web template. A destination
	# change resets _offset, so stale work cannot start the previous music.
	var budget := Time.get_ticks_usec() + 1250
	while _offset < SAMPLES:
		var end := mini(SAMPLES, _offset + 128)
		for i in range(_offset, end):
			var t := float(i) / SAMPLES
			var wave := 0.0
			for j in 4:
				wave += sin(_cycles[j] * t) * (0.5 - 0.5 * cos(TAU * t * (j + 1))) * 0.21
			_pcm.encode_s16(i * 2, int(wave * 0.067 * 32000))
		_offset = end
		if Time.get_ticks_usec() >= budget: return
	set_process(false)
	_loops[world] = _stream(_pcm, true)
	_pcm = PackedByteArray()
	bed.stream = _loops[world]
	bed.play()

func play(key: String) -> void:
	if not EFFECTS.has(key): return
	if key == "ui" and world < 0: ambience(0)
	if not fx.has(key):
		var params: Array = EFFECTS[key]
		fx[key] = _effect(params[0], params[1], params[2], params[3])
	var p := players[last % players.size()]
	p.stream = fx[key]
	p.pitch_scale = randf_range(0.94, 1.05)
	p.play()
	last += 1

func _exit_tree() -> void:
	for p in players:
		p.stop()
		p.stream = null
	bed.stop()
	bed.stream = null
