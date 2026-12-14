extends SceneTree
var total := 0
func _initialize() -> void: call_deferred("run")
func check(c:bool, detail:String) -> void:
	if not c:
		push_error("SALE_FAIL "+detail)
		quit(1)
		assert(c,detail)
	total += 1
func run() -> void:
	var a=load("res://scripts/main.gd").new()
	root.add_child(a)
	a.g.settings.quality=0
	a.start()
	var ids := [1,2,3,5,6,7,8,9,10,11]
	var products := ["l0","k0","h1","x5_0","x6_0","x7_0","x8_0","x9_0","x10_0","x11_0"]
	for idx in ids.size():
		var sku: String = products[idx]
		var item: Dictionary = a.g.items[sku]
		check(a.g.take(sku,1),sku+" bag accepts")
		a.g.unload()
		var rack = a.g.shelf(1)
		rack.kind = item.equipment[0]
		a.tasks.refresh()
		check(a.g.put(rack,sku,a.s.stock,1),sku+" display")
		a.g.set_item_retail(sku, mini(a.g.price(sku),a.g.buyer_price_limit(sku,0)))
		var before: int = a.s.sold.get(sku,0)
		var client = a.tasks.create(-1, 0, Vector2(-1,1.8))
		client.job = "choose"
		# Feed the real NPC choosing, walking and till code. Simulated test
		# customer is not a debug economy path exposed by the build.
		a.tasks.choose(client)
		check(client.job == "shop",sku+" buyer chooses")
		a.tasks.decide(client)
		check(client.cargo.has(sku),sku+" buyer takes")
		client.p = a.tasks.register(client.till)
		client.path = []
		check(a.tasks.checkout(client.till),sku+" checkout")
		check(int(a.s.sold.get(sku,0)) == before+1,sku+" sold")
		print(sku," sold at ",client.each)
	a.free()
	print("FAIR_SALE_CHECKS ",total)
	quit()
