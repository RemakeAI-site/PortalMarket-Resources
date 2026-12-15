shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Сланец, железистая крошка и выщелоченные линзы. No depth or screen reads.
// All meshes use a shared shader and a single, seamless 256px RGBA chart.
uniform sampler2D striations : repeat_enable, filter_linear_mipmap;
uniform float wetness : hint_range(0,1)=0.43;
uniform bool fine = true;
varying vec3 site;
varying vec3 up;
void vertex() {
	site=VERTEX;
	up=NORMAL;
}
void fragment() {
	vec3 p=site;
	vec3 n=normalize(up);
	vec3 color=COLOR.rgb;
	float rough=.83;
	float spec=.24;
	float metal=0.;
	float response=0.;
	float atmosphere=1.-smoothstep(-15.,-.45,p.y);
	float cave=smoothstep(12.7,14.7,p.x)*(1.-smoothstep(18.34,20.33,p.x))*smoothstep(16.02,18.43,-p.z)*(1.-smoothstep(23.91,26.35,-p.z))*(1.-smoothstep(3.96,5.87,p.y));
	float rain=wetness*(1.-.91*cave);
	if (UV.x<.5) {
		// Two skewed strata scales slide under a foot-worn ash trail.
		vec2 trail_space=vec2(dot(p.xz,vec2(.919,.394)),dot(p.xz,vec2(-.394,.919)));
		vec4 shale=texture(striations,trail_space*vec2(.158,.219));
		vec4 gravel=texture(striations,p.xz*.343+vec2(.033,.122));
		vec2 normal2=shale.gb-.5;
		float detail=0.;
		if(fine) {
			vec4 flecks=texture(striations,trail_space*vec2(1.34,.83));
			normal2+=(flecks.gb-.5)*.49;
			detail=.133*(flecks.a-.5)+.092*(flecks.r-.5);
		}
		float pattern=.51*(shale.r-.5)+.144*(gravel.a-.5)+.218*(gravel.r-.5)+detail;
		float path=smoothstep(.23,.82,UV.y+.35*(shale.a-.5)+.19*(gravel.a-.5));
		float oxide=smoothstep(.58,.88,shale.a+.21*(gravel.r-.5));
		color=mix(color,vec3(.591,.468,.376),oxide*.36);
		vec3 grit=mix(vec3(.389,.322,.269),vec3(.566,.492,.386),smoothstep(.15,.86,gravel.a));
		grit*=.96+.12*(shale.a-.5)+.13*(shale.r-.5);
		// Broken ash around the ferns, not painted pavement edges.
		color=mix(color,grit,path*(.89-.42*cave));
		color*=.947+.91*pattern+.36*detail;
		color+=vec3(.062,.065,.078)*smoothstep(.72,.955,gravel.r);
		float turn=.44*(gravel.r-.5)+.4*(shale.a-.5)+.12*(gravel.a-.5);
		float saturated=(1.-smoothstep(-.19,.208,turn+.23*path))*rain;
		color*=mix(vec3(1.),vec3(.61,.71,.85),saturated);
		rough=mix(.93,.56,saturated)-.057*rain+.065*pattern;
		spec=.107+.178*saturated+.055*rain;
		vec2 slope=vec2(dot(normal2,vec2(.919,-.394)),dot(normal2,vec2(.394,.919)));
		slope=slope*.49+(gravel.gb-.5)*.17;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz);
	} else if (UV.x<1.5) {
		// Triplanar schist, bedding seams with a regional dip, no UV stretch.
		float sx=smoothstep(.17,.79,abs(n.x));
		float sy=smoothstep(.26,.84,abs(n.y));
		vec4 face=texture(striations,p.xy*vec2(.217,.304));
		vec4 transverse=texture(striations,p.zy*vec2(.234,.292)+vec2(.44,.07));
		vec4 chart=mix(face,transverse,sx);
		if(fine) {
			vec4 crown=texture(striations,p.xz*vec2(.233,.261)+vec2(.1,.2));
			chart=mix(chart,crown,sy);
		}
		float joint=chart.r-.5;
		float gr=chart.a-.5;
		float theta=.068*p.x-.111*p.z+p.y+.196*sin(p.x*.812-p.z*.593)+.168*joint+.12*gr;
		float vein=sin(theta*8.46+sin(theta*3.1)+gr*.9);
		float rim=1.-smoothstep(.024,.155,fwidth(theta));
		float feldspar=rim*smoothstep(.83,.974,vein)*smoothstep(-.18,.19,gr+.31*joint);
		float iron=smoothstep(.48,.79,chart.a-.23*joint);
		float shadow=1.-smoothstep(.12,.42,chart.r);
		float crown=clamp(.19+.81*n.y,0.,1.);
		color*=.984+.48*joint+.21*gr-.19*shadow;
		color=mix(color,vec3(.588,.438,.374),iron*.18);
		color+=vec3(.137,.149,.158)*feldspar*(1.-.42*crown);
		float damp=rain*(.54+.33*crown-.45*joint);
		damp+=.32*cave+.18*atmosphere;
		color*=mix(vec3(1.),vec3(.59,.71,.83),damp);
		rough=.874-.4*damp+.077*joint;
		spec=.168+.26*damp;
		vec2 d=chart.gb-.5;
		vec3 slope=mix(vec3(d.x,d.y,0.),vec3(0.,d.y,d.x),sx);
		slope=mix(slope,vec3(d.x,0.,d.y),sy)*.49;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(slope,0.)).xyz);
	} else if (UV.x<2.5) {
		response=UV.y;
	} else if (UV.x<3.5) {
		// A diode-blue line in each thunderglass cleavage, not a halo.
		float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		rough=.24+.17*edge;
		spec=.51;
		color*=.77+.3*edge;
		response=UV.y+.22*edge;
	} else {
		metal=.64;
		rough=.39+.14*UV.y-.13*rain;
		spec=.46;
		if (UV.x>4.5) {metal=.14; response=.43+UV.y;}
	}
	// A cyan reflection from the thunder bed and a cold shaft of light
	// entering the actual skylight in the folded rock ceiling.
	float field=1.-smoothstep(.13,2.01,length(p.xz-vec2(17.68,-22.3)));
	float shaft=1.-smoothstep(.36,1.9,length(p.xz-vec2(16.34,-21.57)+p.y*vec2(.098,.038)));
	color+=cave*(field*vec3(.036,.122,.148)+shaft*vec3(.091,.123,.155));
	response+=cave*(.132+.188*field+.163*shaft);
	color=mix(color,vec3(.284,.343,.464),atmosphere*.78);
	response+=atmosphere*.52;
	color=clamp(color,vec3(.001),vec3(.996));
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	EMISSION=ALBEDO*response;
	ROUGHNESS=clamp(rough,.17,.97);
	SPECULAR=spec;
	METALLIC=metal;
}
