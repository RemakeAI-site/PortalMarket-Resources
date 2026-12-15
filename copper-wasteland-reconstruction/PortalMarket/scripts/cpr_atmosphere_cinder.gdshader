shader_type sky;

// Two sampled fields are the same air mass at different scales. High cirrus
// shears across a dense, separately illuminated lower cloud bank. All
// directions are world-space; no horizon geometry, dome, or screen pass.
uniform sampler2D windfield : repeat_enable, filter_linear_mipmap;
uniform sampler2D forecast : repeat_disable, filter_nearest;
uniform int tier = 2;

float bell(float d) { return 1. / (1. + d*d); }
float dist2(vec3 a, vec3 b) { vec3 v = a-b; return dot(v,v); }

// A pale iron moon above the eastern range. Cross-beds wrap along the curved
// face, rather than moving with the clouds. At sunset the rim outlasts the disk.
vec3 ore_moon(vec3 c,vec3 v,vec3 sun,float dusk) {
    vec3 axis=normalize(vec3(.631,.608,-1.));
    float r2=dist2(axis,v);
    if (r2<.065) {
        vec3 a=normalize(cross(axis,vec3(0.,1.,0.)));
        vec3 b=cross(a,axis);
        vec2 p=vec2(dot(v,a),dot(v,b))/.076;
        float q=dot(p,p);
        float z=sqrt(max(.0,1.-q));
        float lambert=dot(vec3(p,z),normalize(vec3(dot(sun,a),dot(sun,b),-.43)));
        vec2 field=vec2(.66*p.x+.16*p.y,.49*p.y-.35*p.x+.054*z);
        vec2 inclusions=textureLod(windfield,field*.49+.52,.0).rg;
        float vein=bell(27.*(field.y+.09*inclusions.y-.17));
        float ore=.72+.21*inclusions.x+.15*inclusions.y-.23*vein;
        float limb=1.-smoothstep(.0,.084,abs(q-.975));
        float mask=1.-smoothstep(.965,1.023,q);
        float sunlit=smoothstep(-.045,.115,lambert);
        vec3 face=mix(c*vec3(.89,.95,.96),vec3(1.,.936,.792)*ore,sunlit);
        c=mix(c,face,(.70+dusk*.20)*mask)+vec3(.062,.081,.105)*limb;
    }
    return c;
}

vec3 basin(vec3 v) {
    vec4 regime=texelFetch(forecast,ivec2(0,0),0);
    vec4 key=texelFetch(forecast,ivec2(1,0),0);
    vec3 sun=normalize(key.xyz);
    float drift=key.w;
    float gold=regime.x, dusk=regime.y, dust=regime.z, storm=regime.w;
    float h=max(.0,v.y);
    float angle=sqrt(dist2(v,sun));
    float bloom=bell(2.52*angle);
    vec3 horizon=mix(vec3(.996,.782,.588),vec3(1.,.641,.32),gold);
    horizon=mix(horizon,vec3(.865,.204,.126),dusk);
    vec3 zenith=mix(vec3(.04,.246,.411),vec3(.131,.249,.416),gold);
    zenith=mix(zenith,vec3(.073,.076,.204),dusk);
    vec3 wash=mix(vec3(.326,.638,.769),vec3(.641,.568,.604),gold);
    wash=mix(wash,vec3(.49,.199,.334),dusk);
    vec3 c=mix(horizon,wash,smoothstep(.035,.41,h));
    c=mix(c,zenith,smoothstep(.23,.918,h));
    c+=vec3(.14,.10,.044)*bloom;
    if (v.y<=.0) return mix(c,vec3(.262,.18,.163),smoothstep(.0,.254,-v.y));

    // Dust scatters warm light in a low band. The sun's angular diameter is
    // fixed. A 22-degree partial halo appears only on dusty, clear days.
    c+=vec3(.271,.126,.046)*gold*bell(6.2*(h-.215));
    c=ore_moon(c,v,sun,dusk);
    float halo=.66*bell(12.2*angle)+.074*bell(123.*(angle-.389))*(.26+dust);
    c+=vec3(1.,.637,.216)*halo;
    float disk=1.-smoothstep(.0425,.0457,angle);
    vec3 orb=mix(vec3(1.27,1.238,.974),vec3(1.24,.819,.419),max(gold*.43,dusk));
    c=mix(c,orb,disk);

    // Cloud projections are continuous across the pole and the ±π seam.
    // ESE is the prevailing lee direction, also used by sand and steam.
    vec2 d=vec2(.976,.216);
    vec2 p=v.xz/(.18+h);
    vec2 sky=vec2(dot(p,d),dot(p,vec2(-d.y,d.x)));
    vec2 st=sky*vec2(.223,.364)-vec2(.00087*drift,.0)+vec2(.318,.062);
    vec2 warp=texture(windfield,st*.47+.366).rg;
    st+=(warp-.5)*vec2(.117,.059);
    vec2 bed=texture(windfield,st).rg;
    float g=.78*bed.x+.22*bed.y;
    float sunface=texture(windfield,st+vec2(dot(sun.xz,d),dot(sun.xz,vec2(-d.y,d.x)))*.017).r;
    if(tier>0){
        vec2 spindrift=texture(windfield,st*2.41+vec2(.271-.00051*drift,.091)).rg;
        g+=dot(spindrift-.5,vec2(.152,.046));
    }
    if(tier>1) g+=.061*(texture(windfield,st*5.72+.19).r-.5);
    float threshold=.543-.113*dust-.11*storm+.16*bell(8.1*angle);
    float cover=smoothstep(threshold-.071,threshold+.142,g);
    float rolled=cover*(1.-cover)*4.;
    float light=clamp(.465+(bed.r-sunface)*1.62+.297*rolled+.26*bloom,.039,1.);
    vec3 umbra=mix(vec3(.43,.536,.629),vec3(.41,.295,.328),gold);
    umbra=mix(umbra,vec3(.214,.118,.219),dusk);
    vec3 rim=mix(vec3(1.,.961,.819),vec3(1.,.679,.263),gold);
    rim=mix(rim,vec3(1.,.334,.143),dusk);
    vec3 bank=mix(umbra,rim,light);
    float depth=smoothstep(.05,.213,h)*(1.-smoothstep(.482,.988,h));
    // First the thin, wind-combed filaments above the iron moon...
    vec2 gauze=texture(windfield,sky*vec2(.137,.42)+vec2(.075-drift*.00037,.238)+.102*warp).rg;
    float veil=smoothstep(.43,.784,.61*gauze.r+.39*gauze.g);
    c=mix(c,rim,veil*(.38+.28*gold)*smoothstep(.157,.485,h));
    // ...then the lower broken cloud deck and warm forward scattering.
    c=mix(c,bank,cover*depth*.908);
    c+=rim*rolled*depth*bloom*.146;
    float lift=clamp((.598-h)*1.32+.461*warp.y,.0,1.);
    vec3 silt=mix(vec3(.573,.299,.214),vec3(.902,.675,.45),.19+g*.72);
    c=mix(c,silt,dust*.423*lift);
    float bank_edge=smoothstep(.071,.541,.624-.59*h+.37*(warp.x-.5)+.43*(gauze.g-.36));
    c=mix(c,mix(vec3(.435,.284,.257),silt,bank_edge),storm*(.645+.29*bank_edge));
    return max(c,vec3(.002));
}

void sky() {
    if (AT_CUBEMAP_PASS) {
        // Stable mineral-blue specular fill for patina and satin steel.
        // Only the visible sky needs the cloud edges or the forecast.
        COLOR=mix(vec3(.387,.327,.286),vec3(.396,.568,.676),smoothstep(-.31,.51,EYEDIR.y));
    } else {
        COLOR=basin(EYEDIR);
    }
}
