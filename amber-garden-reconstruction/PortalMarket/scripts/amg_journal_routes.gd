extends RefCounted
## A short reading for each instrument. This class describes controls; it
## never grants a crop, changes the timer or saves anything.
const H=preload("res://scripts/amg_hybrid.gd")
var ledger
var state:Dictionary
var g
var site:=""
var selected:=-1
var emblem:=-1
var tab:=0
var receipt:Dictionary={}
var title:=""
var status:=""
var heading:=""
var hint:=""
var tint:="ffdb95"
var meter:=0.
var buttons:Array=[]
var touch_id:=""
var kinds:Array=[]

func reading(l,key:String,pick:int,mode:int,claim:Dictionary,caption:String)->void:
	ledger=l
	state=l.state
	g=l.app.g
	site=key
	title=caption
	selected=pick
	emblem=pick
	tab=mode
	receipt=claim
	status="Семена %d/%d   ·   Мест в сумке: %d"%[ledger.loadout(),H.LIMIT,g.space()]
	var i:=int(key.right(1)) if key.right(1).is_valid_int() else -1
	if not claim.is_empty():
		_good(claim.key,true,claim.id)
		return
	if key.begins_with("seed"):_wild(i)
	elif key.begins_with("plot"):_bed(i)
	elif key.begins_with("tap"):_tap(i)
	elif key=="archive":_archive()
	elif key=="irrigation":_valve()
	elif key=="pair":_pair()
	elif key=="mould":_cast()
	else:_scope()
	if buttons.is_empty():_action("leave","Отойти")

func _action(id:String,text:String,arg:=-1,enabled:=true,cmd:="")->void:
	buttons.append([id,text,id if cmd.is_empty() else cmd,arg,enabled])

func _pick(options:Array)->void:
	kinds=options
	if selected not in kinds:selected=kinds[0] if not kinds.is_empty() else -1
	emblem=state.plots[selected].kind if site=="irrigation" and selected>=0 else selected
func _picker(cmd:String,text:String,enabled:=true)->void:
	if kinds.size()>1:_action("prev","‹ Назад")
	_action(cmd,text,selected,enabled)
	if kinds.size()>1:_action("next","Далее ›")
func _held(which:Array)->Array:
	var out:=[]
	for i:int in 12:
		if which[i]>0:out.append(i)
	return out
func _wild(i:int)->void:
	var k:int=H.WILD[i]
	emblem=k
	status="Семенная коробочка  ·  Футляр %d/%d"%[ledger.loadout(),H.LIMIT]
	heading=H.detail(k)
	if ledger.available(i):
		if ledger.loadout()>=H.LIMIT:
			hint="Футляр полон. Посадите семя или сдайте запас в Семенной архив под куполом."
			return
		hint="Сохраните семя в футляре. "+("Пара: "+H.partners(k)+"." if not H.matches(k).is_empty() else H.TALE[k])
		_action("pick","Взять семя")
		touch_id="pick"
	else:
		title="Коробочка · "+str(H.NAMES[k])
		heading="%s в футляре: %d"%[H.NAMES[k],state.seeds[k]]
		hint="За мостиком справа найдите Листовую станцию. Новое семя через %d с."%ceili(state.due[i]-ledger.now())
		meter=ledger.progress(state.due[i],ledger.day())
		_action("leave","К чашам")

func _bed(i:int)->void:
	var p:Dictionary=state.plots[i]
	var k:int=p.kind
	if k>=0:emblem=k
	if k<0:
		if not p.prepared:
			heading="Ложе ещё не открыто"
			hint="Проведите по чаше, чтобы разбудить перламутровую крошку."
			_action("prepare","Открыть ложе")
			touch_id="prepare"
			return
		_pick(_held(state.seeds))
		if selected<0:
			heading="Здесь можно посадить семя"
			hint="Возьмите семя из чаши под гигантским цветком у врат или из архива под куполом."
			return
		heading="%s   × %d"%[H.NAMES[selected],state.seeds[selected]]
		hint=H.detail(selected)+". Пара: "+H.partners(selected)+"."
		_picker("sow","Посадить")
		touch_id="sow"
		return
	title="%s  ·  %s"%[H.PLACES[i],H.NAMES[k]]
	status="%s   /   %d из 5    ·    Свет: %s"%[H.STAGE[p.stage],p.stage+1,H.SIGNS[H.LIGHT[k]]]
	meter=p.stage*.25
	if p.until>0:
		meter+=.25*ledger.progress(p.until,H.duration(k,p.stage))
		heading=["Семя впитывает радугу","Росток тянется к линзе","Бутон раскрывается","Созревает урожай"][p.stage]
		hint="Осталось %.1f с. Можно отойти, всё сохранится."%maxf(0.,p.until-ledger.now())
		return
	match p.stage:
		0:
			heading="Зажгите каплю воды"
			hint="Коснитесь семени или откройте вентиль снаружи у южной двери."
			_action("water","Полить")
			touch_id="water"
		1:
			heading="Световой знак · "+str(H.SIGNS[H.LIGHT[k]])
			hint="Настройте линзу над чашей. Она не зависит от времени суток." if p.lens==-1 else "Луч не совпал. Переключите линзу: росток в безопасности."
			_lights("light",p.lens)
		2:
			if p.knot:
				heading="Узелок тени"
				hint="Проведите кистью по фиолетовой петле вокруг бутона."
				_action("unwind","Распутать")
				touch_id="unwind"
			else:
				heading="Искра в бутон"
				hint="Коснитесь бутона. Затем соберите урожай или создайте пару."
				_action("nourish","Вложить искру")
				touch_id="nourish"
		3:_bloom(i,k,p)
		4:_good(H.SKU[k],false,p.id,k)

func _lights(cmd:String,current:int)->void:
	for n:int in 2:
		_action(cmd+str(n),("✓ " if n==current else "")+str(H.SIGNS[n]),n,n!=current,cmd)

func _bloom(i:int,k:int,p:Dictionary)->void:
	var link:Dictionary=state.pair
	heading="Цветение  ·  "+str(g.items[H.SKU[k]].name)
	if ledger.locked(i):
		if link.b<0:
			heading="Пыльца на кисти · "+str(H.NAMES[k])
			hint="Несите кисть к другому цветку: "+H.partners(k)+". Урожай сохранится."
			_action("leave","Нести кисть")
			_action("clear","Снять пыльцу")
		else:
			heading="Пара собрана"
			hint="Завершите пару у стола Б + А слева от входа."
		return
	if p.pollinated:
		hint="Пара дала семя. Теперь можно собрать обычный урожай."
	elif link.a>=0 and link.b<0:
		var candidate:int=ledger.preview(i)
		if candidate<0:
			var donor:int=state.plots[link.a].kind
			hint="Не подходит для «%s». Ищите: %s."%[H.NAMES[donor],H.partners(donor)]
		else:
			heading=str(H.NAMES[state.plots[link.a].kind])+" × "+str(H.NAMES[k])
			hint="Гибрид: "+str(H.NAMES[candidate])+". Завершите пару у стола Б + А."
			_action("pollinate","Перенести пыльцу")
			touch_id="pollinate"
	elif link.a<0 and not H.matches(k).is_empty():
		hint="Пара: "+H.partners(k)+". Возьмите пыльцу или дайте созреть."
		_action("brush","Взять пыльцу")
		touch_id="brush"
	else:hint="Конечная форма. Бутон готов дать ценный урожай." if H.matches(k).is_empty() else "На столе ещё ждёт другая пара. Можно сразу получить плод."
	_action("ripen","Дать созреть")

func _good(sku:String,obtained:bool,ticket:int,k:=-1)->void:
	var it:Dictionary=g.items[sku]
	heading=str(it.name)+"  × 1"
	status="%s   ·   %d р.   ·   В сумке: %d мест"%[g.RARITY[it.rarity],g.price(sku),g.space()]
	meter=1.
	if obtained:
		tint="9ce9bd"
		hint="Товар в рюкзаке. В магазине: склад → коробка → полка."
		_action("leave","Готово")
		return
	var room:bool=ledger.fits(sku)
	hint="Нужно места: %d. Снимите товар и доставьте в магазин."%it.size if room else "Сумка или стопка заполнена. Товар ждёт здесь."
	_action("claim" if k<0 else "harvest","В рюкзак" if room else "В резерве",ticket,room)
	if room:touch_id="claim" if k<0 else "harvest"
	else:
		tint="ffb494"
		_action("leave","Разгрузиться")
	if k>=0 and H.RESIN[k]>=0 and state.flask.phase=="empty" and room:
		hint="В сумку один товар или "+str(H.RESIN_NAMES[H.RESIN[k]]).to_lower()+" в колбу."
		_action("sap","Вместо плода: смола",ticket)

func _pair()->void:
	var q:Dictionary=state.pair
	if q.a<0:
		heading="Выберите два цветка"
		hint="Вырастите Зарю и Копал. Кистью перенесите пыльцу между цветами."
		return
	var a:int=state.plots[q.a].kind
	if q.b<0:
		heading="Кисть · "+str(H.NAMES[a])
		hint="Найдите второе цветущее растение. Подходит: "+H.partners(a)+"."
		_action("leave","Нести кисть")
		_action("clear","Очистить")
		return
	var k:int=ledger.pair_child()
	emblem=k
	status=H.pair_label(k)
	heading=H.NAMES[k]
	if q.ready:
		meter=1.
		if ledger.loadout()>=H.LIMIT:
			hint="Футляр полон. Архив под куполом примет запас. Семя подождёт."
			return
		hint="Снимите семя и посадите в чашу. Родители тоже дадут урожай."
		_action("extract","Забрать семя")
		touch_id="extract"
	elif q.until>0:
		hint="Коробочка формируется. До созревания %.1f с."%maxf(0.,q.until-ledger.now())
		meter=ledger.progress(q.until,H.LINK_TIME)
	elif H.TOOL[k] and not state.prism:
		hint="Настройте двойную призму под куполом. Пара подождёт."
		_action("leave","К цветоскопу")
		_action("clear","Разделить")
	elif q.lens!=H.LIGHT[k]:
		hint="Соедините цветы через знак «%s» на столе."%H.SIGNS[H.LIGHT[k]] if q.lens<0 else "Линза гаснет. Выберите «%s»."%H.SIGNS[H.LIGHT[k]]
		_lights("align",q.lens)
		_action("clear","Разделить")
	else:
		hint=H.TALE[k]+" Соедините два отблеска."
		_action("link","Соединить")
		_action("clear","Разделить")
		touch_id="link"

func _scope()->void:
	if site=="scope" and not state.prism:
		heading="Двойная призма"
		hint="Установите фокус для особой пары: Солнечный лотос и Янтарная орхидея."
		_action("prism","Настроить")
		touch_id="prism"
		return
	var seen:=[]
	for i:int in 12:
		if ledger.known(i):seen.append(i)
	_pick(seen)
	if selected<0:
		heading="Видов пока не открыто"
		hint="Снимите семя у врат. Лупа подскажет подходящие пары, не расходуя запас."
		return
	heading=H.NAMES[selected]
	var sample:bool=selected==state.sample
	hint="Пара: "+H.partners(selected)+". "+H.detail(selected)+"." if sample else "Поместите отпечаток под лупу, чтобы увидеть его световой знак и возможные пары."
	_picker("inspect","Изучено" if sample else "Изучить",not sample)
	if not sample:touch_id="inspect"

func _valve()->void:
	_pick([0,1,2,3])
	heading="Канал  ·  "+str(H.PLACES[selected])
	var p:Dictionary=state.plots[selected]
	if p.kind<0:hint="Пустая чаша. Переведите вентиль на другое место."
	elif not ledger.waterable(selected):hint="Эта чаша уже получила воду."
	else:hint="Семя «%s» ждёт. Направьте воду в этот канал."%H.NAMES[p.kind]
	if selected!=state.route:
		_picker("route","Направить")
	elif ledger.waterable(selected):
		_picker("flow","Подать воду")
		touch_id="flow"
	else:
		_picker("route","Выбрано",false)
	if ledger.grown_types()>=2 or ledger.raining:
		var thirsty:=false
		for i:int in 4:
			if ledger.waterable(i):thirsty=true
		if thirsty:
			_action("flow_all","Дождь" if ledger.raining else "Во все")
			hint="Тёплый дождь! Откройте все каналы." if ledger.raining else "Два вида выращены. Доступен полив всех новых семян."
	else:status="Для общего полива вырастите два разных вида"

func _archive()->void:
	var stored:int=ledger.stored_total()
	status="Футляр %d/10  ·  Архив %d/10"%[ledger.loadout(),stored]
	if tab==0:
		heading="Дар оранжереи"
		hint="Одно семя на выбор за игровой день. Здесь хранят запас семян."
		if ledger.available(8):_action("gift","Выбрать")
		else:hint="Новый дар через %d с. Архив открыт для хранения."%ceili(state.due[8]-ledger.now())
		_action("deposit","Оставить",-1,ledger.loadout()>0 and stored<H.LIMIT)
		_action("return","Забрать",-1,stored>0 and ledger.loadout()<H.LIMIT)
		return
	_pick([0,1,2,3,4,5] if tab==1 else _held(state.seeds if tab==2 else state.stored))
	if selected==-1:
		heading="Пусто"
		hint="Вернитесь в архив."
	else:
		heading=H.NAMES[selected]
		hint=H.detail(selected)+". В футляре: %d, в архиве: %d."%[state.seeds[selected],state.stored[selected]]
		_picker(["","pick","store","fetch"][tab],["","Взять","В архив","В футляр"][tab],tab!=1 or ledger.loadout()<H.LIMIT)
	_action("tabs","Меню")

func _tap(i:int)->void:
	var tap:Dictionary=state.taps[i]
	emblem=7 if i==1 else 1
	heading=H.RESIN_NAMES[i]
	match tap.phase:
		"idle":
			hint="Поставьте кувшин под золотой ниткой. Содержимое можно забрать позже."
			_action("place","Поставить кувшин")
			touch_id="place"
		"placed":
			hint="Кувшин закреплён. Откройте затвор, чтобы свет потёк внутрь."
			_action("draw","Открыть затвор")
			touch_id="draw"
		"filling":
			meter=ledger.progress(tap.until,H.TAP_TIME)
			hint="Наполнение: %d %%. Закрывать затвор вручную не нужно."%roundi(meter*100)
		"ready":
			meter=1.
			hint="Перелейте в колбу. Форма «Янтарь» слева под большим куполом."
			if state.flask.phase!="empty":
				hint="Колба занята. Завершите отливку в мастерской. Кувшин подождёт."
			else:
				_action("bottle","В колбу")
				touch_id="bottle"
		"cooldown":hint="Сборщик отдыхает ещё %d с. Смолу дают и некоторые цветы."%ceili(tap.until-ledger.now())

func _cast()->void:
	var f:Dictionary=state.flask
	if f.phase=="empty":
		heading="Здесь отливают янтарь"
		hint="Принесите смолу из сборщика за северной дверью оранжереи."
		return
	emblem=7 if f.resin==1 else 1
	heading=H.RESIN_NAMES[f.resin]
	match f.phase:
		"flask":
			hint="Внутри смолы осталась тень. Снимите её отражением линзы."
			_action("wash","Очистить светом")
			touch_id="wash"
		"clear":
			if f.shape!=f.resin:
				hint="Нужна форма «%s». Сравните с отблеском в колбе."%H.DIES[f.resin]
				for n:int in 2:_action("shape"+str(n),H.DIES[n],n,n!=f.shape,"shape")
			else:
				hint="Форма «%s» готова. Наполните её светом."%H.DIES[f.resin]
				_action("pour","Залить в форму")
				touch_id="pour"
		"casting":
			meter=ledger.progress(f.until,H.CAST_TIME)
			hint="Янтарь застывает. Осталось %.1f с."%maxf(0.,f.until-ledger.now())
		"ready":_good(H.CAPS[f.resin],false,ledger.cast_id())
