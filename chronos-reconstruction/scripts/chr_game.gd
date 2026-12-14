extends Node3D
## Chronos • 2.7. The meridian is still a stock field contract. Age acts
## only on this movement's castings, never on the save clock, player or shop.
const KEY:="chr_epoch_27"
const ACTION:="chr:epoch"
const PRIZE:="h8"
const DAYS:=2
const LEAD:=1.1
const PERIOD:=6.4
const SAFE:=.12
const RELEASE:=.56
const WATCH:=preload("res://scripts/recon/mech_3.gd")
const FOUNDRY:="res://scripts/chr_game_castings.bin"
const AUDIO:=preload("res://scripts/chr_game_audio.gd")
const FINISH:=preload("res://scripts/chr_game_finish.gdshader")
const U:=Vector3.UP
const Z:=Vector3.BACK
const FACE:=Vector3(0,1.204,.032)
const EPOCH:=Vector3(0,1.301,-.013)
const SPOT:=Vector2(9.1,-23.25)
const GOLD:=Color("ffda88")
const ICE:=Color("a7f1ee")
const OK:=Color("9afcd6")
const FAIL:=Color("ffc09a")
static var _resident:WeakRef

class Kit extends RefCounted:
	var raw:Dictionary={}
	var meshes:Dictionary={}
	var paints:Array[ShaderMaterial]=[]

	func read()->void:
		var f:=FileAccess.open(FOUNDRY,FileAccess.READ)
		if not f or f.get_buffer(4).get_string_from_ascii()!="CW27":return
		var length:=f.get_32()
		if length<1 or length>5500000:return
		var source:=f.get_buffer(f.get_length()-8)
		f.close()
		var value:Variant=bytes_to_var(source.decompress(length,FileAccess.COMPRESSION_DEFLATE))
		if value is Dictionary:raw=value
		for i in 2:
			var paint:=ShaderMaterial.new()
			paint.resource_name=["Meridian / walnut, bronze and verdigris","Chronos / excavated finds"][i]
			paint.shader=FINISH
			paint.set_shader_parameter(&"fibres",load("res://assets/goods/craft_grain.png"))
			paint.set_shader_parameter(&"sample_goods",i==1)
			paints.append(paint)

	func mesh(id:String)->ArrayMesh:
		if meshes.has(id):return meshes[id]
		if not raw.has(id):return null
		var data:Array=raw[id]
		var out:=[]
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX]=data[0]
		out[Mesh.ARRAY_NORMAL]=data[1]
		out[Mesh.ARRAY_COLOR]=data[2]
		out[Mesh.ARRAY_TEX_UV]=data[3]
		out[Mesh.ARRAY_INDEX]=data[4]
		var lod:={}
		if not data[5].is_empty() and data[5].size()<data[4].size():lod[.013]=data[5]
		var result:=ArrayMesh.new()
		result.resource_name=id
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],lod)
		raw.erase(id)
		meshes[id]=result
		return result

	func add(parent:Node3D,id:String,p:=Vector3.ZERO)->MeshInstance3D:
		var m:=MeshInstance3D.new()
		m.name=id
		m.mesh=mesh(id)
		m.position=p
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not paints.is_empty():m.material_override=paints[0]
		parent.add_child(m)
		return m

	func coat(product:Node3D,q:int)->void:
		for m in product.get_children():
			if m is MeshInstance3D:
				if paints.size()>1:m.material_override=paints[1]
				m.lod_bias=1.48 if q>0 else .62

static func _kit()->Kit:
	if _resident:
		var live:=_resident.get_ref() as Kit
		if live:return live
	var kit:=Kit.new()
	kit.read()
	_resident=weakref(kit)
	return kit

static func _distance(q:int)->float:
	return 21. if q==0 else (31. if q==1 else 0.)

static func deposit(a,parent:Node3D,key:String,rarity:int,quality_level:int)->void:
	var kit:=_kit()
	parent.set_meta(&"chronos_finds",kit)
	var id:=clampi(int(key.substr(1)),0,11)
	var form:=posmod(id+rarity-1,4)
	var bed:=kit.add(parent,"Cradle"+str(form))
	bed.lod_bias=1. if quality_level>0 else .37
	bed.visibility_range_end=_distance(quality_level)
	var facing:=clampf(-parent.position.x*.081,-.92,.92)+.14*sin(parent.position.z)
	bed.rotation.y=facing
	var sample:Node3D=a.product(parent,Vector3.ZERO,key,2.77)
	sample.name="Find_"+key
	sample.rotation.y=facing
	sample.set_meta(&"rarity",rarity)
	var bottom:=INF
	for piece in sample.get_children():
		if piece is MeshInstance3D and piece.mesh:
			var bounds:AABB=piece.transform*piece.mesh.get_aabb()
			bottom=minf(bottom,bounds.position.y)
	sample.position.y=.261+.021*form-(.0 if is_inf(bottom) else bottom*sample.scale.y)-.004
	kit.coat(sample,quality_level)
	for piece in sample.get_children():
		if piece is MeshInstance3D:piece.visibility_range_end=bed.visibility_range_end

static func attach(app,root:Node3D,q:int)->void:
	if root.has_node("FieldWorks") or int(app.s.world)!=3:return
	var stage=new()
	stage.name="FieldWorks"
	root.add_child(stage)
	stage.install(app,q)

static func quality(app,root:Node3D,q:int)->void:
	var stage=root.get_node_or_null("FieldWorks")
	if stage:stage.adjust(q)
	if not is_instance_valid(app.world):return
	for d:Dictionary in app.world.deposits.values():
		var parent:=d.node as Node3D
		if not is_instance_valid(parent):continue
		for child in parent.get_children():
			if child is MeshInstance3D and child.name.begins_with("Cradle"):
				child.lod_bias=.37 if q==0 else 1.
				child.visibility_range_end=_distance(q)
			elif child.name.begins_with("Find_"):
				for piece in child.get_children():
					if piece is MeshInstance3D:
						piece.lod_bias=1.48 if q>0 else .62
						piece.visibility_range_end=_distance(q)

static func _find(app):
	if not is_instance_valid(app.level) or int(app.s.world)!=3:return null
	return app.level.get_node_or_null("Chronos27/FieldWorks")

static func prompt(app,key:String)->String:
	if key!=ACTION:return ""
	var stage=_find(app)
	return stage.hint() if stage else ""

static func activate(app,key:String)->void:
	if key!=ACTION or not app.active():return
	var stage=_find(app)
	if stage:stage.use()

var game
var field
var kit:Kit
var sound:Node3D
var rec:Dictionary
var fast:=false
var workshop:Node3D
var needle:Node3D
var winder:Node3D
var pistons:Node3D
var prize:Node3D
var legend:Label3D
var fragments:Array[Node3D]=[]
var stations:Dictionary={}
var messenger:MeshInstance3D
var parts:Array[GeometryInstance3D]=[]
var last_t:=-1.
var last_align:=-1.
var last_winding:=-1.
var last_face:=""
var last_words:=""
var last_chime:=-1.

func install(app,q:int)->void:
	game=app
	field=app.recon_activity
	kit=_kit()
	fast=q==0
	_read()
	_workshop()
	if is_instance_valid(field):
		_rebuild()
		field.action_feedback.connect(_respond)
	sound=AUDIO.new()
	sound.name="ClockEscapement"
	add_child(sound)
	adjust(q)
	_pose()

func adjust(q:int)->void:
	fast=q==0
	for m:GeometryInstance3D in parts:
		m.lod_bias=.42 if fast else 1.
		m.visibility_range_end=22. if fast else 37.
	if is_instance_valid(prize):kit.coat(prize,q)

func _read()->void:
	if not game.s.get("world_contracts_v1") is Dictionary:game.s["world_contracts_v1"]={}
	var records:Dictionary=game.s["world_contracts_v1"]
	rec=records[KEY] if records.get(KEY) is Dictionary else {}
	records[KEY]=rec
	var now:=float(game.s.time)
	for key:String in ["started","stopped"]:
		var stamp:Variant=rec.get(key)
		if not (stamp is float or stamp is int) or not is_finite(float(stamp)) or float(stamp)<0. or float(stamp)>now:rec[key]=now
	if not rec.get("day") is int or int(rec.day)<1:rec.day=int(game.g.day())
	rec.claimed=rec.get("claimed",false)==true
	rec.ready=rec.get("ready",false)==true and not rec.claimed
	rec.running=rec.get("running",false)==true and not rec.ready and not rec.claimed
	rec.miss=rec.get("miss",false)==true and not (rec.ready or rec.claimed or rec.running)
	_renew()

func _renew()->void:
	if rec.claimed and int(game.g.day())-int(rec.day)>=DAYS:
		rec.claimed=false
		rec.ready=false
		rec.running=false
		rec.miss=false

func _turn(t:float)->float:
	return fposmod(maxf(0.,t-float(rec.started)-LEAD),PERIOD)/PERIOD

func _inside(t:float)->bool:
	return absf(_turn(t)-.5)<=SAFE

func hint()->String:
	if not game.g.flag("area3"):return "Откройте ворота"
	_renew()
	var t:=float(game.s.time)
	if rec.claimed:return "Новая проба: день %d"%(int(rec.day)+DAYS)
	if rec.ready:
		if t-float(rec.stopped)<RELEASE:return "Извлечение"
		return "Забрать сердце"
	if rec.running:
		if t-float(rec.started)<LEAD:return "Обратный ход"
		return "Стоп · сейчас!" if _inside(t) else "Стоп на золоте"
	if rec.miss:return "Попробовать снова"
	return "Завести часы"

func use()->void:
	if not game.active() or game.s.world!=3:return
	if not game.g.flag("area3"):
		game.toast("Откройте ворота двух колец")
		return
	_renew()
	var t:=float(game.s.time)
	if rec.claimed:
		game.toast("Проба взята · следующая на %d-й день"%(int(rec.day)+DAYS))
		return
	if rec.ready:
		if t-float(rec.stopped)<RELEASE:return
		if not game.g.items.has(PRIZE) or int(game.g.items[PRIZE].origin)!=3:return
		if not game.g.take(PRIZE,1):
			game.toast("Нет места в рюкзаке · механизм останется на станке")
			return
		rec.claimed=true
		rec.ready=false
		rec.day=game.g.day()
		game.sound.play("pick")
		game.toast("В рюкзаке · "+str(game.g.items[PRIZE].name)+" ×1")
	elif not rec.running:
		rec.running=true
		rec.started=t
		rec.miss=false
		game.toast("Остановите стрелку в золотом секторе наверху")
		sound.strike(game,1,workshop.global_position+EPOCH)
	elif t-float(rec.started)<LEAD:
		# Swallow the second half of a double-tap while the clutch engages.
		return
	else:
		rec.running=false
		rec.stopped=t
		rec.ready=_inside(t)
		rec.miss=not rec.ready
		if rec.ready:
			game.toast("Часы восстановлены · заберите сердце")
			sound.strike(game,3,workshop.global_position+EPOCH)
		else:
			game.toast("Стрелка вне сектора · заведите часы ещё раз")
			sound.strike(game,2,workshop.global_position+EPOCH)
	_pose()
	game.save_game()

func _part(parent:Node3D,id:String,p:=Vector3.ZERO)->MeshInstance3D:
	var m:=kit.add(parent,id,p)
	parts.append(m)
	return m

func _letter(parent:Node3D,p:Vector3,px:float,tilt:=0.,reach:=7.)->Label3D:
	var l:=Label3D.new()
	l.font_size=42
	l.pixel_size=px
	l.modulate=GOLD
	l.position=p
	l.rotation.x=tilt
	l.outline_size=0
	l.double_sided=false
	l.visibility_range_end=reach
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(l)
	return l

func _workshop()->void:
	workshop=Node3D.new()
	workshop.name="EpochWorkshop"
	workshop.position=game.world.at(SPOT.x,SPOT.y)
	add_child(workshop)
	_part(workshop,"WindingBench")
	var panel:=game.a.solid(workshop,Vector3(0,1.292,.105),Vector3(1.756,1.252,.891),ACTION,true) as StaticBody3D
	panel.name="Stop"
	var base:=game.a.solid(workshop,Vector3(0,.274,.007),Vector3(1.54,.552,.699)) as StaticBody3D
	base.name="ClockBenchFoot"
	for i in 4:
		var quadrant:=_part(workshop,"Quarter",EPOCH+Z*.129)
		quadrant.name="EscapementFragment"+str(i)
		fragments.append(quadrant)
	needle=_part(workshop,"RewindHand",EPOCH+Z*.228)
	winder=_part(workshop,"Winder",Vector3(0,.957,.197))
	pistons=_part(workshop,"Clutch")
	legend=_letter(workshop,Vector3(0,.738,.489),.00211,-.31)
	var title:=_letter(workshop,Vector3(0,2.025,-.08),.00229,0.,8.45)
	title.text="Мастерская возраста"
	title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	title.visibility_range_begin=2.78
	title.outline_size=6
	title.outline_modulate=Color("28192a")
	title.modulate=Color("ffecc7")

func _rebuild()->void:
	# Leave the field journal, input IDs, signal and pilot materials owned by
	# recon_activity; the enamel and the pointers read its live state.
	for id:String in ["__guide","west","east"]:
		if not field.sites.has(id):continue
		var site:Dictionary=field.sites[id]
		var parent:Node3D=site.body.get_parent()
		for old:Node in parent.get_children():
			if old is MeshInstance3D:old.free()
		var mount:=Node3D.new()
		mount.name="Equipment"
		parent.add_child(mount)
		var label:Label3D=site.label
		label.font_size=35
		label.pixel_size=.00249
		label.outline_size=6
		label.outline_modulate=Color("211d2b")
		label.visibility_range_end=11.2
		var position_lamp:=Vector3(0,1.684,.013)
		var body:StaticBody3D=site.body
		var shape:=body.get_child(0) as CollisionShape3D
		if id=="__guide":
			mount.rotation.y=-.573
			_part(mount,"Ledger")
			label.position.y=1.364
			label.visibility_range_begin=1.83
			position_lamp=Vector3(0,.599,.157)
			shape.shape.size=Vector3(.856,.789,.747)
		else:
			mount.rotation.y=.885 if id=="west" else -.885
			var ground:Vector3=game.world.at(parent.position.x,parent.position.z)
			parent.position=ground
			_part(mount,"MeridianCarriage")
			label.position.y=1.98
			label.visibility_range_begin=2.63
			body.position.y=1.16
			shape.shape.size=Vector3(.991,1.203,.853)
			var hand:=_part(mount,"LedgerHand",FACE+Z*.163)
			hand.name="SyncedNeedle"
			var sign:=_letter(mount,Vector3(0,.747,.293),.00186,-.24)
			var seconds:=_letter(mount,FACE+Vector3(0,-.116,.153),.00171)
			var crest:=_letter(mount,FACE+Vector3(0,.122,.153),.00135)
			crest.text="ЗАПАД" if id=="west" else "ВОСТОК"
			crest.modulate=Color("ffe4aa")
			stations[id]={"hand":hand,"seconds":seconds,"sign":sign,"body":body}
		# Below action volume: stop the capsule without obstructing its view.
		var base:=game.a.solid(parent,Vector3(0,.279,0),Vector3(.595,.562,.559)) as StaticBody3D
		base.name="PedestalFoot"
		var lens:=_part(mount,"Pilot",position_lamp)
		if id=="__guide":
			lens.rotation.x=PI*.5
			lens.scale=Vector3.ONE*.74
		lens.material_override=site.mat
		site.mesh=lens
	messenger=_part(self,"Courier",Vector3(0,.732,-18.5))
	messenger.visible=false

func _respond(id:String,finished:bool)->void:
	if not stations.has(id):return
	var t:=float(game.s.time)
	var seat:Vector3=stations[id].body.global_position
	if finished:
		sound.strike(game,3,seat,1.08 if id=="west" else .91)
	elif absf(float(field.state.get("started",-1.))-t)<.24 and absf(last_chime-t)>.22:
		last_chime=t
		sound.strike(game,1,seat,.83 if id=="west" else .97)
	_meridian(t)

func _meridian(t:float)->void:
	if not is_instance_valid(field) or not is_instance_valid(messenger):return
	var locked:bool=field.blocked()
	var claimed:bool=field.rec.get("claimed",false)
	var ready:bool=field.rec.get("ready",false) and not claimed
	var left:=0. if locked or claimed or ready else WATCH._left(field.state,t)
	var active:=left>0.
	var start:=str(field.state.get("side",""))
	var face:="%s:%s:%s:%s:%d"%[locked,claimed,ready,start,ceili(left)]
	for id:String in stations:
		var s:Dictionary=stations[id]
		var hand:Node3D=s.hand
		hand.rotation.z=0. if ready or claimed or locked else (-TAU*(1.-left/WATCH.WINDOW) if active else -TAU*fposmod(t,60.)/60.)
		if face==last_face:continue
		var text:Label3D=s.sign
		var seconds:Label3D=s.seconds
		seconds.text=""
		text.modulate=GOLD
		if locked:text.text="ЗАКРЫТО"
		elif claimed:text.text="ДЕНЬ %d"%(int(field.rec.get("day",game.g.day()))+DAYS)
		elif ready:
			text.text="ЗАБРАТЬ"
			text.modulate=OK
		elif active:
			seconds.text="%02d с"%ceili(left)
			seconds.modulate=ICE if left>=5. else FAIL
			text.text=("НА ВОСТОК ›" if id=="west" else "‹ НА ЗАПАД") if id==start else "СВЕРИТЬ"
			text.modulate=GOLD if id==start else ICE
		else:text.text="ПУСК · 22 С"
	last_face=face
	messenger.visible=active
	if active:
		var direction:=1. if start=="west" else -1.
		var u:=fposmod((WATCH.WINDOW-left)/3.2,1.)
		messenger.rotation.y=0. if direction>0. else PI
		messenger.position.x=direction*lerpf(-5.3,5.87,u)
		messenger.scale=Vector3.ONE*clampf(minf(u,1.-u)*12.,.01,1.)

func _present(release:float)->void:
	if not rec.ready:
		if is_instance_valid(prize):prize.free()
		prize=null
		return
	if not is_instance_valid(prize):
		prize=game.a.product(workshop,Vector3.ZERO,PRIZE,1.52)
		prize.name="HeartOfTheClock"
		kit.coat(prize,0 if fast else 1)
	prize.position=Vector3(0,1.126+.018*release,.116+.267*release)
	prize.rotation.y=-.83*(1.-release)
	prize.scale=Vector3.ONE*(.53+.99*release)

func _pose()->void:
	# Presentation is evaluated from the same saved clock as the stop test.
	# There are no independent timers, duplicated gears or world time writes.
	_renew()
	var t:=float(game.s.time)
	_meridian(t)
	var age:=maxf(0.,t-float(rec.started))
	var since_stop:=maxf(0.,t-float(rec.stopped))
	var restored:bool=rec.ready or rec.claimed
	var miss:bool=rec.miss
	var release:=smoothstep(.0,RELEASE,since_stop) if restored else 0.
	var joined:=smoothstep(.0,LEAD,age) if rec.running else (1. if restored else (1.-smoothstep(.08,.72,since_stop) if miss else 0.))
	var winding:=joined+release
	var aligned:=1. if (rec.running and _inside(t)) or rec.ready else 0.
	if last_winding!=winding or last_align!=aligned:
		last_winding=winding
		last_align=aligned
		if not kit.paints.is_empty():
			kit.paints[0].set_shader_parameter(&"winding",winding)
			kit.paints[0].set_shader_parameter(&"aligned",aligned)
	var angle:=-PI+TAU*_turn(t if rec.running else float(rec.stopped))
	if restored:angle=lerpf(angle,0.,release)
	if not rec.running and not restored:angle=lerpf(-2.51,angle,joined)
	needle.rotation.z=angle
	needle.visible=not rec.ready or release<.44
	var spin:=.56*joined
	if rec.running:spin-=TAU*_turn(t)
	if restored:spin-=TAU*_turn(float(rec.stopped))+.36*release
	if miss:spin-=TAU*_turn(float(rec.stopped))*joined
	for i in 4:
		var az:=i*PI*.5
		var part:=fragments[i]
		var spread:=(1.-joined)*(.82+.21*sin(1.748*i))
		var offset:=Vector3(cos(az+.69)*.123,-.115+sin(az+.72)*.084,.062+.018*i)
		part.position=EPOCH+Z*.129+offset*spread
		part.rotation=Vector3(.34*spread*cos(az+.3),-.29*spread*sin(az),az+spin+spread*(.64 if i%2 else -.36))
	pistons.position.y=joined*.137
	winder.position.z=.197-.07*sin(PI*clampf(age/.41,0.,1.))-.032*joined
	winder.rotation.z=.45*spin
	var words:="ЗАВЕСТИ ЧАСЫ"
	if not game.g.flag("area3"):words="ЗАКРЫТО"
	elif rec.claimed:words="ПРОБА ВЗЯТА"
	elif rec.ready:words="ЗАБРАТЬ СЕРДЦЕ" if since_stop>=RELEASE else "СБОРКА"
	elif rec.running:words="СЕЙЧАС · СТОП" if aligned>0. else ("ОБРАТНЫЙ ХОД" if age<LEAD else "СТОП В ЗОЛОТЕ")
	elif rec.miss:words="ЗАВЕСТИ СНОВА"
	if last_words!=words:
		last_words=words
		legend.text=words
		legend.modulate=OK if rec.ready or aligned>0. else FAIL if rec.miss else ICE if rec.running else GOLD
	_present(release)
	last_t=t

func _process(_dt:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(sound):return
	if not game.active() or game.s.world!=3:
		sound.silence()
		return
	var t:=float(game.s.time)
	if t==last_t:
		if sound.enabled and (float(game.g.settings.volume)<=.00001 or AudioServer.is_bus_mute(0)):sound.silence()
		return
	var eye:Vector3=game.cam.global_position
	var seat:=workshop.global_position+EPOCH
	var nearest:=seat
	for station:Dictionary in stations.values():
		var p:Vector3=station.body.global_position
		if eye.distance_squared_to(p)<eye.distance_squared_to(nearest):nearest=p
	sound.tick(game,nearest,rec.running and nearest==seat)
	if eye.distance_squared_to(nearest)>289. and t-last_t<.4:return
	_pose()
