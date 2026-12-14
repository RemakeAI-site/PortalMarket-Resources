shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform float winding : hint_range(0.,2.) = 0.;
uniform float aligned : hint_range(0.,1.) = 0.;
uniform bool sample_goods = false;
varying vec3 pigment;
varying vec2 grain;
void vertex() {
	pigment=COLOR.rgb;
	vec3 p=VERTEX*(sample_goods ? 3.2 : 1.);
	vec3 side=abs(NORMAL);
	grain=side.x>max(side.z,side.y) ? p.zy : (side.y>side.z ? p.xz : p.xy);
}
void fragment() {
	vec3 c=pigment;
	float tag=UV.x;
	float hot=UV.y;
	float steel=.40;
	float wear=.39;
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec2 g=texture(fibres,grain*vec2(1.48,1.13)).rg-.5;
	float scratches=sin(302.*grain.y+24.*g.r+2.6*sin(grain.x*8.))*g.g;
	float frost=smoothstep(-.05,.26,g.r+g.g*.61);
	vec3 cast=vec3(.11,.22,.33)+vec3(.53,.32,.115)*clamp(NORMAL.y+.19,0.,1.);
	if(sample_goods) {
		steel=clamp(UV2.x+.042,.04,.62);
		wear=clamp(UV2.y*.81+.02,.14,.82);
		hot=UV.x*1.52+.083;
		c*=1.08+(.18+.21*UV2.y)*g.r+.073*scratches;
		hot+=.085*smoothstep(.32,.65,dot(c,vec3(.3,.51,.19)));
	} else if(tag<.5) {
		steel=.031;
		wear=.83;
		c*=.97+.54*g.r+.15*g.g;
	} else if(tag<1.5) {
		c*=.995+.173*g.r+.19*scratches;
		c=mix(c,vec3(.153,.329,.291),frost*.163);
	} else if(tag<3.5) {
		steel=.073;
		wear=.29;
	} else if(tag<4.5) {
		steel=.19;
		wear=.3;
		c*=.98+.193*g.r;
	} else if(tag<5.5) {
		steel=.014;
		wear=.86;
		c*=.98+.19*g.r;
	} else if(tag<6.5) {
		steel=.051;
		wear=.62;
		c*=.954+.18*g.r+.34*scratches+.093*sin(104.*grain.y+7.5*g.r+3.1*grain.x);
	} else if(tag<7.5) {
		vec3 ruins=mix(c*.81,vec3(.18,.51,.46),.22+frost*.61);
		vec3 prior=mix(c,vec3(.45,.87,.82),.54+frost*.29);
		vec3 restored=c*vec3(1.28,1.19,1.17);
		c=mix(mix(ruins,prior,min(winding,1.)),restored,max(0.,winding-1.));
		hot+=.21*winding;
		wear=.76-.21*winding;
	} else {
		hot+=.35*aligned;
		c=mix(c,vec3(1.,.91,.44),aligned*.65);
		steel=.17;
		wear=.30;
	}
	vec3 glow=c*(hot+.028)+cast*steel*(.11+.53*rim*rim);
	if(!OUTPUT_IS_SRGB) {
		c=pow(max(c,vec3(0.)),vec3(2.2));
		glow=pow(max(glow,vec3(0.)),vec3(2.2));
	}
	ALBEDO=c;
	METALLIC=steel;
	ROUGHNESS=clamp(wear-g.r*.12,.13,.98);
	SPECULAR=.51;
	EMISSION=glow;
}
