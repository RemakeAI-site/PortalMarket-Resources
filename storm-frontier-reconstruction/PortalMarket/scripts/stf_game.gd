extends Node3D
## Диспетчерская «Импульс». Local scene controller only, never preloaded in
## the menu. The ledger, the physical faces and the visual mirrors are split
## so that effects (including lightning-off) cannot influence stock.
const Reaction:=preload("res://scripts/stf_reaction.gd")
const Field:=preload("res://scripts/stf_field.gd")
const Grid:=preload("res://scripts/stf_grid.gd")
const Journal:=preload("res://scripts/stf_journal.gd")
const GUIDE:="storm_field_guide"
const ROUTE:="Охота за грозой — отдельный маршрут. За мостом справа войдите в диспетчерскую. У южного окна откройте «Прогноз» и выберите поле. На любом приборе доступна карта маршрута."
var app
var ledger:=Reaction.new()
var field:=Field.new()
var grid:=Grid.new()
var panel:=Journal.new()
var site:=""
var receipt:Dictionary={}
var targets:Dictionary={}
var weather:Node
var _ready_ports:=false
var _token:=0
var _was_hand:=false
var _busy:=false
var _ui_clock:=0.
var _near_clock:=0.
var _grid_clock:=0.
var _alert_time:=0.
var _last_view:Dictionary={}
var _valid_ticket:=0
var _guide_intro:=""

func install(a,q:int)->void:
	if app!=null or not a.s or int(a.s.world)!=8:return
	app=a
	var land:=app.level.find_child("StormFrontier212",true,false) as Node3D
	if not land or not ledger.install(app):return
	weather=app.level.get_node_or_null("StormAtmosphere")
	if not field.install(app,self,land):
		push_error("STF: missing field marker")
		return
	targets=field.targets
	grid.install(app,self,field.anchors,q)
	_ready_ports=true
	if is_instance_valid(app.recon_activity):
		_guide_intro=app.recon_activity.cfg.intro
	_publish(true)
	if ledger.phase()=="armed":_prelude()

func _live()->bool:
	return _ready_ports and is_inside_tree() and is_instance_valid(app) and app.storm_activity==self and app.playing and not app.switching and ledger.valid()

func _update_guide()->void:
	if is_instance_valid(app.recon_activity):
		var next:=ROUTE if ledger.phase()=="idle" else "Охота за грозой. "+str(Field.DIRECTIONS[ledger.where()])
		app.recon_activity.cfg.intro=_guide_intro+"\n\n"+next

func _sky()->Node:
	if not is_instance_valid(weather) or not weather.is_inside_tree():
		weather=app.level.get_node_or_null("StormAtmosphere")
	return weather

func _prelude()->void:
	var sky:=_sky()
	if sky and sky.has_method("suggest"):sky.suggest(ledger.channel(),float(ledger.state.order.time))

func _forecast(c:int)->Dictionary:
	var sky:=_sky()
	if sky and sky.has_method("forecast"):
		var data:Variant=sky.forecast(c)
		if data is Dictionary:return data
	return {"eta":Reaction.ETA[c],"wind":.28,"wetness":.22,"phase":"Облачно"}

func _publish(force:=false)->void:
	var view:=ledger.snapshot()
	if force or view!=_last_view:
		grid.publish(view)
		if force or _last_view.get("phase","")!=view.phase:
			_update_guide()
			grid.refresh(ledger)
			field.update_route(ledger,site)
		_last_view=view

func prompt(full_key:String)->String:
	if not _live() or not full_key.begins_with("storm:"):return ""
	var key:=full_key.trim_prefix("storm:")
	if not targets.has(key):return ""
	match key:
		"relay":return "Западное эхо · настроено" if ledger.state.relay==2 else "Восстановить Эхо"
		"cave":
			if not ledger.cave_open():return ""
			if not ledger.state.seam:return "Исследовать осыпь"
			return "Извлечь фульгурит" if ledger.state.revealed else "Найти свежий след"
		"forecast":return "Выбрать поле грозы" if ledger.phase() in ["idle","forecast","prepare"] else "Открыть карту промысла"
	if key!=ledger.where():return "Маршрут · "+str(Field.PORTS[ledger.where()][1])
	match key:
		"prepare":return "Подготовить капсулу"
		"a","b":return "Установить ловушку" if ledger.phase()=="prepare" else "Наблюдать грозу"
		"balance":return "Уравновесить два цвета"
		"condense":return "Сформировать товар"
		"output":return "Забрать · "+str(app.g.items[ledger.product()].name)
	return "Карта промысла"

func activate(full_key:String)->void:
	if not _live() or _busy or not app.active() or not full_key.begins_with("storm:"):return
	var key:=full_key.trim_prefix("storm:")
	if not field.accessible(key,true) or prompt(full_key).is_empty():return
	if not site.is_empty():_dismiss()
	site=key
	_alert_time=0.
	ledger.notice=""
	receipt={}
	_near_clock=0.
	_was_hand=app.hand.visible
	app.hand.hide()
	field.update_route(ledger,site)
	if site in ["a","b"] and ledger.where()==site and ledger.phase() in ["armed","capture"]:
		field.view(ledger.channel())
	app.ui.show_page("storm",site)

func _dismiss(refresh_route:=true)->void:
	_token+=1
	field.dismiss()
	if is_instance_valid(app):
		if is_instance_valid(app.hand):app.hand.visible=_was_hand
		app.context_tick=0.
	site=""
	receipt={}
	_valid_ticket=0
	if refresh_route and _live():field.update_route(ledger,"")

func _leave()->void:
	var show_next:=_live() and not site.is_empty() and receipt.is_empty() and ledger.phase() not in ["idle","armed","capture"] and ledger.where()!=site
	if site!="":_dismiss()
	if is_instance_valid(app) and is_instance_valid(app.ui) and app.ui.page in ["storm",GUIDE]:
		app.ui.close()
		if show_next:app.toast(Field.DIRECTIONS[ledger.where()])

func _exit_tree()->void:
	# Child colliders leave first; do not reposition an inactive route arrow.
	if site!="":_dismiss(false)

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and site!="" and _live():
		_leave()
		if app.active():app.ui.show_page("pause")

func draw_panel(ui)->void:
	if not _live() or site=="" or ui.page!="storm" or str(ui.arg)!=site:return
	_token+=1
	panel=Journal.new()
	var generation:=_token
	panel.mount(ui,Field.PORTS[site][1],func(command:String):_button(generation,command))
	_redraw()

func draw_guide(ui)->void:
	if not _live() or ui.page!=GUIDE:return
	_token+=1
	Journal.guide(ui,ledger,field)

func _input(e:InputEvent)->void:
	if not e is InputEventKey or not e.pressed or e.echo or not _live() or site=="" or app.ui.page!="storm":return
	var key:int=e.physical_keycode if e.physical_keycode else e.keycode
	var action:=""
	match key:
		KEY_ENTER,KEY_E,KEY_SPACE:action=panel.primary
		KEY_J,KEY_H:action="book"
		KEY_A,KEY_LEFT:action="gold" if panel.buttons.gold.visible else panel.secondary
		KEY_D,KEY_RIGHT:action="blue" if panel.buttons.blue.visible else (panel.third if panel.third!="" else panel.secondary)
		KEY_Q:action=panel.secondary
		_:return
	get_viewport().set_input_as_handled()
	if not action.is_empty():_button(_token,action)

func _button(generation:int,command:String)->void:
	if generation!=_token or _busy or not _live() or site=="" or app.ui.page!="storm":return
	if not panel.buttons.has(command) or not panel.buttons[command].is_visible_in_tree() or panel.buttons[command].disabled:return
	if command in ["close","leave"]:
		_leave()
		return
	if not field.accessible(site,false):return
	if command=="book":
		app.ui.show_page(GUIDE,site)
		return
	_busy=true
	var origin:Vector3=targets[site].global_position
	var done:=ledger.act(site,command,_valid_ticket)
	if ledger.cue!="":grid.notify(ledger.cue,origin,.78)
	_alert_time=2.7 if ledger.notice!="" else 0.
	if done:
		if command=="arm":
			_prelude()
			field.view(ledger.channel())
		if command in ["claim","extract"]:receipt=ledger.last.duplicate()
		_publish(true)
	_busy=false
	if _live() and site!="" and app.ui.page=="storm":_redraw()

func _advance(dt:float)->void:
	var change:=ledger.advance(dt,site=="condense" and app.ui.page=="storm")
	if change=="capture":
		var sky:=_sky()
		if sky and sky.has_method("capture"):sky.capture(ledger.channel())
	elif change=="stabilize":
		grid.notify("balance",targets.balance.global_position,.85)
		if app.active():app.toast("Захват удался! "+str(Field.DIRECTIONS.balance))
	_grid_clock+=dt
	if not change.is_empty() or _grid_clock>=.11:
		_publish(not change.is_empty())
		_grid_clock=0.
	grid.advance(ledger,dt)
	field.follow(dt,ledger.phase(),app._held_quiet)

func _process(dt:float)->void:
	if not _live():
		if site!="":_dismiss()
		return
	var page:String=app.ui.page
	dt=clampf(dt,0.,.25)
	if site!="" and page not in ["storm",GUIDE]:_dismiss()
	if page==GUIDE:return
	if not app.active() and page!="storm" and not app.ui.live_shop_page():return
	if site!="":
		_near_clock+=dt
		if _near_clock>=.27:
			_near_clock=0.
			if not field.accessible(site,false):
				_leave()
				return
	_alert_time=maxf(0.,_alert_time-dt)
	_advance(dt)
	if site=="" or app.ui.page!="storm" or not is_instance_valid(panel.body):return
	_ui_clock+=dt
	if _ui_clock>=(.027 if ledger.phase()=="condense" else .11):
		_ui_clock=0.
		_redraw()

func _line(t:String,help:String,tint:=Journal.Amber)->void:
	if _alert_time>0. and not ledger.notice.is_empty():
		panel.detail(t,ledger.notice,Journal.Warn if ledger.cue=="correct" else tint)
	else:panel.detail(t,help,tint)

func _redraw()->void:
	if not _live() or app.ui.page!="storm" or not is_instance_valid(panel.body):return
	var phase:=ledger.phase()
	var j:Dictionary=ledger.state.order
	var c:=ledger.channel()
	var heading:String=Field.PORTS[site][1]
	var hint:="ИМПУЛЬС   /   "+str(Journal.PHASE_TEXT.get(phase,""))
	if c>=0:hint=Reaction.LABEL[c]+"   /   "+str(Journal.PHASE_TEXT[phase])
	if site=="forecast":
		var f:=_forecast(maxi(c,0))
		var wind:=clampf(float(f.get("wind",.2)),0.,1.)
		var sky_name:=str(f.get("phase","Облачно"))
		hint=sky_name if panel.narrow else sky_name+"  ·  Ветер "+("сильный" if wind>.6 else "умеренный" if wind>.27 else "слабый")
	panel.reset(heading,hint,app.g.space(),Reaction.STEPS[phase])
	_valid_ticket=ledger.state.seam if site=="cave" else j.id
	if not receipt.is_empty():
		panel.gauge("load",1.)
		_result(receipt.k,true)
	elif site=="relay":_relay()
	elif site=="cave":_cave()
	elif site=="forecast" and phase in ["idle","forecast","prepare"]:_forecast_panel()
	elif site=="prepare" and phase in ["forecast","prepare"]:_prepare()
	elif site!=ledger.where():
		panel.gauge()
		_line("Далее: "+str(Field.PORTS[ledger.where()][1]),Field.DIRECTIONS[ledger.where()],Journal.Sea)
		panel.choice("leave","К маршруту",true,true)
	elif site in ["a","b"]:_field()
	elif phase=="stabilize":_balance()
	elif phase=="condense":_condense()
	elif phase=="ready":
		panel.gauge("load",1.)
		_result(ledger.product(),false)
	panel.finish()

func _forecast_panel()->void:
	var c:=ledger.channel()
	var a:=ledger.stock(0)
	var b:=ledger.stock(1)
	var eta_a:=str(float(_forecast(0).get("eta",4.5))).replace(".",",")
	var eta_b:=str(float(_forecast(1).get("eta",5.5))).replace(".",",")
	panel.gauge()
	if c<0:
		_line("Грозы в запасе   /   А: %d из 2, Б: %d из 2"%[a,b],"А: «Медленный импульс», 2 слоя. Б: «Печатный разряд», 3 слоя. Старт у мачты.")
	else:
		var action:String="Подготовьте капсулу напротив, у северной стены." if ledger.phase()=="forecast" else Field.DIRECTIONS[ledger.where()]
		_line("Выбрано "+str(Reaction.LABEL[c]),action+" Можно сменить поле.",Journal.Sea)
	for n in 2:
		var eta:=eta_a if n==0 else eta_b
		var text:String=Reaction.LABEL[n] if not panel.narrow else ["А","Б"][n]
		var ready:=ledger.available(n)
		var caption:=text+" · "+(eta+" с" if ready else "%d с отдыха"%ledger.wait_for(n))
		panel.choice("a" if n==0 else "b",caption,ready and c!=n,c<0 and (n==0 or not ledger.available(0)))
	if c>=0:panel.choice("leave","Далее",true,true)

func _prepare()->void:
	var j:Dictionary=ledger.state.order
	var sku:String=Reaction.SKU[ledger.channel()]
	var plain:String=app.g.items[sku].name
	panel.gauge()
	if j.phase=="prepare":
		_line("В ловушке · "+str(app.g.items[ledger.product()].name),Field.DIRECTIONS[ledger.where()],Journal.Sea)
	else:
		var echo_note:="«Эхо» даёт грозовой перламутр." if ledger.echo_open() else ("«Эхо» отдыхает: %d с."%ledger.wait_for(2) if ledger.state.relay==2 else "«Эхо» открывается в Релейной слева за мостом.")
		_line(plain+"  ·  %d р."%app.g.price(sku),"Одна капсула на одно событие. "+echo_note)
	panel.choice("plain","Обычная" if panel.narrow else "Обычная капсула",j.phase!="prepare" or j.echo,j.phase!="prepare")
	if ledger.state.relay==2:panel.choice("echo","Эхо · %d р."%app.g.price(Reaction.SKU[2]),ledger.echo_open() and not j.echo)
	if j.phase=="prepare":panel.choice("leave","В поле",true,true)

func _field()->void:
	var j:Dictionary=ledger.state.order
	match ledger.phase():
		"prepare":
			panel.gauge()
			_line("Ловушка готова · 1 капсула","Через %s с после сигнала гроза дойдёт до мачты. Место в сумке потребуется только у выдачи."%str(Reaction.ETA[ledger.channel()]).replace(".",","))
			panel.choice("arm","Раскрыть ловушку",true,true)
		"armed":
			panel.gauge("load",ledger.progress())
			_line("Облако над мачтой · %s с"%("%.1f"%j.time).replace(".",","),"Смотрите на вершину. Можно закрыть прибор: захват продолжится.",Journal.Blue)
			panel.choice("leave","Отойти",true,true)
		"capture":
			panel.gauge("load",ledger.progress())
			_line("Гроза поймана · %d %%"%roundi(100.*ledger.progress()),"Импульс движется к диспетчерской. Следующий прибор — «Баланс».",Journal.Sea)
			panel.choice("leave","Отойти",true,true)

func _balance()->void:
	var j:Dictionary=ledger.state.order
	if j.haze>0:
		panel.gauge("load",.8+.1*j.haze)
		_line("Лишний ореол · %d"%j.haze,"Снимите наружную оболочку. Синий и янтарный потоки останутся в капсуле.")
		panel.choice("vent","Снять ореол",true,true)
	elif j.tone!=ledger.wanted():
		panel.gauge("sign",float(j.tone),float(ledger.wanted()))
		_line("Знак грозы · "+str(Reaction.SIGNS[ledger.wanted()]),"Совместите знак капсулы с золотой меткой. Сейчас: "+str(Reaction.SIGNS[j.tone])+".")
		panel.choice("tone","Повернуть знак",true,true)
		panel.choice("stable","Проверить")
	else:
		var blue:int=j.blue
		panel.gauge("balance",float(blue)/8.,float(ledger.blue_target())/8.)
		var title:="Синий %d  ·  Янтарь %d"%[blue,8-blue]
		var direction:="Добавьте синего." if blue<ledger.blue_target() else "Добавьте янтаря."
		if ledger.aligned():_line(title,"Граница совпала с риской. Зафиксируйте равновесие.",Journal.Sea)
		else:_line(title,"Доведите границу до белой риски. "+direction)
		panel.choice("blue","+ Синий",blue<8)
		panel.choice("gold","+ Янтарь",blue>0)
		panel.choice("stable","Фиксировать",true,true)

func _condense()->void:
	var j:Dictionary=ledger.state.order
	if not j.docked:
		panel.gauge()
		_line("Готово к сжатию",str(app.g.items[ledger.product()].name)+" · слоёв: %d. Установите капсулу."%ledger.layer_count())
		panel.choice("dock","Вставить капсулу",true,true)
	else:
		var w:=ledger.window()
		panel.gauge("seal",ledger.needle(),w.x,w.y)
		var loaded:bool=j.time<=0.
		var title:="Слой %d из %d"%( [j.layers+1,ledger.layer_count()] )
		var text:="Нажмите «Оттиск» внутри зелёной полосы. Промах можно исправить."
		if not loaded:text="Кольца занимают положение…"
		elif ledger.in_window():text="Сейчас! Нажмите «Оттиск»."
		_line(title,text,Journal.Sea if ledger.in_window() and loaded else Journal.Amber)
		panel.choice("pace","Обычный ход" if ledger.slow else "Замедлить")
		panel.choice("seal","Оттиск",loaded,true)

func _result(k:String,obtained:bool)->void:
	var item:Dictionary=app.g.items[k]
	var header:="%s × 1"%item.name
	var text:="%s · %d р. · "%[app.g.RARITY[item.rarity],app.g.price(k)]
	if obtained:
		_line(header,text+"В рюкзаке. На складе выгрузите товар и возьмите коробку для полки.",Journal.Sea)
		panel.choice("leave","Готово",true,true)
		return
	var ok:=ledger.fits(k)
	if ok:text+="В сумке: "+("1 место." if item.size==1 else "%d места."%item.size)+" Можно забирать."
	else:text+="Нет места. Резерв здесь. Разгрузитесь и вернитесь."
	_line(header,text,Journal.Sea if ok else Journal.Warn)
	panel.choice("extract" if site=="cave" else "claim","В рюкзак" if ok else "В резерве",ok,true)
	if not ok:panel.choice("leave","Отойти",true,true)

func _relay()->void:
	var st:Dictionary=ledger.state
	if st.relay>=2:
		panel.gauge("load",1.)
		_line("Западное Эхо восстановлено","Выберите «Эхо» на подготовке в диспетчерской. Один раз за игровой день.",Journal.Sea)
		panel.choice("leave","Готово",true,true)
	else:
		panel.gauge("sign",float(st.bearing),float(ledger.relay_target()))
		_line("Отклик %d из 2 · %s"%[st.relay+1,Reaction.SIGNS[ledger.relay_target()]],"Совместите бирюзовый знак с золотой окружностью, затем закрепите диск.")
		panel.choice("turn","Поворот",true,st.bearing!=ledger.relay_target())
		panel.choice("lock","Закрепить",true,st.bearing==ledger.relay_target())

func _cave()->void:
	panel.gauge()
	if not ledger.state.seam:
		var remaining:=ceili(float(ledger.state.mineral_due)-ledger.now())
		_line("Остывшая порода","Поймайте грозу на любой мачте." if remaining<=0 else "Жила восстановится через %d с. Затем поймайте новую грозу."%remaining)
		panel.choice("leave","Вернуться",true,true)
	elif not ledger.state.revealed:
		_line("Янтарный след","Сканер различает три светлых шва. Раскройте породу, чтобы увидеть включение.")
		panel.choice("scan","Проявить жилу",true,true)
	else:_result(Reaction.SKU[3],false)
