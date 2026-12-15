extends SceneTree
const Save=preload("res://scripts/save.gd")
const OLDS:={"x9_0":144,"x9_1":182,"x9_2":228,"x9_3":452}
const FRESH:=[158,176,268,316,206,336]
var app:Node
var checks:=0
var errs:=0
func _initialize()->void:
	call_deferred("_run")
func ok(v:bool,label:String)->void:
	checks+=1
	if not v:
		errs+=1
		push_error(label)
func _run()->void:
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.start(app.survey_start_state())
	app.set_process(false)
	app.set_physics_process(false)
	ok(app.shop!=null and int(app.s.world)==0,"ordinary store scene")
	for k:String in OLDS:
		ok(app.g.items.has(k) and int(app.g.items[k].price)==OLDS[k],"previous Amber price "+k)
	var names: Array[String]=[]
	for i in range(4,10): names.append("x9_%d"%i)
	var scratch:=Node3D.new()
	scratch.set_meta("slots",[])
	scratch.set_meta("assortment",[])
	app.level.add_child(scratch)
	var ids:Dictionary={}
	for key:String in names:
		ok(app.g.items.has(key),"declared and saleable "+key)
		if not app.g.items.has(key): continue
		var item:Dictionary=app.g.items[key]
		ok(int(item.origin)==9,"owned by Amber "+key)
		ok(int(item.price)==FRESH[int(key.get_slice("_",1))-4],"approved retail "+key)
		var model:Node3D=app.a.product(scratch,Vector3(0,1.66,0),key)
		var mesh:MeshInstance3D=model.get_child(0) as MeshInstance3D if model.get_child_count()>0 else null
		ok(is_instance_valid(mesh) and mesh.mesh!=null,"actual model available before entering Amber "+key)
		if mesh and mesh.mesh:
			var b:AABB=mesh.transform*mesh.mesh.get_aabb()
			ok(b.size.x*model.scale.x<=.3761 and b.size.y*model.scale.y<=.2891 and b.size.z*model.scale.z<=.2951,"upper deck clearance "+key)
			ok(b.size.length()>.06 and b.size.length()<1.4 and b.size.y>.024,"safe model bounds "+key)
			ok(not ids.has(mesh.mesh.get_instance_id()),"distinct model slot "+key)
			ids[mesh.mesh.get_instance_id()]=key
		ok(app.g.take(key,1) and app.g.count(app.s.bag,key)==1,"canonical bag "+key)
		app.g.unload()
		var shelf:Dictionary=app.g.shelf(1)
		shelf.kind=item.equipment[0]
		app.tasks.refresh()
		ok(app.g.put(shelf,key,app.s.stock,1),"actual shelf "+key)
		app.g.set_item_retail(key,mini(app.g.price(key),app.g.buyer_price_limit(key,0)))
		var shopper=app.tasks.create(-1,0,Vector2(-1,1.8))
		shopper.job="choose"
		app.tasks.choose(shopper)
		ok(shopper.job=="shop","NPC chooses "+key)
		app.tasks.decide(shopper)
		ok(shopper.cargo.has(key),"NPC carries "+key)
		shopper.p=app.tasks.register(shopper.till)
		shopper.path=[]
		var previous:int=int(app.s.sold.get(key,0))
		var cash:int=app.s.cash
		ok(app.tasks.checkout(shopper.till),"cashier processed "+key)
		ok(app.s.cash>cash and int(app.s.sold.get(key,0))==previous+1,"receipt/cash "+key)
		app.s.npcs.erase(shopper)
	ok(app.save_game("amber-catalog-proof"),"trade receipts saved")
	var saved:Dictionary=Save.read("amber-catalog-proof")
	ok(not saved.is_empty(),"ordinary save API reads")
	if not saved.is_empty():
		for key:String in names: ok(int(saved.sold.get(key,0))==1,"sale retained in ledger "+key)
	if Save.survey_mode(): ok(not FileAccess.file_exists(Save.slot_path("amber-catalog-proof")),"survey leaves normal save alone")
	app.free()
	for i:int in 8: await process_frame
	print("AMBER CATALOG ",checks," checks; failures ",errs)
	quit(errs)
