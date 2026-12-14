extends Node3D

## Кубариум · 2.6.0. Two independent field activities. No inventory surrogate,
## no player gravity changes, no prices and no synthetic mining rewards.
const KEY := "cub_resonance_26"
const PRIZE := "k3"
const DAYS := 2
const LO := 160
const HI := 320
const STEP := 20
const DEFAULT := 240
const ACTIONS := ["cub:tune_down","cub:lift","cub:tune_up"]
const SPOT := Vector2(-16.4,1.30)
const CAB := Transform3D(Basis(Vector3(1.,0.,0.),Vector3(0.,.883269,-.468859),Vector3(0.,.468859,.883269)),Vector3(0,.725,.263))
const U := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const AMBER := Color("ffcd77")
const CYAN := Color("96edf6")
const OK := Color("8affe3")
const BAD := Color("ff9f72")
const PAINT := preload("res://scripts/cub_game_finish.gdshader")
const VOICES := preload("res://scripts/cub_game_audio.gd")
const SCALE := preload("res://scripts/recon/mech_2.gd")
const MODELS := "res://scripts/cub_game_models.bin"
static var _stored:WeakRef

## The cache lives only while an ore outcrop or the current field needs it.
## Generation, normal calculation and LOD selection are all offline.
class Kit extends RefCounted:
	var raw:Dictionary={}
	var meshes:Dictionary={}
	var paints:Array[ShaderMaterial]=[]

	func read() -> void:
		var file:=FileAccess.open(MODELS,FileAccess.READ)
		if not file or file.get_buffer(4).get_string_from_ascii()!="GF26":return
		var length:=file.get_32()
		if length<1 or length>6000000:return
		var source:=file.get_buffer(file.get_length()-8)
		file.close()
		var value:Variant=bytes_to_var(source.decompress(length,FileAccess.COMPRESSION_DEFLATE))
		if value is Dictionary: raw=value
		for i in 2:
			var paint:=ShaderMaterial.new()
			paint.resource_name=["Cubarium / hot rivets","Cubarium / field samples"][i]
			paint.shader=PAINT
			paint.set_shader_parameter(&"fibres",load("res://assets/goods/craft_grain.png"))
			paint.set_shader_parameter(&"field_find",i==1)
			paints.append(paint)

	func mesh(id:String) -> ArrayMesh:
		if meshes.has(id):return meshes[id]
		if not raw.has(id):return null
		var a:Array=raw[id]
		var out:=[]
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX]=a[0]
		out[Mesh.ARRAY_NORMAL]=a[1]
		out[Mesh.ARRAY_COLOR]=a[2]
		out[Mesh.ARRAY_TEX_UV]=a[3]
		out[Mesh.ARRAY_INDEX]=a[4]
		var lod:={}
		if a[5].size()<a[4].size() and a[5].size()>0:lod[.016]=a[5]
		var result:=ArrayMesh.new()
		result.resource_name=id
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],lod)
		raw.erase(id)
		meshes[id]=result
		return result

	func add(parent:Node3D,id:String,p:=Vector3.ZERO) -> MeshInstance3D:
		var m:=MeshInstance3D.new()
		m.name=id
		m.mesh=mesh(id)
		m.position=p
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not paints.is_empty():m.material_override=paints[0]
		parent.add_child(m)
		return m

	func coat(product:Node3D,q:int) -> void:
		for m in product.get_children():
			if m is MeshInstance3D:
				if paints.size()>1:m.material_override=paints[1]
				m.lod_bias=1.6 if q>0 else .76

static func _kit() -> Kit:
	if _stored:
		var live:=_stored.get_ref() as Kit
		if live:return live
	var kit:=Kit.new()
	kit.read()
	_stored=weakref(kit)
	return kit

static func deposit(a,parent:Node3D,key:String,rarity:int,quality:int) -> void:
	var kit:=_kit()
	parent.set_meta(&"cub_ore_kit",kit)
	var id:=clampi(int(key.substr(1)),0,11)
	var bed:=kit.add(parent,"cradle_"+str(id))
	bed.lod_bias=1.0 if quality>0 else .46
	var facing:=clampf(-parent.position.x*.081,-.92,.92)+.14*sin(parent.position.z)
	bed.rotation.y=facing
	var sample:Node3D=a.product(parent,Vector3.ZERO,key,2.81)
	sample.name="Find_"+key
	sample.rotation.y=facing
	sample.set_meta(&"rarity",rarity)
	# Sit each SKU's actual mesh on the metal lip, including the inverted teardrop.
	var bottom:=INF
	for piece in sample.get_children():
		if piece is MeshInstance3D and piece.mesh:
			var bounds:AABB=piece.transform*piece.mesh.get_aabb()
			bottom=minf(bottom,bounds.position.y)
	sample.position.y=.305+.022*float(id%4)-(.0 if is_inf(bottom) else bottom*sample.scale.y)-.007
	kit.coat(sample,quality)

static func attach(app,root:Node3D,q:int) -> void:
	if root.has_node("FieldWorks") or int(app.s.world)!=2:return
	var stage=new()
	stage.name="FieldWorks"
	root.add_child(stage)
	stage.install(app,q)

static func quality(app,root:Node3D,q:int) -> void:
	var stage=root.get_node_or_null("FieldWorks")
	if stage:stage.adjust(q)
	if not is_instance_valid(app.world):return
	for d:Dictionary in app.world.deposits.values():
		var parent:=d.node as Node3D
		if not is_instance_valid(parent):continue
		for child in parent.get_children():
			if child is MeshInstance3D and child.name.begins_with("cradle_"):
				child.lod_bias=.46 if q==0 else 1.
			elif child.name.begins_with("Find_"):
				for piece in child.get_children():
					if piece is MeshInstance3D:piece.lod_bias=1.6 if q>0 else .76

static func _find(app):
	if not is_instance_valid(app.level) or int(app.s.world)!=2:return null
	return app.level.get_node_or_null("Cubarium26/FieldWorks")

static func prompt(app,key:String) -> String:
	if key not in ACTIONS:return ""
	var stage=_find(app)
	return stage.hint(key) if stage else ""

static func activate(app,key:String) -> void:
	if key not in ACTIONS or not app.active():return
	var stage=_find(app)
	if stage:stage.use(key)

var game
var field
var kit:Kit
var sound:Node3D
var rec:Dictionary
var fast:=false
var tuner:Node3D
var jewel:Node3D
var panel:Label3D
var words:Label3D
var bars:Array[MeshInstance3D]=[]
var dial:Node3D
var destination:Node3D
var shards:Array[Node3D]=[]
var halos:Array[Node3D]=[]
var bin_pile:MultiMeshInstance3D
var pointer:Node3D
var readout:Label3D
var state_line:Label3D
var packet:Node3D
var moving:=0.
var travel:=Vector3.ZERO
var basin:=Vector3(15.90,.102,4.)
var stroke:=0.
var pressed:=0
var lift:=0.
var age:=0.
var next_scan:=0.
var last_scale:=-2
var last_tune:=""
var parts:Array[GeometryInstance3D]=[]

func install(app,q:int) -> void:
	game=app
	field=app.recon_activity
	kit=_kit()
	fast=q==0
	_read_record()
	_resonator()
	if is_instance_valid(field):
		_balance()
		field.action_feedback.connect(_changed)
	sound=VOICES.new()
	sound.name="LocalVoices"
	add_child(sound)
	sound.device_seat=tuner.global_position+U
	adjust(q)
	lift=1. if rec.ready else 0.
	_display()
	_pose(0.)

func adjust(q:int) -> void:
	fast=q==0
	sound.fast=fast
	for m:GeometryInstance3D in parts:
		m.lod_bias=.52 if fast else 1.0
		m.visibility_range_end=23. if fast else 43.
	for i in shards.size():shards[i].visible=rec.ready and (i<3 or not fast)
	for i in halos.size():halos[i].visible=rec.ready and (i==0 or not fast)
	kit.coat(jewel,q)

func _read_record() -> void:
	if not game.s.get("world_contracts_v1") is Dictionary:game.s["world_contracts_v1"]={}
	var records:Dictionary=game.s["world_contracts_v1"]
	rec=records[KEY] if records.get(KEY) is Dictionary else {}
	records[KEY]=rec
	if not rec.get("day") is int:rec.day=0
	if not rec.get("hz") is int or rec.hz<LO or rec.hz>HI or rec.hz%STEP!=0:rec.hz=DEFAULT
	rec.claimed=rec.get("claimed",false)==true and rec.day>0
	rec.ready=rec.get("ready",false)==true and not rec.claimed and rec.hz==_goal()
	_renew()

func _goal() -> int:
	# Two or three detents from neutral. Stable across save / load and quality.
	return [180,280,200,300][posmod(int(game.s.seed)+int(rec.day)*3,4)]

func _renew() -> void:
	if rec.claimed and int(game.g.day())-int(rec.day)>=DAYS:
		rec.claimed=false
		rec.ready=false
		rec.hz=DEFAULT
		lift=0.

func hint(key:String) -> String:
	_renew()
	if rec.claimed:return "Новая проба: день %d" % (int(rec.day)+DAYS)
	if rec.ready:
		if key!="cub:lift":return "Камень в центре"
		if lift<.98:return "Подъём камня"
		return "Забрать камень"
	if key=="cub:lift":
		if rec.hz==_goal():return "Поднять камень"
		return "Нужно %d Гц" % _goal()
	var delta:=STEP if key=="cub:tune_up" else -STEP
	if int(rec.hz)+delta<LO or int(rec.hz)+delta>HI:return "Предел шкалы"
	return "%s20 Гц · %d / %d" % ["+" if delta>0 else "−",rec.hz,_goal()]

func use(key:String) -> void:
	_renew()
	if rec.claimed:
		game.toast("Проба взята · следующая на %d-й день" % (int(rec.day)+DAYS))
		return
	if rec.ready:
		if key!="cub:lift":
			game.toast("Камень поднят · заберите его в центре")
			return
		if lift<.98:return
		if not game.g.items.has(PRIZE) or int(game.g.items[PRIZE].origin)!=2:return
		if not game.g.take(PRIZE,1):
			game.toast("Нет места в рюкзаке · камень останется в поле")
			return
		rec.claimed=true
		rec.ready=false
		rec.day=game.g.day()
		game.sound.play("pick")
		game.toast("В рюкзаке · "+str(game.g.items[PRIZE].name)+" ×1")
	elif key=="cub:lift":
		if rec.hz!=_goal():
			game.toast("Геода: %d Гц · нажимайте %s" % [_goal(),"+" if rec.hz<_goal() else "−"])
			sound.strike(game,1,float(_goal())/DEFAULT)
			return
		rec.ready=true
		lift=0.
		sound.strike(game,2)
	else:
		var delta:=STEP if key=="cub:tune_up" else -STEP
		var hz:=clampi(int(rec.hz)+delta,LO,HI)
		if hz==rec.hz:
			game.toast("Достигнут предел шкалы")
			return
		rec.hz=hz
		pressed=1 if delta>0 else 0
		stroke=.16
		sound.strike(game,1,float(hz)/DEFAULT)
		if hz==_goal():game.toast("Резонанс! Нажмите центр, чтобы поднять камень")
	_display()
	_pose(0.)
	game.save_game()

func _letter(parent:Node3D,p:Vector3,txt:String,px:float,ink:Color,range_m:=7.0) -> Label3D:
	var l:=Label3D.new()
	l.text=txt
	l.font_size=42
	l.pixel_size=px
	l.modulate=ink
	l.position=p
	l.outline_size=0
	l.double_sided=false
	l.visibility_range_end=range_m
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(l)
	return l

func _resonator() -> void:
	tuner=Node3D.new()
	tuner.name="GeodeResonator"
	tuner.position=game.world.at(SPOT.x,SPOT.y)
	tuner.rotation.y=.96
	add_child(tuner)
	parts.append(kit.add(tuner,"resonator"))
	var tilted:=Node3D.new()
	tilted.name="FrequencyScale"
	tuner.add_child(tilted)
	tilted.transform=CAB
	panel=_letter(tilted,Vector3(0,.071,.091),"",.00187,CYAN)
	words=_letter(tilted,Vector3(0,-.013,.091),"",.00131,AMBER)
	dial=kit.add(tilted,"tuner",Vector3(0,-.096,.103))
	destination=kit.add(tilted,"goal",Vector3(0,-.065,.104))
	for i in 2:
		var sign_x:float=-.551 if i==0 else .551
		bars.append(kit.add(tilted,"minus" if i==0 else "plus",Vector3(sign_x,0,.131)))
		var hit:StaticBody3D=game.a.solid(tuner,Vector3(sign_x,.816,.187),Vector3(.409,.635,.55),ACTIONS[i*2],true)
		hit.name="TuneDown" if i==0 else "TuneUp"
	var lift_hit:StaticBody3D=game.a.solid(tuner,Vector3(0,1.08,.007),Vector3(.682,1.161,.768),ACTIONS[1],true)
	lift_hit.name="Lift"
	# Base is walk-around solid, but the action volumes above remain on layer two.
	var base:StaticBody3D=game.a.solid(tuner,Vector3(0,.24,-.042),Vector3(1.331,.47,.503))
	base.name="ConsoleFoot"
	jewel=game.a.product(tuner,Vector3(0,.921,-.084),PRIZE,1.61)
	jewel.name="ReverseFallSample"
	for i in 7:shards.append(kit.add(tuner,"flint"))
	for i in 2:halos.append(kit.add(tuner,"flux"))
	var title:=_letter(tuner,Vector3(0,1.578,-.036),"Резонатор геоды",.00193,Color("ffedcd"),8.65)
	title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	title.visibility_range_begin=2.86
	title.outline_size=6
	title.outline_modulate=Color("21182e")

func _balance() -> void:
	# Leave the contract's four owned targets, materials, text anchors, event
	# signal, interaction range and floor settling alone. Only replace art.
	for id:String in ["__guide","scoop","tray","scale"]:
		if not field.sites.has(id):continue
		var e:Dictionary=field.sites[id]
		var parent:Node3D=e.body.get_parent()
		for old:Node in parent.get_children():
			if old is MeshInstance3D:old.free()
		var mount:=Node3D.new()
		parent.add_child(mount)
		mount.name="SurveyEquipment"
		var label:Label3D=e.label
		label.font_size=36
		label.pixel_size=.00234
		label.outline_size=6
		label.outline_modulate=Color("20192a")
		label.visibility_range_end=8.65
		var pilot:=Vector3(.277,.821,.287)
		match id:
			"__guide":
				mount.rotation.y=-.587
				label.position.y=1.309
				parts.append(kit.add(mount,"journal"))
				pilot=Vector3(.412,.91,.251)
			"scoop","tray":
				mount.rotation.y=-1.945 if id=="scoop" else -1.20
				label.position.y=1.422 if id=="scoop" else 1.316
				label.visibility_range_begin=2.24
				parts.append(kit.add(mount,"hopper_0" if id=="scoop" else "hopper_1"))
				_letter(mount,Vector3(0,.708,.398),"+7 кг" if id=="scoop" else "+4 кг",.00233,AMBER if id=="scoop" else CYAN)
				pilot=Vector3(0,.24,.279)
			"scale":
				mount.rotation.y=-PI*.5
				parts.append(kit.add(mount,"scale"))
				readout=_letter(mount,Vector3(0,1.349,-.173),"",.00235,CYAN)
				state_line=_letter(mount,Vector3(0,1.229,-.173),"",.00160,AMBER)
				pointer=kit.add(mount,"needle",Vector3(0,.37,.45))
				label.position.y=1.686
				label.visibility_range_begin=4.23
				pilot=Vector3(.406,1.307,-.164)
				_pile(mount)
		var lens:=kit.add(mount,"lamp",pilot)
		lens.material_override=e.mat
		lens.visibility_range_end=7.65
		e.mesh=lens
	parts.append(kit.add(self,"manifold"))
	packet=kit.add(self,"pulse")
	packet.visible=false
	_mass_display()

func _pile(mount:Node3D) -> void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=kit.mesh("nugget")
	mm.instance_count=22
	mm.visible_instance_count=0
	# Fill from the bottom out. The 22nd stone sits on the crown.
	for i in 22:
		var az:=i*2.39996323
		var level:int=0 if i<12 else 1 if i<19 else 2 if i<21 else 3
		var r:=.292*sqrt((i+.4)/12.) if level==0 else .211*sqrt((i-11.8)/7.) if level==1 else .068 if level==2 else 0.
		var p:=Vector3(sin(az)*r,.766+.087*level+.006*sin(az),cos(az)*r)
		mm.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(.19*cos(az),az,.27*sin(az))),p))
	bin_pile=MultiMeshInstance3D.new()
	mount.add_child(bin_pile)
	bin_pile.name="ActualLoad"
	bin_pile.multimesh=mm
	bin_pile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not kit.paints.is_empty():bin_pile.material_override=kit.paints[0]
	bin_pile.visibility_range_end=17.

func _changed(id:String,finished:bool) -> void:
	var kg:int=SCALE._mass(field.state)
	if id in ["scoop","tray"] and kg!=last_scale and not finished:
		travel=field.sites[id].body.get_parent().global_position+U*.105
		moving=.34
		packet.visible=true
		sound.strike(game,3,1.10 if id=="tray" else .93)
	_mass_display()

func _mass_display() -> void:
	if not is_instance_valid(bin_pile) or not is_instance_valid(field):return
	var claimed:bool=field.rec.get("claimed",false)
	var ready:bool=field.rec.get("ready",false) and not claimed
	var kg:int=0 if claimed else SCALE._mass(field.state)
	var stamp:=kg+(30 if ready else 60 if claimed else 0)
	if stamp==last_scale:return
	last_scale=stamp
	bin_pile.multimesh.visible_instance_count=kg
	pointer.rotation.z=lerpf(1.95,-1.95,kg/22.)
	readout.text="%02d / 22 кг" % kg
	var possible:bool=SCALE._can_fill(22-kg)
	readout.modulate=CYAN if kg==0 else OK if kg==22 else AMBER if possible else BAD
	state_line.modulate=AMBER if kg<22 and possible else readout.modulate
	if claimed:
		state_line.text="ПРОБА ВЗЯТА"
	elif ready:state_line.text="ЗАБРАТЬ ПРОБУ"
	elif kg==22:state_line.text="ПРИНЯТЬ ГРУЗ"
	elif not possible:state_line.text="НУЖЕН СБРОС"
	else:state_line.text="ДОБАВЬТЕ %d КГ" % (22-kg)

func _display() -> void:
	_renew()
	var stamp:="%d:%d:%s:%s"%[rec.hz,_goal(),rec.ready,rec.claimed]
	if stamp==last_tune:return
	last_tune=stamp
	var correct:bool=rec.hz==_goal()
	jewel.visible=not rec.claimed
	panel.text="%d / %d Гц" % [rec.hz,_goal()]
	panel.modulate=OK if correct else CYAN
	words.modulate=OK if correct else AMBER
	dial.position.x=(int(rec.hz)-DEFAULT)*.078/STEP
	destination.position.x=(_goal()-DEFAULT)*.078/STEP
	dial.visible=not rec.claimed
	destination.visible=not rec.claimed
	if rec.claimed:
		panel.text="Проба взята"
		words.text="ДЕНЬ %d · НОВАЯ" % (int(rec.day)+DAYS)
	elif rec.ready:words.text="ЗАБРАТЬ КАМЕНЬ"
	elif correct:words.text="ПОДНЯТЬ КАМЕНЬ"
	else:words.text="−  ПОНИЗИТЬ" if rec.hz>_goal() else "ПОВЫСИТЬ  +"
	for i in shards.size():shards[i].visible=rec.ready and (i<3 or not fast)
	for i in halos.size():halos[i].visible=rec.ready and (i==0 or not fast)

func _pose(dt:float) -> void:
	if stroke>0.:
		stroke=maxf(0.,stroke-dt)
		for i in 2:bars[i].position.z=.131-(.022*sin(stroke*PI/.16) if i==pressed else 0.)
	if not rec.ready:
		jewel.position.y=.921
		jewel.rotation.y=0.
		return
	lift=minf(1.,lift+dt*1.41)
	var h:=smoothstep(.0,.992,lift)
	jewel.position.y=.921+h*(.415+.033*sin(age*2.76))
	jewel.rotation.y=1.63*h+.21*sin(age)
	for i in shards.size():
		if not shards[i].visible:continue
		var az:=i*2.4+age*(.55+.042*i)
		var r:=.218+.048*sin(i*1.5+age)
		shards[i].position=Vector3(sin(az)*r,.94+h*(.328+.21*cos(i*2.6+age*1.6)),cos(az)*r-.084)
		shards[i].rotation=Vector3(.21*sin(az),az,.18*cos(az)+.11)
	for i in halos.size():
		if not halos[i].visible:continue
		var wave:=fposmod(age*.77+.5*i,1.)
		halos[i].position=Vector3(0,.941+wave*h*.39,-.084)
		halos[i].rotation.y=age*(-1. if i else 1.)
		halos[i].scale=Vector3.ONE*(.921-.42*wave)

func _process(seconds:float) -> void:
	if not is_instance_valid(game) or not is_instance_valid(sound):return
	var dt:=minf(seconds,.15)
	sound.tick(game,dt)
	if not game.active() or game.s.world!=2:return
	age+=dt
	if age>=next_scan:
		next_scan=age+.184
		_display()
		_mass_display()
	if moving>0.:
		moving=maxf(moving-dt,0.)
		packet.position=travel.lerp(basin,1.-moving/.34)
		packet.visible=moving>0.
	if stroke>0. or (rec.ready and (lift<1. or game.cam.global_position.distance_squared_to(tuner.global_position)<121.)):
		_pose(dt)
