extends Node3D
## East yard / north viaduct. Visual follower, never a gameplay timer: the
## contract has already accepted, returned or paid for a batch when we hear it.
## One level-local clock. No collision, target, save or RNG changes.

const HOLDER := "CubMotion"
const WAGON := 18.80
const INLET := 21.10
const STRIDE := .60
const PITCH := 1.808/3.5 # One auger turn advances one physical flight.
const RELEASE := 2.64
const CYCLE := 5.20
const MAX_CHIPS := 9
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var app
var contract
var trolley: Node3D
var hook: Node3D
var ropes: Node3D
var winch: Node3D
var belt: Node3D
var screw: Node3D
var train: Node3D
var pickup: MeshInstance3D
var chips: MultiMeshInstance3D
var dust: MultiMeshInstance3D
var tier := 0
var quiet := false
var previous := 0
var waiting := 0
var carrying := 0
var returning := false
var cycle := -1.
var running := 0.
var motor := 0.
var feed := 0.
var coast := 0.
var idle := 0.
var railway := 4.5
var rail_delta := 0.
var yard_delta := 0.

static func attach(game,root: Node3D,q: int) -> void:
	if not is_instance_valid(root) or root.has_node(HOLDER): return
	var rig := root.get_node_or_null("CubIndustry") as Node3D
	if not rig: return
	for target in ["Traverse","Traverse/Hoist","Traverse/Falls","Traverse/Drum","OreBelt","Auger","OreShuttle"]:
		if not rig.get_node_or_null(target) is MeshInstance3D: return
	var driver = new()
	driver.name = HOLDER
	driver.app = game
	root.add_child(driver)
	driver._mount(rig,q)

static func quality(_app,root: Node3D,q: int) -> void:
	if not is_instance_valid(root): return
	var driver = root.get_node_or_null(HOLDER)
	if driver: driver._quality(q)

func _mount(rig: Node3D,q: int) -> void:
	trolley = rig.get_node("Traverse")
	hook = trolley.get_node("Hoist")
	ropes = trolley.get_node("Falls")
	winch = trolley.get_node("Drum")
	belt = rig.get_node("OreBelt")
	screw = rig.get_node("Auger")
	train = rig.get_node("OreShuttle")
	var finish := (hook as MeshInstance3D).material_override
	pickup = MeshInstance3D.new()
	pickup.name = &"MagneticShoe"
	pickup.mesh = _shoe()
	pickup.material_override = finish
	pickup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pickup)
	chips = _batch(&"LiftedOre",_splinter(),MAX_CHIPS,finish)
	_pose(-1.)
	_quality(q)
	contract = app.recon_activity
	if is_instance_valid(contract) and contract.world == 2:
		previous = _weight()
		contract.action_feedback.connect(_respond)

func _quality(q: int) -> void:
	tier = clampi(q,0,2)
	quiet = _reduced()
	if dust and (quiet or tier == 0): dust.visible = false
	if quiet:
		chips.visible = false
		waiting = 0
	if not quiet and tier > 0 and not dust: _make_dust()

func _reduced() -> bool:
	return bool(app._held_quiet) or bool(app.g.settings.get("reduced_motion",false)) or bool(app.g.settings.get("reduce_motion",false))

func _weight() -> int:
	# Cooling-down records keep their last mass until the two-day renewal.
	# Treat a paid batch as empty so the first dose after renewal also lifts.
	if contract.rec.get("claimed",false): return 0
	var kg: Variant = contract.state.get("kg",0)
	if not (kg is float or kg is int): return 0
	return int(kg) if kg >= 0 and kg <= 22 and kg == int(kg) else 0

func _respond(station: String,completed: bool) -> void:
	if station not in ["scoop","tray","scale"]: return
	var kg := _weight()
	var change := kg-previous
	previous = kg
	if _reduced(): return
	if quiet: _quality(tier)
	if completed:
		# The same signal also fires on claiming the reward. Do not start
		# another load then, or when the empty scale just describes the plan.
		if station == "scale" and contract.rec.get("ready",false) and kg == 22:
			running = maxf(running,4.2)
		return
	if kg == 0 and change < 0:
		# A load already airborne is physically returned to the hopper.
		# Cancel queued lifts, brake the feed, never teleport a full hook.
		waiting = 0
		returning = cycle >= 0.
		if cycle < .28: carrying = 0
		running = 0.
		coast = 2.5
		return
	if (station == "scoop" and change == 7) or (station == "tray" and change == 4):
		# Rapid clicks coalesce into at most one following transfer.
		waiting = mini(22,waiting+change)
		running = maxf(running,5.1 if change == 4 else 6.3)
		coast = 0.

func _process(delta: float) -> void:
	if not app.active() or int(app.s.world) != 2 or not is_visible_in_tree(): return
	if quiet != _reduced(): _quality(tier)
	if quiet: return
	var dt := minf(delta,.10)
	var eye: Vector3 = app.cam.global_position
	# Both regions are fixed. No per-frame searches, timers or view rays.
	var rail_d := eye.distance_squared_to(Vector3(7.6,4.2,-25.5))
	if rail_d < (1024. if tier == 0 else 2209.):
		rail_delta += dt
		if rail_delta >= (0. if tier>0 and rail_d<400. else .032):
			railway = fposmod(railway+rail_delta,22.)
			rail_delta = 0.
			# Coast into the stop, wait two seconds, then reverse without
			# turning the pantograph away from the contact wire.
			var progress := smoothstep(0.,9.,fposmod(railway,11.))
			var x := lerpf(-.40,15.60,progress if railway < 11. else 1.-progress)
			if not is_equal_approx(x,train.position.x): train.position.x = x
	var d := eye.distance_squared_to(Vector3(19.8,1.8,3.8))
	if d > 484. and cycle < 0. and waiting == 0 and motor == 0. and running == 0.: return
	yard_delta += dt
	if yard_delta < (0. if tier > 0 and d<225. else .032): return
	_advance(yard_delta,d)
	yard_delta = 0.

func _advance(dt: float,d: float) -> void:
	if cycle < 0. and waiting > 0:
		carrying = waiting
		waiting = 0
		cycle = 0.
		returning = false
	if cycle >= 0.:
		if returning and carrying == 0:
			# Reset while still lowering: wind straight back up, don't
			# run an empty crane all the way to the other end of the rail.
			cycle -= dt
		else:
			cycle += dt
		if cycle >= CYCLE or cycle < 0.:
			if not returning: running = maxf(running,1.4)
			cycle = -1.
			carrying = 0
			returning = false
		elif not returning and cycle >= RELEASE:
			running = maxf(running,2.4)
		_pose(cycle)
	running = maxf(0.,running-dt)
	coast = maxf(0.,coast-dt)
	# Even before the first action, the line periodically clears ore already
	# on the belt. The crane and the dust remain parked until a real feed.
	idle = fposmod(idle+dt,13.3)
	var target := .0
	if running > 0.: target = .57 if carrying > 4 else .43
	elif d<289. and coast == 0. and not returning and idle<7.2: target = .165
	motor = move_toward(motor,target,dt*(.97 if motor<target else .71))
	if motor > 0.:
		var step := motor*dt
		feed = fposmod(feed+step,STRIDE)
		belt.position.z = .45+feed
		screw.rotation.z = wrapf(screw.rotation.z-TAU*step/PITCH,-PI,PI)

func _pose(t: float) -> void:
	var out := smoothstep(1.02,2.55,t)
	var back := smoothstep(3.21,4.83,t)
	var take := smoothstep(0.,.36,t)
	var lift := smoothstep(.56,1.06,t)
	var park := smoothstep(4.81,CYCLE,t)
	trolley.position.x = lerpf(WAGON,INLET,out-back)
	var length := 1.34+.26*take-.54*lift+.28*park
	hook.position.y = -length
	ropes.scale.y = length
	winch.rotation.z = (1.34-length)/.19
	# Pin is inside the open eye of the forged hook. Only the shoe rocks,
	# not the rigid pulley or contact lines.
	pickup.position = trolley.position+hook.position-UP*.537
	pickup.rotation.z = -.056*sin(TAU*out)+.04*sin(TAU*back)
	var loaded := carrying > 0 and t>=.28 and t<RELEASE+.44
	chips.visible = loaded
	if loaded: _pour(t)
	if not dust: return
	var age := t-RELEASE-.19
	dust.visible = tier > 0 and carrying > 0 and age>=0. and age<.87
	if dust.visible: _mist(age)

func _pour(t: float) -> void:
	var n := mini(MAX_CHIPS,carrying)
	chips.multimesh.visible_instance_count = n
	chips.transform = pickup.transform
	for i in n:
		# Rounded cluster around a central shard; small pieces detach last.
		var a := (i-1)*TAU/(n-1.)
		var r := .18 if i else 0.
		var attach_at := smoothstep(.28+.009*i,.53+.009*i,t)
		var fall := maxf(0.,t-RELEASE-.015*i)
		var pos := Vector3(r*cos(a),-.404,r*sin(a))
		pos.y -= (1.-attach_at)*.43+4.90*fall*fall
		pos.z += fall*.36*cos(i*2.7)
		pos.x += fall*.28*sin(i*1.9)
		var spin := Basis(UP,a)*Basis(X,fall*(4.+.72*i))
		var size := (.91+.13*cos(i*2.41))*(1.-smoothstep(.23,.31,fall))
		chips.multimesh.set_instance_transform(i,Transform3D(spin.scaled(Vector3.ONE*maxf(.001,size)),pos))

func _batch(tag: StringName,mesh: Mesh,count: int,material: Material) -> MultiMeshInstance3D:
	var b := MultiMeshInstance3D.new()
	b.name = tag
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visible = false
	b.multimesh = MultiMesh.new()
	b.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	b.multimesh.use_colors = true
	b.multimesh.instance_count = count
	b.multimesh.mesh = mesh
	b.material_override = material
	for i in count: b.multimesh.set_instance_color(i,Color.WHITE)
	add_child(b)
	return b

# A brief soft plume of mineral fines on impact. Four tiny billboards
# share one material and one draw, absent on Fast and reduced motion.
func _make_dust() -> void:
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.,.45,1.])
	falloff.colors = PackedColorArray([Color.WHITE,Color(1.,1.,1.,.51),Color(1.,1.,1.,0.)])
	var map := GradientTexture2D.new()
	map.width = 32
	map.height = 32
	map.gradient = falloff
	map.fill = GradientTexture2D.FILL_RADIAL
	map.fill_from = Vector2(.5,.5)
	map.fill_to = Vector2(1.,.5)
	var m := StandardMaterial3D.new()
	m.albedo_texture = map
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	dust = _batch(&"HopperFines",QuadMesh.new(),4,m)
	dust.position = Vector3(INLET,2.12,.36)

func _mist(age: float) -> void:
	var n := 4 if tier > 1 else 2
	dust.multimesh.visible_instance_count = n
	for i in n:
		var u := clampf((age-.05*i)/.72,0.,1.)
		var p := Vector3((u*.31+.09)*cos(i*2.09),.013+u*.44,(.18+u*.25)*sin(i*2.09))
		var tint := Color("f5c69c") if i%2 else Color("e3cbf6")
		tint.a = .21*smoothstep(0.,.12,u)*(1.-smoothstep(.17,1.,u))
		dust.multimesh.set_instance_color(i,tint)
		dust.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(.19+.57*u)),p))

# The shoe and ore reuse the mill finish, including its material-local wear.
# Moving-light and metallic values occupy the same UVs as the fixed parts.
static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color,glow:=.0) -> void:
	st.set_normal((b-a).cross(c-a).normalized())
	st.set_color(color)
	st.set_uv(Vector2(.61,glow))
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)

static func _shoe() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Electrical lifting magnet: centre pin, turned casing, brass band
	# and copper windings.
	var profile := [
		[.0,.021], [.035,.021], [.035,-.069], [.068,-.095],
		[.075,-.12],[.182,-.132],[.285,-.168],[.289,-.192],
		[.248,-.192],[.248,-.242],[.307,-.242],[.307,-.274],
		[.283,-.278],[.283,-.305],[.0,-.305]]
	var paint := ["fbcc7a","f0aa4f","616981","293040","5c7080","1c666c","f2a854","233042","d27144","583d38","eeb053","1c252e","37435a","252f37"]
	for j in 12:
		var a := TAU*j/12.
		var b := TAU*(j+1)/12.
		var v := X*sin(a)+Z*cos(a)
		var w := X*sin(b)+Z*cos(b)
		for i in paint.size():
			var top: Vector3 = v*profile[i][0]+UP*profile[i][1]
			var edge: Vector3 = w*profile[i][0]+UP*profile[i][1]
			var down: Vector3 = v*profile[i+1][0]+UP*profile[i+1][1]
			var next: Vector3 = w*profile[i+1][0]+UP*profile[i+1][1]
			var col := Color(paint[i])
			if i==10 and j%2==0: col = Color("382f35")
			if i==8 and j%3==0: col = Color("ffac56")
			var light := .41 if i==8 else .0
			if top!=edge: _face(st,top,down,edge,col,light)
			if down!=next: _face(st,edge,down,next,col,light)
	st.index()
	return st.commit()

static func _splinter() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i*TAU/5.
		var b := (i+1)*TAU/5.
		var p := X*.084*sin(a)+Z*.073*cos(a)
		var v := X*.084*sin(b)+Z*.073*cos(b)
		var tone := Color("824da3").lerp(Color("cb7ae8"),.46+.41*sin(4.15*i))
		_face(st,p,v,UP*.118+X*.02,tone.lightened(.13),.18)
		_face(st,v,p,-UP*.106-Z*.029,tone,.21)
	return st.commit()
