extends RefCounted
## ID8, a single local workpiece. All "currents" here are invented colours
## and sigils, not electrical quantities. Only g.take may grant a good.
## Weather paints events; the player and this ledger decide outcomes.
const KEY:="storm_dispatch_v1"
const SKU:=["x8_4","x8_5","x8_6","x8_7"]
const LABEL:=["А · Перо","Б · Венец"]
const ETA:=[4.5,5.5]
const FILL:=2.46
const DELAY:=18.
const SIGNS:=["Лист","Ромб","Звезда"]
const PHASES:=["idle","forecast","prepare","armed","capture","stabilize","condense","ready"]
const SITES:=["forecast","prepare","a","b","balance","condense","output","relay","cave"]
const STEPS:={"idle":0,"forecast":0,"prepare":1,"armed":1,"capture":1,"stabilize":2,"condense":3,"ready":4,"cooldown":5}
var app
var state:Dictionary={}
var enabled:=false
var busy:=false
var slow:=false
var notice:=""
var cue:=""
var last:Dictionary={}
var saves_failed:=0

static func blank()->Dictionary:
	return {"phase":"idle","id":0,"channel":-1,"echo":false,"time":0.0,"tone":0,"haze":0,"blue":0,
		"docked":false,"layers":0,"cursor":0.0,"misses":0}

func install(a)->bool:
	app=a
	if not app.s or int(app.s.world)!=8:return false
	if not app.s.has(KEY):
		app.s[KEY]={"v":1,"serial":0,"paid":0,"quota":[],"counts":[0,0,0,0],
			"relay":0,"bearing":0,"seam":0,"revealed":false,"mined":0,"mineral_due":0.0,"order":blank()}
	if not app.s[KEY] is Dictionary:return false
	state=app.s[KEY]
	enabled=_consistent()
	return enabled

func valid()->bool:
	return enabled and is_instance_valid(app) and app.s and int(app.s.world)==8 and is_same(state,app.s.get(KEY))

static func _integer(x:Variant,lo:int,hi:int)->bool:
	return x is int and lo<=x and x<=hi

static func _real(x:Variant)->bool:
	return (x is int or x is float) and is_finite(float(x)) and x>=0.

func now()->float:
	return float(app.s.time)

func _day()->float:
	return float(app.g.eco.day)

func _consistent()->bool:
	# Malformed or future ledgers fail closed without rewriting the existing
	# save. In particular a 'ready' string by itself isn't a claim ticket.
	for k:String in SKU:
		if not app.g.items.has(k) or app.g.items[k].origin!=8 or app.g.items[k].size<1 or app.g.items[k].stack<1:return false
	if not state.has_all(["v","serial","paid","quota","counts","relay","bearing","seam","revealed","mined","mineral_due","order"]):return false
	if state.v!=1 or not _integer(state.serial,0,2147483647) or not _integer(state.paid,0,state.serial):return false
	if not _integer(state.relay,0,2) or not _integer(state.bearing,0,2) or not _integer(state.seam,0,state.serial) or not _integer(state.mined,0,state.serial):return false
	if state.seam and state.seam<=state.mined:return false
	if not state.revealed is bool or (state.revealed and not state.seam) or not _real(state.mineral_due):return false
	if not state.counts is Array or state.counts.size()!=4:return false
	for n:Variant in state.counts:
		if not _integer(n,0,state.serial):return false
	if state.counts[0]+state.counts[1]+state.counts[2]!=state.paid or state.counts[3]>state.mined:return false
	if not state.quota is Array or state.quota.size()>4 or (state.serial>0 and state.quota.is_empty()):return false
	var prior:=0
	var seen:=[0,0,0]
	var recorded:=-1.
	for row:Variant in state.quota:
		if not row is Dictionary or not row.has_all(["id","c","e","t"]):return false
		if not _integer(row.id,prior+1,state.serial) or not _integer(row.c,0,1) or not row.e is bool:return false
		if not _real(row.t) or row.t>now()+.01 or row.t<recorded:return false
		prior=row.id
		recorded=row.t
		seen[row.c]+=1
		if row.e:seen[2]+=1
	if seen[0]>2 or seen[1]>2 or seen[2]>1 or prior!=state.serial:return false
	if not state.order is Dictionary:return false
	var j:Dictionary=state.order
	if not j.has_all(blank().keys()) or j.phase not in PHASES:return false
	if not _integer(j.channel,-1,1) or not _integer(j.id,0,state.serial):return false
	if not j.echo is bool or (j.echo and state.relay!=2) or not j.docked is bool:return false
	if not _integer(j.tone,0,2) or not _integer(j.haze,0,2) or not _integer(j.blue,0,8):return false
	if not _integer(j.layers,0,3) or not _integer(j.misses,0,3) or not _real(j.cursor) or j.cursor>=2.0:return false
	if not _real(j.time) or j.time>5.51:return false
	if (j.phase=="idle")!=(j.channel==-1):return false
	var step:=PHASES.find(j.phase)
	if step<3:return state.serial==state.paid and j.id==0 and not j.docked and j.layers==0
	if j.id!=state.serial or j.id!=state.paid+1 or j.id==0 or state.quota.is_empty():return false
	var row:Dictionary=state.quota.back()
	if row.id!=j.id or row.c!=j.channel or row.e!=j.echo:return false
	if step<6:return not j.docked and j.layers==0
	if not aligned():return false
	if j.phase=="condense":return j.layers<layer_count() and (j.layers==0 or j.docked)
	return j.docked and j.layers==layer_count()

func phase()->String:
	return state.order.phase if valid() else ""

func display_phase()->String:
	if phase()=="idle" and state.paid>0 and not state.quota.is_empty() and now()<state.quota.back().t+DELAY:return "cooldown"
	return phase()

func channel()->int:
	return state.order.channel

func _active_quota()->Array:
	var out:Array=[]
	for row:Dictionary in state.quota:
		if float(row.t)+_day()>now():out.append(row)
	return out

func stock(c:int)->int:
	if c not in [0,1,2]:return 0
	var left:=1 if c==2 else 2
	for row:Dictionary in _active_quota():
		if (c==2 and row.e) or c==row.c:left-=1
	return left

func wait_for(c:int)->int:
	var until:=0.
	var oldest:=-1.
	for row:Dictionary in _active_quota():
		if (c==2 and row.e) or c==row.c:
			until=maxf(until,row.t+DELAY)
			if oldest<0.:oldest=row.t
	if stock(c)==0:until=maxf(until,oldest+_day())
	return maxi(0,ceili(until-now()))

func available(c:int)->bool:
	return c in [0,1] and stock(c)>0 and wait_for(c)==0

func echo_open()->bool:
	return state.relay==2 and stock(2)>0

func product()->String:
	if channel()<0:return ""
	if state.order.echo:return SKU[2]
	return SKU[channel()]

func where()->String:
	match phase():
		"idle":return "forecast"
		"forecast":return "prepare"
		"prepare","armed","capture":return "a" if channel()==0 else "b"
		"stabilize":return "balance"
		"condense":return "condense"
		"ready":return "output"
	return ""

func forecast_tone(c:int)->int:
	return posmod(state.serial+1+c+int(app.s.seed),3)

func wanted()->int:
	return posmod(int(state.order.id)+channel()+int(app.s.seed),3)

func blue_target()->int:
	if state.order.echo:return 6 if channel()==0 else 2
	if channel()==0:return 4
	return 3 if wanted()!=1 else 5

func aligned()->bool:
	var j:Dictionary=state.order
	return j.tone==wanted() and j.blue==blue_target() and j.haze==0

func layer_count()->int:
	return 3 if channel()==1 or state.order.echo else 2

func window()->Vector2:
	var j:Dictionary=state.order
	var center:float=[.36,.70,.42][mini(2,j.layers)]
	if j.echo:center=1.-center
	var radius:=.194 if channel()==0 and not j.echo else .148
	radius+=.035*float(j.misses)
	return Vector2(maxf(.04,center-radius),minf(.96,center+radius))

func needle()->float:
	return 1.-absf(state.order.cursor-1.)

func in_window()->bool:
	var w:=window()
	return needle()>=w.x and needle()<=w.y

func cave_open()->bool:
	return bool(app.s.get("expeditions",{}).get(8,{}).get("opened",false))

func fits(k:String)->bool:
	if k not in SKU:return false
	var item:Dictionary=app.g.items[k]
	return app.g.space()>=item.size and app.g.count(app.s.bag,k)<item.stack

func _save()->bool:
	if not app.save_game():
		saves_failed+=1
		notice="Запись не удалась. Состояние осталось в игре. Сохраните вручную."
	return true

func _ok(sound:String,text:="",snapshot:=true)->bool:
	cue=sound
	notice=text
	if snapshot:_save()
	return true

func _refuse(text:String)->bool:
	cue="correct"
	notice=text
	return false

func _begin()->bool:
	if busy or not valid() or not app.playing or app.switching:return false
	busy=true
	cue=""
	notice=""
	return true

func act(site:String,command:String,ticket:int=-1)->bool:
	# Revalidate product, quota and inventory on the new save's live state at
	# every commit. Each UI action also needs the actual local ray in stf_game.
	if site not in SITES or not _begin():return false
	var ok:=false
	if _consistent():ok=_apply(site,command,ticket)
	elif not enabled:notice="Журнал станции недоступен."
	busy=false
	return ok

func _apply(site:String,command:String,ticket:int)->bool:
	var j:Dictionary=state.order
	if site=="relay":return _relay(command)
	if site=="cave":return _cave(command,ticket)
	if site=="forecast" and j.phase in ["idle","forecast","prepare"] and command in ["a","b"]:
		var c:=0 if command=="a" else 1
		if not available(c):return _refuse("Поле отдыхает. Выберите соседнее.")
		state.order=blank()
		state.order.phase="forecast"
		state.order.channel=c
		return _ok("forecast")
	if site=="prepare" and j.phase in ["forecast","prepare"] and command in ["plain","echo"]:
		if not available(j.channel):return false
		if command=="echo" and not echo_open():return _refuse("Для «Эха» нужна настроенная Релейная и свежая лента.")
		j.echo=command=="echo"
		j.phase="prepare"
		return _ok("prepare")
	if site!=where():return false
	if j.phase=="prepare" and command=="arm":
		if not available(j.channel) or (j.echo and not echo_open()):return false
		# Spend the opportunity before the staged capture, never on a frame
		# callback. Re-entering resumes this same ticket at the saved offset.
		state.serial+=1
		j.id=state.serial
		j.phase="armed"
		j.time=ETA[j.channel]
		var records:=_active_quota()
		records.append({"id":j.id,"t":now(),"c":j.channel,"e":j.echo})
		state.quota=records
		return _ok("arm")
	if j.phase=="stabilize":
		match command:
			"tone":
				j.tone=(j.tone+1)%3
				return _ok("balance")
			"blue","gold":
				var next:int=j.blue+(1 if command=="blue" else -1)
				if next<0 or next>8:return _refuse("Край шкалы. Сдвиньте долю к другой стороне.")
				j.blue=next
				return _ok("balance")
			"vent":
				if j.haze<=0:return false
				j.haze-=1
				return _ok("correct","Ореол рассеялся. Обе доли сохранены.")
			"stable":
				if j.haze>0:return _refuse("Снимите лишний ореол. Сердцевина не пропадёт.")
				if j.tone!=wanted():return _refuse("Знак не совпал. Нужен «%s». Образец сохранён."%SIGNS[wanted()])
				if not aligned():return _refuse("Сместите границу к белой риске. Можно двигать в обе стороны.")
				j.phase="condense"
				j.time=0.
				return _ok("stable")
	if j.phase=="condense":
		match command:
			"dock":
				if j.docked:return false
				j.docked=true
				j.time=.75
				return _ok("dock")
			"pace":
				slow=not slow
				return _ok("balance","Медленный ход" if slow else "Обычный ход",false)
			"seal":
				if not j.docked or j.time>0.:return false
				if not in_window():
					j.misses=mini(3,j.misses+1)
					return _ok("correct","Вне полосы. Слой не потерян. Дождитесь следующего прохода.",false)
				j.layers+=1
				j.time=.46
				j.misses=0
				if j.layers==layer_count():
					j.phase="ready"
					j.time=0.
					return _ok("ready")
				return _ok("seal")
	if j.phase=="ready" and command=="claim" and j.id==ticket and state.paid+1==ticket:
		return _claim(product(),ticket,false)
	return false

func _relay(command:String)->bool:
	if state.relay>=2:return false
	if command=="turn":
		state.bearing=(state.bearing+1)%3
		return _ok("balance")
	if command!="lock":return false
	if state.bearing!=relay_target():return _refuse("Символы не совпали. Поверните диск к метке.")
	state.relay+=1
	return _ok("repair","Режим «Эхо» открыт на подготовке." if state.relay==2 else "Первая половина восстановлена.")

func relay_target()->int:
	return 2 if state.relay==0 else 1

func _cave(command:String,ticket:int)->bool:
	if not cave_open() or state.seam<=state.mined or state.seam!=ticket:return false
	if command=="scan" and not state.revealed:
		state.revealed=true
		return _ok("scan")
	if command=="extract" and state.revealed:
		return _claim(SKU[3],ticket,true)
	return false

func _claim(k:String,ticket:int,mineral:bool)->bool:
	if not fits(k):return _refuse("Не хватает места. Образец останется здесь до вашего возвращения.")
	if not app.g.take(k):return false
	# No asynchronous gap, extra inventory, automatic reward or direct cash.
	if mineral:
		state.mined=ticket
		state.seam=0
		state.revealed=false
		state.mineral_due=now()+_day()
	else:
		state.paid=ticket
		state.order=blank()
	state.counts[SKU.find(k)]+=1
	last={"k":k,"id":ticket,"mineral":mineral}
	return _ok("mineral" if mineral else "claim")

func advance(dt:float,operating:bool)->String:
	if not valid() or busy or not app.playing or app.switching:return ""
	if not is_finite(dt) or dt<=0.:return ""
	var j:Dictionary=state.order
	var elapsed:=clampf(dt,0.,.25)
	if j.phase in ["armed","capture"]:
		j.time=maxf(0.,j.time-elapsed)
		if j.time>0. or not _begin():return ""
		if j.phase=="armed":
			j.phase="capture"
			j.time=FILL
			_ok("")
		else:
			j.phase="stabilize"
			j.blue=1 if j.channel==0 else 7
			j.haze=1+j.channel
			j.tone=(wanted()+2)%3
			if state.seam==0 and now()>=state.mineral_due:
				state.seam=j.id
				state.revealed=false
			_ok("balance")
		busy=false
		return j.phase
	if j.phase=="condense" and j.docked and operating:
		if j.time>0.:j.time=maxf(0.,j.time-elapsed)
		else:j.cursor=fposmod(j.cursor+elapsed*(.25 if slow else .47),2.)
	return ""

func progress()->float:
	var j:Dictionary=state.order
	match phase():
		"armed":return clampf(1.-j.time/ETA[j.channel],0.,1.)
		"capture":return clampf(1.-j.time/FILL,0.,1.)
		"stabilize":return (.2 if j.haze==0 else .0)+(.3 if j.tone==wanted() else .0)+.5*(1.-absf(j.blue-blue_target())/8.)
		"condense":return (.15+.85*float(j.layers)/layer_count()) if j.docked else 0.
		"ready":return 1.
	return 0.

func snapshot()->Dictionary:
	var f:=display_phase()
	var j:Dictionary=state.order
	var u:=progress()
	var level:=0.
	match f:
		"prepare":level=.055
		"armed":level=.06+.06*u
		"capture":level=.12+.88*u
		"stabilize":level=.8+.1*j.haze
		"condense":level=.8+.2*u
		"ready":level=1.
	return {"phase":f,"channel":j.channel,"load":level,"ready":f=="ready","step":STEPS.get(f,0),
		"condensing":f=="condense" and j.docked,"pulsing":f=="capture" or (f=="condense" and j.docked),
		"progress":u,"product":product(),"blue":j.blue,"tone":j.tone,"haze":j.haze,"echo":j.echo}
