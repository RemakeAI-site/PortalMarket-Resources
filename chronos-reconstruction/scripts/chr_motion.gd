extends Node3D
## Single visual follower for Chronos. Read the expedition's filtered seconds,
## never call local_rate() (it advances the puzzle), never write the save.
const NAME := "ClockworkDrive"
const LIGHT := "res://scripts/chr_light.gd"
const Z := Vector3.BACK
const UP := Vector3.UP
const KEY := &"chrono_motion"

class Shaft:
	var piece: Node3D
	var axis: Vector3
	var speed: float
	var phase: float
	var mount: Basis
	func _init(part: Node3D, spec: Dictionary) -> void:
		piece = part
		axis = spec.axis
		speed = spec.speed
		phase = spec.phase
		# The authored pose already contains phase, even on the satellite wheels.
		mount = part.basis*Basis(axis,-phase)
	func pose(t: float) -> void:
		piece.basis = mount*Basis(axis,wrapf(speed*t+phase,-PI,PI))

var _app
var _field
var _rig
var _lamps: GDScript
var _jewel: ShaderMaterial
var _train: Array[Shaft] = []
var _gimbals: Array[Shaft] = []
var _orrery: Node3D
var _axis: Basis
var _rotor: Node3D
var _film: ShaderMaterial
var _embers: CPUParticles3D
var _pointer: MeshInstance3D
var _zones: Array[MeshInstance3D] = []
var _quality := 0
var _quiet := false
var _state := 0.
var _seconds := 0.
var _previous := 0.
var _clock := PackedFloat64Array([-1.,-1.,-1.,-1.,-1.,-1.,-1.])
var _eye := Vector3.ZERO
var _planes: Array[Plane] = []
var _face := Vector3.ZERO
var _heart := Vector3.ZERO
var _west := Vector3.ZERO

static func attach(app,root: Node3D,q: int) -> void:
	if not is_instance_valid(root) or root.has_node(NAME) or int(app.s.world)!=3: return
	var driver = new()
	driver.name = NAME
	root.add_child(driver)
	driver._mount(app,root,q)

static func quality(_app_ref,root: Node3D,q: int) -> void:
	if not is_instance_valid(root): return
	var driver = root.get_node_or_null(NAME)
	if driver: driver._configure(q)

func _mount(app,root: Node3D,q: int) -> void:
	_app = app
	_field = app.recon_activity
	_previous = float(app.world.effect_time.local)
	_seconds = _previous
	if ResourceLoader.exists(LIGHT):
		_lamps = load(LIGHT)
		if not _lamps.has_method("resonance"): _lamps = null
	_rig = root.find_child("WestRegulator",true,false)
	if _rig:
		_rig.set_process(false)
		_west = _rig.to_global(Vector3(-1.,3.45,1.15))
		_rig.pose(_seconds)
	var tower := root.get_node_or_null("GrandChronometer") as Node3D
	if tower:
		_face = tower.to_global(UP*9.)
		var core := tower.get_node_or_null("HeartOfTime") as Node3D
		if core:
			_heart = core.global_position
			var gem := core.get_node_or_null("Sync") as MeshInstance3D
			if gem: _jewel = gem.material_override as ShaderMaterial
		for part in tower.find_children("*","Node3D",true,false):
			if not part.has_meta(KEY): continue
			var spec: Dictionary = part.get_meta(KEY)
			if spec.get("kind")!="spin": continue
			var arm := Shaft.new(part,spec)
			if core and core.is_ancestor_of(part): _gimbals.append(arm)
			else: _train.append(arm)
	_orrery = root.get_node_or_null("MeridianInstitutes/Observatory/Ecliptic")
	if _orrery:
		_orrery.set_process(false)
		_axis = _orrery.basis
	_gate(app.world.return_portal)
	_state = _target()
	_configure(q)

func _target() -> float:
	if not is_instance_valid(_field) or _field.world!=3: return 0.
	return 1. if _field.state.get("aligned",false) or _field.rec.get("ready",false) or _field.rec.get("claimed",false) else 0.

func _resonate() -> void:
	var glow := smoothstep(0.,1.,_state)
	if _jewel: _jewel.set_shader_parameter(&"alignment",glow)
	if _lamps: _lamps.resonance(get_parent(),glow)

func _reduced() -> bool:
	return _app._held_quiet or _app.g.settings.get("reduced_motion",false) or _app.g.settings.get("reduce_motion",false)

func _configure(tier: int) -> void:
	_quality = clampi(tier,0,2)
	_quiet = _reduced()
	var enabled := _quality>0 and not _quiet
	if _embers:
		_embers.emitting = enabled
		_embers.visible = enabled
		_embers.visibility_range_end = 12.
	if _pointer: _pointer.visible = _quality>0
	if enabled and _zones.is_empty(): _make_fields()
	for fx in _zones:
		fx.visible = enabled
		fx.visibility_range_end = 14. if _quality==1 else 21.
	if _quiet: _state = _target()
	_resonate()
	_clock.fill(-1.)

# Frustum planes are in world space; test whole trains, not teeth or individual
# gimbals. After culling every part resumes from the same absolute phase.
func _sample(slot: int,p: Vector3,r: float,d: float,far: float) -> bool:
	if d>far*far: return false
	var interval := .032 if _quality==0 else .0
	if d>225.: interval = .078 if _quality==0 else .043
	if _seconds-_clock[slot]<=interval: return false
	for plane in _planes:
		if plane.distance_to(p)>r: return false
	_clock[slot] = _seconds
	return true

func _process(_delta: float) -> void:
	if not is_instance_valid(_app) or not _app.world or int(_app.s.world)!=3 or not is_visible_in_tree(): return
	var source: float = _app.world.effect_time.local
	var dt := clampf(source-_previous,0.,.10)
	_previous = source
	var live: bool = _app.active()
	if _embers:
		var speed := 1. if live and not _quiet and _quality>0 else 0.
		if _embers.speed_scale!=speed: _embers.speed_scale=speed
	if not live: return
	if _quiet!=_reduced(): _configure(_quality)
	var target := _target()
	if _state!=target:
		_state = target if _quiet else move_toward(_state,target,dt/1.35)
		_resonate()
	if _quiet or dt<=0.: return
	_seconds += dt
	var camera: Camera3D = _app.cam
	_eye = camera.global_position
	_planes = camera.get_frustum()
	if _rig and _sample(0,_west,6.6,_eye.distance_squared_to(_west),50.):
		_rig.sample(_seconds,_eye)
	if not _train.is_empty() and _sample(1,_face,4.35,_eye.distance_squared_to(_face),54.):
		for shaft in _train: shaft.pose(_seconds)
	if not _gimbals.is_empty() and _sample(2,_heart,1.35,_eye.distance_squared_to(_heart),44.):
		for shaft in _gimbals: shaft.pose(_seconds)
	if _orrery and _sample(3,_orrery.global_position,1.65,_eye.distance_squared_to(_orrery.global_position),28.):
		_orrery.basis = _axis*Basis(UP,wrapf(.19*_seconds,-PI,PI))
	if _rotor and _sample(4,_rotor.global_position,1.6,_eye.distance_squared_to(_rotor.global_position),31.):
		_portal_pose()
	if _quality==0: return
	for i in _zones.size():
		var fx := _zones[i]
		var at := fx.global_position+UP*1.1
		if _sample(5+i,at,2.4,_eye.distance_squared_to(at),fx.visibility_range_end+1.):
			fx.material_override.set_shader_parameter(&"seconds",fmod(_seconds,720.))

func _gate(gate: Node3D) -> void:
	if not gate: return
	_rotor = gate.get_node_or_null("PortalRig/Rotor")
	if not _rotor: return
	_rotor.set_meta(&"chrono_drive",true)
	var clock := gate.get_node_or_null("PortalRig/PortalMembrane/GateClock")
	if clock:
		clock.set_process(false)
		_film = clock.surface
	for child in gate.get_children():
		if child is CPUParticles3D:
			_embers = child
			break
	# A split index and counterweight ride on the original moving arbor.
	# Follow the twelve flutes in the noncircular brass shell; no second ring.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var n := Vector3.RIGHT.rotated(Z,i*PI*.5)
		var tangent := n.cross(Z)
		var width := .064 if i==0 else .04
		var point := .854 if i==0 else .913
		var foot := n*1.055-Z*.224
		var nose := n*point-Z*.216
		var heel := n*1.09-Z*.201
		var ridge := n*.985-Z*.251
		var edge := [foot-tangent*width,nose,foot+tangent*width,heel]
		for k in 4:
			st.set_color(Color(["56b9b9","e9e9c2","a66a33","eda353"][k]) if i==0 else Color(["d19150","ffedb9","936332","d99c67"][k]))
			for p in [ridge,edge[k],edge[(k+1)%4]]: st.add_vertex(p)
	_pointer = MeshInstance3D.new()
	_pointer.name = "TravellingIndex"
	_pointer.mesh = st.commit()
	_pointer.visibility_range_end = 13.
	_pointer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	_pointer.material_override = mat
	_rotor.add_child(_pointer)
	_portal_pose()

func _portal_pose() -> void:
	var angle := wrapf(-.36*_seconds,-PI,PI)
	_rotor.basis = Basis(Z,angle)
	var flute := 1.+.027*cos(12.*angle)
	if _pointer.visible:
		_pointer.basis = Basis(Z,-angle)*Basis.from_scale(Vector3(.98*flute,1.09*flute,1.))*_rotor.basis
	if _film: _film.set_shader_parameter(&"motion_seconds",_seconds)

# One shared sparse mesh, rendered once per nearby plinth. The narrow wave
# strips never fill the centre. Tiny facing diamonds fade before eye contact.
func _make_fields() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 2:
		for i in 48:
			for k in [0,1,2,0,2,3]:
				var angle := TAU*(i+int(k==1 or k==2))/48.
				st.set_uv(Vector2(0.,float(j)*.5))
				st.set_uv2(Vector2(float(k>=2),sin(angle*6.)))
				st.add_vertex(Vector3(cos(angle),0.,sin(angle)))
	for i in 144:
		# 96 grains and twelve frozen four-bead traces suspended from the ribs.
		var stream := i<96
		var id := i if stream else floori(float(i-96)*.25)
		var h := fposmod(.73+id*.61803398875,1.)
		var s := fposmod(.13+id*.393747,1.)
		for k in [0,1,2,0,2,3]:
			st.set_uv(Vector2(1. if stream else 2.,h))
			st.set_uv2(Vector2(s,0. if stream else float(i%4)))
			st.add_vertex([Vector3.LEFT,UP,Vector3.RIGHT,-UP][k])
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-1.95,0.,-1.95),Vector3(3.9,2.5,3.9))
	var shader := Shader.new()
	shader.code = SAND
	for tag in ["SlowHour","FastHour"]:
		var seat := _app.level.get_node_or_null(tag) as Node3D
		if not seat: continue
		var fx := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter(&"slow",tag=="SlowHour")
		mat.set_shader_parameter(&"seconds",fmod(_seconds,720.))
		fx.name = "SuspendedTrace" if tag=="SlowHour" else "ReverseSand"
		fx.mesh = mesh
		fx.material_override = mat
		fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.visibility_range_end_margin = .5
		add_child(fx)
		fx.global_position = seat.global_position
		_zones.append(fx)

const SAND := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float seconds = 0.0;
uniform bool slow = false;
varying vec4 light;
void vertex() {
	float t = seconds*(slow ? 0.125 : 0.375);
	vec3 dye = slow ? vec3(0.31,0.93,1.) : vec3(1.,0.63,0.21);
	vec3 p;
	float alpha;
	if(UV.x<0.5) {
		float beat = fract(t+UV.y);
		float radius = mix(0.37,1.76,slow ? 1.-beat : beat);
		p = vec3(VERTEX.x,0.,VERTEX.z)*(radius+0.026*UV2.x);
		p.y = 0.073+0.012*UV2.y;
		alpha = 0.53*smoothstep(0.,0.19,beat)*(1.-smoothstep(0.64,1.,beat));
	} else {
		float seed = UV2.x;
		float h = fract(UV.y+t);
		float size = 0.012+0.011*seed;
		if(UV.x<1.5) {
			// A narrow waist above the pavement: the sand pours upward.
			float waist = abs(h*2.-1.);
			float r = 0.026+waist*waist*(0.17+seed*0.43);
			float a = 6.283185*(seed*3.+h*0.86);
			p = vec3(r*cos(a),0.18+h*1.93,-0.66+r*sin(a));
			alpha = 0.94*smoothstep(0.,0.12,h)*(1.-smoothstep(0.86,1.,h));
		} else {
			// Each pearl keeps its own three historical positions in space.
			float lag = UV2.y;
			float a = 6.283185*(UV.y+(slow ? -0.024 : 0.024)*lag);
			float arc = (slow ? 0.06 : 0.22)*sin(6.283185*t);
			p = vec3(1.29*cos(a+arc),1.46+0.58*cos(a*2.)+0.06*seed,-0.17+0.78*sin(a+arc));
			size *= 1.63-lag*0.29;
			alpha = 0.90-lag*0.21;
		}
		vec3 right = vec3(MODELVIEW_MATRIX[0].x,MODELVIEW_MATRIX[1].x,MODELVIEW_MATRIX[2].x);
		vec3 up = vec3(MODELVIEW_MATRIX[0].y,MODELVIEW_MATRIX[1].y,MODELVIEW_MATRIX[2].y);
		p += size*(right*VERTEX.x+up*VERTEX.y*(slow ? 1.43 : 1.92));
		dye = mix(dye,vec3(1.,0.99,0.91),0.16+seed*0.69);
	}
	float dist = length((MODELVIEW_MATRIX*vec4(p,1.)).xyz);
	light = vec4(dye,alpha*smoothstep(0.48,1.12,dist)*(1.-smoothstep(10.,19.,dist)));
	VERTEX = p;
}
void fragment() {
	ALBEDO = light.rgb;
	ALPHA = light.a;
}
"""
