shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Two tiny, filterable charts. Noise is baked, not sampled procedurally in
// screen space. Compatibility + WebGL: opaque, no depth or screen reads.
uniform sampler2D shore : repeat_enable, filter_linear_mipmap;
uniform sampler2D opus : repeat_enable, filter_linear_mipmap;
uniform float tide = -0.418;
uniform bool fine = true;
varying vec3 p;
varying vec3 bed_n;
void vertex(){
	p = VERTEX;
	bed_n = NORMAL;
}
void fragment(){
	vec3 c = COLOR.rgb;
	vec3 n = normalize(bed_n);
	float rough = .88;
	float gloss = .19;
	float lamp = 0.;
	if (UV.x < 1.) {
		// Tide-combed light sand, mineral drag and a wind-shifted ripple field.
		vec2 drift = vec2(dot(p.xz,vec2(.815,.58)),dot(p.xz,vec2(-.58,.815)));
		vec4 bed = texture(shore,drift*vec2(.159,.227));
		vec4 marl = texture(shore,p.xz*.427+vec2(.12,.37));
		vec2 dn = bed.gb-.5;
		float ridge = bed.r-.5;
		float grain = .5*(marl.a-.5)+.35*(marl.r-.5);
		float speck = 0.;
		if (fine){
			vec4 grit = texture(shore,drift*vec2(1.42,1.76));
			dn += (grit.gb-.5)*.37;
			grain += .59*(grit.a-.5);
			speck = .24*(grit.r-.5);
		}
		float wet = 1.-smoothstep(.017,.212,p.y-tide+.123*ridge+.049*grain);
		float sub = 1.-smoothstep(-.71,-.065,p.y-tide);
		// No uniform dark stain on flat high-water pavement.
		wet *= 1.-smoothstep(-.21,.016,p.y);
		c *= 1.012+.174*ridge+.19*grain+speck;
		c += vec3(.158,.138,.111)*smoothstep(.734,.944,marl.a);
		c *= 1.-.046*(1.-smoothstep(.113,.39,marl.a));
		c *= mix(vec3(1.),vec3(.68,.74,.816),wet*(1.-.77*sub));
		rough = mix(.915,.36,wet)+.065*grain;
		gloss = .17+.31*wet;
		float laid = smoothstep(.095,.87,UV.y+.36*grain+.21*ridge);
		vec2 slope = vec2(dot(dn,vec2(.815,-.58)),dot(dn,vec2(.58,.815)))*.43;
		if (laid > .001) {
			// Hand-set shellstone, twin strips of serpentinite, a bronze pinstripe.
			vec3 stone = texture(opus,p.xz*vec2(.323,.366)+vec2(.11,.082)).rgb;
			float patina = stone.r-.5;
			vec3 slab = mix(vec3(.52,.486,.414),vec3(.831,.782,.662),smoothstep(.13,.87,stone.r+.15*ridge));
			slab *= 1.032+.197*grain+.143*ridge+.52*patina+speck;
			vec2 arm = abs(p.xz-vec2(0.,4.82));
			float branch = min(arm.x-1.27,arm.y-.91+max(arm.x-7.27,0.)*2.);
			float aa = clamp(fwidth(branch),.003,.083);
			float line = 1.-smoothstep(.099-aa,.099+aa,abs(branch));
			float copper = 1.-smoothstep(.011-aa,.011+aa,abs(abs(branch)-.094));
			copper *= 1.-smoothstep(.018,.075,aa);
			float jade = smoothstep(.26,.82,marl.a+.17*bed.r);
			vec3 band = mix(vec3(.063,.237,.219),vec3(.133,.355,.312),jade);
			slab = mix(slab,band*(.96+.77*patina+.15*grain),line);
			slab = mix(slab,vec3(.796,.547,.243),copper*.95);
			c = mix(c,slab,laid);
			slope = mix(slope,(stone.gb-.5)*.81+dn*.1,laid);
			rough = mix(rough,.764+.062*grain-copper*.29,laid);
			gloss = mix(gloss,.26+.22*copper,laid);
		}
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz);
	} else if(UV.x<3.) {
		// Solution-notched limestone. Steep faces read in side projection;
		// rock crowns are measured in plan to prevent a streaky top surface.
		vec4 side_a = texture(shore,p.xy*vec2(.237,.275));
		vec4 side_b = texture(shore,p.zy*vec2(.241,.281)+vec2(.36,-.21));
		vec4 side = mix(side_a,side_b,smoothstep(.13,.83,abs(n.x)));
		float up = smoothstep(.36,.87,abs(n.y));
		if(fine) {
			vec4 cap = texture(shore,p.xz*.271);
			side = mix(side,cap,up);
		}
		float chips = side.a-.5;
		float bed = side.r-.5;
		float depth = p.y-tide+.076*bed+.088*chips;
		float wet = 1.-smoothstep(.023,.325,depth);
		float brine = 1.-smoothstep(.017,.102,abs(p.y-.059+.073*bed+.097*chips));
		float strata = p.y+.127*p.x+.049*p.z+.086*bed+.133*chips+.196*sin(p.z*.47-p.x*.21);
		float ribs = sin(13.86*strata+sin(5.3*strata));
		float shelf = smoothstep(.65,.975,ribs)*(1.-smoothstep(.014,.119,fwidth(strata)));
		float flint = 1.-smoothstep(.09,.356,side.a+.038*bed);
		float lichens = smoothstep(.34,.68,max(0.,n.y)*up*.41+.45*chips+.43*bed+.21*(1.-UV.y));
		float joint = 1.-smoothstep(.04,.154,abs(sin(3.44*strata+.62*bed)-.58*chips));
		c *= .977+.387*chips+.216*bed-.22*flint-.116*joint;
		c += vec3(.095,.084,.067)*shelf*(.46+.41*UV.y);
		c = mix(c,c*vec3(.857,.966,.628),lichens*.84);
		c += vec3(.157,.168,.164)*brine*(.4+side.a);
		c *= mix(vec3(1.),vec3(.516,.726,.779),wet);
		float hollow = 1.-smoothstep(1.58,3.03,length((p.xz-vec2(-15.4,-18.14))*vec2(1.,.86)));
		float wash = hollow*(1.-smoothstep(.11,3.19,p.y));
		c = mix(c,c*vec3(.693,.881,.907)+vec3(.0,.086,.097),wash);
		lamp = wash*(.063+.071*side.r);
		vec2 d = (side.gb-.5)*.38;
		vec3 slope = mix(vec3(d.x,d.y,0.),vec3(0.,d.y,d.x),abs(n.x));
		slope = mix(slope,vec3(d.x,0.,d.y),up);
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(slope,0.)).xyz);
		rough = .898-.455*wet+.06*chips;
		gloss = .188+.209*wet;
	} else if(UV.x<5.) {
		// Offshore outcrops are cooled but retain the current sun direction.
		vec4 hazy = texture(shore,vec2(.08*p.x+.061*p.z,.14*p.y));
		c *= .932+.205*(hazy.a-.5)+.173*smoothstep(.19,.79,n.y);
		c = mix(c,vec3(.368,.575,.652),.097);
		lamp = .158;
	} else if(UV.x<6.) {
		rough = .908;
		lamp = UV.y;
	} else {
		rough = .65-.27*UV.y;
		gloss = .27+.26*UV.y;
		lamp = max(0.,UV.y-1.);
		if (UV.x>6.5) {
			float course = fract(p.y*3.4);
			float seeping = 1.-smoothstep(.045,.79,p.y-tide);
			c *= .947+.083*smoothstep(.025,.16,course)-.22*seeping;
			c = mix(c,vec3(.259,.423,.436),seeping*.56);
		}
		if (fine) {
			vec4 deposit = texture(shore,p.xz*.54+p.y*vec2(.21,.63));
			c *= .964+.092*deposit.a+.13*(deposit.r-.5);
		}
	}
	c = clamp(c,vec3(.002),vec3(.992));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	EMISSION = ALBEDO*lamp;
	SPECULAR = gloss;
	ROUGHNESS = clamp(rough,.17,.99);
}
