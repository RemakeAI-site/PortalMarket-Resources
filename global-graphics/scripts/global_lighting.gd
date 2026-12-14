extends RefCounted

# One key light and one ambient fill. Each row is an absolute grade:
# key color, energy, specular gain; fill color, energy; shadow opacity;
# direction *toward* the source (also a fallback when a sky shader isn't loaded).
const GRADES := {
	0:  ["ffe1b3", 0.63, 0.52, "eef1ec", 0.64, 0.74, Vector3(-0.49, 0.58, 1.0)], # shop windows
	1:  ["ffdfa0", 1.04, 0.21, "baddde", 0.59, 0.82, Vector3(-0.72, 0.60, -1.0)],
	2:  ["ffd1a4", 1.09, 0.71, "c4c6ff", 0.63, 0.87, Vector3(0.69, 0.61, -1.0)],
	3:  ["ffd3a0", 1.16, 0.65, "b0c9ff", 0.69, 0.82, Vector3(-0.39, 0.45, -1.0)],
	5:  ["d6ebff", 0.96, 0.66, "cadbf8", 0.64, 0.77, Vector3(0.63, 0.59, 1.0)],
	6:  ["ffbf78", 1.15, 0.59, "b5d3e6", 0.64, 0.87, Vector3(0.30, 0.39, -1.0)],
	7:  ["ffdfa7", 0.95, 0.60, "c2d7ee", 0.54, 0.82, Vector3(0.38, 0.47, -1.0)],
	8:  ["d4e5ff", 0.77, 0.79, "aabddd", 0.62, 0.65, Vector3(-0.45, 0.42, -0.89)],
	9:  ["ffcf84", 1.33, 0.60, "b8d5ca", 0.62, 0.83, Vector3(-0.63, 0.65, -1.0)],
	10: ["ffe1bb", 0.75, 0.64, "d2e0eb", 0.79, 0.66, Vector3(-0.63, 0.67, 0.40)],
	11: ["ffdfac", 1.14, 0.77, "bacbf6", 0.81, 0.81, Vector3(-0.79, 0.58, 0.32)]
}

static func apply(app, id: int, q: int) -> void:
	if not GRADES.has(id) or not is_instance_valid(app.sun) or not app.env:
		return
	var sun: DirectionalLight3D = app.sun
	var env: Environment = app.env
	var grade: Array = GRADES[id]
	var source: Vector3 = grade[6]
	# Match projected shadows to the painted sun or moon, even when changing
	# quality. The special orbit/observatory skies instead light the planet
	# and the scene from the same off-screen star.
	if id in [1, 2, 3, 5, 6, 7, 9] and env.sky:
		var sky := env.sky.sky_material as ShaderMaterial
		if sky:
			var orb: Variant = sky.get_shader_parameter(&"orb")
			if orb is Vector3 and orb.y > 0.0 and orb.x * orb.x + orb.z * orb.z > 0.0001:
				source = orb
	sun.basis = Basis.looking_at(-source.normalized(), Vector3.UP)
	sun.light_color = Color(grade[0])
	sun.light_energy = grade[1]
	sun.light_specular = grade[2]
	env.ambient_light_color = Color(grade[3])
	env.ambient_light_energy = grade[4]
	# Never turn shadows on: the web governor may have disabled them while
	# the user's preferred quality is still medium or high.
	if q <= 0 or not sun.shadow_enabled:
		return
	var high := q >= 2
	sun.shadow_opacity = grade[5]
	sun.shadow_bias = 0.055
	sun.shadow_normal_bias = 1.15
	# Keep the original cascade count and shadow texture budget.
	sun.directional_shadow_max_distance = 15.0 if id == 0 else (36.0 if high else 26.0)
	sun.directional_shadow_split_1 = 0.25 if high else 0.30
	sun.directional_shadow_fade_start = 0.78
