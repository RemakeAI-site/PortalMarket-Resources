extends RefCounted

## Finite field experiment, independent of the old nodes, contract and regrowth.
## No tradeable staging item: the insulated sampler only holds ONE locked signal.
## A sample's ownership moves through [ice → sampler → chamber → spent]. Only
## release() may create a SKU, atomically in the existing inventory via g.take.
## All moving phases reference the persisted game clock, never wall-clock time.
const SAVE_KEY := "frozen_signals_v1"
const NAMES := {"light":"Полярная нить","echo":"Эхо сна"}
const SKU := {"light":"x5_1","echo":"x5_2","bank":"x5_1"}
const POWERS := {"light":[2,1],"echo":[3,2]}
const DURATION := 1.18
const SPIN_UP := .92
const PERIOD := 3.65
const RELEASE := 1.18

var app
var state: Dictionary

func install(a) -> void:
	app = a
	# Additive migration. Never clear or rewrite old expedition or contract data.
	var old: Variant = app.s.get(SAVE_KEY)
	if not (old is Dictionary):
		old = {}
		app.s[SAVE_KEY] = old
	state = old
	for key: String in ["light", "echo"]:
		if not state.get(key) is bool: state[key] = false
		var timer: Variant = state.get(key+"_at")
		if not _numeric(timer) or float(timer) < 0. or float(timer) > now():
			state[key+"_at"] = -1.
		if not _integer(state.get(key+"_miss"), 0, 3): state[key+"_miss"] = 0
	if not _integer(state.get("bank"),0,3): state.bank = 0
	if not _numeric(state.get("bank_at")) or state.bank_at < 0. or state.bank_at > now():
		state.bank_at = now()
	if not state.get("sample") is String or not NAMES.has(state.sample) or state[state.sample]:
		reset_chamber()
	if not state.get("inserted") is bool: state.inserted = false
	if not _integer(state.get("dial"),1,3): state.dial = 1
	if not _integer(state.get("pulse"),0,2) or not state.inserted: state.pulse = 0
	if not _numeric(state.get("started")) or state.started < 0. or state.started > now():
		state.started = now()

func _numeric(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))

func _integer(v: Variant, lo: int, hi: int) -> bool:
	return v is int and v >= lo and v <= hi

func now() -> float:
	return float(app.s.time)

func opened() -> bool:
	return bool(app.world.progress.get("opened",false))

func reset_chamber() -> void:
	state.sample = ""
	state.inserted = false
	state.pulse = 0
	state.started = 0.
	state.dial = 1

func signal_age(key: String) -> float:
	var at: float = state[key+"_at"]
	return now() - at if at >= 0. else -1.

func aligned(key: String) -> bool:
	# Two missed passes widen the catch; the third holds the window open.
	var age := signal_age(key) - SPIN_UP
	var misses: int = state[key+"_miss"]
	if age < 0.: return false
	var width := (1.92 if key == "light" else 1.57) + .58*misses
	return misses >= 3 or fposmod(age, PERIOD) <= width

func trace(key: String) -> String:
	if state[key] or state.sample == key: return "spent"
	var age := signal_age(key)
	if age < 0.: return "idle"
	if age < SPIN_UP: return "scan"
	return "align" if aligned(key) else "hold"

func heating() -> bool:
	return state.inserted and state.pulse > 0 and now()-state.started < DURATION

func thaw() -> String:
	if not state.inserted: return "idle"
	if heating(): return "heating"
	if state.pulse == 2: return "ready"
	return "loaded"

func progress() -> float:
	if not state.inserted: return 0.
	var step: float = state.pulse
	if heating(): step -= 1.0 - clampf((now()-state.started)/DURATION, 0., 1.)
	return step*.5

func required() -> int:
	if not state.inserted or state.pulse >= 2: return 0
	return POWERS[state.sample][state.pulse]

func bank_moving() -> bool:
	return state.bank==2 and now()-state.bank_at < RELEASE

func can_pack(key: String) -> bool:
	var sku: String = SKU[key]
	if not app.g.items.has(sku): return false
	var good: Dictionary = app.g.items[sku]
	return app.g.space() >= good.size and app.g.count(app.s.bag,sku) < good.stack

func prompt(key: String) -> String:
	if key in ["echo","bank","read"] and not opened(): return "Сначала откройте север: три узла"
	if key in ["light","echo"]:
		if state[key]: return "Сигнал извлечён"
		if not state.sample.is_empty():
			return "Проба уже в лаборатории" if state.inserted else "Отнесите пробу на станцию «Вектор»"
		match trace(key):
			"idle": return "Сканировать лёд"
			"scan": return "Поиск сигнала…"
			"hold": return "Ждите импульс с меткой «Захват»"
			"align": return "Захват · извлечь «%s»" % NAMES[key] if can_pack(key) else "Освободите место в рюкзаке"
	if key == "desk": return "Маршруты проб и теплообмен"
	if key == "read": return "Прочесть запись капсулы 07"
	if key == "bank":
		match state.bank:
			0: return "Проверить капсулу 07"
			1: return "Открыть капсулу 07"
			2: return "Шлюз открывается…" if bank_moving() else "Забрать снежное волокно"
			_: return "Капсула пуста"
	if key in ["dial","thaw"]:
		if state.sample.is_empty():
			return "Обе пробы обработаны" if state.light and state.echo else "Нужна проба из восточных гротов"
		if not state.inserted: return "Поместить «%s» в камеру" % NAMES[state.sample]
		if heating(): return "Оттаивание · %d %%" % roundi(progress()*100.)
		if state.pulse == 2: return "Забрать: " + str(app.g.items[SKU[state.sample]].name)
		if key == "dial":
			return "Мощность %d → %d  ·  цель %d" % [state.dial, state.dial%3+1, required()]
		if state.dial != required():
			return "Справа выставьте %d · сейчас %d" % [required(),state.dial]
		return "Дать импульс %d/2  ·  мощность %d" % [state.pulse+1,state.dial]
	return ""

func field_note() -> String:
	if not state.sample.is_empty():
		if not state.inserted: return "В термосе: «%s». Идите на запад к станции «Вектор», к камере 01." % NAMES[state.sample]
		if heating(): return "Камера 01: оттаивание «%s»." % NAMES[state.sample]
		if state.pulse == 2: return "Камера 01: товар готов. Нажмите на стекло, чтобы забрать его."
		return "Камера 01: мощность %d из 3. На правой панели выберите %d, затем нажмите на стекло." % [state.dial, required()]
	if not state.light: return "На востоке войдите в ледник с юга. Сканер первой пробы стоит справа перед Сердцем."
	if not state.echo: return "Вторая проба за Сердцем Ледника, за северной границей. Нужны три узла: Вход → Каталог → Сейф."
	return "Обе пробы расшифрованы. Сигналы больше не повторятся."

func _reply(text: String, cue: String = "", changed := false) -> Dictionary:
	return {"text":text,"cue":cue,"changed":changed}

func act(key: String) -> Dictionary:
	if key in ["echo","bank","read"] and not opened():
		return _reply("Север закрыт: Вход → Каталог → Сейф", "miss")
	if key in ["light","echo"]:
		if state[key]: return _reply("Лёд молчит. Эта проба уже получена.")
		if not state.sample.is_empty(): return _reply(field_note())
		match trace(key):
			"idle":
				state[key+"_at"] = now()
				return _reply("Сканирую лёд. На сигнале «Захват» включите съёмник.", "scan", true)
			"scan": return _reply("Ещё мгновение…")
			"hold":
				state[key+"_miss"] = mini(3,state[key+"_miss"]+1)
				return _reply("Волна ушла. Дождитесь метки «Захват» и нажмите снова.", "miss", true)
			"align":
				if not can_pack(key):
					return _reply("Нет места. Разгрузите рюкзак: сигнал сохранён.", "miss")
				state.sample = key
				return _reply("«%s» в термосе. На запад, к камере 01 станции «Вектор»." % NAMES[key], "extract", true)
	if key == "read":
		if state.bank >= 3: return _reply("07 · Последний моток передан на поверхность.", "chime")
		return _reply("07 · Нить первого сияния. Капсула справа от входа, у лестницы.", "chime")
	if key == "bank":
		match state.bank:
			0:
				state.bank = 1
				return _reply("07 · Волокно цело. Давление в норме. Можно открывать.", "scan", true)
			1:
				state.bank = 2
				state.bank_at = now()
				return _reply("Снята пломба. Дождитесь выдвижения лотка.", "release", true)
			2:
				if bank_moving(): return _reply("Лоток выдвигается…")
				return release(key)
			_: return _reply("Архивная ячейка 07 пуста.")
	if key in ["dial","thaw"]:
		if state.sample.is_empty(): return _reply(field_note())
		if not state.inserted:
			state.inserted = true
			return _reply("Установите %d на правой панели, затем нажмите на стекло." % required(), "insert", true)
		if heating(): return _reply("Подождите, пока погаснет оранжевый обод.")
		if state.pulse == 2: return release(state.sample)
		if key == "dial":
			state.dial = state.dial%3+1
			var cue := "Нажмите на стекло" if state.dial == required() else "Нужно %d" % required()
			return _reply("Мощность %d из 3. %s." % [state.dial,cue], "chime", true)
		if state.dial != required():
			return _reply("Защита остановила нагрев. Справа выберите %d." % required(), "miss")
		state.pulse += 1
		state.started = now()
		if state.pulse == 1: return _reply("Первый импульс принят. Дальше мощность %d." % required(), "heat", true)
		return _reply("Последний импульс. Заберите товар, когда обод станет зелёным.", "heat", true)
	return _reply("")

func release(key: String) -> Dictionary:
	if not SKU.has(key): return _reply("")
	if key == "bank":
		if not opened() or state.bank != 2 or bank_moving(): return _reply("")
	elif state.sample != key or state[key] or thaw() != "ready": return _reply("")
	var sku: String = SKU[key]
	if not app.g.items.has(sku) or int(app.g.items[sku].origin) != 5: return _reply("")
	if not app.g.take(sku,1):
		return _reply("Нет места. Проба останется здесь до разгрузки рюкзака.", "miss")
	if key == "bank": state.bank = 3
	else:
		state[key] = true
		reset_chamber()
	return _reply("В рюкзаке: " + str(app.g.items[sku].name) + " ×1", "ready", true)
