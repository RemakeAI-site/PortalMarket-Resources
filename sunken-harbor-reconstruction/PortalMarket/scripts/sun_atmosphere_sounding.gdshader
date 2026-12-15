shader_type sky;
// THE PILOT'S WATCH • one full-azimuth sky. In colour space shared with
// SunkenOcean, in the original game's GL Compatibility renderer. Texture
// "passage": optical depth / premultiplied scatter / remote rain curtain.
uniform sampler2D passage : repeat_enable, filter_linear_mipmap;
uniform sampler2D gauze : repeat_enable, filter_linear_mipmap;
uniform sampler2D weather : repeat_disable, filter_nearest;
uniform int quality = 2;

float halo(float x) { return 1.0 / (1.0 + x*x); }
float dist2(vec3 x, vec3 y) { vec3 d=x-y; return dot(d,d); }
vec3 seeds(vec2 p) {
    vec3 h=fract(p.xyx*vec3(.1191,.1535,.1351));
    h+=dot(h,h.yzx+19.19);
    return fract((h.xxy+h.yzz)*h.zyx);
}
float stars(vec2 p,float threshold) {
    vec3 s=seeds(floor(p));
    vec2 relative=fract(p)-(.18+.64*s.xy);
    float d=dot(relative,relative);
    return (1.-smoothstep(.002,.055,d))*step(threshold,s.z)*(.27+.73*s.y);
}
// Shaded gibbous face with two basaltic seas, a luminous limb and the
// weathered rim of a highland basin. The markings remain fixed on the moon.
vec3 luna(vec3 c,vec3 d,vec3 axis,float night) {
    float a=dist2(axis,d);
    c+=vec3(.164,.326,.439)*night/(1.+a*87.);
    if(a<.0067){
        vec3 east=normalize(cross(axis,vec3(0.,1.,0.)));
        vec3 pole=cross(east,axis);
        vec2 p=vec2(dot(d,east),dot(d,pole))/.059;
        float r2=dot(p,p);
        float z=sqrt(max(.0,1.-r2));
        float direct=dot(vec3(p,z),vec3(-.67,.16,.72));
        vec2 field=p*.43+.5+.085*z;
        vec3 k=textureLod(gauze,field,0.).rgb;
        vec2 lava=p+.205*(k.xy-.5);
        float sea1=1.-smoothstep(.248,.394,length((lava-vec2(-.361,.124))*vec2(1.12,.76)));
        float sea2=1.-smoothstep(.181,.305,length(lava-vec2(.144,.262)));
        float rim=halo((length(p-vec2(-.172,-.441))-.143)*61.);
        float ash=.79+.27*k.x+.11*k.y-.25*sea1-.14*sea2+.185*rim;
        vec3 face=mix(vec3(.128,.236,.361),vec3(.94,1.03,1.08)*ash,smoothstep(-.049,.179,direct));
        face+=vec3(.37,.51,.54)*halo((r2-.965)*22.);
        c=mix(c,face,(1.-smoothstep(.94,1.042,r2))*night);
    }
    return c;
}
vec3 sound(vec3 d) {
    // This tiny data strip is updated, not re-bound. No sky/cubemap rebuild
    // per frame, material copy per weather state or continuous readback.
    vec4 top=texelFetch(weather,ivec2(0,0),0);
    vec4 line=texelFetch(weather,ivec2(1,0),0);
    vec4 orb=texelFetch(weather,ivec2(2,0),0);
    vec4 moon=texelFetch(weather,ivec2(3,0),0);
    vec4 deck=texelFetch(weather,ivec2(4,0),0);
    vec4 middle=texelFetch(weather,ivec2(5,0),0);
    float h=d.y;
    if(h<=0.) return mix(line.rgb,line.rgb*vec3(.18,.39,.53),smoothstep(.005,.34,-h));
    float warm=top.a, night=line.a, span=orb.a;
    float sundown=moon.a, cloud=deck.r, mist=deck.g, storm=deck.b, dive=deck.a;
    float arclight=middle.a;
    float direct=1.-smoothstep(.008,.16,-orb.y);
    float da=sqrt(dist2(d,orb.xyz));
    float solar=halo(2.26*da)*direct;
    vec3 c=mix(line.rgb,middle.rgb,smoothstep(.018,.353,h));
    c=mix(c,top.rgb,smoothstep(.207,.949,h));
    // Low-angle light grazes the spray, violet above the far trade wind.
    c+=vec3(.296,.142,.015)*warm*direct*halo(6.7*(h-.136))*(.33+.72*solar);
    c+=vec3(.174,.112,.041)*solar*(1.-.44*cloud);
    if(night>.003) {
        // Stereographic charts: no seam above the player's head.
        vec2 u=d.xz/(1.+h);
        float pin=stars(u*132.5,.976)*.92;
        if(quality>0) pin+=stars(u*281.5+39.11,.973)*.72;
        float star=pin*smoothstep(.11,.48,h);
        c+=mix(vec3(.57,.81,1.),vec3(1.,.913,.73),.5+.5*d.x)*star*night;
        c=luna(c,d,moon.xyz,night);
    }
    // Solar corona with a restrained amber to ivory core. The bulk of
    // the white is confined to the disc and the narrow raised cloud rims.
    vec3 gold=mix(vec3(1.,.944,.61),vec3(1.,.56,.17),sundown);
    c+=gold*direct*(.493*halo(11.9*da)+.247*halo(20.4*(da-.032)))*(1.-.92*cloud);
    float disc=(1.-smoothstep(.042,.045,da))*direct*(1.-.974*cloud);
    c=mix(c,mix(vec3(1.16,1.15,.968),vec3(1.19,1.072,.68),sundown),disc);

    vec2 air=d.xz/(h+.20);
    vec2 q=vec2(dot(air,vec2(.955,.296)),dot(air,vec2(-.296,.955)));
    vec2 drift=vec2(span*.00112,0.);
    vec3 silk=texture(gauze,q*vec2(.157,.301)-drift+vec2(.49,.376)).rgb;
    float fog=mist*(1.-smoothstep(.012,.34,h));
    vec3 high=mix(vec3(.991,.967,.854),vec3(1.,.601,.302),warm);
    high=mix(high,vec3(.263,.399,.583),night);
    vec3 shadow=mix(vec3(.413,.59,.721),vec3(.431,.27,.439),warm);
    shadow=mix(shadow,vec3(.051,.118,.219),night);
    // A wind-sheared upper deck. A second, differently moving layer becomes
    // a dense storm ceiling, without a raymarch, second viewport or geometry.
    float thin=smoothstep(.438,.785,.34*silk.r+.66*silk.b);
    c=mix(c,high,thin*(.16+.18*warm+.12*solar)*smoothstep(.20,.52,h));
    vec2 strata=q*vec2(.219,.388)-drift*2.+.053*(silk.rg-.5);
    vec3 eddy=texture(gauze,strata+vec2(.124,.343)).rgb;
    float puffs=eddy.r*.69+.31*eddy.g;
    if(quality>0) puffs+=.13*(texture(gauze,2.45*strata+vec2(.018,.078)).g-.5);
    float mask=smoothstep(.546-.122*cloud,.706-.122*cloud,puffs);
    float deck_height=smoothstep(.234,.638,h);
    vec3 deck_color=mix(shadow,high,clamp(.51+(eddy.b-.5)*.86+solar*.42,.08,.97));
    c=mix(c,deck_color,deck_height*mask*(.51+.23*cloud));
    vec3 stormbase=mix(vec3(.245,.36,.446),vec3(.644,.733,.769),smoothstep(.124,.909,puffs));
    stormbase=mix(stormbase,stormbase*vec3(.38,.525,.666),storm);
    c=mix(c,stormbase,cloud*smoothstep(.064,.45,h)*(.54+.43*mask));
    if(h<.757){
        // Wrapping azimuth, no divide at the zenith. Explicit lod prevents
        // a spurious derivative stripe over the south quay (atan wrap).
        float lon=.5+atan(d.x,-d.z)*.1591549431;
        vec2 view=vec2(lon+.000277*span,h/.78);
        view+=vec2(.0028,.013)*(eddy.rg-.5);
        vec3 mass=textureLod(passage,view,quality==0?.62:.0).rgb;
        float p=mass.r;
        float shade=mass.g/max(p,.01);
        if(quality>0) {
            // Sunward optical depth gives each shoulder a penumbra.
            float side=dot(orb.xz,vec2(-d.z,d.x));
            vec2 bias=vec2(.0033*side,.021*orb.y);
            float closer=textureLod(passage,view+bias,1.32).r;
            shade+=.29*(p-closer);
        }
        float mass_gain=clamp(.06+.97*shade+.23*solar,.0,1.);
        vec3 pile=mix(shadow,high,mass_gain);
        pile=mix(pile,mix(stormbase,vec3(.123,.217,.318),storm*.31),cloud*.789);
        pile+=gold*solar*(1.-cloud)*(.183+.164*(1.-p));
        pile+=vec3(.143,.076,.023)*sundown*halo(14.*(h-.16));
        float low=smoothstep(.031,.121,h)*(1.-smoothstep(.67,.756,h));
        c=mix(c,pile,p*low*(.981-.47*disc));
        // The rain shaft advances across the open sea before the first
        // droplets reach the docks. A single distant, diffused sheet glow.
        float squall=mass.b*cloud*low*(.42+.44*storm);
        c=mix(c,mix(vec3(.406,.541,.621),vec3(.174,.295,.388),storm),squall);
        c+=vec3(.232,.336,.416)*arclight*halo(4.6*(d.x+.421))*halo(4.1*(h-.305))*max(.0,-d.z);
    }
    c=mix(c,line.rgb,fog*.647);
    c=mix(c,line.rgb,dive*.94);
    // Force the exact same sRGB line as the ocean even during a warm
    // sunset, full rain, or the cam's passage through the waterline.
    return mix(line.rgb,c,smoothstep(.0,.034,h));
}
void sky() {
    if(AT_CUBEMAP_PASS){
        COLOR=mix(vec3(.338,.37,.362),vec3(.497,.682,.732),smoothstep(-.22,.618,EYEDIR.y));
    } else {
        COLOR=max(sound(EYEDIR),vec3(.0));
    }
}
