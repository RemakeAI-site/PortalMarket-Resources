shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A compact opaque single-pass treatment for all thirteen zones. Grain is
// metre-scaled on both upright tools and the eroded sand around them.
uniform sampler2D wear : filter_linear_mipmap,repeat_enable;
varying vec2 plan;
void vertex() {
	vec3 p = VERTEX;
	plan = vec2(.87*p.x+.49*p.z+.41*p.y, .87*p.z-.49*p.x+.91*p.y);
}
void fragment() {
	vec4 g = texture(wear,plan*1.34);
	vec4 s = texture(wear,plan*3.71);
	float kind = UV.x;
	float metal = float(kind>.5 && kind<3.5);
	float cop = float(kind>1.5 && kind<2.5);
	float lacquer = float(kind>2.5 && kind<3.5);
	float dust = smoothstep(.42,.94,.55*g.r+.23*g.b+.22*s.g);
	float scuff = smoothstep(.76,.97,s.a)*(.18+.58*g.g);
	float scratch = scuff*metal;
	vec3 base = COLOR.rgb*(.831+.162*g.r+.122*g.g+.133*s.b);
	base = mix(base,vec3(.74,.53,.39),dust*(.19+.13*metal));
	base = mix(base,vec3(.30,.55,.49),cop*smoothstep(.73,.98,g.r)*.62);
	base += vec3(.19,.178,.16)*scratch;
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(base,vec3(2.2));
	METALLIC = metal*clamp(.56+.19*cop-.27*lacquer-.38*dust+.25*scratch,.1,.94);
	ROUGHNESS = clamp(.899-.32*metal+.11*g.b-.3*scratch,.32,.98);
	SPECULAR = mix(.14,.43,metal);
}
