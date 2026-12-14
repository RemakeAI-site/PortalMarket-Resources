shader_type spatial;
render_mode cull_disabled;

// One opaque draw per existing batch. A uniform selects the recipe; no
// alpha blending, extra lights, displaced vertices or screen-space passes.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 base;
uniform bool painted;
uniform bool saturated;
uniform int kind;
uniform int grade = 2;
varying vec3 palette;
varying vec3 pos;
varying vec3 locpos;
varying vec3 local_n;
varying vec3 extent;

void vertex() {
	palette = (painted && min(COLOR.r, min(COLOR.g, COLOR.b)) < .997) ? COLOR.rgb : base;
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	extent = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	locpos = VERTEX * extent;
	local_n = NORMAL / max(extent, vec3(.0001));
}

vec3 weights(vec3 n) {
	vec3 w = n * n;
	w *= w;
	return w / max(dot(w, vec3(1.)), .000001);
}

// World-aligned grains meet across independently built cliff pieces. The
// lower tier uses two continuous oblique projections, never face snapping.
float slate(vec3 p, vec3 w) {
	if (grade == 0) {
		return .56 * texture(grain, p.xy + vec2(-.64, .79) * p.z).r
			+ .44 * texture(grain, p.zy + vec2(.68, .84) * p.x).r - .734;
	}
	return dot(w, vec3(texture(grain, p.zy).r, texture(grain, p.xz).r, texture(grain, p.xy).r)) - .734;
}

void fragment() {
	vec3 n = dot(NORMAL, VIEW) < 0. ? -NORMAL : NORMAL;
	vec3 normal_ws = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz;
	vec3 p = kind >= 3 ? locpos : pos;
	vec2 slant = vec2(.71 * p.x - .62 * p.z, .59 * p.x + .69 * p.z + .84 * p.y);
	float span = max(length(dFdx(p)), length(dFdy(p)));
	float nearby = 1. - smoothstep(.016, .083, span);
	float wash = texture(cloud, slant * .146).r - .879;
	float bloom = texture(cloud, vec2(p.z + .87 * p.x, p.y - .48 * p.z) * .54).r - .879;
	float rim = 1. - clamp(dot(VIEW, n), 0., 1.);
	vec3 rgb = palette;
	vec3 scatter = vec3(0.);
	float h = 0.;
	float rough = .82;
	float gloss = .24;
	float alloy = 0.;
	if (kind == 0) {
		// Irregular mineral strata, hairline faults, recessed deep moss and
		// pale lichen. Finer beds disturb the boundaries of larger patches.
		vec3 rock_p = p * vec3(.403, .505, .403) + vec3(.29, -.19, .21) * wash;
		vec3 w = weights(normal_ws);
		float face = slate(rock_p, w);
		float bed = grade > 0 ? texture(grain, slant * .188 + .21 * bloom).r - .734 : wash;
		vec2 layer = vec2(p.x * .27 - p.z * .16, p.y * .54 + p.x * .037 + p.z * .083);
		float seam = 1. - smoothstep(.88, .941, texture(detail, layer + vec2(.32, -.19) * wash).r);
		seam *= nearby * smoothstep(-.046, .044, wash - .42 * bloom);
		float up = smoothstep(-.13, .86, normal_ws.y);
		float waterline = 1. - smoothstep(-.22, .39, p.y + .9 * wash + .32 * bloom);
		float wet = saturated ? 1. : waterline * .66;
		float face_moss = wash * 1.2 + bloom * .85 + bed * .33 - face * .16;
		float moss = smoothstep(.088, .144, face_moss + up * .103 + wet * .026);
		float lichen = smoothstep(.082, .137, bloom + .69 * wash + .51 * face) * (.27 + .65 * up);
		float salt = smoothstep(.13, .233, face + .35 * bloom) * nearby;
		rgb *= 1. + 1.33 * face + .88 * bed + .74 * wash - .37 * seam;
		rgb += vec3(.121, .109, .084) * salt;
		vec3 velvet = mix(vec3(.122, .255, .209), vec3(.409, .527, .226),
			clamp(.16 + .58 * up + 2.45 * bloom + .92 * face, 0., 1.));
		rgb = mix(rgb, velvet * (1. + .93 * face + .6 * bed), .77 * moss);
		rgb += vec3(.148, .127, .045) * lichen;
		rgb *= mix(vec3(1.), vec3(.71, .86, .86), wet);
		float film = wet * (1. - .89 * moss) * smoothstep(-.077, .081, bed - .5 * face + .64 * wash);
		rough = .809 + .086 * moss - .19 * wet - .36 * film + .34 * face;
		gloss = .236 + .247 * wet;
		h = (.023 * face + .018 * bed + .009 * moss - .006 * seam + .003 * lichen) * (1. - .38 * film);
	} else if (kind == 1 || kind == 2) {
		// UV trunks follow the branch centreline; U wraps an integral number
		// of times. No fractional U multiplier, even on the finer grain.
		float fissure;
		vec2 st;
		if (kind == 2) {
			st = UV;
			fissure = texture(grain, st).r - .5;
		} else {
			vec2 weights_xz = normal_ws.xz * normal_ws.xz + .001;
			float balance = weights_xz.x / (weights_xz.x + weights_xz.y);
			vec2 a = p.zy * vec2(.3571, .25) + vec2(.057 * wash, 0.);
			vec2 b = p.xy * vec2(.3571, .25) + vec2(.068 * wash, 0.);
			fissure = mix(texture(grain, b).r, texture(grain, a).r, balance) - .5;
			st = vec2(.327 * p.x + .278 * p.z, .24 * p.y);
		}
		// The scalar bark and cellulose are mipmapped. Shorter axial
		// relief breaks up the repetition while preserving wrapped U.
		vec2 pixel = fwidth(st);
		float clarity = 1. - smoothstep(.003, .027, max(pixel.x, pixel.y));
		float fibre = texture(detail, st * vec2(3., 1.7) + vec2(.24 * wash, .23)).r - .889;
		if (grade > 0) {
			fissure += .23 * (texture(grain, st * vec2(2., 2.73) + vec2(.179, .481)).r - .5);
		}
		fissure *= .22 + .18 * clarity;
		float pocket = 1. - smoothstep(-.077, -.022, fissure + fibre * .21);
		float ridge = smoothstep(.023, .087, fissure + .19 * fibre);
		float low = 1. - smoothstep(-.2, 1.01, p.y + wash * 1.45);
		float cradle = max(0., normal_ws.y);
		float moss = smoothstep(.079, .148, wash * 1.33 + .69 * bloom + cradle * .066 + low * .07 - .34 * fissure);
		rgb *= clamp(.99 + 1.82 * fissure + .89 * fibre + 1.04 * wash - .114 * pocket - .164 * low, .47, 1.49);
		rgb += ridge * vec3(.078, .049, .026);
		rgb = mix(rgb, vec3(.207, .344, .184) * (.925 + 2.18 * bloom + 1.42 * fissure), moss * .70);
		rough = .874 - .099 * ridge - .074 * low;
		h = .032 * fissure + .012 * fibre - .003 * pocket + .004 * moss;
	} else if (kind == 3 || kind == 4) {
		// Grain follows the longest local axis on a post or plank. Clusters
		// of built geometry use the same material without imposing object UVs.
		vec3 w = weights(normalize(local_n));
		vec3 v = p;
		if (extent.x > max(extent.y, extent.z)) {
			v = p.yxz;
			w = w.yxz;
		} else if (extent.z > max(extent.y, extent.x)) {
			v = p.xzy;
			w = w.xzy;
		}
		vec2 a = v.zy, b = v.xy;
		float metal = kind == 4 ? 1. : 0.;
		float bend = (.13 * wash + .022 * bloom) * (1. - metal);
		vec2 pitch = mix(vec2(1.65, .49), vec2(2.12, .89), metal);
		float brush = dot(w, vec3(
			texture(grain, a * pitch + vec2(bend, .16)).r,
			texture(grain, v.xz * pitch + vec2(bend, .33)).r,
			texture(grain, b * pitch + vec2(bend, .81)).r
		)) - mix(.889, .914, metal);
		float worn = smoothstep(-.022, .095, .71 * wash + bloom + .39 * brush);
		if (kind == 3) {
			float pore = smoothstep(.08, .161, -brush - .32 * wash);
			rgb *= .998 + 1.94 * brush + .84 * wash + .57 * bloom - .21 * pore;
			rgb += vec3(.094, .066, .035) * worn * (.35 + .62 * rim);
			rough = .79 - .16 * worn + .062 * pore;
			h = .019 * brush - .002 * pore;
		} else {
			float copper = smoothstep(.031, .23, palette.r - palette.b);
			float oxide = smoothstep(.062, .113, wash - .93 * bloom - .35 * brush);
			float buff = rim * rim * (.24 + .66 * worn);
			rgb *= .945 + 1.29 * brush + .73 * wash + .084 * worn;
			rgb = mix(rgb, mix(vec3(.263, .316, .297), vec3(.171, .402, .358), copper), .73 * oxide);
			rgb += vec3(.173, .145, .101) * buff;
			alloy = .44 - .31 * oxide + .14 * buff;
			gloss = .456;
			rough = .487 + .28 * oxide - .151 * worn - .036 * buff;
			h = .008 * brush + .002 * oxide;
		}
	} else {
		// Opaque, two-sided leaf tissue. The light-facing edge is thinner
		// than the centre. Neither the vein field nor tint slides as it moves.
		float cell = 1. - smoothstep(.87, .94, texture(detail, slant * vec2(1.73, 2.82)).r);
		float sun = dot(vec3(-.524, .439, -.730), normal_ws);
		float transmitted = max(-sun, 0.) * .225 + .051 * rim;
		rgb *= .99 + 1.32 * bloom + 1.07 * wash;
		rgb += vec3(.079, .087, .016) * cell * nearby;
		scatter = rgb * vec3(1.02, 1., .42) * transmitted;
		rough = .704 + .084 * cell;
		gloss = .19;
		h = .001 * cell + .005 * bloom;
	}
	if (grade > 0) {
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 tx = cross(dy, n), ty = cross(n, dx);
		float det = dot(dx, tx);
		vec3 gradient = tx * dFdx(h) + ty * dFdy(h);
		n = normalize(n - gradient * (sign(det) * nearby / max(abs(det) + 2.5 * length(gradient), 1e-8)));
	}
	NORMAL = n;
	ALBEDO = OUTPUT_IS_SRGB ? max(rgb, vec3(.001)) : pow(max(rgb, vec3(.001)), vec3(2.2));
	EMISSION = OUTPUT_IS_SRGB ? scatter : pow(max(scatter, vec3(0.)), vec3(2.2));
	SPECULAR = gloss;
	ROUGHNESS = clamp(rough, .255, .953);
	METALLIC = alloy;
}
