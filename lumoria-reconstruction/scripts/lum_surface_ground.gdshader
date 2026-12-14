shader_type spatial;
render_mode cull_disabled;

// Environment painting: COLOR is the actual sRGB palette. The four channels
// carry shape information, not texture UVs: tread, moisture, mineral, sun.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
// Optional per-level R8 undergrowth/contact mask. Unset means neutral white.
uniform sampler2D root_contact : hint_default_white, repeat_disable, filter_linear_mipmap;
uniform sampler2D canopy : hint_default_white, repeat_disable, filter_linear_mipmap;
uniform vec3 base;
uniform bool painted;
uniform bool trail_only;
uniform int grade = 2;
varying vec2 xz;
varying vec3 palette;

void vertex() {
	xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	palette = (painted && min(COLOR.r, min(COLOR.g, COLOR.b)) < .997) ? COLOR.rgb : base;
}

vec2 scatter(vec2 cell) {
	vec3 v = fract(cell.xyx * vec3(.1031, .11369, .13787));
	v += dot(v, v.yzx + 31.32);
	return fract((v.xx + v.yz) * v.zy);
}

// Barycentric blend of three independently offset pieces of the same
// surface. Explicit gradients keep derivatives out of the random offsets,
// including at a change of simplex. Restore the variance lost to blending.
float humus(vec2 st) {
	if (grade == 0) return texture(grain, st).r - .81;
	vec2 skew = vec2(st.x - .57735 * st.y, 1.1547 * st.y) * 2.67;
	vec2 cell = floor(skew);
	vec2 f = skew - cell;
	float low = 1. - f.x - f.y;
	vec3 b = low >= 0. ? vec3(low, f) : vec3(-low, 1. - f);
	vec2 anchor = low >= 0. ? cell : cell + 1.;
	float side = low >= 0. ? 1. : -1.;
	vec2 dx = dFdx(st), dy = dFdy(st);
	vec3 taps = vec3(
		textureGrad(grain, st + scatter(anchor), dx, dy).r,
		textureGrad(grain, st + scatter(anchor + vec2(side, 0.)), dx, dy).r,
		textureGrad(grain, st + scatter(anchor + vec2(0., side)), dx, dy).r
	);
	return dot(b, taps - .81) * inversesqrt(dot(b, b));
}

void fragment() {
	vec2 p = xz;
	vec2 r = vec2(.8 * p.x + .6 * p.y, -.6 * p.x + .8 * p.y);
	float span = max(fwidth(p.x), fwidth(p.y));
	float nearby = 1. - smoothstep(.016, .072, span);
	float wash = texture(cloud, r * .089).r - .879;
	float tuft = texture(cloud, vec2(p.x, -p.y) * .48 + .31).r - .879;
	float soil = humus(p * .417 + vec2(.15, .12) * wash);
	soil *= 1. - .43 * smoothstep(.019, .096, span);
	float stone = texture(detail, r * .361 + .24 * wash).r - .734;
	float mineral = trail_only ? 0. : clamp(UV2.x, 0., 1.);
	float sunlight = trail_only ? .52 : clamp(UV2.y, 0., 1.);
	float track = trail_only ? 1. : clamp(UV.x, 0., 1.);
	float damp = trail_only ? 0. : clamp(UV.y, 0., 1.);
	// A worn border is irregular even at walking distance. The deviation is
	// exactly zero beyond the painted path and on its compacted centre.
	float fringe = track * (1. - track);
	float ravel = .79 * wash + 1.71 * tuft + .88 * soil;
	float dust = smoothstep(.18, .83, track + 3.8 * ravel * fringe);
	float wet = smoothstep(.06, .94, damp + 3.2 * damp * (1. - damp) * (.8 * tuft - .39 * soil));
	float shelf = smoothstep(.12, .91, mineral + 3.6 * mineral * (1. - mineral) * (stone - .67 * tuft));
	float green = smoothstep(-.035, .083, tuft + .81 * wash + .26 * soil);
	vec3 rgb = palette;
	vec3 warm = mix(vec3(.714, .533, .314), vec3(.882, .714, .443),
		clamp(.22 + .59 * sunlight + 2.1 * wash + tuft, 0., 1.));
	// Keep the canopy shadow painted into the vertices under the ochre.
	warm *= clamp((palette.r + palette.g) / (.76 + .63 * track), .56, 1.09);
	vec3 moss = mix(vec3(.118, .284, .213), vec3(.365, .507, .232), green);
	rgb = mix(rgb, moss, (1. - track) * (1. - shelf) * (1. - wet) * .27);
	rgb = mix(rgb, warm, dust * (.36 + .36 * (1. - track)) * (1. - wet));
	rgb = mix(rgb, moss, clamp(track - dust, 0., 1.) * .84 * (1. - wet));
	rgb = mix(rgb, vec3(.31, .383, .352) * (.84 + .31 * sunlight), shelf * .22);
	rgb *= 1. + wash * .87 + mix(soil * (1.47 - .31 * dust) + tuft * .71, stone * 1.52, shelf);
	rgb *= mix(vec3(1.), vec3(.78, .92, .91), wet);
	rgb += vec3(.098, .08, .045) * dust * smoothstep(.123, .237, soil + .39 * tuft) * nearby;
	vec2 atlas = (p + vec2(24., 31.)) / vec2(48., 46.);
	if (!trail_only) rgb *= texture(root_contact, atlas).r;
	float aperture = texture(canopy, atlas).r;
	rgb *= mix(vec3(.48, .68, .78), vec3(1.), aperture);
	float film = wet * smoothstep(-.11, .047, wash - soil * .5 + stone * .16);
	ROUGHNESS = clamp(.926 - dust * .097 - shelf * .11 - wet * .26 - film * .32 + .39 * soil, .283, .97);
	SPECULAR = .215 + .21 * wet;
	ALBEDO = OUTPUT_IS_SRGB ? max(rgb, vec3(.001)) : pow(max(rgb, vec3(.001)), vec3(2.2));
	vec3 n = dot(NORMAL, VIEW) < 0. ? -NORMAL : NORMAL;
	if (grade > 0) {
		// Screen derivatives of metric height, projected onto the true
		// tangent plane. Unlike a normal map this needs no authored tangents.
		float h = mix(soil * .013 + tuft * .026, stone * .027, shelf) + .008 * shelf - .006 * dust;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 tx = cross(dy, n), ty = cross(n, dx);
		float det = dot(dx, tx);
		vec3 d = tx * dFdx(h) + ty * dFdy(h);
		n = normalize(n - d * (sign(det) * nearby * (1. - film * .63) / max(abs(det) + 2.3 * length(d), 1e-8)));
	}
	NORMAL = n;
}
