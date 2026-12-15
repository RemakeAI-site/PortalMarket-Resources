extends SceneTree
# Diagnostic landmark geometry and ray probe; not a claim that the new game UI exists.
const TARGETS:Dictionary={
	"AmberPlanter1":Vector2(12.10,-4.47),"AmberPlanter2":Vector2(14.40,-3.68),"AmberPlanter3":Vector2(15.40,-3.48),
	"AmberObservation":Vector2(15.40,-1.69),"AmberPair":Vector2(12.06,-2.72),"AmberIrrigation":Vector2(11.94,-.34),
	"AmberSeedArchive":Vector2(-12.32,-3.40),"AmberResinMould":Vector2(-19.10,-.24),
	"AmberBotanyScope":Vector2(-19.55,-3.40),"AmberRoyalPlanter":Vector2(-13.36,-.12),
	"AmberResinTap":Vector2(-17.45,-6.57),"AmberRareTap":Vector2(-10.45,-18.53)
}
var good:=0
var bad:=0
func _initialize()->void:call_deferred("_test")
func ck(value:bool,what:String)->void:
	if value:good+=1
	else:bad+=1;printerr("AMG MARKER FAIL: ",what)
func _test()->void:
	var app:Node=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=9;state.pos=Vector3(0,.68,9.34);state.expeditions[9]={"step":3,"started":0.0,"opened":true,"claimed":false,"reads":true}
	app.start(state);app.set_process(false);app.set_physics_process(false)
	await physics_frame
	await physics_frame
	var space:PhysicsDirectSpaceState3D=app.player.get_world_3d().direct_space_state
	for name:String in TARGETS:
		var approach:Vector2=TARGETS[name]
		var marker:=app.level.find_child(name,true,false) as Marker3D
		ck(marker!=null,"missing "+name)
		if not marker:continue
		var point:=Vector3(approach.x,3.8,approach.y)
		var below:=Vector3(approach.x,-4.2,approach.y)
		var floor:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(point,below,1))
		ck(not floor.is_empty(),"no floor at "+name)
		if floor.is_empty():continue
		var y:float=app.world.amber_environment.restored_floor(Vector3(approach.x,.14,approach.y))
		ck(is_finite(y) and absf(y-float(floor.position.y))<1.17,"marker approach lies near fixture floor "+name)
		var eye:=Vector3(approach.x,y+1.57,approach.y)
		var target:=marker.global_position
		var distance:=eye.distance_to(target)
		ck(distance<3.19,"reach distance "+name)
		var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,1))
		var block:=false
		if not hit.is_empty():
			var obstruction:float=(hit.position as Vector3).distance_to(target)
			block=obstruction>.205
			if block:print("AMG OBSTRUCTION ",name," via ",hit.collider.name," remaining distance ",obstruction)
		ck(not block,"line of sight prior to the station face "+name)
	for i:int in 8:
		var seed:=app.level.find_child("AmberSeed%02d"%i,true,false) as Marker3D
		ck(seed!=null and seed.has_meta("kind"),"legacy-safe new seed anchor "+str(i))
	app.free()
	for _i in 8:await process_frame
	print("AMG MARKERS ",good,"/",good+bad)
	quit(bad)
