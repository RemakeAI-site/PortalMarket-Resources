shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Colour zoning is painted in the solid. UV runs across a single polished
// face and up the entire prism, UV2 = surface type and its optical cut.
// Neither screen reads, transparency, animated noise nor additional lights.
uniform int grade = 2;
uniform sampler2D stonegrain : repeat_enable, filter_linear_mipmap;
uniform bool textured = false;
varying vec3 site;

void vertex() {
	site = VERTEX;
}

float fillet(float f, float width, float footprint) {
	float px = max(.0001,footprint);
	return (1.0-smoothstep(width*.25,width+px*.8,abs(f)))*min(1.,width*1.6/px);
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 light = vec3(0.);
	float phase = UV2.y;
	float kind = UV2.x;
	float wet = 0.;
	vec2 edge = fwidth(UV);
	float optic = clamp(dot(NORMAL,VIEW),0.0,1.0);
	float rim = (1.-optic)*(1.-optic);
	if(kind < 0.5) {
		// Dark iron skin. White and gold hairlines follow the same folded
		// cleavage across the sharply cut faces of each boulder.
		float bed = dot(site,vec3(3.21,17.4,1.96))+.21*sin(site.z*8.4+site.x*6.2);
		vec2 sample_pos = vec2(.63*site.x-.78*site.z,site.y+dot(site.xz,vec2(.079,.103)));
		float coarse = 0.;
		float chips = 0.;
		if (textured) {
			coarse = (texture(stonegrain,sample_pos*.19).r-.879)*3.9;
			chips = (texture(stonegrain,sample_pos*1.14).g-.879)*3.4;
		}
		float cut = bed*.136+abs(fract(site.z*.93-site.x*.54)-.5)*.39+.31*coarse+.028*chips;
		float grain = sin(bed+2.7*coarse)+.42*sin(bed*2.37);
		float line = fillet(fract(cut)-.5,.026,fwidth(cut));
		base *= clamp(.964+.064*grain+.63*coarse+.46*chips,.52,1.52);
		base += line*vec3(.085,.069,.061)*(.69+.31*sin(site.z*3.1+site.x));
		wet = .10 + line*.32;
	} else if(kind < 1.5) {
		// Agate band / exposed seam / matte pitted growth on manganese.
		base *= .93+.12*abs(UV.x-.5);
		light = base * (.095+.08*rim);
		wet = .47;
	} else {
		// An optical window into a *virtual* second set of faces. Translate
		// it in the true facet tangent frame, so the inclusion has depth
		// from both sides of a tilted crystal, not a screen-space scroll.
		float cap = step(2.5,kind);
		float bevel = step(3.5,kind);
		float depth = .33 - optic * .11;
		vec2 ray = vec2(dot(TANGENT,VIEW),dot(BINORMAL,VIEW));
		vec2 behind = UV-vec2(depth,.071)*ray;
		float u = behind.x;
		float v = behind.y;
		float diagonal = v+(.069+.046*phase)*abs(u-.20-phase*.62)+phase*.115;
		float plane = u+phase-.53*v;
		float near_plane = 1.-smoothstep(.15,.80,abs(u-.5));
		float bend = abs(fract(plane)-.5)*2.;
		float cleft = smoothstep(.47,.53,bend)*.22 + bend*.22;
		float fine = 1.-smoothstep(.038,.24,edge.x+2.3*edge.y);
		float age = smoothstep(.03,.54,UV.y);
		float backlight = smoothstep(.6,.91,diagonal) * (1.-smoothstep(.93,1.12,diagonal));
		// Bright, asymmetrical edges rather than an outline around every face.
		float joint = min(UV.x,1.-UV.x)-cap*.5*clamp((UV.y-.76)/.24,0.,1.);
		float polish = fillet(joint,.012,edge.x+cap*edge.y*2.);
		float window = smoothstep(.19,.21,plane) - smoothstep(.23,.27,plane);
		float veil = smoothstep(.028,.12,abs(diagonal-.714))*.13;
		float spark = 0.;
		if(grade > 0 && -VERTEX.z < 17.) {
			float layer = fract(plane*2.81+phase*2.);
			float impurity = 0.;
			if (textured) {
				impurity = (texture(stonegrain,behind*vec2(.32,1.02)+phase).g-.879);
			}
			float healing = diagonal+.051*abs(layer-.5)+.012*abs(fract(u*6.8+v*7.)-.5)
				+.17*impurity+.117*phase;
			float seam = fillet(healing-.720,.0037,edge.y+edge.x*.054);
			float gloss = fillet(healing-.713,.0017,edge.y+edge.x*.054);
			float prism = fillet(fract(plane*1.9)-.5,.012,edge.x*1.9);
			float rib = sin(133.*diagonal+1.8*sin(diagonal*14.));
			veil += fine*(.019*rib-.08*seam+impurity*.96);
			spark += (.167*seam+.133*gloss+.07*prism)*(1.-bevel)*fine;
		}
		if(grade > 1 && -VERTEX.z < 11.) {
			// Sparse birefringent mica inclusions inside the virtual core.
			vec2 cells = behind*vec2(7.,23.)+phase*43.;
			vec2 cell = floor(cells);
			float salt = fract(52.982*fract(dot(cell,vec2(.06711,.005837))));
			vec2 delta = abs(fract(cells)-.5-.29*vec2(fract(salt*7.1)-.5,fract(salt*13.7)-.5));
			float chip = 1.-smoothstep(.05,.21,delta.x+delta.y*.74);
			spark += step(.78,salt)*chip*.44*fine;
		}
		vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
		float horizon = abs(bounce.y+.22*bounce.x-.17);
		float ribbon = 1.-smoothstep(.018,.12,horizon);
		float strip = 1.-smoothstep(.01,.048,abs(horizon-.146));
		float gleam = rim*.32+(ribbon*.12+strip*.057)*(.25+.75*age);
		vec3 white = mix(base,vec3(.93,.88,1.),.66);
		float frosting = clamp(cap*.16+bevel*.23+polish*.18,0.,.44);
		base = mix(base,white,frosting*age);
		base *= (.63+cleft+.13*near_plane+veil)*(.80+.20*age);
		light = base*(.13+.14*age+.09*backlight);
		light += white*(.088*window+.12*backlight+.22*bevel+.30*polish+spark+gleam)*(.27+.73*age);
		wet = .84+.10*cap;
	}
	if(!OUTPUT_IS_SRGB) {
		base = pow(max(base,vec3(0.)),vec3(2.2));
		light = pow(max(light,vec3(0.)),vec3(1.63));
	}
	ALBEDO = base;
	EMISSION = light;
	ROUGHNESS = .92-.74*wet;
	SPECULAR = .12+.36*wet;
}
