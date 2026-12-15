extends RefCounted
## The live view is a sibling of the normal menu. No changes to app input,
## viewport overrides, scroll history, the default pause page or the shop HUD.
const Fish:=preload("res://scripts/sun_fishing.gd")
const COLORS:=["e3f1e6","99edbf","8bd5f9","d4abfb","ffce78","fff3be"]
const MILK:="fff8e8"
const AQUA:="91f3d6"
const GOLD:="ffd48e"
const INK:="102a32"
const CATCHES:=[
	["x7_0","Отмель у рифа, сине-розовая раковина или две старые рейки."],
	["x7_1","Рифовый светильник из прежних групп образцов у канала."],
	["x7_2","Пластина обшивки · залежи за шлюзом."],
	["x7_3","Единственный водомер · хранилище за шлюзом."],
	["x7_4","Лазурная раковина в западном гроте. Запас на двое суток."],
	["x7_5","Спуститесь в трюм «Иволги» к сундуку и откройте крышку."],
	["x7_6","Прочтите карту в сундуке. На отливе пустите лебёдку у обломков."],
	["x7_7","Стол на западном причале. Для коробки нужны две мелкие рыбы."],
]
var buttons:Dictionary={}
var banner:Label
var small:Label
var info:Label
var tag:Label
var foot:Label
var note:Label
var meter:Control
var body:PanelContainer
var gauge:=0.
var progress:=0.
var risk:=false
var mode:=""
var touch:=false
var compact:=false
var narrow:=false
var hints:Label
var _width:=0.
var _height:=0.
var _traces:=false
var _target:Callable

static func _card(ui,parent:Control,color:String,pad:int,accent:String) -> PanelContainer:
	var plate:PanelContainer=ui.panel(parent,color,14,pad)
	var st:StyleBoxFlat=plate.get_theme_stylebox("panel")
	st.border_color=Color(accent)
	st.set_border_width_all(1)
	st.shadow_size=7
	st.shadow_color=Color("040e1657")
	return plate

static func _label(ui,parent,text:String,sz:int,color:String,wrap:=false) -> Label:
	var l:Label=ui.txt(parent,text,sz,color,wrap)
	if not wrap:
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text=true
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

static func _btn(ui,parent:Control,title:String,callback:Callable,main:bool,h:float,small_type:bool) -> Button:
	var b:Button=ui.button(parent,title,callback,main,h)
	b.add_theme_font_size_override("font_size",15 if small_type else 18)
	for variant:String in ["normal","pressed","hover","disabled"]:
		var st:StyleBoxFlat=b.get_theme_stylebox(variant)
		st.content_margin_left=4
		st.content_margin_right=4
		st.content_margin_top=2
		st.content_margin_bottom=2
		st.set_corner_radius_all(9)
		st.border_color=Color("ccefe455" if not main else "d7efdba0")
		st.bg_color=Color(("95f4d5" if main else "1e424d") if variant=="normal" else (("5ebab3" if main else "265663") if variant=="pressed" else (("abffec" if main else "315762") if variant=="hover" else "243d44")))
	return b

func _button(ui,parent,id:String,title:String,main:=false) -> Button:
	var h:=62 if touch and not compact else (44 if compact else 53)
	var b:=_btn(ui,parent,title,_target.bind(id),main,h,compact or narrow)
	b.name="Sea_"+id
	buttons[id]=b
	return b

func draw_panel(ui,title:String,callback:Callable) -> void:
	_target=callback
	buttons.clear()
	touch=ui.g.settings.touch
	var v:Vector2=ui.get_viewport().get_visible_rect().size
	compact=v.y<495.
	narrow=v.x<640.
	_width=minf(874.,v.x-24.)
	_height=138. if compact else (201. if narrow else (181. if touch else 172.))
	var top_height:=57 if compact else 72
	ui.overlay.get_child(0).modulate.a=.18
	ui.window.hide()
	var holder:Control=ui.area(ui.overlay)
	holder.name="SeaGlass"
	var header:=_card(ui,holder,"09242eed",0,"c7b17b8d")
	ui.pin(header,.5,0.,-_width*.5,9.,_width,top_height)
	var layer:Control=ui.area(header)
	var cw:=94 if narrow else 131
	var top_width:=_width-2*cw-52.
	banner=_label(ui,layer,title,17 if compact or narrow else 22,MILK)
	banner.name="Station"
	ui.pin(banner,0.,0.,15.,3.,top_width,top_height*.54)
	small=_label(ui,layer,"",14 if compact or narrow else 16,"a4dacd")
	ui.pin(small,0.,1.,15.,-top_height*.46-3.,top_width,top_height*.43)
	for i in 2:
		var b:=_button(ui,layer,["journal","close"][i],["Журнал","Закрыть"][i])
		b.custom_minimum_size.y=top_height-15
		ui.pin(b,1.,.5,-(2-i)*(cw+7.)-5.,-(top_height-15.)*.5,cw,top_height-15.)
	body=_card(ui,holder,"09242ef6",0,"8ac5bc9a")
	body.name="LandingDesk"
	ui.pin(body,.5,1.,-_width*.5,-_height-10.,_width,_height)
	var panel:Control=ui.area(body)
	var margin:=11 if narrow else 18
	var w:=_width-margin*2.-4.
	var font:=17 if narrow or compact else 22
	tag=_label(ui,panel,"",font,GOLD)
	ui.pin(tag,0.,0.,margin,3 if compact else 8,w if narrow else w*.70,25 if compact else 31)
	foot=_label(ui,panel,"",15,"afddd2")
	foot.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.pin(foot,1.,0.,-margin-w*.32,7,w*.32,26)
	foot.visible=not narrow
	note=_label(ui,panel,"",14 if compact else 17,MILK,true)
	note.max_lines_visible=3 if narrow else 2
	ui.pin(note,0.,0.,margin,26. if compact else 38.,w,40 if compact else (72 if narrow else 46))
	meter=Control.new()
	panel.add_child(meter)
	meter.name="TensionAndDistance"
	meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var h:=62 if touch and not compact else (44 if compact else 53)
	ui.pin(meter,0.,1.,margin,-h-35.,w,21.)
	meter.draw.connect(_gauges.bind(meter))
	var row:HBoxContainer=ui.row(panel)
	row.add_theme_constant_override("separation",5 if narrow else 9)
	ui.pin(row,0.,1.,margin,-h-10.,w,h)
	for control:String in ["lane","reach","lure","second","go"]:
		var b:=_button(ui,row,control,"",control=="go")
		if control=="go":
			b.size_flags_stretch_ratio=1.27
		b.hide()
	info=tag
	mode=""
	_traces=false

func show_button(key:String,text:String,enabled:=true) -> void:
	var b:Button=buttons[key]
	if b.text!=text:b.text=text
	b.visible=not text.is_empty()
	b.disabled=not enabled

func reset_controls() -> void:
	for k:String in ["lane","reach","lure","go","second"]:
		buttons[k].hide()

func detail(label:String,description:String,tint:=GOLD) -> void:
	if tag.text!=label:tag.text=label
	if note.text!=description:note.text=description
	if tag.get_theme_color("font_color")!=Color(tint):tag.add_theme_color_override("font_color",Color(tint))

func set_meter(id:String,val:=0.,second:=0.,alert:=false) -> void:
	if mode==id and is_equal_approx(gauge,val) and is_equal_approx(progress,second) and risk==alert:return
	mode=id
	gauge=clampf(val,0.,1.)
	progress=clampf(second,0.,1.)
	risk=alert
	meter.queue_redraw()

func _scale(c:Control,x:float,w:float,value:float,paint:Color,needle:=false) -> void:
	c.draw_rect(Rect2(x,6,w,8),Color("3d5d63"))
	c.draw_rect(Rect2(x,6,w*value,8),paint)
	if needle:
		c.draw_rect(Rect2(x+w*.78,6,w*.22,8),Color("fa806053"))
		c.draw_rect(Rect2(x+value*w-1,3,3,14),Color(MILK))
	for i in range(1,10):
		c.draw_line(Vector2(x+i*w*.1,6),Vector2(x+i*w*.1,14),Color("0c252e66"),1.5)

func _gauges(c:Control) -> void:
	var w:=c.size.x
	if mode=="fight":
		_scale(c,0.,w*.47,gauge,Color("ff795f") if risk else Color(GOLD),true)
		_scale(c,w*.53,w*.47,progress,Color(AQUA))
		var x:=w*.5
		c.draw_polyline(PackedVector2Array([Vector2(x-4,7),Vector2(x,12),Vector2(x+4,7)]),Color("a4d9ce"),2.)
	elif mode=="bar":
		_scale(c,0.,w,gauge,Color(AQUA))
	else:c.draw_line(Vector2(0,10),Vector2(w,10),Color("89bbae56"),1.)

func set_status(balance:int,space:int,tide:String,sky:String) -> void:
	var text:="%s  ·  %s"%[tide,sky] if not narrow else tide
	if small.text!=text:small.text=text
	text="%d р.   /   Мест: %d"%[balance,space]
	if foot.text!=text:foot.text=text

# Compact line drawings, deliberately uncoloured until a catch is on record.
static func _silhouette(c:Control,index:int,col:Color,hidden:bool) -> void:
	var x:=c.size.x*.5
	var y:=c.size.y*.5
	var scale2:=minf(1.,minf(c.size.x*.0105,c.size.y*.0124))
	c.draw_set_transform(Vector2(x,y),0.,Vector2(scale2,scale2))
	if hidden:col=Color("446470")
	var dim:=col.lightened(.15)
	var a:=index%12
	if index==7:
		c.draw_polyline(PackedVector2Array([Vector2(-21,-10),Vector2(-7,-16),Vector2(3,-3),Vector2(-3,10),Vector2(8,16),Vector2(6,22),Vector2(0,20)]),col,6.4,true)
		c.draw_circle(Vector2(0,2),8.,col)
		c.draw_circle(Vector2(-8,-16),7.,col)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-11,-18),Vector2(-13,-29),Vector2(-7,-24),Vector2(-3,-30),Vector2(-2,-18)]),dim)
		return
	if index==5:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-25,0),Vector2(3,-26),Vector2(15,-6),Vector2(35,4),Vector2(11,3),Vector2(5,24)]),col)
		return
	var w:float=[24.,20.,32.,22.,26.,22.,19.,17.,17.,18.,21.,17.][a]
	var h:float=[8.,13.,5.,9.,10.,11.,15.,18.,16.,17.,11.,18.][a]
	var body_poly:=PackedVector2Array()
	for i in 24:
		var t:=TAU*i/24.
		body_poly.append(Vector2(w*cos(t)-6.,h*sin(t)))
	c.draw_colored_polygon(body_poly,col)
	var x1:=w-8.
	var fin:=minf(h+2.,15.)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x1-5.,0),Vector2(x1+13.,-fin),Vector2(x1+10.,0),Vector2(x1+13.,fin)]),dim)
	match index:
		1,9:
			for i in 4:c.draw_colored_polygon(PackedVector2Array([Vector2(-18+6*i,-h*.66),Vector2(-14+6*i,-h-5),Vector2(-11+6*i,-h*.66)]),col)
		3,8,10,11:
			c.draw_colored_polygon(PackedVector2Array([Vector2(-11,0),Vector2(4,-24.),Vector2(21,-29. if index==3 else -19.),Vector2(5,0)]),dim)
			if index==11:c.draw_colored_polygon(PackedVector2Array([Vector2(0,10),Vector2(9,27),Vector2(7,10)]),dim)
		6:
			c.draw_arc(Vector2(-15.,-14.),11.,PI,TAU,13,col,2.,true)
			c.draw_circle(Vector2(-26.,-11.),3.,dim)
		_:
			c.draw_colored_polygon(PackedVector2Array([Vector2(-10,-h*.76),Vector2(0,-h-5),Vector2(2,-h*.61)]),dim)
	if not hidden:c.draw_circle(Vector2(-w*.62-6.,-h*.15),1.7,Color("122d34"))

static func _item(ui,i:int,name:String,subtitle:String,rarity:int,col:Color,hidden:bool) -> void:
	var frame:=_card(ui,ui.list,"163440",10,"7ebdb144")
	var r:HBoxContainer=ui.row(frame)
	if i>=0:
		var sketch:=Control.new()
		r.add_child(sketch)
		sketch.custom_minimum_size=Vector2(78,61)
		sketch.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sketch.draw.connect(_silhouette.bind(sketch,i,col,hidden))
	var lines:=VBoxContainer.new()
	r.add_child(lines)
	lines.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation",1)
	var cap:=_label(ui,lines,name,18,COLORS[rarity],true)
	cap.custom_minimum_size.y=24
	cap.max_lines_visible=2
	var body_line:=_label(ui,lines,subtitle,16,"d2eae6",true)
	body_line.custom_minimum_size.y=22*(subtitle.count("\n")+1)

static func draw_journal(ui,ledger,tab:int,callback:Callable) -> void:
	var bank:Dictionary=ledger.state
	var col:VBoxContainer=ui.window.get_child(0)
	col.get_child(0).hide()
	var top:HBoxContainer=ui.row(col)
	col.move_child(top,0)
	var known:=0
	for def:Array in Fish.SPECIES:
		if bank.records.has(def[0]):known+=1
	var title:=_label(ui,top,"Морской журнал   ·   %d / 12"%known,23,GOLD)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var close:=_btn(ui,top,"Назад",callback.bind(-1),false,44,false)
	close.custom_minimum_size.x=97
	close.size_flags_horizontal=Control.SIZE_SHRINK_END
	var tabs:HBoxContainer=ui.row(col)
	col.move_child(tabs,1)
	for i in 4:
		_btn(ui,tabs,["Запад","Восток","Риф","Находки"][i],callback.bind(i),tab==i,44,true)
	if tab<3:
		var where:String=["От портала налево, к маяку. Ищите медальон на конце настила.","От портала направо. Снасть у кромки настила перед «Иволгой».","За шлюзом держитесь восточной кромки берега и идите к кораллам."][tab]
		ui.info(where+"\nСочетание ниже точно выбирает вид. В любимую погоду он клюёт быстрее и бывает крупнее.",AQUA)
		for i in range(tab*4,tab*4+4):
			var def:Array=Fish.SPECIES[i]
			var k:String=def[0]
			var it:Dictionary=ui.g.items[k]
			var row:Dictionary=bank.records.get(k,{})
			var hidden:=row.is_empty()
			var heading:String="Тень %02d"%(i+1) if hidden else it.name
			var a:String=heading+"   ·   "+ui.g.RARITY[it.rarity]
			var hint:String=Fish.route(i)+"   /   "+Fish.WEATHER[def[7]]
			if not hidden:hint+="\nУлов: %d   ·   рекорд: %d см   ·   %d р."%[row.n,row.cm,ui.g.price(k)]
			_item(ui,i,a,hint,it.rarity,Color(it.color),hidden)
		ui.info("Подсеките, когда поплавок нырнёт. Подматывайте короткими рывками. Перед красной зоной ослабьте леску.\nБазовая удочка бесплатна. За улучшениями и коробками идите к столу на западе.")
	else:
		var ver:="Верша не поставлена." if ledger.trap_seconds()<0 else ("Пора поднять вершу!" if ledger.trap_seconds()==0 else "Верша: ещё %d с."%ledger.trap_seconds())
		ui.info(ver+" Ловушка стоит на западном настиле. Ставится дважды за игровые сутки.\nНа маяке можно зажечь линзу: до заброса будет видно название рыбы.",AQUA)
		for row:Array in CATCHES:
			var k:String=row[0]
			var it:Dictionary=ui.g.items[k]
			var label:String=it.name if ui.s.seen.has(k) or bank.records.has(k) else "Не найдено"
			var clue:String=row[1]
			if bank.records.has(k):clue+="\nДобыто: %d   ·   %d р."%[bank.records[k].n,ui.g.price(k)]
			_item(ui,-1,label+"   ·   "+ui.g.RARITY[it.rarity],clue,it.rarity,Color(it.color),false)
