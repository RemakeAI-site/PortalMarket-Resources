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
			if app.player.position.y < -3.8: break
			app.joystick=(goal-now).normalized()
			await physics_frame
			app._physics_process(1.0/60)
		if not reached:
			printerr("WALK_STALL ",name," goal ",goal," actual ",app.player.position)
			passed=false
			break
	app.joystick=Vector2.ZERO
	expect(passed,"actual player moves along "+name)

func old_pressure() -> void:
	var pressure: Node3D=app.recon_activity
	expect(is_instance_valid(pressure),"pressure stations exist")
	if not pressure: return
	# Wrong branch despite 6 measured bars has to deny a claim.
	pressure.state.inlet=12
	pressure.state.bypass=0
	var old_count: int=app.g.count(app.s.bag,"x6_0")
	expect(not pressure.prompt("receiver").begins_with("Промыть"),"6 bar gauge with leak does not unlock")
	var tap_keys := ["inlet","inlet","inlet","bypass","bypass"]
	for key: String in tap_keys:
		var body: StaticBody3D=pressure.sites[key].body
		var at: Vector3=body.global_position
		var point:=Vector3(at.x,.06,at.z+1.37)
		point.y+=app.world.copper_height(point.x,point.z)
		if not await act_from("contract:"+key,point,at): return
	expect(str(pressure.prompt("receiver")).contains("Промыть"),"two independently changing valves balance pressure")
	var receiver: StaticBody3D=pressure.sites.receiver.body
	var here: Vector3=receiver.global_position
	var feet:=Vector3(here.x,.07,here.z+1.40)
	await act_from("contract:receiver",feet,here)
	expect(bool(pressure.rec.get("ready",false)),"receiver confirms balanced route")
	await act_from("contract:receiver",feet,here)
	expect(app.g.count(app.s.bag,"x6_0")==old_count+1,"wash claims one original commodity")
	await act_from("contract:receiver",feet,here)
	expect(app.g.count(app.s.bag,"x6_0")==old_count+1,"second use grants no duplicate")

func walk_tours() -> void:
	await walk_route("central landing", [Vector2(0,9.1),Vector2(-1.30,6.23),Vector2(-2.95,4.60),Vector2(-2.71,2.58),Vector2(-1.34,-3.7),Vector2(-1.50,-7.5)],0)
	await walk_route("east workers' viaduct",[Vector2(15.865,-6.68),Vector2(15.865,-9.42),Vector2(15.865,-12.0),Vector2(15.865,-16.15),Vector2(15.865,-18.85)],0)
	await walk_route("foundry operator aisle",[Vector2(4.0,-12.75),Vector2(4.0,-15.52),Vector2(4.0,-17.38),Vector2(6.55,-17.38)],0)

func _main() -> void:
	var args:=OS.get_cmdline_user_args()
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0 if "--quality-low" in args else 1
	app.g.settings.touch="--touch" in args
	app.apply_settings()
	var state: Dictionary=app.survey_start_state()
	if not Save.survey_mode():
		state.expeditions[6]={"step":0,"started":0.0,"opened":false,"claimed":false,"reads":false}
	app.start(state)
	app.set_process(false)
	app.set_physics_process(false)
	expect(int(app.s.world)==0 and app.shop!=null,"game starts at original shop")
	var packed:=args.find("--world-pack")
	if packed>=0:
		expect(not ResourceLoader.exists("res://scripts/cpr_terrain.gd"),"world data is absent from app pack")
		if not ProjectSettings.load_resource_pack(args[packed+1],false):
			expect(false,"mount world pack")
			quit(1)
			return
	await app.travel(6)
	expect(int(app.s.world)==6 and app.world!=null,"original portal reaches Copper")
	if not app.world: quit(1); return
	var new_expected := not "--baseline" in args
	expect(app.world.new_copper==new_expected,"correct world revision loaded")
	if new_expected:
		expect(app.level.find_child("CopperWasteland210",true,false)!=null,"world root mounted")
		expect(app.level.find_child("CopperTransferBulkhead",true,false)!=null,"distinct return visual")
		await physics_frame
		var field: PhysicsDirectSpaceState3D=app.level.get_world_3d().direct_space_state
		for p: Vector2 in [Vector2(0,9.34),Vector2(-11,-3),Vector2(8,3.85),Vector2(6,0),Vector2(.5,-7),Vector2(15.865,-13.5)]:
			var h: float=app.world.copper_height(p.x,p.y)
			# The walker deck can coexist with a second, lower rock floor.
			var m:=PhysicsRayQueryParameters3D.create(Vector3(p.x, maxf(h,0.0)+.41,p.y),Vector3(p.x,h-.42,p.y),1)
			var hit:=field.intersect_ray(m)
			expect(not hit.is_empty() and (absf(hit.position.y-h)<.15 or (p.x>13 and absf(hit.position.y)<.19)),"continuous floor at %s"%p)
	var all_keys := ["6_atlas_l","6_atlas_r","6_atlas_n","6_0","6_1","6_2","6_3","6_4","6_5","6_6"]
	for k in all_keys: expect(app.world.deposits.has(k),"existing resource identifier "+k)
	var first: Dictionary=app.world.deposits["6_0"]
	var p: Vector3=first.p
	await aim(p+Vector3(0,.05,1.58),p+Vector3.UP*.74)
	expect(app.focus=="mine:6_0","old starter resource accessible via aim")
	var key: String=first.k
	var bag_before: int=app.g.count(app.s.bag,key)
	expect(app.world.harvest("6_0") and app.g.count(app.s.bag,key)>bag_before,"base resource adds original item")
	expect(not app.world.harvest("6_0"),"base resource cannot be duplicated")
	if "--pressure" in args: await old_pressure()
	if not app.world.progress.opened:
		for i in app.world.cfg.order:
			app.world.operate_node(int(i))
		expect(app.world.progress.opened,"legacy three-node gate works")
	expect(app.world.claim(),"legacy vault yield")
	expect(not app.world.claim(),"cannot re-claim")
	if "--walk" in args: await walk_tours()
	var foot:=Vector3(.02,.08,9.92)
	await aim(foot,Vector3(0,1.27,11.55))
	expect(app.focus=="home","industrial return retains target")
	if app.focus=="home":
		app.perform_interaction()
		for _i in 90:
			if not app.switching: break
			await create_timer(.02).timeout
	else:
		await app.travel(0)
	expect(int(app.s.world)==0 and app.shop!=null,"returns to original shop")
	expect(app.level.find_child("CopperWasteland210",true,false)==null,"world nodes released")
	app.g.unload()
	expect(app.g.count(app.s.stock,key)>0,"original inventory unloads to stock")
	if "--sell" in args: await _sell(key)
	expect(app.save_game("world6-test"),"player progress saves")
	var read: Dictionary=Save.read("world6-test")
	expect(not read.is_empty() and int(read.world)==0 and read.mined.has("6_0"),"save retains shop, deposits and cooldown")
	if Save.survey_mode(): expect(not FileAccess.file_exists(Save.slot_path("world6-test")),"survey does not write main player save")
	print("COPPER_E2E ",JSON.stringify({"survey":Save.survey_mode(),"new_world":new_expected,"passed":successes,"failed":failures}))
	app.free()
	quit(1 if failures else 0)
