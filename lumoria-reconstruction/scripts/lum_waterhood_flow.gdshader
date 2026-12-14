shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;

// Inexpensive, view-dependent water without screen colour/depth reads.
// UVs follow the *shape* of the flow, from the lip to the impact zone.
// Basin UV2 contains signed shore distance and actual bed clearance.
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D cell_map : repeat_enable, filter_linear_mipmap;
uniform bool vertical = false;
uniform float motion = 1.;
uniform vec2 impact = vec2(-.15,-.88);
varying vec3 local;
varying vec3 eye;
float field(vec2 a) {
	return clamp(.5+(texture(grain_map,a).r-.875)*4.9,0.,1.);
}

void vertex(){
	local = VERTEX;
	float t = TIME*motion;
	if (vertical) {
		float run = UV.y;
		float drift = sin(7.43*run-t*3.7+UV2.x);
		float edge = smoothstep(.25,.5,abs(UV.x-.5));
		VERTEX.x += drift * (.013+.016*edge) * run;
		VERTEX.z += (.011+.027*run) * sin(13.*run-t*5.6+local.x*7.)*run;
	} else {
		float r = length(local.xz-impact);
		VERTEX.y += (.006*sin(14.*r-t*3.5)+.003*cos(local.x*7.4+t*1.9))*max(0.,1.-UV2.x);
	}
	eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float t = TIME*motion;
	vec3 col = vec3(0.);
	float a = 1.;
	if (vertical) {
		float y = UV.y;
		float id = UV2.x;
		float x = UV.x;
		// The geometry follows a parabola; scrolling its parameter rather
		// than world height accelerates the streaks as they descend.
		float roll = y - t*UV2.y;
		vec2 shaft = vec2(x+id, roll);
		float veil = field(shaft*vec2(.47,.084));
		float yarn = field(shaft*vec2(.92,.24)+.041*veil);
		float weft = field(shaft*vec2(.17,.18)+id*.24);
		float rim = smoothstep(.34,.495,abs(x-.5));
		float skin = smoothstep(.55,.82,veil*.64+yarn*.36);
		float broken = smoothstep(.49,.74,weft*.35+yarn*.65);
		float flutes = .5+.5*cos((x+.08*veil+.037*weft)*37.+id*12.);
		float white = smoothstep(.64,.99,y+weft*.13) + .29*(1.-smoothstep(.16,.34,y));
		float air = clamp(.025+skin*.58+.16*yarn+.36*white+rim*.18+broken*.16,.0,1.);
		col = mix(vec3(.018,.28,.38),vec3(.40,.86,.88),clamp(.07+.46*veil+.24*weft+.19*flutes,0.,1.));
		col = mix(col,vec3(.86,1.,.98),air);
		col *= COLOR.rgb * vec3(.99,.932,.941);
		float fade = smoothstep(.0,.075+.10*weft,min(x,1.-x));
		a = clamp(.28+veil*.44+white*.29+skin*.31+broken*.19,.12,.97) * fade * COLOR.a;
	} else {
		vec2 p = local.xz;
		float edge = UV2.x;
		float water_column = UV2.y;
		vec2 outflow = p-impact;
		float range = length(vec2(max(0.,abs(outflow.x)-.46),outflow.y));
		float d = length(outflow);
		float surge = d*14.-t*3.5;
		float w1 = field(p*vec2(.25,.34)+vec2(.006,-.047)*t);
		float w2 = field(p.yx*vec2(.37,.23)+vec2(.038,.013)*t);
		vec2 offset = (vec2(w1,w2)-.5)*.24;
		vec3 n = normalize(vec3(offset.x, 1.,offset.y+.046*cos(surge)));
		vec3 ray = reflect(-normalize(eye),n);
		float fresnel = pow(1.-clamp(dot(n,normalize(eye)),0.,1.),3.);
		float cel = texture(cell_map,.50*p+offset*.39+vec2(.0,-.013)*t).r;
		float film = 1.-smoothstep(.874,.916,cel);
		float depth = clamp(.81*water_column+.26*(1.-edge),0.,1.);
		// Rippling reflections of the teal ledges and luminous sill.
		float band = field(vec2(.19*ray.x+.24, .24*ray.y-.013*t)+offset*.4);
		float sky = smoothstep(.16,.81,ray.y+.32*band);
		vec3 reflection = mix(vec3(.047,.23,.26), vec3(.46,.79,.78), sky*.67+band*.33);
		float fall = exp(-2.8*abs(p.x+.21+offset.x*4.+ray.x*.45));
		col = mix(vec3(.15,.65,.59),vec3(.018,.28,.34),depth);
		col += (.13*film+.033*sin(surge+offset.x*8.)+.16*fall+.17*w1)*vec3(.43,.92,.89);
		col = mix(col,reflection,.12+.53*fresnel);
		float streak = smoothstep(.68,.87,w1*.68+w2*.32);
		float foam = 1.-smoothstep(.055,.54,range+.16*(w1-.5));
		float crest = sin(d*21.-t*4.9+1.3*w2);
		float froth = smoothstep(.73,.97,crest)*(.26+.72*foam)*(1.-smoothstep(.6,2.,d));
		float skim = smoothstep(.8,.96,edge+w1*.068)*(1.-smoothstep(.95,1.,edge))*.42;
		col = mix(col,vec3(.81,1.,.95),clamp(foam*(.41+.67*w1)+froth*.86+skim*w2+.54*streak,.0,.96));
		a = clamp(.42+.37*depth+.18*fresnel+.31*foam+.21*streak,.35,.96)*(1.-smoothstep(.933,1.02,edge));
	}
	if (!OUTPUT_IS_SRGB) col = pow(max(col,vec3(0.)),vec3(2.2));
	ALBEDO = col;
	ALPHA = a;
}
