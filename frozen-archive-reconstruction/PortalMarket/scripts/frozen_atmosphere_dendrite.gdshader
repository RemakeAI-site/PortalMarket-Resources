shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// One MultiMesh. A wrapping WORLD lattice (not attached to the eye) makes
// lateral movement and camera turns produce the correct parallax. Sharing
// one wind antiderivative prevents instant position jumps during a squall.
uniform sampler2D flake : repeat_disable, filter_linear_mipmap;
uniform vec4 weather;
uniform vec4 roof0;
uniform vec4 roof1;
uniform vec4 roof2;
uniform vec4 roof3;
uniform vec4 roof4;
uniform float motion = 1.;
varying float alpha;
varying float depth;
varying float seed;

float open_air(vec3 p, vec4 room, float top) {
	vec2 s=abs(p.xz-room.xy)-room.zw;
	return smoothstep(.0,.30,max(p.y-top,max(s.x,s.y)));
}
float integral(float t,float span) {
	float k=clamp(t/span,0.,1.);
	return span*k*k*k*(1.-.5*k)+max(t-span,0.);
}

void vertex() {
	float t=weather.x;
	float local=mod(t,288.);
	float blow=integral(local-103.,11.)-integral(local-119.,16.)+18.5*floor(t/288.);
	float gust=.451*(1.-cos(.71*t))+.126*(1.-cos(1.03*t));
	vec2 wind=vec2(.51,.19)*t+vec2(.74,.23)*gust+vec2(3.92,.98)*blow;
	vec3 eye=CAMERA_POSITION_WORLD;
	vec4 grain=INSTANCE_CUSTOM;
	seed=grain.w;
	float spin=grain.x*111.+grain.y*39.;
	float clock=t*motion;
	float scale=.30+.80*grain.z*grain.z;
	float drift=sin(spin+clock*1.28);
	vec3 span=vec3(18.,8.,18.);
	vec3 p=grain.xyz*span;
	p.y-=clock*(.68+grain.x*.65+grain.y*.34);
	p.xz+=wind*(.78+.39*grain.y)*motion+.26*vec2(drift,cos(spin+clock*.61));
	p=mod(p-eye+.5*span,span)-.5*span;
	depth=length(p);
	vec3 at=p+eye;
	float exposure=smoothstep(.72,1.64,depth)*(1.-smoothstep(6.6,8.94,depth));
	exposure*=1.-smoothstep(3.1,3.98,abs(p.y));
	exposure*=smoothstep(.0,.22,at.y);
	exposure*=open_air(at,roof0,4.5)*open_air(at,roof1,3.8)*open_air(at,roof2,8.4)
		*open_air(at,roof3,14.)*open_air(at,roof4,6.);
	exposure*=1.-smoothstep(weather.y-.054,weather.y+.052,grain.w);
	alpha=exposure*(.85+.145*drift);
	vec2 local_xy=VERTEX.xy*(.056*scale+.006);
	float angle=clock*(grain.z-.43)*2.1+spin;
	float c=cos(angle),s=sin(angle);
	vec2 v=mat2(vec2(c,-s),vec2(s,c))*local_xy;
	vec2 sweep=(VIEW_MATRIX*vec4(.887,-.31,.27,0.)).xy;
	v+=weather.z*motion*1.39*dot(v,sweep)*sweep;
	VERTEX=at+(INV_VIEW_MATRIX*vec4(v,0.,0.)).xyz;
}
void fragment() {
	float r=length(UV-.5);
	float crystal=texture(flake,UV).r;
	float soft=1.-smoothstep(.05,.46,r);
	float dots=smoothstep(2.4,6.6,depth);
	float lum=mix(crystal,soft,.22+.71*dots);
	ALBEDO=mix(vec3(.792,.897,1.),vec3(.99,.979,.932),.24*weather.w+.28*seed);
	ALPHA=lum*alpha;
}
