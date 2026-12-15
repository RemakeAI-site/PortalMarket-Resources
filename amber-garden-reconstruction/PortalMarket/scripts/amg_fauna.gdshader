shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
// Élise's Field Cabinet • one opaque material for every visitor.
// A fold is painted on the wing and calculated on the GPU, not a second rig.
// UV.x = signed hinge index; hindwing has an extra quarter. UV.y = tissue.
// UV2 = sewn radial coordinates; COLOR.a = pivot height in local metres.
uniform float garden_clock = 0.;
uniform float light = .85;
uniform float wind = .24;
uniform float detail = 1.;
varying vec3 lamps;
varying float dew;
varying float jewel;
varying vec3 inks;

mat2 turn(float a) {float c=cos(a), s=sin(a); return mat2(vec2(c,s),vec2(-s,c));}
void vertex() {
	float t=garden_clock;
	float seed=INSTANCE_CUSTOM.r;
	float air=INSTANCE_CUSTOM.g;
	float pollen=INSTANCE_CUSTOM.b;
	float mood=INSTANCE_CUSTOM.a;
	float phase=seed*6.2831853;
	float family=floor(abs(UV.x)+.05);
	float code=floor(UV.y+.03);
	bool aft=abs(UV.x)-floor(abs(UV.x)+.05)>.14;
	float bias=air*(.96+.054*sin(t*4.62+phase));
	float pulse=sin(phase+t*(3.92+.40*seed));
	lamps=vec3(0.);
	dew=0.;
	jewel=0.;
	inks=COLOR.rgb;
	if(family>.5){
		float span=UV2.x, chord=UV2.y;
		float rate=21.4, lift=.41, sweep=.685, folded=1.09;
		float joint=.044;
		if (family==2.) {rate=54.;lift=.28;sweep=.39;folded=.07;joint=.083;}
		else if(family==3.) {rate=49.;lift=.115;sweep=.294;folded=-.036;}
		else if(family==4.) {rate=36.;lift=.32;sweep=.43;folded=.75;}
		else if(family==5.) {
			rate=aft?4.6:32.6;lift=aft?.36:.08;sweep=aft?.077:.41;
			folded=aft?.09:1.04;joint=aft?.028:.052;
		} else if(family==6.) {rate=27.;lift=.17;sweep=.66;folded=.71;joint=.08;}
		else if(family==7.) {rate=12.1;lift=.105;sweep=.21;folded=-.29;joint=.11;}
		float beat=t*rate*(.94+.10*seed)+phase-.44*span-.24*chord*(4.*span*(1.-span))-(aft?.53:0.);
		float angle=mix(folded+.058*pulse,lift+sweep*sin(beat),bias);
		angle+=.037*wind*sin(phase+2.2*t)*span;
		float sign_x=sign(UV.x);
		vec2 shoulder=vec2(sign_x*joint,COLOR.a);
		mat2 flap=turn(sign_x*angle);
		VERTEX.xy=shoulder+flap*(VERTEX.xy-shoulder);
		NORMAL.xy=flap*NORMAL.xy;
		dew=.18; jewel=.11;
	} else if(code==1.) {dew=.84;jewel=.13;}
	else if(code==3.) {lamps=inks*.42; dew=.54;}
	else if(code==4. || code==8.) {
		vec3 anchor=vec3(UV2.x,COLOR.a,UV2.y);
		float show=smoothstep(.03,.97,pollen);
		VERTEX=mix(anchor,VERTEX,show);
		if(code==8.) {
			VERTEX.xz+=show*.024*vec2(sin(t*4.+phase),cos(t*3.+phase));
			VERTEX.y+=show*.054*pulse;
		}
		lamps=inks*(.31+.25*show+.16*mood);
	} else if(code==5.) {
		VERTEX.x+=.048*sin(5.5*t+phase+VERTEX.z*5.)*smoothstep(.2,.72,VERTEX.z);
	} else if(code==6.) {
		lamps=inks*(.24+(.17+.71*(1.-light))*(.5+.5*pulse)*(.5+.5*pulse)+.29*mood);
		dew=.41;
	} else if(code==7.) {dew=.425;jewel=.41;}
	// Slightly different undertones in each clutch.
	inks*=vec3(.939+.084*seed,.99,.86+.18*seed);
}

float mark(vec2 u,vec2 origin,vec2 radii) {
	return length((u-origin)/radii);
}
float shade(float x,float edge) {
	return 1.-smoothstep(edge-.025,edge+.025,x);
}
void fragment() {
	float incidence=abs(dot(NORMAL,VIEW));
	float rim=(1.-incidence)*(1.-incidence);
	vec3 dye=inks;
	vec3 fire=lamps;
	float style=floor(abs(UV.x)+.05);
	if(style>.5) {
		bool aft=abs(UV.x)-floor(abs(UV.x)+.05)>.14;
		vec2 p=UV2;
		vec3 line=vec3(.102,.121,.154);
		float angle=sin(p.x*3.22)*.051;
		// Primary and secondary venation is swept with the moving airfoil.
		float rail=p.y+angle*sin(p.y*6.4+p.x*2.7)+.042*sin(4.5*p.x);
		float branch=abs(fract(rail*(aft?4.:6.)+.41)-.5);
		float rib=shade(branch,.025);
		float pin=shade(abs(p.y-.151-.068*sin(p.x*4.25)),.019);
		float trim=min(min(p.y,1.-p.y),1.-p.x);
		float edge=shade(trim,.066);
		if(style==2. || style==3. || style==4.) {
			line=vec3(.10,.29,.315);
			float split=shade(abs(fract(p.x*6.+.9*rail)-.5),.012);
			dye=mix(dye,line,.33*max(split*detail,max(rib,pin)));
			dye=mix(dye,vec3(.96,.82,.39),shade(trim,.099)*.48);
			dye=mix(dye,line,shade(trim,.042)*.94);
			// Blue-glass highlights without alpha sorting or a screen texture.
			dye=mix(dye,vec3(.51,.91,.94),.41*rim);
			if(style==3.)dye=mix(dye,vec3(.98,.47,.16),shade(mark(p,vec2(.781,.123),vec2(.061,.083)),1.));
			fire+=dye*(.13+.42*rim);
		} else if(style==5.) {
			dye=mix(dye,vec3(.05,.24,.209),.24*rib);
			if(aft) {
				dye=mix(dye,vec3(.98,.733,.261),.84*shade(trim,.092));
				float medallion=mark(p,vec2(.527,.537),vec2(.26,.281));
				dye=mix(dye,vec3(.965,.767,.28),shade(abs(medallion-1.),.064));
				dye=mix(dye,vec3(.08,.38,.32),shade(medallion,.67));
				dye=mix(dye,vec3(.44,.9,.622),shade(medallion,.39));
			}
			dye=mix(dye,line,shade(trim,.033));
		} else {
			dye=mix(dye,vec3(.99,.702,.43),.53*shade(abs(trim-.16),.057));
			dye=mix(dye,vec3(.17,.067,.153),.42*rib*detail);
			dye=mix(dye,line,edge);
			if(style==1.){
				vec2 center=aft?vec2(.489,.467):vec2(.629,.476);
				float eye=mark(p,center,aft?vec2(.18,.26):vec2(.157,.29));
				dye=mix(dye,vec3(.998,.791,.36),shade(eye,1.));
				dye=mix(dye,vec3(.105,.103,.179),shade(eye,.811));
				dye=mix(dye,vec3(.095,.68,.641),shade(eye,.55));
				dye=mix(dye,vec3(.104,.156,.23),shade(eye,.31));
				dye=mix(dye,vec3(.981,.969,.769),shade(mark(p,center-vec2(.039,.065),vec2(.03,.061)),1.));
				float spark=length(vec2((fract(p.x*6.)-.5)*2.,(p.y-.847)*11.3));
				dye=mix(dye,vec3(.999,.898,.636),shade(spark,.52));
			}
			fire+=dye*(.14+.26*rim);
		}
	} else if(jewel>.29) {
		dye*=.93+.2*cos(vec3(.4,1.8,4.2)+6.*incidence);
		fire+=dye*rim*.31;
	}
	ALBEDO=OUTPUT_IS_SRGB?dye:pow(max(dye,vec3(0.)),vec3(2.2));
	EMISSION=OUTPUT_IS_SRGB?fire:pow(max(fire,vec3(0.)),vec3(2.2));
	ROUGHNESS=.654-.54*dew;
	METALLIC=jewel;
	SPECULAR=.265+.34*dew;
}
