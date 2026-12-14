shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform int finish = 0;
uniform sampler2D mineral : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 wn;

float hash2(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p) {
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(cell),hash2(cell+vec2(1.,0.)),f.x),
	           mix(hash2(cell+vec2(0.,1.)),hash2(cell+vec2(1.)),f.x),f.y);
}
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 normal=normalize(wn);
	vec3 base=COLOR.rgb;
	vec3 light=vec3(0.);
	if (finish==0) {
		// Exposed soil, sun breaking through the boughs, and gold leaf litter.
		vec2 p=wp.xz;
		float moss=noise2(p*.61);
		float grain=texture(mineral,p*.84).r;
		float fleck=noise2(p*4.);
		float canopy=noise2(p*vec2(.48,.35)+vec2(6.7,1.8))*.66+.34*fleck;
		float sun=smoothstep(.42,.79,canopy);
		float bend=.31*sin(p.y*.49)+.44*(moss-.5);
		float path=1.-smoothstep(.72,2.38,abs(p.x-bend)+.56*(fleck-.5));
		float cross_path=1.-smoothstep(.34,1.26,abs(p.y-5.24-.4*sin(p.x*.43))+.33*(fleck-.5));
		float wear=max(path,cross_path*.92);
		vec3 grass=mix(vec3(.067,.176,.141),vec3(.42,.54,.211),clamp(.65*moss+.24*fleck+.22*sun,0.,1.));
		vec3 earth=mix(vec3(.218,.134,.10),vec3(.69,.454,.231),.20+.47*moss+.24*fleck);
		float flakes=smoothstep(.795,.915,grain*.37+fleck*.63)*(.33+.67*sun);
		base=mix(grass,earth,wear)*(.58+.42*grain+.14*fleck);
		base=mix(base,vec3(.98,.57,.125),flakes*.64);
		float roots=1.-smoothstep(.25,1.62,length(vec2(abs(p.x)-3.18,p.y+1.73)));
		base*=.85+.28*sun-.48*roots;
		light=base*(.16+.21*sun)+vec3(.09,.043,.005)*sun;
	} else if (finish==1) {
		// The same winding amber bed crosses the perimeter, cliff teeth and ledges.
		float x=wp.x*.86+wp.z*.71;
		vec2 p=vec2(x,wp.y+.21*wp.z);
		float grit=texture(mineral,p*.43).r;
		float fault=noise2(p*vec2(.53,.87));
		float water=noise2(p*vec2(1.64,.74)+2.);
		float cut=wp.y+.16*x+.58*sin(x*.53)+1.26*fault+.52*water;
		float seam=abs(fract(cut*.47)-.5);
		float aa=clamp(fwidth(cut)*.42,.006,.115);
		float pocket=smoothstep(.46,.83,noise2(p*.51+4.)*.70+.30*water);
		float bed=1.-smoothstep(.007+.022*water,.016+.022*water+aa,seam);
		float glint=1.-smoothstep(.002,.011+aa,abs(seam-.012));
		float band=.5+.5*cos(cut*12.56637);
		float moss=smoothstep(.54,.96,water*.49+max(0.,normal.y)*.45+fault*.32);
		vec3 slate=mix(vec3(.099,.143,.149),vec3(.43,.354,.259),.34*fault+.17*band+.31*grit);
		base=mix(slate,vec3(.29,.397,.168),moss)*(.72+.38*grit);
		base=mix(base,vec3(1.,.49,.062),bed*pocket);
		light=base*.12+vec3(1.,.39,.043)*pocket*(bed*.38+.29*glint+.135*(1.-smoothstep(.02,.104,seam)));
	} else {
		// The vertex opacity channel is a baked light mask, not transparency.
		float grain=texture(mineral,vec2(wp.x+wp.z*.71,wp.y+wp.z*.52)*.95).r;
		base*=.83+.24*grain;
		light=base*(.165+.93*COLOR.a);
	}
	ALBEDO=base;
	EMISSION=light;
	ROUGHNESS=.85;
}
