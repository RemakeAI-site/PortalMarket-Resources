shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Opaque surface key stored apart from pigment. Stones are fractured,
// metal receives a few hairline scuffs, snow scatters and ice is denser.
// The only animated vertices are the blade tips rooted in the tundra.
uniform bool fine = true;
varying vec3 site;
void vertex() {
	site=VERTEX;
	if (fine && COLOR.a > .71) {
		float bending = clamp((COLOR.a-.72)*3.58,0.,1.);
		float phase = TIME*2.33 + VERTEX.x*1.14 + VERTEX.z*.4;
		float lean = (.010*sin(phase)+.004*sin(phase*1.77))*bending*bending;
		VERTEX.xz += vec2(.913,.408)*lean;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	float t = COLOR.a;
	float ice = step(.14,t)*(1.-step(.32,t));
	float alloy = step(.32,t)*(1.-step(.49,t));
	float lacquer = step(.49,t)*(1.-step(.65,t));
	float crystal = ice+alloy+lacquer;
	float snow = step(.059,t)*(1.-step(.12,t));
	// Older, compressed lips pick up the shadow colour of the bed.
	c *= 1.-.094*snow;
	float rough = .89-.60*ice-.43*alloy-.24*lacquer;
	if (fine) {
		// World-anchored, no screen/depth reads or large extra texture.
		vec2 uv = vec2(site.x-.37*site.z,site.z+1.23*site.y);
		float pixel = max(fwidth(uv.x),fwidth(uv.y));
		float a = 1.-smoothstep(.002,.012,pixel);
		float grain = fract(52.982*fract(dot(floor(uv*127.),vec2(.06711056,.00583715))))-.5;
		float layer = sin(99.*site.y+9.*site.z-17.*site.x+sin(28.*uv.y));
		float stripe = smoothstep(.72,.99,layer)*a;
		c*=1.+grain*a*.047+stripe*(.14*alloy+.062*ice);
		float wind = dot(site.xz,vec2(-.408,.913));
		c *= 1.+snow*(1.-smoothstep(.008,.042,pixel))*.027*sin(wind*53.+1.4*sin(site.x*15.));
		rough += grain*a*(.08+.08*crystal);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c,vec3(.001)),vec3(2.2));
	METALLIC = alloy*.41+lacquer*.075;
	SPECULAR = .21+.21*ice+.17*lacquer+.27*alloy;
	ROUGHNESS = rough;
}
