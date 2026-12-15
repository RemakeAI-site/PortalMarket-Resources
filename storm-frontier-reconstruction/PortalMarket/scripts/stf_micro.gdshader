shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Single opaque surface. No depth copies or per-decal screen samples.
// The tile holds layered grain, brush scratches, lichen and a water micro-normal.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float wind : hint_range(0.,1.)=.42;
uniform float wetness : hint_range(0.,1.)=.51;
uniform bool fine=true;
varying vec3 site;
varying float up;
void vertex() {
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up=max((MODEL_NORMAL_MATRIX*NORMAL).y,0.);
	// Tuck weathered outlines below the seating plane. Fine relief
	// at the lip breaks up stamped convex silhouettes without transparency.
	float d=fract(UV2.y);
	float scab=sin(21.*site.x+14.3*site.z)*cos(16.2*site.z);
	if (UV2.y>=1.&&UV2.y<1.14) VERTEX.y-=.0058+.00265*scab;
	else if (UV2.y>=8.5&&UV2.y<8.604) VERTEX.y-=.00505+.00237*scab;
	else if (UV2.y>=7.&&UV2.y<7.10) VERTEX.y-=.0061+.0017*scab;
	else if (UV2.y>2.&&UV2.y<2.99) {
		float stem=d;
		float phase=dot(site.xz,vec2(1.63,.593))+TIME*(1.9+wind*.91);
		float reach=(.014+.052*wind)*stem*stem;
		float gust=.63*sin(phase)+.36*sin(phase*1.94+6.1*site.y);
		// Inverse of the orthogonal (uniform X/Z) instance basis: all
		// blades bow leeward, irrespective of placement orientation.
		vec3 push=vec3(gust+.42,-.19*abs(gust),.364*(gust+.42)+.12*cos(phase));
		VERTEX+=transpose(mat3(MODEL_MATRIX))*push*reach;
	}
}
void fragment() {
	vec3 c=vec3(UV,UV2.x);
	float code=floor(UV2.y);
	float weight=fract(UV2.y);
	vec3 p=site;
	vec2 coord=p.xz*1.078+p.y*vec2(.34,1.46);
	vec4 g=texture(grain,coord);
	if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	edge*=edge;
	float damp=wetness;
	if(p.y<4.2&&((p.x>7.427&&p.x<11.445&&p.z< -3.987&&p.z> -9.03)||(abs(p.x)<5.47&&p.z< -15.18&&p.z> -24.9))) damp=0.;
	if (p.x>13.7&&p.x<19.1&&p.z< -17.3&&p.z> -24.54) damp*=.3;
	float rough=.8;
	float spec=.24;
	float alloy=0.;
	float glow=.165;
	vec3 back=vec3(0.);
	if(code<.5) {
		// Broken ash shale, iron freckles and a damp cleavage face.
		float dry=.778+.43*g.r+.247*(g.b-.42);
		c*=dry*(1.-damp*(.128+.13*up));
		rough=.88-.38*damp*up-.087*g.r;
		spec=.22+.19*damp;
		back=vec3(.07,.1,.132)*damp*edge;
	} else if(code<2.5) {
		float lichen=smoothstep(.57,.82,g.b)*.26;
		c*=vec3(.77,.83,.76)+.33*g.b;
		c+=vec3(.117,.147,.069)*lichen;
		rough=.81-.27*damp;
		if(code<1.5) {
			// Merge the damp slate and lichen lobes instead of a stamped dark bed.
			float tufts=smoothstep(.173,.71,weight+.81*(g.b-.51)+.49*(g.a-.5));
			float salts=.78+.45*g.r+.372*(g.b-.5);
			vec3 margin=vec3(.368,.407,.447)*(1.-.088*damp)*salts;
			if(p.x>13.7&&p.z< -17.3) margin*=.71;
			c=mix(margin,c,tufts);
			c+=vec3(.143,.121,.078)*smoothstep(.59,.87,g.b)*tufts;
		}
		if(code>1.5) {
			glow=.208+.149*weight;
			back+=vec3(.064,.088,.084)*weight*edge;
			if (c.b>c.r*1.15)back+=c*.084*weight;
		}
	} else if(code<3.5) {
		// Old opal skins: only grazing highlights, never a pickup halo.
		c*=.77+.22*g.g;
		rough=.32-.11*damp;
		spec=.48;
		edge*=.73;
		back=vec3(.106,.29,.34)*edge;
		glow=.26;
	} else if(code<6.5||code>8.5) {
		float steam=damp*(.26+.54*up);
		float fibre=g.g;
		if(fine) fibre=mix(fibre,texture(grain,coord*2.7).g,.43);
		c*=.75+.267*g.r+.21*fibre-.142*steam;
		if(code<4.5||code>8.5) {
			alloy=.41+.28*weight;
			rough=.71-.23*fibre-.29*steam;
			c=mix(c,vec3(.233,.41,.415),smoothstep(.735,.951,g.r)*.36);
			spec=.42;
			back=vec3(.126,.169,.189)*edge*(.62+steam);
			glow=.278;
		} else if(code<5.5) {
			rough=.83-.22*steam;
			glow=.219;
		} else {
			rough=.43-.16*steam;
			spec=.32;
			back=vec3(.091,.123,.119)*edge;
			glow=.249;
		}
	} else if(code<7.5) {
		// Opaque retained water. During rain the dark margin broadens,
		// small ripples catch the sky; all animation is local to the pool.
		float lens=smoothstep(.085,.324,weight+.281*g.a-.211+.13*damp);
		if( weight<.18 ) c=mix(vec3(.264,.291,.326),c,weight*5.);
		float ripple=(g.a-.5)*.064;
		if(fine) {
			vec2 sc=p.xz*3.;
			vec2 uv=fract(sc)-.5;
			float k=fract(dot(floor(sc),vec2(.631,.375)));
			float t=fract(TIME*.84+k);
			float r=length(uv+vec2(.27*k-.14,.13-.234*k));
			float ring=(1.-smoothstep(.01,.081,abs(r-.38*t)))*(1.-t);
			ripple+=ring*(.026+.119*wind)*damp;
			back+=vec3(.11,.18,.224)*damp*lens*ring;
		}
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4((g.r-.5)*.105+ripple,0.,(g.a-.5)*.134-ripple,0.)).xyz);
		float sky=clamp(.65*edge+.7*weight+2.*ripple,0.,1.);
		vec3 reflection=mix(vec3(.132,.195,.267),vec3(.422,.574,.688),sky);
		c=mix(c*(.677+.4*g.r),reflection,lens*(.51+.33*damp));
		back+=reflection*max(0.,.072+.271*edge)*lens;
		rough=mix(.674,.183,lens);
		spec=mix(.241,.55,lens);
	} else {
		rough=.87-.209*damp;
		c*=.83+.28*g.r-.08*damp;
		if(weight>.5) {
			float silt=smoothstep(.623,.895,weight+.316*(g.b-.54));
			vec3 gravel=vec3(.334,.373,.412)*(.734+.45*g.r+.309*(g.a-.5));
			if(p.x>13.7&&p.z< -17.3) gravel*=.678;
			c=mix(gravel,c,silt);
		}
	}
	c=clamp(c,vec3(.001),vec3(.99));
	vec3 indirect=c*glow+back;
	if(!OUTPUT_IS_SRGB) {
		c=pow(c,vec3(2.2));
		indirect=pow(max(indirect,vec3(.0)),vec3(2.2));
	}
	ALBEDO=c*(1.-.59*glow);
	EMISSION=indirect;
	ROUGHNESS=clamp(rough,.145,.948);
	SPECULAR=spec;
	METALLIC=alloy;
}
