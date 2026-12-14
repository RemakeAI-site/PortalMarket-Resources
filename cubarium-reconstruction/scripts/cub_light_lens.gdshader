shader_type sky;
// High, mineral-rich air above the Silica Range. The dome is independent of
// the camera position and time; no cycling radiance map or translucent quads.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 source;
uniform int tier = 2;

float sample_air(vec2 p) { return texture(clouds,p).r; }
void sky() {
	vec3 v = EYEDIR;
	float h = v.y;
	float chord = max(0.,2.-2.*dot(v,source));
	float warm = 1./(1.+chord*2.35);
	float glow = 1./(1.+chord*38.);


	// A cold steel roof, eggshell at the waterline and copper at low sun.
	vec3 zenith = vec3(.068,.164,.292);
	vec3 high = mix(vec3(.129,.318,.477),vec3(.347,.498,.617),warm);
	vec3 low = mix(vec3(.774,.828,.836),vec3(1.,.806,.565),warm);
	vec3 c = mix(low,high,smoothstep(.096,.584,h));
	c = mix(c,zenith,smoothstep(.464,.997,h));
	c += vec3(.196,.088,.036)*warm*warm;

	// The horizontal slip and shear both live on the dome. Two samples
	// toward the same incident light sculpt a rim on the broken cirrus.
	vec2 p = v.xz/(.31+max(h,0.));
	vec2 st = p*vec2(.166,.397)+vec2(.136,.531);
	float weather = sample_air(st*.49-.13);
	st += (weather-.5)*vec2(.074,.131);
	float pressure = sample_air(st);
	float rimside = sample_air(st+source.xz*.014);
	float cloud = pressure;
	if (tier>0) cloud = mix(cloud,sample_air(st*2.67+.137),.278);
	if (tier>1) cloud = mix(cloud,sample_air(st*6.01+.233),.151);
	float veil = smoothstep(.042,.291,h)*(1.-smoothstep(.76,.994,h));
	float density = smoothstep(.429,.657,cloud);
	float line = 4.*density*(1.-density);
	float lit = clamp(.18+2.15*(pressure-rimside)+line*.28+warm*.24,0.,1.);
	vec3 gray = mix(vec3(.176,.303,.427),vec3(.557,.534,.514),warm);
	vec3 bright = mix(vec3(.747,.885,.934),vec3(1.,.847,.621),warm);
	c = mix(c,mix(gray,bright,lit),density*veil*(.837-.43*glow));
	c += line*veil*vec3(.105,.092,.084)*(.47+warm);

	// A faint spectral fault in a high ice cloud. The low-frequency facets
	// are formed by plane intersections, not a repeating lightning pattern.
	float along = v.x*.893-v.z*.443;
	float visible = smoothstep(-.76,-.28,along)*(1.-smoothstep(.86,1.,along));
	float slate = h+.115*v.x+.215*v.z;
	float facet = .372+.172*abs(along-.49)-.192*abs(along-.295)+.12*abs(along-.636);
	float slip = slate-facet;
	float wisps = 1./(1.+363.*slip*slip);
	float gap = 1.-smoothstep(.0018,.011,abs(slip));
	float glint = 1.-smoothstep(.002,.006,abs(slip+.023+.065*abs(along-.42)));
	vec3 spectrum = mix(vec3(.523,.396,.985),vec3(.236,.967,.973),smoothstep(-.057,.069,slip));
	c += spectrum*visible*veil*(1.-.84*density)*(.131*wisps+.117*gap+.048*glint)*(.29+weather);

	// A cooler range behind the two 3D ridgelines. The more distant ridge
	// loses contrast first; vein-like fins trail down across each slope.
	vec2 ring = v.xz/max(length(v.xz),.001);
	float cap = sample_air(ring*.316+.701);
	float ridge = sample_air(ring*.611+.245);
	float teeth = sample_air(ring*2.00-.091);
	float crest = .258+.183*(cap-.48)+.110*(ridge-.41)+.034*(teeth-.52);
	float back = .281+.111*(ridge-.32)+.121*(weather-.46)+.026*(teeth-.47);
	float falloff = smoothstep(.166,.357,h);
	float fin = sample_air(ring*.805+vec2(.897,-.765)*h);
	if (tier>0) fin += (sample_air(ring*1.41+vec2(1.71,-1.34)*h)-.5)*.49;
	vec3 mist = mix(vec3(.601,.756,.835),vec3(.958,.785,.647),warm);
	vec3 lee = mix(vec3(.244,.442,.565),vec3(.616,.592,.584),warm);
	vec3 cliff = mix(lee,mist,.308+.25*fin+.308*(1.-falloff));
	c = mix(c,mix(low,mist,.63),.614*(1.-smoothstep(back-.003,back+.023,h)));
	c = mix(c,cliff,1.-smoothstep(crest-.003,crest+.006,h));
	c = mix(c,vec3(.112,.152,.196),smoothstep(.038,.426,-h));

	float open = smoothstep(crest-.002,crest+.019,h);
	c += open*(vec3(.202,.142,.043)*glow + vec3(.187,.129,.072)/(1.+290.*chord));
	float disk = (1.-smoothstep(.00165,.00198,chord))*open;
	COLOR = mix(c,vec3(1.23,1.15,.975),disk*(1.-.27*density));
}
