extends RefCounted
## Single paid batch; one save covers BOTH sides of every inventory transfer.
## No pending SKU, payout callback, second clock, gold grant or input recycling.
const SAVE_KEY := "copper_forge_v1"
const FEEDS := ["sun", "slag", "twin"]
const NAMES := {"sun":"Медный катализатор", "slag":"Шлаковое ядро", "twin":"Двойной сплав"}
const INPUTS := {"sun":["x6_0"], "slag":["x6_1"], "twin":["x6_0","x6_1"]}
const OUTPUTS := {"sun":{0:"x6_4",1:"x6_5"}, "slag":{1:"x6_5",2:"x6_6"}, "twin":{2:"x6_7"}}
const FORMS := ["Слиток", "Пластина", "Деталь"]
const TARGET := {"sun":3,"slag":5,"twin":6}
const GRADES := ["обычное","хорошее","высокое","исключительное"]
const RUN := ["idle","loading","heating","casting","cooling"]
const STOP := ["idle","loaded","hot","cast","ready"]
const DURATIONS := [0.,1.34,1.84,2.22,2.48]
const STATION := {
	"idle":"prep","loading":"prep","loaded":"heat","heating":"heat",
	"hot":"cast","casting":"cast","cast":"cool","cooling":"cool","ready":"cool"
}
const TEXT := {
	"idle":"01 · Выберите сырьё", "loading":"01 · Подача", "loaded":"02 · Настройте жар",
	"heating":"02 · Плавка", "hot":"03 · Выберите форму", "casting":"03 · Отливка",
	"cast":"04 · Запустите охлаждение", "cooling":"04 · Охлаждение", "ready":"04 · Заберите изделие"
}
var app
var state: Dictionary
var busy := false

func install(a) -> void:
	app = a
	if not app.s.has(SAVE_KEY): app.s[SAVE_KEY] = {}
	if app.s[SAVE_KEY] is Dictionary:
		state = app.s[SAVE_KEY]
	# Never interpret a damaged or unknown record as a paid, refundable batch.
	# Records from a future version remain untouched, not silently discarded.

func _valid() -> bool:
	if not app.s.get(SAVE_KEY) is Dictionary or not is_same(app.s[SAVE_KEY],state): return false
	if state.is_empty(): return true
	if not state.has_all(["version","feed","paid","step","start","dial","form"]): return false
	if state.version != 1 or not state.feed is String or not INPUTS.has(state.feed): return false
	if not state.paid is Array or state.paid != INPUTS[state.feed]: return false
	if not state.step is int or state.step < 1 or state.step > 4: return false
	if not (state.start is int or state.start is float) or not is_finite(float(state.start)) or state.start < 0. or state.start > now(): return false
	if not state.dial is int or not state.form is int: return false
	if state.step == 1 and state.dial != 0: return false
	if state.step >= 2 and (state.dial < 1 or state.dial > 7): return false
	return state.form == -1 if state.step < 3 else OUTPUTS[state.feed].has(state.form)

func now() -> float:
	return float(app.s.time)

func opened() -> bool:
	return int(app.s.world)==6 and app.world != null and app.world.progress.get("opened") == true

func pressure() -> bool:
	var wash = app.recon_activity
	# The original paired-valve module owns the numbers. The 6-bar leak on
	# the direct leg is deliberately *not* a valid proof of confirmation.
	if not is_instance_valid(wash) or wash.world != 6: return false
	if wash.rec.get("ready") != true and wash.rec.get("claimed") != true: return false
	return wash.state.get("inlet") == 8 and wash.state.get("bypass") == 2

func powered() -> bool:
	# A paid batch keeps its sealed charge if the legacy two-day timer rolls over.
	return not state.is_empty() and _valid() or pressure()

func grade_for(feed: String, dial: int) -> int:
	return maxi(0,3-absi(dial-int(TARGET[feed])))

func grade() -> int:
	return grade_for(state.feed,state.dial) if not state.is_empty() and state.dial > 0 else 0

func duration() -> float:
	if state.is_empty(): return 0.
	return float(DURATIONS[state.step]) - (.34*grade() if state.step == 4 else 0.)

func phase() -> String:
	if not _valid(): return "blocked"
	if state.is_empty(): return "idle"
	return RUN[state.step] if now()-state.start < duration() else STOP[state.step]

func progress() -> float:
	if state.is_empty() or not _valid(): return 0.
	return clampf((now()-state.start)/duration(),0.,1.)

func shape() -> int:
	return 0 if not _valid() or state.is_empty() else maxi(0,state.form)

func product() -> String:
	if not _valid() or state.is_empty() or state.form < 0: return ""
	return OUTPUTS[state.feed][state.form]

func _catalog(sku: String) -> bool:
	return app.g.items.has(sku) and int(app.g.items[sku].origin) == 6 and int(app.g.items[sku].size) > 0

func can_pay(feed: String) -> bool:
	if not INPUTS.has(feed): return false
	for sku: String in INPUTS[feed]:
		if not _catalog(sku) or app.g.count(app.s.bag,sku)<1: return false
	for sku: String in OUTPUTS[feed].values():
		if not _catalog(sku): return false
	return true

func can_fit(keys: Array) -> bool:
	# Every recipe has distinct inputs. Preflight the entire group before g.take.
	var required := 0
	for sku: String in keys:
		if not _catalog(sku) or app.g.count(app.s.bag,sku)>=app.g.items[sku].stack: return false
		required += int(app.g.items[sku].size)
	return required <= app.g.space()

func instruction() -> String:
	var p := phase()
	if p == "blocked": return "Запись партии повреждена. Загрузите другую копию."
	if not opened(): return "Откройте шлюз: Подача → Розжиг → Сброс."
	if p == "idle":
		if not pressure(): return "Промывка: I на 8, II на обход, подтвердите на III."
		if not can_pay("sun") and not can_pay("slag"): return "Нужен катализатор или ядро. Образцы вдоль главной дороги."
	if p == "ready":
		if not can_fit([product()]): return "04 · Нет места. Изделие ждёт в цехе."
		return "04 · Заберите: " + str(app.g.items[product()].name)
	if p in RUN and p != "idle": return "%s · %d %%" % [TEXT[p],floori(progress()*100.)]
	return TEXT[p]

func prompt(key: String) -> String:
	if key not in ["prep","heat","cast","cool"]: return ""
	var p := phase()
	if p == "blocked" or not opened(): return instruction()
	if key == "prep" and p != "idle": return "Проверить партию · возврат сырья"
	if key != STATION[p]: return instruction()
	match p:
		"idle":
			if not pressure(): return "Нужна промывка · как включить?"
			return "Выбрать сырьё из рюкзака" if can_pay("sun") or can_pay("slag") else "Сырьё · где найти образцы?"
		"loaded": return "Настроить жар · " + NAMES[state.feed]
		"hot": return "Выбрать форму и наклонить ковш"
		"cast": return "Включить охлаждение · %.1f с" % (DURATIONS[4]-.34*grade())
		"ready":
			if not can_fit([product()]): return "Нет места. Изделие ждёт разгрузки."
			return "Забрать: " + str(app.g.items[product()].name)
	return instruction()

func _reply(text: String, changed := false, cue := "") -> Dictionary:
	return {"text":text, "changed":changed, "cue":cue}

func _advance(step: int) -> void:
	state.step = step
	state.start = now()

func _mutate(action: String, value: Variant) -> Dictionary:
	var p := phase()
	if p == "blocked" or not opened(): return _reply(instruction())
	match action:
		"load":
			if p != "idle" or not pressure(): return _reply(instruction())
			if not value is String or not can_pay(value): return _reply("Не хватает образцов в рюкзаке.")
			# No coroutine or signal occurs between debit and the paid receipt.
			for sku: String in INPUTS[value]: app.g.add(app.s.bag,sku,-1)
			state.merge({"version":1,"feed":value,"paid":INPUTS[value].duplicate(),"dial":0,"form":-1})
			_advance(1)
			return _reply("Подача запущена. Дальше пульт 02: настройте жар.",true)
		"heat":
			if p != "loaded" or not value is int or value<1 or value>7: return _reply(instruction())
			state.dial = value
			_advance(2)
			return _reply("Плавка · качество %s. Дальше пульт 03: форма." % GRADES[grade()],true)
		"cast":
			if p != "hot" or not value is int or not OUTPUTS[state.feed].has(value): return _reply(instruction())
			state.form = value
			_advance(3)
			return _reply("Ковш опускается. Затем пульт 04: охлаждение.",true)
		"cool":
			if p != "cast": return _reply(instruction())
			_advance(4)
			return _reply("Охлаждение. Когда загорится зелёный, заберите изделие здесь.",true)
		"collect":
			if p != "ready": return _reply(instruction())
			var sku := product()
			if not can_fit([sku]) or not app.g.take(sku,1): return _reply("Разгрузите рюкзак на складе. Изделие останется на пульте 04.")
			var msg := "В рюкзаке: %s ×1 · качество %s" % [app.g.items[sku].name,GRADES[grade()]]
			state.clear()
			return _reply(msg,true,"pick")
		"cancel":
			if p == "idle": return _reply("Партии нет.")
			if not can_fit(state.paid): return _reply("Нет места для возврата. Партия сохранена.")
			for sku: String in state.paid:
				if not app.g.take(sku,1): return _reply("Партия сохранена. Освободите место.")
			state.clear()
			return _reply("Сырьё возвращено в рюкзак. Партия отменена.",true,"box")
	return _reply("")

func execute(action: String, value: Variant = null) -> Dictionary:
	# If a storage error occurs, neither the item nor its receipt may advance.
	if busy or app.switching or not app.playing or not opened(): return _reply("")
	busy=true
	var old: Array=[]
	var ledger := [state,app.s.bag,app.s.flags,app.s.seen]
	for entry: Dictionary in ledger: old.append(entry.duplicate(true))
	var result := _mutate(action,value)
	if result.changed and not app.save_game():
		result = _reply("Запись не удалась. Изменения отменены. Повторите действие.")
	if not result.changed:
		for i in ledger.size():
			if ledger[i] != old[i]:
				ledger[i].clear()
				ledger[i].merge(old[i])
	busy=false
	return result
