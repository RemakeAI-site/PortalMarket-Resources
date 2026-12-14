extends RefCounted

const GRAPHITE = preload("res://assets/rack/powder_coat.tres")
const PANEL = preload("res://portal_surfaces/lab_metal_panels.tres")


const METALS: = ["b68d60", "829e70", "a88bc1", "c49b62", "b68d60", "9dbccb", "bb7960", "71999e", "9d9fbb", "b78a54", "bab8a5", "ac95cb"]
const SHAPES: = [2.4, 2.1, 1.3, 2.0, 2.4, 1.55, 3.8, 2.85, 1.8, 2.3, 4.0, 1.55]
const ACCENTS: = ["edcb87", "a9ffd0", "e4b7ff", "ffd47e", "edcb87", "bdf2ff", "ffc298", "8bffec", "d1c7ff", "ffce78", "ffc597", "d5c6ff"]
const N: = 48
static var profiles: Dictionary = {}
static var film: Shader
static var current_world: = 0



class GateClock extends Node:
	var surface: ShaderMaterial
	var elapsed: = 0.0
	var visual_step: = 0.0
	func _process(delta: float) -> void :
		if delta <= 0.0 or not is_instance_valid(surface): return
		var step: = minf(0.055, delta)
		if visual_step == 0.0: visual_step = step
		visual_step = lerpf(visual_step, step, 0.44)
		elapsed += visual_step
		surface.set_shader_parameter("motion_seconds", elapsed)

static func point(t: float, id: int) -> Vector2:
	var s: = sin(t)
	var c: = cos(t)
	var e: = 2.0 / float(SHAPES[id])
	var modulation: = 1.0
	match id:
		1: modulation += 0.049 * cos(t * 5.0 + 0.65) + 0.026 * sin(t * 9.0)
		2: modulation += 0.033 * cos(t * 8.0)
		3: modulation += 0.027 * cos(t * 12.0)
		5: modulation += 0.06 * cos(t * 6.0)
		6: modulation += 0.025 * cos(t * 4.0)
		7: modulation += 0.05 * cos(t * 3.0 - 0.7)
		8: modulation += 0.064 * cos(t * 6.0)
		9: modulation += 0.062 * cos(t * 5.0 + PI)
		10: modulation += 0.016 * cos(t * 4.0)
		11: modulation += 0.065 * cos(t * 8.0)
	var p: = Vector2(signf(s) * pow(absf(s), e), signf(c) * pow(absf(c), e)) * modulation

	return p * Vector2(0.98, 1.09)

static func make(a, parent: Node3D, y: float, color: String, is_live: bool, theme: int, lab: bool) -> Node3D:
	var id: = clampi(theme if lab or current_world == 0 else current_world, 0, 11)
	var rig: Node3D = a.group(parent)
	rig.name = "PortalRig"
	rig.set_meta("signature", id)
	var center: = Vector3.UP * y
	var metal: = material(Color(METALS[id]), 0.52, 0.41)
	var outer: = material(Color(METALS[id]).darkened(0.4), 0.38, 0.58)
	var inset: = material(Color("182125"), 0.32, 0.63)
	var light: = material(Color(ACCENTS[id]) if is_live else Color("62696b"), 0.16, 0.52, 0.42 if is_live else 0.0)
	a.box(rig, Vector3(0, 0.065, -0.035), Vector3(2.4, 0.127, 0.69), GRAPHITE)
	a.box(rig, Vector3(0, 0.135, -0.018), Vector3(2.34, 0.033, 0.56), PANEL)
	if lab:
		a.box(rig, Vector3(0, y, -0.247), Vector3(2.39, 2.47, 0.061), GRAPHITE)
	for side in [-1, 1]:
		var x: = float(side)
		var lower: = point(2.53 * x, id) * 1.038
		var foot: = Vector3(x * 0.83, 0.148, -0.015)
		var joint: = center + Vector3(lower.x, lower.y, -0.015)
		var span: = joint - foot
		a.box(rig, (foot + joint) * 0.5, Vector3(0.19, span.length() + 0.16, 0.28), outer, Vector3(0, 0, atan2( - span.x, span.y)))
		a.box(rig, foot + Vector3(0, 0.065, 0), Vector3(0.39, 0.14, 0.44), metal)
		for z in [-0.205, 0.205]:
			a.box(rig, foot + Vector3(0, 0.135, z), Vector3(0.28, 0.018, 0.034), light)
	for i in 4:
		var outer_scale: float = [1.124, 1.077, 1.026, 0.996][i]
		var inner_scale: float = [1.075, 1.023, 0.992, 0.979][i]
		var depth: float = [0.2, 0.25, 0.215, 0.16][i]
		var piece: = spawn_mesh(rig, profile_mesh(id, outer_scale, inner_scale, depth), [outer, metal, inset, light][i], center)
		piece.name = ["StructuralShell", "InlaidMetal", "RecessedGasket", "LuminousFillet"][i]

	var amount: int = [8, 7, 8, 12, 8, 6, 6, 7, 6, 5, 8, 8][id]
	for i in amount:
		var t: = (float(i) + float(id % 3) * 0.17) * TAU / float(amount)
		var p: = point(t, id) * 1.085
		var tangent: = (point(t + 0.01, id) - point(t - 0.01, id)).normalized()
		var angle: = atan2(tangent.y, tangent.x)
		# Paired stepped catches shape the outer silhouette. Reuse the two box
		# batches instead of attaching extra surfaces, lights or particle nodes.
		var outward := Vector2(-tangent.y, tangent.x)
		if outward.dot(p) < 0: outward = -outward
		var fin := 0.094 if id in [2, 5, 8, 11] else (0.079 if id in [1, 7, 9] else 0.067)
		var width := 0.156 if id in [2, 3, 6, 10] else 0.109
		for z in ([0.138] if lab else [-0.138, 0.138]):
			var pos: = center + Vector3(p.x, p.y, z)
			var normal := Vector3(outward.x, outward.y, 0.0)
			a.box(rig, pos, Vector3(width, 0.101, 0.041), outer, Vector3(0, 0, angle))
			var clasp := pos + normal * (fin * 0.62) + Vector3(0, 0, signf(z) * 0.014)
			a.box(rig, clasp, Vector3(width * 0.56, fin, 0.057), outer, Vector3(0, 0, angle))
			a.box(rig, clasp + Vector3(0, 0, signf(z) * 0.031), Vector3(width * 0.34, fin * 0.59, 0.012), light, Vector3(0, 0, angle))
			a.box(rig, pos - normal * 0.019 + Vector3(0, 0, signf(z) * 0.024), Vector3(width * 0.81, 0.014, 0.011), light, Vector3(0, 0, angle))
	var rotor: Node3D = a.group(rig, center)
	rotor.name = "Rotor"

	if is_live:
		var mat: = ShaderMaterial.new()
		mat.shader = membrane_shader()
		mat.set_shader_parameter("tint", Color(color))
		mat.set_shader_parameter("theme", id)
		var face: = spawn_mesh(rig, disk_mesh(id), mat, center + Vector3(0, 0, 0.018))
		face.name = "PortalMembrane"
		var clk: = GateClock.new()
		clk.name = "GateClock"
		clk.surface = mat
		face.add_child(clk)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var center_gem: MeshInstance3D = a.box(rotor, Vector3(0, 0, 0.075), Vector3(0.088, 0.088, 0.048), light, Vector3(0, 0, PI * 0.25))
		center_gem.visible = id == 3
		center_gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var m: = material(Color("273338"), 0.24, 0.79)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		spawn_mesh(rig, disk_mesh(id), m, center)
		for i in 5:
			var h: = float(i - 2) * 0.223
			a.box(rig, center + Vector3(0, h, 0.045), Vector3(1.11, 0.014, 0.023), inset)
	atelier(a, rig, y, id, is_live, 1.0)
	if not lab: atelier(a, rig, y, id, is_live, -1.0)
	a.batch(rig)
	return rotor

static func spawn_mesh(parent: Node3D, mesh: Mesh, mat: Material, p: Vector3) -> MeshInstance3D:
	var n: = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	parent.add_child(n)
	n.position = p
	return n

static func material(c: Color, metal: float, rough: float, energy: float = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if energy > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
	return m

static func xy(t: float, id: int, scale: float, z: float) -> Vector3:
	var p: = point(t, id) * scale
	return Vector3(p.x, p.y, z)

static func profile_mesh(id: int, hi: float, lo: float, d: float) -> Mesh:
	var key: = "%d/%.3f" % [id, hi]
	if profiles.has(key): return profiles[key]
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var b: = minf(0.013, (hi - lo) * 0.28)
	var steps: = [Vector2(hi, - d * 0.38), Vector2(hi, d * 0.38), Vector2(hi - b, d * 0.5), Vector2(lo + b, d * 0.5), Vector2(lo, d * 0.38), Vector2(lo, - d * 0.38), Vector2(lo + b, - d * 0.5), Vector2(hi - b, - d * 0.5)]
	for i in N:
		var t0: = TAU * float(i) / N
		var t1: = TAU * float(i + 1) / N
		for j in steps.size():
			var a: Vector2 = steps[j]
			var b2: Vector2 = steps[(j + 1) % steps.size()]
			var u: = xy(t0, id, a.x, a.y)
			var v: = xy(t0, id, b2.x, b2.y)
			var w: = xy(t1, id, b2.x, b2.y)
			var x: = xy(t1, id, a.x, a.y)
			for p in [u, w, v, u, x, w]:
				st.add_vertex(p)
	st.generate_normals()
	var mesh: = st.commit()
	profiles[key] = mesh
	return mesh

static func disk_mesh(id: int) -> Mesh:
	var key: = "disk%d" % id
	if profiles.has(key): return profiles[key]
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		for p in [Vector3.ZERO, xy(TAU * float(i) / N, id, 0.988, 0), xy(TAU * float(i + 1) / N, id, 0.988, 0)]:
			# The exact fan coordinate follows every non-circular aperture; no
			# disc mask or discard clips the corners of the square and star gates.
			st.set_uv2(Vector2(0.0 if p == Vector3.ZERO else 1.0, 0.0))
			st.set_uv(Vector2(p.x, p.y) / Vector2(0.98, 1.09) * 0.5 + Vector2.ONE * 0.5)
			st.add_vertex(p)
	var m: = st.commit()
	profiles[key] = m
	return m



static func atelier(a, rig: Node3D, y: float, id: int, live: bool, facing: float) -> void :
	var p: = Node3D.new()
	p.name = "WorldCraft_%02d" % id
	rig.add_child(p)
	p.position.z = 0.163 * facing
	p.rotation.y = PI if facing < 0 else 0.0
	var warm: = material(Color("b38850"), 0.54, 0.43)
	var shade: = material(Color(METALS[id]).darkened(0.3), 0.34, 0.54)
	var plate: = material(Color(METALS[id]), 0.3, 0.53)
	var light: = material(Color(ACCENTS[id]).lerp(Color("f3eddc"), 0.24), 0.2, 0.43, 0.19 if live else 0.0)
	var glass: = material(Color(ACCENTS[id]).darkened(0.28), 0.24, 0.33, 0.09 if live else 0.0)
	var gem: Mesh = a.shape("gem")
	var crown: = y + point(0.0, id).y

	match id:
		1:
			for side in [-1, 1]:
				for i in 7:
					var f: = float(i)
					var v: = point((0.58 + f * 0.16) * side, id) * 1.038
					var v2: = point((0.58 + (f + 1) * 0.16) * side, id) * 1.038
					var pos: = Vector3(v.x, y + v.y, 0.006)
					link(a, p, pos, Vector3(v2.x, y + v2.y, 0.006), 0.026, warm)
					stone(p, gem, pos + Vector3(0.021 * side, 0.027, 0.025), Vector3(0.067, 0.122, 0.032), light, 0.6 * side)
		2:
			for side in [-1, 1]:
				for i in 3:
					var t: = float(side) * (0.67 + float(i) * 0.37)
					var v: = point(t, id) * 1.06
					var pos: = Vector3(v.x, y + v.y, 0.031)
					a.box(p, pos - Vector3(0, 0, 0.022), Vector3(0.185, 0.137, 0.074), shade, Vector3(0, 0, -0.51 * side))
					stone(p, gem, pos + Vector3(-0.027 * side, 0.019, 0.012), Vector3(0.102, 0.197, 0.085), glass, -0.47 * side)
					stone(p, gem, pos + Vector3(0.052 * side, -0.026, 0.009), Vector3(0.061, 0.106, 0.071), light, 0.45 * side)
		3:
			for i in 36:
				var t: = TAU * float(i) / 36.0
				var v: = point(t, id) * 1.057
				var h: = 0.069 if i % 9 == 0 else (0.047 if i % 3 == 0 else 0.026)
				a.box(p, Vector3(v.x, y + v.y, 0.008), Vector3(0.018, h, 0.022), light if i % 9 == 0 else warm, Vector3(0, 0, - t))
			for i in 3:
				a.box(p, Vector3((i - 1) * 0.055, crown + 0.094, 0.005), Vector3(0.032, 0.098, 0.045), warm)
		5:
			for i in 6:
				var t: = TAU * float(i) / 6.0
				var v: = point(t, id) * 1.061
				var pos: = Vector3(v.x, y + v.y, 0.016)
				stone(p, gem, pos, Vector3(0.12, 0.204, 0.098), glass, - t)
				for s in [-1, 1]:
					link(a, p, pos, pos + Vector3(0.11 * s * cos(t), -0.11 * s * sin(t), 0), 0.014, light)
		6:
			for side in [-1, 1]:
				for i in 3:
					var v: = point(float(side) * (0.69 + float(i) * 0.85), id) * 1.044
					var pos: = Vector3(v.x, y + v.y, 0.012)
					a.box(p, pos, Vector3(0.13, 0.142, 0.041), warm, Vector3(0, 0, float(side) * 0.34))
					for b in [-1, 1]:
						stone(p, gem, pos + Vector3(0, float(b) * 0.035, 0.034), Vector3.ONE * 0.031, shade)
		7:
			for i in 16:
				var t: = TAU * float(i) / 16.0
				var v: = point(t, id) * 1.051
				stone(p, gem, Vector3(v.x, y + v.y, 0.032), Vector3.ONE * 0.059, warm)
			for side in [-1, 1]:
				var s: = float(side)
				var root: = Vector3(s * 0.91, 0.23, 0.11)
				var fork: = root + Vector3(s * 0.077, 0.16, 0)
				link(a, p, root, fork, 0.038, plate)
				for i in 3:
					link(a, p, fork, fork + Vector3((i - 1) * 0.075, 0.15 - 0.042 * abs(i - 1), 0.01), 0.02, plate)
		8:
			for s in [-1, 1]:
				var v: = point(float(s) * 0.88, id) * 1.053
				var pos: = Vector3(v.x, y + v.y, 0.023)
				for i in 4:
					a.box(p, pos + Vector3(0, (i - 1.5) * 0.043, 0), Vector3(0.16 - i * 0.014, 0.028, 0.084), light if i == 3 else plate)
				stone(p, gem, pos + Vector3(0, 0.117, 0.019), Vector3(0.061, 0.093, 0.064), glass)
		9:
			for s in [-1, 1]:
				for i in 4:
					var t: = float(s) * (0.47 + 0.39 * i)
					var v: = point(t, id) * 1.05
					var pos: = Vector3(v.x, y + v.y, 0.012)
					var end: = pos + Vector3(0.044 * s, -0.08, 0.037)
					link(a, p, pos, end, 0.022, warm)
					stone(p, gem, end, Vector3(0.073, 0.124, 0.073), glass, -0.29 * s)
		10:
			for i in 10:
				var t: = TAU * float(i) / 10.0
				var v: = point(t, id) * 1.055
				var pos: = Vector3(v.x, y + v.y, 0.017)
				a.box(p, pos, Vector3(0.117, 0.066, 0.04), plate, Vector3(0, 0, - t))
				a.box(p, pos + Vector3(0, 0, 0.025), Vector3(0.071, 0.02, 0.012), light, Vector3(0, 0, - t))
		11:
			for i in 8:
				var t: = TAU * float(i) / 8.0
				var v: = point(t, id) * 1.049
				var l: = 0.165 if i % 2 == 0 else 0.104
				var pos: = Vector3(v.x, y + v.y, 0.026)
				stone(p, gem, pos, Vector3(0.076, l, 0.05), warm, - t)
				stone(p, gem, pos + Vector3(0, 0, 0.037), Vector3.ONE * 0.058, light)
		_: pass
	for s in [-1, 1]:
		var x: = 0.79 * float(s)
		a.box(p, Vector3(x, 0.095, 0.138), Vector3(0.36, 0.067, 0.213), shade)
		a.box(p, Vector3(x, 0.136, 0.145), Vector3(0.295, 0.018, 0.152), plate)
		for j in 3:
			a.box(p, Vector3(x + (j - 1) * 0.077, 0.108, 0.251), Vector3(0.038, 0.014, 0.016), light)
	a.batch(p)

static func stone(p: Node3D, gem: Mesh, pos: Vector3, size: Vector3, mat: Material, z: float = 0.0) -> void :
	var m: = spawn_mesh(p, gem, mat, pos)
	m.scale = size
	m.rotation.z = z

static func link(a, p: Node3D, from: Vector3, to: Vector3, w: float, mat: Material) -> void :
	var d: = to - from
	var b: MeshInstance3D = a.box(p, (from + to) * 0.5, Vector3(w, d.length() + w * 0.54, w), mat)
	b.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(w, d.length() + w * 0.54, w))
static func membrane_shader() -> Shader:
	if film: return film
	film = Shader.new()
	film.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.4,0.9,0.82,1.0);
uniform int theme = 0;
uniform float motion_seconds = 0.0;
float line(float x,float w,float aa) { return 1.0-smoothstep(w,w+max(0.002,aa),abs(x)); }
float band(float x,float w,float aa) { return line(fract(x)-0.5,w,aa); }
float hash(vec2 p) { return fract(sin(dot(mod(p,251.0),vec2(119.3,217.1)))*43758.54); }
float specks(vec2 p,float t,float k,float aa) {
	vec2 cell=floor(p);
	float h=hash(cell);
	vec2 local=fract(p)-vec2(0.18+0.64*h,0.18+0.64*hash(cell+vec2(13.0,41.0)));
	// Stable subpixel coverage; never let a bright fleck spill across a
	// grid-cell boundary. Crowded subpixel detail fades instead of shimmering.
	float size=0.040+h*0.037;
	float edge=min(0.094,aa);
	float visible_detail=1.0-smoothstep(0.095,0.34,aa);
	return visible_detail*(1.0-smoothstep(size,size+edge,length(local)))*smoothstep(k,k+0.12,h)*(0.60+0.40*sin(h*45.0+t));
}
// Orthographic projection of the viewer in the gate frame. The camera, not
// TIME, moves the far plane. Compute once per vertex for both sides of a rig.
varying vec2 view_shift;
void vertex() {
	vec3 eye=-MODELVIEW_MATRIX[3].xyz;
	vec2 lateral=vec2(dot(eye,normalize(MODELVIEW_MATRIX[0].xyz)),
		dot(eye,normalize(MODELVIEW_MATRIX[1].xyz)));
	view_shift=0.21*lateral/max(length(eye),0.42);
}
float above(float d,float w) { return smoothstep(-w,w,d); }
float disc(float d,float radius,float w) { return 1.0-smoothstep(radius-w,radius+w,d); }
float stroke(vec2 q,vec2 a,vec2 b,float thickness,float w) {
	vec2 ab=b-a;
	return line(length(q-a-ab*clamp(dot(q-a,ab)/max(0.0001,dot(ab,ab)),0.0,1.0)),thickness,w);
}
// Layered, lit silhouettes inside the film. No scene-copy, framebuffer, depth
// texture, post effect, alpha blend, light, particle emitter or auxiliary pass.
void fragment() {
	vec2 lens=UV*2.0-1.0;
	float rim=UV2.x;
	vec2 far_p=lens-view_shift;
	vec2 p=lens-view_shift*0.32;
	vec3 scene=vec3(0.018,0.024,0.043);
	float veil=0.73;
	float lines=1.0;
	float t=motion_seconds;
	float r=length(p);
	float a=atan(p.y,p.x+0.0001);
	float px=clamp(length(fwidth(p)),0.002,0.1);
	float core=exp(-r*r*5.0);
	float fade=1.0-smoothstep(0.67,1.22,r);
	float sheet=0.0, tracer=0.0, points=0.0;
	float spark=0.0;
	float detail=1.0-smoothstep(0.021,0.066,px);
	vec3 accent=mix(tint.rgb,vec3(1.0,0.83,0.57),0.22);
	if(theme==1) {
		// Lumoria: curtains of bioluminescence above suspended spores.
		float f=p.x*3.1+sin(p.y*4.6+t*0.52)*0.43+sin(p.y*2.2-t*0.32)*0.42;
		sheet=(0.5+0.5*cos(f*6.28318))*exp(-abs(p.y)*1.6);
		tracer=band(f,0.012,px*3.0)*exp(-abs(p.y)*1.6);
		vec2 drift=vec2(0.47*sin(t*0.44+p.y*3.1),-t*0.72);
		points=specks(p*15.0+drift,t,0.74,px*5.5);
		// Rising shafts alternately ignite on the two sides of the arch.
		spark=0.44*sheet*(0.5+0.5*sin(p.y*6.2-t*1.52+sin(p.x*4.3)*2.8));
		accent=vec3(0.55,0.92,0.72);
		// Moonlit forest: distant canopy, a ribbon of water, paired caps.
		vec2 q=far_p;
		float moon=length(q-vec2(0.18,0.28));
		float canopy=0.09+0.078*sin(6.7*q.x+0.4)+0.045*sin(17.0*q.x);
		float trees=abs(fract(q.x*10.0+0.35)-0.5)*0.27;
		float ridge=above(canopy-trees-q.y,px);
		float near_bank=above(0.51*abs(p.x)-0.34+0.045*sin(11.0*p.x)-p.y,px);
		float creek=disc(abs(p.x+0.09*sin(8.5*p.y+t*0.23)),max(0.013,-p.y*0.31),px);
		scene=mix(vec3(0.024,0.23,0.26),vec3(0.013,0.045,0.16),smoothstep(0.02,0.83,q.y));
		scene+=vec3(0.34,0.78,0.52)*exp(-moon*4.3)+vec3(0.64,0.55,0.43)*disc(moon,0.136,px);
		scene=mix(scene,vec3(0.019,0.14,0.16),ridge);
		scene=mix(scene,vec3(0.008,0.044,0.091)+vec3(0.09,0.51,0.52)*creek*(0.6+0.15*sin(52.0*p.y+t)),near_bank);
		vec2 cap=vec2(abs(lens.x)-0.49,lens.y+0.13+0.139*sign(lens.x));
		cap*=vec2(1.0,1.32);
		float hood=disc(length(cap),0.191,px)*above(cap.y+0.016,px);
		float stem=disc(abs(cap.x+0.024*sin(cap.y*10.0)),0.029,px)*above(-cap.y,px)*above(cap.y+0.45,px);
		scene=mix(scene,vec3(0.017,0.11,0.104),stem);
		scene=mix(scene,vec3(0.08,0.57,0.42)+vec3(0.31,0.40,0.19)*smoothstep(0.0,0.15,cap.y),hood);
		scene+=vec3(0.6,0.86,0.38)*line(cap.y,0.006,px)*disc(abs(cap.x),0.181,px);
		veil=0.46-0.31*near_bank;
		lines=0.61;
	} else if(theme==2) {
		// Cubarium: crossing planes of a crystal, not concentric rings.
		vec2 q=vec2(0.72*p.x+0.49*p.y,-0.47*p.x+0.70*p.y);
		float facet=(q.x-0.58*q.y)*4.0;
		float layer=fract(facet);
		layer=mix(0.5,layer,smoothstep(0.0,px*3.8,min(layer,1.0-layer)));
		float plane=fract((q.x+q.y*0.93)*3.1);
		float wedge=smoothstep(0.44-px*2.7,0.44+px*2.7,plane)*(1.0-smoothstep(1.0-px*3.1,1.0,plane));
		sheet=(0.08+0.53*layer)*wedge+0.23*(1.0-layer);
		spark=0.43*band(q.x*0.54+q.y*0.14-t*0.117,0.009,0.081)*(wedge+0.28);
		tracer=max(band(facet,0.013,px*3.0)*0.55,band(plane,0.012,px*2.8))*max(0.16,0.5+0.5*cos((r-t*0.35)*5.0));
		points=band(q.x*4.0,0.023,px*2.2)*band(q.y*4.0,0.018,px*2.4);
		accent=vec3(0.82,0.67,1.0);
		// Birefringent core crystal. Cut planes and a displaced travelling glint.
		vec2 cut=p;
		cut.y-=0.037*sin(t*0.85);
		vec2 mirror=vec2(abs(cut.x),cut.y);
		float crown=0.59-cut.y-1.29*mirror.x;
		float tip=0.56+cut.y-1.64*mirror.x;
		float sdf=min(min(crown,tip),0.301-mirror.x);
		float gem=above(sdf,px*1.35);
		float bevel=0.18-abs(cut.y)*0.314-mirror.x;
		float flute=above(bevel,px);
		float plane_right=above(cut.x,px);
		vec3 gem_tint=mix(vec3(0.33,0.083,0.64),vec3(0.78,0.44,0.97),plane_right);
		gem_tint=mix(gem_tint,mix(vec3(0.56,0.37,0.91),vec3(0.22,0.13,0.61),plane_right),flute);
		gem_tint+=vec3(0.15,0.25,0.29)*above(cut.y-0.28*cut.x-0.07,px);
		scene=vec3(0.042,0.025,0.10)+vec3(0.34,0.13,0.49)*exp(-abs(sdf)*6.0);
		scene=mix(scene,gem_tint,gem);
		float rib=max(line(cut.y-0.28*cut.x-0.07,0.004,px),line(bevel,0.004,px));
		scene+=vec3(0.79,0.67,0.98)*(0.64*line(sdf,0.007,px)+0.38*gem*rib);
		scene+=vec3(0.61,0.96,1.0)*gem*band(cut.y+cut.x*0.33-t*0.21,0.009,0.088)*0.47;
		veil=0.79-0.69*gem;
		lines=0.81-0.55*gem;
	} else if(theme==3) {
		// Chronos: escapement dial, hands and a continuous brass sweep.
		float clock=a/6.28318;
		sheet=0.30+0.14*cos(12.0*a)*smoothstep(0.23,0.73,r);
		float rims=line(r-0.74,0.005,px)+line(r-0.52,0.004,px)*0.42;
		float ticks=band(clock*24.0,0.052,min(0.16,px*2.5))*smoothstep(0.65,0.69,r)*(1.0-smoothstep(0.74,0.77,r));
		vec2 minute_dir=vec2(cos(t*0.36),-sin(t*0.36));
		vec2 hour_dir=vec2(cos(1.95-t*0.03),sin(1.95-t*0.03));
		float hand=line(dot(p,vec2(-minute_dir.y,minute_dir.x)),0.008,px)*smoothstep(-0.02,0.02,dot(p,minute_dir))*(1.0-smoothstep(0.60,0.63,r));
		float other=line(dot(p,vec2(-hour_dir.y,hour_dir.x)),0.015,px)*smoothstep(-0.02,0.02,dot(p,hour_dir))*(1.0-smoothstep(0.38,0.41,r));
		spark=0.52*other+0.61*line(length(p-minute_dir*0.705),0.015,0.048+px);
		tracer=clamp(rims*0.63+ticks+hand,0.0,1.0);
		points=line(r-0.084,0.007,px);
		// Gilt, layered astronomical dial with alternating enamel crescents.
		float gear=0.46+0.019*cos(24.0*a-t*0.81);
		float dial=disc(r,0.737,px);
		float gold=line(r-gear,0.005,px)+line(r-0.612,0.003,px)*0.57;
		float mark=line(sin(a*6.0)*r,0.024,px)*line(r-0.665,0.031,px);
		float rose=0.24+0.16*cos(6.0*a+t*0.19);
		float scroll=line(r-rose,0.003,px)*0.28*detail;
		scene=mix(vec3(0.11,0.047,0.032),vec3(0.014,0.111,0.152)+vec3(0.025,0.08,0.099)*cos(12.0*a)*smoothstep(0.37,0.62,r),dial);
		scene+=vec3(0.97,0.67,0.29)*(gold*0.54+mark*0.76+scroll+0.81*disc(r,0.061,px));
		scene+=vec3(1.0,0.75,0.38)*(0.21*exp(-abs(r-0.73)*20.0)+0.21*exp(-r*5.2));
		scene+=vec3(0.59,0.46,0.17)*(hand+other);
		veil=0.35;
		lines=1.58;
	} else if(theme==5) {
		// Frost Archive: six-branched ice with moving drifting flecks.
		float crystal=abs(sin(a*3.0))*r;
		float axial=line(crystal,0.006,px)*smoothstep(0.09,0.19,r)*(1.0-smoothstep(0.72,0.86,r));
		float spur=band((r+crystal*1.52)*5.4,0.016,px*3.0)*exp(-crystal*17.0);
		sheet=0.08+0.32*exp(-crystal*12.0)+0.14*cos(r*22.0-t*0.58);
		float growth=r-0.46-0.34*sin(t*0.69);
		tracer=(axial*0.66+spur*0.35)*(1.0-0.48*smoothstep(-0.09,0.09,growth));
		spark=0.62*line(growth,0.015,0.095)*exp(-crystal*14.0);
		points=specks(p*16.0+vec2(t*0.17,t*0.47),t,0.73,px*6.0);
		accent=vec3(0.76,0.92,1.0);
		// The sixfold flake has two split tines and faceted terminal diamonds.
		float ray=mod(a+0.5235988,1.0471976)-0.5235988;
		vec2 arm=vec2(cos(ray),abs(sin(ray)))*r;
		float ice=max(line(arm.y,0.013,px)*disc(r,0.635,px),
			stroke(arm,vec2(0.30,0.0),vec2(0.455,0.145),0.009,px));
		ice=max(ice,stroke(arm,vec2(0.469,0.0),vec2(0.565,0.098),0.009,px));
		ice=max(ice,line(abs(arm.x-0.175)+arm.y*0.89-0.103,0.006,px));
		ice=max(ice,disc(abs(arm.x-0.631)+arm.y*1.8,0.055,px));
		float curtain=0.31+sin(5.3*far_p.x+t*0.36)*0.11+0.053*sin(14.2*far_p.x-t*0.31);
		float aurora=exp(-abs(far_p.y-curtain)*6.9)*(0.7+0.3*sin(24.0*far_p.x-t*0.41));
		scene=vec3(0.027,0.071,0.21)+vec3(0.05,0.38,0.31)*aurora+vec3(0.07,0.19,0.32)*core;
		scene+=vec3(0.16,0.32,0.48)*exp(-arm.y*16.0)*disc(r,0.67,px+0.13);
		scene+=vec3(0.66,0.95,1.0)*ice*(0.77+0.17*sin(5.2*r-t*0.63));
		veil=0.53;
		lines=0.78;
	} else if(theme==6) {
		// Copper Wastes: strata, slag flowing in diagonal seams.
		float stratum=p.y*5.2+p.x*0.84+sin(p.x*3.3+t*0.11)*0.21+sin(p.x*9.0+p.y)*0.09;
		float vein=fract(stratum);
		sheet=0.12+0.38*smoothstep(0.25,0.86,vein)*(1.0-smoothstep(0.86,1.0,vein));
		spark=0.55*band(p.x*0.57+p.y*0.27-t*0.31,0.01,0.17)*band(stratum,0.02,0.13);
		tracer=band(stratum,0.019,px*3.5)*(0.50+0.50*sin(p.x*5.2-p.y*2.8-t*0.73));
		points=specks(p*14.0+vec2(t*(-0.73),t*0.24),t,0.82,px*4.5);
		accent=vec3(1.0,0.56,0.24);
		// Smelter sunset over stepped copper mesas; hot seams stay in motion.
		vec2 q=far_p;
		float sun=length(q-vec2(-0.085,0.13));
		float sun_mask=disc(sun,0.312,px);
		float mesa=max(above(abs(q.x+0.07)-0.41+0.18*q.y,px)*0.21,above(abs(q.x)-0.22+0.19*q.y,px)*0.11);
		float skyline=mesa-0.11+0.024*sin(q.x*12.7)+0.009*sin(q.x*39.0);
		float bluff=above(skyline-q.y,px);
		float canyon=above(0.39*abs(p.x)-0.36+0.053*sin(8.5*p.x)-p.y,px);
		scene=mix(vec3(0.82,0.29,0.091),vec3(0.18,0.034,0.093),smoothstep(-0.19,0.71,q.y));
		scene+=vec3(0.31,0.29,0.14)*exp(-sun*4.1);
		scene=mix(scene,vec3(1.0,0.684,0.28)+vec3(0.0,0.24,0.28)*q.y, sun_mask);
		scene=mix(scene,vec3(0.273,0.076,0.059)+vec3(0.41,0.108,0.018)*exp(-abs(q.y-skyline)*13.0),bluff);
		float slag=abs(p.x-0.08*sin(p.y*8.0+t*0.21))-max(-p.y*0.23,0.032);
		scene=mix(scene,vec3(0.061,0.023,0.05)+vec3(0.84,0.28,0.031)*disc(slag,0.0,px),canyon);
		scene+=vec3(0.71,0.39,0.12)*exp(-abs(slag)*28.0)*canyon;
		veil=0.12+0.46*bluff;
		lines=0.19+0.79*bluff;
	} else if(theme==7) {
		// Sunken Port: intersecting refracted swells and rising bubbles.
		float u=sin(p.x*7.0+p.y*5.4+sin(p.y*8.0-t*0.81)*0.72-t*0.62);
		float v=sin(p.y*9.0-p.x*3.8+cos(p.x*7.0+t*0.72)*0.61+t*0.43);
		sheet=0.13+0.28*(0.5+0.5*u*v)+0.10*p.y;
		tracer=pow(max(0.0,1.0-abs(u+v)),5.0)*0.61;
		points=specks(p*13.0+vec2(sin(t*0.62+p.y*2.0)*0.49,-t*1.18),t,0.74,px*5.5);
		spark=0.28*band(p.y*1.48+u*0.135+v*0.07-t*0.21,0.007,0.087)*fade;
		accent=vec3(0.47,0.92,0.91);
		// Beacon sweeps over a rock shelf; broken reflections on the near water.
		vec2 q=far_p;
		float swell=-0.16+sin(10.0*p.x-t*0.83)*0.022+sin(22.0*p.x+t*0.87)*0.01;
		float water=above(swell-p.y,px);
		vec2 beacon=q-vec2(0.15,0.26);
		float light_dir=sin(t*0.66)*0.16;
		float beam=disc(abs(beacon.y-light_dir*beacon.x),0.012+abs(beacon.x)*0.11,px+0.025);
		float cliff=above(0.013-0.51*abs(q.x-0.24)+0.027*sin(q.x*25.0)-q.y,px);
		float tower=above(0.062-0.093*beacon.y-abs(beacon.x),px)*above(-beacon.y-0.034,px)*above(beacon.y+0.37,px);
		float roof=above(0.131-0.82*abs(beacon.x)-beacon.y,px)*above(beacon.y-0.04,px);
		float rail=line(beacon.y+0.049,0.009,px)*disc(abs(beacon.x),0.116,px);
		scene=mix(vec3(0.094,0.55,0.57),vec3(0.017,0.081,0.19),smoothstep(-0.19,0.75,q.y));
		scene+=vec3(0.68,0.78,0.44)*beam*exp(-abs(beacon.x)*1.6);
		scene=mix(scene,vec3(0.014,0.08,0.124),max(cliff,max(roof,rail)));
		scene=mix(scene,mix(vec3(0.71,0.71,0.59),vec3(0.64,0.16,0.13),band(beacon.y*6.4,0.20,px*4.8)),tower);
		scene+=vec3(1.0,0.81,0.45)*(exp(-length(beacon)*12.0)+disc(length(beacon),0.044,px));
		float reflection=exp(-abs(p.x-0.15+u*0.05+v*0.053)*8.0)*(0.58+0.36*sin(66.0*p.y+u*1.9+t));
		scene=mix(scene,vec3(0.002,0.054,0.123)+vec3(0.46,0.51,0.27)*reflection,water);
		scene+=vec3(0.22,0.77,0.75)*line(swell-p.y,0.004,px);
		veil=0.08+0.68*water;
		lines=0.06+0.94*water;
	} else if(theme==8) {
		// Storm Reach: connected arcs, quiet blue clouds and gentle pulse.
		float bolt=p.x+0.16*sin(p.y*8.4+t*0.97)+0.064*sin(p.y*21.0-t*0.81)+0.04*sin(p.y*36.0+t*1.34);
		float fork=bolt-smoothstep(-0.10,0.67,p.y)*(0.26+0.085*sin(p.y*20.0+t*0.8));
		spark=0.50*band(p.y*0.56+t*0.53,0.033,0.14)*exp(-abs(bolt)*12.0);
		float pulse=0.67+0.24*sin(t*2.06)+0.08*sin(t*5.02);
		sheet=0.15+0.41*exp(-abs(bolt)*5.7)*pulse;
		tracer=pulse*(0.86*line(bolt,0.010,px)+0.42*line(fork,0.005,px)*smoothstep(-0.02,0.38,p.y));
		points=specks(p*12.0+vec2(0.0,t*0.27),t,0.88,px*3.0);
		accent=vec3(0.70,0.75,1.0);
		// Electrified sky above the low silhouette of the suspension bridge.
		float cloud=abs(far_p.y-0.22+0.14*sin(far_p.x*5.6+t*0.22)+0.043*sin(far_p.x*14.0-t*0.41));
		float arc=exp(-abs(bolt)*14.0);
		float branch2=bolt+smoothstep(-0.13,0.51,-p.y)*(0.34+0.064*sin(p.y*28.0+t));
		float sweep2=exp(-abs(branch2)*24.0)*smoothstep(0.02,0.3,-p.y);
		scene=vec3(0.032,0.027,0.117)+vec3(0.19,0.117,0.36)*exp(-3.9*cloud);
		scene+=vec3(0.235,0.38,0.95)*(arc+0.33*sweep2)*pulse;
		scene+=vec3(0.74,0.88,1.0)*(line(bolt,0.011,px)+0.57*line(fork,0.005,px)+0.73*line(branch2,0.006,px))*pulse;
		float slope=abs(lens.x);
		float rock=above(0.37*slope-0.565+0.025*sin(33.0*lens.x)-lens.y,px)*above(slope-0.4,px);
		float span=line(lens.y+0.422-0.28*slope*slope,0.015,px);
		float cable=line(lens.y+0.321-0.84*slope*slope,0.006,px)*disc(slope,0.472,px);
		float post=line(slope-0.465,0.022,px)*line(lens.y+0.242,0.217,px);
		float rope=band(lens.x*13.0,0.038,px*6.8)*above(-0.322+0.84*slope*slope-lens.y,px)*above(lens.y+0.427-0.28*slope*slope,px)*disc(slope,0.465,px);
		float bridge=max(rock,max(rope,max(post,max(cable,span))));
		scene=mix(scene,vec3(0.019,0.026,0.064),bridge);
		scene+=vec3(1.0,0.65,0.27)*disc(length(vec2(slope-0.466,lens.y+0.032)),0.023,px);
		veil=0.35*(1.0-bridge);
		lines=0.77*(1.0-bridge);
	} else if(theme==9) {
		// Amber Garden: overlapping resin flows with pollen in the light.
		float u=sin(p.x*4.3+p.y*6.3+sin(p.x*5.0+t*0.27)*1.6);
		float resin=p.x*3.1+p.y*1.3+u*0.47+t*0.11;
		sheet=0.16+0.46*pow(max(0.0,cos(resin*6.28318)),2.0);
		tracer=band(resin,0.022,px*2.4)*0.63;
		points=specks(p*14.0+vec2(t*0.22+u*0.47,-t*0.43),t,0.77,px*5.0);
		spark=0.55*band(resin,0.023,0.056)*band(p.y*1.5+u*0.27+t*0.33,0.016,0.18);
		accent=vec3(1.0,0.76,0.31);
		// A pressed sprig suspended in a convex teardrop of honey resin.
		vec2 drop=p;
		drop.y+=0.127+0.026*sin(t*0.61);
		float radius=length(drop);
		float resin_dist=mix(radius-0.359,abs(drop.x)+0.55*drop.y-0.359,smoothstep(0.02,0.28,drop.y));
		float amber=disc(resin_dist,0.0,px);
		float spec=length((drop-vec2(0.201,0.028))*vec2(1.0,0.59));
		scene=vec3(0.113,0.041,0.021)+vec3(0.37,0.124,0.007)*exp(-abs(resin_dist)*4.5);
		scene=mix(scene,vec3(0.84,0.36,0.037)+vec3(0.16,0.38,0.09)*disc(radius,0.145,0.25),amber);
		vec2 leaf=vec2(0.87*drop.x-0.486*drop.y,0.486*drop.x+0.87*drop.y);
		float petal=disc(abs(leaf.x)+1.85*leaf.y*leaf.y,0.156,px);
		float stem=line(leaf.x,0.008,px)*line(leaf.y+0.021,0.287,px);
		float veins=band((leaf.y-abs(leaf.x)*0.67)*9.6,0.042,px*4.7);
		scene=mix(scene,vec3(0.32,0.116,0.012),amber*max(stem,petal*(1.0-0.59*veins)));
		scene+=vec3(0.93,0.81,0.29)*(line(resin_dist,0.012,px)+0.71*disc(spec,0.038,px));
		scene+=vec3(0.67,0.29,0.026)*exp(-abs(resin_dist)*23.0);
		veil=0.83-0.74*amber;
		lines=0.68-0.49*amber;
	} else if(theme==10) {
		// Quiet Orbit: restrained retro radar; sweeping green phosphor.
		vec2 grid=p*4.0;
		float phase=fract(a/6.28318+t*0.15);
		float sweep=smoothstep(0.0,0.028,phase)*exp(-phase*7.0)*(1.0-smoothstep(0.76,1.0,phase))*fade*smoothstep(0.025,0.095,r);
		spark=0.52*sweep*band(r*2.7+0.28,0.009,0.062);
		sheet=0.12+sweep*0.62;
		tracer=(band(grid.x+0.5,0.011,px*2.5)+band(grid.y+0.5,0.011,px*2.5))*0.15;
		tracer+=band(r*4.5+0.5,0.012,px*3.0)*0.26+band(phase+0.476,0.008,min(px*0.5,0.023))*fade*0.48*smoothstep(0.03,0.095,r);
		points=specks(p*8.0,t,0.64,px*3.2)*(0.35+sweep);
		accent=vec3(0.52,0.91,0.73);
		// Phosphor radar tracks the station's ringed ice giant, not a flat icon.
		vec2 orb=vec2(0.94*p.x+0.341*p.y,-0.341*p.x+0.94*p.y);
		float body=disc(r,0.35,px);
		float z=sqrt(max(0.0,1.0-r*r/0.1225));
		float lit=max(0.0,dot(vec3(p/0.35,z),vec3(0.69,0.68,0.24)));
		float atmosphere=0.84+0.12*sin(40.0*orb.y+2.67*z+t*0.22);
		float orbit=length(orb*vec2(1.0,3.8));
		float rings=line(orbit-0.574,0.047,px*2.6)+0.51*line(orbit-0.694,0.013,px*2.6);
		scene=vec3(0.013,0.056,0.059)+vec3(0.058,0.149,0.131)*exp(-abs(r-0.35)*7.0);
		scene=mix(scene,vec3(0.022,0.096,0.106)+vec3(0.46,0.74,0.66)*lit*atmosphere,body);
		scene+=vec3(0.27,0.73,0.71)*line(r-0.35,0.005,px);
		scene+=vec3(0.83,0.58,0.27)*rings*(1.0-body*above(orb.y,px));
		vec2 target=far_p-vec2(0.51,0.424);
		scene+=vec3(0.44,0.92,0.59)*(line(length(target)-0.055,0.006,px)+disc(length(target),0.015,px))*(0.66+0.27*sin(t*1.5));
		veil=0.92-0.62*body;
		lines=1.39-1.22*body;
	} else if(theme==11) {
		// Astral Frontier: inclined orbits and a two-depth star field.
		vec2 q=vec2(0.866*p.x+0.50*p.y,-0.50*p.x+0.866*p.y);
		float ellipse=length(q*vec2(1.0,2.4));
		float band2=length(vec2(q.x+q.y*0.68,q.y*2.62));
		sheet=0.08+0.27*exp(-abs(q.y+0.08*cos(q.x*5.0))*5.0);
		tracer=(line(ellipse-0.75,0.006,px)+line(band2-0.99,0.006,px)*0.56)*fade;
		points=specks(p*13.0+vec2(t*0.06,0.0),t,0.68,px*4.5)+specks(q*21.0+vec2(0.0,t*0.08),t,0.82,px*5.0)*0.8;
		// Both glints follow their exact orbit, projected to the inclined plane.
		vec2 planet=0.75*vec2(cos(t*0.67),sin(t*0.67)/2.4);
		vec2 outer=0.99*vec2(cos(-t*0.39+2.0),sin(-t*0.39+2.0)/2.62);
		outer.x-=outer.y*0.68;
		spark=0.84*line(length(q-planet),0.011,px+0.043)+0.74*line(length(q-outer),0.009,px+0.038);
		accent=vec3(0.80,0.77,1.0);
		// A dark occultation, spectral corona and inclined orbital planes.
		float occult=length(p);
		float event=occult-0.251;
		float flair=0.7+0.22*sin(8.0*a+t*0.3)+0.08*sin(21.0*a-t*0.64);
		float cross1=exp(-abs(q.y)*49.0-abs(q.x)*2.9);
		float cross2=exp(-abs(q.x)*57.0-abs(q.y)*5.6);
		float gas=abs(far_p.y+0.5*far_p.x+0.11*sin(5.1*far_p.x+t*0.23));
		scene=vec3(0.019,0.023,0.105)+vec3(0.172,0.102,0.27)*exp(-gas*4.5);
		scene+=vec3(0.51,0.26,0.88)*exp(-abs(event)*6.7)*flair+vec3(0.79,0.49,0.91)*(cross1+cross2);
		scene=mix(scene,vec3(0.013,0.01,0.078),disc(event,0.0,px));
		scene+=vec3(1.0,0.81,0.68)*line(event,0.008,px+0.021);
		scene+=vec3(1.0,0.79,0.61)*exp(-length(q-planet)*18.0)+vec3(0.58,0.66,1.0)*exp(-length(q-outer)*19.0);
		veil=0.61*above(event,px);
		lines=1.43*above(event,px);
	} else {
		sheet=core*0.4;
		tracer=band(r*3.1-t*0.13,0.024,px*3.0)*0.4;
	}
	tracer*=0.45+0.55*detail;
	spark*=0.62+0.38*detail;
	// Polar depth is measured against the actual edge of the profiled fan.
	// Copper/gem fillets catch a moving highlight, leaving the view unobscured.
	float inside=1.0-rim;
	float width=clamp(fwidth(rim),0.002,0.046);
	float bevel=smoothstep(0.77,0.99,rim);
	float shine=0.53+0.34*cos(3.0*a-t*0.41)+0.13*sin(7.0*a+t*0.24);
	float lip=line(inside-0.041,0.005,width);
	float track=band(a*3.8197186,0.103,min(0.16,px*2.8))*line(inside-0.085,0.013,width);
	float throat=exp(-inside*13.0);
	float wake=smoothstep(0.0,1.32,t);
	float ignition=line(rim-(1.0-wake),0.0,0.19)*wake*(1.0-wake);
	vec3 patterned=scene+tint.rgb*(0.025+0.32*max(0.0,sheet)+0.037*core)*veil;
	patterned+=accent*(0.37*tracer+0.58*min(points,1.0)+0.63*spark)*lines;
	vec3 polished=mix(patterned,vec3(0.026,0.04,0.083)+tint.rgb*0.063,bevel*0.89);
	polished+=accent*(0.29*throat+0.17*track*detail+lip*0.5)*(0.39+0.84*shine);
	ALBEDO=polished*(0.81+0.19*wake)+accent*0.41*ignition;
	EMISSION=accent*(0.07*tracer+0.09*min(points,1.0)+0.13*spark)*lines+accent*0.06*throat;
}
"""
	return film


static var aperture: ShaderMaterial
static func bind_veil(veil: ColorRect, id: int) -> void :
	if not aperture:
		var sh: = Shader.new()
		sh.code = "shader_type canvas_item;\nrender_mode unshaded;\nuniform vec4 edge_tint : source_color;\nvoid fragment() {\n\tvec2 ratio = SCREEN_PIXEL_SIZE.yx;\n\tvec2 p = (UV-vec2(0.5))*2.0;\n\tfloat radius = clamp(length(p*ratio)/max(0.000001,length(ratio)),0.0,1.0);\n\tfloat amount = COLOR.a;\n\tfloat edge = amount*1.72 - (1.0-radius)*0.72;\n\tfloat opacity = mix(amount, smoothstep(0.0,1.0,edge),0.84);\n\tfloat wave = (1.0-smoothstep(0.0,0.17,abs(edge-0.42))) * amount * (1.0-amount);\n\tCOLOR = vec4(COLOR.rgb+edge_tint.rgb*wave*0.68,opacity);\n}"












		aperture = ShaderMaterial.new()
		aperture.shader = sh
	aperture.set_shader_parameter("edge_tint", Color(ACCENTS[clampi(id, 0, 11)]))
	veil.material = aperture


class MotionTime extends RefCounted:
	var step: = 0.0
	var local: = 0.0
	func advance(dt: float) -> float:
		var sample_step: = clampf(dt, 0.0, 0.055)
		if step == 0.0: step = sample_step
		step = lerpf(step, sample_step, 0.44) if dt > 0 else 0.0
		local += step
		return local
