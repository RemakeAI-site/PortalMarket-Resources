extends SceneTree
# Diagnostic root shell over the live old return volume; does not mount draft terrain.
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_test")
func ck(b:bool,n:String)->void:
	checks+=1
	if not b:failures+=1;printerr("AMBER PORTAL FAIL: ",n)
func _test()->void:
	var path:="res://scripts/amg_portal.gd"
	if not ResourceLoader.exists(path):
		ck(false,"ID9-specific authored return assembly is not installed")
		quit(1)
		return
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=9;state.pos=Vector3(0,.058,9.34)
	app.start(state)
	app.set_process(false);app.set_physics_process(false)
	var parent:Node3D=app.world.return_portal
	var old_collider:StaticBody3D
	for child:Node in parent.get_children():
		if child is StaticBody3D and str(child.get_meta("use",""))=="home":old_collider=child
	var previous_children:=parent.get_child_count()
	var script:=load(path) as Script
	var out:Node3D=script.build(app.a,parent,2)
	ck(out!=null and out.name=="AmberGoldenGate" and out.get_parent()==parent,"named local shell")
	ck(old_collider!=null and old_collider.get_parent()==parent,"canonical interaction remains")
	ck(parent.get_child_count()==previous_children+1,"only local shell appended")
	if out:
		ck(out.find_children("*","MeshInstance3D",true,false).size()>=3,"authored opaque geometry, glyph and membrane")
		ck(out.find_children("*","CollisionShape3D",true,false).is_empty(),"ornament never blocks portal")
		ck(out.has_node("ReturnToShop") and str(out.get_node("ReturnToShop").text)=="В МАГАЗИН","readable permanent return sign")
		ck(script.build(app.a,parent,0)==out and parent.get_child_count()==previous_children+1,"does not duplicate on quality rebind")
		var w:WeakRef=weakref(out)
		await app.travel(0)
		for _i in 3:await process_frame
		ck(int(app.s.world)==0 and app.shop!=null and w.get_ref()==null,"store regained and authored portal released")
	app.free()
	for _i in 3:await process_frame
	print("AMG PORTAL ",checks-failures,"/",checks)
	quit(failures)
