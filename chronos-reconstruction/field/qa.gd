extends SceneTree
# Integration checks in the actual game. No replacement app, inventory or
# physics. Only advance the normal economy clock between controlled inputs.
const SAVE=preload("res://scripts/save.gd")
const WORK=preload("res://scripts/chr_game.gd")
const MER=preload("res://scripts/recon/mech_3.gd")
const U:=Vector3.UP
var app
var stage
var n:=0
var bad:=0

func _initialize():call_deferred("_main")

func ck(v:bool,msg:String)->bool:
	if v:n+=1
	else:
		bad+=1
		printerr("FAIL "+msg)
	return v

func _main():
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.g.settings.quality=0
	app.g.settings.volume=.6
	if not SAVE.survey_mode():
		await _legacy()
	var d:Dictionary=app.survey_start_state()
	d.seed=225141
	d.world=3
	d.pos=Vector3(0,.68,9.34)
	d.time=8.
	d.next_event=999999.
	app.start(d)
	await _settle()
	if not ck(is_instance_valid(stage),"works mounted"):quit(33);return
	ck(stage.kit.meshes.size()==14,"all 14 castings loaded")
	ck(stage.sound.clips.is_empty(),"no samples loaded at entry")
	ck(stage.kit.paints.size()==2,"material kit")
	ck(stage.workshop.global_position.is_equal_approx(Vector3(9.1,1.35,-23.25)),"archive placement")
	ck(app.recon_activity.guide().contains("Мастерская возраста"),"field journal")
	ck(WORK.prompt(app,"chr:invalid").is_empty(),"unknown action rejected")
	for key in app.world.deposits:
		var dep:Dictionary=app.world.deposits[key]
		var model=dep.node.get_node_or_null("Find_"+dep.k)
		ck(is_instance_valid(model),"original model "+key)
		var m=model.get_child(0)
		var bound:AABB=m.transform*m.mesh.get_aabb()
		var base:float=model.position.y+bound.position.y*model.scale.y
		var expected:=.257+posmod(int(dep.k.substr(1))+int(app.g.items[dep.k].rarity)-1,4)*.021
		ck(absf(base-expected)<.001,"seated find "+key)
		ck(dep.node.get_child(0).mesh!=null,"ground "+key)
		ck(is_equal_approx(m.visibility_range_end,21.) and is_equal_approx(dep.node.get_child(0).visibility_range_end,21.),"matched low visibility "+key)
	app.g.settings.quality=2
	WORK.quality(app,stage.get_parent(),2)
	var resource:Node3D=app.world.deposits["3_0"].node
	ck(resource.get_child(0).visibility_range_end==0. and resource.get_node("Find_h0").get_child(0).visibility_range_end==0.,"high range applied to both meshes")
	app.g.settings.quality=0
	WORK.quality(app,stage.get_parent(),0)
	await _ordinary()
	for id in ["west","east","__guide"]:
		var site:Dictionary=app.recon_activity.sites[id]
		ck(site.body.get_meta("use")=="contract:"+id,"contract body preserved "+id)
		ck(site.label is Label3D and is_instance_valid(site.mesh),"retained label and refreshed lamp "+id)
		ck(site.mesh.material_override==site.mat,"feedback material "+id)
		if id!="__guide":
			var p:Vector3=site.body.get_parent().global_position
			ck(absf(p.y-.675)<.024 and absf(p.x)==6.5 and p.z==-18.5,"actual calibration coordinates "+id)
	# Reset only the original unlock flag to exercise the real lock and both rings.
	app.s.flags.erase("area3")
	app.s.zone=0
	app.world.refresh()
	_action("west")
	_action(WORK.ACTION)
	ck(not app.recon_activity.state.has("started") and not stage.rec.running,"no activity through locked gate")
	ck(not app.world.unlock(),"still obeys legacy lock")
	app.world.local_rate(app.world.at(-6,4))
	app.world.local_rate(app.world.at(5,-3))
	ck(app.world.unlock(),"two rings still unlock")
	_test_ray()
	await _meridian()
	await _age()
	_audio()
	var voice=weakref(stage.sound)
	await app.travel(0)
	ck(voice.get_ref()==null,"no live field players after return")
	ck(app.s.world==0,"return home")
	app.g.unload()
	for sku:String in ["h1","h8"]:
		ck(app.g.count(app.s.stock,sku)==1,sku+" unload")
		_sell(sku)
	await app.travel(3)
	await _settle()
	_action("west")
	_action(WORK.ACTION)
	ck(stage.rec.claimed and app.recon_activity.rec.claimed,"re-entry no duplication")
	ck(app.s.bag.is_empty(),"no illegal payout on re-entry")
	_tick(float(app.g.eco.day))
	ck(stage.rec.claimed and app.recon_activity.rec.claimed,"one day still cooling")
	_tick(float(app.g.eco.day))
	ck(not stage.rec.claimed and not app.recon_activity.rec.claimed,"both renewed on second day")
	ck(not is_instance_valid(stage.prize) and not stage.rec.ready and not stage.rec.running,"fresh damaged movement")
	_action(WORK.ACTION)
	_tick(4.3)
	_action(WORK.ACTION,true)
	_tick(.66)
	_action(WORK.ACTION,true)
	ck(app.g.count(app.s.bag,"h8")==1,"one legitimate second-cycle reward")
	_action("east")
	_tick(4.21)
	_action("west")
	_action("west")
	ck(app.g.count(app.s.bag,"h1")==1,"second cycle either order")
	if SAVE.survey_mode():ck(not FileAccess.file_exists("user://auto.pm"),"survey isolated")
	else:ck(SAVE.read_file("user://auto.pm").world_contracts_v1[WORK.KEY].claimed,"ordinary auto written")
	print("CHRONOS_GAME_RESULT ",n," passed | ",bad," failed. Survey=",SAVE.survey_mode())
	app.queue_free()
	await process_frame
	quit(0 if bad==0 else 1)

func _legacy():
	for name:String in ["before27-claimed","before27-ready","before27-run"]:
		var d:Dictionary=SAVE.read(name)
		if not ck(d.has("world_contracts_v1") and not d.world_contracts_v1.has(WORK.KEY),"legacy file "+name):continue
		var old:Dictionary=d.world_contracts_v1["3"].duplicate(true)
		app.start(d)
		await _settle()
		var r=app.recon_activity
		ck(r.rec==old and not stage.rec.running,"legacy record preserved "+name)
		if name=="before27-run":
			_tick(17.)
			ck("Сверить" in r.prompt("east"),"legacy live attempt benefits from 22 seconds")
			_action("east")
			ck(r.rec.get("ready",false),"old attempt completes")
		_action("west")
		_action("east")
		ck(app.g.count(app.s.bag,"h1")==1 and app.recon_activity.rec.claimed,"one reward in legacy "+name)
	print("2.6.0 migration checks complete")

func _settle():
	app.set_physics_process(false)
	app.set_process(false)
	for i in 4:await physics_frame
	await process_frame
	stage=app.level.get_node_or_null("Chronos27/FieldWorks")

func _reload():
	ck(app.save_game("test27"),"write")
	var stored:Dictionary=SAVE.read("test27")
	ck(stored.has("world_contracts_v1"),"save record")
	app.start(stored)
	await _settle()

func _tick(dt:float):
	app.g.tick(dt)
	app.recon_activity.refresh(true)
	var clock:float=app.s.time
	var pos:Vector3=app.player.position
	var flags:Dictionary=app.s.flags.duplicate()
	var money:int=app.s.cash
	var bag:Dictionary=app.s.bag.duplicate()
	stage._pose()
	stage._pose()
	ck(app.s.time==clock and app.player.position==pos and app.s.flags==flags and app.s.cash==money and app.s.bag==bag,"physical pose leaves clock, position, flags, bag and cash unchanged")

func _aim(p:Vector3,tgt:Vector3,key:String,touch:=false,do_press:=true):
	app.player.position=p
	app.player.velocity=Vector3.ZERO
	var v:Vector3=(tgt-app.cam.global_position).normalized()
	app.player.rotation.y=atan2(-v.x,-v.z)
	app.cam.rotation=Vector3(asin(v.y),0.,0.)
	app.g.settings.touch=touch
	app.ray()
	if not ck(app.focus==key,"actual ray "+key+" got "+app.focus):return
	ck(not app.prompt.is_empty(),"prompt "+key)
	var clock:float=app.s.time
	if touch:
		var payload:Dictionary=app.a.context_targets.choose(app)
		if ck(payload.get("key","")==key,"touch target "+key+" at "+str(p)+" to "+str(tgt)):
			if do_press:ck(app.interact_context(payload.body,key),"valid touch "+key)
			else:ck(app.a.context_targets.visible_from(app,payload),"visible target "+key)
	elif do_press:app.interact()
	ck(app.s.time==clock,"manual interaction does not set global game time")

func _action(id:String,touch:=false):
	if id==WORK.ACTION:
		var stop:Node3D=stage.workshop.get_node("Stop")
		_aim(app.world.at(9.1,-21.58)+U*.018,stop.global_position,id,touch)
	else:
		var body:Node3D=app.recon_activity.sites[id].body
		var side:=1. if id=="west" else -1.
		_aim(app.world.at(body.global_position.x+side*1.14,-17.61)+U*.018,body.global_position,"contract:"+id,touch)

func _test_ray():
	for r:float in [.93,1.24,1.86,2.4]:
		for t:float in [-.29,0.,.29]:
			var p:Vector3=stage.workshop.to_global(Vector3(r*sin(t),0,r*cos(t)))
			p.y=app.world.height(p.x,p.z)+.018
			for tgt in [stage.winder.global_position+Vector3.BACK*.14,stage.needle.global_position,stage.needle.global_position+U*.387]:
				_aim(p,tgt,WORK.ACTION,true,false)
	for id:String in MER.SIDES:
		var body:Node3D=app.recon_activity.sites[id].body
		for distance in [1.01,1.72,2.45]:
			var side:=1. if id=="west" else -1.
			for offset:Vector3 in [Vector3(side,0,0),Vector3.BACK,Vector3(side*.73,0,.68)]:
				var p:Vector3=body.global_position+distance*offset
				p.y=app.world.height(p.x,p.z)+.018
				_aim(p,body.global_position,"contract:"+id,true,false)

func _ordinary():
	var dep:Dictionary=app.world.deposits["3_0"]
	_aim(dep.p+Vector3(.34,.018,1.51),dep.p+Vector3.UP*.65,"mine:3_0")
	app.set_process(true)
	for i in 52:
		if app.gathering=="":break
		await physics_frame
	app.set_process(false)
	ck(app.g.count(app.s.bag,"h0")>0,"ordinary ray harvest")
	ck(app.s.mined.get("3_0",0.)>app.s.time,"ordinary regrowth")
	ck(not dep.live,"removed with support")

func _meridian():
	var r=app.recon_activity
	_action("west")
	var first:float=r.state.started
	_tick(6.48)
	var hand:float=stage.stations.west.hand.rotation.z
	ck(absf(hand)>1. and stage.messenger.visible and stage.messenger.position.x>=-5.31,"physical meridian needle and signal move")
	_action("west",true)
	ck(r.state.started==first and not r.rec.get("ready",false),"repeat cannot extend or claim")
	_tick(15.51)
	ck("Сверить" in r.prompt("east"),"21.99 s still in window")
	_tick(.02)
	ck("Заново" in r.prompt("east") and not stage.messenger.visible,"timeout")
	_action("east",true)
	ck(not r.rec.get("ready",false) and r.state.side=="east","reverse retry")
	_tick(2.28)
	await _reload()
	r=app.recon_activity
	ck(r.state.side=="east" and "Сверить" in r.prompt("west"),"midroute persisted")
	_action("west",true)
	ck(r.rec.ready and not stage.messenger.visible,"real finish")
	var bag:Dictionary=app.s.bag.duplicate()
	app.s.bag.e0=app.g.bag_capacity()+1
	_action("east")
	ck(r.rec.ready and not r.rec.get("claimed",false),"full pack holds h1")
	app.s.bag=bag
	await _reload()
	ck(app.recon_activity.rec.ready,"claimable h1 survives reload")
	_action("west")
	_action("east")
	ck(app.g.count(app.s.bag,"h1")==1 and app.recon_activity.rec.claimed,"h1 paid once")
	ck(not stage.rec.running and not stage.rec.ready,"meridian does not release h8")

func _age():
	var original:Transform3D=stage.fragments[0].transform
	_action(WORK.ACTION,true)
	_action(WORK.ACTION,true)
	ck(stage.rec.running and not stage.rec.ready,"double tap cannot skip")
	ck(stage.sound.clips.size()==4 and stage.sound.players.size()==2,"lazy bounded positional bank")
	_tick(.57)
	ck(not original.is_equal_approx(stage.fragments[0].transform),"broken quadrant returns")
	_tick(1.39)
	var angle:float=stage.needle.rotation.z
	_action(WORK.ACTION)
	ck(stage.rec.miss and not stage.rec.running and not stage.rec.ready and not is_instance_valid(stage.prize),"missed stop no drop")
	_tick(.84)
	ck(original.is_equal_approx(stage.fragments[0].transform),"miss returns to authored fracture")
	_action(WORK.ACTION)
	_tick(1.94)
	ck(absf(stage.needle.rotation.z-angle)<.03,"repeatable target")
	await _reload()
	ck(stage.rec.running and is_equal_approx(stage.last_winding,1.),"earlier epoch persists")
	_tick(1.51)
	ck(not stage._inside(app.s.time),"before sector")
	_tick(.17)
	ck(stage._inside(app.s.time) and "сейчас" in stage.hint(),"sector opens visibly")
	_tick(1.37)
	ck(stage._inside(app.s.time),"forgiving mobile stop window")
	_tick(.10)
	ck(not stage._inside(app.s.time),"out of sector")
	_tick(5.61)
	ck(stage._inside(app.s.time),"repeated unassisted turn")
	_action(WORK.ACTION,true)
	ck(stage.rec.ready and not stage.rec.claimed and not stage.rec.running,"controlled stop")
	_action(WORK.ACTION)
	ck(app.g.count(app.s.bag,"h8")==0,"no payout mid-animation")
	_tick(.74)
	ck(stage.prize.visible and stage.last_winding==2. and not stage.needle.visible,"restored clock produces genuine h8")
	ck(stage.prize.get_child(0).mesh==app.world.deposits["3_8"].node.get_node("Find_h8").get_child(0).mesh,"not a copied prize asset")
	var bag:Dictionary=app.s.bag.duplicate()
	app.s.bag.e0=app.g.bag_capacity()+1
	_action(WORK.ACTION,true)
	ck(stage.rec.ready and not stage.rec.claimed and stage.prize.visible,"full pack holds h8")
	ck(SAVE.read("auto").world_contracts_v1[WORK.KEY].ready,"pending h8 is durable")
	app.s.bag=bag
	await _reload()
	ck(stage.rec.ready and stage.prize.visible and stage.last_winding==2.,"restored state survives reload")
	_action(WORK.ACTION)
	_action(WORK.ACTION,true)
	ck(stage.rec.claimed and not stage.rec.ready and not is_instance_valid(stage.prize),"physical prize consumed")
	ck(app.g.count(app.s.bag,"h8")==1 and app.g.count(app.s.bag,"h1")==1,"one independent reward of each kind")
	await _reload()
	_action(WORK.ACTION)
	ck(stage.rec.claimed and app.g.count(app.s.bag,"h8")==1,"no h8 after reload")

func _audio():
	var sound=stage.sound
	var p:Vector3=stage.workshop.global_position+WORK.EPOCH
	sound.tick(app,p,false)
	var before:int=sound.impulses
	sound.strike(app,3,p)
	ck(sound.impulses==before+1 and sound.players[1].playing and sound.players[1].global_position.is_equal_approx(p),"true positional chime")
	var old:float=sound.players[1].volume_db
	app.cam.fov=52.
	sound.strike(app,3,p)
	ck(old==sound.players[1].volume_db,"FOV-independent gain")
	app.ui.page="pause"
	sound.tick(app,p,false)
	ck(not sound.players[1].playing,"pause silences")
	app.ui.page=""
	sound.strike(app,2,p)
	ck(sound.players[1].playing,"unpause restores")
	app.g.settings.volume=0.
	sound.tick(app,p,false)
	for v in sound.players:ck(not v.playing,"mute")
	app.g.settings.volume=.6
	before=sound.impulses
	sound.strike(app,2,p+Vector3.RIGHT*24.)
	ck(before==sound.impulses,"distant chimes culled")

func _sell(k:String):
	var rack=app.g.shelf(1)
	rack.kind=app.g.items[k].equipment[0]
	app.tasks.refresh()
	ck(app.g.put(rack,k,app.s.stock,1),k+" normal shelf")
	app.g.set_item_retail(k,mini(app.g.price(k),app.g.buyer_price_limit(k,0)))
	var events:int=app.s.sold.get(k,0)
	var customer=app.tasks.create(-1,0,Vector2(-1,1.8))
	customer.job="choose"
	app.tasks.choose(customer)
	ck(customer.job=="shop",k+" normal buyer")
	app.tasks.decide(customer)
	ck(customer.cargo.has(k),k+" sale cargo")
	customer.p=app.tasks.register(customer.till)
	customer.path=[]
	var cash:int=app.s.cash
	ck(app.tasks.checkout(customer.till),k+" actual checkout")
	ck(app.s.sold.get(k,0)==events+1 and app.s.cash>cash,k+" sale recorded and paid once")
