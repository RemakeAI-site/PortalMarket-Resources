extends RefCounted

## Lumoria's seven instruments. Only serializable toy state lives in alchemy28.
## All rates/units are game dials, not chemical data. No wall-clock catch-up.
const C := preload("res://scripts/alc_catalog.gd")
const P := preload("res://scripts/alc_products.gd")
const KEY := "alchemy28"
const STEP := 1.0 / 60.0
const HISTORY_LIMIT := 36
const TOOLS := {"grind":"Растереть", "press":"Выжать", "steep":"Настоять"}
const METHODS := {"none":"Без очистки", "filter":"Фильтр", "distill":"Перегонка"}
const BOTTLES := {"flask":"Колба", "vial":"Флакон", "ampoule":"Ампула"}
const VOLUME := {"flask":50, "vial":30, "ampoule":15}
const LIVE := ["stir","heat","refine","stabilize","pack"]
const PHASES := ["select","prep","dose","stir","heat","refine","stabilize","pack","ready","failed"]
const PROFILE := {
	"tier":1, "xp":0, "tutorial":true, "history":[], "index":{}, "harvest":{},
	"known":{}, "discovered":{}, "best":{}, "attempts":0, "brewed":0
}
const BATCH := {
	"phase":"select", "recipe":0, "match":-1, "committed":false, "mode":"guide",
	"inputs":{}, "prepared":{}, "prep":{}, "order":[], "dosed":{}, "losses":{},
	"mass":0, "volume":0, "capacity":0, "poured":0.0, "turn":0, "intensity":0.0,
	"heat":0, "temperature":12.0, "fired":false, "refine":"", "flow":0, "cooling":0,
	"fraction":0, "field":0, "power":0, "vessel":"", "hold":false, "pour":false,
	"score":100.0, "quality":5, "color":"#76e2c5", "reaction":"calm", "reason":"",
	"hint":"", "pressure":0.0, "concentration":0.0, "purity":0.0, "stability":100.0,
	"progress":0.0, "elapsed":0.0, "seconds":0.0, "result":"",
	"_accum":0.0, "_base_stability":100.0, "_base_purity":100.0, "_base_conc":0.0
}

static func ensure(save:Dictionary) -> Dictionary:
	if not save.get(KEY) is Dictionary:
		save[KEY] = {}
	var s:Dictionary = save[KEY]
	if s.get("_version") != 1 or not s.has_all(["tier","phase","inputs","history","known","harvest"]):
		s.merge(PROFILE.duplicate(true))
		s.merge(BATCH.duplicate(true))
		for key in ["index","harvest","known","discovered","best"]:
			if not s[key] is Dictionary: s[key] = {}
		if not s.history is Array: s.history = []
		if s.history.size() > HISTORY_LIMIT: s.history.resize(HISTORY_LIMIT)
		s.tier = clampi(int(s.tier), 1, 5)
		s.xp = maxi(0, int(s.xp))
		if s.phase not in PHASES or (s.phase in LIVE and not s.committed):
			s.merge(BATCH.duplicate(true), true)
		s._version = 1
		_unlock(s)
		_hint(s)
	if s.get("_tier") != s.tier: _unlock(s)
	var seen:Dictionary = save.get("seen", {})
	if s.get("_seen") != seen.size():
		for sku in C.INGREDIENTS:
			if seen.has(sku): s.index[sku] = true
		s._seen = seen.size()
	return s

static func _unlock(s:Dictionary) -> void:
	s.tier = clampi(int(s.tier), 1, 5)
	s._tier = s.tier
	for id in C.STARTERS: s.known[id] = true
	for id in C.ASSIST:
		if C.RECIPES[id].tier <= s.tier: s.known[id] = true
	for id in s.discovered: s.known[id] = true

static func suspend(s:Dictionary) -> void:
	s.hold = false
	s.pour = false

static func _answer(ok:bool, message:String = "") -> Dictionary:
	return {"ok":ok, "message":message}

static func _no(message:String = "Сначала завершите текущий этап.") -> Dictionary:
	return _answer(false, message)

static func _yes(s:Dictionary, message:String = "") -> Dictionary:
	_hint(s)
	return _answer(true, message)

static func _valid(v:Variant, lo:float, hi:float, whole:bool = true) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and v >= lo and v <= hi and (not whole or floorf(float(v)) == float(v))

static func _owned(s:Dictionary, g) -> bool:
	return g != null and is_same(g.s.get(KEY), s)

static func harvest(s:Dictionary, sku:String, g) -> Dictionary:
	if not _owned(s, g) or not P.EXTRA.has(sku) or not g.items.has(sku):
		return _no("Неизвестная находка.")
	if int(C.INGREDIENTS[sku].tier) > int(s.tier):
		return _no("Нужна лаборатория уровня %d." % C.INGREDIENTS[sku].tier)
	if float(s.harvest.get(sku, 0.0)) > float(g.s.get("time", 0.0)):
		return _no("Находка ещё не восстановилась.")
	if not g.take(sku, 1): return _no("Освободите место в рюкзаке.")
	s.index[sku] = true
	return {"ok":true, "message":"+1 · " + str(C.INGREDIENTS[sku].name), "created":sku}

static func unit_mass(sku:String) -> int:
	if not C.INGREDIENTS.has(sku): return 0
	var row:Dictionary = C.INGREDIENTS[sku]
	return int({"grind":8, "press":15, "steep":5}[row.prep]) + int(row.rarity) * 2

static func mass(s:Dictionary) -> int:
	var total := 0
	for sku in s.inputs: total += unit_mass(sku) * int(s.inputs[sku])
	return total

static func volume(s:Dictionary) -> int:
	var total := 0
	for sku in s.dosed:
		total += (25 + roundi(float(C.INGREDIENTS[sku].concentration) * 10.0)) * int(s.dosed[sku])
	return total

static func _units(d:Dictionary) -> int:
	var n := 0
	for k in d: n += int(d[k])
	return n

static func _required(r:Dictionary) -> Array:
	var order := []
	for pair in r.inputs:
		for i in int(pair[1]): order.append(pair[0])
	return order

static func _quantity(r:Dictionary, sku:String) -> int:
	for pair in r.inputs:
		if pair[0] == sku: return int(pair[1])
	return 0

static func _matches(inputs:Dictionary, r:Dictionary) -> bool:
	if inputs.size() != r.inputs.size(): return false
	for pair in r.inputs:
		if int(inputs.get(pair[0], 0)) != int(pair[1]): return false
	return true

static func _identify(inputs:Dictionary) -> int:
	for r in C.RECIPES:
		if _matches(inputs, r): return int(r.id)
	return -1

static func _measure(s:Dictionary) -> void:
	var n := _units(s.inputs)
	s.mass = mass(s)
	s.volume = volume(s)
	# A prepared first scoop is not 100% of a multi-part formula.
	if s.phase == "prep":
		var target := _required(C.RECIPES[s.recipe]).size() if s.recipe >= 0 else n
		if s.inputs.size() < 2: target = maxi(target, n + 1)
		s.progress = float(_units(s.prepared)) / maxi(target, 1)
	else:
		s.progress = float(s.order.size()) / maxi(n, 1)
	var purity := 0.0
	var stability := 0.0
	var concentration := 0.0
	for sku in s.inputs:
		var row:Dictionary = C.INGREDIENTS[sku]
		var count:int = s.inputs[sku]
		purity += float(row.purity) * count
		stability += float(row.stability) * count
		concentration += float(row.concentration) * count
	s._base_purity = 45.0 + 51.0 * purity / maxi(n, 1) if n else 0.0
	s._base_stability = 42.0 + 58.0 * stability / maxi(n, 1) if n else 100.0
	s._base_conc = 15.0 + 65.0 * concentration / maxi(n, 1) if n else 0.0
	s.purity = s._base_purity
	s.stability = s._base_stability
	s.concentration = s._base_conc

static func _phase(s:Dictionary, phase:String) -> void:
	s.phase = phase
	s.progress = 0.0
	s.elapsed = 0.0
	s._accum = 0.0
	s.hold = false
	s.pour = false
	if phase == "dose" or phase == "prep": _measure(s)
	if phase == "ready" or phase == "select": s.progress = float(phase == "ready")
	if phase == "pack": s.reaction = "glow"
	if phase == "ready": s.reaction = "sealed"

static func _reset(s:Dictionary) -> void:
	var previous:int = s.recipe
	s.merge(BATCH.duplicate(true), true)
	if s.known.has(previous): s.recipe = previous

static func _upgrade(s:Dictionary, g) -> Dictionary:
	if s.phase != "select": return _no("Сначала завершите партию.")
	if s.tier >= 5: return _no("Открыты все инструменты.")
	var cost:int = C.FEES[s.tier]
	var need:int = C.XP[s.tier] - s.xp
	if need > 0: return _no("До улучшения ещё %d опыта." % need)
	if g.s.cash < cost: return _no("Нужно ещё %d р." % (cost - int(g.s.cash)))
	if not g.spend(cost, "Лаборатория Люмории · %d" % (int(s.tier) + 1)): return _no("Оплата не прошла.")
	s.tier += 1
	_unlock(s)
	return _yes(s, "Лаборатория · уровень %d" % s.tier)

static func _choose(s:Dictionary, id:Variant) -> Dictionary:
	if s.phase != "select" or not _valid(id, -1, C.RECIPES.size() - 1): return _no()
	var selected := int(id)
	if selected >= 0:
		if C.RECIPES[selected].tier > s.tier: return _no("Сначала улучшите лабораторию.")
		if not s.known.has(selected): return _no("Откройте формулу в свободном опыте.")
	_reset(s)
	s.recipe = selected
	s.mode = "experiment" if selected < 0 else "guide"
	if selected >= 0: s.color = P.PRODUCTS[selected].color
	_phase(s, "prep")
	return _yes(s)

static func _change_amount(s:Dictionary, sku:Variant, g, increment:int) -> Dictionary:
	if not sku is String or not C.INGREDIENTS.has(sku) or not g.items.has(sku):
		return _no("Это не компонент Люмории.")
	if C.INGREDIENTS[sku].tier > s.tier: return _no("Сначала улучшите лабораторию.")
	var amount := int(s.inputs.get(sku, 0)) + increment
	if amount < 0: return _no("Этого компонента нет на столе.")
	if increment > 0:
		if not s.inputs.has(sku) and s.inputs.size() >= 3: return _no("На столе три чаши.")
		if amount > 2: return _no("Не более двух порций одного компонента.")
		if s.recipe >= 0 and amount > _quantity(C.RECIPES[s.recipe], sku):
			return _no("Сверьте состав и количество с рецептом.")
		if int(g.count(g.s.bag, sku)) < amount: return _no("Нужно больше: " + C.INGREDIENTS[sku].name)
		s.index[sku] = true
	if amount == 0:
		s.inputs.erase(sku)
		s.prep.erase(sku)
		s.prepared.erase(sku)
	else:
		s.inputs[sku] = amount
		if int(s.prepared.get(sku, 0)) > amount: s.prepared[sku] = amount
	_measure(s)
	return _yes(s)

static func _prepare(s:Dictionary, args:Variant) -> Dictionary:
	if not args is Array or args.size() != 2 or not args[0] is String or not args[1] is String:
		return _no("Выберите компонент и способ обработки.")
	var sku:String = args[0]
	var tool:String = args[1]
	if not s.inputs.has(sku) or not TOOLS.has(tool): return _no("Добавьте компонент в чашу.")
	if s.prep.get(sku, "") != tool:
		s.prepared[sku] = 0
		s.prep[sku] = tool
	if int(s.prepared[sku]) >= int(s.inputs[sku]): return _no("Все порции уже обработаны.")
	s.prepared[sku] += 1
	_measure(s)
	return _yes(s, "Компонент потускнел. Попробуйте другой инструмент." if C.INGREDIENTS[sku].prep != tool else "")

static func _dose(s:Dictionary, sku:Variant) -> Dictionary:
	if not sku is String or not s.inputs.has(sku): return _no("Сначала подготовьте компонент.")
	if int(s.dosed.get(sku, 0)) >= int(s.prepared.get(sku, 0)): return _no("Все порции уже в чаше.")
	s.order.append(sku)
	s.dosed[sku] = int(s.dosed.get(sku, 0)) + 1
	_measure(s)
	return _yes(s)

static func _finish_prep(s:Dictionary) -> Dictionary:
	if s.inputs.size() < 2: return _no("Нужны хотя бы два разных компонента.")
	if s.recipe >= 0 and not _matches(s.inputs, C.RECIPES[s.recipe]): return _no("Соберите все порции по рецепту.")
	for sku in s.inputs:
		if s.prepared.get(sku, 0) != s.inputs[sku]: return _no("Обработайте все порции: " + C.INGREDIENTS[sku].name)
	_phase(s, "dose")
	return _yes(s)

static func _commit(s:Dictionary, g) -> Dictionary:
	if s.committed or s.inputs.size() < 2 or s.dosed != s.inputs: return _no("Добавьте все порции.")
	var id := _identify(s.inputs)
	if s.recipe >= 0 and s.recipe != id: return _no("Состав не совпадает с рецептом.")
	if id >= 0 and C.RECIPES[id].tier > s.tier: return _no("Для этой смеси нужна лаборатория уровня %d." % C.RECIPES[id].tier)
	# Validate all lines immediately before touching either side of the debit.
	for sku in s.inputs:
		if not C.INGREDIENTS.has(sku) or not g.items.has(sku) or int(s.inputs[sku]) < 1:
			return _no("Проверьте состав.")
		if g.count(g.s.bag, sku) < s.inputs[sku]:
			return _no("Не хватает в рюкзаке: " + C.INGREDIENTS[sku].name)
	for sku in s.inputs: g.add(g.s.bag, sku, -int(s.inputs[sku]))
	s.attempts += 1
	s.committed = true
	s.match = id
	if id < 0:
		return _fail(s, "Искры рассыпались. Проверьте сочетание и число порций.", "failed")
	var r:Dictionary = C.RECIPES[id]
	s.color = P.PRODUCTS[id].color
	for sku in s.prep:
		if s.prep[sku] != C.INGREDIENTS[sku].prep:
			_loss(s, "prep", 11.0 * int(s.inputs[sku]))
			s.purity = maxf(0.0, s.purity - 10.0)
	if _required(r) != s.order:
		_loss(s, "order", 16.0)
		s.stability = maxf(0.0, s.stability - 9.0)
	_phase(s, "stir")
	return _yes(s, "Компоненты в чаше. Теперь смесь нельзя разобрать.")

## The score integrates errors as the controls move, not just their last values.
static func grade(score:float) -> int:
	# The grade and the integer printed on the journal card must agree.
	var shown := roundi(score)
	if shown >= 92: return 5
	if shown >= 78: return 4
	if shown >= 61: return 3
	if shown >= 40: return 2
	return 1

static func _loss(s:Dictionary, source:String, points:float) -> void:
	if points <= 0.0: return
	s.losses[source] = float(s.losses.get(source, 0.0)) + points
	s.score = maxf(0.0, s.score - points)
	s.quality = grade(s.score)

static func _record(s:Dictionary, ok:bool, xp:int = 0, discovery:bool = false) -> void:
	var record := {
		"id":s.match if ok else s.recipe, "number":s.attempts,
		"name":P.PRODUCTS[s.match].name if ok else "Неудачный опыт",
		"quality":s.quality if ok else 0, "score":roundi(s.score),
		"ok":ok, "reason":s.reason, "created":s.result if ok else "",
		"effect":C.RECIPES[s.match].effect if ok else "", "xp":xp, "discovery":discovery,
		"seconds":snappedf(s.seconds, 0.1)
	}
	for key in ["inputs","prep","order","losses"]: record[key] = s[key].duplicate()
	for key in ["mode","turn","intensity","heat","temperature","refine","flow","cooling","fraction","field","power","vessel","mass","volume","purity","stability","concentration"]:
		record[key] = s[key]
	s.history.push_front(record)
	if s.history.size() > HISTORY_LIMIT: s.history.pop_back()

static func _fail(s:Dictionary, reason:String, reaction:String) -> Dictionary:
	s.reason = reason
	s.reaction = reaction
	s.hint = reason
	s.result = ""
	s.committed = false
	_phase(s, "failed")
	_record(s, false)
	return {"ok":false, "changed":true, "message":reason}

static func _collect(s:Dictionary, g) -> Dictionary:
	if s.phase != "ready" or not s.committed or not _valid(s.match, 0, C.RECIPES.size() - 1):
		return _no("Нет запечатанной партии.")
	var id:int = s.match
	var sku := P.sku(id, int(s.quality))
	if sku.is_empty() or not g.items.has(sku) or sku != s.result or not _matches(s.inputs, C.RECIPES[id]):
		return _no("Флакон сохранён. Проверьте каталог товаров.")
	# g.take checks both capacity and per-SKU stack limit. Reserve the claim
	# during synchronous callbacks, restore it if the bag cannot receive it.
	s.committed = false
	if not g.take(sku, 1):
		s.committed = true
		return _no("В рюкзаке нет места. Запечатанная партия ждёт здесь.")
	var discovery:bool = not s.discovered.has(id)
	var xp:int = 8 + int(C.RECIPES[id].tier) * 2 + (4 if discovery else 0)
	s.xp += xp
	s.brewed += 1
	s.known[id] = true
	s.discovered[id] = true
	s.best[id] = maxi(int(s.best.get(id, 0)), int(s.quality))
	_record(s, true, xp, discovery)
	var result := {
		"ok":true, "created":sku, "id":id, "quality":s.quality, "xp":xp, "discovery":discovery,
		"message":"%s · %s · +%d опыта" % [P.PRODUCTS[id].name, P.GRADES[s.quality - 1], xp]
	}
	_reset(s)
	s.recipe = id
	_hint(s)
	return result

static func _refine(s:Dictionary, method:Variant, r:Dictionary) -> Dictionary:
	if not method is String or not METHODS.has(method): return _no("Выберите способ очистки.")
	if (method == "filter" and s.tier < 2) or (method == "distill" and s.tier < 3):
		return _no("Сначала улучшите лабораторию.")
	if method != r.refine:
		return _no("Сияние не проходит. Попробуйте другой способ очистки.")
	s.refine = method
	if method == "none": s.progress = 1.0
	return _yes(s)

static func _vessel(s:Dictionary, kind:Variant) -> Dictionary:
	if not kind is String or not BOTTLES.has(kind): return _no("Выберите сосуд.")
	if s.poured > 0.0 or s.pour: return _no("Переливание уже началось.")
	if (kind == "vial" and s.tier < 2) or (kind == "ampoule" and s.tier < 3):
		return _no("Этот сосуд ещё не открыт.")
	s.vessel = kind
	s.capacity = VOLUME[kind]
	return _yes(s)

static func _seal(s:Dictionary, r:Dictionary) -> Dictionary:
	if not s.committed or s.vessel.is_empty() or s.progress < 1.0 or s.poured < s.capacity:
		return _no("Сначала наполните сосуд до метки.")
	if s.vessel != r.vessel: _loss(s, "vessel", 15.0)
	s.result = P.sku(s.match, s.quality)
	_phase(s, "ready")
	return _yes(s, "Сосуд запечатан. Заберите его в рюкзак.")

static func _advance(s:Dictionary, g) -> Dictionary:
	match s.phase:
		"prep": return _finish_prep(s)
		"dose": return _commit(s, g)
		"stir","heat","refine","stabilize":
			if not s.committed or s.progress < 1.0: return _no(s.hint)
			_phase(s, PHASES[PHASES.find(s.phase) + 1])
			return _yes(s)
	return _no()

static func _assist(s:Dictionary) -> Dictionary:
	if s.tier < 4 or s.recipe < 0 or not s.known.has(s.recipe):
		return _no("Помощь доступна для изученных рецептов с уровня IV.")
	if s.progress >= 1.0 and s.phase not in ["prep","dose"]: return _no("Этап уже завершён.")
	var r:Dictionary = C.RECIPES[s.recipe]
	match s.phase:
		"prep","dose":
			if s.tier < 5: return _no("Автодозатор открывается на уровне V.")
			if not _matches(s.inputs, r): return _no("Сначала выберите все компоненты.")
			if s.phase == "prep":
				for sku in s.inputs:
					s.prep[sku] = C.INGREDIENTS[sku].prep
					s.prepared[sku] = s.inputs[sku]
			else:
				s.order = _required(r)
				s.dosed = s.inputs.duplicate()
			_measure(s)
		"stir":
			s.turn = r.turn
			s.intensity = r.intensity
		"heat":
			s.heat = r.heat
			s.fired = true
		"refine":
			s.flow = 50 if r.refine == "filter" else 0
			s.cooling = 55 if r.refine == "distill" else 0
			s.fraction = 2 if r.refine == "distill" else 0
			return _refine(s, r.refine, r)
		"stabilize":
			s.field = r.field
			s.power = r.power
		_: return _no()
	return _yes(s)

static func apply(s:Dictionary, action:String, args:Variant, g) -> Dictionary:
	if not _owned(s, g): return _no("Эта партия не относится к текущему сохранению.")
	match action:
		"select": return _choose(s, args)
		"tutorial":
			if not args is bool: return _no()
			s.tutorial = args
			return _yes(s)
		"upgrade": return _upgrade(s, g)
		"assist": return _assist(s)
		"collect": return _collect(s, g)
		"reset":
			if s.phase == "ready": return _no("Сначала заберите готовый сосуд.")
			if s.committed: _fail(s, "Опыт прерван после смешивания.", "failed")
			_reset(s)
			return _yes(s)
		"next": return _advance(s, g)
	if s.phase == "prep":
		match action:
			"add": return _change_amount(s, args, g, 1)
			"remove": return _change_amount(s, args, g, -1)
			"prep": return _prepare(s, args)
	elif s.phase == "dose":
		match action:
			"dose": return _dose(s, args)
			"undo":
				if s.order.is_empty(): return _no("Чаша пуста.")
				var last:String = s.order.pop_back()
				s.dosed[last] -= 1
				if s.dosed[last] == 0: s.dosed.erase(last)
				_measure(s)
				return _yes(s)
			"back":
				s.dosed.clear()
				s.order.clear()
				_phase(s, "prep")
				return _yes(s)
	if s.phase not in LIVE or not s.committed: return _no()
	var r:Dictionary = C.RECIPES[s.match]
	if s.phase == "pack" and action == "seal": return _seal(s, r)
	if s.progress >= 1.0:
		if args is bool and not args and ((s.phase == "stabilize" and action == "hold") or (s.phase == "pack" and action == "pour")):
			return _yes(s)
		return _no("Этап уже завершён.")
	match s.phase:
		"stir":
			if action == "turn" and _valid(args, -1, 1) and int(args) != 0:
				s.turn = int(args)
			elif action == "intensity" and _valid(args, 0, 1, false):
				s.intensity = float(args)
			else: return _no("Укажите направление и силу вращения.")
		"heat":
			if action == "cool":
				s.heat = maxi(0, int(s.heat) - 10)
				s.temperature = maxf(0.0, s.temperature - 10.0)
				s.pressure = maxf(0.0, s.pressure - 10.0)
			elif action == "heat" and _valid(args, 0, 100):
				s.heat = int(args)
				s.fired = true
			else: return _no("Установите нагрев от 0 до 100.")
		"refine":
			if action == "refine": return _refine(s, args, r)
			if action == "flow" and s.refine == "filter" and _valid(args, 0, 100):
				s.flow = int(args)
			elif action == "cooling" and s.refine == "distill" and _valid(args, 0, 100):
				s.cooling = int(args)
			elif action == "fraction" and s.refine == "distill" and _valid(args, 1, 3):
				s.fraction = int(args)
			else: return _no("Сначала выберите соответствующий прибор.")
		"stabilize":
			if action in ["field","power"] and _valid(args, 0, 100):
				s[action] = int(args)
			elif action == "hold" and args is bool:
				if args and (s.field == 0 or s.power == 0): return _no("Настройте обе шкалы.")
				s.hold = args
			else: return _no("Настройте частоту и мощность.")
		"pack":
			if action == "vessel": return _vessel(s, args)
			if action != "pour" or not args is bool or s.vessel.is_empty(): return _no("Сначала выберите сосуд.")
			s.pour = args
	return _yes(s)

## Fixed substeps give the same batch for 30/60/120 Hz and across saves.
## Late browser frames never represent time spent away from the apparatus.
static func tick(s:Dictionary, dt:float) -> void:
	if not is_finite(dt) or dt <= 0.0 or dt > 1.0 or s.phase not in LIVE or s.progress >= 1.0: return
	if not s.committed or not _valid(s.match, 0, C.RECIPES.size() - 1): return
	var r:Dictionary = C.RECIPES[s.match]
	s._accum += dt
	var n := floori((float(s._accum) + 0.00000001) / STEP)
	if n == 0: return
	s._accum = maxf(0.0, s._accum - n * STEP)
	for i in n:
		_step(s, r)
		if s.progress >= 1.0 or s.phase == "failed": break
	_hint(s)

static func _step(s:Dictionary, r:Dictionary) -> void:
	var risk := 0.0
	s.elapsed += STEP
	s.seconds += STEP
	match s.phase:
		"stir":
			if s.turn == 0 or s.intensity <= 0: return
			var speed:float = STEP / (2.1 + 0.16 * int(r.tier))
			var error := absf(float(s.intensity) - float(r.intensity))
			if s.turn != r.turn:
				_loss(s, "turn", speed * 28.0)
				risk += 7.0
			if error > 0.10001:
				_loss(s, "intensity", speed * minf(26.0, (error - 0.1) * 47.0))
				risk += error * 10.0
			s.progress += speed
			s.concentration = minf(100.0, s._base_conc + 10.0 * s.progress)
		"heat":
			if not s.fired: return
			s.temperature = move_toward(s.temperature, float(s.heat), STEP * 23.0)
			var error:float = s.temperature - r.heat
			if error > r.band:
				var extra:float = error - r.band
				risk = 8.0 + minf(27.0, extra * 0.7)
				_loss(s, "heat", risk * 0.24 * STEP)
				s.progress -= STEP * 0.15
			elif absf(error) <= r.band and absf(float(s.heat) - r.heat) <= r.band:
				s.progress += STEP / (1.45 + 0.15 * int(r.tier))
				# Gentle ramps are not mistakes. Remaining at a band edge is.
				if absf(float(s.heat) - r.heat) > float(r.band) * 0.60:
					_loss(s, "heat", STEP * 4.5)
			elif s.temperature < r.heat - r.band:
				s.progress -= STEP * 0.10
		"refine":
			if s.refine == "filter":
				if s.flow > 0:
					if s.flow < 40 or s.flow > 65:
						_loss(s, "flow", STEP * 4.0)
						risk = 19.0 if s.flow > 65 else 2.0
					if s.flow >= 20 and s.flow <= 80:
						s.progress += STEP * (0.32 + float(s.flow) / 400.0)
					s.purity = minf(100.0, s.purity + STEP * (4.0 if risk == 0.0 else 0.4))
			elif s.refine == "distill" and s.fraction > 0 and s.cooling > 0:
				if s.fraction != 2:
					_loss(s, "fraction", STEP * 6.0)
					risk = 14.0
				if s.cooling < 45 or s.cooling > 70:
					_loss(s, "cooling", STEP * 4.0)
					risk += 12.0
				if s.fraction == 2 and s.cooling >= 20 and s.cooling <= 85:
					s.progress += STEP / 2.5
					s.purity = minf(100.0, s.purity + STEP * 2.4)
					s.concentration = minf(100.0, s.concentration + STEP * (4.0 if risk == 0.0 else 0.5))
		"stabilize":
			if s.hold:
				var offset := maxi(absi(int(s.field) - int(r.field)), absi(int(s.power) - int(r.power)))
				if offset <= 10:
					s.progress += STEP / 1.65
					if offset > 5: _loss(s, "field", STEP * 3.5)
					s.stability = minf(100.0, s.stability + STEP * 7.0)
				else:
					risk = minf(32.0, 5.0 + offset * 0.45)
					_loss(s, "field", STEP * 4.0)
					s.progress -= STEP * 0.15
		"pack":
			if s.pour and s.capacity > 0:
				s.progress += STEP / (0.95 + 0.012 * int(s.capacity))
				s.poured = minf(float(s.capacity), float(s.capacity) * s.progress)
	s.progress = clampf(s.progress, 0.0, 1.0)
	if risk > 0.0:
		# Naturally less stable fantasy ingredients react faster to misalignment.
		s.pressure = minf(100.0, s.pressure + STEP * risk * (2.0 - s._base_stability / 100.0))
		s.stability = maxf(0.0, s.stability - STEP * risk * 0.4)
	else:
		s.pressure = maxf(0.0, s.pressure - STEP * 21.0)
	if s.pressure >= 100.0 or s.stability <= 0.0:
		if s.phase == "heat":
			_fail(s, "Смесь перегрелась. В следующий раз раньше нажмите «Охладить».", "burnt")
		elif s.phase == "stabilize":
			_fail(s, "Поле распалось. Сблизьте частоту и мощность с целью до удержания.", "failed")
		else:
			_fail(s, "Смесь расслоилась. Следите за давлением и подсказками приборов.", "failed")
		return
	if s.pressure >= 65.0: s.reaction = "surge"
	elif risk > 0.0 or s.pressure >= 28.0: s.reaction = "unstable"
	elif s.progress >= 0.999999 or s.phase == "pack": s.reaction = "glow"
	else: s.reaction = "calm"
	if s.progress >= 0.999999:
		s.progress = 1.0
		s.hold = false
		s.pour = false
		if s.phase == "pack": s.poured = float(s.capacity)

static func _hint(s:Dictionary) -> void:
	if s.phase == "failed":
		s.hint = s.reason
		return
	if s.phase == "ready":
		s.hint = "%s · %s зелье" % [P.PRODUCTS[s.match].name, P.GRADES[s.quality - 1]]
		return
	if s.phase == "select":
		s.hint = "Первый опыт: «Светлячок». Возьмите пыльцу единорога и лунную ягоду." if s.tutorial and s.brewed == 0 else "Выберите знакомый рецепт или проведите свободный опыт."
		return
	var guide:bool = s.recipe >= 0
	if s.phase == "prep":
		for sku in s.inputs:
			var row:Dictionary = C.INGREDIENTS[sku]
			if s.prep.get(sku, "") != row.prep or int(s.prepared.get(sku, 0)) < int(s.inputs[sku]):
				s.hint = "%s · %s" % [row.name, TOOLS[row.prep]] if guide else "Подберите инструмент для каждого компонента."
				return
		if guide:
			for pair in C.RECIPES[s.recipe].inputs:
				if s.inputs.get(pair[0], 0) < pair[1]:
					s.hint = "Добавьте: %s ×%d" % [C.INGREDIENTS[pair[0]].name, int(pair[1]) - int(s.inputs.get(pair[0], 0))]
					return
		s.hint = "Компоненты готовы. Переходите к дозировке." if s.inputs.size() >= 2 else "Выберите два или три компонента из рюкзака."
		return
	if s.phase == "dose":
		if guide:
			var order := _required(C.RECIPES[s.recipe])
			if s.order != order.slice(0, s.order.size()):
				s.hint = "Нарушен порядок. Последнюю порцию можно убрать."
				return
			if s.order.size() < order.size():
				s.hint = "Порция %d · %s" % [s.order.size() + 1, C.INGREDIENTS[order[s.order.size()]].name]
				return
		s.hint = "Дальше компоненты спишутся из рюкзака." if s.progress >= 1.0 else "Добавляйте порции по одной. Порядок важен."
		return
	if s.progress >= 1.0:
		s.hint = "Уровень у метки. Запечатайте сосуд." if s.phase == "pack" else "Этап завершён. Можно продолжать."
		return
	var r:Dictionary = C.RECIPES[s.match]
	match s.phase:
		"stir":
			if guide:
				s.hint = "%s · сила %d%%" % ["По часовой стрелке" if r.turn > 0 else "Против часовой стрелки", roundi(100.0 * r.intensity)]
			elif s.turn == 0: s.hint = "Задайте направление движения вихря."
			elif s.turn != r.turn: s.hint = "Вихрь распадается. Смените направление."
			elif s.intensity < r.intensity - 0.10001: s.hint = "Усильте вращение."
			elif s.intensity > r.intensity + 0.10001: s.hint = "Вращайте медленнее."
			else: s.hint = "Вихрь ровный. Сохраняйте силу."
		"heat":
			if s.temperature > r.heat + r.band: s.hint = "Перегрев! Охладите смесь."
			elif guide: s.hint = "Нагрев %d · держите шкалу в пределах %d–%d." % [r.heat, r.heat - r.band, r.heat + r.band]
			elif s.heat < r.heat - r.band: s.hint = "Увеличьте нагрев."
			elif s.heat > r.heat + r.band: s.hint = "Сбавьте нагрев."
			else: s.hint = "Нагрев подходит. Дождитесь ровного свечения."
		"refine":
			if s.refine.is_empty(): s.hint = "Очистка · " + str(METHODS[r.refine]) if guide else "Выберите подходящий способ очистки."
			elif s.refine == "filter":
				if s.flow > 65: s.hint = "Сбавьте поток до 40–65. Фильтр переполняется."
				else: s.hint = "Поток фильтра · 40–65."
			elif s.fraction not in [0,2]: s.hint = "Осадок в приёмнике. Выберите фракцию II."
			else: s.hint = "Фракция II · охлаждение 45–70."
		"stabilize":
			if guide: s.hint = "Частота %d · мощность %d · удерживайте поле." % [r.field, r.power]
			elif s.field < r.field - 10: s.hint = "Повысьте частоту поля."
			elif s.field > r.field + 10: s.hint = "Снизьте частоту поля."
			elif s.power < r.power - 10: s.hint = "Добавьте мощности."
			elif s.power > r.power + 10: s.hint = "Снизьте мощность."
			else: s.hint = "Шкалы согласованы. Удерживайте поле."
		"pack":
			if s.vessel.is_empty(): s.hint = "Сосуд · " + str(BOTTLES[r.vessel]) if guide else "Выберите сосуд."
			elif s.vessel != r.vessel and not s.pour and s.poured == 0: s.hint = "Сияние тускнеет. Лучше сменить сосуд."
			else: s.hint = "Удерживайте розлив до отметки."
