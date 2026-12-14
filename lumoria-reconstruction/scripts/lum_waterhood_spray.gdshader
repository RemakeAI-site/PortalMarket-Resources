shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, skip_vertex_transform;

uniform float motion = 1.;
varying float alpha_gain;

void vertex() {
	vec3 center = VERTEX;
	float t = TIME*motion;
	float id = UV2.x;
	float radius = UV2.y;
	vec2 size = vec2(radius);
	alpha_gain = 1.;
	if (id >= 0.) {
		float age = fract(id+t*(1.1 + .83*fract(id*7.11)));
		float arc = 4.*age*(1.-age);
		if (id > 2.) {
			// Lingering atomised mist rises slowly from the contact.
			age = fract(id+t*.47);
			center.y += .41*age;
			center.xz += vec2(sin(id*81.)*.26,.16)*age;
			alpha_gain = 4.*age*(1.-age);
			size *= .73+.53*age;
		} else {
			center.y += (.08+.27*fract(id*11.))*arc;
			center.xz += vec2(sin(id*53.)*.36,.12+.39*fract(id*11.93))*age;
			size *= vec2(.85,1.63-.48*arc);
			alpha_gain = arc;
		}
	} else {
		alpha_gain = .91+.09*sin(t*1.26+center.x*3.+center.y);
	}
	vec3 p = (MODELVIEW_MATRIX*vec4(center,1.)).xyz;
	alpha_gain *= smoothstep(.23,.89,-p.z);
	VERTEX = p + vec3(UV*size,0.);
}

void fragment() {
	float r = clamp(1.-dot(UV,UV),.0,1.);
	float mask = r*r*(UV2.x>=0. && UV2.x<2. ? 1. : r*r);
	vec3 col = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) col = pow(max(col,vec3(0.)),vec3(2.2));
	ALBEDO = col;
	ALPHA = COLOR.a*alpha_gain*mask;
}
