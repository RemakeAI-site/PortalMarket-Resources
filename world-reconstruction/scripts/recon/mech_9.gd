extends RefCounted

# A bloom window is a cultivar trait, not a countdown. Mirra opens twice.
# The two choices are local samples, not SKUs or items in the player's bag.
const MORNING := 1
const EVENING := 2
const BLOOM := ["", "утро", "вечер", "утро/вечер"]
const TRAYS := {
	"pollen": [
		{"name": "Заря", "gift": "свет", "when": MORNING, "stem": "Рассветный"},
		{"name": "Копал", "gift": "смола", "when": EVENING, "stem": "Медовый"},
		{"name": "Лунник", "gift": "свет", "when": EVENING, "stem": "Лунный"}
	],
	"stock": [
		{"name": "Искра", "gift": "свет", "when": EVENING, "stem": "огонёк"},
		{"name": "Смолка", "gift": "смола", "when": MORNING, "stem": "колокол"},
		{"name": "Мирра", "gift": "смола", "when": MORNING | EVENING, "stem": "фонарь"}
	]
}

static func spec() -> Dictionary:
	return {
		"title": "Живой янтарь",
		"intro": "Выведите цветок, у которого светится смола. Один сорт должен дать свет, другой — смолу. Время цветения должно совпасть. Ждать утра или вечера не нужно.\nСлева у оранжереи выберите пыльцу, справа у террас — бутон. Повторное нажатие меняет сорт. Стол опыления стоит между аркой и оранжереей, ближе к воротам.",
		"reward": "x9_0", "accent": Color("ffd17a"),
		"guide_at": Vector3(-1.2, 0, 6.35),
		"stations": [
			{"id": "pollen", "at": Vector3(-11.45, 0, 1.30), "label": "Пыльца", "form": "lens", "color": Color("ffce65")},
			{"id": "stock", "at": Vector3(12.52, 0, 1.17), "label": "Бутоны", "form": "lever", "color": Color("b8ed84")},
			{"id": "graft", "at": Vector3(-8.4, 0, -5.7), "label": "Стол опыления", "form": "dial", "color": Color("79ebd8"), "claim": true}
		]
	}

static func _slot(st: Dictionary, id: String) -> int:
	var n: Variant = st.get(id)
	if not (n is int or n is float): return -1
	return int(n) if n >= 0 and n < TRAYS[id].size() and n == int(n) else -1

static func _pick(st: Dictionary, id: String) -> Dictionary:
	var i := _slot(st, id)
	return TRAYS[id][i] if i >= 0 else {}

static func _card(plant: Dictionary) -> String:
	if plant.is_empty(): return "не выбрано"
	return "%s · %s · %s" % [plant.name, plant.gift, BLOOM[plant.when]]

static func _matches(a: Dictionary, b: Dictionary) -> bool:
	return a.gift != b.gift and (a.when & b.when) != 0

static func _flower(a: Dictionary, b: Dictionary) -> String:
	return a.stem + " " + b.stem

static func _fault(a: Dictionary, b: Dictionary) -> String:
	if a.gift != b.gift: return "Разное время цветения"
	return "Не хватает смолы" if a.gift == "свет" else "Не хватает света"

static func _advice(a: Dictionary, b: Dictionary) -> String:
	if a.is_empty() and b.is_empty(): return "Нужны пыльца у оранжереи и бутон с террас"
	if a.is_empty(): return "Возьмите пыльцу у оранжереи"
	if b.is_empty(): return "Выберите бутон на террасах"
	if _matches(a, b): return "К столу опыления · «%s»" % _flower(a, b)
	var reason := _fault(a, b)
	# The pollen tray is closest to the table. Preserve the distant bud.
	var current := TRAYS.pollen.find(a)
	for step in range(1, TRAYS.pollen.size()):
		var donor: Dictionary = TRAYS.pollen[(current + step) % TRAYS.pollen.size()]
		if _matches(donor, b): return reason + " · попробуйте пыльцу «%s»" % donor.name
	return reason

static func summary(st: Dictionary, _t: float) -> String:
	var a := _pick(st, "pollen")
	var b := _pick(st, "stock")
	return "Пыльца: %s\nБутон: %s\n%s." % [_card(a), _card(b), _advice(a, b)]

static func prompt(id: String, st: Dictionary, _t: float) -> String:
	if TRAYS.has(id):
		var current := _slot(st, id)
		var next: Dictionary = TRAYS[id][(current + 1) % TRAYS[id].size()]
		return ("Взять: " if current == -1 else TRAYS[id][current].name + " → ") + _card(next)
	if id != "graft": return ""
	var a := _pick(st, "pollen")
	var b := _pick(st, "stock")
	if a.is_empty() or b.is_empty(): return "Проверить, чего не хватает"
	if not _matches(a, b): return "Проверить пару: %s + %s" % [a.name, b.name]
	return "Опылить: «%s»" % _flower(a, b)

static func act(id: String, st: Dictionary, _t: float) -> Dictionary:
	if TRAYS.has(id):
		st[id] = (_slot(st, id) + 1) % TRAYS[id].size()
		var chosen := _pick(st, id)
		var other := _pick(st, "stock" if id == "pollen" else "pollen")
		var hint := "к террасам" if id == "pollen" else "к оранжерее"
		if not other.is_empty():
			hint = "к столу опыления" if _matches(chosen, other) else _fault(chosen, other)
		return {"message": _card(chosen) + " · " + hint, "sound": "pick"}
	if id != "graft": return {"message": "", "changed": false}
	var a := _pick(st, "pollen")
	var b := _pick(st, "stock")
	if a.is_empty() or b.is_empty() or not _matches(a, b):
		return {"message": _advice(a, b), "changed": false}
	return {"message": "Расцвёл «%s»" % _flower(a, b), "complete": true}

static func indicator(id: String, st: Dictionary, _t: float) -> float:
	if TRAYS.has(id): return 0.65 if _slot(st, id) >= 0 else 0.0
	if id != "graft": return 0.0
	var a := _pick(st, "pollen")
	var b := _pick(st, "stock")
	if a.is_empty() or b.is_empty(): return 0.0
	return 1.0 if _matches(a, b) else 0.22
