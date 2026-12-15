shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// First atlas column: boot. Second: paired marks of the crawler's shoes.
// Coverage is cut, never blended or sorted through the lake. GB carries
// terrain-space slopes calculated in the bake, rotated by each footprint.
uniform sampler2D imprint : repeat_disable, filter_linear_mipmap;
void fragment() {
	vec4 k = texture(imprint, UV);
	if (k.a < .40) discard;
	vec2 across = COLOR.rg*2.-1.;
	vec2 along = vec2(-across.y,across.x);
	vec2 grad = (across*(k.g-.5)*(COLOR.a*2.-1.)+along*(k.b-.5))*COLOR.b;
	NORMAL=normalize(NORMAL + (VIEW_MATRIX*vec4(grad.x,0.,grad.y,0.)).xyz);
	float edge=smoothstep(.59,.89,k.r);
	vec3 base = vec3(.619,.758,.855);
	vec3 compressed=base*mix(.665,1.16,k.r);
	vec3 c=mix(base,mix(compressed,vec3(.722,.835,.912),edge*.56),COLOR.b);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	ROUGHNESS = .72+edge*.18;
	SPECULAR = .265;
}
