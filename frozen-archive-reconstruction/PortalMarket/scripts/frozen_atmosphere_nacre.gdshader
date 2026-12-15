shader_type sky;

// Janus magnetic oval. EYEDIR is a fixed celestial direction, independent
// of the player and camera. The convolution pass only sees broad irradiance.
uniform sampler2D pressure : repeat_enable, filter_linear_mipmap;
uniform sampler2D oval : repeat_enable, filter_linear;
uniform sampler2D forecast : repeat_disable, filter_nearest;
uniform int tier = 2;

float air(vec2 p) { return texture(pressure,p).r; }
float lobe(float x) { return 1./(1.+x*x); }
float chord(vec3 a,vec3 b){ vec3 d=a-b; return dot(d,d); }

// Cell-fixed stars, a few brighter circumpolar beacons and a very weak
// diffraction corona. Stereographic projection has no azimuth seam.
vec3 stars(vec2 p,float sparsity,float power,float clock_s) {
	vec2 cell=floor(p);
	vec3 b=fract((cell.xyx+19.123)*vec3(.1031,.11369,.13787));
	b+=dot(b,b.yzx+19.19);
	vec3 rng=fract((b.xxy+b.yzz)*b.zyx);
	vec2 local=fract(p)-(.16+.68*rng.xy);
	float rad=dot(local,local);
	float pin=1.-smoothstep(.0,.017,rad);
	float bright=smoothstep(.991,1.,rng.z);
	float wink=.92+.08*sin(rng.x*176.+clock_s*1.54);
	float v=(pin+bright*.15/(1.+112.*rad))*smoothstep(sparsity,1.,rng.z);
	return mix(vec3(.58,.8,1.),vec3(1.,.839,.734),rng.y)*v*wink*power;
}

// Height above each hem determines the emission: fine green oxygen fringe,
// a diffuse cyan body broken by separate rising shafts, violet high tips.
// Each family has a different azimuthal fold, drift and spectral distribution.
vec3 curtain(float a,float h,float base,float row,float rate,float family,float clock_s) {
	float t=clock_s*rate;
	float rotation=a+.093*sin(2.*a+t)+.052*sin(5.*a-.61*t+family);
	float u=rotation*.15915494;
	float wav=sin(rotation*3.+t*.37+family);
	float ripple=sin(rotation*6.-t*.71+family*.6);
	float bend=.073*wav+.039*ripple+.014*sin(rotation*15.+t*.84);
	vec4 mass=texture(oval,vec2(u+.011*sin(t),row));
	float lip=base+bend+.126*(mass.r-.5);
	float y=h-lip;
	// Project the rays toward the magnetic zenith rather than vertically
	// stretching a texture in screen space.
	float width=.115+.146*mass.g;
	float s=y/width;
	vec4 hair=texture(oval,vec2(u+.027*sin(.52*t+row)+.012*y*wav,row));
	float tail=1.-smoothstep(.15,.55+1.01*hair.a,s);
	float opening=smoothstep(-.132,.108,s);
	float spark=.42+.47*hair.b+.61*hair.b*hair.b;
	float flame=opening*tail*exp(-max(0.,s)*1.41)*spark;
	float core=lobe((s-.023)*13.4);
	float haze=lobe((s-.133)*2.21);
	float strength=clamp(.17+mass.g*1.14+.161*ripple,.0,1.08);
	vec3 mint=vec3(.055,.514,.273);
	vec3 blue=vec3(.041,.312,.418);
	vec3 violet=vec3(.341,.109,.398);
	vec3 green=mix(mint,blue,smoothstep(.21,.98,mass.g+.31*wav));
	vec3 hue=mix(green,violet,smoothstep(.17,.91,s));
	vec3 glint=mix(vec3(.134,.423,.204),vec3(.07,.28,.361),mass.r);
	return strength*(hue*flame+glint*core*.59+green*.21*haze+violet*.125*lobe((s-.66)*3.));
}

vec3 magnetic_oval(vec3 v,float clock_s) {
	// The tilted polar axis meets the horizon at a different angle above
	// the icefall and the weather mast. Profiles repeat exactly at ±pi.
	float h=v.y;
	float a=atan(v.x+.18*h,-v.z+.09*h+.00001);
	vec3 glow=curtain(a,h,.413,.125,.129,.19,clock_s);
	glow+=.66*curtain(a+.032,h,.525,.375,-.088,1.88,clock_s);
	if(tier>0){
		vec3 far=curtain(a-.097,h,.319,.625,.067,-2.61,clock_s);
		glow+=.47*far.gbr;
	}
	if(tier>1){
		vec3 crown=curtain(a+.17,h,.685,.875,-.056,4.59,clock_s);
		glow+=.42*crown.brg;
	}
	return glow*smoothstep(.105,.32,h)*(1.-smoothstep(.791,.929,h));
}

// One brief point of light and a tapering trail. No flashing or full-frame
// change in luminance. It crosses the saddle on clear nights only.
vec3 meteor(vec3 v,float clock_s) {
	float tick=mod(clock_s+53.,77.);
	float t=clamp(tick/1.82,.0,1.);
	vec2 p=vec2(v.x,v.y-.16*v.z);
	float x=p.x+.473-.658*t;
	float y=p.y-.82+.29*t+.442*x;
	float tail=smoothstep(-.166,.0,x)*(1.-smoothstep(.0,.003,x));
	float flare=1./(1.+96500.*(x*x+y*y));
	return vec3(1.,.882,.684)*smoothstep(.0,.31,t)*(1.-smoothstep(.62,1.,t))*
		(.76*tail*lobe(y*899.)+.57*flare);
}

vec3 disc(vec3 sky_color,vec3 dir,float cos_dist,float moon,float day,vec3 sunward) {
	float radius=mix(.036,.054,moon);
	float d=sqrt(max(cos_dist,0.));
	float edge=1.-smoothstep(radius-.0013,radius+.0013,d);
	vec3 color=mix(vec3(1.43,1.267,.924),vec3(.927,.96,1.07),moon);
	if(moon>.01 && d<radius+.002) {
		vec3 right=normalize(cross(sunward,vec3(0.,1.,0.)));
		vec3 up=cross(right,sunward);
		vec2 local=vec2(dot(dir,right),dot(dir,up))/radius;
		float sphere=sqrt(max(.0,1.-dot(local,local)));
		float phase=dot(vec3(local,sphere),vec3(-.78,.28,.53));
		vec2 craters=texture(pressure,(local+.19*sphere)*.516+vec2(.34,.48)).rg;
		float maria=.686+.166*craters.x+.233*craters.y+.115*sphere;
		float terminator=smoothstep(-.24,.061,phase);
		vec3 ash=vec3(.242,.341,.534)+phase*.095;
		color=mix(color,mix(ash,color*maria,terminator),moon);
	}
	vec3 glow=mix(vec3(.79,.431,.237),vec3(.255,.419,.611),moon);
	float halo=.225*lobe(d*8.)+.559*lobe(d*20.);
	float ring=lobe((d-.352)*114.)*.052;
	return mix(sky_color+glow*(halo+ring),color,edge*max(moon,day));
}

vec3 skyview(vec3 v) {
	// Static sky bindings, animated data. The two texels never participate
	// in filtered radiance, keeping reflections stable through every gust.
	vec4 tide=texelFetch(forecast,ivec2(0,0),0);
	vec3 state=texelFetch(forecast,ivec2(1,0),0).rgb;
	float clock_s=state.x;
	float overcast=state.y;
	vec3 sunward=normalize(vec3(.485,state.z,-1.));
	float h=v.y;
	float day=tide.x, dawn=tide.y, night=tide.z, squall=tide.w;
	float dist=chord(v,sunward);
	float rim=1./(1.+dist*3.4);
	float moon=night;
	float sun=max(day,dawn);
	vec3 zenith=mix(vec3(.026,.052,.156),vec3(.104,.322,.589),day);
	vec3 mid=mix(vec3(.136,.225,.401),vec3(.428,.681,.851),day);
	vec3 low=mix(vec3(.533,.589,.741),vec3(.95,.894,.791),day);
	mid=mix(mid,vec3(.49,.388,.604),dawn*.86);
	low=mix(low,vec3(.947,.612,.441),dawn);
	vec3 c=mix(low,mid,smoothstep(-.029,.37,h));
	c=mix(c,zenith,smoothstep(.228,.863,h));
	c+=vec3(.191,.062,.079)*night*lobe((h-.215)*10.);
	c+=vec3(.215,.087,.013)*rim*dawn;
	if(h<.0) c=mix(c,vec3(.112,.175,.273),smoothstep(.0,.35,-h));
	if(h>.13 && night>.01){
		vec2 starplane=v.xz/(1.+h);
		vec3 glints=stars(starplane*82.1,.813,.814,clock_s);
		if(tier>0) glints+=stars(starplane*148.9,.735,.398,clock_s);
		float milk=air(starplane*.648+vec2(.147,.26));
		float dust=lobe((starplane.x-.48*starplane.y+.13+(milk-.5)*.167)*8.);
		c+=night*smoothstep(.19,.62,h)*(glints+vec3(.163,.138,.273)*dust*milk);
		if(h<.932) c+=magnetic_oval(v,clock_s)*night*(1.-.83*lobe(sqrt(dist)*5.));
		if(tier>0 && v.z<-.42 && mod(clock_s+53.,77.)<1.82) c+=meteor(v,clock_s)*night;
	}
	// The arctic light pillar appears on the sunward side at first light.
	if(dist<.9 && h>.01){
		c=disc(c,v,dist,moon,sun,sunward);
		if(dawn>.01){
			float meridian=dot(v.xz,normalize(vec2(-sunward.z,sunward.x)));
			c+=dawn*vec3(.328,.170,.069)*lobe(meridian*135.)*lobe((h-sunward.y)*6.7);
		}
	}
	// Two cloud decks shear relative to one another. Warm light touches
	// only the rim facing the source; dense weather occludes celestial light.
	if(h>.0) {
		vec2 plane=v.xz/(.273+h);
		vec2 st=plane*vec2(.165,.354)+vec2(.271,.583)-clock_s*vec2(.0022,.00078);
		vec2 broad=texture(pressure,st*.477+.184).rg;
		st+=(broad-.5)*vec2(.142,.075);
		vec2 eddy=texture(pressure,st).rg;
		float mass=.74*eddy.r+.26*eddy.g;
		float flank=.48;
		if(tier>0){
			flank=air(st+.013*sunward.xz);
			mass=mix(mass,air(st*2.08-.376+vec2(.0,.0024*clock_s)),.214);
		}
		if(tier>1) mass=mix(mass,air(st*5.61-.328),.103);
		float roof=mix(.64,.36,overcast)-.173*squall-.076*day;
		float fog=smoothstep(roof-.08,roof+.225,mass);
		float torn=4.*fog*(1.-fog);
		float light=clamp(.098+1.41*(eddy.x-flank)+torn*.451+rim*.245,0.,1.);
		float deck=smoothstep(.037,.21,h)*(1.-smoothstep(.369+.281*overcast,.88+.19*squall,h));
		vec3 shadow=mix(vec3(.124,.165,.317),vec3(.454,.569,.731),day);
		vec3 side=mix(vec3(.417,.539,.736),vec3(.956,.957,.919),day);
		side=mix(side,vec3(1.,.726,.481),dawn);
		vec3 vapor=mix(shadow,side,light);
		float veil=.497*overcast+.307*day+.243;
		c=mix(c,vapor,clamp(fog*deck*veil,0.,.946));
		vec3 front=mix(vec3(.298,.392,.536),vec3(.685,.778,.843),broad.r*.5+mass*.5);
		c=mix(c,front,squall*(.723+.267*fog));
	}
	return max(c,vec3(.004));
}

void sky() {
	if(AT_CUBEMAP_PASS) {
		// 32² diffuse environment instead of evaluating a complete sky at
		// every radiance sample. No screen texture or opaque geometry reads.
		vec3 c=vec3(.22,.279,.398);
		COLOR=c+vec3(.165,.163,.178)*(1.-abs(EYEDIR.y));
	} else {
		COLOR=skyview(EYEDIR);
	}
}
