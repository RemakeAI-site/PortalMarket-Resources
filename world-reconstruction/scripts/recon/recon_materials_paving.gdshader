shader_type spatial;
render_mode cull_disabled;

// Original forests / observatory roads are gently undulating, not vertical.
// One planar projection and a rotated macro sample avoid nine triplanar taps.
// The astronomical terrace keeps its original meridian, rose and bronze trim.
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D polish : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform sampler2D seams : repeat_enable, filter_linear_mipmap;
uniform int district;
uniform int grade;
varying vec2 xz;

void vertex() {
	xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

float lot(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1371,.1639,.1733));
	v+=dot(v,v.zxy+27.1);
	return fract((v.x+v.z)*v.y);
}

void fragment() {
	vec2 p=xz;
	vec2 slant = vec2(.8*p.x-.6*p.y,.6*p.x+.8*p.y);
	vec2 pixel = fwidth(p);
	float span = max(pixel.x,pixel.y);
	float close = 1.-smoothstep(.026,.119,span);
	vec3 rgb;
	float rough;
	float metal = 0.;
	float height;
	if (district!=11) {
		bool loam = district==1;
		vec2 uv = p*(loam?.367:.492);
		vec3 body = texture(aggregate,uv).rgb;
		float pores = texture(polish,uv).r;
		float cloud = texture(stone,slant*.117).r-.879;
		if (grade>0) {
			vec3 tint = texture(aggregate,slant*.177+.41).rgb;
			body = mix(body,tint,clamp(.19+cloud*1.82,.044,.366));
		}
		rgb = body * (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2)));
		float path = loam ? abs(p.x+sin(p.y*.38)*.84) : abs(p.x);
		float tread = 1.-smoothstep(.47,1.62,path+2.9*cloud);
		rgb *= 1.01+cloud*1.41+tread*.036;
		rough = clamp((loam?.36:.247)+pores*.65-tread*.087,.47,.95);
		height = dot(body,vec3(.24,.57,.19))*(loam?.022:.032);
	} else {
		// Unequal coursing and separately cut pieces of blue-veined basalt.
		// There are no wrapped UV derivatives at the joints between courses.
		float aa = clamp(span*.54,.001,.076);
		float row = floor(p.y/.951);
		float width = mix(1.13,1.86,lot(vec2(row,7.)));
		vec2 pitch = vec2(width,.951);
		vec2 cell = p/pitch;
		cell.x += lot(vec2(row,9.));
		vec2 f = fract(cell)-.5;
		vec2 margin = (.5-abs(f))*pitch;
		float tile = lot(floor(cell));
		float edge = min(min(margin.x,margin.y),.707*(margin.x+margin.y-.046));
		float face = smoothstep(.006-aa,.022+aa,edge);
		float bevel = (1.-smoothstep(.002,.021+aa,abs(edge-.032)))*close;
		float vein_cloud = texture(stone,slant*vec2(.119,.263)).r-.879;
		float pore = grade>0 ? texture(stone,p*.96).r-.879 : 0.;
		float quartz = 1.-smoothstep(.884,.939,texture(seams,slant*vec2(.19,.331)+vec2(.031,.28)*vein_cloud).r);
		quartz *= smoothstep(-.061,.045,vein_cloud+.016*tile)*close;
		float axis = 1.-smoothstep(2.87,2.95,abs(p.x));
		float band = (1.-smoothstep(.009,.027+aa,abs(abs(p.x)-2.94)))*close;
		float side = dot(sign(f)*step(margin,margin.yx),vec2(.75,-.53));
		vec3 slate = mix(vec3(.097,.109,.155),vec3(.157,.165,.222),tile);
		slate *= 1.+.129*axis+1.63*vein_cloud+1.32*pore;
		slate += vec3(.07,.103,.155)*quartz;
		slate += vec3(.045,.054,.072)*bevel*(1.+side);
		rgb = mix(vec3(.023,.026,.046),slate,face);
		rgb = mix(rgb,vec3(.391,.257,.142),band*.74);
		rgb = OUTPUT_IS_SRGB ? rgb : pow(max(rgb,vec3(.001)), vec3(2.2));
		rough = .505+.129*tile+.14*(1.-face)-.11*bevel-.18*quartz;
		metal = .156+.34*band;
		height = .011*face+.004*bevel+.009*pore+.003*quartz;
	}
	if (grade>1) {
		vec3 i = dFdx(VERTEX), j = dFdy(VERTEX);
		vec3 a = cross(j,NORMAL), b = cross(NORMAL,i);
		float det = dot(i,a);
		vec3 d = a*dFdx(height) + b*dFdy(height);
		NORMAL = normalize(NORMAL-d*(sign(det)*close/max(abs(det)+3.3*length(d),.0000001)));
	}
	ALBEDO = max(rgb,vec3(.001));
	METALLIC = metal;
	ROUGHNESS = clamp(rough,.29,.95);
	SPECULAR = district==11 ? .43 : .265;
}
