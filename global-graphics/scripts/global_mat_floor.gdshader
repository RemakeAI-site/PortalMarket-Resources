shader_type spatial;
render_mode cull_disabled;

// All four textures are the existing 128px, mipmapped, linear field maps.
// The long wavelengths are rotated relative to the pore scale. No screen-
// space noise, per-frame animation, transparent overlays, or tangent meshes.
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform sampler2D cleavage : repeat_enable, filter_linear_mipmap;
uniform sampler2D satin : repeat_enable, filter_linear_mipmap;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap;
uniform int district;
uniform bool relief;
varying vec2 world_xz;

float lot(vec2 cell) {
	vec3 v = fract(cell.xyx * vec3(.1031, .11369, .13787));
	v += dot(v, v.yzx + 31.32);
	return fract((v.x + v.y) * v.z);
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	vec2 p = world_xz;
	// Estimate footprint before wrapping UVs or offsetting courses. This
	// avoids the artificial crosses made by half-stepping a discontinuous grid.
	vec2 px = fwidth(p);
	float span = max(px.x, px.y);
	float aa = clamp(.53 * span, .001, .075);
	float close = 1. - smoothstep(.032, .155, span);
	vec2 slant = vec2(.8*p.x-.6*p.y, .6*p.x+.8*p.y);
	vec2 micro = p * .79;
	float grit = texture(stone, micro).r - .879;
	float cloud = texture(stone, slant*.075 + .24).r - .879;
	vec3 rgb;
	vec2 slope = vec2(0.);
	float wet = 0.;
	float rough;
	float strength = .46;
	float metal = 0.;
	float shine = .29;

	if (district == 2 || district == 8) {
		// Faults run across the plate boundaries, including the two banks of
		// the rift. Narrow facets only glint when the footprint resolves them.
		// Different bedding in the two sites: diagonal, long ore seams
		// in the mine versus transverse, broken basalt by the bridge.
		vec2 strata = district == 2 ? vec2(slant.y, -slant.x)*vec2(.112,.423)+vec2(.37,.54)
			: slant*vec2(.144,.264);
		strata += vec2(.28,-.16)*cloud;
		float crack = texture(cleavage, strata).r;
		float seam = (1.-smoothstep(.895, .937, crack))*close;
		float vein = smoothstep(.009, .072, cloud + .31*grit);
		float grain = clamp(.95 + 1.65*cloud + 2.19*grit, .61, 1.34);
		if (district == 2) {
			rgb = COLOR.rgb * grain * (1.-.41*seam);
			float exposed = smoothstep(-.012,.041,cloud);
			rgb += exposed*seam*vec3(.25,.119,.306) + vein*vec3(.024,.012,.04);
			rgb += vec3(.19, .145, .078) * smoothstep(.076, .111, grit) * vein;
			rough = .86 - .18*vein;
		} else {
			wet = smoothstep(-.033,.069,cloud+.21*grit);
			rgb = mix(vec3(.168,.201,.287), vec3(.214,.297,.391), wet)*grain;
			rgb *= 1.-.59*seam;
			rgb += vec3(.043, .057, .104)*vein*seam;
			rough = .83 - wet*.46;
			shine = .41;
		}
		strength = .74-.35*wet;
	} else if (district == 10) {
		// Recessed locks and rounded inspection panels, keeping the lane
		// centres, painted safety bands and original floor atlas alignment.
		vec2 cell = (p+vec2(.17,.61))/vec2(2.36,2.71);
		vec2 uv = fract(cell)-.5;
		vec2 rim = (.5-abs(uv))*vec2(2.36,2.71);
		float d = min(rim.x, rim.y);
		float wall = 1.-smoothstep(.016-aa, .033+aa, d);
		float burnish = 1.-smoothstep(.008,.015+aa,abs(d-.047));
		float groove = 1.-smoothstep(.002,.006+aa,abs(d-.075));
		float bolt = length(rim-.154);
		float sink = 1.-smoothstep(.046-aa,.052+aa,bolt);
		float nut = 1.-smoothstep(.021-aa,.03+aa,bolt);
		float slot = 1.-smoothstep(.002, .005+aa, abs(rim.x+rim.y-.308));
		float brush = texture(satin,p*vec2(.53,.72)).r-.914;
		float lane = 1.-smoothstep(.98,1.22,abs(p.x));
		rgb = vec3(.264,.324,.307)*(.89+.25*lot(floor(cell))+1.64*brush+.52*cloud+.51*grit);
		rgb += vec3(.043,.061,.067)*lane;
		rgb *= 1.-.53*wall-.27*groove*close;
		rgb += vec3(.182,.176,.144)*burnish*close;
		rgb = mix(rgb,vec3(.102,.134,.139),sink*close);
		rgb = mix(rgb,vec3(.636,.543,.368)*(1.-slot*.61),nut*close);
		float hazard = (1.-smoothstep(.13,.20,abs(abs(p.x)-7.62)))*
			(1.-smoothstep(.29-aa,.32+aa,abs(fract((p.y+p.x)*1.12)-.69)));
		rgb = mix(rgb,vec3(.63,.346,.094),hazard*.85);
		float led = 1.-smoothstep(.08,.26,abs(abs(p.x)-1.70));
		EMISSION = vec3(.025,.089,.092)*led;
		slope = sign(uv)*step(rim,rim.yx)*(.24*burnish*close);
		metal = .25+.24*burnish*close;
		rough = .57-.19*burnish*close+.45*brush;
		shine = .44;
		strength = .38;
		micro = p*vec2(.53,.72);
	} else {
		bool frost = district == 5;
		// The cold archive uses aligned, clipped-corner glass slate. The
		// harbour has shorter, offset courses of hand-dressed limestone.
		vec2 pitch = frost ? vec2(1.026,1.23) : vec2(.819,.493);
		vec2 cell = p/pitch;
		cell.x += frost ? .5 : .25 + .5*mod(floor(cell.y),2.);
		float batch = lot(floor(cell));
		vec2 uv = fract(cell)-.5;
		vec2 rim = (.5-abs(uv))*pitch;
		float d = min(rim.x,rim.y);
		d = min(d, (rim.x+rim.y-(frost?.092:.051))*.7071);
		if (!frost) d += .083*grit+.048*cloud;
		float join = smoothstep(.009-aa,.023+aa,d);
		float lip = 1.-smoothstep(.006,.017+aa,abs(d-.033));
		float shade = .42+.58*join;
		float light = dot(sign(uv)*step(rim,rim.yx),vec2(.51,-.82));
		float track;
		if (frost) {
			float pack = smoothstep(-.036,.063,cloud+.23*grit);
			float ice = texture(cleavage,slant*.286).r;
			float fissure = (1.-smoothstep(.894,.937,ice))*close;
			float rail = min(abs(p.x)-1.52,abs(p.y-5.25)-.48);
			track = 1.-smoothstep(-.24,.17,rail+2.55*cloud+.39*grit);
			vec3 glaze = mix(vec3(.242,.376,.49),vec3(.415,.559,.689),batch);
			glaze *= shade + lip*(.28+light*.32)*close + .63*grit;
			glaze += vec3(.052,.139,.165)*fissure;
			float score = 1.-smoothstep(.003,.011+aa,abs(d-.068));
			glaze += vec3(.19,.254,.258)*score*close;
			vec3 snow = mix(vec3(.479,.619,.738),vec3(.828,.888,.954),pack);
			snow += .81*grit - fissure*.079*(1.-pack);
			rgb = mix(snow,glaze,track);
			rough = mix(.91,.42+.14*batch, track);
			shine = .35;
			micro = slant*.286;
		} else {
			track = 1.-smoothstep(1.65,2.32,abs(p.x)+cloud*2.7+.51*grit);
			float tide = smoothstep(2.,14.,abs(p.x+sin(p.y*.37)*1.43));
			wet = smoothstep(-.052,.049,cloud+.31*grit+.055*tide);
			vec3 pave = mix(vec3(.346,.408,.404),vec3(.619,.582,.457),batch);
			pave *= shade+.88*cloud+1.34*grit+lip*(.14+.27*light)*close;
			float moss = smoothstep(.23,.82,wet*(1.-join*.72)+grit*3.1);
			pave = mix(pave,vec3(.206,.309,.188),moss*.52);
			vec3 sand = mix(vec3(.402,.497,.451),vec3(.182,.361,.371),tide);
			rgb = mix(sand*(.96+1.44*cloud+1.36*grit),pave,track)*(1.-wet*.106);
			rough = .85-.39*wet;
			shine = .4;
		}
		slope = sign(uv)*step(rim,rim.yx)*(.24*track*lip*close);
	}
	if (relief) {
		slope += (texture(bump,micro).rg*2.-1.) * strength * close;
	}
	// The quarry mesh has vertex colours but no tangents/UV. Express
	// the gradient in world space so the lighting also works on that mesh.
	NORMAL = normalize((VIEW_MATRIX*vec4(slope.x,1.,slope.y,0.)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? max(rgb,vec3(.001)) : pow(max(rgb,vec3(.001)), vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = clamp(rough,.26,.95);
	SPECULAR = shine;
}
