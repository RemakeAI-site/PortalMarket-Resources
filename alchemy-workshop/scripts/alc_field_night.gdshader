shader_type sky;
// Fixed sky; one radiance rebuild at dusk. The moon's halo catches a narrow
// band of airborne pollen. Use the same distant ridge as the afternoon sky.
uniform sampler2D veil : repeat_enable, filter_linear_mipmap;
float seed(vec2 p){
	vec3 v=fract(p.xyx*vec3(.0937,.1331,.1471));
	v+=dot(v,v.yzx+31.48);
	return fract((v.x+v.z)*v.y);
}
void sky(){
	vec3 d=EYEDIR;
	vec3 moon=normalize(vec3(-.43,.56,-.88));
	float h=d.y;
	float dist=max(0.,2.-2.*dot(d,moon));
	vec3 c=mix(vec3(.34,.34,.52),vec3(.071,.117,.301),smoothstep(.02,.56,h));
	c=mix(c,vec3(.011,.026,.097),smoothstep(.38,.99,h));
	vec2 uv=d.xz/(.31+max(.0,h));
	float p=texture(veil,uv*.229+vec2(.72,.19)).r;
	float cloud=texture(veil,uv*vec2(.271,.483)+.18*p).r;
	float mist=smoothstep(.53,.71,cloud)*smoothstep(.05,.4,h);
	vec2 cells=uv*114.;
	float r=seed(floor(cells));
	float star=(1.-smoothstep(.035,.157,length(fract(cells)-.5)))*smoothstep(.88,.995,r);
	c+=vec3(.86,.95,1.)*star*smoothstep(.14,.46,h)*(1.-mist);
	c+=vec3(.135,.076,.132)*mist;
	c+=vec3(.35,.52,.73)/(1.+81.*dist);
	c+=vec3(.49,.54,.67)/(1.+660.*dist);
	c=mix(c,vec3(1.08,1.15,1.24)-.16*cloud,1.-smoothstep(.003,.00334,dist));
	vec2 circle=d.xz/max(length(d.xz),.001);
	float low=texture(veil,circle*.32+.533).r;
	float bluff=texture(veil,circle*1.14+.27).r;
	float far_peak=.183+.176*(low-.24)+.071*bluff;
	float spine=.100+.131*bluff+.037*low;
	c=mix(c,vec3(.096,.144,.277)+.035*p,1.-smoothstep(far_peak-.005,far_peak+.007,h));
	c=mix(c,vec3(.041,.114,.159)+.035*cloud,1.-smoothstep(spine-.002,spine+.003,h));
	COLOR=mix(c,vec3(.013,.031,.069),smoothstep(.01,.49,-h));
}
