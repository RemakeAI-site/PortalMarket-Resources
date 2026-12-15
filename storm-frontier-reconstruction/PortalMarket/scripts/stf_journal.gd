extends RefCounted
## Compact station controls over the live world. No inventory or business
## authority. The center stays open so the view is the actual place or mast.
const Ink:="122232"
const Blue:="82dcf4"
const Amber:="ffd18d"
const Sea:="9defd7"
const Milk:="fbf5e9"
const Warn:="ffb48c"
const Stone:="506275"
const PHASE_TEXT:={"idle":"Обзор","forecast":"Маршрут","prepare":"Капсула","armed":"Подход грозы","capture":"Захват","stabilize":"Баланс","condense":"Сжатие","ready":"Готово"}
const KEYS:=["a","b","plain","echo","arm","vent","tone","blue","gold","stable","dock","pace","seal","claim","turn","lock","scan","extract","leave"]
const MAIN:=["a","plain","arm","vent","tone","stable","dock","seal","claim","lock","scan","extract","leave"]
var buttons:Dictionary={}
var primary:=""
var secondary:=""
var third:=""
var body:PanelContainer
var title:Label
var status:Label
var state_name:Label
var description:Label
var stock:Label
var meter:Control
var glyph:Control
var _kind:=""
var _readings:=[0.,0.,0.]
var _index:=0
var _active:=[]
var _owner:Callable
var _touch:=false
var _compact:=false
var narrow:=false
var _handle:=-1

static func _card(ui,container:Control,tint:String)->PanelContainer:
	var p:PanelContainer=ui.panel(container,"101f31f4",14,0)
	var st:StyleBoxFlat=p.get_theme_stylebox("panel")
	st.border_color=Color(tint)
	st.set_border_width_all(1)
	st.shadow_size=8
	st.shadow_color=Color("050f187d")
	return p

static func _text(ui,holder:Control,t:String,size:int,color:String,wrap:=false)->Label:
	var label:Label=ui.txt(holder,t,size,color,wrap)
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text=true
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return label

func _make(ui,holder:Control,id:String,h:int,highlight:bool)->Button:
	var b:Button=ui.button(holder,"",_owner.bind(id),highlight,h)
	b.name="STF_"+id
	b.add_theme_font_size_override("font_size",14 if narrow else 16 if _compact else 18)
	for style:String in ["normal","pressed","hover","disabled"]:
		var plate:StyleBoxFlat=b.get_theme_stylebox(style)
		plate.content_margin_left=3
		plate.content_margin_right=3
		plate.content_margin_top=2
		plate.content_margin_bottom=2
		plate.set_corner_radius_all(8)
		plate.set_border_width_all(1)
		plate.border_color=Color("d0ebfa47" if not highlight else "b3f8f6cd")
		if style=="disabled":plate.bg_color=Color("253641")
		elif style=="pressed":plate.bg_color=Color("72acbf" if highlight else "172b41")
		elif style=="hover":plate.bg_color=Color("b1edf0" if highlight else "305374")
		else:plate.bg_color=Color("91e4ea" if highlight else "20384f")
	b.add_theme_color_override("font_color",Color(Ink if highlight else Milk))
	buttons[id]=b
	return b

func mount(ui,caption:String,callback:Callable)->void:
	_owner=callback
	var v:Vector2=ui.get_viewport().get_visible_rect().size
	_touch=ui.g.settings.touch
	_compact=v.y<500.
	narrow=v.x<590.
	var w:=minf(v.x-20.,817.)
	var pad:=10. if narrow else 17.
	var inner:=w-pad*2.
	var compact_header:=narrow or _compact
	var top_h:=59 if compact_header else 72
	var bottom_h:=160 if _compact else (211 if narrow else 192)
	var row_h:=44 if _compact else (57 if _touch else 51)
	ui.overlay.get_child(0).modulate.a=.12
	ui.window.hide()
	var overlay:Control=ui.area(ui.overlay)
	overlay.name="StormConsole"
	var top:=_card(ui,overlay,"cdb68eac")
	ui.pin(top,.5,0.,-w*.5,8.,w,top_h)
	var layer:Control=ui.area(top)
	glyph=Control.new()
	glyph.name="StormPhaseOrnament"
	layer.add_child(glyph)
	glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glyph.draw.connect(_crest.bind(glyph))
	glyph.visible=not narrow
	ui.pin(glyph,0,.5,12,-22,44,44)
	var x0:=pad if narrow else 69.
	var ctl_w:=60 if w<390 else (78 if narrow else 115)
	var full:=w-ctl_w*2.-x0-39.
	title=_text(ui,layer,caption,16 if compact_header else 22,Milk)
	status=_text(ui,layer,"",13 if compact_header else 15,Blue)
	ui.pin(title,0.,0.,x0,3.,full,top_h*.52)
	ui.pin(status,0.,1.,x0,-top_h*.43-4.,full,top_h*.40)
	for i in 2:
		var b:=_make(ui,layer,["book","close"][i],top_h-14,false)
		b.text=(["Карта","Выйти"] if narrow else ["Маршрут","Закрыть"])[i]
		ui.pin(b,1.,.5,-(2-i)*(ctl_w+6.)-5.,-(top_h-14.)*.5,ctl_w,top_h-14)
	body=_card(ui,overlay,"76bcd9ad")
	body.name="StormOperator"
	ui.pin(body,.5,1.,-w*.5,-bottom_h-9.,w,bottom_h)
	var plate:Control=ui.area(body)
	state_name=_text(ui,plate,"",16 if narrow else 18 if _compact else 21,Amber)
	state_name.name="Stage"
	ui.pin(state_name,0.,0.,pad,4.,inner if narrow else inner*.79,26. if _compact else 33.)
	stock=_text(ui,plate,"",15,"bdc8d0")
	stock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	stock.visible=not narrow
	ui.pin(stock,1.,0.,-inner*.21-pad,6.,inner*.21,24.)
	var y0:=30 if _compact else 38
	description=_text(ui,plate,"",14 if _compact else (15 if narrow else 17),Milk,true)
	description.name="OperatorHint"
	description.add_theme_constant_override("line_spacing",0)
	description.max_lines_visible=3 if narrow and not _compact else 2
	ui.pin(description,0.,0.,pad,y0,inner,bottom_h-y0-35.-row_h-9.)
	meter=Control.new()
	meter.name="PhaseDial"
	plate.add_child(meter)
	meter.draw.connect(_readout.bind(meter))
	meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	meter.gui_input.connect(_point)
	ui.pin(meter,0.,1.,pad,-row_h-40.,inner,30.)
	var row:HBoxContainer=ui.row(plate)
	row.add_theme_constant_override("separation",5 if narrow else 8)
	ui.pin(row,0.,1.,pad,-row_h-9.,inner,row_h)
	for key:String in KEYS:
		var b:=_make(ui,row,key,row_h,key in MAIN)
		b.hide()

func _crest(c:Control)->void:
	var o:=c.size*.5
	c.draw_arc(o,19.,-.83*PI,.76*PI,39,Color("667d91"),1.8,true)
	for j in 6:
		var d:=Vector2.from_angle(lerpf(-.83*PI,.76*PI,j/5.))
		c.draw_line(o+d*14.,o+d*19.5,Color(Amber if j<=_index else Stone),2.3,true)
	c.draw_polyline(PackedVector2Array([o+Vector2(4,-11),o+Vector2(-5,1),o+Vector2(3,0),o+Vector2(-3,10)]),Color(Blue),2.5,true)

func _readout(c:Control)->void:
	var w:=c.size.x
	var x:=4.
	var size:=w-8.
	var y:=c.size.y*.5
	var ink:=Color("2a4257")
	c.draw_rect(Rect2(x,y-5,size,10),ink)
	var a:float=_readings[0]
	var b:float=_readings[1]
	var h:float=_readings[2]
	match _kind:
		"balance":
			c.draw_rect(Rect2(x,y-6,size*a,12),Color(Blue))
			c.draw_rect(Rect2(x+size*a,y-6,size*(1.-a),12),Color(Amber))
			for j in range(1,8):
				var t:=x+size*j/8.
				c.draw_line(Vector2(t,y-6),Vector2(t,y+6),Color(Ink),2.)
			var target:=x+size*b
			c.draw_line(Vector2(target,y-12),Vector2(target,y+12),Color(Ink),6.)
			c.draw_line(Vector2(target,y-12),Vector2(target,y+12),Color(Milk),3.)
			var p:=x+size*a
			c.draw_colored_polygon(PackedVector2Array([Vector2(p-6.,y+14.),Vector2(p+6.,y+14.),Vector2(p,y+6.)]),Color(Sea))
		"seal":
			var zone:=Rect2(x+size*b,y-8.,size*(h-b),16.)
			c.draw_rect(zone,Color("3c8b87"))
			c.draw_rect(zone,Color(Sea),false,1.6)
			var p:=x+size*a
			c.draw_line(Vector2(p,y-12),Vector2(p,y+12),Color(Ink),7.)
			c.draw_line(Vector2(p,y-12),Vector2(p,y+12),Color(Milk if a<b or a>h else Sea),3.)
			c.draw_circle(Vector2(p,y),5.,Color(Milk if a<b or a>h else Sea))
		"load":
			c.draw_rect(Rect2(x,y-5,size*a,10),Color(Blue))
			for j in range(1,10):
				var t:=x+size*j/10.
				c.draw_line(Vector2(t,y-5),Vector2(t,y+5),Color(Ink),1.75)
		"sign":
			for j in 3:
				var p:=Vector2(x+size*(.15+.35*j),y)
				c.draw_circle(p,12.,Color(Amber if int(b)==j else Stone))
				c.draw_circle(p,10.,Color(Ink))
				var col:=Color(Sea if int(a)==j else "7d97ac")
				var count:=3 if j==0 else (4 if j==1 else 10)
				var points:=PackedVector2Array()
				for n in range(count+1):
					points.append(p+Vector2.from_angle(TAU*n/count-PI*.5)*(4. if j==2 and n%2 else 7.6))
				c.draw_polyline(points,col,2.1,true)
		_:
			for j in 6:
				var size2:=size/6.
				c.draw_rect(Rect2(x+size2*j+1.,y-5.,size2-2.,10.),Color(Blue if j<=_index else "435873"))

func _point(event:InputEvent)->void:
	if _kind!="balance":return
	var p:=-1.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:p=event.position.x
	elif event is InputEventScreenTouch and event.pressed:p=event.position.x
	if p>=0:
		meter.accept_event()
		var value:=clampi(roundi((p-4.)/(meter.size.x-8.)*8.),0,8)
		if value!=roundi(_readings[0]*8.):_owner.call("blue" if value>roundi(_readings[0]*8.) else "gold")

func reset(caption:String,hint:String,remaining:int,stage:int)->void:
	if title.text!=caption:title.text=caption
	if status.text!=hint:status.text=hint
	var line:="Свободно: %d"%remaining
	if stock.text!=line:stock.text=line
	if _index!=stage:_index=stage;glyph.queue_redraw()
	primary=""
	secondary=""
	third=""
	_active.clear()

func choice(id:String,label:String,ok:=true,first:=false)->void:
	var b:Button=buttons[id]
	if b.text!=label:b.text=label
	b.visible=true
	b.disabled=not ok
	_active.append(id)
	if not ok:return
	if first:primary=id
	elif secondary=="":secondary=id
	else:third=id

func finish()->void:
	for k:String in KEYS:
		if k not in _active:buttons[k].hide()
	if primary.is_empty():primary=secondary

func detail(heading:String,helper:String,color:=Amber)->void:
	if state_name.text!=heading:state_name.text=heading
	if description.text!=helper:description.text=helper
	if state_name.get_theme_color("font_color")!=Color(color):state_name.add_theme_color_override("font_color",Color(color))

func gauge(kind:String="",a:=0.,b:=0.,h:=0.)->void:
	if _kind==kind and _readings==[a,b,h]:return
	_kind=kind
	_readings=[a,b,h]
	meter.mouse_filter=Control.MOUSE_FILTER_STOP if kind=="balance" else Control.MOUSE_FILTER_IGNORE
	meter.queue_redraw()

static func guide(ui,l,field)->void:
	ui.heading("ИМПУЛЬС   /   Полевая карта")
	ui.info("Сейчас: "+field.DIRECTIONS[l.where()],Amber)
	ui.heading("01   /   Разведка")
	ui.info("От портала пересеките мост. Справа находится диспетчерская. На пульте «Прогноз» выберите А или Б. У противоположной стены подготовьте капсулу.")
	ui.heading("02   /   Поле")
	ui.info("Выйдите через южную дверь и найдите циферблат у выбранной мачты. А — ближнее «Перо», Б — дальний «Венец». Событие начинается только после вашего сигнала. Можно уйти и вернуться.")
	ui.heading("03   /   Баланс и сжатие")
	ui.info("В диспетчерской снимите ореол и совместите знаки. На разделе цветов белая риска показывает цель. В конденсаторе нажимайте «Оттиск», когда указатель внутри зелёной полосы. Ошибка не уничтожит образец.")
	ui.heading("04   /   Выдача и резерв")
	ui.info("Заберите ровно одну вещь у «Выдачи». Нет места? Она останется здесь. Разгрузите рюкзак на складе магазина, возьмите коробку и выложите товар на полку.")
	ui.heading("05   /   Необязательные открытия")
	ui.info("Слева за мостом, в Релейной, настройте обе метки западного диска. Откроется режим «Эхо». После первой добычи загляните в северо-восточный грот за шлюзом: там остаётся янтарная жила. Сначала найдите её след, затем извлеките камень.")
	ui.info("Путь к гроту открывается прежними тремя узлами шлюза. Контракт «Стекло из молнии» — отдельное задание. Он не нужен для охоты.",Blue)
	ui.heading("Запас и находки")
	ui.info("За скользящий игровой день каждая мачта даёт до двух гроз, «Эхо» — один раз. В гроте остаётся один след; следующий возможен через игровые сутки после добычи.")
	for i in l.SKU.size():
		var sku:String=l.SKU[i]
		var item:Dictionary=ui.g.items[sku]
		ui.info("%s   ·   %d р.   ·   собрано: %d\n%s"%[item.name,ui.g.price(sku),l.state.counts[i],item.source],Sea if l.state.counts[i]>0 else Milk)
