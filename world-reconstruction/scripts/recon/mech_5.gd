extends RefCounted

# A heat exchanger redistributes energy; the thermostat changes the mean.
# Each wheel reverses at its end stops: 0 1 2 3 4 3 2 1. Save only its
# detent, never duplicate the derived temperatures or persist a countdown.
const WHEELS := ["flow", "heat"]
const GOAL := -10
const STOP := 4
const PERIOD := 2 * STOP

static func spec() -> Dictionary:
	return {
		"title": "Тепловой индекс архива",
		"intro": "Чтобы прочитать индекс на линзе, доведите оба контура до −10 °C.\nСлева, по пути к капсулам, «Переток» переносит 1° между А и Б. Справа, за домиком «Кордон 01», «Термостат» меняет обе температуры на 1°.\nНачните с любого прибора. Проскочили цель? Нажимайте дальше: на краю шкалы прибор сам меняет направление.",
		"accent": Color("95e6ff"),
		"reward": "x5_0",
		"guide_at": Vector3(-1.15, 0, 6.35),
		"stations": [
			{"id": "flow", "at": Vector3(-8.55, 0, 2.1), "label": "Переток · цель −10°", "form": "valve"},
			{"id": "heat", "at": Vector3(8.35, 0, -4.8), "label": "Термостат · цель −10°", "form": "lever", "color": Color("ffb55d")}
		]
	}

static func _detent(st: Dictionary, id: String) -> int:
	var v: Variant = st.get(id, 0)
	if (v is int or v is float) and v >= 0 and v < PERIOD and v == int(v):
		return int(v)
	return 0

static func _setting(n: int) -> int:
	return mini(n, PERIOD - n)

static func _temperatures(st: Dictionary) -> Vector2i:
	var flow := _setting(_detent(st, "flow"))
	var heat := _setting(_detent(st, "heat"))
	return Vector2i(-15 + heat + flow, -9 + heat - flow)

static func _read(p: Vector2i) -> String:
	return "А −%d° Б −%d°" % [-p.x, -p.y]

static func _mean(p: Vector2i) -> int:
	return roundi((p.x + p.y) * 0.5)

static func _solved(p: Vector2i) -> bool:
	return p.x == GOAL and p.y == GOAL

# The two errors are orthogonal; one wheel can never undo the other.
static func _error(id: String, p: Vector2i) -> int:
	return absi(p.x - p.y) if id == "flow" else absi(p.x + p.y - 2 * GOAL)

static func summary(st: Dictionary, _t: float) -> String:
	var p := _temperatures(st)
	if _solved(p): return "Оба контура на −10 °C. Индекс восстановлен."
	var cue := "Перетоком выровняйте показания, термостатом доведите среднее до −10°."
	if p.x == p.y: cue = "Показания равны. Остался термостат за домиком."
	elif p.x + p.y == 2 * GOAL: cue = "Среднее в норме. Выровняйте показания у капсул."
	return "%s · среднее −%d°\n%s" % [_read(p), -_mean(p), cue]

static func prompt(id: String, st: Dictionary, _t: float) -> String:
	if id not in WHEELS: return ""
	var p := _temperatures(st)
	if _solved(p): return "Индекс восстановлен"
	var increasing := _detent(st, id) < STOP
	var next := "Б→А 1°" if increasing else "А→Б 1°"
	if id == "heat": next = "оба +1°" if increasing else "оба −1°"
	if _error(id, p) == 0: next = "верно"
	return _read(p) + " · " + next

static func act(id: String, st: Dictionary, _t: float) -> Dictionary:
	if id not in WHEELS: return {"changed": false, "message": ""}
	var p := _temperatures(st)
	if _solved(p): return {"changed": false, "message": "Индекс уже восстановлен"}
	var n := (_detent(st, id) + 1) % PERIOD
	var before := _error(id, p)
	st[id] = n
	p = _temperatures(st)
	if _solved(p):
		return {"complete": true, "message": "Оба контура −10° · индекс восстановлен"}
	var after := _error(id, p)
	var read := _read(p) + " · "
	if after == 0:
		var where := "к термостату за домиком" if id == "flow" else "к перетоку у капсул"
		return {"message": read + where, "sound": "pick"}
	if n == 0 or n == STOP:
		return {"message": read + "край шкалы, ход изменился", "sound": "box"}
	if after > before:
		return {"message": read + "перебор, продолжайте до разворота", "sound": "box"}
	var cue := "разница %d°" % after if id == "flow" else "среднее −%d°" % -_mean(p)
	return {"message": read + cue + " · цель −10°"}

static func indicator(id: String, st: Dictionary, _t: float) -> float:
	if id not in WHEELS: return 0.0
	return 1.0 / (1.0 + 0.5 * _error(id, _temperatures(st)))
