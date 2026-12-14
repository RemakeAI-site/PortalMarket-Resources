extends "res://scripts/alc_ui_art.gd"
## Lumoria • live instrument overlay. The world owns the simulation clock and
## the station camera. No item, unlocked recipe or score is written here.
const E := preload("res://scripts/alc_engine.gd")
const C := preload("res://scripts/alc_catalog.gd")
const P := preload("res://scripts/alc_products.gd")
const Device := preload("res://scripts/premium_device.gd")
const STEPS := ["prep","dose","stir","heat","refine","stabilize","pack"]
const NAMES := {"select":"Книга рецептов","prep":"Подготовка","dose":"Весы","stir":"Вихрь","heat":"Нагрев","refine":"Очистка","stabilize":"Стабилизатор","pack":"Розлив","ready":"Печать наложена","failed":"Смесь распалась"}
const FORWARD := {"prep":"К весам","dose":"Перелить в котёл","stir":"К горелке","heat":"К очистке","refine":"К стабилизатору","stabilize":"К розливу","pack":"Запечатать","ready":"В рюкзак","failed":"Очистить чашу"}
const ACTIONS := {"grind":"Растереть","press":"Отжать","steep":"Настоять"}
const FILTERS := {"none":"Без очистки","filter":"Фильтр","distill":"Перегонка"}
const BOTTLES := {"flask":"Колба","vial":"Флакон","ampoule":"Ампула"}
const REACTIONS := {"calm":"Спокойно","unstable":"Неустойчиво","surge":"Всплеск","glow":"Свечение","sealed":"Запечатано","burnt":"Перегрев","failed":"Распад"}
const ROMAN := ["I","II","III","IV","V","VI","VII"]
const NONE := -404
var app
var s: Dictionary
var station := ""
var tab := "book"
var sub := "known"
var recipe := 0
var ingredient := ""
var index_sku := ""
var history_idx := 0
var page := 0
var max_page := 0
var _closed := false
var _phase := ""
var _message := ""
var _message_bad := false
var _message_seconds := 0.0
var _redraw := 0.0
var _finger := NONE
var _drag_at := Vector2.ZERO
var _drag_start := Vector2.ZERO
var _drag_dist := 0.0
var _angle := 0.0
var _turn_sum := 0.0
var _gesture_clock := 0
var _last_speed := 0.0
var _stroke := 0.0
var _last_hold := ""
var _sliders: Dictionary = {}
var _left: Rect2
var _panel: Rect2
var _body: Rect2
var _footer: Rect2
var _drop: Rect2
var _message_box: Rect2
var _unit := 1.0
var _touch := false
var _inactive := false

static func open(main, mode:String) -> void:
	if not is_instance_valid(main) or main.switching or not main.playing: return
	if not main.s or int(main.s.world)!=1: return
	var ui = main.ui
	if not ui.page.is_empty(): return
	var layer = new()
	layer.name = "AlchemyUI"
	layer.app = main
	layer.s = E.ensure(main.s)
	E.suspend(layer.s)
	layer.station = mode
	layer.recipe = int(layer.s.recipe) if layer.s.known.has(layer.s.recipe) else 0
	layer._phase = str(layer.s.phase)
	layer.tab = "book" if layer._phase=="select" else "work"
	layer._touch = bool(main.g.settings.touch)
	layer.quiet = bool(main._held_quiet)
	ui.previous.clear()
	ui.page = "alchemy"
	ui.arg = mode
	ui.s = main.s
	ui.menu_balance = null
	ui.menu_clock = null
	ui.live_price_refs.clear()
	ui.reset_touch()
	ui.hud.hide()
	ui.toast_box.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for child in ui.overlay.get_children():
		ui.overlay.remove_child(child)
		child.queue_free()
	ui.overlay.show()
	ui.overlay.add_child(layer)
	layer.set_meta("alc_live",layer.tab=="work")
	layer._pick_first()
	layer._layout()
	layer.get_viewport().size_changed.connect(layer._layout)
	ui.overlay.visibility_changed.connect(layer._visibility)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.focus_mode = Control.FOCUS_ALL
	layer.grab_focus()
	layer.queue_redraw()

func _layout() -> void:
	if _closed or not is_inside_tree(): return
	var view := get_viewport().get_visible_rect().size
	if view.x<1 or view.y<1: return
	var safe := Device.safe_rect(view)
	var display_w := float(get_window().size.x)
	if OS.has_feature("web"): display_w=float(JavaScriptBridge.eval("Number(innerWidth || 1)"))
	var physical := maxf(1.0,view.x/display_w) if display_w>48 else 1.0
	var usable := safe.size / physical
	narrow = usable.x < 600 and usable.y >= usable.x
	var desired := Vector2(356,648) if narrow else Vector2(734,374)
	_unit = physical * minf(1.0,minf(usable.x/desired.x,usable.y/desired.y))
	if not narrow and safe.size.y/_unit>830: _unit*=minf(1.45,safe.size.y/_unit/790.0)
	scale = Vector2.ONE*_unit
	position = safe.position.round()
	size = safe.size / _unit
	compact = narrow or size.y<536 or size.x<925
	var m := 8 if compact else 20
	var w := floorf(clampf(size.x*0.531,390.0,592.0)) if compact else floorf(clampf(size.x*0.475,455.0,606.0))
	var h := minf(size.y-2*m,724)
	if narrow:
		h = clampf((size.y-2*m)*0.593,368.0,510.0)
		_panel = Rect2(m,size.y-h-m,size.x-2*m,h)
		_left = Rect2(m,m,size.x-2*m,_panel.position.y-m-6)
	else:
		_panel = Rect2(size.x-m-w,roundf((size.y-h)*0.5),w,h)
		_left = Rect2(m,_panel.position.y,_panel.position.x-2*m,h)
	row_h = 42 if compact else 50
	gap = 5 if compact else 9
	ft = 14 if compact else 17
	if _panel.size.x<365: ft=13
	_release_gesture(false)
	queue_redraw()

func _visibility() -> void:
	if not _closed and is_instance_valid(app) and not app.ui.overlay.visible: _close(false)

func _close(restore:=true) -> void:
	if _closed: return
	_closed=true
	set_meta("alc_live",false)
	_release_gesture(false)
	E.suspend(s)
	release_focus()
	hide()
	if is_instance_valid(app) and app.playing:
		if app.s and is_same(app.s.get("alchemy28"),s): app.save_game()
		if restore and app.ui.page=="alchemy": app.ui.close()
	queue_free()

func _exit_tree() -> void:
	if not s.is_empty(): E.suspend(s)

func _notification(what:int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_inactive=true
		set_meta("alc_live",false)
		if not s.is_empty():
			_release_gesture(false)
			E.suspend(s)
	elif what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_inactive=false
		set_meta("alc_live",tab=="work" and not _closed)

func _process(dt:float) -> void:
	if _closed: return
	if not is_instance_valid(app) or app.ui.page!="alchemy" or not app.playing or app.switching:
		_close(false)
		return
	if _phase!=s.phase: _phase_changed()
	_redraw-=dt
	if _message_seconds>0:
		_message_seconds-=dt
		if _message_seconds<=0: queue_redraw()
	if _inactive: return
	if not quiet:
		anim+=minf(dt,0.12)
		_angle+=minf(dt,0.12)*float(s.turn)*float(s.intensity)*5.0
	if _redraw<=0 and s.phase in ["stir","heat","refine","stabilize","pack"]:
		_redraw = (0.05 if s.phase=="stir" and not quiet else 0.085)
		queue_redraw()

func _phase_changed() -> void:
	_phase=str(s.phase)
	_release_gesture(false)
	tab="book" if _phase=="select" else "work"
	set_meta("alc_live",tab=="work" and not _inactive)
	sub="known"
	page=0
	key_focus=""
	hover=""
	_message_seconds=0
	_pick_first()
	queue_redraw()

func _note(t:String, bad:=false) -> void:
	if t.is_empty(): return
	_message=t
	_message_bad=bad
	_message_seconds=4.2 if bad else 3.1
	queue_redraw()

func _command(action:String,arg=null) -> bool:
	if _closed: return false
	var prior:=str(s.phase)
	var out:Dictionary=E.apply(s,action,arg,app.g)
	if prior!=s.phase:
		_phase_changed()
		if s.phase in ["stir","ready","select","failed"]: app.save_game()
	elif action=="upgrade" and out.ok: app.save_game()
	if not out.ok or not str(out.get("message","")).is_empty(): _note(str(out.get("message","")),not out.ok)
	elif action not in ["power","field","flow","cooling","heat","intensity","turn","hold","pour"]: _message_seconds=0.0
	if out.ok and action=="collect":
		recipe=int(out.get("id",0))
		_note(("%s  ·  +%d опыта" % ["Новая формула!" if out.get("discovery",false) else "В рюкзаке",int(out.get("xp",0))]))
	queue_redraw()
	return bool(out.ok)

func _guide() -> Dictionary:
	return C.RECIPES[s.recipe] if int(s.recipe)>=0 and int(s.recipe)<C.RECIPES.size() else {}

func _bag(k:String) -> int:
	return int(app.s.bag.get(k,0))

func _stock() -> Array:
	var result := []
	if not _guide().is_empty():
		for pair in _guide().inputs: result.append(pair[0])
	else:
		for k in C.INGREDIENTS:
			if (_bag(k)>0 or s.inputs.has(k)) and int(C.INGREDIENTS[k].tier)<=int(s.tier): result.append(k)
	return result

func _pick_first() -> void:
	var all:=_stock()
	ingredient = str(all[0]) if not all.is_empty() else ""
	for k in all:
		if s.prepared.get(k,0)<s.inputs.get(k,0): ingredient=str(k); return

func _need(k:String) -> int:
	if _guide().is_empty(): return 2
	for pair in _guide().inputs:
		if pair[0]==k: return int(pair[1])
	return 0

func _auto() -> bool:
	return s.recipe>=0 and ((s.tier>=4 and s.phase in ["stir","heat","refine","stabilize"]) or (s.tier>=5 and s.phase in ["prep","dose"]))

func _unit_count(d:Dictionary) -> int:
	var n:=0
	for k in d: n+=int(d[k])
	return n

func _select_page(which:String) -> void:
	_release_gesture(false)
	tab=which
	set_meta("alc_live",tab=="work" and not _inactive)
	page=0
	_message_seconds=0
	key_focus=""
	if which=="book": sub="known"
	if which=="history": history_idx=0
	if which=="herbs":
		var keys:=_herb_keys()
		index_sku=str(keys[0]) if keys.size()>0 else ""
	queue_redraw()

func _move_page(delta:int) -> void:
	page=clampi(page+delta,0,max_page)
	key_focus=""
	queue_redraw()

func _activate(id:String) -> void:
	if id.is_empty() or _closed: return
	var arg:=id.get_slice(":",1)
	var cmd:=id.get_slice(":",0)
	if cmd not in ["swirl","slider","dec","inc"] and is_instance_valid(app.sound):
		app.sound.play("ui")
	match cmd:
		"close": _close()
		"tab": _select_page(arg)
		"book":
			sub=arg
			page=0
		"page": _move_page(int(arg))
		"read": recipe=int(arg)
		"inspect": _select_page("details")
		"history": history_idx=int(arg); _select_page("record")
		"herb": index_sku=arg
		"start": _command("select",recipe)
		"experiment": _command("select",-1)
		"tutorial": _command("tutorial",not s.tutorial)
		"upgrade": _command("upgrade")
		"tryagain": _command("reset")
		"discard":
			if s.committed: _select_page("discard")
			else: _command("reset")
		"cancelled": _command("reset")
		"item": ingredient=arg
		"add","remove":
			if _command(cmd,arg): ingredient=arg
		"prep":
			if not ingredient.is_empty(): _command("prep",[ingredient,arg])
		"dose","refine","vessel": _command(cmd,arg)
		"turn","fraction": _command(cmd,int(arg))
		"undo","back","cool","assist","next","seal","collect": _command(cmd)
		"dec","inc": _nudge(arg,1 if cmd=="inc" else -1)
	if not _closed: queue_redraw()

func _read_val(name_:String) -> int:
	return roundi(float(s[name_])*(100.0 if name_=="intensity" else 1.0))

func _write_val(name_:String, value:int) -> void:
	var val:=clampi(value,0,100)
	if _read_val(name_)==val: return
	if name_=="intensity": _command(name_,val/100.0)
	else: _command(name_,val)

func _nudge(name_:String, delta:int) -> void:
	_write_val(name_,_read_val(name_)+delta*(10 if name_=="intensity" else 5))

func _slide(name_:String, at:Vector2) -> void:
	if not _sliders.has(name_): return
	var r:Rect2=_sliders[name_]
	var scale_by:=10 if name_=="intensity" else 5
	var ratio:=clampf((at.x-r.position.x)/maxf(1,r.size.x),0.0,1.0)
	_write_val(name_,roundi(ratio*100/scale_by)*scale_by)

func _hit(at:Vector2) -> String:
	for id in zones:
		if zones[id].has_point(at): return id
	return ""

func _press(at:Vector2, finger:int) -> void:
	if _finger!=NONE: return
	_finger=finger
	_drag_at=at
	_drag_start=at
	_drag_dist=0
	_turn_sum=0
	_stroke=0
	_last_speed=0.0
	key_focus=""
	down=_hit(at)
	_gesture_clock=Time.get_ticks_msec()
	if down in ["hold","pour"]:
		if _command(down,true): _last_hold=down
	elif down.begins_with("slider:"): _slide(down.get_slice(":",1),at)
	queue_redraw()

func _move(at:Vector2, finger:int) -> void:
	if finger!=_finger or _finger==NONE:
		if finger==-1 and _finger==NONE:
			var id:=_hit(at)
			if id!=hover:
				hover=id
				mouse_default_cursor_shape=CURSOR_POINTING_HAND if not id.is_empty() else CURSOR_ARROW
				queue_redraw()
		return
	var before:=_drag_at
	_drag_at=at
	_drag_dist+=at.distance_to(before)
	if down.begins_with("slider:"): _slide(down.get_slice(":",1),at)
	elif down=="swirl" and zones.has("swirl"):
		var o:Vector2=zones.swirl.get_center()
		var a:=before-o
		var b:=at-o
		if a.length()>12.0 and b.length()>12.0:
			var step:=a.angle_to(b)
			if absf(step)>1.65: return
			_turn_sum+=step
			if absf(_turn_sum)>=0.18:
				var now:=Time.get_ticks_msec()
				var speed:=absf(_turn_sum)/maxf(0.016,(now-_gesture_clock)*0.001)
				_gesture_clock=now
				_last_speed=lerpf(_last_speed,speed,0.34) if _last_speed>0.0 else speed
				var direction:=1 if _turn_sum>0 else -1
				if s.turn!=direction: _command("turn",direction)
				_write_val("intensity",clampi(roundi(_last_speed*0.9),1,10)*10)
				_turn_sum=0.0
	elif down.begins_with("prep:") and zones.has(down) and zones[down].grow(14).has_point(at):
		_stroke+=at.distance_to(before)
		if _stroke>=52:
			_stroke=0
			_activate(down)
			down=""
	elif not _last_hold.is_empty() and zones.has(_last_hold) and not zones[_last_hold].grow(26).has_point(at):
		_release_gesture(false)
	queue_redraw()

func _release_gesture(activate:bool) -> void:
	var id:=down
	var held:=_last_hold
	_last_hold=""
	down=""
	_finger=NONE
	if not held.is_empty() and not _closed: _command(held,false)
	if activate and held.is_empty():
		var tap:=_drag_at.distance_to(_drag_start)<16 and _drag_dist<36
		if id.begins_with("dose:") and not tap:
			if _drop.has_point(_drag_at): _activate(id)
			else: _note("Перетащи порцию на чашу весов или нажми на неё.")
		elif id.begins_with("slider:") or id=="swirl": pass
		elif not tap and max_page>0 and absf(_drag_at.y-_drag_start.y)>38:
			_move_page(1 if _drag_at.y<_drag_start.y else -1)
		elif not id.is_empty() and _hit(_drag_at)==id: _activate(id)
	if not _closed: queue_redraw()

func _keyboard(e:InputEventKey) -> void:
	if e.keycode==KEY_ESCAPE and e.pressed and not e.echo: _close(); return
	if not e.pressed:
		if _finger==-2 and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _release_gesture(false)
		return
	if _finger!=NONE: return
	var keys:=zones.keys()
	if keys.is_empty(): return
	if e.keycode in [KEY_LEFT,KEY_RIGHT] and key_focus.begins_with("slider:"):
		_nudge(key_focus.get_slice(":",1),1 if e.keycode==KEY_RIGHT else -1)
		return
	if e.echo: return
	match e.keycode:
		KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
			var direction:=-1 if e.shift_pressed or e.keycode in [KEY_UP,KEY_LEFT] else 1
			var index:=keys.find(key_focus)
			key_focus=str(keys[posmod(index+direction,keys.size())] if index>=0 else keys[0 if direction>0 else -1])
			accessibility_description=captions.get(key_focus,"")
			queue_redraw()
		KEY_PAGEUP: _move_page(-1)
		KEY_PAGEDOWN: _move_page(1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			var id:=key_focus
			if not zones.has(id):
				id="hold" if zones.has("hold") else "pour" if zones.has("pour") else ""
			if id in ["hold","pour"]:
				_finger=-2
				down=id
				if _command(id,true): _last_hold=id
			elif not id.is_empty() and zones.has(id): _activate(id)

func _input(e:InputEvent) -> void:
	if _closed or not is_visible_in_tree() or app.ui.page!="alchemy": return
	# Consume both original and OS-emulated events. Only the original stream
	# may change a batch: tapping a touch screen cannot also click the next page.
	if e is InputEventKey:
		if e.alt_pressed or e.ctrl_pressed or e.meta_pressed: return
		get_viewport().set_input_as_handled()
		_keyboard(e)
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag): return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION: return
	var pos:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventMouseMotion: _move(pos,-1)
	elif e is InputEventScreenDrag: _move(pos,e.index)
	elif e is InputEventScreenTouch:
		if e.pressed: _press(pos,e.index)
		elif _finger==e.index:
			_drag_at=pos
			_release_gesture(not e.canceled)
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed: _press(pos,-1)
		elif _finger==-1:
			_drag_at=pos
			_release_gesture(true)
	elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var dir:=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1
		var hit:=_hit(pos)
		if hit.begins_with("slider:"): _nudge(hit.get_slice(":",1),dir)
		elif _panel.has_point(pos): _move_page(-dir)

# ---- Composition. The upper-left field is the world camera, not an image. ----
func _draw() -> void:
	if _closed or s.is_empty() or not _panel.has_area(): return
	zones.clear()
	styles.clear()
	captions.clear()
	_sliders.clear()
	max_page=0
	_drop=Rect2()
	if tab=="book" and s.known.has(recipe)!=(sub=="known"):
		for i in C.RECIPES.size():
			if s.known.has(i)==(sub=="known"): recipe=i; break
	_frame(_panel)
	_left_field()
	var inside:=_panel.grow(-10 if compact else -17)
	var nav:=Rect2(inside.position,Vector2(inside.size.x,row_h))
	var args: Array = ["book","history","lab"] if s.phase=="select" else ["work","book","history"]
	var names: Array = ["Книга","История","Развитие"] if s.phase=="select" else ["Процесс","Книга","История"]
	var fill:float=(nav.size.x-row_h-3*gap)/3
	for i in 3:
		var chosen:bool=tab==args[i] or (tab=="record" and args[i]=="history") or (tab in ["details","herbs"] and args[i]=="book")
		_btn("tab:"+args[i],Rect2(nav.position.x+i*(fill+gap),nav.position.y,fill,row_h),names[i],"on" if chosen else "ghost")
	_btn("close",Rect2(nav.end.x-row_h,nav.position.y,row_h,row_h),"×","quiet")
	captions["close"]="Закрыть лабораторию"
	var title:=Rect2(inside.position.x,nav.end.y+gap,inside.size.x,34 if compact else 57)
	var text:=str({"book":"Формулы","history":"История опытов","record":"Запись опыта","lab":"Оснащение","details":"Запись в книге","herbs":"Справочник","discard":"Прервать опыт?"}.get(tab,NAMES[s.phase]))
	var info:=""
	match tab:
		"book": info="%d / %d" % [s.known.size(),C.RECIPES.size()]
		"history": info="%d записей" % s.history.size() if s.history.size()>0 else ""
		"herbs": info="%d / %d" % [_herb_keys().size(),C.INGREDIENTS.size()]
		"record": info="№ %02d" % int(s.history[history_idx].get("number",int(s.attempts)-history_idx))
		"lab": info="Уровень "+ROMAN[int(s.tier)-1]
		"work":
			var ix:=STEPS.find(s.phase)
			if ix>=0: info="%02d / 07" % (ix+1)
	var info_w:=96 if compact else 128
	_txt(Rect2(title.position,Vector2(title.size.x-info_w,title.size.y-3)),text,21 if compact else 28,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true,16)
	_txt(Rect2(title.end.x-info_w,title.position.y,info_w,title.size.y-3),info,ft,HONEY,END,true)
	if tab=="work" and s.phase in STEPS:
		var span:float=(title.size.x-6*4)/7
		for i in 7:
			var current:=STEPS.find(s.phase)
			var percent:=1.0 if i<current else float(s.progress) if i==current else 0.0
			var y:=title.end.y-3
			var segment:=Rect2(title.position.x+i*(span+4),y,span,4)
			_box(segment,TEAL if current==i else Color("20433a"),TRANSPARENT,2)
			if percent>0: _box(Rect2(segment.position,Vector2(span*percent,4)),JADE if current>=i else HONEY,TRANSPARENT,2)
	else: draw_line(Vector2(title.position.x,title.end.y),title.end,Color("d6bb7966"),1.0,true)
	_footer=Rect2(inside.position.x,inside.end.y-row_h,inside.size.x,row_h)
	_body=Rect2(inside.position.x,title.end.y+2*gap,inside.size.x,_footer.position.y-title.end.y-3*gap)
	match tab:
		"book": _book()
		"details": _details()
		"herbs": _herbarium()
		"history","record": _history()
		"lab": _upgrade()
		"work": _work()
		"discard": _discard()
	if down.begins_with("dose:") and _drag_dist>8 and C.INGREDIENTS.has(down.get_slice(":",1)):
		var data:Dictionary=C.INGREDIENTS[down.get_slice(":",1)]
		draw_circle(_drag_at,23,GLASS)
		draw_arc(_drag_at,23,0,TAU,32,HONEY,1.5,true)
		_sprig(_drag_at,16,Color(data.color),0)
	if _message_seconds>0:
		_box(_message_box,Color("392722fc") if _message_bad else Color("0d3a30fb"),CORAL if _message_bad else JADE,8,true)
		_para(_message_box.grow(-5),_message,ft,CORAL if _message_bad else PAPER,MID)

func _left_field() -> void:
	var w:=_left.size.x
	var x:=_left.position.x
	var y:=_left.position.y
	var top:=Rect2(x,y,w,53 if compact else 72)
	if narrow: top.size.y=43
	var head:=Rect2(x,y,minf(top.size.x,436.0),top.size.y)
	_frame(head,false)
	_vial(Vector2(x+head.size.y*0.49,head.get_center().y),head.size.y*0.76,_liquid_color(),0)
	var tx:=x+head.size.y*0.93
	var line:=Rect2(tx,y+2,head.end.x-tx-8,head.size.y*0.39)
	_txt(line,"Л Ю М О Р И Я    /    А Л Х И М И Я    "+ROMAN[int(s.tier)-1],11 if compact else 13,HONEY)
	var batch:="Лесная лаборатория"
	if s.phase!="select":
		batch=P.PRODUCTS[s.recipe].name if int(s.recipe)>=0 else "Свободный опыт"
		if s.phase=="ready" and s.match>=0: batch=P.PRODUCTS[s.match].name
	_txt(Rect2(tx,line.end.y,head.end.x-tx-9,head.end.y-line.end.y-3),batch,18 if compact else 23,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	var height:=147.0 if compact else 197.0
	if narrow: height=minf(height,_left.size.y*0.61)
	var card:=Rect2(x,_left.end.y-height,w,height)
	if not compact: card.size.x=minf(card.size.x,557)
	_message_box=Rect2(card.position.x,card.position.y-(54 if compact else 64)-gap,card.size.x,54 if compact else 64)
	if narrow and _message_box.position.y<head.end.y: _message_box.position.y=head.end.y+3
	_frame(card)
	if tab in ["book","details"]: _preview(card.grow(-9 if compact else -14))
	elif tab=="herbs": _herb_card(card.grow(-9 if compact else -14))
	elif tab in ["record","history"] and not s.history.is_empty():
		var entry:Dictionary=s.history[clampi(history_idx,0,s.history.size()-1)]
		_tasting(card.grow(-10),entry)
	elif s.phase=="select":
		var r:=card.grow(-12)
		_txt(Rect2(r.position,Vector2(r.size.x,25)),"Личный журнал",ft+2,HONEY,HORIZONTAL_ALIGNMENT_LEFT,true)
		var total:=maxi(1,int(s.attempts))
		_txt(Rect2(r.position.x,r.position.y+28,r.size.x,28),"%d удачных опытов  ·  %d открытий" % [s.brewed,s.discovered.size()],ft,JADE)
		_bar(Rect2(r.position.x,r.position.y+60,r.size.x,7),float(s.brewed)/total,JADE)
		_para(Rect2(r.position.x,r.position.y+73,r.size.x,r.size.y-73),"Рецепты и лучшие оценки сохраняются. Новые сочетания ищи в свободных опытах.",ft-1)
	else:
		_live(card.grow(-9 if compact else -14))
		if s.phase=="dose" and tab=="work":
			var available:=card.position.y-head.end.y-2*gap
			var side:=minf(available,130.0 if compact else 188.0)
			_drop=Rect2(x+(w-side)*0.5,head.end.y+(available-side)*0.5+gap,side,side)
			var active:=down.begins_with("dose:") and _drop.has_point(_drag_at)
			var center:=_drop.get_center()
			draw_circle(center,side*0.495,Color("0a362abf"),true,-1,true)
			draw_arc(center,side*0.495,0,TAU,64,JADE if active else Color("efcc8ca8"),2,true)
			_scale_pan(center,side*0.39,-0.05 if active else 0.03,active)
			_txt(Rect2(center.x-side*0.4,_drop.end.y-side*0.24,side*0.8,side*0.16),"%d г" % _weighed(),ft,HONEY,MID,true)

func _weighed() -> int:
	var n:=0
	for k in s.dosed: n+=E.unit_mass(k)*int(s.dosed[k])
	return n

func _liquid_color() -> Color:
	if tab in ["book","details"]:
		return Color(P.PRODUCTS[recipe].color) if s.known.has(recipe) else MIST
	return Color.from_string(str(s.color),JADE)

func _preview(r:Rect2) -> void:
	var known:bool=s.known.has(recipe)
	var spec:Dictionary=C.RECIPES[recipe]
	var item:Dictionary=P.PRODUCTS[recipe]
	var title:String=item.name if known else "Неизвестная смесь"
	var ph:=24 if compact else 33
	var art:=minf(58 if compact else 87,r.size.x*0.21)
	var content:=Rect2(r.position.x+art,r.position.y,r.size.x-art,r.size.y)
	_vial(Vector2(r.position.x+art*0.43,r.position.y+art*0.5),art*0.96,Color(item.color) if known else MIST,int(item.form) if known else 1)
	_txt(Rect2(content.position,Vector2(content.size.x,ph)),title,ft+4,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true,14)
	if not known:
		_para(Rect2(content.position.x,content.position.y+ph+3,content.size.x,content.size.y-ph-4),str(spec.hint) if int(spec.tier)<=int(s.tier) else "Подсказка откроется на уровне "+ROMAN[int(spec.tier)-1]+".",ft,HONEY)
		return
	var count:int=spec.inputs.size()
	var rh:=minf(ft+7,(r.size.y-ph-26)/maxi(1,count))
	var yy:=content.position.y+ph+2
	for pair in spec.inputs:
		var k:String=pair[0]
		var qty:int=pair[1]
		var col:=JADE if _bag(k)>=qty else CORAL
		_txt(Rect2(content.position.x,yy,content.size.x-48,rh),C.INGREDIENTS[k].name,ft-1,PALE)
		_txt(Rect2(content.end.x-47,yy,47,rh),"%d / %d" % [_bag(k),qty],ft-1,col,END,true)
		yy+=rh
	if r.end.y-yy>55:
		_para(Rect2(content.position.x,yy+1,content.size.x,r.end.y-yy-24),str(item.description),ft-2,SILVER)
	var best:=int(s.best.get(recipe,0))
	var caption:="Цена  %d р.   ·   Рюкзак / нужно" % item.price
	if best>0: caption="Рекорд  %s   ·   %d р." % [P.GRADES[best-1],P.price(recipe,best)]
	_txt(Rect2(r.position.x,r.end.y-22,r.size.x,22),caption,ft-1,HONEY,MID)

func _live(r:Rect2) -> void:
	var rh:=24 if compact else 32
	var message:=str(s.hint)
	if s.phase=="prep" and not ingredient.is_empty():
		var entry:Dictionary=C.INGREDIENTS[ingredient]
		var qty:=int(s.inputs.get(ingredient,0))
		if not qty:
			message=("Нажми «+» у нужного компонента." if _bag(ingredient)>0 else "В рюкзаке нет: "+str(entry.name)+". Собери в Люмории.")
		elif int(s.prepared.get(ingredient,0))<qty:
			message=("%s: %s. Проведи по кнопке или нажми." % [entry.name,str(ACTIONS[entry.prep]).to_lower()]) if s.tutorial else str(entry.name)
	elif s.phase=="dose" and s.recipe>=0 and message.begins_with("Порция"):
		message+=". Нажми или перетащи на весы."
	elif s.phase=="dose" and s.recipe<0:
		message="Порции спишутся при переливе в котёл." if s.progress>=1 else "Перетащи порцию на весы или нажми на неё."
	elif s.phase=="ready":
		message="Забери в рюкзак. Затем флакон можно продать в магазине."
	if not s.tutorial and s.phase not in ["failed","ready"]: message=str(s.hint)
	var fields:=["%d г" % (s.mass if s.phase!="dose" else _weighed()),"%d мл" % int(s.volume),"%.1f°" % float(s.temperature)]
	if s.phase in ["pack","ready"] and s.capacity>0: fields[1]="%d / %d мл" % [floori(s.poured),s.capacity]
	var w:=r.size.x/3
	for col in 3:
		var xx:=r.position.x+col*w
		_txt(Rect2(xx,r.position.y,w,rh),fields[col],ft+2,HONEY if col!=2 or s.reaction!="burnt" else CORAL,MID,true)
		if col: draw_line(Vector2(xx,r.position.y+4),Vector2(xx,r.position.y+rh-4),BORDER,1)
	var yy:=r.position.y+rh+1
	for col in 3:
		var key:String=["concentration","purity","stability"][col]
		var name_:String=["Сила","Чистота","Стабильн."][col] if compact else ["Концентрация","Чистота","Стабильность"][col]
		var val:=roundi(float(s[key]))
		var xx:=r.position.x+w*col
		var tint:=JADE if col!=2 or val>=45 else CORAL
		_txt(Rect2(xx,yy,w,ft+4),"%s %d%%" % [name_,val],ft-2,PALE,MID)
		_bar(Rect2(xx+4,yy+ft+6,w-8,6),val*0.01,tint)
	yy+=ft+14
	var stat:String=REACTIONS.get(s.reaction,"Спокойно")
	var color:=CORAL if s.reaction in ["failed","unstable","surge","burnt"] else JADE
	_txt(Rect2(r.position.x,yy,r.size.x*0.5,ft+7),stat,ft-1,color,HORIZONTAL_ALIGNMENT_LEFT,true)
	_txt(Rect2(r.get_center().x,yy,r.size.x*0.5,ft+7),("Давление %d%%" % roundi(s.pressure)) if s.phase in ["heat","refine"] else "Этап %d%%" % roundi(100*s.progress),ft-1,PALE,END)
	yy+=ft+9
	_para(Rect2(r.position.x,yy,r.size.x,r.end.y-yy),message,ft-1)

func _tasting(r:Rect2, data:Dictionary) -> void:
	var ok:bool=data.get("ok",false)
	_txt(Rect2(r.position,Vector2(r.size.x,29)),str(data.name),ft+3,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	if ok:
		var idx:int=data.id
		var quality:int=data.quality
		_txt(Rect2(r.position.x,r.position.y+32,r.size.x,26),"%s   ·   %d / 100" % [P.GRADES[quality-1],data.score],ft,JADE)
		_bar(Rect2(r.position.x,r.position.y+61,r.size.x,7),float(data.score)*0.01,JADE)
		_para(Rect2(r.position.x,r.position.y+73,r.size.x,r.size.y-73),str(P.PRODUCTS[idx].description),ft)
	else:
		_para(Rect2(r.position.x,r.position.y+32,r.size.x,r.size.y-32),str(data.reason),ft,CORAL)

func _herb_keys() -> Array:
	var result:=[]
	for k in C.INGREDIENTS:
		if s.index.has(k) or _bag(k)>0: result.append(k)
	return result

func _herb_card(r:Rect2) -> void:
	if not C.INGREDIENTS.has(index_sku):
		_para(r,"Подними первую находку в лесу. Здесь появятся её свойства.",ft,PALE,MID)
		return
	var a:Dictionary=C.INGREDIENTS[index_sku]
	_txt(Rect2(r.position,Vector2(r.size.x,25)),a.name,ft+2,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	var lines:=[
		"%s  ·  Редкость %d / 5  ·  %s" % [a.magic,a.rarity,"Ночь" if a.night else "Весь день"],
		"Сила %d%%  ·  Чистота %d%%  ·  Стаб. %d%%" % [roundi(a.concentration*100),roundi(a.purity*100),roundi(a.stability*100)],
		"%s  ·  %d г  ·  Нагрев %d°" % [ACTIONS[a.prep],E.unit_mass(index_sku),a.heat],
		"Пара: "+str(a.compatibility)]
	for i in 4:
		var ht:float=(r.size.y-26)/4
		_txt(Rect2(r.position.x,r.position.y+26+i*ht,r.size.x,ht),lines[i],ft-1,HONEY if i==3 else PALE)

# ---- Recipe leaves, ingredient index and immutable history. ----
func _cell(r:Rect2,i:int,n:int) -> Rect2:
	var span:float=(r.size.x-gap*(n-1))/n
	return Rect2(r.position.x+i*(span+gap),r.position.y,span,r.size.y)

func _row_at(r:Rect2, y:float, h:float) -> Rect2:
	return Rect2(r.position.x,y,r.size.x,h)

func _list_window(r:Rect2, count:int, min_height:float, max_height:float) -> Array:
	var space:=r.size.y
	var n:=maxi(1,floori((space+gap)/(min_height+gap)))
	if n<count:
		space-=row_h+gap
		n=maxi(1,floori((space+gap)/(min_height+gap)))
		max_page=ceili(float(count)/n)-1
		page=clampi(page,0,max_page)
		var bar:=_row_at(r,r.end.y-row_h,row_h)
		var w:=maxf(57.0,r.size.x*0.22)
		_btn("page:-1",Rect2(bar.position,Vector2(w,row_h)),"‹","quiet",page>0)
		_btn("page:1",Rect2(bar.end.x-w,bar.position.y,w,row_h),"›","quiet",page<max_page)
		_txt(bar,"%d  /  %d" % [page+1,max_page+1],ft,PALE,MID,true)
	else: page=0
	var height:=minf(max_height,(space+gap)/maxi(1,mini(count,n))-gap)
	var out:=[]
	for i in range(page*n,mini((page+1)*n,count)):
		out.append([i,_row_at(r,r.position.y+(i-page*n)*(height+gap),height)])
	return out

func _card(id:String, r:Rect2, title:String, extra:String, selected:bool, enabled:=true, kind:="tap") -> void:
	var bg:=Color("1b4a3f") if selected else Color("123832")
	if hover==id: bg=bg.lightened(0.06)
	if down==id: bg=bg.darkened(0.14)
	_box(r,bg,JADE if selected else BORDER,8)
	_area(id,r,title+" · "+extra,kind,enabled)
	var inset:=minf(57,r.size.y*0.88)
	var lines:=Rect2(r.position.x+inset+4,r.position.y+2,r.size.x-inset-12,r.size.y-4)
	var height:=lines.size.y if extra.is_empty() else lines.size.y*0.53
	_txt(_row_at(lines,lines.position.y,height),title,ft+1,JADE if selected else PAPER,HORIZONTAL_ALIGNMENT_LEFT,true,11)
	if not extra.is_empty(): _txt(_row_at(lines,lines.position.y+height,lines.size.y-height),extra,ft-2,PALE)

func _mini_center(r:Rect2) -> Vector2:
	return Vector2(r.position.x+minf(57,r.size.y*0.88)*0.54,r.get_center().y)

func _book() -> void:
	var control:=_row_at(_body,_body.position.y,row_h)
	_btn("book:known",_cell(control,0,3),"Известные","on" if sub=="known" else "quiet",true,"tap",ft-1)
	_btn("book:unknown",_cell(control,1,3),"Загадки","on" if sub=="unknown" else "quiet",true,"tap",ft-1)
	_btn("tab:herbs",_cell(control,2,3),"Сырьё","quiet",true,"tap",ft-1)
	var list:=_row_at(_body,control.end.y+gap,_body.end.y-control.end.y-gap)
	var ids:=[]
	var known:=sub=="known"
	for i in C.RECIPES.size():
		if s.known.has(i)==known: ids.append(i)
	if ids.is_empty():
		_para(list,"Открыты все формулы Люмории.",ft,JADE,MID)
	else:
		if not ids.has(recipe): recipe=ids[0]
		var entries:=_list_window(list,ids.size(),row_h+1,60 if compact else 85)
		for item in entries:
			var id:int=ids[item[0]]
			var r:Rect2=item[1]
			var p:Dictionary=P.PRODUCTS[id]
			var spec:Dictionary=C.RECIPES[id]
			var name_:String=p.name if known else "Неизвестная смесь  %02d" % (id+1)
			var have:=0
			for pair in spec.inputs:
				if _bag(pair[0])>=int(pair[1]): have+=1
			var note:="Уровень %s   ·   %s" % [ROMAN[int(spec.tier)-1],("Состав собран" if have==spec.inputs.size() else "В рюкзаке %d из %d" % [have,spec.inputs.size()]) if known else ("Есть подсказка" if spec.tier<=s.tier else "Закрыто")]
			_card("read:"+str(id),r,name_,note,recipe==id)
			if known: _vial(_mini_center(r),minf(58,r.size.y*0.86),Color(p.color),p.form)
			else:
				var pos:=_mini_center(r)
				draw_arc(pos,minf(21,r.size.y*0.33),0,TAU,32,BRASS,1.3,true)
				_txt(Rect2(pos-Vector2(12,13),Vector2(24,26)),"?",ft+4,HONEY,MID,true)
		if not entries.is_empty() and known and max_page==0:
			var start_y:float=entries[-1][1].end.y+gap
			var hint:=_row_at(list,start_y,list.end.y-start_y)
			if hint.size.y>=60:
				_inscription(hint,"ПОМЕТКА АЛХИМИКА",str(C.RECIPES[recipe].hint))
	if s.phase=="select":
		if known:
			_btn("inspect",_cell(_footer,0,3),"Состав","quiet")
			_btn("experiment",_cell(_footer,1,3),"Свой опыт")
			_btn("start",_cell(_footer,2,3),"Выбрать","main")
		else:
			_btn("book:known",_cell(_footer,0,2),"К рецептам","quiet")
			_btn("experiment",_cell(_footer,1,2),"Свой опыт","main")
	else:
		if known:
			_btn("inspect",_cell(_footer,0,2),"Состав")
			_btn("tab:work",_cell(_footer,1,2),"К процессу","main")
		else: _btn("tab:work",_footer,"К процессу","main")

func _details() -> void:
	if not s.known.has(recipe): return
	var spec:Dictionary=C.RECIPES[recipe]
	var item:Dictionary=P.PRODUCTS[recipe]
	var r:=_body
	var h:=minf(37,r.size.y*0.14)
	_txt(_row_at(r,r.position.y,h),item.name,ft+3,HONEY,HORIZONTAL_ALIGNMENT_LEFT,true)
	var y:=r.position.y+h+gap
	var lines:=[]
	for pair in spec.inputs:
		var data:Dictionary=C.INGREDIENTS[pair[0]]
		lines.append("%d. %s × %d  ·  %s" % [lines.size()+1,data.name,pair[1],ACTIONS[data.prep]])
	lines.append("%s  ·  %d%%  ·  Нагрев %d° ± %d°" % ["По часовой" if spec.turn>0 else "Против часовой",roundi(spec.intensity*100),spec.heat,spec.band])
	lines.append("%s  ·  Частота %d  ·  Мощность %d" % [FILTERS[spec.refine],spec.field,spec.power])
	lines.append("%s  ·  Цена от %d до %d р." % [BOTTLES[spec.vessel],P.price(recipe,1),P.price(recipe,5)])
	var rh:=minf(36,(r.end.y-y)/lines.size())
	for i in lines.size():
		_txt(_row_at(r,y,rh),lines[i],ft-1,PAPER if i<spec.inputs.size() else PALE,HORIZONTAL_ALIGNMENT_LEFT,false,10)
		y+=rh
	if r.end.y-y>35: _para(_row_at(r,y,r.end.y-y),item.description,ft,JADE)
	_btn("tab:book",_cell(_footer,0,2),"Назад")
	if s.phase=="select": _btn("start",_cell(_footer,1,2),"Выбрать","main")
	else: _btn("tab:work",_cell(_footer,1,2),"К процессу","main")

func _herbarium() -> void:
	var keys:=_herb_keys()
	if keys.is_empty():
		_para(_body,"Здесь будут свойства найденных компонентов. Собери пыльцу и лунную ягоду на лесной тропе.",ft,PAPER,MID)
	for item in _list_window(_body,keys.size(),row_h+1,61 if compact else 80):
		var k:String=keys[item[0]]
		var a:Dictionary=C.INGREDIENTS[k]
		var r:Rect2=item[1]
		_card("herb:"+k,r,a.name,"%s   ·   В рюкзаке %d" % [a.magic,_bag(k)],index_sku==k)
		_sprig(_mini_center(r),minf(21,r.size.y*0.32),Color(a.color),int(a.rarity))
	_btn("tab:book",_footer,"К рецептам","main")

func _history() -> void:
	if s.history.is_empty():
		_vial(_body.get_center()-Vector2(0,42),66,MIST,1,0.07)
		_para(_row_at(_body,_body.get_center().y,_body.size.y*0.48),"Пока ни одного опыта. После розлива здесь останутся состав, настройки и оценка. Неудачи тоже попадут в журнал.",ft,PALE,MID)
	elif tab=="history":
		for item in _list_window(_body,s.history.size(),row_h+1,60 if compact else 78):
			var pos:int=item[0]
			var record:Dictionary=s.history[pos]
			var r:Rect2=item[1]
			var note:="№ %02d   ·   %s" % [int(record.get("number",int(s.attempts)-pos)),P.GRADES[int(record.quality)-1]+"   ·   +%d опыта" % record.xp if record.ok else "Распад"]
			_card("history:"+str(pos),r,str(record.name),note,history_idx==pos)
			if record.ok:
				var p:Dictionary=P.PRODUCTS[record.id]
				_vial(_mini_center(r),minf(55,r.size.y*0.87),Color(p.color),int(p.form))
			else: _star(_mini_center(r),14,CORAL)
	else:
		var item:Dictionary=s.history[clampi(history_idx,0,s.history.size()-1)]
		var lines:=[]
		for k in item.inputs:
			lines.append("%s × %d  ·  %s" % [C.INGREDIENTS[k].name,item.inputs[k],ACTIONS.get(item.prep.get(k,""),"—")])
		var sequence:=PackedStringArray()
		for k in item.order: sequence.append(str(item.inputs.keys().find(k)+1))
		lines.append("Порядок: "+" → ".join(sequence))
		if int(item.turn)!=0: lines.append("%s  ·  %d%%  ·  Нагрев %d°" % ["По часовой" if item.turn>0 else "Против часовой",roundi(item.intensity*100),item.heat])
		if item.refine!="":
			var note:String=FILTERS[item.refine]
			if item.refine=="distill": note+=" %d  ·  Охлаждение %d" % [item.fraction,item.cooling]
			elif item.refine=="filter": note+="  ·  Поток %d" % item.flow
			lines.append(note)
		if int(item.field)>0: lines.append("Частота %d  ·  Мощность %d  ·  %s" % [item.field,item.power,BOTTLES.get(item.vessel,"—")])
		var h:=minf(41,_body.size.y/maxi(1,lines.size()))
		for i in lines.size():
			_txt(_row_at(_body,_body.position.y+i*h,h),lines[i],ft-1,PAPER if i<item.inputs.size() else PALE)
	if tab=="record": _btn("tab:history",_footer,"К истории","main")
	else: _btn("tab:book" if s.phase=="select" else "tab:work",_footer,"К рецептам" if s.phase=="select" else "К процессу","main")

func _upgrade() -> void:
	var tier:=int(s.tier)
	var next_tier:=mini(4,tier)
	var wish:int=C.XP[next_tier]
	var fee:int=C.FEES[next_tier]
	var cost:=("Опыт  %d / %d    ·    Касса  %d р." % [s.xp,wish,app.s.cash]) if tier<5 else "Все приборы открыты"
	_txt(_row_at(_body,_body.position.y,ft+8),cost,ft,HONEY,HORIZONTAL_ALIGNMENT_LEFT,true)
	_bar(_row_at(_body,_body.position.y+ft+11,8),clampf(float(s.xp)/maxi(1,wish),0,1),JADE)
	var y:=_body.position.y+ft+24
	var h:=(_body.end.y-y)/5
	for i in 5:
		var col:=JADE if i<tier else HONEY if i==tier else SILVER
		_txt(Rect2(_body.position.x,y,34,h),ROMAN[i],ft,col,MID,true)
		_txt(Rect2(_body.position.x+42,y,_body.size.x-42,h),C.UNLOCKS[i],ft-1,col)
		y+=h
	_btn("tutorial",_cell(_footer,0,2),"Подсказки: "+("да" if s.tutorial else "нет"),"on" if s.tutorial else "normal")
	_btn("upgrade",_cell(_footer,1,2),"Улучшить · %d р." % fee if tier<5 else "Максимум","gold",tier<5)

# ---- Seven instruments. Touch alternatives call the very same engine actions. ----
func _work() -> void:
	match s.phase:
		"prep": _prep()
		"dose": _dose()
		"stir": _stir()
		"heat": _heat()
		"refine": _refine()
		"stabilize": _stabilize()
		"pack": _pack()
		"ready","failed": _result()
	if s.phase in ["ready","failed"]: return
	var bar:=_footer
	var first:=minf(bar.size.x*0.25,110)
	if s.phase=="dose": _btn("back",Rect2(bar.position,Vector2(first,row_h)),"Назад","quiet")
	else: _btn("discard",Rect2(bar.position,Vector2(first,row_h)),"Сброс","quiet")
	var xx:=bar.position.x+first+gap
	if _auto():
		var w:=minf(bar.size.x*0.28,135)
		_btn("assist",Rect2(xx,bar.position.y,w,row_h),"Помощь","normal")
		xx+=w+gap
	var ready:bool=s.progress>=1.0
	if s.phase=="prep":
		ready=s.inputs.size()>=2 and s.inputs==s.prepared
		if not _guide().is_empty():
			for pair in _guide().inputs:
				if s.inputs.get(pair[0],0)!=pair[1]: ready=false
	var main:=Rect2(xx,bar.position.y,bar.end.x-xx,row_h)
	var caption:String=FORWARD[s.phase]
	if not ready and s.phase in ["stir","heat","refine","stabilize","pack"]: caption+="  ·  %d%%" % floori(100.0*s.progress)
	_btn("seal" if s.phase=="pack" else "next",main,caption,"main",ready)

func _prep() -> void:
	var all:=_stock()
	if all.is_empty():
		_para(_body,"В рюкзаке нет подходящих находок. Закрой журнал и собери сырьё в лесу. Для опыта нужны 2–3 разных компонента.",ft,PALE,MID)
		return
	var buttons:=_row_at(_body,_body.end.y-row_h,row_h)
	var list:=_row_at(_body,_body.position.y,buttons.position.y-_body.position.y-gap)
	var entries:=_list_window(list,all.size(),row_h,60 if compact else 78)
	for item in entries:
		var k:String=all[item[0]]
		var a:Dictionary=C.INGREDIENTS[k]
		var r:Rect2=item[1]
		var q:=int(s.inputs.get(k,0))
		var done:=int(s.prepared.get(k,0))
		var count:=(" %d / %d" % [q,_need(k)]) if s.recipe>=0 else " × %d" % q
		var amount:=51 if compact else 65
		var ww:=row_h
		var c:=Rect2(r.position,Vector2(r.size.x-ww*2-amount-gap*2,r.size.y))
		var detail:="Рюкзак %d  ·  %d г" % [_bag(k),E.unit_mass(k)]
		if q>0: detail=("Готово %d / %d" % [done,q]) + ("  ·  "+str(ACTIONS.get(s.prep.get(k,""),"")) if done>0 else "")
		_card("item:"+k,c,a.name,detail,ingredient==k)
		_sprig(_mini_center(c),minf(20,c.size.y*0.29),Color(a.color),int(a.rarity))
		var minus:=Rect2(c.end.x+gap,r.get_center().y-ww*0.5,ww,ww)
		_btn("remove:"+k,minus,"−","normal",q>0,"tap",ft+7)
		_txt(Rect2(minus.end.x,r.position.y,amount,r.size.y),count,ft-1,JADE if done>=q and q else PAPER,MID,true)
		var may_add:bool=q<_need(k) and q<_bag(k) and (q>0 or s.inputs.size()<3)
		_btn("add:"+k,Rect2(r.end.x-ww,r.get_center().y-ww*0.5,ww,ww),"+","on" if may_add else "quiet",may_add,"tap",ft+7)
	if not entries.is_empty() and max_page==0 and not ingredient.is_empty():
		var bottom_y:float=entries[-1][1].end.y+gap
		var field:=_row_at(list,bottom_y,list.end.y-bottom_y)
		var herb:Dictionary=C.INGREDIENTS[ingredient]
		if field.size.y>=60:
			var tip:="Сила %d%%  ·  Чистота %d%%  ·  Устойчивость %d%%" % [roundi(100*herb.concentration),roundi(100*herb.purity),roundi(100*herb.stability)]
			_inscription(field,herb.name.to_upper()+"    /    "+herb.magic.to_upper(),tip)
	var pending:bool=s.inputs.get(ingredient,0)>0
	for i in ACTIONS.size():
		var method:String=ACTIONS.keys()[i]
		var wanted:bool=not ingredient.is_empty() and C.INGREDIENTS[ingredient].prep==method
		var possible:bool=pending and (s.prepared.get(ingredient,0)<s.inputs.get(ingredient,0) or (wanted and s.prep.get(ingredient,"")!=method))
		_btn("prep:"+method,_cell(buttons,i,3),ACTIONS[method],"gold" if wanted and s.tutorial else "normal",possible,"stroke")

func _dose() -> void:
	var keys:=_stock()
	var active:=[]
	for k in keys:
		if int(s.inputs.get(k,0))>0: active.append(k)
	var undo:=_row_at(_body,_body.end.y-row_h,row_h)
	var available:=undo.position.y-_body.position.y-gap
	var hh:=minf(68 if compact else 85,(available+gap)/maxi(1,active.size())-gap)
	for i in active.size():
		var k:String=active[i]
		var a:Dictionary=C.INGREDIENTS[k]
		var r:=_row_at(_body,_body.position.y+i*(hh+gap),hh)
		var count:int=s.dosed.get(k,0)
		var need:int=s.inputs[k]
		var complete:=count>=need
		var label:="%s   ·   %d / %d   ·   %d г" % ["В чаше" if complete else "Добавить",count,need,E.unit_mass(k)]
		_card("dose:"+k,r,"%d.  %s" % [i+1,a.name],label,s.recipe>=0 and not complete and (i==0 or s.dosed.get(active[i-1],0)>=s.inputs[active[i-1]]),not complete,"dose")
		_sprig(_mini_center(r),minf(22,r.size.y*0.29),Color(a.color),a.rarity)
		_txt(Rect2(r.end.x-42,r.position.y,34,r.size.y),"✓" if complete else "+",ft+5,JADE,MID,true)
	var ww:=minf(148,undo.size.x*0.40)
	_btn("undo",Rect2(undo.end.x-ww,undo.position.y,ww,undo.size.y),"Убрать дозу","quiet",not s.order.is_empty())
	var order:=PackedStringArray()
	for k in s.order: order.append(str(active.find(k)+1))
	_txt(Rect2(undo.position,Vector2(undo.size.x-ww-gap,undo.size.y))," → ".join(order) if order.size() else ("По порядку сверху" if s.recipe>=0 else "Порядок важен"),ft,HONEY,MID,true)

func _slider(r:Rect2,k:String,caption:String,target:=-1,low:=-1,high:=-1,suffix:="%") -> void:
	var current:=_read_val(k)
	var enabled:bool=s.progress<1.0
	var h:=minf(row_h,r.size.y*0.68)
	var title:=_row_at(r,r.position.y,r.size.y-h)
	var code:="%d%s" % [current,suffix]
	var goal:="цель %d%s" % [target,suffix] if target>=0 else ("%d–%d%s" % [low,high,suffix] if low>=0 else "")
	_txt(Rect2(title.position,Vector2(title.size.x*0.68,title.size.y)),caption+"   "+code,ft,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	_txt(Rect2(title.position.x+title.size.x*0.67,title.position.y,title.size.x*0.33,title.size.y),goal,ft-1,HONEY,END)
	var yy:=r.end.y-h
	var ww:=row_h
	_btn("dec:"+k,Rect2(r.position.x,yy,ww,h),"−","normal",enabled and current>0,"tap",ft+5)
	_btn("inc:"+k,Rect2(r.end.x-ww,yy,ww,h),"+","normal",enabled and current<100,"tap",ft+5)
	var touch:=Rect2(r.position.x+ww+gap,yy,r.size.x-2*(ww+gap),h)
	var lane:=Rect2(touch.position.x+10,touch.get_center().y-4,touch.size.x-20,8)
	_sliders[k]=lane
	_area("slider:"+k,touch,caption+" "+code,"slider",enabled)
	_bar(lane,current*0.01,TEAL,low*0.01,high*0.01)
	if target>=0:
		var mark:=Vector2(lane.position.x+lane.size.x*target*0.01,lane.get_center().y)
		draw_line(mark-Vector2(0,10),mark+Vector2(0,10),HONEY,2,true)
		_gem(mark-Vector2(0,12),2.8,HONEY)
	for i in range(0,11):
		var p:=Vector2(lane.position.x+lane.size.x*i*0.1,lane.end.y+4)
		draw_line(p,p+Vector2(0,4 if i%5==0 else 2),SILVER,1)
	var knob:=Vector2(lane.position.x+lane.size.x*current*0.01,lane.get_center().y)
	draw_circle(knob,10,Color("082623"),true,-1,true)
	draw_circle(knob,8.5,JADE if enabled else SILVER,true,-1,true)
	draw_circle(knob,4,INK,true,-1,true)

func _stir() -> void:
	var recipe_row:=_guide()
	var slider_h:=60 if compact else 82
	var bottom:=_row_at(_body,_body.end.y-slider_h,slider_h)
	var area:=_row_at(_body,_body.position.y,bottom.position.y-_body.position.y-gap)
	var d:=minf(area.size.x*0.45,area.size.y)
	var dial:=Rect2(area.position.x,area.get_center().y-d/2,d,d)
	var c:=dial.get_center()
	_vortex(c,d*0.448,_liquid_color(),_angle,s.turn,s.progress)
	_area("swirl",dial,"Вращай по кругу","rotate",s.progress<1)
	var side:=Rect2(dial.end.x+gap,area.position.y,area.end.x-dial.end.x-gap,area.size.y)
	var head_h:=minf(side.size.y-2*row_h-gap,60.0)
	var label:="Веди по кругу или выбери направление"
	if not recipe_row.is_empty(): label="По часовой стрелке" if recipe_row.turn>0 else "Против часовой стрелки"
	_para(_row_at(side,side.position.y,head_h),label,ft-1,HONEY,MID)
	var available:=side.size.y-head_h-gap
	var h:=minf(65,available*0.5)
	var y:=side.position.y+head_h+(available-2*h)*0.45
	_btn("turn:1",_row_at(side,y,h),"По часовой","on" if s.turn==1 else "normal",s.progress<1)
	_btn("turn:-1",_row_at(side,y+h+gap,h),"Против часовой","on" if s.turn==-1 else "normal",s.progress<1)
	var goal:=roundi(100*float(recipe_row.intensity)) if not recipe_row.is_empty() else -1
	_slider(bottom,"intensity","Скорость",goal,goal-10 if goal>=0 else -1,goal+10 if goal>=0 else -1)

func _heat() -> void:
	var spec:=_guide()
	var aim:=int(spec.get("heat",-1))
	var band:=int(spec.get("band",0))
	var bottom:=_row_at(_body,_body.end.y-row_h,row_h)
	var bar_h:=62 if compact else 83
	var slider:=_row_at(_body,bottom.position.y-gap-bar_h,bar_h)
	var gauge:=_row_at(_body,_body.position.y,slider.position.y-_body.position.y-gap)
	_box(gauge,INSET,BORDER,8)
	var inside:=gauge.grow(-8)
	var status:=float(s.temperature)
	if inside.size.y>=145:
		_thermometer(inside,aim,band,status)
		inside=Rect2(inside.get_center().x+gap,inside.get_center().y-57,inside.size.x*0.50-gap-6,114)
	var ht:=minf(42.0,inside.size.y*0.48)
	var line:=_row_at(inside,inside.position.y,ht)
	_txt(_cell(line,0,2),"%.1f°" % status,23 if compact else 32,HONEY,HORIZONTAL_ALIGNMENT_LEFT,true)
	_txt(_cell(line,1,2),"%d° – %d°" % [aim-band,aim+band] if aim>=0 else "Наблюдай за смесью",ft,JADE,END,true)
	var lane:=_row_at(inside,inside.position.y+ht+(inside.size.y-ht)*0.40,11)
	_bar(lane,status*0.01,CORAL if aim>=0 and status>aim+band else BRASS,(aim-band)*0.01,(aim+band)*0.01)
	for i in 21:
		var p:=Vector2(lane.position.x+i*lane.size.x/20,lane.position.y-2)
		draw_line(p,p-Vector2(0,6 if i%5==0 else 3),SILVER,1)
	if inside.end.y-lane.end.y>=20:
		var under:=_row_at(inside,lane.end.y+2,inside.end.y-lane.end.y-2)
		_txt(under,"0°",ft-3,SILVER)
		_txt(under,"100°",ft-3,SILVER,END)
	_slider(slider,"heat","Горелка",aim,aim-band,aim+band,"°")
	_btn("cool",bottom,"Охладить  −10°","normal",s.progress<1.0)

func _refine() -> void:
	var choices:=_row_at(_body,_body.position.y,row_h)
	var box:=_row_at(_body,choices.end.y+gap,_body.end.y-choices.end.y-gap)
	for i in 3:
		var method:String=FILTERS.keys()[i]
		var allowed:=int(s.tier)>i
		var caption:String=FILTERS[method] if allowed else FILTERS[method]+" "+ROMAN[i]
		_btn("refine:"+method,_cell(choices,i,3),caption,"on" if s.refine==method else "normal",allowed and s.progress<1,"tap",ft-1)
	if s.refine in ["","none"]:
		var title:="Выбери прибор по реакции."
		if not _guide().is_empty(): title="По рецепту: "+FILTERS[_guide().refine]
		if s.refine=="none": title="Осадка нет. Смесь готова к стабилизации."
		_vial(box.get_center()-Vector2(0,box.size.y*0.13),minf(92,box.size.y*0.58),_liquid_color(),2)
		_para(_row_at(box,box.position.y+box.size.y*0.64,box.size.y*0.36),title,ft,JADE,MID)
		return
	var h:=minf(76,box.size.y*0.43)
	if s.refine=="filter":
		var info:=_row_at(box,box.position.y,box.size.y-h-gap)
		_para(info,"Открой клапан. Держи поток в зелёной зоне, чтобы не поднялся осадок.",ft,PALE,MID)
		_slider(_row_at(box,box.end.y-h,h),"flow","Поток",-1,40,65)
	else:
		var valves:=_row_at(box,box.position.y+(box.size.y-h-gap-row_h),row_h)
		_txt(_row_at(box,box.position.y,valves.position.y-box.position.y),"Фракция  ·  отдели середину",ft-1,HONEY,MID)
		for i in 3:
			_btn("fraction:"+str(i+1),_cell(valves,i,3),["I  Начало","II  Середина","III  Остаток"][i],"on" if s.fraction==i+1 else "normal",s.progress<1,"tap",ft-1)
		_slider(_row_at(box,box.end.y-h,h),"cooling","Охлаждение",-1,45,70)

func _stabilize() -> void:
	var spec:=_guide()
	var hold:=_row_at(_body,_body.end.y-row_h,row_h)
	var h:=minf(95,(_body.size.y-row_h-2*gap)*0.5)
	var pad:=(_body.size.y-2*h-row_h-2*gap)/3
	for i in 2:
		var key:String=["field","power"][i]
		var aim:=int(spec.get(key,-1))
		_slider(_row_at(_body,_body.position.y+pad+i*(h+pad+gap),h),key,["Частота","Мощность"][i],aim,aim-10 if aim>0 else -1,aim+10 if aim>0 else -1,"" if i==0 else "%")
	var cap:="Удерживай баланс" if _touch else "Удерживай баланс  ·  Пробел"
	if s.hold: cap="Баланс  ·  %d%%" % floori(s.progress*100)
	if s.progress>=1: cap="Поле стабильно"
	_btn("hold",hold,cap,"gold",s.progress<1.0 and s.field>0 and s.power>0,"hold",ft,s.progress)

func _pack() -> void:
	var hold:=_row_at(_body,_body.end.y-row_h,row_h)
	var select:=_row_at(_body,_body.position.y,hold.position.y-_body.position.y-gap)
	for i in 3:
		var k:String=BOTTLES.keys()[i]
		var r:=_cell(select,i,3)
		var on:bool=s.vessel==k
		var allowed:=int(s.tier)>i
		var c:=JADE if on else PAPER if allowed else SILVER
		_box(r,Color("184d43") if on else INSET,JADE if on else BORDER,8)
		var title:String=BOTTLES[k]
		var subtitle:String=("%d мл" % int(E.VOLUME[k])) if allowed else "Уровень "+ROMAN[i]
		_area("vessel:"+k,r,title+" · "+subtitle,"tap",allowed and s.poured<=0)
		var h:=minf(111,r.size.y-2*ft-18)
		_vial(Vector2(r.get_center().x,r.position.y+(r.size.y-2*ft-11)*0.5),h,_liquid_color(),[0,2,4][i],s.progress if on else 0.0,allowed)
		_txt(_row_at(r,r.end.y-2*ft-10,ft+4),title,ft,c,MID,true)
		_txt(_row_at(r,r.end.y-ft-5,ft+2),subtitle,ft-1,HONEY if allowed else SILVER,MID)
	var label:="Удерживай для розлива" if _touch else "Наливать  ·  Зажми пробел"
	if s.pour: label="%.1f / %d мл" % [s.poured,s.capacity]
	if s.progress>=1.0: label="До метки  ·  %d мл" % s.capacity
	_btn("pour",hold,label,"gold",not s.vessel.is_empty() and s.progress<1.0,"hold",ft,s.progress)

func _result() -> void:
	if s.phase=="failed":
		var spot:=_body.get_center()-Vector2(0,_body.size.y*0.23)
		_star(spot,30,CORAL)
		for i in 6: _gem(spot+Vector2.UP.rotated(i*TAU/6.0)*40,2.7,HONEY)
		_para(_row_at(_body,_body.get_center().y,_body.size.y*0.50),str(s.reason),ft+1,CORAL,MID)
		_btn("tryagain",_footer,FORWARD.failed,"main")
		return
	var p:Dictionary=P.PRODUCTS[s.match]
	var h:=minf(154,_body.size.y*0.55)
	_vial(Vector2(_body.get_center().x,_body.position.y+h*0.5),h,Color(p.color),p.form,0.84)
	var y:=_body.position.y+h
	var rh:=(_body.size.y-h)/3
	_txt(_row_at(_body,y,rh),p.name,ft+4,PAPER,MID,true)
	_txt(_row_at(_body,y+rh,rh),"%s  ·  %d / 100" % [P.GRADES[s.quality-1],roundi(s.score)],ft,JADE,MID,true)
	_txt(_row_at(_body,y+rh*2,rh),"Цена  %d р.  ·  %d мл" % [P.price(s.match,s.quality),s.capacity],ft,HONEY,MID)
	_btn("collect",_footer,FORWARD.ready,"main")

func _discard() -> void:
	_para(_body,"Компоненты уже в котле. Если прервать опыт, они не вернутся в рюкзак. Можно просто закрыть окно и продолжить позже.",ft+1,PALE,MID)
	_btn("tab:work",_cell(_footer,0,2),"Продолжить","main")
	_btn("cancelled",_cell(_footer,1,2),"Прервать опыт","warn")

func _inscription(r:Rect2,title:String,copy:String) -> void:
	var y:=r.get_center().y-minf(49,r.size.y*0.40)
	var x:=r.position.x+9
	var width:=r.size.x-18
	_star(Vector2(x+8,y+10),7,BRASS)
	_txt(Rect2(x+25,y,width-25,21),title,ft-3,HONEY,HORIZONTAL_ALIGNMENT_LEFT,true)
	_para(Rect2(x+25,y+23,width-25,minf(64,r.end.y-y-23)),copy,ft-1,PALE)

func _thermometer(r:Rect2,aim:int,band:int,value:float) -> void:
	var rad:=minf(r.size.x*0.217,r.size.y*0.476)
	var pos:=Vector2(r.position.x+r.size.x*0.244,r.get_center().y+rad*0.041)
	var start:=PI*0.77
	var arc:=PI*1.46
	draw_circle(pos,rad,Color("082320"),true,-1,true)
	draw_arc(pos,rad,start,start+arc,75,Color("ccb58380"),1.4,true)
	draw_arc(pos,rad*0.88,start,start+arc,75,Color("30504a"),6.0,true)
	if aim>0:
		draw_arc(pos,rad*0.88,start+arc*clampf((aim-band)*0.01,0,1),start+arc*clampf((aim+band)*0.01,0,1),32,JADE,6.0,true)
	for j in 21:
		var d:=Vector2.RIGHT.rotated(start+arc*j/20.0)
		var major:=j%5==0
		draw_line(pos+d*rad*0.79,pos+d*rad*(0.685 if major else 0.73),HONEY if major else SILVER,1.5 if major else 1.0,true)
		if major:
			var t:=pos+d*rad*0.54
			_txt(Rect2(t.x-16,t.y-9,32,18),str(j*5),12,PALE,MID)
	var v:=Vector2.RIGHT.rotated(start+arc*value*0.01)
	_poly([pos-v*rad*0.16+v.orthogonal()*4,pos+v*rad*0.82,pos-v*rad*0.16-v.orthogonal()*4],BRASS)
	draw_circle(pos,8,HONEY,true,-1,true)
	draw_circle(pos,4,INK,true,-1,true)
	_txt(Rect2(pos.x-rad*0.75,pos.y+rad*0.45,rad*1.5,23),"КОТЁЛ",13,BRASS,MID,true)
