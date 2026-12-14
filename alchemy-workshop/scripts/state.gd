extends RefCounted
const Save = preload("res://scripts/save.gd")
const AlchemyTrade = preload("res://scripts/alc_trade.gd")
const Expeditions = preload("res://scripts/expansion_progress.gd")
const Gear = preload("res://scripts/equipment.gd")
const RARITY = ["Обычный", "Необычный", "Редкий", "Эпический", "Легендарный", "Уникальный"]
const EVENTS = ["Ажиотаж", "Визит мецената", "Цветение", "Алмазная жила", "Разрыв времени", "Запрос учёного", "Поющие ягоды", "Слёт мастеров", "Резонанс станций"]
var items = load_data("items")
var worlds = load_data("worlds")
var people = load_data("staff")
var recipes = load_data("recipes")
var eco = load_data("economy")
var s = {}
var settings = {"volume": 0.55, "sens": 1.0, "quality": 1, "touch": OS.has_feature("mobile")}
signal notice(msg)
signal change(what)
signal effect(id)

func _init() -> void:
	AlchemyTrade.register(self)

func load_data(key):
	return normalize(JSON.parse_string(FileAccess.get_file_as_string("res://data/" + key + ".json")))

func normalize(value):
	if value is Dictionary:
		for k in value: value[k] = normalize(value[k])
	elif value is Array:
		for i in value.size(): value[i] = normalize(value[i])
	elif value is float and value == floor(value):
		return int(value)
	return value

func rack(id, x, z, dir, kind = "rack"):
	return {"id": id, "p": Vector2(x, z), "dir": dir, "kind": kind, "assortment": {}}

func fresh():
	s = {"stage": 1, "time": 0.0, "cash": int(eco.capital), "seed": randi() % 1000000, "world": 0, "pos": Vector3(0, 0.12, 1.98), "rot": Vector2(0.35, -0.18), 
	"rep": 0.0, "open": false, "stock": {"e0": 6, "e1": 6, "e2": 6}, "hand": {}, "sealed": {"e0": 1, "e1": 1, "e2": 1}, "empty_crates": 0, "bag": {}, "prices": {}, "sold": {}, "seen": {}, "studied": {}, "sales": 0, 
	"npcs": [], "next_id": 4, "spawn": 0.0, "flags": {}, "gates": [0, 0, 0], "energy": [100, 100, 100], "door": false, "tool": 1, "pack": 0, 
	"shelves": [rack(1, -2.62, -0.95, 1), rack(2, -2.62, 1.1, 1), rack(3, 0, -2.61, 0)], 
	"staff": {}, "met": {}, "queue": [], "done": {}, "research": {}, "plant": {}, "display": {}, "mined": {}, "income": 0, "spent": 0, "last": [], 
	"ad": -1, "until": 0, "event": -1, "hot": "e0", "ends": 0, "next_event": 110, "dirt": 0.0, "wear": 0.0, "loyal": -1, "orders": [], "auto": -1, 
	"visits": [], "notes": [], "quests": [], "boost": 0.0, "zone": 0, "task_count": 0, "deliveries": [], "discovery": {}}
	Expeditions.migrate(s)
	for k in s.stock: s.seen[k] = true
	new_order("e0", 3)

func flag(k):
	return s.flags.has(k)

func mark(k):
	s.flags[k] = true

func msg(t):
	notice.emit(t)
	return false

func day():
	return 1 + int(s.time / eco.day)

func right():
	return 3 + 3 * (s.stage - 1)

func shelf(id):
	for r in s.shelves:
		if r.id == id: return r
	return null

func rack_items(r) -> Dictionary:
	if not r.has("assortment"):
		r.assortment = {}
		var old = r.get("key", "")
		if items.has(old):
			r.assortment[old] = maxi(0, int(r.get("n", 0)))
	return r.assortment

func rack_total(r) -> int:
	var total = 0
	for n in rack_items(r).values(): total += int(n)
	return total

func rack_used(r) -> int:
	var total = 0
	for k in rack_items(r): total += int(r.assortment[k]) * int(items[k].size)
	return total

func rack_limit(r) -> int:
	return 12 if r.kind == "rack" else 9

func rack_free(r, k) -> int:
	if not items.has(k) or not items[k].equipment.has(r.kind): return 0
	return maxi(0, int((rack_limit(r) - rack_used(r)) / int(items[k].size)))

func rack_count(r, k) -> int:
	return int(rack_items(r).get(k, 0))

func rack_status(r) -> String:
	var keys: Array = []
	for k in rack_items(r):
		if rack_count(r, k) > 0: keys.append(k)
	if keys.is_empty(): return "Пусто"
	if keys.size() == 1: return items[keys[0]].name + " × " + str(rack_count(r, keys[0]))
	return "Видов товара: %d · %d шт." % [keys.size(), rack_total(r)]

func rack_restock_key(r) -> String:
	for k in rack_items(r):
		if rack_free(r, k) > 0 and count(s.stock, k) > 0: return k
	return ""

func rack_remove(r, k, n) -> bool:
	var available = rack_count(r, k)
	if n < 1 or n > available: return false
	r.assortment[k] = available - n
	return true

func rack_clear(r, k) -> void :
	var n = rack_count(r, k)
	if n > 0: add(s.stock, k, n)
	rack_items(r).erase(k)
	change.emit("shelves")
	change.emit("hand")

func capacity(r, k):
	return rack_count(r, k) + rack_free(r, k)

func count(inv, k):
	return inv.get(k, 0)

func add(inv, k, n):
	if n == 0: return
	assert (items.has(k) and count(inv, k) + n >= 0)
	inv[k] = count(inv, k) + n
	if inv[k] == 0: inv.erase(k)
	if n > 0: s.seen[k] = true

func move(a, b, k, n):
	if n < 1 or count(a, k) < n: return false
	add(a, k, - n)
	add(b, k, n)
	return true

func gear_index(kind: String) -> int:
	return Gear.index(kind, int(s.get(kind, 1 if kind == "tool" else 0)))

func bag_capacity() -> int:
	return Gear.PACK[gear_index("pack")][3]

func cutter_speed() -> float:
	return Gear.CUTTER[gear_index("tool")][3]

func cutter_yield() -> int:
	return Gear.CUTTER[gear_index("tool")][4]

func cutter_regrowth() -> float:
	return Gear.CUTTER[gear_index("tool")][5]

func upgrade_gear(kind: String) -> bool:
	if kind not in ["tool", "pack"]: return false
	var next: = gear_index(kind) + 1
	var tiers: = Gear.rows(kind)
	if next >= tiers.size(): return false
	var tier: Array = tiers[next]
	if s.stage < tier[2]: return msg("Нужен зал %d" % tier[2])
	var label: String = "Резак" if kind == "tool" else "Рюкзак"
	if not spend(tier[1], label + " " + Gear.ROMAN[next] + " · " + tier[0]): return false
	s[kind] = next + int(kind == "tool")
	change.emit("gear")
	change.emit("milestone")
	return true

func space():
	var used = 0
	for k in s.bag: used += s.bag[k] * items[k].size
	return bag_capacity() - used

func take(k, n = 1):
	var size = items[k].size
	if n * size > space() or count(s.bag, k) + n > items[k].stack: return msg("Нет места • разгрузите рюкзак на складе")
	add(s.bag, k, n)
	if items[k].origin > 0: mark("found")
	return true

func unload():
	for k in s.bag.keys(): move(s.bag, s.stock, k, s.bag[k])
	for k in s.hand.keys(): move(s.hand, s.stock, k, s.hand[k])
	change.emit("hand")
	effect.emit("box")

func alchemy_ingredient(k: String) -> bool:
	return items.has(k) and int(items[k].origin)==1 and (k in ["l0","l1","l2","l3","l4","l5","l6","l7","l8","l9","l10","l11"] or k in ["li0","li1","li2","li3","li4","li5","li6","li7"])

func alchemy_take_from_depot(k: String) -> bool:
	if not s or int(s.world)!=0 or not alchemy_ingredient(k) or count(s.stock,k)<1: return false
	if not take(k,1): return false
	add(s.stock,k,-1)
	change.emit("hand")
	return true

func carry(k, amount = 6):
	if not s.hand.is_empty(): return msg("Руки заняты • верните коробку на склад")
	if not move(s.stock, s.hand, k, min(count(s.stock, k), amount)): return false
	if s.sealed.get(k, 0) > 0:
		s.sealed[k] -= 1
		s.empty_crates += 1
	change.emit("hand")
	effect.emit("box")
	return true

func put(r, k, inv, amount = 100):
	var n = min(amount, min(count(inv, k), rack_free(r, k)))
	if n <= 0: return msg("Нет места или нужно другое оборудование")
	var was = rack_count(r, k)
	r.assortment[k] = was + n
	add(inv, k, - n)
	mark("filled")
	change.emit("shelves")
	change.emit("hand")
	effect.emit("box")
	return true

const MIN_PRICE_ADJUSTMENT: = -30
const MAX_PRICE_ADJUSTMENT: = 100

func price_adjustment() -> int:

	return clampi(int(s.get("price_adjustment", 0)), MIN_PRICE_ADJUSTMENT, MAX_PRICE_ADJUSTMENT)

func price_factor() -> float:
	return 1.0 + price_adjustment() / 100.0

func price(k) -> int:
	return maxi(1, roundi(float(s.prices.get(k, items[k].price)) * price_factor()))

func price_changed() -> void :
	change.emit("shelves")
	change.emit("milestone")

func set_price_adjustment(percent: int) -> bool:
	var next: = clampi(percent, MIN_PRICE_ADJUSTMENT, MAX_PRICE_ADJUSTMENT)
	if next == price_adjustment(): return false
	s.price_adjustment = next
	price_changed()
	return true

func set_item_retail(k: String, amount: int) -> bool:
	if not items.has(k): return false
	var next: = maxi(1, amount)
	if next == price(k): return false

	s.prices[k] = float(next) / price_factor()
	price_changed()
	return true

func reset_item_retail(k: String) -> bool:
	if not s.prices.has(k): return false
	s.prices.erase(k)
	price_changed()
	return true

func buyer_price_limit(k: String, profile_id: int, personal_interest: bool = false) -> int:
	var profile: Array = eco.profiles[profile_id]
	var demand_limit: float = items[k].price * profile[5] * demand(k) * (1.0 + minf(0.13, s.rep * 0.002) + (0.14 if personal_interest else 0.0))
	return mini(int(profile[1]), floori(demand_limit))

func blend_profile_mix(weights: Array[float], favored: int, chance: float) -> void :
	if favored < 0 or favored >= weights.size(): return
	for i in weights.size(): weights[i] *= 1.0 - chance
	weights[favored] += chance

func market_reference(k: String) -> int:

	var mix: Array[float] = []
	mix.resize(eco.profiles.size())
	mix.fill(0.0 if s.sales < 2 else 1.0 / mix.size())
	if s.sales < 2: mix[0] = 1.0
	blend_profile_mix(mix, s.loyal, 0.24)
	if s.ad >= 0: blend_profile_mix(mix, int(eco.ads[s.ad][4]), 0.43)
	if s.event == 1: blend_profile_mix(mix, 6, 1.0)
	if s.display.size() >= 2: blend_profile_mix(mix, 2, 0.25)
	var mean: = 0.0
	for i in mix.size():
		if mix[i] > 0.0: mean += mix[i] * buyer_price_limit(k, i)
	return maxi(1, roundi(mean))

func demand(k):
	return items[k].demand * (1.75 if (s.event == 0 and s.hot == k) or (s.event == 6 and k == "l1") else 1.0)

func log_cash(value, why):
	s.cash += value
	if value < 0: s.spent -= value
	else: s.income += value
	s.last.push_front("%+d   %s" % [value, why])
	if s.last.size() > 12: s.last.pop_back()

func spend(n, why):
	if s.cash < n: return msg("Нужно ещё %d р." % (n - s.cash))
	log_cash( - int(n), why)
	return true

func supply(k):
	if not items.has(k) or items[k].origin != 0: return false
	var cost = ceili(6 * items[k].price * eco.wholesale)
	if not spend(cost, "Поставка • " + items[k].name): return false
	s.deliveries.append({"key": k, "at": s.time + 6})
	return true

func sell(k, n, each):
	log_cash(each * n, items[k].name)
	s.sales += n
	s.sold[k] = count(s.sold, k) + n
	s.rep += max(0.18, 1.08 + min(0.15, s.sold.size() * 0.02) - s.dirt * 0.004 - max(0.0, each / items[k].price - 1) * 0.5)
	if items[k].origin > 0 and not flag("magic"):
		mark("magic")
		change.emit("celebrate")
		if s.world == 0: msg("Первая продажа из другого мира!  +%d р.\nТеперь вы известны за пределами города." % (each * n))
	elif s.world == 0: msg("+%d р.   •   %s × %d" % [each * n, items[k].name, n])
	effect.emit("cash")
	if s.sales >= 2 and not flag("signal"):
		mark("signal")
		change.emit("signal")
	change.emit("milestone")

func repeatable_order_key() -> String:
	var keys: Array = s.seen.keys().filter( func(k): return items.has(k) and not AlchemyTrade.handles(str(k)) and not (items[k].origin in Expeditions.EXTRA and items[k].rarity == 5))
	return "e0" if keys.is_empty() else str(keys.pick_random())

func new_order(k, n):
	if items[k].origin in Expeditions.EXTRA and items[k].rarity == 5: return
	s.orders.append({"key": k, "n": n, "value": ceili(n * items[k].price * 1.35)})

func complete_order(o):
	if count(s.stock, o.key) < o.n: return msg("Сначала соберите партию на складе")
	add(s.stock, o.key, - o.n)
	s.orders.erase(o)
	sell(o.key, o.n, int(o.value / o.n))
	s.rep += 1
	mark("order")
	new_order(repeatable_order_key(), randi_range(2, 5))
	if s.stage >= 5 and s.orders.size() < 3:
		new_order(repeatable_order_key(), randi_range(6, 9))

func promote(i):
	var a = eco.ads[i]
	if not spend(a[1], a[0]): return
	s.ad = i
	s.until = s.time + a[2]
	change.emit("ad")

func gate_cost(i):
	return [0, 240, 470][i] + s.gates[i] * 135

func gate_need(i):
	return ["", "l4", "k2"][i]

func improve_gate(i):
	var k = gate_need(i)
	var lv = s.gates[i]
	if lv >= 3: return false
	if lv == 0 and i == 0:
		if not flag("fuse"): return msg("Найдите стабилизатор в этой комнате")
	elif lv == 0:
		if s.stage < i + 2 or not s.studied.has(k) or count(s.stock, k) < 1: return msg("Изучите компонент и оставьте 1 шт. на складе")
		if not spend(gate_cost(i), "Монтаж портала"): return false
		add(s.stock, k, -1)
	elif not spend(gate_cost(i), "Стабилизатор"): return false
	s.gates[i] += 1
	s.energy[i] = 100
	change.emit("portals")
	effect.emit("portal")
	return true

func teach(i):
	var a = people[i]
	s.met[i] = true
	if s.staff.has(i): return
	var k = a.gift
	if count(s.bag, k) < 1 and s.event != 7: return msg("Подарок в рюкзаке • " + items[k].name)
	if s.event != 7: add(s.bag, k, -1)
	s.staff[i] = {"xp": 0, "energy": 100.0, "mode": 0, "priority": 1}
	mark("friend")
	msg(a.name + " присоединяется к команде!")
	effect.emit("cash")
	change.emit("milestone")

func level(i):
	return 1 + mini(4, int(s.staff[i].xp / 5))

func sold_varieties(origin: int = -1) -> int:
	var result: = 0
	for k in s.sold:
		if int(s.sold[k]) <= 0 or not items.has(k): continue
		if origin < 0 or int(items[k].origin) == origin: result += 1
	return result

func business_checklist() -> Array[Dictionary]:
	match int(s.stage):
		1: return [
			{"id": "volume", "label": "Продать единиц товара", "have": int(s.sales), "need": 6}, 
			{"id": "variety", "label": "Продать видов товара", "have": sold_varieties(), "need": 3}]
		2: return [
			{"id": "order", "label": "Сдать заказ со склада", "have": int(flag("order")), "need": 1}, 
			{"id": "samples", "label": "Изучить образцов", "have": s.studied.size(), "need": 2}]
		3: return [{"id": "craft_sales", "label": "Продать видов изделий мастерской", "have": sold_varieties(4), "need": 2}]
		4:
			var goals: Array[Dictionary] = []
			for id in range(1, 4):
				goals.append({"id": "world_" + str(id), "label": "Продать товар: " + str(worlds[id].name), "have": mini(1, sold_varieties(id)), "need": 1})
			return goals
	return []

func business_pending() -> Dictionary:
	for item in business_checklist():
		if item.have < item.need: return item
	return {}

func upgrade_tip():
	match s.stage:
		1:
			if not flag("magic") or not flag("friend"): return "Продайте диковину и пригласите друга"
		2:
			if not s.studied.has("l4"): return "Изучите кристалл рассвета"
		3:
			if not flag("made") or not s.studied.has("k2"): return "Завершите синтез и изучите куб энергии"
		4:
			if not flag("chapter") or not flag("automated"): return "Соберите дневники и автоматизируйте кассу"
		_: return "Все залы открыты"
	var current: = business_pending()
	return "" if current.is_empty() else "%s · %d / %d" % [current.label, current.have, current.need]

func expand():
	var tip = upgrade_tip()
	if tip != "": return msg(tip)
	var stage = eco.upgrades[s.stage]
	if s.rep < stage[2]: return msg("Нужна репутация %d" % stage[2])
	if not spend(stage[1], stage[0]): return false
	s.stage += 1
	if s.stage == 5:
		new_order("e0", 12)
		new_order("l1", 6)
	change.emit("expand")
	effect.emit("cash")
	return true

func available_recipe(i):
	var a = recipes[i]
	if i == 14 and not (s.staff.has(9) or flag("chapter")): return false
	for k in a.cost:
		if not s.studied.has(k) and items[k].origin > 0: return false
	return true

func can_make(i):
	var a = recipes[i]
	if s.stage < 3 or s.queue.size() >= 4 or not available_recipe(i) or s.cash < a.fee: return false
	for k in a.cost:
		if count(s.stock, k) < a.cost[k]: return false
	return true

func craft(i):
	if not can_make(i): return msg("Проверьте исследования, очередь, склад и средства")
	var a = recipes[i]
	spend(a.fee, "Синтез")
	for k in a.cost: add(s.stock, k, - a.cost[k])
	s.queue.append({"id": i, "left": a.seconds})
	change.emit("machine")
	return true

func study(k):
	if not s.research.is_empty() or s.studied.has(k) or s.stage < 2 or count(s.stock, k) == 0: return false
	add(s.stock, k, -1)
	s.research = {"key": k, "left": 10.0}
	change.emit("machine")
	return true

func tick(dt):
	var was = day()
	s.time += dt
	if day() != was:
		var fee = 15 * s.stage + 10 * s.staff.size() + 4 * (s.gates[0] + s.gates[1] + s.gates[2])
		spend(min(fee, s.cash), "Аренда, питание и порталы")
		msg("День %d • новый торговый день" % day())
	for d in s.deliveries.duplicate():
		if d.at <= s.time:
			add(s.stock, d.key, 6)
			s.sealed[d.key] = s.sealed.get(d.key, 0) + 1
			s.deliveries.erase(d)
			msg("Поставка • " + items[d.key].name + " × 6")
			change.emit("hand")
			effect.emit("bell")
	for i in 3: s.energy[i] = min(100, s.energy[i] + dt * (0.45 + 0.22 * s.gates[i]))
	Expeditions.charge(s, dt)
	if s.ad >= 0 and s.time >= s.until:
		s.ad = -1
		change.emit("ad")
	if s.event >= 0 and s.time >= s.ends:
		if s.event == 6: change.emit("shelves")
		s.event = -1
	if s.time >= s.next_event:
		s.event = randi() % EVENTS.size()
		if s.event in [2, 3, 4, 7] and not s.world: s.event = 0
		if s.event in [2, 3, 4]: s.event = s.world + 1 if s.world in [1, 2, 3] else 5
		if s.event == 6 and not s.seen.has("l1"): s.event = 0
		if s.event == 8 and s.stage < 2: s.event = 1
		s.hot = s.seen.keys().pick_random()
		s.ends = s.time + 62
		s.next_event = s.time + randf_range(145, 230)
		if s.event == 5 and s.orders.size() < 4: new_order(repeatable_order_key() if AlchemyTrade.handles(str(s.hot)) else s.hot, 2)
		msg("Событие • " + EVENTS[s.event] + (" • " + items[s.hot].name if s.event == 0 else ""))
	if s.open: s.dirt = min(100, s.dirt + dt * 0.11)
	var rate = (1.65 if s.event == 8 else 1.0) * (1.8 if s.boost > s.time else 1.0) * (0.55 if s.wear > 75 else 1.0)
	if not s.research.is_empty():
		s.research.left -= dt * rate
		if s.research.left <= 0:
			var k = s.research.key
			s.studied[k] = true
			add(s.stock, k, 1)
			s.research = {}
			msg("Исследовано • " + items[k].name)
			change.emit("machine")
			effect.emit("cash")
	if not s.queue.is_empty():
		s.queue[0].left -= dt * rate
		if s.queue[0].left <= 0:
			var k = recipes[s.queue.pop_front().id].out
			add(s.done, k, 1)
			s.wear = min(100, s.wear + 12)
			mark("made")
			msg("Готово • " + items[k].name)
			change.emit("machine")
			effect.emit("cash")
	if not s.plant.is_empty() and s.plant.left > 0:
		s.plant.left = max(0, s.plant.left - dt)
		if s.plant.left == 0: change.emit("machine")

const CLOCK_REWARD: = 90

func clock_status() -> int:

	return clampi(int(s.get("clockmaker_stage", 0)), 0, 3)

func clock_tracked() -> bool:
	return clock_status() in [1, 2] and bool(s.get("clockmaker_track", true))

func clock_track(enabled: bool) -> void :
	if clock_status() not in [1, 2]: return
	s.clockmaker_track = enabled
	change.emit("milestone")

func clock_accept() -> bool:
	if s.world != 0 or int(s.gates[0]) < 1 or clock_status() != 0: return false
	s.clockmaker_stage = 1
	s.clockmaker_track = true
	change.emit("clockmaker")
	change.emit("milestone")
	return true

func clock_collect() -> bool:
	if s.world != 1 or clock_status() != 1: return false

	s.clockmaker_stage = 2
	msg("Светогриб найден. Отнесите его Мирону.")
	effect.emit("pick")
	change.emit("clockmaker")
	change.emit("milestone")
	return true

func clock_deliver() -> bool:
	if s.world != 0 or clock_status() != 2: return false
	s.clockmaker_stage = 3
	s.clockmaker_track = false
	log_cash(CLOCK_REWARD, "Первый особый заказ · часовая мастерская")
	msg("Мирон принял образец  •  +%d р." % CLOCK_REWARD)
	effect.emit("cash")
	change.emit("clockmaker")
	change.emit("milestone")
	return true

func next_hint(touch: bool = true) -> Dictionary:
	if s.world in Expeditions.EXTRA:
		var step: Dictionary = s.expeditions.get(s.world, {})
		var act: String = "«Действие»" if touch else "E"
		if step.get("claimed", false): return {"title": "Возвращайтесь с добычей", "body": "У входа в мир стоит обратное кольцо. Подойдите и нажмите " + act + ".", "id": "exp_return"}
		if step.get("opened", false): return {"title": "Хранилище доступно", "body": "Идите дальше третьего узла. Подойдите к пьедесталу и нажмите " + act + ".", "id": "exp_vault"}
		return {"title": "Найдите схему трёх узлов", "body": "Стойка со схемой находится у обратного кольца справа. Подойдите и нажмите " + act + ".", "id": "exp_nodes"}
	if s.stage == 5 and not s.world and not clock_tracked():
		var world: = Expeditions.next_world(self)
		if world: return {"title": "Дальние экспедиции", "body": "Магазин → Порталы → Карта дальних экспедиций. В портальной комнате есть отдельный терминал.", "id": "exp_map"}
	return preload("res://scripts/goal_guide.gd").next(self, touch)

func business_goal(fallback: String) -> String:
	var pending: = business_pending()
	return fallback if pending.is_empty() else "%s  ·  %d / %d" % [pending.label, pending.have, pending.need]

func goal():
	if s.world in Expeditions.EXTRA:
		var step: Dictionary = s.expeditions.get(s.world, {})
		if step.get("claimed", false): return "Артефакт забран • вернитесь в магазин"
		if step.get("opened", false): return "Заберите находку в хранилище"
		return "Настройте три узла · %d / 3" % int(step.get("step", 0))
	if clock_tracked(): return "Заказ Мирона · " + ("найди светогриб" if clock_status() == 1 else "доставь светогриб")
	if not flag("filled"): return "Возьмите коробку справа у склада и заполните стеллаж"
	if not flag("opened"): return "Откройте магазин у входа или в управлении"
	if not flag("signal"): return "Обслужите у кассы двух покупателей  •  %d / 2" % s.sales
	if not flag("moved"): return "За центральным стеллажом что-то гудит…"
	if not flag("fuse"): return "Откройте тайную дверь и найдите стабилизатор"
	if not s.gates[0]: return "Почините кольцо в потайной комнате"
	if not flag("found"): return "Пройдите в Люморию и соберите местное растение"
	if not flag("magic"): return "Выставьте диковину из рюкзака на пустую полку и продайте"
	if not flag("friend"): return "Найдите жителя Люмории и принесите подарок"
	if s.stage == 1: return business_goal("Расширьте магазин в управлении")
	if s.stage == 2: return business_goal("Откройте мастерскую") if s.studied.has("l4") else "Изучите кристалл рассвета и откройте мастерскую"
	if not s.gates[1]: return "Установите портал Кубариума • кристалл рассвета"
	if s.stage == 3: return business_goal("Расширьте магазин") if flag("made") and s.studied.has("k2") else "Запустите синтез, изучите куб энергии и расширьтесь"
	if not s.gates[2]: return "Установите портал Хроноса • куб энергии"
	if not flag("chapter"): return "Найдите записи владельца во всех трёх мирах"
	if not flag("automated"): return "Доверьте кассу сотруднику и дождитесь оплаты"
	if s.stage < 5: return business_goal("Откройте межпространственный центр")
	var world: = Expeditions.next_world(self)
	if world: return "Карта экспедиций · " + str(worlds[world].name)
	return "Все экспедиции пройдены • пополняйте коллекцию"
