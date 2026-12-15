extends RefCounted

## Independent tide staffs. The harbour clock, not the time since entering
## the map, determines when readings are legal. Only the readings persist.
const PERIOD := 18.0
const LOW_END := 11.0
const STAFFS := ["beacon", "ivolga"]

static func spec() -> Dictionary:
	return {
		"title": "Карта малой воды",
		"intro": "Встаньте спиной к порталу. Левый настил ведёт к маяку, а правый выводит к «Иволге». На отливе снимите показания реек на обоих причалах.\nОтлив длится 11 с, прилив 7 с. Начните с любой стороны. Замеры сохраняются, можно дождаться следующего отлива.\nПеред входом в старую таможню слева от центральной дороги сверьте замеры на карте. Там ждать отлива не нужно.",
		"reward": "x7_0", "accent": Color("58ebea"),
		"guide_at": Vector3(-4.2, 0, 10.1),
		"stations": [
			{"id": "beacon", "at": Vector3(-12.93, 0, 5.57), "label": "Рейка · Маяк", "form": "dial"},
			{"id": "ivolga", "at": Vector3(13.13, 0, 5.62), "label": "Рейка · «Иволга»", "form": "dial"},
			{"id": "chart", "at": Vector3(-7.68, 0, -2.48), "label": "Карта отмелей", "form": "cache", "color": Color("ffcd80"), "claim": true}
		]
	}

# Nominal tide in centimetres, using the original update_harbor target
# before its frame-rate-dependent visual smoothing. Never move the water.
static func _height(phase: float) -> int:
	return roundi(2.2 + 35.0 * smoothstep(9.1, 13.2, phase) * (1.0 - smoothstep(15.0, PERIOD, phase)))

static func _read(st: Dictionary, id: String) -> int:
	var v: Variant = st.get(id, 0)
	if (v is int or v is float) and v >= 2 and v <= 18 and int(v) == v: return int(v)
	return 0

static func _tide(phase: float) -> String:
	if phase < LOW_END: return "Отлив %d с" % ceili(LOW_END - phase)
	return "Прилив · до отлива %d с" % ceili(PERIOD - phase)

static func _route(west: int, east: int) -> String:
	if not west and not east: return "0/2 · маяк и «Иволга»"
	if not west: return "1/2 · к маяку"
	if not east: return "1/2 · к «Иволге»"
	return "2/2 · карта у таможни"

static func _mark(cm: int) -> String:
	return "%d см" % cm if cm else "нет замера"

static func summary(st: Dictionary, t: float) -> String:
	var west := _read(st, "beacon")
	var east := _read(st, "ivolga")
	return "%s. Маяк: %s. «Иволга»: %s.\n%s" % [_tide(fposmod(t, PERIOD)), _mark(west), _mark(east), _route(west, east)]

static func prompt(id: String, st: Dictionary, t: float) -> String:
	if id != "chart" and id not in STAFFS: return ""
	var west := _read(st, "beacon")
	var east := _read(st, "ivolga")
	if id == "chart":
		return "Сверить %d и %d см" % [west, east] if west and east else _route(west, east)
	if _read(st, id): return _route(west, east)
	var phase := fposmod(t, PERIOD)
	return _tide(phase) + (" · замерить" if phase < LOW_END else "")

static func act(id: String, st: Dictionary, t: float) -> Dictionary:
	if id != "chart" and id not in STAFFS: return {"changed": false, "message": ""}
	var west := _read(st, "beacon")
	var east := _read(st, "ivolga")
	if id == "chart":
		if not west or not east: return {"changed": false, "message": _route(west, east)}
		var comparison := "Обе отметки на уровне %d см" % west
		if west > east: comparison = "У маяка вода была выше на %d см" % (west - east)
		if east > west: comparison = "У «Иволги» вода была выше на %d см" % (east - west)
		return {"complete": true, "message": comparison}
	var previous := _read(st, id)
	if previous:
		return {"changed": false, "message": "Записано: %d см · " % previous + _route(west, east)}
	var phase := fposmod(t, PERIOD)
	if phase >= LOW_END:
		return {"changed": false, "message": _tide(phase) + (". Первый замер сохранён." if west or east else ". Попробуйте снова.")}
	var cm := _height(phase)
	st[id] = cm
	return {"sound": "pick", "message": "Уровень: %d см · " % cm + _route(_read(st, "beacon"), _read(st, "ivolga"))}

static func indicator(id: String, st: Dictionary, t: float) -> float:
	if id == "chart":
		return 0.5 * (int(_read(st, "beacon") > 0) + int(_read(st, "ivolga") > 0))
	if id not in STAFFS: return 0.0
	if _read(st, id): return 0.45
	# Bright while readable, dim while submerged. Both ends of the window
	# are signalled by a step; a slow ramp avoids flashing in reduced motion.
	var phase := fposmod(t, PERIOD)
	if phase < LOW_END: return lerpf(1.0, 0.73, phase / LOW_END)
	return lerpf(0.04, 0.29, (phase - LOW_END) / (PERIOD - LOW_END))
