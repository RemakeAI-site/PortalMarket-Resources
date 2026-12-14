extends RefCounted

# Грузовой двор Кубариума. Only the hopper load persists; the game owns
# the bag, the claim and the two-day cooldown. Batch order is immaterial.
const PLAN := 22
const LOADS := {"scoop": 7, "tray": 4}

static func spec() -> Dictionary:
	return {
		"title": "Весовая грузового двора",
		"intro": "От портала дойдите до рельсов и поверните направо, под арку с вагонеткой. Наберите ровно 22 кг руды из бункера. Ковш даёт 7 кг, лоток даёт 4 кг. На весах можно принять точный груз или сбросить недобор. При перегрузе вся партия вернётся в бункер. Руда из рюкзака не нужна.",
		"reward": "k0",
		"accent": Color("f6ae66"),
		"guide_at": Vector3(1.60, 0, 7.55),
		"stations": [
			{"id": "scoop", "at": Vector3(14.1, 0, 5.45), "label": "Ковш +7 кг", "form": "lever"},
			{"id": "tray", "at": Vector3(14.1, 0, 2.60), "label": "Лоток +4 кг", "form": "relay", "color": Color("ce9bff")},
			{"id": "scale", "at": Vector3(15.9, 0, 4), "label": "Весы · 22 кг", "form": "dial", "color": Color("91e4f2"), "claim": true}
		]
	}

static func _mass(st: Dictionary) -> int:
	var kg: Variant = st.get("kg", 0)
	if not (kg is int or kg is float): return 0
	return int(kg) if kg >= 0 and kg <= PLAN and kg == int(kg) else 0

# Check whether the remainder is a nonnegative combination of the two
# hopper doses. Even a small gap such as 6 kg should suggest a reset.
static func _can_fill(left: int) -> bool:
	for coarse in range(0, left + 1, LOADS.scoop):
		if (left - coarse) % LOADS.tray == 0:
			return true
	return false

static func summary(st: Dictionary, _t: float) -> String:
	var kg := _mass(st)
	var readout := "На весах: %d/%d кг. " % [kg, PLAN]
	if kg == PLAN: return readout + "Подтвердите груз на весах."
	if kg == 0: return readout + "Каждый дозатор можно нажимать несколько раз."
	if not _can_fill(PLAN - kg): return readout + "Точно добрать уже нельзя. Сбросьте груз на весах."
	return readout + "Осталось добавить %d кг." % (PLAN - kg)

static func prompt(id: String, st: Dictionary, _t: float) -> String:
	var kg := _mass(st)
	if id == "scale":
		if kg == PLAN: return "Принять груз · 22/22 кг"
		if kg == 0: return "Весы пусты · узнать план"
		return "Сбросить груз · %d/%d кг" % [kg, PLAN]
	if not LOADS.has(id): return ""
	if kg == PLAN: return "22/22 кг · подтвердите на весах"
	var dose: int = LOADS[id]
	if kg + dose > PLAN: return "+%d кг · перегруз и сброс (%d/%d кг)" % [dose, kg, PLAN]
	return "Добавить %d кг · на весах %d/%d кг" % [dose, kg, PLAN]

static func act(id: String, st: Dictionary, _t: float) -> Dictionary:
	var kg := _mass(st)
	if id == "scale":
		if kg == PLAN: return {"complete": true, "message": "Принято ровно 22 кг"}
		if kg == 0: return {"changed": false, "message": "План: 22 кг · ковш +7 кг, лоток +4 кг"}
		st["kg"] = 0
		return {"message": "Груз возвращён в бункер · 0/22 кг", "sound": "door"}
	if not LOADS.has(id): return {"changed": false, "message": ""}
	# A second click on either feeder cannot spoil a finished batch.
	if kg == PLAN: return {"changed": false, "message": "Ровно 22 кг · подтвердите на весах"}
	var total: int = kg + LOADS[id]
	if total > PLAN:
		st["kg"] = 0
		return {"message": "Перегруз: %d кг. Груз сброшен · 0/22 кг" % total, "sound": "door"}
	st["kg"] = total
	if total == PLAN: return {"message": "Ровно 22 кг · подтвердите на весах", "sound": "mine"}
	if not _can_fill(PLAN - total):
		return {"message": "%d/22 кг · точно не добрать. Сбросьте груз на весах" % total, "sound": "box"}
	return {"message": "%d/22 кг · осталось добавить %d кг" % [total, PLAN - total], "sound": "box"}

static func indicator(id: String, st: Dictionary, _t: float) -> float:
	var kg := _mass(st)
	var left := PLAN - kg
	if id == "scale": return float(kg) / PLAN if _can_fill(left) else 1.0
	if not LOADS.has(id) or kg == PLAN: return 0.0
	return 0.8 if _can_fill(left - LOADS[id]) else 0.05
