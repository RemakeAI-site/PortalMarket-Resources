extends SceneTree
# Diagnostic for common app settings, not a physical route or a full cultivation run.
var app:Node
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_test")
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("AMG MODAL FAIL ",what)
func key(code:Key)->void:
	for down:bool in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		root.push_input(e,true)
func ticks(n:=2)->void:
	for i in n:await process_frame
func _test()->void:
	app=load("res://Main.tscn").instantiate()
	root.add_child(app)
	var state:Dictionary=app.survey_start_state()
	state.world=9;state.pos=Vector3(0,.1,9.34)
	app.g.settings.quality=0;app.g.settings.touch=false
	app.apply_settings()
	app.start(state);app.set_physics_process(false)
	var player_cam:Camera3D=app.cam
	var activity:Node=app.amber_activity
	if not is_instance_valid(activity) or not activity.targets.has("seed0"):
		printerr("AMG MODAL: missing physical target")
		quit(99)
		return
	var direction:Vector2=activity.field.stance.seed0
	app.player.position=Vector3(direction.x,app.world.amber_dry_y(direction.x,direction.y)+.058,direction.y)
	var model:Node3D=activity.targets.seed0
	var axis:Vector3=(model.global_position-player_cam.global_position).normalized()
	app.player.rotation.y=atan2(-axis.x,-axis.z)
	player_cam.rotation.x=asin(axis.y)
	await physics_frame
	app.ray()
	ck(app.focus=="amber:seed0","select original world-controlled aim ray")
	key(KEY_E)
	await ticks()
	ck(app.ui.page=="amber" and activity.site=="seed0" and not player_cam.current,"field lens and panel opened through E")
	ck(is_instance_valid(activity.panel.buttons.get("pick")),"first seed control is mounted")
	var old:Dictionary=activity.state.duplicate(true)
	var tags:Array[int]=[]
	for q:int in [2,1,0]:
		app.g.settings.quality=q
		app.apply_settings()
		await ticks()
		if not activity.panel.buttons.has("pick"):
			ck(false,"lost seed UI control while applying quality")
			break
		var b:Button=activity.panel.buttons["pick"]
		tags.append(b.get_instance_id())
		ck(b.is_visible_in_tree() and root.get_visible_rect().encloses(b.get_global_rect()),"quality rebind retains mouse/finger hit bounds")
		ck(not player_cam.current and activity.site=="seed0" and app.ui.live_shop_page(),"visual grade preserves camera view & live local time")
	ck(activity.state==old and tags.size()==3,"render-quality change not treated as an action")
	key(KEY_J)
	await ticks()
	ck(app.ui.page=="amber_catalogue","keyboard opens botanical catalogue")
	key(KEY_ESCAPE)
	await ticks()
	ck(app.ui.page=="amber" and activity.site=="seed0","catalogue back returns to same item")
	key(KEY_ESCAPE)
	await ticks(6)
	ck(app.ui.page=="" and activity.site=="" and player_cam.current,"close restores gameplay camera and input")
	var weak:WeakRef=weakref(activity)
	await app.travel(0)
	await ticks(5)
	ck(app.shop!=null and app.world==null and app.amber_activity==null,"shop start is unaware of Amber modal")
	ck(weak.get_ref()==null and app.cam.current,"activity released without a stale camera")
	app.free()
	await ticks()
	print("AMG MODAL QUALITY ",checks-failures,"/",checks)
	quit(failures)
