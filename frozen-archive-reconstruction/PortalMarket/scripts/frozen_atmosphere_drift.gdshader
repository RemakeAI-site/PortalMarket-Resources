shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D pressure : repeat_enable, filter_linear_mipmap;
uniform vec4 weather;
varying float mist;
void vertex() {
	float ridge=sin(5.*UV.x-weather.x*1.27+UV2.x);
	VERTEX.y+=UV.y*UV2.y*(.14*ridge+weather.z*.53);
	VERTEX.z+=.13*UV.y*ridge;
	float d=distance(CAMERA_POSITION_WORLD,VERTEX);
	mist=smoothstep(1.,3.,d)*(1.-smoothstep(15.,25.,d));
}
void fragment() {
	vec2 p=vec2(UV.x*.275-.042*weather.x,UV.y*.099);
	p+=vec2(UV2.x,UV2.x*.45);
	vec2 body=texture(pressure,p).rg;
	float fluff=texture(pressure,p*2.7+vec2(.022*weather.x,.19)).g;
	float edge=smoothstep(0.,.26,UV.x)*(1.-smoothstep(.48,.98,UV.x));
	float gradient=smoothstep(.0,.23,UV.y)*(1.-smoothstep(.29,.96,UV.y));
	float plume=smoothstep(.31,.77,.53*body.r+.21*body.g+.26*fluff);
	ALBEDO=mix(vec3(.732,.831,.988),vec3(.98,.962,.94),weather.w);
	ALPHA=(.114+.105*weather.y+.236*weather.z)*plume*gradient*edge*mist;
}
