extends RefCounted
## One world-local ledger, shared market inventory. All expiry dates are in
## simulated game seconds. No wall-clock production. A reservation is *one*
## item, never a second inventory and never a claim against legacy rewards.
const FISH:=preload("res://scripts/sun_fishing.gd")
const SAVE_KEY:="sunken_trade_v1"
const FINDS:={"shell0":"x7_0","shell1":"x7_4","shell2":"x7_0","locker":"x7_5","lift":"x7_6"}
const DAYS:={"shell0":1,"shell1":2,"shell2":1,"locker":2,"lift":2}
const PACKABLE:=["hf_01","hf_02","hf_09"]
const TRAP_COST:=34
const TRAP_SOAK:=36.
const TRAP_REST:=69.
const STOCK_TIME:=48.
const UPGRADE:=[165,320]
const LIGHT_COST:=45
const MAX_SKU:="x7_7"
var app
var state:Dictionary={}
var ready:=false
var busy:=false
var last:Dictionary={}
var _line_ticket:Dictionary={}
var operation:=""
var stroke:=0
var stroke_u:=0.
var _job_id:=-1

func install(a) -> void:
	app=a
	if not app.s.has(SAVE_KEY):
		app.s[SAVE_KEY]={"v":1,"serial":0,"records":{},"reserve":{},"trap":{},"gear":0,"lit":false,"stock":{},"due":{},"sets":[]}
	if not app.s[SAVE_KEY] is Dictionary:return
	state=app.s[SAVE_KEY]
	ready=_validate()

func valid() -> bool:
	return ready and is_instance_valid(app) and app.s and int(app.s.world)==7 and is_same(app.s.get(SAVE_KEY),state)

func _real(n:Variant) -> bool:
	return (n is int or n is float) and is_finite(float(n)) and n>=0.

func _sku(k:Variant) -> bool:
	return k is String and app.g.items.has(k) and app.g.items[k].origin==7 and app.g.items[k].size>0

func _valid_receipt(d:Dictionary) -> bool:
	if d.is_empty():return true
	if not d.has_all(["id","k","from","cm"]) or d.id!=state.serial or not d.id is int or d.id<1:return false
	if not _sku(d.k) or not d.from is String or not d.cm is int or not state.records.has(d.k):return false
	if FINDS.has(d.from):return FINDS[d.from]==d.k and d.cm==0
	var i:=FISH.index_of(d.k)
	if i<0 or d.cm<FISH.SPECIES[i][4] or d.cm>FISH.SPECIES[i][5]:return false
	return (d.from=="trap" and i<2) or (d.from==FISH.GROUNDS[int(i/4.)])

func _validate() -> bool:
	if not state.has_all(["v","serial","records","reserve","trap","gear","lit","stock","due","sets"]) or state.v!=1:return false
	if not state.serial is int or state.serial<0 or not state.gear is int or state.gear<0 or state.gear>2 or not state.lit is bool:return false
	for key:String in ["records","reserve","trap","stock","due"]:
		if not state[key] is Dictionary:return false
	if not state.sets is Array or state.sets.size()>2:return false
	for t:Variant in state.sets:
		if not _real(t) or t>now()+.01:return false
	for id:Variant in state.stock:
		if id not in FISH.GROUNDS or not state.stock[id] is Array or state.stock[id].size()>4:return false
		for t:Variant in state.stock[id]:
			if not _real(t):return false
	for k:Variant in state.due:
		if not _real(state.due[k]):return false
	for def:Array in FISH.SPECIES:
		if not _sku(def[0]):return false
	for k:String in FINDS.values()+[MAX_SKU]:
		if not _sku(k):return false
	for k:Variant in state.records:
		var row:Variant=state.records[k]
		if not _sku(k) or not row is Dictionary or not row.has_all(["n","cm"]) or not row.n is int or row.n<1 or not row.cm is int or row.cm<0:return false
	if not _valid_receipt(state.reserve):return false
	var d:Dictionary=state.trap
	if d.is_empty():return true
	if not d.has_all(["sku","start","paid","cm"]) or d.paid!=TRAP_COST or d.sku not in ["hf_01","hf_02"]:return false
	var i:=FISH.index_of(d.sku)
	return d.cm is int and d.cm>=FISH.SPECIES[i][4] and d.cm<=FISH.SPECIES[i][5] and _real(d.start) and d.start<=now()+.01 and d.start in state.sets

func now() -> float:
	return float(app.s.time)

func ebb() -> bool:
	return fposmod(now(),18.)<11.

func ebb_text() -> String:
	var t:=fposmod(now(),18.)
	return "Отлив · %d с"%ceili(11.-t) if t<11. else "До отлива %d с"%ceili(18.-t)

func _begin() -> bool:
	if busy or not valid() or not app.playing or app.switching:return false
	busy=true
	return true

func _save() -> bool:
	var ok:bool=app.save_game()
	if not ok:
		app.toast("Запись не удалась. Результат в игре. Сохраните вручную.")
	busy=false
	return true

func cancel() -> void:
	_line_ticket.clear()
	operation=""
	_job_id=-1
	stroke=0
	stroke_u=0.

func rest(key:String) -> int:
	return maxi(0,ceili(float(state.due.get(key,0.))-now()))

func has_pending() -> bool:
	return valid() and not state.reserve.is_empty()

func gear() -> int:
	return state.gear if ready else 0

func stock_left(zone:String) -> int:
	var used:=0
	for t:Variant in state.stock.get(zone,[]):
		if t>now():used+=1
	return 4-used

func next_cast(zone:String) -> int:
	var times:Array=state.stock.get(zone,[])
	return ceili(float(times.min())-now()) if stock_left(zone)==0 else 0

func reserve_line(f) -> bool:
	if not valid() or has_pending() or not _line_ticket.is_empty() or f.phase!="cast":return false
	var key:String=FISH.GROUNDS[f.zone]
	if stock_left(key)<1 or int(f.species/4.)!=f.zone:return false
	var def:Array=FISH.SPECIES[f.species]
	if f.cm<def[4] or f.cm>def[5]:return false
	_line_ticket={"zone":key,"serial":state.serial,"k":def[0],"cm":f.cm,"id":f.get_instance_id()}
	return true

func land(f) -> bool:
	if not valid() or has_pending() or _line_ticket.is_empty() or f.phase!="landed" or f.line<1. or f.pulls<4:return false
	if f.get_instance_id()!=_line_ticket.id or state.serial!=_line_ticket.serial:return false
	if _line_ticket.zone!=FISH.GROUNDS[f.zone] or _line_ticket.k!=FISH.SPECIES[f.species][0] or f.cm!=_line_ticket.cm:return false
	var zone:String=_line_ticket.zone
	if stock_left(zone)<1 or not _begin():return false
	var times:Array=[]
	for t:Variant in state.stock.get(zone,[]):
		if t>now():times.append(t)
	times.append(now()+STOCK_TIME)
	state.stock[zone]=times
	var k:String=_line_ticket.k
	cancel()
	return _receipt(zone,k,f.cm)

func _record(k:String,cm:int) -> void:
	var prev:Dictionary=state.records.get(k,{"n":0,"cm":0})
	state.records[k]={"n":int(prev.n)+1,"cm":maxi(cm,prev.cm)}

func _fits(k:String) -> bool:
	var d:Dictionary=app.g.items[k]
	return app.g.space()>=d.size and app.g.count(app.s.bag,k)<d.stack

func _receipt(site:String,k:String,cm:=0) -> bool:
	# All minting paths passed _begin(), consumed their source and checked that
	# the sole reservation slot is free. Never issue an item from a visual event.
	state.serial+=1
	_record(k,cm)
	last={"id":state.serial,"k":k,"cm":cm,"from":site}
	state.reserve=last.duplicate()
	if _fits(k) and app.g.take(k):state.reserve={}
	return _save()

func claim(serial:int) -> bool:
	if not has_pending() or not _valid_receipt(state.reserve) or state.reserve.id!=serial:return false
	var k:String=state.reserve.k
	if not _fits(k) or not _begin():return false
	if not app.g.take(k):
		busy=false
		return false
	last=state.reserve.duplicate()
	state.reserve={}
	return _save()

func receipt_text() -> String:
	if not has_pending():return "В рюкзаке · выгрузите на складе и выставьте на полку."
	var k:String=state.reserve.k
	if _fits(k):return "Резерв · заберите в рюкзак."
	return "Места нет. Улов сохранён. Разгрузитесь и вернитесь на любой причал."

func trap_seconds() -> int:
	if state.trap.is_empty():return -1
	return maxi(0,ceili(float(state.trap.start)+TRAP_SOAK-now()))

func trap_left() -> int:
	var n:=0
	for t:Variant in state.sets:
		if now()-t<float(app.g.eco.day):n+=1
	return 2-n

func trap_wait() -> int:
	var wait:=rest("trap")
	if trap_left()<=0: wait=maxi(wait,ceili(float(state.sets.min())+float(app.g.eco.day)-now()))
	return wait

func set_trap() -> bool:
	if not valid() or has_pending() or not state.trap.is_empty() or trap_wait()>0 or not _begin():return false
	if not app.g.spend(TRAP_COST,"Гавань · прикорм для верши"):
		busy=false
		return false
	var times:Array=[]
	for t:Variant in state.sets:
		if now()-t<float(app.g.eco.day):times.append(t)
	times.append(now())
	state.sets=times
	var a:Array=FISH.SPECIES[int(not ebb())]
	var n:=int(a[4])+absi(int(now())+int(app.s.seed)+int(state.serial))%int(a[5]-a[4]+1)
	state.trap={"sku":a[0],"cm":n,"paid":TRAP_COST,"start":now()}
	return _save()

func haul_trap() -> bool:
	if not valid() or has_pending() or trap_seconds()!=0 or not _validate() or not _begin():return false
	var d:Dictionary=state.trap
	state.trap={}
	state.due.trap=now()+TRAP_REST
	return _receipt("trap",d.sku,d.cm)

func known_hold() -> bool:
	return state.records.has("x7_5")

func can_begin(site:String) -> bool:
	if not valid() or has_pending() or not FINDS.has(site) or rest(site)>0:return false
	if site=="lift" and not known_hold():return false
	return site not in ["lift","shell0"] or ebb()

func advance_rig(site:String) -> bool:
	if operation=="":
		if not can_begin(site):return false
		operation=site
		_job_id=state.serial
		stroke=1
		return true
	if operation!=site or site!="lift" or stroke>=3 or stroke_u<1.:return false
	stroke+=1
	stroke_u=0.
	return true

func move_rig(dt:float) -> float:
	if operation.is_empty():return 0.
	var duration:=.57 if operation=="lift" else (.75 if operation=="locker" else .94)
	stroke_u=clampf(stroke_u+clampf(dt,0.,.20)/duration,0.,1.)
	return ((stroke-1)+smoothstep(0.,1.,stroke_u))/(3. if operation=="lift" else 1.)

func lift_ready(site:String) -> bool:
	return operation==site and stroke_u>=1. and (site!="lift" or stroke==3)

func recover(site:String) -> bool:
	# Once the grapple has closed during ebb a rising tide cannot undo it.
	if not valid() or not FINDS.has(site) or has_pending() or not lift_ready(site) or state.serial!=_job_id or rest(site)>0:return false
	if (site=="lift" and not known_hold()) or not _begin():return false
	cancel()
	state.due[site]=now()+float(app.g.eco.day)*DAYS[site]
	return _receipt(site,FINDS[site])

func pair() -> Array:
	var inputs:Array=[]
	for k:String in PACKABLE:
		for _i in mini(2-inputs.size(),app.g.count(app.s.bag,k)):
			inputs.append(k)
	return inputs

func pack(expected:Array) -> bool:
	if not valid() or has_pending() or expected.size()!=2 or expected!=pair():return false
	var before:=0
	for k:String in expected:
		if int(app.g.count(app.s.bag,k))<expected.count(k):return false
		before+=int(app.g.items[k].size)
	if app.g.space()+before<app.g.items[MAX_SKU].size or app.g.count(app.s.bag,MAX_SKU)>=app.g.items[MAX_SKU].stack:return false
	if not _begin():return false
	for k:String in expected:app.g.add(app.s.bag,k,-1)
	if not app.g.take(MAX_SKU):
		for k:String in expected:app.g.add(app.s.bag,k,1)
		busy=false
		return false
	_record(MAX_SKU,0)
	state.serial+=1
	last={"id":state.serial,"k":MAX_SKU,"cm":0,"from":"table"}
	return _save()

func upgrade(previous:int) -> bool:
	if not valid() or state.gear!=previous or previous>=2 or not _begin():return false
	if not app.g.spend(UPGRADE[previous],"Гавань · "+FISH.GEAR[previous+1]):
		busy=false
		return false
	state.gear+=1
	return _save()

func restore() -> bool:
	if not valid() or state.lit or not _begin():return false
	if not app.g.spend(LIGHT_COST,"Стекло великого маяка"):
		busy=false
		return false
	state.lit=true
	return _save()
