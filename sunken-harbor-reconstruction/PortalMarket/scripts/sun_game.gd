extends Node3D
## ID 7 only. A live local activity riding the base UI's normal input lock.
## Anonymous world state never owns a bag, a clock or a second money system.
const Fish:=preload("res://scripts/sun_fishing.gd")
const Book:=preload("res://scripts/sun_journal.gd")
const Ledger:=preload("res://scripts/sun_salvage.gd")
const Rod:=preload("res://scripts/sun_fishing_rod.gd")
const Docks:=preload("res://scripts/sun_docks.gd")
const STATIONS:={
	"west":["FishWest","Западный причал","Рыбалка",.45,Vector3(1.01,.83,.85)],
	"east":["FishEast","Причал «Иволги»","Рыбалка",.47,Vector3(1.01,.85,.85)],
	"reef":["FishReef","Коралловая бухта","Рыбалка",.47,Vector3(1.03,.85,.95)],
	"trap":["TrapWest","Верша у свай","Верша",.63,Vector3(.76,.76,.76)],
	"table":["CatchTable","Рыбацкий стол","Стол",.10,Vector3(1.06,.64,.53)],
	"locker":["SunHoldLocker","Трюм «Иволги»","Сундук",.22,Vector3(.88,.57,.71)],
	"lift":["SunBayHoist","Бухта обломков","Лебёдка",.16,Vector3(.70,.72,.78)],
	"light":["RestorationMount","Великий маяк","Линза",.018,Vector3(.61,.60,.58)],
	"shell0":["SunShell0","Жемчужная отмель","Раковина",.05,Vector3(.71,.49,.71)],
	"shell1":["SunShell1","Грот лазури","Раковина",.05,Vector3(.71,.49,.71)],
	"shell2":["SunShell2","Розовый риф","Раковина",.05,Vector3(.71,.49,.71)]
}
var app
var fish:=Fish.new()
var ledger:=Ledger.new()
var rod:Node3D
var panel:=Book.new()
var targets:Dictionary={}
var anchors:Dictionary={}
var shore
var sea
var docks
var fleet
var tower
var eco
var weather
var labels:Dictionary={}
var site:=""
var receipt:Dictionary={}
var tab:=0
var _previous_hand:=false
var _token:=0
var _hold:=false
var _clock:=0.
var _repeat:=0.
var _ui_clock:=0.
var _busy:=false
var _lever:=0.
var _locker:=0.
var _trap:=0.
var _oyster:=[0.,0.,0.]
var _pearls:=[true,true,true]
var _gear_stamp:=-1.
var _menu_updated:=-1.
var _last_status:=""
var _idle_clock:=0.
var _previous_view:=""
var _pull_interval:=0.

func install(a,_q:int) -> void:
	if app!=null or not a.s or int(a.s.world)!=7:return
	app=a
	shore=app.level.find_child("SunkenHarbor211",true,false)
	if not shore:return
	sea=shore.get_node_or_null("SunkenOcean")
	docks=shore.get_node_or_null("SunkenDocks")
	fleet=shore.get_node_or_null("SunkenFleet")
	tower=shore.get_node_or_null("GreatLighthouse")
	eco=shore.get_node_or_null("SunkenEcology")
	weather=app.level.get_node_or_null("SunkenAtmosphere")
	ledger.install(app)
	if not ledger.valid():return
	for key:String in STATIONS:
		var def:Array=STATIONS[key]
		var mark:=shore.find_child(def[0],true,false) as Marker3D
		if not mark:continue
		anchors[key]=mark
		var p:=to_local(mark.global_position)+Vector3.UP*float(def[3])
		if key=="light":p+=Vector3.BACK*.18
		var b:StaticBody3D=app.a.solid(self,p,def[4],"sunken:"+key,true)
		b.name=def[0]+"Action"
		b.set_meta("sunken_title",def[1])
		b.collision_mask=0
		targets[key]=b
		var l:Label3D=app.a.label(self,p+Vector3.UP*(.48 if key.begins_with("shell") else .65),def[2],.00214,"fff1cd")
		l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.font_size=34
		l.outline_size=8
		l.visibility_range_end=5.1 if key.begins_with("shell") else 7.5
		l.visibility_range_end_margin=.43
		l.double_sided=true
		labels[key]=l
	if tower:tower.set_restored(ledger.state.lit)
	_trap=1. if ledger.trap_seconds()>=0 else 0.
	if docks:Docks.trap_pose(docks,_trap)
	if is_instance_valid(app.recon_activity):
		app.recon_activity.cfg.intro+="\n\nРыбалка · наведитесь на знак рыбы на любом из двух причалов или в коралловой бухте. Удочка и приманки бесплатны. Откройте «Журнал» у снастей, чтобы узнать точные забросы. На западе есть верша и рыбацкий стол; в трюме «Иволги» спрятана карта обломков."
	_pose(.0,true)

func _live() -> bool:
	return is_inside_tree() and is_instance_valid(app) and app.playing and not app.switching and app.sunken_activity==self and ledger.valid()

func _near(key:String,starting:=false) -> bool:
	if not _live() or not targets.has(key):return false
	var b:StaticBody3D=targets[key]
	if not is_instance_valid(b) or not b.is_inside_tree() or app.gathering!="" or not app.build.is_empty():return false
	var eye:Vector3=app.cam.global_position
	if eye.distance_to(b.global_position)>3.99:return false
	if not starting:return true
	if app.cam.is_position_behind(b.global_position):return false
	var ray:=PhysicsRayQueryParameters3D.create(eye,eye-app.cam.global_basis.z*3.25,3)
	if get_world_3d().direct_space_state.intersect_ray(ray).get("collider")==b:return true
	return eye.distance_to(b.global_position)<=3.25 and app.a.context_targets.visible_from(app,{"pos":b.global_position,"body":b,"key":"sunken:"+key})

func prompt(full_key:String) -> String:
	if not _live() or not full_key.begins_with("sunken:"):return ""
	var key:=full_key.trim_prefix("sunken:")
	if not targets.has(key):return ""
	if ledger.has_pending():return "Забрать резерв · "+app.g.items[ledger.state.reserve.k].name
	if key in Fish.GROUNDS:
		return "Закинуть удочку · журнал" if ledger.stock_left(key)>0 else "Косяк вернётся через %d с"%ledger.next_cast(key)
	if ledger.rest(key)>0 and key!="trap":return "Новый запас через %d с"%ledger.rest(key)
	match key:
		"trap":
			var left:=ledger.trap_seconds()
			if left>0:return "Приманка в воде · %d с"%left
			if left==0:return "Поднять вершу"
			return "Поставить за %d р."%Ledger.TRAP_COST if ledger.trap_wait()==0 else "Перерыв · %d с"%ledger.trap_wait()
		"table":return "Снасти · упаковка · журнал"
		"locker":return "Открыть сундук штурмана"
		"light":return "Карты косяков" if ledger.state.lit else "Восстановить оптику"
		"lift":return "Зацепить груз · "+ledger.ebb_text() if ledger.known_hold() else "Карта в трюме «Иволги»"
		"shell0":return "Раскрыть · "+ledger.ebb_text()
		"shell1","shell2":return "Раскрыть раковину"
	return ""

func activate(full_key:String) -> void:
	if _busy or not _live() or not app.active() or not full_key.begins_with("sunken:"):return
	var key:=full_key.trim_prefix("sunken:")
	if not _near(key,true):return
	if not site.is_empty():_dismiss()
	site=key
	fish.place(site,ledger.gear())
	tab=Fish.GROUNDS.find(site) if site in Fish.GROUNDS else 3
	_previous_hand=app.hand.visible
	app.hand.hide()
	receipt=ledger.state.reserve.duplicate()
	_last_status=""
	_menu_updated=-1.
	_gear_stamp=-1.
	for label:Label3D in labels.values():label.hide()
	if site in Fish.GROUNDS and receipt.is_empty():_cast_view()
	app.ui.show_page("sunken",site)

func _rig() -> void:
	if is_instance_valid(rod):return
	rod=Rod.new()
	rod.name="FishingTackle"
	add_child(rod)
	rod.install(app,sea)

func _cast_view() -> void:
	_rig()
	rod.clear_reward()
	rod.open(anchors[site],fish)

func _dismiss() -> void:
	_token+=1
	_hold=false
	ledger.cancel()
	fish.reset()
	if is_instance_valid(rod):rod.close(app)
	if is_instance_valid(app) and is_instance_valid(app.hand):app.hand.visible=_previous_hand
	for label:Label3D in labels.values():
		if is_instance_valid(label):label.show()
	receipt={}
	site=""
	_previous_view=""
	_idle_clock=1.
	if is_instance_valid(app):app.context_tick=0.

func _leave() -> void:
	if not site.is_empty():_dismiss()
	if is_instance_valid(app) and is_instance_valid(app.ui) and app.ui.page in ["sunken","sunken_journal"]:
		app.ui.close()

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and not site.is_empty() and _live():
		_leave()
		if app.active():app.ui.show_page("pause")

func _exit_tree() -> void:
	if site!="":_leave()

func draw_panel(ui) -> void:
	if not _live() or site=="" or ui.page!="sunken" or str(ui.arg)!=site:return
	_token+=1
	_hold=false
	panel=Book.new()
	var ticket:=_token
	panel.draw_panel(ui,STATIONS[site][1],func(command:String):_button(ticket,command))
	_previous_view=""
	_redraw()

func draw_journal(ui) -> void:
	if not _live() or ui.page!="sunken_journal":return
	_token+=1
	_hold=false
	Book.draw_journal(ui,ledger,tab,_page.bind(_token))

func _page(index:int,token:int) -> void:
	if token!=_token or not _live() or app.ui.page!="sunken_journal":return
	if index<0:
		app.ui.back()
		return
	tab=clampi(index,0,3)
	app.ui.show_page("sunken_journal",tab,true)

func _conditions() -> Array:
	var clear:bool=not is_instance_valid(sea) or sea.wind<.49
	var rain:bool=is_instance_valid(sea) and sea.storm>.21
	var dark:bool=is_instance_valid(weather) and weather.night>.38
	if not weather:dark=fposmod(ledger.now(),float(app.g.eco.day))>float(app.g.eco.day)*.80
	return [ledger.ebb(),not ledger.ebb(),not clear,clear and not rain,dark,rain]

func _cue(event:String,at:Vector3,amount:=1.) -> void:
	if event=="":return
	if app.level.has_meta("sun_tool_audio"):
		var method:Callable=app.level.get_meta("sun_tool_audio")
		if method.is_valid():
			method.call(event,at,amount)
			return
	app.sound.play("bell" if event in ["bite","catch","beacon"] else ("box" if event in ["lift","locker","trap","pack","pearl"] else "ui"))

func _water(action:String) -> void:
	if action=="":return
	var pos:Vector3=rod.float_at
	if action=="cast":pos=anchors[site].global_position
	if action=="splash":pos=rod.aimed
	if action in ["splash","bite","catch","escape","tension"] and is_instance_valid(sea):
		sea.splash(pos,.68 if action=="tension" else (.95 if action=="bite" else .81))
	if action=="escape":
		ledger.cancel()
		_hold=false
	if action=="catch":
		_hold=false
		if ledger.land(fish):
			receipt=ledger.last.duplicate()
		else:
			ledger.cancel()
			fish.lose("Снасть снята. Остальные находки сохранены.")
			return
	_cue(action,pos,.75 if action in ["reel","tension"] else 1.)
	_redraw()

func _button(token:int,action:String) -> void:
	if token!=_token or _busy or not _live() or app.ui.page!="sunken" or site=="" or not _near(site):return
	if not panel.buttons.has(action) or not panel.buttons[action].visible or panel.buttons[action].disabled:return
	_busy=true
	_apply(action)
	_busy=false
	if _live() and app.ui.page=="sunken" and site!="":_redraw()

func _apply(action:String) -> void:
	if action=="close":
		_leave()
		return
	if action=="journal":
		_hold=false
		app.ui.show_page("sunken_journal",tab)
		return
	if not receipt.is_empty():
		if action=="go" and ledger.has_pending():
			if ledger.claim(receipt.id):
				_cue("catch",targets[site].global_position)
			return
		if action=="go" and site in Fish.GROUNDS:
			receipt={}
			fish.reset()
			_cast_view()
		else:_leave()
		return
	if site in Fish.GROUNDS:
		_fishing_button(action)
		return
	var pos:Vector3=targets[site].global_position
	if site=="table":
		if action=="second" and _clock>=_gear_stamp:
			if ledger.upgrade(ledger.gear()):
				_cue("pack",pos)
				_gear_stamp=_clock+1.
				_last_status="Установлено: "+Fish.GEAR[ledger.gear()]
				_menu_updated=_clock+2.8
		elif action=="go":
			if ledger.pack(ledger.pair()):
				receipt=ledger.last.duplicate()
				_cue("pack",pos)
			else:
				_last_status="Освободите место для коробки в рюкзаке."
				_menu_updated=_clock+2.8
		return
	if action!="go":return
	match site:
		"trap":
			if ledger.trap_seconds()<0:
				if ledger.set_trap():_cue("trap",pos)
			elif ledger.haul_trap():
				receipt=ledger.last.duplicate()
				_cue("trap",pos)
		"light":
			if ledger.state.lit:
				tab=2
				app.ui.show_page("sunken_journal",tab)
			elif ledger.restore():
				tower.set_restored(true)
				_cue("beacon",pos)
		_:
			var event:="pearl" if site.begins_with("shell") else site
			if ledger.lift_ready(site):
				if ledger.recover(site):
					receipt=ledger.last.duplicate()
					_cue("catch",pos)
			elif ledger.advance_rig(site):_cue(event,pos)

func _fishing_button(action:String) -> void:
	match fish.phase:
		"aim":
			match action:
				"lane":fish.lane=(fish.lane+1)%3
				"reach":fish.reach=1-fish.reach
				"lure":fish.lure=1-fish.lure
				"go":
					if ledger.stock_left(site)<1:return
					var seed_value:int=int(app.s.seed)*41+int(ledger.now()*17.)+ledger.state.serial*1907
					if fish.cast(_conditions(),seed_value):
						if ledger.reserve_line(fish):_water("cast")
						else:fish.reset()
		"bite":
			if action=="go":
				_repeat=.55
				_water(fish.strike())
		"fight":
			if action=="go":
				_repeat=.55
				_water(fish.pull())
			elif action=="second":
				_hold=false
				_water(fish.ease())
		"lost":
			if action=="go":
				fish.reset()
				_cast_view()

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or not _live() or site=="" or app.ui.page!="sunken":return
	var k:int=event.physical_keycode if event.physical_keycode else event.keycode
	if k in [KEY_SPACE,KEY_E,KEY_ENTER] and not event.pressed:
		_hold=false
		return
	if not event.pressed or event.echo:return
	match k:
		KEY_SPACE,KEY_E,KEY_ENTER:
			_hold=site in Fish.GROUNDS and fish.phase=="fight"
			_button(_token,"go")
		KEY_Q:_button(_token,"second")
		KEY_A,KEY_LEFT:
			if fish.phase=="aim" and site in Fish.GROUNDS and receipt.is_empty():
				fish.lane=posmod(fish.lane-1,3)
				_redraw()
		KEY_D,KEY_RIGHT:_button(_token,"lane")
		KEY_W,KEY_S,KEY_UP,KEY_DOWN:_button(_token,"reach")
		KEY_B:_button(_token,"lure")
		KEY_J:_button(_token,"journal")
		_:return
	get_viewport().set_input_as_handled()

func _pose(dt:float,force:=false) -> void:
	var active:=site==ledger.operation and site!=""
	var u:=ledger.move_rig(dt) if active else 0.
	var trap_target:=1. if ledger.trap_seconds()>=0 else 0.
	if docks and trap_target!=_trap:
		_trap=move_toward(_trap,trap_target,dt*1.45)
		Docks.trap_pose(docks,smoothstep(0.,1.,_trap))
		if is_instance_valid(sea) and _trap==trap_target and anchors.has("trap"):
			sea.splash(anchors.trap.global_position+Vector3.BACK*.8,.56)
	if is_instance_valid(fleet):
		var locker:=u if active and site=="locker" else (1. if site=="locker" and receipt.get("from")=="locker" else 0.)
		if force or _locker!=locker:
			_locker=locker if active else move_toward(_locker,locker,dt*1.9)
			fleet.set_locker(_locker)
		var lift:=u if active and site=="lift" else (1. if site=="lift" and receipt.get("from")=="lift" else 0.)
		if force or _lever!=lift:
			_lever=lift if active else move_toward(_lever,lift,dt*.84)
			fleet.set_lift(_lever)
	if is_instance_valid(eco):
		for i in 3:
			var key:="shell%d"%i
			var available:=ledger.rest(key)==0
			var opening:=u if active and site==key else 0.
			if force or opening!=_oyster[i] or available!=_pearls[i]:
				_pearls[i]=available
				_oyster[i]=opening if active and site==key else move_toward(_oyster[i],opening,dt*1.83)
				eco.set_shell(i,_oyster[i],available)

func _process(dt:float) -> void:
	if not _live():
		if site!="":_dismiss()
		return
	var page:String=app.ui.page
	if site!="" and (page not in ["sunken","sunken_journal"] or not _near(site)):
		if page in ["sunken","sunken_journal"]:_leave()
		else:_dismiss()
	if page=="sunken_journal":return
	if not app.active() and page!="sunken" and not app.ui.live_shop_page():return
	dt=minf(.25,maxf(0.,dt))
	_clock+=dt
	if site=="":
		_idle_clock+=dt
		if _idle_clock<.11:return
		_pose(_idle_clock)
		_idle_clock=0.
		return
	if page!="sunken" or not is_instance_valid(panel.body):return
	_pose(dt)
	if site in Fish.GROUNDS and is_instance_valid(rod) and (receipt.is_empty() or fish.phase=="landed"):
		var action:=fish.advance(dt)
		rod.frame(fish,dt)
		if action!="":_water(action)
		if fish.phase=="fight" and (_hold or panel.buttons.go.button_pressed):
			_repeat-=dt
			if _repeat<=0.:
				_repeat=.55
				_water(fish.pull())
	if not receipt.is_empty():
		_rig()
		rod.showcase(receipt.k,dt,get_viewport().get_camera_3d())
	_ui_clock+=dt
	if _ui_clock>=.049:
		_ui_clock=0.
		_redraw()

func _redraw() -> void:
	if not _live() or app.ui.page!="sunken" or site=="" or not is_instance_valid(panel.body):return
	var view:=site+":"+fish.phase+":"+str(not receipt.is_empty())+":"+str(ledger.has_pending())
	if view!=_previous_view:
		panel.reset_controls()
		_previous_view=view
		panel.set_meter("")
	var sky:String=weather.weather_name if is_instance_valid(weather) else ("Штиль" if not sea or sea.wind<.5 else "Ветер")
	panel.set_status(app.s.cash,app.g.space(),ledger.ebb_text(),sky)
	panel.show_button("journal","Журнал",fish.phase not in ["cast","wait","bite","fight"] and ledger.operation=="")
	if not receipt.is_empty():
		_result_ui()
	elif site in Fish.GROUNDS:_fish_ui()
	else:_salvage_ui()

func _result_ui() -> void:
	var item:Dictionary=app.g.items[receipt.k]
	var measure:String="   ·   %d см"%receipt.cm if receipt.cm>0 else ""
	var name:String=item.name+measure+"   /   "+app.g.RARITY[item.rarity]
	var line:String=ledger.receipt_text()
	if receipt.get("from")=="locker" and not ledger.has_pending():line="На карте отмечена лебёдка: ищите обломки к северу от «Иволги»."
	panel.detail(name,"%d р.   ·   %s"%[app.g.price(receipt.k),line],Book.COLORS[item.rarity])
	if ledger.has_pending():
		panel.show_button("go","Забрать в рюкзак",ledger._fits(receipt.k))
		panel.show_button("second","К причалу")
	elif site in Fish.GROUNDS:
		panel.show_button("go","Снова закинуть")
		panel.show_button("second","Закончить")
	else:panel.show_button("go","Готово")

func _fish_ui() -> void:
	var go:="Подсечь" if panel.touch else "Подсечь   [E]"
	var again:="Забросить" if panel.touch else "Забросить   [E]"
	match fish.phase:
		"aim":
			var left:=ledger.stock_left(site)
			var i:=fish.forecast(_conditions())
			var key:String=Fish.SPECIES[i][0]
			var glimpse:String=app.g.items[key].name if ledger.state.lit or ledger.state.records.has(key) else "Тень %02d"%(i+1)
			panel.detail("%s   ·   %s   /   %d из 4"%[Fish.GEAR[fish.tier],glimpse,left],"Нажмите на направление, дальность и приманку. Точные сочетания в журнале." if left else "Косяк вернётся через %d с. Можно перейти к другому причалу."%ledger.next_cast(site))
			panel.show_button("lane",Fish.LANES[fish.lane]+"  ›")
			panel.show_button("reach",("%.1f м  ›"%fish.distance()).replace(".",",") if panel.narrow else ("%s · %.1f м  ›"%[Fish.REACH[fish.reach],fish.distance()]).replace(".",","))
			panel.show_button("lure",Fish.BAITS[fish.lure]+"  ›")
			panel.show_button("go",again,left>0)
		"cast","wait":
			panel.detail("Поплавок в полёте" if fish.phase=="cast" else "Следите за поплавком","Когда он нырнёт, нажмите «Подсечь». На реакцию есть несколько секунд.")
			panel.show_button("go",go,false)
		"bite":
			panel.detail("КЛЮЁТ!   ·   %.1f с"%(fish.strike_time-fish.age),"Поплавок ушёл под воду. Подсеките сейчас!",Book.AQUA)
			panel.show_button("go",go)
			panel.set_meter("bar",1.-fish.age/fish.strike_time)
		"fight":
			var risk:=fish.danger()
			var hint:="Сильный рывок!" if fish.burst() else "Тяните короткими рывками."
			hint="Ослабьте леску, иначе она порвётся!" if risk else hint+" Перед красной зоной ослабляйте леску."
			panel.detail("Натяжение %d %%     /     Улов %d %%"%[roundi(fish.stress*100.),roundi(fish.line*100.)],hint,"ff947b" if risk else Book.AQUA)
			panel.show_button("second","Ослабить" if panel.touch else "Ослабить   [Q]")
			panel.show_button("go","Подмотать" if panel.touch else "Подмотать   [E]")
			panel.set_meter("fight",fish.stress,fish.line,risk)
		"lost":
			panel.detail("Сход",fish.failure,"ffae92")
			panel.show_button("go","Ещё раз")

func _salvage_ui() -> void:
	if site=="trap":
		var t:=ledger.trap_seconds()
		var wait:=ledger.trap_wait()
		if t<0:
			var status:="Поставить   ·   %d р."%Ledger.TRAP_COST
			var reason:="Ставьте у свай и возвращайтесь через 36 с. Одна рыба, не более двух постановок за сутки."
			if wait>0:reason="Новая постановка через %d с. Пока можно заняться рыбалкой."%wait
			elif app.s.cash<Ledger.TRAP_COST:reason="На прикорм нужно %d р. Удочка на настиле бесплатна."%Ledger.TRAP_COST
			panel.detail("Верша   ·   осталось %d из 2"%ledger.trap_left(),reason)
			panel.show_button("go",status,wait==0 and app.s.cash>=Ledger.TRAP_COST)
		else:
			panel.detail("Улов в верше" if t==0 else "Верша под водой   ·   %d с"%t,"Поднимите вершу и заберите улов." if not t else "Ждать здесь не нужно. Верша удержит одну рыбу до возвращения.")
			panel.show_button("go","Поднять вершу",t==0)
			panel.set_meter("bar",1.-float(t)/Ledger.TRAP_SOAK)
	elif site=="table":
		var tier:=ledger.gear()
		var inputs:=ledger.pair()
		var enough:=inputs.size()==2
		var tip:="Для набора нужны две рыбы: серебрянка, медовый окунь или рифовый вымпел. Можно смешивать."
		if enough:tip="%s + %s → набор за %d р. Для упаковки уйдут обе рыбы."%[app.g.items[inputs[0]].name,app.g.items[inputs[1]].name,app.g.price("x7_7")]
		if _clock<_menu_updated:tip=_last_status
		panel.detail(Fish.GEAR[tier]+"   ·   "+("Максимум" if tier==2 else "Улучшение снижает натяжение"),tip)
		panel.show_button("go","Упаковать",enough)
		var cost:int=Ledger.UPGRADE[tier] if tier<2 else 0
		panel.show_button("second","Улучшить  ·  %d р."%cost if tier<2 else "",tier<2 and app.s.cash>=cost and _clock>=_gear_stamp)
	elif site=="light":
		var lit:bool=ledger.state.lit
		panel.detail("Оптика работает" if lit else "Линзе нужно новое стекло","Теперь перед забросом виден вид рыбы. Лунный диск: риф, прямо, дальний заброс с бусиной." if lit else "После ремонта оптики вы увидите название рыбы ещё до заброса. Маяк не влияет на обратный портал.")
		panel.show_button("go","Карта рифа" if lit else "Установить стекло  ·  %d р."%Ledger.LIGHT_COST,lit or app.s.cash>=Ledger.LIGHT_COST)
	else:_rig_ui()

func _rig_ui() -> void:
	var lock:=site=="locker"
	var hoist:=site=="lift"
	var exhausted:=ledger.rest(site)
	if exhausted>0:
		panel.detail("Участок обследован","До нового запаса: %d с игрового времени. Другие места остаются доступны."%exhausted)
		panel.show_button("go","Уже получено",false)
		return
	if hoist and not ledger.known_hold():
		panel.detail("Где зацепить захват?","В трюме «Иволги» лежит навигационный сундук. Заберите старый секстант: под ним карта обломков.")
		panel.show_button("go","Нужна карта",false)
		return
	if ledger.operation=="":
		var intro:="Откройте крышку штурманского сундука и прочтите карту обломков." if lock else ("Зацепите груз на отливе. Сделайте три оборота, затем заберите находку." if hoist else "Разведите створки захватом и перенесите жемчужину в рюкзак.")
		var can:=ledger.can_begin(site)
		panel.detail("Сундук штурмана" if lock else ("Груз под водой" if hoist else "Жемчужный моллюск"),intro)
		panel.show_button("go",("Открыть" if lock else ("Зацепить и тянуть" if hoist else "Развести створки")) if can else ledger.ebb_text(),can)
	else:
		var done:=ledger.lift_ready(site)
		var value:=ledger.move_rig(0.)
		var phase:="Поднято   ·   %d / 3"%ledger.stroke if hoist else ("Крышка" if lock else "Створки")
		panel.detail("Готово к выдаче" if done else phase,"Теперь заберите находку." if done else ("После каждого оборота дождитесь щелчка и продолжайте." if hoist else "Ещё немного…"))
		panel.show_button("go","Забрать" if done else ("Повернуть лебёдку" if hoist else "Открывается"),done or ledger.stroke_u>=1.)
		panel.set_meter("bar",value)
