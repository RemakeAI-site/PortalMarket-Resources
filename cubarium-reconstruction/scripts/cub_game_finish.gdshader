shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D fibres: repeat_enable, filter_linear_mipmap;
uniform bool field_find = false;
varying vec3 local;
varying vec3 pigment;
varying vec3 grain_uv;
void vertex() {
	local=VERTEX;
	pigment=COLOR.rgb;
	vec3 p=local*(field_find?3.2:1.0);
	grain_uv=vec3(p.x*.89+p.z*.71+.19*p.y,p.y*1.12-.33*p.x+.43*p.z,p.z*.67-.52*p.x);
}
void fragment() {
	vec3 c=pigment;
	float tag=UV.x;
	float hot=UV.y;
	float steel=.12;
	float wear=.55;
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float fresnel=edge*edge;
	vec2 g=texture(fibres,grain_uv.xy*.85+grain_uv.z*.13).rg;
	float grain=clamp((g.x-.5)*2.,-1.,1.);
	float fault=sin(39.*grain_uv.y+8.*sin(grain_uv.z*7.)+grain*5.2);
	vec3 reflected=vec3(.39,.66,.90)*max(0.,NORMAL.y+.12)+vec3(.50,.28,.15);
	if(field_find) {
		steel=clamp(UV2.x+.042,.04,.65);
		wear=clamp(UV2.y*.78+.019,.14,.77);
		hot=UV.x*1.64+.069;
		float veins=smoothstep(.22,.62,dot(c,vec3(.32,.54,.14)));
		c*=1.08+(.078+.09*UV2.y)*grain+.043*fault;
		hot+=veins*.075;
	} else if(tag<.5) {
		steel=.031;
		wear=.83;
		c*=.96+.18*grain+.11*fault;
	} else if(tag<1.5) {
		steel=.41;
		wear=.42;
		c*=.963+.15*grain;
	} else if(tag<2.5) {
		steel=.081;
		wear=.30;
	} else if(tag<3.5) {
		steel=.156;
		wear=.18;
		c*=1.09+.085*grain+.055*fault;
		hot+=.235*fresnel;
	} else if(tag<4.5) {
		steel=.24;
		wear=.35;
		c*=1.+.093*grain;
	} else {
		steel=.0;
		wear=.83;
		c*=.95+.12*grain;
	}
	vec3 sheen=reflected*steel*(.068+.44*fresnel);
	vec3 emit=c*hot+sheen;
	if(!OUTPUT_IS_SRGB) {
		c=pow(max(c,vec3(0.)),vec3(2.2));
		emit=pow(max(emit,vec3(0.)),vec3(2.2));
	}
	ALBEDO=c;
	METALLIC=steel;
	ROUGHNESS=clamp(wear-.072*grain,.12,.97);
	SPECULAR=.51;
	EMISSION=emit;
}
