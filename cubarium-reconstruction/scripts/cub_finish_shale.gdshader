shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Shared by the continuous bench, outer shale bands and 14 drillable blocks.
// Survey: COLOR is sRGB + baked occlusion, UV wear/bedding, UV2 wall/silica.
// Chips, bedding, joint offsets and the contact atlas never move with the eye.
uniform sampler2D mine_contact : repeat_disable, filter_linear_mipmap, hint_default_white;
uniform sampler2D faults : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool survey = true;
uniform bool drill = false;
uniform bool painted = true;
uniform int grade = 2;
uniform vec3 base;
varying vec3 site;
varying vec3 palette;
varying vec3 face;

void vertex() {
	site = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = abs(MODEL_NORMAL_MATRIX * NORMAL);
	palette = (painted && min(COLOR.r,min(COLOR.g,COLOR.b))<.998) ? COLOR.rgb : base;
}

void fragment() {
	vec3 p = site;
	bool bench = survey && UV2.x < .5;
	float wear = bench ? UV.x : 0.;
	float bedding = survey ? UV.y : .5;
	float quartz = survey ? UV2.y : .49;
	float ledge = bench ? 0. : 1.;
	// A shallow dip is continuous between all vertical cuts; keep the map
	// upright on the two sides. Flat faces project on the original survey.
	vec2 road = vec2(.836*p.x + .549*p.z, .836*p.z - .549*p.x);
	float dip = p.y + dot(p.xz,vec2(.079,.103));
	bool vertical = !bench && face.y < max(face.z,face.x);
	vec2 st = vertical ? vec2(face.x > face.z ? p.z : p.x,dip) : road;
	vec2 scale = vertical ? vec2(.375,.77) : vec2(.342,.393);
	float wash = texture(grain,st * .149 + .19).r - .879;
	float grit = texture(grain,st * 1.14).r - .879;
	vec2 block = texture(faults,st * scale + vec2(.156,-.087)*wash).rg - vec2(.51,.523);
	float plate = block.r;
	float chip = block.g;
	float span = max(length(dFdx(p)),length(dFdy(p)));
	float near_field = 1. - smoothstep(.015,.083,span);
	// A second independent cut breaks the plate scale on Standard/High.
	// Fast keeps the one periodic cleavage field, no fragment normal solve.
	if (grade > 0) {
		vec2 rake = vec2(.89*st.x-.48*st.y,.48*st.x+.89*st.y);
		vec2 fold = texture(faults,rake * vec2(.158,.191) + .283).rg - vec2(.51,.523);
		plate = plate*.847 + fold.x*.56;
		chip = chip*.8 + fold.y*.34;
		wash += .16*fold.x;
	}
	if (grade > 1) {
		vec2 fine = texture(faults,st.yx * vec2(.898,1.173)+.036).rg - vec2(.51,.523);
		grit += near_field*(fine.x*.229+fine.y*.253);
	}
	// Compact powder well inside a route. At the margins only, broken chips
	// and exposed seams disturb the profile rather than tinting a soft blur.
	float lip = 4.*wear*(1.-wear);
	float dust = smoothstep(.154,.85,wear + lip*(1.71*wash + .83*plate + 1.16*grit - .21*chip));
	float bare = 1. - .76*dust;
	vec3 ink = palette + (dust-wear)*vec3(.236,.043,-.102);
	ink *= mix(vec3(.842,.972,1.03),vec3(.981,.96,.926),dust);
	// Narrow, intermittent quartz lenses in the tilted beds, with rusty
	// manganese at weathered breaks. Fade thin seams before subpixel scale.
	float phase = vertical ? dip : road.y+.31*p.y;
	float z = phase*1.72 + .65*wash + .39*grit + .067*plate;
	float band = abs(fract(z)-.5);
	float ridge = (1.-smoothstep(.004,.035+.017*quartz,band))*near_field;
	float mica = smoothstep(.125,.313,chip+.39*grit+.18*plate)*near_field;
	float vein = ridge*smoothstep(-.076,.054,wash+.24*plate+.053*quartz);
	float salt = clamp((.23+.72*quartz+.45*ledge)*vein + (.24+.48*quartz)*mica,0.,1.)*bare;
	float oxide = smoothstep(.076,.171,wash - .35*plate + .31*grit + .069*(bedding-.5));
	ink = mix(ink,vec3(.555,.304,.167),oxide*bare*(.18+.32*ledge));
	ink *= clamp(.978 + 1.31*wash + (1.33+.46*dust)*grit
		+ (.91+.18*ledge)*bare*plate + (.53+.18*dust)*chip, .34,1.54);
	ink += salt*vec3(.16,.192,.207);
	float height = (.031*plate + .013*wash + .004*vein)*bare
			+ .014*chip + .011*grit - .008*dust;
	if (drill) {
		// Kerfs coincide with the real x-centred metre blocks; no proxy
		// geometry, and the same orientation along newly exposed edges.
		vec3 cell = abs(fract(p+vec3(0.,.5,0.))-.5) + face;
		float gap = min(cell.x,min(cell.y,cell.z))+.045*grit+.016*chip;
		float kerf = (1.-smoothstep(.002,.021,gap))*near_field;
		float edge = (1.-smoothstep(.004,.016,abs(gap-.024)))*near_field;
		float pyrite = smoothstep(.078,.162,grit+.34*plate-.28*wash) * near_field;
		// One dipping ore body, not fourteen identically stamped cubes.
		// The bifurcation remains legible as the player removes blocks.
		float strike = p.y-.992+.148*p.x-.117*(p.z+9.);
		float shift = .71*wash+.096*plate+.187*grit-.034*chip;
		float crack = min(abs(strike+shift),1.81*abs(strike-.231*p.x-.144-shift*.69));
		float lens = (1.-smoothstep(.012,.065,crack))*near_field;
		float seam = lens * smoothstep(-.082,.041,grit+.18*plate+.24*chip+.015);
		vec3 sulphide = mix(vec3(.728,.367,.106),vec3(1.,.876,.591),
			clamp(.55+3.1*grit+1.35*chip+.88*plate,.04,1.));
		ink = mix(ink,vec3(.630,.313,.137),.49*pyrite+.37*lens);
		ink = mix(ink,sulphide,.86*seam);
		salt = max(salt,seam);
		ink = ink*(1.-.52*kerf) + vec3(.105,.103,.101)*edge;
		height += .007*seam-.018*kerf;
	}
	if (bench) {
		ink *= texture(mine_contact,(p.xz+vec2(24.,31.))/vec2(48.,46.)).r;
	}
	if (grade > 0) {
		// Tangent-free metric relief; cap the gradient at large footprints.
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 tx = cross(dy,NORMAL), ty = cross(NORMAL,dx);
		float det = dot(dx,tx);
		vec3 slope = tx*dFdx(height) + ty*dFdy(height);
		NORMAL = normalize(NORMAL - slope * (sign(det)*near_field / max(abs(det) + 1.68*length(slope),1e-8)));
	}
	ink = clamp(ink,vec3(.004),vec3(.96));
	ALBEDO = OUTPUT_IS_SRGB ? ink : pow(ink,vec3(2.2));
	ROUGHNESS = clamp(.824 + .092*dust - .148*quartz - .34*salt - .12*chip,.302,.96);
	SPECULAR = .215 + .25*salt;
	METALLIC = .195*salt;
}
