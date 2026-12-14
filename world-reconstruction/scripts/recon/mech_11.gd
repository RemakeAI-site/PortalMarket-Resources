extends RefCounted

## Each coordinate occurs twice. Only their intersection identifies one
## portal. The sweep moves along one axis at a time around this chart.
const SIGHTS := [Vector2i(42, 16), Vector2i(68, 16), Vector2i(68, 31), Vector2i(42, 31)]
const TAGS := ["Киль", "Лира", "Перо", "Шов"]
const STEP := 4.0
const STATIONS := ["west", "east", "scope"]

static func spec() -> Dictionary:
	return {
		"title": "Координаты чужого портала",
		"intro": "От звёздной мозаики идите по боковым дорожкам. Слева измерьте азимут, справа высоту. Начать можно с любой стороны.\nЗа большой аркой слева включите телескоп. Он меняет цель каждые 4 секунды. Первое число в окуляре — азимут, второе — высота. Когда совпадут оба, нажмите ещё раз. Если пропустите цель, она вернётся.",
		"reward": "x11_0", "accent": Color("ffdb91"),
		"guide_at": Vector3(-3.9, 0, 9.45),
		"stations": [
			{"id":"west", "at":Vector3(-15.3, 0, 1.75), "label":"Азимут · Запад", "form":"dial", "color":Color("9ee8fa")},
			{"id":"east", "at":Vector3(16.95, 0, 1.6), "label":"Высота · Восток", "form":"lens", "color":Color("efc7ff")},
			{"id":"scope", "at":Vector3(-3.9, 0, -6.95), "label":"Телескоп", "form":"dial", "claim":true}
		]
	}

static func _integer(st: Dictionary, id: String) -> int:
	var v: Variant = st.get(id)
	if (v is int or v is float) and v >= 0 and v <= 68 and v == int(v): return int(v)
	return -1

static func _reading(st: Dictionary, id: String) -> int:
	var value := _integer(st, id)
	if id == "west" and value in [42, 68]: return int(value)
	if id == "east" and value in [16, 31]: return int(value)
	return 0

static func _target(st: Dictionary) -> int:
	return SIGHTS.find(Vector2i(_reading(st, "west"), _reading(st, "east")))

static func _pair(i: int) -> String:
	return "%d°/%d°" % [SIGHTS[i].x, SIGHTS[i].y]

static func _route(st: Dictionary) -> String:
	if not _reading(st, "west"):
		return "Азимут слева от мозаики" if _reading(st, "east") else "К приборам по бокам мозаики"
	if not _reading(st, "east"): return "Высота справа от мозаики"
	return "Телескоп слева за аркой"

static func _sight(st: Dictionary, t: float) -> int:
	var start: Variant = st.get("start")
	if not (start is int or start is float) or not is_finite(start) or start < 0 or start > t: return -1
	var home := _integer(st, "home")
	if home < 0 or home >= SIGHTS.size(): return -1
	return (int(home) + int(fposmod(t - start, STEP * 4.0) / STEP)) % 4

static func summary(st: Dictionary, t: float) -> String:
	var az := _reading(st, "west")
	var alt := _reading(st, "east")
	var target := _target(st)
	if target < 0:
		if az: return "Азимут: %d°. " % az + _route(st) + "."
		if alt: return "Высота: %d°. " % alt + _route(st) + "."
		return _route(st) + "."
	var report := "Азимут %d°, высота %d°. " % [az, alt]
	if _sight(st, t) < 0: return report + _route(st) + "."
	return report + "Ищите метку «%s»." % TAGS[target] if _integer(st, "hints") == 2 else report + "Сравните обе координаты в окуляре."

static func prompt(id: String, st: Dictionary, t: float) -> String:
	if id not in STATIONS: return ""
	if id != "scope":
		if _reading(st, id): return _route(st)
		return "Измерить азимут" if id == "west" else "Измерить высоту"
	var target := _target(st)
	if target < 0: return _route(st)
	var index := _sight(st, t)
	if index < 0: return "Начать поиск · " + _pair(target)
	if _integer(st, "hints") == 2:
		if index == target: return "Снять метку «%s» · %s" % [TAGS[index], _pair(index)]
		return "%s %s · ждите «%s»" % [TAGS[index], _pair(index), TAGS[target]]
	return "%s %s · цель %s" % [TAGS[index], _pair(index), _pair(target)]

static func act(id: String, st: Dictionary, t: float) -> Dictionary:
	if id not in STATIONS or not is_finite(t) or t < 0: return {"changed":false, "message":""}
	if id != "scope":
		var old := _reading(st, id)
		if old: return {"changed":false, "message":"Записано: %d° · " % old + _route(st)}
		# Independent periods. A reading freezes on the photographic plate:
		# travel, retries and reopening the save never re-roll either angle.
		if id == "west": st[id] = 42 if fposmod(t, 26.0) < 13.0 else 68
		else: st[id] = 16 if fposmod(t, 34.0) < 17.0 else 31
		var goal := _target(st)
		if goal < 0:
			var title := "Азимут" if id == "west" else "Высота"
			return {"message":"%s %d° · " % [title, st[id]] + _route(st), "sound":"pick"}
		st["plate"] = t
		st.erase("home")
		st.erase("start")
		st.erase("hints")
		return {"message":"Цель %s · " % _pair(goal) + _route(st), "sound":"pick"}
	var target := _target(st)
	if target < 0: return {"message":_route(st), "changed":false}
	var index := _sight(st, t)
	if index < 0:
		# The unpowered mount drifts while walking back from the last
		# measurement. Quantize on start so the first view always lasts 4 s.
		var plate: Variant = st.get("plate")
		var drift := 2
		if (plate is int or plate is float) and plate >= 0 and plate <= t:
			drift = int(fposmod(t - plate, STEP * 4.0) / STEP)
		st["home"] = posmod(target - drift, 4)
		st["start"] = t
		return {"message":"Снимите метку, когда увидите %s" % _pair(target)}
	if index == target:
		return {"complete":true, "message":"Портал «%s» найден: %s" % [TAGS[index], _pair(index)]}
	# A wrong exposure never discards the readings or rewinds the sweep.
	if _integer(st, "hints") in [1, 2]:
		var changed: bool = _integer(st, "hints") != 2
		st["hints"] = 2
		return {"changed":changed, "message":"Дождитесь метки «%s» и нажмите ещё раз" % TAGS[target]}
	st["hints"] = 1
	var why := "Оба угла неверны"
	if SIGHTS[index].x == SIGHTS[target].x: why = "Проверьте высоту"
	elif SIGHTS[index].y == SIGHTS[target].y: why = "Проверьте азимут"
	return {"message":why + " · нужна пара " + _pair(target)}

static func indicator(id: String, st: Dictionary, t: float) -> float:
	if id not in STATIONS: return 0.0
	if id != "scope": return 0.42 if _reading(st, id) else 0.80
	var target := _target(st)
	if target < 0: return 0.28 if _reading(st, "east") or _reading(st, "west") else 0.07
	var index := _sight(st, t)
	if index < 0: return 0.76
	if target == index: return 1.0
	return 0.42 if SIGHTS[index].x == SIGHTS[target].x or SIGHTS[index].y == SIGHTS[target].y else 0.08
