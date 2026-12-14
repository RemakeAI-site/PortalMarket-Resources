shader_type spatial;
render_mode cull_back, depth_draw_never;

// Only the existing dirt mesh uses alpha. The gameplay component controls
// its visibility, dimensions and the separate click target as before.
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec2 spot;
void vertex() {
	spot = VERTEX.xz*2.;
}
float print_mask(vec2 v, float ragged, float aa) {
	float toe = length((v+vec2(.007,.167))*vec2(6.6,3.95));
	float heel = length((v-vec2(.019,.256))*vec2(7.7,6.58));
	float edge = min(toe,heel);
	float contact = 1.-smoothstep(.84,1.06,edge+ragged);
	float teeth = abs(fract((v.y+.34*abs(v.x))/.078)-.5);
	float grooved = smoothstep(.084-aa,.21+aa,teeth);
	float smear = 1.-smoothstep(.56,1.74,edge+ragged*.63);
	return contact*(.37+.53*grooved)+.17*smear;
}
void fragment() {
	vec2 p = spot;
	float aa = min(length(fwidth(p))*6.,.25);
	float fine = texture(grit, p*.94).r-.879;
	float broad = texture(grit,p*.192+vec2(.53,.32)).r-.879;
	float mud = clamp(fine*2.1+broad*3.4,-.53,.61);
	vec2 left = p-vec2(-.293,-.29);
	vec2 right = p-vec2(.205,.287);
	left.x -= left.y*.21;
	right.x += right.y*.157;
	float ink = max(print_mask(left,mud,aa),.83*print_mask(right,mud,aa));
	float splash = smoothstep(.069,.116,-fine-.68*broad)*.64;
	float dust = smoothstep(.01,.119,-broad)*.31;
	float fade = 1.-smoothstep(.61,.952,length(p));
	vec3 stain = vec3(.305,.176,.085)*(1.+1.57*broad+.69*fine);
	ALBEDO = OUTPUT_IS_SRGB ? stain : pow(stain,vec3(2.2));
	ROUGHNESS = .91;
	SPECULAR = .13;
	ALPHA = clamp(ink*(.80-2.65*fine-2.41*broad)+splash+dust,.0,.92)*fade;
}
