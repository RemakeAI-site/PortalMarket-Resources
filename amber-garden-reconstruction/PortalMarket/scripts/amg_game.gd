extends Node3D
## One owner for cultivation in world 9. There is deliberately no field clock:
## all deadlines use the existing, pausable, save-backed game domain.
const H=preload("res://scripts/amg_hybrid.gd")
const Growth=preload("res://scripts/amg_growth.gd")
const Field=preload("res://scripts/amg_field.gd")
const Grid=preload("res://scripts/amg_grid.gd")
const Journal=preload("res://scripts/amg_journal.gd")
const Routes=preload("res://scripts/amg_journal_routes.gd")
const GUIDE:="Садоводство · отдельный путь. Справа от врат возьмите Зарю и Копал в чашах под большими цветами. Перейдите мостик к Листовой станции. В разных ложах доведите оба растения до цветения. Кистью перенесите пыльцу и закрепите пару у стола Б + А. Западный купол хранит семена, цветоскоп и мастерскую янтаря."
const PAGES:=["amber","amber_catalogue"]
var app
var ledger:=Growth.new()
var field:=Field.new()
var grid:=Grid.new()
var panel:=Journal.new()
var state:Dictionary:
	get:return ledger.state
var spots:Dictionary:
	get:return field.spots
var targets:Dictionary:
	get:return field.spots
var receipt:Dictionary={}
var site:=""
var selected:=-1
var tab:=0
var _ready_ports:=false
var _token:=0
var _busy:=false
var _held:=false
var _clock:=0.
var _near:=0.
var _notice:=""
var _feedback:=0.
var _positive:=false
var _kinds:Array=[]
var _view:Dictionary={}

func install(a,q:int)->void:
	if app!=null or not a.s or int(a.s.world)!=9:return
	app=a
	var land:=app.level.find_child("AmberGarden213",true,false) as Node3D
	if not land or not ledger.install(app):
		push_warning("AMG: записи сада или таблицы товаров недоступны; запись оставлена без изменений.")
		return
	if not field.install(app,self,land):
		push_error("AMG: неполный набор рабочих меток сада.")
		return
	grid.install(app,field,q)
	_ready_ports=true
	if is_instance_valid(app.recon_activity) and not GUIDE in app.recon_activity.cfg.intro:
		app.recon_activity.cfg.intro+="\n\n"+GUIDE
	_sync(false,true)

static func quality(a,_land:Node3D,q:int)->void:
	if is_instance_valid(a.amber_activity) and a.amber_activity._ready_ports:
		a.amber_activity.grid.quality(q)

func _live()->bool:
	return _ready_ports and is_inside_tree() and is_instance_valid(app) and app.amber_activity==self and app.playing and not app.switching and ledger.valid()

func snapshot()->Dictionary:
	return ledger.snapshot() if _ready_ports and ledger.valid() else {}

func _sync(animate:bool,force:=false)->void:
	var view:=ledger.snapshot()
	if force or view!=_view:
		grid.publish(view,animate,site)
		if animate and not _view.is_empty():
			for i:int in 4:
				if view.plots[i].stage==3 and _view.plots[i].stage==2:
					grid.cue("bloom","plot"+str(i),"bloom",view.plots[i].kind)
		_view=view

func _rain()->void:
	var sky:Node=app.level.get_node_or_null(^"AmberAtmosphere")
	ledger.raining=sky and sky.has_method("snapshot") and float(sky.snapshot().get("rain",0.))>.2

func prompt(full_key:String)->String:
	if not _live() or not full_key.begins_with("amber:"):return ""
	var key:=full_key.trim_prefix("amber:")
	if not spots.has(key) or key in ["seed6","seed7","tap1"] and not ledger.north():return ""
	if key.begins_with("seed"):
		var i:=int(key.right(1))
		return ("Семя · " if ledger.available(i) else "Осмотреть · ")+str(field.titles[key])
	if key.begins_with("plot"):
		var p:Dictionary=state.plots[int(key.right(1))]
		if p.kind<0:return str(field.titles[key])+" · Посадка"
		if p.stage==3 and state.pair.a>=0 and state.pair.b<0 and state.pair.a!=int(key.right(1)) and not p.pollinated:
			return "Перенести пыльцу · "+str(H.NAMES[p.kind]) if ledger.preview(int(key.right(1)))>=0 else "Нет отклика · "+str(H.NAMES[p.kind])
		return str(H.NAMES[p.kind])+" · "+str(H.STAGE[p.stage])
	if key=="pair" and state.pair.b>=0:return "Гибрид · "+str(H.NAMES[ledger.pair_child()])
	if key=="mould" and state.flask.phase=="ready":return "Забрать янтарь"
	return str(field.titles[key])

func activate(full_key:String)->bool:
	if not _live() or not app.active() or prompt(full_key)=="":return false
	var key:=full_key.trim_prefix("amber:")
	if not field.accessible(key,true):return false
	if site!="":_dismiss()
	site=key
	receipt={}
	tab=0
	selected=state.route if site=="irrigation" else state.sample if site in ["observation","scope"] else -1
	_feedback=0.
	_near=0.
	_held=app.hand.visible
	app.hand.hide()
	_rain()
	_sync(ledger.advance(),true)
	field.view(site)
	app.ui.show_page("amber",site)
	return true

func _dismiss()->void:
	_token+=1
	panel.dispose()
	field.dismiss()
	if is_instance_valid(app):
		if is_instance_valid(app.hand):app.hand.visible=_held
		app.context_tick=0.
	site=""
	receipt={}
	if _live():
		grid.clear_receipt()
		field.signs(_view,"")

func _leave()->void:
	if site!="":_dismiss()
	if is_instance_valid(app) and is_instance_valid(app.ui) and app.ui.page in PAGES:app.ui.close()

func _exit_tree()->void:
	# Siblings, including the 3D anchor and camera, may already be gone.
	_ready_ports=false
	_token+=1
	if site!="":
		panel.dispose()
		if is_instance_valid(app) and is_instance_valid(app.hand):app.hand.visible=_held
		site=""

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and site!="" and _live():
		_leave()
		if app.active():app.ui.show_page("pause")

func draw_panel(ui)->void:
	if not _live() or site=="" or ui.page!="amber" or str(ui.arg)!=site:return
	_token+=1
	panel.dispose()
	panel=Journal.new()
	panel.mount(ui,_button.bind(_token))
	_redraw()

func draw_catalogue(ui)->void:
	if not _live() or site=="" or ui.page!="amber_catalogue" or str(ui.arg)!=site:return
	_token+=1
	panel.dispose()
	panel=Journal.new()
	var kind:int=selected if selected>=0 else state.sample
	if site.begins_with("seed"):kind=H.WILD[int(site.right(1))]
	if site.begins_with("plot") and state.plots[int(site.right(1))].kind>=0:kind=state.plots[int(site.right(1))].kind
	if site=="pair" and ledger.pair_child()>=0:kind=ledger.pair_child()
	panel.catalogue(ui,ledger,kind,_button.bind(_token))

func _redraw()->void:
	if not _live() or site=="" or app.ui.page!="amber" or str(app.ui.arg)!=site:return
	var r:=Routes.new()
	r.reading(ledger,site,selected,tab,receipt,field.titles[site])
	_kinds=r.kinds
	selected=r.selected
	panel.set_view(r,_notice if _feedback>0. else "",_positive)

func _input(e:InputEvent)->void:
	if site=="" or not _live() or app.ui.page not in PAGES:return
	if app.ui.page=="amber" and panel.direct(e):
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey or not e.pressed or e.echo:return
	var key:int=e.physical_keycode if e.physical_keycode else e.keycode
	var action:=""
	var book:bool=app.ui.page=="amber_catalogue"
	match key:
		KEY_ENTER,KEY_E,KEY_SPACE:action="back" if book else panel.primary
		KEY_J,KEY_H:action="back" if book else "book"
		KEY_A,KEY_LEFT:action="kind"+str(posmod(panel.index-1,12)) if book else "prev" if panel.buttons.has("prev") else panel.primary
		KEY_D,KEY_RIGHT:action="kind"+str(posmod(panel.index+1,12)) if book else "next" if panel.buttons.has("next") else panel.secondary
		KEY_Q:action=panel.secondary
		_:return
	get_viewport().set_input_as_handled()
	if not action.is_empty():_button(action,_token)

func _button(id:String,gen:int)->void:
	if gen!=_token or _busy or not _live() or site=="" or app.ui.page not in PAGES:return
	if not panel.buttons.has(id) or not is_instance_valid(panel.buttons[id]) or not panel.buttons[id].is_visible_in_tree() or panel.buttons[id].disabled:return
	if id in ["close","leave"]:
		_leave()
		return
	if not field.accessible(site,false):return
	if app.ui.page=="amber_catalogue":
		if id=="back":app.ui.back()
		elif id.begins_with("kind"):panel.select(ledger,int(id.trim_prefix("kind")))
		return
	_feedback=0.
	if id=="book":
		app.ui.show_page("amber_catalogue",site)
		return
	if id in ["prev","next"] and not _kinds.is_empty():
		selected=_kinds[posmod(_kinds.find(selected)+(1 if id=="next" else -1),_kinds.size())]
		_redraw()
		return
	if site=="archive" and id in ["tabs","gift","deposit","return"]:
		tab=["tabs","gift","deposit","return"].find(id)
		selected=-1
		_redraw()
		return
	if panel.payload.has(id):
		var args:Array=panel.payload[id]
		interact(site,args[0],args[1])

func interact(key:String,cmd:String,arg:=-1)->bool:
	# Even an already scheduled press must still refer to the current station,
	# its visible tool AND its exact revision (the harvest ticket or selection).
	if _busy or not _live() or site=="" or site!=key.trim_prefix("amber:") or app.ui.page!="amber" or str(app.ui.arg)!=site:return false
	if not receipt.is_empty() or not field.accessible(site,false):return false
	var id:=""
	for tool:String in panel.payload:
		if panel.payload[tool]==[cmd,arg]:id=tool;break
	if id=="" or not panel.buttons.has(id) or panel.buttons[id].disabled or not panel.buttons[id].is_visible_in_tree():return false
	_busy=true
	if cmd=="flow_all":_rain()
	var k:int=selected
	if site.begins_with("plot") and cmd!="sow":k=state.plots[int(site.right(1))].kind
	if site.begins_with("seed"):k=H.WILD[int(site.right(1))]
	if site=="pair":k=ledger.pair_child()
	var ok:=ledger.act(site,cmd,arg)
	if ok:
		if site=="archive":
			tab=0
			selected=-1
		receipt=ledger.last.duplicate()
		_sync(true,true)
		if not ledger.cue.is_empty():grid.cue(ledger.cue,site,cmd,k)
		if not receipt.is_empty():grid.receipt(site,receipt.key)
	_notice=ledger.notice
	_positive=ok
	_feedback=3. if not ok else 1.65 if cmd in ["store","fetch","extract","bottle","sap","pick","pollinate","prism","flow_all","clear"] else 0.
	_busy=false
	_redraw()
	return ok

func _process(dt:float)->void:
	if not _live():
		if site!="":_dismiss()
		return
	var page:String=app.ui.page
	if site!="" and page not in PAGES:_dismiss()
	if not app.active() and not app.ui.live_shop_page():return
	dt=clampf(dt,0.,.25)
	if site!="":
		_near+=dt
		_feedback=maxf(0.,_feedback-dt)
		if _near>=.27:
			_near=0.
			if not field.accessible(site,false):
				_leave()
				return
		field.follow(dt)
	grid.step(site)
	_clock+=dt
	if _clock<.10:return
	_clock=0.
	if site=="irrigation":_rain()
	_sync(ledger.advance())
	if site!="" and page=="amber":_redraw()
