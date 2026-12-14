extends RefCounted

# Portovaya 07: daylight through the +Z bay windows. Everything adjusted on
# the shared sun and environment is reset by GlobalLighting on world entry.
# No added lights, shadow maps, viewports or per-frame updates.
const SOURCE := Vector3(-.49, .58, 1.)
const BOUNCE := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D linen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float last_bay;
varying vec2 point;

void vertex() {
    point = VERTEX.xz;
}
void fragment() {
    // Indirect spill from frosted 1.18 m diffusers, not glowing panels.
    // The final extension has a single fitting in its central spine.
    float end = step(last_bay, point.x);
    vec2 gap = vec2(mod(point.x+0.02, 3.0)-1.5, abs(point.y)-1.52);
    gap = mix(gap, vec2(point.x-last_bay-1.41,point.y), end);
    gap.x = max(0.0,abs(gap.x)-0.47);
    float d2 = dot(gap,gap);
    float spill = 0.17/(0.17+3.0*d2) + 0.64/(1.0+3.5*d2);
    vec3 fabric = texture(linen,UV).rgb * COLOR.rgb;
    ALBEDO = fabric;
    ROUGHNESS = 0.94;
    EMISSION = fabric * vec3(0.81,0.58,0.27) * spill;
}
"""
static var _bounce: Shader

static func _textile(level: Node3D, edge: float) -> void:
	# Override this instance only. Retain the real linen, woven UVs, baked
	# contact falloff and cached geometry supplied by the ceiling layer.
	var cloth := level.get_node_or_null("StoreCeiling/WovenIvory") as MeshInstance3D
	if not cloth or cloth.material_override or not cloth.mesh: return
	var original := cloth.mesh.surface_get_material(0) as StandardMaterial3D
	if not original or not original.albedo_texture: return
	if not _bounce:
		_bounce = Shader.new()
		_bounce.code = BOUNCE
	var mat := ShaderMaterial.new()
	mat.shader = _bounce
	mat.set_shader_parameter(&"linen",original.albedo_texture)
	mat.set_shader_parameter(&"last_bay",edge-3.)
	cloth.material_override = mat

static func apply(app, level: Node3D, shop, q: int) -> void:
	if not shop or not is_instance_valid(level) or not is_instance_valid(app.sun) or not app.env: return
	if int(app.s.world) != 0: return
	var sun: DirectionalLight3D = app.sun
	var env: Environment = app.env
	var shadows := q > 0 and sun.shadow_enabled
	sun.basis = Basis.looking_at(-SOURCE.normalized(),Vector3.UP)
	sun.light_color = Color("ffe4bf")
	sun.light_energy = .84 if shadows else .805
	sun.light_specular = .62
	env.ambient_light_color = Color("d9e8f4")
	env.ambient_light_energy = .64 if shadows else .60
	if shadows:
		sun.shadow_opacity = .62

	_textile(level,float(app.g.right()))

	# Keep the receiving lamp local to its steel gantry. Its centre is only
	# 1.23 m from the rear partition; it mustn't tint the hall or the cashier.
	var depot := shop.open_sign.get_parent().get_node_or_null("DepotCeilingFinish/IntakeWarmLight") as OmniLight3D
	if depot:
		depot.light_color = Color("ffefd9")
		depot.light_energy = .54
		depot.light_specular = .39
		depot.omni_attenuation = .91
		depot.omni_range = 1.19
	# Leave enablement, range and offsets to the original PortalOperations
	# and Shop.update. It owns the partition/quality test every single frame.
	for child in shop.lab_lamps:
		var lamp := child as OmniLight3D
		if not lamp: continue
		var z := lamp.position.z
		if is_equal_approx(z,-6.44):
			lamp.light_color = Color("64e2cf")
			lamp.light_energy = .87
		elif is_equal_approx(z,-6.28):
			lamp.light_color = Color("ffca85")
			lamp.light_energy = .81
		elif is_equal_approx(z,-7.12):
			lamp.light_color = Color("8fbafa")
			lamp.light_energy = .69
