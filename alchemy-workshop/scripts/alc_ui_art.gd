extends Control
## Canvas-only brass & enamel drawing kit. Loaded with the Lumoria station,
## never by the title screen. All coordinates below are safe-area design units.
const INK := Color("082823")
const INSET := Color("082c2a")
const PAPER := Color("fff3d8")
const PALE := Color("c2dcd1")
const SILVER := Color("91b9ae")
const JADE := Color("81f6c8")
const TEAL := Color("307967")
const BRASS := Color("edb866")
const HONEY := Color("ffdb8b")
const CORAL := Color("ffab86")
const MIST := Color("8eddea")
const BORDER := Color("88c6a84f")
const GLASS := Color("092623ed")
const TRANSPARENT := Color(0,0,0,0)
const MID := HORIZONTAL_ALIGNMENT_CENTER
const END := HORIZONTAL_ALIGNMENT_RIGHT
var _styles: Dictionary = {}
var _semibold: FontVariation
var zones: Dictionary = {}     # Hit rects in local coordinates; same for touch and mouse.
var captions: Dictionary = {}
var styles: Dictionary = {}
var key_focus := ""
var hover := ""
var down := ""
var compact := false
var narrow := false
var row_h := 48.0
var ft := 16
var gap := 8.0
var anim := 0.0
var quiet := false

func _font(heavy:bool) -> Font:
	if not heavy: return get_theme_default_font()
	if _semibold == null:
		_semibold = FontVariation.new()
		_semibold.base_font = get_theme_default_font()
		_semibold.variation_embolden = 0.62
	return _semibold

func _box(r:Rect2, fill:Color, edge:=TRANSPARENT, radius:=9, shadow:=false) -> void:
	if not r.has_area(): return
	var id := hash([fill,edge,radius,shadow])
	var b: StyleBoxFlat = _styles.get(id)
	if b == null:
		b = StyleBoxFlat.new()
		b.bg_color = fill
		b.border_color = edge
		b.set_corner_radius_all(radius)
		b.set_border_width_all(0 if edge.a == 0 else 1)
		b.corner_detail = 6
		if shadow:
			b.shadow_size = 8
			b.shadow_color = Color("02121163")
			b.shadow_offset = Vector2(1,3)
		# Never retain a palette of interpolated liquid colours.
		if _styles.size() < 140: _styles[id] = b
	draw_style_box(b, r)

func _txt(r:Rect2, text:String, px:int, tint:=PAPER, align:=HORIZONTAL_ALIGNMENT_LEFT, bold:=false, lower:=0) -> void:
	if text.is_empty() or not r.has_area(): return
	var f := _font(bold)
	var limit := maxi(10,px-2) if lower == 0 else lower
	while px > limit and f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > r.size.x:
		px -= 1
	var baseline := r.get_center().y + (f.get_ascent(px)-f.get_descent(px))*0.5
	draw_string(f,Vector2(r.position.x,baseline).round(),text,align,floorf(r.size.x),px,tint,3,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,1.75 if compact else 2.0)

func _para(r:Rect2, text:String, px:int, tint:=PALE, align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if not r.has_area() or text.is_empty(): return
	var f := _font(false)
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	while px > 11 and f.get_multiline_string_size(text,align,r.size.x,px,-1,flags).y > r.size.y+1:
		px -= 1
	var ht := f.get_multiline_string_size(text,align,r.size.x,px,-1,flags).y
	var pos := Vector2(r.position.x,r.position.y+maxf(0,(r.size.y-ht)*0.5)+f.get_ascent(px))
	draw_multiline_string(f,pos.round(),text,align,floorf(r.size.x),px,maxi(1,floori((r.size.y+1)/f.get_height(px))),tint,flags,3,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,1.75 if compact else 2.0)

func _poly(points:Array, c:Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),c)

func _star(at:Vector2, reach:float, c:Color) -> void:
	var a: Array = []
	for i in 8:
		a.append(at + Vector2.UP.rotated(float(i)*PI/4.0) * (reach if i%2==0 else reach*0.26))
	_poly(a,c)

func _gem(at:Vector2, reach:float, c:Color) -> void:
	_poly([at+Vector2(-reach,0),at+Vector2(0,-reach),at+Vector2(reach,0),at+Vector2(0,reach)],c)

func _bar(r:Rect2, value:float, c:Color, low:=-1.0, high:=-1.0) -> void:
	_box(r,Color("031917"),Color("c5f8e71f"),5)
	if low >= 0:
		var start := clampf(low,0,1)
		var stop := clampf(high,0,1)
		_box(Rect2(r.position+Vector2(start*r.size.x,-2),Vector2(r.size.x*(stop-start),r.size.y+4)),Color("81f6c84f"),Color("81f6c899"),3)
	if value <= 0.0: return
	var fill := r.grow(-1.0)
	fill.size.x *= clampf(value,0,1)
	_box(fill,c,TRANSPARENT,3)

func _area(id:String, r:Rect2, label:String, kind:="tap", enabled:=true) -> void:
	if not enabled: return
	if zones.has(id): id+=":footer"
	zones[id] = r
	captions[id] = label
	styles[id] = kind
	if id==key_focus: _box(r.grow(2),TRANSPARENT,HONEY,9)

func _btn(id:String, r:Rect2, label:String, design:="normal", enabled:=true, kind:="tap", px:=0, percent:=-1.0) -> void:
	var color := PAPER
	var bg := Color("183f39")
	var edge := BORDER
	match design:
		"main": bg=JADE; edge=Color("b8ffe6"); color=INK
		"gold": bg=HONEY; edge=Color("ffe5a7"); color=INK
		"on": bg=Color("215645"); edge=JADE; color=JADE
		"quiet": bg=Color("0c302bd4"); edge=BORDER; color=PALE
		"warn": bg=Color("472e28"); edge=Color("c5805c"); color=CORAL
		"ghost": bg=TRANSPARENT; edge=TRANSPARENT; color=SILVER
	if not enabled: bg=Color("102f2d"); color=Color("86a39a"); edge=Color("91b9ae30")
	elif down==id: bg=bg.darkened(0.13); edge=HONEY
	elif hover==id: bg=bg.lightened(0.09); edge=JADE
	_box(r,bg,edge,8)
	if percent > 0.0:
		var band := r.grow(-3)
		band.size.x *= clampf(percent,0.0,1.0)
		_box(band,Color("edb86657") if design!="main" else Color("ffffff59"),TRANSPARENT,6)
	_area(id,r,label,kind,enabled)
	if label=="×":
		for sign_ in [-1,1]:
			var d := Vector2(6.6,6.6*sign_)
			draw_line(r.get_center()-d,r.get_center()+d,color,2.1,true)
	elif label in ["‹","›"]:
		var x := 1.0 if label=="›" else -1.0
		draw_polyline(PackedVector2Array([r.get_center()+Vector2(-x*3,-7),r.get_center()+Vector2(4*x,0),r.get_center()+Vector2(-x*3,7)]),color,2.0,true)
	else:
		_txt(r.grow(-4),label,px if px>0 else ft,color,MID,design in ["gold","main","on"],11)

func _frame(r:Rect2, etched:=true) -> void:
	_box(r,GLASS,Color("d4b37bba"),13,true)
	if not etched: return
	var x := r.get_center().x
	var y := r.position.y+1
	for d in [-1,1]:
		var start := Vector2(x+10*d,y)
		draw_line(start,start+Vector2(d*minf(72,r.size.x*0.25),0),Color("eac37eb0"),1.1,true)
		_gem(start,1.7,BRASS)
	_gem(Vector2(x,y+0.8),4.4,HONEY)

func _leaf(at:Vector2, length:float, angle:float, c:Color) -> void:
	var v := Vector2.UP.rotated(angle)*length
	var n := Vector2(v.y,-v.x)
	_poly([at,at+v*0.38+n*0.23,at+v*0.69+n*0.18,at+v,at+v*0.62-n*0.18,at+v*0.28-n*0.16],c)
	draw_line(at,at+v*0.73,c.lightened(0.31),maxf(0.8,length*0.048),true)

func _sprig(at:Vector2, rad:float, tint:Color, style:int) -> void:
	var stem := Vector2(0.38,-0.86)*rad
	var root := at-stem*0.77
	draw_line(root,at+stem,tint,1.5,true)
	for j in 3:
		_leaf(root+stem*(0.23+j*0.42),rad*(0.81-j*0.11),-0.65+0.14*j,tint)
		_leaf(root+stem*(0.31+j*0.42),rad*(0.77-j*0.12),1.22-0.1*j,tint.darkened(0.2))
	if style%3==0:
		for j in 3: draw_circle(at+stem*0.84+Vector2.UP.rotated(j*2.094)*rad*0.21,rad*0.18,HONEY,true,-1,true)
	elif style%3==1:
		_star(at+stem,rad*0.39,HONEY)
	else: _leaf(at+stem*0.87,rad*0.47,0.31,tint)

func _vial(at:Vector2, h:float, tint:Color, form:int, fill:=0.76, glints:=true) -> void:
	# Hand-built glass cross-section. Liquid is clipped analytically to the
	# silhouette, so half-filled vials do not spill past their shoulders.
	var profiles := [
		[Vector2(0.11,-0.33),Vector2(0.11,-0.18),Vector2(0.235,-0.12),Vector2(0.315,-0.015),Vector2(0.336,0.13),Vector2(0.305,0.25),Vector2(0.249,0.35),Vector2(0.137,0.435)],
		[Vector2(0.09,-0.33),Vector2(0.09,-0.17),Vector2(0.22,0.04),Vector2(0.30,0.23),Vector2(0.282,0.33),Vector2(0.19,0.43)],
		[Vector2(0.108,-0.33),Vector2(0.108,-0.246),Vector2(0.184,-0.17),Vector2(0.184,0.33),Vector2(0.14,0.42)],
		[Vector2(0.107,-0.33),Vector2(0.107,-0.21),Vector2(0.255,-0.075),Vector2(0.255,0.29),Vector2(0.145,0.43)],
		[Vector2(0.043,-0.39),Vector2(0.065,-0.21),Vector2(0.126,-0.11),Vector2(0.126,0.35),Vector2(0.088,0.43)]
	]
	var section: Array = profiles[clampi(form,0,4)]
	var shell: Array = []
	var liquid: Array = []
	var level := lerpf(0.434,-0.219,clampf(fill,0,1))
	for sign_ in [1.0,-1.0]:
		var wall: Array = []
		var fluid: Array = []
		var prev: Vector2 = section[0]
		for v: Vector2 in section:
			wall.append(at+Vector2(v.x*sign_,v.y)*h)
			if v.y > level and prev.y <= level:
				var interp := prev.lerp(v,(level-prev.y)/(v.y-prev.y))
				fluid.append(at+Vector2(interp.x*sign_*0.92,level)*h)
			if v.y > level: fluid.append(at+Vector2(v.x*sign_*0.92,v.y)*h)
			prev=v
		if sign_<0: wall.reverse(); fluid.reverse()
		shell.append_array(wall)
		liquid.append_array(fluid)
	_poly(shell,Color("3b635f"))
	if fill>0.01 and liquid.size()>=4:
		_poly(liquid,tint.darkened(0.19))
		draw_line(liquid[0],liquid[-1],tint.lightened(0.35),maxf(1.0,0.024*h),true)
		if fill>0.38:
			draw_circle(at+Vector2(0.041,0.247)*h,h*0.037,tint,true,-1,true)
			draw_circle(at+Vector2(-0.02,0.12)*h,h*0.019,tint.lightened(0.53),true,-1,true)
	shell.append(shell[0])
	draw_polyline(PackedVector2Array(shell),Color("d8fff1"),maxf(1,h*0.018),true)
	var neck:float=section[0].x
	var lip:float=section[0].y
	var stopper := Rect2(at+Vector2(-neck,lip-0.109)*h,Vector2(neck*2,0.11)*h)
	_box(stopper,BRASS,TRANSPARENT,2)
	draw_line(at+Vector2(-neck-0.045,lip)*h,at+Vector2(neck+0.045,lip)*h,HONEY,maxf(1.5,h*0.048),true)
	var w:float=section[-2].x
	draw_line(at+Vector2(-w*0.7,0.13)*h,at+Vector2(-w*0.68,0.28)*h,Color("fffdefcc"),maxf(1,h*0.033),true)
	if glints:
		_star(at+Vector2(0.27,-0.22)*h,h*0.079,HONEY)
		_star(at+Vector2(-0.29,-0.34)*h,h*0.042,JADE)

func _vortex(o:Vector2, rad:float, tint:Color, angle:float, turn:int, progress:float) -> void:
	draw_circle(o,rad,Color("061c1a"),true,-1,true)
	draw_arc(o,rad,0,TAU,64,Color("b3955c"),2,true)
	for j in 36:
		var vec := Vector2.UP.rotated(j*TAU/36.0)
		draw_line(o+vec*rad*0.96,o+vec*rad*(0.85 if j%3==0 else 0.91),HONEY if j%3==0 else TEAL,1.1,true)
	for j in 5: draw_circle(o,rad*(0.807-0.138*j),tint.darkened(0.58+0.049*j),true,-1,true)
	for n in 3:
		var pts := PackedVector2Array()
		for j in 22:
			var f := j/21.0
			pts.append(o+Vector2.RIGHT.rotated(angle+n*TAU/3.0+f*2.82)*rad*(0.08+f*0.64))
		draw_polyline(pts,Color(tint.lightened(0.15),0.73),maxf(1.25,rad*0.035),true)
	for k in 6:
		var dir:=Vector2.UP.rotated(angle*0.81+1.57*k+0.15)
		draw_circle(o+dir*rad*(0.69-k*0.066),rad*(0.02+k%3*0.01),Color("f7ffe5d4"),true,-1,true)
	if turn!=0:
		var t:=Vector2.UP.rotated(angle)
		var tip:=o+t*rad*0.8
		_poly([tip+t.orthogonal()*turn*rad*0.10,tip+t*rad*0.07-t.orthogonal()*turn*rad*0.07,tip-t*rad*0.07-t.orthogonal()*turn*rad*0.07],PAPER)
	if progress>0.0: draw_arc(o,rad+3,-PI*0.5,-PI*0.5+TAU*progress,64,JADE,3,true)

func _scale_pan(o:Vector2, rad:float, tilt:float, highlight:bool) -> void:
	var c:=JADE if highlight else BRASS
	var top:=o+Vector2.UP*rad*0.64
	draw_line(top,o+Vector2.DOWN*rad*0.65,c,2.7,true)
	draw_line(o+Vector2(-0.35,0.65)*rad,o+Vector2(0.35,0.65)*rad,c,3.8,true)
	var beam:=Vector2.RIGHT.rotated(tilt)*rad*0.7
	draw_line(top-beam,top+beam,c,2.25,true)
	_gem(top,rad*0.11,HONEY)
	for sign_ in [1.0,-1.0]:
		var p:Vector2=top+beam*sign_
		var pan:=p+Vector2.DOWN*rad*0.68
		for side in [-1.0,1.0]: draw_line(p,pan+Vector2(side*rad*0.34,0),c,1.1,true)
		draw_arc(pan,rad*0.34,0,PI,25,c,2.2,true)
		draw_line(pan-Vector2.RIGHT*rad*0.34,pan+Vector2.RIGHT*rad*0.34,HONEY,1.6,true)
