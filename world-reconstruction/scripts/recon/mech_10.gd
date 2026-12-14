extends RefCounted

## Шлюз 02. The course wheel also trims the nose DOWN by one degree per
## detent. A separate fine elevator trims it UP by two. Only the two wheel
## positions persist. The joint capture window, not a click sequence or a
## timer, controls the latch. A latched pair cannot be spoiled by an extra tap.
const COURSE_STOPS := 6
const PITCH_STOPS := 7
const COURSE_LIMIT := 2
const PITCH_LIMIT := 1

static func spec() -> Dictionary:
	return {
		"title": "Стыковка «Ласточки»",
		"intro": "За открытым шлюзом держитесь левее. У шаттла три пульта с золотыми кольцами на полу.\nКаждый шаг левого маховика меняет курс на +4° и опускает нос на 1°. Правый поднимает нос на 2°, не меняя курса. После последнего деления маховик возвращается в начало шкалы.\nСведите отклонения к нулю: курс в пределах ±2°, тангаж (наклон носа) ±1°. Подтвердите стыковку на дальнем пульте.",
		"reward": "x10_0", "accent": Color("a6e2d2"), "requires_open": true,
		"guide_at": Vector3(-1.42, 0, 6.72),
		"stations": [
			{"id":"course", "at":Vector3(-9, 0, -17.4), "label":"Курс · шаг 4°", "form":"dial", "color":Color("ffb365")},
			{"id":"pitch", "at":Vector3(-6, 0, -17.4), "label":"Тангаж · шаг 2°", "form":"dial"},
			{"id":"dock", "at":Vector3(-7.5, 0, -20.0), "label":"Стыковка", "form":"lever", "color":Color("ffe2a5"), "claim":true}
		]
	}

static func _detent(pos: Variant, stops: int) -> int:
	# JSON may restore a valid detent as a float. Bad data zeroes only its
	# own wheel; no out-of-range or fractional setting may pass the check.
	if (pos is int or pos is float) and pos >= 0 and pos < stops and pos == int(pos):
		return int(pos)
	return 0

static func _wheels(st: Dictionary) -> Vector2i:
	return Vector2i(_detent(st.get("course", 0), COURSE_STOPS), _detent(st.get("pitch", 0), PITCH_STOPS))

static func _angles(wheels: Vector2i) -> Vector2i:
	return Vector2i(-10 + 4 * wheels.x, -4 - wheels.x + 2 * wheels.y)

# Signed course and pitch errors in degrees, also usable by visual scopes.
static func angles(st: Dictionary) -> Vector2i:
	return _angles(_wheels(st))

static func _next(id: String, wheels: Vector2i) -> Vector2i:
	if id == "course": wheels.x = (wheels.x + 1) % COURSE_STOPS
	else: wheels.y = (wheels.y + 1) % PITCH_STOPS
	return wheels

static func _aligned(a: Vector2i) -> bool:
	return absi(a.x) <= COURSE_LIMIT and absi(a.y) <= PITCH_LIMIT

static func _deg(value: int) -> String:
	if value == 0: return "0°"
	return ("+" if value > 0 else "−") + str(absi(value)) + "°"

static func _report(a: Vector2i) -> String:
	var report := "Курс %s · тангаж %s · " % [_deg(a.x), _deg(a.y)]
	if absi(a.x) > COURSE_LIMIT: return report + "левый пульт: цель ±2°"
	if absi(a.y) > PITCH_LIMIT: return report + "правый пульт: цель ±1°"
	return report + "к пульту «Стыковка»"

static func summary(st: Dictionary, _t: float) -> String:
	return _report(angles(st))

static func prompt(id: String, st: Dictionary, _t: float) -> String:
	if id not in ["course", "pitch", "dock"]: return ""
	var wheels := _wheels(st)
	var a := _angles(wheels)
	if _aligned(a):
		return "Состыковать «Ласточку»" if id == "dock" else "В допуске · к стыковке"
	if id == "dock": return "Сверить оси · %s / %s" % [_deg(a.x), _deg(a.y)]
	var after := _angles(_next(id, wheels))
	if id == "course":
		if after.x < a.x: return "Курс +10° → −10° · нос +5°"
		return "Курс %s → %s · цель ±2°" % [_deg(a.x), _deg(after.x)]
	return "Тангаж %s → %s · цель ±1°" % [_deg(a.y), _deg(after.y)]

static func act(id: String, st: Dictionary, _t: float) -> Dictionary:
	if id not in ["course", "pitch", "dock"]: return {"changed":false, "message":""}
	var wheels := _wheels(st)
	var a := _angles(wheels)
	if _aligned(a):
		if id == "dock": return {"complete":true, "message":"«Ласточка» пристыкована"}
		return {"changed":false, "message":_report(a)}
	if id == "dock": return {"changed":false, "sound":"box", "message":_report(a)}
	wheels = _next(id, wheels)
	st[id] = wheels.x if id == "course" else wheels.y
	a = _angles(wheels)
	return {"message":_report(a), "sound":"pick" if _aligned(a) else "door"}

static func indicator(id: String, st: Dictionary, _t: float) -> float:
	var a := angles(st)
	# Scale proximity outside the capture window; both lamps must read full
	# before the shared docking lever does. Guidance is also explicit in text.
	var course := 1.0 - maxi(0, absi(a.x) - COURSE_LIMIT) / 8.0
	var pitch := 1.0 - maxi(0, absi(a.y) - PITCH_LIMIT) / 8.0
	match id:
		"course": return course
		"pitch": return pitch
		"dock": return (course + pitch) * .5
		_: return 0.0
