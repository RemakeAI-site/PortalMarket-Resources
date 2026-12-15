shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
// Local decorative energy film. The game's real portal trigger is unchanged.
uniform int quality=1;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float t=TIME*.33;
	float core=sin(a*3.0+9.4*r-1.6*t+.36*sin(a*4.0+t));
	float outer=sin(a*6.0-6.3*r+t);
	float winding=smoothstep(.57,.98,core)*smoothstep(.15,.55,r);
	float edges=smoothstep(.30,.74,r)*(1.-smoothstep(.84,1.,r));
	float seed=quality>0 ? pow(max(0.,outer),24.)*(.46+.54*cos(33.*r-2.*t)*cos(32.*r-2.*t)) : 0.;
	vec3 honey=mix(vec3(.39,.165,.025),vec3(.97,.64,.20),.31+.46*winding);
	ALBEDO=honey*(.30+.55*seed+.24*winding);
	ALPHA=(.12+.47*winding+.18*seed)*edges;
}
