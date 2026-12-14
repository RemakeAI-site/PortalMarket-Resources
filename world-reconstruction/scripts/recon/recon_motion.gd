extends Node3D

# One level-owned driver. No timers, idle scan of scenery, or animation tracks on
# the interaction bodies. The engine's physics and gauge readings stay authoritative.
const DRIVER := "ReconstructionMotion"
const SHAFT := {
	3: "ReconstructedScenery/BureauOfMeasures/TransitPendulum",
	6: "ReconstructedScenery/CopperHeadworks/MillRotor"
}

var app
var activity
var shaft: Node3D
var world: int
var quality: int
var hands := {}
var moving: Array[Dictionary] = []
var scope: ShaderMaterial
var scope_from := Vector2.ZERO
var scope_at := Vector2.ZERO
var scope_to := Vector2.ZERO
var scope_start := -1.0
var await_renewal := false

static func apply(a, id: int, q: int) -> void:
	if id not in [1,2,3,5,6,7,8,9,10,11] or not is_instance_valid(a.level): return
	if a.level.has_node(DRIVER) or int(a.s.world) != id: return
	var driver = new()
	driver.name = DRIVER
	driver.app = a
	driver.world = id
	a.level.add_child(driver)
	driver._mount(q)

static func adjust_quality(a, id: int, q: int) -> void:
	if not is_instance_valid(a.level): return
	var driver = a.level.get_node_or_null(DRIVER)
	if driver and driver.world == id: driver._quality(q)

func _mount(q: int) -> void:
	activity = app.recon_activity
	if SHAFT.has(world): shaft = app.level.get_node_or_null(SHAFT[world]) as Node3D
	if is_instance_valid(activity):
		for spec: Dictionary in activity.cfg.stations:
			var site: Dictionary = activity.sites.get(spec.id,{})
			var head := site.get("mesh") as MeshInstance3D
			if not is_instance_valid(head): continue
			hands[spec.id] = {"mesh":head, "base":head.transform, "form":spec.form,
				"begin":0., "length":0., "start":0., "amount":0., "peak":0.}
		activity.action_feedback.connect(_on_action)
		if world == 10 and activity.module.has_method("angles"):
			var apron := app.level.get_node_or_null("ReconstructedScenery/OrbitalSettlement/DockingApron") as Node3D
			if apron: _install_scope(apron)
	_quality(q)

# s.time advances in discrete 1/12 s steps. accum is exactly the unconsumed
# game-time fraction. Combining them avoids visible judder and wall-clock drift.
func _now() -> float:
	return float(app.s.time) + float(app.accum)

func _quality(q: int) -> void:
	quality = q
	for hand in moving:
		if is_instance_valid(hand.mesh): hand.mesh.transform = hand.base
		hand.amount = 0.
		hand.length = 0.
	moving.clear()
	if is_instance_valid(shaft) and (quality == 0 or app._held_quiet):
		shaft.rotation.z = 0.
	if scope: _sync_scope(true)
	_update_processing()

func _update_processing() -> void:
	set_process((is_instance_valid(shaft) and quality > 0 and not app._held_quiet)
		or not moving.is_empty() or scope_start >= 0. or await_renewal)

func _on_action(key: String, completed: bool) -> void:
	if not hands.has(key) or not app.active(): return
	if scope: _sync_scope(quality == 0 or app._held_quiet)
	if not app._held_quiet:
		var hand: Dictionary = hands[key]
		# Retrigger from the current stroke instead of stacking tweens.
		if hand.length == 0.: moving.append(hand)
		hand.begin = _now()
		hand.start = hand.amount
		hand.length = .41 if completed else .28
		hand.peak = (1.15 if completed else 1.) * (.48 if quality == 0 else 1.)
	_update_processing()

func _process(_delta: float) -> void:
	if not app.playing or app.switching or not app.active(): return
	var t := _now()
	if is_instance_valid(shaft) and quality > 0 and not app._held_quiet:
		shaft.rotation.z = .23*sin(TAU*t/3.) if world == 3 else fposmod(t,33.)*TAU/33.
	if await_renewal and not activity.rec.get("claimed", false):
		_sync_scope(true)
	if scope_start >= 0.:
		var ramp := smoothstep(0., .22, t - scope_start)
		scope_at = scope_from.lerp(scope_to, ramp)
		scope.set_shader_parameter(&"flight_error", scope_at)
		if ramp >= 1.: scope_start = -1.
	for index in range(moving.size()-1, -1, -1):
		var hand: Dictionary = moving[index]
		var phase: float = (t-hand.begin)/hand.length
		if phase >= 1. or app._held_quiet or not is_instance_valid(hand.mesh):
			if is_instance_valid(hand.mesh): hand.mesh.transform = hand.base
			hand.amount = 0.
			hand.length = 0.
			moving.remove_at(index)
			continue
		var strength := lerpf(hand.start, hand.peak, smoothstep(0.,.32,phase)) * (1.-smoothstep(.32,1.,phase))
		hand.amount = strength
		_stroke(hand, strength)
	if moving.is_empty() and scope_start < 0. and not await_renewal:
		if quality == 0 or app._held_quiet or not is_instance_valid(shaft): set_process(false)

func _stroke(hand: Dictionary, amount: float) -> void:
	var pose: Transform3D = hand.base
	match hand.form:
		"dial", "valve":
			pose.basis = pose.basis.rotated(Vector3.RIGHT,-.21*amount).rotated(Vector3.UP,.54*amount)
			pose.origin.y -= .038*amount
		"lever":
			# Hinge at the bottom of the handle, not through its middle.
			var tilt := Basis(Vector3.RIGHT,.40*amount)
			var pin := pose.basis.y*.5
			pose.origin += tilt*pin - pin
			pose.basis = tilt*pose.basis
		"lens", "sigil":
			pose.origin.y += .041*amount
			pose.basis = pose.basis.rotated(Vector3.UP,.45*amount)
		_:
			pose.origin.y -= .036*amount
	hand.mesh.transform = pose

func _sync_scope(snap: bool) -> void:
	await_renewal = activity.rec.get("claimed",false)
	var pair: Vector2i = activity.module.angles(activity.state)
	scope_to = Vector2(pair)
	scope_from = scope_at
	if snap or scope_at == scope_to:
		scope_start = -1.
		scope_at = scope_to
		scope.set_shader_parameter(&"flight_error", scope_at)
	else:
		scope_start = _now()

# Both stock consoles share one small opaque surface (48 triangles). It covers
# the painted sample dots only within the instruments' existing turquoise rims.
func _install_scope(apron: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-5.23,5.23]:
		for i in 24:
			for p: Vector2 in [Vector2.ZERO, Vector2.from_angle(i*TAU/24.), Vector2.from_angle((i+1)*TAU/24.)]:
				st.set_uv(p)
				st.add_vertex(Vector3(x+.164*p.x,1.301+.164*p.y,.472))
	var screens := MeshInstance3D.new()
	screens.name = "ShuttleScopes"
	screens.mesh = st.commit()
	scope = ShaderMaterial.new()
	scope.shader = Shader.new()
	scope.shader.code = SCOPE_SHADER
	screens.material_override = scope
	screens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screens)
	screens.global_transform = apron.global_transform * Transform3D(Basis(Vector3.UP,PI*.5), Vector3(-10.9,0,-23.77))

# Course is horizontal, pitch vertical. The target box shows the two actual
# mechanical tolerances; no hidden timing, extra state or simulated telemetry.
const SCOPE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec2 flight_error;
void fragment() {
	vec2 p = UV * 15.0;
	float aa = max(0.06, fwidth(p.x) + fwidth(p.y)) * 0.40;
	vec3 cyan = vec3(.54,.87,.79);
	vec3 phosphor = vec3(.071,.174,.196) + vec3(.06,.09,.11)*(1.0-dot(UV,UV));
	vec2 a = abs(p);
	float axis = min(a.x,a.y);
	float tick = abs(mod(max(a.x,a.y)+1.5,3.0)-1.5);
	float marks = min(axis,max(tick,axis-1.0));
	vec2 target = a-vec2(2.0,1.0);
	float gate = abs(max(target.x,target.y));
	vec3 col = mix(phosphor,cyan, .68*(1.0-smoothstep(.22,.22+aa,marks)));
	col = mix(col,vec3(.90,1.,.84),1.0-smoothstep(.14,.14+aa,gate));
	vec2 d = abs(p - flight_error);
	float diamond = d.x+d.y;
	col = mix(col,vec3(.10,.12,.15),1.0-smoothstep(1.91,1.91+aa,diamond));
	bool locked = abs(flight_error.x)<=2.0 && abs(flight_error.y)<=1.0;
	vec3 mark = locked ? vec3(.59,1.,.69) : vec3(1.,.65,.23);
	ALBEDO = mix(col,mark,1.0-smoothstep(1.36,1.36+aa,diamond));
}
"""
