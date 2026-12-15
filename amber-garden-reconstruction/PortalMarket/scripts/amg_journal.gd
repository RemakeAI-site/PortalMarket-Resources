extends RefCounted
## Compact botanical folio. The original 3D workbench remains visible between
## the identity strip and the tool rail. Portrait and landscape use the same
## fingers/keys and the same actions, not separate gameplay implementations.
const H=preload("res://scripts/amg_hybrid.gd")
const SAGE:="9fecbb"
const PAPER:="fcf5dd"
const GOLD:="f9d38c"
const BRASS:="b98855"
const NIGHT:="102f2c"
const SOFT:="bdd8c7"
var buttons:Dictionary={}
var slots:Array[Button]=[]
var payload:Dictionary={}
var primary:=""
var secondary:=""
var touch_id:=""
var stage:=0.
var index:=-1
var main:Control
var body:PanelContainer
var title:Label
var status:Label
var heading:Label
var hint:Label
var gauge:Control
var crest:Control
var book_title:Label
var book_lines:Label
var book_tiles:Array[Button]=[]
var narrow:=false
var compact:=false
var _callback:Callable
var _armed:Dictionary={}
var _visual:=[]
var _shown:=[]
var _zone:Rect2
var _touch:=-1
var _stamp:=""
var _revision:=0

static func _text(ui,holder:Control,t:String,size:int,ink:String,wrap:=false)->Label:
	var b:Label=ui.txt(holder,t,size,ink,wrap)
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text=true
	b.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return b

static func _card(ui,holder:Control,edge:String)->PanelContainer:
	var plate:PanelContainer=ui.panel(holder,"102e28f9",14,0)
	var st:StyleBoxFlat=plate.get_theme_stylebox("panel")
	st.border_color=Color(edge)
	st.set_border_width_all(1)
	st.shadow_size=8
	st.shadow_color=Color("050f187d")
	return plate

static func _paint(b:Button,on:bool)->void:
	for mode:String in ["normal","pressed","hover","disabled"]:
		var st:StyleBoxFlat=b.get_theme_stylebox(mode)
		st.content_margin_left=3
		st.content_margin_right=3
		st.content_margin_top=3
		st.content_margin_bottom=3
		st.set_corner_radius_all(8)
		st.set_border_width_all(1)
		st.border_color=Color("f7dfb3" if on else "628975")
		match mode:
			"disabled":st.bg_color=Color("1a3b33")
			"pressed":st.bg_color=Color("d8a85f" if on else "0e2725")
			"hover":st.bg_color=Color("ffe8a7" if on else "2c5948")
			_:st.bg_color=Color(GOLD if on else "224b3f")
	for mode:String in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(mode,Color(NIGHT if on else PAPER))
	b.add_theme_color_override("font_disabled_color",Color("95b39f"))

func _fixed(ui,holder:Control,id:String,text:String,h:int)->Button:
	var b:Button=ui.button(holder,text,_callback.bind(id),false,h)
	b.name="Garden_"+id
	b.add_theme_font_size_override("font_size",13 if narrow else 16)
	_paint(b,false)
	buttons[id]=b
	return b

func mount(ui,callback:Callable)->void:
	_callback=callback
	var v:Vector2=ui.get_viewport().get_visible_rect().size
	narrow=v.x<572.
	compact=v.y<500.
	var w:=minf(801.,v.x-24.)
	var top:=60 if compact or narrow else 72
	var footer:=145 if compact else (208 if narrow else 174)
	var ctrl:=44 if compact else 53
	var pad:=10. if narrow else 16.
	var width:=w-pad*2.
	ui.overlay.get_child(0).modulate.a=.09
	ui.window.hide()
	main=ui.area(ui.overlay)
	main.name="GardenWork"
	var tint:=_card(ui,main,"d6b77ead")
	ui.pin(tint,.5,0,-w*.5,8,w,top)
	var cap:Control=ui.area(tint)
	crest=Control.new()
	cap.add_child(crest)
	crest.mouse_filter=Control.MOUSE_FILTER_IGNORE
	crest.visible=not narrow
	crest.draw.connect(_mark.bind(crest))
	ui.pin(crest,0,.5,10,-23,46,46)
	var x0:=pad if narrow else 66.
	var bh:=top-14
	var bw:=65 if narrow else 105
	var tw:=w-x0-(bw+6)*2.-12.
	title=_text(ui,cap,"",16 if narrow else 20 if compact else 23,PAPER)
	status=_text(ui,cap,"",12 if narrow else 14 if compact else 15,SOFT)
	ui.pin(title,0,0,x0,4,tw,top*.49)
	ui.pin(status,0.,1.,x0,-top*.41-3,tw,top*.39)
	var book:=_fixed(ui,cap,"book","Каталог",bh)
	var close:=_fixed(ui,cap,"close","Закрыть",bh)
	ui.pin(book,1,.5,-(bw+6)*2-4,-bh*.5,bw,bh)
	ui.pin(close,1,.5,-bw-5,-bh*.5,bw,bh)
	body=_card(ui,main,"aac4a7b3")
	body.name="GardenConsole"
	ui.pin(body,.5,1.,-w*.5,-footer-9.,w,footer)
	var strip:Control=ui.area(body)
	var bar_h:=29. if compact else 36.
	heading=_text(ui,strip,"",16 if narrow else 18 if compact else 21,GOLD)
	heading.name="GardenHeadline"
	ui.pin(heading,0,0,pad,4,width,bar_h)
	hint=_text(ui,strip,"",14 if compact else 15 if narrow else 17,PAPER,true)
	hint.name="GardenReading"
	hint.add_theme_constant_override("line_spacing",0)
	hint.max_lines_visible=2 if not narrow else 4
	ui.pin(hint,0.,0.,pad,bar_h+3.,width,footer-ctrl-bar_h-34.)
	gauge=Control.new()
	strip.add_child(gauge)
	gauge.draw.connect(_draw_gauge.bind(gauge))
	gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.pin(gauge,0.,1.,pad,-ctrl-30.,width,17.)
	var row:HBoxContainer=ui.row(strip)
	row.add_theme_constant_override("separation",5 if narrow else 9)
	ui.pin(row,0.,1.,pad,-ctrl-8.,width,ctrl)
	for i:int in 4:
		var b:Button=ui.button(row,"",_release.bind(i),false,ctrl)
		b.name="Tool"+str(i)
		b.button_down.connect(_arm.bind(i))
		b.add_theme_font_size_override("font_size",14 if narrow else 16 if compact else 18)
		b.hide()
		slots.append(b)
	_zone=Rect2(v.x*.31,top+14.,v.x*.38,maxf(42.,v.y-top-footer-33.))

func _arm(j:int)->void:
	if j<_shown.size():_armed[j]=[_revision,_shown[j]]
func _release(j:int)->void:
	if not _armed.has(j) or j>=_shown.size():return
	var id:String=_shown[j]
	if _armed[j]==[_revision,id]:
		_armed.erase(j)
		_callback.call(id)

func _mark(c:Control)->void:
	var ctr:=c.size*.5
	c.draw_arc(ctr,19.,.18*PI,1.88*PI,36,Color(BRASS),1.3,true)
	_flower(c,ctr,15.,maxi(0,index),true)

func _draw_gauge(c:Control)->void:
	var gap:=5.
	var n:=5
	var span:=(c.size.x-(n-1)*gap)/n
	for i:int in n:
		var p:=Rect2((span+gap)*i,6.,span,4.)
		c.draw_rect(p,Color("345845"))
		var f:=clampf(stage*n-i,0.,1.)
		if f>0.:
			p.size.x*=f
			c.draw_rect(p,Color(GOLD if f<1. else SAGE))
	if stage>0. and stage<1.:
		var pos:=Vector2(stage*c.size.x,8.)
		c.draw_circle(pos,5.,Color("193a32"))
		c.draw_circle(pos,3.,Color(GOLD))

func set_view(reading,warning:="",ok:=false)->void:
	if not is_instance_valid(body):return
	title.text=reading.title
	status.text=reading.status
	heading.text=reading.heading
	hint.text=warning if not warning.is_empty() else reading.hint
	hint.add_theme_color_override("font_color",Color(PAPER if warning.is_empty() else SAGE if ok else "ffb686"))
	heading.add_theme_color_override("font_color",Color(reading.tint))
	if absf(stage-reading.meter)>.005 or stage!=reading.meter and reading.meter in [0.,1.]:
		stage=reading.meter
		gauge.queue_redraw()
	if index!=reading.emblem:
		index=reading.emblem
		crest.queue_redraw()
	touch_id=reading.touch_id
	if _visual==reading.buttons:return
	_visual=reading.buttons.duplicate(true)
	_revision+=1
	_armed.clear()
	for k:String in _shown:buttons.erase(k)
	_shown=[]
	primary=""
	secondary=""
	payload={}
	for i:int in 4:
		var b:=slots[i]
		b.visible=i<reading.buttons.size()
		if not b.visible:continue
		var row:Array=reading.buttons[i]
		var id:String=row[0]
		b.name="AMG_"+id
		b.text=row[1]
		b.disabled=not row[4]
		var nav:=id in ["prev","next","tabs"]
		if not b.disabled and not nav:
			if primary.is_empty():primary=id
			elif secondary.is_empty():secondary=id
		b.size_flags_stretch_ratio=.68 if nav else 1.14
		_paint(b,id==primary and not b.disabled and row[2] not in ["align","light","shape"])
		buttons[id]=b
		payload[id]=[row[2],row[3]]
		_shown.append(id)
	if primary.is_empty():primary="next" if buttons.has("next") else "close"

func direct(e:InputEvent)->bool:
	# A touch/drag over the real, framed specimen performs the same one
	# action as a button. It is disarmed if timing or the selected tool changed.
	if not e is InputEventScreenTouch and not e is InputEventMouseButton:return false
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return false
	var finger:int=e.index if e is InputEventScreenTouch else 1000
	if e.pressed:
		if touch_id=="" or _touch!=-1 or not _zone.has_point(e.position):return false
		_touch=finger
		_stamp=str(_revision)+":"+touch_id
		return true
	if _touch!=finger:return false
	_touch=-1
	if _stamp==str(_revision)+":"+touch_id and _zone.grow(18).has_point(e.position):_callback.call(touch_id)
	return true

static func _flower(canvas:Control,p:Vector2,r:float,k:int,seen:bool)->void:
	# Twelve folding silhouettes share the same index as the in-world atlas.
	var count:int=[7,5,8,11,4,6,9,5,7,6,4,8][k]
	var palette:=Color(H.TINT[k]) if seen else Color("47675a")
	for j:int in count:
		var t:=TAU*j/count-.5*PI+.115*k
		var f:=Vector2.from_angle(t)
		var side:=Vector2(-f.y,f.x)
		var length:=r*(1. if j%2==0 else .7+.22*cos(k*2.7))
		var curl:=r*(.09+.13*sin(.68*k))
		var w:=r*(.13+.56/count)
		var a:=p+f*length*.52
		var b:=p+f*length*.8+side*curl*.36
		var tip:=p+f*length+side*curl
		var patch:=PackedVector2Array([p,a+side*w,b+side*w*.67,tip,b-side*w*.54,a-side*w*.7])
		canvas.draw_colored_polygon(patch,palette.lightened(.088*float(j%2)))
		canvas.draw_line(p,a+side*.4,Color("ffe4a3" if seen else "273f39"),.84,true)
	canvas.draw_circle(p,r*.19,Color("ffe2a3" if seen else "263f38"))

func _tile(c:Button,k:int,seen:bool,held:int)->void:
	var ctr:=c.size*.5
	var r:=minf(ctr.x,ctr.y)*.71
	_flower(c,ctr,r,k,seen)
	if held>0:
		var font:=c.get_theme_font("font")
		c.draw_string(font,Vector2(4.,c.size.y-4.),str(held),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(PAPER))

func catalogue(ui,l,selected:int,callback:Callable)->void:
	_callback=callback
	var v:Vector2=ui.get_viewport().get_visible_rect().size
	narrow=v.x<604.
	compact=v.y<515.
	var w:=minf(856.,v.x-18.)
	var h:=minf(512.,v.y-20.)
	ui.overlay.get_child(0).modulate.a=.65
	ui.window.hide()
	main=ui.area(ui.overlay)
	main.name="AmberCatalogue"
	body=_card(ui,main,"d6b77ec2")
	ui.pin(body,.5,.5,-w*.5,-h*.5,w,h)
	var board:Control=ui.area(body)
	var pad:=15. if compact or narrow else 22.
	var width:=w-2.*pad
	var bh:=46. if compact else 51.
	var back:=_fixed(ui,board,"back","Назад",int(bh))
	ui.pin(back,1.,0.,-pad-87,pad,86.,bh)
	var text:=_text(ui,board,"Атлас сада",20 if compact or narrow else 26,PAPER)
	ui.pin(text,0.,0.,pad,pad-4.,width-93.,bh*.62)
	var discovered:=0
	var crosses:=0
	for k:int in 12:
		if l.known(k):discovered+=1
		if l.state.crosses[k]:crosses+=1
	var counts:=_text(ui,board,"%d/12 видов  ·  %d/6 пар"%[discovered,crosses],14,SAGE)
	ui.pin(counts,0.,0.,pad,pad+bh*.55,width-93.,bh*.48)
	var cols:=4 if narrow else 3
	var gap:=6.
	var y0:=pad+bh+13.
	var field_w:=width if narrow else minf(width*.39,290.)
	var full_h:=minf(h*.365,221.) if narrow else h-y0-pad
	var sx:=(field_w-gap*(cols-1))/cols
	var rows:=int(12/cols)
	var sy:=(full_h-gap*(rows-1))/rows
	for k:int in 12:
		var b:=_fixed(ui,board,"kind"+str(k),"",42)
		b.tooltip_text=H.NAMES[k] if l.known(k) else "Не открыто"
		b.draw.connect(_tile.bind(b,k,l.known(k),int(l.state.seeds[k])))
		ui.pin(b,0,0,pad+(k%cols)*(sx+gap),y0+int(k/cols)*(sy+gap),sx,sy)
		book_tiles.append(b)
	var x0:=pad if narrow else field_w+pad+20.
	var y1:=y0+full_h+8. if narrow else y0
	var tw:=w-pad-x0
	var name_h:=28. if compact or narrow else 36.
	book_title=_text(ui,board,"",16 if compact or narrow else 21,GOLD)
	ui.pin(book_title,0,0,x0,y1,tw,name_h)
	var scroll:=ScrollContainer.new()
	board.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	ui.pin(scroll,0,0,x0,y1+name_h+2.,tw,h-y1-name_h-2.-pad)
	book_lines=_text(ui,scroll,"",14 if compact or narrow else 17,PAPER,true)
	book_lines.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	book_lines.clip_text=false
	book_lines.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	book_lines.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	book_lines.add_theme_constant_override("line_spacing",3)
	select(l,selected)

func select(l,k:int)->void:
	index=clampi(k,0,11)
	var d:Dictionary=l.state
	var g=l.app.g
	for i:int in 12:
		var b:=book_tiles[i]
		b.get_theme_stylebox("normal").border_color=Color(GOLD if i==index else "4a7562")
		b.get_theme_stylebox("normal").bg_color=Color("5d5839" if i==index else "1b4137")
	if not l.known(index):
		book_title.text="Неизвестный вид  ·  %02d"%(index+1)
		var path:=H.source(index)
		if H.PARENTS.has(index):path+="\nПопробуйте пару: "+H.pair_label(index)+"."
		if H.TOOL[index]:path+="\nОсобая линза находится в лаборатории под куполом."
		book_lines.text=path+"\n\nСемена видны в чашах под большими цветами. Справа за мостиком найдите Листовую станцию. Сначала откройте ложе, затем положите семя.\n\nЛинза задаёт свет без ожидания. Цветок остаётся открытым, пока вы выбираете пару."
	else:
		var item:Dictionary=g.items[H.SKU[index]]
		book_title.text=H.NAMES[index]
		var path:="Роща · за шлюзом" if index in [8,11] else H.source(index)
		if H.PARENTS.has(index):
			path=H.pair_label(index)+" · новых семян: %d"%d.crosses[index]
			if index in [8,11]:path+=". Есть в роще за шлюзом."
		var text:="%s · %s\n%s\n%s\n\n%s\n"%[g.RARITY[H.rarity(index)],H.FORM[index],H.TALE[index],path,H.LENS[H.LIGHT[index]]+" · до урожая %.1f с без пауз."%(H.RATE[index]*5.1)]
		text+="Узелок тени, затем искра. " if H.KNOT[index] else "Вложите искру в бутон. "
		text+="Пара: "+H.partners(index)+"." if not H.matches(index).is_empty() else "Конечная форма."
		if H.TOOL[index]:text+=" Нужна двойная призма."
		text+="\n\nСобрано урожаев: %d. В футляре: %d. В архиве: %d."%[d.grown[index],d.seeds[index],d.stored[index]]
		text+="\n%s × 1 · %d р."%[item.name,g.price(H.SKU[index])]
		if H.RESIN[index]>=0:text+=" Или "+str(H.RESIN_NAMES[H.RESIN[index]]).to_lower()+"."
		book_lines.text=text
	(book_lines.get_parent() as ScrollContainer).scroll_vertical=0

func dispose()->void:
	if is_instance_valid(main) and not main.is_queued_for_deletion():
		main.hide()
		main.queue_free()
	buttons.clear()
	_callback=Callable()
