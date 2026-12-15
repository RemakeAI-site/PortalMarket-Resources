extends RefCounted
## Pure view bridge. New plants use the same 3D atlas as the wild giants.
## Each transplant is put at its numbered bed, never a global snapshot node.
const Florist=preload("res://scripts/amg_botany.gd")
const Tools=preload("res://scripts/amg_grid_tools.gd")
const H=preload("res://scripts/amg_hybrid.gd")
var app
var field
var tools:=Tools.new()
var crops:Dictionary={}
var marks:Dictionary={}
var _tier:=0
var _links:Dictionary={}
var _preview:Node3D
var _wand:Node3D
var _wand_k:=-1
var _hand:Node3D
var _hand_k:=-1

func install(a,f,q:int)->void:
	app=a
	field=f
	_tier=clampi(q,0,2)

func quality(q:int)->void:
	_tier=clampi(q,0,2)
	for actor:Node3D in crops.values():
		if is_instance_valid(actor):_trim(actor)
func _trim(n:Node3D)->void:
	Florist._tune(n,_tier)
	for mesh:Node in n.get_children():
		if mesh is MeshInstance3D:
			mesh.visibility_range_end=[8.,13.,17.][_tier]
			mesh.visibility_range_end_margin=.39

func _show(key:String,seat:Node3D,k:int,age:int,factor:float,animate:bool)->void:
	if crops.has(key):
		var old:Node3D=crops[key]
		if k>=0 and int(old.get_meta("kind"))==k and int(old.get_meta("stage"))==age:return
		# Remove the retired petal before the pollinators rebind their target.
		old.free()
		crops.erase(key)
	if k<0 or age<0:return
	var actor:=Florist.cultivar(k,age,_tier)
	crops[key]=actor
	seat.add_child(actor)
	actor.scale=Vector3.ONE*factor
	_trim(actor)
	if animate and not app._held_quiet:
		var tw:=actor.create_tween().set_parallel(true)
		if age==0:
			tw.tween_property(actor,"position",Vector3.ZERO,.40).from(Vector3(0,.27,.12)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(actor,"scale",actor.scale,.45).from(actor.scale*Vector3(.68,.27 if age<3 else .77,.68)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(actor,"rotation:y",0.,.44).from(-.33).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _part(id:String,holder:Node3D,kind:String,k:int,pos:Vector3,factor:=1.)->void:
	if marks.has(id):
		var prior:Node3D=marks[id]
		if k>=0 and prior.get_meta("variant")==k and prior.get_meta("tool")==kind:return
		prior.free()
		marks.erase(id)
	if k<0:return
	var p:=tools.piece(kind,k)
	p.set_meta("variant",k)
	p.set_meta("tool",kind)
	p.position=pos
	p.scale=Vector3.ONE*factor
	holder.add_child(p)
	marks[id]=p

func _bed(key:String,p:Dictionary,i:int,animate:bool)->void:
	var seat:Marker3D=field.anchors[key]
	var factor:=1. if i!=3 else .73
	_part(key+"soil",seat,"grit",int(p.moisture>0.) if p.prepared else -1,Vector3.ZERO,factor)
	_show(key,seat,p.kind,p.stage,factor,animate)
	var h:=.46
	if crops.has(key):
		var plant:Node3D=crops[key]
		if plant.get_child_count()>0:
			var stem:=plant.get_child(0) as MeshInstance3D
			if stem:h=stem.get_aabb().end.y
		var petal:=plant.get_node_or_null(^"AmberPetal") as Marker3D
		if petal:h=petal.position.y
	_part(key+"knot",seat,"knot",p.kind if p.knot else -1,Vector3.UP*h*factor,factor)
	_part(key+"cross",seat,"crest",p.kind if p.pollinated else -1,Vector3.UP*(h*factor+.019),factor)

func publish(view:Dictionary,animate:bool,site:String)->void:
	for i:int in 4:_bed("plot"+str(i),view.plots[i],i,animate)
	var pair:Dictionary=view.pair
	for n:int in 2:
		var i:int=pair.a if n==0 else pair.b
		_show("echo"+str(n),field.mothers[n],view.plots[i].kind if i>=0 else -1,3,.48,animate)
	for key:String in ["pair","observation"]:
		var sample:int=(view.pod if pair.ready else -1) if key=="pair" else view.sample
		_show(key,field.anchors[key],sample,0,.68 if key=="observation" else 1.,animate)
		if key=="pair" and crops.has(key):crops[key].position=Vector3(0,-.076,.042)
	var f:Dictionary=view.flask
	var cast:Node3D=field.anchors.mould
	_part("seal",cast,"seal",f.shape if f.phase in ["clear","casting","ready"] else -1,Vector3.UP*.077)
	_part("flow",cast,"pour",f.resin if f.phase=="casting" else -1,Vector3.UP*.074)
	var k:int=view.plots[pair.a].kind if pair.a>=0 and pair.b<0 else -1
	if k!=_hand_k:
		if is_instance_valid(_hand):_hand.free()
		_hand_k=k
		if k>=0:
			_hand=tools.piece("brush",k)
			_hand.position=Vector3(.19,-.09,-.46)
			_hand.rotation=Vector3(-.69,.13,-2.59)
			_hand.scale=Vector3.ONE*.65
			# Parent to the activity so the brush cannot leak into another map.
			field.owner.add_child(_hand)
	_held(site)
	field.signs(view,site)
	app.world.amber_environment.show_cultivation(app,view)

func _held(site:String)->void:
	if not is_instance_valid(_hand):return
	_hand.visible=site.is_empty() and app.ui.page=="" and app.cam.current
	if _hand.visible:
		_hand.global_transform=app.cam.global_transform*Transform3D(Basis.from_euler(Vector3(-.69,.13,-2.59)).scaled(Vector3.ONE*.65),Vector3(.19,-.09,-.46))

func step(site:String)->void:
	_held(site)

func _point(id:String)->Vector3:
	var p:Vector3=(field.anchors[id] as Marker3D).global_position
	if not crops.has(id):return p+Vector3.UP*.09
	var flower:=crops[id] as Node3D
	var petal:=flower.get_node_or_null(^"AmberPetal") as Marker3D
	if petal:return petal.global_position
	return p+Vector3.UP*.17

func _brush(holder:Node3D,k:int,point:Vector3)->void:
	if is_instance_valid(_wand):_wand.free()
	_wand=tools.piece("brush",k)
	var brush:=_wand
	holder.add_child(brush)
	var start:=holder.to_local(point)+Vector3(.35,.25,.22)
	var end:=holder.to_local(point)
	brush.position=start
	brush.rotation.z=-1.05
	var tween:=brush.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(brush,"position",end,.24)
	tween.parallel().tween_property(brush,"rotation:z",-.73,.24)
	tween.tween_property(brush,"position",end+Vector3(-.027,.023,-.046),.18)
	tween.tween_property(brush,"position",start,.31)
	tween.tween_callback(brush.queue_free)

func cue(id:String,key:String,cmd:String,k:int)->void:
	var seat:Marker3D=field.anchors[key]
	var fx:Node=app.level.get_node_or_null(^"AmberMotion")
	if fx and fx.has_method("cue"):fx.cue(id,seat)
	if app._held_quiet:return
	if cmd=="brush" or cmd=="pollinate":_brush(seat,k,_point(key))
	if id in ["pollinate","hybrid","plant","seed","light","bloom","inspect","resin","harvest"]:
		var pollen:=tools.piece("pollen",clampi(k,0,11))
		seat.add_child(pollen)
		pollen.position=seat.to_local(_point(key))
		if id=="pollinate" and key=="pair":pollen.position=Vector3(.36,.33,0.)
		var tw:=pollen.create_tween().set_parallel(true)
		var dest:=pollen.position+Vector3.UP*.19
		if key=="pair" and id=="pollinate":dest=Vector3(-.36,.33,0.)
		tw.tween_property(pollen,"position",dest,.78).set_trans(Tween.TRANS_SINE)
		tw.tween_property(pollen,"rotation:y",3.41,.77)
		tw.tween_property(pollen,"scale",Vector3.ONE*.019,.72).from(Vector3.ONE*.88)
		tw.chain().tween_callback(pollen.queue_free)

func receipt(key:String,sku:String)->void:
	clear_receipt()
	var anchor:Node3D=field.anchors[key]
	var base:=Vector3(0,.006,.02) if key!="mould" else Vector3(0,.09,.16)
	_preview=app.a.product(anchor,base,sku,1.17 if key!="mould" else .85)
	var dir:Vector3=app.cam.global_position-_preview.global_position
	if dir.length_squared()>.001:_preview.global_rotation=Vector3(0,atan2(dir.x,dir.z),0)
	if not app._held_quiet:
		var tw:=_preview.create_tween().set_parallel(true)
		tw.tween_property(_preview,"scale",_preview.scale,.35).from(_preview.scale*.37).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_preview,"rotation:y",_preview.rotation.y,.36).from(_preview.rotation.y-.41)
func clear_receipt()->void:
	if is_instance_valid(_preview):_preview.free()
	_preview=null
