shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool fine = true;

// The granite grain stores wear, two signed slopes and oxide coverage.
// Coordinates live on each frieze, not in a 3-axis triplanar projection.
void fragment() {
	float kind = UV2.x;
	bool paving = kind < 0.5;
	bool block = kind < 1.5;
	bool bronze = kind > 2.5;
	vec2 size = paving ? vec2(1.34,.83) : vec2(.93,.423);
	vec2 p = UV+vec2(.67,.415);
	if (!paving) { p = UV+vec2(.472,.012); }
	vec2 tile = p / size;
	tile.x += mod(floor(tile.y),2.0)*.5;
	vec2 cell = floor(tile);
	float seed = fract(52.982 * fract(dot(cell,vec2(.06711056,.00583715))));
	vec2 g = UV*.384 + (block ? vec2(seed,seed*.359) : vec2(0.0));
	vec2 foot = fwidth(UV);
	float aa = max(.0012, max(foot.x,foot.y));
	vec4 flecks = textureGrad(grain,g,dFdx(UV)*.384,dFdy(UV)*.384);
	float tone = flecks.r;
	if(fine) {
		tone += (texture(grain,UV*1.168).r-.5)*.37;
	}
	vec3 material = COLOR.rgb;
	float reflectivity = .75;
	float metal = .035;
	if (block) {
		vec2 edges = (vec2(.5)-abs(fract(tile)-vec2(.5))) * size;
		float dist = min(edges.x,edges.y)+.0074*(flecks.a-.5);
		float groove = 1.-smoothstep(.007-aa*.54,.008+aa*.73,dist);
		float bevel = smoothstep(.007-aa*.52,.012+aa*.72,dist)*(1.-smoothstep(.012,.026+aa*.74,dist));
		float fade = 1.-smoothstep(.036,.16,aa);
		material *= .918+seed*.146 + .25*(tone-.46);
		material *= 1.+(.226*bevel-.58*groove)*fade;
		material = mix(material,material*vec3(.83,.94,1.04),smoothstep(.64,.89,flecks.a)*.55);
		reflectivity = (paving ? .58 : .78)+.17*flecks.a+.1*groove;
	} else if(bronze) {
		material *= .74+.41*tone;
		material = mix(material,vec3(.17,.395,.395),.38*smoothstep(.54,.87,flecks.a));
		reflectivity = .41 + .29*flecks.a;
		metal = .44;
	} else {
		material *= .854 + tone*.29;
	}
	if(kind>3.5) {
		material = COLOR.rgb;
		EMISSION = material * .62;
		metal = .0;
	} else {
		vec2 delta = (flecks.gb-.5)*.54;
		vec3 grain_n = vec3(delta.x,delta.y,0.);
		if (paving) { grain_n = (VIEW_MATRIX*vec4(delta.x,0.,delta.y,0.)).xyz; }
		NORMAL = normalize(NORMAL+grain_n);
	}
	ALBEDO = material;
	METALLIC = metal;
	ROUGHNESS = reflectivity;
}
