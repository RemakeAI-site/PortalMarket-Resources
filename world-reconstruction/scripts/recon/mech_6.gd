extends RefCounted

## Медная Пустошь. A separate wash line, not the furnace's timed puzzle.
## Only the regulator and the diverter detents persist. The three readings
## are derived together; six bars on the broken main is NOT a valid sample.
const IDS := ["inlet", "bypass", "receiver"]
const ROUTES := ["прямо", "слив", "обход"]
const DIRECT := 0
const DRAIN := 1
const DETOUR := 2

static func spec() -> Dictionary:
	return {
		"title": "Промывка катализатора",
		"intro": "За аркой поверните налево к двум манометрам. Вентиль I меняет напор, II выбирает ветку. Прямая труба течёт, слив ведёт в отстойник. Обход открывается выше 4 бар и снижает давление на 2 бара.\nДля промывки нужны 6 бар без утечки. Пройдите вдоль медной линии через рельсы к приёмнику III и проверьте напор.",
		"reward": "x6_0", "accent": Color("ffae64"),
		"guide_at": Vector3(-1.42, 0, 6.72),
		"stations": [
			{"id": "inlet", "at": Vector3(-11.55, 0, -5.80), "label": "I · Напор", "form": "valve", "color": Color("75d7c3")},
			{"id": "bypass", "at": Vector3(-9.45, 0, -5.80), "label": "II · Развилка", "form": "valve", "color": Color("ff8650")},
			{"id": "receiver", "at": Vector3(13.55, 0, -3.95), "label": "III · Приёмник", "form": "dial", "color": Color("8bebdf"), "claim": true}
		]
	}

# JSON reloads integers as floats. A malformed setting falls back to its
# own starting position; it must never accidentally unlock the receiver.
static func _settings(st: Dictionary) -> Vector2i:
	var p: Variant = st.get("inlet", 0)
	var r: Variant = st.get("bypass", DIRECT)
	var detents := Vector2i.ZERO
	if (p is int or p is float) and (p == 4 or p == 8 or p == 12): detents.x = int(p)
	if (r is int or r is float) and (r == DRAIN or r == DETOUR): detents.y = int(r)
	return detents

static func _gauges(v: Vector2i) -> Vector3i:
	var p := v.x
	match v.y:
		DIRECT:
			# The cracked joint bleeds half the pressure before the branch gauge.
			var leak := int(p * .5)
			return Vector3i(p, leak, leak)
		DRAIN:
			return Vector3i(p, 0, 0)
		_:
			# The check valve holds back low pressure. Once open, each
			# section of the longer route drops one bar.
			return Vector3i(p, p, 0) if p <= 4 else Vector3i(p, p - 1, p - 2)

static func _ready_to_flush(v: Vector2i, g: Vector3i) -> bool:
	return v.y == DETOUR and g.z == 6

static func _diagnosis(v: Vector2i, g: Vector3i) -> String:
	if not g.x: return "Ветка: %s · откройте вентиль I слева" % ROUTES[v.y]
	if v.y == DIRECT: return "Труба течёт · II → обход"
	if v.y == DRAIN: return "Вода уходит в слив · II → обход"
	if not g.z: return "Клапан закрыт · I → 8 бар"
	if g.z > 6: return "Избыток давления · I → 8 бар"
	return "Без утечки · по медной линии к III"

static func _report(v: Vector2i, g: Vector3i) -> String:
	return "I: %d · II: %d · III: %d бар · %s" % [g.x, g.y, g.z, _diagnosis(v, g)]

static func summary(st: Dictionary, _t: float) -> String:
	var v := _settings(st)
	var g := _gauges(v)
	var route := "Ветка: %s. " % ROUTES[v.y] if g.x else ""
	return route + "Давление в барах: I: %d · II: %d · III: %d.\n%s" % [g.x, g.y, g.z, _diagnosis(v, g)]

static func prompt(id: String, st: Dictionary, _t: float) -> String:
	if id not in IDS: return ""
	var v := _settings(st)
	var g := _gauges(v)
	if _ready_to_flush(v, g):
		return "Промыть · 6 бар" if id == "receiver" else "6 бар · к приёмнику III"
	if id == "inlet": return "Напор: %d → %d бар" % [v.x, (v.x + 4) % 16]
	if id == "bypass": return "%s → %s" % [ROUTES[v.y].capitalize(), ROUTES[(v.y + 1) % 3]]
	return "Течь · проверить" if g.z == 6 else "Проверить · %d/6 бар" % g.z

static func act(id: String, st: Dictionary, _t: float) -> Dictionary:
	if id not in IDS: return {"changed": false, "message": ""}
	var v := _settings(st)
	var g := _gauges(v)
	if id == "receiver":
		if _ready_to_flush(v, g):
			return {"complete": true, "message": "Катализатор промыт · 6 бар без утечки"}
		return {"changed": false, "sound": "box", "message": _report(v, g)}
	# Extra taps on either western valve cannot undo the correct setup.
	if _ready_to_flush(v, g): return {"changed": false, "message": _report(v, g)}
	if id == "inlet":
		v.x = (v.x + 4) % 16
		st[id] = v.x
	else:
		v.y = (v.y + 1) % 3
		st[id] = v.y
	g = _gauges(v)
	return {"message": _report(v, g), "sound": "pick" if _ready_to_flush(v, g) else "door"}

static func indicator(id: String, st: Dictionary, _t: float) -> float:
	# PressureNeedle0/1/2 correspond to IDS. One tick per bar, 12 ticks.
	var i := IDS.find(id)
	return float(_gauges(_settings(st))[i]) / 12.0 if i >= 0 else 0.0
