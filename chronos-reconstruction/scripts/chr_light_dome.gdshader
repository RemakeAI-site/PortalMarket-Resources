shader_type sky;
// Last light above the observatory. Static radiance; no TIME/position
// dependency, multipass, transparent geometry, or camera-facing sun card.
uniform sampler2D cirrus : repeat_enable, filter_linear_mipmap;
uniform vec3 source;
uniform int tier = 2;

float sample_air(vec2 p) { return texture(cirrus,p).r; }
float hair(float d,float w) { return 1.-smoothstep(.0,w,abs(d)); }

// A broken brass ephemeris, etched into the firmament behind the dial.
// Centre and tangent frame stay fixed when the player looks away.
vec3 ephemeris(vec3 ray) {
	vec2 dial = vec2(ray.x,dot(ray.yz,vec2(.954,.2998)));
	float r = length(dial);
	float phase = atan(dial.y,dial.x+.00001)*.15915494;
	float sectors = fract(phase*12.+.214);
	float outer = smoothstep(.042,.083,sectors)*(1.-smoothstep(.871,.916,sectors));
	float inner = smoothstep(.264,.291,sectors)*(1.-smoothstep(.944,.98,sectors));
	float bar = hair(r-.349,.0039)*outer+.62*hair(r-.394,.0028)*inner;
	float teeth = abs(fract(phase*96.+.5)-.5);
	float stroke = hair(teeth,.13)*hair(r-.365,.013);
	float mark = hair(abs(fract(phase*12.+.5)-.5),.021)*hair(r-.372,.022);
	float node = hair(abs(fract(phase*12.+.5)-.5)*.167+abs(r-.395),.009);
	float flare = 1./(1.+3870.*(r-.35)*(r-.35));
	return vec3(1.,.761,.386)*(.337*bar+.218*stroke+.382*mark+.044*flare)
		+vec3(.482,.866,1.)*(.62*node+.15*hair(r-.335,.0034)*inner);
}

void sky() {
	vec3 v = EYEDIR;
	float h = v.y;
	float chord = max(0.,2.-2.*dot(v,source));
	float amber = 1./(1.+chord*4.8);
	float glow = 1./(1.+chord*38.);
	vec3 low = mix(vec3(.836,.656,.835),vec3(1.09,.696,.371),amber);
	vec3 high = mix(vec3(.096,.168,.397),vec3(.498,.362,.534),amber);
	vec3 c = mix(low,high,smoothstep(.034,.562,h));
	c = mix(c,vec3(.048,.069,.209),smoothstep(.48,.998,h));
	c += vec3(.318,.147,.044)*amber*amber;

	// Rays pass through a high wind-sheared layer. Color the torn cloud
	// hems from the direction of the same low sun that casts map shadows.
	vec2 p = v.xz/(.321+max(h,0.));
	vec2 st = p*vec2(.139,.359)+vec2(.394,.232);
	float wind = sample_air(st*.511+.271);
	st += (wind-.5)*vec2(.116,.193);
	float broad = sample_air(st);
	float flank = sample_air(st+source.xz*.014);
	float cloud = broad;
	if (tier>0) cloud = mix(cloud,sample_air(st*2.72-.361),.277);
	if (tier>1) cloud = mix(cloud,sample_air(st*6.37-.917),.143);
	float den = smoothstep(.453,.676,cloud);
	float line = 4.*den*(1.-den);
	float veil = smoothstep(.059,.213,h)*(1.-smoothstep(.666,.965,h));
	float lit = clamp(.126+1.97*(broad-flank)+line*.36+amber*.272,0.,1.);
	vec3 vapor = mix(vec3(.242,.24,.498),vec3(.638,.399,.542),amber);
	vec3 edge = mix(vec3(.792,.754,.933),vec3(1.,.828,.589),amber);
	vec3 body = mix(vapor,edge,lit)+vec3(.116,.083,.051)*line;
	c = mix(c,body,den*veil*(.84-.38*glow));

	// Celestial scale: disappears behind dense parts of the cloud deck.
	if (v.z<-.5 && h>.055) {
		c += ephemeris(v)*smoothstep(.077,.35,h)*(1.-.795*den);
	}
	if (tier>0 && h>.285) {
		vec2 chart = p*34.;
		vec2 cell = floor(chart);
		vec3 b = fract(cell.xyx*vec3(.1031,.11369,.13787));
		b += dot(b,b.yzx+19.19);
		vec3 catalog = fract((b.xxy+b.yzz)*b.zyx);
		vec2 d = fract(chart)-(.15+.7*catalog.xy);
		float point = smoothstep(.957,1.,catalog.z)*hair(length(d),.095);
		c += vec3(.626,.789,.986)*point*smoothstep(.289,.725,h)*(1.-den*veil);
	}

	// Far alpine haze catches the last horizontal strip between the roofs.
	if (h<.39) {
		vec2 r = v.xz/max(length(v.xz),.001);
		float a = sample_air(r*.466-.124);
		float b = sample_air(r*.789+.549);
		float f = sample_air(r*2.879+.662);
		float crest = .166+.222*(a-.46)+.091*(b-.42)+.026*(f-.5);
		float back = .219+.099*(b-.46)+.148*(a-.47)+.043*(f-.55);
		vec3 mist = mix(vec3(.665,.608,.808),vec3(.985,.716,.544),amber);
		vec3 lee = mix(vec3(.417,.412,.666),vec3(.793,.539,.573),amber);
		c = mix(c,mist,.663*(1.-smoothstep(back-.003,back+.013,h)));
		c = mix(c,mix(lee,mist,.26+.279*b),1.-smoothstep(crest-.003,crest+.006,h));
		c = mix(c,vec3(.14,.156,.284),smoothstep(.01,.41,-h));
	}

	// Shaft tracing is a single angular lookup around the sun. The same
	// cirrus field cuts the shaft behind high cloud and the distant ridge.
	if(tier>0 && chord<.45 && h>.159) {
		vec2 sunray = vec2(dot(v.xz,vec2(.857,-.516)),dot(v,vec3(.193,.927,.32)));
		vec2 beam = sunray*inversesqrt(max(dot(sunray,sunray),.0001));
		float broke = smoothstep(.412,.722,sample_air(beam*.129+.511));
		float ribbon = (1.-.85*den)*smoothstep(.158,.302,h)*smoothstep(.0,.018,chord);
		c += vec3(.127,.076,.031)*broke*ribbon*(1.-smoothstep(.012,.45,chord));
	}
	float light = smoothstep(.167,.351,h);
	c += light*(vec3(.218,.159,.075)*glow + vec3(.254,.208,.102)/(1.+222.*chord));
	float disk = 1.-smoothstep(.00177,.00218,chord);
	COLOR = mix(c,vec3(1.31,1.21,.962),disk*(1.-.29*den));
}
