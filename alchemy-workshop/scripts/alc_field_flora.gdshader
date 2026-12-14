shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// UV.x is a finish tag; UV.y is the tissue's own light. A whole botanical,
// including folded leaves, veins, droplets and moth wings, shares one draw.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float bloom=1.;
uniform float pulse=0.;
varying vec3 point;
varying vec3 axis;
varying float kind;
void vertex(){
	kind=floor(UV.x+.5);
	point=VERTEX;
	axis=NORMAL;
	float fresh=smoothstep(.04,.98,bloom);
	float alive=step(1.5,kind);
	float delicate=step(3.5,kind);
	float high=max(0.,VERTEX.y);
	float t=TIME*1.72+MODEL_MATRIX[3].x*1.3;
	float a=sin(t+high*1.93);
	VERTEX.x+=high*(.015+.01*pulse)*a*alive;
	VERTEX.y*=mix(1.,.51+.49*fresh,alive);
	if(kind>5.5 && kind<6.5){
		VERTEX.z+=.26*abs(point.x)*sin(t*3.1);
		VERTEX.y+=.029*sin(t*1.95);
	}
	if(kind>6.5 && kind<7.5){
		float k=t+point.x*4.+point.z*6.;
		VERTEX.xz+=.043*vec2(cos(k),sin(k));
		VERTEX.y+=.056*cos(k*1.29);
	}
	if(kind>7.5){
		VERTEX.y+=fresh*.038*sin(t*1.4);
	}
	VERTEX.y+=delicate*.034*pulse;
}
void fragment(){
	vec3 n=abs(axis);
	vec2 uv=n.y>max(n.x,n.z)?point.xz:(n.x>n.z?point.zy:point.xy);
	float bark=1.-step(.5,abs(kind-1.));
	float alive=step(1.5,kind);
	float prism=step(3.5,kind);
	float metal=1.-step(.5,abs(kind-5.));
	float airy=step(5.5,kind);
	float fresh=smoothstep(.0,.98,bloom);
	vec3 dye=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){dye=pow(dye,vec3(2.2));}
	vec3 noise=texture(grain,uv*mix(vec2(2.5),vec2(4.7,.72),bark)).rgb;
	float marks=dot(noise-.5,vec3(.39+.23*bark,.31,.23));
	float lift=.5+.5*sin(TIME*2.15+point.x*4.+point.y*1.72);
	float rim=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec3 winter=mix(vec3(.12,.17,.13),dye,.29);
	dye=mix(dye,winter,alive*(1.-fresh)*.89);
	ALBEDO=dye*(.97+marks*(.84-.68*prism));
	ROUGHNESS=clamp(.89-.56*prism-.13*airy+.3*marks,.19,.96);
	METALLIC=.46*metal+.13*airy;
	SPECULAR=.26+.26*prism;
	float shine=UV.y*mix(1.,.05+.95*fresh,alive)*(.85+.15*lift+1.85*pulse);
	EMISSION=dye*(.067*alive+shine+.15*prism*rim*rim+.02*pulse);
}
