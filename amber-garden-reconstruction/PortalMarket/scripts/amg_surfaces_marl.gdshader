// Amber Garden · fixed variant / regenerate via author/bind.py.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D field_map : repeat_enable,filter_linear_mipmap;
uniform bool fine_grain = true;
uniform float damp = 0.0;
varying vec3 site;
varying vec3 outward;
varying flat int district;


// Microrelief, pigment and a fourth finish-specific mask, always data (not sRGB).
uniform sampler2D garden_grain : repeat_enable, filter_linear_mipmap;
uniform int garden_q = 2;

// Tangent-free, mip-filtered normal detail on existing artist UVs. The
// scalar gate fades relief on highly foreshortened or remote fragments.
vec3 garden_raise(vec3 n,vec3 p,vec2 coord,vec2 rg,float amp){
    vec3 px=dFdx(p), py=dFdy(p);
    vec2 ux=dFdx(coord), uy=dFdy(coord);
    vec3 a=cross(py,n), b=cross(n,px);
    vec3 h=a*ux.x+b*uy.x, v=a*ux.y+b*uy.y;
    float inv=inversesqrt(max(1.e-14,max(dot(h,h),dot(v,v))));
    vec2 slope=rg*2.-vec2(1.);
    return normalize(n+(slope.x*h+slope.y*v)*inv*amp*(1.-smoothstep(.018,.056,max(length(ux),length(uy)))));
}
void vertex() {
	site=VERTEX;
	outward=NORMAL;
	district=int(COLOR.a*10.+.5);
}

void fragment() {
	vec3 n=normalize(outward);
	vec2 plane=site.xz;
	if (abs(n.y)<.69) {
        // A single oblique plane collapses to stripes on parts of the
        // canyon. Use a named dominant facet on these nearly vertical walls.
        plane=abs(n.x)>abs(n.z)?site.zy:site.xy;
    }
	vec4 strata=texture(field_map,plane*.417);
	vec4 fine=fine_grain?texture(field_map,plane*1.65+vec2(.21,-.37)):strata;
	vec3 patina=COLOR.rgb;
	float sheen=.88;
	float glaze=0.;
	float relief=fine.a+strata.a*.68;
	float glint=0.;

    // A continuous mineral scale across wall and bed. The root sweep has
    // length-aware UVs instead, so the grain turns with its cambium.
    vec2 plate_uv=district==2?UV*vec2(1.,.841):plane*.586;
    vec4 plate=texture(garden_grain,plate_uv);
    float chalk=plate.b-.48;
    float pearl=smoothstep(.601,.877,plate.b);
	// Colour is intentionally encoded as artist's sRGB in the vertex stream.
	if (district==0) {
		float scratch=(strata.r-.5)*.56+(fine.r-.5)*.24;
		float cobble=clamp(strata.r*.48+fine.r*.18+.17,0.,1.);
		float way=1.-smoothstep(.22,.56,UV.x+scratch*.78);
		float wet=clamp(UV.y+damp*.40,0.,1.);
		float scar=1.-smoothstep(.64,.92,n.y);
		vec3 bed=mix(vec3(.515,.423,.325),vec3(.802,.670,.495),cobble);
		vec3 shoulder=mix(vec3(.295,.35,.30),vec3(.49,.53,.44),strata.b);

        // The clay track cools to a wet grey-green shoulder. Thin limestone
        // crumbs remain raised and less absorbent than the silt between.
        bed=mix(bed,vec3(.69,.606,.495)+.079*(strata.b-.5),.44);
        bed*=1.+chalk*.34;
        bed=mix(bed,vec3(.811,.774,.629),pearl*.51);
		patina=mix(patina,bed,way*(1.-scar));
		patina=mix(patina,shoulder*(.80+.36*strata.r),scar);
		patina*=1.02+scratch*.28-.13*strata.g-.074*fine.g;
		patina=mix(patina,vec3(.18,.37,.325),wet*.38);
		patina*=1.-wet*.225;
		sheen=.926-wet*.289;

        patina*=1.+(1.-way)*chalk*.59;
        patina+=vec3(.019,.046,.039)*(1.-way)*(1.-wet*.51);
        // Keep wet, recessed banks readable under high overhangs.
        patina+=vec3(.029,.049,.043)*scar;
        glaze+=.128*scar;
        patina=mix(patina,vec3(.21,.335,.268)+vec3(.095,.064,.03)*strata.g,
            (1.-way)*smoothstep(.395,.724,strata.r+.58*chalk)*.35);
        sheen=clamp(sheen+.079*pearl-.064*wet,.41,.956);
		relief+=strata.g*.27;
	} else if (district==1) {
		float split=clamp(.65*strata.g+.45*fine.g,0.,1.);
		patina*=.765+.33*strata.r+.118*fine.a-.195*split;
		patina=mix(patina,vec3(.44,.55,.233),smoothstep(.45,.94,n.y)*smoothstep(.32,.68,strata.r)*.36);

        float lichen=smoothstep(.58,.81,strata.r*.7+fine.a*.23+plate.b*.23)*smoothstep(-.25,.84,n.y);
        vec3 fresh=vec3(.25,.438,.307)*(.83+.3*fine.r);
        patina*=vec3(.99,1.,1.099)*(1.+chalk*.67);
        patina=mix(patina,fresh,.77*lichen);
        patina+=vec3(.051,.084,.085)+vec3(.137,.151,.117)*pearl;
        glaze=.173+.096*lichen;
		relief+=split*.4;
		sheen=.91-damp*.23;
	} else if (district==2) {
		vec4 bark=texture(field_map,UV*vec2(.78,.66));
		patina*=.722+bark.b*.518+fine.a*.084;
		// Damp cambium wraps the bridge shoulders and the two soil joints.
		if (site.z< -15.25 && site.z> -23.64 && abs(site.x-1.6)<1.50) {
			float side=smoothstep(.71,1.22,abs(site.x-1.6)+.32*(strata.r-.5));
			float seam=smoothstep(3.21,3.83,abs(site.z+19.4)+.44*(fine.r-.5));
			float moss=clamp(side*.84+seam*.63,0.,1.)*smoothstep(.19,.62,n.y);
			patina=mix(patina,vec3(.39,.49,.21)*(.76+.4*fine.r),moss);
		}

        float stem=plate.a-.523;
        float grass=smoothstep(.423,.814,.456*strata.b+.29*strata.r+.245*plate.a+.139*n.y);
        float collar=1.-smoothstep(.24,1.66,site.y);
        float wrap=smoothstep(.221,.811,grass+.126*strata.g+.042*damp+.153*collar);
        float towpath=smoothstep(-23.76,-22.94,site.z)*(1.-smoothstep(-16.64,-15.31,site.z))*
            (1.-smoothstep(.58,1.27,abs(site.x-1.6)));
        vec3 frond=mix(vec3(.227,.434,.33),vec3(.413,.569,.239),smoothstep(.13,.96,n.y));
        patina*=vec3(.913,1.035,1.143)*(1.+.594*stem);
        patina+=vec3(.018,.041,.028);
        patina=mix(patina,frond*(1.+chalk*.58+stem*.23),wrap*(.86-.65*towpath));
        glaze=.157+.092*wrap;
		relief=bark.b+.21*fine.r;
		sheen=.774-damp*.147;
	} else if (district==3 || district==8) {
		patina*=.88+.20*strata.r+.066*UV.y;

        patina*=vec3(.88,.975,.95)*(1.+.24*chalk);
		glaze=.095;
		if (district==8)glaze=.16;
		sheen=.63;
	} else if (district==4) {
		// Honey beads hold a warm centre rather than a glowing outline.
		patina*=.89+.21*strata.r;
		glaze=.41;
		sheen=.277;
	} else if (district==5) {
		vec2 drift=vec2(.041,.15)*TIME;
		vec2 p=site.xz;
		float riffle=texture(field_map,p*.53-drift).b;
		float turn=texture(field_map,p.yx*.38+drift*.59).r;
		float edge=1.-smoothstep(.0,.30,UV.x);
		float ring=sin(23.*distance(p,vec2(9.3,5.6))-TIME*3.47+turn)*.5+.5;
		float rip=clamp(.52*riffle+.36*turn+.12*ring,.02,1.);
		patina=mix(vec3(.134,.394,.387),vec3(.419,.744,.64),rip*.88+edge*.34);
		patina+=vec3(.44,.41,.29)*smoothstep(.637,.73,rip);
		glint=(.13+.14*ring)*edge;
		// Match the station channel at the shared flume, then damp the
		// glints as water spreads into the deep bowl under the lilies.
		float flow=1.-smoothstep(4.4,6.5,p.y);
		float foam=smoothstep(.58,.93,turn+.173*sin(p.y*22.+riffle*14.-TIME*3.3));
		vec3 inlet=mix(vec3(.107,.353,.353),vec3(.345,.689,.629),riffle)+.22*foam;
		patina=mix(patina,sqrt(inlet),flow);
		glaze=mix(.116,.045,flow);
		sheen=.23;
		relief=rip;
	} else if (district==6) {

        float leaf=smoothstep(-.49,.89,n.y+.31*(strata.r-.5));
        vec3 cold=vec3(.179,.347,.303);
        vec3 light=vec3(.627,.727,.295);
        patina=mix(patina,mix(cold,light,leaf),.479);
        patina*=.809+.31*strata.r+.182*chalk;
        glaze=.155+.082*leaf;

	}
	if (fine_grain && district<=2) {
		// Surface-gradient bump in screen space, independent of UV orientation.
		vec3 dpdx=dFdx(VERTEX),dpdy=dFdy(VERTEX);
		vec3 s=cross(dpdy,NORMAL);
		vec3 t=cross(NORMAL,dpdx);
		float det=dot(dpdx,s);
		vec3 delta=sign(det)*(dFdx(relief)*s+dFdy(relief)*t);
		float amp=.009*(1.-smoothstep(8.,18.,length(VERTEX)));
		NORMAL=normalize(NORMAL-delta*amp/max(.000001,abs(det)));
	}

    if(garden_q>1&&district<3){
        NORMAL=garden_raise(NORMAL,VERTEX,plate_uv,plate.rg,district==2?.179:.585);
    }
	ALBEDO=pow(clamp(patina,vec3(.018),vec3(1.)),vec3(1.93));
	EMISSION=ALBEDO*(.046+glaze)+glint*vec3(.29,.48,.42);
	ROUGHNESS=sheen;
	SPECULAR=.34;
}
