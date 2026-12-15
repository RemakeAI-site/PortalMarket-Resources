extends SceneTree
const PRICES:=[126,164,210,434]
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_run")
func ok(v:bool,msg:String)->void:
	checks+=1
	if not v:failures+=1;push_error(msg)
func _run()->void:
	var app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.g.settings.quality=2
	app.apply_settings()
	app.start(app.survey_start_state())
	app.set_process(false)
	app.set_physics_process(false)
	var shelf:=Node3D.new()
	shelf.set_meta("slots",[])
	shelf.set_meta("assortment",[])
	app.level.add_child(shelf)
	# Geometry can be instanced in the initial store with no World 8 package.
	var signatures:Dictionary={}
	for i:int in range(4):
		var key:="x8_%d"%i
		var item:Dictionary=app.g.items[key]
		ok(int(item.price)==PRICES[i] and int(item.origin)==8,key+" retained SKU and price")
		var n:Node3D=app.a.product(shelf,Vector3(i*.451,1.66,0),key)
		var m:=n.get_child(0) as MeshInstance3D
		ok(m!=null and m.mesh!=null,key+" real 3D asset")
		if m and m.mesh:
			var b:AABB=m.transform*m.mesh.get_aabb()
			ok(b.size.x*n.scale.x<=.3761 and b.size.y*n.scale.y<=.2891 and b.size.z*n.scale.z<=.2951,key+" upper sale rack clearance")
			ok(not signatures.has(m.mesh.get_instance_id()),"unique mesh "+key)
			signatures[m.mesh.get_instance_id()]=key
		ok(app.g.take(key) and app.g.count(app.s.bag,key)==1,"old inventory accepts "+key)
	app.g.unload()
	for i:int in 4: ok(app.s.stock.get("x8_%d"%i)==1,"unchanged warehouse transfer "+str(i))
	app.free()
	for i in 12:await process_frame
	print("STF LEGACY GOODS ",checks-failures,"/",checks)
	quit(failures)
