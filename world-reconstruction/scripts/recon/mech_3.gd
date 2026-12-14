extends RefCounted

## The master and receiver are interchangeable. An attempt runs entirely on
## the saved game clock, never wall time. Neither side operates the main gate.
const SIDES := ["west", "east"]
const WINDOW := 15.0
const BEAT := 2.0

static func spec() -> Dictionary:
	return {
		"title": "Двойной меридиан",
		"intro": "За аркой у дневника найдите мост с маятником. Перед ним по краям латунной шкалы стоят два калибра: западный у обсерватории и восточный у архива.\nЗапустите любой калибр. За 15 игровых секунд пройдите вдоль шкалы и нажмите на второй калибр. Первый постепенно гаснет, второй вспыхивает каждые 2 секунды. Попадать в такт необязательно. Опоздали? Начните с того конца, где стоите.",
		"lock": "area3", "reward": "h1", "accent": Color("ffcd77"),
		"guide_at": Vector3(1.30, 0, 7.15),
		"stations": [
			{"id": "west", "at": Vector3(-6.5, 0, -18.5), "label": "Западный калибр", "form": "dial", "color": Color("62e5d7")},
			{"id": "east", "at": Vector3(6.5, 0, -18.5), "label": "Восточный калибр", "form": "dial", "color": Color("ff9980")}
		]
	}

# An expired attempt is logically idle. Display calls never mutate a save.
static func _left(st: Dictionary, t: float) -> float:
	if st.get("side") not in SIDES: return 0.0
	var started: Variant = st.get("started")
	if not (started is float or started is int): return 0.0
	var age := t - float(started)
	return WINDOW - age if age >= 0.0 and age < WINDOW else 0.0

static func _pulse(left: float) -> float:
	return 0.5 + 0.5 * cos(TAU * (WINDOW - left) / BEAT)

static func _route(side: String, left: float) -> String:
	return "%s · %d с" % ["К архиву" if side == "west" else "К обсерватории", ceili(left)]

static func summary(st: Dictionary, t: float) -> String:
	if st.get("aligned", false): return "Меридианы совпали."
	var left := _left(st, t)
	if left > 0.0: return "Сверьте второй калибр. " + _route(st.side, left)
	if st.has("side"): return "Время вышло. Любой калибр запустит новый отсчёт."
	return "Оба калибра готовы. Отсчёт начнётся при первом нажатии."

static func prompt(id: String, st: Dictionary, t: float) -> String:
	if id not in SIDES: return ""
	if st.get("aligned", false): return "Меридианы совпали"
	var left := _left(st, t)
	if left <= 0.0: return "Заново · 15 с" if st.has("side") else "Запустить · 15 с"
	if id == st.side: return _route(id, left)
	return "%s · %d с" % ["Сверить в такт" if _pulse(left) >= .5 else "Сверить", ceili(left)]

static func act(id: String, st: Dictionary, t: float) -> Dictionary:
	if id not in SIDES or st.get("aligned", false): return {"changed": false, "message": ""}
	var left := _left(st, t)
	if left <= 0.0:
		var cue := "Новый отсчёт" if st.has("side") else "Пуск"
		st["side"] = id
		st["started"] = t
		return {"message": cue + " · " + _route(id, WINDOW), "sound": "pick"}
	if id == st.side:
		return {"changed": false, "message": "Нужен второй калибр · " + _route(id, left)}
	st["aligned"] = true
	return {"complete": true, "message": "Точно в такт! Секунда застыла" if _pulse(left) >= .5 else "Меридианы совпали"}

static func indicator(id: String, st: Dictionary, t: float) -> float:
	if id not in SIDES: return 0.0
	if st.get("aligned", false): return 1.0
	var left := _left(st, t)
	if left <= 0.0: return .12
	return left / WINDOW if id == st.side else .12 + .88 * _pulse(left)
