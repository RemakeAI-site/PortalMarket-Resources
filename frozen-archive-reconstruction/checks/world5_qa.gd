extends SceneTree
# Local project smoke. The full release must additionally pass the web entry,
# world-specific new action sequence, checkouts, and browser persistence.
const Save := preload("res://scripts/save.gd")
const Perimeter := preload("res://scripts/world_perimeter.gd")
var app: Node
var successes := 0
var failures := 0

func _initialize() -> void: call_deferred("_main")

func expect(value: bool, name: String) -> void:
	if value:
		successes += 1
		print("PASS ", name)
	else:
		failures += 1
		printerr("FAIL ", name)

func aim(point: Vector3, target: Vector3) -> void:
	app.player.position = point
	app.player.velocity = Vector3.ZERO
	var vector: Vector3 = (target - (point + Vector3.UP*app.cam.position.y)).normalized()
	app.player.rotation.y = atan2(-vector.x,-vector.z)
	app.cam.rotation.x = asin(vector.y)
	await physics_frame
	await physics_frame
	app.ray()

func act_from(key: String, point: Vector3, target: Vector3) -> bool:
	await aim(point,target)
	var got: bool = app.focus==key and not app.prompt.is_empty()
	expect(got,"visible action "+key)
	if got and app.g.settings.touch:
		var card: Dictionary=app.a.context_targets.choose(app)
		got=not card.is_empty() and card.key==key and app.interact_context(card.body,key)
		expect(got,"touch card dispatch "+key)
	elif got:
		app.perform_interaction()
	await process_frame
	return got

func old_heat_exchange() -> void:
	var old: Node3D=app.recon_activity
	for row in [["flow",3],["heat",2]]:
		var name: String=row[0]
		for _i in int(row[1]):
			var body: StaticBody3D=old.sites[name].body
			var target_at:=body.global_position
			var p:=Vector3(target_at.x,0.06,target_at.z+1.52)
			p.y+=app.world.frozen_height(p.x,p.z)
			if not await act_from("contract:"+name,p,target_at): return
	expect(bool(old.rec.get("ready",false)),"both original thermal loops balanced")
	var last: StaticBody3D=old.sites.heat.body
	var aim_at:=last.global_position
	var stand:=Vector3(aim_at.x,0.06,aim_at.z+1.52)
	stand.y+=app.world.frozen_height(stand.x,stand.z)
	var prior: int=app.g.count(app.s.bag,"x5_0")
	await act_from("contract:heat",stand,aim_at)
	expect(app.g.count(app.s.bag,"x5_0")==prior+1,"thermal exchange retains original economy reward")
	await act_from("contract:heat",stand,aim_at)
	expect(app.g.count(app.s.bag,"x5_0")==prior+1,"thermal reward remains one-time per cooldown")

func _frost_cycle() -> void:
	var sample_aim := Vector3(18.45,.95,-3.85)
	var sample_feet := Vector3(16.90,.084,-3.85)
	var thaw_aim := Vector3(-15,1.24,-3.90)
	var lab_feet := Vector3(-15,.055,-2.16)
	var dial_aim := Vector3(-13.758,1.21,-3.90)
	var bank_aim := Vector3(2.65,1.30,-20.4)
	var bank_feet := Vector3(2.65,.054,-18.95)
	var old_count: int = app.g.count(app.s.bag,"x5_1")
	if not await act_from("frozen:light",sample_feet,sample_aim): return
	app.s.time += 2.0
	if not await act_from("frozen:light",sample_feet,sample_aim): return
	expect(app.g.count(app.s.bag,"x5_1")==old_count,"raw trace not awarded as sellable before processing")
	expect(app.save_game("world5-inflight"),"mid-process sample saved")
	var saved: Dictionary=Save.read("world5-inflight")
	expect(not saved.is_empty(),"mid-process save readable")
	if saved.is_empty(): return
	app.start(saved)
	await physics_frame
	if not await act_from("frozen:thaw",lab_feet,thaw_aim): return
	if not await act_from("frozen:dial",lab_feet,dial_aim): return
	if not await act_from("frozen:thaw",lab_feet,thaw_aim): return
	app.s.time += 2.0
	for _i in 2:
		if not await act_from("frozen:dial",lab_feet,dial_aim): return
	if not await act_from("frozen:thaw",lab_feet,thaw_aim): return
	app.s.time += 2.0
	var full: Dictionary=app.s.bag.duplicate()
	app.s.bag.e0=app.g.bag_capacity()+1
	if not await act_from("frozen:thaw",lab_feet,thaw_aim): return
	expect(app.g.count(app.s.bag,"x5_1")==old_count,"full bag does not consume output")
	app.s.bag=full
	if not await act_from("frozen:thaw",lab_feet,thaw_aim): return
	expect(app.g.count(app.s.bag,"x5_1")==old_count+1,"real sample yields one original sellable SKU")
	await act_from("frozen:thaw",lab_feet,thaw_aim)
	expect(app.g.count(app.s.bag,"x5_1")==old_count+1,"thaw reward is not duplicated")
	if not await act_from("frozen:bank",bank_feet,bank_aim): return
	if not await act_from("frozen:bank",bank_feet,bank_aim): return
	app.s.time += 2.0
	if not await act_from("frozen:bank",bank_feet,bank_aim): return
	expect(app.g.count(app.s.bag,"x5_1")==old_count+2,"real bank capsule awards original item")
	await act_from("frozen:bank",bank_feet,bank_aim)
	expect(app.g.count(app.s.bag,"x5_1")==old_count+2,"bank reward is not duplicated")

func _sell(sku: String) -> void:
	var shelf: Dictionary=app.g.shelf(1)
	shelf.kind=app.g.items[sku].equipment[0]
	app.tasks.refresh()
	expect(app.g.put(shelf,sku,app.s.stock,1),"sample goes on original shelf")
	app.g.set_item_retail(sku,mini(app.g.price(sku),app.g.buyer_price_limit(sku,0)))
	var client = app.tasks.create(-1,0,Vector2(-1,1.8))
	client.job="choose"
	app.tasks.choose(client)
	expect(client.job=="shop","actual customer selects sample")
	app.tasks.decide(client)
	expect(client.cargo.has(sku),"customer carries the right SKU")
	client.p=app.tasks.register(client.till)
	client.path=[]
	var cash: int=app.s.cash
	var previous_sales: int=int(app.s.sold.get(sku,0))
	expect(app.tasks.checkout(client.till),"original cashier processes sample")
	expect(int(app.s.sold.get(sku,0))==previous_sales+1 and app.s.cash>cash,"actual sale updates inventory, cash, history")

func walk_route(name: String, waypoints: Array[Vector2], floor: float) -> void:
	var start := waypoints[0]
	app.player.position=Vector3(start.x,floor+.15,start.y)
	app.player.rotation.y=0
	app.player.velocity=Vector3.ZERO
	for _i in 8: await physics_frame
	var passed := true
	for goal in waypoints.slice(1):
		var reached := false
		for _j in 330:
			var now:=Vector2(app.player.position.x,app.player.position.z)
			if now.distance_to(goal)<.25:
				reached=true
				break
			if app.player.position.y < -.9: break
			app.joystick=(goal-now).normalized()
			await physics_frame
			app._physics_process(1.0/60)
		if not reached:
			printerr("WALK_STALL ",name," goal ",goal," actual ",app.player.position)
			passed=false
			break
	app.joystick=Vector2.ZERO
	expect(passed,"actual player moves along "+name)

func walk_tours() -> void:
	await walk_route("west approach and station airlock",[Vector2(0,8.35),Vector2(-3.2,5.55),Vector2(-11.0,4.27),Vector2(-15.0,4.30),Vector2(-15.0,1.92),Vector2(-15.0,-2.20)],0)
	await walk_route("sealed lake",[Vector2(5.2,6.50),Vector2(8.15,7.08),Vector2(10.43,7.25)],0)
	await walk_route("southern glacial cave",[Vector2(12.88,1.33),Vector2(13.31,-1.35),Vector2(14.68,-2.18),Vector2(15.10,-3.48),Vector2(16.90,-3.85)],0)
	await walk_route("observatory slope",[Vector2(-12.4,-18.65),Vector2(-12.4,-20.56),Vector2(-12.4,-22.28)],0)
	await walk_route("archive entrance",[Vector2(.42,-13.1),Vector2(.38,-15.86),Vector2(.42,-18.72),Vector2(.43,-21.5)],0)

func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var phase := "integrated" if "integrated" in args else "legacy"
	app = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=1
	if "--touch" in args: app.g.settings.touch=true
	app.apply_settings()
	var state: Dictionary=app.survey_start_state()
	if not Save.survey_mode():
		state.expeditions[5]={"step":0,"started":0.0,"opened":false,"claimed":false,"reads":false}
	app.start(state)
	app.set_process(false)
	app.set_physics_process(false)
	expect(int(app.s.world)==0 and app.shop!=null,"real starting shop")
	var packed := args.find("--world-pack")
	if packed>=0:
		expect(not ResourceLoader.exists("res://scripts/frozen_world.gd"),"world assets absent from app pack")
		if not ProjectSettings.load_resource_pack(args[packed+1],false):
			expect(false,"mount exact world pack")
			quit(1)
			return
	await app.travel(5)
	expect(int(app.s.world)==5 and app.world!=null,"original portal transition to Frost Archive")
	if phase=="integrated":
		expect(app.world.new_frozen,"new world-specific build selected")
		expect(app.level.find_child("FrozenArchive29",true,false)!=null,"world 5 composition mounted")
		expect(app.level.find_child("PolarReturnDock",true,false)!=null,"new return housing")
		expect(Perimeter.safe_spawn(5,Vector2(18.45,-11.2)),"eastern glacial galleries not clipped by perimeter")
		await physics_frame
		var field: PhysicsDirectSpaceState3D = app.level.get_world_3d().direct_space_state
		for p in [Vector2(0,9.34),Vector2(-15,3.8),Vector2(16,3.85),Vector2(6,0),Vector2(-8.55,2.1),Vector2(8.35,-4.8)]:
			var h: float=app.world.frozen_height(p.x,p.y)
			var m:=PhysicsRayQueryParameters3D.create(Vector3(p.x,h+.39,p.y),Vector3(p.x,h-.40,p.y),1)
			var hit:=field.intersect_ray(m)
			expect(not hit.is_empty() and absf(float(hit.position.y)-h)<.14,"physical surface %s"%p)
	expect(app.world.deposits.keys().has("5_atlas_l") and app.world.deposits.keys().has("5_0"),"existing resource identifiers retained")
	expect(app.recon_activity!=null and app.recon_activity.sites.has("flow"),"existing heat exchange available")
	var first: Dictionary=app.world.deposits["5_0"]
	var p: Vector3=first.p
	await aim(p+Vector3(0,.05,1.58),p+Vector3.UP*.74)
	expect(app.focus=="mine:5_0","first surviving sample accessible to player ray")
	var key: String=first.k
	var bag_before: int=app.g.count(app.s.bag,key)
	expect(app.world.harvest("5_0") and app.g.count(app.s.bag,key)>bag_before,"original harvest adds original SKU")
	expect(not app.world.harvest("5_0"),"harvest cannot repeat during cooldown")
	if not app.world.progress.opened:
		for i in app.world.cfg.order:
			app.world.operate_node(int(i))
		expect(app.world.progress.opened,"original three-node gate passes")
	var old_cash: int=app.s.cash
	expect(app.world.claim() and app.s.cash>old_cash,"original vault grants reward only after staged progress")
	expect(not app.world.claim(),"original vault one-time lock")
	if "--walk" in args: await walk_tours()
	if "--heat" in args: await old_heat_exchange()
	if "--full" in args:
		expect(app.frozen_activity!=null,"new experimental routes installed")
		if app.frozen_activity: await _frost_cycle()
	var home_foot := Vector3(.02,.08,9.92)
	if phase=="integrated": home_foot.y += app.world.frozen_height(home_foot.x,home_foot.z)
	await aim(home_foot,Vector3(0,1.27,11.55))
	expect(app.focus=="home","accessible return portal target")
	if app.focus=="home":
		app.perform_interaction()
		for _i in 80:
			if not app.switching: break
			await create_timer(.02).timeout
	else:
		await app.travel(0)
	expect(int(app.s.world)==0 and app.shop!=null,"returns to original shop")
	expect(app.level.find_child("FrozenArchive29",true,false)==null,"world-only scene released")
	app.g.unload()
	expect(app.g.count(app.s.stock,key)>0,"resource reaches original warehouse")
	if "--full" in args: await _sell("x5_1")
	expect(app.save_game("world5-test"),"project saves complete cycle")
	var reread: Dictionary=Save.read("world5-test")
	expect(not reread.is_empty() and int(reread.world)==0 and reread.mined.has("5_0"),"save reload retains shop and cooldown")
	if Save.survey_mode():
		expect(not FileAccess.file_exists(Save.slot_path("world5-test")),"survey does not write actual player save")
	print("FROZEN_WORLD_SUMMARY ",JSON.stringify({"phase":phase,"survey":Save.survey_mode(),"passed":successes,"failed":failures}))
	app.free()
	quit(1 if failures>0 else 0)
