extends RefCounted
## Fitted into the normal pause/back/pointer-lock stack. No extra input loop.
## All buttons are level-local, guarded by a generation token in cpr_game.gd.
const MINT := "92e4c9"
const IVORY := "fff1d7"
const COPPER := "ffb574"
const MUTED := "bbcac7"
const TITLES := {"prep":"Подготовка сырья","heat":"Настройка печи","cast":"Литейные формы"}
const STEPS := {"prep":1,"heat":2,"cast":3}

static func draw(ui,cycle,key: String,commit: Callable) -> void:
	var cancel: bool = key=="prep" and not cycle.state.is_empty()
	var lock: bool = key=="prep" and not cancel and not cycle.pressure()
	var size: Vector2=ui.get_viewport().get_visible_rect().size
	var width:=minf(size.x-32.,618.)
	var height:=minf(size.y-30.,443. if key=="prep" and not cancel and not lock else 374.)
	ui.page_tint=Color(COPPER)
	ui.pin(ui.window,.5,.5,-width*.5,-height*.5,width,height)
	var skin: StyleBoxFlat=ui.style("192727fc",14,20)
	skin.border_color=Color("b88359")
	skin.shadow_color=Color("030b0db0")
	skin.shadow_size=16
	ui.window.add_theme_stylebox_override("panel",skin)
	var head: VBoxContainer=ui.window.find_child("MenuIdentity",true,false)
	if head:
		var breadcrumb: Label=head.get_child(0)
		breadcrumb.text="ВЕЛИКАЯ МЕДНАЯ КУЗНЯ     /     0%d" % STEPS[key]
		breadcrumb.add_theme_color_override("font_color",Color(COPPER))
		var bar: HBoxContainer=head.get_child(1)
		var title: Label=bar.get_child(0)
		title.text="Партия в цехе" if cancel else ("Нет давления" if lock else TITLES[key])
		title.add_theme_font_size_override("font_size",24 if width>465. else 18)
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if bar.get_child_count()>2: bar.get_child(1).hide()
	if lock:
		ui.txt(ui.list,"Для первой загрузки подтвердите промывку.",18,IVORY,true)
		var wash=cycle.app.recon_activity
		ui.info("На западе найдите два манометра. Поверните вентиль I до 8 бар. Переведите II на обход. Подтвердите 6 бар на приёмнике III у восточной станции. Не используйте прямую ветку: в ней утечка.",MUTED)
		ui.txt(ui.list,wash.module.summary(wash.state,cycle.now()),16,MINT,true)
	elif cancel:
		_refund(ui,cycle,commit)
	elif key=="prep":
		_feed(ui,cycle,commit)
	elif key=="heat":
		_heat(ui,cycle,commit)
	else:
		_cast(ui,cycle,commit)

static func _refund(ui,c,commit: Callable) -> void:
	var can: bool=c.can_fit(c.state.paid)
	ui.txt(ui.list,c.instruction(),18,MINT,true)
	var materials: PackedStringArray=[]
	for sku: String in c.state.paid: materials.append(c.app.g.items[sku].name+" ×1")
	ui.info("Возврат: "+" и ".join(materials)+". Изделие не выдаётся. Если просто закрыть пульт, партия останется на линии.",MUTED)
	var undo: Button=ui.button(ui.list,"Отменить партию и вернуть сырьё" if can else "Освободите место в рюкзаке",commit.bind("cancel",null),false,54)
	undo.name="Refund"
	undo.disabled=not can

static func _feed(ui,c,commit: Callable) -> void:
	var s=c.app.s
	var sun: int=c.app.g.count(s.bag,"x6_0")
	var slag: int=c.app.g.count(s.bag,"x6_1")
	ui.txt(ui.list,"В рюкзаке: катализатор ×%d    /    ядро ×%d" % [sun,slag],17,MINT,true)
	ui.txt(ui.list,"Выберите загрузку. Форма изделия задаётся после плавки." if sun+slag>0 else "Найдите образцы по обеим сторонам главной дороги.",15,MUTED,true)
	var notes := {
		"sun":"1 катализатор   ›   слиток или пластина",
		"slag":"1 ядро   ›   пластина или муфта",
		"twin":"1 катализатор + 1 ядро   ›   ротор «Двойная заря»"
	}
	for feed: String in c.FEEDS:
		_choice(ui,"Load_"+feed,c.NAMES[feed],notes[feed],"Загрузить" if c.can_pay(feed) else "Нет сырья",feed,commit.bind("load",feed),c.can_pay(feed))

static func _cast(ui,c,commit: Callable) -> void:
	ui.txt(ui.list,"%s   /   Качество: %s" % [c.NAMES[c.state.feed],c.GRADES[c.grade()]],17,MINT,true)
	ui.txt(ui.list,"Выберите форму. Ковш подаст расплав в матрицу.",15,MUTED,true)
	var options: Dictionary=c.OUTPUTS[c.state.feed]
	for form: int in options:
		var sku: String=options[form]
		var item: Dictionary=c.app.g.items[sku]
		var hint := "%s  ·  %d р.  ·  %d %s" % [c.FORMS[form],c.app.g.price(sku),item.size,"место" if item.size==1 else "места"]
		_choice(ui,"Cast"+str(form),item.name,hint,"Отлить",sku,commit.bind("cast",form),true)

static func _choice(ui,id: String,title: String,note: String,verb: String,mark: String,action: Callable,enabled: bool) -> void:
	var button: Button=ui.button(ui.list,"",action,false,73)
	button.name=id
	button.disabled=not enabled
	button.tooltip_text=title+" · "+note
	for mode: String in ["normal","hover","pressed","disabled"]:
		var bg: String={"normal":"243735","hover":"34504a","pressed":"365951","disabled":"1d2d2e"}[mode]
		var skin: StyleBoxFlat=ui.style(bg,8,0)
		skin.set_border_width_all(1)
		skin.border_color=Color("65756b" if enabled else "344543")
		if mode=="hover" or mode=="pressed": skin.border_color=Color(COPPER)
		button.add_theme_stylebox_override(mode,skin)
	var row: HBoxContainer=ui.row(button)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left=12.
	row.offset_right=-16.
	var badge:=Control.new()
	badge.custom_minimum_size.x=45.
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	badge.draw.connect(_draw_mark.bind(badge,mark))
	var pair:=VBoxContainer.new()
	pair.alignment=BoxContainer.ALIGNMENT_CENTER
	pair.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pair.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(pair)
	pair.add_theme_constant_override("separation",1)
	var heading: Label=ui.txt(pair,title,18,IVORY,true)
	var sub: Label=ui.txt(pair,note,14,MUTED,true)
	var tail: Label=ui.txt(row,verb+"  ›" if enabled else verb,15,COPPER if enabled else "93a4a0")
	if ui.get_viewport().get_visible_rect().size.x<528:
		badge.hide()
		tail.hide()
		heading.add_theme_font_size_override("font_size",16)
		sub.add_theme_font_size_override("font_size",13)
		button.custom_minimum_size.y=88.
	if not enabled: row.modulate.a=.63

static func _heat(ui,c,commit: Callable) -> void:
	var target: int=c.TARGET[c.state.feed]
	ui.txt(ui.list,"%s   /   Цель: метка %d" % [c.NAMES[c.state.feed],target],17,MINT,true)
	var gauge:=Control.new()
	gauge.name="PulseMeter"
	gauge.custom_minimum_size.y=48.
	gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.list.add_child(gauge)
	var dial: HBoxContainer=ui.row()
	dial.add_theme_constant_override("separation",6)
	var readout: Label=ui.txt(ui.list,"",16,MUTED,true)
	var launch: Button=ui.button(ui.list,"Запустить печь",func(): commit.call("heat",int(gauge.get_meta("power"))),true,50)
	launch.name="Pulse"
	var tune:=func(value: int):
		gauge.set_meta("power",value)
		for i in dial.get_child_count():
			var b:=dial.get_child(i) as Button
			var skin: StyleBoxFlat=ui.style("bd6d3e" if i+1==value else "233938",7,0)
			skin.border_color=Color(COPPER if value==i+1 else ("78bda6" if i+1==target else "5a716b"))
			skin.set_border_width_all(2 if i+1==value else 1)
			b.add_theme_stylebox_override("normal",skin)
		var grade: int=c.grade_for(c.state.feed,value)
		readout.text="Качество: %s  ·  охлаждение %.1f с" % [c.GRADES[grade],c.DURATIONS[4]-.34*grade]
		launch.text="Запустить печь   /   жар %d" % value
		gauge.queue_redraw()
	for value in range(1,8):
		var b: Button=ui.button(dial,str(value),tune.bind(value),false,46)
		b.name="Heat"+str(value)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for mode: String in ["hover","pressed","disabled"]:
			b.add_theme_stylebox_override(mode,ui.style("445e56",7,0))
	gauge.draw.connect(_draw_meter.bind(gauge,target))
	tune.call(1)

static func _draw_meter(n: Control,goal: int) -> void:
	var value:=int(n.get_meta("power"))
	for i in range(1,8):
		var w: float=(n.size.x-36.)/7.
		var x: float=(w+6.)*float(i-1)
		var h:=10.+i*4.
		var color:=Color("69bda7").lerp(Color("ff854a"),float(i-1)/6.)
		if i>value: color=color.darkened(.62)
		n.draw_rect(Rect2(x,47.-h,w,h),color)
		if i==goal:
			n.draw_rect(Rect2(x,47.-h,w,h),Color(MINT),false,2.)
			var arrow:=Vector2(x+w*.5,44.-h)
			n.draw_colored_polygon(PackedVector2Array([arrow,arrow+Vector2(-6,-6),arrow+Vector2(6,-6)]),Color(MINT))

static func _draw_mark(n: Control,mark: String) -> void:
	var p:=n.size*.5
	var amber:=Color(COPPER)
	var aqua:=Color(MINT)
	var dark:=Color("22312e")
	var glow:=Color(IVORY)
	if mark in ["x6_4","x6_5"]:
		var h:=10. if mark=="x6_4" else 4.
		var corners:=PackedVector2Array([p+Vector2(-18,0),p+Vector2(5,-10),p+Vector2(18,-4),p+Vector2(-5,6)])
		for i in 2:
			var a:=corners[3-i]
			var b:=corners[(4-i)%4]
			n.draw_colored_polygon(PackedVector2Array([a,b,b+Vector2(0,h),a+Vector2(0,h)]),amber.darkened(.22+.28*i))
		n.draw_colored_polygon(corners,amber if h>4. else aqua)
		n.draw_line(p+Vector2(-5,0),p+Vector2(5,-4),dark,2.)
	elif mark in ["x6_6","x6_7"]:
		n.draw_arc(p,15.,0.,TAU,32,amber,4.,true)
		for i in 8:
			var d:=Vector2.from_angle(float(i)*TAU/8.)
			n.draw_line(p+6.*d,p+18.*d,amber if mark=="x6_6" else aqua,3.)
		n.draw_arc(p,6.,0.,TAU,24,glow,2.,true)
	else:
		for i in (2 if mark=="twin" else 1):
			var q:=p+Vector2(float(i)*16.-8.,0.) if mark=="twin" else p
			var r:=10. if mark=="twin" else 15.
			n.draw_circle(q,r,dark)
			n.draw_arc(q,r,0.,TAU,24,amber if mark=="sun" or (mark=="twin" and i==0) else aqua,2.,true)
			n.draw_colored_polygon(PackedVector2Array([q+Vector2(0,-r*.62),q+Vector2(r*.52,0),q+Vector2(0,r*.62),q+Vector2(-r*.52,0)]),glow)
