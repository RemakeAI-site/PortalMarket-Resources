extends RefCounted
## A short game-time garden. Delayed stages only expose a new face; no timer,
## animation or UI callback can create a sale or automatically empty a plot.
const H=preload("res://scripts/amg_hybrid.gd")
const Schema=preload("res://scripts/amg_cultivation.gd")
const KEY=Schema.KEY
var app
var state:Dictionary={}
var enabled:=false
var busy:=false
var notice:=""
var cue:=""
var last:Dictionary={}
var raining:=false
var saves_failed:=0

func install(a)->bool:
	app=a
	if not app.s or int(app.s.world)!=9:return false
	if not app.s.has(KEY):app.s[KEY]=Schema.fresh()
	if not app.s[KEY] is Dictionary:return false
	state=app.s[KEY]
	for sku:String in H.PRODUCTS:
		var record:Dictionary=app.g.items.get(sku,{})
		if record.get("origin")!=9 or int(record.get("size",0))<1 or int(record.get("stack",0))<1:return false
	enabled=consistent()
	if enabled:advance()
	return enabled

func valid()->bool:
	return enabled and is_instance_valid(app) and app.s and int(app.s.world)==9 and is_same(state,app.s.get(KEY)) and is_same(app.g.s,app.s)

func now()->float:
	return float(app.s.time)
func day()->float:
	return float(app.g.eco.day)
func consistent()->bool:
	return Schema.audit(state,now(),day())
func north()->bool:
	return bool(app.s.get("expeditions",{}).get(9,{}).get("opened",false))
func fits(k:String)->bool:
	if k not in H.PRODUCTS:return false
	var item:Dictionary=app.g.items[k]
	return app.g.space()>=item.size and app.g.count(app.s.bag,k)<item.stack
func loadout()->int:
	return Schema.total(state.seeds)
func grown_types()->int:
	return 12-state.grown.count(0)
func known(k:int)->bool:
	return state.collected[k]+state.crosses[k]>0
func available(i:int)->bool:
	return i>=0 and i<=8 and (i not in [6,7] or north()) and now()>=state.due[i]
func pair_child()->int:
	var link:Dictionary=state.pair
	if link.b<0:return -1
	return H.child(state.plots[link.a].kind,state.plots[link.b].kind)
func preview(i:int)->int:
	var donor:int=state.pair.a
	return H.child(state.plots[donor].kind,state.plots[i].kind) if donor>=0 else -1
func waterable(i:int)->bool:
	var p:Dictionary=state.plots[i]
	return p.kind>=0 and p.stage==0 and not p.water
func locked(i:int)->bool:
	return state.pair.a==i or state.pair.b==i
func stored_total()->int:
	return Schema.total(state.stored)
func cast_id()->int:
	return state.taps[0].bottled+state.taps[1].bottled+Schema.total(state.drawn)
func _refuse(t:String)->bool:
	notice=t
	return false
func _ok(event:String,t:="")->bool:
	notice=t
	cue=event
	return true

func _exchange(sku:String,id:int)->bool:
	if not fits(sku):return _refuse("Нет места. Товар останется здесь, пока вы не разгрузите сумку.")
	if not app.g.take(sku):return _refuse("Товар в резерве. Проверьте место в сумке.")
	state.outputs[H.PRODUCTS.find(sku)]+=1
	last={"key":sku,"id":id}
	return _ok("harvest","В рюкзаке: "+str(app.g.items[sku].name))

func _undo(backup:Dictionary,goods:Dictionary)->void:
	# Keep the current save dictionary and other systems' references alive.
	state.clear()
	state.merge(backup)
	for k:String in goods:
		app.s[k].clear()
		app.s[k].merge(goods[k])
	last={}
	cue=""

func act(site:String,cmd:String,arg:=-1)->bool:
	if busy or not valid() or not app.playing or app.switching:return false
	cue=""
	notice=""
	last={}
	if not consistent():
		enabled=false
		return _refuse("Запись сада повреждена. Сад оставлен без изменений.")
	busy=true
	var backup:=state.duplicate(true)
	var goods:Dictionary={}
	if cmd in ["harvest","claim"]:
		for key:String in ["bag","seen","flags"]:goods[key]=app.s[key].duplicate(true)
	var ok:=_apply(site,cmd,arg)
	if ok and not consistent():ok=_refuse("Не удалось проверить запись сада.")
	if ok and not app.save_game():
		saves_failed+=1
		ok=_refuse("Сохранение не удалось. Действие отменено, повторите его.")
	if not ok:
		if state!=backup or not goods.is_empty():_undo(backup,goods)
		if notice.is_empty():notice="Условия изменились. Проверьте инструмент и растение."
	busy=false
	return ok

func _apply(site:String,cmd:String,arg:int)->bool:
	match site:
		"irrigation":return _irrigate(cmd,arg)
		"pair":return _pair(cmd,arg)
		"mould":return _mould(cmd,arg)
		"scope","observation":
			if site=="scope" and cmd=="prism" and not state.prism:
				state.prism=true
				return _ok("inspect","Двойная призма настроена. Теперь доступны две короны.")
			if cmd=="inspect" and arg>=0 and arg<12 and known(arg):
				state.sample=arg
				return _ok("inspect",H.detail(arg))
		"archive":
			if arg<0 or arg>11:return false
			if cmd=="pick" and arg<6:return _seed(8,arg)
			if cmd=="store" and state.seeds[arg]>0 and stored_total()<H.LIMIT:
				state.seeds[arg]-=1
				state.stored[arg]+=1
				return _ok("seed","Семя в архиве. Его можно забрать здесь.")
			if cmd=="fetch" and state.stored[arg]>0 and loadout()<H.LIMIT:
				state.stored[arg]-=1
				state.seeds[arg]+=1
				return _ok("seed","Семя снова в футляре.")
		"tap0","tap1":return _tap(int(site.right(1)),cmd)
		"plot0","plot1","plot2","plot3":return _plot(int(site.right(1)),cmd,arg)
		"seed0","seed1","seed2","seed3","seed4","seed5","seed6","seed7":
			var i:=int(site.right(1))
			if cmd=="pick":return _seed(i,H.WILD[i])
	return false

func _seed(i:int,k:int)->bool:
	if not available(i):return _refuse("Коробочка отдыхает. Другие цветы уже ждут.")
	if loadout()>=H.LIMIT:return _refuse("Футляр полон. Посадите семя или оставьте его в архиве под куполом.")
	state.picked[i]+=1
	state.due[i]=now()+day()
	state.collected[k]+=1
	state.seeds[k]+=1
	state.sample=k
	return _ok("seed","В футляре: "+str(H.NAMES[k]))

func _water(p:Dictionary)->void:
	p.water=true
	p.until=now()+H.duration(p.kind,0)
	state.pump_until=now()+1.37

func _irrigate(cmd:String,arg:int)->bool:
	if cmd=="route" and arg>=0 and arg<=3:
		state.route=arg
		return _ok("inspect","Выбрано: "+str(H.PLACES[arg]))
	if cmd=="flow" and waterable(state.route):
		_water(state.plots[state.route])
		return _ok("water","Стрелка наполнилась. Росток появится в чаше "+str(H.PLACES[state.route])+".")
	if cmd=="flow_all" and (raining or grown_types()>=2):
		var count:=0
		for i:int in 4:
			if waterable(i):
				_water(state.plots[i])
				count+=1
		if count>0:return _ok("water","Вода подана в чаши: "+str(count))
	return _refuse("Выберите чашу с новым семенем. Вода не потрачена.")

func _plot(i:int,cmd:String,arg:int)->bool:
	var p:Dictionary=state.plots[i]
	if p.kind==-1:
		if cmd=="prepare" and not p.prepared:
			p.prepared=true
			return _ok("inspect","Перламутровое ложе готово. Выберите семя в футляре.")
		if cmd=="sow" and p.prepared and arg>=0 and arg<12 and state.seeds[arg]>0:
			state.seeds[arg]-=1
			state.sown[arg]+=1
			state.issued[i]+=1
			p.id=state.issued[i]
			p.kind=arg
			p.stage=0
			return _ok("plant",str(H.NAMES[arg])+" · семя в чаше "+str(H.PLACES[i]))
		return false
	var k:int=p.kind
	if cmd=="water" and waterable(i):
		_water(p)
		return _ok("water","Капля радуги дошла до семени.")
	if cmd=="light" and p.stage==1 and arg in [0,1] and p.until==0.:
		p.lens=arg
		if arg==H.LIGHT[k]:
			p.until=now()+H.duration(k,1)
			return _ok("light","Линза совпала со знаком. Формируется бутон.")
		return _ok("light","Луч не подходит. Нужна "+str(H.LENS[H.LIGHT[k]]).to_lower()+".")
	if cmd=="unwind" and p.stage==2 and p.knot:
		p.knot=false
		return _ok("inspect","Тень распуталась. Вложите искру в бутон.")
	if cmd=="nourish" and p.stage==2 and p.until==0. and not p.knot:
		p.until=now()+H.duration(k,2)
		return _ok("light","Искра в бутоне. Скоро он откроется.")
	if p.stage==3 and p.until==0.:
		if cmd=="ripen" and not locked(i):
			p.until=now()+H.duration(k,3)
			return _ok("bloom","Цветок складывается в плод.")
		if cmd=="clear" and state.pair.a==i and state.pair.b<0:
			state.pair=Schema.empty_pair()
			return _ok("inspect","Кисть свободна. Цветок сохранён.")
		if cmd=="brush" and state.pair.a<0 and not p.pollinated and not H.matches(k).is_empty():
			state.pair.a=i
			return _ok("pollinate","Кисть: "+str(H.NAMES[k])+". Перенесите к другому цветку.")
		if cmd=="pollinate" and state.pair.a>=0 and state.pair.a!=i and state.pair.b<0 and not p.pollinated:
			if preview(i)<0:return _refuse("Нет отклика. Ищите: "+H.partners(state.plots[state.pair.a].kind)+".")
			state.pair.b=i
			return _ok("pollinate","Цветы связаны! Снимите семя на столе пары у входа.")
	if p.stage==4 and p.id==arg and p.id==state.paid[i]+1:
		if cmd=="harvest":
			if not _exchange(H.SKU[k],arg):return false
		elif cmd=="sap":
			var r:int=H.RESIN[k]
			if r<0 or state.flask.phase!="empty":return _refuse("Освободите колбу в мастерской под куполом.")
			state.drawn[r]+=1
			_fill(r)
		else:return false
		state.paid[i]+=1
		state.grown[k]+=1
		state.plots[i]=Schema.empty_plot()
		return true
	return false

func _pair(cmd:String,arg:int)->bool:
	var q:Dictionary=state.pair
	if q.a<0:return false
	if cmd=="clear" and q.until==0. and not q.ready:
		state.pair=Schema.empty_pair()
		return _ok("inspect","Оба цветка сохранены. Можно выбрать другую пару.")
	var child:=pair_child()
	if child<0:return false
	if cmd=="extract" and q.ready:
		if loadout()>=H.LIMIT:return _refuse("Футляр полон. Семя останется здесь. Архив под куполом примет запасные.")
		state.plots[q.a].pollinated=true
		state.plots[q.b].pollinated=true
		state.crosses[child]+=1
		state.seeds[child]+=1
		state.sample=child
		state.pair=Schema.empty_pair()
		return _ok("hybrid","В футляре: "+str(H.NAMES[child])+". Посадите его в свободную чашу.")
	if q.until>0. or q.ready:return false
	if cmd=="align" and arg in [0,1]:
		q.lens=arg
		return _ok("light",str(H.LENS[arg]))
	if cmd=="link":
		if q.lens!=H.LIGHT[child]:return _refuse("Знаки не совпали. Выберите «%s»."%H.SIGNS[H.LIGHT[child]])
		if H.TOOL[child] and not state.prism:return _refuse("Нужна двойная призма. Настройте её у лупы под куполом.")
		q.until=now()+H.LINK_TIME
		return _ok("pollinate","Оба венца отозвались. Формируется коробочка.")
	return false

func _tap(i:int,cmd:String)->bool:
	if i==1 and not north():return false
	var tap:Dictionary=state.taps[i]
	if cmd=="place" and tap.phase=="idle":
		tap.phase="placed"
		return _ok("pour","Кувшин закреплён. Откройте медовый затвор.")
	if cmd=="draw" and tap.phase=="placed":
		tap.phase="filling"
		tap.until=now()+H.TAP_TIME
		return _ok("pour","Капельник открыт. Можно вернуться позже.")
	if cmd=="bottle" and tap.phase=="ready":
		if state.flask.phase!="empty":return _refuse("Колба занята. Этот кувшин останется на месте.")
		tap.phase="cooldown"
		tap.until=now()+day()
		tap.bottled+=1
		return _fill(i)
	return false

func _fill(i:int)->bool:
	state.flask.resin=i
	state.flask.phase="flask"
	return _ok("resin",str(H.RESIN_NAMES[i])+" в колбе. Несите к форме под куполом.")

func _mould(cmd:String,arg:int)->bool:
	var f:Dictionary=state.flask
	if f.phase=="flask" and cmd=="wash":
		f.phase="clear"
		return _ok("inspect","Тень снята. Выберите форму «%s»."%H.DIES[f.resin])
	if f.phase=="clear":
		if cmd=="shape" and arg in [0,1]:
			f.shape=arg
			return _ok("mould",str(H.DIES[arg]))
		if cmd=="pour":
			if f.shape!=f.resin:return _refuse("Свет ускользает. Смените форму на «%s»."%H.DIES[f.resin])
			f.phase="casting"
			f.until=now()+H.CAST_TIME
			return _ok("pour","Свет в форме. Ждите, пока застынет янтарь.")
	if f.phase=="ready" and cmd=="claim" and arg==cast_id() and arg==state.outputs[4]+state.outputs[5]+1:
		if not _exchange(H.CAPS[f.resin],arg):return false
		state.flask=Schema.empty_cast()
		return true
	return false

func advance()->bool:
	if busy or not valid():return false
	var t:=now()
	var moved:=false
	for p:Dictionary in state.plots:
		if p.until>0. and t>=p.until:
			p.until=0.
			p.stage+=1
			if p.stage==2:p.knot=H.KNOT[p.kind]
			moved=true
	var q:Dictionary=state.pair
	if q.until>0. and t>=q.until:
		q.until=0.
		q.ready=true
		moved=true
	for tap:Dictionary in state.taps:
		if tap.until>0. and t>=tap.until:
			tap.until=0.
			tap.phase="ready" if tap.phase=="filling" else "idle"
			moved=true
	var f:Dictionary=state.flask
	if f.until>0. and t>=f.until:
		f.until=0.
		f.phase="ready"
		moved=true
	return moved

func progress(due:float,duration:float)->float:
	return clampf(1.-(due-now())/duration,0.,1.)
func snapshot()->Dictionary:
	var plots:=[]
	var count:=0
	for p:Dictionary in state.plots:
		var moisture:=0.
		if p.water:moisture=progress(p.until,H.duration(p.kind,0)) if p.stage==0 else .96-.138*p.stage
		if p.lens==1:count+=1
		plots.append({"kind":p.kind,"stage":p.stage,"moisture":moisture,"light":p.lens==1,"lens":p.lens,
			"prepared":p.prepared,"knot":p.knot,"pollinated":p.pollinated,"until":p.until})
	var f:Dictionary=state.flask
	var flow:=[]
	for tap:Dictionary in state.taps:
		var fill:=progress(tap.until,H.TAP_TIME) if tap.phase=="filling" else float(tap.phase=="ready")
		flow.append({"phase":tap.phase,"fill":fill})
	return {"plots":plots,"irrigating":state.pump_until>now(),"pollinating":state.pair.a>=0,
		"resin":flow,"light_level":.41+.12*count,"archive_ready":available(8) or stored_total()>0,
		"scope_ready":state.prism or state.sample>=0,"mould_ready":f.phase!="empty","royal_external":true,
		"royal_kind":maxi(0,plots[3].kind),"royal_stage":maxi(0,plots[3].stage),
		"sample":state.sample,"pair":state.pair.duplicate(),"pod":pair_child(),
		"ready":[available(0),available(1),available(2),available(3),available(4),available(5),available(6),available(7)],
		"flask":f.duplicate(),"route":state.route}
