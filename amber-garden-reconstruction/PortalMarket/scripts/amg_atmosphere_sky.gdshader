shader_type sky;
// Herbarium of the air. Two rings of vegetation in perspective, hand-shaped
// seed clouds on angular coordinates, moving strokes above the rings. Data,
// not a sRGB-painted skydome. No screen read, frame copy or ray marching.
uniform sampler2D wilds : repeat_enable, filter_linear_mipmap;
uniform sampler2D veil : repeat_enable, filter_linear_mipmap;
uniform sampler2D banks : repeat_enable, filter_linear_mipmap;
uniform sampler2D table : repeat_disable, filter_nearest;
uniform int tier = 2;

float bell(float f) {return 1.0/(1.0+f*f);}
float rnd(vec2 p) {
    vec3 n=fract(vec3(p.x,p.y,p.x)*vec3(.1437,.3821,.2976));
    n+=dot(n,n.yzx+16.55); return fract((n.x+n.y)*n.z);
}

vec3 honey(vec3 d) {
    vec4 solar=texelFetch(table,ivec2(0,0),0);
    vec4 line=texelFetch(table,ivec2(1,0),0);
    vec4 deep=texelFetch(table,ivec2(2,0),0);
    vec4 events=texelFetch(table,ivec2(3,0),0);
    vec4 eye=texelFetch(table,ivec2(4,0),0);
    vec4 passage=texelFetch(table,ivec2(5,0),0);
    float h=d.y, day=solar.w, rain=deep.a, haze=line.a;
    float dusk=events.x, gold=events.y, spores=events.z;
    vec3 sun=solar.xyz, horizon=line.rgb, zenith=deep.rgb;
    vec2 shift=passage.xy;
    float solar_arc=length(d-sun);
    float flare=bell(solar_arc*2.85);
    float edge=bell(solar_arc*8.6);
    float hot=(1.-rain*.79)*(1.-dusk);
    vec3 peach=mix(vec3(1.,.945,.755),vec3(1.,.539,.21),gold);
    // Warm rising light and a peacock gradient above. Wrap below the ridges
    // in teal air if the player sees a narrow gap in the foliage.
    vec3 blue=mix(vec3(.444,.808,.91),vec3(.194,.264,.478),dusk);
    blue=mix(blue,vec3(.80,.581,.63),gold*.62);
    blue=mix(blue,vec3(.47,.619,.72),rain*.85);
    vec3 c=mix(horizon,blue,smoothstep(.031,.436,h));
    c=mix(c,zenith,smoothstep(.324,.988,h));
    c+=vec3(.372,.201,.054)*flare*hot + vec3(.136,.071,.016)*edge*hot;
    if(h<.0) {
        vec3 under=mix(vec3(.127,.264,.264),vec3(.06,.099,.156),dusk);
        return mix(horizon,under,smoothstep(.0,.365,-h));
    }
    vec2 upper=d.xz/(h+.195);
    vec3 wisp=texture(veil,upper*vec2(.165,.214)-shift*.52).rgb;
    float cell=.64*wisp.x+.36*wisp.y;
    float silk=smoothstep(.412,.81,cell+.044*h);
    vec3 feather=mix(vec3(.978,.932,.889),vec3(.461,.355,.572),dusk);
    c=mix(c,feather,(.188+.16*gold)*silk*smoothstep(.049,.63,h));
    float aureole=.327*bell(solar_arc*19.)+.113*bell((solar_arc-.108)*56.);
    c+=hot*peach*aureole;
    c=mix(c,vec3(1.,.983,.844),hot*(1.-smoothstep(.049,.052,solar_arc)));
    if(dusk>.016) {
        // Small almond moon with an ashen limb and a sparse, static canopy
        // of lights. The phase follows local blooming, not the shop clock.
        vec3 moon=normalize(vec3(.385,.576,-.752));
        float r=length(d-moon);
        float sickle=smoothstep(.047,.050,length(d-normalize(moon+vec3(.038,.013,.017))));
        c+=dusk*vec3(.121,.173,.263)*bell(10.7*r);
        c=mix(c,vec3(.85,.941,.982),dusk*(.148+.852*sickle)*(1.-smoothstep(.044,.047,r)));
        vec2 st=d.xz*127./(.57+h);
        vec2 ix=floor(st);
        float key=rnd(ix);
        float point=length(fract(st)-vec2(rnd(ix+57.),rnd(ix+16.))*.61-.185);
        float glint=smoothstep(.943,.996,key)*(1.-smoothstep(.043,.185,point));
        c+=vec3(.717,.86,.952)*glint*dusk*smoothstep(.17,.55,h);
    }
    vec2 transverse=upper*vec2(.637,.312)-shift*1.63+.061*wisp.yz;
    vec3 rip=texture(veil,transverse).rgb;
    float curl=.56*rip.y+.44*rip.r;
    if(tier>0)curl+=.14*(texture(veil,transverse*3.23+shift*.5).b-.5);
    float high=smoothstep(.48-.249*rain,.803-.28*rain,curl)*smoothstep(.256,.84,h);
    vec3 silver=mix(vec3(.923,.92,.89),vec3(.272,.325,.497),dusk);
    silver=mix(silver,vec3(.41,.553,.67),rain);
    c=mix(c,silver,high*(.322+.409*rain));
    if(h<.934) {
        float lon=atan(d.x,-d.z)*.15915494309+.5;
        // A shear affects the large bank and foreground shreds differently.
        vec2 uv=vec2(lon+shift.x*.365,(h+.03)*1.034);
        uv+=vec2(.0046,.020)*(wisp.rg-.5)+vec2(.0016,.012)*(rip.yz-.5);
        vec3 puff=textureLod(banks,uv,tier==0?.86:.22).rgb;
        float coverage=puff.x*smoothstep(.044,.173,h)*(1.-smoothstep(.832,.925,h));
        float relief=puff.y/max(.035,puff.x);
        float ridge=puff.z/max(.035,puff.x);
        float art=clamp(relief*(.65*relief+.18)+ridge*.151,0.,1.);
        vec3 shaded=mix(vec3(.62,.765,.832),vec3(.676,.421,.522),gold);
        vec3 lit=mix(vec3(1.,.982,.891),vec3(.994,.742,.435),gold);
        shaded=mix(shaded,vec3(.346,.445,.562),rain);
        lit=mix(lit,vec3(.785,.847,.881),rain);
        shaded=mix(shaded,vec3(.166,.227,.379),dusk);
        lit=mix(lit,vec3(.526,.501,.659),dusk);
        vec3 base=mix(shaded,lit,art);
        base+=peach*hot*(.108*ridge+.29*edge+.061*flare)*(.32+.68*art);
        base=mix(base,horizon,.47*(1.-smoothstep(.04,.319,h)));
        c=mix(c,base,coverage);
        float mist=smoothstep(.411-.314*rain,.798-.26*rain,curl);
        vec3 spray=mix(shaded,lit,.26+.47*rip.g);
        c=mix(c,spray,(.116+.47*rain)*mist*smoothstep(.052,.37,h));
        if(tier>0) {
            vec3 off=d-sun;
            float theta=atan(off.x+.0002,.017+abs(off.y));
            float ray=textureLod(veil,vec2(theta*.326+shift.x*.404,.35+shift.y*.51),.841).g;
            float fan=hot*flare*smoothstep(.487,.817,ray)*(1.-smoothstep(.218,.784,h));
            c+=peach*.129*fan;
        }
        // Two separate cylindrical silhouettes seen past the physical
        // forests at 25–43 metres. Viewpoint moves; a sky billboard doesn't.
        if(h<.701) {
            vec2 lateral=vec2(-d.z,d.x);
            float slope=dot(eye.xz,lateral);
            float along=dot(eye.xz,d.xz);
            vec2 a=vec2(lon+slope*.000598,(h*(1.-along*.00384)+eye.y*.00384+.018)/.683);
            vec2 b=vec2(lon+slope*.00119,(h*(1.-along*.00741)+eye.y*.00741+.018)/.683);
            float distant=textureLod(wilds,vec2(a.x,clamp(a.y,.013,.981)),.70).r;
            vec3 copse=textureLod(wilds,vec2(b.x,clamp(b.y,.013,.981)),tier==0?1.09:.30).rgb;
            float back=distant*(1.-smoothstep(.619,.697,h));
            float fore=copse.g*(1.-smoothstep(.617,.69,h));
            vec3 cliff=mix(vec3(.339,.628,.603),vec3(.119,.215,.282),dusk);
            cliff=mix(cliff,horizon,.284+.195*haze+.097*rain);
            vec3 wood=mix(vec3(.25,.476,.442),vec3(.071,.164,.217),dusk);
            wood=mix(wood,horizon,.24+.16*haze+.138*rain);
            wood+=copse.b*(.073+.25*hot*flare+.054*spores)*peach;
            c=mix(c,cliff,back);
            c=mix(c,wood,fore);
        }
    }
    return mix(horizon,c,smoothstep(.0,.121,h));
}
void sky(){
    if(AT_CUBEMAP_PASS) {
        // One quiet probe, no realtime reflection captures on WebGL.
        COLOR=mix(vec3(.224,.286,.247),vec3(.841,.904,.879),smoothstep(-.25,.84,EYEDIR.y));
    } else {
        COLOR=clamp(honey(EYEDIR),vec3(.001),vec3(1.05));
    }
}
