extends RefCounted

## Each lantern has a 3-beat clock. Only its beat is saved: walking away,
## opening the journal or resuming a save cannot spoil a good adjustment.
const KEYS := ["dew", "leaf", "honey"]
const NAMES := ["Роса", "Лист", "Мёд"]
const WAVES := [Vector3i(1, 2, 3), Vector3i(2, 3, 1), Vector3i(3, 1, 2)]
const PERIOD := 5.4

static func spec() -> Dictionary:
	return {
		"title": "Цветочный звон",
		"intro": "От развилки идите направо, к Саду фонарей. Подсветите тропу для мотыльков: пусть вспышки бегут по кругу от Росы к Листу, затем к Мёду и снова к Росе.\nКаждое нажатие сдвигает вспышку на один такт: 1 → 2 → 3 → 1. Начать можно с любого цветка. Ловить момент не нужно.",
		"accent": Color("88e5bd"), "reward": "l0",
		"guide_at": Vector3(1.30, 0, 7.15),
		"stations": [
			{"id": "dew", "at": Vector3(10.65, 0, 3.35), "label": "Роса", "form": "lens", "color": Color("7ae4f2")},
			{"id": "leaf", "at": Vector3(14.3, 0, -.65), "label": "Лист", "form": "dial", "color": Color("b1e36c")},
			{"id": "honey", "at": Vector3(18.45, 0, 1.35), "label": "Мёд", "form": "sigil", "color": Color("ffc055")}
		]
	}

static func _beats(st: Dictionary) -> Vector3i:
	var p := Vector3i.ZERO
	for i in 3:
		var v: Variant = st.get(KEYS[i], 0)
		if v is float or v is int:
			p[i] = clampi(int(v), 0, 3)
	return p

# The guide suggests a closest solution, not a required switch sequence.
# Zero is an unlit lantern, not beat 3. The first press always gives beat 1.
static func _nearest(p: Vector3i) -> Vector3i:
	var best := Vector3i.ZERO
	var cost := 10
	for wave: Vector3i in WAVES:
		var steps := 0
		for i in 3:
			steps += wave[i] if p[i] == 0 else posmod(wave[i] - p[i], 3)
		if steps < cost:
			cost = steps
			best = wave
	return best

static func _readout(p: Vector3i) -> String:
	var marks := ["–", "1", "2", "3"]
	return "Роса %s · Лист %s · Мёд %s" % [marks[p.x], marks[p.y], marks[p.z]]

static func summary(st: Dictionary, _t: float) -> String:
	var p := _beats(st)
	if p in WAVES: return "Световая тропа восстановлена."
	return _readout(p) + "\nБлижайшая волна: " + _readout(_nearest(p)) + "."

static func prompt(id: String, st: Dictionary, _t: float) -> String:
	var i := KEYS.find(id)
	if i < 0: return ""
	var p := _beats(st)
	if p in WAVES: return "Тропа зажглась"
	var target := _nearest(p)[i]
	if p[i] == target: return "Такт %d верен · сменить?" % target
	if not p[i]: return "Зажечь · нужен такт %d" % target
	return "%d → %d · нужен такт %d" % [p[i], p[i] % 3 + 1, target]

static func act(id: String, st: Dictionary, _t: float) -> Dictionary:
	var i := KEYS.find(id)
	if i < 0: return {"changed": false, "message": ""}
	var p := _beats(st)
	if p in WAVES: return {"changed": false, "message": "Тропа уже светится"}
	p[i] = p[i] % 3 + 1
	st[id] = p[i]
	if p in WAVES:
		return {"complete": true, "message": "Мотыльки нашли дорогу к цветам"}
	var target := _nearest(p)
	var cue := _readout(p)
	if p.x and p.y and p.z:
		var fault := "Вспышки совпали" if p.x == p.y or p.x == p.z or p.y == p.z else "Волна идёт назад"
		cue = "%s: %d·%d·%d" % [fault, p.x, p.y, p.z]
	# Finish this lantern before suggesting another trip across the path.
	var next := i
	while p[next] == target[next]:
		next = (next + 1) % 3
	return {"message": "%s · %s → такт %d" % [cue, NAMES[next], target[next]], "sound": "ui" if next == i else "pick"}

static func indicator(id: String, st: Dictionary, t: float) -> float:
	var i := KEYS.find(id)
	if i < 0: return 0.0
	var p := _beats(st)
	if p in WAVES: return 1.0
	if not p[i]: return 0.0
	# Smooth, broad peaks, 1.8 seconds apart. No gameplay timing dependency.
	var wave := 0.5 + 0.5 * cos(TAU * (fposmod(t, PERIOD) / PERIOD - (p[i] - 1) / 3.0))
	return 0.12 + 0.88 * wave * wave
