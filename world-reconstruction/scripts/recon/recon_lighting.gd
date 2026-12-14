extends RefCounted

# Absolute values: key colour, gain and specular response, bounce colour
# and gain, exposure, unshadowed-key multiplier. One existing light only.
# Keep the hard shadow budget, sky, fog, portals and local lamps untouched.
const PROFILES := {
	1:  ["ffdb98", 1.12, .19, "a9d8e6", .62, .94, .84], # sunlit canopy / cool grotto
	2:  ["ffcfaf", 1.03, .57, "bbc9ff", .70, .97, .87], # warm rail faces / geode bounce
	3:  ["ffc583", 1.18, .52, "aacdff", .72, .94, .88], # amber dial / blue enamel
	5:  ["ecf2fa",  .47, .37, "b7cfeb", .43, .84, .83], # moonlit snow / deep ice
	6:  ["ffc185", 1.11, .46, "a7d1f6", .70, .92, .85], # hot clay / oxidised metal
	7:  ["ffcca1",  .96, .37, "accfe8", .59, .93, .86], # last light / sea bounce
	8:  ["c4ddff",  .83, .47, "b2c5e1", .64, .93, .93], # wet basalt / overcast
	9:  ["ffd692", 1.05, .39, "abd8d4", .68, .94, .82], # resin / shade under leaves
	10: ["ffd6a9",  .49, .37, "c3d7ee", .67, .85, .85], # enamel / planet bounce
	11: ["ffca87", 1.03, .52, "b5ccff", .90, .98, .90], # brass / blue night
}
const MOUNT := &"recon_lighting_restore"

static func apply(app, id: int, q: int) -> void:
	if not PROFILES.has(id) or not app.playing or int(app.s.world) != id: return
	if not is_instance_valid(app.level) or not is_instance_valid(app.sun) or not app.env: return
	var env: Environment = app.env
	var key: DirectionalLight3D = app.sun
	# These resources outlive the level. Save the original grade once, not
	# on quality changes, and restore it synchronously before title or shop.
	if not app.level.has_meta(MOUNT):
		var original := [key.basis, key.light_color, key.light_energy, key.light_specular,
				env.ambient_light_color, env.ambient_light_energy, env.tonemap_exposure]
		app.level.tree_exiting.connect(_restore.bind(key, env, original), CONNECT_ONE_SHOT)
		app.level.set_meta(MOUNT, true)
	var row: Array = PROFILES[id]
	# The final sky, not a local copy of its coordinates, is authoritative.
	# In storm and stellar skies the visible planet isn't the light source.
	if id in [1, 2, 3, 5, 6, 7, 9] and env.sky:
		var sky := env.sky.sky_material as ShaderMaterial
		if sky:
			var orb: Variant = sky.get_shader_parameter(&"orb")
			if orb is Vector3 and orb.is_finite() and orb.y > 0.0 and orb.x * orb.x + orb.z * orb.z > .0001:
				key.basis = Basis.looking_at(-orb.normalized(), Vector3.UP)
	var shaded := q > 0 and key.shadow_enabled
	key.light_color = Color(row[0])
	key.light_energy = row[1] * (1.0 if shaded else row[6])
	key.light_specular = row[2]
	env.ambient_light_color = Color(row[3])
	env.ambient_light_energy = row[4]
	env.tonemap_exposure = row[5]

static func adjust_quality(app, id: int, q: int) -> void:
	apply(app, id, q)

static func _restore(key: DirectionalLight3D, env: Environment, original: Array) -> void:
	if is_instance_valid(key):
		key.basis = original[0]
		key.light_color = original[1]
		key.light_energy = original[2]
		key.light_specular = original[3]
	if is_instance_valid(env):
		env.ambient_light_color = original[4]
		env.ambient_light_energy = original[5]
		env.tonemap_exposure = original[6]
