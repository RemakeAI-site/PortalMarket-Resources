extends RefCounted

## Грозовой Предел. Only the pulse in the open collector can change with
## game time. An isolated pulse is stable indefinitely, even across a save.
const IDS := ["ground", "bank", "drain"]
const SECOND := 1.5
const THIRD := 6.0
enum { OPEN, EARTH, LOW, WORK, FULL, HELD, GLASS }

static func spec() -> Dictionary:
	return {
		"title": "Стекло из молнии",
		"intro": "Слева у базальтовой колоннады включите заземление I. Справа в кабельном дворе запустите накопитель II. На отметке 2/3 нажмите ещё раз, чтобы удержать заряд. Уже 3/3? Тем же рычагом отведите лишнюю треть в землю.\nЗаряд сохранится. За мостом справа найдите отвод III и разрядите накопитель в песок. Без фиксации весь импульс уйдёт в землю.",
		"accent": Color("abccff"), "reward": "x8_0",
		"guide_at": Vector3(-1.25, 0, 6.95),
		"stations": [
			{"id":"ground", "at":Vector3(-12.2,0,2.1), "label":"I · Заземление", "form":"relay", "color":Color("83e8d2")},
			{"id":"bank", "at":Vector3(8.05,0,4), "label":"II · Накопитель", "form":"lever", "color":Color("ffba6b")},
			{"id":"drain", "at":Vector3(6.2,0,-5.9), "label":"III · Отвод", "form":"lens", "color":Color("c4a4ff"), "claim":true}
		]
	}

# The line stays earthed after a trip. A numeric pulse is its start time,
# not a stored charge: a damaged or future timestamp cannot grant a sample.
static func _stage(st: Dictionary, t: float) -> int:
	if not is_same(st.get("grounded"), true): return OPEN
	var pulse: Variant = st.get("pulse")
	if pulse is String:
		if pulse == "held": return HELD
		if pulse == "glass": return GLASS
	if pulse is float or pulse is int:
		var age := t - float(pulse)
		if not is_finite(age) or pulse < 0 or age < 0: return EARTH
		if age < SECOND: return LOW
		if age < THIRD: return WORK
		return FULL
	return EARTH

static func _hint(stage: int) -> String:
	match stage:
		OPEN: return "Сначала заземлите линию у колоннады слева"
		EARTH: return "Линия заземлена · к накопителю II у барабанов"
		LOW: return "Заряд 1/3 · на 2/3 нажмите рычаг II ещё раз"
		WORK: return "Заряд 2/3 · зафиксируйте рычагом II"
		FULL: return "Заряд 3/3 · рычагом II отведите лишнюю треть"
		HELD: return "Заряд 2/3 удерживается · к отводу III за мостом"
		_: return "Импульс превратил песок в молниевое стекло"

static func summary(st: Dictionary, t: float) -> String:
	return _hint(_stage(st, t)) + "."

static func prompt(id: String, st: Dictionary, t: float) -> String:
	if id not in IDS: return ""
	var stage := _stage(st, t)
	if stage == OPEN: return "Заземлить линию" if id == "ground" else "Нужно заземление I"
	if stage == GLASS: return "Стекло готово"
	if stage == HELD: return "2/3 · разрядить в песок" if id == "drain" else "2/3 · к отводу III"
	if stage == EARTH: return "Запустить заряд" if id == "bank" else "К накопителю II"
	var level := "%d/3" % (stage - LOW + 1)
	if id == "drain": return level + " · сброс без пробы"
	if id == "ground": return level + " · к рычагу II"
	if stage == LOW: return "1/3 · ждите 2/3"
	if stage == WORK: return "2/3 · зафиксировать"
	return "3/3 · отвести треть"

static func act(id: String, st: Dictionary, t: float) -> Dictionary:
	if id not in IDS: return {"changed":false, "message":""}
	var stage := _stage(st, t)
	if stage == OPEN and id == "ground":
		st["grounded"] = true
		st.erase("pulse")
		return {"message":_hint(EARTH), "sound":"door"}
	if id == "bank":
		if stage == EARTH:
			st["pulse"] = t
			return {"message":_hint(LOW), "sound":"box"}
		if stage == WORK or stage == FULL:
			# Direct isolation at 2/3, or shunt one third at saturation.
			st["pulse"] = "held"
			var cue := "Избыток ушёл в землю · 2/3" if stage == FULL else "Заряд 2/3 зафиксирован"
			return {"message":cue + " · к III за мостом", "sound":"pick"}
	if id == "drain":
		if stage == HELD:
			st["pulse"] = "glass"
			return {"complete":true, "message":"Песок сплавился в стекло"}
		if stage >= LOW and stage <= FULL:
			st.erase("pulse")
			return {"message":"Защита отвела заряд в землю · перезапустите II", "sound":"box"}
	return {"changed":false, "message":_hint(stage)}

static func indicator(id: String, st: Dictionary, t: float) -> float:
	if id not in IDS: return 0.0
	var stage := _stage(st, t)
	if stage == GLASS: return 1.0
	# The earth lamp latches; amber rises in three distinct steps. Saturation
	# lights the shunt, not the receiver. Only an isolated pulse lights III.
	var wave := .5 - .5 * cos(TAU * t / 3.0)
	if id == "ground":
		if stage == OPEN: return .34 + .4 * wave
		return .92
	if id == "bank":
		match stage:
			EARTH: return .24 + .43 * wave
			LOW: return .25
			WORK: return .65
			FULL: return 1.0
			HELD: return .65
	if id == "drain" and stage == HELD: return .48 + .52 * wave
	return 0.0
