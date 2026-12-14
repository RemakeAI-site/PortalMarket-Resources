shader_type sky;
// Twilight over the saddle. Nothing here reads TIME, POSITION or LIGHT0:
// the small radiance cache is invariant as the player walks the valley.
uniform sampler2D vellum : repeat_enable, filter_linear_mipmap;
uniform vec3 orb;
uniform int tier = 2;

float fibre(vec2 uv) { return texture(vellum, uv).r; }
void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	float dot_sun = clamp(dot(orb,d), -1., 1.);
	float dist = max(0.,2.-2.*dot_sun);
	float glow = 1./(1.+6.2*dist);
	float arc = clamp(.56+.44*dot_sun,0.,1.);

	// Deep mineral blue above a pale band of honey and drifting high mist.
	vec3 near_horizon = mix(vec3(.701,.812,.806),vec3(1.,.806,.496),arc*arc);
	vec3 mist = mix(vec3(.336,.594,.659),vec3(.785,.776,.608),glow);
	vec3 high = vec3(.092,.246,.337);
	vec3 c = mix(near_horizon,mist,smoothstep(.103,.51,h));
	c = mix(c,high,smoothstep(.319,.964,h));

	// Wind-swept layers with top edges chosen against the *same* cloud
	// towards the sun. The finite projection never diverges at the horizon.
	vec2 p = d.xz/(.37+max(h,0.));
	vec2 st = p*vec2(.238,.413)+vec2(.121,.631);
	float drift = fibre(st*.417+.78);
	st += vec2(.118,-.098)*(drift-.5);
	float broad = fibre(st);
	float raised = fibre(st+orb.xz*.011);
	float body = broad;
	if (tier>0) body = .73*body+.27*fibre(st*2.37+.327);
	if (tier>1) body = .89*body+.11*fibre(st*5.44-.251);
	float veil = smoothstep(.49,.645,body);
	float rim = 4.*veil*(1.-veil);
	float banking = smoothstep(.086,.265,h)*(1.-smoothstep(.735,.954,h));
	float edge = clamp(.17+(broad-raised)*3.1+rim*.36,0.,1.);
	vec3 shade = mix(vec3(.289,.463,.549),vec3(.742,.643,.506),arc*arc);
	vec3 opening = mix(vec3(.804,.861,.819),vec3(1.,.868,.602),arc*arc);
	vec3 skycloth = mix(shade,opening,edge);
	c = mix(c,skycloth,veil*banking*(.73-.30*glow));
	c += vec3(.087,.071,.047)*rim*banking*(.25+.75*glow);

	// Continuous irregular ridges between the trunks. World-space rather
	// than longitude avoids a panorama seam when the player turns around.
	vec2 circle = d.xz/max(length(d.xz),.001);
	float low = fibre(circle*.32+.533);
	float bluff = fibre(circle*1.14+.27);
	float far_peak = .183+.176*(low-.24)+.071*bluff;
	float spine = .100+.131*bluff+.037*low;
	// In the valleys, catch a little of the same pale light as the fog.
	// Rock folds descend at an angle from the divide; the nearer edge
	// breaks into clusters of irregular tall trees rather than a flat band.
	float folds = bluff;
	float sprigs = low;
	if (tier>0) {
		sprigs = fibre(circle*4.57+.083);
		far_peak += .017*(sprigs-.51);
		spine += .04*(sprigs-.51);
		folds = fibre(circle*1.46+vec2(1.09,-.87)*h);
	}
	if (tier>1) {
		float needles = textureLod(vellum,circle*13.39+.031,0.).r;
		spine += .052*(needles-.46)*smoothstep(.28,.65,sprigs);
		folds += (fibre(circle*3.1+vec2(1.82,-1.69)*h)-.5)*.30;
	}
	float recess = clamp((far_peak-h)*7.4,0.,1.);
	float cloudline = smoothstep(.51,.68,folds-.37*(low-.5)+.19*recess);
	vec3 pale = mix(vec3(.348,.503,.529),vec3(.708,.707,.597),glow);
	vec3 scattered = mix(vec3(.606,.728,.685),vec3(.976,.859,.631),glow);
	vec3 grove = mix(vec3(.164,.327,.326),vec3(.499,.571,.422),glow);
	pale = mix(pale,scattered,.48*recess+.15*cloudline+.132*body);
	pale += vec3(.043,.029,.017)*(sprigs-.46);
	grove += vec3(.089,.078,.032)*(folds-.4)+.017*(sprigs-.5);
	grove = mix(grove,scattered,.47*smoothstep(.021,.162,.178-.067*(low-.50)-h)+.082*bluff);
	c = mix(c,pale,1.-smoothstep(far_peak-.005,far_peak+.007,h));
	c = mix(c,grove,1.-smoothstep(spine-.002,spine+.003,h));
	c = mix(c,vec3(.107,.221,.162),smoothstep(.01,.49,-h));

	float clear = smoothstep(.21,.36,h);
	float halo = 1./(1.+62.*dist);
	c += clear*vec3(.271,.139,.034)*glow*glow;
	c += clear*vec3(.303,.143,.022)*halo;
	float disk = 1.-smoothstep(.00070,.00088,dist);
	COLOR = mix(c,vec3(1.31,1.19,1.045),disk);
}
