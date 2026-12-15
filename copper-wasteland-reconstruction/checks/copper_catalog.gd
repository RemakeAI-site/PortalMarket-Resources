extends SceneTree
## Tests actual app inventory/store and 3D models. Raw-supply behavior and
## crafting ownership are tested separately on actual workbench routes.
const Save := preload("res://scripts/save.gd")
const COOKED := ["x6_4","x6_5","x6_6","x6_7"]
const LEGACY := {"x6_0":90,"x6_1":128,"x6_2":174,"x6_3":398}
var app: Node
var passed := 0
var failures := 0
func _initialize() -> void: call_deferred("_run")

func ok(v: bool, note: String) -> void:
	if v:
		passed+=1
	else:
		failures+=1
		push_error(note)

func _run() -> void:
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=0
	app.start(app.survey_start_state())
	app.set_process(false)
	app.set_physics_process(false)
	ok(app.shop != null,"shop scene retained")
	for key: String in LEGACY:
		ok(app.g.items.has(key) and int(app.g.items[key].price)==LEGACY[key],"original price remains: "+key)
	var scratch:=Node3D.new()
	app.level.add_child(scratch)
	var mesh_ids: Dictionary = {}
	for key: String in COOKED:
		ok(app.g.items.has(key),"new real shop SKU "+key)
		if not app.g.items.has(key): continue
		var item: Dictionary=app.g.items[key]
		ok(int(item.origin)==6,"product belongs to ID6")
		var model: Node3D=app.a.product(scratch,Vector3.ZERO,key)
		var piece:=model.get_child(0) as MeshInstance3D if model.get_child_count()>0 else null
		ok(is_instance_valid(piece) and piece.mesh!=null,"actual identifiable 3D product "+key)
		if piece and piece.mesh:
			var bounds:AABB=piece.mesh.get_aabb()
			ok(bounds.size.length()>0.075 and bounds.size.length()<1.4 and bounds.size.y>0.04,"shelf model scale "+key)
			ok(not mesh_ids.has(piece.mesh.get_instance_id()),"distinct model, not the same mesh/material swap")
			mesh_ids[piece.mesh.get_instance_id()]=key
		ok(app.g.take(key,1),"can place in real shared bag "+key)
		ok(app.g.count(app.s.bag,key)==1,"no synthetic special inventory used")
	ok(app.save_game("wave2-copper-catalog-bag"),"standard save preserves the four IDs")
	var bag_save: Dictionary=Save.read("wave2-copper-catalog-bag")
	ok(not bag_save.is_empty(),"bag save reads back")
	if not bag_save.is_empty():
		for k: String in COOKED: ok(int(bag_save.bag.get(k,0))==1,"save retains exactly one "+k)
	app.g.unload()
	for key: String in COOKED:
		if not app.g.items.has(key): continue
		var shelf: Dictionary=app.g.shelf(1)
		shelf.kind=app.g.items[key].equipment[0]
		app.tasks.refresh()
		ok(app.g.put(shelf,key,app.s.stock,1),"can display product "+key)
		app.g.set_item_retail(key,mini(app.g.price(key),app.g.buyer_price_limit(key,0)))
		var customer=app.tasks.create(-1,0,Vector2(-1,1.8))
		customer.job="choose"
		app.tasks.choose(customer)
		ok(customer.job=="shop","NPC chooses item "+key)
		app.tasks.decide(customer)
		ok(customer.cargo.has(key),"NPC carrying real item "+key)
		customer.p=app.tasks.register(customer.till)
		customer.path=[]
		var cash: int=app.s.cash
		var previous:int=int(app.s.sold.get(key,0))
		ok(app.tasks.checkout(customer.till),"cashier sold real item "+key)
		ok(app.s.cash>cash and int(app.s.sold.get(key,0))==previous+1,"sale logs money + history "+key)
		# One isolated purchase per loop: remove only the already-tested buyer.
		app.s.npcs.erase(customer)
	ok(app.save_game("wave2-copper-catalog-sales"),"standard save records transaction")
	var stored: Dictionary=Save.read("wave2-copper-catalog-sales")
	ok(not stored.is_empty(),"successful checkout persisted")
	if not stored.is_empty():
		for k: String in COOKED: ok(int(stored.sold.get(k,0))>=1,"stored sale "+k)
	if Save.survey_mode(): ok(not FileAccess.file_exists(Save.slot_path("wave2-copper-catalog-bag")),"isolated survey save")
	app.free()
	print("COPPER CATALOG passed=",passed," failed=",failures)
	quit(1 if failures else 0)
